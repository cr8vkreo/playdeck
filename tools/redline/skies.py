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
# dusk over the mountains: the last light low on one side, a big moon on the other, and mist between one ridge and the next
MOON = [-0.45, 0.30, 0.40]; g = sun(MOON); az = np.arctan2(D[:, :, 0], D[:, :, 2]); west = 0.5 + 0.5 * np.cos(az - 1.95); W2 = west[..., None] ** 1.5
c = ramp(y, [(-1, (.030, .024, .050)), (-.02, (.120, .085, .150)), (0, (.205, .145, .235)), (.07, (.150, .125, .245)), (.20, (.070, .075, .185)), (.45, (.026, .036, .108)), (1, (.010, .016, .055))])
c = c * (1 - W2 * 0.86) + W2 * 0.86 * ramp(y, [(-1, (.10, .05, .05)), (-.02, (.55, .22, .12)), (0, (1.0, .43, .16)), (.035, (.98, .36, .19)), (.10, (.66, .22, .25)), (.20, (.28, .13, .27)), (.42, (.055, .050, .140)), (1, (.012, .017, .058))])
c += np.array([.20, .22, .36]) * (np.exp((g - 1) * 9) * 0.50)[..., None]
r = np.random.default_rng(12); st = np.zeros((H, W)); n = 1500; st[(np.arccos(r.uniform(0.10, 1, n)) / math.pi * H).astype(int), r.integers(0, W, n)] = r.random(n) ** 6 * 1.7 + 0.07
q = plane(tile(31, 1.9), 1, 40, 0.42); q2 = plane(tile(33, 1.7), 1, 22, 2.6); cl = np.maximum(ss(-0.1, 1.5, q) * ss(0.02, 0.15, y) * 0.8, ss(0.2, 1.4, q2) * ss(0.01, 0.05, y) * ss(0.42, 0.16, y) * 0.75); c += (gaussian_filter(st, 0.42) * 1.7 * (1 - cl) * ss(0.10, 0.40, y) * (1 - 0.7 * west))[..., None] * np.array([.85, .92, 1.0])
under = mix((.150, .135, .240), (1.0, .36, .26), west ** 1.6 * np.exp(-np.maximum(y, 0) * 3.2)); c = c * (1 - cl[..., None] * 0.80) + under * (cl * 0.80)[..., None]; c += np.array([.30, .32, .46]) * (cl * np.exp((g - 1) * 12) * 0.7)[..., None]
c += np.array([1.0, .42, .32]) * (ss(0.5, 2.2, q2) * ss(0.02, 0.10, y) * np.exp(-np.maximum(y, 0) * 6) * west ** 2 * 0.40)[..., None]
R0 = math.cos(math.radians(3.7)); disc = ss(R0 - 0.00006, R0 + 0.00006, g); sea_ = ss(-0.2, 1.0, plane(tile(9, 2.1), 1, 520)); m_ = np.array(MOON) / np.linalg.norm(MOON); limb = np.clip((1 - g) / (1 - R0), 0, 1); moon_ = np.array([1.0, .93, .80]) * (1.0 - 0.10 * limb)[..., None] - np.array([.42, .40, .33]) * sea_[..., None]
hide = 1 - 0.55 * cl; c = c * (1 - (disc * hide)[..., None]) + moon_ * (disc * hide)[..., None]; c += np.array([.66, .66, .82]) * (np.exp((g - R0) * 260) * (g < R0) * 0.34 + np.exp((g - R0) * 38) * (g < R0) * 0.16)[..., None]
a = np.arange(W) / W * 2 * math.pi - math.pi; row = np.arange(H)[:, None]; r = np.random.default_rng(3); near = 0.5 + 0.5 * np.cos(a - 1.95)
def hill(line, dark, warm, foot, foot_):          # one ridge: its own colour, brighter towards its foot where the mist lies
    global c
    top = H / 2 - line; m = (row > top[None]) & (row < H / 2 + 60); body = np.array(dark) * (1 - near[:, None] ** 2) + np.array(warm) * near[:, None] ** 2; f = np.clip((row - (H / 2 - foot_)) / (foot_ + 6.0), 0, 1) ** 1.2; mist = np.array(foot) * (1 - near[:, None] ** 2) + np.array((.62, .27, .20)) * near[:, None] ** 2
    col = body[None] * (1 - f[..., None]) + mist[None] * f[..., None]; edge = np.clip(row - top[None], 0, 1.0)[..., None] * m[..., None]; c = c * (1 - edge) + col * edge
def crest(seed, p, k):          # a crest line: rough, joined up all the way round
    q = np.random.default_rng(seed); f = np.fft.rfftfreq(W) * W; z = (q.normal(size=f.size) + 1j * q.normal(size=f.size)) * np.where(f < 2, 0, np.maximum(f, 1) ** -p); l = np.fft.irfft(z, W); l = (l - l.min()) / (l.max() - l.min()); return l * k
d = np.abs(((a - 1.55 + math.pi) % (2 * math.pi)) - math.pi); cone_ = 150 * np.exp(-(d / 0.30) ** 0.86) * (d < 1.4); snow = cone_        # one mountain stands alone in front of the light
cone_ = 150 * (np.exp(-(np.maximum(d - 0.012, 0) / 0.27) ** 0.90)) * (d < 1.5); hill(cone_ + 4 + crest(4, 1.0, 4), (.115, .098, .190), (.30, .130, .200), (.17, .13, .22), 60); w_ = np.where((row > (H / 2 - cone_ - 4)[None]) & (row < (H / 2 - 122 + 15 * (crest(8, 0.7, 2.0) - 1) - 90 * d)[None]) & (d < 0.16)[None], 1.0, 0.0); c += np.array([.26, .17, .19]) * (gaussian_filter(w_, 0.8) * (0.55 + 0.45 * np.clip((a - 1.55) * 30, -1, 1))[None])[..., None]
low = 1 - 0.55 * near ** 3; hill((14 + crest(21, 1.35, 76)) * low, (.080, .072, .150), (.215, .098, .160), (.165, .125, .215), 34); hill((6 + crest(22, 1.3, 52)) * low, (.046, .044, .100), (.115, .058, .105), (.125, .098, .178), 18); hill(1 + crest(23, 1.2, 28) * low, (.022, .023, .056), (.050, .030, .060), (.085, .068, .128), 6)
out("pass", c)
# night over the city
c = ramp(y, [(-1, (.010, .010, .016)), (-.02, (.05, .035, .06)), (0, (.20, .10, .15)), (.10, (.115, .065, .125)), (.3, (.040, .032, .080)), (1, (.010, .013, .035))]); q = plane(tile(23, 1.8), 1, 55); cl = ss(-0.4, 1.8, q) * ss(0.0, 0.2, y); c = c * (1 + cl[..., None] * 1.1) + np.array([.10, .035, .085]) * (cl * np.exp(-np.maximum(y, 0) * 4))[..., None]
r = np.random.default_rng(2); st = np.zeros((H, W)); n = 700; st[(np.arccos(r.uniform(0.25, 1, n)) / math.pi * H).astype(int), r.integers(0, W, n)] = r.random(n) ** 3; c += (gaussian_filter(st, 0.6) * 2.4 * (1 - ss(-0.2, 0.7, q)))[..., None] * np.array([.8, .9, 1.0])
# far skyline all round
x = 0; r = np.random.default_rng(7); row = np.arange(H)[:, None]
while x < W: w_ = int(r.integers(10, 34)); top = int(H / 2 - r.gamma(2.2, 14) - 6); w_ = min(w_, W - x); b = np.zeros((H, w_, 3)) + [.018, .016, .030]; win = (r.random((H // 3 + 1, w_ // 3 + 1)) < 0.20).repeat(3, 0).repeat(3, 1)[:H, :w_] * (np.arange(H)[:, None] % 3 < 2) * (np.arange(w_)[None] % 3 < 2); b += win[..., None] * np.array([[1, .75, .45], [.6, .8, 1], [1, .5, .7]][r.integers(3)]) * 0.35; m = (row >= top) & (row < H // 2 + 12); c[:, x:x + w_] = np.where(m[..., None], b, c[:, x:x + w_]); x += w_
out("neon", c)
