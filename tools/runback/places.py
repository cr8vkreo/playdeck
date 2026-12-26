# The building of Run It Back: Goldtooth Records at three in the morning.
#   FONTS=dir places.py OUT_DIR [size samples]      (built and lit by tools/lantern/build.py)
# x goes east, z goes south; Cass comes in from the alley in the south. Everything
# the game needs to know (where a lever is, where a guard walks) goes with it as "job".
import sys, os, math, numpy as np
H_ = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, H_ + "/../lantern")
from build import Place, hexc
from places import MATS, desk
from PIL import Image, ImageDraw, ImageFont, ImageFilter
FONTS = os.environ.get("FONTS", "."); font = lambda n, s: ImageFont.truetype(f"{FONTS}/{n}.ttf", s)
MATS = dict(MATS); MATS["floor"] = {**MATS["marble"], "size": 2.0}; MATS["foam"] = {"rough": .98, "size": 1.0, "mean": (.05, .05, .06)}; MATS["chrome"] = {**MATS["steel"], "rough": .18}
GOLD = (.95, .66, .2); H = 3.2; T = .1
# ---- pictures on the walls: name -> (wide, high, drawing)
def fits(t, f, size, w):
    while max(font(f, size).getlength(q) for q in t.split("\n")) > w: size -= 2
    return font(f, size)
def neon(t, f, col, w, h, size, back="0b0a10"):
    im = Image.new("RGB", (w, h), "#" + back); d = ImageDraw.Draw(im); g = fits(t, f, size, w * .90); d.text((w / 2, h / 2), t, font=g, fill="#" + col, anchor="mm"); a = im.filter(ImageFilter.GaussianBlur(16)); b = im.filter(ImageFilter.GaussianBlur(5)); x = np.asarray(im).astype(float) + np.asarray(a) * 1.3 + np.asarray(b) * .7; q = Image.new("RGB", (w, h)); d = ImageDraw.Draw(q); d.text((w / 2, h / 2), t, font=g, fill=(90, 80, 80), anchor="mm"); return Image.fromarray((x + np.asarray(q)).clip(0, 255).astype(np.uint8))
def words(t, f, fg, bg, w, h, size, line=False):
    im = Image.new("RGB", (w, h), "#" + bg); d = ImageDraw.Draw(im); g = fits(t, f, size, w * .86)
    if line: d.rectangle([8, 8, w - 9, h - 9], outline="#" + fg, width=5)
    d.multiline_text((w / 2, h / 2), t, font=g, fill="#" + fg, anchor="mm", align="center", spacing=4); return im
def sleeve(seed, name, title, w=300, h=300):         # album covers nobody ever released
    r = np.random.default_rng(seed); P = [("f2b134", "ed553b", "173f5f", "f6d55c"), ("e8dcc4", "0f4c5c", "e36414", "9a031e"), ("221e22", "e9c46a", "2a9d8f", "e76f51"), ("f4f1de", "3d405b", "e07a5f", "81b29a"), ("2b2d42", "ef233c", "edf2f4", "8d99ae"), ("ffcb69", "7f4f24", "d08c60", "b58463")][seed % 6]
    im = Image.new("RGB", (w, h), "#" + P[0]); d = ImageDraw.Draw(im); k = seed % 5
    if k == 0: [d.ellipse([w * .5 - q, h * .62 - q, w * .5 + q, h * .62 + q], fill="#" + P[1 + i % 3]) for i, q in enumerate(range(int(w * .42), 8, -int(w * .07)))]
    elif k == 1: [d.polygon([(0, h * (.35 + i * .13)), (w * r.uniform(.3, .7), h * (.22 + i * .13)), (w, h * (.38 + i * .13)), (w, h), (0, h)], fill="#" + P[1 + i % 3]) for i in range(5)]
    elif k == 2: [d.rectangle([w * i / 8, h * (1 - r.uniform(.2, .72)), w * (i + .8) / 8, h], fill="#" + P[1 + i % 3]) for i in range(8)]
    elif k == 3: d.ellipse([w * .2, h * .3, w * .8, h * .9], fill="#" + P[1]); d.pieslice([w * .2, h * .3, w * .8, h * .9], 200, 340, fill="#" + P[2]); d.ellipse([w * .42, h * .52, w * .58, h * .68], fill="#" + P[3])
    else: [d.arc([w * (.05 + i * .05), h * (.3 + i * .05), w * (.95 - i * .05), h * (1.2 - i * .05)], 180, 360, fill="#" + P[1 + i % 3], width=int(w * .04)) for i in range(8)]
    d.rectangle([0, 0, w, 84], fill="#" + P[0]); s = 46
    while font("Shrikhand-Regular", s).getlength(name) > w - 24: s -= 2
    d.text((w / 2, 34), name, font=font("Shrikhand-Regular", s), fill="#" + P[1 if k != 2 else 3], anchor="mm"); d.text((w / 2, 66), title, font=font("BarlowCondensed-SemiBold", 24), fill="#" + P[1 if k != 2 else 3], anchor="mm"); a = np.asarray(im).astype(float); a *= (.9 + .12 * r.random((h, w, 1))); return Image.fromarray(a.clip(0, 255).astype(np.uint8))
def poster(big, small, bg, fg, w=300, h=440): im = words(big, "Shrikhand-Regular", fg, bg, w, h, 64, True); ImageDraw.Draw(im).text((w / 2, h - 40), small, font=font("BarlowCondensed-SemiBold", 26), fill="#" + fg, anchor="mm"); return im
class Job(Place):
    pics = None
    def pic(s, im): s.pics = s.pics or []; s.pics.append(im); return len(s.pics) - 1
    def sheet(s, path, size=2048):
        im = Image.new("RGB", (size, size), (12, 12, 14)); s.rect = {}; x = y = row = 0
        for i in sorted(range(len(s.pics)), key=lambda q: -s.pics[q].height):
            p = s.pics[i]
            if x + p.width > size: x = 0; y += row + 4; row = 0
            row = max(row, p.height); im.paste(p, (x, y)); s.rect[i] = (x / size, y / size, (x + p.width) / size, (y + p.height) / size); x += p.width + 4
        assert y + row <= size, "pictures do not fit"; im.save(path, quality=90)
    # a straight wall from a to b with doorways (from, to) in it, `t` how high they are; what each side looks like
    def wall(s, a, b, doors=(), h=H, mat="plaster", tint=(.5, .5, .5), t=2.35, skirt=None, y0=0., one=None):
        (x0, z0), (x1, z1) = a, b; along = abs(x1 - x0) > abs(z1 - z0); lo, hi = (min(x0, x1), max(x0, x1)) if along else (min(z0, z1), max(z0, z1)); c = z0 if along else x0; cut = [lo] + [q for d in sorted(doors) for q in d] + [hi]
        def put(u, v, y, w, m, tn, th=T, solid=False): p, q = ([u, y, c - th], [v, w, c + th]) if along else ([c - th, y, u], [c + th, w, v]); s.box(m, p, q, tint=tn, skip="-y" if y == 0 else "", solid=solid)
        for i in range(0, len(cut), 2):
            if cut[i + 1] - cut[i] > .01: put(cut[i], cut[i + 1], y0, h, mat, tint, solid=True); skirt and put(cut[i], cut[i + 1], 0, .12, "wood", skirt, T + .015)
        for u, v in doors: put(u, v, t, h, mat, tint); [put(q - .05, q + .05, 0, t + .08, "wood", skirt or (.2, .16, .14), T + .03) for q in (u, v)]; put(u - .05, v + .05, t - .02, t + .08, "wood", skirt or (.2, .16, .14), T + .03)
    def floor(s, mat, x0, z0, x1, z1, tint, y=0.): z0, z1 = max(z0, z1), min(z0, z1); s.poly(mat, [[x0, y, z0], [x1, y, z0], [x1, y, z1], [x0, y, z1]], tint=tint)
    def lid(s, x0, z0, x1, z1, tint, mat="plaster", y=H): z0, z1 = max(z0, z1), min(z0, z1); s.group = "roof"; s.poly(mat, [[x0, y, z0], [x0, y, z1], [x1, y, z1], [x1, y, z0]], tint=tint); s.group = "set"
    def hang(s, i, at, w, h, face, emit=0., frame=(.12, .09, .07), deep=.03):   # a picture on a wall; face: which way it looks
        x, y, z = at; o = deep; P = {"+z": [[x - w / 2, y, z + o], [x + w / 2, y, z + o]], "-z": [[x + w / 2, y, z - o], [x - w / 2, y, z - o]], "+x": [[x + o, y, z + w / 2], [x + o, y, z - w / 2]], "-x": [[x - o, y, z - w / 2], [x - o, y, z + w / 2]]}[face]; P += [[P[1][0], y + h, P[1][2]], [P[0][0], y + h, P[0][2]]]; s.board(i, P, emit=emit, back=False, thick=.03)
        if frame is not None:
            e = .03
            for lo, hi in (([-w / 2 - e, -e], [w / 2 + e, 0]), ([-w / 2 - e, h], [w / 2 + e, h + e]), ([-w / 2 - e, 0], [-w / 2, h]), ([w / 2, 0], [w / 2 + e, h])): a, b = ([x + lo[0], y + lo[1], z], [x + hi[0], y + hi[1], z + (o + .02) * (1 if face == "+z" else -1)]) if face[1] == "z" else ([x, y + lo[1], z + lo[0]], [x + (o + .02) * (1 if face == "+x" else -1), y + hi[1], z + hi[0]]); s.box("wood", a, b, tint=frame)
    def record(s, at, face, gold=True, r=.17):       # a gold record in its frame
        x, y, z = at; ax = face[1]; q = 1 if face[0] == "+" else -1; D = lambda a, b, d: ([x + a, y + b, z + d * q] if ax == "z" else [x + d * q, y + b, z + a]); s.box("wood", D(-.27, -.34, 0), D(.27, .34, .03), tint=(.06, .05, .05)); s.box("cloth", D(-.24, -.31, .03), D(.24, .31, .032), tint=(.05, .04, .09)); c = D(0, .06, .036)
        s.lathe("gold" if gold else "chrome", c, [[0, .004 * q], [.05, .004 * q], [.052, .001 * q], [r, .003 * q], [r, 0]] if q > 0 else [[r, 0], [r, .003 * q], [.052, .001 * q], [.05, .004 * q], [0, .004 * q]], 30, axis=ax); s.box("gold", D(-.09, -.26, .03), D(.09, -.2, .036))
    def down(s, x, z, col, e, y=H, r=.09, ring=True):  # a light let into the ceiling
        s.group = "roof"; s.lathe("glow", [x, y - .012, z], [[0, 0], [.075, 0]], 14, tint=hexc(col), emit=2.4); ring and s.lathe("chrome", [x, y - .015, z], [[.075, 0], [.10, .0], [.10, .015]], 14); s.group = "set"; s.light([x, y - .22, z], hexc(col), e, r)
    def strip(s, a, b, col, e, w=.05, emit=2.2, n=3):   # a glowing line
        a, b = np.array(a, float), np.array(b, float); s.box("glow", np.minimum(a, b) - w / 2, np.maximum(a, b) + w / 2, tint=hexc(col), emit=emit); [s.light(a + (b - a) * (i + .5) / n, hexc(col), e / n, .15) for i in range(n)]
    def sofa(s, x, z, face, w=2.0, tint=(.45, .10, .08)):   # face +x or -x
        q = 1 if face == "+x" else -1; f = lambda a, b, y, v, z0, z1: s.box("cloth", [x + a * q, y, z + z0], [x + b * q, v, z + z1], tint=tint); f(-.45, .45, .12, .42, -w / 2, w / 2); f(-.45, -.2, .42, .86, -w / 2, w / 2); [f(-.45, .45, .12, .62, z0, z0 + .2) for z0 in (-w / 2, w / 2 - .2)]; [f(-.18, .44, .42, .50, -w / 2 + .22 + i * (w - .44) / 2, -w / 2 + .2 + (i + 1) * (w - .44) / 2) for i in range(2)]; [s.lathe("chrome", [x + a, 0, z + b], [[.03, 0], [.03, .12]], 8) for a in (-.38, .38) for b in (-w / 2 + .1, w / 2 - .1)]; s.solids.append([x - .45, z - w / 2, x + .45, z + w / 2, .86])
    def palm(s, x, z, k=1., wall=-99.):       # no leaf goes behind z = wall
        s.lathe("paint", [x, 0, z], [[.20 * k, 0], [.26 * k, .42 * k], [.23 * k, .42 * k], [.22 * k, .36 * k], [0, .36 * k]], 16, tint=(.85, .83, .78)); r = s.rng; s.rounds.append([x, z, .26 * k, 1.0]); s.tube("wood", [[x, .3 * k, z], [x + .03, .9 * k, z], [x, 1.25 * k, z]], .03 * k, 6, tint=(.5, .4, .3))
        for i in range(15):
            a = i * 2.4 + r.uniform(-.2, .2); L = r.uniform(.6, .95) * k; up = r.uniform(.25, .75) * k; q = np.linspace(0, 1, 6); P = np.stack([x + np.cos(a) * L * q, 1.2 * k + up * q * 1.6 - 1.15 * L * q ** 2, z + np.sin(a) * L * q], 1); n = np.array([-math.sin(a), 0, math.cos(a)]); W = .13 * k * np.sin(np.pi * np.clip(q * .9 + .08, 0, 1)); A, B = P + n * W[:, None], P - n * W[:, None]; A[:, 2] = np.maximum(A[:, 2], wall); B[:, 2] = np.maximum(B[:, 2], wall)
            for j in range(5): s.poly("cloth2", [A[j], B[j], B[j + 1], A[j + 1]], tint=np.array([.10, .32, .14]) * r.uniform(.7, 1.3))
def job():
    s = Job(23); r = np.random.default_rng(9); s.bound = [-12.2, 16.4, 12.2, -11.4]; s.ys = (.5, 1.6)
    N = s.pic(neon("GOLDTOOTH", "Shrikhand-Regular", "ffb21a", 1024, 240, 168)); N2 = s.pic(neon("RECORDS", "BarlowCondensed-ExtraBoldItalic", "ff2d78", 600, 130, 104)); AIR = s.pic(neon("ON AIR", "BarlowCondensed-ExtraBoldItalic", "ff3020", 300, 110, 92)); VAU = s.pic(neon("THE VAULT", "Monoton-Regular", "19d3c5", 640, 120, 84)); ALLEY = s.pic(neon("STAGE  DOOR", "Monoton-Regular", "ff5fa0", 700, 130, 84))
    POW = s.pic(words("POWER\nHOLD IT DOWN", "BarlowCondensed-ExtraBoldItalic", "16140f", "f2b81c", 420, 200, 72, True)); BOTH = s.pic(words("BOTH WHEELS\nSAME BEAT", "BarlowCondensed-ExtraBoldItalic", "f4efe4", "8a1420", 420, 200, 72, True)); PLAY = s.pic(words("PLAYBACK", "BarlowCondensed-ExtraBoldItalic", "f4efe4", "17323a", 360, 100, 72, True)); OWN = s.pic(words("WE OWN\nIT ALL", "Shrikhand-Regular", "f7c948", "2a0f2e", 420, 320, 108))
    covers = [s.pic(sleeve(i, *q)) for i, q in enumerate((("Slow Porch", "MOONLIGHT RENT"), ("Big Yolanda", "SUNDAY LOUD"), ("The Low Ends", "BASEMENT GOSPEL"), ("Cherry Static", "CALL ME LATER"), ("Uncle Voltage", "PLUGGED IN"), ("Neon Tithe", "PASS THE PLATE"), ("Dizzy Marlowe", "HALF A MOON"), ("Sable & Sons", "CORNER STORE"), ("Papa Longwave", "AM / FM"), ("Kid Quarter", "TWO FOR FLINCHING")))]
    posters = [s.pic(poster(*q)) for q in (("Loud\nPack", "LIVE AT THE ROLLER RINK", "e4572e", "fff1d0"), ("Side\nA", "THE BASEMENT TAPES", "17323a", "f7c948"), ("Bass\nFace", "ONE NIGHT ONLY", "5b1846", "ffd1e8"), ("Night\nShift", "MIDNIGHT TIL LATE", "f2b134", "2b1d0e"))]
    # ---- the alley
    s.floor("asphalt", -12.2, 16.6, 12.2, 10, (1.05, 1.05, 1.12)); B = (.75, .66, .62); s.wall((-12.2, 10), (12.2, 10), [(-1.1, 1.1)], 5.6, "brick", B, 2.5, None); s.box("brick", [-12.2, 0, 16.5], [12.2, 6.4, 16.8], tint=(.55, .5, .52), skip="-y"); s.box("brick", [-12.5, 0, 9.9], [-12.2, 6.4, 16.8], tint=(.6, .54, .52), skip="-y"); s.box("brick", [12.2, 0, 9.9], [12.5, 6.4, 16.8], tint=(.6, .54, .52), skip="-y"); s.box("concrete", [-12.3, 5.6, 9.8], [12.3, 5.8, 10.25], tint=(.6, .58, .56))
    s.hang(ALLEY, (0, 2.95, 10.1), 2.7, .5, "+z", .5); s.light([0, 2.9, 10.7], hexc("ff5fa0"), 26, .3); s.box("concrete", [-1.6, 0, 10.1], [1.6, .03, 11.2], tint=(.6, .58, .55))
    for x, c in ((-9.5, "ffae5a"), (8.6, "ffae5a")): s.tube("iron", [[x, 3.7, 10.1], [x, 4.0, 10.6], [x, 3.9, 11.1]], .03, 6); s.lathe("paint", [x, 3.62, 11.1], [[.26, 0], [.2, .14], [.06, .26], [0, .27]], 16, tint=(.10, .22, .20)); s.lathe("glow", [x, 3.62, 11.1], [[0, 0], [.2, .02]], 14, tint=hexc(c), emit=2.4); s.light([x, 3.45, 11.1], hexc(c), 95, .14)
    van(s, -5.2, 13.7)
    for x, z in ((6.4, 15.6), (7.5, 15.7)): s.box("paint", [x - .48, .1, z - .45], [x + .48, 1.05, z + .45], tint=(.10, .24, .17), solid=True); s.box("black", [x - .5, 1.05, z - .48], [x + .5, 1.12, z + .48])
    [s.crate(*q) for q in ((10.8, 11.0, .6, .5, .4), (11.2, 11.7, .5, .4, .35))]; s.drum(-11.6, 11.0, (.4, .12, .08)); s.sack(8.6, 15.8, tint=(.05, .05, .06)); s.sack(9.1, 15.9, tint=(.05, .05, .06)); s.sack(8.9, 15.4, tint=(.06, .06, .07)); s.palm(1.75, 10.55, .7, 10.125); s.palm(-1.75, 10.55, .7, 10.125)
    for i, x in enumerate((3.2, 4.1, 5.0, 5.9)): s.hang(posters[i], (x, 1.1, 10.1), .78, 1.15, "+z", .12, None, .012)
    s.hang(posters[2], (-3.4, 1.1, 10.1), .78, 1.15, "+z", .12, None, .012); s.tube("iron", [[-11.9, 0, 10.2], [-11.9, 5.6, 10.2]], .05, 8); s.tube("iron", [[11.4, 0, 10.2], [11.4, 5.6, 10.2]], .05, 8)
    for x in (-6, -2.5, 3, 7.5): s.window(-1, 0, 0, 0, 0, 0) if False else None
    # ---- the lobby
    W = (.16, .10, .20); K = (.10, .06, .05); s.floor("floor", -5, 10, 5, 0, (.40, .36, .42)); s.lid(-5, 10, 5, 0, (.12, .09, .14)); s.wall((-5, 10), (-5, 0), [(5.5, 7.0), (.7, 2.2)], tint=W, skirt=K); s.wall((5, 10), (5, 0), [(5.5, 7.0)], tint=W, skirt=K); s.wall((-12.2, 0), (12.2, 0), [(-1.1, 1.1)], tint=W, skirt=K)
    s.box("plaster", [-5, 0, 9.8], [-1.1, H, 9.9], tint=W); s.box("plaster", [1.1, 0, 9.8], [5, H, 9.9], tint=W); s.box("plaster", [-1.1, 2.5, 9.8], [1.1, H, 9.9], tint=W)
    s.box("wood", [-2.7, 0, 2.2], [2.7, 2.7, 2.42], tint=(.30, .15, .09), solid=True); [s.box("wood", [x - .02, 0, 2.42], [x + .02, 2.7, 2.45], tint=(.16, .08, .05)) for x in np.arange(-2.6, 2.7, .2)]; s.hang(N, (0, 1.72, 2.46), 3.9, .92, "+z", .5, None); s.hang(N2, (0, 1.30, 2.46), 1.7, .37, "+z", .5, None); s.light([-1.1, 2.1, 3.0], hexc("ffb43a"), 34, .4); s.light([1.1, 2.1, 3.0], hexc("ffb43a"), 34, .4); s.light([0, 1.45, 2.9], hexc("ff2d78"), 16, .3); s.hang(OWN, (0, 1.0, 2.2), 1.9, 1.45, "-z", .07)
    s.box("marble", [-2.0, 0, 3.7], [2.0, 1.0, 4.35], tint=(.10, .09, .12), solid=True); s.box("gold", [-2.06, 1.0, 3.64], [2.06, 1.05, 4.41]); s.strip([-1.95, .10, 4.38], [1.95, .10, 4.38], "ff2d78", 24, .03); s.box("black", [-.35, 1.05, 3.8], [.25, 1.42, 3.84]); s.box("glow", [-.32, 1.09, 3.795], [.22, 1.39, 3.80], tint=hexc("3d6cff"), emit=.7); s.box("cloth", [.7, 1.05, 3.85], [1.05, 1.09, 4.15], tint=(.9, .86, .8)); s.lathe("gold", [1.5, 1.05, 4.0], [[.06, 0], [.06, .01], [.045, .05], [0, .06]], 12)
    s.sofa(-4.25, 8.35, "+x", 2.0); s.sofa(4.25, 8.35, "-x", 2.0); [s.lathe("chrome", [x, 0, 8.35], [[.22, 0], [.22, .02], [.025, .04], [.025, .40]], 16) for x in (-3.1, 3.1)]; [s.lathe("marble", [x, 0, 8.35], [[0, .40], [.42, .40], [.42, .44], [0, .44]], 24, tint=(.8, .78, .8), solid=True) for x in (-3.1, 3.1)]; s.palm(-4.5, 9.45); s.palm(4.5, 9.45); s.palm(4.45, .55, 1.1); s.palm(-4.5, 4.9, .9); s.palm(4.5, 4.9, .9)
    for x, f in ((-4.9, "+x"), (4.9, "-x")):
        for i, z in enumerate((8.95, 8.35, 7.75)): s.record((x, 1.75, z), f, (i + (x > 0)) % 3 != 1)
        for z in (4.2, 3.55, 2.9): s.record((x, 1.75, z), f, z != 3.55)
    s.record((4.9, 1.75, 1.55), "-x"); s.poly("cloth", [[-1.2, .012, 9.4], [1.2, .012, 9.4], [1.2, .012, 5.0], [-1.2, .012, 5.0]], tint=(.42, .05, .16)); [s.poly("gold", [[a, .014, 9.35], [a + .04, .014, 9.35], [a + .04, .014, 5.05], [a, .014, 5.05]]) for a in (-1.14, 1.10)]
    [s.down(x, z, "ffdca8", 21) for x in (-3.6, 0, 3.6) for z in (8.6, 6.2)]; [s.down(x, z, "ffdca8", 19) for x in (-3.8, 3.8) for z in (3.4, 1.2)]; [s.down(x, 1.1, "d8b8ff", 15) for x in (-1.4, 1.4)]
    [s.strip([x, H - .08, 9.7], [x, H - .08, .2], "8a3dff", 22, .03, 1.6) for x in (-4.86, 4.86)]
    # ---- the power room
    G = (.22, .27, .26); s.floor("concrete", -12.2, 10, -5, 3, (.55, .56, .55)); s.lid(-12.2, 10, -5, 3, (.3, .32, .32), "concrete"); s.wall((-12.2, 3), (-5, 3), [], tint=G); s.wall((-12.2, 10), (-12.2, 0), [], tint=G); s.box("plaster", [-12.1, 0, 9.8], [-5.1, H, 9.9], tint=G); s.box("plaster", [-5.13, 0, 7.05], [-5.1, H, 9.9], tint=G); s.box("plaster", [-5.13, 0, 3.1], [-5.1, H, 5.45], tint=G); s.box("plaster", [-12.1, 0, 3.1], [-5.1, H, 3.13], tint=G)
    s.box("steel", [-12.1, .2, 7.2], [-11.7, 2.3, 9.2], tint=(.35, .42, .40), solid=True); s.box("steel", [-12.1, .2, 3.6], [-11.7, 2.3, 5.2], tint=(.35, .42, .40), solid=True); s.box("steel", [-12.1, .6, 5.75], [-11.88, 2.0, 6.75], tint=(.55, .42, .12)); s.hang(POW, (-11.87, 2.12, 6.25), .95, .45, "+x", .12)
    for z in np.arange(7.35, 9.1, .3): [s.box("glow", [-11.705, y, z], [-11.695, y + .03, z + .05], tint=hexc(("3dff7a", "ffb02e", "ff3d3d")[r.integers(3)]), emit=1.8) for y in (1.7, 1.85, 2.0)]
    for z in np.arange(3.75, 5.1, .3): [s.box("glow", [-11.705, y, z], [-11.695, y + .03, z + .05], tint=hexc(("3dff7a", "3dd6ff")[r.integers(2)]), emit=1.8) for y in (1.7, 1.9)]
    [s.tube("iron", [[-11.9, 2.3, z], [-11.9, 2.95, z], [-5.3, 2.95, z]], .035, 6, tint=(.8, .5, .3)) for z in (3.9, 4.2, 8.0, 8.3)]; [s.tube("black", [[-12.0, 2.0, z], [-12.0, 2.8, z + .2], [-12.0, 2.95, 5.0 if z < 6 else 7.6]], .02, 6) for z in (6.0, 6.2, 6.5)]
    rack(s, -7.6, 9.45, 1.9, r); rack(s, -9.9, 9.45, 1.9, r); s.crate(-6.0, 3.6, .7, .5, .4); s.crate(-6.7, 3.65, .6, .5, .4); s.crate(-6.2, 3.62, .5, .4, .35, y=.41, turn=.2, solid=False); s.drum(-8.0, 3.7, (.32, .30, .10)); s.poly("paint", [[-11.6, .012, 7.0], [-10.6, .012, 7.0], [-10.6, .012, 5.5], [-11.6, .012, 5.5]], tint=(.55, .40, .04)); s.floor("concrete", -11.52, 6.92, -10.68, 5.58, (.5, .5, .5), .014)
    for z in (4.6, 8.2): s.group = "roof"; s.box("glow", [-10.4, H - .10, z - .06], [-7.2, H - .06, z + .06], tint=hexc("d4ffe4"), emit=1.7); s.box("steel", [-10.5, H - .06, z - .14], [-7.1, H, z + .14]); s.group = "set"; [s.light([x, H - .3, z], hexc("c8ffe0"), 26, .25) for x in (-10, -7.6)]
    s.light([-11.3, 1.9, 6.25], hexc("ff8a1e"), 8, .2)
    # ---- the archive: first gold record
    s.floor("wood", -12.2, 3, -5, 0, (.4, .26, .2)); s.lid(-12.2, 3, -5, 0, (.2, .15, .15)); s.box("plaster", [-12.1, 0, 2.87], [-5.1, H, 2.9], tint=(.26, .14, .12)); s.box("plaster", [-12.1, 0, .1], [-5.1, H, .13], tint=(.26, .14, .12)); s.box("plaster", [-12.1, 0, .1], [-12.07, H, 2.9], tint=(.26, .14, .12))
    for i, x in enumerate((-10.9, -9.3, -7.7, -6.1)): shelf(s, x, 2.88, 1.4, r, covers); s.hang(covers[i], (x, 1.5, .13), .62, .62, "+z", .05)
    [s.down(x, 1.5, "ffc98a", 20) for x in (-6.4, -8.6)]; s.down(-11.2, 1.5, "ffe2a8", 30); plinth(s, -11.35, 1.5)
    # ---- the studio
    U = (.10, .15, .20); s.floor("wood", 5, 10, 12.2, 0, (.42, .28, .20)); s.lid(5, 10, 12.2, 0, (.07, .08, .10)); s.wall((12.2, 10), (12.2, 0), [], tint=U, skirt=K); s.box("plaster", [5.1, 0, 9.8], [12.1, H, 9.9], tint=U); s.box("plaster", [5.1, 0, .1], [12.1, H, .13], tint=U); s.box("plaster", [5.1, 0, 7.05], [5.13, H, 9.9], tint=U); s.box("plaster", [5.1, 0, .1], [5.13, H, 5.45], tint=U)
    glass(s, 5.1, 12.1, 2.9, 10.6, 11.9, U); s.hang(AIR, (8.0, 2.62, 3.03), .85, .31, "+z", .6); s.light([8.0, 2.6, 3.4], hexc("ff3020"), 10, .2); console(s, 8.6, 4.4); s.box("wood", [11.5, 0, 5.2], [12.1, .9, 7.2], tint=(.35, .2, .13), solid=True); deck(s, 11.8, .9, 6.2); s.hang(PLAY, (12.08, 2.0, 6.2), .9, .25, "-x", .25); s.light([11.3, 1.9, 6.2], hexc("19d3c5"), 14, .2)
    foam(s, 12.07, "-x", .6, 2.4); foam(s, 12.07, "-x", 8.0, 9.7); [foamz(s, x, .13, "+z") for x in (5.6, 7.4, 9.2, 11.0)]; [foamz(s, x, 9.8, "-z") for x in (6.6, 8.2, 9.8)]; s.sofa(5.75, 8.7, "+x", 1.8, (.12, .30, .32)); s.poly("cloth", [[6.6, .012, 9.3], [10.4, .012, 9.3], [10.4, .012, 5.6], [6.6, .012, 5.6]], tint=(.34, .10, .10)); s.poly("cloth", [[6.9, .014, 9.0], [10.1, .014, 9.0], [10.1, .014, 5.9], [6.9, .014, 5.9]], tint=(.10, .16, .24))
    speaker(s, 6.4, 3.35); speaker(s, 10.2, 3.35); mic(s, 8.4, 1.5); plinth(s, 6.0, 1.45); s.hang(covers[6], (5.13, 1.45, 4.2), .7, .7, "+x", .05); [s.hang(covers[7 + i], (12.07, 1.6, 8.0 - i * 9), .1, .1, "-x", 0) for i in ()]
    [s.down(x, z, c, e) for x, z, c, e in ((7.0, 7.6, "7ad8ff", 20), (10.2, 7.6, "7ad8ff", 20), (8.6, 4.9, "ffe0b0", 26), (6.0, 1.45, "ffe2a8", 28), (8.6, 1.4, "b48aff", 18), (11.0, 1.4, "b48aff", 14))]; s.strip([5.2, H - .08, 9.72], [12.0, H - .08, 9.72], "19d3c5", 20, .03, 1.7); s.strip([5.2, H - .08, 3.12], [12.0, H - .08, 3.12], "19d3c5", 18, .03, 1.7)
    # ---- the corridor
    C = (.15, .16, .21); s.floor("floor", -12.2, 0, 12.2, -4, (.34, .36, .44)); s.lid(-12.2, 0, 12.2, -4, (.10, .11, .15)); s.box("plaster", [-12.1, 0, -.13], [-1.12, H, -.1], tint=C); s.box("plaster", [1.12, 0, -.13], [12.1, H, -.1], tint=C); s.wall((-12.2, -4), (12.2, -4), [(-1.05, 1.05)], mat="plaster", tint=C, t=2.45, skirt=(.05, .05, .07)); s.wall((-12.2, 0), (-12.2, -4), [], tint=C); s.wall((12.2, 0), (12.2, -4), [], tint=C)
    for x in (-9.5, 9.5): s.box("steel", [x - .55, .75, -3.9], [x + .55, 1.95, -3.86], tint=(.35, .36, .40)); s.hang(BOTH, (x, 2.1, -3.88), 1.0, .48, "+z", .2); s.light([x, 2.0, -3.2], hexc("ff4a4a"), 15, .2); s.poly("paint", [[x - .6, .012, -2.8], [x + .6, .012, -2.8], [x + .6, .012, -3.75], [x - .6, .012, -3.75]], tint=(.5, .05, .07)); s.floor("floor", x - .54, -2.86, x + .54, -3.69, (.34, .36, .44), .014)
    for x in (-4, 4): [s.box("black", [x - .09, 0, z0], [x + .09, 2.6, z1]) for z0, z1 in ((-.32, -.1), (-3.9, -3.68))]; [s.box("glow", [x - .03, y - .02, z - .005], [x + .03, y + .02, z + .005], tint=hexc("ff2030"), emit=2.) for y in (.3, .75, 1.2, 1.65, 2.1) for z in (-.325, -3.675)]
    s.hang(VAU, (0, 2.62, -3.9), 2.2, .41, "+z", .6, None); s.light([0, 2.5, -3.3], hexc("19d3c5"), 26, .3); [s.down(x, -2, "c4d4ff", 13) for x in (-10.6, -7.2, 7.2, 10.6)]; [s.down(x, -2, "ffd0d8", 12) for x in (-2.4, 2.4)]; [s.strip([a, .16, -3.88], [b, .16, -3.88], "ff2d78", 20, .025, 1.7) for a, b in ((-8.8, -1.4), (1.4, 8.8))]
    for i, x in enumerate((-7.6, -6.2, 6.2, 7.6)): s.record((x, 1.6, -3.9), "+z", i % 2 == 0)
    for i, x in enumerate((-10.4, -8.0, -2.6, 2.6, 8.0, 10.4)): s.hang(covers[(i * 3 + 1) % 10], (x, 1.25, -.13), .75, .75, "-z", .05)
    # ---- the vault
    V = (.42, .36, .26); s.floor("floor", -4.1, -4, 4.1, -11.2, (.62, .55, .42)); s.lid(-4.1, -4, 4.1, -11.2, (.30, .26, .20)); s.wall((-4.1, -4), (-4.1, -11.2), [], mat="steel", tint=V); s.wall((4.1, -4), (4.1, -11.2), [], mat="steel", tint=V); s.wall((-4.1, -11.2), (4.1, -11.2), [], mat="steel", tint=V)
    for q in (-1, 1):
        for z in np.arange(-4.7, -10.9, -.52):
            for y in np.arange(.15, 2.7, .30):
                if abs(z + 7.5) < .5 and q < 0 and .9 < y < 1.9: continue
                a, b = q * 4.0, q * 3.965; s.box("steel", [a, y, z - .24], [b, y + .27, z + .24], tint=np.array((.95, .80, .50)) * r.uniform(.6, 1.15), skip="-y"); s.box("gold", [b, y + .11, z - .03], [b - q * .012, y + .16, z + .03])
    s.record((-3.96, 1.5, -7.5), "+x", True, .17); plinth(s, -3.3, -7.5, .55) if False else None
    for x in (-2.4, 2.4): bars(s, x, -10.3)
    s.lathe("marble", [0, 0, -9], [[.55, 0], [.55, .10], [.36, .14], [.32, .9], [.44, .96], [.44, 1.0], [0, 1.0]], 28, tint=(.12, .10, .12), solid=True); s.lathe("gold", [0, 0, -9], [[.445, .97], [.455, .985], [.445, 1.0]], 28); s.lathe("glow", [0, .02, -9], [[.62, 0], [.66, .01], [.70, 0]], 32, tint=hexc("ffd24a"), emit=2.0); s.down(0, -9, "fff2cc", 44, r=.05); [s.down(x, z, "ffcf7a", 9) for x in (-2.4, 2.4) for z in (-5.6, -7.6, -10)]; s.strip([-3.9, H - .08, -11.05], [3.9, H - .08, -11.05], "ffb21a", 14, .03, 1.2)
    # the vault's own door: round, thick, on a hinge
    s.group = "gate0"; z = -4.0; [s.lathe("steel", [0, 1.22, z], p[::-1], 40, tint=t, axis="z") for p, t in (([[0, .17], [.80, .17], [.80, .13], [1.02, .13], [1.02, -.12], [0, -.12]], (.62, .62, .66)),)]; s.box("steel", [-1.04, .0, z - .09], [1.04, 2.44, z + .09], tint=(.42, .42, .46)); s.lathe("gold", [0, 1.22, z], [[.90, .175], [.86, .185], [.80, .175]], 40, axis="z"); [s.lathe("chrome", [.66 * math.cos(a), 1.22 + .66 * math.sin(a), z], [[.05, .16], [.05, .21], [0, .21]], 10, axis="z") for a in np.arange(0, 6.2, math.pi / 5)]
    s.lathe("chrome", [0, 1.22, z], [[.07, .16], [.07, .30], [0, .30]], 14, axis="z"); [s.tube("chrome", [[0, 1.22, z + .27], [.40 * math.cos(a), 1.22 + .40 * math.sin(a), z + .27]], .018, 6) for a in np.arange(.3, 6.4, math.pi / 2.5)]; s.group = "set"
    s.gates = [{"box": [-1.05, -4.15, 1.05, -3.8, 2.5], "up": 0, "hinge": [1.04, -4.0], "turn": 1.75}]
    # the sky and the houses behind the wall
    for i in range(16):
        x = r.uniform(-30, 30); d = r.uniform(3, 9); w = r.uniform(4, 9); h = r.uniform(8, 19); zz = 19 + d; s.box("concrete", [x - w / 2, 0, zz], [x + w / 2, h, zz + 5], tint=(.10, .10, .17), skip="-y")
        for y in np.arange(5, h - 1, 1.6):
            for k in range(int(w / 1.3)):
                if r.random() < .3: a = x - w / 2 + .5 + k * 1.3; s.poly("glow", [[a + .6, y, zz - .02], [a, y, zz - .02], [a, y + .8, zz - .02], [a + .6, y + .8, zz - .02]], tint=hexc(["ffb45a", "ffd08a", "9ad0ff", "ff7ab0"][r.integers(4)]), emit=r.uniform(.2, .7))
    s.panels = [((0, 14, 13.4), (0, -1, 0), 26, 8, (.35, .45, 1.0), 420)]
    told = {"starts": [[.4, 12.6], [1.5, 13.3], [-.6, 13.4], [2.4, 12.5]], "van": [-1.9, 13.7], "lever": [-11.80, 1.25, 6.25], "wheels": [[-9.5, 1.3, -3.84], [9.5, 1.3, -3.84]], "lasers": [-4.0, 4.0], "laser_z": [-.33, -3.67], "eye": [0, 2.35, -.35], "play": [11.62, 1.08, 6.2], "vault": [0, -4.0], "tape": [0, 1.0, -9.0], "golds": [[-11.35, 1.12, 1.5], [6.0, 1.12, 1.45], [-3.86, 1.5, -7.5]], "round": [[-3.5, 6.9, 2], [-3.2, 5.0, 0], [-3.7, 1.5, 2], [3.6, 1.4, 1], [3.3, 5.0, 0], [2.9, 6.9, 2], [0, 7.2, 1]], "tempt": [[3.6, 6.2], [6.0, 6.2], [10.7, 6.25]]}
    return s, dict(sky=(.012, .014, .035), extra={"wet": True, "sky": "0b0a1c", "job": told})
# ---- things
def plinth(s, x, z, h=1.0, r=.24): s.lathe("marble", [x, 0, z], [[r * 1.15, 0], [r * 1.15, .08], [r, .10], [r, h - .06], [r * 1.12, h - .03], [r * 1.12, h], [0, h]], 22, tint=(.12, .10, .13), solid=True); s.lathe("gold", [x, 0, z], [[r * 1.125, h - .02], [r * 1.14, h - .01], [r * 1.125, h]], 22)
def van(s, x, z):                                              # x is its middle; it looks west, its doors open to the east
    c = (.52, .20, .05); L, Wd = 2.35, .98; prof = [(-L, .55), (-L, 1.0), (-L + .35, 1.18), (-L + .95, 1.98), (-L + 1.25, 2.12), (L, 2.12), (L, .45), (-L, .45)]
    for q in (-1, 1):
        P = [[x + a, y, z + q * Wd] for a, y in prof[1:7]] + [[x - L, .45, z + q * Wd]]; s.poly("paint", P if q < 0 else P[::-1], tint=c); st = [[x - L + .1, .98], [x + L, .98], [x + L, 1.16], [x - L + .32, 1.16]]; S = [[a, y, z + q * (Wd + .004)] for a, y in st]; s.poly("paint", S if q > 0 else S[::-1], tint=(.9, .78, .5)); S = [[a, y - .22, z + q * (Wd + .004)] for a, y in st]; s.poly("paint", S if q > 0 else S[::-1], tint=(.75, .30, .06))
        W_ = [[x - L + .62, 1.24], [x - L + 1.55, 1.24], [x - L + 1.55, 1.90], [x - L + 1.08, 1.90]]; S = [[a, y, z + q * (Wd + .006)] for a, y in W_]; s.poly("pane", S if q > 0 else S[::-1], tint=(.03, .04, .06))
        for a in (-1.45, 1.35): s.lathe("black", [x + a, .36, z + q * (Wd - .12)], [[0, .14 * q], [.22, .14 * q], [.35, .12 * q], [.36, -.08 * q], [0, -.08 * q]] if q < 0 else [[0, -.08], [.36, -.08], [.35, .12], [.22, .14], [0, .14]], 20, axis="z"); s.lathe("chrome", [x + a, .36, z + q * (Wd + .025)], [[.2, 0], [.18, .01 * q], [.06, .025 * q], [0, .03 * q]] if q < 0 else [[0, .03], [.06, .025], [.18, .01], [.2, 0]], 14, axis="z")
    for (a, y), (b, v) in zip(prof[1:5], prof[2:6]): m = "pane" if (a, y) == prof[2] else "paint"; s.poly(m, [[x + a, y, z - Wd], [x + a, y, z + Wd], [x + b, v, z + Wd], [x + b, v, z - Wd]], tint=c if m == "paint" else (.03, .04, .06))
    s.poly("paint", [[x - L, .45, z - Wd], [x - L, .45, z + Wd], [x - L, 1.0, z + Wd], [x - L, 1.0, z - Wd]], tint=c); s.box("chrome", [x - L - .1, .38, z - Wd], [x - L, .54, z + Wd]); [s.lathe("chrome", [x - L - .02, .78, z + q * .7], [[0, -.03], [.10, -.02], [.12, .02]][::-1], 14, axis="x") for q in (-1, 1)]
    # inside: a floor, sides and a lamp
    F = (.16, .13, .12); s.box("wood", [x - .6, .50, z - Wd + .05], [x + L, .56, z + Wd - .05], tint=(.4, .3, .22)); [s.poly("cloth", P, tint=F) for P in ([[x - .6, .56, z - Wd + .03], [x + L, .56, z - Wd + .03], [x + L, 2.06, z - Wd + .03], [x - .6, 2.06, z - Wd + .03]], [[x + L, .56, z + Wd - .03], [x - .6, .56, z + Wd - .03], [x - .6, 2.06, z + Wd - .03], [x + L, 2.06, z + Wd - .03]], [[x - .6, .56, z + Wd], [x - .6, .56, z - Wd], [x - .6, 2.06, z - Wd], [x - .6, 2.06, z + Wd]], [[x - .6, 2.06, z + Wd], [x - .6, 2.06, z - Wd], [x + L, 2.06, z - Wd], [x + L, 2.06, z + Wd]])]
    s.light([x + 1.5, 1.85, z], hexc("ffcf8a"), 34, .15); s.box("glow", [x + 1.3, 2.03, z - .15], [x + 1.7, 2.055, z + .15], tint=hexc("ffcf8a"), emit=2.2); s.crate(x + .1, z - .5, .5, .4, .3, y=.56, solid=False); s.crate(x + .1, z + .45, .6, .5, .35, y=.56, solid=False); s.box("black", [x + .5, .56, z + .5], [x + 1.0, 1.1, z + .9]); s.box("chrome", [x + L, .36, z - Wd], [x + L + .1, .50, z + Wd])
    for q in (-1, 1): a = x + L; s.box("paint", [a - .02, .5, z + q * Wd], [a + .92, 2.08, z + q * (Wd + .05)], tint=c); s.box("pane", [a + .2, 1.3, z + q * (Wd - .003)], [a + .75, 1.85, z + q * (Wd + .053)], tint=(.03, .04, .06)); s.solids.append([a, min(z + q * Wd, z + q * (Wd + .06)), a + .92, max(z + q * Wd, z + q * (Wd + .06)), 2.1]); s.box("glow", [a - .01, .62, z + q * (Wd - .12)], [a + .01, .86, z + q * (Wd - .02)], tint=hexc("ff2020"), emit=1.4)
    s.solids.append([x - L - .1, z - Wd, x + L + .08, z + Wd, 2.1])
def rack(s, x, z, w, r):                                       # shelves full of tape boxes, back to the south wall
    for y in (.1, .65, 1.2, 1.75): s.box("steel", [x - w / 2, y, z - .25], [x + w / 2, y + .04, z + .3], tint=(.4, .42, .42))
    [s.box("steel", [x + a - .02, 0, z + b - .02], [x + a + .02, 2.2, z + b + .02], tint=(.4, .42, .42)) for a in (-w / 2, w / 2) for b in (-.23, .28)]
    for y in (.14, .69, 1.24, 1.79):
        a = x - w / 2 + .05
        while a < x + w / 2 - .12:
            k = r.uniform(.05, .11)
            if r.random() < .85: s.box("paint", [a, y, z - .16], [a + k, y + .30, z + .2], tint=[(.42, .12, .08), (.10, .22, .30), (.55, .42, .18), (.32, .30, .27), (.12, .10, .10)][r.integers(5)], skip="-y")
            a += k + .008
    s.solids.append([x - w / 2, z - .26, x + w / 2, z + .35, 2.2])
def shelf(s, x, z, w, r, covers):                               # records, back to z
    s.box("wood", [x - w / 2, 0, z - .36], [x + w / 2, 2.3, z], tint=(.10, .06, .05)); s.solids.append([x - w / 2, z - .38, x + w / 2, z, 2.3])
    for y in (.12, .55, .98, 1.41, 1.84):
        s.box("wood", [x - w / 2, y - .03, z - .40], [x + w / 2, y, z - .36], tint=(.36, .22, .14)); a = x - w / 2 + .03
        while a < x + w / 2 - .04: k = r.uniform(.012, .03); s.box("paint", [a, y, z - .39 - r.uniform(0, .01)], [a + k, y + .33, z - .36], tint=r.dirichlet((1, 1, 1)) * r.uniform(.4, 1.1), skip="-y +z"); a += k + .002
def glass(s, x0, x1, z, d0, d1, tint):                         # the booth: a low wall, a frame, a doorway
    s.box("plaster", [x0, 0, z - .06], [d0, .95, z + .06], tint=tint); s.box("plaster", [x0, 2.35, z - .06], [x1, H, z + .06], tint=tint); s.box("wood", [x0, .95, z - .09], [d0, 1.0, z + .09], tint=(.3, .17, .11)); s.box("plaster", [d1, 0, z - .06], [x1, 2.35, z + .06], tint=tint); [s.box("wood", [q - .04, .95 if q < d0 - .1 else 0, z - .07], [q + .04, 2.35, z + .07], tint=(.3, .17, .11)) for q in (x0 + .04, (x0 + d0) / 2, d0, d1)]; s.solids += [[x0, z - .06, d0, z + .06, 1.0], [d1, z - .06, x1, z + .06, H]]; s.solids.append([x0, z - .02, d0, z + .02, 1.001])
def console(s, x, z):                                          # the mixing desk; you sit south of it, looking north through the glass
    w = 3.2; s.box("wood", [x - w / 2, 0, z - .45], [x - w / 2 + .08, .98, z + .5], tint=(.35, .2, .12)); s.box("wood", [x + w / 2 - .08, 0, z - .45], [x + w / 2, .98, z + .5], tint=(.35, .2, .12)); s.box("black", [x - w / 2 + .08, .1, z - .4], [x + w / 2 - .08, .72, z + .1]); top = [[x - w / 2 + .08, .76, z + .5], [x + w / 2 - .08, .76, z + .5], [x + w / 2 - .08, .96, z - .30], [x - w / 2 + .08, .96, z - .30]]; s.poly("paint", top, tint=(.10, .10, .115)); s.poly("paint", [top[3], top[2], [x + w / 2 - .08, 1.18, z - .42], [x - w / 2 + .08, 1.18, z - .42]], tint=(.07, .07, .08)); s.box("black", [x - w / 2 + .08, .1, z - .45], [x + w / 2 - .08, 1.18, z - .42]); s.solids.append([x - w / 2, z - .45, x + w / 2, z + .5, 1.18]); r = s.rng
    for i in range(24):
        a = x - w / 2 + .17 + i * .122; c = [hexc("ff8a1e"), hexc("19d3c5"), hexc("ff3d8b"), hexc("ffe14a")][i // 6]; k = r.uniform(.05, .3); L = lambda t: (.76 + .20 * t, z + .5 - .80 * t); y, q = L(k + .02); s.box("paint", [a - .02, y, q - .025], [a + .02, y + .025, q + .025], tint=(.8, .78, .74)); [s.lathe("paint", [a, L(t)[0], L(t)[1]], [[.018, 0], [.016, .02], [0, .022]], 7, tint=c) for t in (.5, .62, .74, .86)]
        for j in range(r.integers(2, 7)): s.poly("glow", [[a - .02, .99 + j * .027, z - .318 - j * .0147], [a + .02, .99 + j * .027, z - .318 - j * .0147], [a + .02, 1.01 + j * .027, z - .329 - j * .0147], [a - .02, 1.01 + j * .027, z - .329 - j * .0147]], tint=hexc("3dff7a" if j < 4 else "ffb02e"), emit=1.5)
    s.lathe("cloth", [x + .3, 0, z + 1.35], [[.02, .42], [.27, .44], [.28, .52], [0, .54]], 18, tint=(.08, .08, .10)); s.lathe("chrome", [x + .3, 0, z + 1.35], [[.28, .02], [.05, .08], [.03, .42]], 10); s.box("cloth", [x + .05, .62, z + 1.58], [x + .55, 1.12, z + 1.65], tint=(.08, .08, .10)); s.rounds.append([x + .3, z + 1.35, .28, 1.1])
def deck(s, x, y, z):                                         # the big tape machine
    s.box("steel", [x - .22, y, z - .5], [x + .2, y + .12, z + .5], tint=(.5, .5, .52)); s.box("steel", [x + .05, y, z - .5], [x + .25, y + .85, z + .5], tint=(.62, .62, .65))
    for q in (-.24, .24): s.lathe("chrome", [x + .045, y + .56, z + q], [[.03, -.03], [.20, -.03], [.205, -.02], [.205, 0]][::-1], 26, axis="x"); s.lathe("black", [x + .04, y + .56, z + q], [[.07, -.028], [.15, -.028]][::-1], 22, axis="x")
    s.box("glow", [x + .04, y + .18, z - .3], [x + .05, y + .28, z - .08], tint=hexc("ffd08a"), emit=1.2); s.box("glow", [x + .04, y + .18, z + .08], [x + .05, y + .28, z + .3], tint=hexc("ffd08a"), emit=1.2)
def speaker(s, x, z):
    s.box("wood", [x - .26, 0, z - .2], [x + .26, 1.25, z + .2], tint=(.10, .07, .06), solid=True); [s.lathe("foam", [x, y, z + .205], [[0, -.03], [.06, -.03], [k * .85, .0], [k, .012]], 22, axis="z", tint=(.12, .12, .14)) for y, k in ((.42, .19), (.85, .12))]; s.lathe("gold", [x, .42, z + .21], [[.19, 0], [.205, .008], [.21, 0]], 22, axis="z")
def mic(s, x, z): s.lathe("black", [x, 0, z], [[.18, 0], [.18, .02], [.02, .04], [.015, 1.45]], 12); s.tube("black", [[x, 1.45, z], [x, 1.52, z + .12]], .012, 6); s.lathe("chrome", [x, 1.52, z + .16], [[0, -.10], [.04, -.09], [.045, .06], [.035, .09], [0, .10]], 12); s.lathe("foam", [x, 1.52, z + .34], [[0, 0], [.09, 0]], 16, axis="z", tint=(.1, .1, .1)); s.rounds.append([x, z, .18, 1.5])
def foam(s, x, face, z0, z1):
    q = -1 if face == "-x" else 1
    for z in np.arange(z0, z1 - .1, .3):
        for y in np.arange(.9, 2.4, .3):
            c = [x + q * .07, y + .15, z + .15]; P = [[x, y, z], [x, y, z + .29], [x, y + .29, z + .29], [x, y + .29, z]]; [s.poly("foam", [P[i], P[(i + 1) % 4], c] if q > 0 else [P[(i + 1) % 4], P[i], c], tint=(.16, .10, .22)) for i in ((0, 1, 2, 3) if q > 0 else (0, 1, 2, 3))] if False else [s.poly("foam", ([P[i], P[(i + 1) % 4], c] if q < 0 else [P[(i + 1) % 4], P[i], c]), tint=(.16, .10, .22)) for i in range(4)]
def foamz(s, x, z, face):
    q = 1 if face == "+z" else -1
    for a in np.arange(x - .45, x + .4, .3):
        for y in np.arange(.9, 2.4, .3): c = [a + .145, y + .145, z + q * .07]; P = [[a, y, z], [a + .29, y, z], [a + .29, y + .29, z], [a, y + .29, z]]; [s.poly("foam", [P[i], P[(i + 1) % 4], c] if q > 0 else [P[(i + 1) % 4], P[i], c], tint=(.16, .10, .22)) for i in range(4)]
def bars(s, x, z):
    s.box("wood", [x - .6, 0, z - .4], [x + .6, .16, z + .4], tint=(.4, .28, .2)); s.solids.append([x - .6, z - .4, x + .6, z + .4, .9])
    for l in range(6):
        for i in range(6 - l):
            for j in range(2): a = x - .5 + (i + l * .5) * .17; b = z - .3 + j * .32; y = .16 + l * .085; s.poly("gold", [[a, y, b + .28], [a + .15, y, b + .28], [a + .125, y + .075, b + .26], [a + .025, y + .075, b + .26]]); s.poly("gold", [[a + .15, y, b], [a, y, b], [a + .025, y + .075, b + .02], [a + .125, y + .075, b + .02]]); s.poly("gold", [[a + .025, y + .075, b + .26], [a + .125, y + .075, b + .26], [a + .125, y + .075, b + .02], [a + .025, y + .075, b + .02]]); s.poly("gold", [[a, y, b], [a, y, b + .28], [a + .025, y + .075, b + .26], [a + .025, y + .075, b + .02]]); s.poly("gold", [[a + .15, y, b + .28], [a + .15, y, b], [a + .125, y + .075, b + .02], [a + .125, y + .075, b + .26]])
if __name__ == "__main__":
    out = sys.argv[1]; size = int(sys.argv[2]) if len(sys.argv) > 2 else 2048; smp = int(sys.argv[3]) if len(sys.argv) > 3 else 48; os.makedirs(out, exist_ok=True); s, k = job(); s.sheet(f"{out}/goldtooth_signs.jpg"); s.finish("goldtooth", out, MATS, None, size=size, samples=smp, tight=True, **k)
