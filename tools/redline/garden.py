# The plants of the mountain pass: their own picture (colour, and beside it where there is something at all), drawn here. garden.py OUT/
import sys, math, numpy as np
from PIL import Image, ImageDraw
from scipy.ndimage import distance_transform_edt, gaussian_filter
PX = 1024; AT = dict(fir1=(0, 0, 256, 512), fir2=(256, 0, 256, 512), weep=(512, 0, 256, 512), bamboo=(768, 0, 256, 512), spray1=(0, 512, 256, 256), spray2=(256, 512, 256, 256), spray3=(512, 512, 256, 256), spray4=(768, 512, 256, 256), plume=(0, 768, 256, 256), fern=(256, 768, 256, 256), maple=(512, 768, 256, 256), shrub=(768, 768, 256, 256))
def picture(folder):
    r = np.random.default_rng(17); k = 2; im = Image.new("RGB", (PX * k, PX * k)); al = Image.new("L", im.size); full = im.copy(); fa = al.copy(); d = ImageDraw.Draw(im); m = ImageDraw.Draw(al)
    def poly(p, c): p = [tuple(q) for q in p]; d.polygon(p, fill=tuple(int(np.clip(v, 0, 255)) for v in c)); m.polygon(p, fill=255)
    def line(p, c, w): p = [tuple(q) for q in p]; d.line(p, fill=tuple(int(np.clip(v, 0, 255)) for v in c), width=w, joint="curve"); m.line(p, fill=255, width=w, joint="curve")
    def box(n): return [v * k for v in AT[n]]
    def cut(n): x, y, w, h = box(n); q = (x + 3, y + 3, x + w - 3, y + h - 3); full.paste(im.crop(q), q[:2]); fa.paste(al.crop(q), q[:2]); im.paste((0, 0, 0), (0, 0, *im.size)); al.paste(0, (0, 0, *al.size))
    def blade(p, a, L, w, c): q = np.array([math.cos(a), math.sin(a)]); n = np.array([-q[1], q[0]]); p = np.array(p, float); poly([p - n * w * 0.4, p + q * L * 0.45 - n * w, p + q * L, p + q * L * 0.45 + n * w, p + n * w * 0.4], c)
    # a conifer from the side: tier over tier of boughs that hang a little and turn up at the tip
    for n, slim, tiers in (("fir1", 0.38, 25), ("fir2", 0.44, 21)):
        x, y, w, h = box(n); cx = x + w / 2; line([(cx, y + 30), (cx, y + h)], (64, 50, 42), 12)
        for t in range(tiers, -1, -1):
            u = t / tiers; ty = y + 26 + (h - 90) * u ** 0.92; half = w * slim * (0.07 + 0.93 * u ** 0.80) * r.uniform(0.84, 1.08)
            for s in (-1, 1):
                hw = half * r.uniform(0.80, 1.10); sag = h * (0.045 + 0.02 * u)
                for q in np.linspace(0.02, 1, int(16 + 74 * u)):
                    px = cx + s * hw * q; py = ty + sag * (q ** 0.8) - 14 * max(q - 0.7, 0) + r.normal(0, 3)
                    for _ in range(3): b = (0.58 + 0.55 * q) * r.uniform(0.75, 1.15); a = math.pi / 2 - s * (0.55 + 0.6 * q) + r.uniform(-0.55, 0.55); blade((px, py - 4), a, r.uniform(26, 54) * (0.6 + 0.5 * u), 4.6, np.array((74, 104, 72)) * b)
        for i in range(26): blade((cx + r.normal(0, 2), y + 52 + r.uniform(-6, 14)), -math.pi / 2 + r.uniform(-0.5, 0.5), r.uniform(22, 44), 3, np.array((84, 116, 78)))
        cut(n)
    # cherry: sprays of blossom on dark twigs, every flower five petals
    def flower(p, R, c, a=None):
        a = r.uniform(0, 6.28) if a is None else a
        for i in range(5): b = a + i * 1.2566; q = (p[0] + math.cos(b) * R * 0.56, p[1] + math.sin(b) * R * 0.56); e = R * 0.52; col = tuple(int(np.clip(v * r.uniform(0.95, 1.05), 0, 255)) for v in c); bb = [q[0] - e, q[1] - e, q[0] + e, q[1] + e]; d.ellipse(bb, fill=col); m.ellipse(bb, fill=255)
        e = R * 0.20; d.ellipse([p[0] - e, p[1] - e, p[0] + e, p[1] + e], fill=(214, 96, 120))
    for n in ("spray1", "spray2", "spray3", "spray4"):
        x, y, w, h = box(n); c0 = np.array((x + w / 2, y + h * 0.54)); tips = []
        for i in range(8): a = r.uniform(0, 6.28); L = w * r.uniform(0.26, 0.38); p = [c0 + (0, 10), c0 + np.array([math.cos(a), math.sin(a)]) * L * 0.5 + r.normal(0, 14, 2), c0 + np.array([math.cos(a), math.sin(a)]) * L]; line(p, (70, 48, 50), 7); tips += [p[1], p[2], (p[1] + p[2]) / 2]
        lumps = [(np.array(t) + r.normal(0, 16, 2), r.uniform(48, 82)) for t in tips] + [(c0 + r.normal(0, 24, 2), 90)]
        fl = [];
        for c, R in lumps:
            for _ in range(int(R * R / 95)): a = r.uniform(0, 6.28); q = math.sqrt(r.random()); fl.append((c[0] + math.cos(a) * q * R, c[1] + math.sin(a) * q * R * 0.86, (math.sin(a) * q) * -1))
        r.shuffle(fl)
        for px, py, up in sorted(fl, key=lambda v: v[2] + r.normal(0, 0.6)):
            if x + 16 < px < x + w - 16 and y + 16 < py < y + h - 16: t = np.clip(0.5 + 0.5 * up + r.normal(0, 0.14), 0, 1); flower((px, py), r.uniform(9, 13), np.array((206, 122, 150)) * (1 - t) + np.array((255, 214, 226)) * t)
        cut(n)
    x, y, w, h = box("weep")          # long hanging strands of blossom
    for i in range(19):
        px = x + 34 + (w - 68) * i / 18 + r.normal(0, 5); L = h * r.uniform(0.62, 0.97); pts = [(px + 9 * math.sin(v * 5 + i), y + 8 + L * v) for v in np.linspace(0, 1, 12)]; line(pts, (78, 54, 54), 4)
        for v in np.linspace(0.02, 1, int(L / 11)): j = v * 11; a_, b_ = pts[int(min(j, 10))], pts[int(min(j, 10)) + 1]; f = j - int(min(j, 10)); q = (a_[0] * (1 - f) + b_[0] * f + r.normal(0, 7 * (1 - v * 0.6)), a_[1] * (1 - f) + b_[1] * f); flower(q, r.uniform(8, 12.5), np.array((226, 146, 172)) * (1 - 0.6 * r.random()) + np.array((255, 214, 226)) * 0.3)
    cut("weep"); x, y, w, h = box("bamboo")
    for i in range(7):
        px = x + 50 + (w - 100) * i / 6 + r.normal(0, 8); lean = r.uniform(-34, 34); top = y + r.uniform(8, 70); line([(px, y + h), (px + lean * 0.35, y + h * 0.5), (px + lean, top)], np.array((96, 120, 62)) * r.uniform(0.75, 1.1), 9)
        for v in np.arange(0.08, 0.95, 0.085): d.line([(px - 7 + lean * v * v, y + h * (1 - v)), (px + 7 + lean * v * v, y + h * (1 - v))], fill=(60, 74, 44), width=3)
        for _ in range(95): v = r.uniform(0.30, 1.0); s = r.choice([-1, 1]); q = (px + lean * v * v + s * r.uniform(0, 40), y + h - (h - (top - y)) * v + r.uniform(-8, 26)); blade(q, math.pi / 2 - s * r.uniform(0.4, 1.3), r.uniform(28, 48), 4.4, np.array((104, 138, 66)) * r.uniform(0.6, 1.15))
    cut("bamboo"); x, y, w, h = box("plume")          # silver grass
    for i in range(80): px = x + w / 2 + r.normal(0, w * 0.10); blade((px, y + h - 4), -math.pi / 2 + (px - x - w / 2) / w * 2.4 + r.uniform(-0.25, 0.25), h * r.uniform(0.35, 0.70), 3.6, np.array((128, 122, 74)) * r.uniform(0.6, 1.1))
    for i in range(15):
        px = x + w / 2 + r.normal(0, w * 0.09); a = -math.pi / 2 + (px - x - w / 2) / w * 2.2 + r.uniform(-0.18, 0.18); L = h * r.uniform(0.60, 0.90); tip = np.array((px + math.cos(a) * L, y + h - 4 + math.sin(a) * L)); line([(px, y + h - 4), tuple(tip)], (150, 136, 98), 4)
        for j in range(46): q = tip - np.array((math.cos(a), math.sin(a))) * j * 2.7; blade(q, a + r.choice([-1, 1]) * r.uniform(0.15, 0.55), 26 * (0.4 + math.sin(min(j / 46 + 0.12, 1) * 3.0)), 2.3, np.array((222, 206, 188)) * r.uniform(0.80, 1.08))
    cut("plume"); x, y, w, h = box("fern")
    for i in range(11):
        a = -math.pi / 2 + (i / 10 - 0.5) * 2.7; L = h * r.uniform(0.62, 0.86); p0 = np.array((x + w / 2, y + h - 8.0)); pts = [p0 + np.array((math.cos(a) * L * v, math.sin(a) * L * v + 70 * v * v)) for v in np.linspace(0, 1, 26)]; line(pts, (92, 110, 60), 4)
        for j, q in enumerate(pts[2:]): [blade(q, a + s * 1.15 + 0.5 * j / 26, 44 * math.sin(min(1, (j + 5) / 26) * 2.9) + 8, 4.6, np.array((86, 118, 60)) * r.uniform(0.7, 1.15)) for s in (-1, 1)]
    cut("fern")
    for n, col, cnt in (("maple", (206, 74, 44), 620), ("shrub", (84, 108, 62), 900)):
        x, y, w, h = box(n); [line([(x + w / 2, y + h - 6), (x + w / 2 + math.cos(a) * w * 0.30, y + h - 6 + math.sin(a) * h * 0.55)], (78, 58, 48), 6) for a in r.uniform(3.7, 5.7, 9)]
        for i in range(cnt):
            a = r.uniform(0, 6.283); q = r.random() ** 0.55; b = 0.80 + 0.20 * math.sin(a * 5 + 1); p = (x + w / 2 + math.cos(a) * q * w * 0.43 * b, y + h * 0.5 + math.sin(a) * q * h * 0.42 * b); up = 0.5 - math.sin(a) * q * 0.5; c = np.array(col) * (0.55 + 0.7 * up) * r.uniform(0.8, 1.15)
            if n == "maple": o = r.uniform(0, 6.28); [blade(p, o + (j - 2) * 0.72, 23 - 4 * abs(j - 2), 4.6, c) for j in range(5)]
            else: blade(p, r.uniform(0, 6.28), 27, 7, c)
        cut(n)
    C = np.asarray(full.resize((PX, PX), Image.BOX), float); A = np.asarray(fa.resize((PX, PX), Image.BOX), float) / 255; C = C / np.maximum(A, 0.05)[..., None]; i = distance_transform_edt(A < 0.35, return_distances=False, return_indices=True); C = C[i[0], i[1]]          # the colour runs on past the edges, so that no dark rim shows
    Image.fromarray(np.clip(C, 0, 255).astype(np.uint8)).save(folder + "/garden.jpg", quality=92, subsampling=0); Image.fromarray((np.clip(A, 0, 1) * 255).astype(np.uint8)).save(folder + "/garden_a.jpg", quality=92)
import green; green.AT.update(AT); from green import Leaves
L = {}
def plant(f): L[f.__name__] = f; return f
@plant
def fir():          # tall and dark: a mountain is covered with them
    s = Leaves(); [s.card(n, (0, -0.3, 0), w, 17.0, i * math.pi / 3 + 0.3, (0, 6.0, 0), (0.62, 0.62, 1, 1)) for i, (n, w) in enumerate((("fir1", 7.4), ("fir2", 7.6), ("fir1", 7.2)))]; return s
def lump(s, r, c, R, n, w, flat=0.8):          # a cloud of blossom: sprays that all look outwards
    for i in range(n): z = 1 - 1.75 * (i + 0.5) / n; a = i * 2.4 + c[0]; q = math.sqrt(1 - z * z); d = np.array([math.cos(a) * q, z, math.sin(a) * q]); p = c + d * [R, R * flat, R]; x = np.cross(d, [0, 1, 0.01]); x /= np.linalg.norm(x); y = np.cross(x, d); b = r.uniform(0, 6.28); u, v = (x * math.cos(b) + y * math.sin(b)) * w / 2 * r.uniform(0.9, 1.15), (y * math.cos(b) - x * math.sin(b)) * w / 2; k = 0.62 + 0.38 * z; s.quad("spray%d" % (r.integers(4) + 1), [p - u - v, p + u - v, p + u + v, p - u + v], c - [0, 1.2, 0], (k, k, k, k))
@plant
def cherry():         # wide and low, in full bloom
    s = Leaves(); r = np.random.default_rng(11); lump(s, r, np.array([0, 5.1, 0.0]), 1.7, 14, 2.7); [lump(s, r, np.array([math.cos(a) * q, h, math.sin(a) * q]), 1.35, 9, 2.4) for a, q, h in ((0.3, 2.5, 4.3), (1.7, 2.7, 4.0), (2.9, 2.4, 4.6), (4.1, 2.8, 4.1), (5.4, 2.5, 4.4))]; return s
@plant
def weeping():         # a very old one, its branches hanging to the ground
    s = Leaves(); r = np.random.default_rng(12); lump(s, r, np.array([0, 7.6, 0.0]), 2.2, 16, 3.2, 0.6)
    for i in range(22): a = i * 2.4; q = 1.6 + 3.1 * math.sqrt((i + 0.5) / 22); h = 8.2 - 0.17 * q * q; s.card("weep", (math.cos(a) * q, h - r.uniform(5.0, 6.4), math.sin(a) * q), 2.5, 0, a + math.pi / 2 + r.uniform(-0.3, 0.3), (0, 3.0, 0), (0.75, 0.75, 1, 1), 0, (math.cos(a) * -0.5, 6.0, math.sin(a) * -0.5))
    return s
@plant
def bamboo(): s = Leaves(); [s.card("bamboo", (x, -0.3, z), 5.0, 10.5, a, (0, 3, 0), (0.55, 0.55, 1, 1), l) for x, z, a, l in ((0, 0, 0.2, 0.9), (0.6, 0.6, 1.3, -0.7), (-0.5, 0.4, 2.4, 0.6))]; return s
@plant
def plume(): s = Leaves(); [s.card("plume", (x, -0.06, z), w, w * 1.05, a, (0, -1, 0), (0.6, 0.6, 1, 1)) for x, z, w, a in ((0, 0, 1.9, 0.2), (0.2, 0.1, 1.8, 1.4), (-0.2, 0.2, 1.7, 2.5))]; return s
@plant
def fern(): s = Leaves(); [s.card("fern", (0, -0.05, 0), 1.5, 0.95, i * math.pi / 3, (0, -0.6, 0), (0.55, 0.55, 1, 1), 0.35) for i in range(3)]; return s
@plant
def shrub(): s = Leaves(); [s.card("shrub", (x, -0.15, z), w, h, a, (0, -0.6, 0), (0.5, 0.5, 1, 1)) for x, z, w, h, a in ((0, 0, 2.3, 1.9, 0.2), (0.1, 0.1, 2.2, 1.7, 1.3), (-0.1, 0, 2.1, 1.8, 2.3))]; return s
@plant
def maple():
    s = Leaves(); r = np.random.default_rng(9)
    for i in range(30): z = 1 - 1.6 * (i + 0.5) / 30; a = i * 2.4; q = math.sqrt(1 - z * z); d = np.array([math.cos(a) * q, z, math.sin(a) * q]); p = np.array([0, 3.9, 0]) + d * [2.1, 1.3, 2.1]; w = r.uniform(1.9, 2.5); x = np.cross(d, [0, 1, 0.01]); x /= np.linalg.norm(x); y = np.cross(x, d); k = 0.6 + 0.4 * z; s.quad("maple", [p - (x + y) * w / 2, p + (x - y) * w / 2, p + (x + y) * w / 2, p + (y - x) * w / 2], (0, 2.6, 0), (k, k, k, k))
    return s
def shadows():
    for n, f in L.items(): V, N, C, F = f().get(); c = V[F].mean(1, keepdims=True); W = (V[F] - c) * 0.72 + c; yield n, W.reshape(-1, 3), np.arange(len(F) * 3).reshape(-1, 3)
if __name__ == "__main__":
    import shapes as S
    out = sys.argv[1].rstrip("/"); picture(out); parts = {n: f().get() for n, f in L.items()}; S.save(out + "/garden.txt", parts); print({n: len(p[3]) for n, p in parts.items()})
