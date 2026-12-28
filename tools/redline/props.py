# Everything that stands beside the road, and the big things that fall onto it. props.py OUT/ ; also imported by tracks.py for its shadows.
import sys, math, numpy as np
import shapes as S
from shapes import Form
rng = np.random.default_rng(5); P = {}
def prop(hard=40.0, ao=True, far=4.0):
    def w(f): P[f.__name__] = (f, hard, ao, far); return f
    return w
@prop(60, False)
def palm(): f = Form(); t = np.linspace(0, 1, 15); f.tube(np.stack([0.9 * t ** 2, 8.6 * t, 0.2 * t], 1), (0.22 - 0.08 * t + 0.12 * np.exp(-t * 12)) * (1 + 0.10 * (np.arange(15) % 2)), "7a6a56", 9); f.tube([[0.86, 8.1, 0.2], [0.9, 8.8, 0.2]], [0.24, 0.12], "8a6d42", 8); return f
@prop(60, False)
def pine():
    f = Form(); f.tube([[0, 0, 0], [0.12, 2.0, 0.05], [0.35, 4.4, 0], [0.5, 6.2, 0]], [0.30, 0.22, 0.17, 0.10], "6b5140", 8)
    for i in range(6): a = i * 2.4; r = 1.6 + 0.4 * (i % 3); f.tube([[0.36, 4.5 + i * 0.18, 0], [0.45 + math.cos(a) * r * 0.5, 5.4 + i * 0.1, math.sin(a) * r * 0.5], [0.5 + math.cos(a) * r, 6.3, math.sin(a) * r]], [0.11, 0.08, 0.04], "6b5140", 5)
    return f
@prop(60, False)
def tree():
    f = Form(); f.tube([[0, 0, 0], [0.05, 1.6, 0], [0, 3.2, 0.05], [0.05, 4.6, 0]], [0.15, 0.11, 0.09, 0.04], "5f5044", 7)
    for i in range(5): a = i * 2.4; f.tube([[0, 2.9 + i * 0.12, 0], [math.cos(a) * 0.9, 4.4, math.sin(a) * 0.9]], [0.06, 0.03], "5f5044", 5)
    f.box((0, 0.08, 0), (1.5, 0.16, 1.5), "6a6d74"); f.box((0, 0.17, 0), (1.25, 0.04, 1.25), "2c241d"); return f
def blob(f, at, size, col, seed, n=12, rough=0.25, flat=0.0):
    a = np.linspace(0, 2 * math.pi, n + 1)[:-1]; R = []; r = np.random.default_rng(seed); ph = r.uniform(0, 6, 6)
    for t in np.linspace(-0.45, 1.5, 7): q = math.cos(t); w = 1 + rough * (np.sin(a * 2 + ph[0] + t * 2) * 0.6 + np.sin(a * 3 + ph[1] - t) * 0.5 + np.sin(a * 5 + ph[2] + t * 4) * 0.3); w = np.round(w * 6) / 6 * flat + w * (1 - flat); R.append(np.stack([np.cos(a) * q * w * size[0], np.full(n, math.sin(t) * size[1]) * (1 + 0.1 * np.sin(a * 2 + ph[3])), np.sin(a) * q * w * size[2]], 1) + np.array(at))
    f.solid(R, col)
@prop(28)
def rock(): f = Form(); blob(f, (0, 0, 0), (2.2, 2.0, 1.8), "ffffff", 4, 11, 0.32, 0.6); return f
@prop(28)
def rock2(): f = Form(); blob(f, (0, 0, 0), (1.6, 3.4, 1.9), "ffffff", 9, 10, 0.3, 0.7); blob(f, (1.6, 0, 0.8), (1.3, 1.4, 1.2), "eeeeee", 12, 9, 0.3, 0.6); return f
@prop(60, False)
def cactus():
    f = Form()
    for pts, r in ([[0, 0, 0], [0, 2.2, 0], [0, 4.6, 0], [0, 5.0, 0]], 0.36), ([[0.2, 1.9, 0], [1.1, 2.0, 0], [1.25, 2.6, 0], [1.25, 3.9, 0]], 0.24), ([[-0.2, 2.6, 0], [-0.95, 2.7, 0], [-1.05, 3.1, 0], [-1.05, 4.0, 0]], 0.22): f.tube(pts, np.array([1, 1, 0.95, 0.35]) * r, "4f6b3c", 9)
    return f
@prop(45)
def lamp():          # stands at the roadside (road towards -x)
    f = Form(); f.tube([[0, 0, 0], [0, 8.2, 0], [-0.5, 9.2, 0], [-2.6, 9.6, 0]], [0.13, 0.09, 0.07, 0.05], "3b4048", 7); f.box((-3.0, 9.6, 0), (1.5, 0.12, 0.36), "2b2f36"); f.box((-3.0, 9.525, 0), (1.3, 0.05, 0.28), "ffe2b0", 1.0); f.box((0, 0.3, 0), (0.5, 0.6, 0.5), "50555c"); return f
@prop(45)
def chevron(): f = Form(); f.box((0, 1.5, 0), (2.6, 1.5, 0.08), "15161a"); [f.solid([[[x, 0.95, z], [x + 0.35, 0.95, z], [x + 0.75, 1.5, z], [x + 0.35, 2.05, z], [x, 2.05, z], [x + 0.4, 1.5, z]] for z in (-0.06, 0.06)], "ffb11a", 0.75) for x in (-1.15, -0.35, 0.45)]; [f.box((x, 0.5, 0), (0.1, 1.0, 0.1), "666a70") for x in (-1, 1)]; return f
@prop(40)
def container(): f = Form(); f.box((0, 1.3, 0), (2.45, 2.6, 12.2), "ffffff"); [f.box((s * 1.24, 1.3, z), (0.07, 2.3, 0.16), "d8d8d8") for s in (-1, 1) for z in np.arange(-5.7, 5.8, 0.5)]; [f.box((x, 1.3, z), (0.16, 2.62, 0.16), "bbbbbb") for x in (-1.2, 1.2) for z in (-6.08, 6.08)]; [f.box((x, 1.3, 6.15), (0.05, 2.3, 0.08), "888888") for x in (-0.8, -0.4, 0.4, 0.8)]; return f
def lattice(f, a, b, w, col, n=8, r=0.12):
    a, b = np.array(a, float), np.array(b, float); d = b - a; L = np.linalg.norm(d); d /= L; u = np.array([0, 1.0, 0]) if abs(d[1]) < 0.9 else np.array([1.0, 0, 0]); x = np.cross(d, u); x /= np.linalg.norm(x); y = np.cross(x, d); C = [(x * s + y * t) * w / 2 for s, t in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
    for c in C: f.tube([a + c, b + c], r, col, 4)
    for k in range(n):
        p, q = a + d * L * k / n, a + d * L * (k + 1) / n
        for j in range(4): f.tube([p + C[(j + k) % 4], q + C[(j + k + 1) % 4]], r * 0.6, col, 3)
@prop(40, False)
def crane():         # harbour crane: legs at the side, arm across the road (towards -x)
    f = Form(); c = "f0a21c"
    for z in (-7, 7): f.box((3, 17, z), (1.3, 34, 1.3), c); f.box((14, 17, z), (1.3, 34, 1.3), c); f.box((8.5, 12, z), (11, 1.0, 1.0), c); f.tube([[3, 33, z], [14, 13, z]], 0.35, c, 5)
    lattice(f, (-30, 35.5, 0), (24, 35.5, 0), 3.0, c, 14, 0.22); f.box((8.5, 34, 0), (12, 1.2, 15), c); f.box((9, 38, 0), (7, 4, 5), "cfd4d8"); f.tube([[3, 50, 0], [-28, 37, 0]], 0.18, "d9dde0", 4); f.tube([[3, 50, 0], [22, 37, 0]], 0.18, "d9dde0", 4); [f.tube([[3, 34, z], [3, 50, 0]], 0.4, c, 5) for z in (-6, 6)]; f.box((3, 50, 0), (0.8, 0.8, 0.8), "ff2a1c", 1.0); f.box((-9, 33.2, 0), (3.4, 1.2, 4), "30343a"); return f
@prop(50)
def tower():         # water tower, 26 m
    f = Form(); a = np.linspace(0, 2 * math.pi, 19)[:-1]; R = lambda r, y: np.stack([np.cos(a) * r, np.full(18, y), np.sin(a) * r], 1); f.solid([R(0.5, 17.5), R(3.6, 18.8), R(4.3, 20), R(4.3, 24), R(3.4, 25.4), R(0.4, 26.4)], "b9694b"); f.solid([R(4.36, 21.3), R(4.36, 22.7)], "e9dfcc"); f.solid([R(4.9, 19.6), R(4.9, 19.8)], "5b4a40")
    for i in range(6): t = i * math.pi / 3; f.tube([[math.cos(t) * 4.6, 0, math.sin(t) * 4.6], [math.cos(t) * 3.6, 19, math.sin(t) * 3.6]], 0.22, "6e4637", 5); u = t + math.pi / 3; [f.tube([[math.cos(t) * r, y, math.sin(t) * r], [math.cos(u) * q, y + 6, math.sin(u) * q]], 0.09, "6e4637", 3) for y, r, q in ((0.3, 4.6, 4.3), (6.3, 4.3, 4.0), (12.3, 4.0, 3.7))]
    f.tube([[0, 0, 0], [0, 18, 0]], 0.5, "6e4637", 8); return f
@prop(30)
def spire():         # a leaning stack of rock, falls in the canyon
    f = Form()
    for i, (x, y, z, a, h, c) in enumerate([(0, 0, 0, 6.2, 9, "f2f2f2"), (1.4, 6.5, 0.8, 5.0, 8, "ffffff"), (-0.6, 12.0, -0.5, 5.4, 6, "e8e8e8"), (1.2, 16.0, 0.6, 3.6, 7, "ffffff")]): blob(f, (x, y, z), (a, h * 0.55, a * 0.8), c, 20 + i, 9, 0.34, 0.75)
    return f
@prop(40)
def ramp():          # kicker: 14 long, up to 2.7, 7 wide, up towards +z, its origin at the foot
    f = Form(); z = np.linspace(0, 14, 11); y = 2.7 * (z / 14) ** 1.5; f.solid([[[-3.5, 0, a], [3.5, 0, a], [3.5, b + 0.03, a], [-3.5, b + 0.03, a]] for a, b in zip(z, y)], "4a4f57")
    for k in range(6): u = 1.2 + k * 2.1; q = lambda t: 2.7 * (t / 14) ** 1.5 + 0.07; [f.add([[s * 0.1, q(u + 0.9), u + 0.9], [s * 2.7, q(u), u], [s * 2.7, q(u + 0.6), u + 0.6], [s * 0.1, q(u + 1.5), u + 1.5]], [[0, 1, 2], [0, 2, 3], [0, 2, 1], [0, 3, 2]], "20e0ff", 1.0) for s in (-1, 1)]
    [f.box((s * 3.52, 1.42, 13.6), (0.12, 2.8, 0.7), "ffb11a", 0.8) for s in (-1, 1)]; [f.box((x, 1.2, 12), (0.18, 2.3, 0.18), "2c3036") for x in (-3, 0, 3)]; return f
@prop(40, False)
def gantry():        # start: spans 26 m
    f = Form(); [lattice(f, (s * 13.4, 0, 0), (s * 13.4, 9.6, 0), 1.0, "cfd4da", 6, 0.09) for s in (-1, 1)]; lattice(f, (-13.9, 9.0, 0), (13.9, 9.0, 0), 1.2, "cfd4da", 18, 0.09); return f
@prop(40)
def boardframe(): f = Form(); f.box((0, 7.6, 0), (12.4, 5.4, 0.35), "1b1e24"); [f.tube([[x, 0, -0.5], [x, 9, -0.5]], 0.22, "4b515a", 6) for x in (-3.6, 3.6)]; f.box((0, 4.75, 0.5), (11, 0.12, 0.7), "4b515a"); [f.box((x, 4.85, 0.75), (0.7, 0.1, 0.2), "fff1cc", 1.0) for x in (-4, 0, 4)]; return f
@prop(45)
def yacht(): 
    f = Form(); f.solid([[[0, 0.2, z], [w * 0.7, 0.2, z], [w, h, z], [0, h, z], [-w, h, z], [-w * 0.7, 0.2, z]] for z, w, h in ((-9, 2.3, 2.0), (-3, 2.7, 2.1), (4, 2.4, 2.4), (8, 1.2, 2.8), (10, 0.1, 3.0))], "f4f5f6"); f.solid([[[-1.7, 2.1, z], [1.7, 2.1, z], [1.4, h, z], [-1.4, h, z]] for z, h in ((-7, 3.9), (-1, 4.2), (3, 3.9), (5.5, 2.4))], "e6e9ec"); f.box((0, 3.3, -1.5), (3.5, 0.55, 8), "141b26"); f.box((0, 4.9, -3.5), (2.4, 1.1, 4.0), "eef0f2"); f.tube([[0, 5.4, -4], [0, 8.2, -4.6]], 0.08, "ccd0d4", 4); return f
@prop(40, False)
def arch():          # natural bridge over the road, 60 wide
    f = Form(); r = np.random.default_rng(3); t = np.linspace(0, math.pi, 17); mid = np.stack([-31 * np.cos(t), 27 * np.sin(t) ** 0.8 - 2, 3 * np.sin(t * 3)], 1); a = np.linspace(0, 2 * math.pi, 11)[:-1]; R = []
    for i, m in enumerate(mid): d = np.array([-math.cos(t[i]), math.sin(t[i]), 0]); w = 9.5 - 4.5 * math.sin(t[i]); j = 1 + 0.16 * np.sin(a * 3 + i * 0.7) + r.uniform(-0.08, 0.08, 10); R.append(m + (np.cos(a) * j * w)[:, None] * d + (np.sin(a) * j * w * 1.15)[:, None] * np.array([0, 0, 1.0]))
    f.solid(R, "ffffff"); return f
@prop(45)
def van():           # traffic
    f = Form(); f.solid([[[-0.95, 0.35, z], [0.95, 0.35, z], [0.97, y * 0.55, z], [0.82, y, z], [-0.82, y, z], [-0.97, y * 0.55, z]] for z, y in ((-2.45, 1.95), (-2.35, 2.05), (0.9, 2.05), (1.75, 1.25), (2.4, 1.05), (2.5, 0.75))], "ffffff"); f.solid([[[-0.84, 1.22, z], [0.84, 1.22, z], [0.80, y, z], [-0.80, y, z]] for z, y in ((0.92, 1.99), (1.80, 1.24))], "0f141a"); [f.box((s * 0.93, 1.55, -0.6), (0.06, 0.45, 2.6), "0f141a", 0, 0, 0, s * 0.18) for s in (-1, 1)]; f.box((0, 1.5, -2.46), (1.3, 0.5, 0.05), "0f141a"); [f.box((s * 0.75, 1.0, -2.47), (0.18, 0.4, 0.06), "ff2212", 1.0) for s in (-1, 1)]; [f.box((s * 0.68, 0.85, 2.47), (0.4, 0.16, 0.08), "fff4dc", 1.0) for s in (-1, 1)]; wheels(f, (-1.5, 1.55), 0.9, 0.36); return f
def wheels(f, zz, x, r):
    a = np.linspace(0, 2 * math.pi, 15)[:-1]
    for z in zz:
        for s in (-1, 1): f.solid([np.stack([np.full(14, s * (x + o)), r + np.sin(a) * r * q, z + np.cos(a) * r * q], 1) for o, q in ((-0.18, 1), (0.10, 1), (0.10, 0.6))], "121316"); f.solid([np.stack([np.full(14, s * (x + o)), r + np.sin(a) * r * 0.6, z + np.cos(a) * r * 0.6], 1) for o in (0.05, 0.11)], "9aa0a6")
@prop(45)
def lorry():
    f = Form(); f.box((0, 2.35, -1.3), (2.5, 2.9, 7.4), "ffffff"); f.box((0, 0.75, -0.6), (1.6, 0.35, 8.8), "1f2226"); f.solid([[[-1.2, 0.6, z], [1.2, 0.6, z], [1.15, y, z], [-1.15, y, z]] for z, y in ((2.6, 2.7), (3.4, 2.75), (4.3, 2.3), (4.55, 1.3), (4.6, 0.9))], "d7dbdf"); f.box((0, 2.05, 4.28), (2.0, 0.75, 0.3), "0f141a", 0, 0, -0.32); [f.box((s * 1.05, 0.85, -5.03), (0.3, 0.2, 0.06), "ff2212", 1.0) for s in (-1, 1)]; [f.box((s * 0.85, 0.9, 4.62), (0.4, 0.2, 0.06), "fff4dc", 1.0) for s in (-1, 1)]; wheels(f, (-3.6, -2.5, 3.3), 1.1, 0.5); return f
@prop(45)
def tyres(): f = Form(); a = np.linspace(0, 2 * math.pi, 13)[:-1]; [f.solid([np.stack([x + np.cos(a) * r, np.full(12, y + h), np.sin(a) * r], 1) for h, r in ((0, 0.36), (0.07, 0.42), (0.2, 0.42), (0.27, 0.36))], c) for i, x in enumerate((-1.7, -0.85, 0, 0.85, 1.7)) for y, c in ((0, "1b1c20"), (0.27, "e4e6e8" if i % 2 else "c01818"), (0.54, "1b1c20"))]; return f
@prop(45)
def bar():           # what sits on the roof of an interceptor; its two halves blink by themselves (green and blue tell the shader which)
    f = Form(); f.box((0, 0.05, 0), (1.12, 0.05, 0.30), "1a1c20"); f.box((-0.31, 0.12, 0), (0.44, 0.11, 0.24), "ff0810", 1.0); f.box((0.31, 0.12, 0), (0.44, 0.11, 0.24), "0a30ff", 1.0); f.box((0, 0.12, 0), (0.14, 0.10, 0.22), "e8edf2"); return f
@prop(45)
def spikes(): f = Form(); f.box((0, 0.03, 0), (7.4, 0.05, 0.55), "26292e"); [f.solid([[[x - 0.05, 0.05, z - 0.05], [x + 0.05, 0.05, z - 0.05], [x + 0.05, 0.05, z + 0.05], [x - 0.05, 0.05, z + 0.05]], [[x, 0.2, z]] * 4], "d8dde2") for x in np.arange(-3.5, 3.6, 0.32) for z in (-0.15, 0.15)]; [f.box((s * 3.8, 0.2, 0), (0.3, 0.4, 0.5), "ff5a10", 0.8) for s in (-1, 1)]; return f
@prop(50)
def wheel(): f = Form(); wheels(f, (0,), 0.0, 0.38); return f
# ---- what people have built there
def slab(f, x0, x1, y0, y1, z0, z1, c, g=0.0): f.box(((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2), (abs(x1 - x0), abs(y1 - y0), abs(z1 - z0)), c, g)
def hip(f, x0, x1, z0, z1, y, h, col, o=0.55):          # a hipped roof with a proper edge
    w = min(x1 - x0, z1 - z0) / 2; x0, x1, z0, z1 = x0 - o, x1 + o, z0 - o, z1 + o; m = w + o - 0.02; f.solid([[[x0, y - 0.16, z0], [x1, y - 0.16, z0], [x1, y - 0.16, z1], [x0, y - 0.16, z1]], [[x0, y, z0], [x1, y, z0], [x1, y, z1], [x0, y, z1]], [[x0 + m, y + h, z0 + m], [x1 - m, y + h, z0 + m], [x1 - m, y + h, z1 - m], [x0 + m, y + h, z1 - m]]], col)
    for z in np.arange(z0 + 0.5, z1, 0.62):          # tiles: ribs down the two long sides
        k = min(1.0, min(z - z0, z1 - z) / m); [f.tube([[xa, y + 0.05, z], [xa + sg * m * k, y + h * k + 0.05, z]], 0.085, col, 4) for xa, sg in ((x0, 1), (x1, -1))]
def windows(f, face, at, u, ys, w=1.0, h=1.35, frame="f2ede2", glass="1a2630", shutter=None, lit=0.0):          # face: x or z, at: where the wall is, out: which way
    ax, out = face
    for a in u:
        for y in ys:
            def b(du, dy, sw, sh, dep, c, g=0.0): f.box((at + out * dep / 2, y + dy, a + du) if ax == "x" else (a + du, y + dy, at + out * dep / 2), (abs(dep), sh, sw) if ax == "x" else (sw, sh, abs(dep)), c, g)
            b(0, 0, w + 0.22, h + 0.22, 0.10, frame); b(0, 0, w, h, 0.13, glass, lit); b(0, 0, 0.06, h, 0.16, frame); b(0, -h / 2 - 0.14, w + 0.4, 0.1, 0.28, frame)
            if shutter: [b(sg * (w / 2 + 0.36), 0, 0.48, h + 0.05, 0.14, shutter) for sg in (-1, 1)]
@prop(35, True, 5)
def villa():         # white, two floors, a terrace on arches; the road lies towards -x
    f = Form(); w = "efe6d6"; slab(f, -4, 5, -3, 6.2, -6, 3, w); slab(f, -2, 5, -3, 3.3, 3, 8.5, "e9dcc6"); hip(f, -4, 5, -6, 3, 6.2, 1.9, "b5643e"); hip(f, -2, 5, 3, 8.5, 3.3, 1.3, "b5643e"); windows(f, ("x", -1), -4, (-4.6, -1.5, 1.6), (4.7,), shutter="3f6b62"); windows(f, ("x", -1), -4, (-4.6,), (1.7,), shutter="3f6b62"); windows(f, ("x", -1), -2, (5.7,), (1.7,), 1.4, shutter="3f6b62"); [windows(f, ("z", s), z, (-1.5, 2.0), (4.7, 1.7), shutter="3f6b62") for s, z in ((-1, -6),)]; windows(f, ("z", 1), 3, (-1.5, 2.0), (4.7,), shutter="3f6b62"); slab(f, -4.09, -4, 0, 2.4, -0.1, 1.3, "5a3d2a"); slab(f, -4.4, -4, 2.5, 2.65, -0.5, 1.7, "b5643e")
    slab(f, -7.5, -4, -3, 0, -6, 3, "d8c8ac"); [slab(f, -7.5 + 0, -7.35, 0, 0.95, z, z + 0.16, w) for z in np.arange(-6, 3, 0.42)]; slab(f, -7.6, -7.25, 0.95, 1.08, -6, 3, w); [slab(f, -7.4, -7.1, 0, 2.7, z, z + 0.3, w) for z in (-6, -3, 0, 2.7)]; [slab(f, -7.6, -4, 2.7 + 0.0, 2.84, z, z + 0.12, "6b4a33") for z in np.arange(-6, 3, 0.7)]; slab(f, 2.4, 3.3, 7, 9.2, -3.2, -2.3, w); slab(f, 2.3, 3.4, 9.2, 9.35, -3.3, -2.2, "b5643e"); return f
@prop(35, True, 5)
def cottage(): f = Form(); slab(f, -3, 3, -3, 3.0, -4, 4, "e8d6bb"); hip(f, -3, 3, -4, 4, 3.0, 1.6, "a9573a"); windows(f, ("x", -1), -3, (-2.4, 2.4), (1.65,), shutter="33597a"); windows(f, ("z", -1), -4, (0,), (1.65,), shutter="33597a"); windows(f, ("z", 1), 4, (0,), (1.65,), shutter="33597a"); slab(f, -3.08, -3, 0, 2.2, -0.5, 0.5, "33597a"); slab(f, 1, 1.7, 3, 5.4, 1, 1.7, "e8d6bb"); return f
@prop(30, True, 5)
def lighthouse():
    f = Form(); a = np.linspace(0, 2 * math.pi, 21)[:-1]; R = lambda r, y: np.stack([np.cos(a) * r, np.full(20, y), np.sin(a) * r], 1); f.solid([R(5.2, -4), R(4.8, 0.6)], "a89880")
    for i in range(6): y = 0.6 + i * 3.1; r = lambda q: 2.6 - q * 0.058; f.solid([R(r(y), y), R(r(y + 3.1), y + 3.1)], "efe9dd" if i % 2 == 0 else "b8392a")
    f.solid([R(2.6, 19.2), R(2.6, 19.5)], "2c3036"); f.solid([R(1.2, 19.5), R(1.2, 21.6)], "fff0c4", 0.9); f.solid([R(1.7, 21.6), R(0.1, 23.2)], "b8392a"); [f.tube([[math.cos(t) * 2.5, 19.5, math.sin(t) * 2.5], [math.cos(t) * 2.5, 20.5, math.sin(t) * 2.5]], 0.04, "2c3036", 4) for t in a[::2]]; f.solid([R(2.53, 20.45), R(2.53, 20.55)], "2c3036"); return f
@prop(45, False)
def sail(): f = Form(); f.solid([[[0, -0.2, z], [w * 0.6, -0.2, z], [w, 0.9, z], [0, 1.0, z], [-w, 0.9, z], [-w * 0.6, -0.2, z]] for z, w in ((-4, 0.9), (-1, 1.4), (2, 1.2), (5, 0.08))], "f2f3f3"); f.tube([[0, 0.8, 0.8], [0, 12, 0.6]], 0.07, "d8d2c4", 5); [f.add(V, [[0, 1, 2], [0, 2, 1]], "faf6ec") for V in ([[0, 1.8, 0.7], [0.5, 1.8, -3.8], [0, 11.5, 0.6]], [[0, 1.4, 1.2], [0.4, 1.4, 4.8], [0, 10.0, 0.9]])]; return f
@prop(45)
def pole():          # carries wires; their places are known to tracks.py
    f = Form(); f.tube([[0, -1, 0], [0, 9.2, 0]], [0.17, 0.11], "5b4636", 7); [f.box((0, y, 0), (w, 0.13, 0.12), "4d3b2e") for y, w in ((8.6, 2.4), (7.8, 1.8))]; [f.tube([[x, y, 0], [x, y + 0.24, 0]], 0.05, "a8c0b8", 5) for y, xs in ((8.66, (-1.1, 0, 1.1)), (7.86, (-0.8, 0.8))) for x in xs]; f.tube([[0.05, 6.0, 0.25], [0.05, 7.0, 0.25]], 0.22, "7f868c", 8); return f
@prop(45)
def fence(): f = Form(); [f.box((0, 0.45, z), (0.12, 1.3, 0.12), "7a6048") for z in (-3, -1, 1, 3)]; [f.box((0.05, y, 0), (0.05, 0.14, 6.6), "8a6e52", 0, 0, q) for y, q in ((0.45, 0.01), (0.85, -0.012))]; return f
@prop(45)
def stop():          # a bus shelter; open towards -x
    f = Form(); slab(f, 1.0, 1.06, 0.2, 2.4, -2, 2, "5f7f8c"); [slab(f, x, x + 0.1, 0, 2.5, z, z + 0.1, "2d3238") for x in (-0.6, 1.0) for z in (-2.05, 1.95)]; slab(f, -0.9, 1.2, 2.5, 2.62, -2.2, 2.2, "2d3238"); slab(f, 0.4, 0.9, 0.45, 0.53, -1.6, 0.6, "8a5f3c"); slab(f, -0.4, 0.8, 0.5, 2.2, 1.9, 2.02, "f4efe0", 0.55); slab(f, -0.42, 0.82, 0.4, 0.5, 1.88, 2.04, "2d3238"); return f
@prop(40, True, 6)
def fuel():          # petrol station: canopy, pumps, shop; the road lies towards -x
    f = Form(); slab(f, -7, 7, 5.0, 5.9, -9, 9, "e9e4da"); slab(f, -7.06, 7.06, 5.25, 5.7, -9.06, 9.06, "c8331f", 0.15); [slab(f, x, x + 0.45, 0, 5, z, z + 0.45, "d9d4ca") for x in (-3.4, 3.0) for z in (-6, 5.6)]; [slab(f, x, x + 2.6, -0.4, 0.16, z - 1.6, z + 1.6, "a8a49a") for x in (-4.4, 1.9) for z in (-4.5, 0, 4.5)]
    for x in (-3.1, 3.2):
        for z in (-4.5, 0, 4.5): slab(f, x - 0.3, x + 0.3, 0.1, 1.7, z - 0.45, z + 0.45, "c8331f"); slab(f, x - 0.33, x + 0.33, 1.1, 1.5, z - 0.32, z + 0.32, "dfe8e4", 0.35); slab(f, x - 0.34, x + 0.34, 1.7, 1.95, z - 0.45, z + 0.45, "f2ede2")
    slab(f, 13, 21, -1, 3.6, -8, 8, "e0d4bf"); slab(f, 12.8, 21.2, 3.6, 4.1, -8.2, 8.2, "c8331f"); slab(f, 12.93, 13, 0.5, 2.9, -7, 1, "28343c", 0.25); slab(f, 12.92, 13, 0.1, 2.7, 2, 4, "28343c", 0.25); [slab(f, 12.88, 13, 0.4, 3.0, z, z + 0.1, "e9e4da") for z in np.arange(-7, 1.2, 1.33)]; slab(f, -11, -10.6, -0.5, 7.5, 11, 11.4, "d9d4ca"); slab(f, -11, -10.6, -0.5, 7.5, 13.6, 14, "d9d4ca"); slab(f, -11.05, -10.55, 4.4, 8.2, 10.8, 14.2, "c8331f", 0.2); slab(f, -11.1, -10.5, 7.0, 7.9, 11.2, 13.8, "f6f0e2", 0.4); [slab(f, -11.1, -10.5, y, y + 0.5, 11.4, 13.6, "1b1e24") for y in (4.8, 5.8)]; return f
@prop(40, True, 5)
def shack(): f = Form(); slab(f, -3, 3, -1, 2.9, -4, 4, "8a6a4e"); [slab(f, -3.05, -3, 0, 2.9, z, z + 0.05, "6d523c") for z in np.arange(-4, 4, 0.5)]; f.box((0.0, 3.35, 0), (7.2, 0.14, 9.0), "9c5a40", 0, 0, 0, 0.13); windows(f, ("x", -1), -3, (-2.2, 2.3), (1.6,), 1.2, 0.9, "5c4431"); slab(f, -3.07, -3, 0, 2.2, -0.5, 0.5, "4c382a"); [slab(f, -5.4, -5.25, -1, 2.55, z, z + 0.15, "6d523c") for z in (-3.8, -1.3, 1.2, 3.7)]; slab(f, -5.6, -3, 2.55, 2.65, -4.2, 4.2, "9c5a40"); slab(f, -5.4, -3, -0.4, 0.05, -4, 4, "7a5d44"); f.tube([[2, 3, 2], [2, 4.6, 2]], 0.16, "5a5e62", 7); return f
@prop(40, True, 5)
def motel():         # a row of rooms under one roof
    f = Form(); slab(f, -4, 4, -1, 3.2, -14, 14, "d9b98e"); slab(f, -6.2, 4.4, 3.2, 3.6, -14.4, 14.4, "7d3d2c"); [slab(f, -6.0, -5.8, -0.5, 3.2, z, z + 0.2, "f0e6d2") for z in np.arange(-14, 14.1, 4.0)]; [slab(f, -4.06, -4, 0.05, 2.3, z + 0.4, z + 1.4, "2f6a70") for z in np.arange(-13.6, 13, 4.0)]; windows(f, ("x", -1), -4, np.arange(-11.2, 13, 4.0), (1.45,), 1.5, 1.1, "f0e6d2", "ffd89a", None, 0.35); [slab(f, -4.7, -4.1, -0.1, 0.5, z, z + 0.7, "5c7a86") for z in np.arange(-10.5, 13, 8)]; return f
@prop(45)
def windpump():
    f = Form(); [f.tube([[x * 1.7, 0, z * 1.7], [x * 0.25, 9.5, z * 0.25]], 0.07, "8a8078", 4) for x in (-1, 1) for z in (-1, 1)]; [f.tube([[x * q, y, z * q], [x2 * q2, y + 2.4, z2 * q2]], 0.03, "8a8078", 3) for y, q, q2 in ((0.2, 1.67, 1.3), (2.6, 1.3, 0.92), (5.0, 0.92, 0.55)) for x, z, x2, z2 in ((-1, -1, 1, -1), (1, -1, 1, 1), (1, 1, -1, 1), (-1, 1, -1, -1))]
    for i in range(16): a = i * math.pi / 8; c, s = math.cos(a), math.sin(a); f.add([[-0.5, 9.8 + s * 0.45, c * 0.45], [-0.62, 9.8 + math.sin(a + 0.28) * 0.5, math.cos(a + 0.28) * 0.5], [-0.62, 9.8 + math.sin(a + 0.20) * 1.75, math.cos(a + 0.20) * 1.75], [-0.45, 9.8 + s * 1.75, c * 1.75]], [[0, 1, 2], [0, 2, 3], [0, 2, 1], [0, 3, 2]], "b9b2a6")
    f.tube([[-0.5, 9.8, 0], [2.6, 9.8, 0]], 0.06, "8a8078", 5); f.add([[1.8, 9.4, 0], [3.2, 9.0, 0], [3.2, 10.6, 0], [1.8, 10.2, 0]], [[0, 1, 2], [0, 2, 3], [0, 2, 1], [0, 3, 2]], "a8432e"); a = np.linspace(0, 2 * math.pi, 15)[:-1]; R = lambda r, y: np.stack([4 + np.cos(a) * r, np.full(14, y), np.sin(a) * r], 1); f.solid([R(1.7, 0), R(1.7, 1.5)], "7d8286"); f.solid([R(1.6, 1.51), R(1.6, 1.52)], "2a4650"); return f
@prop(45)
def barrel(): f = Form(); a = np.linspace(0, 2 * math.pi, 13)[:-1]; R = lambda r, y: np.stack([np.cos(a) * r, np.full(12, y), np.sin(a) * r], 1); f.solid([R(0.29, 0), R(0.3, 0.3), R(0.31, 0.31), R(0.3, 0.33), R(0.3, 0.6), R(0.31, 0.61), R(0.3, 0.63), R(0.29, 0.92)], "ffffff"); return f
@prop(45)
def crates(): f = Form(); [(f.box((x, y + 0.45, z), (0.9, 0.9, 0.9), "8a6a45", 0, q), f.box((x, y + 0.45, z), (0.94, 0.1, 0.94), "6e5236", 0, q)) for x, y, z, q in ((0, 0, 0, 0.1), (1.0, 0, 0.1, -0.1), (0.4, 0.9, 0.05, 0.35), (0.2, 0, 1.05, 0.05))]; return f
# ---- the street at night
@prop(40)
def vending(): f = Form(); slab(f, -0.4, 0.4, 0, 1.9, -0.55, 0.55, "e8eaee"); slab(f, -0.43, -0.4, 0.75, 1.75, -0.48, 0.2, "cfeaff", 0.8); [slab(f, -0.45, -0.42, y, y + 0.2, z, z + 0.09, c, 0.4) for y in (0.82, 1.13, 1.44) for z, c in ((-0.42, "ff4a4a"), (-0.28, "ffd23a"), (-0.14, "35c46a"), (0.0, "3a7bff"))]; slab(f, -0.43, -0.4, 0.2, 0.42, -0.4, 0.1, "15181c"); slab(f, -0.43, -0.4, 0.9, 1.4, 0.28, 0.46, "2a2e34"); return f
@prop(40)
def stall():         # noodles under a striped cloth; the counter looks at -x
    f = Form(); slab(f, -0.9, 0.9, 0, 1.0, -1.7, 1.7, "7a4a32"); slab(f, -1.1, 1.0, 1.0, 1.08, -1.8, 1.8, "a9784e"); [slab(f, x, x + 0.07, 0, 2.6, z, z + 0.07, "33302e") for x in (-1.0, 0.95) for z in (-1.8, 1.73)]
    for i in range(9): z = -2.0 + i * 4.0 / 9; c = "d8362a" if i % 2 == 0 else "f4ead8"; f.solid([[[-1.7, 2.35, z], [-1.7, 2.35, z + 4.0 / 9], [-1.7, 2.41, z + 4.0 / 9], [-1.7, 2.41, z]], [[1.2, 2.85, z], [1.2, 2.85, z + 4.0 / 9], [1.2, 2.91, z + 4.0 / 9], [1.2, 2.91, z]]], c, 0.12); slab(f, -1.72, -1.68, 2.12, 2.4, z, z + 4.0 / 9, c, 0.2)
    slab(f, 0.7, 0.8, 1.2, 2.3, -1.6, 1.6, "ffcf8a", 0.55); [f.tube([[x, 1.08, z], [x, 1.4, z]], 0.16, "8d9298", 9) for x, z in ((0.1, -0.9), (0.2, 0.2))]; [slab(f, -1.75, -1.45, 0.55, 0.62, z, z + 0.3, "2a2623") for z in (-1.2, -0.2, 0.8)]; return f
@prop(40)
def lantern(): f = Form(); a = np.linspace(0, 2 * math.pi, 11)[:-1]; R = lambda r, y: np.stack([np.cos(a) * r, np.full(10, y), np.sin(a) * r], 1); f.solid([R(0.16, -0.72), R(0.27, -0.6), R(0.32, -0.42), R(0.27, -0.22), R(0.16, -0.1)], "ff5a3a", 0.85); f.solid([R(0.14, -0.1), R(0.14, -0.03)], "221a18"); f.solid([R(0.14, -0.78), R(0.14, -0.72)], "221a18"); return f
@prop(45)
def lights(): f = Form(); f.tube([[0, 0, 0], [0, 5.4, 0], [-3.4, 5.7, 0]], [0.10, 0.08, 0.06], "3b4048", 7); f.box((-3.2, 5.6, 0), (1.2, 0.42, 0.34), "15171b"); [f.box((-3.55 + i * 0.35, 5.6, -0.18), (0.26, 0.26, 0.05), c, g) for i, (c, g) in enumerate((("2bff88", 0.9), ("4a3a14", 0.0), ("4a1414", 0.0)))]; f.box((-0.05, 2.4, -0.1), (0.3, 0.7, 0.25), "15171b"); return f
@prop(45)
def bench(): f = Form(); [slab(f, x, x + 0.13, 0.42, 0.47, -0.9, 0.9, "80583a") for x in (-0.2, -0.05, 0.1)]; slab(f, 0.27, 0.31, 0.6, 0.9, -0.9, 0.9, "80583a"); [slab(f, -0.2, 0.3, 0, 0.42, z, z + 0.06, "2d3238") for z in (-0.75, 0.7)]; return f
def person(f, pose, coat, legs, hair="1c1714", skin="c99878", bag=None):          # somebody standing about, looking at -x
    L, R = pose; hips = np.array([0, 0.92, 0]); [f.tube([[0, 0.92, s * 0.09], [k[0], 0.50, s * 0.10], [k[1], 0.07, s * 0.11]], [0.088, 0.065, 0.045], legs, 8) for s, k in ((-1, L), (1, R))]; [f.box((k[1] - 0.05, 0.04, s * 0.11), (0.26, 0.08, 0.10), "17181b") for s, k in ((-1, L), (1, R))]
    a = np.linspace(0, 2 * math.pi, 13)[:-1]; O = lambda y, x, z, c=0.0: np.stack([c + np.cos(a) * x, np.full(12, y), np.sin(a) * z], 1); f.solid([O(0.82, 0.13, 0.18), O(0.98, 0.125, 0.17), O(1.12, 0.12, 0.16), O(1.32, 0.135, 0.205), O(1.42, 0.12, 0.20), O(1.48, 0.07, 0.09)], coat); f.solid([O(1.45, 0.05, 0.05), O(1.55, 0.05, 0.05)], skin); f.solid([O(1.52, 0.05, 0.045, -0.01), O(1.58, 0.085, 0.07, -0.01), O(1.67, 0.10, 0.078), O(1.74, 0.09, 0.07), O(1.78, 0.03, 0.03)], skin); f.solid([O(1.60, 0.085, 0.082, 0.035), O(1.69, 0.10, 0.088, 0.02), O(1.77, 0.09, 0.075, 0.012), O(1.81, 0.03, 0.03, 0.01)], hair)
    return O
@prop(50)
def folk1(): f = Form(); person(f, ((-0.04, 0.02), (0.02, 0.06)), "ffffff", "2b3040"); [f.tube([[0, 1.38, s * 0.20], [0.02, 1.12, s * 0.27], [-0.05, 0.90, s * 0.25]], [0.055, 0.045, 0.035], "ffffff", 7) for s in (-1, 1)]; return f
@prop(50)
def folk2(): f = Form(); person(f, ((0.0, 0.04), (-0.05, 0.0)), "ffffff", "4a4238", "3a2418", "a8765a"); f.tube([[0, 1.38, 0.2], [0.02, 1.15, 0.28], [-0.24, 1.22, 0.16]], [0.055, 0.045, 0.035], "ffffff", 7); f.tube([[0, 1.38, -0.2], [0.02, 1.15, -0.28], [-0.24, 1.24, -0.10]], [0.055, 0.045, 0.035], "ffffff", 7); f.box((-0.29, 1.28, 0.03), (0.02, 0.15, 0.08), "bfe4ff", 0.8); return f
@prop(50)
def folk3(): f = Form(); person(f, ((-0.05, 0.03), (0.03, 0.05)), "ffffff", "1d2026", "111111", "7a4f38"); f.tube([[0, 1.40, 0.2], [-0.05, 1.62, 0.33], [0.02, 1.92, 0.30]], [0.055, 0.045, 0.035], "ffffff", 7); f.tube([[0, 1.40, -0.2], [-0.06, 1.60, -0.34], [0.0, 1.88, -0.28]], [0.055, 0.045, 0.035], "ffffff", 7); return f
# ---- things that move, and what warns of them
@prop(45)
def signal():        # two lamps and a triangle: something may happen here. The lamps are a part of their own.
    f = Form(); f.tube([[0, -0.6, 0], [0, 3.0, 0]], 0.06, "8f959b", 7); f.solid([[[math.cos(a) * 0.62, 3.1 + math.sin(a) * 0.62, z] for a in (math.pi / 2, math.pi * 7 / 6, math.pi * 11 / 6)] for z in (-0.02, 0.02)], "d42a1c"); f.solid([[[math.cos(a) * 0.42, 3.1 + math.sin(a) * 0.42, z] for a in (math.pi / 2, math.pi * 7 / 6, math.pi * 11 / 6)] for z in (-0.035, 0.035)], "f8f4e8"); slab(f, -0.04, 0.04, 3.02, 3.32, -0.05, 0.05, "17181b"); slab(f, -0.04, 0.04, 2.92, 2.98, -0.05, 0.05, "17181b"); f.box((0, 2.2, 0), (1.15, 0.5, 0.1), "17181b"); return f
@prop(45, False)
def flash(): f = Form(); a = np.linspace(0, 2 * math.pi, 13)[:-1]; [f.solid([np.stack([s * 0.33 + np.cos(a) * 0.19, 2.2 + np.sin(a) * 0.19, np.full(12, z)], 1) for z in (-0.09, 0.09)], c, 1.0) for s, c in ((-1, "ff1408"), (1, "ff1408"))]; return f
@prop(45)
def rails():         # 80 m of track along x, across the road
    f = Form(); [slab(f, -40, 40, -0.02, 0.05, z - 0.05, z + 0.05, "9aa0a6") for z in (-0.72, 0.72)]; [slab(f, x, x + 0.26, -0.3, -0.05, -1.3, 1.3, "4d3b2e") for s in (-1, 1) for x in s * np.arange(12.5, 40, 0.9)]; return f
@prop(45)
def gate(): f = Form(); [f.box((0, 0.55 + (i % 2) * 0.0, -4.4 + i * 0.8), (0.1, 0.16, 0.8), "d42a1c" if i % 2 else "f4efe4") for i in range(12)]; [f.box((0, 0.95, -4.4 + i * 0.8), (0.1, 0.16, 0.8), "f4efe4" if i % 2 else "d42a1c") for i in range(12)]; [slab(f, -0.05, 0.05, -0.2, 1.05, z, z + 0.1, "3b4048") for z in (-4.6, -2, 2, 4.5)]; return f
@prop(40, True, 8)
def portal():        # a tunnel mouth in stone, looking at -x
    f = Form(); t = np.linspace(0, math.pi, 13); I = np.concatenate([[[2.6, 0]], np.stack([2.6 * np.cos(t), 3.0 + 2.4 * np.sin(t)], 1), [[-2.6, 0]]]); O = np.concatenate([[[6, 0]], np.stack([np.clip(8 * np.cos(t), -6, 6), 3 + np.clip(8 * np.sin(t), 0, 5)], 1), [[-6, 0]]]); O[1:-1, 1] = np.maximum(O[1:-1, 1], 3.0)
    for i in range(len(I) - 1): f.solid([[[x, *I[i]][0:1] + [I[i][1], I[i][0]], [x, I[i + 1][1], I[i + 1][0]], [x, O[i + 1][1], O[i + 1][0]], [x, O[i][1], O[i][0]]] for x in (0.0, 8.0)], "b8a890" if i % 2 else "a89880")
    slab(f, 2.0, 2.1, -0.2, 5.6, -2.7, 2.7, "050506"); slab(f, -0.3, 8, 8.0, 8.8, -6.4, 6.4, "c4b59c"); [slab(f, 0, 14, -2, 5.5, s * 6, s * 13, "a89880") for s in (-1, 1)]; return f
def bogie(f, x, c="17181b"):
    a = np.linspace(0, 2 * math.pi, 13)[:-1]
    for z in (-0.72, 0.72): [f.solid([np.stack([x + dx + np.cos(a) * 0.42, 0.47 + np.sin(a) * 0.42, np.full(12, z + o)], 1) for o in (-0.06, 0.06)], "55595e") for dx in (-0.85, 0.85)]; slab(f, x - 1.2, x + 1.2, 0.45, 0.85, z - 0.18 + (0.2 if z > 0 else -0.2), z + 0.18 + (0.2 if z > 0 else -0.2), c)
@prop(40)
def loco():          # nose towards +x, 14 long
    f = Form(); slab(f, -7, 7, 0.95, 1.35, -1.45, 1.45, "2a2d32"); slab(f, -6.4, 2.6, 1.35, 3.7, -1.05, 1.05, "b8391f"); slab(f, -6.5, 2.6, 2.3, 2.75, -1.08, 1.08, "f0c33a"); [slab(f, x, x + 0.9, 1.6, 2.15, -1.09, 1.09, "3a2620") for x in np.arange(-6, 2, 1.4)]; slab(f, 2.6, 5.0, 1.35, 4.3, -1.42, 1.42, "b8391f"); slab(f, 2.5, 5.1, 4.3, 4.45, -1.5, 1.5, "2a2d32"); slab(f, 3.0, 4.6, 3.0, 3.95, -1.45, 1.45, "121a22"); slab(f, 4.98, 5.03, 3.0, 3.95, -1.2, 1.2, "121a22"); f.solid([[[x, 1.35, -w], [x, h, -w], [x, h, w], [x, 1.35, w]] for x, h, w in ((5.0, 2.7, 1.05), (6.4, 2.6, 1.0), (6.8, 2.2, 0.8))], "b8391f"); [slab(f, 6.7, 6.86, 2.0, 2.3, z - 0.16, z + 0.16, "fff4d0", 1.0) for z in (-0.4, 0.4)]; slab(f, 4.9, 5.12, 4.0, 4.25, -0.3, 0.3, "fff4d0", 1.0); slab(f, 6.6, 7.2, 0.4, 1.0, -1.3, 1.3, "f0c33a"); f.tube([[-1, 3.7, 0], [-1, 4.2, 0]], 0.25, "2a2d32", 8); [bogie(f, x) for x in (-4.6, 4.4)]; return f
@prop(40)
def wagon(): f = Form(); slab(f, -6, 6, 0.95, 1.25, -1.4, 1.4, "2a2d32"); f.solid([[[x, 1.25, -1.1 - o], [x, 3.3, -1.45], [x, 3.3, 1.45], [x, 1.25, 1.1 + o]] for x, o in ((-5.8, 0.2), (5.8, 0.2))], "ffffff"); [slab(f, x, x + 0.14, 1.25, 3.35, -1.5, 1.5, "d8d8d8") for x in np.arange(-5.8, 5.9, 1.45)]; blob(f, (0, 3.1, 0), (5.2, 0.75, 1.2), "4a3c30", 6, 12, 0.2, 0.3); [bogie(f, x) for x in (-4.2, 4.2)]; slab(f, -6.6, 6.6, 0.98, 1.12, -0.1, 0.1, "2a2d32"); return f
@prop(40)
def tram():          # 24 long, lit from inside
    f = Form()
    for x0 in (-12, 0.3): slab(f, x0, x0 + 11.7, 0.45, 1.5, -1.25, 1.25, "e8ecef"); slab(f, x0, x0 + 11.7, 0.75, 1.0, -1.27, 1.27, "0fb8c9", 0.5); slab(f, x0 + 0.1, x0 + 11.6, 1.5, 2.75, -1.2, 1.2, "ffe9b8", 0.55); slab(f, x0, x0 + 11.7, 2.75, 3.25, -1.25, 1.25, "e8ecef"); [slab(f, x, x + 0.12, 1.5, 2.75, -1.25, 1.25, "20252c") for x in np.arange(x0, x0 + 11.8, 1.45)]; [bogie(f, x0 + q) for q in (2.4, 9.3)]; [slab(f, x0 + q, x0 + q + 1.2, 3.25, 3.5, -0.8, 0.8, "8a9098") for q in (2, 8)]
    slab(f, -0.4, 0.4, 0.6, 3.1, -1.05, 1.05, "20252c"); [slab(f, s * 12.02, s * 12.0, 1.5, 2.75, -1.1, 1.1, "10161e") for s in (-1, 1)]; [slab(f, 12.0, 12.06, 1.0, 1.25, z - 0.2, z + 0.2, "fffbe8", 1.0) for z in (-0.85, 0.85)]; slab(f, 12.0, 12.05, 2.85, 3.15, -0.7, 0.7, "ffb11a", 1.0); [slab(f, -12.06, -12.0, 1.0, 1.25, z - 0.2, z + 0.2, "ff1a10", 1.0) for z in (-0.85, 0.85)]; f.tube([[2, 3.4, 0], [3.2, 4.4, 0], [2.4, 5.2, 0]], 0.05, "3b4048", 4); slab(f, 2.2, 2.6, 5.2, 5.25, -0.8, 0.8, "3b4048"); return f
@prop(40)
def mono():          # one car of the overhead train, 14 long, along z, hangs over a beam
    f = Form(); f.solid([[[-1.35, 0.1, z], [1.35, 0.1, z], [1.45 * k, 1.2, z], [1.15 * k, h, z], [-1.15 * k, h, z], [-1.45 * k, 1.2, z]] for z, h, k in ((-7, 2.6, 0.96), (-6.5, 2.9, 1), (6.5, 2.9, 1), (7, 2.6, 0.96))], "dfe5ea"); slab(f, -1.44, 1.44, 1.25, 2.15, -6.4, 6.4, "ffe6b0", 0.6); [slab(f, -1.47, 1.47, 1.25, 2.15, z, z + 0.16, "20252c") for z in np.arange(-6.4, 6.4, 1.6)]; slab(f, -1.46, 1.46, 0.7, 0.85, -6.8, 6.8, "ff2a6d", 0.7); return f
@prop(40)
def girder(): f = Form(); [slab(f, x, x + 0.9, y, y + 0.07, -5.5, 5.5, "ffffff") for x in (-0.45,) for y in (0, 0.93)]; slab(f, -0.05, 0.05, 0, 1.0, -5.5, 5.5, "ffffff"); [slab(f, -0.4, 0.4, 0.05, 0.95, z, z + 0.05, "e0e0e0") for z in np.arange(-5, 5.1, 1.25)]; return f
@prop(40, False)
def mast():          # a slewing crane without its arm: foot, tower, cab (the arm is a part of its own)
    f = Form(); f.box((0, 0.4, 0), (4.4, 0.8, 4.4), "8d8f92"); lattice(f, (0, 0.8, 0), (0, 19, 0), 1.6, "f0a21c", 12, 0.10); f.box((0, 19.4, 0), (2.4, 0.7, 2.4), "3b4048"); return f
@prop(40, False)
def jib():           # turns about its own origin; the hook hangs 13 out, towards -x
    f = Form(); lattice(f, (2, 1.5, 0), (-17, 1.5, 0), 1.3, "f0a21c", 14, 0.08); lattice(f, (2, 1.5, 0), (8, 1.5, 0), 1.3, "f0a21c", 5, 0.08); lattice(f, (0, 0, 0), (0, 5.5, 0), 1.0, "f0a21c", 4, 0.08); f.box((7, 0.7, 0), (2.4, 1.9, 1.8), "8d8f92"); f.box((-1.2, 0.2, 1.4), (1.8, 1.8, 1.3), "e8ecef"); f.box((-2.12, 0.4, 1.4), (0.05, 1.0, 1.1), "17222c"); [f.tube([[0, 5.5, 0], [x, 2.1, 0]], 0.05, "3b4048", 3) for x in (-15, 7)]; f.box((-17.2, 1.8, 0), (0.4, 0.4, 0.4), "ff2a1c", 1.0); return f
@prop(45)
def cushion():       # where two ways part: a nose of barrels and an arrow each way, looking at -z
    f = Form(); a = np.linspace(0, 2 * math.pi, 15)[:-1]
    for x, z in ((0, -1.6), (-0.7, -0.5), (0.7, -0.5), (-1.2, 0.7), (0, 0.7), (1.2, 0.7)): [f.solid([np.stack([x + np.cos(a) * r0, np.full(14, y0), z + np.sin(a) * r0], 1), np.stack([x + np.cos(a) * r1, np.full(14, y1), z + np.sin(a) * r1], 1)], c) for y0, y1, r0, r1, c in ((0, 0.5, 0.55, 0.52, "e8a21a"), (0.5, 0.75, 0.52, 0.5, "f4efe4"), (0.75, 1.15, 0.5, 0.46, "e8a21a"))]
    return f
@prop(45)
def way(): f = Form(); [f.tube([[x, 0, 0], [x, 2.7, 0]], 0.07, "6d523c", 6) for x in (-0.9, 0.9)]; f.box((0, 2.2, -0.05), (2.5, 0.8, 0.07), "8a6a4a"); f.solid([[[x, 2.2 + y, z] for x, y in ((-0.85, 0.10), (0.25, 0.10), (0.25, 0.30), (0.95, 0.0), (0.25, -0.30), (0.25, -0.10), (-0.85, -0.10))] for z in (-0.10, -0.12)], "f4e6c4", 0.35); return f
LETTER = {"F": "111100110100100", "U": "101101101101111", "P": "111101111100100", "O": "111101101101111", "L": "100100100100111", "I": "111010010010111", "C": "111100100100111", "E": "111100110100111"}
def word(f, s, x, y, z0, k, c, g):          # letters out of small blocks, read from -x; they run towards +z
    n = len(s) * 4 - 1; [slab(f, x - 0.06, x, y + (4 - i // 3) * k, y + (5 - i // 3) * k, z0 - n * k / 2 + (j * 4 + i % 3) * k, z0 - n * k / 2 + (j * 4 + i % 3 + 1) * k, c, g) for j, l in enumerate(s) for i, b in enumerate(LETTER[l]) if b == "1"]
@prop(45)
def precinct():      # a small police station: two garage doors, an office, a mast; the road lies towards -x
    f = Form(); slab(f, -3.5, 4, -2, 4.2, -8, 8, "d9d4c8"); slab(f, -3.8, 4.2, 4.2, 4.6, -8.3, 8.3, "2b3340"); slab(f, -3.56, -3.5, 3.0, 4.2, -8, 8, "1c3f8f"); word(f, "POLICE", -3.56, 3.22, 0.0, 0.16, "eaf2ff", 0.9)
    for z in (1.2, 5.2): slab(f, -3.55, -3.45, -0.3, 2.7, z - 1.6, z + 1.6, "12161c"); slab(f, -3.52, -3.44, 0.0, 2.6, z - 1.45, z + 1.45, "ffe2a8", 0.35); [slab(f, -3.58, -3.5, 2.2 - q * 0.42, 2.24 - q * 0.42, z - 1.5, z + 1.5, "6c737c") for q in range(2)]
    slab(f, -3.55, -3.45, -0.3, 2.3, -3.6, -2.5, "1c3f8f"); slab(f, -3.55, -3.45, 0.9, 2.3, -7.2, -4.2, "bfe0ff", 0.5); [slab(f, -3.6, -3.5, 0.9, 2.3, z, z + 0.1, "2b3340") for z in (-7.2, -6.2, -5.2, -4.3)]; slab(f, -4.6, -3.5, 2.5, 2.62, -4.0, -2.1, "2b3340")
    f.tube([[1, 4.6, -6], [1, 12.0, -6]], [0.12, 0.05], "8f959b", 6); f.box((1, 12.1, -6), (0.2, 0.2, 0.2), "ff2a1c", 1.0); [f.box((x, 5.0, z), (1.4, 0.9, 1.2), "9aa0a6") for x, z in ((1.5, 2.0), (1.5, 5.0))]; return f
@prop(45)
def beacon():        # a blue lamp on a post with a plate: the police park here
    f = Form(); f.tube([[0, -0.5, 0], [0, 4.3, 0]], 0.08, "3b4048", 7); f.box((0, 4.5, 0), (0.5, 0.42, 0.5), "2f6bff", 1.0); f.box((0, 4.76, 0), (0.62, 0.1, 0.62), "20252c"); slab(f, -0.10, 0.0, 2.9, 3.75, -1.35, 1.35, "1c3f8f"); word(f, "POLICE", -0.10, 3.10, 0.0, 0.098, "eaf2ff", 0.8); return f
@prop(45)
def fuel():          # a gas station: a lit roof over three pumps, a shop behind it, a price board at the road; the road lies towards -x
    f = Form(); slab(f, -6.2, 3.6, 4.7, 5.5, -8.2, 8.2, "e9ecef"); slab(f, -6.3, 3.7, 4.95, 5.25, -8.3, 8.3, "e0451b", 0.55); slab(f, -5.7, 3.1, 4.66, 4.70, -7.7, 7.7, "fff4da", 0.9); word(f, "FUEL", -6.3, 5.62, 0.0, 0.26, "ffd9a0", 1.0)
    for z in (-5.6, 0.0, 5.6): slab(f, -1.7, -0.3, -0.1, 0.18, z - 1.5, z + 1.5, "b9bec4"); slab(f, -1.15, -0.85, 0.1, 4.7, z - 0.9, z - 0.6, "cfd4d8"); slab(f, -1.35, -0.65, 0.18, 1.85, z + 0.1, z + 1.0, "e0451b"); slab(f, -1.38, -0.62, 1.10, 1.60, z + 0.2, z + 0.9, "dff2ff", 0.7); [f.tube([[x, 1.2, z + 1.02], [x * 1.0, 0.5, z + 1.25], [x, 0.9, z + 0.95]], 0.025, "15181c", 5) for x in (-1.2, -0.8)]
    slab(f, 8.0, 13.5, -0.2, 3.6, -7.5, 7.5, "d8d3c8"); slab(f, 7.7, 13.8, 3.6, 4.0, -7.8, 7.8, "2b3340"); slab(f, 7.94, 8.0, 0.5, 2.9, -6.8, 1.6, "ffe6b4", 0.75); slab(f, 7.92, 8.0, 0.0, 2.6, 2.4, 3.9, "ffe6b4", 0.6); [slab(f, 7.90, 7.98, 0.5, 2.9, z, z + 0.08, "2b3340") for z in (-6.8, -4.7, -2.6, -0.5, 1.55)]; slab(f, 7.6, 8.0, 3.0, 3.5, -7.5, 7.5, "e0451b", 0.45)
    [f.box((7.2, 0.6, z), (0.8, 1.2, 0.8), c) for z, c in ((5.0, "3a7bd5"), (6.0, "d5a03a"))]; [slab(f, x, x + 0.25, -0.2, 6.4, -0.12, 0.12, "8f959b") for x in (-9.9, -7.75)]; slab(f, -10.0, -7.4, 3.3, 6.6, -0.2, 0.2, "e0451b"); [slab(f, -9.75, -7.65, y, y + 0.7, -0.24, 0.24, "ffe9bd", 0.8) for y in (3.6, 4.6, 5.6)]; return f
@prop(45)
def boom():          # a barrier, hinged at its own origin, reaching towards +z
    f = Form(); slab(f, -0.28, 0.28, -0.9, 0.35, -0.75, -0.2, "e8a21a"); [f.box((0, 0, -0.1 + i * 0.8), (0.09, 0.17, 0.8), "f4efe4" if i % 2 else "d42a1c") for i in range(1, 10)]; [f.box((0, -0.38, -0.1 + i * 0.8), (0.03, 0.62, 0.04), "b9bec4") for i in range(1, 10)]; return f
# ---- the pass
@prop(50)
def cherry(): f = Form(); f.tube([[0, -0.6, 0], [0.1, 1.2, 0.05], [-0.1, 2.4, 0]], [0.30, 0.22, 0.19], "4a3833", 7); [f.tube([[-0.1, 2.2, 0], [math.cos(a) * 1.0, 3.3, math.sin(a) * 1.0], [math.cos(a) * 2.3, 4.3, math.sin(a) * 2.3]], [0.15, 0.10, 0.04], "4a3833", 5) for a in (0.3, 1.7, 2.9, 4.1, 5.4)]; return f
@prop(45)
def torii():         # a red gate over a path; one walks through along x
    f = Form(); [f.tube([[0, -0.4, s * 1.75], [0, 4.4, s * 1.6]], [0.21, 0.17], "c23320", 10) for s in (-1, 1)]; [f.tube([[0, -0.4, s * 1.75], [0, 0.35, s * 1.74]], 0.25, "1b1a1c", 10) for s in (-1, 1)]; slab(f, -0.10, 0.10, 3.45, 3.72, -2.3, 2.3, "c23320"); Z = np.linspace(-2.9, 2.9, 9); f.solid([[[-0.2, 4.35 + 0.035 * z * z, z], [0.2, 4.35 + 0.035 * z * z, z], [0.24, 4.68 + 0.04 * z * z, z], [-0.24, 4.68 + 0.04 * z * z, z]] for z in Z], "c23320"); f.solid([[[-0.30, 4.68 + 0.04 * z * z, z * 1.03], [0.30, 4.68 + 0.04 * z * z, z * 1.03], [0.26, 4.84 + 0.04 * z * z, z * 1.03], [-0.26, 4.84 + 0.04 * z * z, z * 1.03]] for z in Z], "1f1d20"); slab(f, -0.06, 0.06, 3.72, 4.35, -0.22, 0.22, "2a2220"); return f
@prop(45)
def toro():          # a stone lantern, lit
    f = Form(); a = np.linspace(0, 2 * math.pi, 7)[:-1]; R = lambda r, y: np.stack([np.cos(a) * r, np.full(6, y), np.sin(a) * r], 1); f.solid([R(0.36, -0.2), R(0.36, 0.14), R(0.16, 0.24), R(0.13, 0.95), R(0.30, 1.08), R(0.30, 1.16)], "8d8f8a"); f.solid([R(0.19, 1.16), R(0.19, 1.52)], "ffc070", 0.8); f.solid([R(0.46, 1.50), R(0.40, 1.58), R(0.10, 1.80), R(0.09, 1.86), R(0.02, 2.02)], "8d8f8a"); return f
@prop(45)
def teahouse():      # the shop at the top: a deep roof, paper windows with light behind; the road lies towards -x
    f = Form(); slab(f, -3.4, 3.4, -1.2, 0.35, -6.2, 6.2, "6f6a62"); slab(f, -2.6, 3.0, 0.35, 3.1, -5.4, 5.4, "4a3427"); hip(f, -2.6, 3.0, -5.4, 5.4, 3.1, 2.3, "2c3036", 1.25); [slab(f, -2.68, -2.58, 0.75, 2.55, z - 0.72, z + 0.72, "ffdca0", 0.62) for z in (-4.3, -2.6, 2.6, 4.3)]; slab(f, -2.68, -2.58, 0.4, 2.6, -1.4, 1.4, "ffe6b8", 0.75)
    for z0 in (-4.3, -2.6, 2.6, 4.3, -0.75, 0.75): [slab(f, -2.74, -2.66, 0.4 if abs(z0) < 1 else 0.75, 2.6, z0 + d - 0.03, z0 + d + 0.03, "2c1f18") for d in (-0.72, -0.24, 0.24, 0.72)]; [slab(f, -2.74, -2.66, y - 0.025, y + 0.025, z0 - 0.72, z0 + 0.72, "2c1f18") for y in (0.8, 1.4, 2.0, 2.55)]
    [slab(f, -3.95, -3.88, 1.9, 2.7, z, z + 0.62, "a8322a", 0.35) for z in (-1.35, -0.67, 0.02, 0.70)]; slab(f, -3.9, -3.84, 2.7, 2.76, -1.5, 1.45, "2c1f18"); [f.tube([[-3.3, 0.3, z], [-3.3, 3.0, z]], 0.09, "3a2a20", 7) for z in (-5.3, -1.7, 1.7, 5.3)]; slab(f, -3.4, -2.6, 0.35, 0.42, -5.6, 5.6, "7a5a40"); return f
@prop(45)
def mirror(): f = Form(); f.tube([[0, -0.4, 0], [0, 2.9, 0]], 0.05, "e8671c", 8); a = np.linspace(0, 2 * math.pi, 17)[:-1]; f.solid([np.stack([np.full(16, x), 2.55 + np.cos(a) * r, np.sin(a) * r], 1) for x, r in ((0.02, 0.44), (-0.10, 0.47), (-0.12, 0.42))], "e8671c"); f.solid([np.stack([np.full(16, x), 2.55 + np.cos(a) * r, np.sin(a) * r], 1) for x, r in ((-0.12, 0.40), (-0.17, 0.22), (-0.18, 0.02))], "9db4c4", 0.15); return f
@prop(50)
def weeping(): f = Form(); f.tube([[0, -0.8, 0], [0.35, 1.6, 0.1], [-0.1, 3.8, -0.15], [0.1, 6.4, 0]], [0.62, 0.46, 0.38, 0.22], "43322f", 9); [f.tube([[0, 5.2, 0], [math.cos(a) * 1.4, 7.6, math.sin(a) * 1.4], [math.cos(a) * 3.4, 7.7, math.sin(a) * 3.4], [math.cos(a) * 4.4, 6.4, math.sin(a) * 4.4]], [0.22, 0.17, 0.10, 0.04], "43322f", 5) for a in np.linspace(0, 6.28, 8)[:-1]]; return f
@prop(50)
def maple(): f = Form(); f.tube([[0, -0.6, 0], [0.15, 1.4, 0.05], [-0.1, 2.6, 0]], [0.20, 0.15, 0.12], "4c3d36", 7); [f.tube([[-0.1, 2.4, 0], [math.cos(a) * 0.9, 3.2, math.sin(a) * 0.9], [math.cos(a) * 1.8, 4.0, math.sin(a) * 1.8]], [0.10, 0.06, 0.03], "4c3d36", 5) for a in (0.3, 1.9, 3.3, 4.8)]; return f
VERMILION = "b8432c"
@prop(45)
def bigtorii():         # a great gate: the road runs through it (across is x)
    f = Form(); X = 8.6
    for s in (-1, 1):
        f.tube([[s * (X + 0.45), -1.2, 0], [s * (X + 0.1), 5.0, 0], [s * (X - 0.15), 9.8, 0]], [0.62, 0.55, 0.50], VERMILION, 14); f.tube([[s * (X + 0.47), -1.2, 0], [s * (X + 0.40), 1.1, 0]], 0.70, "17161a", 14)
        for z in (-1.9, 1.9): f.tube([[s * (X + 0.50), -1.2, z], [s * (X + 0.38), 4.1, z * 0.86]], [0.34, 0.29], VERMILION, 10); f.tube([[s * (X + 0.52), -1.2, z], [s * (X + 0.49), 0.7, z]], 0.40, "17161a", 10)
        [slab(f, s * (X + 0.30) - 0.13, s * (X + 0.30) + 0.13, y, y + 0.42, -2.6, 2.6, VERMILION) for y in (1.6, 3.1)]
    slab(f, -X - 1.7, X + 1.7, 7.7, 8.4, -0.27, 0.27, VERMILION); [slab(f, s * (X + 0.05) - 0.75, s * (X + 0.05) + 0.75, 7.60, 7.68, -0.36, 0.36, "17161a") for s in (-1, 1)]; U = np.linspace(-X - 2.9, X + 2.9, 19); c = lambda x: 0.0105 * x * x - 0.10
    f.solid([[[x, 9.7 + c(x), -0.46], [x, 9.7 + c(x), 0.46], [x, 10.45 + c(x), 0.55], [x, 10.45 + c(x), -0.55]] for x in U], VERMILION); f.solid([[[x * 1.02, 10.45 + c(x), -0.72], [x * 1.02, 10.45 + c(x), 0.72], [x * 1.02, 10.80 + c(x), 0.60], [x * 1.02, 10.80 + c(x), -0.60]] for x in U], "1c1b20")
    slab(f, -0.72, 0.72, 8.35, 9.75, -0.18, 0.18, "17161a"); [slab(f, -0.56, 0.56, 8.50, 9.62, z - 0.02, z + 0.02, "e8b64c", 0.12) for z in (-0.19, 0.19)]; [slab(f, x - 0.05, x + 0.05, 8.7, 9.4, z - 0.02, z + 0.02, "2a1c12") for z in (-0.21, 0.21) for x in (-0.22, 0.0, 0.22)]
    R = np.linspace(-X, X, 25); f.tube([[x, 7.45 - 0.9 * (1 - (x / X) ** 2), 0.0] for x in R], 0.16 + 0.10 * (1 - (R / X) ** 2), "cdb27a", 8)          # the straw rope and its paper
    for x in np.linspace(-X * 0.8, X * 0.8, 7): y = 7.25 - 0.9 * (1 - (x / X) ** 2); [slab(f, x - 0.13 + d, x + 0.13 + d, y - 0.34 * (k + 1), y - 0.34 * k, -0.02, 0.02, "f4f1ea", 0.10) for k, d in enumerate((0.0, 0.12, 0.0))]
    return f
def swoop(f, w, y, h, col, lift=0.55, top=0.36, n=9):          # a roof with raised corners, square, hollow below
    u = np.linspace(-1, 1, n); ring = np.vstack([np.stack([u[:-1], -np.ones(n - 1)], 1), np.stack([np.ones(n - 1), u[:-1]], 1), np.stack([-u[:-1], np.ones(n - 1)], 1), np.stack([-np.ones(n - 1), -u[:-1]], 1)]); corner = np.abs(ring).min(1) ** 3; P = []
    for t, dy in ((-0.0, -0.16), (0.0, 0.0), (0.25, None), (0.5, None), (0.78, None), (1.0, None)): r = w * (1 - t * (1 - top)); P.append(np.stack([ring[:, 0] * r, y + h * t ** 1.45 + corner * lift * (1 - t) ** 2 + (dy or 0), ring[:, 1] * r], 1))
    f.solid(P, col)
@prop(40)
def pagoda():         # five storeys, light behind every window
    f = Form(); slab(f, -5.4, 5.4, -4.0, 0.5, -5.4, 5.4, "7a776f"); slab(f, -4.7, 4.7, 0.5, 0.9, -4.7, 4.7, "8d8a80"); y = 0.9
    for i in range(5):
        b = 3.3 - 0.40 * i; h = 2.75 - 0.12 * i; slab(f, -b, b, y, y + h, -b, b, "7c2a1e"); slab(f, -b - 0.55, b + 0.55, y + 0.05, y + 0.16, -b - 0.55, b + 0.55, "5a2a1c") if i else None
        for ax in (0, 1):
            for s in (-1, 1):
                def pane(a0, a1, y0, y1, c, g, o=0.04): lo, hi = sorted((s * b, s * (b + o))); slab(f, *( (lo, hi, y0, y1, a0, a1) if ax == 0 else (a0, a1, y0, y1, lo, hi)), c, g)
                [pane(m * b - 0.36, m * b + 0.36, y + 0.55, y + h - 0.65, "ffd08a", 0.72) for m in (-0.58, 0.58)]; pane(-0.55, 0.55, y + 0.15, y + h - 0.55, "ffdda0", 0.82); [pane(m * b - 0.07, m * b + 0.07, y, y + h, "c23a22", 0, 0.12) for m in (-0.96, -0.32, 0.32, 0.96)]; [pane(d - 0.03, d + 0.03, y + 0.15, y + h - 0.55, "3a2018", 0, 0.07) for d in (-0.28, 0.0, 0.28)]
                if i: pane(-b - 0.5, b + 0.5, y + 0.72, y + 0.80, "c23a22", 0, 0.52)
        y += h; slab(f, -b - 0.5, b + 0.5, y - 0.30, y + 0.02, -b - 0.5, b + 0.5, "c23a22"); swoop(f, b + 2.15, y, 1.35 if i < 4 else 2.3, "2b3338", 0.60, (b - 0.40) / (b + 2.15) if i < 4 else 0.05); y += 1.0 if i < 4 else 2.2
    f.tube([[0, y, 0], [0, y + 6.0, 0]], [0.12, 0.04], "b8954a", 7); [f.tube([[0, y + 1.0 + k * 0.52, 0], [0, y + 1.12 + k * 0.52, 0]], 0.52 - 0.04 * k, "b8954a", 10) for k in range(8)]; return f
def shed(lamp):          # one piece of an open gallery, four metres of road: stone towards the hill (+x), posts towards the view
    f = Form(); slab(f, 7.75, 8.6, -2.0, 4.7, -2.05, 2.05, "8a8478"); [slab(f, 7.62, 7.78, 0.0, 4.7, z - 0.16, z + 0.16, "77716a") for z in (-1.0, 1.0)]; slab(f, 7.6, 7.8, -0.4, 0.75, -2.05, 2.05, "6c675f"); slab(f, -8.35, -7.75, -2.0, 4.6, -0.30, 0.30, "a8412c"); slab(f, -8.45, -7.65, -2.0, 0.6, -0.40, 0.40, "4b4a4a"); slab(f, -8.4, -7.7, 4.45, 4.95, -2.05, 2.05, "a8412c")
    [slab(f, -8.9, 8.6, 4.75, 5.15, z - 0.14, z + 0.14, "5a3a28") for z in (-1.35, 0.0, 1.35)]; f.solid([[[-10.2, 5.05, z], [8.9, 5.45, z], [8.9, 5.75, z], [-10.2, 5.35, z]] for z in (-2.08, 2.08)], "33383c"); [f.tube([[-10.2, 5.40, z], [8.9, 5.80, z]], 0.09, "33383c", 5) for z in (-1.5, -0.5, 0.5, 1.5)]; f.tube([[-10.2, 5.3, -2.08], [-10.2, 5.3, 2.08]], 0.13, "2a2e32", 6)
    if lamp: f.box((-7.9, 3.75, 0), (0.44, 0.62, 0.44), "ffc070", 0.9); f.box((-7.9, 4.10, 0), (0.6, 0.08, 0.6), "26211d"); f.box((-7.9, 3.40, 0), (0.6, 0.08, 0.6), "26211d"); f.box((7.5, 3.6, 0), (0.30, 0.55, 0.44), "ffc070", 0.9)
    if lamp: slab(f, -1.5, 1.5, 4.50, 4.70, -0.24, 0.24, "26211d"); slab(f, -1.4, 1.4, 4.42, 4.52, -0.17, 0.17, "ffd9a0", 1.0)
    return f
@prop(45)
def gallery(): return shed(False)
@prop(45)
def gallerylit(): return shed(True)
@prop(35)
def cliff():          # a wall of rock with a notch where water comes over; it looks towards -x
    f = Form(); r = np.random.default_rng(6); n, m = 19, 9; Z = np.linspace(-17, 17, n); Y = np.linspace(-4, 21, m); rows = []
    for j, y in enumerate(Y):
        front = []; up = y / 21
        for i, z in enumerate(Z): e = (abs(z) / 17) ** 2; notch = math.exp(-(z / 3.2) ** 2); x = -2.8 + 3.2 * max(up, 0) + 7.0 * e * (0.35 + 0.8 * max(up, 0)) + 1.8 * notch + r.uniform(-1.1, 1.1) * (0.35 + 0.65 * (1 - notch)) - 0.8 * (j % 2); front.append([x, y * (1 - 0.42 * e) - (1.6 * notch if j == m - 1 else 0) + r.uniform(-0.5, 0.5), z + r.uniform(-0.4, 0.4)])
        rows.append(front + [[13, y * 0.35, 17], [13, y * 0.35, -17]])
    f.solid(rows, "6e7472"); return f
@prop(45, False)
def marker():        # where the car should pass closest: a soft post that glows; white takes the colour it is given
    f = Form(); a = np.linspace(0, 2 * math.pi, 9)[:-1]; R = lambda r, y: np.stack([np.cos(a) * r, np.full(8, y), np.sin(a) * r], 1); f.solid([R(0.20, 0.0), R(0.20, 0.05), R(0.07, 0.10), R(0.06, 0.34)], "26282c"); f.solid([R(0.075, 0.34), R(0.075, 0.95), R(0.03, 1.02)], "ffffff", 0.85); return f
@prop(45, False, 1)
def dot(): f = Form(); f.box((0, 0, 0), (1, 1, 1), "ffffff", 1.0); return f
def all_parts():
    for n, (f, hard, ao, far) in P.items(): yield n, f().get(), hard, ao, far
if __name__ == "__main__":
    out = {}
    for n, g, hard, ao, far in all_parts(): V, N, C, F = S.dress(*g, hard, ao, far); out[n] = (V, N, C, F); print(n, len(F), end="  ")
    S.save(sys.argv[1].rstrip("/") + "/props.txt", out); print()
