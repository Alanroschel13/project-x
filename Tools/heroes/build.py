"""Gera os heróis 3D da versão Unity a partir das próprias ilustrações.

Cada personagem é montado na pose do desenho. Uma peça é um polígono sobre a
arte: o contorno vira um volume inflado (ou um tecido que envolve o corpo), e a
arte é a textura. O que outra peça cobre no desenho é preenchido, e as costas,
que a arte não mostra, são pintadas com os mesmos tecidos.

Uso: python3 Tools/heroes/build.py [m_warrior ...]
"""
import importlib, io, struct, sys
from pathlib import Path
import cv2
import numpy as np
from scipy import ndimage as nd
from scipy.sparse import coo_matrix
from scipy.sparse.linalg import spsolve
from scipy.spatial import Delaunay

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / 'Unity/Assets/Resources'
SHEET = ROOT / 'Docs/ArtDirection/Concepts'
METRE = 1.94 / 650          # a figura tem cerca de 650 pixels na folha
ATLAS = 2048


def read(path):
    return cv2.cvtColor(cv2.imread(str(path)), cv2.COLOR_BGR2RGB).astype(np.float32)


def border(mask, soft=2.5):
    """Distância suave até o contorno: sem os degraus de um pixel do recorte."""
    pad = 12
    m = np.pad(mask, pad)
    d = nd.distance_transform_edt(m) - nd.distance_transform_edt(~m)
    return nd.gaussian_filter(d, soft)[pad:-pad, pad:-pad]


def raster(poly, shape):
    m = np.zeros(shape[:2], np.uint8)
    cv2.fillPoly(m, [np.round(np.array(poly, float) * 16).astype(np.int32)], 1, shift=4)
    return m > 0


def segment(art, parts):
    """Etiqueta cada pixel com a peça visível, ajustando as bordas ao traço."""
    h, w = art.shape[:2]
    label = np.zeros((h, w), np.int32)
    polys = [raster(p['poly'], art.shape) for p in parts]
    for i in reversed(range(len(parts))):
        label[polys[i]] = i + 1
    on = label > 0
    ys, xs = np.where(on)
    y0, y1, x0, x1 = max(ys.min() - 25, 0), min(ys.max() + 25, h), max(xs.min() - 25, 0), min(xs.max() + 25, w)
    box = (slice(y0, y1), slice(x0, x1))
    a = art[box].astype(np.uint8)
    # O recorte externo separa a figura do fundo apenas em uma faixa estreita.
    g = np.full(a.shape[:2], cv2.GC_BGD, np.uint8)
    near = nd.binary_dilation(on, iterations=3)[box]
    g[near] = cv2.GC_PR_BGD
    g[on[box]] = cv2.GC_PR_FGD
    firm = on.copy()
    for i, p in enumerate(parts):
        if p.get('loose'): firm &= label != i + 1
    g[nd.binary_erosion(firm, iterations=6)[box]] = cv2.GC_FGD
    for m, p in zip(polys, parts):
        if p.get('sure'): g[nd.binary_erosion(m, iterations=1)[box] & on[box]] = cv2.GC_FGD
    cv2.grabCut(cv2.cvtColor(a, cv2.COLOR_RGB2BGR), g, None, np.zeros((1, 65)), np.zeros((1, 65)), 4, cv2.GC_INIT_WITH_MASK)
    fg = np.zeros((h, w), bool)
    fg[box] = (g & 1) > 0
    clean = fg.copy()
    thin = np.zeros((h, w), bool)
    for m, p in zip(polys, parts):
        if p.get('exact'): thin |= m & (label == parts.index(p) + 1)
    fg |= thin
    seed = np.zeros((h, w), np.int32)
    for i, p in enumerate(parts):
        vis = label == i + 1
        core = nd.binary_erosion(vis, iterations=0 if p.get('exact') else 2) if vis.sum() > 60 else vis
        if core.sum() < .3 * vis.sum(): core = nd.binary_erosion(vis)
        seed[core] = i + 1
    seed[~nd.binary_dilation(fg, iterations=1)] = len(parts) + 1
    seed[~fg & ~near_full(near, box, (h, w))] = len(parts) + 1
    ws = cv2.watershed(cv2.cvtColor(art.astype(np.uint8), cv2.COLOR_RGB2BGR), seed.copy())
    idx = nd.distance_transform_edt(ws <= 0, return_distances=False, return_indices=True)
    ws = ws[idx[0], idx[1]]
    ws[~fg] = 0
    ws[ws > len(parts)] = 0
    # Suaviza as fronteiras: cada pixel fica com a peça mais presente em volta.
    best, votes = np.zeros((h, w), np.float32), np.zeros((h, w), np.int32)
    for i in range(len(parts) + 1):
        zone = (nd.find_objects((ws == i).astype(int)) or [None])[0] if i else (slice(0, h), slice(0, w))
        if zone is None: continue
        zone = tuple(slice(max(z.start - 6, 0), z.stop + 6) for z in zone)
        v = nd.gaussian_filter((ws[zone] == i).astype(np.float32), 1.3 if i == 0 or not parts[i - 1].get('fine') else .7)
        up = v > best[zone]
        best[zone][up] = v[up]; votes[zone][up] = i
    ws = votes
    out = []
    for i, p in enumerate(parts):
        if p.get('exact'):
            seen = polys[i] & (label == i + 1)
            tight = seen & clean
            out.append((tight if tight.sum() > .6 * seen.sum() else seen, polys[i])); continue
        vis = ws == i + 1
        full = vis | (polys[i] & (ws > 0) & (ws <= i + 1))
        if p.get('hidden'): full |= polys[i]
        full = nd.binary_fill_holes(nd.binary_opening(full, iterations=1) | (vis & bool(p.get('exact'))))
        lab, n = nd.label(full)
        if n > 1:
            size = nd.sum(full, lab, range(1, n + 1))
            full = np.isin(lab, 1 + np.where(size > (.02 if p.get('exact') else .12) * size.max())[0])
        out.append((vis & full, full))
    return out


def near_full(near, box, shape):
    m = np.zeros(shape, bool)
    m[box] = near
    return m


def inflate(mask):
    """Resolve Poisson no contorno: faixas viram cilindros, discos viram elipsoides."""
    h, w = mask.shape
    ids = np.full((h + 2, w + 2), -1)
    m = np.pad(mask, 1)
    n = m.sum()
    ids[m] = np.arange(n)
    yy, xx = np.where(m)
    rows, cols, vals = [np.arange(n)], [np.arange(n)], [np.full(n, 4.)]
    for dy, dx in ((0, 1), (1, 0), (0, -1), (-1, 0)):
        j = ids[yy + dy, xx + dx]
        ok = j >= 0
        rows.append(np.where(ok)[0]); cols.append(j[ok]); vals.append(np.full(ok.sum(), -1.))
    a = coo_matrix((np.concatenate(vals), (np.concatenate(rows), np.concatenate(cols))), (n, n)).tocsc()
    out = np.zeros((h + 2, w + 2))
    out[m] = spsolve(a, np.ones(n))
    return np.sqrt(2 * out[1:-1, 1:-1])


def spread(img, solid, tone=None):
    """Leva a cor conhecida até onde o desenho não mostra a peça."""
    if solid.sum() < 8: return img
    idx = nd.distance_transform_edt(~solid, return_distances=False, return_indices=True)
    out = img[idx[0], idx[1]]
    soft = np.stack([nd.gaussian_filter(out[..., i], 2.2) for i in range(3)], -1)
    far = nd.distance_transform_edt(~solid)
    a = np.clip((far - 1.5) / 4, 0, 1)[..., None]
    out = out * (1 - a) + soft * a
    if tone is not None:
        a = np.clip((far - 3) / 5, 0, 1)[..., None]
        out = out * (1 - a) + np.array(tone, np.float32) * a
    return out


def points(mask, step, soft=1.8):
    """Contorno suave, anéis próximos à borda e uma malha interna regular."""
    big = nd.gaussian_filter(np.pad(mask, 4).astype(np.float32), 1.)
    rings = []
    dist = nd.distance_transform_edt(np.pad(mask, 4))
    for d, gap in ((0, step * .8), (1.3, step * .9), (3.4, step)):
        field = (big > .5) if d == 0 else dist > d
        for c in cv2.findContours(field.astype(np.uint8), cv2.RETR_CCOMP, cv2.CHAIN_APPROX_NONE)[0]:
            c = c[:, 0].astype(float)
            if len(c) < 6: continue
            c = nd.gaussian_filter1d(c, soft, axis=0, mode='wrap')
            seg = np.r_[0, np.cumsum(np.linalg.norm(np.diff(np.r_[c, c[:1]], axis=0), axis=1))]
            k = max(4, int(seg[-1] / gap))
            t = np.arange(k) / k * seg[-1]
            c = np.r_[c, c[:1]]
            rings.append((d, np.stack([np.interp(t, seg, c[:, i]) for i in (0, 1)], 1) - 4))
    edge = np.concatenate([r for d, r in rings if d == 0])
    inner = [r for d, r in rings if d > 0]
    h, w = mask.shape
    gy, gx = np.mgrid[0:h:step * .87, 0:w:step]
    gx = gx + (np.arange(gx.shape[0]) % 2 * step / 2)[:, None]
    g = np.stack([gx, gy], -1).reshape(-1, 2)
    dd = nd.map_coordinates(dist, [g[:, 1] + 4, g[:, 0] + 4], order=1)
    p = np.concatenate([edge, *inner, g[dd > 3.4 + step * .6]])
    tri = Delaunay(p).simplices
    c = p[tri].mean(1)
    ok = nd.map_coordinates(big, [c[:, 1] + 4, c[:, 0] + 4], order=1) > .5
    # Um triângulo só com pontos do contorno não pode atravessar um vão.
    mid = [(p[tri[:, i]] + p[tri[:, (i + 1) % 3]]) / 2 for i in range(3)]
    for m in mid: ok &= nd.map_coordinates(big, [m[:, 1] + 4, m[:, 0] + 4], order=1) > .3
    return p, tri[ok], len(edge)


def unroll(mask, pts, h, edges, most=99):
    """Abre a textura perto da borda, onde a projeção frontal esticaria a pintura."""
    d = nd.distance_transform_edt(np.pad(mask, 1))[1:-1, 1:-1]
    gy, gx = np.gradient(border(mask, 3))
    take = lambda a: nd.map_coordinates(a, [pts[:, 1], pts[:, 0]], order=1, mode='nearest')
    e = np.maximum(take(d), .3)
    R = np.minimum((e * e + h * h) / (2 * e), max(d.max(), 1))
    x = np.clip(1 - e / R, 0, 1)
    a, b = .62, np.arcsin(.62)
    g = np.where(x > a, a + (1 - a) * (np.arcsin(x) - b) / (np.pi / 2 - b), x)
    s = np.minimum(R * (x - g), max(5, .13 * d.max()))
    wide = nd.map_coordinates(nd.maximum_filter(d, int(max(9, 1.6 * d.max()))), [pts[:, 1], pts[:, 0]], order=1, mode='nearest')
    s[:edges] = np.minimum(.42 * wide[:edges], most)
    v = np.stack([take(gx), take(gy)], 1)
    return v / (np.linalg.norm(v, axis=1, keepdims=True) + 1e-3) * s[:, None]


def along(v, y):
    if np.isscalar(v): return np.full_like(y, v, dtype=float)
    v = np.array(v, float)
    return np.interp(y, v[:, 0], v[:, 1])


def shell(parts, masks):
    """Centro e meia largura da saia em cada altura, para o tecido dar a volta."""
    m = np.any([f for p, (_, f) in zip(parts, masks) if 'wrap' in p], axis=0) if any('wrap' in p for p in parts) else None
    if m is None: return None
    ys = np.where(m.any(1))[0]
    lo = np.array([np.where(m[y])[0].min() for y in ys], float)
    hi = np.array([np.where(m[y])[0].max() for y in ys], float)
    # Pontas soltas não estreitam a saia: a largura só cresce de cima para baixo.
    lo, hi = np.minimum.accumulate(lo), np.maximum.accumulate(hi)
    lo, hi = nd.gaussian_filter1d(lo, 7), nd.gaussian_filter1d(hi, 7)
    return ys, (lo + hi) / 2, (hi - lo) / 2 + 2


def folds(shape, box, sh, tone, lines=9, power=.2):
    """Dobras em degraus, como o sombreado da ilustração, saindo da cintura."""
    yy, xx = np.mgrid[0:shape[0], 0:shape[1]].astype(float)
    ys, c, a = sh
    y = yy + box[1]
    t = (xx + box[0] - np.interp(y, ys, c)) / np.interp(y, ys, a)
    down = np.clip((y - ys[0]) / (ys[-1] - ys[0]), 0, 1)
    wave = np.sin(t * lines * 1.7 + .8 * np.sin(t * 5 + 1) + down * .5)
    s = 1 - power * down ** .5 * nd.gaussian_filter((wave > .35).astype(float), .8) + .09 * nd.gaussian_filter((wave < -.75).astype(float), 1) * down
    s -= .16 * nd.gaussian_filter((down > .82 + .05 * wave).astype(float), 1.5)
    return np.array(tone, np.float32) * s[..., None]


def backside(p, front, full, box, sh, art):
    """Pintura das costas: a arte só mostra a frente."""
    spec = p.get('back')
    if spec is None: return front
    if spec[0] == 'cols':           # repete uma faixa limpa da própria peça
        _, a, b = spec
        xs = np.where(full.any(0))[0]
        x0, x1 = xs.min(), xs.max() + 1
        src = np.interp(np.arange(full.shape[1]), [x0, (x0 + x1) / 2, x1], [a - box[0], b - box[0], a - box[0]])
        yy = np.repeat(np.arange(full.shape[0])[:, None], full.shape[1], 1)
        return np.stack([nd.map_coordinates(front[..., i], [yy, np.repeat(src[None], full.shape[0], 0)], order=1, mode='nearest') for i in range(3)], -1)
    if spec[0] == 'hair':           # estica as mechas da testa até a nuca
        _, hair, dst, (a0, b0, a1, b1), low = spec
        ok = nd.binary_erosion(hair(art[b0:b1, a0:a1]), iterations=2)
        lock = spread(art[b0:b1, a0:a1], ok)
        cols = np.where(full.any(0))[0]
        top = nd.gaussian_filter1d(np.where(full.any(0), full.argmax(0), 0).astype(float), 4)
        end = np.where(full.any(0), full.shape[0] - full[::-1].argmax(0), 1).astype(float)
        yy, xx = np.mgrid[0:full.shape[0], 0:full.shape[1]].astype(float)
        # As duas metades usam o lado do cabelo que o desenho mostra por inteiro.
        half = np.where(xx < dst - box[0], dst - box[0] - cols.min(), cols.max() - dst + box[0])
        u = np.clip(np.abs(xx - dst + box[0]) / half, 0, 1)
        k = np.clip((yy - top.min()) / (end.max() - top.min()), 0, 1)
        co = [k * (b1 - b0 - 1), (1 - u) * (a1 - a0 - 1)]
        out = np.stack([nd.map_coordinates(lock[..., i], co, order=1, mode='nearest') for i in range(3)], -1)
        return out * (1 - low * np.clip((k - .55) / .45, 0, 1)[..., None])
    tone = spec[1]
    if spec[0] == 'cloth':          # tecido externo com barra e emblema
        opt = spec[2] if len(spec) > 2 else {}
        out = folds(full.shape, box, sh, tone, opt.get('lines', 9))
        d = border(full)
        if 'trim' in opt:
            low = np.clip((np.arange(full.shape[0]) + box[1] - opt.get('from', 0)) / 12, 0, 1)[:, None, None]
            for lo, hi, col in opt['trim']:
                a = np.clip(d - lo + .5, 0, 1) * np.clip(hi - d + .5, 0, 1)
                out = out * (1 - a[..., None] * low) + np.array(col, np.float32) * a[..., None] * low
        ink = (np.clip(1.6 - d, 0, 1) * np.clip((np.arange(full.shape[0]) + box[1] - sh[0][0] - 25) / 10, 0, 1)[:, None])[..., None]
        out = out * (1 - ink * .65)
        for poly, col in opt.get('draw', []):
            fine = raster((np.array(poly, float) - box) * 4, (full.shape[0] * 4, full.shape[1] * 4)).astype(np.float32)
            a = cv2.resize(fine, full.shape[::-1], interpolation=cv2.INTER_AREA)[..., None]
            out = out * (1 - a) + np.array(col, np.float32) * a
        for e in opt.get('emblem', []):
            stamp(out, art, box, **e)
        return out
    d = nd.distance_transform_edt(full)          # 'flat': liso, com sombra e costura
    yy, xx = np.mgrid[0:full.shape[0], 0:full.shape[1]].astype(float)
    edge = np.clip(d / max(d.max() * .55, 1), 0, 1)
    out = np.array(tone, np.float32) * (.9 + .1 * nd.gaussian_filter((edge > .55).astype(float), 1.2))[..., None]
    opt = spec[2] if len(spec) > 2 else {}
    if 'seam' in opt:
        rows = np.where(full.any(1))[0]
        mid = lambda y: np.where(full[y])[0].mean()
        cx = np.interp(yy, [rows[0], rows[-1]], [mid(rows[len(rows) // 5]), mid(rows[-6])])
        a = np.exp(-((xx - cx) / 1.) ** 2)[..., None]
        out = out * (1 - a) + np.array(opt['seam'], np.float32) * a
    if 'trim' in opt:
        for lo, hi, col in opt['trim']:
            a = (np.clip(d - lo + .5, 0, 1) * np.clip(hi - d + .5, 0, 1))[..., None]
            out = out * (1 - a) + np.array(col, np.float32) * a
    return out


def stamp(out, art, box, src, at, scale=1., key=None, tone=None, poly=None):
    """Copia um bordado da frente para as costas."""
    x0, y0, x1, y1 = src
    crop = art[y0:y1, x0:x1]
    k = np.array(key, np.float32)
    a = np.clip((np.linalg.norm(crop - k[0], axis=-1) - np.linalg.norm(crop - k[1], axis=-1)) / np.linalg.norm(k[0] - k[1]) * 2 + .5, 0, 1)
    if poly: a = a * raster(np.array(poly, float) - [x0, y0], a.shape)
    a = cv2.resize(a, None, fx=scale, fy=scale, interpolation=cv2.INTER_CUBIC).clip(0, 1)
    h, w = a.shape
    x, y = int(at[0] - box[0] - w / 2), int(at[1] - box[1] - h / 2)
    a = a[max(0, -y):out.shape[0] - y, max(0, -x):out.shape[1] - x]
    x, y = max(x, 0), max(y, 0)
    zone = out[y:y + a.shape[0], x:x + a.shape[1]]
    zone[:] = zone * (1 - a[..., None]) + np.array(tone if tone is not None else key[1], np.float32) * a[..., None]


def make(p, art, vis, full, sh, front_z=None):
    ys, xs = np.where(full)
    pad = 3
    x0, y0, x1, y1 = xs.min() - pad, ys.min() - pad, xs.max() + pad + 1, ys.max() + pad + 1
    x0, y0 = max(x0, 0), max(y0, 0)
    box = (x0, y0)
    cut = (slice(y0, y1), slice(x0, x1))
    img, vis, full = art[cut], vis[cut], full[cut]
    if 'wall' in p: full = nd.gaussian_filter(full.astype(np.float32), 3) > .5; vis = vis & full
    trim = p.get('trim', 1.3 if 'wrap' in p else 1.6)
    solid = nd.distance_transform_edt(np.pad(vis, 1))[1:-1, 1:-1] > trim
    if solid.sum() < .25 * vis.sum(): solid = nd.binary_erosion(vis) if vis.sum() > 40 else vis
    front = spread(img, solid, p.get('tone'))
    if 'patch' in p:             # cobre no desenho o que outra peça já traz
        for poly, col in p['patch']:
            a = nd.gaussian_filter(raster(np.array(poly, float) - box, full.shape).astype(np.float32), 1.2)[..., None]
            front = front * (1 - a) + np.array(col, np.float32) * a
    back = backside(p, front, full, box, sh, art)
    if 'wrap' in p: front = front * (1 - .6 * np.clip(1.5 - border(full, 1.5), 0, 1)[..., None])
    if p.get('both'): front = back
    k = p.get('size', 1.)        # pixels da folha por pixel desta fonte
    pts, tri, edges = points(full, p.get('step', 6.5) / k, p.get('soft', 1.1 if p.get('fine') else 1.2 if 'wall' in p else 2.4 if 'wrap' in p else 1.8))
    X, Y = pts[:, 0] + box[0], pts[:, 1] + box[1]
    gy, gx = np.mgrid[y0:y1, x0:x1].astype(float)
    if 'wrap' in p:
        side, lift = p['wrap']
        ry, c, a = sh
        t = np.clip((gx - np.interp(gy, ry, c)) / np.interp(gy, ry, a), -1, 1) * .975
        deep = p.get('deep', .55) * np.interp(gy, ry, a)
        if 'most' in p: deep = np.minimum(deep, along(p['most'], gy))
        mid = side * (deep * np.sqrt(np.maximum(1 - t * t, 0)) + lift) + along(p.get('z', 0), gy)
        up = down = np.full(full.shape, p.get('thick', 1.1))
        shift = np.zeros((len(pts), 2))
        if 'wall' in p:          # as abas laterais avançam e fecham o casaco de perfil
            rows = np.where(full.any(1))[0]
            lo = nd.gaussian_filter1d(np.array([np.where(full[y])[0].min() for y in rows], float), 4) + 1
            hi = nd.gaussian_filter1d(np.array([np.where(full[y])[0].max() for y in rows], float), 4) - 1
            lo, hi = np.interp(gy[:, 0] - y0, rows, lo)[:, None], np.interp(gy[:, 0] - y0, rows, hi)[:, None]
            near = np.maximum(np.minimum(gx - x0 - lo, hi - gx + x0), 0)
            reach, wide = p['wall'], 13.
            outer = np.clip((np.abs(t) - .72) / .12, 0, 1)
            step = np.clip(1 - near / wide, 0, 1) * outer
            long = reach * deep
            mid = mid + step ** 1.3 * long
            inward = np.where(near < wide, long * near / wide * .8, long * .8 * np.exp(-(near - wide) / 40)) * outer
            turn = np.where(gx - x0 - lo < hi - gx + x0, 1, -1)
            shift[:, 0] = nd.map_coordinates(inward * turn, [pts[:, 1], pts[:, 0]], order=1, mode='nearest')
    else:
        h = inflate(full)
        cap = p.get('cap')
        if cap: h = cap / k * np.tanh(h / (cap / k))
        if 'relief' in p: h = h + p['relief'](front, full, h, box)
        rr = p.get('r', .9)
        rf, rb = rr if isinstance(rr, tuple) else (rr, rr)
        mid = along(p.get('z', 0), gy) / k
        up, down = h * along(rf, gy), h * along(rb, gy)
    # O que está na frente no desenho também fica na frente em volume.
    push = np.zeros(full.shape)
    if front_z is not None:
        over = front_z[cut]
        need = np.where(vis, np.maximum(over + p.get('gap', 2) - mid - up, 0), 0)
        if p.get('exact') or p.get('rigid'):
            push[:] = np.percentile(need[vis], 92) if vis.any() else 0
        else:
            need = nd.maximum_filter(need, 7)
            w = nd.gaussian_filter(nd.binary_dilation(vis, iterations=2).astype(float), 4) + 1e-4
            push = nd.gaussian_filter(need, 2)
            wide = nd.gaussian_filter(need, 4) / w
            push = np.where(vis, np.maximum(push, 0), np.minimum(wide, need.max()))
        front_z[cut] = np.where(full, np.maximum(mid + up + push, over), over)
    take = lambda f: nd.map_coordinates(f, [pts[:, 1], pts[:, 0]], order=1, mode='nearest')
    m, u, d, q = take(mid), take(up), take(down), take(push)
    if 'wrap' not in p: shift = unroll(full, pts, (u + d) / 2, edges, 3 / k if p.get('exact') else 99)
    u[:edges] = d[:edges] = 0
    zf, zb = m + u + q, m - d
    if 'wrap' in p or p.get('exact') or p.get('rigid'): zb = zb + q
    else: zb[:edges] += q[:edges]
    n = len(pts)
    P = np.r_[np.c_[X, Y, zf], np.c_[X, Y, zb]].astype(float)
    # Vértices da borda pertencem às duas faces e recebem a mesma normal.
    t2 = P[tri]
    u, w = t2[:, 1, :2] - t2[:, 0, :2], t2[:, 2, :2] - t2[:, 0, :2]
    s = u[:, 0] * w[:, 1] - u[:, 1] * w[:, 0]
    f = np.where((s > 0)[:, None], tri, tri[:, ::-1])
    F = np.r_[f, f[:, ::-1] + n]
    if 'at' in p:                # do retrato para a folha
        P = P * k + [p['at'][0], p['at'][1], 0]
    side = np.c_[-P[:, 0], -P[:, 1], P[:, 2]][F[:len(f)]]
    if np.cross(side[:, 1] - side[:, 0], side[:, 2] - side[:, 0])[:, 2].sum() < 0: F = F[:, ::-1]
    if 'tilt' in p:              # gira a peça em volta de um ponto: (x,y,z), graus em Y
        o, ang = np.array(p['tilt'][0], float), np.radians(p['tilt'][1])
        q = P - o
        P = np.c_[q[:, 0] * np.cos(ang) + q[:, 2] * np.sin(ang), q[:, 1], -q[:, 0] * np.sin(ang) + q[:, 2] * np.cos(ang)] + o
    # Da imagem para o jogo: a direita do herói é +X, Y para cima e +Z é a frente.
    Q = np.c_[-P[:, 0], -P[:, 1], P[:, 2]]
    T = Q[F]
    g = np.cross(T[:, 1] - T[:, 0], T[:, 2] - T[:, 0])
    N = np.zeros_like(Q)
    for i in range(3): np.add.at(N, F[:, i], g)
    both = N[:edges] + N[n:n + edges]
    N[:edges] = N[n:n + edges] = both
    N /= np.linalg.norm(N, axis=1, keepdims=True) + 1e-12
    tp = np.clip(pts + shift, 0, [full.shape[1] - 1, full.shape[0] - 1])
    if 'ball' in p:              # luz lisa, sem ruído nas pontas do cabelo
        c = np.array(p['ball'], float) * [-1, -1, 1]
        N = (Q - c) / [1, 1.25, 1]
        N /= np.linalg.norm(N, axis=1, keepdims=True)
    uv = np.c_[tp, np.zeros(n)], np.c_[tp, np.ones(n)]
    return dict(joint=p['joint'], pos=Q, nrm=N, f=F, uv=np.r_[uv[0], uv[1]], front=front, back=back, k=k, glow=p.get('glow', 0), line=p.get('line', 0 if 'wrap' in p else 1), dense=p.get('dense', 1), shade=0 if 'ball' in p else 1)


def enlarge(img, s):
    h, w = img.shape[:2]
    big = cv2.resize(img, (int(np.ceil(w * s)), int(np.ceil(h * s))), interpolation=cv2.INTER_LANCZOS4 if s >= 1 else cv2.INTER_AREA)
    if s > 1.2: big = big + .55 * (big - cv2.GaussianBlur(big, (0, 0), s * .8))
    return big.clip(0, 255)


def pack(meshes):
    """Maior escala em que frente e costas de todas as peças cabem no atlas."""
    def attempt(s):
        jobs = []
        for i, m in enumerate(meshes):
            for j, key in enumerate(('front', 'back')):
                if j and m['back'] is m['front']: continue
                h, w = m[key].shape[:2]
                q = s * m['k'] * m['dense']
                jobs.append((int(np.ceil(h * q)) + 3, int(np.ceil(w * q)) + 3, i, j, q))
        jobs.sort(reverse=True)
        sky = np.zeros(ATLAS, int)
        spots = {}
        for h, w, i, j, q in jobs:
            if w > ATLAS: return None
            top = nd.maximum_filter1d(sky, w, origin=-(w // 2) if w % 2 else -(w // 2) + 0)[:ATLAS - w + 1] if w > 1 else sky
            top = np.array([sky[x:x + w].max() for x in range(0, ATLAS - w + 1, 4)])
            x = int(top.argmin()) * 4
            y = int(top.min())
            if y + h > ATLAS: return None
            sky[x:x + w] = y + h
            spots[i, j] = (x + 1, y + 1, q)
        return spots
    lo, hi = .8, 4.
    best = attempt(lo)
    for _ in range(7):
        mid = (lo + hi) / 2
        got = attempt(mid)
        if got: lo, best = mid, got
        else: hi = mid
    return best, lo


def build(name):
    import numpy as np
    spec = importlib.import_module(name)
    parts = spec.PARTS
    art = read(SHEET / spec.ART)
    here = [p for p in parts if 'poly' in p and 'src' not in p and 'fill' not in p]
    seg = segment(art, here)
    sh = shell(here, seg)
    got = {id(p): s for p, s in zip(here, seg)}
    for p, s in zip(here, seg):
        if 'wall' in p: got['coat'] = s[1]
    meshes = []
    depth = np.full(art.shape[:2], -1e3)
    for p in reversed(parts):
        if p.get('ghost'): continue
        if 'mesh' in p: meshes.append(p['mesh']())
        elif 'src' in p:
            src = read(p['src']) if not callable(p['src']) else p['src']()
            vis, full = segment(src, p['stack'])[p.get('index', 0)] if 'stack' in p else segment(src, [p])[0]
            if 'clean' in p:         # fundo do retrato que ficou dentro do contorno
                bad = nd.binary_dilation(nd.binary_opening(p['clean'](src) & full, iterations=1), iterations=2)
                lab, n = nd.label(nd.binary_opening(full & ~bad, iterations=2))
                full = nd.binary_fill_holes(lab == 1 + np.argmax(nd.sum(lab > 0, lab, range(1, n + 1))))
                vis = full & ~nd.binary_dilation(p['clean'](src), iterations=1)
            meshes.append(make(p, src, vis, full, sh))
        elif 'fill' in p:        # peça lisa que o desenho não mostra
            full = raster(p['poly'], art.shape)
            meshes.append(make(dict(p, back=('flat', p['fill'], p.get('paint', {})), both=1), art, full, full, sh))
        else:
            vis, full = got[id(p)]
            if full.sum() < 12: raise SystemExit(f'{name}: peça vazia {p.get("name")}')
            for hole in p.get('holes', []):
                cutout = raster(hole, art.shape); vis &= ~cutout; full &= ~cutout
            if 'coat' in got and p['joint'].startswith('leg'):      # a perna não atravessa o casaco
                full = vis | (full & nd.binary_erosion(got['coat'], iterations=6))
            if 'not_leg' in p: vis = vis & ~nd.binary_dilation(p['not_leg'](cv2.GaussianBlur(art, (0, 0), 1)), iterations=2)
            if p['joint'].startswith('leg'):        # restos de outras peças não mancham a perna
                lab, n = nd.label(vis)
                if n > 1:
                    size = nd.sum(vis, lab, range(1, n + 1)); vis = np.isin(lab, 1 + np.where(size > .25 * size.max())[0])
            meshes.append(make(p, art, vis, full, sh, None if p.get('free') else depth))
    spots, scale = pack(meshes)
    tex = np.zeros((ATLAS, ATLAS, 3), np.float32); used = np.zeros((ATLAS, ATLAS), bool)
    for (i, j), (x, y, q) in spots.items():
        big = enlarge(meshes[i]['back' if j else 'front'], q)
        big = big[:ATLAS - y, :ATLAS - x]
        tex[y:y + big.shape[0], x:x + big.shape[1]] = big; used[y:y + big.shape[0], x:x + big.shape[1]] = True
    idx = nd.distance_transform_edt(~used, return_distances=False, return_indices=True)
    tex = tex[idx[0], idx[1]]
    cv2.imwrite(str(OUT / f'h_{name}.png'), cv2.cvtColor(tex.astype(np.uint8), cv2.COLOR_RGB2BGR), [cv2.IMWRITE_PNG_COMPRESSION, 9])
    order = list(spec.JOINTS)
    floor, axis = spec.FLOOR, spec.AXIS
    place = lambda v: np.array([-(v[0] - axis), floor - v[1], v[2] if len(v) > 2 else 0]) * METRE
    world = {k: place(v[1]) for k, v in spec.JOINTS.items()}
    blob = io.BytesIO(); total = 0
    blob.write(struct.pack('<i', len(order)))
    for k in order:
        parent = spec.JOINTS[k][0]
        V, F, base = [], [], 0
        for i, m in enumerate(meshes):
            if m['joint'] != k: continue
            u = np.zeros((len(m['uv']), 2))
            for j in (0, 1):
                x, y, q = spots.get((i, j)) or spots[i, 0]
                on = m['uv'][:, 2] == j
                u[on] = (m['uv'][on, :2] + .5) * q + [x, y]
            u /= ATLAS; u[:, 1] = 1 - u[:, 1]
            pos = (m['pos'] + [axis, floor, 0]) * METRE - world[k]
            col = np.ones((len(pos), 4)); col[:, 3] = m['glow']; col[:, 0] = m['line']; col[:, 1] = m['shade']
            V.append(np.c_[pos, m['nrm'], col, u]); F.append(m['f'] + base); base += len(pos)
        V = np.concatenate(V) if V else np.zeros((0, 12)); F = np.concatenate(F) if F else np.zeros((0, 3), int)
        assert len(V) < 65536, k
        b = k.encode()
        blob.write(bytes([len(b)]) + b + struct.pack('<i', order.index(parent) if parent else -1))
        blob.write((world[k] - (world[parent] if parent else 0)).astype('<f4').tobytes())
        blob.write(struct.pack('<ii', len(V), F.size) + V.astype('<f4').tobytes() + F.astype('<u2').tobytes())
        total += len(F)
    (OUT / f'{name}.bytes').write_bytes(blob.getvalue())
    print(f'{name}: {total} triângulos, {scale:.2f} texels por pixel, {len(blob.getvalue()) // 1024} KB', flush=True)


def overlay(name, out):
    """Desenha os polígonos e o recorte obtido, para conferir a definição."""
    spec = importlib.import_module(name)
    art = read(SHEET / spec.ART); parts = [p for p in spec.PARTS if 'poly' in p and 'src' not in p and 'fill' not in p]
    seg = segment(art, parts)
    xy = np.concatenate([np.array(p['poly'], float) for p in parts])
    x0, y0 = np.maximum(xy.min(0).astype(int) - 12, 0); x1, y1 = xy.max(0).astype(int) + 12
    z = 3
    big = cv2.resize(art[y0:y1, x0:x1], None, fx=z, fy=z, interpolation=cv2.INTER_CUBIC).clip(0, 255).astype(np.uint8).copy()
    side = np.full_like(big, 255)
    rng = np.random.default_rng(4)
    for p, (vis, full) in zip(parts, seg):
        c = tuple(int(v) for v in rng.integers(40, 256, 3))
        m = cv2.resize(vis[y0:y1, x0:x1].astype(np.uint8), None, fx=z, fy=z, interpolation=cv2.INTER_NEAREST) > 0
        side[m] = big[m] * .75 + np.array(c) * .25
        cv2.drawContours(side, cv2.findContours(m.astype(np.uint8), cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_NONE)[0], -1, c, 2)
    cv2.imwrite(out, cv2.cvtColor(side, cv2.COLOR_RGB2BGR))


if __name__ == '__main__':
    if sys.argv[1:2] == ['ver']: overlay(sys.argv[2], sys.argv[3]); sys.exit()
    names = sys.argv[1:] or [f'{g}_{c}' for g in 'mf' for c in ('tank', 'warrior', 'archer', 'support', 'mage')]
    if len(names) > 1:
        from multiprocessing import Pool
        with Pool() as pool: pool.map(build, names, 1)
    else: build(names[0])
