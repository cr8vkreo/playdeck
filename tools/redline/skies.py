# The three skies, all round (x = direction, y = from the top down). skies.py OUT/
import sys, math, numpy as np
from PIL import Image
from scipy.ndimage import map_coordinates, gaussian_filter
O = sys.argv[1].rstrip("/") + "/"; W, H = 2048, 1024; u = ((np.arange(W) + 0.5) / W - 0.5) * 2 * math.pi; v = (np.arange(H) + 0.5) / H * math.pi; U, V = np.meshgrid(u, v); D = np.stack([np.sin(U) * np.sin(V), np.cos(V), np.cos(U) * np.sin(V)], 2)
def tile(seed, p=1.7, n=1024): r = np.random.default_rng(seed); f = np.hypot(np.fft.fftfreq(n)[None] * n, np.fft.fftfreq(n)[:, None] * n); f[0, 0] = 1; a = f ** -p; a[0, 0] = 0; a[f < 3] *= 0.3; g = np.fft.ifft2(np.fft.fft2(r.normal(size=(n, n))) * a).real; return g / g.std()
def plane(T, h, k, sx=1.0): y = np.maximum(D[:, :, 1] + 0.045, 0.02); return map_coordinates(T, [(D[:, :, 2] / y * k * h) % 1024, (D[:, :, 0] / y * k * h * sx) % 1024], order=1, mode="grid-wrap")
def ss(a, b, x): t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)
def mix(a, b, t): return np.array(a) * (1 - t[..., None]) + np.array(b) * t[..., None]
def ramp(y, stops): return np.stack([np.interp(y, [s[0] for s in stops], [s[1][k] for s in stops]) for k in range(3)], -1)
def out(n, c): Image.fromarray((np.clip(c, 0, 1) ** (1 / 2.2) * 255 + np.random.default_rng(0).uniform(-0.6, 0.6, c.shape)).clip(0, 255).astype(np.uint8)).save(O + "sky_" + n + ".jpg", quality=90, subsampling=0)
def sun(d): d = np.array(d, float); return np.clip(D @ (d / np.linalg.norm(d)), -1, 1)
y = D[:, :, 1]
# evening at sea
g = sun([-0.62, 0.30, -0.45]); c = ramp(y, [(-1, (.10, .12, .16)), (-.02, (.42, .30, .27)), (0.0, (1.0, .56, .30)), (.08, (.93, .50, .33)), (.22, (.55, .42, .46)), (.5, (.17, .25, .42)), (1, (.06, .13, .30))]); w = ss(-0.2, 1.0, g); c = c * (0.62 + 0.5 * w[..., None]) + np.array([1.0, .50, .18]) * (np.exp((g - 1) * 14) * 0.55)[..., None]
q = plane(tile(3, 1.75), 1, 70, 0.55); cl = ss(0.15, 1.5, q) * ss(0.02, 0.16, y); lit = np.clip(0.35 + 0.65 * w, 0, 1); c = c * (1 - cl[..., None] * 0.75) + mix((.30, .22, .30), (1.1, .62, .38), lit) * (cl * 0.75)[..., None]; q2 = plane(tile(5, 1.5), 1, 30, 3.0); c += np.array([1, .6, .45]) * (ss(0.6, 2.2, q2) * ss(0.08, 0.3, y) * 0.16 * lit)[..., None]; c += np.array([1.0, .86, .62]) * (ss(0.99935, 0.9997, g) * 1.0 + np.exp((g - 1) * 130) * 0.7)[..., None]; out("coast", c)
# day over the red land
g = sun([0.55, 0.42, -0.45]); c = ramp(y, [(-1, (.36, .22, .15)), (-.02, (.60, .42, .32)), (0, (.78, .66, .56)), (.06, (.62, .66, .70)), (.25, (.26, .44, .68)), (.6, (.09, .24, .52)), (1, (.05, .16, .42))]); w = ss(0.2, 1.0, g); c += np.array([1, .85, .62]) * (np.exp((g - 1) * 8) * 0.28)[..., None]
q = plane(tile(13, 1.85), 1, 62); q3 = plane(tile(13, 1.85), 1.05, 62); cl = ss(0.55, 1.7, q) * ss(0.015, 0.12, y); sh = ss(0.4, 2.6, q3); c = c * (1 - cl[..., None]) + mix((1.0, .97, .92), (.60, .60, .66), sh) * cl[..., None]; c += np.array([1, .95, .82]) * (ss(0.9994, 0.9997, g) + np.exp((g - 1) * 160) * 0.7)[..., None]; out("canyon", c)
# a clear night over the mountains, with a moon and a town far below
g = sun([-0.45, 0.42, 0.40]); c = ramp(y, [(-1, (.004, .006, .010)), (-.02, (.020, .026, .042)), (0, (.062, .074, .112)), (.10, (.036, .050, .092)), (.35, (.014, .024, .058)), (1, (.004, .009, .028))]); c += np.array([.10, .14, .22]) * (np.exp((g - 1) * 9) * 0.40)[..., None]
r = np.random.default_rng(12); st = np.zeros((H, W)); n = 1700; st[(np.arccos(r.uniform(0.04, 1, n)) / math.pi * H).astype(int), r.integers(0, W, n)] = r.random(n) ** 5 * 1.6 + 0.10; q = plane(tile(31, 1.9), 1, 48, 0.6); cl = ss(0.3, 1.9, q) * ss(0.02, 0.2, y); c += (gaussian_filter(st, 0.42) * 1.9 * (1 - cl) * ss(0.02, 0.14, y))[..., None] * np.array([.85, .92, 1.0]); lit = 0.22 + np.exp((g - 1) * 5) * 0.9; c = c * (1 - cl[..., None] * 0.7) + np.array([.115, .140, .200]) * (cl * lit * 0.8)[..., None]
disc = ss(0.99972, 0.99980, g); sea_ = gaussian_filter(np.random.default_rng(5).normal(size=(H, W)), 2.2) * 9; c = c * (1 - disc[..., None]) + (np.array([1.0, .97, .88]) * (0.92 + 0.10 * np.clip(sea_, -1.5, 1))[..., None]) * disc[..., None]; c += np.array([.62, .72, .95]) * (np.exp((g - 1) * 420) * 0.30)[..., None]
glow_ = np.exp(-((((U - 1.35) + math.pi) % (2 * math.pi) - math.pi) / 0.9) ** 2) * np.exp(-np.maximum(y, 0) / 0.07); c += np.array([.20, .115, .055]) * (glow_ * 0.8)[..., None]
r = np.random.default_rng(3)
for k, (hi, shade_) in enumerate(((74, (.026, .034, .058)), (50, (.014, .019, .033)), (28, (.007, .010, .017)))): a = np.arange(W) / W * 2 * math.pi; ridge = sum(np.abs(np.sin(a * f + r.uniform(0, 6.28))) ** 1.4 * hi / (1 + j * 0.8) for j, f in enumerate((1.5, 3.5, 8, 17, 41))) / 2.6 + 4; m = (np.arange(H)[:, None] > H / 2 - ridge[None]) & (np.arange(H)[:, None] < H / 2 + 30); c = np.where(m[..., None], np.array(shade_), c)
out("pass", c)
# night over the city
c = ramp(y, [(-1, (.010, .010, .016)), (-.02, (.05, .035, .06)), (0, (.20, .10, .15)), (.10, (.115, .065, .125)), (.3, (.040, .032, .080)), (1, (.010, .013, .035))]); q = plane(tile(23, 1.8), 1, 55); cl = ss(-0.4, 1.8, q) * ss(0.0, 0.2, y); c = c * (1 + cl[..., None] * 1.1) + np.array([.10, .035, .085]) * (cl * np.exp(-np.maximum(y, 0) * 4))[..., None]
r = np.random.default_rng(2); st = np.zeros((H, W)); n = 700; st[(np.arccos(r.uniform(0.25, 1, n)) / math.pi * H).astype(int), r.integers(0, W, n)] = r.random(n) ** 3; c += (gaussian_filter(st, 0.6) * 2.4 * (1 - ss(-0.2, 0.7, q)))[..., None] * np.array([.8, .9, 1.0])
# far skyline all round
x = 0; r = np.random.default_rng(7); row = np.arange(H)[:, None]
while x < W: w_ = int(r.integers(10, 34)); top = int(H / 2 - r.gamma(2.2, 14) - 6); w_ = min(w_, W - x); b = np.zeros((H, w_, 3)) + [.018, .016, .030]; win = (r.random((H // 3 + 1, w_ // 3 + 1)) < 0.20).repeat(3, 0).repeat(3, 1)[:H, :w_] * (np.arange(H)[:, None] % 3 < 2) * (np.arange(w_)[None] % 3 < 2); b += win[..., None] * np.array([[1, .75, .45], [.6, .8, 1], [1, .5, .7]][r.integers(3)]) * 0.35; m = (row >= top) & (row < H // 2 + 12); c[:, x:x + w_] = np.where(m[..., None], b, c[:, x:x + w_]); x += w_
out("neon", c)
