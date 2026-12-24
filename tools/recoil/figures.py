# The cut-out figures and the round paper. figures.py FONT OUT -> foe.jpg friend.jpg paper.jpg figures.json (outline in metres, origin at the foot)
import sys, json, numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter, ImageChops
F, O = sys.argv[1], sys.argv[2].rstrip("/") + "/"; W, H, K = 1.0, 2.0, 3; PX = 512 * K
def P(pts): return [((x + W / 2) * PX, (H - y) * PX) for x, y in pts]
def both(half): return half + [(-x, y) for x, y in half[::-1]]
def smooth(pts, n=2):
    for _ in range(n): pts = [q for a, b in zip(pts, pts[1:] + pts[:1]) for q in ((a[0] * .75 + b[0] * .25, a[1] * .75 + b[1] * .25), (a[0] * .25 + b[0] * .75, a[1] * .25 + b[1] * .75))]
    return pts
foe = smooth(both([(0.0, 1.84), (0.075, 1.83), (0.125, 1.77), (0.130, 1.66), (0.105, 1.56), (0.085, 1.515), (0.20, 1.475), (0.275, 1.42), (0.305, 1.28), (0.315, 1.05), (0.285, 0.93), (0.235, 0.92), (0.225, 0.78), (0.215, 0.45), (0.215, 0.0), (0.215, -0.3)]), 2)
friend = smooth(both([(0.0, 1.80), (0.070, 1.79), (0.112, 1.73), (0.112, 1.63), (0.092, 1.545), (0.080, 1.50), (0.190, 1.46), (0.255, 1.405), (0.330, 1.50), (0.335, 1.66), (0.325, 1.80), (0.375, 1.87), (0.430, 1.84), (0.440, 1.70), (0.435, 1.48), (0.405, 1.33), (0.320, 1.215), (0.245, 1.17), (0.235, 0.95), (0.225, 0.60), (0.215, 0.0), (0.215, -0.3)]), 2)
def flat(pts): # rounding must not lift the feet
    up = [(x, y) for x, y in pts if y > 0.0]; k = next(i for i in range(len(up)) if pts[pts.index(up[i]) + 1][1] <= 0.0); return [(round(x, 4), round(y, 4)) for x, y in up[:k + 1] + [(up[k][0], 0.0), (-up[k][0], 0.0)] + up[k + 1:]]
foe, friend = flat(foe), flat(friend)
rng = np.random.default_rng(2)
def layer(img, shape, col, blur=0.0, inside=None):
    m = Image.new("L", img.size, 0); d = ImageDraw.Draw(m); kind = shape[0]
    if kind == "poly": d.polygon(P(shape[1]), fill=255)
    elif kind == "oval": x, y, a, b = shape[1:]; q = P([(x - a, y + b), (x + a, y - b)]); d.ellipse([*q[0], *q[1]], fill=255)
    elif kind == "line": d.line(P(shape[1]), fill=255, width=int(shape[2] * PX), joint="curve")
    if blur: m = m.filter(ImageFilter.GaussianBlur(blur * PX))
    if inside is not None: m = ImageChops.multiply(m, inside)
    img.paste(Image.new("RGB", img.size, col), (0, 0), m)
def mask(pts): m = Image.new("L", (int(W * PX), int(H * PX)), 0); ImageDraw.Draw(m).polygon(P(pts), fill=255); return m
def finish(img, name):
    a = np.asarray(img.resize((512, 1024), Image.LANCZOS)).astype(float); g = rng.normal(size=a.shape[:2]); a *= (1 + 0.035 * g)[..., None]; y = np.arange(1024)[:, None]; a *= (0.94 + 0.06 * np.sin(y * 0.9))[..., None]; Image.fromarray(np.clip(a, 0, 255).astype(np.uint8)).save(O + name + ".jpg", quality=88)
def hostile():
    im = Image.new("RGB", (int(W * PX), int(H * PX)), (74, 77, 68)); I = mask(foe); L = lambda s, c, b=0.0: layer(im, s, c, b, I)
    L(("poly", [(-0.5, 0), (0.5, 0), (0.5, 0.95), (-0.5, 0.95)]), (62, 64, 57)); L(("line", [(0, 0), (0, 0.86)], 0.035), (22, 23, 21), 0.008); L(("line", [(-0.21, 0), (-0.25, 0.9)], 0.05), (30, 31, 29), 0.014); L(("line", [(0.21, 0), (0.25, 0.9)], 0.05), (30, 31, 29), 0.014)
    for s in (-1, 1): L(("poly", [(s * 0.055, 0.42), (s * 0.19, 0.42), (s * 0.18, 0.60), (s * 0.065, 0.60)]), (88, 90, 78), 0.003); L(("poly", [(s * 0.02, 0.0), (s * 0.25, 0.0), (s * 0.25, 0.13), (s * 0.03, 0.13)]), (24, 24, 23), 0.004); L(("line", [(s * 0.29, 1.42), (s * 0.33, 0.95)], 0.055), (30, 32, 29), 0.016)
    L(("poly", [(-0.19, 0.98), (0.19, 0.98), (0.205, 1.40), (0.10, 1.47), (-0.10, 1.47), (-0.205, 1.40)]), (94, 97, 82), 0.004); L(("poly", [(-0.17, 1.23), (0.17, 1.23), (0.165, 1.41), (-0.165, 1.41)]), (108, 111, 93), 0.004)
    for x in (-0.115, 0.0, 0.115): L(("poly", [(x - 0.045, 1.03), (x + 0.045, 1.03), (x + 0.045, 1.19), (x - 0.045, 1.19)]), (76, 78, 66), 0.003); L(("line", [(x - 0.045, 1.155), (x + 0.045, 1.155)], 0.008), (28, 29, 26), 0.002)
    L(("poly", [(-0.24, 0.90), (0.24, 0.90), (0.24, 0.955), (-0.24, 0.955)]), (26, 27, 25), 0.003)
    # helmet, mask, the one bright thing
    L(("oval", 0, 1.70, 0.115, 0.16), (38, 40, 37), 0.004); L(("poly", [(-0.135, 1.70), (0.135, 1.70), (0.135, 1.86), (-0.135, 1.86)]), (100, 103, 88), 0.004); L(("poly", [(-0.092, 1.645), (0.092, 1.645), (0.098, 1.705), (-0.098, 1.705)]), (232, 92, 26), 0.003); L(("line", [(-0.07, 1.692), (0.03, 1.692)], 0.007), (255, 196, 130), 0.002); L(("line", [(-0.06, 1.545), (0.06, 1.545)], 0.05), (24, 25, 24), 0.008)
    # a long gun held across
    for (a, b, w, c) in (((-0.20, 1.05), (0.24, 1.30), 0.042, (16, 16, 17)), ((-0.30, 0.995), (-0.14, 1.085), 0.062, (16, 16, 17)), ((0.02, 1.16), (0.055, 1.02), 0.04, (16, 16, 17)), ((0.20, 1.28), (0.31, 1.342), 0.018, (16, 16, 17)), ((-0.02, 1.185), (0.10, 1.253), 0.018, (90, 92, 92))): L(("line", [a, b], w), c, 0.0015)
    for x, y in ((-0.075, 1.065), (0.165, 1.235)): L(("oval", x, y, 0.042, 0.034), (96, 84, 66), 0.003)
    finish(im, "foe")
def civil():
    im = Image.new("RGB", (int(W * PX), int(H * PX)), (62, 126, 190)); I = mask(friend); L = lambda s, c, b=0.0: layer(im, s, c, b, I); skin = (196, 142, 104)
    L(("poly", [(-0.3, 0), (0.3, 0), (0.3, 0.86), (-0.3, 0.86)]), (46, 54, 74)); L(("line", [(0, 0), (0, 0.80)], 0.03), (26, 31, 44), 0.006)
    for s in (-1, 1): L(("poly", [(s * 0.02, 0.0), (s * 0.25, 0.0), (s * 0.25, 0.09), (s * 0.03, 0.09)]), (226, 226, 220), 0.004); L(("poly", [(s * 0.29, 1.64), (s * 0.46, 1.64), (s * 0.46, 1.90), (s * 0.29, 1.90)]), skin, 0.003); L(("line", [(s * 0.24, 1.38), (s * 0.31, 1.24)], 0.02), (44, 96, 150), 0.006); [L(("line", [(s * (0.352 + 0.022 * j), 1.80), (s * (0.348 + 0.024 * j), 1.89)], 0.005), (140, 92, 64), 0.001) for j in range(1, 4)]
    L(("poly", [(-0.07, 1.42), (0.07, 1.42), (0.09, 1.56), (-0.09, 1.56)]), (178, 124, 90), 0.003); L(("oval", 0, 1.655, 0.100, 0.135), skin, 0.003); L(("poly", [(-0.13, 1.70), (0.13, 1.70), (0.13, 1.83), (-0.13, 1.83)]), (56, 38, 28), 0.006)
    for s in (-1, 1): L(("oval", s * 0.038, 1.668, 0.016, 0.012), (246, 244, 238), 0.001); L(("oval", s * 0.038, 1.668, 0.008, 0.010), (34, 26, 22), 0.001)
    L(("oval", 0, 1.588, 0.022, 0.014), (96, 44, 40), 0.002); L(("poly", [(-0.25, 1.10), (0.25, 1.10), (0.25, 1.28), (-0.25, 1.28)]), (244, 244, 238), 0.001)
    d = ImageDraw.Draw(im); f = ImageFont.truetype(F, int(0.088 * PX)); s = "DON'T SHOOT"; q = P([(0, 1.19)])[0]; d.text(q, s, font=f, fill=(32, 96, 168), anchor="mm"); finish(im, "friend")
def paper():
    n = 1024 * 2; im = Image.new("RGB", (n, n), (236, 231, 216)); d = ImageDraw.Draw(im); c = n / 2; f = ImageFont.truetype(F, 40)
    for r in range(1, 11):        # ring 1 outside, ring 10 in the middle
        q = (11 - r) * n * 0.046; dark = r >= 7; d.ellipse([c - q, c - q, c + q, c + q], fill=(28, 28, 30) if dark else (236, 231, 216), outline=(236, 231, 216) if dark else (40, 40, 42), width=5)
    for r in range(1, 10):
        q = (10.5 - r) * n * 0.046; [d.text((c + a * q, c + b * q), str(r), font=f, fill=(236, 231, 216) if r >= 7 else (40, 40, 42), anchor="mm") for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1))]
    q = n * 0.021; d.ellipse([c - q, c - q, c + q, c + q], fill=(214, 56, 30)); im = im.resize((512, 512), Image.LANCZOS); a = np.asarray(im).astype(float) * (1 + 0.02 * rng.normal(size=(512, 512)))[..., None]; Image.fromarray(np.clip(a, 0, 255).astype(np.uint8)).save(O + "paper.jpg", quality=90)
hostile(); civil(); paper(); json.dump(dict(foe=foe, friend=friend), open(O + "figures.json", "w"), separators=(",", ":"))
