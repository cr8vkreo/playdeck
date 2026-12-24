# What grows: one picture of leaves (drawn here, black where there is nothing) and the plants made of flat pieces of it. green.py OUT/
import sys, math, numpy as np
from PIL import Image, ImageDraw, ImageFilter
PX = 1024; AT = dict(frond=(0, 0, 512, 256), pine=(512, 0, 256, 256), broad=(768, 0, 256, 256), grass=(0, 256, 256, 256), dry=(256, 256, 256, 256), cypress=(512, 256, 256, 512), scrub=(768, 256, 256, 256), dead=(0, 512, 512, 256), agave=(768, 512, 256, 256), bloom=(0, 768, 256, 256), hedge=(256, 768, 256, 256), blade=(512, 768, 256, 256), petal=(768, 768, 256, 256))
def picture(path):
    r = np.random.default_rng(7); k = 2; full = Image.new("RGB", (PX * k, PX * k)); im = full.copy(); d = ImageDraw.Draw(im)
    def cut(n): x, y, w, h = box(n); full.paste(im.crop((x, y, x + w, y + h)), (x, y)); im.paste((0, 0, 0), (0, 0, PX * k, PX * k))
    def col(base, j=0.12): c = np.array(base) * r.uniform(1 - j * 2, 1 + j, 1) * r.uniform(1 - j / 2, 1 + j / 2, 3); return tuple(int(np.clip(v, 40, 255)) for v in c)
    def leaf(p, a, L, w, c):          # a pointed leaf from p in direction a, with a lighter rib
        q = np.array([math.cos(a), math.sin(a)]); n = np.array([-q[1], q[0]]); p = np.array(p, float); pts = [p, p + q * L * 0.35 + n * w, p + q * L * 0.7 + n * w * 0.7, p + q * L, p + q * L * 0.7 - n * w * 0.7, p + q * L * 0.35 - n * w]; d.polygon([tuple(v) for v in pts], fill=c); d.line([tuple(p), tuple(p + q * L * 0.9)], fill=tuple(min(255, int(v * 1.3)) for v in c), width=max(1, int(w * 0.35)))
    def box(n): x, y, w, h = AT[n]; return x * k, y * k, w * k, h * k
    for n, base in (("frond", (96, 124, 50)), ("dead", (140, 110, 66))):
        x, y, w, h = box(n); m = y + h / 2
        for i in range(120):
            u = i / 119; px = x + 10 + u * (w - 60); L = h * 0.47 * math.sin(math.pi * min(1, 0.16 + u * 0.92)) ** 0.7
            for s in (-1, 1): a = s * (1.05 - 0.62 * u + r.uniform(-0.12, 0.12)); leaf((px, m), a, min(L / max(abs(math.sin(a)), 0.3), h * 0.9) * r.uniform(0.82, 1.0), 4.2, col(base, 0.18))
        d.line([(x + 6, m), (x + w - 40, m)], fill=(170, 160, 90), width=9); cut(n)
    x, y, w, h = box("pine")
    for i in range(900): a = r.uniform(0, 6.283); q = r.uniform(0, 1) ** 0.6 * w * 0.40; p = (x + w / 2 + math.cos(a) * q, y + h / 2 + math.sin(a) * q * 0.8); b = 0.62 + 0.55 * (0.5 - math.sin(a) * q / w); [leaf(p, a + r.uniform(-0.9, 0.9), 30, 1.8, col((66 * b, 92 * b, 44 * b), 0.2)) for _ in range(5)]
    cut("pine")
    for n, base, ln, wd, cnt in (("broad", (86, 116, 44), 26, 8, 1250), ("scrub", (128, 122, 68), 20, 5, 900), ("bloom", (84, 108, 46), 22, 8, 1000), ("hedge", (70, 98, 42), 18, 6, 2600)):
        x, y, w, h = box(n)
        for i in range(12 if n in ("broad", "scrub") else 0): a = r.uniform(3.5, 5.9); d.line([(x + w / 2, y + h - 8), (x + w / 2 + math.cos(a) * w * 0.4, y + h - 8 + math.sin(a) * h * 0.6)], fill=(92, 74, 54), width=6)
        for i in range(cnt):
            if n == "hedge": p = (x + r.uniform(12, w - 12), y + r.uniform(16, h - 6)); up = 1 - (p[1] - y) / h
            else: a = r.uniform(0, 6.283); q = r.uniform(0, 1) ** 0.55; b = 0.80 + 0.20 * math.sin(a * 5 + 1); p = (x + w / 2 + math.cos(a) * q * w * 0.42 * b, y + h * 0.5 + math.sin(a) * q * h * 0.42 * b); up = 0.5 - math.sin(a) * q * 0.5
            c = np.array(base) * (0.55 + 0.75 * up); 
            if n == "bloom" and r.random() < 0.55: c = np.array((214, 60, 120)) * (0.7 + 0.4 * up)
            leaf(p, r.uniform(0, 6.283), ln * r.uniform(0.7, 1.2), wd, col(c, 0.16))
        cut(n)
    for n, base, cnt in (("grass", (112, 122, 52), 110), ("dry", (176, 146, 82), 90)):
        x, y, w, h = box(n)
        for i in range(cnt): px = x + w / 2 + r.normal(0, w * 0.13); a = -math.pi / 2 + (px - x - w / 2) / w * 1.6 + r.uniform(-0.28, 0.28); leaf((px, y + h - 4), a, h * r.uniform(0.45, 0.92), 3.4, col(base, 0.22))
        cut(n)
    x, y, w, h = box("cypress")
    for i in range(5200): u = r.random() ** 0.8; wide = w * 0.40 * math.sin(math.pi * min(1, (0.10 + 0.9 * u)) ** 0.75) ** 0.8; q = r.uniform(-1, 1); leaf((x + w / 2 + q * wide, y + h - 10 - u * (h - 50)), -math.pi / 2 + q * 0.5, 30, 4, col(np.array((58, 82, 42)) * (0.75 + 0.35 * (1 - abs(q + 0.3))), 0.22))
    cut("cypress"); x, y, w, h = box("agave")
    for i in range(26): a = -math.pi / 2 + (i / 25 - 0.5) * 2.9; leaf((x + w / 2, y + h - 12), a, h * (0.55 + 0.33 * math.cos((i / 25 - 0.5) * 2)), 13, col((112, 136, 98), 0.12))
    cut("agave"); x, y, w, h = box("blade")
    for i in range(150): px = x + 8 + (w - 16) * i / 149 + r.uniform(-4, 4); leaf((px, y + h), -math.pi / 2 + r.uniform(-0.3, 0.3), h * r.uniform(0.35, 0.85), 3.6, col((108, 112, 50), 0.25))
    cut("blade"); x, y, w, h = box("petal")          # a branch full of cherry blossom
    for i in range(9): a = r.uniform(3.4, 6.0); d.line([(x + w / 2, y + h * 0.75), (x + w / 2 + math.cos(a) * w * 0.40, y + h * 0.7 + math.sin(a) * h * 0.55)], fill=(74, 52, 48), width=6)
    for i in range(1500):
        a = r.uniform(0, 6.283); q = r.uniform(0, 1) ** 0.55; b = 0.78 + 0.22 * math.sin(a * 4 + 2); p = (x + w / 2 + math.cos(a) * q * w * 0.44 * b, y + h * 0.5 + math.sin(a) * q * h * 0.44 * b); up = 0.5 - math.sin(a) * q * 0.5; c = np.array((226, 150, 176)) * (0.62 + 0.48 * up) if r.random() < 0.93 else np.array((120, 96, 60))
        for j in range(3): leaf(p, r.uniform(0, 6.283), 13, 5, col(np.clip(c + (22 if j == 0 else 0), 0, 255), 0.07))
    cut("petal"); im = full.resize((PX, PX), Image.LANCZOS); im.save(path, quality=93)
class Leaves:
    def __init__(s): s.V, s.N, s.C, s.F, s.n = [], [], [], [], 0
    def quad(s, n, P, heart, shade=(1, 1, 1, 1), soft=0.75):          # P: along the bottom, then the top: (left bottom, right bottom, right top, left top)
        x, y, w, h = AT[n]; e = 3; uv = np.array([[x + e, y + h - e], [x + w - e, y + h - e], [x + w - e, y + e], [x + e, y + e]]) / PX; P = np.array(P, float); f = np.cross(P[1] - P[0], P[3] - P[0]); f /= np.linalg.norm(f) + 1e-9; f = f if f[1] >= 0 else -f; out = P - np.array(heart, float); out /= np.linalg.norm(out, axis=1)[:, None] + 1e-9; N = out * soft + f * (1 - soft) + np.array([0, 0.25, 0]); N /= np.linalg.norm(N, axis=1)[:, None]
        s.V.append(P); s.N.append(N); s.C.append(np.hstack([uv, np.array(shade)[:, None], np.ones((4, 1))])); s.F.append(np.array([[0, 1, 2], [0, 2, 3]]) + s.n); s.n += 4
    def strip(s, n, spine, side, half, heart, shade):          # a frond: the picture runs along it
        x, y, w, h = AT[n]; e = 3; m = len(spine); u = np.linspace(x + e, x + w - e, m) / PX; V, C, N, F = [], [], [], []
        for i in range(m):
            for v, o in ((y + e, -1), (y + h / 2, 0), (y + h - e, 1)): V.append(spine[i] + side * o * half - np.array([0, 0.42 * abs(o) * half, 0])); C.append([u[i], v / PX, shade, 1]); q = V[-1] - heart; N.append(q / (np.linalg.norm(q) + 1e-9) + [0, 0.8, 0])
        for i in range(m - 1): [F.extend([[a, a + 3, a + 1], [a + 1, a + 3, a + 4]]) for a in (i * 3, i * 3 + 1)]
        N = np.array(N); N /= np.linalg.norm(N, axis=1)[:, None]; s.V.append(np.array(V)); s.N.append(N); s.C.append(np.array(C)); s.F.append(np.array(F) + s.n); s.n += len(V)
    def card(s, n, at, w, h, a, heart, shade=(0.6, 0.6, 1, 1), lean=0.0, up=None): d = np.array([math.cos(a), 0, math.sin(a)]) * w / 2; t = np.array([-math.sin(a) * lean, h, math.cos(a) * lean]) if up is None else np.array(up); at = np.array(at, float); s.quad(n, [at - d, at + d, at + d + t, at - d + t], heart, shade)
    def get(s): return np.vstack(s.V), np.vstack(s.N), np.vstack(s.C), np.vstack(s.F)
L = {}
def plant(f): L[f.__name__] = f; return f
@plant
def palm():
    s = Leaves(); top = np.array([0.9, 8.6, 0.2])
    for i in range(20):
        a = i * 2.4; up = 1.25 - 2.0 * i / 20; d = np.array([math.cos(a), 0, math.sin(a)]); side = np.array([-d[2], 0, d[0]]); u = np.linspace(0, 1, 6); R = 3.6 + 0.5 * math.sin(i * 1.7) - (0.9 if i > 16 else 0); spine = top + d * (R * u * (1 - 0.18 * u))[:, None] + np.array([0, 1.0, 0]) * (up * u * 2.0 - 2.7 * u ** 2)[:, None]; s.strip("dead" if i > 16 else "frond", spine, side, 0.78, top - [0, 1.5, 0], 1.0 - 0.45 * i / 20)
    return s
@plant
def pine():          # an umbrella pine: a flat crown on a bare trunk
    s = Leaves(); r = np.random.default_rng(3); c = np.array([0.5, 6.6, 0])
    for i in range(26): a = i * 2.4; q = 3.1 * math.sqrt((i + 0.5) / 26); p = c + [math.cos(a) * q, 1.1 * math.cos(q / 3.3 * 1.3) - 0.5, math.sin(a) * q]; w = r.uniform(2.3, 3.0); b = r.uniform(0, 6.28); d = np.array([math.cos(b), 0, math.sin(b)]) * w / 2; e = np.array([-math.sin(b), 0, math.cos(b)]) * w / 2; t = np.array([math.cos(a), 0, math.sin(a)]) * 0.0 + [0, -0.35 * q / 3, 0]; s.quad("pine", [p - d - e + t, p + d - e, p + d + e, p - d + e + t], c - [0, 2, 0], (0.95, 1, 1, 0.95), 0.6); s.card("pine", p - [0, 0.85, 0], w * 0.9, 1.5, b, c - [0, 1, 0], (0.42, 0.42, 0.9, 0.9)) if i % 2 else None
    return s
@plant
def cypress(): s = Leaves(); [s.card("cypress", (0, 0.1, 0), 3.0, 8.6, i * math.pi / 3 + 0.2, (0, 2.0, 0), (0.7, 0.7, 1, 1)) for i in range(3)]; return s
@plant
def tree():          # round street tree
    s = Leaves(); r = np.random.default_rng(5); c = np.array([0, 4.6, 0])
    for i in range(24): z = 1 - 2 * (i + 0.5) / 24; a = i * 2.4; q = math.sqrt(1 - z * z); n = np.array([math.cos(a) * q, z * 0.85, math.sin(a) * q]); p = c + n * 1.35; w = r.uniform(1.9, 2.5); x = np.cross(n, [0, 1, 0.01]); x /= np.linalg.norm(x); y = np.cross(x, n); s.quad("broad", [p - (x + y) * w / 2, p + (x - y) * w / 2, p + (x + y) * w / 2, p + (y - x) * w / 2], c, tuple([0.72 + 0.28 * z] * 4))
    return s
@plant
def bush(): s = Leaves(); [s.card(n, (x, -0.15, z), w, h, a, (0, -0.6, 0), (0.55, 0.55, 1, 1)) for n, x, z, w, h, a in (("broad", 0, 0, 2.2, 1.9, 0.2), ("broad", 0.1, 0.1, 2.2, 1.7, 1.3), ("broad", -0.1, 0, 2.1, 1.8, 2.3), ("scrub", 0.8, 0.5, 1.6, 1.2, 0.8), ("scrub", -0.7, 0.5, 1.5, 1.2, 2.2))]; return s
@plant
def scrub(): s = Leaves(); [s.card("scrub", (0, -0.1, 0), 1.9, 1.5, i * math.pi / 3 + 0.3, (0, -0.6, 0), (0.6, 0.6, 1, 1)) for i in range(3)]; return s
@plant
def tuft(): s = Leaves(); [s.card(n, (x, -0.06, z), 1.1, h, a, (0, -1, 0), (0.55, 0.55, 1, 1)) for n, x, z, h, a in (("grass", 0, 0, 0.75, 0.2), ("grass", 0.1, 0, 0.7, 1.7), ("dry", 0.5, 0.4, 0.8, 0.9))]; return s
@plant
def dry(): s = Leaves(); [s.card("dry", (x, -0.06, z), 1.0, h, a, (0, -1, 0), (0.55, 0.55, 1, 1)) for x, z, h, a in ((0, 0, 0.7, 0.2), (0.1, 0, 0.75, 1.7), (0.5, 0.5, 0.6, 0.9))]; return s
@plant
def agave(): s = Leaves(); [s.card("agave", (0, -0.05, 0), 1.7, 1.15, i * math.pi / 3, (0, -0.4, 0), (0.6, 0.6, 1, 1)) for i in range(3)]; return s
@plant
def bloom(): s = Leaves(); [s.card("bloom", (x, 0, z), 2.6, 1.9, a, (0, -0.4, 0), (0.55, 0.55, 1, 1), 0.3) for x, z, a in ((0, 0, 0.1), (1.0, 0.3, -0.2), (-1.0, 0.3, 0.3), (0, 0.4, 1.6))]; return s
@plant
def hedge(): s = Leaves(); [s.card("hedge", (0, -0.05, z), 6.0, 1.35, 0.0, (0, 0, 0), (0.5, 0.5, 1, 1), l) for z, l in ((-0.45, 0.12), (0.45, -0.12))]; s.quad("hedge", [(-3, 1.15, -0.4), (3, 1.15, -0.4), (3, 1.2, 0.4), (-3, 1.2, 0.4)], (0, 0, 0)); return s
@plant
def cedar():          # tall and dark, bare below: a mountain is covered with them
    s = Leaves(); [s.card("cypress", (0, 3.0, 0), 5.2, 14.5, i * math.pi / 3 + 0.3, (0, 7.0, 0), (0.55, 0.55, 1, 1)) for i in range(3)]; [s.quad("pine", [(-1.9, y, -1.9), (1.9, y, -1.9), (1.9, y + 0.3, 1.9), (-1.9, y + 0.3, 1.9)], (0, y - 3, 0), (0.5,) * 4) for y in (4.6, 7.8)]; return s
@plant
def sakura():         # cherry, wide and low, in bloom
    s = Leaves(); r = np.random.default_rng(11); c = np.array([0, 4.3, 0])
    for i in range(30): z = 1 - 1.5 * (i + 0.5) / 30; a = i * 2.4; q = math.sqrt(1 - z * z); n = np.array([math.cos(a) * q, z, math.sin(a) * q]); p = c + n * [2.6, 1.35, 2.6]; w = r.uniform(2.1, 2.9); x = np.cross(n, [0, 1, 0.01]); x /= np.linalg.norm(x); y = np.cross(x, n); s.quad("petal", [p - (x + y) * w / 2, p + (x - y) * w / 2, p + (x + y) * w / 2, p + (y - x) * w / 2], c, tuple([0.70 + 0.30 * z] * 4))
    return s
def shadows():          # the same leaves, smaller, for whoever works out the shade on the road
    for n, f in L.items():
        V, N, C, F = f().get(); c = V[F].mean(1, keepdims=True); W = (V[F] - c) * 0.72 + c; yield n, W.reshape(-1, 3), np.arange(len(F) * 3).reshape(-1, 3)
if __name__ == "__main__":
    import shapes as S
    out = sys.argv[1].rstrip("/"); picture(out + "/leaves.jpg"); parts = {n: f().get() for n, f in L.items()}; S.save(out + "/green.txt", parts); print({n: len(p[3]) for n, p in parts.items()})
