# Things to build a place from, and the light in it. Metres, y up, you walk
# towards -z. Every light is worked out once by Cycles and kept in a picture
# (soft shadows, light that bounces off walls) and, for the people who walk
# there, in a net of points that know the light from six sides.
import os, sys, json, zlib, base64, math, numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter
CJK = "/usr/share/fonts/opentype/noto/NotoSerifCJK-Bold.ttc"
def hexc(h): return tuple((int(h[i:i + 2], 16) / 255) ** 2.2 for i in (0, 2, 4))
class Place:
    def __init__(s, seed=1): s.parts = {}; s.solids = []; s.rounds = []; s.lamps = []; s.gates = []; s.rng = np.random.default_rng(seed); s.signs = []; s.bound = [-5, 3, 5, -60]; s.group = "set"; s.sway = []
    def add(s, mat, V, F, uv, tint=(1, 1, 1), emit=0.0):
        V = np.asarray(V, float); F = np.asarray(F, int); t = np.broadcast_to(np.asarray(tint, float), (len(V), 3)); e = np.broadcast_to(np.asarray(emit, float), (len(V),)); s.parts.setdefault((s.group, mat), []).append((V, F, np.asarray(uv, float), np.column_stack([t, e])))
    def poly(s, mat, P, uv=None, tint=(1, 1, 1), emit=0.0):        # one flat face, corners in order seen from the front (counter-clockwise)
        P = np.asarray(P, float); n = np.cross(P[1] - P[0], P[2] - P[0]); 
        if uv is None: uv = s.flat(P, n)
        s.add(mat, P, [[0, i, i + 1] for i in range(1, len(P) - 1)], uv, tint, emit)
    @staticmethod
    def flat(P, n):
        a = np.abs(n); k = int(a.argmax())
        return P[:, [2, 1]] if k == 0 else P[:, [0, 2]] if k == 1 else P[:, [0, 1]]
    def box(s, mat, lo, hi, tint=(1, 1, 1), skip="", emit=0.0, solid=False, turn=None):
        lo, hi = np.minimum(lo, hi), np.maximum(lo, hi); x0, y0, z0 = lo; x1, y1, z1 = hi; c = [(x0 + x1) / 2, 0, (z0 + z1) / 2]
        Q = {"-x": [(x0, y0, z0), (x0, y0, z1), (x0, y1, z1), (x0, y1, z0)], "+x": [(x1, y0, z1), (x1, y0, z0), (x1, y1, z0), (x1, y1, z1)], "-y": [(x0, y0, z0), (x1, y0, z0), (x1, y0, z1), (x0, y0, z1)], "+y": [(x0, y1, z1), (x1, y1, z1), (x1, y1, z0), (x0, y1, z0)], "-z": [(x1, y0, z0), (x0, y0, z0), (x0, y1, z0), (x1, y1, z0)], "+z": [(x0, y0, z1), (x1, y0, z1), (x1, y1, z1), (x0, y1, z1)]}
        for k, P in Q.items():
            if k in skip.split(): continue
            P = np.array(P); uv = s.flat(P, np.cross(P[1] - P[0], P[2] - P[0]))
            if turn: a = math.cos(turn), math.sin(turn); d = P - c; P = np.stack([c[0] + d[:, 0] * a[0] + d[:, 2] * a[1], P[:, 1], c[2] - d[:, 0] * a[1] + d[:, 2] * a[0]], 1)
            s.poly(mat, P, uv, tint, emit)
        if solid: s.solids.append([x0, z0, x1, z1, y1])
    def lathe(s, mat, c, prof, n=14, tint=(1, 1, 1), emit=0.0, solid=False, axis="y", ribs=0.0):
        prof = np.array(prof, float); a = np.linspace(0, 2 * np.pi, n + 1); m = len(prof); V = []; U = []; L = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(prof, axis=0), axis=1))]); big = prof[:, 0].max()
        for j, (r, y) in enumerate(prof):
            for i, t in enumerate(a): q = r * (1 - ribs * (i % 2)); p = [q * math.cos(t), y, q * math.sin(t)]; p = p if axis == "y" else [p[1], p[0], p[2]] if axis == "x" else [p[0], p[2], p[1]]; V.append(np.array(p) + c); U.append([t * big, L[j]])
        F = [q for j in range(m - 1) for i in range(n) for q in ([j * (n + 1) + i, (j + 1) * (n + 1) + i, (j + 1) * (n + 1) + i + 1], [j * (n + 1) + i, (j + 1) * (n + 1) + i + 1, j * (n + 1) + i + 1])]
        F = np.array(F); F = F if axis == "y" else F[:, ::-1]; s.add(mat, V, F, U, tint, emit)
        if solid: s.rounds.append([c[0], c[2], big, c[1] + prof[:, 1].max()])
    def tube(s, mat, pts, r, n=6, tint=(1, 1, 1), emit=0.0):
        P = np.array(pts, float); T = np.gradient(P, axis=0); T /= np.maximum(np.linalg.norm(T, axis=1, keepdims=True), 1e-9); V = []; U = []; at = 0
        for i, (p, t) in enumerate(zip(P, T)):
            x = np.cross(t, [0, 1, 0.01]); x /= np.linalg.norm(x); y = np.cross(x, t); at += np.linalg.norm(P[i] - P[i - 1]) if i else 0
            for a in np.linspace(0, 2 * np.pi, n + 1): V.append(p + (x * math.cos(a) + y * math.sin(a)) * r); U.append([a * r, at])
        F = [q for i in range(len(P) - 1) for j in range(n) for q in ([i * (n + 1) + j, (i + 1) * (n + 1) + j + 1, i * (n + 1) + j + 1], [i * (n + 1) + j, (i + 1) * (n + 1) + j, (i + 1) * (n + 1) + j + 1])]; s.add(mat, V, F, U, tint, emit)
    def cable(s, a, b, sag=.35, r=.012, mat="black", n=12): a, b = np.array(a, float), np.array(b, float); g = np.linspace(0, 1, n)[:, None]; P = a + (b - a) * g; P[:, 1] -= sag * 4 * (g * (1 - g))[:, 0]; s.tube(mat, P, r, 5); return P
    def light(s, p, col, e, r=.12): s.lamps.append([*map(float, p), *col, float(e), float(r)])
    def lantern(s, x, y, z, k=.22, col="ff5a24", e=34, cord=None):
        c = hexc(col); s.lathe("glow", [x, y, z], [[.42 * k, -.92 * k], [.8 * k, -.72 * k], [1.0 * k, -.3 * k], [1.03 * k, 0], [1.0 * k, .3 * k], [.8 * k, .72 * k], [.42 * k, .92 * k]], 16, tint=c, emit=1.6, ribs=.05); s.lathe("gold", [x, y, z], [[0, -1.05 * k], [.42 * k, -1.05 * k], [.44 * k, -.9 * k]], 10); s.lathe("gold", [x, y, z], [[.44 * k, .9 * k], [.42 * k, 1.05 * k], [0, 1.05 * k]], 10)
        s.lathe("red", [x, y, z], [[.05 * k, -2.1 * k], [.10 * k, -1.5 * k], [.05 * k, -1.05 * k]], 7); s.tube("black", [[x, y + k, z], [x, (cord or y + 2.2 * k), z]], .008, 4)
        if e: s.light([x, y, z], c, e, k * .8)
    def bulb(s, x, y, z, up, e=30, col="ffc070"): c = hexc(col); s.lathe("glow", [x, y, z], [[0, -.055], [.035, -.045], [.045, 0], [.03, .04], [.018, .065]], 9, tint=c, emit=2.6); s.lathe("black", [x, y, z], [[.022, .06], [.022, .12], [0, .125]], 7); s.lathe("iron", [x, y, z], [[.17, .06], [.05, .14], [0, .15]], 12, tint=(.5, .6, .55)); s.tube("black", [[x, y + .12, z], [x, up, z]], .006, 4); s.light([x, y - .07, z], c, e, .05)
    # ---- words on boards. Every sign is drawn once into one big picture.
    def sign(s, cn, en, bg="7a1512", fg="ffd9a0", tall=False, style=0): s.signs.append((cn, en, bg, fg, tall, style)); return len(s.signs) - 1
    def sheet(s, path, size=2048):
        im = Image.new("RGB", (size, size), (20, 20, 20)); d = ImageDraw.Draw(im); s.rect = {}; x = y = row = 0; r = np.random.default_rng(3)
        for i, (cn, en, bg, fg, tall, style) in sorted(enumerate(s.signs), key=lambda q: not q[1][4]):
            w, h = (200, 640) if tall else (512, 200)
            if x + w > size: x = 0; y += row + 4; row = 0
            row = max(row, h); t = Image.new("RGB", (w, h), "#" + bg); q = ImageDraw.Draw(t); f = "#" + fg
            if style != 2: q.rectangle([8, 8, w - 9, h - 9], outline=f, width=5)
            if tall:
                n = max(1, len(cn)); fs = min(150, (h - 120) // n); g = ImageFont.truetype(CJK, fs, index=2)
                for j, ch in enumerate(cn): b = q.textbbox((0, 0), ch, font=g); q.text(((w - b[2] - b[0]) / 2, 24 + j * (fs + 6) - b[1] + (fs - b[3] + b[1]) / 2), ch, font=g, fill=f)
                fs2 = 40
                while en and ImageFont.truetype(CJK, fs2).getlength(en) > w - 36: fs2 -= 2
                g = ImageFont.truetype(CJK, fs2); q.text((w / 2, h - 46), en, font=g, fill=f, anchor="mm")
            else:
                g = ImageFont.truetype(CJK, 104, index=2); lw = g.getlength(cn) if cn else 0; fs2 = 66 if not cn else 44
                if cn: q.text((w / 2, 74), cn, font=g, fill=f, anchor="mm")
                while ImageFont.truetype(CJK, fs2).getlength(en) > w - 50: fs2 -= 2
                q.text((w / 2, 160 if cn else 100), en, font=ImageFont.truetype(CJK, fs2), fill=f, anchor="mm")
            a = np.asarray(t).astype(float); n = np.asarray(Image.fromarray((r.random((h // 8 + 1, w // 8 + 1)) * 255).astype(np.uint8)).resize((w, h), Image.BICUBIC)) / 255.; a *= (.82 + .3 * n)[..., None]; im.paste(Image.fromarray(a.clip(0, 255).astype(np.uint8)), (x, y)); s.rect[i] = (x / size, y / size, (x + w) / size, (y + h) / size); x += w + 4
        assert y + row <= size, "signs do not fit"; im.save(path, quality=88)
    def board(s, i, P, emit=.0, back=True, thick=.06):              # a sign on four corners, seen from the front: bottom left, bottom right, top right, top left
        P = np.array(P, float); n = np.cross(P[1] - P[0], P[3] - P[0]); n /= np.linalg.norm(n); s.add("signs", P, [[0, 1, 2], [0, 2, 3]], [[i, 0], [i + .5, 0], [i + .5, .5], [i, .5]], emit=emit); Q = P - n * thick
        if back: s.add("signs", Q[[1, 0, 3, 2]], [[0, 1, 2], [0, 2, 3]], [[i, 0], [i + .5, 0], [i + .5, .5], [i, .5]], emit=emit)
        for a, b in ((0, 1), (1, 2), (2, 3), (3, 0)): s.poly("black", [Q[a], Q[b], P[b], P[a]])
    # ---- furniture of a street
    def crate(s, x, z, w=.5, d=.4, h=.32, y=0., tint=(.9, .72, .5), turn=0., fill=None, solid=True):
        t = np.array(tint) * s.rng.uniform(.75, 1.1); hw, hd = w / 2, d / 2; put = lambda lo, hi, **k: s._turned("wood", x, z, turn, lo, hi, y, t, **k)
        for sx in (-1, 1):
            for k in range(3): put([sx * hw - .012, .02 + k * h / 3, -hd], [sx * hw + .012, .02 + k * h / 3 + h / 3 - .025, hd]); put([-hw, .02 + k * h / 3, sx * hd - .012], [hw, .02 + k * h / 3 + h / 3 - .025, sx * hd + .012])
            for sz in (-1, 1): put([sx * (hw - .04) - .02, 0, sz * (hd - .04) - .02], [sx * (hw - .04) + .02, h, sz * (hd - .04) + .02])
        put([-hw, .02, -hd], [hw, .035, hd])
        if fill:
            col, r = fill; m = int(w / (r * 1.9)); k = int(d / (r * 1.9)); c, q = math.cos(turn), math.sin(turn)
            for i in range(m):
                for j in range(k):
                    u = (-hw + r + (i + .5 * (j % 2)) * r * 1.85); v = (-hd + r + j * r * 1.8)
                    if abs(u) > hw - r * .7 or abs(v) > hd - r * .7: continue
                    p = [x + u * c + v * q, y + h - r * .35 + s.rng.uniform(-.01, .015), z - u * q + v * c]; s.lathe("paint", p, [[0, -r], [r * .7, -r * .7], [r, 0], [r * .7, r * .7], [0, r]], 7, tint=np.array(col) * s.rng.uniform(.75, 1.15))
        if solid: b = max(w, d) / 2; s.solids.append([x - b, z - b, x + b, z + b, y + h])
    def _turned(s, mat, x, z, a, lo, hi, y, tint, **k):
        c, q = math.cos(a), math.sin(a); n = len(s.parts.get((s.group, mat), [])); s.box(mat, np.array(lo) + [0, y, 0], np.array(hi) + [0, y, 0], tint=tint, **k); L = s.parts[(s.group, mat)]
        for i in range(n, len(L)): V, F, U, T = L[i]; L[i] = (np.stack([x + V[:, 0] * c + V[:, 2] * q, V[:, 1], z - V[:, 0] * q + V[:, 2] * c], 1), F, U, T)
    def barrel(s, x, z, r=.29, h=.86, tint=(.55, .36, .22), y=0., solid=True, mat="wood"):
        s.lathe(mat, [x, y, z], [[r * .86, 0], [r * .97, h * .25], [r, h * .5], [r * .97, h * .75], [r * .86, h], [r * .78, h], [r * .78, h - .04], [0, h - .04]], 18, tint=tint, solid=solid)
        for k in (.12, .36, .64, .88): q = r * (.90 + .10 * math.sin(math.pi * k)) + .006; s.lathe("iron", [x, y, z], [[q, h * k - .018], [q + .004, h * k], [q, h * k + .018]], 18)
    def drum(s, x, z, tint=(.12, .28, .42), solid=True): s.lathe("paint", [x, 0, z], [[.29, 0], [.29, .29], [.305, .30], [.29, .31], [.29, .58], [.305, .59], [.29, .60], [.29, .88], [.27, .89], [.27, .86], [0, .86]], 18, tint=tint, solid=solid)
    def sack(s, x, z, y=0., k=1., tint=(.7, .62, .48)): r = .24 * k; j = s.rng.uniform(.9, 1.1); s.lathe("cloth", [x, y, z], [[r * .8, 0], [r * 1.05, .08 * k], [r * 1.0 * j, .28 * k], [r * .7, .44 * k], [r * .25, .50 * k], [r * .36, .57 * k], [0, .57 * k]], 11, tint=tint)
    def awning(s, x0, x1, z0, z1, y, drop, tint, side, stripes=True):   # cloth from the wall (x0) out to x1
        n = 9; m = max(2, int(abs(z1 - z0) / .3)); g = np.linspace(0, 1, n); V = []; U = []; T = []
        for i, a in enumerate(g):
            for j, b in enumerate(np.linspace(0, 1, m + 1)): V.append([x0 + (x1 - x0) * a, y - drop * a - .05 * math.sin(math.pi * a) - .02 * abs(math.sin(b * math.pi * 3)), z0 + (z1 - z0) * b]); U.append([a * abs(x1 - x0), b * abs(z1 - z0)]); T.append(tint if not stripes or j % 2 == 0 else (.72, .68, .6))
        F = [q for i in range(n - 1) for j in range(m) for q in ([i * (m + 1) + j, i * (m + 1) + j + 1, (i + 1) * (m + 1) + j + 1], [i * (m + 1) + j, (i + 1) * (m + 1) + j + 1, (i + 1) * (m + 1) + j])]
        s.add("cloth2", V, F, U, np.array(T)); e = [V[(n - 1) * (m + 1) + j] for j in range(m + 1)]; L = []; 
        for j, p in enumerate(e): L += [p, [p[0], p[1] - (.16 if j % 2 == 0 else .10), p[2]]]
        s.add("cloth2", L, [q for j in range(m) for q in ([2 * j, 2 * j + 1, 2 * j + 3], [2 * j, 2 * j + 3, 2 * j + 2])], [[0, p[1]] if 0 else [p[2], p[1]] for p in L], np.repeat(np.array([tint if j % 2 == 0 or not stripes else (.72, .68, .6) for j in range(m + 1)]), 2, 0)); s.tube("iron", [e[0], e[-1]], .015)
        for z in (z0, z1): s.tube("iron", [[x0, y - drop - .5, z], [x1, y - drop - .03, z]], .012)
    def stall(s, side, x, z0, z1, goods, tint, lamp=True):            # a table along the wall with something on it
        w = .80; a, b = (x, x + w) if side < 0 else (x - w, x); s.box("wood", [a, .74, z0], [b, .80, z1], tint=(.7, .5, .34)); s.solids.append([a, min(z0, z1), b, max(z0, z1), 1.0])
        for px in (a + .05, b - .05):
            for pz in (z0 + .06 * np.sign(z1 - z0), z1 - .06 * np.sign(z1 - z0)): s.box("wood", [px - .03, 0, pz - .03], [px + .03, .74, pz + .03], tint=(.5, .36, .25))
        front = b if side < 0 else a; s.box("cloth", [front - .01, .30, z0], [front + .01, .76, z1], tint=tint); s.awning(a if side < 0 else b, front + .55 * -side, z0, z1, 2.65, .45, tint, side)
        L = abs(z1 - z0); k = max(1, int(L / .62)); lo = min(z0, z1)
        for i in range(k):
            z = lo + (i + .5) * L / k; g = goods[i % len(goods)]
            if g == "fish":
                s.box("steel", [a + .06, .80, z - .28], [b - .06, .88, z + .28], skip="-y"); s.box("paint", [a + .08, .88, z - .26], [b - .08, .885, z + .26], tint=(.78, .86, .92))
                for q in range(5): p = np.array([(a + b) / 2, .905, z - .2 + q * .1]); s.lathe("paint", p, [[0, -.2], [.018, -.17], [.012, -.14], [.035, -.05], [.036, .06], [.02, .15], [0, .18]], 8, tint=np.array([.42, .47, .52]) * s.rng.uniform(.7, 1.2), axis="x")
            elif g == "bowls":
                for q in range(6): s.lathe("paint", [a + .2 + .2 * (q % 3), .80, z - .1 + .2 * (q // 3)], [[.03, 0], [.05, .02], [.08, .06], [.075, .06], [.04, .025], [0, .02]], 11, tint=[(.8, .78, .7), (.2, .3, .5), (.55, .14, .1)][q % 3])
            elif g == "cloth":
                for q in range(4): s.lathe("cloth", [a + .15 + q * .17, .88, z], [[0, -.26], [.07, -.26], [.07, .26], [0, .26]], 10, tint=[(.5, .1, .12), (.14, .24, .45), (.72, .5, .16), (.16, .38, .28)][q], axis="z")
            else: s.crate((a + b) / 2, z, w * .86, .54, .18, y=.80, fill=g, solid=False)
        if lamp: s.bulb((a + b) / 2 + .2 * -side, 1.95, (z0 + z1) / 2, 2.5, e=26)
    def stool(s, x, z): s.lathe("paint", [x, 0, z], [[.17, .42], [.17, .46], [0, .47]], 12, tint=(.5, .1, .08)); [s.tube("iron", [[x + .13 * math.cos(a), .42, z + .13 * math.sin(a)], [x + .17 * math.cos(a), 0, z + .17 * math.sin(a)]], .012, 5) for a in (.8, 2.4, 3.9, 5.5)]; s.rounds.append([x, z, .16, .47])
    def table(s, x, z, r=.42): s.lathe("wood", [x, 0, z], [[0, .74], [r, .74], [r, .78], [0, .78]], 20, tint=(.6, .4, .28)); s.lathe("iron", [x, 0, z], [[.2, 0], [.2, .02], [.03, .05], [.03, .74]], 12); s.rounds.append([x, z, r, .78]); s.lathe("paint", [x + .1, .78, z], [[.04, 0], [.09, .06], [.085, .06], [0, .03]], 12, tint=(.8, .78, .7)); s.lathe("paint", [x - .15, .78, z + .1], [[.03, 0], [.045, .05], [.03, .11], [.015, .12], [0, .12]], 10, tint=(.2, .32, .5))
    def shutter(s, x0, x1, y0, y1, z, face=1, tint=(.42, .45, .46), dx=False):       # ribbed roller door, facing +z (or along x with dx)
        n = int((y1 - y0) / .09)
        for i in range(n): a = y0 + (y1 - y0) * i / n; b = y0 + (y1 - y0) * (i + .5) / n; c = y0 + (y1 - y0) * (i + 1) / n; f = .02 * face; q = lambda y, o: ([[x0, y, z + o], [x1, y, z + o]] if not dx else [[z + o, y, x0], [z + o, y, x1]]); A, B, C_ = q(a, 0), q(b, f), q(c, 0); flip = (face > 0) == (not dx or x0 > x1); [s.poly("iron", (P if flip else P[::-1]), tint=tint) for P in ([A[0], A[1], B[1], B[0]], [B[0], B[1], C_[1], C_[0]])]
    def window(s, side, x, y, z, w=1.0, h=1.25, lit=None, frame=(.22, .2, .18)):    # in a wall along the street
        o = -side * .02; z0, z1 = z - w / 2, z + w / 2; X = x + o; P = [[X, y, z1], [X, y, z0], [X, y + h, z0], [X, y + h, z1]]; P = P if side < 0 else [P[1], P[0], P[3], P[2]]
        s.poly("pane" if lit is None else "glow", P, uv=[[0, 0], [w, 0], [w, h], [0, h]], tint=(.05, .07, .10) if lit is None else hexc(lit), emit=0. if lit is None else s.rng.uniform(.25, .7))
        for lo, hi in (([0, y - .05, z0 - .05], [.07, y, z1 + .05]), ([0, y + h, z0 - .05], [.07, y + h + .05, z1 + .05]), ([0, y, z0 - .05], [.07, y + h, z0]), ([0, y, z1], [.07, y + h, z1 + .05]), ([0, y, z - .02], [.05, y + h, z + .02]), ([0, y + h * .6, z0], [.05, y + h * .6 + .035, z1])): s.box("wood", [x - side * lo[0], lo[1], lo[2]], [x - side * hi[0], hi[1], hi[2]], tint=frame)
        s.box("concrete", [x, y - .12, z0 - .1], [x - side * .14, y - .05, z1 + .1], tint=(.6, .58, .55))
    def aircon(s, side, x, y, z): o = -side; s.box("paint", [x, y, z - .38], [x + o * .32, y + .52, z + .38], tint=(.55, .56, .54)); s.lathe("black", [x + o * .325, y + .26, z + .05], [[0, 0], [.19, 0]], 16, axis="x"); s.tube("black", [[x + o * .1, y, z - .3], [x + o * .1, y - .5, z - .32], [x + o * .04, y - 1.6, z - .32]], .02); s.box("iron", [x, y - .04, z - .34], [x + o * .34, y, z - .28]); s.box("iron", [x, y - .04, z + .28], [x + o * .34, y, z + .34])
    def rail(s, a, b, h=1.0, y=0., n=None, mat="iron"): a, b = np.array(a, float), np.array(b, float); L = np.linalg.norm(b - a); n = n or max(2, int(L / .14)); [s.tube(mat, [[*(a + (b - a) * g)[:1], y, (a + (b - a) * g)[1]], [(a + (b - a) * g)[0], y + h, (a + (b - a) * g)[1]]], .009, 4) for g in np.linspace(0, 1, n)]; [s.tube(mat, [[a[0], y + q, a[1]], [b[0], y + q, b[1]]], .02, 6) for q in (.08, h)]
    # ---- working out the light, and writing it down
    # What no lamp reaches (the outsides of walls, the backs of things) gets next to no room in the picture of the light, so that the rooms get more.
    def tighten(s, bpy, sc, ob, me, im, bk, samples):
        n = 1024; q = bpy.data.images.new("quick", n, n, float_buffer=True); T = [next(t for t in m.node_tree.nodes if t.type == "TEX_IMAGE") for m in me.materials]
        for t in T: t.image = q
        sc.cycles.samples = 6; bpy.ops.object.bake(**bk); sc.cycles.samples = samples; L = np.empty(n * n * 4, np.float32); q.pixels.foreach_get(L); L = L.reshape(n, n, 4)[..., :3].max(2)
        for t in T: t.image = im
        lay = me.uv_layers["lm"]; F = len(me.polygons); uv = np.empty(F * 6, np.float32); lay.data.foreach_get("uv", uv); uv = uv.reshape(F, 3, 2); vi = np.empty(F * 3, np.int64); me.loops.foreach_get("vertex_index", vi)
        # islands: corners that share a point and a place in the picture hang together
        key = np.column_stack([vi, np.round(uv.reshape(-1, 2) * 65536).astype(np.int64)]); _, c = np.unique(key, axis=0, return_inverse=True); c = c.reshape(F, 3); up = np.arange(c.max() + 1)
        while True:
            m = up[c].min(1); new = up.copy(); np.minimum.at(new, c.ravel(), np.repeat(m, 3)); new = new[new]
            if (new == up).all(): break
            up = new
        isl = np.unique(up[c[:, 0]], return_inverse=True)[1]; I = isl.max() + 1; lit_ = np.zeros(I); W = [(1/3, 1/3, 1/3), (.8, .1, .1), (.1, .8, .1), (.1, .1, .8), (.5, .4, .1), (.1, .45, .45), (.4, .15, .45)]
        for w in W: p = (uv * np.array(w)[None, :, None]).sum(1); np.add.at(lit_, isl, L[np.clip((p[:, 1] * n).astype(int), 0, n - 1), np.clip((p[:, 0] * n).astype(int), 0, n - 1)] > .05)
        lit_ /= np.bincount(isl) * len(W); mid = np.zeros((I, 2)); np.add.at(mid, isl, uv.mean(1)); mid /= np.bincount(isl)[:, None]; lo = np.full((I, 2), 9.); hi = -lo; np.minimum.at(lo, isl, uv.min(1)); np.maximum.at(hi, isl, uv.max(1)); size = (hi - lo).max(1)
        k = np.where(lit_ < .08, .10, np.where(lit_ < .40, .45, 1.0)); k = np.where(size < .012, np.minimum(k, .35), k); uv = mid[isl][:, None] + (uv - mid[isl][:, None]) * k[isl][:, None, None]; lay.data.foreach_set("uv", uv.astype(np.float32).ravel())
        bpy.ops.object.mode_set(mode="EDIT"); bpy.ops.mesh.select_all(action="SELECT"); bpy.ops.uv.select_all(action="SELECT"); bpy.ops.uv.pack_islands(rotate=False, scale=True, margin_method="FRACTION", margin=.0008); bpy.ops.object.mode_set(mode="OBJECT"); print("pieces", I, "dark", int((lit_ < .08).sum()), "small", int((size < .012).sum()), flush=True)
    def finish(s, name, out, mats, pics, size=2048, samples=48, sky=(.010, .016, .032), probe_step=1.0, scale=6.0, extra=None, power=6.0, tight=False):
        import bpy
        bpy.ops.wm.read_factory_settings(use_empty=True); sc = bpy.context.scene; conv = lambda V: np.stack([V[:, 0], -V[:, 2], V[:, 1]], 1)
        surf = []; V, F, M = [], [], []; at = 0; names = sorted({m for _, m in s.parts}); 
        for (g, m), L in s.parts.items():
            for v, f, u, t in L:
                if m == "signs" and u[:, 0].max() >= 0: pass
                surf.append((g, m, at, len(v), u, t)); V.append(v); F.append(f + at); M += [names.index(m)] * len(f); at += len(v)
        V = np.concatenate(V); F = np.concatenate(F); M = np.array(M); area = np.linalg.norm(np.cross(V[F[:, 1]] - V[F[:, 0]], V[F[:, 2]] - V[F[:, 0]]), axis=1); ok = area > 1e-9; F = F[ok]; M = M[ok]; print(name, len(V), "points", len(F), "triangles", len(s.lamps), "lights", flush=True)
        me = bpy.data.meshes.new("set"); me.from_pydata(conv(V).tolist(), [], F.tolist()); me.polygons.foreach_set("material_index", M); ob = bpy.data.objects.new("set", me); sc.collection.objects.link(ob); im = bpy.data.images.new("lm", size, size, float_buffer=True)
        for m in names:
            q = bpy.data.materials.new(m); q.use_nodes = True; nt = q.node_tree; b = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED"); d = mats[m]; b.inputs["Base Color"].default_value = (*d.get("mean", (.5, .5, .5)), 1); b.inputs["Roughness"].default_value = .9; b.inputs["Specular IOR Level"].default_value = 0.0; t = nt.nodes.new("ShaderNodeTexImage"); t.image = im; nt.nodes.active = t; me.materials.append(q)
            if m == "cloth2": q.use_backface_culling = False
        bpy.context.view_layer.objects.active = ob; ob.select_set(True); me.uv_layers.new(name="lm"); bpy.ops.object.mode_set(mode="EDIT"); bpy.ops.mesh.select_all(action="SELECT"); bpy.ops.mesh.remove_doubles(threshold=0.0004, use_unselected=False) if False else None; bpy.ops.uv.smart_project(angle_limit=1.15, island_margin=0.0009, area_weight=0.0, scale_to_bounds=False); bpy.ops.object.mode_set(mode="OBJECT")
        for x, y, z, r, g, b_, e, rad in s.lamps: l = bpy.data.lights.new("l", "POINT"); l.energy = e * power; l.color = (r, g, b_); l.shadow_soft_size = rad; o = bpy.data.objects.new("l", l); o.location = (x, -z, y); o.visible_glossy = False; sc.collection.objects.link(o)
        for (x, y, z), (dx, dy, dz), w, h, col, e in getattr(s, "panels", []): l = bpy.data.lights.new("a", "AREA"); l.shape = "RECTANGLE"; l.size = w; l.size_y = h; l.energy = e; l.color = col; o = bpy.data.objects.new("a", l); o.location = (x, -z, y); from mathutils import Vector; o.rotation_euler = Vector((dx, -dz, dy)).to_track_quat("-Z", "Y").to_euler(); sc.collection.objects.link(o)
        w = bpy.data.worlds.new("w"); sc.world = w; w.use_nodes = True; next(n for n in w.node_tree.nodes if n.type == "BACKGROUND").inputs[0].default_value = (*sky, 1)
        # the net of points for the people
        x0, z1, x1, z0 = s.bound; nx = int(math.ceil((x1 - x0) / probe_step)) + 1; nz = int(math.ceil((z1 - z0) / probe_step)) + 1; ys = getattr(s, 'ys', (.5, 1.6)); pv, pf, puv = [], [], []; k = 0; cells = nx * nz * len(ys) * 6; cols = int(math.ceil(math.sqrt(cells))); px = 4; P = cols * px
        for yy in ys:
            for j in range(nz):
                for i in range(nx):
                    c = np.array([x0 + i * probe_step, yy, z1 - j * probe_step]); c[0] = np.clip(c[0], x0 + .12, x1 - .12)
                    for ax in range(3):
                        for sg in (1, -1): n = np.zeros(3); n[ax] = sg; a = np.roll(n, 1) * .02; b_ = np.cross(n, a); q = [c + n * .03 - a - b_, c + n * .03 + a - b_, c + n * .03 + a + b_, c + n * .03 - a + b_]; pv += q; pf.append([len(pv) - 4 + h for h in range(4)]); u, v = (k % cols) / cols, (k // cols) / cols; e = 1 / cols; puv += [(u, v), (u + e, v), (u + e, v + e), (u, v + e)]; k += 1
        pm = bpy.data.meshes.new("net"); pm.from_pydata(conv(np.array(pv)).tolist(), [], pf); po = bpy.data.objects.new("net", pm); sc.collection.objects.link(po); pl = pm.uv_layers.new(name="u"); pl.data.foreach_set("uv", np.array(puv).ravel()); pi = bpy.data.images.new("net", P, P, float_buffer=True); q = bpy.data.materials.new("net"); q.use_nodes = True; t = q.node_tree.nodes.new("ShaderNodeTexImage"); t.image = pi; q.node_tree.nodes.active = t; pm.materials.append(q); po.visible_shadow = po.visible_diffuse = po.visible_camera = False
        for p in pm.polygons: p.normal
        sc.render.engine = "CYCLES"; sc.cycles.device = "CPU"; sc.cycles.samples = samples; sc.cycles.max_bounces = 4; sc.cycles.diffuse_bounces = 3; sc.cycles.use_adaptive_sampling = False; sc.cycles.sample_clamp_indirect = 4; sc.render.threads_mode = "FIXED"; sc.render.threads = 2; bk = dict(type="DIFFUSE", pass_filter={"DIRECT", "INDIRECT"}, margin=6, use_clear=True)
        if tight: s.tighten(bpy, sc, ob, me, im, bk, samples)
        bpy.ops.object.bake(**bk); ob.select_set(False); po.select_set(True); bpy.context.view_layer.objects.active = po; sc.cycles.samples = 128; bpy.ops.object.bake(**bk); print("lit", flush=True)
        L = np.empty(size * size * 4, np.float32); im.pixels.foreach_get(L); L = L.reshape(size, size, 4)[::-1, :, :3]; N = np.empty(P * P * 4, np.float32); pi.pixels.foreach_get(N); N = N.reshape(P, P, 4)[..., :3]; cube = np.array([N[(c // cols) * px + 1:(c // cols) * px + 3, (c % cols) * px + 1:(c % cols) * px + 3].mean((0, 1)) for c in range(cells)]).reshape(len(ys), nz, nx, 6, 3)
        # grains out, edges kept: a small bilateral filter in the root of the light
        R = np.sqrt(np.clip(L, 0, None)); A = R.copy(); W = np.ones(R.shape[:2] + (1,)); 
        for dy in range(-2, 3):
            for dx in range(-2, 3):
                if dx or dy: q = np.roll(R, (dy, dx), (0, 1)); w_ = np.exp(-(dx * dx + dy * dy) / 4.) * np.exp(-((q - R) ** 2).sum(2, keepdims=True) / .010); A += q * w_; W += w_
        A = A / W; Image.fromarray((np.clip(A / math.sqrt(scale), 0, 1) * 255 + .5).astype(np.uint8)).save(f"{out}/{name}_light.jpg", quality=90, subsampling=0)
        uv2 = np.empty(len(F) * 6, np.float32); me.uv_layers["lm"].data.foreach_get("uv", uv2); uv2 = uv2.reshape(-1, 3, 2)
        # cut into pieces a camera can leave out, one surface a material
        U = np.zeros((len(V), 2)); T = np.zeros((len(V), 4)); G = np.empty(len(V), object)
        for g, m, a, n, u, t in surf:
            if m == "signs": i = np.floor(u[:, 0] + 1e-6).astype(int); r = np.array([s.rect[k_] for k_ in i]); U[a:a + n] = np.stack([r[:, 0] + (r[:, 2] - r[:, 0]) * (u[:, 0] - i) * 2, r[:, 3] - (r[:, 3] - r[:, 1]) * u[:, 1] * 2], 1)
            else: U[a:a + n] = u / mats[m].get("size", 1.0)
            T[a:a + n] = t; G[a:a + n] = g
        fn = np.cross(V[F[:, 1]] - V[F[:, 0]], V[F[:, 2]] - V[F[:, 0]]); fn /= np.linalg.norm(fn, axis=1, keepdims=True); vn = np.zeros_like(V); np.add.at(vn, F.ravel(), np.repeat(fn, 3, 0)); vn /= np.maximum(np.linalg.norm(vn, axis=1, keepdims=True), 1e-9); blob = []; pos = 0; chunks = []; cz = np.floor(V[F].mean(1)[:, 2] / 14).astype(int); gf = G[F[:, 0]]
        def put(a): nonlocal pos; b = np.ascontiguousarray(a).tobytes(); r = [pos, int(a.size)]; blob.append(b); pos += len(b); return r
        for g in sorted(set(gf)):
            for m in range(len(names)):
                for c in sorted(set(cz)) if g == "set" else [None]:
                    k = np.where((gf == g) & (M == m) & ((cz == c) if c is not None else True))[0]
                    if not len(k): continue
                    f = F[k]; key = np.column_stack([f.ravel(), np.round(uv2[k].reshape(-1, 2) * 65535).astype(int)]); un, inv = np.unique(key, axis=0, return_inverse=True); i = un[:, 0]; nn = vn[i]; idx = inv.reshape(-1, 3)[:, ::-1]; assert len(un) < 65536, (names[m], len(un)); lo = V[i].min(0); hi = V[i].max(0); col = np.clip(np.sqrt(np.clip(T[i, :3], 0, 4) / 4), 0, 1)
                    uvv = U[i]; uvv = uvv if names[m] == "signs" else uvv - np.floor(uvv.min(0)); chunks.append({"g": g, "m": names[m], "n": len(un), "lo": lo.round(3).tolist(), "hi": hi.round(3).tolist(), "p": put(np.round((V[i] - lo) / (hi - lo + 1e-9) * 65535).astype(np.uint16)), "nn": put(np.round(nn * 127).astype(np.int8)), "uv": put(uvv.astype(np.float32)), "u2": put(np.stack([un[:, 1], 65535 - un[:, 2]], 1).astype(np.uint16)), "c": put(np.column_stack([np.round(col * 255), np.round(np.clip(T[i, 3] / 4, 0, 1) * 255)]).astype(np.uint8)), "f": put(idx.astype(np.uint16))})
        head = {"scale": scale, "mats": {m: {k: v for k, v in mats[m].items() if k != "mean"} for m in names}, "chunks": chunks, "solids": [[round(float(q), 3) for q in b] for b in s.solids], "rounds": [[round(float(q), 3) for q in b] for b in s.rounds], "gates": s.gates, "bound": s.bound, "lamps": [[round(q, 3) for q in l] for l in s.lamps], "net": {"x": x0, "z": z1, "step": probe_step, "nx": nx, "nz": nz, "ys": ys, "at": put(np.clip(cube, 0, 60).astype(np.float16))}, **(extra or {})}
        data = b"".join(blob); open(f"{out}/{name}.txt", "w").write(json.dumps(head, separators=(",", ":")) + "\n" + str(len(data)) + "\n" + base64.b64encode(zlib.compress(data, 9)).decode() + "\n"); print("written", os.path.getsize(f"{out}/{name}.txt") // 1024, "KB,", os.path.getsize(f"{out}/{name}_light.jpg") // 1024, "KB", len(chunks), "pieces", "bright", np.percentile(L, [50, 90, 99]).round(3), "net", cube.mean().round(3), flush=True)
