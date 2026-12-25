# Surfaces of the range, painted from noise: colour and relief, 512 pixels, tiling. textures.py OUT
import sys, numpy as np
from PIL import Image
from scipy import ndimage as nd
O = sys.argv[1].rstrip("/") + "/"; N = 512; rng = np.random.default_rng(7)
def blur(a, s): return nd.gaussian_filter(a, s, mode="wrap")
def n01(a): return (a - a.min()) / (a.max() - a.min())
def noise(s, seed=0): 
    r = np.random.default_rng(seed + 100); s = (s, s) if np.isscalar(s) else s; return n01(blur(r.normal(size=(N, N)), s))
def fbm(seed, base=48, n=6): return n01(sum(((noise(base / 2 ** i, seed + i) - 0.5) * 0.6 ** i for i in range(n)), np.zeros((N, N))))
def save(name, rgb, h, k, q=86):
    Image.fromarray((np.clip(rgb, 0, 1) * 255).astype(np.uint8)).save(O + name + ".jpg", quality=q)
    gx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * k; gy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * k; n = np.stack([-gx, gy, np.ones_like(h)], -1); n /= np.linalg.norm(n, axis=-1, keepdims=True); Image.fromarray(((n * 0.5 + 0.5) * 255).astype(np.uint8)).save(O + name + "_n.jpg", quality=q, subsampling=0)
def tone(a, lo, hi): return np.array(lo) + (np.array(hi) - np.array(lo)) * a[..., None]
y, x = np.mgrid[0:N, 0:N] / N
# concrete: form boards, holes, stains
f = fbm(1); g = noise(0.8, 9); pits = np.clip((noise(1.6, 21) - 0.80) * 9, 0, 1); stain = n01(blur(np.random.default_rng(4).normal(size=(N, N)), (60, 7))); seam = np.minimum(np.abs((x * 2) % 1 - 0.0), 1 - (x * 2) % 1) < 0.004; seam |= np.abs(y - 0.5) < 0.0025
h = f * 0.5 + g * 0.18 - pits * 0.8 - blur(seam.astype(float), 1) * 1.5; c = tone(f * 0.6 + g * 0.2 + stain * 0.2, (0.40, 0.385, 0.36), (0.64, 0.615, 0.575)); c *= (1 - 0.45 * pits - 0.45 * blur(seam.astype(float), 0.8))[..., None]; save("concrete", c, h, 2.2)
# dirt with stones and tracks of tyres
f = fbm(31, 40); g = noise(0.9, 40); st = np.zeros((N, N)); r = np.random.default_rng(5)
for _ in range(1500):
    s = r.uniform(0.8, 3.4) * r.uniform(0.5, 1); cy, cx = r.integers(0, N, 2); a = r.uniform(0.6, 1.4); R = int(s * 2) + 2; yy, xx = np.mgrid[-R:R + 1, -R:R + 1]; d = np.clip(1 - (xx / s) ** 2 - (yy * a / s) ** 2, 0, 1) ** 0.5 * min(1, s / 4); iy, ix = (cy + yy) % N, (cx + xx) % N; st[iy, ix] = np.maximum(st[iy, ix], d)
h = f * 1.0 + g * 0.25 + st * 1.0; c = tone(f * 0.7 + g * 0.3, (0.375, 0.315, 0.245), (0.61, 0.525, 0.42)); c = c * (1 - (st > 0.02) * 0.35)[..., None] + (st > 0.02)[..., None] * tone(st * 0.7 + g * 0.3, (0.12, 0.11, 0.10), (0.32, 0.295, 0.26)); save("dirt", c, h, 1.8)
# plywood: four sheets side by side, long grain, knots, nails
M = 1024; yy, xx = np.mgrid[0:N, 0:M]; X = xx / 256.0; Y = yy / N; u = X % 1.0; sheet = X.astype(int); col = np.zeros((N, M, 3)); hh = np.zeros((N, M))
for q in range(4):
    r = np.random.default_rng(70 + q); g = np.random.default_rng(8 + q); w0 = n01(blur(g.normal(size=(N, 256)), (90, 14))) - 0.5; line = n01(blur(g.normal(size=(N, 256)), (44, 0.8))); uu, vv = np.meshgrid(np.arange(256) / 256, np.arange(N) / N); c0 = r.uniform(0.2, 0.8); arch = (uu - c0) * 9 + 2.2 * w0 + 1.2 * np.exp(-((uu - c0) / 0.18) ** 2) * np.sin(vv * np.pi * r.uniform(1.0, 2.2) + r.uniform(0, 3)); grain = 0.5 + 0.5 * np.sin(arch * 2 * np.pi * 1.1); grain = 0.42 * grain + 0.58 * line; k = np.zeros((N, 256))
    for _ in range(r.integers(0, 3)): cy, cx = r.uniform(0.1, 0.9, 2); d = np.hypot(uu - cx, (vv - cy) * 1.7); k = np.maximum(k, np.clip(1 - d / 0.035, 0, 1)); grain += 0.16 * np.sin(d * 150) * np.exp(-d / 0.05)
    c = tone(n01(grain), (0.50, 0.385, 0.25), (0.74, 0.605, 0.43)) * r.uniform(0.90, 1.05); c *= (1 - 0.55 * k)[..., None]; e = np.minimum(np.minimum(uu, 1 - uu) * 0.5, np.minimum(vv, 1 - vv)) < 0.0035; c *= (1 - 0.65 * e)[..., None]; h = grain * 0.35 - e * 1.6 - k * 0.3
    for cy in np.arange(0.06, 1, 0.146):
        for cx in (0.04, 0.96): d = np.hypot((uu - cx) * 0.5, vv - cy); c *= (1 - 0.6 * (d < 0.004))[..., None]; h -= (d < 0.004) * 0.8
    col[:, q * 256:(q + 1) * 256] = c; hh[:, q * 256:(q + 1) * 256] = h
save("ply", col, hh, 1.4)
# corrugated steel: ribs, dents, rust from the edges
p = (x * 8) % 1; rib = np.clip(np.minimum(p, 1 - p) * 6 - 0.8, 0, 1); f = fbm(70, 50); run = n01(blur(np.random.default_rng(12).normal(size=(N, N)), (46, 1.6))); rust = np.clip((run * 0.6 + f * 0.65 - 0.74) * 6, 0, 1); g = noise(0.8, 75)
c = np.ones((N, N, 3)) * (0.74 + 0.12 * f + 0.05 * g)[..., None]; c = c * (1 - 0.8 * rust)[..., None] + 0.8 * rust[..., None] * tone(g, (0.24, 0.115, 0.055), (0.46, 0.235, 0.115)); c *= (0.84 + 0.16 * rib)[..., None]; save("ribs", c, rib * 5 + g * 0.1 + f * 1.0, 1.1)
# painted flat steel, for posts, barrels, plates
f = fbm(80, 40); g = noise(0.7, 86); chip = np.clip((noise(3.2, 88) * 0.6 + f * 0.5 - 0.72) * 14, 0, 1); c = np.ones((N, N, 3)) * (0.80 + 0.12 * f + 0.06 * g)[..., None]; c = c * (1 - chip)[..., None] + chip[..., None] * tone(g, (0.20, 0.13, 0.09), (0.42, 0.36, 0.32)); save("paint", c, -chip * 1.0 + g * 0.12, 1.0)
# woven bag
u, v = (x * 64) % 1, (y * 64) % 1; w = np.where(((x * 64).astype(int) + (y * 64).astype(int)) % 2, np.sin(u * np.pi), np.sin(v * np.pi)); f = fbm(90, 30); c = tone(w * 0.6 + f * 0.4, (0.42, 0.35, 0.24), (0.74, 0.655, 0.48)); save("bag", c, w * 0.8 + f, 0.9)
# the noise the shaders read
r = np.random.default_rng(3).random((64, 64)); i = np.arange(256) / 4; a = nd.map_coordinates(r, np.meshgrid(i, i, indexing="ij"), order=1, mode="grid-wrap"); f = i % 1; f = f * f * (3 - 2 * f); j = i.astype(int) + f; a = nd.map_coordinates(r, np.meshgrid(j, j, indexing="ij"), order=1, mode="grid-wrap"); Image.fromarray((a * 255).astype(np.uint8)).save(O + "grain.jpg", quality=97)
# ---- the town
def cells(rows, cols, shift, gap, seed):     # brickwork, shingles, boards: which one, and how near its edge
    r = np.random.default_rng(seed); j = np.floor(y * rows).astype(int); xs = (x * cols + shift * (j % 2)) % cols; i = np.floor(xs).astype(int); tint = r.random((rows, cols))[j % rows, i % cols]; u = xs % 1; v = (y * rows) % 1; d = np.minimum(np.minimum(u, 1 - u) / cols, np.minimum(v, 1 - v) / rows); return tint, u, v, np.clip(d / gap, 0, 1)
# lap siding: twelve boards, paint worn off along the lower edge
v = (y * 12) % 1; j = np.floor(y * 12).astype(int); t = np.random.default_rng(41).random(12)[j]; f = fbm(141, 40); g = nd.gaussian_filter(np.random.default_rng(42).normal(size=(N, N)), (0.8, 14), mode="wrap"); g = n01(g); peel = np.clip((noise((2.2, 7), 143) * 0.55 + f * 0.35 + 0.22 * (v > 0.80) - 0.80) * 16, 0, 1); joint = np.zeros((N, N))
for k in range(12): cx = np.random.default_rng(k + 60).random(); joint = np.maximum(joint, (j == k) * (np.minimum(np.abs(x - cx), 1 - np.abs(x - cx)) < 0.0022))
under = np.clip((v - 0.93) / 0.05, 0, 1); c = np.ones((N, N, 3)) * (0.80 + 0.06 * t + 0.08 * f + 0.05 * g)[..., None]; c = c * (1 - peel)[..., None] + peel[..., None] * tone(g, (0.34, 0.29, 0.23), (0.56, 0.49, 0.40)); c *= (1 - 0.62 * under - 0.5 * joint)[..., None]; save("siding", c, v * 3.2 - under * 7 - peel * 0.8 - joint * 2 + g * 0.3, 1.2)
# asphalt with patches and cracks
f = fbm(151, 60); g = noise(0.75, 152); st = np.clip((noise(1.1, 153) - 0.62) * 5, 0, 1); a = fbm(154, 70); cr = np.clip(1 - np.abs(a - 0.5) * 130, 0, 1) * np.clip((fbm(155, 40) - 0.45) * 6, 0, 1); c = tone(f * 0.55 + g * 0.35, (0.175, 0.175, 0.18), (0.32, 0.315, 0.305)); c += st[..., None] * 0.13; c *= (1 - 0.65 * cr)[..., None]; save("asphalt", c, g * 0.7 + st * 0.6 - cr * 2.4 + f, 1.1)
# shingles
t, u, v, e = cells(8, 8, 0.5, 0.0035, 161); g = noise(0.8, 162); f = fbm(163, 40); c = tone(t * 0.6 + g * 0.35, (0.20, 0.20, 0.21), (0.43, 0.42, 0.41)); c *= (0.70 + 0.30 * e)[..., None] * (0.72 + 0.28 * np.clip((v) * 5, 0, 1))[..., None] * (0.85 + 0.3 * f)[..., None]; save("shingle", c, v * 3.0 + e * 1.4 + g * 0.6, 1.2)
# a lawn nobody waters
g = n01(sum(nd.gaussian_filter(np.random.default_rng(170 + k).normal(size=(N, N)), s, mode="wrap") * w for k, (s, w) in enumerate((((3.4, 0.7), 1.0), ((0.7, 3.4), 1.0), ((1.6, 1.6), 1.2), ((0.7, 0.7), 0.35))))); f = fbm(175, 60); dry = np.clip((f - 0.46) * 3.2, 0, 1); c = tone(g, (0.13, 0.17, 0.065), (0.40, 0.46, 0.19)) * (1 - dry)[..., None] + tone(g, (0.29, 0.245, 0.13), (0.62, 0.54, 0.32)) * dry[..., None]; save("lawn", c, g * 5.0, 1.1)
# deck planks out in the salt air: grey, split, nailed twice at every beam, the dark of the water between them
t, u, v, e = cells(12, 2, 0.5, 0.0030, 221); g = n01(nd.gaussian_filter(np.random.default_rng(222).normal(size=(N, N)), (0.8, 30), mode="wrap")); f = fbm(223, 50); w = np.clip(1 - np.abs(((x * 4) % 1) - 0.5) * 2 * 1.0 / 0.06, 0, 1); nail = np.zeros((N, N))
for r in range(12):
    for k in range(4):
        for s in (0.27, 0.73): cy = (r + s) / 12; cx = (k + 0.5) / 4; nail = np.maximum(nail, np.clip(1.6 - np.hypot(((x - cx + 0.5) % 1 - 0.5), ((y - cy + 0.5) % 1 - 0.5)) * N / 2.0, 0, 1))
rot = np.clip((fbm(225, 34) - 0.58) * 6, 0, 1); split = np.clip((g - 0.72) * 9, 0, 1); c = tone(t * 0.45 + g * 0.55, (0.245, 0.215, 0.18), (0.50, 0.46, 0.405)); c = c * (1 - 0.35 * rot)[..., None] * np.array([1.0, 0.99, 0.95]); c *= (1 - 0.5 * split)[..., None]; c = c * (1 - 0.75 * nail)[..., None] + (0.75 * nail)[..., None] * np.array([0.20, 0.12, 0.08]); e2 = np.clip(e, 0, 1); c *= (0.06 + 0.94 * e2)[..., None]
save("deck", c, e2 * 5.0 + g * 1.1 + t * 0.8 - split * 0.8 + nail * 0.6, 1.5)
# floor boards
t, u, v, e = cells(10, 2, 0.5, 0.0022, 181); g = n01(nd.gaussian_filter(np.random.default_rng(182).normal(size=(N, N)), (0.9, 26), mode="wrap")); f = fbm(183, 50); c = tone(t * 0.5 + g * 0.4, (0.235, 0.135, 0.075), (0.50, 0.32, 0.185)); c *= (0.35 + 0.65 * e)[..., None] * (0.86 + 0.24 * f)[..., None]; save("boards", c, e * 1.6 + g * 0.5, 1.0)
# plaster, with the damp in it
f = fbm(191, 70); g = noise(1.0, 192); cr = np.clip(1 - np.abs(fbm(193, 90) - 0.5) * 210, 0, 1) * np.clip((f - 0.55) * 5, 0, 1); c = np.ones((N, N, 3)) * (0.78 + 0.14 * f + 0.03 * g)[..., None]; c *= (1 - 0.4 * cr)[..., None]; save("plaster", c, g * 0.5 + f * 0.8 - cr * 1.8, 0.8)
# bricks
t, u, v, e = cells(16, 8, 0.5, 0.0055, 201); e = np.clip(blur(e, 0.8) * 1.5 - 0.25, 0, 1); g = noise(0.9, 202); f = fbm(203, 50); c = tone(t * 0.65 + g * 0.3, (0.31, 0.135, 0.095), (0.56, 0.285, 0.205)); m = tone(g, (0.42, 0.40, 0.37), (0.60, 0.575, 0.54)); c = c * e[..., None] + m * (1 - e)[..., None]; c *= (0.80 + 0.32 * f)[..., None]; save("brick", c, e * 3.0 + g * 0.6 + t * 0.4, 1.2)
# checkered tiles
j = (np.floor(y * 6) + np.floor(x * 6)).astype(int) % 2; u, v = (x * 6) % 1, (y * 6) % 1; e = np.clip(np.minimum(np.minimum(u, 1 - u), np.minimum(v, 1 - v)) / 0.025, 0, 1); f = fbm(211, 40); g = noise(1.2, 212); c = np.where(j[..., None] == 1, np.array((0.80, 0.78, 0.72)), np.array((0.16, 0.20, 0.21))) * (0.86 + 0.18 * f + 0.05 * g)[..., None]; c *= (0.45 + 0.55 * e)[..., None]; save("tiles", c, e * 1.0 + g * 0.1, 0.8)
