"""Esculpe os personagens a partir das folhas de arte.

Cada peça vira um volume cujo contorno frontal (e lateral, quando existe) é o
do desenho. A própria arte é projetada pela frente, costas e lados e gravada
em um atlas. Uso: python3 sculpt.py [classe ...]
"""
import json, struct, sys, io, importlib
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage as nd
from skimage.measure import marching_cubes
import fast_simplification, xatlas

ROOT = Path(__file__).resolve().parents[2]
ART = ROOT / 'Content/StageArt'
SHEETS = {k: np.array(Image.open(ART / f'{n}.png').convert('RGBA')).astype(np.float32)
          for k, n in dict(F='Front', B='Back', S='Side').items()}
UNIT = 2.2 / 576      # metros por pixel da arte frontal
ATLAS = 2048


def outline(poly, shape):
    m = Image.new('L', (shape[1], shape[0])); ImageDraw.Draw(m).polygon([tuple(p) for p in poly], fill=255)
    return np.array(m) > 0


def layer(spec):
    """Recorta um polígono da folha e o devolve em um quadro do tamanho dela."""
    if 'color' in spec:
        out = np.zeros((724, 2172, 4), np.float32); out[outline(spec['poly'], out.shape)] = (*spec['color'], 255); return out
    im = SHEETS[spec['src']]
    h, w = im.shape[:2]
    if 'poly' in spec:
        m = Image.new('L', (w, h)); ImageDraw.Draw(m).polygon([tuple(p) for p in spec['poly']], fill=255)
        mask = np.array(m) > 0
    else:
        x0, y0, x1, y1 = spec['box']; mask = np.zeros((h, w), bool); mask[y0:y1, x0:x1] = True
    for hole in spec.get('holes', []):
        m = Image.new('L', (w, h)); ImageDraw.Draw(m).polygon([tuple(p) for p in hole], fill=255)
        mask &= np.array(m) == 0
    out = im.copy(); out[..., 3] = np.where(mask & (im[..., 3] > 110), 255, 0)
    if 'sym' in spec and spec['sym'][1] != 'none':          # espelha a metade indicada sobre o eixo
        ax, side = spec['sym']
        xs = np.arange(w); src = np.clip(2 * ax - xs, 0, w - 1).astype(int)
        mir = out[:, src]
        take = xs > ax if side == 'left' else xs < ax
        out[:, take] = mir[:, take]
    if 'to' in spec:           # desloca e escala para o quadro da peça
        fx, fy, tx, ty, s = spec['to']
        yy, xx = np.mgrid[0:h, 0:w]
        c = [(yy - ty) / s + fy, (xx - tx) / s + fx]
        out = np.stack([nd.map_coordinates(out[..., i], c, order=1 if i < 3 else 0) for i in range(4)], -1)
    return out


def grain(shape):
    """Variação de pincel para as áreas lisas que a arte não mostra."""
    n = np.random.default_rng(7).normal(size=shape[:2])
    n = nd.gaussian_filter(n, (9, 3)); n /= n.std()
    return (1 + .13 * np.round(n.clip(-2, 2)))[..., None]


def fill(img, mask):
    """Estende a cor do interior para fora da máscara."""
    idx = nd.distance_transform_edt(~mask, return_distances=False, return_indices=True)
    return img[idx[0], idx[1]]


def view(spec, trim):
    """Compõe as camadas de uma vista e a recorta: cor sem traço e máscara."""
    layers = spec if isinstance(spec, list) else [spec]
    acc = None
    for l in layers:
        cur = layer(l)
        if acc is None: acc = cur
        else:
            on = cur[..., 3] > 0; acc[on] = cur[on]
    # 'shape' define o contorno; 'erase' apaga detalhes que outra vista já traz.
    head = layers[0]
    if 'shape' in head:
        sh = outline(head['shape'], acc.shape)
        drawn = acc[..., 3] > 0
        inner = nd.binary_erosion(drawn, iterations=head.get('inset', trim))
        gap = nd.gaussian_filter((nd.distance_transform_edt(~inner) > 7).astype(np.float32), 2)[..., None] if 'base' in head else 0
        acc[..., :3] = fill(acc[..., :3], inner)
        if 'base' in head: acc[..., :3] = acc[..., :3] * (1 - gap) + np.array(head['base'], np.float32) * grain(gap.shape) * gap
        acc[..., 3] = sh * 255
        trim = 1
    for poly, tone in head.get('erase', []):
        soft = nd.gaussian_filter(outline(poly, acc.shape).astype(np.float32), 2)[..., None]
        acc[..., :3] = acc[..., :3] * (1 - soft) + np.array(tone, np.float32) * soft
    rot, flip = layers[0].get('rot', 0), layers[0].get('flip', False)
    pivot = layers[0].get('pivot')
    ys, xs = np.where(acc[..., 3] > 0)
    pad = 260
    cy, cx = int(ys.mean()), int(xs.mean())
    acc = np.pad(acc, ((pad, pad), (pad, pad), (0, 0)))[cy:cy + 2 * pad, cx:cx + 2 * pad]
    p = np.array([pivot[0] - cx + pad, pivot[1] - cy + pad], float) if pivot else None
    if rot:
        a = np.radians(rot); c, s = np.cos(a), np.sin(a)
        yy, xx = np.mgrid[0:2 * pad, 0:2 * pad] - pad
        co = [s * xx + c * yy + pad, c * xx - s * yy + pad]
        acc = np.stack([nd.map_coordinates(acc[..., i], co, order=1) for i in range(4)], -1)
        if p is not None:
            d = p - pad; p = np.array([c * d[0] + s * d[1], -s * d[0] + c * d[1]]) + pad
    mask = acc[..., 3] > 127
    lab, n = nd.label(mask)
    if n > 1:                  # remove respingos soltos
        sz = nd.sum(mask, lab, range(1, n + 1)); mask = np.isin(lab, 1 + np.where(sz > 60)[0])
    mask = nd.binary_fill_holes(mask) if not layers[0].get('open') else mask
    # Tira só o traço preto da borda; o contorno do jogo vem do shader.
    edge = nd.distance_transform_edt(mask) <= trim + 3
    dark = nd.binary_dilation((acc[..., :3].max(-1) < 44) & edge, iterations=1) & edge
    solid = nd.binary_erosion(mask, iterations=2) & (acc[..., 3] > 250) & ~dark
    if solid.sum() < 30: solid = mask
    col = fill(acc[..., :3], solid)
    ys, xs = np.where(mask); y0, y1, x0, x1 = ys.min(), ys.max() + 1, xs.min(), xs.max() + 1
    origin = (x0 - pad + cx, y0 - pad + cy)
    col, mask = col[y0:y1, x0:x1], mask[y0:y1, x0:x1]
    if p is not None: p = p - [x0, y0]
    if flip:
        col, mask = col[:, ::-1], mask[:, ::-1]
        if p is not None: p[0] = mask.shape[1] - p[0]
    return col, mask, p, origin


def fit(mask, w, h):
    yy, xx = np.meshgrid((np.arange(h) + .5) * mask.shape[0] / h - .5, (np.arange(w) + .5) * mask.shape[1] / w - .5, indexing='ij')
    return nd.map_coordinates(mask.astype(np.float32), [yy, xx], order=1, mode='nearest')


def align(part, front, side):
    """Estica a lateral para que os olhos fiquem na mesma altura da frente."""
    if 'match' not in part: return side
    fy, sy = part['match']; col, mask, p, org = side; H, h = front[1].shape[0], mask.shape[0]
    rows = np.interp(np.arange(H), [0, fy - front[3][1], H - 1], [0, sy - org[1], h - 1]).round().astype(int).clip(0, h - 1)
    return col[rows], mask[rows], p, org


def sculpt(part):
    trim = part.get('trim', 5)
    front = view(part['front'], trim)
    back = view(part['back'], trim) if 'back' in part else (front[0][:, ::-1], front[1][:, ::-1], None, None)
    side = view(part['side'], trim) if 'side' in part else None
    if side: side = align(part, front, side)
    wrap = back if part.get('wrap') == 'back' else front if part.get('wrap') == 'front' else view(part['wrap'], trim) if 'wrap' in part else side   # só pintura lateral
    H, W = front[1].shape
    D = part['depth']
    step = part.get('step', max(1.5, (H * W * D) ** (1 / 3) / 95))
    nx, ny, nz = [max(8, int(np.ceil(v / step))) for v in (W, H, D)]
    fm = fit(front[1], nx, ny)
    z = (np.arange(nz) + .5) / nz * 2 - 1       # -1 = frente
    if side or part.get('lathe'):
        sm = fit(side[1], nz, ny)[:, ::-1] if side else np.ones((ny, nz), np.float32)      # a arte lateral olha para a direita
        p = part.get('power', 2.3)
        def span(m, sig=1.2):
            any_ = m.max(1) > .5
            a = np.where(any_, (m > .5).argmax(1), np.nan); b = np.where(any_, m.shape[1] - (m[:, ::-1] > .5).argmax(1), np.nan)
            ok = np.where(any_)[0]
            i = np.arange(m.shape[0])
            a, b = [nd.gaussian_filter1d(np.interp(i, ok, v[ok]), sig) for v in (a, b)]
            return (a + b) / 2, np.maximum((b - a) / 2, 1)
        cx, rx = span(fm); cz, rz = span(sm, part.get('soft', 5))
        if not side: rz = nz / 2 * (rx / rx.max()) ** part.get('taper', 1)
        X = np.abs((np.arange(nx) + .5)[None, :] - cx[:, None]) / rx[:, None]
        Z = np.abs((np.arange(nz) + .5)[None, :] - cz[:, None]) / rz[:, None]
        r = X[:, :, None] ** p + Z[:, None, :] ** p
        vol = np.clip(.5 + (1 - r) * 2.2, 0, 1)
        vol = np.minimum(vol, fm[:, :, None])
        k = int(ny * part.get('tufts', 0))      # mechas também recortadas de perfil
        vol[:k] = np.minimum(vol[:k], sm[:k, None, :])
    else:
        e = int(ny * .5) if part.get('flat') else 1  # barra reta em vez de arredondada
        dt = nd.distance_transform_edt(np.pad(np.pad(fm > .5, ((0, e), (0, 0)), 'edge' if e > 1 else 'constant'), 1))[1:-1 - e, 1:-1]
        R = part.get('round', dt.max() * step) / step
        t = np.clip(dt / R, 0, 1)
        half = np.sqrt(np.clip(1 - (1 - t) ** 2, 0, 1))
        half = nd.gaussian_filter(half, 1.0)
        vol = np.clip(.5 + (half[:, :, None] - np.abs(z)[None, None]) * nz / 4, 0, 1)
        vol = np.minimum(vol, fm[:, :, None])
    vol = nd.gaussian_filter(np.pad(vol, 3), part.get('smooth', .8))
    v, f, _, _ = marching_cubes(vol, .5)
    v = (v - 2.5) * step                         # y,x,z em pixels da arte
    goal = part.get('faces', 2600)
    for agg in (3, 6, 9):
        if len(f) > goal * 1.1: v, f = fast_simplification.simplify(v.astype(np.float32), f, target_count=goal, agg=agg)
    py, px, pz = v.T
    if 'bend' in part:                           # curva lençóis e capas
        pz = pz + part['bend'] * ((px / W - .5) * 2) ** 2
    pivot = front[2] if front[2] is not None else np.array([W / 2, 0])
    s = part.get('scale', 1)
    # O rosto olha para -Z; a esquerda da arte frontal é +X.
    pos = np.stack([-(px - pivot[0]), pivot[1] - py, pz - D / 2 + part.get('dz', 0)], 1) * s * UNIT
    tri = pos[f]; n = np.cross(tri[:, 1] - tri[:, 0], tri[:, 2] - tri[:, 0])
    if (tri[:, 0] * n).sum() < 0: f = f[:, ::-1]; n = -n
    nrm = np.zeros_like(pos)
    for i in range(3): np.add.at(nrm, f[:, i], n)
    nrm /= np.linalg.norm(nrm, axis=1, keepdims=True) + 1e-12
    uvw = np.stack([px / W, py / H, (v[:, 2]) / D], 1)
    return dict(pos=pos, nrm=nrm, f=f, uvw=uvw, front=front, back=back, side=wrap, bias=part.get('bias', 1.), crisp=part.get('crisp', 1))


def eyes(part, m):
    """Olhos de perfil: recorte da lateral que o jogo só mostra de lado."""
    raw = {k: v for k, v in part['side'].items() if k != 'erase'}
    side = view(raw, 1); org = side[3]; h, w = side[1].shape
    zone = nd.gaussian_filter(outline(part['eyes'], (724, 2172)).astype(np.float32), 2.5)[org[1]:org[1] + h, org[0]:org[0] + w]
    zone = align(part, m['front'], (zone, side[1], None, org))[0]
    side = align(part, m['front'], side)
    x, y, z = m['uvw'].T
    sx, sy = (1 - z) * w - .5, y * zone.shape[0] - .5
    a = nd.map_coordinates(zone, [sy, sx], order=1) * np.clip(np.abs(m['nrm'][:, 0]) * 3 - .6, 0, 1)
    f = m['f'][(a[m['f']] > .03).any(1)]
    used, inv = np.unique(f, return_inverse=True)
    pos = (m['pos'] + m['nrm'] * 1.0 * UNIT)[used]
    return dict(pos=pos, nrm=m['nrm'][used], f=inv.reshape(-1, 3), uvw=m['uvw'][used], alpha=a[used], front=m['front'], back=m['back'], side=side, only=True, bias=1.)


def paint(m, uvw, n):
    def grab(img, u, v):
        h, w = img.shape[:2]
        c = [np.clip(v * h - .5, 0, h - 1), np.clip(u * w - .5, 0, w - 1)]
        return np.stack([nd.map_coordinates(img[..., i], c, order=1) for i in range(3)], -1)
    x, y, z = uvw.T
    wf = np.clip(-n[:, 2] * m['bias'] + .12, 0, 1) ** 3; wb = np.clip(n[:, 2] - .02, 0, 1) ** 3
    ws = np.abs(n[:, 0]) ** 4 * 1.3 if m['side'] else 0 * wf
    if m.get('only'): wf, wb, ws = wf * 0, wb * 0, ws * 0 + 1
    k = m.get('crisp', 1); peak = np.maximum(np.maximum(wf, wb), ws) + 1e-9
    wf, wb, ws = [w * (w / peak) ** (k - 1) for w in (wf, wb, ws)]
    tot = wf + wb + ws + 1e-6
    # Sem lateral, normais horizontais ficam com a vista mais próxima.
    lone = tot < 1e-3; wf = np.where(lone, z < .5, wf); wb = np.where(lone, z >= .5, wb); tot = np.where(lone, 1, tot)
    c = grab(m['front'][0], x, y) * wf[:, None] + grab(m['back'][0], 1 - x, y) * wb[:, None]
    if m['side']: c += grab(m['side'][0], 1 - z, y) * ws[:, None]
    return c / tot[:, None]


def build(name):
    spec = importlib.import_module(name)
    parts, nodes = spec.PARTS, spec.NODES
    meshes = {k: sculpt(p) for k, p in parts.items()}
    if 'eyes' in parts['head']: meshes['eyes'] = eyes(parts['head'], meshes['head'])
    atlas = xatlas.Atlas()
    keys = list(meshes)
    for k in keys:
        m = meshes[k]; atlas.add_mesh((m['pos'] / UNIT).astype(np.float32), m['f'].astype(np.uint32), m['nrm'].astype(np.float32))
    po = xatlas.PackOptions(); po.padding = 3; po.resolution = ATLAS; po.texels_per_unit = 0
    co = xatlas.ChartOptions(); co.max_cost = 4.
    lo, hi = .4, 3.            # maior densidade que cabe em uma página
    for _ in range(6):
        po.texels_per_unit = (lo + hi) / 2
        atlas.generate(co, po)
        if atlas.atlas_count == 1 and atlas.height <= ATLAS and atlas.width <= ATLAS: lo = po.texels_per_unit
        else: hi = po.texels_per_unit
    po.texels_per_unit = lo; atlas.generate(co, po)
    tex = np.zeros((ATLAS, ATLAS, 3), np.float32); done = np.zeros((ATLAS, ATLAS), bool)
    for i, k in enumerate(keys):
        m = meshes[k]; vm, idx, uv = atlas[i]
        px = uv * [atlas.width, atlas.height]
        U, N = m['uvw'][vm], m['nrm'][vm]
        rows, ws, tr = [], [], []
        for t in idx:
            a, b, c = px[t]
            x0, y0 = np.floor(np.minimum(np.minimum(a, b), c)).astype(int); x1, y1 = np.ceil(np.maximum(np.maximum(a, b), c)).astype(int)
            gx, gy = np.meshgrid(np.arange(x0, x1 + 1), np.arange(y0, y1 + 1)); q = np.stack([gx + .5, gy + .5], -1).reshape(-1, 2)
            d = (b[0] - a[0]) * (c[1] - a[1]) - (c[0] - a[0]) * (b[1] - a[1])
            if abs(d) < 1e-9: continue
            wb = ((q[:, 0] - a[0]) * (c[1] - a[1]) - (c[0] - a[0]) * (q[:, 1] - a[1])) / d
            wc = ((b[0] - a[0]) * (q[:, 1] - a[1]) - (q[:, 0] - a[0]) * (b[1] - a[1])) / d
            w = np.stack([1 - wb - wc, wb, wc], 1); ok = (w > -.02).all(1)
            rows.append(q[ok]); ws.append(w[ok]); tr.append(np.repeat(t[None], ok.sum(), 0))
        q = np.concatenate(rows).astype(int); w = np.concatenate(ws); t = np.concatenate(tr)
        n = (N[t] * w[..., None]).sum(1); n /= np.linalg.norm(n, axis=1, keepdims=True) + 1e-9
        ok = (q[:, 0] < ATLAS) & (q[:, 1] < ATLAS) & (q >= 0).all(1)
        col = paint(m, (U[t] * w[..., None]).sum(1), n)
        tex[q[ok, 1], q[ok, 0]] = col[ok]; done[q[ok, 1], q[ok, 0]] = True
        m['out'] = (m['pos'][vm].astype('<f4'), N.astype('<f4'), (px / ATLAS).astype('<f4'), idx.astype('<u4'))
        if 'alpha' in m: m['tint'] = np.stack([np.ones(len(vm))] * 3 + [m['alpha'][vm]], 1).astype('<f4')
    tex = fill(tex, done)
    img = io.BytesIO(); Image.fromarray(tex.clip(0, 255).astype(np.uint8)).save(img, 'PNG', optimize=True)
    out = ROOT / 'Content/Heroes' / f'{name}.glb'; out.parent.mkdir(exist_ok=True)
    write(out, meshes, nodes, img.getvalue())
    print(name, 'triângulos', sum(len(m['out'][3]) for m in meshes.values()), 'densidade %.2f' % lo, out.stat().st_size // 1024, 'KB')


def write(path, meshes, nodes, png):
    blob, views, acc, mesh_ids, mj = b'', [], [], {}, []
    def push(a, target):
        nonlocal blob
        raw = a if isinstance(a, bytes) else a.tobytes()
        views.append({k: v for k, v in dict(buffer=0, byteOffset=len(blob), byteLength=len(raw), target=target).items() if v is not None})
        blob += raw + b'\0' * (-len(raw) % 4); return len(views) - 1
    for k, m in meshes.items():
        p, n, u, i = m['out']; ids = []
        for a, t in ((p, 'VEC3'), (n, 'VEC3'), (u, 'VEC2')):
            d = dict(bufferView=push(a, 34962), componentType=5126, count=len(a), type=t)
            if a is p: d.update(min=p.min(0).tolist(), max=p.max(0).tolist())
            acc.append(d); ids.append(len(acc) - 1)
        extra = {}
        if 'tint' in m:
            acc.append(dict(bufferView=push(m['tint'], 34962), componentType=5126, count=len(p), type='VEC4')); extra['COLOR_0'] = len(acc) - 1
        acc.append(dict(bufferView=push(i.reshape(-1), 34963), componentType=5125, count=i.size, type='SCALAR'))
        mesh_ids[k] = len(mj)
        mj.append(dict(name=k, primitives=[dict(attributes=dict(POSITION=ids[0], NORMAL=ids[1], TEXCOORD_0=ids[2], **extra), indices=len(acc) - 1, material=0)]))
    # NODES: nome -> (pai, posição em pixels, peças [(malha, posição, rotação em graus, espelhar)])
    nj, index = [], {}
    for name, (parent, at, items) in nodes.items():
        index[name] = len(nj); nj.append(dict(name=name, translation=[float(v) * UNIT for v in at], children=[]))
        if parent: nj[index[parent]]['children'].append(index[name])
        for j, it in enumerate(items):
            mesh, off, rot, mir = (list(it) + [None] * 4)[:4]
            off, rot = off or (0, 0, 0), rot or (0, 0, 0)
            d = dict(name=f'{name}_{mesh}', mesh=mesh_ids[mesh], translation=[float(v) * UNIT for v in off], rotation=quat(rot))
            if mir: d['scale'] = [-1, 1, 1]
            nj[index[name]]['children'].append(len(nj)); nj.append(d)
    for n in nj:
        if not n.get('children', 1): del n['children']
    iv = push(png, None)
    doc = dict(asset=dict(version='2.0', generator='Tools/sculpt'), scene=0, scenes=[dict(nodes=[index[n] for n, v in nodes.items() if not v[0]])], nodes=nj, meshes=mj,
               materials=[dict(name='art', pbrMetallicRoughness=dict(baseColorTexture=dict(index=0), metallicFactor=0, roughnessFactor=1))],
               textures=[dict(source=0, sampler=0)], samplers=[dict(magFilter=9729, minFilter=9987)], images=[dict(bufferView=iv, mimeType='image/png', name=path.stem + '_art')],
               accessors=acc, bufferViews=views, buffers=[dict(byteLength=len(blob))])
    j = json.dumps(doc, separators=(',', ':')).encode(); j += b' ' * (-len(j) % 4)
    path.write_bytes(struct.pack('<III', 0x46546C67, 2, 28 + len(j) + len(blob)) + struct.pack('<II', len(j), 0x4E4F534A) + j + struct.pack('<II', len(blob), 0x4E4942) + blob)


def quat(r):
    from scipy.spatial.transform import Rotation as R
    return R.from_euler('YXZ', [r[1], r[0], r[2]], degrees=True).as_quat().tolist()


if __name__ == '__main__':
    for n in sys.argv[1:] or ['tank', 'warrior', 'archer', 'assassin', 'mage']: build(n)
