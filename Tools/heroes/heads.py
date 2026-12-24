"""Cabeças: o retrato do prólogo traz os mesmos rostos em maior resolução."""
from pathlib import Path
import numpy as np
from scipy import ndimage as nd

FACE = Path(__file__).resolve().parents[2] / 'Unity/Assets/Resources/Moradores.png'


def silver(img):
    r, g, b = img[..., 0], img[..., 1], img[..., 2]
    return (r - b < 34) & (r > 78)


def brown(img):
    return img.mean(-1) < 125


def lift(hair, high, nose, chin):
    """Franja acima da pele, nariz, queixo e a concavidade dos olhos."""
    def f(img, full, h, origin):
        a = nd.binary_opening(hair(img) & full, iterations=1).astype(np.float32)
        yy, xx = np.mgrid[0:full.shape[0], 0:full.shape[1]].astype(float)
        bump = lambda c, sx, sy, k: k * np.exp(-((xx + origin[0] - c[0]) / sx) ** 2 - ((yy + origin[1] - c[1]) / sy) ** 2)
        out = high * nd.gaussian_filter(a, 1.6) * np.clip(h / 14, 0, 1)
        out = out + bump(nose, 9, 13, 11) + bump((nose[0], nose[1] - 22), 7, 20, 5) + bump(chin, 24, 14, 12) - bump((nose[0], nose[1] - 40), 60, 14, 5)
        return out
    return f


MAN = [(420, 333), (396, 319), (376, 305), (367, 290), (352, 287), (342, 274), (331, 270), (318, 271), (322, 264), (296, 264), (309, 252), (316, 234), (300, 233), (284, 224),
       (305, 221), (310, 205), (318, 182), (298, 171), (294, 163), (312, 168), (326, 160), (345, 137), (356, 127), (338, 125), (330, 116),
       (345, 121), (372, 116), (395, 105), (415, 104), (434, 112), (426, 96), (410, 91), (392, 91), (372, 98), (376, 92), (395, 85), (415, 83), (440, 91), (452, 107), (457, 121), (478, 122), (500, 137),
       (515, 157), (533, 162), (532, 168), (514, 171), (520, 186), (535, 200), (547, 198), (541, 204), (525, 206), (535, 230), (552, 231), (545, 238),
       (521, 243), (520, 258), (508, 262), (498, 276), (483, 282), (470, 302), (456, 319), (441, 332)]
WOMAN = [(1285, 381), (1262, 370), (1236, 354), (1233, 380), (1243, 410), (1244, 416), (1225, 400), (1212, 370), (1211, 338), (1196, 328), (1190, 312), (1188, 296), (1166, 298), (1160, 280),
         (1170, 283), (1168, 262), (1176, 244), (1182, 220), (1200, 190), (1235, 168), (1275, 160), (1310, 163), (1345, 185), (1370, 215), (1385, 255), (1393, 288), (1388, 310), (1370, 332), (1352, 330),
         (1356, 362), (1345, 388), (1322, 401), (1318, 398), (1340, 380), (1344, 355), (1341, 335), (1336, 342), (1318, 366), (1300, 378)]
BOW = [(1173, 215), (1176, 200), (1184, 194), (1184, 178), (1198, 171), (1212, 160), (1216, 150), (1232, 151), (1245, 142), (1262, 144), (1280, 149), (1296, 148), (1309, 156), (1306, 163), (1275, 163), (1235, 172), (1205, 192), (1186, 218), (1180, 224)]
TAIL = [(1290, 147), (1296, 130), (1288, 116), (1270, 103), (1240, 97), (1215, 100), (1185, 115), (1165, 135), (1140, 155), (1115, 185), (1100, 215), (1085, 262), (1070, 285), (1050, 305), (1028, 312),
        (1020, 296), (1015, 305), (1025, 322), (1050, 330), (1080, 322), (1062, 355), (1070, 390), (1030, 425), (1000, 455), (992, 490), (1003, 530), (990, 560), (1005, 590), (1030, 612), (1062, 616), (1045, 590), (1052, 580), (1075, 640), (1062, 675), (1020, 672), (1040, 690),
        (1060, 694), (1035, 706), (1062, 716), (1092, 690), (1100, 640), (1096, 575), (1110, 545), (1092, 500), (1110, 440), (1125, 400), (1150, 350), (1175, 330), (1190, 318), (1195, 300), (1165, 296), (1190, 215), (1215, 175), (1250, 155)]


def strand(tones):
    """Três mechas pintadas: raiz escura, brilho no meio, fios e contorno."""
    dark, mid, light, shine = tones
    h, w = 150, 40
    out = []
    rng = np.random.default_rng(7)
    v, u = np.mgrid[0:h, 0:w] / [[[h - 1]], [[w - 1]]]
    for i in range(3):
        c = mid + (light - mid) * np.clip(1.15 - np.abs(u - .42) * 2.4, 0, 1)[..., None]
        for x in rng.uniform(.12, .88, 5):          # fios
            line = np.exp(-((u - x - .06 * np.sin(v * 5 + x * 9)) / .022) ** 2) * np.clip(np.sin(np.pi * v), 0, 1)
            c = c + (dark - c) * (.38 * line)[..., None]
        band = np.exp(-((v - .36 - .05 * np.sin(u * 7 + i)) / .06) ** 2) * (np.abs(u - .45) < .3)
        c = c + (shine - c) * (.7 * nd.gaussian_filter(band, 1.5))[..., None]
        c = c + (dark - c) * (.75 * np.clip(1 - v / .22, 0, 1))[..., None]
        c = c + (dark - c) * (.55 * np.clip((np.abs(u - .5) - .36) / .14, 0, 1))[..., None]
        out.append(c)
    skull = np.ones((h, 8, 3)) * (dark * .55 + mid * .45)
    return np.concatenate(out + [skull], 1).astype(np.float32)


def ear(name, at, side):
    """Orelha simples: uma concha de pele com a dobra interna mais escura."""
    def mesh():
        a, b = np.meshgrid(np.linspace(0, np.pi, 9), np.linspace(0, 2 * np.pi, 15), indexing='ij')
        d = np.stack([np.cos(a) * side, np.sin(a) * np.cos(b), np.sin(a) * np.sin(b)], -1).reshape(-1, 3)
        p = d * [3.2, 8.6, 5.4]; p[:, 2] += p[:, 1] * -.12; p[:, 0] -= side * .06 * p[:, 2]
        p[:, 1] = np.where(p[:, 1] > 0, p[:, 1] * .95, p[:, 1])
        Q = (p + at) * [-1, -1, 1]; N = d / [3.2, 8.6, 5.4]; N = N / np.linalg.norm(N, axis=1, keepdims=True) * [-1, -1, 1]
        f = np.array([(i * 15 + j, i * 15 + j + 1, i * 15 + 15 + j, i * 15 + j + 1, i * 15 + 16 + j, i * 15 + 15 + j) for i in range(8) for j in range(14)]).reshape(-1, 3)
        t = Q[f]; g = np.cross(t[:, 1] - t[:, 0], t[:, 2] - t[:, 0]); bad = (g * N[f].sum(1)).sum(1) < 0
        f[bad] = f[bad][:, ::-1]; f = f[np.linalg.norm(g, axis=1) > 1e-6]
        v, u = np.mgrid[-1:1:60j, -1:1:40j]
        r = np.hypot(u, v); inner = np.hypot(u * 1.5 - .15, v * 1.35 + .05)
        img = np.ones((60, 40, 3)) * (247, 209, 186)
        k = nd.gaussian_filter((inner < .8).astype(float), 1.2)[..., None]; img = img * (1 - k) + np.array((216, 150, 128)) * k
        k = nd.gaussian_filter((np.hypot(u * 2 - .5, v * 1.9 - .1) < .75).astype(float), 1.2)[..., None]; img = img * (1 - k) + np.array((240, 192, 168)) * k
        k = np.clip((r - .88) / .1, 0, 1)[..., None]; img = (img * (1 - k) + np.array((206, 140, 118)) * k).astype(np.float32)
        return dict(joint='head', pos=Q, nrm=N, f=f, uv=np.c_[(d[:, 2] + 1) / 2 * 38, (d[:, 1] + 1) / 2 * 58, np.zeros(len(d))], front=img, back=img, k=.3, glow=0, line=.5, dense=1, shade=0)
    return dict(name=name, joint='head', mesh=mesh)


def unit(v): return np.array(v, float) / np.linalg.norm(v)


def locks(name, joint, center, size, rows, tones, crown, skull=.95, face=.30):
    """Cabelo em mechas 3D sobre o crânio: dá silhueta de perfil e de costas.

    Cada fileira traz (altura final, lateral máxima, quantas, início, largura, levante na ponta, base).
    Direções: x para a direita do desenho, y para baixo, z para a frente."""
    def mesh():
        c, R = np.array(center, float), np.array(size, float)
        rng = np.random.default_rng(3)
        P, N, F, T = [], [], [], []
        def add(p, n, f, t):
            F.append(np.array(f) + sum(map(len, P))); P.append(p); N.append(n); T.append(t)
        # Crânio escuro por baixo das mechas; a frente dele fica achatada.
        a, b = np.meshgrid(np.linspace(0, np.pi, 13), np.linspace(0, 2 * np.pi, 25), indexing='ij')
        d = np.stack([np.sin(a) * np.sin(b), -np.cos(a), np.sin(a) * np.cos(b)], -1).reshape(-1, 3)
        p = c + d * R * skull; p[:, 2] = np.minimum(p[:, 2], c[2] + R[2] * .1)
        q = [(i * 25 + j, i * 25 + j + 1, i * 25 + 25 + j, i * 25 + j + 1, i * 25 + 26 + j, i * 25 + 25 + j) for i in range(12) for j in range(24)]
        add(p, d, np.array(q).reshape(-1, 3), np.tile([124., 70.], (len(p), 1)))
        for low, wide, count, start, width, lift, base in rows:
            for i in range(count):
                az = np.pi + np.radians(wide) * ((i + .5) / count * 2 - 1) + rng.uniform(-.05, .05)
                e = low + rng.uniform(-.07, .07)
                end = unit([np.sin(az) * np.sqrt(1 - e * e), e, np.cos(az) * np.sqrt(1 - e * e)])
                top = unit(crown)
                om = np.arccos(np.clip(top @ end, -1, 1))
                s = np.linspace(0, 1, 9); g = start + (1 - start) * s
                path = (np.sin((1 - g) * om)[:, None] * top + np.sin(g * om)[:, None] * end) / np.sin(om)
                side = unit(np.cross(top, end)); path = path + side * (.16 * np.sin(s * np.pi) * rng.choice([-1, 1]) )[:, None]
                path /= np.linalg.norm(path, axis=1, keepdims=True)
                k = 1 + (base + lift * s ** 2.6 + 1.5 * np.sin(np.pi * s)) / R.mean()
                line = c + path * R * k[:, None]
                t = np.gradient(line, axis=0); t /= np.linalg.norm(t, axis=1, keepdims=True)
                b = np.cross(t, path); b /= np.linalg.norm(b, axis=1, keepdims=True)
                n = np.cross(b, t)
                n *= np.sign((n * path).sum(1))[:, None]
                w = width * np.interp(s, [0, .3, .6, .85, 1], [.62, 1, .86, .42, .02]) * rng.uniform(.9, 1.1)
                u = np.array([-1, -.55, 0, .55, 1]); hgt = np.array([0, .75, 1, .75, 0])
                over = line[:, None] + b[:, None] * (u[:, None] * w[:, None, None] / 2) + n[:, None] * (hgt[:, None] * w[:, None, None] * .3)
                under = line[:, None] + b[:, None] * (u[:, None] * w[:, None, None] / 2) - n[:, None] * (hgt[:, None] * w[:, None, None] * .06)
                on = n[:, None] * (hgt[:, None] + .25) + b[:, None] * u[:, None]
                un = -n[:, None] * (hgt[:, None] + .1) + b[:, None] * u[:, None]
                v = int(rng.integers(3)) * 40
                tex = np.stack(np.meshgrid(s * 148, v + 1.5 + (u + 1) / 2 * 36, indexing='ij')[::-1], -1).reshape(-1, 2)
                grid = [(i * 5 + j, i * 5 + j + 1, i * 5 + 5 + j, i * 5 + j + 1, i * 5 + 6 + j, i * 5 + 5 + j) for i in range(8) for j in range(4)]
                grid = np.array(grid).reshape(-1, 3)
                for p, m in ((over, on), (under, un)): add(p.reshape(-1, 3), m.reshape(-1, 3), grid, tex)
        flip = np.array([-1, -1, 1.])
        Q, M, T2, F2 = np.concatenate(P) * flip, np.concatenate(N) * flip, np.concatenate(T), np.concatenate(F)
        M = M / (np.linalg.norm(M, axis=1, keepdims=True) + 1e-9)
        tri = Q[F2]; g = np.cross(tri[:, 1] - tri[:, 0], tri[:, 2] - tri[:, 0])
        bad = (g * M[F2].sum(1)).sum(1) < 0
        F2[bad] = F2[bad][:, ::-1]
        F2 = F2[np.linalg.norm(g, axis=1) > 1e-6]
        img = strand([np.array(x, np.float32) for x in tones])
        return dict(joint=joint, pos=Q, nrm=M, f=F2, uv=np.c_[T2, np.zeros(len(T2))], front=img, back=img, k=.4, glow=0, line=.7, dense=1, shade=0)
    return dict(name=name, joint=joint, mesh=mesh)


SILVER = (152, 142, 158), (206, 198, 209), (229, 222, 229), (250, 247, 250)
BROWN = (52, 33, 32), (86, 57, 50), (116, 79, 66), (168, 124, 104)
HEAD = [(0, 0), (-19, -9), (-37, -21), (-52, -37), (-49, -67), (-22, -89), (8, -92), (31, -72), (39, -37), (21, -17), (13, -5)]


def part(name, joint, poly, **k): return dict(name=name, joint=joint, poly=poly, **k)


def man(chin, z=2):
    k = .347
    lock = (318, 122, 404, 236)
    base = dict(joint='head', src=FACE, size=k, at=(chin[0] - 437 * k, chin[1] - 343 * k), trim=3.4, exact=1, fine=1)
    return [dict(base, name='head', poly=MAN, r=(.95, .3), cap=45, ball=(chin[0], chin[1] - 45, -6), z=z, step=3.6, dense=1.25, line=.6, back=('hair', silver, 432, lock, .2), relief=lift(silver, 7, (437, 280), (435, 330))),
            locks('hair', 'head', (chin[0] - 4, chin[1] - 45, z - 6), (32, 33, 35), [
                (.84, 88, 9, .55, 12, 3, 0), (.6, 106, 13, .5, 13, 4, .5), (.3, 116, 13, .42, 15, 6, 1), (-.04, 122, 12, .28, 17, 7, 1.5), (-.4, 124, 10, .1, 18, 5, 2), (-.72, 125, 8, .02, 16, 2, 2.5)],
                SILVER, (.05, -.95, -.25)),
            ear('ear_r', (chin[0] - 30, chin[1] - 29, z - 5), -1), ear('ear_l', (chin[0] + 20, chin[1] - 30, z - 5), 1),
            part('mask', 'head', [(chin[0] + x, chin[1] + y) for x, y in HEAD], ghost=1)]


LEAVES = [(-40, -73), (-39, -88), (-34, -86), (-27, -93), (-20, -88), (-13, -91), (-6, -97), (-3, -86), (-10, -83), (-23, -81), (-33, -75), (-40, -70), (-41, -63), (-47, -61), (-47, -70)]


def woman(chin, z=2, leaf=0):
    k, at = .38, (chin[0] - 1285 * .38, chin[1] - 381 * .38)
    stack = [dict(poly=WOMAN, exact=1), dict(poly=TAIL, exact=1)]
    base = dict(src=FACE, size=k, at=at, trim=2, exact=1, fine=1, stack=stack)
    hand = lambda poly: [(x * k + at[0], y * k + at[1]) for x, y in poly]
    off = lambda poly: [(chin[0] + x + leaf, chin[1] + y) for x, y in poly]
    return [part('leaves', 'head', off(LEAVES), exact=1, tone=(196, 178, 84), r=.9, cap=5, z=-3, step=3.5, fine=1, trim=.6, dense=1.2, free=1),
            dict(base, name='head', joint='head', index=0, poly=WOMAN, clean=lambda i: i[..., 2] > i[..., 0] + 6, r=(.9, .3), cap=44, ball=(chin[0], chin[1] - 45, -6), z=z, step=3.6, dense=1.2, line=.6, back=('flat', BROWN[1]), relief=lift(brown, 6, (1298, 322), (1284, 368))),
            locks('hair', 'head', (chin[0] - 2, chin[1] - 45, z - 6), (34, 36, 35), [
                (.62, 82, 10, .1, 15, 0, 0), (.3, 104, 11, .08, 16, 0, .6), (-.05, 116, 10, .05, 17, 0, 1.2), (-.45, 118, 8, .03, 16, 0, 1.8)],
                BROWN, (-.5, -.8, -.3)),
            ear('ear_r', (chin[0] - 29, chin[1] - 27, z - 5), -1), ear('ear_l', (chin[0] + 25, chin[1] - 27, z - 5), 1),
            dict(base, name='tail', joint='tail', index=1, poly=TAIL, clean=lambda i: (i[..., 2] > i[..., 0] - 4) | (i[..., 1] > i[..., 0] - 6), tone=BROWN[1], r=1.35, cap=17, z=-20, step=5, dense=.8),
            part('mask', 'head', hand(WOMAN), ghost=1), part('mask', 'tail', hand(TAIL), ghost=1)]


def rig(waist, neck, arm_r, elbow_r, arm_l, elbow_l, hip_r, knee_r, hip_l, knee_l, **extra):
    """Articulações em pixels da folha. A direita do herói fica à esquerda do desenho."""
    x, y = waist
    j = {'body': (None, waist), 'head': ('body', neck), 'cloth': ('body', (x, y - 15)),
         'flap_r': ('body', (x - 28, y - 5)), 'flap_l': ('body', (x + 28, y - 5)), 'flap_c': ('body', (x, y - 5)),
         'arm_r': ('body', arm_r), 'elbow_r': ('arm_r', elbow_r), 'arm_l': ('body', arm_l), 'elbow_l': ('arm_l', elbow_l),
         'leg_r': (None, hip_r), 'knee_r': ('leg_r', knee_r), 'leg_l': (None, hip_l), 'knee_l': ('leg_l', knee_l)}
    if 'tail' in extra: extra['tail'] = ('head', extra['tail'])
    j.update(extra)
    return j


FOOT = dict(r=([(690, 1), (745, 1.8)], 1), z=[(690, 0), (750, 8)])


def zoom(x0, y0):
    """Polígonos medidos em uma ampliação de 3x que começa em (x0, y0) da folha."""
    def p(name, joint, poly, **k): return part(name, joint, [(x / 3 + x0, y / 3 + y0) for x, y in poly], **k)
    return p


def bust(x, y, w=13, k=5):
    """Leve volume do peito, sob a roupa, para o perfil não ficar reto."""
    def f(img, full, h, origin):
        yy, xx = np.mgrid[0:full.shape[0], 0:full.shape[1]].astype(float)
        return k * sum(np.exp(-((xx + origin[0] - x - s) / w) ** 2 - ((yy + origin[1] - y) / w) ** 2) for s in (-w, w))
    return f


def cloth(img):
    """Tecido verde ou azul que aparece por trás de uma perna de pele ou calça clara."""
    return (img[..., 1] > img[..., 0] - 2) | (img[..., 2] > img[..., 0] + 2)
