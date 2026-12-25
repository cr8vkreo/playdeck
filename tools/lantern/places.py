# The three places of Lantern Row.   places.py NAME OUT_DIR [size samples]
import sys, os, math, numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from build import Place, hexc
K = lambda t, size, **k: {"tex": t, "size": size, "rough": .85, **k}
MATS = {
 "asphalt": K("asphalt", 2.6, rough=.62, wet=.75, mean=(.09, .09, .1)), "slab": K("tile", 1.6, rough=.6, wet=.55, mean=(.2, .19, .18), dull=.45), "brick": K("brick", 1.7, mean=(.22, .11, .08)), "concrete": K("concrete", 2.4, mean=(.34, .33, .31)), "plaster": K("concrete", 3.1, mean=(.36, .33, .28)), "wood": K("wood", 1.1, rough=.7, mean=(.24, .15, .09)), "iron": K("iron", .9, rough=.55, metal=.6, mean=(.16, .15, .14)), "steel": K("steel", .8, rough=.3, metal=.55, tint=[.42, .43, .45], mean=(.45, .46, .48)), "cloth": K("cloth", .5, rough=.95, mean=(.4, .38, .35)), "cloth2": K("cloth", .6, rough=.95, mean=(.4, .38, .35), two=True),
 "tile": K("tile", .9, rough=.25, mean=(.55, .56, .54)), "marble": K("marble", 2.0, rough=.12, wet=.35, mean=(.55, .54, .52)), "paint": {"rough": .5, "size": 1.0, "mean": (.35, .35, .35)}, "black": {"rough": .5, "size": 1.0, "tint": [.03, .03, .035], "mean": (.03, .03, .03)}, "red": {"rough": .6, "size": 1.0, "tint": [.42, .04, .03], "mean": (.42, .04, .03)}, "gold": {"rough": .35, "metal": .8, "size": 1.0, "tint": [.75, .5, .18], "mean": (.6, .42, .16)}, "glow": {"glow": True, "size": 1.0, "mean": (.5, .4, .3)}, "pane": {"rough": .08, "size": 1.0, "mean": (.04, .05, .07)}, "signs": {"tex": "SIGNS", "size": 1.0, "rough": .5, "mean": (.3, .15, .12)},
}
ORANGE, YELLOW, RED, GREEN = ((.95, .42, .06), .055), ((.95, .78, .16), .05), ((.72, .06, .05), .05), ((.25, .5, .12), .075)
AWN = [(.42, .06, .05), (.07, .17, .30), (.09, .26, .16), (.48, .28, .06)]
def front(s, side, X, z0, z1, h, wall, tint, floors, r, balcony=False, low=True):
    """One house front along the street, from z0 (nearer) to z1 (further), its wall at |x| = X."""
    x = side * X; W = z0 - z1; back = side * (X + 5)
    s.box(wall, [min(x, back), 3.15, z1], [max(x, back), h, z0], tint=tint, skip="-y " + ("+x" if side > 0 else "-x")); s.box("concrete", [x, 3.05, z1], [x - side * .12, 3.27, z0], tint=(.75, .72, .68)); s.box("concrete", [x + side * .3, h, z1 - .05], [x - side * .22, h + .22, z0 + .05], tint=(.6, .58, .55))
    for f in range(floors):
        y = 3.75 + f * 2.9; n = max(1, int(W / 1.9))
        for i in range(n):
            z = z0 - W * (i + .5) / n; lit = r.choice(["ffb45a", "ffd08a", "f5903a", None, None, None, "9ad0ff"]); s.window(side, x, y, z, 1.0, 1.35, lit)
            if r.random() < .28: s.aircon(side, x, y - .75, z + .1)
        if balcony and f == 0:
            s.box("concrete", [x, y - .28, z1 + .5], [x - side * .85, y - .14, z0 - .5]); s.rail((x - side * .82, z0 - .5), (x - side * .82, z1 + .5), .9, y - .14)
            for i in range(int(W / .8)):
                if r.random() < .6: z = z0 - .8 - i * .75; s.tube("black", [[x, y + 1.5, z], [x - side * .9, y + 1.45, z]], .012) if i % 2 == 0 else None; c = [(.55, .5, .44), (.16, .24, .38), (.5, .12, .1), (.2, .3, .24)][r.integers(4)]; s.poly("cloth2", [[x - side * .15, y + .55, z], [x - side * .72, y + .5, z], [x - side * .75, y + 1.46, z], [x - side * .12, y + 1.48, z]], tint=c)
    pz = z1 + .18; s.tube("iron", [[x - side * .09, .1, pz], [x - side * .09, h, pz]], .05, 8, tint=(.6, .5, .4))
def shop(s, side, X, z0, z1, kind, sign, tint, r, awn=None):
    """The ground floor: what is open, what is shut."""
    x = side * X; lo, hi = z1, z0; m = (lo + hi) / 2; out = lambda d: x - side * d
    s.box("concrete", [x, 0, hi - .28], [out(.10), 3.1, hi], tint=(.5, .47, .44)); s.box("concrete", [x, 0, lo], [out(.10), 3.1, lo + .28], tint=(.5, .47, .44)); a, b = lo + .28, hi - .28
    if kind == "shut":
        s.shutter(b, a, .12, 2.5, x, -side, tint=tint, dx=True); s.box("concrete", [x, 2.5, a], [out(.08), 3.1, b], tint=(.55, .5, .46)); s.box("concrete", [x, 0, a], [out(.2), .12, b])
    else:                                          # an open room behind, with something in it
        d = 2.2; q = x + side * d; c = {"noodle": ("tile", (.9, .82, .7)), "tea": ("wood", (.6, .42, .3)), "herbs": ("wood", (.55, .36, .24)), "cloth": ("plaster", (.8, .74, .62))}[kind]
        s.poly(c[0], [[q, 0, b], [q, 0, a], [q, 2.7, a], [q, 2.7, b]] if side < 0 else [[q, 0, a], [q, 0, b], [q, 2.7, b], [q, 2.7, a]], tint=c[1]); s.box(c[0], [x, 0, a - .05], [q, 2.7, a], tint=c[1]); s.box(c[0], [x, 0, b], [q, 2.7, b + .05], tint=c[1]); s.box("plaster", [min(x, q), 2.7, a], [max(x, q), 2.8, b], tint=(.5, .45, .4)); s.box("slab", [min(x, q), -.1, a], [max(x, q), .02, b], tint=(.7, .62, .55)); s.box("wood", [x, 2.45, a], [out(.1), 3.1, b], tint=(.35, .2, .13))
        s.bulb(x + side * .9, 2.15, m, 2.7, e=42, col="ffb765"); 
        if W_ := abs(b - a): s.bulb(x + side * 1.4, 2.2, m + W_ * .3, 2.7, e=22, col="ffb765")
        if kind == "noodle":
            s.box("wood", [x + side * .25, 0, a + .25], [x + side * .7, 1.02, b - .25], tint=(.5, .3, .2)); s.box("steel", [x + side * .12, 1.02, a + .2], [x + side * .78, 1.07, b - .2]); [s.lathe("steel", [x + side * .5, 1.07, z], [[.20, 0], [.21, .26], [.23, .27], [.19, .26], [.19, .20], [0, .20]], 16) for z in (m - .5, m + .1)]; [s.lathe("paint", [x + side * .4, 1.07, z], [[.04, 0], [.10, .07], [.09, .07], [0, .03]], 12, tint=(.8, .78, .72)) for z in np.arange(m + .5, b - .4, .24)]; [s.stool(out(.38), z) for z in np.arange(a + .55, b - .3, .72)]
        else:
            for y in (.5, 1.0, 1.5, 2.0):
                s.box("wood", [q - side * .02, y, a + .1], [q - side * .38, y + .04, b - .1], tint=(.45, .28, .18)); z = a + .22
                while z < b - .2:
                    w = r.uniform(.07, .13); col = [(.55, .1, .08), (.62, .5, .3), (.12, .24, .34), (.2, .32, .2), (.7, .66, .56), (.3, .16, .1)][r.integers(6)]
                    if kind == "cloth": s.lathe("cloth", [q - side * .2, y + .11, z], [[0, -.16], [.07, -.16], [.07, .16], [0, .16]], 9, tint=col, axis="x")
                    else: s.lathe("paint", [q - side * .2, y + .04, z], [[w * .8, 0], [w, .06], [w, .16], [w * .55, .22], [w * .6, .26], [0, .27]], 10, tint=col)
                    z += w * 2 + .05
            s.box("wood", [x + side * .3, 0, a + .1], [x + side * .85, .95, m + .1], tint=(.42, .26, .17))
        s.solids.append([min(x, q) - (0 if side > 0 else .0), a, max(x, q), b, 1.0])
    if sign is not None: P = [[out(.16), 2.55, b - .1], [out(.16), 2.55, a + .1], [out(.24), 3.05, a + .1], [out(.24), 3.05, b - .1]]; w = min(abs(b - a) - .2, 1.35); P = [[P[0][0], 2.55, m + w / 2 * (1 if side < 0 else -1)], [P[0][0], 2.55, m - w / 2 * (1 if side < 0 else -1)], [P[2][0], 3.08, m - w / 2 * (1 if side < 0 else -1)], [P[2][0], 3.08, m + w / 2 * (1 if side < 0 else -1)]]; s.board(sign, P, emit=.25)
    if awn: s.awning(x, out(1.5), lo + .15, hi - .15, 2.5, .42, awn, side)
def hang_sign(s, i, side, X, y, z, w=.55, h=1.76, emit=.5):       # a tall board that sticks out over the street
    x = side * (X - .15); q = x - side * w; a, b = sorted((x, q)); s.board(i, [[a, y, z], [b, y, z], [b, y + h, z], [a, y + h, z]], emit=emit, thick=.12); s.tube("iron", [[side * X, y + h + .06, z - .06], [q, y + h + .06, z - .06]], .018); s.light([(a + b) / 2, y + h / 2, z + .45], hexc("ff9a60"), 7, .3); s.light([(a + b) / 2, y + h / 2, z - .6], hexc("ff9a60"), 5, .3)
def across(s, z, X, n=5, y=4.3, sag=.7, col="ff5a24", e=30, k=.2):       # lanterns on a line over the street
    P = s.cable((-X, y + .35, z), (X, y + .35, z), sag, .01, n=25); [s.lantern(P[i][0], P[i][1] - k * 2.2, z, k * s.rng.uniform(.85, 1.15), col, e, cord=P[i][1]) for i in np.linspace(2, 22, n).astype(int)]
def arch(s, z, X, y, tint=(1, 1, 1), sign=None, wide=1.75, wall="brick", up=2.75):   # a wall across the street with a way through, and a roller door in it
    for a, b in ((-X, -wide), (wide, X)): s.box(wall, [a, 0, z - .35], [b, y, z + .35], tint=tint, solid=True)
    s.box(wall, [-wide, up, z - .35], [wide, y, z + .35], tint=tint); s.box("concrete", [-X, y, z - .45], [X, y + .2, z + .45], tint=(.7, .66, .62)); [s.box("concrete", [q * wide - .12, 0, z - .42], [q * wide + .12, up + .1, z + .42], tint=(.6, .57, .53)) for q in (-1, 1)]
    s.lathe("iron", [0, up + .0, z], [[0, -wide], [.2, -wide], [.2, wide], [0, wide]], 14, axis="x", tint=(.5, .5, .5))
    if sign is not None: s.board(sign, [[-.9, y - .95, z + .42], [.9, y - .95, z + .42], [.9, y - .25, z + .42], [-.9, y - .25, z + .42]], emit=.45); [s.bulb(q, y - .1, z + .75, y + .2, e=14) for q in (-.6, .6)]
    i = len(s.gates); s.group = f"gate{i}"; s.shutter(-wide, wide, .04, up, z, 1, tint=(.35, .42, .44)); s.shutter(-wide, wide, .04, up, z - .06, -1, tint=(.35, .42, .44)); s.box("iron", [-wide, 0, z - .07], [wide, .08, z + .04]); s.group = "set"; s.gates.append({"box": [-wide, z - .2, wide, z + .2, up], "up": up - .1})
def row():
    s = Place(4); r = np.random.default_rng(11); X = 4.6; s.bound = [-4.5, 3.2, 4.5, -68.0]
    S_ = s.sign; n1 = S_("麵", "HAND PULLED", tall=True); n2 = S_("茶", "TEA", "123b30", "f0dca0", True); n3 = S_("藥", "HERBS", "f0e6cc", "8a1a12", True); n4 = S_("酒", "WINE", "7a1512", "ffd9a0", True); n5 = S_("布", "CLOTH", "14304e", "e8e4d8", True); n6 = S_("海鮮", "FRESH FISH", "0f3a4a", "dff2f0", True); n7 = S_("旅館", "ROOMS", "3c1048", "ffb8e0", True)
    b1 = S_("麵館", "Noodles all night"); b2 = S_("茶室", "Old Pot tea house", "123b30", "f0dca0"); b3 = S_("藥舖", "Roots and herbs", "efe4c8", "8a1a12"); b4 = S_("布莊", "Cloth by the yard", "14304e", "e8e4d8"); b5 = S_("燈籠街", "LANTERN ROW", "5c0f0d", "ffcf80"); b6 = S_("街市", "COVERED MARKET", "0f3a34", "f2e6c2"); b7 = S_("肉", "HASK & SON  BUTCHERS", "e8e2d4", "8a120e"); b8 = S_("", "NO CREDIT", "d8d0bc", "2a2420", False, 2); b9 = S_("魚", "Today's catch", "0f3a4a", "dff2f0")
    # the street
    s.poly("asphalt", [[-3.0, 0, 6], [3.0, 0, 6], [3.0, 0, -18], [-3.0, 0, -18]]); [s.poly("slab", P, tint=(.62, .6, .58)) for P in ([[-X - 2.4, 0, 6], [-3.0, 0, 6], [-3.0, 0, -18], [-X - 2.4, 0, -18]], [[3.0, 0, 6], [X + 2.4, 0, 6], [X + 2.4, 0, -18], [3.0, 0, -18]])]
    [s.box("concrete", [q * 3.0 - .07, -.02, -18], [q * 3.0 + .07, .035, 6], tint=(.55, .53, .5)) for q in (-1, 1)]
    s.box("brick", [-X - 1, 0, 3.6], [X + 1, 6.5, 4.0], tint=(.7, .7, .7)); s.shutter(-2, 2, .05, 2.9, 3.55, -1, tint=(.3, .32, .33))
    L = [(3.4, -1.4, "shut", None, None), (-1.4, -6.0, "noodle", b1, AWN[0]), (-6.0, -10.4, "herbs", b3, None), (-10.4, -13.6, "shut", None, None), (-13.6, -17.6, "tea", b2, AWN[2])]
    R = [(3.4, -.6, "tea", b2, None), (-.6, -5.2, "shut", None, None), (-5.2, -9.4, "cloth", b4, AWN[1]), (-9.4, -13.0, "herbs", b3, None), (-13.0, -17.6, "shut", None, None)]
    for side, D in ((-1, L), (1, R)):
        for i, (a, b, kind, sg, aw) in enumerate(D):
            shop(s, side, X, a, b, kind, sg, [(.38, .42, .44), (.42, .36, .3), (.3, .38, .36)][i % 3], r, aw); w = ["brick", "plaster", "plaster", "brick", "plaster"][(i + (side > 0)) % 5]; front(s, side, X, a, b, [9.6, 8.6, 11.2, 8.2, 9.8][(i * 2 + (side > 0)) % 5], w, [(1, 1, 1), (.95, .82, .62), (.62, .78, .72), (1.1, .9, .85), (.9, .62, .52)][(i + 2 * (side > 0)) % 5], 2 + (i % 2), r, balcony=(i + (side > 0)) % 2 == 0)
    for i, side, y, z, w, h in ((n1, -1, 3.5, -1.8, .55, 1.76), (n5, 1, 3.6, -5.0, .6, 1.9), (n3, -1, 4.1, -7.6, .5, 1.6), (n4, 1, 3.5, -10.2, .55, 1.76), (n2, -1, 3.7, -13.4, .6, 1.9), (n7, 1, 4.6, -14.6, .7, 2.2), (n6, 1, 4.0, 1.0, .55, 1.76)): hang_sign(s, i, side, X, y, z, w, h)
    for z, e in ((1.2, 26), (-3.4, 30), (-7.6, 30), (-11.8, 30), (-15.6, 26)): across(s, z, X, 5, 4.2 + r.uniform(-.2, .5), .7, "ff5a24" if z != -7.6 else "ffb040", e)
    s.stall(-1, -4.45, 1.9, -.6, [ORANGE, GREEN], AWN[3]); s.stall(1, 4.45, -1.2, -3.8, ["bowls", YELLOW, RED], AWN[0]); s.stall(1, 4.45, -13.6, -16.4, ["cloth", "bowls"], AWN[1]); s.crate(-3.7, -10.9, fill=RED); s.crate(-3.75, -11.45, turn=.2); s.crate(-3.72, -11.42, y=.33, turn=.5, fill=GREEN); s.barrel(3.9, -5.6); s.barrel(3.95, -6.25, .26, .8); s.sack(-4.1, -12.2); s.sack(-4.0, -12.7, k=1.1); s.drum(3.9, -12.6); s.box("paint", [-4.45, 0, -13.3], [-3.95, 1.1, -12.95 + .1], tint=(.1, .28, .2)) 
    arch(s, -18.0, X, 5.2, sign=b6)
    # the covered market
    H = 4.6; z0, z1 = -18.35, -37.0; s.poly("slab", [[-X - .2, 0, z0 + .7], [X + .2, 0, z0 + .7], [X + .2, 0, z1 - .7], [-X - .2, 0, z1 - .7]], tint=(.75, .72, .66))
    for q in (-1, 1): s.box("tile", [q * X, 0, z1], [q * (X + .3), 1.6, z0], tint=(.42, .62, .56), skip="-y"); s.box("plaster", [q * X, 1.6, z1], [q * (X + .3), H + .8, z0], tint=(.8, .74, .62), skip="-y"); s.box("wood", [q * X, 1.58, z1], [q * (X - .05), 1.7, z0], tint=(.3, .2, .14))
    s.poly("iron", [[-X, H + .8, z0], [-X, H + .8, z1], [0, H + 1.7, z1], [0, H + 1.7, z0]], tint=(.45, .45, .45)); s.poly("iron", [[0, H + 1.7, z0], [0, H + 1.7, z1], [X, H + .8, z1], [X, H + .8, z0]], tint=(.45, .45, .45))
    for z in np.arange(z0 - 1.6, z1, -3.1):
        s.box("iron", [-X, H + .55, z - .06], [X, H + .72, z + .06], tint=(.4, .5, .46)); [s.box("iron", [q * 2.95 - .07, 0, z - .07], [q * 2.95 + .07, H + .6, z + .07], tint=(.4, .5, .46)) for q in (-1, 1)]; [s.solids.append([q * 2.95 - .07, z - .07, q * 2.95 + .07, z + .07, 4.]) for q in (-1, 1)]; [s.tube("iron", [[q * 2.95, H - .3, z], [q * 2.2, H + .6, z]], .03, 6) for q in (-1, 1)]
        s.box("glow", [-.9, H + .30, z - .04], [.9, H + .35, z + .04], tint=hexc("c8e8ff"), emit=2.2); s.box("iron", [-.95, H + .35, z - .1], [.95, H + .42, z + .1]); [s.light([q, H + .2, z], hexc("bfe0ff"), 30, .25) for q in (-.5, .5)]
    s.stall(-1, -4.5, -20.4, -23.2, ["fish", "fish"], AWN[1]); s.stall(-1, -4.5, -24.2, -27.0, [ORANGE, YELLOW, GREEN], AWN[2]); s.stall(-1, -4.5, -31.0, -34.4, ["fish", RED, GREEN], AWN[0]); s.stall(1, 4.5, -21.0, -23.8, ["bowls", "cloth"], AWN[3]); s.stall(1, 4.5, -26.6, -29.4, [RED, GREEN], AWN[0]); s.stall(1, 4.5, -31.6, -35.0, ["fish", "fish", "bowls"], AWN[1])
    s.board(b9, [[-X + .04, 2.2, -20.9], [-X + .04, 2.2, -22.3], [-X + .04, 2.75, -22.3], [-X + .04, 2.75, -20.9]], emit=.2, back=False); s.crate(3.8, -25.0, fill=ORANGE); s.crate(3.85, -25.55, turn=.3); s.crate(3.8, -25.0, y=.33, fill=YELLOW); s.barrel(-3.9, -28.2, mat="paint", tint=(.12, .3, .42)); s.barrel(-3.85, -28.95, mat="paint", tint=(.12, .3, .42)); s.sack(-4.1, -29.7); s.crate(-3.9, -30.2, turn=.12)
    arch(s, -37.35, X + .2, H + 1.8, tint=(.85, .8, .8), wall="brick")
    # the back court
    z0, z1 = -37.7, -53.0; s.poly("asphalt", [[-X, 0, z0 + .6], [X, 0, z0 + .6], [X, 0, z1 - .6], [-X, 0, z1 - .6]], tint=(1.1, 1.05, 1.0))
    for side, D in ((-1, [(-37.7, -42.6), (-42.6, -47.6), (-47.6, -53.0)]), (1, [(-37.7, -44.0), (-44.0, -48.4), (-48.4, -53.0)])):
        for i, (a, b) in enumerate(D):
            front(s, side, X, a, b, [8.4, 10.6, 9.2][(i + (side > 0)) % 3], ["brick", "plaster"][(i + (side > 0)) % 2], [(1, .95, .9), (.7, .74, .72), (.9, .7, .6)][i], 2, r, balcony=(i == 1)); s.box("brick" if (i + (side > 0)) % 2 == 0 else "plaster", [side * X, 0, b], [side * (X + .3), 3.1, a], tint=(.8, .75, .7), skip="-y"); m = (a + b) / 2
            s.box("wood", [side * X, 0, m - .55], [side * (X - .06), 2.15, m + .55], tint=[(.2, .32, .28), (.36, .12, .1), (.2, .24, .34)][i]); s.box("concrete", [side * X, 2.15, m - .65], [side * (X - .1), 2.3, m + .65]); s.lathe("iron", [side * (X - .3), 2.9, m], [[.16, 0], [.05, .1], [0, .11]], 12); s.bulb(side * (X - .3), 2.78, m, 2.95, e=34, col="ffb765"); s.tube("iron", [[side * X, 3.05, m], [side * (X - .3), 3.05, m], [side * (X - .3), 2.95, m]], .02)
    for z in (-41.5, -48.8): across(s, z, X, 4, 4.4, .6, "ff5a24", 34)
    s.cable((-X, 5.2, -44), (X, 5.6, -46), .5); s.cable((-X, 6.2, -40), (X, 5.9, -39), .4); s.drum(-3.8, -39.0); s.drum(-3.85, -39.75, (.45, .14, .08)); s.crate(3.8, -39.4, .7, .5, .4); s.crate(3.8, -39.4, .6, .45, .35, y=.41, turn=.3); s.crate(3.9, -40.2, turn=.1); s.barrel(-3.9, -46.2); s.table(2.6, -46.8); s.stool(2.0, -46.3); s.stool(3.2, -46.4); s.stool(2.7, -47.6); s.sack(4.0, -51.0); s.sack(3.9, -51.6, k=1.1); s.crate(-3.9, -51.2, fill=GREEN)
    arch(s, -53.35, X, 5.6, tint=(.8, .75, .75), sign=b7)
    # the butcher's
    z0, z1 = -53.7, -68.0; H = 4.2; s.poly("tile", [[-X, 0, z0 + .7], [X, 0, z0 + .7], [X, 0, z1], [-X, 0, z1]], tint=(.52, .48, .46)); s.poly("plaster", [[-X, H, z0], [-X, H, z1], [X, H, z1], [X, H, z0]], tint=(.5, .48, .46))
    for P in ([[-X, 0, z0], [-X, 0, z1], [-X, 2.2, z1], [-X, 2.2, z0]], [[X, 0, z1], [X, 0, z0], [X, 2.2, z0], [X, 2.2, z1]], [[-X, 0, z1], [X, 0, z1], [X, 2.2, z1], [-X, 2.2, z1]]): s.poly("tile", P, tint=(.86, .86, .82)); Q = np.array(P, float); Q[:2, 1] = 2.2; Q[2:, 1] = H; s.poly("plaster", Q, tint=(.62, .5, .44))
    for q in (-1, 1):
        s.box("iron", [q * 2.4 - .05, 3.3, z1 + .2], [q * 2.4 + .05, 3.42, z0 - .8], tint=(.6, .6, .62)); [s.tube("iron", [[q * 2.4, 3.42, z], [q * 2.4, H, z]], .015) for z in np.arange(z0 - 1.5, z1, -2.6)]
        for z in np.arange(z0 - 1.6, z1 + .6, -1.15):
            if r.random() < .30: continue
            s.tube("steel", [[q * 2.4, 3.3, z], [q * 2.4, 3.0, z], [q * 2.4 + .05, 2.93, z], [q * 2.4, 2.88, z]], .010, 5)
            if r.random() < .62: k = r.uniform(.8, 1.15); s.lathe("cloth", [q * 2.4, 2.08 - .1 * k, z], [[0, -.05], [.10 * k, .02], [.155 * k, .22 * k], [.12 * k, .55 * k], [.05 * k, .75 * k], [.045 * k, .84 * k], [0, .86 * k]], 12, tint=(.62, .40, .30)); [s.tube("black", [[q * 2.4 - .16 * k, 2.08 + y * k, z], [q * 2.4, 2.08 + y * k + .01, z + .15 * k], [q * 2.4 + .16 * k, 2.08 + y * k, z], [q * 2.4, 2.08 + y * k, z - .15 * k], [q * 2.4 - .16 * k, 2.08 + y * k, z]], .006, 4) for y in (.1, .3)]
    s.box("steel", [-X, 0, -58.6], [-X + .8, .95, -56.0], solid=True); s.box("wood", [-X + .05, .95, -58.4], [-X + .78, 1.05, -57.2], tint=(.8, .62, .45)); s.box("steel", [X - .8, 0, -63.0], [X, .95, -60.0], solid=True); s.box("wood", [-1.1, 0, z1 + .3], [1.1, .85, z1 + 1.0], tint=(.5, .34, .24), solid=True); s.box("wood", [-1.2, .85, z1 + .25], [1.2, .95, z1 + 1.05], tint=(.7, .5, .36)); s.drum(4.0, -55.4, (.4, .4, .42)); s.barrel(4.0, -56.2, mat="steel"); s.crate(-3.9, -65.6, .7, .5, .4); s.crate(-3.9, -66.3)
    s.board(b8, [[-1.0, 2.5, z1 + .05], [1.0, 2.5, z1 + .05], [1.0, 3.1, z1 + .05], [-1.0, 3.1, z1 + .05]], emit=.1, back=False)
    for z in (-56.2, -60.4, -64.6): s.box("glow", [-.8, H - .32, z - .05], [.8, H - .26, z + .05], tint=hexc("ffe6c8"), emit=2.4); s.box("iron", [-.86, H - .26, z - .12], [.86, H - .18, z + .12]); [s.light([q, H - .42, z], hexc("ffdcb8"), 13, .2) for q in (-.45, .45)]
    for q in (-1, 1): s.box("glow", [q * (X - .06), 2.9, -66.6], [q * (X - .02), 3.0, -57.0], tint=hexc("ff2a18"), emit=2.0); [s.light([q * (X - .3), 2.9, z], hexc("ff2a18"), 9, .2) for z in (-58.5, -62, -65.5)]
    return s, dict(sky=(.035, .055, .11), extra={"wet": True, "rain": [3.0, -18.2, -37.6, -53.2], "sky": "0b1220", "fog": ["1c2434", .022], "cold": "7f98c8"})
def beams(s, X, H, z0, z1, step=3.1, posts=None, tint=(.36, .24, .16)):      # a timber roof on posts
    for q in (-1, 1): s.poly("wood", [[0, H + 1.9, z0], [0, H + 1.9, z1], [X, H + .5, z1], [X, H + .5, z0]] if q > 0 else [[-X, H + .5, z0], [-X, H + .5, z1], [0, H + 1.9, z1], [0, H + 1.9, z0]], tint=(.34, .25, .18))
    for z in np.arange(z0 - step / 2, z1, -step):
        s.box("wood", [-X, H, z - .10], [X, H + .24, z + .10], tint=tint); s.box("wood", [-.09, H + .24, z - .09], [.09, H + 1.9, z + .09], tint=tint); [s.tube("wood", [[q * X, H + .3, z], [0, H + 1.8, z]], .08, 6, tint=tint) for q in (-1, 1)]
        if posts:
            for q in (-1, 1): s.box("wood", [q * posts - .10, 0, z - .10], [q * posts + .10, H, z + .10], tint=tint); s.solids.append([q * posts - .10, z - .10, q * posts + .10, z + .10, H])
def hung(s, x, z0, z1, top, low, tint, r, along=True, back=False):        # a long cloth over a pole: it hangs in folds
    n = 14; V, U = [], []; L = abs(z1 - z0); f = r.uniform(0, 6)
    for j, y in enumerate(np.linspace(top, low, 6)):
        for i, a in enumerate(np.linspace(0, 1, n + 1)): o = .045 * (.35 + j / 5) * math.sin(a * L * 7 + f) + .03 * math.sin(a * L * 2.3 + f * 2) * j / 5; V.append([x + o, y - .03 * math.sin(a * L * 7) * (j == 5), z0 + (z1 - z0) * a] if along else [z0 + (z1 - z0) * a, y, x + o]); U.append([a * L, y])
    F = [q for j in range(5) for i in range(n) for q in ([j * (n + 1) + i, (j + 1) * (n + 1) + i, (j + 1) * (n + 1) + i + 1], [j * (n + 1) + i, (j + 1) * (n + 1) + i + 1, j * (n + 1) + i + 1])]
    if back: F = [q[::-1] for q in F]
    g = np.array([v[1] for v in V]); s.add("cloth2", V, F, U, np.array(tint)[None] * (.72 + .28 * (g - low) / (top - low))[:, None]); e = [[x, top + .02, z0], [x, top + .02, z1]] if along else [[z0, top + .02, x], [z1, top + .02, x]]; s.tube("wood", e, .03, 6, tint=(.6, .45, .3))
INDIGO, MADDER, GOLD_, LEAF, PLUM, SKY_ = (.05, .09, .30), (.52, .05, .05), (.72, .44, .07), (.07, .26, .15), (.27, .05, .24), (.12, .30, .46)
def vat(s, x, z, r, h, col): s.lathe("wood", [x, 0, z], [[r * .92, 0], [r, h * .5], [r * .97, h], [r * .88, h], [r * .88, h - .14]], 22, tint=(.46, .32, .22), solid=True); s.lathe("paint", [x, 0, z], [[r * .88, h - .14], [0, h - .14]], 22, tint=col, emit=.12); [s.lathe("iron", [x, 0, z], [[r * 1.0, h * k - .03], [r * 1.02, h * k], [r * 1.0, h * k + .03]], 22) for k in (.18, .55, .88)]
def sides(s, X, H, z0, z1, wall, tint, low=None, lowtint=None):
    for q in (-1, 1): s.box(wall, [q * X, 0 if low is None else 1.1, z1], [q * (X + .3), H, z0], tint=tint, skip="-y"); low and s.box(low, [q * X, 0, z1], [q * (X + .3), 1.1, z0], tint=lowtint, skip="-y")
def end(s, X, H, z, wall, tint, low=None, lowtint=None): s.box(wall, [-X - .3, 0, z - .3], [X + .3, H, z], tint=tint); low and s.box(low, [-X, 0, z], [X, 1.1, z + .04], tint=lowtint)
def dye():
    s = Place(9); r = np.random.default_rng(23); X = 5.2; s.bound = [-5.1, 3.2, 5.1, -58.0]; S_ = s.sign
    b1 = S_("染坊", "PELL DYE WORKS", "101f40", "e8e0c8"); b2 = S_("藍", "INDIGO", "0d1c46", "e8e4d8", True); b3 = S_("紅", "MADDER", "6a0f10", "ffe0b0", True); b4 = S_("缸房", "VAT HALL", "2a1b12", "f0d49a"); b5 = S_("晾布樓", "DRYING LOFT", "2a1b12", "f0d49a"); b6 = S_("", "MIND THE COLOUR", "d8d0bc", "2a2420", False, 2)
    # the yard, in the rain
    s.poly("slab", [[-X - .2, 0, 6], [X + .2, 0, 6], [X + .2, 0, -16], [-X - .2, 0, -16]], tint=(.66, .62, .58)); s.box("brick", [-X - 1, 0, 3.6], [X + 1, 5.5, 4.0], tint=(.7, .66, .62)); s.shutter(-2, 2, .05, 2.9, 3.55, -1, tint=(.25, .26, .30))
    L = [(3.4, -4.6), (-4.6, -10.8), (-10.8, -16.0)]
    for side in (-1, 1):
        for i, (a, b) in enumerate(L):
            front(s, side, X, a, b, [7.6, 9.4, 8.4][(i + (side > 0)) % 3], ["plaster", "brick"][(i + (side > 0)) % 2], [(.75, .82, .92), (1, .9, .85), (.86, .74, .58)][(i + (side > 0)) % 3], 1 + (i + (side > 0)) % 2, r, balcony=(i + (side > 0)) % 2 == 0); s.box("brick", [side * X, 0, b], [side * (X + .3), 3.1, a], tint=(.72, .66, .62), skip="-y"); m = (a + b) / 2
            s.box("wood", [side * X, 0, m - .6], [side * (X - .06), 2.2, m + .6], tint=[(.12, .18, .34), (.40, .10, .08), (.16, .30, .24)][(i + 2 * (side > 0)) % 3]); s.box("concrete", [side * X, 2.2, m - .7], [side * (X - .1), 2.34, m + .7]); s.lathe("iron", [side * (X - .35), 2.95, m], [[.17, 0], [.05, .1], [0, .11]], 12); s.bulb(side * (X - .35), 2.83, m, 3.0, e=36, col="ffb765"); s.tube("iron", [[side * X, 3.1, m], [side * (X - .35), 3.1, m], [side * (X - .35), 3.0, m]], .02)
    hang_sign(s, b2, -1, X, 3.5, -1.8, .6, 1.9); hang_sign(s, b3, 1, X, 3.5, -7.4, .6, 1.9)
    for i, (z, c) in enumerate(((-.6, INDIGO), (-2.9, GOLD_), (-5.4, MADDER), (-8.2, SKY_), (-10.6, PLUM), (-13.0, LEAF))): [hung(s, z, *q, 5.0 + .25 * (i % 3), 3.0 + .25 * (i % 2), np.array(c) * 1.7, r, along=False) for q in ((-4.4, -.4), (.5, 4.5)) if r.random() < .82]
    for z in (.8, -4.2, -9.4): across(s, z, X, 4, 4.0, .6, "ffb040", 30)
    vat(s, -3.7, -8.6, .72, .95, INDIGO); vat(s, 3.8, -2.4, .62, .9, MADDER); s.drum(-4.6, .4, INDIGO); s.drum(-4.6, -.3, GOLD_); s.drum(4.6, -10.6, MADDER); s.crate(4.4, -12.0, .7, .5, .4); s.crate(4.4, -12.0, .6, .45, .35, y=.41, turn=.3); s.sack(-4.7, -12.4); s.sack(-4.6, -13.0, k=1.1); s.barrel(4.6, -5.4)
    arch(s, -16.35, X, 5.4, tint=(.85, .8, .78), sign=b1)
    # the vat hall
    H = 4.4; z0, z1 = -16.7, -35.0; s.poly("concrete", [[-X, 0, z0 + .6], [X, 0, z0 + .6], [X, 0, z1 - .6], [-X, 0, z1 - .6]], tint=(.62, .58, .56)); sides(s, X, H + 2, z0, z1, "plaster", (.72, .64, .52), "wood", (.4, .28, .2)); beams(s, X, H, z0, z1, 3.05)
    for i, (x, z, c) in enumerate(((-4.2, -18.9, INDIGO), (4.2, -19.6, MADDER), (-4.2, -21.4, INDIGO), (4.2, -24.4, GOLD_), (-4.2, -25.6, LEAF), (4.2, -27.0, GOLD_), (-4.2, -30.4, PLUM), (4.2, -31.8, SKY_), (-4.2, -33.0, PLUM))):
        vat(s, x, z, .88, 1.05, c); hung(s, x * .985, z - .7, z + .7, 3.6, 1.5, np.array(c) * 1.3, r, back=x < 0); s.light([x, 1.35, z], tuple(np.clip(np.array(c) * 2.4, .05, 1)), 7, .4)
    s.poly("paint", [[-1.4, .006, -22.6], [.9, .006, -23.0], [1.1, .006, -24.4], [-.8, .006, -24.9]], tint=(.08, .1, .2)); s.poly("paint", [[.6, .005, -29.6], [2.0, .005, -29.9], [1.8, .005, -31.0], [.8, .005, -31.2]], tint=(.26, .05, .06))
    for z in np.arange(-18.4, z1, -3.05): [s.bulb(q * 2.0, 3.0, z, H, e=24, col="ffbe78") for q in (-1, 1)]
    s.board(b6, [[-X + .02, 1.9, -23.0], [-X + .02, 1.9, -24.2], [-X + .02, 2.35, -24.2], [-X + .02, 2.35, -23.0]], emit=.1, back=False); s.crate(4.6, -22.0, fill=GREEN); s.barrel(4.6, -29.3); s.sack(-4.6, -28.0); s.sack(-4.7, -28.5); s.drum(-4.65, -27.4, MADDER)
    arch(s, -35.35, X + .2, H + 1.8, tint=(.7, .62, .56), sign=b4, wall="plaster")
    # the drying loft: long cloths, light behind them
    H = 5.0; z0, z1 = -35.7, -58.0; s.poly("wood", [[-X, 0, z0 + .6], [X, 0, z0 + .6], [X, 0, z1], [-X, 0, z1]], tint=(.74, .52, .36)); sides(s, X, H + 2, z0, z1, "plaster", (.62, .5, .4), "wood", (.34, .22, .16)); end(s, X, H + 2, z1, "plaster", (.62, .5, .4), "wood", (.34, .22, .16)); beams(s, X, H, z0, z1, 3.2)
    for q in (-1, 1):
        for i, z in enumerate(np.arange(z0 - 1.6, z1 + 1, -2.05)): hung(s, q * 4.35, z - .86, z + .86, 4.7, .35, [MADDER, INDIGO, GOLD_, MADDER, PLUM][i % 5] * np.array([1.5]), r, back=q > 0); s.light([q * 4.85, 2.2, z], hexc("ffb060"), 22, .3)
        for z in (-39.4, -45.8, -52.2): hung(s, z, *((1.9, 3.6) if q > 0 else (-3.6, -1.9)), 4.7, 3.0, (.60, .50, .34), r, along=False)
        s.solids.append([4.3 if q > 0 else -X, z1, X if q > 0 else -4.3, z0, 4.0])
    for i in range(3): hung(s, z1 + .5, -2.7 + i * 1.85, -1.05 + i * 1.85, 4.6, .5, [INDIGO, MADDER, INDIGO][i], r, along=False)
    s.lantern(0, 3.1, z1 + 1.6, .42, "ffb040", 80, 5.0)
    for z in (-38.0, -42.6, -47.4, -52.2): [s.lantern(x, 3.5, z, .24, "ff8a34", 46, H) for x in (-1.6, 1.6)]
    return s, dict(sky=(.03, .045, .10), extra={"wet": True, "rain": [3.0, -16.4, -900, -901], "sky": "0a1020", "fog": ["1a2036", .022], "cold": "7f98c8"})
def desk(s, x, z, lamp=True, turn=False):
    w, d = (1.5, .75) if not turn else (.75, 1.5); s.box("wood", [x - w / 2, .70, z - d / 2], [x + w / 2, .76, z + d / 2], tint=(.42, .24, .15)); [s.box("wood", [x + q * (w / 2 - .2) - .19, 0, z - d / 2 + .04], [x + q * (w / 2 - .2) + .19, .70, z + d / 2 - .04], tint=(.34, .19, .12)) for q in (-1, 1)]; s.solids.append([x - w / 2, z - d / 2, x + w / 2, z + d / 2, .76])
    for k in range(4): h = .03 * (k + 1); s.box("cloth", [x - .55, .76 + h - .03, z - .2], [x - .25, .76 + h, z + .16], tint=[(.32, .33, .35), (.45, .1, .08), (.3, .32, .34), (.12, .2, .3)][k])
    s.box("paint", [x - .1, .76, z - .16], [x + .2, .766, z + .2], tint=(.82, .8, .72))
    if lamp: s.tube("gold", [[x + .5, .76, z], [x + .5, 1.12, z], [x + .42, 1.16, z]], .014, 6); s.lathe("glow", [x + .40, 1.12, z], [[0, -.13], [.07, -.13], [.075, 0], [.06, .13], [0, .13]], 10, tint=hexc("3fbf74"), emit=1.2, axis="z"); s.light([x + .38, 1.02, z], hexc("ffe2a0"), 14, .08)
def shelf(s, side, X, z0, z1, h=2.5):                       # ledgers from the floor up
    a, b = side * X, side * (X - .42); s.box("wood", [a, 0, z1], [b, h, z1 + .05], tint=(.36, .22, .14)); s.box("wood", [a, 0, z0 - .05], [b, h, z0], tint=(.36, .22, .14)); s.box("wood", [a, 0, z1], [side * (X - .03), h, z0], tint=(.22, .14, .1))
    for y in np.arange(.08, h, .42):
        s.box("wood", [a, y - .04, z1], [b, y, z0], tint=(.36, .22, .14)); z = z1 + .08
        while z < z0 - .2 and y < h - .3:
            w = s.rng.uniform(.35, .8); w = min(w, z0 - .06 - z); g = s.rng.uniform(.8, 1.15)
            if s.rng.random() < .86: s.box("cloth", [side * (X - .06), y, z], [side * (X - .34), y + s.rng.uniform(.26, .34), z + w], tint=np.array([(.27, .28, .31), (.31, .32, .34), (.24, .26, .3), (.4, .1, .08), (.2, .22, .26)][s.rng.integers(5)]) * g, skip="-y"); [s.box("gold", [side * (X - .345), y + .16, q], [side * (X - .34), y + .20, q + .05]) for q in np.arange(z + .03, z + w - .05, .1)]
            z += w + .02
    s.solids.append([min(a, b), z1, max(a, b), z0, h])
def ledger():
    s = Place(14); r = np.random.default_rng(31); X = 5.0; s.bound = [-4.9, 3.2, 4.9, -62.0]; S_ = s.sign
    b1 = S_("", "THE GREY LEDGER", "26292e", "e2d6b0"); b2 = S_("", "LOANS  2ND FLOOR", "26292e", "e2d6b0", False, 2); b3 = S_("帳", "ACCOUNTS", "26292e", "e2d6b0", True); b4 = S_("", "RECORDS", "26292e", "e2d6b0"); b5 = S_("", "TO THE ROOF", "26292e", "e2d6b0"); b6 = S_("夜", "ALL NIGHT", "3c1048", "ffb8e0", True); b7 = S_("", "PAY WHAT YOU OWE", "8a120e", "f0e6cc", False, 2)
    # the counting floor
    H = 3.9; z0, z1 = 3.4, -20.0; W = (.44, .52, .50); s.poly("marble", [[-X, 0, z0], [X, 0, z0], [X, 0, z1 - .6], [-X, 0, z1 - .6]], tint=(.42, .42, .41)); s.poly("plaster", [[-X, H, z0], [-X, H, z1], [X, H, z1], [X, H, z0]], tint=(.66, .64, .58)); sides(s, X, H, z0, z1, "plaster", W, "wood", (.36, .21, .14)); s.box("plaster", [-X, 0, z0], [X, H, z0 + .3], tint=W); s.box("wood", [-1.1, 0, z0 - .06], [1.1, 2.4, z0], tint=(.3, .17, .11)); s.board(b2, [[.8, 2.6, z0 - .03], [-.8, 2.6, z0 - .03], [-.8, 3.2, z0 - .03], [.8, 3.2, z0 - .03]], emit=.15, back=False)
    [s.box("wood", [q * X, 1.08, z1], [q * (X - .05), 1.18, z0], tint=(.28, .16, .1)) for q in (-1, 1)]
    for z in np.arange(1.2, z1, -4.2):
        for q in (-1, 1): s.box("marble", [q * X, 0, z - .28], [q * (X - .28), H, z + .28], tint=(.5, .5, .5)); s.solids.append([min(q * X, q * (X - .28)), z - .28, max(q * X, q * (X - .28)), z + .28, H]); s.lathe("gold", [q * (X - .34), 2.25, z], [[.03, -.12], [.09, 0], [.02, .02]], 9); s.lathe("glow", [q * (X - .36), 2.38, z], [[0, -.12], [.09, -.08], [.12, .04], [.09, .14], [0, .15]], 12, tint=hexc("ffd9a0"), emit=1.6); s.light([q * (X - .5), 2.4, z], hexc("ffd09a"), 11, .12)
        s.box("glow", [-.7, H - .10, z - 2.2], [.7, H - .05, z - 1.8], tint=hexc("dff0ff"), emit=1.9); s.box("iron", [-.76, H - .06, z - 2.26], [.76, H, z - 1.74]); s.light([0, H - .3, z - 2.0], hexc("d8ecff"), 26, .35)
    for x, z in ((-3.4, -1.6), (3.4, -3.2), (-3.4, -5.6), (3.4, -7.8), (-3.4, -10.2), (3.4, -12.4), (-3.4, -14.8)): desk(s, x, z); s.box("cloth", [x - .22, .42, z + .55], [x + .22, .48, z + .95], tint=(.3, .09, .07)); s.box("cloth", [x - .22, .48, z + .92], [x + .22, .95, z + .97], tint=(.3, .09, .07)); [s.box("wood", [x + a * .2 - .02, 0, z + .75 + b * .18 - .02], [x + a * .2 + .02, .42, z + .75 + b * .18 + .02], tint=(.3, .18, .12)) for a in (-1, 1) for b in (-1, 1)]; s.solids.append([x - .22, z + .55, x + .22, z + .97, .9])
    shelf(s, -1, X, -16.6, -19.6); shelf(s, 1, X, -15.6, -19.6); s.box("steel", [3.7, 0, 1.4], [4.9, 1.7, 2.9], tint=(.4, .42, .44), solid=True); s.lathe("gold", [3.68, .95, 2.1], [[0, -.05], [.16, -.05], [.16, 0], [.05, .03], [0, .03]], 16, axis="x"); s.board(b7, [[-X + .02, 2.0, -7.0], [-X + .02, 2.0, -8.6], [-X + .02, 2.6, -8.6], [-X + .02, 2.6, -7.0]], emit=.1, back=False)
    arch(s, -20.35, X + .2, H, tint=W, sign=b4, wall="plaster", up=2.55)
    # the records
    H = 3.6; z0, z1 = -20.7, -37.0; s.poly("wood", [[-X, 0, z0 + .6], [X, 0, z0 + .6], [X, 0, z1 - .6], [-X, 0, z1 - .6]], tint=(.44, .30, .22)); s.poly("plaster", [[-X, H, z0], [-X, H, z1], [X, H, z1], [X, H, z0]], tint=(.42, .42, .42)); sides(s, X, H, z0, z1, "plaster", (.34, .37, .40))
    for a, b in ((-21.4, -25.4), (-26.2, -30.2), (-31.0, -35.6)): shelf(s, -1, X, a, b, 3.0); shelf(s, 1, X, a, b, 3.0)
    s.poly("cloth", [[-1.3, .008, z0 - .3], [1.3, .008, z0 - .3], [1.3, .008, z1 + .3], [-1.3, .008, z1 + .3]], tint=(.40, .07, .06)); desk(s, -2.9, -28.6, True, True); s.crate(3.6, -25.8, .6, .45, .35); s.crate(3.6, -25.8, .5, .4, .3, y=.36, turn=.4)
    for z in np.arange(-22.6, z1, -3.4): s.tube("black", [[0, 2.75, z], [0, H, z]], .012, 5); s.lathe("paint", [0, 2.62, z], [[.34, 0], [.30, .10], [.08, .20], [0, .22]], 18, tint=(.07, .22, .16)); s.lathe("glow", [0, 2.62, z], [[0, .0], [.26, .02]], 16, tint=hexc("ffe6b0"), emit=2.2); s.light([0, 2.5, z], hexc("ffd898"), 40, .2)
    arch(s, -37.35, X + .2, H + .4, tint=(.42, .44, .47), sign=b5, wall="plaster", up=2.55)
    # the roof
    z0, z1 = -37.7, -62.0; s.poly("concrete", [[-X, 0, z0 + .6], [X, 0, z0 + .6], [X, 0, z1], [-X, 0, z1]], tint=(.52, .52, .55)); s.poly("asphalt", [[-3.6, .01, z0 - 1], [3.6, .01, z0 - 1], [3.6, .01, z1 + 1.2], [-3.6, .01, z1 + 1.2]], tint=(1.1, 1.1, 1.15)); P = [([-X - .3, 0, z1], [-X, 1.0, z0]), ([X, 0, z1], [X + .3, 1.0, z0]), ([-X - .3, 0, z1 - .3], [X + .3, 1.0, z1])]; [(s.box("concrete", a, b, tint=(.5, .5, .52)), s.box("concrete", np.array(a) - [.05, -1.0, .05], np.array(b) + [.05, .09, .05], tint=(.66, .66, .66))) for a, b in P]
    s.box("steel", [-4.8, 0, -44.0], [-3.7, 1.15, -42.2], tint=(.7, .72, .72), solid=True); s.lathe("black", [-3.69, .6, -43.1], [[0, 0], [.42, 0]], 18, axis="x"); s.box("steel", [3.7, 0, -48.6], [4.8, 1.15, -46.8], tint=(.7, .72, .72), solid=True); s.lathe("iron", [4.0, 0, -40.2], [[.8, 0], [.8, 1.7], [.7, 1.9], [0, 2.0]], 20, tint=(.5, .55, .6), solid=True); s.tube("iron", [[-4.6, .25, z0 - .5], [-4.6, .25, z1 + .6]], .07, 8); s.crate(-4.2, -50.4, .7, .5, .4); s.barrel(4.4, -54.6, mat="paint", tint=(.3, .1, .08))
    [s.tube("iron", [[q * 4.4, 0, z], [q * 4.4, 4.2, z]], .035, 6) for q in (-1, 1) for z in (-41.4, -47.4, -53.4, -59.4)]; [across(s, z, 4.4, 4, 3.7, .45, "ff9a50", 110, .18) for z in (-41.4, -47.4, -53.4)]
    s.tube("iron", [[-2.6, 0, z1 + .7], [-2.6, 3.3, z1 + .7], [2.6, 3.3, z1 + .7], [2.6, 0, z1 + .7]], .05, 8); [s.lantern(x, 2.35, z1 + .7, .34, "ffb040", 52, 3.3) for x in (-2, -1, 0, 1, 2)]                # the five that were taken
    s.box("iron", [-3.4, 4.3, z1 - 1.6], [3.4, 6.2, z1 - 1.5], tint=(.3, .3, .32)); s.board(b1, [[-3.1, 4.4, z1 - 1.46], [3.1, 4.4, z1 - 1.46], [3.1, 6.1, z1 - 1.46], [-3.1, 6.1, z1 - 1.46]], emit=.9, back=False); [s.tube("iron", [[q * 3, -4, z1 - 1.6], [q * 3, 4.4, z1 - 1.6]], .08, 6) for q in (-1, 1)]; [s.light([q, 5.2, z1 - .6], hexc("ffd9a0"), 40, .5) for q in (-2, 2)]
    s.panels = [((0, 15, -50), (0, -1, 0), 14, 30, (.42, .55, 1.0), 2200), ((9, 6, -50), (-1, -.4, 0), 20, 6, (.8, .35, .9), 260)]
    # the town below and round about
    for i in range(34):
        a = i % 3; z = r.uniform(-90, -36); w, d = r.uniform(5, 9), r.uniform(5, 9); x = [-1, 1, 0][a] * r.uniform(12, 30); z = r.uniform(-104, -76) if a == 2 else z; x = r.uniform(-30, 30) if a == 2 else x; h = r.uniform(-1, 13); s.box("concrete", [x - w / 2, -14, z - d / 2], [x + w / 2, h, z + d / 2], tint=(.20, .22, .30), skip="-y")
        for y in np.arange(-3, h - 1.5, 2.6):
            for k in range(4):
                if r.random() > .42: continue
                c = hexc(["ffb45a", "ffd08a", "9ad0ff", "f5903a"][r.integers(4)]); u = (k - 1.5) * (d if a < 2 else w) / 4.4; e = r.uniform(.3, .9); o = x - math.copysign(w / 2 + .02, x)
                Q = [[o, y, z + u + .5], [o, y, z + u - .5], [o, y + 1.3, z + u - .5], [o, y + 1.3, z + u + .5]] if a < 2 else [[x + u - .5, y, z + d / 2 + .02], [x + u + .5, y, z + d / 2 + .02], [x + u + .5, y + 1.3, z + d / 2 + .02], [x + u - .5, y + 1.3, z + d / 2 + .02]]; s.poly("glow", Q if a == 2 or x < 0 else [Q[1], Q[0], Q[3], Q[2]], tint=c, emit=e)
    hang_sign(s, b6, -1, 11.0, .5, -48, 1.2, 4.2, .9); hang_sign(s, b3, 1, 11.0, .8, -56, 1.2, 4.2, .9)
    return s, dict(sky=(.04, .055, .12), extra={"wet": True, "rain": [-900, -901, -37.4, -63.0], "sky": "0c1226", "fog": ["1c2442", .014], "cold": "7f98c8"})
PLACES = {"row": row, "dye": dye, "ledger": ledger}
if __name__ == "__main__":
    n, out = sys.argv[1:3]; size = int(sys.argv[3]) if len(sys.argv) > 3 else 2048; smp = int(sys.argv[4]) if len(sys.argv) > 4 else 48; os.makedirs(out, exist_ok=True); s, k = PLACES[n](); s.sheet(f"{out}/{n}_signs.jpg"); s.finish(n, out, MATS, None, size=size, samples=smp, **k)
