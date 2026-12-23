# The game's pictures, made from CC0 MakeHuman ones: textures.py ASSETS OUT
import sys, numpy as np
from PIL import Image, ImageFilter, ImageDraw
from scipy import ndimage as nd
A = sys.argv[1].rstrip("/") + "/textures/"; O = sys.argv[2].rstrip("/") + "/"
rgb = lambda n: Image.open(A + n).convert("RGBA")
def skin(src, out, bald=None):
    im = np.asarray(rgb(src).convert("RGB").resize((1024, 1024), Image.LANCZOS)).astype(float)
    # under the clothes there is only plain skin
    k = 1024 / 400; box = (int(95 * k), int(100 * k), int(210 * k), int(250 * k)); part = im[box[1]:box[3], box[0]:box[2]]
    m = np.zeros(im.shape[:2]); m[box[1] + 25:box[3] - 25, box[0] + 25:box[2] - 25] = 1; m = nd.gaussian_filter(m, 10)[..., None]
    plain = np.median(part.reshape(-1, 3), 0); low = nd.gaussian_filter(im, (60, 60, 0)); im = im * (1 - m) + plain * m
    Image.fromarray(im.clip(0, 255).astype(np.uint8)).save(O + out, quality=88)
skin("skin_young_african_male.jpg", "skin_african.jpg"); skin("skin_middleage_african_male_bare.jpg", "skin_african2.jpg")
skin("skin_young_caucasian_male.jpg", "skin_caucasian.jpg"); skin("skin_young_asian_male.jpg", "skin_asian.jpg"); skin("skin_young_african_female.jpg", "skin_woman.jpg")
for n, f in (("short02", "hair_short02"), ("short03", "hair_short03"), ("short04", "hair_short04"), ("afro", "hair_afro01"), ("pony", "hair_ponytail01")):
    im = rgb(f + ".png").resize((512, 512), Image.LANCZOS); a = np.asarray(im).astype(float); v = a[..., :3].mean(-1); al = a[..., 3]
    on = al > 100; v = (v - v[on].mean()) / (v[on].std() + 1e-6) * 0.17 + 0.5
    # one picture: strand light in red, opacity in green
    fill = np.where(on, v, 0.5); Image.fromarray((np.stack([fill, al / 255, fill * 0], -1).clip(0, 1) * 255).astype(np.uint8)).save(O + f"hair_{n}.jpg", quality=90, subsampling=0)
e = [rgb(f"eyes_{c}.png").convert("RGB").resize((256, 256), Image.LANCZOS) for c in ("darkbrown", "blue")]; s = Image.new("RGB", (512, 256)); s.paste(e[0], (0, 0)); s.paste(e[1], (256, 0)); s.save(O + "eyes.jpg", quality=92)
b = np.asarray(rgb("eyebrows_eyebrow001.png").resize((256, 256), Image.LANCZOS)); Image.fromarray(b[..., 3]).save(O + "brows.jpg", quality=92)
# sneakers, painted here: shade in red, accent colour in green, sole in blue
Z = 2; W = 1024 * Z
def poly(d, pts, v): d.polygon([(x * Z, y * Z) for x, y in pts], fill=v)
def curve(*p, n=24):       # smooth line through points
    p = np.array(p, float); t = np.linspace(0, len(p) - 1, n * (len(p) - 1)); from_ = __import__("scipy.interpolate", fromlist=["x"]).CubicSpline(range(len(p)), p); return [tuple(q) for q in from_(t)]
mk = lambda v=0: Image.new("L", (W, W), v)
shade, acc, sole = mk(214), mk(), mk()
rim = curve((36, 340), (145, 636), (280, 875), (400, 975), (530, 1017), (660, 975), (775, 850), (890, 610), (990, 312))
hull = rim + curve((990, 312), (820, 258), (640, 250), (500, 372), (380, 282), (200, 292), (36, 340))
c = np.array([520, 560.0]); inner = [tuple(c + (np.array(q) - c) * f) for q, f in zip(rim, np.interp(np.linspace(0, 1, len(rim)), [0, .5, 1], [0.865, 0.90, 0.865]))]
s = ImageDraw.Draw(sole); poly(s, hull, 255); poly(s, inner + [(990 - 65, 200), (100, 200)], 0)
d = ImageDraw.Draw(shade); a = ImageDraw.Draw(acc)
line = lambda im, pts, v, w: im.line([(x * Z, y * Z) for x, y in pts], fill=v, width=int(w * Z), joint="curve")
for f, v in ((0.955, 176), (0.93, 235)): line(d, [tuple(c + (np.array(q) - c) * f) for q in rim], v, 5)
# heel counter and a rising wave on both flanks
for m in (lambda q: q, lambda q: (1034 - q[0], q[1] - 14)):
    poly(a, [m(q) for q in curve((60, 330), (120, 470), (178, 610), (250, 700)) + curve((250, 700), (262, 610), (240, 480), (232, 300))], 255)
    w = curve((205, 700), (330, 640), (372, 560), (352, 470)) + curve((352, 470), (400, 590), (372, 720), (270, 812)); poly(a, [m(q) for q in w], 255)
    for off, v in ((0, 150), (7, 238)): line(d, [m((x + off, y + off)) for x, y in w[:72]], v, 3); line(d, [m((x + off, y)) for x, y in curve((250, 700), (262, 610), (240, 480), (232, 300))], v, 3)
    line(d, [m(q) for q in curve((388, 505), (396, 640), (412, 790), (450, 850))], 150, 5); line(d, [m(q) for q in curve((398, 505), (406, 640), (422, 786), (456, 842))], 240, 2.5)
# collar, tongue, toe
poly(a, curve((200, 292), (330, 440), (510, 505), (700, 430), (820, 258)) + [(640, 200), (380, 200)], 255)
line(d, curve((205, 300), (330, 446), (510, 511), (700, 436), (815, 268)), 140, 6)
poly(d, [(412, 512), (622, 512), (604, 800), (430, 800)], 196)
line(d, curve((330, 900), (420, 868), (520, 858), (620, 868), (710, 890)), 150, 5); line(d, curve((334, 908), (420, 876), (520, 866), (620, 876), (706, 898)), 244, 2.5)
for r in range(5):
    for k in range(-4 - r // 2, 5 + r // 2): x, y = 520 + k * 24 + (r % 2) * 12, 885 + r * 17 - abs(k) * 2.2; d.ellipse([(x - 3.6) * Z, (y - 3.6) * Z, (x + 3.6) * Z, (y + 3.6) * Z], fill=120)
for k in range(7):
    y = 535 + k * 40; w = 96 - k * 3
    line(d, [(517 - w, y + 9), (517 + w, y + 9)], 120, 9); line(d, [(517 - w, y), (517 + w, y)], 252, 14); line(d, [(517 - w, y - 5), (517 + w, y - 5)], 225, 2)
    for x in (517 - w, 517 + w): d.ellipse([(x - 6) * Z, (y - 6) * Z, (x + 6) * Z, (y + 6) * Z], fill=90)
# outsole: herringbone
poly(s, [(250, 10), (1010, 10), (1010, 292), (250, 292)] if False else [(255, 5), (1012, 5), (1012, 245), (640, 246), (430, 292), (255, 292)], 255)
for k in range(34):
    x = 230 + k * 25; line(d, [(x, 10), (x + 26, 60), (x, 110), (x + 26, 160), (x, 210), (x + 26, 260), (x, 300)], 120, 7)
# sock
poly(a, [(780, 868), (1024, 868), (1024, 1024), (780, 1024)], 0); poly(s, [(780, 868), (1024, 868), (1024, 1024), (780, 1024)], 0); poly(d, [(780, 868), (1024, 868), (1024, 1024), (780, 1024)], 236)
for x in range(784, 1024, 9): line(d, [(x, 868), (x, 1024)], 212, 3)
g = np.random.default_rng(1).normal(0, 2.4, (512, 512)); v = np.asarray(shade.resize((512, 512), Image.LANCZOS)).astype(float) + g
soft = np.asarray(shade.resize((512, 512), Image.LANCZOS).filter(ImageFilter.GaussianBlur(5))).astype(float); v = v * 0.7 + soft * 0.3
Image.fromarray(np.stack([v.clip(0, 255), np.asarray(acc.resize((512, 512), Image.LANCZOS)), np.asarray(sole.resize((512, 512), Image.LANCZOS))], -1).astype(np.uint8)).save(O + "shoes.jpg", quality=92, subsampling=0)
