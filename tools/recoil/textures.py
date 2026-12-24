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
