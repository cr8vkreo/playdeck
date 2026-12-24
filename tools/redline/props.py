# Everything that stands beside the road, and the big things that fall onto it. props.py OUT/ ; also imported by tracks.py for its shadows.
import sys, math, numpy as np
import shapes as S
from shapes import Form
rng = np.random.default_rng(5); P = {}
def prop(hard=40.0, ao=True, far=4.0):
    def w(f): P[f.__name__] = (f, hard, ao, far); return f
    return w
@prop(60, False)
def palm():
    f = Form(); t = np.linspace(0, 1, 9); f.tube(np.stack([0.9 * t ** 2, 8.6 * t, 0.2 * t], 1), 0.24 - 0.09 * t + 0.10 * np.exp(-t * 14), "6d5a47", 7); top = np.array([0.9, 8.6, 0.2])
    for i in range(13):
        a = i * 2.4; L = 3.1 + 0.6 * math.sin(i * 1.7); up = 0.9 - 1.1 * (i / 13); d = np.array([math.cos(a), 0, math.sin(a)]); side = np.array([-d[2], 0, d[0]]); u = np.linspace(0, 1, 9); spine = top + d * (L * u)[:, None] * 0.92 + np.array([0, 1.0, 0]) * (up * u * 1.7 - 2.5 * u ** 2 + 0.05)[:, None]
        for s in (-1, 1):
            wide = 0.62 * np.sin(np.clip(u * 0.94 + 0.10, 0, 1) * math.pi) ** 0.6; edge = spine + side * (s * wide)[:, None] - np.array([0, 0.34, 0]) * wide[:, None] + d * 0.25; V = []; F = []
            for k in range(8): n = len(V); V += [spine[k], spine[k + 1], edge[k + 1] + d * 0.18, edge[k] * 0.85 + spine[k] * 0.15]; F += [[n, n + 1, n + 2], [n, n + 2, n + 3], [n, n + 2, n + 1], [n, n + 3, n + 2]]
            f.add(V, F, "3f6a2c" if i % 3 else "5d7a34")
    return f
@prop(60, False)
def pine():
    f = Form(); f.tube([[0, 0, 0], [0, 2.5, 0]], [0.2, 0.14], "4a382b", 6)
    for k in range(5): a = np.linspace(0, 2 * math.pi, 10)[:-1]; y = 1.3 + k * 1.35; r = (2.0 - k * 0.36) * (1 + 0.18 * np.cos(a * 4 + k)); f.solid([np.stack([np.cos(a) * r, np.full(9, y) - 0.25 * np.cos(a * 4 + k), np.sin(a) * r], 1), np.stack([np.cos(a) * 0.05, np.full(9, y + 2.0), np.sin(a) * 0.05], 1)], "24462c" if k % 2 else "2d5434")
    return f
def blob(f, at, size, col, seed, n=12, rough=0.25, flat=0.0):
    a = np.linspace(0, 2 * math.pi, n + 1)[:-1]; R = []; r = np.random.default_rng(seed); ph = r.uniform(0, 6, 6)
    for t in np.linspace(-0.45, 1.5, 7): q = math.cos(t); w = 1 + rough * (np.sin(a * 2 + ph[0] + t * 2) * 0.6 + np.sin(a * 3 + ph[1] - t) * 0.5 + np.sin(a * 5 + ph[2] + t * 4) * 0.3); w = np.round(w * 6) / 6 * flat + w * (1 - flat); R.append(np.stack([np.cos(a) * q * w * size[0], np.full(n, math.sin(t) * size[1]) * (1 + 0.1 * np.sin(a * 2 + ph[3])), np.sin(a) * q * w * size[2]], 1) + np.array(at))
    f.solid(R, col)
@prop(28)
def rock(): f = Form(); blob(f, (0, 0, 0), (2.2, 2.0, 1.8), "ffffff", 4, 11, 0.32, 0.6); return f
@prop(28)
def rock2(): f = Form(); blob(f, (0, 0, 0), (1.6, 3.4, 1.9), "ffffff", 9, 10, 0.3, 0.7); blob(f, (1.6, 0, 0.8), (1.3, 1.4, 1.2), "eeeeee", 12, 9, 0.3, 0.6); return f
@prop(70)
def bush(): f = Form(); [blob(f, (x, 0, z), (r, r * 0.9, r), c, i, 9, 0.35) for i, (x, z, r, c) in enumerate([(0, 0, 0.9, "4c6330"), (0.8, 0.3, 0.6, "5a7036"), (-0.6, 0.5, 0.65, "435a2b")])]; return f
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
def tanker():        # nose to +z
    f = Form(); a = np.linspace(0, 2 * math.pi, 17)[:-1]; R = lambda r, z: np.stack([np.cos(a) * r, 2.25 + np.sin(a) * r * 0.95, np.full(16, z)], 1); f.solid([R(0.7, -6.4), R(1.15, -6.1), R(1.25, -5.7), R(1.25, 1.6), R(1.15, 2.0), R(0.7, 2.3)], "dfe3e6"); [f.solid([R(1.29, z - 0.1), R(1.29, z + 0.1)], "c23a17") for z in (-5.2, -2.0, 1.2)]
    f.box((0, 1.0, -2.1), (1.1, 0.4, 8.6), "26292e"); f.solid([[[-1.2, 0.8, z], [1.2, 0.8, z], [1.2, y, z], [-1.2, y, z]] for z, y in ((2.7, 3.0), (3.6, 3.2), (4.6, 3.1), (5.1, 2.0), (5.9, 1.8), (6.05, 1.2))], "b0261a"); f.box((0, 2.45, 4.86), (2.1, 0.85, 0.35), "10151c", 0, 0, -0.42); f.box((0, 0.7, 3.4), (2.3, 0.4, 5.2), "26292e")
    for z in (-5.4, -4.3, 2.4, 4.9): f.solid([np.stack([np.full(16, x), 0.5 + np.sin(a) * 0.5, z + np.cos(a) * 0.5], 1) for x in (-1.22, 1.22)], "15161a")
    f.box((0, 2.2, -6.46), (1.1, 0.7, 0.05), "ffb11a", 0.6); return f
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
def all_parts():
    for n, (f, hard, ao, far) in P.items(): yield n, f().get(), hard, ao, far
if __name__ == "__main__":
    out = {}
    for n, g, hard, ao, far in all_parts(): V, N, C, F = S.dress(*g, hard, ao, far); out[n] = (V, N, C, F); print(n, len(F), end="  ")
    S.save(sys.argv[1].rstrip("/") + "/props.txt", out); print()
