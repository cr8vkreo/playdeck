# Materials of our own, grown from noise. Nothing here is a photograph or comes from anybody's pack.
# Every picture repeats without a seam. For each one: NAME.jpg colour, NAME_n.jpg relief, NAME_m.jpg (r shade in the corners, g rough, b metal).
#   python materials.py OUT_DIR [name ...]
import sys, numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter
from scipy.spatial import cKDTree
OUT = sys.argv[1]; only = sys.argv[2:]; N = 512; SIZE = N; Y, X = np.meshgrid(np.arange(N) / N, np.arange(N) / N, indexing='ij'); soft = lambda a, s: gaussian_filter(a, s, mode='wrap')
def ss(a, b, x): t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)
def norm(a): a = a - a.min(); return a / a.max()
def even(a): r = a.ravel().argsort().argsort().reshape(a.shape); return r / a.size          # every shade equally often: thresholds mean areas
def noise(seed, lo=1, hi=200, p=1.0, along=(1, 1)):          # rolling noise that repeats: a spectrum with a slope
    g = np.random.default_rng(seed); f = np.fft.fftfreq(N) * N; fy, fx = np.meshgrid(f, f, indexing='ij'); r = np.hypot(fy * along[0], fx * along[1]); amp = np.where((r >= lo) & (r <= hi), 1 / np.maximum(r, 1) ** p, 0); a = np.fft.ifft2(np.fft.fft2(g.normal(size=(N, N))) * amp).real; return a / a.std()
def cells(seed, n, warp=0.0, stretch=(1, 1), j=1.0):          # distance to the nearest and second nearest of n points, and which one
    g = np.random.default_rng(seed); k = max(1, round(np.sqrt(n * stretch[0] / stretch[1]))); m = max(1, round(n / k)); a, b = np.meshgrid(np.arange(k), np.arange(m), indexing='ij'); p = np.stack([(a.ravel() + .5 + j * g.uniform(-.5, .5, k * m)) / k, (b.ravel() + .5 * (a.ravel() % 2) + .5 + j * g.uniform(-.5, .5, k * m)) / m], 1) % 1
    P = np.concatenate([p + [i, q] for i in (-1, 0, 1) for q in (-1, 0, 1)]); s = np.array(stretch, float); y, x = Y + warp * noise(seed + 1, 1, 24, 1.9), X + warp * noise(seed + 2, 1, 24, 1.9)
    d, i = cKDTree(P * s).query(np.stack([y, x], -1) * s, 2); return d[..., 0], d[..., 1], i[..., 0] % len(p)
def lines(seed, n, long, wide, deep, slope=.06):          # scratches, thin and nearly the same way
    g = np.random.default_rng(seed); a = np.zeros((N, N))
    for _ in range(n):
        L = int(g.uniform(.3, 1) * long * N); t = np.arange(L); y0, x0 = g.uniform(0, N, 2); k = g.normal(0, slope); bend = g.normal(0, .0004); y = (y0 + t).astype(int) % N; x = (x0 + k * t + bend * t * t) % N; f = np.minimum(1, np.minimum(t, L - t) / 14) * g.uniform(.3, 1); i = x.astype(int); q = x - i
        np.add.at(a, (y, i), f * (1 - q)); np.add.at(a, (y, (i + 1) % N), f * q)
    return np.clip(soft(a, wide), 0, None) * deep
def save(name, col, h, rough, metal, deep=1.0, ao=None):
    if only and name not in only: return
    p = lambda a: Image.fromarray((np.clip(a, 0, 1) * 255).astype('uint8')); gx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * N / 2 * deep; gy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * N / 2 * deep; n = np.stack([-gx, gy, np.ones_like(h)], -1); n /= np.linalg.norm(n, axis=-1, keepdims=True)
    ao = np.clip(1 + (h - soft(h, 7)) * 14 * deep, .35, 1) if ao is None else ao; one = np.ones((N, N)); p(col).save(f'{OUT}/{name}.jpg', quality=88); p(n * .5 + .5).save(f'{OUT}/{name}_n.jpg', quality=90, subsampling=0); p(np.stack([ao, one * rough, one * metal], -1)).save(f'{OUT}/{name}_m.jpg', quality=88, subsampling=0); print(name, 'colour', col.mean((0, 1)).round(2), 'rough %.2f' % np.mean(rough), 'relief %.2f' % np.degrees(np.arccos(n[..., 2])).mean())
def mix(a, b, t): return np.asarray(a, float) * (1 - t[..., None]) + np.asarray(b, float) * t[..., None]
def rgb(h): return np.array([int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)])
def steel():          # ground and polished along one way, a few marks of use, faint blooms where it was handled
    grain = noise(1, 6, 256, .35, (6, 1)); bloom = noise(3, 1, 10, 1.6); marks = lines(4, 60, .5, .55, 1, .10); deepm = lines(5, 3, .22, .8, 1, .35)
    c = mix(rgb('a9adb2'), rgb('c4c8cc'), ss(-1.6, 1.6, grain * .28 + bloom * .5)); c = mix(c, rgb('8d8a86'), ss(.9, 2.2, bloom) * .4) + marks[..., None] * .05
    save('steel', c, soft(grain, 1.2) * .000012 - marks * .00016 - deepm * .00045, .27 + .02 * grain + .07 * ss(.2, 2, bloom) + marks * .10, 1.0, 1.0)
def iron():          # forged by hand, hit often, rust sitting in the pits
    d, e, _ = cells(10, 120, .012); dents = np.exp(-(d / .046) ** 2); big = noise(13, 1, 14, 1.5); fine = noise(14, 8, 256, .9); pits = ss(.80, .93, even(noise(15, 10, 90, .8) + .5 * big)); rust = np.clip(ss(.56, .80, even(big + .55 * fine)) + pits * .8, 0, 1); chips = lines(16, 16, .16, 1.0, 1, .9)
    h = -dents * .0045 + fine * .00040 - pits * .0065 + rust * .0016 * (1 + .6 * fine) - chips * .006; c = mix(rgb('4a4b4f'), rgb('6c6e73'), ss(-1.5, 1.5, fine + big * .5 - dents)); r = mix(rgb('5b2f18'), rgb('8f4f25'), ss(-1.3, 1.5, noise(17, 6, 200, .8))); c = c * (1 - rust[..., None] * .88) + r * rust[..., None] * .88 + chips[..., None] * .20; c *= (1 - .45 * pits)[..., None]
    save('iron', c, h, .46 + .05 * fine + .38 * rust - chips * .15, np.clip(.95 - rust * .85, 0, 1), 1.0)
def marble():          # four slabs by four, each cut from another place of the block, thin joints
    K = 4; gy, gx = Y * K, X * K; iy, ix = gy.astype(int), gx.astype(int); g = np.random.default_rng(20); shift = g.integers(0, N, (K, K, 2)); turn = g.integers(0, 2, (K, K)); tone = g.uniform(-.035, .035, (K, K))
    w = noise(21, 1, 40, 1.7); wave = lambda a, b, seed, k: np.abs(np.sin(np.pi * (a * Y + b * X) + k * noise(seed, 1, 22, 2.1)))
    vein = 1 - np.minimum(wave(3, 2, 22, 1.5), 1); v2 = 1 - np.minimum(wave(-4, 7, 24, 1.1), 1); cloud = noise(25, 1, 60, 1.9); thick = ss(-1.2, 1.6, noise(28, 2, 12, 1.4))
    vein = np.clip(vein ** 9 * .55 + ss(.955, 1, vein) * (.25 + .75 * thick), 0, 1); v2 = ss(.965, 1, v2) * thick; yy, xx = np.indices((N, N)); a = (yy + shift[iy, ix, 0]) % N; b = (xx + shift[iy, ix, 1]) % N; t = turn[iy, ix]; a, b = np.where(t, b, a), np.where(t, a, b); S = lambda m: m[a, b]
    e = np.minimum(np.minimum(gy % 1, 1 - gy % 1), np.minimum(gx % 1, 1 - gx % 1)) / K; joint = ss(.0036, .0016, e); edge = ss(.0036, .0075, e); V = S(vein); W = S(v2); C = ss(-1.8, 1.8, S(cloud))
    c = mix(rgb('b9b4ae'), rgb('d9d5ce'), C) + tone[iy, ix][..., None]; c = mix(c, rgb('6f6a66'), V * .85); c = mix(c, rgb('a8957a'), W * .45); c = mix(c, rgb('57524c'), joint); save('marble', c, edge * .0045 + S(cloud) * .00003, .16 + .05 * V + .02 * S(w) + joint * .6, 0.0, 1.0)
def obsidian():          # volcanic glass: shells broken out of it, sharp ridges between, a shine of its own
    h = np.zeros((N, N)); ridge = np.zeros((N, N))
    for s, n, k in ((30, 9, 1.0), (33, 34, .42), (36, 130, .13)):
        d, e, i = cells(s, n, .02); r = 1 / np.sqrt(n); bowl = (np.minimum(d, r) / r) ** 2; h += k * .085 * r / .33 * bowl; h += k * .0007 * np.sin(d / r * 34 + noise(s + 2, 1, 8, 1.5)) * ss(1.0, .3, d / r) * ss(.06, .25, d / r); ridge = np.maximum(ridge, k * ss(.10, .0, (e - d) / r))
    band = noise(40, 1, 30, 1.7, (3, 1)); c = mix(rgb('0b0b0e'), rgb('1c1a20'), ss(-1.4, 1.6, band)); c = mix(c, rgb('3a2418'), ss(1.2, 2.3, band) * .6) + ridge[..., None] * np.array([.10, .11, .13]); save('obsidian', c, soft(h, 1.6), .15 + .12 * ridge + .03 * ss(0, 2, noise(41, 20, 200, .6)), 0.0, 1.0)
def bark():          # an old pine: thick plates of thin scales, deep dark cracks that run up the trunk
    d, e, i = cells(50, 26, .030, (1, 2.4), .9); w = e - d; crack = ss(.0, .055, w); g = np.random.default_rng(51); lift = g.uniform(.55, 1, 400)[i]; h = crack * lift * .055
    for q in range(5):
        lay = noise(52 + q, 2, 40, 1.35, (1, 1.8)); edge = ss(-.02, .10, lay - (-1.0 + q * .52)); h += edge * crack * .0075
    fibre = noise(60, 10, 256, .75, (1, 3.2)); h += fibre * .0011; tone = noise(61, 1, 30, 1.5); c = mix(rgb('6b4430'), rgb('a8714c'), ss(-1.6, 1.6, tone + fibre * .55)); c = mix(c, rgb('b9a08a'), ss(.6, 2.0, noise(62, 3, 60, 1.2)) * .5 * crack); c = mix(rgb('1f1612'), c, ss(.05, .85, norm(h))); save('bark', c, h, np.clip(.86 + .04 * fibre, 0, 1), 0.0, .9)
def wood():          # planed hardwood, grain running up; pale, so that it takes any colour
    warp = noise(70, 1, 40, 1.8, (7, 1)); u = X * 11 + warp * .60 + .10 * noise(71, 1, 60, 1.5, (12, 1)); ring = u % 1; ring = ss(0, .75, ring) * ss(1.0, .92, ring); pore = ss(1.0, 2.4, noise(72, 12, 256, .2, (14, 1))); fine = noise(73, 8, 256, .5, (9, 1)); c = mix(rgb('d9c4a4'), rgb('b08d62'), np.clip(ring * .75 + .08 * fine, 0, 1)); c = c * (1 - .30 * pore)[..., None] * (1 + .05 * noise(74, 1, 6, 1.5))[..., None]; save('wood', c, -pore * .0011 - ring * .0004 + fine * .00012, .52 + .10 * ring + .12 * pore, 0.0)
def leather():          # small pebbled cells with creases between, rubbed smooth here and there
    d, e, i = cells(80, 5200, .004); w = ss(-.001, .0060, e - d); worn = ss(-.6, 1.6, noise(83, 1, 14, 1.6)); big = noise(84, 2, 40, 1.6); h = w * .0022 * (1 - .45 * worn) + big * .0006; c = mix(rgb('a9a39e'), rgb('d3cdc7'), w) * (1 + .06 * big)[..., None] * (1 + .10 * worn)[..., None]; save('leather', c, h, .62 - .18 * worn + .10 * (1 - w), 0.0)
def cloth():          # a plain weave, thread over thread
    k = 64; a, b = X * k, Y * k; over = ((a.astype(int) + b.astype(int)) % 2) == 0; t = lambda q: np.sin((q % 1) * np.pi); along = lambda q: .55 + .45 * np.sin((q % 1) * np.pi); h = np.where(over, t(a) * along(b), t(b) * along(a)); g = np.random.default_rng(90); tone = np.where(over, g.uniform(-1, 1, k)[a.astype(int)], g.uniform(-1, 1, k)[b.astype(int)]); fuzz = noise(91, 40, 256, .2); c = (np.array([.86, .86, .86]) * (.62 + .38 * np.clip(h, 0, 1))[..., None]) * (1 + .045 * tone + .03 * fuzz)[..., None]; save('cloth', c, h * .0030 + fuzz * .00010, .94, 0.0)
def concrete():          # poured against boards long ago: bubbles, hairline cracks, water stains running down
    big = noise(100, 1, 12, 1.7); fine = noise(101, 20, 256, .5); d, e, i = cells(102, 700, 0); r = np.random.default_rng(103).uniform(-.004, .0065, 1200)[i]; hole = ss(.0, .0022, r - d); a, b, _ = cells(104, 7, .055); crack = ss(.0030, .0, b - a) * ss(-.3, .8, noise(107, 1, 10, 1.6)); stain = ss(.3, 2.0, noise(108, 1, 40, 1.2, (4, 1))); c = mix(rgb('8f8c86'), rgb('b3afa8'), ss(-1.6, 1.6, big + .35 * fine)); c = c * (1 - .20 * stain)[..., None] * (1 - .45 * hole)[..., None] * (1 - .55 * crack)[..., None]; save('concrete', c, big * .0006 + fine * .00022 - hole * .0045 - crack * .0050, .84 - .10 * stain, 0.0)
def brick():          # running bond, every brick its own colour, mortar set back and crumbling
    R, C_ = 12, 4; row = (Y * R).astype(int); x = X * C_ + .5 * (row % 2); col = x.astype(int) % C_; jit = noise(110, 4, 60, 1.2) * .0009; ex = np.minimum(x % 1, 1 - x % 1) / C_; ey = np.minimum((Y * R) % 1, 1 - (Y * R) % 1) / R; q = np.minimum(ex, ey) + jit * 1.5; body = ss(.0042, .0085, q); g = np.random.default_rng(111); tone = g.uniform(0, 1, (R, C_))[row, col]; tilt = g.normal(0, .0012, (R, C_))[row, col]; fine = noise(112, 10, 256, .75); chip = ss(1.5, 2.3, noise(113, 6, 70, 1.1)) * ss(.022, .006, q); c = mix(rgb('7c3f2e'), rgb('a7604a'), tone); c = mix(c, rgb('5a3530'), (tone > .86) * .7); c = c * (1 + .10 * fine)[..., None]; c = mix(rgb('a39a8d') * 1.0, c, np.clip(body - chip * .7, 0, 1)); c *= (1 - .18 * ss(.2, 2, noise(114, 1, 14, 1.6)))[..., None]; save('brick', c, body * (.0085 + tilt) - chip * .006 + fine * .0005, .88, 0.0)
def tile():          # glazed wall tiles as in an old underground station: bevelled, one or two chipped, dirt in the joints
    R, C_ = 8, 4; row = (Y * R).astype(int); x = X * C_ + .5 * (row % 2); col = x.astype(int) % C_; ex = np.minimum(x % 1, 1 - x % 1) / C_; ey = np.minimum((Y * R) % 1, 1 - (Y * R) % 1) / R; q = np.minimum(ex, ey); up = ss(.0026, .0034, q); bev = ss(.0030, .0190, q); g = np.random.default_rng(120); tone = g.uniform(-1, 1, (R, C_))[row, col]; chip = ss(2.0, 2.3, noise(121, 8, 60, 1.0)) * up * ss(.030, .008, q); craze = ss(.0018, .0, np.subtract(*cells(122, 260, .01)[1::-1])) * up * (g.uniform(0, 1, (R, C_))[row, col] > .62); dirt = ss(.2, 1.9, noise(125, 1, 40, 1.3, (3, 1))); c = mix(rgb('5d574e'), rgb('dcd8cc') * (1 + .035 * tone)[..., None], up); c = mix(c, rgb('9a6c50'), chip); c = c * (1 - .22 * craze)[..., None] * (1 - .20 * dirt)[..., None]; save('tile', c, up * .003 + bev * .0050 - chip * .004, .14 + .22 * dirt + .5 * (1 - up) + .5 * chip, 0.0)
def asphalt():          # rolled stone in tar, worn pale where wheels go, a sealed crack
    d, e, i = cells(130, 5200, 0); g = np.random.default_rng(131); v = g.uniform(0, 1, 9000)[i]; st = ss(.0090, .0030, d / (.45 + .75 * v)) * (v > .12); big = noise(132, 1, 10, 1.7); a, b, _ = cells(133, 4, .05); seal = ss(.0062, .0040, b - a); c = mix(rgb('2c2c2e'), rgb('6f6d6a'), st * (.25 + .75 * np.roll(v, 7))); c = c * (1 + .10 * big)[..., None]; c = mix(c, rgb('18181a'), seal * .9); save('asphalt', c, st * (.0030 + .0022 * v) * (1 - seal) + big * .0004, .86 - .34 * seal, 0.0)
for f in (steel, iron, marble, obsidian, bark, wood, leather, cloth, concrete, brick, tile, asphalt):
    if not only or f.__name__ in only: f()
