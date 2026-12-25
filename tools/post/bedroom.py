# A kid's bedroom at night, seen by somebody as tall as a pencil.   bedroom.py OUT_DIR [size samples] | bedroom.py OUT_DIR props
# One unit is about eight centimetres. y up. What you see is built here, lit once by Cycles (tools/lantern/build.py) and kept in a picture;
# what you bump into is said beside it: boxes (turned, with a sloping top if need be), drums and domes. What moves is written apart, without baked light.
import sys, os, math, json, zlib, base64, numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter, ImageEnhance
here = os.path.dirname(os.path.abspath(__file__)); root = os.path.dirname(os.path.dirname(here)); [sys.path.insert(0, here + d) for d in ("", "/../clash", "/../lantern")]
from build import Place, hexc
import places as P0
from solid import cone, egg, box as brick, ring as hoop, tube as rope, turn as spin, thin_out, melt
APP = os.environ.get("LAUNCHER", "/home/user/playdeck/app"); FONTS = {"bangers": root + "/games/wheelies/fonts/bangers.woff2", "permanent-marker": root + "/games/hoops/fonts/permanent-marker.woff2"}
A = lambda *v: np.array(v, float)
MATS = {**P0.MATS, "floor": P0.K("wood", 7.0, rough=.45, mean=(.22, .12, .07)), "wood": P0.K("wood", 5.5, rough=.5, mean=(.30, .19, .12)), "wall": P0.K("cloth", 3.4, rough=.95, mean=(.24, .21, .40)), "cloth": P0.K("cloth", 2.2, rough=.95, mean=(.35, .2, .3)), "paper": {"rough": .9, "size": 1.0, "mean": (.5, .4, .3)}, "gloss": {"rough": .22, "size": 1.0, "mean": (.3, .3, .3)}}
MATS["signs"] = {**MATS["signs"], "rough": .95}
for k in ("wall", "wood", "floor", "cloth"): MATS[k] = {**MATS[k], "wet": 0}
NIGHT, INK, WHITE, GOLD, RED, VIOLET, TEAL, ORANGE, BLUE, LIME = (.42, .36, .86), (.05, .05, .08), (1.15, 1.10, 1.0), (.98, .62, .10), (.88, .10, .07), (.36, .12, .72), (.06, .50, .56), (.98, .36, .05), (.08, .26, .92), (.45, .78, .12)
WALNUT, HONEY, DARK, CARD = (.72, .42, .26), (1.10, .72, .42), (.36, .22, .17), (.86, .58, .34)
class Room(Place):
    def __init__(s): super().__init__(5); s.shapes = []; s.spots = {}; s.arts = []; s.panels = []
    # ---- what stops you
    def solid(s, x, z, hx, hz, y0, y1, turn=0., tag="", tip=0.): s.shapes.append(["b", x, z, hx, hz, turn, y0 - tip, y0 + tip, y1 - tip, y1 + tip, tag])
    def drum(s, x, z, r, y0, y1, tag=""): s.shapes.append(["c", x, z, r, 0, 0, y0, y0, y1, y1, tag])
    def dome(s, x, z, rx, rz, y0, h, turn=0., tag="", p=.5): s.shapes.append(["d", x, z, rx, rz, turn, y0, p, y0 + h, h, tag])
    # ---- what you see. A block whose edges are cut, so they catch the light; tip lifts its +x end and lowers the other
    def block(s, mat, x, z, y0, w, h, d, turn=0., tint=(1, 1, 1), tag=None, tip=0., b=.06, emit=0., grain=0):
        hx = A(w, h, d) / 2; b = min(b, hx.min() * .45); ca, sa = math.cos(turn), math.sin(turn); c = A(x, y0 + h / 2, z)
        def put(P):
            P = np.array(P); n = np.cross(P[1] - P[0], P[2] - P[0])
            if n @ P.mean(0) < 0: P = P[::-1]; n = -n
            k = int(np.abs(n).argmax()); uv = P[:, [2, 1]] if k == 0 else P[:, [0, 2]] if k == 1 else P[:, [0, 1]]; uv = uv[:, ::-1] if grain else uv
            Q = P + 0.; Q[:, 1] += tip * P[:, 0] / hx[0]; s.poly(mat, np.stack([c[0] + Q[:, 0] * ca + Q[:, 2] * sa, c[1] + Q[:, 1], c[2] - Q[:, 0] * sa + Q[:, 2] * ca], 1), uv + A(x * .37 + y0, z * .41), tint, emit)
        for ax in range(3):
            u, v = (ax + 1) % 3, (ax + 2) % 3
            for g in (-1, 1):
                Q = []
                for a, e in ((-1, -1), (1, -1), (1, 1), (-1, 1)): p = np.zeros(3); p[ax] = g * hx[ax]; p[u] = a * (hx[u] - b); p[v] = e * (hx[v] - b); Q.append(p)
                put(Q)
            for gu in (-1, 1):
                for gv in (-1, 1):
                    Q = []
                    for e, q in ((-1, 0), (1, 0), (1, 1), (-1, 1)): p = np.zeros(3); p[ax] = e * (hx[ax] - b); p[u] = gu * (hx[u] - (0 if q == 0 else b)); p[v] = gv * (hx[v] - (b if q == 0 else 0)); Q.append(p)
                    put(Q)
        for gx in (-1, 1):
            for gy in (-1, 1):
                for gz in (-1, 1): put([[gx * hx[0], gy * (hx[1] - b), gz * (hx[2] - b)], [gx * (hx[0] - b), gy * hx[1], gz * (hx[2] - b)], [gx * (hx[0] - b), gy * (hx[1] - b), gz * hx[2]]])
        if tag is not None: s.solid(x, z, hx[0], hx[2], y0, y0 + h, turn, tag, tip)
    def span(s, mat, lo, hi, tint=(1, 1, 1), tag=None, **k): lo, hi = np.minimum(lo, hi).astype(float), np.maximum(lo, hi).astype(float); s.block(mat, (lo[0] + hi[0]) / 2, (lo[2] + hi[2]) / 2, lo[1], *(hi - lo), tint=tint, tag=tag, **k)
    def soft(s, mat, f, lo, hi, step, tint, want, uv=None):       # a soft shape out of a field that is below nought inside
        from skimage.measure import marching_cubes
        g = [np.arange(a - step * 2, b + step * 2.5, step) for a, b in zip(lo, hi)]; p = np.stack(np.meshgrid(*g, indexing="ij"), -1); d = np.concatenate([f(q.reshape(-1, 3)) for q in np.array_split(p, 8)]).reshape(p.shape[:3]); v, t, _, _ = marching_cubes(d, 0.); v = v * step + A(*[a[0] for a in g]); c = v[t]; n = np.cross(c[:, 1] - c[:, 0], c[:, 2] - c[:, 0]); e = .01; m = c.mean(1); out = f(m + n / np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-9) * e) - f(m)
        if np.median(out) < 0: t = t[:, ::-1]
        if want < len(t): v, t = thin_out(v, t, want)
        v = np.asarray(v, float); s.add(mat, v, t, uv(v) if uv else np.stack([v[:, 0] + v[:, 1] * .7, v[:, 2] + v[:, 1] * .7], 1), tint(v) if callable(tint) else tint)
    # ---- pictures, all drawn into one sheet
    def art(s, im, w=None): im = im.convert("RGB"); im = im.resize((w, round(im.height * w / im.width)), Image.LANCZOS) if w else im; s.arts.append(im); return len(s.arts) - 1
    def sheet_of(s, path, size=2048):
        im = Image.new("RGB", (size, size)); s.rect = {}; x = y = row = 0
        for i in sorted(range(len(s.arts)), key=lambda q: -s.arts[q].height):
            a = s.arts[i]; w, h = a.size
            if x + w > size: x = 0; y += row + 4; row = 0
            row = max(row, h); im.paste(a, (x, y)); s.rect[i] = ((x + 1) / size, (y + 1) / size, (x + w - 1) / size, (y + h - 1) / size); x += w + 4
        assert y + row <= size, ("pictures do not fit", y + row); print("sheet", y + row); im.save(path, quality=90)
    def show(s, i, P, emit=0., tint=(1, 1, 1)): P = A(*map(list, P)) if False else np.array(P, float); s.add("signs", P, [[0, 1, 2], [0, 2, 3]], [[i, 0], [i + .5, 0], [i + .5, .5], [i, .5]], tint, emit)      # bottom left, bottom right, top right, top left
    def pin(s, i, face, c, w, h, tilt=0., off=.03, emit=0., rim=None, tint=(1, 1, 1)):     # flat on a wall that looks along face
        n = A(*face); r = np.cross([0, 1, 0], n); ca, sa = math.cos(tilt), math.sin(tilt); a = r * ca + A(0, 1, 0) * sa; b = A(0, 1, 0) * ca - r * sa; c = A(*c) + n * off; P = [c - a * w / 2 - b * h / 2, c + a * w / 2 - b * h / 2, c + a * w / 2 + b * h / 2, c - a * w / 2 + b * h / 2]; s.show(i, P, emit, tint)
        if rim: 
            for u, v, l, t in ((a, b, h, w), (-a, b, h, w), (b, a, w, h), (-b, a, w, h)): q = c + u * (t / 2 + .12); x0 = q - v * (l / 2 + .24) - u * .12; x1 = q + v * (l / 2 + .24) - u * .12; y0 = x0 + u * .24; y1 = x1 + u * .24; F = [x0, x1, y1, y0]; F = np.array(F) + n * .10; F = F if np.cross(F[1] - F[0], F[2] - F[0]) @ n > 0 else F[::-1]; s.poly("wood", F, tint=rim); [s.poly("wood", (lambda G: G if np.cross(G[1] - G[0], G[2] - G[0]) @ o > 0 else G[::-1])(np.array([e0, e1, e1 - n * .13, e0 - n * .13])), tint=rim) for e0, e1, o in ((F[0], F[1], None), (F[2], F[3], None)) for o in [np.cross(e1 - e0, n) * (1 if np.cross(e1 - e0, n) @ ((e0 + e1) / 2 - F.mean(0)) > 0 else -1)]]
    def panel(s, at, to, w, h, col, e): s.panels.append((at, to, w, h, hexc(col), e))
def font(n, z, made={}):
    if n not in made:
        import io; from fontTools.ttLib import TTFont
        f = TTFont(FONTS[n]); f.flavor = None; b = io.BytesIO(); f.save(b); made[n] = b.getvalue()
    import io; return ImageFont.truetype(io.BytesIO(made[n]), z)
def words(w, h, bg, lines, glow=0):       # lines: (text, font, size, colour, x, y)
    im = Image.new("RGB", (w, h), bg); d = ImageDraw.Draw(im)
    if glow:
        g = Image.new("RGB", (w, h)); q = ImageDraw.Draw(g); [q.text((x, y), t, font=font(f, z), fill=c, anchor="mm") for t, f, z, c, x, y in lines]; im = Image.fromarray(np.clip(np.asarray(im).astype(int) + np.asarray(g.filter(ImageFilter.GaussianBlur(glow))) * .9, 0, 255).astype(np.uint8)); d = ImageDraw.Draw(im)
    [d.text((x, y), t, font=font(f, z), fill=c, anchor="mm") for t, f, z, c, x, y in lines]; return im
def city_view():                          # what lies outside: roofs, windows and a big moon
    W, H = 900, 600; r = np.random.default_rng(4); y = np.linspace(0, 1, H)[:, None, None]; a = (np.array([14, 12, 52]) * (1 - y) + np.array([120, 44, 132]) * y ** 2.2 * 1.1).repeat(W, 1); im = Image.fromarray(a.clip(0, 255).astype(np.uint8)); d = ImageDraw.Draw(im); [d.point((int(x), int(q)), (190, 200, 255)) for x, q in r.uniform((0, 0), (W, H * .6), (150, 2))]
    m = Image.new("RGB", (W, H)); ImageDraw.Draw(m).ellipse([600, 50, 760, 210], fill=(150, 160, 230)); im = Image.fromarray(np.clip(np.asarray(im).astype(int) + np.asarray(m.filter(ImageFilter.GaussianBlur(46))), 0, 255).astype(np.uint8)); d = ImageDraw.Draw(im); d.ellipse([610, 60, 750, 200], fill=(236, 240, 255)); [d.ellipse([x - q, z - q, x + q, z + q], fill=(208, 214, 240)) for x, z, q in ((655, 105, 15), (700, 150, 20), (665, 165, 9), (712, 98, 8))]
    for k, (col, lo, hi, lit) in enumerate((((44, 24, 86), 250, 400, .10), ((26, 16, 58), 330, 470, .26), ((12, 9, 30), 420, 540, .38))):
        x = -20
        while x < W:
            w = int(r.integers(46, 120)); t = int(r.integers(lo, hi)); d.rectangle([x, t, x + w, H], fill=col)
            if r.random() < .3: d.rectangle([x + w // 2 - 1, t - 34, x + w // 2 + 1, t], fill=col)
            for wx in range(x + 8, x + w - 10, 15):
                for wy in range(t + 10, H, 20):
                    if r.random() < lit: d.rectangle([wx, wy, wx + 7, wy + 10], fill=[(255, 196, 92), (255, 150, 60), (120, 220, 255), (255, 110, 170)][r.choice(4, p=[.55, .2, .15, .1])])
            x += w + int(r.integers(0, 10))
    d.rectangle([110, 300, 262, 352], fill=(16, 6, 24)); d.text((186, 326), "OPEN LATE", font=font("bangers", 40), fill=(255, 92, 150), anchor="mm"); return im
def box_side(w, h, seed, tag=None, col=None, bg=(198, 140, 84), door=True):       # a cardboard house: windows in felt pen, a tag in spray
    r = np.random.default_rng(seed); im = Image.new("RGB", (w, h), bg); d = ImageDraw.Draw(im)
    for y in range(0, h, 3): d.line([0, y, w, y], fill=tuple(int(c * r.uniform(.96, 1.03)) for c in bg))
    nx = max(2, w // 62); ny = max(1, (h - 50) // 66)
    for i in range(nx):
        for j in range(ny):
            x = 18 + i * (w - 36) / nx; y = 16 + j * 66; k = (w - 36) / nx - 14; f = [(255, 200, 70), (30, 30, 46), (30, 30, 46), (90, 210, 235), (30, 30, 46)][r.integers(5)]; d.rectangle([x, y, x + k, y + 42], fill=f, outline=(26, 18, 22), width=4); d.line([x + k / 2, y, x + k / 2, y + 42], fill=(26, 18, 22), width=3)
    if door: d.rectangle([w // 2 - 20, h - 52, w // 2 + 20, h], fill=(120, 30, 40), outline=(26, 18, 22), width=4)
    if tag:
        z = h
        while font("permanent-marker", z).getlength(tag) > w * .9 or z > h * .5: z -= 3
        g = Image.new("L", (w, h)); ImageDraw.Draw(g).text((w / 2, h * .52), tag, font=font("permanent-marker", z), fill=255, anchor="mm"); g = g.rotate(6, Image.BICUBIC); im.paste((20, 14, 24), mask=g.filter(ImageFilter.MaxFilter(9))); im.paste(col, mask=g)
    return im
def rug_map():
    N = 760; im = Image.new("RGB", (N, N), (40, 26, 92)); d = ImageDraw.Draw(im); c = N / 2; r = np.random.default_rng(2)
    for i in range(7):
        for j in range(7):
            x, y = 30 + i * 102, 30 + j * 102; q = [(58, 36, 128), (24, 110, 120), (200, 62, 40), (58, 36, 128), (226, 140, 26), (34, 24, 78)][r.integers(6)]; d.rounded_rectangle([x, y, x + 78, y + 78], 14, fill=q)
            if r.random() < .4: d.ellipse([x + 20, y + 20, x + 58, y + 58], fill=tuple(int(v * .7) for v in q))
    for k in range(8): p = 18 + k * 102; [d.line([p + 1, y, p + 1, y + 12], fill=(240, 220, 160), width=3) for y in range(0, N, 30)]; [d.line([x, p + 1, x + 12, p + 1], fill=(240, 220, 160), width=3) for x in range(0, N, 30)]
    d.ellipse([c - 160, c - 160, c + 160, c + 160], fill=(24, 16, 58), outline=(255, 190, 42), width=10); d.text((c, c - 26), "THE", font=font("bangers", 70), fill=(255, 190, 42), anchor="mm"); d.text((c, c + 46), "BLOCK", font=font("bangers", 104), fill=(255, 246, 226), anchor="mm"); d.ellipse([6, 6, N - 6, N - 6], outline=(255, 190, 42), width=16); return im
def quilt_art():                          # squares sewn together, somebody took their time
    N = 9; M = 17; k = 44; im = Image.new("RGB", (N * k, M * k)); d = ImageDraw.Draw(im); r = np.random.default_rng(21); C = [(104, 34, 190), (238, 150, 28), (24, 22, 74), (196, 34, 52), (16, 118, 128), (240, 226, 200), (58, 40, 140)]
    for j in range(M):
        for i in range(N):
            a_, b_ = r.choice(len(C), 2, replace=False); x, y = i * k, j * k; d.rectangle([x, y, x + k, y + k], fill=C[a_]); q = r.integers(5)
            if q == 0: d.polygon([(x, y), (x + k, y), (x, y + k)], fill=C[b_])
            elif q == 1: d.ellipse([x + 9, y + 9, x + k - 9, y + k - 9], fill=C[b_])
            elif q == 2: d.polygon([(x + k / 2 + 17 * (1 if n % 2 == 0 else .42) * math.sin(n * math.pi / 5), y + k / 2 - 17 * (1 if n % 2 == 0 else .42) * math.cos(n * math.pi / 5)) for n in range(10)], fill=C[b_])
            elif q == 3: [d.rectangle([x, y + n * 15, x + k, y + n * 15 + 7], fill=C[b_]) for n in range(3)]
    for i in range(N + 1): [d.line([i * k, y, i * k, y + 5], fill=(250, 240, 220), width=2) for y in range(0, M * k, 10)]
    for j in range(M + 1): [d.line([x, j * k, x + 5, j * k], fill=(250, 240, 220), width=2) for x in range(0, N * k, 10)]
    return im
def comic(title, bg, fg, who=None, sub="NO. 1"):
    W, H = 260, 340; im = Image.new("RGB", (W, H), bg); d = ImageDraw.Draw(im)
    for i in range(18): a = i * math.tau / 18; d.polygon([(W / 2, H * .6), (W / 2 + 500 * math.cos(a), H * .6 + 500 * math.sin(a)), (W / 2 + 500 * math.cos(a + .17), H * .6 + 500 * math.sin(a + .17))], fill=tuple(min(255, int(v * 1.25 + 14)) for v in bg))
    if who and os.path.exists(who): k = Image.open(who).convert("RGBA"); k = k.crop(k.getbbox()); k.thumbnail((250, 250)); im.paste(k, ((W - k.width) // 2, H - k.height + 6), k)
    z = 120
    while font("bangers", z).getlength(title) > W - 24: z -= 2
    d.text((W / 2 + 3, 50 + 4), title, font=font("bangers", z), fill=(10, 8, 20), anchor="mm"); d.text((W / 2, 50), title, font=font("bangers", z), fill=fg, anchor="mm"); d.text((W - 14, H - 14), sub, font=font("bangers", 24), fill=(255, 255, 255), anchor="rs"); return im
def crayon():                             # drawn by whoever sleeps here
    W, H = 300, 230; im = Image.new("RGB", (W, H), (244, 238, 222)); d = ImageDraw.Draw(im); r = np.random.default_rng(8)
    def wob(P, c, w=6): P = [(x + r.normal() * 1.6, y + r.normal() * 1.6) for x, y in P]; d.line(P, fill=c, width=w, joint="curve")
    wob([(20, 190), (100, 186), (180, 193), (284, 188)], (60, 150, 70), 9); [wob([(110 + 34 * q * math.cos(a), 90 + 34 * math.sin(a)) for a in np.linspace(0, 5.6, 20)], (240, 180, 30), 10) for q in (1,)]; [wob([(190 + 30 * math.cos(a), 90 + 32 * math.sin(a)) for a in np.linspace(0, 5.6, 20)], (240, 180, 30), 10)]; wob([(118 + 34 * math.cos(a), 98 + 40 * math.sin(a)) if False else (150 + 36 * math.cos(a), 104 + 42 * math.sin(a)) for a in np.linspace(0, 6.4, 26)], (190, 120, 70), 8); d.ellipse([132, 88, 144, 104], fill=(20, 20, 30)); d.ellipse([158, 88, 170, 104], fill=(20, 20, 30)); wob([(134, 122), (150, 132), (168, 120)], (200, 40, 40), 5); wob([(130, 150), (128, 186), (172, 186), (170, 150), (130, 150)], (120, 40, 200), 9); d.text((150, 28), "MY GUY", font=font("permanent-marker", 34), fill=(40, 60, 200), anchor="mm"); return im
def clock_face(): return words(260, 110, (10, 6, 10), [("3:17", "bangers", 104, (255, 60, 30), 130, 56)], 7)
X, Z, H = 20.0, 16.0, 27.0
TRACK = [(-14.5, 9.6), (6.6, 9.6), "c", (9.6, 6.6), (9.6, -1.1), "c", (6.6, -4.1), (-14.5, -4.1), "c", (-17.5, -1.1), (-17.5, 6.6), "c", (-14.5, 9.6)]
def track():                              # the middle of the railway, points close together
    C = {(6.6, 9.6): (6.6, 6.6, 90, 0), (9.6, -1.1): (6.6, -1.1, 0, -90), (-14.5, -4.1): (-14.5, -1.1, -90, -180), (-17.5, 6.6): (-14.5, 6.6, 180, 90)}; out = []; q = [p for p in TRACK if p != "c"]
    for a, b in zip(q[:-1], q[1:]):
        if a in C: cx, cz, u, v = C[a]; out += [(cx + 3 * math.cos(math.radians(w)), cz + 3 * math.sin(math.radians(w))) for w in np.linspace(u, v, 9)[:-1]]
        else: n = max(2, int(math.dist(a, b) / .8)); out += [(a[0] + (b[0] - a[0]) * g, a[1] + (b[1] - a[1]) * g) for g in np.linspace(0, 1, n + 1)[:-1]]
    return out
CABLE = [(12.0, 23.0, -14.9), (-10.6, 14.0, 14.9)]; SAG = 1.9
def cable(): g = np.linspace(0, 1, 40)[:, None]; P = A(*CABLE[0]) + (A(*CABLE[1]) - A(*CABLE[0])) * g; P[:, 1] -= SAG * 4 * (g * (1 - g))[:, 0]; return P
def books(s, x0, x1, y, z, h, r, axis="x", depth=1.6, full=.93):       # spines in a row; axis: which way the row runs, the backs look along the other one
    a = x0
    while a < x1 - .3:
        w = r.uniform(.28, .62); k = h * r.uniform(.70, .97); c = np.array([VIOLET, RED, TEAL, GOLD, BLUE, INK, ORANGE, WHITE, (.62, .08, .30)][r.integers(9)]) * r.uniform(.8, 1.1)
        if a + w > x1: break
        if r.random() < full:
            if axis == "x": s.block("paper", a + w / 2, z, y, w - .03, k, depth, tint=c, b=.05)
            else: s.block("paper", z, a + w / 2, y, depth, k, w - .03, tint=c, b=.05); e = z - depth / 2 - .012; [s.poly("paint", [[e, y + k * q, a + .02], [e, y + k * q, a + w - .05], [e, y + k * q + .10, a + w - .05], [e, y + k * q + .10, a + .02]][::-1] if False else [[e, y + k * q, a + .02], [e, y + k * q, a + w - .05], [e, y + k * q + .10, a + w - .05], [e, y + k * q + .10, a + .02]], tint=GOLD) for q in (.16, .78)]
        a += w
def shoe(s, x, z, turn, main, trim, g):   # a high-top as big as a car
    ca, sa = math.cos(turn), math.sin(turn); w = lambda p: np.stack([(p[:, 0] - x) * ca - (p[:, 2] - z) * sa, p[:, 1], (p[:, 0] - x) * sa + (p[:, 2] - z) * ca], 1)      # into its own middle, toe to +z
    sole = lambda q: melt(egg((0, .28, 1.15), (.98, 9, 1.25))(q), egg((0, .28, -1.25), (.84, 9, 1.05))(q), .55); lim = lambda q, a, b: np.maximum(sole(q), np.abs(q[:, 1] - (a + b) / 2) - (b - a) / 2)
    R = 2.9; lo, hi = A(x - R, 0, z - R), A(x + R, 3.4, z + R)
    s.soft("paint", lambda p: lim(w(p), .0, .52) - .03, lo, A(x + R, .7, z + R), .085, WHITE, 900); s.soft("paint", lambda p: lim(w(p), .20, .32) - .055, lo, A(x + R, .7, z + R), .085, trim, 600)
    def up(p):
        q = w(p); a = melt(egg((0, .62, 1.1), (.90, .86, 1.20))(q), brick((0, 1.0, -1.15), (.70, 1.0, .85), .35)(q), .5); a = melt(a, brick((0, 2.1, -1.35), (.58, .80, .62), .30)(q), .4); inn = brick((0, 2.7, -1.28), (.42, 1.0, .46), .2)(q); return np.maximum(np.maximum(a, -inn), .45 - q[:, 1])
    def col(v): q = w(v); toe = np.clip((q[:, 2] - 1.45) * 6, 0, 1)[:, None]; heel = np.clip((-1.72 - q[:, 2]) * 8, 0, 1)[:, None]; top = np.clip((q[:, 1] - 2.62) * 10, 0, 1)[:, None]; c = np.tile(A(*main), (len(v), 1)); return (c * (1 - toe) + A(*WHITE) * toe) * (1 - np.maximum(heel, top)) + A(*trim) * np.maximum(heel, top)
    s.soft("cloth", up, lo, hi, .085, col, 3600)
    put = lambda q: [x + q[0] * ca + q[2] * sa, q[1], z - q[0] * sa + q[2] * ca]
    for i in range(5): y = 1.30 + i * .27; zz = .62 - i * .24; s.tube("paint", [put((-.52, y - .06, zz + .02)), put((-.2, y + .14, zz + .05)), put((.2, y + .14, zz + .05)), put((.52, y - .06, zz + .02))], .075, 6, tint=trim if g else WHITE)
    c = put((0, 0, 1.05)); s.solid(c[0], c[2], .82, 1.05, 0, 1.38, turn, "shoe"); c = put((0, 0, -.2)); s.solid(c[0], c[2], .66, .45, 0, 1.95, turn, "shoe"); c = put((0, 0, -1.3)); s.solid(c[0], c[2], .66, .72, 0, 2.75, turn, "shoe")
def bedroom():
    s = Room(); r = np.random.default_rng(12); s.bound = [-X, Z, X, -Z]; s.ys = (.6, 2.4, 5.0, 8.0, 11.0, 15.0, 20.0, 25.0)
    knox = os.environ.get("KNOX", ""); AR = s.art; a = {}
    a["view"] = AR(city_view(), 760); a["rug"] = AR(rug_map(), 640); shop = lambda n: Image.open(f"{APP}/{n}"); a["tv"] = AR(ImageEnhance.Contrast(shop("shop/wheelies_1.jpg").crop((60, 0, 900, 600))).enhance(1.1), 460)
    for n in ("wheelies", "clash", "hoops", "redline", "recoil"): a[n] = AR(shop(f"cover_{n}.jpg"), 250)
    a["comic1"] = AR(comic("KNOX", (110, 26, 190), (255, 196, 40), knox), 230); a["comic2"] = AR(comic("BAD CROCS", (12, 120, 128), (255, 246, 220), None, "NO. 7"), 200); a["comic3"] = AR(comic("ZOOM!", (214, 44, 24), (255, 214, 60), None, "NO. 3"), 200)
    a["quilt"] = AR(quilt_art()); a["neon"] = AR(words(620, 170, (7, 5, 14), [("THE BLOCK", "bangers", 150, (255, 64, 168), 310, 88)], 12)); a["clock"] = AR(clock_face()); a["crayon"] = AR(crayon(), 260); a["kicks"] = AR(words(320, 150, (28, 16, 60), [("KICKS", "bangers", 104, (255, 190, 42), 160, 62), ("SIZE 6", "bangers", 34, (255, 250, 235), 160, 124)]))
    a["b1"] = AR(box_side(250, 200, 1, "KNOX", (150, 60, 255))); a["b2"] = AR(box_side(230, 330, 2, "SLICK", (40, 220, 220))); a["b3"] = AR(box_side(210, 250, 3, "NOVA", (255, 120, 40))); a["b4"] = AR(box_side(280, 130, 4, "DELLA'S", (255, 70, 130), door=False)); a["b5"] = AR(box_side(170, 400, 5, None)); a["cereal"] = AR(comic("CRUNCH", (250, 150, 20), (255, 250, 230), None, "FREE TOY INSIDE"), 200)
    a["pad"] = AR(words(260, 330, (244, 240, 226), [("TO DO", "permanent-marker", 50, (30, 40, 160), 130, 44), ("1. homework", "permanent-marker", 28, (30, 30, 40), 126, 110), ("2. beat Slick", "permanent-marker", 28, (30, 30, 40), 126, 160), ("3. clean room", "permanent-marker", 28, (30, 30, 40), 126, 210), ("(later)", "permanent-marker", 26, (200, 40, 40), 126, 262)]), 200)
    # ---- the shell: wide boards, deep blue walls with a stripe, a white skirting
    for i in range(17):
        z0 = -Z + i * 2 * Z / 17; z1 = z0 + 2 * Z / 17; x = -X - r.uniform(0, 9)
        while x < X:
            l = r.uniform(9, 15); a0, a1 = max(-X, x), min(X, x + l); c = np.array((1.05, .62, .40)) * r.uniform(.78, 1.08); g = .035
            if a1 - a0 > .2: o = r.uniform(0, 9); s.poly("floor", [[a0 + g, 0, z1 - g], [a1 - g, 0, z1 - g], [a1 - g, 0, z0 + g], [a0 + g, 0, z0 + g]], [[0, o], [0, o + a1 - a0], [2, o + a1 - a0], [2, o]], tint=c)
            x += l
    s.poly("black", [[-X, -.03, Z], [X, -.03, Z], [X, -.03, -Z], [-X, -.03, -Z]])
    W = [([-X, 0, -Z], [X, 0, -Z], A(0, 0, 1)), ([X, 0, -Z], [X, 0, Z], A(-1, 0, 0)), ([X, 0, Z], [-X, 0, Z], A(0, 0, -1)), ([-X, 0, Z], [-X, 0, -Z], A(1, 0, 0))]
    for p, q, n in W:
        p, q = A(*p), A(*q); L = np.linalg.norm(q - p); u = lambda y0, y1: [[0, y0], [L, y0], [L, y1], [0, y1]]
        for y0, y1, t in ((0, 8.2, (.34, .20, .70)), (8.2, 8.9, (1.0, .60, .10)), (8.9, H, NIGHT)): s.poly("wall", [p + [0, y0, 0], q + [0, y0, 0], q + [0, y1, 0], p + [0, y1, 0]], u(y0, y1), tint=t)
        d = (q - p) / L; m = (p + q) / 2 + n * .12; s.block("paint", m[0], m[2], 0, abs(d[0]) * L + .24 * abs(n[0]), 1.15, abs(d[2]) * L + .24 * abs(n[2]), tint=(.96, .92, .90))
    s.poly("wall", [[-X, H, -Z], [X, H, -Z], [X, H, Z], [-X, H, Z]], tint=(.46, .40, .80))
    for i in range(46):                   # stars that glow a little in the dark
        x, z = r.uniform(-18, 18), r.uniform(-14, 14); k = r.uniform(.12, .34); w = [[x + k * (1 if j % 2 == 0 else .42) * math.sin(j * math.pi / 5), H - .02, z + k * (1 if j % 2 == 0 else .42) * math.cos(j * math.pi / 5)] for j in range(10)]; c = [x, H - .02, z]; [s.poly("glow", [c, w[(j + 1) % 10], w[j]] if False else [c, w[j], w[(j + 1) % 10]][::-1], tint=(.55, .95, .35), emit=.55) for j in range(10)]
    # ---- the window and what hangs beside it
    s.show(a["view"], [[-7, 13.4, -Z + .02], [7, 13.4, -Z + .02], [7, 23, -Z + .02], [-7, 23, -Z + .02]], emit=.62)
    for x in (-7.2, 7.2): s.span("paint", [x - .25, 13.2, -Z], [x + .25, 23.3, -Z + .5], tint=(.94, .90, .92))
    for y in (13.2, 18.2, 23.1): s.span("paint", [-7.4, y, -Z], [7.4, y + (.4 if y > 14 else .3), -Z + (.5 if y != 18.2 else .32)], tint=(.94, .90, .92))
    s.span("paint", [-.16, 13.4, -Z], [.16, 23.1, -Z + .32], tint=(.94, .90, .92)); s.span("paint", [-8, 12.7, -Z], [8, 13.2, -14.3], tint=(.98, .94, .95), tag="wood", b=.12)
    s.block("wood", 0, -15.3, 23.4, 26, .4, .62, tint=HONEY, tag="wood", b=.14); [s.lathe("gold", [x, 23.6, -15.3], [[0, -.5], [.42, -.3], [.5, 0], [.42, .3], [0, .5]], 14, axis="x") for x in (-13, 13)]
    def curtain(x0, x1, low, seed):
        n = 34; m = 12; g = np.linspace(0, 1, n + 1); V = []; T = []
        for j in range(m + 1):
            y = 23.35 + (low - 23.35) * j / m
            for i, u in enumerate(g): f = math.sin(u * math.tau * 5 + seed + .5 * math.sin(j * .5)); V.append([x0 + (x1 - x0) * u + .10 * math.sin(j * .7 + seed) * (j / m), y, -15.28 + .20 * f * (.6 + .4 * j / m)]); T.append(np.array((.62, .10, .16)) * (1.0 + .10 * f))
        F = [q for j in range(m) for i in range(n) for q in ([j * (n + 1) + i, (j + 1) * (n + 1) + i, (j + 1) * (n + 1) + i + 1], [j * (n + 1) + i, (j + 1) * (n + 1) + i + 1, j * (n + 1) + i + 1])]; s.add("cloth", V, F, [[p[0], p[1]] for p in V], T); V2 = np.array(V) - [0, 0, .07]; s.add("cloth", V2, np.array(F)[:, ::-1], V2[:, :2], T)
    curtain(-10.9, -7.0, 9.0, 0.); curtain(7.0, 10.9, .5, 1.7); s.spots["climbs"] = [[7.3, -15.0, 10.6, -15.0, .5, 23.4, 0, 1]]; s.solid(8.95, -15.45, 1.75, .45, .5, 23.4, 0, "curtain"); s.solid(-8.95, -15.45, 1.75, .45, 9.0, 23.4, 0, "curtain")
    # ---- the desk: drawers that stand open make stairs
    s.span("wood", [-9, 8.25, -Z], [7, 8.8, -8], tint=HONEY, tag="wood", b=.14); s.span("wood", [-8.8, 0, -Z], [-4.6, 8.25, -8.3], tint=(.98, .60, .34), tag="wood"); s.span("wood", [6.3, 0, -Z], [6.9, 8.25, -8.3], tint=(.98, .60, .34), tag="wood"); s.span("wood", [-4.6, 3.0, -Z], [6.3, 8.25, -15.7], tint=(.80, .48, .28), tag="wood")
    def drawer(y0, y1, far, x0=-8.55, x1=-4.85, back=-8.3, stuff=VIOLET, tint=HONEY):
        s.span("wood", [x0 - .1, y0, far - .3], [x1 + .1, y1, far], tint=tint); s.span("wood", [x0, y0 + .1, back], [x0 + .2, y1 - .25, far - .3], tint=tint); s.span("wood", [x1 - .2, y0 + .1, back], [x1, y1 - .25, far - .3], tint=tint); s.span("cloth", [x0 + .2, y0 + .1, back], [x1 - .2, y1 - .32, far - .3], tint=stuff, b=.2); s.lathe("gold", [(x0 + x1) / 2, (y0 + y1) / 2, far], [[.16, 0], [.12, .12], [.30, .22], [.24, .36], [0, .40]], 14, axis="z"); s.solid((x0 + x1) / 2, (back + far) / 2, (x1 - x0) / 2 + .1, (far - back) / 2, y0, y1, 0, "wood")
    drawer(.35, 2.6, -5.3, stuff=(.40, .14, .80)); drawer(2.95, 5.2, -6.5, stuff=TEAL); drawer(5.55, 7.75, -7.35, stuff=(.9, .3, .1))
    s.lathe("gloss", [-6.4, 8.8, -13.6], [[1.25, 0], [1.25, .22], [1.0, .42], [.3, .55], [.2, .8]], 28, tint=(.92, .16, .08)); s.drum(-6.4, -13.6, 1.2, 8.8, 9.2, "metal"); s.tube("gold", [[-6.4, 9.5, -13.6], [-6.9, 12.0, -14.2], [-6.6, 13.2, -13.9], [-5.6, 14.3, -12.9]], .13, 8); s.lathe("gloss", [-6.9, 12.0, -14.2], [[0, -.3], [.3, 0], [0, .3]], 12, tint=RED)
    s.lathe("gloss", [-5.4, 13.0, -12.7], [[1.75, 0], [1.70, .10], [1.1, 1.15], [.55, 1.6], [.4, 1.9], [0, 1.95]], 30, tint=(.92, .16, .08)); s.lathe("paint", [-5.4, 13.0, -12.7], [[.3, 1.5], [1.05, 1.08], [1.66, .06], [1.75, 0]], 30, tint=(1.3, 1.2, 1.0)); s.lathe("glow", [-5.4, 13.0, -12.7], [[0, .1], [.42, .25], [.5, .6], [.25, 1.1]], 16, tint=hexc("ffd79a"), emit=2.6); s.light([-5.4, 12.8, -12.7], hexc("ffb765"), 1250, .4)
    y = 8.8
    for w, h, d, t, c in ((3.6, .52, 2.7, .12, VIOLET), (3.3, .44, 2.5, -.16, GOLD), (3.5, .56, 2.6, .30, RED), (3.0, .48, 2.3, -.05, TEAL)): s.block("paper", -1.7, -13.6, y, w, h, d, t, c, "book", b=.05); s.block("paper", -1.7 + .06 * math.cos(t), -13.6, y + .07, w - .02, h - .14, d + .04, t, (1.1, 1.0, .85), b=.02); y += h
    # the box that plays the song
    bx, bz = 3.5, -13.4; s.block("gloss", bx, bz, 8.8, 5.4, 2.9, 1.5, 0, (.10, .09, .14), "metal", b=.16); s.span("gold", [bx - 2.5, 11.0, bz + .74], [bx + 2.5, 11.4, bz + .80]); [s.lathe("steel", [bx + q * 1.75, 10.0, bz + .75], [[.82, 0], [.82, .06], [.70, .07]], 24, axis="z") or s.lathe("black", [bx + q * 1.75, 10.0, bz + .76], [[.70, .05], [.45, -.04], [.22, .0], [0, .06]], 24, axis="z", tint=(2, 2, 2)) for q in (-1, 1)]
    s.span("gloss", [bx - .75, 9.3, bz + .74], [bx + .75, 10.5, bz + .80], tint=(.40, .12, .76)); [s.lathe("paint", [bx + q * .33, 9.95, bz + .80], [[.2, 0], [.2, .03], [.07, .03], [.07, .0]], 14, axis="z", tint=WHITE) for q in (-1, 1)]; [s.span("glow", [bx - .7 + i * .2, 10.62, bz + .74], [bx - .56 + i * .2, 10.62 + [.1, .22, .3, .18, .28, .12, .2][i], bz + .79], tint=(.2, .95, .55), emit=1.4) for i in range(7)]; s.tube("steel", [[bx - 2.3, 11.6, bz], [bx - 2.3, 12.3, bz], [bx + 2.3, 12.3, bz], [bx + 2.3, 11.6, bz]], .09, 8)
    s.lathe("gloss", [5.7, 8.8, -10.0], [[.75, 0], [.80, .1], [.80, 1.75], [.72, 1.75], [.72, .3], [0, .3]], 22, tint=TEAL); s.drum(5.7, -10.0, .8, 8.8, 10.55, "metal")
    for i, c in enumerate((GOLD, RED, LIME, BLUE, ORANGE)): q = i * 1.3; dx, dz = .3 * math.cos(q), .3 * math.sin(q); s.tube("paint", [[5.7 + dx, 9.2, -10 + dz], [5.7 + dx * 2.3, 11.6 + .3 * (i % 3), -10 + dz * 2.3]], .13, 6, tint=c); p = A(5.7 + dx * 2.3, 11.6 + .3 * (i % 3), -10 + dz * 2.3); s.lathe("paint", p, [[.13, 0], [.02, .36], [0, .36]], 6, tint=(.9, .7, .5))
    for x, z, c in ((.1, -10.6, (.54, .10, .92)), (1.15, -10.0, ORANGE)): s.lathe("gloss", [x, 8.8, z], [[.44, 0], [.46, .06], [.46, 1.7], [.40, 1.86], [.24, 1.96], [.24, 2.1], [.16, 2.12], [.16, 2.36], [0, 2.38]], 20, tint=c); s.lathe("steel", [x, 8.8, z], [[.475, .0], [.475, .1]], 20); s.drum(x, z, .46, 8.8, 10.8, "metal")
    s.block("paper", -3.3, -10.2, 8.8, 3.2, .10, 4.1, .35, (1.05, 1.0, .9)); ca, sa = math.cos(.35), math.sin(.35); f = lambda u, v: [-3.3 + u * ca + v * sa, 8.91, -10.2 - u * sa + v * ca]; s.show(a["pad"], [f(-1.5, 2), f(1.5, 2), f(1.5, -2), f(-1.5, -2)]); s.tube("paint", [f(1.9, 1.6), f(1.2, -1.2)], .11, 6, tint=GOLD) if False else s.tube("paint", [np.array(f(2.0, 1.6)) + [0, .1, 0], np.array(f(1.9, -1.2)) + [0, .1, 0]], .12, 6, tint=GOLD)
    # the race track off the desk, down to the rug
    n = 24; x0 = 3.4; P = []
    def lane_(z): g = np.clip((z + 8.) / 12., 0, 1); return 8.82 * (1 - g) ** 1.0 + .10
    top, end = (8.95, -8.0), (.22, 4.2); L = end[1] - top[1]; s.block("gloss", x0, (top[1] + end[1]) / 2, (top[0] + end[0]) / 2 - .3, L, .24, 2.1, -math.pi / 2, (.06, .30, 1.0), "slide", tip=-(top[0] - end[0]) / 2, b=.05)
    for q in (-1, 1): s.block("gloss", x0 + q * 1.0, (top[1] + end[1]) / 2, (top[0] + end[0]) / 2 - .18, L, .34, .14, -math.pi / 2, (1.0, .42, .05), tip=-(top[0] - end[0]) / 2, b=.04)
    for i in range(9): g = (i + .5) / 9; s.block("paint", x0, top[1] + L * g, top[0] + (end[0] - top[0]) * g - .30, .5, .245, .12, -math.pi / 2, WHITE, tip=-(top[0] - end[0]) / 2 * .5 / L, b=.02)
    for z in (-4.9, -.6): g = (z - top[1]) / L; h = top[0] + (end[0] - top[0]) * g - .32; [s.span("gloss", [x0 + q * .8 - .14, 0, z - .14], [x0 + q * .8 + .14, h, z + .14], tint=(1.0, .42, .05), tag="metal") for q in (-1, 1)]; s.span("gloss", [x0 - .8, h * .5, z - .1], [x0 + .8, h * .5 + .22, z + .1], tint=(1.0, .42, .05))
    # ---- books: shelves like stairs for a giant
    fr = [14.2, 15.5, 16.8, 18.1]; Y = [0, 4.2, 8.4, 12.6, 16.8]
    for i in range(4):
        x, y0, y1 = fr[i], Y[i], Y[i + 1]; s.solid((x + X) / 2, -9.8, (X - x) / 2, 5.5, y0, y1, 0, "wood"); s.span("wood", [x, y1 - .32, -15.3], [X, y1, -4.3], tint=WALNUT, b=.08); s.span("wood", [x + .05, y0, -15.3], [X, y1 - .3, -15.0], tint=WALNUT); s.span("wood", [x + .05, y0, -4.6], [X, y1 - .3, -4.3], tint=WALNUT); s.span("wood", [x + .05, y0, -9.95], [X, y1 - .3, -9.65], tint=WALNUT); s.poly("wood", [[x + 1.5, y0, -15.2], [x + 1.5, y0, -4.4], [x + 1.5, y1, -4.4], [x + 1.5, y1, -15.2]][::-1], tint=(.26, .15, .10))
        if i == 0: s.span("wood", [x + .1, 0, -15.2], [X, .4, -4.4], tint=WALNUT)
        for z0, z1 in ((-14.95, -10.0), (-9.6, -4.65)): books(s, z0, z1, y0 + (.4 if i == 0 else 0), x + .95, y1 - y0 - (.85 if i == 0 else .45), r, "z", 1.5)
    def stack(x, z, y, n, k=1.):
        for i in range(n): w, d = 1.05 * k, 1.7 * k; c = [VIOLET, GOLD, RED, TEAL, WHITE, BLUE][r.integers(6)]; t = r.uniform(-.10, .10); s.block("paper", x, z, y, w, .55, d, t, c, "book", b=.05); y += .55
        return y
    stack(14.9, -13.2, 4.2, 3); stack(16.15, -6.6, 8.4, 3); stack(17.45, -13.0, 12.6, 3)
    def cube(x, z, h, t, c, y=0.): s.block("gloss", x, z, y, h, h, h, t, c, "block", b=.10); [s.block("paint", x, z, y + h * .16, h * .68 if q else h + .02, h * .68, h + .02 if q else h * .68, t, WHITE, b=.01) for q in (0, 1)]; [s.block("gloss", x, z, y + h * .30, h * .40 if q else h + .05, h * .40, h + .05 if q else h * .40, t, c, b=.01) for q in (0, 1)]
    cube(12.9, -11.4, 1.7, .3, RED); cube(12.6, -13.6, 1.7, -.2, TEAL); cube(12.85, -12.5, 1.7, .1, GOLD, 1.7)
    # ---- the big speaker on its back: it throws you
    cx, cz = 16.4, -1.1; s.block("wood", cx, cz, 0, 4.3, 3.4, 4.3, 0, (.36, .26, .46), "wood", b=.18, tip=0); s.lathe("steel", [cx, 3.4, cz], [[1.95, 0], [1.95, .10], [1.74, .12], [1.70, .02]], 34); [s.lathe("gold", [cx + 1.82 * math.cos(q), 3.5, cz + 1.82 * math.sin(q)], [[.09, 0], [.06, .05], [0, .05]], 8) for q in np.arange(8) * math.pi / 4]; [s.lathe("steel", [cx + x * 2.05, y, cz + z * 2.05], [[0, -.3], [.3, -.15], [.3, .15], [0, .3]], 8) for x in (-1, 1) for z in (-1, 1) for y in (.25, 3.2)]; s.drum(cx, cz, 1.7, 3.0, 3.42, "bass"); s.spots["bass"] = [cx, 3.42, cz, 1.7]
    cube(13.2, .2, 1.5, .4, LIME)
    # ---- the chest of drawers with the record player on it
    s.span("wood", [14.4, .5, 2.2], [X, 9.4, 13.4], tint=(.30, .16, .52), tag="wood", b=.12); s.solid(17.2, 7.8, 2.8, 5.6, 0, .6, 0, "wood"); [s.span("wood", [14.6, 0, z - .3], [15.2, .6, z + .3], tint=DARK) for z in (2.8, 12.8)]; s.span("wood", [14.2, 9.1, 2.0], [X, 9.4, 13.6], tint=HONEY, b=.1)
    for z0, z1 in ((2.5, 7.6), (7.9, 13.1)):
        for y0, y1, far in ((.9, 3.0, 11.9), (3.3, 5.6, 12.75), (5.9, 8.7, 13.5)):
            open_ = z0 < 5; f = far if open_ else 14.3; s.span("wood", [f, y0, z0], [f + .28, y1, z1], tint=(.44, .22, .74), b=.08); [s.lathe("gold", [f, (y0 + y1) / 2, z], [[.13, 0], [.10, -.1], [.24, -.2], [.18, -.32], [0, -.35]], 12, axis="x") for z in (z0 + 1.2, z1 - 1.2)]
            if open_: s.span("wood", [f + .28, y0 + .1, z0 + .15], [14.4, y1 - .2, z0 + .32], tint=(.44, .22, .74)); s.span("wood", [f + .28, y0 + .1, z1 - .32], [14.4, y1 - .2, z1 - .15], tint=(.44, .22, .74)); s.span("cloth", [f + .28, y0 + .1, z0 + .32], [14.4, y1 - .28, z1 - .32], tint=[ORANGE, WHITE, TEAL][[.9, 3.3, 5.9].index(y0)], b=.22); s.solid((f + 14.4) / 2, (z0 + z1) / 2, (14.4 - f) / 2, (z1 - z0) / 2, y0, y1, 0, "wood")
    s.span("wood", [14.8, 9.4, 3.0], [19.8, 10.3, 8.8], tint=(.66, .36, .20), tag="wood", b=.14); s.spots["platter"] = [17.0, 10.42, 5.7, 2.2]; s.lathe("steel", [17.0, 10.3, 5.7], [[2.32, 0], [2.32, .04], [2.2, .05]], 40); s.spots["arm"] = [19.2, 10.3, 8.0]; s.lathe("steel", [19.2, 10.3, 8.0], [[.42, 0], [.42, .25], [.2, .35], [.2, .7], [0, .7]], 18); s.solid(19.2, 8.0, .3, .3, 10.3, 11.0, 0, "metal"); s.lathe("gloss", [15.4, 10.3, 8.2], [[.3, 0], [.3, .16], [0, .16]], 16, tint=RED)
    s.span("gloss", [16.0, 9.4, 9.8], [19.4, 14.6, 12.8], tint=(.09, .08, .13), tag="metal", b=.14); [s.lathe("steel", [15.98, y, 11.3], [[k, 0], [k, -.08], [k * .86, -.1]], 26, axis="x") or s.lathe("black", [15.96, y, 11.3], [[k * .86, -.05], [k * .5, .12], [k * .25, .04], [0, -.04]], 26, axis="x", tint=(2, 2, 2.4)) for y, k in ((11.2, 1.2), (13.5, .62))]
    s.lathe("gold", [15.4, 9.4, 12.6], [[.55, 0], [.55, .15], [.34, .5], [.42, .9]], 18); s.lathe("glow", [15.4, 10.3, 12.6], [[.42, 0], [.52, .5], [.44, 1.4], [.26, 2.2]], 18, tint=(1.0, .16, .42), emit=1.3); s.lathe("gold", [15.4, 12.5, 12.6], [[.26, 0], [.2, .4], [0, .45]], 14); s.drum(15.4, 12.6, .52, 9.4, 12.9, "metal"); s.light([15.0, 11.4, 12.4], hexc("ff3d86"), 170, .4)
    # ---- the bed
    s.span("wood", [-20, 0, -6.3], [-19.2, 8.4, -5.6], tint=WALNUT, tag="wood"); s.span("wood", [-8.6, 0, -6.3], [-7.9, 8.4, -5.6], tint=WALNUT, tag="wood"); s.span("wood", [-19.3, 4.2, -6.2], [-8.5, 8.0, -5.7], tint=(.84, .50, .30), tag="wood", b=.14); s.span("wood", [-19.8, 7.8, -6.35], [-8.1, 8.4, -5.55], tint=WALNUT, tag="wood", b=.2)
    for x in (-19.6, -8.25): s.lathe("wood", [x, 8.2, -5.95], [[.42, 0], [.30, .3], [.30, 3.0], [.42, 3.2]], 14, tint=WALNUT); s.lathe("gold", [x, 11.4, -5.95], [[.3, 0], [.52, .3], [.52, .6], [.3, .95], [0, 1.02]], 16); s.drum(x, -5.95, .40, 8.4, 12.2, "pole")
    s.spots["poles"] = [[-8.25, -5.95, .32, 8.4, 11.4]]
    s.span("wood", [-X, 0, 15.2], [-7.9, 12.0, Z], tint=(.84, .50, .30), tag="wood", b=.14); s.span("wood", [-X, 11.7, 14.5], [-7.8, 12.2, Z], tint=WALNUT, tag="wood", b=.14); [s.span("wood", [x, 0, 14.7], [x + .7, 11.7, 15.3], tint=WALNUT, tag="wood") for x in (-20, -8.6)]
    for x in (-19.9, -8.3): s.span("wood", [x, 4.0, -5.7], [x + .35, 5.1, 15.2], tint=WALNUT, tag="wood")
    def quilted(p): return brick((-14, 5.75, 4.7), (5.7, 1.05, 10.2), .55)(p)
    s.soft("cloth", quilted, A(-20, 4.4, -6), A(-8, 7, 15.4), .34, (1.02, .98, 1.02), 1800); s.solid(-14, 4.7, 5.72, 10.2, 4.6, 6.8, 0, "bed")
    def quilt(p):                         # thrown over, its folds go deeper where it hangs
        q = np.stack([np.maximum(np.abs(p[:, 0] + 13.9) - 5.75, 0), np.zeros(len(p)), np.maximum(np.abs(p[:, 2] - 3.6) - 4.4, 0)], 1); top_ = np.maximum(np.maximum(np.abs(p[:, 0] + 13.6) - 6.0, np.abs(p[:, 2] - 3.6) - 4.6), np.abs(p[:, 1] - 6.95 - .10 * np.sin(p[:, 0] * 1.5 + np.sin(p[:, 2])) * np.cos(p[:, 2] * 1.25)) - .22)
        hang = np.clip((6.6 - p[:, 1]) / 5, 0, 1); w = p[:, 0] + 7.62 - .20 * np.sin(p[:, 2] * 2.6 + .6 * np.sin(p[:, 1] * .7)) * (.35 + hang); side = np.maximum(np.maximum(np.abs(w) - .13, np.abs(p[:, 2] - 3.6 - .15 * np.sin(p[:, 1])) - 4.55), np.abs(p[:, 1] - 3.85) - 3.0 - .12 * np.sin(p[:, 2] * 1.9)); return melt(top_, side, .35) - .08
    def lay(v): q = np.where(v[:, 1] > 6.75, v[:, 0] + 19.9, 12.4 + (6.85 - v[:, 1])); return np.stack([a["quilt"] + np.clip((8.35 - v[:, 2]) / 9.5, 0, .999) / 2, np.clip(q / 18.4, 0, .999) / 2], 1)
    stripe = lambda v: np.where((np.floor((v[:, 2] + 40) / 1.55).astype(int) % 3 == 0)[:, None], A(*GOLD), np.where((np.floor((v[:, 2] + 40) / 1.55).astype(int) % 3 == 1)[:, None], A(.42, .10, .82), A(.14, .10, .36)))
    s.soft("signs", quilt, A(-19.9, .4, -1.4), A(-7, 7.6, 8.7), .17, (1, 1, 1), 9000, lay); s.solid(-13.9, 3.6, 5.8, 4.5, 6.6, 7.2, 0, "bed"); s.solid(-7.72, 3.6, .30, 4.5, .85, 7.2, 0, "quilt"); s.spots["climbs"].append([-7.42, 8.0, -7.42, -.8, .85, 7.2, 1, 0, 1])
    for x, z, t, c in ((-15.8, 12.9, .06, (1.1, 1.05, 1.12)), (-10.9, 12.6, -.16, (.10, .52, .58))): s.soft("cloth", (lambda p, x=x, z=z, t=t: (lambda q: ((np.abs(q[:, 0] / 2.5) ** 3 + np.abs(q[:, 2] / 1.55) ** 3) ** (1 / 3.) + (np.abs(q[:, 1]) / np.maximum(.95 * (1 - .42 * np.clip(np.abs(q[:, 0] / 2.5) ** 3 + np.abs(q[:, 2] / 1.55) ** 3, 0, 1)), .1)) ** 2 * .9 - 1) * .9)(np.stack([(p[:, 0] - x) * math.cos(t) - (p[:, 2] - z) * math.sin(t), p[:, 1] - 7.45, (p[:, 0] - x) * math.sin(t) + (p[:, 2] - z) * math.cos(t)], 1))), A(x - 3.2, 6.3, z - 2.4), A(x + 3.2, 8.7, z + 2.4), .16, c, 1500); s.dome(x, z, 2.35, 1.45, 6.8, 1.55, t, "sacks", .35)
    # what lies under it: a torch somebody lost, dust, a sock
    s.lathe("gloss", [-15.6, .42, 12.6], [[0, -1.6], [.36, -1.6], [.36, .6], [.56, 1.0], [.56, 1.4], [.48, 1.42]], 18, axis="z", tint=GOLD) if False else None
    tz = 12.7; s.tube("gloss", [[-15.2, .42, tz + 1.2], [-15.2, .42, tz - .8]], .36, 14, tint=GOLD); s.lathe("glow", [-15.2, .42, tz - .82], [[0, 0], [.42, 0]], 16, axis="z", tint=hexc("fff0c0"), emit=2.4) if False else s.poly("glow", [[-15.2 + .40 * math.cos(q), .42 + .40 * math.sin(q), tz - .86] for q in np.linspace(0, math.tau, 14)[:-1]][::-1], tint=hexc("fff0c0"), emit=2.6); s.solid(-15.2, tz + .2, .4, 1.05, 0, .85, 0, "metal"); s.panel((-15.2, .55, tz - 1.0), (-.10, -.02, -1), .8, .6, "ffe0a0", 900)
    s.light([-12.4, 2.6, 4.0], hexc("3f7dff"), 60, .6)
    # ---- the box of toys, a shelf over it, the ball
    s.span("wood", [-18.8, 0, -15.6], [-11.6, 4.0, -10.6], tint=(.95, .22, .10), tag="wood", b=.14); s.span("wood", [-19.0, 4.0, -15.8], [-11.4, 4.45, -10.4], tint=GOLD, tag="wood", b=.12); [s.span("gold", [x - .3, .0, -10.62], [x + .3, 4.0, -10.5]) for x in (-17.4, -13.0)]; s.span("gold", [-15.6, 2.9, -10.62], [-14.8, 3.9, -10.42]); s.pin(a["crayon"], (0, 0, 1), (-15.2, 1.6, -10.6), 2.4, 1.85, .06)
    cube(-13.0, -13.4, 1.7, .25, BLUE, 4.45); s.span("wood", [-18.4, 8.4, -Z], [-11.4, 8.8, -14.1], tint=HONEY, tag="wood", b=.1); [s.span("steel", [x, 7.4, -Z], [x + .2, 8.4, -14.6]) for x in (-17.6, -12.4)]
    s.lathe("gloss", [-17.0, 8.8, -15.1], [[.55, 0], [.5, .12], [.12, .3], [.1, .8], [.55, 1.3], [.62, 2.0], [.54, 2.0], [.4, 1.4], [0, 1.2]], 20, tint=GOLD); s.block("gloss", -15.0, -15.2, 8.8, 2.4, 1.02, .8, 0, (.06, .06, .08), "metal", b=.1); s.pin(a["clock"], (0, 0, 1), (-15.0, 9.31, -14.8), 2.1, .84, emit=.9)
    s.lathe("gloss", [-17.7, 1.55, -8.4], [[1.55 * math.sin(q), -1.55 * math.cos(q)] for q in np.linspace(0, math.pi, 17)], 28, tint=(.95, .34, .06)); [s.tube("black", [A(-17.7, 1.55, -8.4) + 1.555 * np.array(p) for p in [(math.cos(q), math.sin(q), 0) if k == 0 else (0, math.cos(q), math.sin(q)) if k == 1 else (.62 * math.cos(q) * .0 + .55, .835 * math.cos(q), .835 * math.sin(q)) if k == 2 else (-.55, .835 * math.cos(q), .835 * math.sin(q)) for q in np.linspace(0, math.tau, 34)]], .028, 5) for k in range(4)]; s.shapes.append(["s", -17.7, -8.4, 1.53, 1.53, 0, 0, 0, 3.1, 3.1, "ball"])
    # ---- the television, the shelf over it, steps up to it
    s.span("wood", [-6.4, .5, 12.6], [2.6, 2.6, Z], tint=(.20, .13, .20), tag="wood", b=.1); s.solid(-1.9, 14.3, 4.4, 1.6, 0, .6, 0, "wood"); [s.span("gold", [x, 0, 12.9], [x + .3, .5, 13.2]) for x in (-6, 2)]; s.span("gloss", [-5.4, 2.6, 13.1], [.8, 7.6, 15.9], tint=(.13, .12, .17), tag="metal", b=.3); s.span("gloss", [-5.05, 2.95, 13.02], [-.45, 7.25, 13.2], tint=(.05, .05, .07), b=.08)
    g = np.linspace(-1, 1, 11); V = [[-2.75 - x * 2.05, 5.1 + y * 1.85, 12.80 + .10 * (x * x + y * y)] for y in g for x in g]; F = [q for j in range(10) for i in range(10) for q in ([j * 11 + i, j * 11 + i + 1, j * 11 + i + 12], [j * 11 + i, j * 11 + i + 12, j * 11 + i + 11])]; s.add("signs", V, F, [[a["tv"] + (x + 1) / 4 * .999, (y + 1) / 4 * .999] for y in g for x in g], (1, 1, 1), .85); [s.lathe("steel", [.2, y, 13.1], [[.2, 0], [.18, -.12], [0, -.12]], 14, axis="z") for y in (6.6, 5.9)]; [s.span("black", [-.1, 3.3 + i * .28, 13.06], [.5, 3.42 + i * .28, 13.12]) for i in range(6)]; s.panel((-2.75, 5.0, 12.7), (0, -.12, -1), 4.0, 3.4, "7a6cff", 620)
    s.span("gloss", [1.0, 2.6, 13.3], [2.5, 4.0, 15.4], tint=(.42, .12, .80), tag="metal", b=.12); s.span("black", [1.2, 3.2, 13.24], [2.3, 3.3, 13.32]); s.span("glow", [2.2, 2.85, 13.26], [2.32, 2.97, 13.32], tint=(.2, 1, .4), emit=2)
    for i, c in enumerate((BLUE, WHITE, RED)): s.block("gloss", 3.9, 14.2, i * .42, 2.0, .42, 2.7, [.1, -.08, .16][i], c, "book", b=.04)
    s.span("wood", [-5.6, 12.2, 14.2], [4.6, 12.6, Z], tint=HONEY, tag="wood", b=.1); [s.lathe("gold", [x, 12.6, 15.2], [[.5, 0], [.45, .15], [.1, .35], [.1, .8], [.5, 1.2], [.6, 1.9], [.5, 1.9], [.3, 1.3], [0, 1.2]], 18) for x in (-4.6, -3.2)]; [s.block("paper", 3.0 + i * .5, 15.2, 12.6, .46, 2.2 - .2 * (i % 2), 1.4, 0, c, "book", b=.04) for i, c in enumerate((RED, TEAL, VIOLET))]
    # ---- the door, and light under it
    s.span("paint", [4.6, 0, 15.6], [5.3, 25, Z], tint=(.94, .90, .92)); s.span("paint", [13.8, 0, 15.6], [14.5, 25, Z], tint=(.94, .90, .92)); s.span("paint", [4.6, 24.6, 15.6], [14.5, 25.4, Z], tint=(.94, .90, .92)); s.span("wood", [5.3, .45, 15.75], [13.8, 24.6, Z], tint=(.72, .30, .16)); [s.span("wood", [x, y, 15.66], [x + 3.2, y + 9.6, 15.8], tint=(.82, .36, .20), b=.14) for x in (6.0, 9.9) for y in (2.0, 13.2)]; s.poly("glow", [[13.8, .02, 15.9], [5.3, .02, 15.9], [5.3, .42, 15.9], [13.8, .42, 15.9]], tint=hexc("ffc778"), emit=2.2); s.panel((9.5, .30, 15.6), (0, -.25, -1), 8.2, .4, "ffb35c", 420); s.lathe("gold", [6.1, 12.0, 15.7], [[.3, 0], [.16, -.15], [.16, -.4], [.55, -.6], [.5, -1.0], [0, -1.1]], 18, axis="z")
    shoe(s, 9.0, 13.3, -.35 + math.pi, (.92, .10, .07), (.10, .08, .16), 1); shoe(s, 12.3, 12.9, .55 + math.pi, (.92, .10, .07), (.10, .08, .16), 0)
    # ---- the Block, out of cardboard, on its rug
    rc = (-.6, 2.8); R = 6.0; n = 44; V = [[rc[0], .05, rc[1]]] + [[rc[0] + R * math.cos(q), .05, rc[1] - R * math.sin(q)] for q in np.arange(n) * math.tau / n]; s.add("signs", V, [[0, 1 + i, 1 + (i + 1) % n] for i in range(n)], [[a["rug"] + .2499, .25]] + [[a["rug"] + .25 + .2489 * math.cos(q), .25 + .2489 * math.sin(q)] for q in np.arange(n) * math.tau / n]); s.add("cloth", [[rc[0] + (R + w) * math.cos(q), .05 - w * .25, rc[1] - (R + w) * math.sin(q)] for w in (0, .2) for q in np.arange(n) * math.tau / n], [t for i in range(n) for t in ([i, n + i, n + (i + 1) % n], [i, n + (i + 1) % n, (i + 1) % n])], [[q, w] for w in (0, .2) for q in range(n)], GOLD)
    def house(x, z, w, h, d, t, i, roof=None, y=0., j=None):
        s.block("paper", x, z, y, w, h, d, t, roof or CARD, "card", b=.04); ca, sa = math.cos(t), math.sin(t)
        for k, (nx, nz, l, o) in enumerate(((0, 1, w, d), (1, 0, d, w), (0, -1, w, d), (-1, 0, d, w))): N = (nx * ca + nz * sa, 0, -nx * sa + nz * ca); s.pin(i if j is None or k % 2 == 0 else j, N, (x + N[0] * o / 2, y + h / 2, z + N[2] * o / 2), l - .1, h - .1, off=.012)
        s.block("paper", x, z, y + h, w * .4, .03, d + .02, t, (.95, .72, .42), b=.01)
    house(-4.4, .5, 3.0, 2.5, 2.4, .12, a["b1"]); house(-3.5, 4.8, 2.6, 4.4, 2.4, -.2, a["b2"], j=a["b5"]); house(-.3, .1, 2.4, 3.3, 2.2, .06, a["b3"]); house(.1, 5.4, 3.6, 1.7, 2.2, .3, a["b4"], (.80, .16, .10)); house(-.3, .1, 1.5, 2.6, 1.5, .5, a["b5"], (.30, .20, .62), y=3.33)
    house(-9.4 + 3.2, 7.2, 2.0, 5.6, 1.2, -.5, a["cereal"], ORANGE) if False else None
    # a ruler from roof to roof
    p, q = A(-3.0, 4.42, 3.6), A(-1.0, 3.35, .6); d = q - p; L = math.hypot(d[0], d[2]) + 1.6; t = -math.atan2(d[2], d[0]); s.block("wood", (p[0] + q[0]) / 2, (p[2] + q[2]) / 2, (p[1] + q[1]) / 2 - .0, L, .14, .72, t, (1.3, .92, .40), "wood", tip=(q[1] - p[1]) / 2 * L / (L - 1.6), b=.02, grain=1)
    # ---- a skateboard, a pizza box, more boxes
    for q in np.linspace(-1, 1, 1): s.block("wood", -1.2, -6.4, 1.05, 7.4, .22, 2.3, .05, (.10, .10, .13), "wood", b=.08); s.block("gloss", -1.2, -6.4, 1.27, 7.3, .02, 2.2, .05, (.08, .07, .11), b=.01)
    for e in (-1, 1): s.block("wood", -1.2 + e * 4.25 * math.cos(.05), -6.4 - e * 4.25 * math.sin(.05), 1.24, 1.5, .22, 2.2, .05, (.10, .10, .13), "wood", tip=.24 * e, b=.08); s.tube("steel", [[-1.2 + e * 2.7, .62, -7.35 - e * .13], [-1.2 + e * 2.7, .62, -5.45 - e * .13]], .15, 8); [s.lathe("gloss", [-1.2 + e * 2.7, .48, zz - e * .13], [[0, -.32], [.44, -.32], [.48, -.2], [.48, .2], [.44, .32], [0, .32]], 18, axis="z", tint=(.12, .86, .50)) for zz in (-7.3, -5.5)]
    s.block("paper", 10.6, -8.2, 0, 4.6, .55, 4.6, .22, (1.0, .92, .78), "card", b=.05); s.block("paper", 10.6, -8.2, .55, 2.4, .02, 2.4, .22, RED, b=.005); house(12.3, 9.3, 2.6, 1.6, 4.0, .08, a["kicks"], (.17, .10, .36)); house(11.9, -5.6, .01, .01, .01, 0, a["kicks"]) if False else None
    for x, z, t, i in ((-3.2, -13.0, .5, "comic2"), (.4, -12.6, -.35, "comic3")): f = lambda u, v: [x + u * math.cos(t) + v * math.sin(t), .04, z - u * math.sin(t) + v * math.cos(t)]; s.show(a[i], [f(-1.15, 1.5), f(1.15, 1.5), f(1.15, -1.5), f(-1.15, -1.5)])
    t = -.25; f = lambda u, v: [6.6 + u * math.cos(t) + v * math.sin(t), .05, -7.0 - u * math.sin(t) + v * math.cos(t)]; s.show(a["comic1"], [f(-1.3, 1.7), f(1.3, 1.7), f(1.3, -1.7), f(-1.3, -1.7)])
    # ---- the railway
    T = np.array(track()); N = len(T); D = np.roll(T, -1, 0) - np.roll(T, 1, 0); D /= np.linalg.norm(D, axis=1, keepdims=True); O = np.stack([-D[:, 1], D[:, 0]], 1); L = np.concatenate([[0], np.cumsum(np.linalg.norm(np.roll(T, -1, 0) - T, axis=1))])
    for g in np.arange(0, L[-1], .62): i = min(N - 1, np.searchsorted(L, g, "right") - 1); u = (g - L[i]) / (L[i + 1] - L[i]); p = T[i] + (T[(i + 1) % N] - T[i]) * u; s.block("wood", p[0], p[1], .05, 1.35, .07, .22, -math.atan2(O[i][1], O[i][0]), (.98, .60, .34), b=.02)
    for w in (-.42, .42):
        q = T + O * w; V = []; 
        for a_, b_, y in ((-.05, 0, .11), (-.05, 0, .21), (.05, 0, .21), (.05, 0, .11)): V += [[x, y, z] for x, z in q + O * a_]
        s.add("steel", V, [f_ for k in range(3) for i in range(N) for f_ in ([k * N + i, k * N + (i + 1) % N, (k + 1) * N + (i + 1) % N], [k * N + i, (k + 1) * N + (i + 1) % N, (k + 1) * N + i])], [[p[0], p[1] + p[2]] for p in V], (.9, .9, 1.0))
    s.spots["track"] = [[round(float(x), 3), round(float(z), 3)] for x, z in T]
    # ---- pictures, light over the bed, the string of lamps
    s.pin(a["neon"], (1, 0, 0), (-X, 17.6, 4.6), 10.6, 2.9, emit=1.35, rim=(.06, .05, .09)); s.panel((-19.4, 17.4, 4.6), (1, -.25, 0), 9.6, 2.2, "ff3f9e", 900)
    for n_, c, w, t in (("wheelies", (X, 17.6, 4.2), 4.0, .03), ("clash", (X, 18.2, 9.0), 3.6, -.05), ("hoops", (X, 21.0, -.6), 3.8, .04)): s.pin(a[n_], (-1, 0, 0), c, w, w * 1.26, t)
    for n_, c, w, t in (("redline", (-14.6, 18.6, Z), 4.0, .04), ("recoil", (-1.0, 18.2, Z), 3.8, -.03)): s.pin(a[n_], (0, 0, -1), c, w, w * 1.26, t)
    s.pin(a["comic1"], (0, 0, 1), (-15.4, 17.4, -Z), 3.7, 4.8, -.03)
    C = cable(); s.tube("black", C, .06, 6, tint=(2, 2, 3)); s.spots["cable"] = [[round(float(v), 3) for v in p] for p in C]
    for i in range(1, 39): c = [(1, .30, .06), (1, .68, .10), (.10, .85, .80), (.95, .14, .55), (.42, .30, 1)][i % 5]; p = C[i]; s.lathe("black", p - [0, .22, 0], [[.07, .22], [.09, .05], [0, .05]], 8, tint=(2, 2, 3)); s.lathe("glow", p - [0, .46, 0], [[0, 0], [.13, .07], [.16, .2], [.08, .34], [0, .36]], 10, tint=c, emit=2.2); (i % 5 == 2) and s.light(p - [0, .6, 0], c, 34, .2)
    # ---- light that has no lamp you see: the moon through the glass, a little of the night
    s.panel((0, 18.4, -15.2), (.10, -.62, 1), 12.5, 8.4, "7f9dff", 9500); s.light([-1, 22, 1], hexc("9c86f0"), 2100, 3.5); s.light([5, 14, 5], hexc("ffb27a"), 750, 3.0); s.light([-9, 13, -1], hexc("ff9e70"), 260, 2.5); s.light([-2, 8.5, 4], hexc("ffa866"), 230, 1.6); s.light([11.75, 3.0, -14.9], hexc("ffa445"), 150, .35)
    s.block("paint", 11.75, -15.92, 2.2, .9, 1.3, .14, tint=(.96, .92, .94)); s.lathe("glow", [11.75, 2.95, -15.78], [[.52, 0], [.46, .22], [.26, .38], [0, .43]], 20, axis="z", tint=(1.0, .62, .18), emit=1.7)
    # ---- where things are
    def line(a_, b_, n): return [[round(float(v), 2) for v in A(*a_) + (A(*b_) - A(*a_)) * g] for g in np.linspace(0, 1, n)]
    def ringof(c, r_, n): return [[round(c[0] + r_ * math.cos(q), 2), c[1], round(c[2] + r_ * math.sin(q), 2)] for q in np.arange(n) * math.tau / n]
    def hop(a_, b_, up, n): return [[round(float(v), 2) for v in A(*a_) + (A(*b_) - A(*a_)) * g + A(0, up * 4 * g * (1 - g), 0)] for g in np.linspace(0, 1, n)]
    N = []; N += ringof((-.6, .7, 2.8), 5.4, 10) + [[-4.4, 3.2, .5], [-3.5, 5.1, 4.8], [-.3, 6.7, .1], [.1, 2.4, 5.4]] + line((-2.6, 4.9, 2.9), (-1.4, 4.3, 1.2), 3)      # the Block
    N += [[-6.7, 3.3, -6.0], [-6.7, 5.9, -7.0], [-6.7, 8.5, -7.7]] + line((-7.6, 9.5, -10), (-1, 9.5, -8.8), 5) + [[-1.7, 11.5, -13.6], [3.5, 12.9, -13.4]] + line((-6, 13.9, -15), (6, 13.9, -15), 7) + [[x, y + .75, z] for x, y, z in ((3.4, 8.0, -6.7), (3.4, 6.3, -4.2), (3.4, 4.5, -1.8), (3.4, 2.7, .7), (3.4, 1.1, 2.9))]      # desk, sill, slide
    N += [[8.95, y, -14.45] for y in (3, 6, 9, 12, 15, 18, 21)] + line((5, 24.6, -15.3), (11.5, 24.6, -15.3), 4)      # up the curtain
    N += [[14.9, 4.95, -10.5], [14.9, 4.95, -7.5], [16.15, 9.15, -9.5], [16.15, 9.15, -12.5], [17.45, 13.35, -9.5], [17.45, 13.35, -6.5], [19.0, 17.6, -8], [19.0, 17.6, -11]] + hop((16.4, 6, -1.1), (16.4, 10.4, -1.1), 0, 4)
    N += [[13.2, 3.7, 5.0], [13.7, 6.3, 5.0], [14.0, 9.7, 3.4]] + ringof((17.0, 11.3, 5.7), 1.7, 6) + [[17.7, 15.4, 11.3]] + line((15, 10.2, 13), (19, 10.2, 13.2), 0)
    N += line((-6.95, 2.2, 5.6), (-6.95, 6.3, 5.6), 3) + ringof((-13.8, 8.2, 3.4), 3.2, 8) + hop((-15.8, 9.4, 12.9), (-15.8, 12.0, 12.9), 0, 3) + line((-18, 13.0, 15.2), (-10, 13.0, 15.2), 4) + [[-8.25, 13.1, -5.95]]      # the bed
    N += line((-12.5, .7, 11.5), (-12.5, .7, -1.5), 6) + [[-10.2, .7, 5], [-16, .7, 3.6]]      # under it
    N += [[-17.7, 3.9, -8.4], [-17, 5.2, -12], [-13.0, 6.9, -13.4]] + line((-17.2, 9.6, -14.9), (-12.2, 9.6, -14.9), 3) + line((-4.6, 8.4, 14.5), (0, 8.4, 14.5), 3) + line((-1.6, 13.4, 15.1), (1.6, 13.4, 15.1), 3) + [[9.0, 2.2, 12.2], [12.3, 2.2, 12.0]] + line((-4, .7, 11.3), (2, .7, 11.3), 4) + line((-3.5, 2.1, -6.4), (1.2, 2.1, -6.4), 3) + [[10.6, 1.3, -8.2]] + [[12.3, 2.5, 9.3]]
    s.spots["beats"] = N; print("notes to pick up", len(N), "things to bump into", len(s.shapes)); s.spots["start"] = [6.9, 0, .8, 1.9]
    s.spots["records"] = [["shelf", 19.0, 18.0, -14.0], ["bass", 16.4, 14.8, -1.1], ["spin", 17.0, 11.5, 5.7], ["strike", 3.6, 1.3, 11.3], ["train", 0, 0, 0], ["dark", -13.0, 1.2, 1.6], ["wire", 1.0, 13.9, 14.9], ["beats", -.6, 1.4, 2.8]]
    s.spots["pins"] = [[3.0 + i * .62, 11.3 + (j - i / 2) * .66] for i in range(4) for j in range(i + 1)]; s.spots["ball"] = [-5.2, 11.3]; s.spots["bugs"] = [[-14.8, 4.6], [-11.5, 6.4], [-13.6, 9.8], [-11.2, 1.2], [-14.2, -.6], [1.4, -10.0], [-1.6, 8.0], [9.8, -11.2]]
    return s
def toys():                               # what moves: each round its own middle, on y 0, looking along +z
    s = Room(); s.shapes = []; sweep = lambda n: np.arange(n) * math.tau / n
    def g(n): s.group = n
    def orb(mat, c, r, tint, n=18, sq=1.): s.lathe(mat, c, [[r * math.sin(q), -r * sq * math.cos(q)] for q in np.linspace(0, math.pi, n // 2 + 1)], n, tint=tint)
    g("engine"); s.block("gloss", 0, 0, .26, 1.26, .30, 2.70, tint=(.09, .08, .13), b=.06); s.lathe("gloss", [0, 1.0, .42], [[0, -.90], [.47, -.90], [.47, .82], [.40, .92], [0, .95]], 26, axis="z", tint=(.92, .10, .06)); [s.lathe("gold", [0, 1.0, z], [[.485, -.05], [.505, 0], [.485, .05]], 26, axis="z") for z in (-.10, .45, 1.12)]
    s.block("gloss", 0, -.88, .5, 1.22, 1.42, .92, tint=(.40, .10, .78), b=.05); s.block("gloss", 0, -.88, 1.90, 1.46, .15, 1.16, tint=(.98, .60, .08), b=.06); [s.block("glow", q * .60, -.88, 1.15, .06, .46, .50, tint=(1.0, .74, .30), b=.01) for q in (-1, 1)]; s.lathe("gold", [0, 1.42, .95], [[.17, 0], [.17, .34], [.27, .55], [.27, .62], [.20, .62], [.16, .4]], 16); orb("gold", [0, 1.50, .30], .20, (1, 1, 1)); s.lathe("glow", [0, 1.12, 1.37], [[0, .06], [.13, .05], [.16, 0]], 14, axis="z", tint=(1.0, .92, .62)); s.block("gloss", 0, 1.42, .16, 1.0, .22, .34, tint=(.98, .60, .08), b=.08)
    [s.lathe("gloss", [q * .60, r_, z], [[0, -.07], [r_, -.07], [r_ + .02, 0], [r_, .07], [0, .07]], 20, axis="x", tint=(.98, .60, .08)) or s.lathe("steel", [q * .68, r_, z], [[0, -.03], [.11, -.03], [.09, .04], [0, .04]], 12, axis="x") for q in (-1, 1) for z, r_ in ((.95, .28), (.20, .34), (-.80, .34))]; [s.tube("steel", [[q * .72, .34, .30], [q * .72, .34, -.70]], .04, 6) for q in (-1, 1)]
    for n_, c, c2 in (("wagon1", (.08, .30, .95), (.98, .60, .08)), ("wagon2", (.05, .55, .60), (.92, .10, .06)), ("wagon3", (.98, .60, .08), (.40, .10, .78))):
        g(n_); s.block("gloss", 0, 0, .28, 1.20, .16, 2.10, tint=(.09, .08, .13), b=.04); s.block("wood", 0, 0, .44, 1.22, .46, 2.06, tint=c, b=.05); s.block("wood", 0, 0, .86, 1.10, .09, 1.94, tint=(.95, .62, .36), b=.02); [s.block("wood", 0, z, .905, 1.10, .008, .02, tint=(.45, .26, .14), b=.001) for z in (-.6, -.2, .2, .6)]; [s.lathe("gloss", [q * .56, .28, z], [[0, -.06], [.28, -.06], [.30, 0], [.28, .06], [0, .06]], 18, axis="x", tint=c2) for q in (-1, 1) for z in (.65, -.65)]; s.tube("steel", [[0, .38, 1.05], [0, .38, 1.42]], .05, 6)
    g("disc"); s.lathe("gloss", [0, 0, 0], [[2.12, -.10], [2.20, -.06], [2.20, -.02], [2.14, 0], [1.98, .004], [1.95, -.012], [1.72, -.012], [1.69, .004], [1.42, .004], [1.39, -.012], [1.12, -.012], [1.09, .004], [.82, .004], [.80, .012]], 48, tint=(.055, .05, .07)); s.lathe("paint", [0, 0, 0], [[.80, .012], [.60, .014], [.60, .015]], 40, tint=(.98, .60, .08)); s.lathe("paint", [0, 0, 0], [[.60, .015], [.06, .018]], 40, tint=(.42, .10, .82)); s.block("paint", .36, 0, .016, .34, .006, .14, tint=(1, .95, .86), b=.001); s.lathe("steel", [0, 0, 0], [[.07, 0], [.07, .16], [0, .20]], 12); [s.poly("paint", [[1.30 * math.cos(a) , .006, 1.30 * math.sin(a)], [1.95 * math.cos(a - .05), .006, 1.95 * math.sin(a - .05)], [1.95 * math.cos(a + .05), .006, 1.95 * math.sin(a + .05)]][::-1], tint=(.30, .28, .36)) for a in (0, math.pi)]
    g("arm"); s.tube("steel", [[0, .62, .45], [0, .62, -1.6], [-.10, .58, -2.2], [-.30, .40, -2.62]], .065, 8); s.block("gloss", 0, .62, .48, .44, .30, .44, tint=(.10, .09, .13), b=.05); s.block("gloss", -.36, -2.78, .14, .28, .22, .52, .35, (.92, .10, .06), b=.04)
    g("cone"); s.lathe("cloth", [0, 0, 0], [[1.74, -.04], [1.66, .05], [1.56, .06], [1.48, -.04]], 40, tint=(.10, .09, .13)); s.lathe("paper", [0, 0, 0], [[1.48, -.04], [1.0, -.10], [.62, -.13]], 40, tint=(.16, .15, .21)); s.lathe("gloss", [0, 0, 0], [[.62, -.13], [.58, -.05], [.40, .04], [0, .08]], 30, tint=(.42, .10, .82)); s.lathe("gold", [0, 0, 0], [[.66, -.12], [.64, -.09], [.61, -.12]], 30)
    g("pin"); s.lathe("gloss", [0, 0, 0], [[0, 0], [.20, 0], [.24, .06], [.35, .42], [.37, .62], [.31, .92], [.18, 1.22], [.145, 1.36], [.17, 1.52], [.205, 1.66], [.18, 1.82], [.09, 1.92], [0, 1.94]], 22, tint=(1.0, .96, .90)); s.lathe("gloss", [0, 0, 0], [[.186, 1.24], [.180, 1.27], [.164, 1.31]], 22, tint=(.92, .08, .05)); s.lathe("gloss", [0, 0, 0], [[.163, 1.38], [.160, 1.42], [.170, 1.46]], 22, tint=(.92, .08, .05))
    g("bowl"); orb("gloss", [0, 0, 0], .85, (.38, .08, .80), 34); [s.tube("gloss", [[.853 * math.cos(q) * math.cos(.5 * math.sin(2 * q + k)), .853 * math.sin(.5 * math.sin(2 * q + k)), .853 * math.sin(q) * math.cos(.5 * math.sin(2 * q + k))] for q in np.linspace(0, math.tau, 49)], .035, 6, tint=c) for k, c in ((0, (.98, .60, .08)), (1.6, (.95, .20, .55)))]; [s.lathe("black", [x, .82, z], [[0, .02], [.085, .022], [.10, .0]], 12) for x, z in ((-.13, .14), (.13, .14), (0, -.12))]
    g("bug"); s.lathe("gloss", [0, .14, 0], [[.50, 0], [.53, .08], [.50, .24], [.38, .42], [.20, .52], [0, .55]], 26, tint=(.94, .34, .04)); s.lathe("steel", [0, .10, 0], [[0, 0], [.47, 0], [.50, .05]], 26); s.tube("black", [[0, .20 + .505 * math.sin(q), .535 * math.cos(q)] for q in np.linspace(.12, math.pi - .1, 18)], .022, 5); [s.lathe("black", [q * .24, .50 - .07 * (z > 0), z], [[.09, -.02], [.085, .035], [0, .05]], 10) for q in (-1, 1) for z in (.16, -.18)]
    s.block("gloss", 0, .50, .16, .56, .26, .24, tint=(.10, .09, .14), b=.08); [orb("gloss", [q * .15, .42, .58], .115, (1.0, .96, .88), 14) or orb("black", [q * .135, .42, .675], .045, (1, 1, 1), 10) or s.block("gloss", q * .15, .62, .475, .24, .07, .20, -q * .0, (.10, .09, .14), tip=q * .035, b=.02) for q in (-1, 1)]; [s.block("gloss", q * .43, z, 0, .20, .14, .22, tint=(.10, .09, .14), b=.05) for q in (-1, 1) for z in (-.26, .22)]
    g("key"); s.tube("gold", [[0, 0, 0], [0, .26, 0]], .035, 8); s.tube("gold", [[.17 + .13 * math.cos(q), .38 + .13 * math.sin(q), 0] for q in np.linspace(0, math.tau, 15)], .04, 7); s.tube("gold", [[-.17 + .13 * math.cos(q), .38 + .13 * math.sin(q), 0] for q in np.linspace(0, math.tau, 15)], .04, 7)
    g("record"); s.lathe("gold", [0, 0, 0], [[0, -.045], [.56, -.045], [.60, -.02], [.60, .02], [.56, .045], [.50, .040], [.47, .050], [.41, .040], [.38, .050], [.32, .040], [.29, .050], [.24, .046]], 40, axis="z"); s.lathe("paint", [0, 0, 0], [[.24, .050], [.06, .054]], 30, axis="z", tint=(.42, .10, .82)); s.lathe("paint", [0, 0, 0], [[.06, -.054], [.24, -.050]], 30, axis="z", tint=(.42, .10, .82)); s.lathe("gold", [0, 0, 0], [[.24, -.046], [.29, -.050], [.32, -.040], [.38, -.050], [.41, -.040], [.47, -.050], [.50, -.040], [.56, -.045]], 40, axis="z")
    g("note"); s.lathe("paint", [-.07, -.17, 0], [[.13 * math.sin(q), -.10 * math.cos(q)] for q in np.linspace(0, math.pi, 9)], 14, tint=(1.0, .70, .12)); s.tube("paint", [[.045, -.17, 0], [.045, .24, 0]], .028, 7, tint=(1.0, .70, .12)); s.tube("paint", [[.045, .23, 0], [.13, .13, 0], [.19, .05, 0], [.175, -.05, 0]], .030, 7, tint=(1.0, .70, .12))
    return s
if __name__ == "__main__":
    out = sys.argv[1]; os.makedirs(out, exist_ok=True); 
    if sys.argv[2:3] == ["props"]: import hall; hall.KINDS |= {"gloss": "paint", "gold": "metal", "steel": "metal", "black": "paint", "glow": "glow", "wood": "wood", "paint": "paint", "paper": "paper", "cloth": "cloth"}; hall.write_props(toys(), out); sys.exit()
    size = int(sys.argv[2]) if len(sys.argv) > 2 else 3072; smp = int(sys.argv[3]) if len(sys.argv) > 3 else 48; s = bedroom(); s.sheet_of(f"{out}/bed_signs.jpg"); shapes = [[q if isinstance(q, str) else round(float(q), 3) for q in b] for b in s.shapes]
    s.solids = []; s.rounds = []; extra = {"shapes": shapes, "spots": s.spots, "high": H}
    if sys.argv[4:5] == ["plan"]: json.dump(extra, open(out + "/plan.json", "w")); sys.exit()
    s.finish("bed", out, MATS, None, size=size, samples=smp, sky=(.004, .004, .010), probe_step=2.0, extra=extra, power=1.0, scale=6.0, tight=True)
