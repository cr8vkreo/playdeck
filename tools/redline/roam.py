# The free roam: an island to drive on, not a road with things beside it. roam.py OUT/ (the game's world folder)
# Everything here is told as d (metres to the right on the map) and s (metres up the map). In the game that is x = -d, z = s.
import sys, math, json, zlib, base64, numpy as np
from scipy.interpolate import CubicSpline, PchipInterpolator
from scipy.ndimage import gaussian_filter, gaussian_filter1d, map_coordinates, distance_transform_edt
from scipy.spatial import cKDTree
from PIL import Image, ImageDraw
import shapes as S, props
from shapes import Form
from props import slab, hip, windows, lattice
HALF, LEN, FINE = 480, 2560, 2                      # half as wide, how long, metres between two heights
W, H = 2 * HALF // FINE + 1, LEN // FINE + 1
D, SS = np.meshgrid(np.linspace(-HALF, HALF, W), np.linspace(0, LEN, H))
rng = np.random.default_rng(11)
def smooth(a, b, v): t = np.clip((v - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)
def noise(cell, seed, shape=None, step=FINE):
    shape = shape or (H, W); r = np.random.default_rng(seed); g = r.normal(size=(int(shape[0] * step / cell) + 7, int(shape[1] * step / cell) + 7)); yy, xx = np.mgrid[0:shape[0], 0:shape[1]] * step / cell + 2; return map_coordinates(g, [yy, xx], order=3)
def fbm(cell, seed, o=4, **k): return sum(noise(max(cell / 2 ** i, 4.0), seed + i, **k) * 0.5 ** i for i in range(o)) / 1.6
def box(d0, d1, s0, s1, soft):              # 1 inside, falling to 0 over soft metres outside
    q = np.hypot(np.maximum(np.maximum(d0 - D, D - d1), 0), np.maximum(np.maximum(s0 - SS, SS - s1), 0)); return 1 - smooth(0, soft, q)
def disc(d, s, r, soft): return 1 - smooth(r, r + soft, np.hypot(D - d, SS - s))
# ---- things that only stand here
P = {}
def prop(hard=40.0, ao=True, far=4.0):
    def w(f): P[f.__name__] = (f, hard, ao, far); return f
    return w
def circle(r, y, n=18): a = np.linspace(0, 2 * math.pi, n + 1)[:-1]; return np.stack([np.cos(a) * r, np.full(n, y), np.sin(a) * r], 1)
@prop(45, False)
def cone(): f = Form(); f.box((0, 0.02, 0), (0.42, 0.04, 0.42), "1c1d20"); [f.solid([circle(a, y, 10), circle(b, z, 10)], c, g) for a, b, y, z, c, g in ((0.155, 0.115, 0.04, 0.24, "ff5a12", 0.10), (0.115, 0.085, 0.24, 0.42, "f6f4ee", 0.10), (0.085, 0.030, 0.42, 0.72, "ff5a12", 0.10))]; return f
@prop(45)
def stackt(): f = Form(); [f.solid([circle(r, y + h, 12) for h, r in ((0, 0.34), (0.06, 0.41), (0.20, 0.41), (0.26, 0.34))], c) for y, c in ((0, "1b1c20"), (0.26, "1b1c20"), (0.52, "e4e6e8"), (0.78, "c01818"))]; return f
@prop(35, True, 6)
def hangar():        # 34 along the front (z), 26 deep, open towards -x
    f = Form(); n = 15; a = np.linspace(0, math.pi, n); arch = lambda r, k: np.stack([np.cos(a) * 17 * r, 5.0 + np.sin(a) * 6.5 * r], 1)
    out, inn = arch(1.0, 0), arch(0.965, 0); ring = np.concatenate([[[17, 0]], out, [[-17, 0]], [[-16.4, 0]], inn[::-1], [[16.4, 0]]])
    for i in range(6): x0, x1 = -13 + i * 26 / 6, -13 + (i + 1) * 26 / 6; f.solid([[[x, y, z] for z, y in ring] for x in (x0, x1 - 0.05)], "c9cdd0" if i % 2 else "b9bec3")
    f.solid([[[x, y, z] for z, y in np.concatenate([[[17, 0]], out, [[-17, 0]]])] for x in (12.7, 13.0)], "aab0b5"); slab(f, -12.9, -12.5, 0, 8.6, -16.4, -10.6, "8c3a2c"); slab(f, -12.9, -12.5, 0, 8.6, 10.6, 16.4, "8c3a2c"); slab(f, -13.25, -12.95, 9.2, 10.4, -7, 7, "e8e4da"); [slab(f, 12.2, 12.6, 4.5, 6.2, z - 1.4, z + 1.4, "ffe9c0", 0.5) for z in (-9, -3, 3, 9)]; [slab(f, x - 0.2, x + 0.2, 10.6, 10.75, -6, 6, "fff1d0", 0.9) for x in (-6, 2, 9)]; return f
@prop(35, True, 5)
def ctower():        # who watches the runway
    f = Form(); slab(f, -5, 5, 0, 4, -8, 8, "d9d2c4"); slab(f, -5.3, 5.3, 4, 4.4, -8.3, 8.3, "8f949a"); windows(f, ("x", -1), -5, (-6, -3.6, 3.6, 6), (1.6,)); f.solid([circle(2.6, 4, 8), circle(2.3, 17, 8), circle(3.9, 18.6, 8)], "e4ddd0"); f.solid([circle(3.9, 18.6, 8), circle(4.7, 21.6, 8)], "17242c"); f.solid([circle(4.9, 21.6, 8), circle(4.9, 22.1, 8), circle(1.0, 22.9, 8)], "b8392a"); f.tube([[0, 22.8, 0], [0, 28, 0]], 0.08, "d8dcdf", 5); f.box((0, 28.1, 0), (0.35, 0.35, 0.35), "ff2a1c", 1.0); [f.tube([[math.cos(a) * 3.9, 18.6, math.sin(a) * 3.9], [math.cos(a) * 4.75, 21.7, math.sin(a) * 4.75]], 0.10, "e8e4da", 4) for a in np.linspace(0, 2 * math.pi, 9)[:-1]]; return f
def house(f, w, l, h, wall, roof, floors, shutter, shop=None):
    slab(f, -w, w, -2, h, -l, l, wall); slab(f, -w - 0.12, w + 0.12, h - 0.35, h - 0.1, -l - 0.12, l + 0.12, "efe8da"); hip(f, -w, w, -l, l, h, 1.7, roof)
    zs = np.arange(-l + 1.7, l - 1.0, 2.6); ys = [1.7 + 3.0 * k for k in range(floors)]; up = ys[1:] if shop else ys
    for s in (-1, 1): windows(f, ("x", s), s * w, zs, up, shutter=shutter)
    xs = np.arange(-w + 1.8, w - 1.2, 2.8)
    for s in (-1, 1): windows(f, ("z", s), s * l, xs, up, shutter=shutter)
    if shop: slab(f, -w - 0.06, -w, 0.35, 2.5, -l + 0.7, l - 0.7, "ffdfa6", 0.55); [slab(f, -w - 0.12, -w, 0, 2.6, z - 0.12, z + 0.12, "3a2c24") for z in np.linspace(-l + 0.7, l - 0.7, 5)]; f.solid([[[-w - 1.5, 2.62, z], [-w, 3.15, z], [-w, 3.25, z], [-w - 1.5, 2.72, z]] for z in (-l + 0.5, l - 0.5)], shop)
@prop(35, True, 5)
def row1(): f = Form(); house(f, 5.5, 9.0, 6.4, "e9dcc4", "b05a3a", 2, "3d6a78", "a8322a"); return f
@prop(35, True, 5)
def row2(): f = Form(); house(f, 5.5, 7.0, 9.4, "e2c7a2", "a34f35", 3, "5b7a4c", "2f5f73"); return f
@prop(35, True, 5)
def row3(): f = Form(); house(f, 5.5, 8.0, 9.4, "ece6da", "8e4a38", 3, "31506b"); slab(f, -6.6, -5.5, 5.8, 5.95, -4, 4, "d6cbb8"); [f.tube([[-6.5, 5.95, z], [-6.5, 6.9, z]], 0.04, "2a2c30", 4) for z in np.arange(-4, 4.1, 0.6)]; f.tube([[-6.5, 6.9, -4], [-6.5, 6.9, 4]], 0.05, "2a2c30", 4); return f
@prop(35, True, 5)
def belfry(): f = Form(); slab(f, -3, 3, -2, 17, -3, 3, "e8d9bd"); slab(f, -3.3, 3.3, 11.6, 12.0, -3.3, 3.3, "f3ecdd"); slab(f, -3.3, 3.3, 17, 17.5, -3.3, 3.3, "f3ecdd"); [slab(f, *q, "1e2226") for q in ((-3.05, 3.05, 13, 16, -1, 1), (-1, 1, 13, 16, -3.05, 3.05))]; [slab(f, *q, "fff0c8", 0.6) for q in ((-3.1, 3.1, 9.1, 11.1, -1, 1), (-1, 1, 9.1, 11.1, -3.1, 3.1))]; f.solid([[[-3.4, 17.5, -3.4], [3.4, 17.5, -3.4], [3.4, 17.5, 3.4], [-3.4, 17.5, 3.4]], [[-0.1, 22.5, -0.1], [0.1, 22.5, -0.1], [0.1, 22.5, 0.1], [-0.1, 22.5, 0.1]]], "a34f35"); return f
@prop(35, False)
def fount(): f = Form(); f.solid([circle(5.2, 0, 24), circle(5.2, 0.75, 24), circle(4.7, 0.75, 24), circle(4.7, 0.45, 24)], "d8cdb8"); f.solid([circle(4.7, 0.46, 24), circle(0.1, 0.5, 24)], "4b8ea0", 0.15); f.solid([circle(0.8, 0.4, 12), circle(0.5, 2.2, 12), circle(2.0, 2.7, 12), circle(1.7, 2.9, 12), circle(0.3, 2.8, 12), circle(0.2, 4.2, 12)], "e2d8c5"); return f
@prop(45, False)
def turbine(): f = Form(); f.solid([circle(1.5, -2, 14), circle(0.8, 42, 14)], "eef0f0"); f.box((0.9, 42.7, 0), (4.6, 1.7, 1.7), "e4e7e8"); return f
@prop(45, False)
def blades():        # three of them round the origin, turning about x
    f = Form(); f.solid([[[x, math.cos(a) * r, math.sin(a) * r] for a in np.linspace(0, 6.283, 11)[:-1]] for x, r in ((0.6, 1.0), (-0.5, 0.95), (-1.5, 0.25))], "e4e7e8")
    for k in range(3): a = k * 2 * math.pi / 3; u, v = np.array([0, math.cos(a), math.sin(a)]), np.array([0, -math.sin(a), math.cos(a)]); f.solid([[u * r + v * (-w * 0.3) + [t, 0, 0], u * r + v * w * 0.7, u * r + v * w * 0.7 - [0.06, 0, 0], u * r + v * (-w * 0.3) - [t, 0, 0]] for r, w, t in ((0.8, 1.1, 0.4), (4, 2.0, 0.28), (14, 1.2, 0.14), (21, 0.35, 0.04))], "f2f4f4")
    return f
@prop(35, True, 5)
def dome(): f = Form(); f.solid([circle(7.5, -3, 24), circle(7.5, 5.2, 24)], "e6e0d3"); f.solid([circle(7.9, 5.2, 24), circle(7.9, 5.8, 24)], "8f949a"); f.solid([circle(7.4 * math.cos(t), 5.8 + 7.0 * math.sin(t), 24) for t in np.linspace(0, 1.5, 8)], "f0f2f3"); f.solid([[[-7.6 * math.cos(t), 5.9 + 7.15 * math.sin(t), z] for z in (-1.1, 1.1)] + [[-6.9 * math.cos(t), 5.7 + 6.5 * math.sin(t), z] for z in (1.1, -1.1)] for t in np.linspace(0.05, 1.45, 8)], "20262c"); slab(f, -10.5, -7, -2, 3.2, -2.2, 2.2, "d8d0c0"); slab(f, -10.6, -10.5, 0, 2.4, -0.9, 0.9, "ffdfa6", 0.5); return f
@prop(45, False)
def stand(): f = Form(); [f.tube([[x, 0, z * 9], [x * 0.35, 22, 0]], 0.45, "e9ecee", 7) for x in (-3.4, 3.4) for z in (-1, 1)]; f.tube([[-1.6, 22, 0], [1.6, 22, 0]], 0.7, "c8331f", 10); slab(f, -4.5, 4.5, -1, 0.7, -5, 5, "6d7076"); slab(f, -4.4, -3.2, 0.7, 3.2, 5.6, 8, "c8331f"); return f
@prop(45, False)
def rim():           # the big wheel by the harbour: turns about x, cabins hang in it
    f = Form(); n = 24; a = np.linspace(0, 2 * math.pi, n + 1); at = lambda x, r, t: [x, math.cos(t) * r, math.sin(t) * r]
    for x in (-1.1, 1.1):
        for r, w, c in ((18.5, 0.20, "f0f2f3"), (15.5, 0.13, "f0f2f3")): f.tube([at(x, r, t) for t in a], w, c, 5)
        for t in a[:-1:2]: f.tube([at(x * 0.6, 0.6, t), at(x, 18.5, t)], 0.08, "dfe3e6", 4)
    for i, t in enumerate(a[:-1]): f.tube([at(-1.1, 18.5, t), at(1.1, 18.5, t)], 0.09, "dfe3e6", 4); f.box(at(-1.25, 18.5, t), (0.18, 0.42, 0.42), ["ffd27a", "ff7a5a"][i % 2], 1.0)
    return f
@prop(45, False)
def cabin(): f = Form(); f.solid([circle(1.15, -2.5, 10), circle(1.25, -1.6, 10)], "ffffff"); f.solid([circle(1.2, -1.6, 10), circle(1.15, -0.6, 10)], "1c2a34"); f.solid([circle(1.3, -0.6, 10), circle(0.2, -0.1, 10)], "ffffff"); return f
@prop(40)
def flood(): f = Form(); f.tube([[0, 0, 0], [0, 17, 0]], [0.28, 0.16], "8d9398", 8); f.box((0, 17.3, 0), (0.5, 1.6, 4.2), "3a3f45"); [f.box((-0.28, 17.3 + y, z), (0.08, 0.6, 0.8), "fff3d6", 0.8) for y in (-0.38, 0.38) for z in (-1.5, -0.5, 0.5, 1.5)]; f.box((0, 0.5, 0), (0.9, 1.0, 0.9), "b9b4a8"); return f
@prop(40)
def camera(): f = Form(); f.tube([[0, 0, 0], [0, 2.2, 0]], 0.09, "4a4f55", 6); f.box((0, 2.5, 0), (0.5, 0.7, 0.45), "d8dce0"); f.box((-0.27, 2.55, 0), (0.05, 0.3, 0.28), "11161b"); f.box((0, 2.95, 0), (0.12, 0.16, 0.12), "ff5a30", 1.0); return f
def all_parts():
    for n, (f, hard, ao, far) in P.items(): yield n, f().get(), hard, ao, far
# ---- the lie of the land, before any road
def coastline():
    pts = [(-395, 90), (-250, 60), (-90, 45), (60, 40), (200, 70), (330, 60), (425, 95), (452, 260), (440, 420), (462, 600), (455, 900), (448, 1180), (462, 1430), (455, 1640), (466, 1900), (450, 2160), (400, 2380), (250, 2480), (60, 2462), (-120, 2500), (-300, 2482), (-420, 2380), (-456, 2150), (-430, 1900), (-438, 1650), (-452, 1200), (-450, 700), (-446, 300), (-395, 90)]
    q = np.array(pts, float); t = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(q, axis=0), axis=1))]); c = CubicSpline(t, q, bc_type="periodic")(np.arange(0, t[-1], 3.0)); return c
C = coastline(); _i = Image.new("L", (W, H)); ImageDraw.Draw(_i).polygon([((d + HALF) / FINE, s / FINE) for d, s in C], fill=1); inside = np.array(_i) > 0; shore = cKDTree(C).query(np.stack([D.ravel(), SS.ravel()], 1))[0].reshape(D.shape) * np.where(inside, 1, -1) + fbm(90, 3) * 9 * (1 - box(-460, -140, 100, 1760, 40)) * (1 - box(110, 460, 60, 480, 40))
soft = fbm(340, 21, 2); base = 5.6 + soft * 2.6 + 3.0 * smooth(-200, 300, D) * smooth(500, 1200, SS)
def pad(y, w): global base; base = base * (1 - w) + y * w
pad(5.0, box(-440, -122, 130, 1750, 60)); pad(3.6, box(118, 440, 100, 500, 70)); pad(8.6, box(-60, 300, 985, 1330, 90)); pad(6.6, disc(300, 740, 84, 60)); pad(6.0, box(-110, 90, 60, 160, 60))
rough_ = fbm(120, 31) * 3.0 + fbm(40, 47, 3) * 0.9
calm = np.maximum.reduce([box(-440, -110, 120, 1760, 30), box(110, 450, 60, 500, 30), box(-70, 310, 975, 1345, 40), disc(300, 740, 92, 30)])
PEAK = (190, 1950); r = np.hypot((D - PEAK[0]) * 1.0, (SS - PEAK[1]) * 0.94); ang = np.arctan2(SS - PEAK[1], D - PEAK[0]); ridge = 1 + 0.16 * np.sin(ang * 5 + 0.6) + 0.10 * np.sin(ang * 9 + 2.0)
bulk = 112 * np.exp(-np.maximum(r - 28, 0) ** 2 / (2 * (118 * ridge) ** 2)) + fbm(110, 61) * 13 * smooth(20, 120, r) * (1 - smooth(210, 330, r))
hill2 = 34 * np.exp(-((D + 205) ** 2 / (2 * 70 ** 2) + (SS - 2230) ** 2 / (2 * 95 ** 2)))                  # the turbines stand on this one
land = base + rough_ * (1 - calm) + np.maximum(bulk, 0) + hill2
dunes = (np.sin((D * 0.8 + SS * 0.45) * 0.075 + noise(70, 77) * 1.6) * 0.5 + 0.5) ** 1.6 * 3.4; land += dunes * box(-420, -270, 1880, 2440, 50) * (1 - calm)
# ---- roads
class Road:
    def __init__(r, name, pts, half, kind="road", lines=1, loop=False, ys=None, rails=0):
        r.name, r.half, r.kind, r.lines, r.loop, r.rails = name, half, kind, lines, loop, rails; q = np.array([p[:2] for p in pts], float); q = np.vstack([q, q[:1]]) if loop else q; t = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(q, axis=0), axis=1) ** 0.75)]); c = CubicSpline(t, q, bc_type="periodic" if loop else "natural"); u = np.linspace(0, t[-1], 6000); f = c(u); a = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(f, axis=0), axis=1))]); r.len = a[-1]; n = int(r.len); s = np.linspace(0, r.len, n + 1)[:-1] if loop else np.linspace(0, r.len, n + 1); r.s = s; r.P = np.stack([np.interp(s, a, f[:, k]) for k in (0, 1)], 1); r.at = np.interp(t, u, a); r.ys = ys
        T = np.gradient(np.vstack([r.P[-3:], r.P, r.P[:3]]) if loop else r.P, axis=0); T = T[3:-3] if loop else T; r.T = T / np.linalg.norm(T, axis=1)[:, None]; h = np.unwrap(np.arctan2(r.T[:, 1], r.T[:, 0])); r.k = gaussian_filter1d(np.gradient(h), 3)
    def level(r, field):
        y = map_coordinates(field, [r.P[:, 1] / FINE, (r.P[:, 0] + HALF) / FINE], order=1); r.y = gaussian_filter1d(y, 26, mode="wrap" if r.loop else "nearest")
        if r.kind != "field":          # no road climbs more than a car likes
            n = len(r.y); most = 0.24 if r.kind == "dirt" else 0.115; gap = np.abs(np.arange(-900, 901)) * (r.len / n) * most; Y = np.pad(r.y, 900, mode="wrap" if r.loop else "edge"); V = np.lib.stride_tricks.sliding_window_view(Y, 1801); r.y = gaussian_filter1d(0.5 * ((V + gap).min(1) + (V - gap).max(1)), 9, mode="wrap" if r.loop else "nearest")
        if r.ys is not None:          # some of its points say how high they are
            k = [i for i, v in enumerate(r.ys) if v is not None]; q = PchipInterpolator(r.at[k], [r.ys[i] for i in k])(np.clip(r.s, r.at[k[0]], r.at[k[-1]])); w = smooth(r.at[k[0]] - 60, r.at[k[0]], r.s) * (1 - smooth(r.at[k[-1]], r.at[k[-1]] + 60, r.s)); r.y = gaussian_filter1d(r.y * (1 - w) + q * w, 7, mode="nearest")
WATER = -0.4
RING = [(-60, 105), (30, 92), (82, 150), (100, 300), (110, 480), (170, 552), (300, 590), (398, 640), (420, 780), (408, 960), (418, 1160), (398, 1350), (408, 1500), (416, 1640), (414, 1830), (400, 2010), (396, 2180), (356, 2316), (240, 2408), (80, 2392), (-90, 2440), (-250, 2420), (-372, 2320), (-405, 2130), (-372, 1940), (-300, 1826), (-190, 1786), (-128, 1680), (-104, 1480), (-88, 1240), (-82, 960), (-84, 640), (-92, 360), (-86, 190)]
R = [Road("ring", RING, 6.2, loop=True),
     Road("avenue", [(-90, 1180), (0, 1180), (120, 1180), (260, 1180), (412, 1180)], 5.6), Road("south street", [(-83, 1010), (0, 1010), (140, 1010), (300, 1004), (411, 1000)], 5.0), Road("north street", [(-20, 1300), (60, 1300), (240, 1300)], 4.6),
     Road("west street", [(-20, 1010), (-20, 1180), (-20, 1300)], 4.6), Road("main street", [(60, 1010), (60, 1180), (60, 1300), (62, 1420), (62, 1500), (62, 1580), (66, 1640)], 5.0, ys=[None, None, None, 9.2, 9.6, 9.2, None]), Road("market street", [(150, 1010), (150, 1180), (150, 1300)], 4.6), Road("east street", [(240, 1010), (240, 1180), (240, 1300)], 4.6),
     Road("bowl road", [(-84, 700), (20, 712), (120, 700), (190, 716), (240, 738)], 5.0), Road("bowl link", [(330, 806), (352, 880), (356, 960), (352, 1004)], 5.0), Road("yard gate", [(98, 290), (130, 292), (165, 292)], 6.5, lines=0),
     Road("old road", [(240, 1296), (244, 1350), (250, 1420), (252, 1500), (254, 1580), (262, 1640), (300, 1672), (360, 1676), (416, 1666)], 5.0, ys=[None, 8.4, None, None, None, 9.0, 11.6, 14.4, 16.6]),
     Road("pass", [(66, 1636), (72, 1672), (120, 1690), (190, 1694), (222, 1712), (196, 1734), (120, 1732), (58, 1736), (38, 1758), (62, 1778), (130, 1774), (196, 1780), (216, 1802), (188, 1820), (120, 1816), (62, 1822), (28, 1858), (22, 1920), (50, 1980), (100, 2010), (146, 1990), (178, 1960)], 5.4, ys=[9.5, 12, 17, 23, 26.5, 30, 37, 43, 47, 50.5, 57, 63.5, 67.5, 71.5, 78, 84, 90, 96, 102, 107, 111, 113], rails=1),
     Road("north side", [(200, 1950), (250, 1976), (306, 1946), (346, 1966), (346, 2030), (296, 2066), (214, 2076), (140, 2086), (112, 2124), (150, 2160), (236, 2170), (306, 2196), (318, 2262), (276, 2330), (240, 2402)], 5.8, ys=[113, 108, 101, 95, 87, 79, 69, 59.5, 53, 46, 36, 27, 19, 12.5, 10.2], rails=1),
     Road("runway", [(-335, 150), (-335, 900), (-335, 1700)], 23, "field", 0), Road("taxiway", [(-262, 210), (-262, 900), (-262, 1650)], 9, "field", 0)] + [Road("link", [(-335, s), (-300, s), (-262, s)], 9, "field", 0) for s in (220, 700, 1180, 1640)] + [Road("air gate", [(-262, 560), (-200, 560), (-84, 560)], 6, lines=0), Road("air gate", [(-262, 1400), (-180, 1400), (-104, 1410)], 6, lines=0),
     Road("rally", [(-300, 1840), (-250, 1900), (-150, 1880), (-60, 1850), (-20, 1920), (-60, 2010), (-150, 2020), (-200, 2080), (-120, 2130), (-40, 2110), (30, 2170), (40, 2260), (-30, 2320), (-110, 2290), (-120, 2350), (-200, 2380), (-300, 2330), (-340, 2230), (-290, 2150), (-330, 2060), (-340, 1960), (-328, 1880)], 5.2, "dirt", 0, loop=True)]
PAD = [("concrete", -236, -146, 170, 520), ("concrete", -254, -146, 545, 1010), ("concrete", 124, 428, 112, 478)]                  # level ground with nothing on it: practice, hangars, harbour
def canal():          # from the hill to the sea, past the town
    q = np.array([(-48, 1498), (0, 1500), (120, 1502), (252, 1500), (360, 1500), (480, 1494)], float); s = np.linspace(0, 1, 400); return CubicSpline(np.linspace(0, 1, 6), q)(s)
KC = cKDTree(canal()); river = KC.query(np.stack([D.ravel(), SS.ravel()], 1))[0].reshape(D.shape); land0 = land.copy(); pond = np.hypot((D + 28) / 1.25, SS - 1500)
river = np.minimum(river, np.maximum(pond - 20, 0) + 0.0)
print("roads"); [q.level(np.maximum(land, 3.4)) for q in R]
def lay(land, R):
    dist, near, exact = np.full(D.shape, 1e9), np.zeros(D.shape), np.zeros(D.shape); top = np.zeros(D.shape); far = []; ql = np.stack([D.ravel(), SS.ravel()], 1); W_, Y_ = np.zeros(D.shape), np.zeros(D.shape)
    for q in R:
        t = cKDTree(q.P); d, i = t.query(ql, distance_upper_bound=90); ok = np.isfinite(d); j = np.where(ok, i, 0); y = q.y[j]; off = ql - q.P[j]; y = y + np.where(ok, (off * q.T[j]).sum(1) * np.gradient(q.y)[j], 0); d = d.reshape(D.shape); y = y.reshape(D.shape); e = d - q.half; w = np.where(np.isfinite(d), 1 / np.maximum(e + 2.0, 0.35) ** 4 * (1 - smooth(8, 12, e)), 0); W_ += w; Y_ += w * np.nan_to_num(y); dist = np.minimum(dist, np.where(np.isfinite(e), e, 1e9)); far.append((q, d, y))
    exact = Y_ / np.maximum(W_, 1e-12); pts = np.vstack([np.c_[q.P[::4], q.y[::4]] for q in R]); kd = cKDTree(pts[:, :2]); m = dist < 46; d, i = kd.query(np.stack([D[m], SS[m]], 1), k=90); w = 1 / np.maximum(d, 1.0) ** 3.2; ih = (pts[i, 2] * w).sum(1) / w.sum(1); loose = land.copy(); loose[m] = ih
    a = smooth(1.5, 7, dist); hr = np.where(W_ > 0, exact, loose) * (1 - a) + loose * a; b = smooth(3.0, 34, dist); return hr * (1 - b) + land * b, dist, exact
land, dist, exact = lay(land, R)
# level places
for k, d0, d1, s0, s1 in PAD: w = box(d0, d1, s0, s1, 14); land = land * (1 - w) + (5.0 if d0 < 0 else 3.6) * w; dist = np.minimum(dist, np.hypot(np.maximum(np.maximum(d0 - D, D - d1), 0), np.maximum(np.maximum(s0 - SS, SS - s1), 0)) - np.minimum(np.minimum(np.minimum(D - d0, d1 - D), np.minimum(SS - s0, s1 - SS)), 30).clip(0))
plaza = np.hypot(D - 60, SS - 1095); w = 1 - smooth(27, 36, plaza); land = land * (1 - w) + 8.6 * w; dist = np.minimum(dist, plaza - 27)
top_ = np.hypot(D - 190, SS - 1956); w = 1 - smooth(30, 46, top_); land = land * (1 - w) + 113.0 * w; dist = np.minimum(dist, top_ - 30)
# the snake: a dry channel of concrete that winds down to the town. Its floor is narrow and its sides lift you round the bends
SN = Road("snake", [(6, 716), (-24, 752), (2, 792), (70, 796), (140, 772), (196, 788), (200, 832), (150, 856), (80, 846), (10, 850), (-34, 886), (-4, 930), (70, 928), (134, 926), (166, 962), (164, 1004)], 14.0, "field", 0); SN.level(land)
_d, _i2 = cKDTree(SN.P).query(np.stack([D.ravel(), SS.ravel()], 1)); _d = _d.reshape(D.shape); _i2 = _i2.reshape(D.shape); mouth = smooth(12, 60, SN.s) * (1 - smooth(SN.len - 60, SN.len - 14, SN.s)); floor_y = (SN.y - 2.3 * mouth)[_i2]; walls_ = 3.9 * mouth[_i2] * np.clip((_d - 4.5) / 9.0, 0, 1) ** 2
w = 1 - smooth(14.6, 25, _d); ends = smooth(-1, 12, dist); w = w * ends; land = land * (1 - w) + (floor_y + walls_) * w; snake = _d - 14.0; dist = np.minimum(dist, np.where(ends > 0.5, snake, 99))
# the bowl: level inside, steeper and steeper outwards, a lip, and a way in on two sides
BC = (300, 740); rb = np.hypot(D - BC[0], SS - BC[1]); ab = np.arctan2(SS - BC[1], D - BC[0]); q = np.clip((rb - 40) / 32, 0, 1); wall = 15.0 * q ** 2.0; wall = np.where(rb > 72, 15.0 - 0.0 * rb, wall); outer = 1 - smooth(75, 100, rb)
def gate(at, wide): e = np.abs((ab - at + math.pi) % (2 * math.pi) - math.pi); return smooth(wide * 0.5, wide * 1.5, e)
open_ = np.minimum(gate(math.pi, 0.26), gate(math.atan2(806 - 740, 330 - 300), 0.26)); land = np.where(rb < 104, 6.6 * (1 - smooth(76, 104, rb)) + land * smooth(76, 104, rb) + wall * open_ * outer, land); dist = np.minimum(dist, rb - 74.5)
# the sea and the canal
beach = np.maximum(smooth(-14, 34, shore), (1 - smooth(3, 22, dist)) * smooth(-2, 10, shore)); quay = box(118, 430, 100, 486, 1); land = np.where(quay > 0.99, land, (-7.0) * (1 - beach) + land * beach); land = np.where((shore < 0) & (quay < 0.5), np.minimum(land, -0.6 + shore * 0.10), land); land = np.where(shore < -60, -9.0, land)
cut = 1 - smooth(13, 24, river); bridge = np.zeros(D.shape); mainb = [q for q in R if q.name in ("ring", "main street")]; land = land * (1 - cut) + np.minimum(land, -4.5) * cut
deck = []
GAP = 11.0; old = next(q for q in R if q.name == "old road")
for q in R:
    if q.name not in ("ring", "main street", "old road"): continue
    dr, i = KC.query(q.P); on = np.where((dr < 44) & (q.P[:, 0] > -30))[0]
    if len(on) == 0: continue
    a, b = on[0], on[-1]; ya, yb = q.y[a], q.y[b]; n = b - a; u = (np.arange(a, b + 1) - a) / n; y = ya * (1 - u) + yb * u
    if q.name == "old road":          # the middle is gone: both ends still point up
        x = (np.arange(a, b + 1) - (a + b) / 2); e = np.abs(x); up = np.maximum(0, 0.155 * (np.maximum(0, 46 - np.maximum(e, GAP)) - 14 * (1 - np.exp(-np.maximum(0, 46 - np.maximum(e, GAP)) / 14)))); y = y + up; hole = e < GAP
    else: y = y + 1.6 * np.sin(np.pi * u) ** 2 * (1.0 if q.name == "ring" else 0.6); hole = np.zeros(n + 1, bool)
    q.y[a:b + 1] = y; deck.append((q, a, b, hole))
    t = cKDTree(q.P[a:b + 1]); dd, ii = t.query(np.stack([D.ravel(), SS.ravel()], 1), distance_upper_bound=60); ok = np.isfinite(dd); j = np.where(ok, ii, 0); off = np.stack([D.ravel(), SS.ravel()], 1) - q.P[a:b + 1][j]; al = (off * q.T[a:b + 1][j]).sum(1); yy = (y[j] + al * np.gradient(y)[j]).reshape(D.shape); inn = (ok & (dd < q.half + 1.6) & (np.abs(al) < 2.2) & ~hole[j]).reshape(D.shape); land = np.where(inn, yy, land); bridge = np.maximum(bridge, inn)
land = np.where((bridge > 0) | (dist < 4), land, gaussian_filter(land, 1.0)); rb_ = (rb > 38) & (rb < 78)
print("land", land.min(), land.max(), "steepest road")
for q in R:
    y = map_coordinates(land, [q.P[:, 1] / FINE, (q.P[:, 0] + HALF) / FINE], order=1); g = np.abs(np.gradient(gaussian_filter1d(y, 2))); print("  %-13s %5.0f m  slope %.2f  tightest %4.0f m  worst step off its own height %.2f" % (q.name, q.len, g.max(), 1 / np.abs(q.k[8:-8]).max(), np.abs(y - q.y)[6:-6].max()))
# ---- what stands there: [name, x, y, z, yaw, sizes, tint]; and what is solid: [s, d, turned, half long, half wide, from, to]
O, X = [], []
def ground(d, s): return float(map_coordinates(land, [[s / FINE], [(d + HALF) / FINE]], order=1, mode="nearest")[0])
def put(name, d, s, yaw=0.0, size=1.0, tint=None, y=None, solid=None, dy=0.0):          # yaw: 0 looks (its -x side) to the right of the map; solid: half deep (its x), half wide (its z), how high
    z = (size,) * 3 if np.isscalar(size) else size; h = (ground(d, s) if y is None else y) + dy; O.append([name, round(-d, 2), round(h, 2), round(s, 2), round(yaw, 3), *[round(float(v), 3) for v in z]] + ([tint] if tint else []))
    if solid: X.append([round(s, 2), round(d, 2), round(-yaw, 3), solid[1], solid[0], round(h - 3, 1), round(h + solid[2], 1)])
def clear(d, s, r): return float(map_coordinates(dist, [[s / FINE], [(d + HALF) / FINE]], order=1, mode="nearest")[0]) > r
RIGHT, LEFT, UP, DOWN = 0.0, math.pi, math.pi / 2, -math.pi / 2          # which way its front looks on the map
for s, k in ((640, 1), (690, 1), (740, 1)): put("hangar", -140, s + 70, LEFT); [X.append([s + 70 + e * 16.7, -140.0, 0.0, 0.5, 13.0, 0, 16]) for e in (-1, 1)]; X.append([s + 70.0, -127.2, 0.0, 17.0, 0.5, 0, 16])
put("ctower", -160, 612, LEFT, solid=(5.2, 8.2, 20)); put("tower", -128, 1075, 0, solid=(4.6, 4.6, 26)); put("gantry", -335, 230, 0, (1.75, 1.1, 1.0)); put("gantry", -335, 1630, 0, (1.75, 1.1, 1.0)); [X.append([s, -335 + e * 23.5, 0.0, 0.9, 0.9, 0, 12]) for s in (230, 1630) for e in (-1, 1)]
for s in range(400, 1600, 200): put("camera", -335 + 26.5, s, LEFT, solid=(0.3, 0.3, 3))
for s in range(560, 1010, 90): put("flood", -243, s, LEFT, solid=(0.5, 0.5, 17))
for d, s, y in ((-205, 660, 2.4), (-196, 800, 1.2), (-212, 920, 2.0)): put("plane", d, s, y, 1.15, solid=(3.2, 3.2, 3))
for s in (980, 988): put("lorry", -165, s, 1.4, solid=(1.3, 5, 4))
# the practice ground: three rows of cones, and tyres round the edge
CONES = []
for k, (d, gap) in enumerate(((-222, 14), (-191, 18), (-160, 23))): CONES += [[d, 200 + i * gap, k] for i in range(int(300 / gap) + 1)]
for s in range(176, 520, 6): put("stackt", -142.5, s, 0, solid=(0.42, 0.42, 1.0))
# the harbour: a yard with walls of containers, a circle to go round, cranes, the big wheel
TINT = ["b5432f", "2f6f8f", "d79a35", "4d7a55", "8c8f94", "7a3550", "2a4a78", "c9c2b2"]
def stack(d, s, up, turn=0.0):
    for k in range(up): put("container", d + rng.uniform(-0.12, 0.12), s + rng.uniform(-0.15, 0.15), turn + rng.uniform(-0.012, 0.012), 1.0, TINT[rng.integers(8)], dy=2.6 * k)
    X.append([round(s, 2), round(d, 2), round(-turn, 3), 6.15, 1.28, 0, 3.6 + 2.6 * up])
for i in range(16): stack(145 + (i % 8) * 0 + 0, 130 + i * 12.6, 2 + (i * 7) % 3) if not 278 < 130 + i * 12.6 < 306 else None
for i in range(18): d = 156 + i * 12.6; stack(d, 470, 2 + (i * 5) % 3, math.pi / 2)
for i in range(9): stack(300, 330 + i * 12.6, 1 + (i * 3) % 3) if i not in (3, 4) else None
for i in range(7): stack(222 + i * 12.6, 205, 1 + (i * 4) % 3, math.pi / 2) if i != 3 else None
for i in range(5): stack(356 + (i % 2) * 6, 255 + i * 26, 1 + i % 2, 0.5 if i % 2 else -0.4)
for s in (150, 265, 380): put("crane", 418, s, LEFT); [X.append([s + z, 418 - x, 0.0, 0.8, 0.8, 0, 34]) for z in (-7, 7) for x in (-3, -14) if 418 - x < 440]
put("stand", 330, 140, math.pi / 2, solid=(5.0, 9.0, 24)); WHEEL = [-330.0, ground(330, 140) + 22, 140.0, math.pi / 2]
for d, s in ((190, 380), (262, 262), (390, 330)): put("flood", d, s, UP, solid=(0.5, 0.5, 17))
for d, s in ((175, 250), (285, 300), (240, 440), (340, 440)): CONES += [[d + rng.uniform(-1.2, 1.2), s + rng.uniform(-1.2, 1.2), -2] for _ in range(4)]
for d, s, y in ((455, 210, 0.2), (458, 330, 0.0), (456, 440, 0.1)): put("yacht", d, s, y, 1.6, y=-0.4)
# the town
def houses(d0, d1, s, face, seed):
    r = np.random.default_rng(seed); d = d0
    while True:
        k = ["row1", "row2", "row3"][r.integers(3)]; w = {"row1": 9.0, "row2": 7.0, "row3": 8.0}[k]
        if d + 2 * w > d1: break
        put(k, d + w, s, face, 1.0, ["ffffff", "fff0dc", "ffe2cc", "eef4f0", "ffdcd0"][r.integers(5)], solid=(5.6, w + 0.1, 11)); d += 2 * w + 0.25
def housesv(s0, s1, d, face, seed):
    r = np.random.default_rng(seed); s = s0
    while True:
        k = ["row1", "row2", "row3"][r.integers(3)]; w = {"row1": 9.0, "row2": 7.0, "row3": 8.0}[k]
        if s + 2 * w > s1: break
        put(k, d, s + w, face, 1.0, ["ffffff", "fff0dc", "ffe2cc", "eef4f0", "ffdcd0"][r.integers(5)], solid=(5.6, w + 0.1, 11)); s += 2 * w + 0.25
for d0, d1, sd in ((-10, 50, 1), (70, 140, 2), (160, 230, 3)):
    houses(d0 + 2, d1 - 1, 1022.5, DOWN, sd); houses(d0 + 2, d1 - 1, 1193.5, DOWN, sd + 9); houses(d0 + 2, d1 - 1, 1287.5, UP, sd + 12)
    houses(d0 + 2, d1 - 1, 1166.5, UP, sd + 20)
housesv(1032, 1066, 163.5, LEFT, 40); housesv(1120, 1158, 163.5, LEFT, 41); housesv(1034, 1156, 226.5, RIGHT, 42); housesv(1034, 1156, -6.5, LEFT, 43); housesv(1204, 1278, 226.5, RIGHT, 44); housesv(1204, 1278, 136.5, RIGHT, 45); housesv(1204, 1278, -6.5, LEFT, 46)
put("fount", 60, 1095, 0, solid=(4.6, 4.6, 1.5)); put("belfry", 112, 1095, LEFT, solid=(3.2, 3.2, 20)); 
for a in np.linspace(0, 2 * math.pi, 13)[:-1]:
    d, s = 60 + 31 * math.cos(a), 1095 + 31 * math.sin(a)
    if abs(d - 60) > 9: put("palm", d, s, a * 3, 1.0, solid=(0.3, 0.3, 8))
put("fuel", 386, 1140, RIGHT, solid=None); X += [[1140.0, 386 - 10.8, 0.0, 7.5, 2.9, 0, 12]]
for s in (-5.6, 0, 5.6): X.append([1140 + s, 387.0, 0.0, 1.4, 0.7, 0, 12])
# market day: stalls round the square, benches to look at the water, a yard of crates behind the fuel
MARKET = []
for i, (d, s) in enumerate([(14, 1052), (20, 1052), (26, 1052), (14, 1138), (20, 1138), (26, 1138), (94, 1138), (100, 1138), (106, 1138), (94, 1052), (100, 1052), (106, 1052)]):
    if clear(d, s, 2.4): put("stall", d, s, DOWN if s > 1095 else UP, solid=(1.7, 2.0, 2.6)); MARKET.append(i)
for i in range(8):
    a = i * math.pi / 4 + math.pi / 8; d, s = 60 + 23.5 * math.cos(a), 1095 + 23.5 * math.sin(a)
    if clear(d, s, 1.0): put("bench", d, s, math.atan2(1095 - s, 60 - d), solid=None)
print("market", len(MARKET))
# lamps along the streets
def lamps(q, step, off, a=0.0, b=1e9):
    for n, i in enumerate(range(int(a) + 8, int(min(b, q.len)) - 8, step)):
        side = 1 if n % 2 else -1; nr = np.array([q.T[i, 1], -q.T[i, 0]]) * side; p = q.P[i] + nr * (q.half + off)
        if clear(p[0], p[1], 0.8): put("lamp", p[0], p[1], math.atan2(-nr[1], -nr[0]), solid=(0.2, 0.2, 9))
for q in R:
    if q.name in ("avenue", "south street", "north street", "main street"): lamps(q, 34, 1.5, 0, 290 if q.name == "main street" else 1e9)
    if q.name == "ring": lamps(q, 52, 1.6, 60, 900)
# the top of the mountain, the lighthouse, the turbines
put("dome", 214, 1966, LEFT, solid=(7.4, 7.4, 13)); TURB = []
for d, s in ((-236, 2176), (-206, 2240), (-184, 2306), (430, 2090), (440, 2230)):
    if clear(d, s, 4): put("turbine", d, s, -2.2, solid=(1.6, 1.6, 40)); TURB.append([-d + 0.0, round(ground(d, s) + 42.7, 2), s, -2.2])
put("lighthouse", 408, 2412, 0, 1.25, solid=(5.6, 5.6, 28), y=max(2.0, ground(408, 2412)))
# boards at the hairpins, rails where the hill falls away
RAILS = []
for q in R:
    if q.rails:
        for side in (-1, 1):
            nr = np.stack([q.T[:, 1], -q.T[:, 0]], 1) * side; e = q.P + nr * (q.half + 1.2); f = q.P + nr * (q.half + 12); g0 = map_coordinates(land, [f[:, 1] / FINE, (f[:, 0] + HALF) / FINE], order=1); drop = gaussian_filter1d(((q.y - g0) > 1.7).astype(float), 5) > 0.4; free_ = np.array([min(np.linalg.norm(o.P - p, axis=1).min() - o.half if o is not q else 99 for o in R) for p in e]) > 1.0; drop &= free_; drop &= np.hypot(e[:, 0] - 190, e[:, 1] - 1956) > 31; i = 0
            while i < len(drop):
                if not drop[i]: i += 1; continue
                j = i
                while j < len(drop) and drop[j]: j += 1
                if j - i > 14: RAILS.append(["rail", [[round(float(e[k, 0]), 2), round(float(e[k, 1]), 2)] for k in list(range(i, j - 2, 4)) + [j - 1]]])
                i = j
        for i in np.where(np.abs(q.k) > 0.035)[0][::9]:
            p = q.P[i] + np.array([-q.T[i, 1], q.T[i, 0]]) * -np.sign(q.k[i]) * (q.half + 2.6)
            if clear(p[0], p[1], 1.6): v = q.P[i] - p; put("chevron", p[0], p[1], math.atan2(v[1], v[0]), solid=None)
for q, a, b, hole in deck:          # sides of the bridges
    for side in (-1, 1):
        nr = np.stack([q.T[a:b + 1, 1], -q.T[a:b + 1, 0]], 1) * side; e = q.P[a:b + 1] + nr * (q.half + 0.9); run = []
        for k in range(0, b - a + 1, 3):
            if hole[k]:
                if len(run) > 1: RAILS.append(["stone", run])
                run = []; continue
            run.append([round(float(e[k, 0]), 2), round(float(e[k, 1]), 2)])
        if len(run) > 1: RAILS.append(["stone", run])
tr = np.linspace(0, 2 * math.pi, 97); keep = [];          # tyres round the summit and the rim of the bowl
for a in tr:
    d, s = 190 + 31.5 * math.cos(a), 1956 + 31.5 * math.sin(a); ok = min(np.linalg.norm(q.P - [d, s], axis=1).min() - q.half for q in R) > 0.8; keep.append([round(d, 2), round(s, 2)] if ok else None)
run = []
for p in keep + [None]:
    if p is None:
        if len(run) > 2: RAILS.append(["stone", run])
        run = []
    else: run.append(p)
run = []
for a in np.linspace(0, 2 * math.pi, 121):
    g = min(abs((a - x + math.pi) % (2 * math.pi) - math.pi) for x in (math.pi, math.atan2(66, 30))); p = [round(300 + 74.2 * math.cos(a), 2), round(740 + 74.2 * math.sin(a), 2)]
    if g > 0.42: run.append(p)
    else:
        if len(run) > 2: RAILS.append(["rail", run])
        run = []
if len(run) > 2: RAILS.append(["rail", run])
# trees, rocks and what grows
n0 = len(O); slope = np.hypot(*np.gradient(land, FINE)); taken = cKDTree([[x[1], x[0]] for x in X])
def grow(kinds, n, where, r, size, trunk=None, seed=0, tint=None):
    q = np.random.default_rng(seed); k = 0; tries = 0
    while k < n and tries < n * 40:
        tries += 1; d, s = q.uniform(-455, 455), q.uniform(50, 2500); i, j = int(round(s / FINE)), int(round((d + HALF) / FINE))
        if land[i, j] < 1.6 or dist[i, j] < r or slope[i, j] > 0.62 or river[i, j] < 26 or q.uniform() > where[i, j]: continue
        if taken.query([d, s])[0] < 9: continue
        z = q.uniform(*size); name = kinds[q.integers(len(kinds))]; put(name, d, s, q.uniform(0, 6.28), (z, z * q.uniform(0.9, 1.15), z), tint, solid=(trunk * z, trunk * z, 5) if trunk else None, dy=-0.05); k += 1
    return k
town = box(-90, 420, 990, 1330, 20); air = box(-440, -115, 100, 1760, 10); hill = np.clip(bulk / 60, 0, 1); wood = smooth(-0.1, 0.5, fbm(150, 91)); low = land < 14
print("woods", grow(["fir", "fir2", "fir3"], 980, np.clip(hill * 1.4, 0, 1) * (0.25 + 0.75 * wood) * (1 - town), 3.6, (0.8, 1.25), 0.26, 1), grow(["pine"], 380, (1 - hill) * wood * (1 - town) * (1 - air), 4.0, (0.9, 1.5), 0.3, 2), grow(["cypress"], 170, (1 - hill) * smooth(850, 950, SS) * (1 - smooth(1350, 1450, SS)) * (1 - box(-20, 250, 1010, 1300, 4)), 3.0, (0.8, 1.2), 0.3, 3),
      grow(["palm"], 230, (1 - smooth(10, 60, shore)) * (shore > 4) * (1 - air * 0.8), 3.0, (0.9, 1.2), 0.3, 4), grow(["bush", "scrub", "bloom"], 1150, (1 - air) * (1 - town * 0.8), 1.6, (0.7, 1.3), None, 5), grow(["dry", "tuft"], 2600, 1 - town, 0.9, (0.9, 1.6), None, 6), grow(["rock", "rock2"], 150, np.clip(hill + 0.12, 0, 1) * (1 - town), 5.0, (0.5, 1.2), 1.1, 7, "9a8468"))
# a vineyard between the town and the sea, and cypresses along the way into town
for i in range(17):
    for k in range(27): s, d = 1026 + i * 5.2, 262 + k * 3.4 + rng.uniform(-0.3, 0.3); put("bush", d, s, rng.uniform(0, 6.28), (0.55, 0.62, 0.55), "8fae4e", dy=-0.1) if clear(d, s, 2.5) else None
for s in range(1330, 1470, 13): [put("cypress", 60 + e * 8.2, s, s, 1.0, solid=(0.3, 0.3, 6)) for e in (-1, 1)]
# paint: [s, d, turned, long, wide, colour]
PAINT = []
def dash(q, a, b, step=9, long=3.0):
    for i in range(int(a), int(b) - 3, step):
        if min(np.linalg.norm(o.P - q.P[i], axis=1).min() - o.half if o is not q else 99 for o in R if o.kind != "dirt") < 0.5: continue
        PAINT.append([round(float(q.P[i, 1]), 2), round(float(q.P[i, 0]), 2), round(math.atan2(q.T[i, 0], q.T[i, 1]), 3), long, 0.14, 0])
for q in R:
    if q.kind == "road" and q.lines: dash(q, 4, q.len - 4)
for s in range(190, 1680, 48): PAINT.append([s, -335, 0, 26, 0.8, 0])
for s0 in (166, 1684): PAINT += [[s0, -335 + k * 3.4 + 1.7, 0, 22, 1.5, 0] for k in range(-6, 6)]
for s in range(170, 1690, 20): PAINT += [[s, -335 + e * 21.8, 0, 20.2, 0.6, 0] for e in (-1, 1)]
for s in range(220, 1640, 14): PAINT.append([s, -262, 0, 7, 0.22, 1])
for s in (430, 830, 1230): PAINT.append([s, -335, 0, 0.9, 42, 2])          # speed lines
for d in (-222, -191, -160): PAINT += [[190, d, 0, 0.7, 7, 2], [505, d, 0, 0.7, 7, 0]]
def ring_(d, s, r, wide, c): n = max(16, int(r * 1.6)); PAINT.extend([[round(s + r * math.sin(a), 2), round(d + r * math.cos(a), 2), round(-a, 3), round(2 * math.pi * r / n * 1.04, 2), wide, c] for a in np.linspace(0, 2 * math.pi, n + 1)[:-1]])
for d, s, r in ((222, 330, 9), (222, 330, 22), (252, 420, 7), (380, 190, 8), (380, 190, 18), (300, 740, 12), (300, 740, 30), (-200, 940, 10), (-200, 940, 24)): ring_(d, s, r, 0.3, 1 if r > 12 else 0)
for d, s in ((222, 330), (380, 190), (300, 740)): put("stackt", d, s, 0, 1.4, solid=(0.6, 0.6, 1.4)); [CONES.append([d + 9 * math.cos(a), s + 9 * math.sin(a), -1]) for a in np.linspace(0, 6.283, 9)[:-1]]
for i in range(12): PAINT.append([1956 + 24 * math.sin(2.2 + i * 0.13), 190 + 24 * math.cos(2.2 + i * 0.13), round(-(2.2 + i * 0.13) + math.pi / 2, 3), 6, 0.16, 0])
# ---- pictures of the ground, a metre a dot
print("pictures"); M = np.mgrid[0:LEN, 0:2 * HALF] + 0.5; sm, dm = M[0], M[1] - HALF; big = lambda a, o=1: map_coordinates(a, [sm / FINE, (dm + HALF) / FINE], order=o, mode="nearest"); ql = np.stack([dm.ravel(), sm.ravel()], 1)
paved = np.full(sm.shape, 99.0); lined = np.zeros(sm.shape); dirt = np.full(sm.shape, 99.0); pale = np.zeros(sm.shape)
for q in R:
    d = np.minimum(cKDTree(q.P).query(ql, distance_upper_bound=60)[0], 60).reshape(sm.shape) - q.half
    if q.kind == "dirt": dirt = np.minimum(dirt, d); continue
    if q.lines: lined = np.where(d < paved, 1.0, lined)
    else: lined = np.where(d < np.minimum(paved, 1.0), 0.0, lined)
    if q.kind == "field": pale = np.maximum(pale, 0.85 * (d < 0.8))
    paved = np.minimum(paved, d)
inn = np.zeros(sm.shape)
for q in R:          # no edge line across a mouth
    if q.kind == "dirt": continue
    d = np.minimum(cKDTree(q.P).query(ql, distance_upper_bound=60)[0], 60).reshape(sm.shape) - q.half; inn += d < 1.4
lined = np.where(inn > 1.5, 0.0, lined)
for k, d0, d1, s0, s1 in PAD: e = np.maximum(np.maximum(d0 - dm, dm - d1), np.maximum(s0 - sm, sm - s1)); paved = np.minimum(paved, e); lined = np.where(e < 1, 0, lined); pale = np.maximum(pale, (e < 0.6) * 0.8)
for c, r_, p in (((60, 1095), 27, 0.9), ((190, 1956), 30, 0.25), ((300, 740), 74.5, 0.35)): e = np.hypot(dm - c[0], sm - c[1]) - r_; paved = np.minimum(paved, e); lined = np.where(e < 1, 0, lined); pale = np.where(e < 0.6, p, pale)
_ds = np.minimum(cKDTree(SN.P[10:-8]).query(ql, distance_upper_bound=60)[0], 60).reshape(sm.shape) - 14.0; pale = np.where((_ds < 0.6) & (paved > -0.5), 0.9, pale); lined = np.where(_ds < 1.5, 0.0, lined); paved = np.minimum(paved, _ds)
town_ = np.maximum(np.maximum(-31 - dm, dm - 252), np.maximum(999 - sm, sm - 1311)); streets = np.minimum(paved, 60); pale = np.where(town_ < 0.6, np.where(np.hypot(dm - 60, sm - 1095) < 27, 1.0, np.clip(0.5 + streets * 0.25, 0, 1)), pale); lined = np.where(town_ < 0.5, 0, lined); PLAN = paved.copy(); paved = np.minimum(paved, town_)
hb = big(bridge.astype(float)); lined = gaussian_filter(lined, 0.8); img = np.stack([np.clip(128 - paved * 16, 0, 255), lined * 255, np.where(town_ < 0, pale, gaussian_filter(pale, 0.7)) * 255, np.clip(128 - dirt * 16, 0, 255)], 2).round().astype(np.uint8)
# light: the sun over everything that stands there
SUN = np.array([-0.62, 0.30, -0.45]); hs = np.hypot(SUN[0], SUN[2]); sd, sz, sy = -SUN[0] / hs, SUN[2] / hs, SUN[1] / hs; g = big(land).astype(np.float32); tall = g.copy()
for x in X:
    if x[6] - x[5] < 4.2: continue
    c, n = math.cos(x[2]), math.sin(x[2]); r_ = int(max(x[3], x[4]) + 3); i0, j0 = int(x[0]), int(x[1] + HALF); a0, a1, b0, b1 = max(0, i0 - r_), min(LEN, i0 + r_), max(0, j0 - r_), min(2 * HALF, j0 + r_); ds, dd = sm[a0:a1, b0:b1] - x[0], dm[a0:a1, b0:b1] - x[1]; m = (np.abs(ds * c + dd * n) <= max(x[3], 0.6)) & (np.abs(-ds * n + dd * c) <= max(x[4], 0.6)); tall[a0:a1, b0:b1] = np.where(m, np.maximum(tall[a0:a1, b0:b1], x[6]), tall[a0:a1, b0:b1])
crown = {"fir": (2.0, 9), "fir2": (1.7, 6), "fir3": (2.3, 12), "pine": (4.0, 7.6), "cypress": (1.2, 8.5), "palm": (2.4, 9), "rock": (1.8, 2), "rock2": (1.6, 3.4)}
for o in O:
    if o[0] in crown: r_, h = crown[o[0]]; r_ *= o[5]; h = o[2] + h * o[6]; d, s = -o[1], o[3]; a0, a1, b0, b1 = max(0, int(s - r_)), int(s + r_ + 2), max(0, int(d + HALF - r_)), int(d + HALF + r_ + 2); q = np.hypot(sm[a0:a1, b0:b1] - s, dm[a0:a1, b0:b1] - d) / r_; tall[a0:a1, b0:b1] = np.maximum(tall[a0:a1, b0:b1], np.where(q < 1, h - (h - g[a0:a1, b0:b1]) * 0.75 * q, -99))
vis = np.ones(sm.shape, np.float32); st = np.concatenate([np.arange(1.5, 40, 1.5), np.arange(40, 120, 4), np.arange(120, 420, 12)])
for t in st: q = map_coordinates(tall, [sm - 0.5 + sz * t, dm - 0.5 + HALF + sd * t], order=0, mode="nearest") - (g + sy * t); vis = np.minimum(vis, 1 - np.clip((q + 0.15) / (0.5 + t * 0.02), 0, 1))
vis = gaussian_filter(vis, 0.7); gy, gx = np.gradient(gaussian_filter(g, 0.8)); N = np.stack([gx, np.ones(g.shape), -gy], 2); N /= np.linalg.norm(N, axis=2)[:, :, None]; nl = np.clip(N @ (SUN / np.linalg.norm(SUN)), 0, 1); flat = SUN[1] / np.linalg.norm(SUN); lit = np.clip(vis * nl / flat / 2.4, 0, 1)
ao = np.clip(0.78 + (g - gaussian_filter(np.minimum(tall, g + 9), 5)) / 9, 0.25, 1); green = np.clip(0.45 + 0.35 * gaussian_filter(map_coordinates(fbm(130, 88), [sm / FINE, (dm + HALF) / FINE], order=1), 1) + 0.3 * np.clip(big(bulk) / 60, 0, 1), 0, 1); steep = 1 - N[:, :, 1]
Lt = (np.stack([lit, ao, green], 2) * 255).round().astype(np.uint8)
out = sys.argv[1].rstrip("/") + "/"; Image.fromarray(img, "RGBA").save(out + "roam_map.png", optimize=True); Image.fromarray(Lt).save(out + "roam_light.jpg", quality=88, subsampling=0)
lo, hi = float(land.min()), float(land.max()); raw = ((land - lo) / (hi - lo) * 65535).round().astype("<u2"); data = raw.tobytes()
info = dict(name="Solano Island", theme="coast", sun=[-0.62, 0.30, -0.45], inside=1, half=HALF, len=LEN, w=W, h=H, fine=FINE, lo=lo, hi=hi, wheel=WHEEL, turbines=TURB, roads=[[q.name, q.half, 1 if q.kind == "dirt" else 0, [[round(float(a), 1), round(float(b), 1)] for a, b in q.P[::12]] + [[round(float(v), 1) for v in (q.P[0] if q.loop else q.P[-1])]]] for q in R])
comp = zlib.compress(data, 9); open(out + "roam.txt", "w").write(json.dumps(dict(info=info, objects=O, solids=X, rails=RAILS, cones=[[round(float(v), 2) for v in c] for c in CONES], paint=PAINT)) + "\n%d\n" % len(data) + base64.b64encode(comp).decode() + "\n")
parts = {}
for n, g_, hard, ao_, far in all_parts(): parts[n] = S.dress(*g_, hard, ao_, far)
S.save(out + "roamset.txt", parts); print("objects", len(O), "solids", len(X), "rails", len(RAILS), "paint", len(PAINT)); import os; [print("  ", f, os.path.getsize(out + f) // 1024, "KB") for f in ("roam.txt", "roam_map.png", "roam_light.jpg", "roamset.txt")]
pl = np.zeros(sm.shape + (4,)); pl[g > -0.4] = (0.05, 0.06, 0.08, 0.62); shade_ = np.clip(nl / flat, 0.4, 1.7)[:, :, None]; pl[:, :, :3] *= shade_
for m_, c_ in ((dirt < 0.8, (0.62, 0.42, 0.24)), ((PLAN < 0) & (pale > 0.5), (0.40, 0.42, 0.46)), ((PLAN < 0.8) & (pale <= 0.5) & (g > -3), (0.93, 0.94, 0.96))): pl[m_] = (*c_, 0.95)
for x in X:
    if x[3] > 4 and x[4] > 1: c, n = math.cos(x[2]), math.sin(x[2]); a0, b0 = int(x[0]), int(x[1] + HALF); r_ = int(max(x[3], x[4]) + 2); v = np.s_[max(0, a0 - r_):a0 + r_, max(0, b0 - r_):b0 + r_]; ds, dd = sm[v] - x[0], dm[v] - x[1]; pl[v][(np.abs(ds * c + dd * n) <= x[3]) & (np.abs(-ds * n + dd * c) <= x[4])] = (0.16, 0.17, 0.20, 0.95)
Image.fromarray((np.clip(pl, 0, 1) * 255).astype(np.uint8)[::-1], "RGBA").resize((HALF, LEN // 2), Image.LANCZOS).save(out + "roam_plan.png", optimize=True)
if len(sys.argv) > 2: c = np.stack([lit, lit * 0.95, lit * 0.8], 2) * 0.8 + ao[:, :, None] * 0.2; c = np.where((paved < 0)[:, :, None], c * [0.45, 0.45, 0.5] + pale[:, :, None] * 0.25, c * [0.6, 0.75, 0.35]); c = np.where((dirt < 0)[:, :, None], c * [1.3, 1.0, 0.9], c); c = np.where((g < -0.4)[:, :, None], [0.1, 0.3, 0.45], c); Image.fromarray((np.clip(c, 0, 1) * 255).astype(np.uint8)[::-1]).save(sys.argv[2])
import base64          # a finished game carries no .png: the two exact pictures travel as text
for n in ("roam_map", "roam_plan"): open(out + n + ".png.txt", "w").write(base64.b64encode(open(out + n + ".png", "rb").read()).decode()); os.remove(out + n + ".png")
