# The big ones on the road. heavy.py OUT/ : box lorry, city bus, log lorry with its logs, tanker, car transporter. Nose to +z, origin on the road.
import sys, math, numpy as np
import shapes as S
from shapes import Form
P = {}
def big(f): P[f.__name__] = f; return f
def slab(f, x0, x1, y0, y1, z0, z1, c, g=0.0): f.box(((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2), (abs(x1 - x0), abs(y1 - y0), abs(z1 - z0)), c, g)
def ring(x, r, y, z, n=18): a = np.linspace(0, 2 * math.pi, n + 1)[:-1]; return np.stack([np.full(n, x), y + np.sin(a) * r, z + np.cos(a) * r], 1)
def wheel(f, x, z, r=0.50, w=0.30, twin=False):
    for s in (-1, 1):
        o = s * x; f.solid([ring(o - s * w, r * 0.96, r, z), ring(o - s * w * 0.9, r, r, z), ring(o - s * 0.04, r, r, z), ring(o, r * 0.93, r, z), ring(o - s * 0.02, r * 0.62, r, z)], "17181b"); f.solid([ring(o - s * (0.02 if not twin else 0.0), r * 0.60, r, z, 14), ring(o - s * (0.10 if twin else -0.03), r * 0.30, r, z, 14), ring(o + s * 0.02, r * 0.16, r, z, 14)], "a9adb2")
        for i in range(5): a = i * 1.2566; f.box((o - s * (0.03 if twin else -0.01), r + math.sin(a) * r * 0.44, z + math.cos(a) * r * 0.44), (0.03, 0.09, 0.09), "2a2c30", 0, 0, a)
def cab(f, z, h=2.75, low=0.55, col="ffffff"):          # a flat-nosed cab whose front is at z
    F = [(-0.98, low + 0.05), (0.98, low + 0.05), (1.20, low + 0.12), (1.22, 1.55), (1.14, h - 0.16), (0.96, h), (-0.96, h), (-1.14, h - 0.16), (-1.22, 1.55), (-1.20, low + 0.12)]
    def at(q, dz, k=1.0): return [[x * k, y, z - q - (0.30 * max(0.0, (y - 1.45) / (h - 1.45)) ** 1.3 if dz else 0.0)] for x, y in F]
    f.solid([at(2.15, 0), at(0.40, 0), at(0.10, 1), at(0.0, 1, 0.94)], col)
    g = lambda y: 0.30 * max(0.0, (y - 1.45) / (h - 1.45)) ** 1.3
    ys = (1.52, h - 0.34); f.solid([[[-1.00, ys[0], z - g(ys[0]) + o], [1.00, ys[0], z - g(ys[0]) + o], [0.92, ys[1], z - g(ys[1]) + o], [-0.92, ys[1], z - g(ys[1]) + o]] for o in (-0.05, 0.025)], "0c1116")
    f.solid([[[-0.98, h - 0.26, z - 0.02], [0.98, h - 0.26, z - 0.02], [0.98, h - 0.10, z - 0.26], [-0.98, h - 0.10, z - 0.26]], [[-0.98, h - 0.30, z + 0.10], [0.98, h - 0.30, z + 0.10], [0.98, h - 0.24, z + 0.10], [-0.98, h - 0.24, z + 0.10]]], "20242a")
    for s in (-1, 1):
        f.solid([[[s * (1.225 if y < 1.7 else 1.165), y, z - zz] for zz, y in ((0.34, 1.58), (1.45, 1.58), (1.45, h - 0.40), (0.62, h - 0.40))] for _ in (0,)] + [[[s * (1.235 if y < 1.7 else 1.175), y, z - zz] for zz, y in ((0.34, 1.58), (1.45, 1.58), (1.45, h - 0.40), (0.62, h - 0.40))]], "0c1116")
        slab(f, s * 1.225, s * 1.245, 0.70, 1.52, z - 1.50, z - 1.47, "15171a"); slab(f, s * 1.225, s * 1.245, 0.70, 1.52, z - 0.32, z - 0.29, "15171a"); slab(f, s * 1.225, s * 1.25, 1.30, 1.35, z - 1.42, z - 1.22, "15171a")
        f.box((s * 1.42, 1.95, z - 0.12), (0.20, 0.62, 0.12), "15171a"); f.box((s * 1.30, 2.22, z - 0.16), (0.22, 0.05, 0.05), "15171a"); f.box((s * 0.82, 0.83, z + 0.01), (0.50, 0.22, 0.05), "fff2d8", 1.0); f.box((s * 1.13, 0.83, z - 0.03), (0.13, 0.20, 0.08), "ff9a1e", 0.6); slab(f, s * 1.0, s * 1.24, 0.42, 0.52, z - 1.45, z - 0.95, "2b2e33")
    slab(f, -1.18, 1.18, 0.38, 0.72, z - 0.35, z + 0.10, "24272c"); [slab(f, -0.62, 0.62, y, y + 0.06, z + 0.0, z + 0.035, "24272c") for y in (0.98, 1.10, 1.22, 1.34)]; slab(f, -0.26, 0.26, 0.48, 0.60, z + 0.10, z + 0.12, "d8d8d0"); slab(f, -1.05, 1.05, 0.6, 1.4, z - 2.35, z - 2.1, "1b1d21")
def tailend(f, z, y=0.86, w=1.05):
    slab(f, -1.18, 1.18, 0.48, 0.62, z, z + 0.10, "2b2e33"); slab(f, -0.26, 0.26, y - 0.06, y + 0.06, z - 0.03, z, "d8d8d0")
    for s in (-1, 1): f.box((s * w, y, z - 0.02), (0.30, 0.17, 0.06), "ff2010", 1.0); f.box((s * (w - 0.24), y, z - 0.02), (0.14, 0.17, 0.05), "ff9a1e", 0.5)
def frame(f, z0, z1): [slab(f, s * 0.36, s * 0.48, 0.74, 0.98, z0, z1, "1f2226") for s in (-1, 1)]
@big
def lorry():          # 9.6 long, a box on a flat bed
    f = Form(); cab(f, 4.70); frame(f, -4.8, 3.0); slab(f, -1.24, 1.24, 1.02, 3.42, -4.86, 2.30, "f1f1ee"); slab(f, -1.255, 1.255, 0.98, 1.10, -4.88, 2.32, "7c8085"); slab(f, -1.255, 1.255, 3.36, 3.46, -4.88, 2.32, "9a9ea3")
    for s in (-1, 1):
        slab(f, s * 1.24, s * 1.250, 1.55, 2.95, -4.1, 1.5, "ffffff"); [slab(f, s * 1.24, s * 1.262, 1.1, 3.36, z - 0.03, z + 0.03, "9a9ea3") for z in (-4.84, 2.28)]; slab(f, s * 0.98, s * 1.18, 0.56, 0.72, -1.5, 1.4, "8c9095"); slab(f, s * 0.98, s * 1.18, 0.82, 0.94, -1.5, 1.4, "8c9095"); [slab(f, s * 1.24, s * 1.256, 1.13, 1.18, z, z + 0.5, "ff9a1e", 0.35) for z in (-3.6, -1.2, 1.2)]
        [slab(f, s * 0.03, s * 1.18, 1.16, 3.30, -4.90, -4.87, "dcdcd8")]; [f.box((s * 0.14, 2.2, -4.93), (0.04, 2.0, 0.04), "74787d")]; [f.box((s * 1.15, y, -4.92), (0.12, 0.10, 0.05), "74787d") for y in (1.4, 2.2, 3.0)]
    tailend(f, -5.0); wheel(f, 1.14, 3.45); wheel(f, 1.14, -3.05, twin=True); slab(f, -0.9, -0.5, 0.45, 0.9, 1.6, 2.4, "9a9ea3"); return f
@big
def bus():            # a city bus, 10.6 long
    f = Form(); L = 5.2; pr = [(-1.10, 0.36), (1.10, 0.36), (1.25, 0.50), (1.25, 2.55), (1.12, 2.92), (0.80, 3.04), (-0.80, 3.04), (-1.12, 2.92), (-1.25, 2.55), (-1.25, 0.50)]
    f.solid([[[x * k, y, z - (0.22 * max(0, (y - 1.2) / 1.8) if z > 4 else 0)] for x, y in pr] for z, k in ((-L, 0.97), (-L + 0.12, 1.0), (L - 0.20, 1.0), (L, 0.95))], "ffffff")
    for s in (-1, 1):
        slab(f, s * 1.245, s * 1.256, 1.38, 2.42, -4.95, 4.55, "0c1116"); [slab(f, s * 1.25, s * 1.262, 1.38, 2.42, z - 0.04, z + 0.04, "191c20") for z in np.arange(-4.95, 4.7, 1.36)]; slab(f, s * 1.245, s * 1.258, 0.95, 1.06, -5.0, 4.7, "30343a"); [slab(f, s * 1.25, s * 1.264, 1.42, 2.38, z + 0.10, z + 0.16, "ffd9a0", 0.30) for z in np.arange(-4.7, 4.0, 1.36)]
        f.box((s * 1.40, 2.25, L - 0.05), (0.16, 0.44, 0.10), "15171a"); f.box((s * 0.86, 0.86, L + 0.0), (0.42, 0.20, 0.05), "fff2d8", 1.0); f.box((s * 1.14, 0.86, L - 0.04), (0.12, 0.20, 0.08), "ff9a1e", 0.6)
    [slab(f, 1.25, 1.268, 0.50, 2.45, z, z + 1.15, "0c1116") for z in (3.3, -0.9)]; [slab(f, 1.26, 1.276, 0.50, 2.45, z + 0.55, z + 0.60, "8c9095") for z in (3.3, -0.9)]
    f.solid([[[-1.08, 1.25, L - 0.005 + o], [1.08, 1.25, L - 0.005 + o], [1.02, 2.50, L - 0.155 + o], [-1.02, 2.50, L - 0.155 + o]] for o in (-0.03, 0.03)], "0c1116"); f.box((0, 2.70, L - 0.17), (1.5, 0.26, 0.06), "ffb347", 0.95); slab(f, -1.16, 1.16, 0.34, 0.62, L - 0.1, L + 0.08, "24272c"); slab(f, -0.26, 0.26, 0.42, 0.54, L + 0.08, L + 0.10, "d8d8d0")
    f.box((0, 1.95, -L - 0.01), (1.9, 0.85, 0.05), "0c1116"); [slab(f, -0.8, 0.8, y, y + 0.05, -L - 0.03, -L, "24272c") for y in np.arange(0.85, 1.35, 0.1)]; tailend(f, -L - 0.05, 0.74, 1.0); f.box((0, 3.12, -2.6), (1.7, 0.26, 2.4), "dcdcd8"); f.box((0, 3.10, 1.6), (1.5, 0.20, 1.5), "dcdcd8")
    wheel(f, 1.20, 3.0 - 0.35, 0.47); wheel(f, 1.20, -3.0, 0.47, twin=True); return f
@big
def logger():         # what carries the logs: cab, long frame, stakes
    f = Form(); cab(f, 4.90, 2.85); frame(f, -5.4, 3.2); slab(f, -1.15, 1.15, 0.98, 1.10, 1.9, 2.6, "3a3e44"); f.box((0, 2.0, 2.45), (2.3, 1.7, 0.10), "3a3e44")
    for z in (1.6, -0.6, -2.8, -5.0): slab(f, -1.22, 1.22, 0.98, 1.16, z - 0.10, z + 0.10, "c2571a"); [f.box((s * 1.16, 1.75, z), (0.12, 1.35, 0.14), "c2571a") for s in (-1, 1)]
    tailend(f, -5.5); wheel(f, 1.14, 3.6); wheel(f, 1.14, -2.1, twin=True); wheel(f, 1.14, -3.4, twin=True); [f.box((s * 1.0, 0.9, 1.2), (0.3, 0.5, 1.1), "9a9ea3") for s in (-1, 1)]; return f
@big
def log():            # one of them, 6.6 long, lying along z
    f = Form(); r = np.random.default_rng(8); n = 11; a = np.linspace(0, 2 * math.pi, n + 1)[:-1]; w = 1 + r.uniform(-0.09, 0.09, n); Z = (-3.3, -3.28, -1.2, 1.0, 3.28, 3.3); f.solid([np.stack([np.cos(a) * w * q * (0.31 - 0.010 * z), np.sin(a) * w * q * (0.31 - 0.010 * z), np.full(n, z)], 1) for z, q in zip(Z, (0.93, 1, 1.03, 0.98, 1, 0.93))], "6a4c36")
    for z in (-3.302, 3.302): [f.solid([np.stack([np.cos(a) * q * (0.31 - 0.010 * z), np.sin(a) * q * (0.31 - 0.010 * z), np.full(n, z + math.copysign(o, z))], 1) for o in (0.0, 0.004 * (1 + k))], c) for k, (q, c) in enumerate(((0.86, "d9b27c"), (0.55, "c89a62"), (0.25, "b98650")))]
    return f
@big
def tractor():        # pulls the tanker: only the front half; it bends behind the cab
    f = Form(); cab(f, 3.10, 2.95); frame(f, -2.9, 1.2); f.solid([[[math.cos(q) * 0.55, 1.05 + y, -1.7 + math.sin(q) * 0.75] for q in np.linspace(0, 6.283, 13)[:-1]] for y in (0.0, 0.14)], "2b2e33"); wheel(f, 1.14, 1.75); wheel(f, 1.14, -1.4, twin=True); wheel(f, 1.14, -2.6, twin=True)
    for s in (-1, 1): f.tube([[s * 0.62, 0.9, 0.75], [s * 0.62, 3.2, 0.75], [s * 0.62, 3.45, 0.62]], 0.07, "b9bdc2", 9); f.tube([[s * 0.98, 0.72, -0.9], [s * 0.98, 0.72, 0.7]], 0.30, "b9bdc2", 14)
    return f
@big
def tank():           # the tanker itself, hung on at z = 0, 10 behind that
    f = Form(); n = 22; a = np.linspace(0, 2 * math.pi, n + 1)[:-1]; R = lambda z, q: np.stack([np.cos(a) * 1.18 * q, 1.98 + np.sin(a) * 0.98 * q, np.full(n, z)], 1); f.solid([R(1.25, 0.55), R(1.10, 0.88), R(0.90, 1.0), R(-8.6, 1.0), R(-8.8, 0.88), R(-8.95, 0.55)], "e9ebec")
    [f.solid([R(z - 0.05, 1.0), R(z - 0.04, 1.02), R(z + 0.04, 1.02), R(z + 0.05, 1.0)], "8c9095") for z in (0.4, -2.0, -4.2, -6.4, -8.4)]; f.solid([np.stack([np.cos(a) * 1.187, 1.98 + np.sin(a) * 0.985, np.full(n, z)], 1) for z in (-3.4, -5.0)], "ffffff")
    frame(f, -8.7, 1.0); slab(f, -0.22, 0.22, 2.96, 3.02, -8.2, 0.6, "3a3e44"); [f.box((0, 3.04, z), (0.55, 0.10, 0.55), "8c9095") for z in (-1.0, -3.2, -5.4, -7.6)]; f.tube([[0.5, 1.1, -8.8], [0.5, 2.9, -9.0], [0.5, 3.1, -8.6]], 0.03, "8c9095", 5); f.tube([[0.8, 1.1, -8.8], [0.8, 2.8, -9.0], [0.8, 3.1, -8.6]], 0.03, "8c9095", 5); [slab(f, 0.5, 0.8, y, y + 0.03, -8.97, -8.93, "8c9095") for y in np.arange(1.3, 2.9, 0.3)]
    for s in (-1, 1): f.box((s * 0.45, 0.5, -0.9), (0.12, 0.8, 0.12), "3a3e44"); f.solid([[[s * 1.20, 1.72 + dy, z] for dy, z in ((0, -1.4), (0.32, -1.08), (0.64, -1.4), (0.32, -1.72))], [[s * 1.215, 1.72 + dy, z] for dy, z in ((0, -1.4), (0.32, -1.08), (0.64, -1.4), (0.32, -1.72))]], "e8541c")
    [wheel(f, 1.14, z, twin=True) for z in (-5.6, -6.8, -8.0)]; tailend(f, -9.0); return f
@big
def carrier():        # carries four cars, two above two; the deck behind is let down like a ramp. Its trailer is stiff: one piece, 12.4 long
    f = Form(); cab(f, 6.10, 2.75, col="e8e8e6"); frame(f, -6.0, 4.4)
    for y, z0, z1 in ((0.98, -6.0, 3.4), (2.78, -5.4, 3.6)):
        for s in (-1, 1): slab(f, s * 0.42, s * 1.18, y, y + 0.09, z0, z1, "ffffff"); slab(f, s * 1.18, s * 1.24, y - 0.10, y + 0.16, z0, z1, "2b2f35"); [slab(f, s * 0.46, s * 1.14, y + 0.09, y + 0.105, z, z + 0.06, "4a4f56") for z in np.arange(z0 + 0.3, z1 - 0.2, 0.42)]
        [slab(f, -0.42, 0.42, y - 0.04, y + 0.03, z - 0.07, z + 0.07, "2b2f35") for z in np.arange(z0 + 0.4, z1, 1.4)]
    for z in (3.2, -0.9, -5.0):
        for s in (-1, 1): slab(f, s * 1.12, s * 1.25, 0.9, 3.55 if z == -0.9 else 2.95, z - 0.08, z + 0.08, "2b2f35")
    for s in (-1, 1): f.tube([[s * 1.19, 1.0, 1.9], [s * 1.19, 2.75, 0.2]], 0.045, "8c9095", 6); f.tube([[s * 1.19, 1.0, -3.9], [s * 1.19, 2.75, -2.2]], 0.045, "8c9095", 6); [f.box((s * 1.255, 1.03, z), (0.03, 0.08, 0.16), "ff9a1e", 0.5) for z in (-3.4, 0.4, 2.6)]
    for s in (-1, 1): f.solid([[[s * 0.45, 0.99, -6.0], [s * 1.1, 0.99, -6.0], [s * 1.1, 0.24, -8.0], [s * 0.45, 0.24, -8.0]], [[s * 0.45, 1.06, -6.0], [s * 1.1, 1.06, -6.0], [s * 1.1, 0.31, -8.0], [s * 0.45, 0.31, -8.0]]], "70757c")
    tailend(f, -6.05, 0.80); wheel(f, 1.14, 4.85); wheel(f, 1.14, -2.4, twin=True); wheel(f, 1.14, -3.7, twin=True); return f
@big
def plane():          # a small two-engined aeroplane, 9.6 from tip to tip, 8.6 long, standing on its wheels
    f = Form(); n = 16; a = np.linspace(0, 2 * math.pi, n + 1)[:-1]
    def R(z, w, h, y): return np.stack([np.cos(a) * w * (1 - 0.10 * np.sin(2 * a) ** 2 * 0), y + np.sin(a) * h, np.full(n, z)], 1)
    f.solid([R(4.05, 0.06, 0.06, 1.25), R(3.9, 0.24, 0.22, 1.27), R(3.3, 0.46, 0.42, 1.33), R(2.4, 0.60, 0.60, 1.45), R(1.2, 0.66, 0.74, 1.55), R(-0.6, 0.64, 0.72, 1.57), R(-2.0, 0.42, 0.50, 1.66), R(-3.4, 0.20, 0.27, 1.80), R(-4.5, 0.07, 0.12, 1.90)], "f1f1ee")
    for s in (-1, 1):
        f.solid([[[s * q, 1.62, 1.95 - t], [s * q, 1.62, 0.55], [s * (q - 0.12), 2.02, 0.55], [s * (q - 0.16), 2.02, 1.55 - t]] for q, t in ((0.60, 0.0), (0.665, 0.0))], "0c1116"); [slab(f, s * 0.55, s * 0.672, 1.62, 1.95, z, z + 0.66, "0c1116") for z in (-0.25, -1.05)]
        slab(f, s * 0.60, s * 0.678, 1.30, 1.44, -1.2, 2.2, "c4161c")
        # wing: thick at the root, a little upwards, its engine half a metre ahead of it
        W = lambda x, z0, z1, y, h: [[s * x, y, z1], [s * x, y + h, z1 - (z1 - z0) * 0.25], [s * x, y + h * 0.7, z0 + (z1 - z0) * 0.3], [s * x, y, z0], [s * x, y - h * 0.5, z1 - (z1 - z0) * 0.35]]
        f.solid([W(0.40, -0.75, 1.15, 1.06, 0.15), W(1.75, -0.65, 1.02, 1.14, 0.13), W(4.55, -0.35, 0.72, 1.36, 0.08), W(4.80, -0.15, 0.45, 1.39, 0.04)], "f1f1ee"); f.solid([W(4.05, -0.42, 0.78, 1.315, 0.092), W(4.56, -0.36, 0.73, 1.355, 0.086)], "c4161c"); f.box((s * 4.82, 1.40, 0.2), (0.06, 0.05, 0.16), "ff2010" if s < 0 else "20ff60", 1.0)
        E = lambda z, r, y=1.20: np.stack([s * 1.75 + np.cos(a) * r, y + np.sin(a) * r * 1.05, np.full(n, z)], 1)
        f.solid([E(2.05, 0.10), E(1.98, 0.27), E(1.6, 0.33), E(0.6, 0.32), E(-0.7, 0.10, 1.26)], "f1f1ee"); f.solid([E(2.40, 0.02), E(2.25, 0.10), E(2.04, 0.13)], "8c9095"); f.box((s * 1.75, 1.05, 2.0), (0.26, 0.10, 0.06), "17181b")
        f.tube([[s * 1.75, 1.0, 0.25], [s * 1.75, 0.30, 0.20]], 0.05, "8c9095", 7); wheel_(f, s * 1.75, 0.20, 0.27, 0.16)
        f.solid([[[s * x, y, z1], [s * x, y + 0.05, (z0 + z1) / 2], [s * x, y, z0]] for x, z0, z1, y in ((0.05, -4.55, -3.55, 1.92), (1.75, -4.45, -3.90, 1.98))], "f1f1ee")
    f.solid([[[o, 1.95, -3.2], [o, 3.35, -4.25], [o, 3.35, -4.75], [o, 1.95, -4.60]] for o in (-0.035, 0.035)], "c4161c"); f.solid([[[x, 1.72, 2.62], [x * 0.86, 2.13, 1.98]] + [[-x * 0.86, 2.13, 1.98], [-x, 1.72, 2.62]] for x in (0.50,)] + [[[x, 1.74, 2.68], [x * 0.86, 2.16, 2.02]] + [[-x * 0.86, 2.16, 2.02], [-x, 1.74, 2.68]] for x in (0.50,)], "0c1116")
    f.tube([[0, 1.0, 3.0], [0, 0.28, 3.1]], 0.045, "8c9095", 7); wheel_(f, 0.0, 3.1, 0.24, 0.14); f.box((0, 1.12, 3.72), (0.16, 0.10, 0.10), "fff2d8", 1.0); return f
def wheel_(f, x, z, r, w): f.solid([ring(x - w * 0.5, r * 0.9, r, z, 14), ring(x - w * 0.4, r, r, z, 14), ring(x + w * 0.4, r, r, z, 14), ring(x + w * 0.5, r * 0.9, r, z, 14)], "17181b"); f.solid([ring(x - w * 0.53, r * 0.5, r, z, 12), ring(x + w * 0.53, r * 0.5, r, z, 12)], "b9bdc2")
@big
def blades():         # one airscrew, turning round z
    f = Form()
    for k in range(3): q = k * 2.0944; c, s = math.cos(q), math.sin(q); f.solid([[[c * r - s * w, s * r + c * w, 0.03], [c * r + s * w, s * r - c * w, -0.03], [c * r + s * w * 0.8, s * r - c * w * 0.8, -0.05], [c * r - s * w * 0.8, s * r + c * w * 0.8, 0.01]] for r, w in ((0.08, 0.05), (0.45, 0.09), (0.85, 0.07), (0.95, 0.03))], "24272c" if k else "24272c")
    return f
if __name__ == "__main__":
    out = {}
    for n, g in P.items(): V, N, C, F = S.dress(*g().get(), 40.0, n != "log", 3.0, 16); out[n] = (V, N, C, F); print(n, len(V), len(F), end="  ")
    S.save(sys.argv[1].rstrip("/") + "/heavy.txt", out); print()
