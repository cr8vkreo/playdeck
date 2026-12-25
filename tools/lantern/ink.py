# Paper, brush strokes and the seal for the menus of Lantern Row. ink.py OUT
import sys, numpy as np
from scipy.ndimage import gaussian_filter as G, zoom
from PIL import Image, ImageDraw
O = sys.argv[1].rstrip("/") + "/"; r = np.random.default_rng(5)
def cloud(h, w, s): x = sum(G(r.normal(size=(h, w)), s / 2 ** k, mode="wrap") * (s / 2 ** k) * .6 ** k for k in range(4)); return (x - x.min()) / np.ptp(x)
def put(n, a, q=88): Image.fromarray((np.clip(a, 0, 1) * 255).astype(np.uint8)).save(O + n + ".jpg", quality=q)
# paper: rice paper with fibres, darker to the edges
H, W = 1024, 640; c = cloud(H, W, 60); f = np.zeros((H, W)); im = Image.new("L", (W * 2, H * 2)); d = ImageDraw.Draw(im)
for _ in range(420): x, y, a, l = r.uniform(0, W * 2), r.uniform(0, H * 2), r.uniform(0, 6.3), r.uniform(20, 110); p = [(x + np.cos(a + .5 * np.sin(t * 2)) * l * t, y + np.sin(a + .5 * np.sin(t * 2)) * l * t) for t in np.linspace(0, 1, 9)]; d.line(p, fill=int(r.uniform(40, 150)), width=1)
f = np.asarray(im.resize((W, H), Image.LANCZOS)) / 255.; yy, xx = np.mgrid[0:H, 0:W]; e = np.minimum.reduce([xx, W - 1 - xx, yy, H - 1 - yy]) / 90.; e = np.clip(e + (cloud(H, W, 24) - .5) * .8, 0, 1); v = .80 + .12 * c + .10 * f + .02 * r.normal(size=(H, W)); v = v * (.62 + .38 * e); put("paper", np.stack([v * .97, v * .89, v * .74], 2))
def stroke(n, w=768, h=128, dry=.55, seed=0):
    q = np.random.default_rng(seed); x = np.linspace(0, 1, w); y = np.linspace(-1, 1, h)[:, None]; hair = G(q.normal(size=(h, 1)), (1.2, 0)); hair = (hair - hair.min()) / np.ptp(hair); hair = np.repeat(hair, w, 1) + G(q.normal(size=(h, w)), (.8, 30)) * 2.2
    mid = .16 * np.sin(x * 2.6 + seed) + .05 * np.sin(x * 9 + seed); wide = (.66 + .10 * np.sin(x * 4 + seed)) * np.clip(x / .05, 0, 1) ** .5 * (1 - .35 * np.clip((x - .75) / .25, 0, 1)); edge = G(q.normal(size=(h, w)), (2, 5)) * 1.1
    a = np.clip((wide - np.abs(y - mid) + edge * .16) * 9, 0, 1); run = np.clip((x - (1 - dry)) / dry, 0, 1) ** 1.3; a *= np.clip((hair - run * 1.05 + .32) * 5, 0, 1); a *= np.clip((1 - x) / .03, 0, 1); put(n, G(a, .6), 90)
for i in range(3): stroke(f"stroke{i+1}", seed=i * 7 + 2, dry=[.55, .4, .7][i])
# seal: a lantern cut into a red stamp
s = 4; im = Image.new("L", (192 * s, 192 * s), 0); d = ImageDraw.Draw(im); R = lambda b, **k: d.rounded_rectangle([v * s for v in b], **k)
R((8, 8, 184, 184), radius=22 * s, fill=255); R((20, 20, 172, 172), radius=14 * s, outline=0, width=5 * s); d.ellipse([v * s for v in (46, 52, 146, 142)], fill=0)
for k in (-30, 0, 30): d.arc([v * s for v in (96 - abs(k) - 2 if k else 95, 54, 96 + abs(k) + 2 if k else 97, 140)], 0, 360, fill=255, width=4 * s)
R((74, 42, 118, 54), radius=3 * s, fill=0); R((74, 140, 118, 152), radius=3 * s, fill=0); d.line([(96 * s, 26 * s), (96 * s, 44 * s)], fill=0, width=5 * s)
for k in (82, 96, 110): d.line([(k * s, 150 * s), (k * s, 166 * s)], fill=0, width=4 * s)
a = np.asarray(im.resize((192, 192), Image.LANCZOS)) / 255.; a = a * np.clip(1.25 - 1.5 * np.clip(cloud(192, 192, 10) - .55, 0, 1) - .5 * (r.random((192, 192)) > .965), 0, 1); put("seal", G(a, .5), 90)
