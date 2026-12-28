# Ground pictures, made from noise that wraps round. textures.py OUT/ FONT_DIR/
import sys, math, numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter
from scipy.ndimage import gaussian_filter
O, FN = sys.argv[1].rstrip("/") + "/", sys.argv[2].rstrip("/") + "/"; N = 512; r = np.random.default_rng(6)
def ns(p, seed, lo=0, hi=1e9, sx=1.0, sy=1.0): q = np.random.default_rng(seed); fx = np.fft.fftfreq(N)[None] * N * sx; fy = np.fft.fftfreq(N)[:, None] * N * sy; f = np.hypot(fx, fy); f[0, 0] = 1; a = np.where((f >= lo) & (f <= hi), f ** -p, 0); a[0, 0] = 0; g = np.fft.ifft2(np.fft.fft2(q.normal(size=(N, N))) * a).real; return g / g.std()
def put(n, a, q=88): Image.fromarray((np.clip(a, 0, 1) * 255).astype(np.uint8)).save(O + n + ".jpg", quality=q)
def relief(h, k): gx, gy = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * k, (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * k; l = np.sqrt(gx ** 2 + gy ** 2 + 1); return np.stack([-gx / l, -gy / l, 1 / l], 2) * 0.5 + 0.5
# asphalt: R grain, G large patches and wear, B puddles
grain = gaussian_filter(r.random((N, N)), 0.7, mode="wrap"); grain = (grain - 0.5) / grain.std() * 0.16 + 0.5; put("asphalt", np.stack([grain, 0.5 + 0.16 * ns(1.4, 2, 1, 60) + 0.05 * ns(0.6, 3, 40), 0.5 + 0.2 * ns(1.9, 4, 1, 24)], 2), 90); put("asphalt_n", relief(gaussian_filter(r.random((N, N)), 1.1, mode="wrap") + 0.15 * ns(1.2, 9, 8, 90), 1.6), 86)
# rock: R shape (cracks), G fine, B sideways layers
c = 1 - np.minimum(1, np.abs(ns(1.5, 11, 2, 80)) * 1.6); c2 = 1 - np.minimum(1, np.abs(ns(1.3, 12, 5, 120)) * 1.8); put("rock", np.stack([0.62 + 0.13 * ns(1.4, 13, 2) - 0.32 * c ** 3 - 0.16 * c2 ** 3, 0.5 + 0.17 * ns(0.8, 14, 12), 0.5 + 0.17 * ns(1.3, 15, 1, 200, 5.0, 0.7)], 2), 88)
# ground: R earth, G tufts, B pebbles
t = gaussian_filter(r.random((N, N)), (2.2, 0.8), mode="wrap"); t = (t - t.mean()) / t.std(); put("ground", np.stack([0.5 + 0.15 * ns(1.0, 21, 3), 0.5 + 0.17 * t + 0.08 * ns(1.2, 22, 2, 60), 0.5 + 0.18 * ns(0.5, 23, 30, 130)], 2), 86)
# water: two small wave reliefs in RG and BA-like B foam
put("water", np.concatenate([relief(ns(1.6, 31, 3, 90), 0.9)[:, :, :2], (0.5 + 0.22 * ns(1.2, 33, 3, 100))[:, :, None]], 2), 88)
# smoke puffs, 2 x 2
P = np.zeros((512, 512)); yy, xx = np.mgrid[0:256, 0:256] / 127.5 - 1
for k in range(4): d = np.hypot(xx, yy); a = np.clip(1.05 - d * 1.15 + 0.22 * ns(1.6, 41 + k, 2, 60)[:256, :256] * (1 - d * 0.6), 0, 1) ** 1.4; a *= np.clip((1 - d) * 6, 0, 1); P[(k // 2) * 256:(k // 2 + 1) * 256, (k % 2) * 256:(k % 2 + 1) * 256] = a
put("smoke", np.repeat(P[:, :, None], 3, 2), 85)
# neon signs and boards: words of our own
def words(n, cells, cols, size, fonts, neon):
    w, h = size; im = Image.new("RGB", (w * cols, h * math.ceil(len(cells) / cols)))
    for i, (a, b, style) in enumerate(cells):
        t = Image.new("L", size); d = ImageDraw.Draw(t); f = ImageFont.truetype(FN + fonts[style % len(fonts)], 10); k = 10
        while True:
            f2 = ImageFont.truetype(FN + fonts[style % len(fonts)], k + 2); x = d.textbbox((0, 0), a, font=f2)
            if x[2] - x[0] > w * 0.82 or x[3] - x[1] > h * (0.62 if b else 0.74): break
            f, k = f2, k + 2
        x = d.textbbox((0, 0), a, font=f); y = (h - (x[3] - x[1])) / 2 - x[1] - (h * 0.11 if b else 0); d.text(((w - x[2] + x[0]) / 2 - x[0], y), a, font=f, fill=255)
        if b: g = ImageFont.truetype(FN + fonts[0], int(h * 0.13)); x = d.textbbox((0, 0), b, font=g); d.text(((w - x[2]) / 2, h * 0.76), b, font=g, fill=200)
        A = np.asarray(t) / 255.0
        if neon: e = np.clip(A - gaussian_filter(A, 2.2) * 0.8, 0, 1) * 1.7; fr = np.zeros_like(A); m = 10; fr[m:-m, m:m + 4] = fr[m:-m, -m - 4:-m] = 1; fr[m:m + 4, m:-m] = fr[-m - 4:-m, m:-m] = 1; A = np.clip(np.maximum(A * 0.75, e) + fr * (style % 2) * 0.9, 0, 1); g = gaussian_filter(A, 9) * 1.5; A = np.stack([A, np.clip(g, 0, 1), A * 0], 2)
        else: bg = np.array(PAL[i % len(PAL)][0]) / 255; fg = np.array(PAL[i % len(PAL)][1]) / 255; yy, xx = np.mgrid[0:h, 0:w]; s = ((xx + yy * 0.6) / w * 3 % 1 < 0.5) * 0.08; G = bg[None, None] * (0.85 + 0.3 * xx / w + s)[:, :, None]; A = G * (1 - A[:, :, None]) + fg[None, None] * A[:, :, None]
        im.paste(Image.fromarray((np.clip(A, 0, 1) * 255).astype(np.uint8)), ((i % cols) * w, (i // cols) * h))
    im.save(O + n + ".jpg", quality=90)
PAL = [((18, 20, 26), (255, 96, 24)), ((232, 62, 28), (255, 244, 230)), ((8, 74, 92), (170, 255, 246)), ((245, 192, 20), (24, 22, 20)), ((60, 18, 96), (255, 170, 240)), ((236, 238, 240), (200, 24, 30))]
F = sorted(__import__("os").listdir(FN)); F = [f for f in F if f.endswith((".ttf", ".otf"))]; print(F)
words("signs_wide", [(a, "", i) for i, a in enumerate(["NOODLES", "OPEN 24H", "KARAOKE", "MOTEL", "ARCADE", "RAMEN BAR", "CLUB 77", "TAXI", "SUSHI", "RADIO", "CINEMA", "GARAGE"])], 4, (256, 80), F, True)
words("boards", [("REDLINE", "FIND YOUR LIMIT", 0), ("VOLTA", "ENERGY WITH A PULSE", 1), ("OVERBURN", "HOLD ON TIGHT", 0), ("GRIPP", "TYRES THAT LET GO WHEN YOU SAY SO", 1), ("STATION", "PLAY SOMETHING NEW", 0), ("APEX FM", "ALL NIGHT DRIVING MUSIC", 1)], 2, (512, 216), F, False)
# tall signs: letters above each other
im = Image.new("RGB", (64 * 12, 256))
for i, a in enumerate(["HOTEL", "BAR", "PARK", "CLUB", "DINER", "NOVA", "GRILL", "TOKEN", "DISCO", "LOUNGE", "PIZZA", "TUNES"]):
    t = Image.new("L", (64, 256)); d = ImageDraw.Draw(t); n = len(a); H = 236 / n; f = ImageFont.truetype(FN + F[i % len(F)], int(min(H * 1.02, 56)))
    for k, ch in enumerate(a): x = d.textbbox((0, 0), ch, font=f); d.text((32 - (x[0] + x[2]) / 2, 10 + H * (k + 0.5) - (x[1] + x[3]) / 2), ch, font=f, fill=255)
    A = np.asarray(t) / 255.0; A[3:6, 3:-3] = A[-6:-3, 3:-3] = 1; A[3:-3, 3:6] = A[3:-3, -6:-3] = 1; im.paste(Image.fromarray((np.stack([A, np.clip(gaussian_filter(A, 6) * 1.4, 0, 1), A * 0], 2) * 255).astype(np.uint8)), (i * 64, 0))
im.save(O + "signs_tall.jpg", quality=90)
