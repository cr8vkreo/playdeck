# What stands about in the test town: cars nobody drives, furniture nobody uses. All of it made here from numbers.
#   props.py OUT -> town/props.txt.  Alpha says what a thing is made of: 1 dull, .8 lacquer, .6 chrome, .4 glass, .2 lit.
import sys, os, math, numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)) + "/../redline")
import shapes as S
from shapes import Form
DULL, LAC, CHROME, GLASS, LIT = 0.0, 0.2, 0.4, 0.6, 0.8
def tube(s, pts, r, col, n=8, glow=0.0):      # bends any way it likes: the ring is carried along
    p = np.array(pts, float); r = np.broadcast_to(r, len(p)); T = np.gradient(p, axis=0); T /= np.linalg.norm(T, axis=1)[:, None] + 1e-9; A = np.zeros_like(p); u = np.array([0, 0, 1.0]) if abs(T[0, 2]) < 0.8 else np.array([1.0, 0, 0])
    for i in range(len(p)): u = u - T[i] * (u @ T[i]); u /= np.linalg.norm(u) + 1e-9; A[i] = u
    B = np.cross(T, A); a = np.linspace(0, 2 * math.pi, n + 1)[:-1]; return s.solid(p[:, None] + r[:, None, None] * (np.cos(a)[None, :, None] * A[:, None] + np.sin(a)[None, :, None] * B[:, None]), col, glow)
Form.tube = tube
P = {}
def prop(solids, hard=42.0, far=2.0):
    def deco(f): P[f.__name__] = (f, hard, far, solids); return f
    return deco
def ring(w, y0, y1, n=28, e=3.2, lean=0.0):         # a rounded box as a section: half width, bottom, top; lean pulls the top in
    a = np.linspace(0, 2 * math.pi, n + 1)[:-1] + math.pi / n; c, s = np.cos(a), np.sin(a); x = np.sign(c) * np.abs(c) ** (2 / e); y = np.sign(s) * np.abs(s) ** (2 / e); h = (y + 1) / 2; return x * w * (1 - lean * h), y0 + (y1 - y0) * h
def loft(f, rows, col, kind=LAC, e=3.2, n=28):      # rows: z, half width, bottom, top, lean
    f.solid([np.stack([*ring(w, a, b, n, e, l), np.full(n, z)], 1) for z, w, a, b, l in rows], col, kind)
def ball(f, at, r, col, kind=LAC, n=16, flat=None):
    r = np.broadcast_to(np.array(r, float), 3); t = np.linspace(0.06, math.pi - 0.06, n // 2 + 1); a = np.linspace(0, 2 * math.pi, n + 1)[:-1]; f.solid([np.stack([np.sin(q) * np.cos(a) * r[0] + at[0], np.full(n, np.cos(q) * r[1] + at[1]), np.sin(q) * np.sin(a) * r[2] + at[2]], 1) for q in t], col, kind)
def disc(f, at, r, thick, col, kind=LAC, n=20, axis="x", inner=1.0):
    a = np.linspace(0, 2 * math.pi, n + 1)[:-1]; o = np.zeros((2, n, 3)); i, j, k = {"x": (0, 1, 2), "y": (1, 0, 2), "z": (2, 0, 1)}[axis]
    for q, (t, m) in enumerate(((-0.5, 1.0), (0.5, inner))): o[q, :, i] = at[i] + thick * t; o[q, :, j] = at[j] + np.cos(a) * r * m; o[q, :, k] = at[k] + np.sin(a) * r * m
    f.solid(o, col, kind)
def wheel(f, x, y, z, r=0.36, wide=0.20, white=True):
    s = np.sign(x); a = np.linspace(0, 2 * math.pi, 23)[:-1]
    f.solid([np.stack([np.full(22, x + s * o), y + np.sin(a) * r * q, z + np.cos(a) * r * q], 1) for o, q in ((-wide / 2, 0.80), (-wide / 2, 0.95), (-wide / 4, 1), (wide / 4, 1), (wide / 2, 0.95), (wide / 2, 0.62))], "17181a")
    if white: f.solid([np.stack([np.full(22, x + s * (wide / 2 + o)), y + np.sin(a) * r * q, z + np.cos(a) * r * q], 1) for o, q in ((-0.02, 0.86), (0.004, 0.84), (0.004, 0.66), (-0.02, 0.62))], "d9d4c4")
    f.solid([np.stack([np.full(22, x + s * (wide / 2 + o)), y + np.sin(a) * r * q, z + np.cos(a) * r * q], 1) for o, q in ((-0.05, 0.62), (0.0, 0.58), (0.022, 0.40), (0.030, 0.12))], "c9ccd0", CHROME)
def soft(f, at, size, col, kind=DULL, e=5.0, n=24):       # a cushion: a box with every edge round
    x, y, z = np.array(size) / 2; t = np.linspace(-1, 1, 9); p = 6.0; k = (1 - np.abs(t) ** p) ** (1 / p); rows = [ring(x * (0.90 + 0.10 * q) if q > 0 else x * 0.86, -y * max(q, 0.55), y * max(q, 0.55), n, e) for q in k]; f.solid([np.stack([r[0] + at[0], r[1] + at[1], np.full(n, at[2] + z * v)], 1) for r, v in zip(rows, t)], col, kind)

@prop([(0, 0.62, 0.0, 1.86, 0.98, 4.9), (0, 1.35, 0.42, 1.55, 0.62, 1.35)], 44)
def pickup():         # round shoulders, a bench seat and a bed of planks
    f = Form(); T = "ffffff"; D = "101418"
    loft(f, [(2.36, 0.30, 0.62, 0.98, 0.1), (2.30, 0.48, 0.56, 1.06, 0.1), (2.10, 0.58, 0.52, 1.14, 0.12), (1.60, 0.66, 0.50, 1.20, 0.12), (1.10, 0.76, 0.48, 1.24, 0.10), (0.95, 0.80, 0.46, 1.25, 0.08), (-0.20, 0.82, 0.46, 1.24, 0.06), (-0.26, 0.80, 0.48, 1.20, 0.06)], T)
    loft(f, [(1.10, 0.62, 1.10, 1.18, 0.1), (0.92, 0.70, 1.10, 1.40, 0.14), (0.72, 0.72, 1.10, 1.62, 0.15), (0.45, 0.72, 1.10, 1.70, 0.15), (0.05, 0.72, 1.10, 1.70, 0.15), (-0.16, 0.71, 1.10, 1.64, 0.15), (-0.27, 0.66, 1.10, 1.50, 0.12)], T, e=4.5)
    f.solid([[[x * 0.60, 1.24, 1.04], [-x * 0.60, 1.24, 1.04], [-x * 0.54, 1.56, 0.785], [x * 0.54, 1.56, 0.785]] for x in (1, 0.98)], D, GLASS); f.solid([[[x * 0.58, 1.26, z], [-x * 0.58, 1.26, z], [-x * 0.52, 1.54, z + 0.02], [x * 0.52, 1.54, z + 0.02]] for z, x in ((-0.262, 1), (-0.285, 0.97))], D, GLASS)
    f.solid([[[x * 0.60, 1.24, 1.045], [-x * 0.60, 1.24, 1.045], [-x * 0.54, 1.56, 0.80], [x * 0.54, 1.56, 0.80]] for x in (1, 0.96)], D, GLASS)
    for s in (-1, 1):
        f.solid([[[s * (0.722 - 0.10 * (y - 1.24)) + o * s, y, z] for z, y in ((0.80, 1.26), (0.62, 1.54), (0.0, 1.55), (-0.06, 1.26))] for o in (0.0, 0.012)], D, GLASS)
        for z, L in ((1.55, 0.86), (-1.55, 0.82)):         # the four wings
            loft(f, [(z + L * q, 0.001 + 0.215 * k, 0.40 if abs(q) > 0.55 else 0.70, 0.62 + 0.42 * k, 0.15) for q, k in ((-1, 0.25), (-0.92, 0.55), (-0.7, 0.82), (-0.4, 0.97), (-0.1, 1), (0.2, 1), (0.5, 0.92), (0.78, 0.72), (0.94, 0.45), (1, 0.2))], T, e=2.6, n=20); q = f.V[-1]; q[:, 0] += s * 0.74
            f.solid([np.stack([np.full(18, s * o), 0.40 + 0.42 * np.sin(a_), z + 0.42 * np.cos(a_)], 1) for a_ in (np.linspace(0, 2 * math.pi, 19)[:-1],) for o in (0.62, 0.958)], "0b0c0e"); wheel(f, s * 0.86, 0.37, z, 0.37, 0.21)
        f.box((s * 0.86, 0.42, 0.18), (0.24, 0.06, 1.5), "2a2c30"); ball(f, (s * 0.70, 0.90, 2.24), (0.13, 0.13, 0.11), "e9eef2", LIT, 14); disc(f, (s * 0.70, 0.90, 2.27), 0.145, 0.05, "c9ccd0", CHROME, 18, "z"); f.box((s * 0.80, 0.86, -2.40), (0.10, 0.16, 0.05), "a01410", LAC); f.box((s * 0.84, 1.02, 0.36), (0.02, 0.03, 0.14), "c9ccd0", CHROME)
        f.box((s * 0.71, 0.88, -1.36), (0.07, 0.48, 2.12), T, LAC); f.box((s * 0.71, 1.13, -1.36), (0.11, 0.05, 2.16), T, LAC); f.tube([[s * 0.98, 1.20, 0.86], [s * 0.80, 1.16, 0.84]], 0.012, "c9ccd0", 6, CHROME); disc(f, (s * 1.0, 1.27, 0.86), 0.075, 0.03, "c9ccd0", CHROME, 14, "z")
    f.box((0, 0.66, -1.36), (1.40, 0.06, 2.12), "6d4a2c"); [f.box((x, 0.70, -1.36), (0.03, 0.03, 2.10), "3a3c40") for x in np.linspace(-0.55, 0.55, 5)]; f.box((0, 0.88, -2.42), (1.40, 0.46, 0.06), T, LAC); f.box((0, 0.88, -0.32), (1.40, 0.48, 0.05), T, LAC)
    for i in range(5): f.box((0, 0.68 + i * 0.075, 2.36 - i * 0.006), (0.62 + 0.03 * i, 0.035, 0.05), "c9ccd0", CHROME)
    f.tube([[-0.92, 0.50, 2.26], [-0.7, 0.50, 2.46], [0, 0.50, 2.50], [0.7, 0.50, 2.46], [0.92, 0.50, 2.26]], 0.065, "c9ccd0", 10, CHROME); f.tube([[-0.86, 0.48, -2.46], [0, 0.48, -2.52], [0.86, 0.48, -2.46]], 0.055, "c9ccd0", 10, CHROME); return f
@prop([(0, 0.62, 0.0, 1.90, 0.86, 5.1), (0, 1.25, -0.55, 1.50, 0.56, 3.1)], 44)
def wagon():          # the family estate: two colours, fins, a roof rail
    f = Form(); T = "ffffff"; W = "e9e4d4"; D = "101418"
    loft(f, [(2.52, 0.78, 0.52, 0.86, 0.02), (2.46, 0.86, 0.44, 0.94, 0.02), (2.2, 0.91, 0.36, 0.98, 0.03), (1.2, 0.94, 0.32, 1.01, 0.04), (0.6, 0.95, 0.30, 1.02, 0.04), (-1.2, 0.95, 0.30, 1.00, 0.03), (-2.2, 0.93, 0.36, 1.02, 0.02), (-2.48, 0.88, 0.44, 1.02, 0.02), (-2.54, 0.80, 0.52, 0.96, 0.02)], T, e=5.0)
    loft(f, [(1.02, 0.72, 0.94, 1.02, 0.1), (0.72, 0.80, 0.94, 1.34, 0.13), (0.44, 0.82, 0.94, 1.52, 0.14), (0.1, 0.82, 0.94, 1.56, 0.14), (-1.6, 0.82, 0.94, 1.56, 0.14), (-2.06, 0.81, 0.94, 1.52, 0.14), (-2.26, 0.78, 0.94, 1.36, 0.12), (-2.40, 0.72, 0.94, 1.04, 0.08)], W, e=5.5)
    f.solid([[[x * 0.70, 1.06, 0.975], [-x * 0.70, 1.06, 0.975], [-x * 0.63, 1.44, 0.60], [x * 0.63, 1.44, 0.60]] for x in (1, 0.96)], D, GLASS); f.solid([[[x * 0.70, 1.08, -2.395], [-x * 0.70, 1.08, -2.395], [-x * 0.62, 1.42, -2.215], [x * 0.62, 1.42, -2.215]] for x in (1, 0.96)], D, GLASS)
    for s in (-1, 1):
        for a, b, c, d in ((0.78, 0.50, -0.32, -0.32), (-0.42, -0.42, -1.18, -1.18), (-1.28, -1.28, -2.02, -2.12)): f.solid([[[s * (0.815 - 0.16 * (y - 1.02)) + o * s, y, z] for z, y in ((a, 1.07), (b, 1.42), (c, 1.42), (d, 1.07))] for o in (0.0, 0.012)], D, GLASS)
        for z in (1.50, -1.52): f.solid([np.stack([np.full(18, s * o), 0.36 + 0.41 * np.sin(a_), z + 0.41 * np.cos(a_)], 1) for a_ in (np.linspace(0, 2 * math.pi, 19)[:-1],) for o in (0.62, 0.958)], "0b0c0e"); wheel(f, s * 0.855, 0.35, z, 0.35, 0.20)
        f.box((s * 0.955, 0.80, -0.2), (0.02, 0.035, 4.5), "c9ccd0", CHROME); f.solid([[[s * 0.90 + q, 0.92, -0.9], [s * 0.90 + q, 1.02, -0.9], [s * 0.93 + q, 1.17, -2.50], [s * 0.93 + q, 0.90, -2.58]] for q in (-0.03, 0.03)], T, LAC)
        for x in (0.52, 0.74): disc(f, (s * x, 0.76, 2.52), 0.105, 0.05, "c9ccd0", CHROME, 18, "z"); ball(f, (s * x, 0.76, 2.52), (0.085, 0.085, 0.05), "eef2f5", LIT, 12)
        ball(f, (s * 0.90, 0.92, -2.55), (0.06, 0.13, 0.06), "b01410", LAC, 12); f.tube([[s * 0.60, 1.62, 0.1], [s * 0.60, 1.65, -0.1], [s * 0.60, 1.65, -1.8], [s * 0.60, 1.60, -2.0]], 0.016, "c9ccd0", 6, CHROME)
    for i in range(4): f.box((0, 0.62 + i * 0.07, 2.52), (0.78, 0.03, 0.05), "c9ccd0", CHROME)
    for z, e in ((2.62, 1), (-2.64, -1)): f.tube([[-0.98, 0.52, z - 0.22 * e], [-0.86, 0.50, z], [0, 0.50, z + 0.04 * e], [0.86, 0.50, z], [0.98, 0.52, z - 0.22 * e]], 0.075, "c9ccd0", 10, CHROME)
    return f
@prop([(0, 1.95, -1.05, 2.42, 2.75, 5.5), (0, 1.35, 2.75, 2.2, 1.9, 1.9)], 44)
def lorry():          # it came to move somebody in
    f = Form(); B = "e8e2d0"; T = "ffffff"; D = "101418"
    f.box((0, 1.98, -1.05), (2.40, 2.70, 5.5), B, LAC); [f.box((s * 1.215, 1.98, z), (0.03, 2.62, 0.05), "cfc8b4", LAC) for s in (-1, 1) for z in np.linspace(-3.7, 1.6, 9)]; [f.box((s * 1.18, 1.98, z), (0.10, 2.74, 0.10), "b9b29e", LAC) for s in (-1, 1) for z in (-3.78, 1.68)]; f.box((0, 3.34, -1.05), (2.46, 0.06, 5.56), "b9b29e", LAC); [f.box((s * 0.59, 1.95, -3.82), (1.12, 2.5, 0.05), "ddd6c2", LAC) for s in (-1, 1)]; [f.tube([[x, 0.8, -3.87], [x, 3.1, -3.87]], 0.018, "8d9094", 6, CHROME) for x in (-0.2, 0.2)]
    f.box((0, 0.56, -0.5), (0.95, 0.18, 6.6), "26282c"); loft(f, [(1.80, 1.02, 0.52, 2.20, 0.1), (1.95, 1.05, 0.50, 2.32, 0.12), (2.5, 1.06, 0.50, 2.32, 0.12), (2.72, 1.05, 0.50, 2.16, 0.12), (3.0, 1.02, 0.50, 1.56, 0.06), (3.45, 0.92, 0.52, 1.46, 0.10), (3.72, 0.74, 0.56, 1.34, 0.10), (3.78, 0.55, 0.62, 1.22, 0.1)], T, e=4.0)
    f.solid([[[x * 0.92, 1.60, 3.00], [-x * 0.92, 1.60, 3.00], [-x * 0.82, 2.12, 2.76], [x * 0.82, 2.12, 2.76]] for x in (1, 0.97)], D, GLASS)
    for s in (-1, 1):
        f.solid([[[s * (1.045 - 0.13 * (y - 1.55)) + o * s, y, z] for z, y in ((2.80, 1.52), (2.60, 2.08), (2.0, 2.08), (2.0, 1.52))] for o in (0.0, 0.014)], D, GLASS)
        for z in (3.0, -2.35): f.solid([np.stack([np.full(18, s * o), 0.48 + 0.55 * np.sin(a_), z + 0.55 * np.cos(a_)], 1) for a_ in (np.linspace(0, 2 * math.pi, 19)[:-1],) for o in (0.60, 1.085 if z > 0 else 1.10)], "0b0c0e"); wheel(f, s * 1.0, 0.47, z, 0.47, 0.26, False)
        ball(f, (s * 0.78, 1.00, 3.60), (0.13, 0.13, 0.11), "eef2f5", LIT, 12); disc(f, (s * 0.78, 1.00, 3.62), 0.15, 0.05, "c9ccd0", CHROME, 18, "z"); f.box((s * 1.02, 0.95, -3.84), (0.16, 0.10, 0.05), "a01410", LAC); f.tube([[s * 1.04, 1.9, 2.8], [s * 1.26, 1.95, 2.95]], 0.014, "26282c", 6); f.box((s * 1.30, 1.90, 2.96), (0.16, 0.30, 0.04), "26282c")
    for i in range(5): f.box((0, 0.70 + i * 0.09, 3.79), (0.72, 0.04, 0.05), "c9ccd0", CHROME)
    f.box((0, 0.52, 3.86), (2.1, 0.20, 0.10), "c9ccd0", CHROME); f.box((0, 0.50, -3.9), (2.2, 0.16, 0.10), "26282c"); return f
@prop([(0, 1.42, 0, 2.2, 2.0, 5.0)], 44)
def camper():         # riveted aluminium, made to look like a drop
    f = Form(); M = "c3c8cc"; z = np.linspace(-1, 1, 19); k = (1 - np.abs(z) ** 3.4) ** (1 / 3.4); loft(f, [(2.55 * a, 1.08 * (0.55 + 0.45 * b) if b > 0 else 0.5, 1.42 - 0.95 * max(b, 0.25), 1.42 + 1.02 * max(b, 0.22), 0.10) for a, b in zip(z, k)], M, CHROME, e=3.4, n=36)
    for q in (-1.5, -0.75, 0.0, 0.75, 1.5): b = (1 - (abs(q) / 2.55) ** 3.4) ** (1 / 3.4); f.solid([np.stack([*(lambda r: (r[0] * 1.006, 1.42 + (r[1] - 1.42) * 1.006))(ring(1.08 * (0.55 + 0.45 * b), 1.42 - 0.95 * b, 1.42 + 1.02 * b, 36, 3.4, 0.1)), np.full(36, q + o)], 1) for o in (-0.012, 0.012)], "8f9498", CHROME)
    for s in (-1, 1):
        for z0, w in ((-1.55, 0.95), (1.25, 0.80)) if s > 0 else ((-1.35, 1.1), (0.1, 0.9), (1.45, 0.7)): f.solid([[[s * (1.075 + o - 0.045 * (y - 1.5)), y, z0 + t * w / 2] for t, y in ((-1, 1.40), (1, 1.40), (1, 1.86), (-1, 1.86))] for o in (-0.05, 0.014)], "e2e0d6", CHROME); f.solid([[[s * (1.09 + o - 0.045 * (y - 1.5)), y, z0 + t * (w / 2 - 0.05)] for t, y in ((-1, 1.45), (1, 1.45), (1, 1.81), (-1, 1.81))] for o in (-0.05, 0.012)], "101418", GLASS)
        for z0 in (-0.42, 0.42): f.solid([np.stack([np.full(18, s * o), 0.42 + 0.44 * np.sin(a_), z0 + 0.44 * np.cos(a_)], 1) for a_ in (np.linspace(0, 2 * math.pi, 19)[:-1],) for o in (0.7, 1.085)], "0b0c0e"); wheel(f, s * 1.0, 0.36, z0, 0.35, 0.18)
        f.box((s * 1.085, 0.95, 0), (0.02, 0.10, 4.2), "b5472f", LAC)
    f.solid([[[1.088 + o - 0.045 * (y - 1.5), y, z_] for z_, y in ((-0.02, 0.72), (0.70, 0.72), (0.70, 2.12), (-0.02, 2.12))] for o in (-0.05, 0.022)], "aeb4b8", CHROME); f.solid([[[1.112 + o - 0.045 * (y - 1.5), y, z_] for z_, y in ((0.14, 1.52), (0.54, 1.52), (0.54, 1.92), (0.14, 1.92))] for o in (-0.05, 0.010)], "101418", GLASS); f.box((1.16, 1.36, 0.10), (0.05, 0.03, 0.12), "3a3c40"); f.box((1.28, 0.36, 0.34), (0.42, 0.04, 0.7), "6b6e72", CHROME)
    f.tube([[0.5, 0.48, 2.2], [0, 0.48, 3.1], [-0.5, 0.48, 2.2]], 0.04, "26282c", 8); f.tube([[0, 0.02, 3.0], [0, 0.55, 3.0]], 0.035, "8d9094", 8); disc(f, (0, 0.10, 3.0), 0.10, 0.06, "17181a", DULL, 12, "x"); ball(f, (0, 0.62, 2.72), (0.16, 0.26, 0.16), "e2e0d6", LAC); return f
@prop([(0, 0.8, 0, 0.62, 1.6, 0.46)], 44)
def pump():
    f = Form(); f.box((0, 0.06, 0), (0.80, 0.12, 0.60), "9b968a"); loft(f, [(z, 0.28, 0.12, 1.62, 0.06) for z in (-0.18, -0.17, 0.17, 0.18)], "ffffff", LAC, e=7); f.box((0, 1.26, 0), (0.44, 0.42, 0.375), "ece8dc", LAC); f.box((0, 1.36, 0), (0.38, 0.10, 0.385), "15171a", GLASS); f.box((0, 0.86, 0), (0.40, 0.20, 0.37), "ece8dc", LAC); disc(f, (0, 1.90, 0), 0.24, 0.13, "f3efe2", LIT, 24, "z"); disc(f, (0, 1.90, 0), 0.25, 0.09, "c9ccd0", CHROME, 24, "z"); f.box((0, 1.65, 0), (0.12, 0.08, 0.10), "c9ccd0", CHROME); f.tube([[0.30, 1.10, 0.05], [0.40, 0.90, 0.07], [0.42, 0.50, 0.08], [0.37, 0.28, 0.08], [0.32, 0.5, 0.08], [0.31, 1.02, 0.08]], 0.018, "17181a", 8); f.box((0.32, 1.12, 0.05), (0.06, 0.18, 0.08), "17181a"); return f
@prop([(0, 2.0, 0, 0.16, 4.0, 0.16)], 40, 4.0)
def lamp():
    f = Form(); f.tube([[0, 0, 0], [0, 0.4, 0], [0, 0.42, 0], [0, 4.6, 0]], [0.13, 0.12, 0.075, 0.05], "4c5a55", 12, LAC); f.tube([[0, 4.5, 0], [0, 5.0, 0.15], [0, 5.15, 0.6], [0, 5.10, 1.0]], 0.035, "4c5a55", 8, LAC); f.solid([np.stack([np.cos(a) * r, np.full(16, y), 1.05 + np.sin(a) * r], 1) for a in (np.linspace(0, 2 * math.pi, 17)[:-1],) for r, y in ((0.05, 5.22), (0.12, 5.16), (0.28, 5.02), (0.30, 4.98))], "4c5a55", LAC); ball(f, (0, 4.97, 1.05), (0.15, 0.10, 0.15), "fff3d4", LIT, 12); return f
@prop([(0, 0.4, 0, 0.34, 0.8, 0.34)])
def hydrant(): f = Form(); f.tube([[0, 0, 0], [0, 0.07, 0], [0, 0.08, 0], [0, 0.55, 0], [0, 0.56, 0], [0, 0.62, 0], [0, 0.70, 0], [0, 0.76, 0]], [0.17, 0.17, 0.11, 0.11, 0.15, 0.15, 0.10, 0.03], "ffffff", 16, LAC); f.tube([[-0.20, 0.42, 0], [0.20, 0.42, 0]], 0.06, "ffffff", 12, LAC); f.tube([[0, 0.40, 0], [0, 0.40, 0.20]], 0.075, "ffffff", 12, LAC); f.box((0, 0.79, 0), (0.05, 0.06, 0.05), "ffffff", LAC); return f
@prop([(0, 0.55, 0, 0.12, 1.1, 0.12)])
def letterbox(): f = Form(); f.box((0, 0.5, 0), (0.09, 1.0, 0.09), "ece8dc"); loft(f, [(z, 0.09, 1.0, 1.24, 0) for z in (-0.24, -0.235, 0.235, 0.24)], "ffffff", LAC, e=3); f.box((0.10, 1.18, 0.02), (0.01, 0.14, 0.03), "b5301f", LAC); f.box((0.10, 1.24, 0.07), (0.01, 0.06, 0.10), "b5301f", LAC); return f
@prop([(0, 0.72, 0, 1.8, 0.10, 0.75), (0, 0.42, 0.66, 1.8, 0.07, 0.28), (0, 0.42, -0.66, 1.8, 0.07, 0.28)])
def picnic(): f = Form(); [f.box((0, 0.74, z), (1.8, 0.05, 0.14), "8c6a45") for z in np.linspace(-0.30, 0.30, 5)]; [f.box((0, 0.44, s * 0.66 + q), (1.8, 0.05, 0.13), "8c6a45") for s in (-1, 1) for q in (-0.07, 0.07)]; [f.box((x, 0.38, s * 0.42), (0.07, 0.86, 0.09), "7a5b3a", 0, 0, -s * 0.45) for x in (-0.62, 0.62) for s in (-1, 1)]; [f.box((x, 0.40, 0), (0.06, 0.09, 1.5), "7a5b3a") for x in (-0.62, 0.62)]; return f
@prop([(-1.6, 1.1, 0, 0.12, 2.2, 0.12), (1.6, 1.1, 0, 0.12, 2.2, 0.12)], 40, 3.0)
def swing():
    f = Form(); [f.tube([[x, 0, s * 0.75], [x, 2.3, 0]], 0.04, "ffffff", 10, LAC) for x in (-1.6, 1.6) for s in (-1, 1)]; f.tube([[-1.75, 2.3, 0], [1.75, 2.3, 0]], 0.045, "ffffff", 10, LAC)
    for x, t in ((-0.7, 0.12), (0.6, -0.05)): [f.tube([[x + s * 0.22, 2.3, 0], [x + s * 0.22, 0.52, t * 1.8]], 0.008, "8d9094", 5, CHROME) for s in (-1, 1)]; f.box((x, 0.50, t * 1.8), (0.50, 0.035, 0.20), "b5301f", LAC)
    return f
@prop([(0, 0.24, 0.02, 2.05, 0.46, 0.86), (0, 0.62, -0.34, 2.05, 0.50, 0.22)])
def sofa():
    f = Form(); f.box((0, 0.20, 0), (1.9, 0.20, 0.78), "d0d0d0"); [soft(f, (s * 0.44, 0.40, 0.06), (0.88, 0.20, 0.70), "ffffff") for s in (-1, 1)]; [soft(f, (s * 0.44, 0.66, -0.28), (0.88, 0.50, 0.22), "ffffff") for s in (-1, 1)]; soft(f, (0, 0.52, -0.40), (1.98, 0.72, 0.18), "e8e8e8"); [soft(f, (s * 0.96, 0.40, 0.02), (0.18, 0.54, 0.86), "e8e8e8") for s in (-1, 1)]; [f.tube([[x, 0.12, z], [x * 1.02, 0, z * 1.05]], [0.03, 0.018], "3c2717", 8) for x in (-0.88, 0.88) for z in (-0.32, 0.32)]; return f
@prop([(0, 0.24, 0.02, 0.92, 0.46, 0.84), (0, 0.62, -0.32, 0.92, 0.50, 0.22)])
def armchair(): f = Form(); f.box((0, 0.20, 0), (0.80, 0.20, 0.74), "d0d0d0"); soft(f, (0, 0.40, 0.06), (0.62, 0.20, 0.68), "ffffff"); soft(f, (0, 0.62, -0.30), (0.88, 0.74, 0.20), "e8e8e8"); [soft(f, (s * 0.39, 0.40, 0.02), (0.16, 0.50, 0.82), "e8e8e8") for s in (-1, 1)]; [f.tube([[x, 0.12, z], [x * 1.03, 0, z * 1.05]], [0.03, 0.018], "3c2717", 8) for x in (-0.34, 0.34) for z in (-0.30, 0.30)]; return f
@prop([(0, 0.21, 0, 1.1, 0.42, 0.55)])
def lowtable(): f = Form(); loft(f, [(z, 0.56 * w, 0.38, 0.42, 0) for z, w in ((-0.28, 0.80), (-0.24, 0.94), (0, 1), (0.24, 0.94), (0.28, 0.80))], "6b4326", LAC, e=8); [f.tube([[x, 0.38, z], [x * 1.12, 0, z * 1.15]], [0.025, 0.014], "4a2d19", 8, LAC) for x in (-0.40, 0.40) for z in (-0.17, 0.17)]; return f
@prop([(0, 0.38, 0, 1.45, 0.76, 0.82)])
def table(): f = Form(); loft(f, [(z, 0.73 * w, 0.72, 0.765, 0) for z, w in ((-0.41, 0.93), (-0.38, 0.99), (0, 1), (0.38, 0.99), (0.41, 0.93))], "ffffff", LAC, e=8); loft(f, [(z, 0.735 * w, 0.728, 0.757, 0) for z, w in ((-0.415, 0.935), (-0.385, 0.995), (0, 1.004), (0.385, 0.995), (0.415, 0.935))], "c9ccd0", CHROME, e=8); [f.tube([[x, 0.72, z], [x * 1.04, 0, z * 1.05]], 0.02, "c9ccd0", 8, CHROME) for x in (-0.60, 0.60) for z in (-0.30, 0.30)]; return f
@prop([(0, 0.24, 0, 0.42, 0.48, 0.42)])
def chair(): f = Form(); soft(f, (0, 0.46, 0), (0.42, 0.08, 0.42), "ffffff", LAC); soft(f, (0, 0.78, -0.21), (0.40, 0.30, 0.06), "ffffff", LAC); [f.tube([[s * 0.18, 0, 0.20], [s * 0.18, 0.43, 0.16], [s * 0.18, 0.43, -0.16], [s * 0.18, 0.60, -0.23], [s * 0.18, 0.90, -0.25]], 0.012, "c9ccd0", 6, CHROME) for s in (-1, 1)]; [f.tube([[s * 0.18, 0.43, -0.12], [s * 0.18, 0, -0.24]], 0.012, "c9ccd0", 6, CHROME) for s in (-1, 1)]; return f
@prop([(0, 0.85, 0, 0.76, 1.7, 0.72)])
def fridge(): f = Form(); loft(f, [(z, 0.375 * w, 0.06 + q, 1.72 - q, 0) for z, w, q in ((-0.34, 1, 0), (0.22, 1, 0), (0.30, 0.99, 0.01), (0.35, 0.94, 0.03), (0.37, 0.84, 0.07))], "ffffff", LAC, e=7); f.box((0, 0.05, 0), (0.66, 0.10, 0.60), "26282c"); f.tube([[0.27, 1.02, 0.36], [0.27, 1.04, 0.43], [0.27, 1.26, 0.43], [0.27, 1.28, 0.36]], 0.014, "c9ccd0", 8, CHROME); f.box((-0.14, 1.52, 0.372), (0.22, 0.045, 0.012), "c9ccd0", CHROME); return f
@prop([(0, 0.46, 0, 0.72, 0.92, 0.62)])
def stove(): f = Form(); f.box((0, 0.47, 0), (0.72, 0.86, 0.60), "ffffff", LAC); f.box((0, 0.915, 0), (0.74, 0.03, 0.62), "dcd8cc", LAC); f.box((0, 1.03, -0.28), (0.72, 0.22, 0.06), "ffffff", LAC); f.box((0, 0.42, 0.305), (0.56, 0.44, 0.02), "ece8dc", LAC); f.box((0, 0.46, 0.318), (0.36, 0.20, 0.01), "101418", GLASS); f.tube([[-0.24, 0.70, 0.32], [-0.24, 0.70, 0.36], [0.24, 0.70, 0.36], [0.24, 0.70, 0.32]], 0.011, "c9ccd0", 6, CHROME); [disc(f, (x, 0.94, z), 0.095, 0.02, "202226", DULL, 16, "y") for x in (-0.18, 0.18) for z in (-0.13, 0.15)]; [disc(f, (x, 0.82, 0.31), 0.024, 0.03, "26282c", DULL, 10, "z") for x in (-0.24, -0.12, 0, 0.12, 0.24)]; return f
@prop([(0, 0.46, 0, 1.8, 0.92, 0.62)])
def counter(): f = Form(); f.box((0, 0.50, -0.01), (1.8, 0.80, 0.56), "ffffff", LAC); f.box((0, 0.05, -0.03), (1.8, 0.10, 0.50), "26282c"); f.box((0, 0.915, 0), (1.82, 0.04, 0.63), "d8d2c2", LAC); [f.box((x, 0.50, 0.275), (0.42, 0.70, 0.02), "f4f4f4", LAC) for x in (-0.67, -0.22, 0.22, 0.67)]; [f.tube([[x, 0.72, 0.29], [x, 0.72, 0.315], [x, 0.80, 0.315], [x, 0.80, 0.29]], 0.007, "c9ccd0", 6, CHROME) for x in (-0.52, -0.37, 0.37, 0.52)]; f.box((-0.35, 0.94, 0), (0.60, 0.015, 0.42), "aeb4b8", CHROME); f.box((-0.35, 0.945, 0), (0.50, 0.012, 0.32), "5a5e62", CHROME); f.tube([[-0.35, 0.94, -0.23], [-0.35, 1.18, -0.23], [-0.35, 1.22, -0.15], [-0.35, 1.18, -0.06]], 0.013, "c9ccd0", 8, CHROME); return f
@prop([(0, 0.28, 0.0, 1.45, 0.56, 2.05), (0, 0.55, -1.04, 1.5, 1.1, 0.08)])
def bed(): f = Form(); f.box((0, 0.22, 0), (1.42, 0.18, 2.0), "6b4326", LAC); soft(f, (0, 0.40, 0), (1.42, 0.24, 1.98), "efece2"); soft(f, (0, 0.46, 0.28), (1.50, 0.20, 1.46), "ffffff"); [soft(f, (s * 0.36, 0.56, -0.74), (0.62, 0.16, 0.38), "f4f2ea") for s in (-1, 1)]; f.box((0, 0.60, -1.04), (1.50, 1.0, 0.06), "6b4326", LAC); f.box((0, 0.36, 1.02), (1.50, 0.50, 0.05), "6b4326", LAC); [f.box((x, 0.06, z), (0.07, 0.14, 0.07), "4a2d19") for x in (-0.66, 0.66) for z in (-0.95, 0.95)]; return f
@prop([(0, 0.95, 0, 1.1, 1.9, 0.32)])
def shelf():
    f = Form(); r = np.random.default_rng(4); [f.box((s * 0.54, 0.95, 0), (0.03, 1.9, 0.30), "7a5231", LAC) for s in (-1, 1)]; [f.box((0, y, 0), (1.06, 0.03, 0.30), "7a5231", LAC) for y in (0.08, 0.50, 0.92, 1.34, 1.88)]; f.box((0, 0.95, -0.14), (1.06, 1.88, 0.015), "5d3d24")
    for y in (0.10, 0.52, 0.94, 1.36):
        x = -0.50
        while x < 0.42:
            w = r.uniform(0.03, 0.06); h = r.uniform(0.22, 0.33); x += w + (r.random() < 0.12) * 0.14
            if x < 0.5: f.box((x - w / 2, y + h / 2, -0.02), (w * 0.94, h, 0.19), ["8a3a2c", "2f5a62", "b98a3a", "e2dccb", "3f4a36", "6b4a63"][r.integers(6)])
    return f
@prop([(0, 0.55, 0, 0.72, 1.1, 0.46)])
def telly(): f = Form(); loft(f, [(z, 0.34 * w, 0.46, 1.02, 0) for z, w in ((-0.22, 0.7), (-0.16, 0.9), (0, 1), (0.18, 1), (0.20, 0.97))], "6b4326", LAC, e=8); loft(f, [(z, 0.235 * w, 0.76 - 0.20 * w, 0.76 + 0.20 * w, 0) for z, w in ((0.19, 1.08), (0.215, 1.0), (0.23, 0.7), (0.235, 0.2))], "2b3632", GLASS, e=4); q = f.V[-1]; q[:, 0] -= 0.06; [disc(f, (0.26, y, 0.21), 0.026, 0.03, "c9ccd0", CHROME, 12, "z") for y in (0.88, 0.78)]; f.box((0.26, 0.62, 0.205), (0.07, 0.16, 0.01), "3c2717"); [f.tube([[x, 0.47, z], [x * 1.15, 0, z * 1.2]], [0.02, 0.012], "3c2717", 8) for x in (-0.27, 0.27) for z in (-0.13, 0.13)]; [f.tube([[0, 1.02, 0], [s * 0.26, 1.46, 0]], 0.004, "c9ccd0", 5, CHROME) for s in (-1, 1)]; return f
@prop([(0, 0.5, 0, 0.5, 1.0, 0.5)])
def grill(): f = Form(); [f.tube([[math.cos(a) * 0.12, 0.62, math.sin(a) * 0.12], [math.cos(a) * 0.32, 0, math.sin(a) * 0.32]], 0.014, "8d9094", 6, CHROME) for a in (0.5, 2.6, 4.7)]; ball(f, (0, 0.76, 0), (0.29, 0.24, 0.29), "ffffff", LAC, 18); disc(f, (0, 0.78, 0), 0.30, 0.02, "8d9094", CHROME, 20, "y"); f.tube([[-0.06, 1.00, 0], [-0.05, 1.05, 0], [0.05, 1.05, 0], [0.06, 1.00, 0]], 0.012, "3c2717", 6); return f
@prop([(0, 0.45, 0, 0.5, 0.9, 0.5)])
def bin(): f = Form(); f.tube([[0, 0, 0], [0, 0.02, 0], [0, 0.72, 0], [0, 0.73, 0]], [0.21, 0.22, 0.25, 0.265], "aeb4b8", 18, CHROME); [f.tube([[0, y, 0], [0, y + 0.015, 0], [0, y + 0.03, 0]], [0.225 + y * 0.04, 0.24 + y * 0.04, 0.225 + y * 0.04], "9aa0a4", 18, CHROME) for y in (0.2, 0.45)]; f.tube([[0, 0.73, 0], [0, 0.76, 0], [0, 0.82, 0], [0, 0.85, 0]], [0.28, 0.28, 0.16, 0.04], "aeb4b8", 18, CHROME); f.tube([[-0.07, 0.84, 0], [-0.05, 0.90, 0], [0.05, 0.90, 0], [0.07, 0.84, 0]], 0.01, "8d9094", 6, CHROME); return f
@prop([(0, 1.2, 0, 0.35, 2.4, 0.35)], 60, 3.0)
def tree():           # long dead
    f = Form(); r = np.random.default_rng(12)
    def limb(p, d, L, w, n):
        q = [np.array(p, float)]; d = np.array(d, float)
        for i in range(4): d = d + r.normal(size=3) * 0.16 + np.array([0, 0.05, 0]); d /= np.linalg.norm(d); q.append(q[-1] + d * L / 4)
        f.tube(q, np.linspace(w, w * 0.55, 5), "7b6a58", 9 if n else 6)
        if n:
            for _ in range(3 if n > 1 else 2): k = r.integers(2, 5); a = r.uniform(0, 2 * math.pi); limb(q[k], d * 0.6 + np.array([math.cos(a), 0.45, math.sin(a)]) * 0.75, L * r.uniform(0.5, 0.72), w * 0.5, n - 1)
    f.tube([[0, -0.05, 0], [0, 0.10, 0], [0, 0.4, 0]], [0.30, 0.22, 0.17], "7b6a58", 9); limb((0, 0.3, 0), (0.06, 1, 0.03), 2.6, 0.17, 3); return f
@prop([(0, 0.55, 0, 2.0, 1.1, 0.62)], 70)
def hedge():
    f = Form(); r = np.random.default_rng(5); n = 26; z = np.linspace(-1.02, 1.02, 15); k = (1 - np.abs(z / 1.03) ** 8) ** (1 / 8); rows = []
    for a, b in zip(z, k): x, y = ring(0.31 * b, 0, 0.5 + 0.60 * b, n, 5.0); g = r.normal(size=n) * 0.022; rows.append(np.stack([np.full(n, a) + r.normal(size=n) * 0.012, y + g * (y > 0.1), x * (1 + g * 3)], 1))
    f.solid(rows, "ffffff"); return f
@prop([(-1.5, 1.0, 0, 0.1, 2.0, 0.1), (1.5, 1.0, 0, 0.1, 2.0, 0.1)], 50)
def washing():
    f = Form(); [f.tube([[x, 0, 0], [x, 2.05, 0]], 0.035, "8d9094", 8, CHROME) for x in (-1.5, 1.5)]; [f.tube([[x, 2.0, -0.4], [x, 2.0, 0.4]], 0.025, "8d9094", 8, CHROME) for x in (-1.5, 1.5)]
    for z, c, x0, x1, L in ((-0.35, "e9e6dc", -1.2, 0.2, 1.35), (0.35, "b5604a", -0.3, 0.9, 1.1), (0.35, "cfd6d4", 1.0, 1.4, 0.8)):
        x = np.linspace(x0, x1, 15); w = np.linspace(0, 1, 6); g = [[ [a, 2.0 - v * L, z + 0.05 * v * math.sin(a * 9 + z)] for a in x] for v in w]; g = np.array(g); V, F = S.grid(g); f.add(V, F, c); f.add(V + [0, 0, 0.006], F[:, ::-1], c)
    [f.tube([[-1.5, 2.0, z], [1.5, 2.0, z]], 0.006, "d8d6cc", 5) for z in (-0.35, 0.35)]; return f
if __name__ == "__main__":
    out = {}; info = dict(name="town", solids={})
    for n, (fn, hard, far, solids) in P.items():
        if len(sys.argv) > 2 and n not in sys.argv[2:]: continue
        V, N, C, F = S.dress(*fn().get(), hard, True, far); out[n] = (V, N, C, F[:, ::-1]); info["solids"][n] = solids; print(n, len(F), end="  ")
    import json
    path = sys.argv[1].rstrip("/") + "/props.txt"; S.save(path, out, info); head, rest = open(path).read().split("\n", 1); head = json.loads(head); head["points"] = {}
    for q in head["parts"].values(): q["at"] = [0, 0, 0]
    open(path, "w").write(json.dumps(head, separators=(",", ":")) + "\n" + rest); print()
