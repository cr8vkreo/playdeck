# What stands in the snow. winter.py OUT/ : firs carrying snow, a wooden house, banks a plough has thrown up, a hut on the ice. Origin on the ground.
import sys, math, numpy as np
import shapes as S
from shapes import Form
P = {}
SNOW = "e4ebf5"
def winter(f): P[f.__name__] = f; return f
def slab(f, x0, x1, y0, y1, z0, z1, c, g=0.0): f.box(((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2), (abs(x1 - x0), abs(y1 - y0), abs(z1 - z0)), c, g)
def skirt(f, r, y0, y1, rad, col, n=9, deep=0.30, lift=0.0, wind=0.0):          # one ring of branches: a cone with a torn lower edge
    a = np.arange(n * 2) * math.pi / n + r.uniform(0, 6.28); k = np.where(np.arange(n * 2) % 2, 1 - deep, 1.0) * r.uniform(0.88, 1.08, n * 2); low = np.stack([np.cos(a) * rad * k + wind, y0 + lift + np.where(np.arange(n * 2) % 2, 0.16, 0.0) * (y1 - y0) + r.uniform(-0.05, 0.05, n * 2), np.sin(a) * rad * k], 1)
    V = np.vstack([low, [[0, y1 + lift, 0], [0, y0 + (y1 - y0) * 0.35, 0]]]); m = n * 2; i = np.arange(m); j = (i + 1) % m; f.add(V, np.vstack([np.stack([i, np.full(m, m), j], 1), np.stack([i, j, np.full(m, m + 1)], 1)]), col)
def conifer(seed, tall, wide, rings, white):
    r = np.random.default_rng(seed); f = Form(); f.tube([[0, -0.8, 0], [0, tall * 0.5, 0]], [0.20 * tall / 9, 0.07], "3b2d25", 6); y = tall * 0.12
    for k in range(rings):
        u = k / rings; rad = wide * (1 - u) ** 0.86 + 0.12; h = tall * 0.30 * (1 - 0.35 * u); top = min(y + h, tall); green = ["1d3a2f", "22443a", "1a352c"][k % 3]; skirt(f, r, y, top, rad, green, 9 - (k > 2) * 2); skirt(f, r, y + h * 0.26, top + 0.05, rad * white * r.uniform(0.86, 1.05), SNOW, 7, 0.36, 0.05); y += (tall * 0.98 - tall * 0.12) / rings * (1.10 - 0.2 * u)
    return f
@winter
def fir(): return conifer(3, 9.5, 2.35, 6, 0.74)
@winter
def fir2(): return conifer(8, 6.2, 1.95, 5, 0.86)
@winter
def fir3(): return conifer(15, 12.5, 2.5, 7, 0.60)
@winter
def chalet():          # the road lies towards -x
    f = Form(); slab(f, -4.2, 4.2, -2.5, 1.0, -5.0, 5.0, "77716c"); slab(f, -4.0, 4.0, 1.0, 5.6, -4.8, 4.8, "6b4630"); [slab(f, -4.08, 4.08, y, y + 0.07, -4.88, 4.88, "54361f") for y in np.arange(1.35, 5.6, 0.55)]
    f.solid([[[x, 5.6, -4.8], [x, 8.3, 0], [x, 5.6, 4.8]] for x in (-4.0, 4.0)], "6b4630")
    for s in (-1, 1):
        f.solid([[[x, 5.35, s * 5.9], [x, 8.55, 0], [x, 8.80, 0], [x, 5.55, s * 6.0]] for x in (-5.6, 5.0)], "4a3022"); f.solid([[[x, 5.52, s * 6.05], [x, 8.76, 0], [x, 9.45, 0], [x, 6.05, s * 6.12]] for x in (-5.7, 5.1)], SNOW)
    slab(f, -5.4, -4.0, 3.30, 3.48, -4.8, 4.8, "4a3022"); slab(f, -5.42, -5.30, 3.48, 4.30, -4.8, 4.8, "7d5438"); [slab(f, -5.46, -5.26, 3.44, 4.34, z - 0.06, z + 0.06, "4a3022") for z in np.linspace(-4.7, 4.7, 9)]; slab(f, -5.5, -5.22, 4.30, 4.44, -4.8, 4.8, SNOW)
    for z in (-3.1, 0.0, 3.1): slab(f, -4.10, -3.9, 3.75, 5.05, z - 0.55, z + 0.55, "ffc878", 0.85); slab(f, -4.16, -4.02, 3.75, 5.05, z - 0.04, z + 0.04, "3a2418"); [slab(f, -4.18, -4.0, 3.70, 5.10, z + q * 0.80 - 0.22, z + q * 0.80 + 0.22, "3f6a52") for q in (-1, 1)]
    for z in (-2.9, 2.9): slab(f, -4.10, -3.9, 1.6, 2.75, z - 0.7, z + 0.7, "ffc878", 0.85); slab(f, -4.16, -4.02, 1.6, 2.75, z - 0.04, z + 0.04, "3a2418")
    slab(f, -4.12, -3.9, 1.0, 3.1, -0.55, 0.55, "3a2418"); f.box((-4.35, 3.0, 0.9), (0.24, 0.34, 0.24), "ffd090", 1.0); slab(f, -4.10, -3.9, 6.2, 7.1, -0.45, 0.45, "ffc878", 0.85); slab(f, 1.2, 2.2, 6.4, 9.9, 1.4, 2.4, "77716c"); slab(f, 1.05, 2.35, 9.9, 10.2, 1.25, 2.55, SNOW); [slab(f, -5.35, -5.15, 0, 3.3, z - 0.1, z + 0.1, "4a3022") for z in (-4.6, 4.6)]
    [f.tube([[-4.6 - 0.36 * (k % 2), 1.18 + 0.30 * (k // 2), -4.4 + 0.0], [-4.6 - 0.36 * (k % 2), 1.18 + 0.30 * (k // 2), -2.6]], 0.15, "8a6a4a", 6) for k in range(6)]; return f
def lump(seed, long, tall, deep, n=11, m=6):          # a heap: soft on top, broken at its foot
    r = np.random.default_rng(seed); u = np.linspace(-1, 1, n); v = np.linspace(-1, 1, m); U, W = np.meshgrid(u, v, indexing="ij"); h = np.clip(1 - np.abs(U) ** 2.6, 0, 1) ** 0.6 * np.clip(1 - np.abs(W) ** 2.2, 0, 1) ** 0.75 * (1 + r.normal(size=U.shape) * 0.16); return S.grid(np.stack([W * deep / 2 * (1 + 0.1 * r.normal(size=U.shape)), h * tall - 0.12, U * long / 2], 2))
@winter
def drift(): f = Form(); V, F = lump(4, 7.6, 1.05, 2.3); return f.add(V, F, SNOW)
@winter
def drift2(): f = Form(); V, F = lump(9, 5.6, 0.80, 2.0); f.add(V, F, SNOW); r = np.random.default_rng(2); [f.box((r.uniform(-1, 1), r.uniform(0.1, 0.5), r.uniform(-2, 2)), r.uniform(0.25, 0.55, 3), "d2dcea", 0, *r.uniform(-0.6, 0.6, 3)) for _ in range(9)]; return f
@winter
def slide_():          # what an avalanche leaves on the road: 24 m of it along z, 13 m wide, thick at +x, thin at -x
    r = np.random.default_rng(6); f = Form(); n, m = 25, 13; U, W = np.meshgrid(np.linspace(-1, 1, n), np.linspace(-1, 1, m), indexing="ij"); h = np.clip(1 - np.abs(U) ** 3, 0, 1) ** 0.5 * (0.18 + 0.82 * np.clip((W + 1) / 2, 0, 1) ** 0.8) * np.clip((W + 1.0) * 5, 0, 1) * (1 + r.normal(size=U.shape) * 0.17); edge = W * 0.5 + (W < -0.5) * (r.normal(size=(n, 1)) * 0.05); V, F = S.grid(np.stack([edge * 13, h * 1.55 - 0.05, U * 12], 2)); f.add(V, F, SNOW)
    for _ in range(46): x = r.uniform(-0.5, 0.45); z = r.uniform(-11, 11); q = r.uniform(0.35, 1.15); f.box((x * 13, 0.10 + (x + 0.5) * 1.15, z), (q * 1.1, q * 0.8, q), "d2dcea", 0, *r.uniform(-0.7, 0.7, 3))
    return f
@winter
def hut(): f = Form(); slab(f, -1.2, 1.2, 0.1, 2.1, -1.0, 1.0, "9c3b2c"); f.solid([[[x, 2.0, -1.3], [x, 2.75, 0], [x, 2.95, 0], [x, 2.2, -1.35]] for x in (-1.5, 1.5)], SNOW); f.solid([[[x, 2.0, 1.3], [x, 2.75, 0], [x, 2.95, 0], [x, 2.2, 1.35]] for x in (-1.5, 1.5)], SNOW); slab(f, -1.24, -1.1, 0.9, 1.5, -0.35, 0.35, "ffc878", 0.9); f.tube([[0.5, 2.3, 0.4], [0.5, 3.3, 0.4]], 0.09, "33363a", 6); return f
@winter
def gondola():          # hangs from its own origin; the rope runs along z
    f = Form(); f.tube([[0, 0.1, 0], [0, -0.5, 0], [0.55, -1.2, 0], [0, -1.9, 0]], 0.06, "3a3f46", 6); f.box((0, 0.05, 0), (0.16, 0.22, 0.9), "3a3f46"); f.box((0, -2.02, 0), (1.5, 0.16, 1.9), "c8392c"); f.box((0, -2.62, 0), (1.75, 1.05, 2.15), "16202a"); f.box((0, -3.50, 0), (1.80, 0.74, 2.20), "c8392c"); f.box((0, -1.90, 0), (1.4, 0.10, 1.8), SNOW); [f.box((x, -2.62, z), (0.09, 1.06, 0.09), "c8392c") for x in (-0.87, 0.87) for z in (-1.06, 1.06)]; f.box((0, -2.2, 0), (0.5, 0.06, 0.5), "ffdca8", 0.9); return f
@winter
def pylon():          # carries the rope 15 m up; rope along z on both sides
    f = Form(); f.tube([[0, -2.5, 0], [0, 14.2, 0]], [0.42, 0.26], "7b858f", 9); slab(f, -3.4, 3.4, 14.1, 14.5, -0.22, 0.22, "7b858f"); [f.box((x, 14.75, 0), (0.22, 0.5, 2.2), "3a3f46") for x in (-3, 3)]; slab(f, -3.4, 3.4, 14.5, 14.66, -0.24, 0.24, SNOW); [f.tube([[0.44, y, -0.16], [0.44, y, 0.16]], 0.03, "3a3f46", 4) for y in np.arange(0.6, 13.6, 0.6)]; return f
@winter
def plough():          # parked beside the road, nose to +z, an orange lamp on its roof
    f = Form(); [f.tube([[x - 0.2, 0.55, z], [x + 0.2, 0.55, z]], 0.55, "17181b", 12) for x in (-0.95, 0.95) for z in (2.0, -1.2, -2.5)]; slab(f, -1.0, 1.0, 0.6, 0.95, -3.4, 3.2, "26292e"); slab(f, -1.2, 1.2, 0.95, 2.0, 1.2, 3.2, "e88a1c"); slab(f, -1.15, 1.15, 2.0, 2.9, 1.25, 3.0, "16202a"); slab(f, -1.2, 1.2, 2.85, 3.05, 1.2, 3.05, "e88a1c"); f.solid([[[x, 0.95, -3.4], [x, 2.35, -3.6], [x, 2.35, 1.0], [x, 0.95, 0.9]] for x in (-1.2, 1.2)], "d97f18"); f.box((0, 2.42, -1.3), (2.1, 0.3, 4.1), "b9b3a6"); f.solid([[[x, 0.15, 3.9 + 0.35 * x], [x, 0.75, 3.55 + 0.35 * x], [x, 1.35, 3.95 + 0.35 * x], [x, 1.30, 4.02 + 0.35 * x], [x, 0.75, 3.68 + 0.35 * x], [x, 0.15, 4.0 + 0.35 * x]] for x in (-1.75, 1.75)], "e8b21c"); f.box((0, 3.18, 2.1), (0.5, 0.22, 0.3), "ff9a20", 1.0); [f.box((x, 1.35, 3.22), (0.34, 0.22, 0.06), "fff2d0", 0.7) for x in (-0.85, 0.85)]; return f
def all_parts(): return [(n.rstrip("_"), g().get()) for n, g in P.items()]
if __name__ == "__main__":
    out = {}
    for n, g in all_parts(): V, N, C, F = S.dress(*g, 60.0 if n in ("drift", "drift2", "slide") else 25.0, True, 4.0, 16); out[n] = (V, N, C, F); print(n, len(F), end="  ")
    S.save(sys.argv[1].rstrip("/") + "/winter.txt", out); print()
