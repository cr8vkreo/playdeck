# The sorting hall: one room at night, made to be climbed.   hall.py OUT_DIR [size samples] | hall.py OUT_DIR props
# Metres, y up. What you see is built here, lit once by Cycles (tools/lantern/build.py) and kept in a picture;
# what you bump into is said beside it. What moves or is carried is written apart, without baked light.
import sys, os, math, json, zlib, base64, numpy as np
here = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, here + "/../lantern")
from build import Place, hexc
import places as P0
A = lambda *v: np.array(v, float)
MATS = {**P0.MATS, "belt": {"rough": .7, "size": 1.0, "mean": (.08, .08, .09)}, "floor": P0.K("tile", 1.0, rough=.35, mean=(.5, .5, .48)), "boards": P0.K("wood", 1.4, rough=.55, mean=(.3, .19, .12)), "paper": {"rough": .9, "size": 1.0, "mean": (.6, .57, .5)}}
for k in ("plaster", "wood", "tile", "floor", "boards"): MATS[k] = {**MATS[k], "wet": 0}
TEAL, DEEP, CREAM, WOOD, DARK, GOLD, RED, LEAF, PLUM, PAPER, OCHRE = (.10, .42, .42), (.05, .20, .23), (1.25, 1.12, .86), (.95, .60, .34), (.50, .30, .18), (.90, .58, .16), (.70, .12, .08), (.16, .42, .20), (.30, .16, .34), (.92, .86, .70), (.95, .55, .16)
class Hall(Place):
    def __init__(s): super().__init__(5); s.boxes = []; s.spots = {}
    def solid(s, lo, hi, tag=""): lo, hi = np.minimum(lo, hi), np.maximum(lo, hi); s.boxes.append([*map(float, lo), *map(float, hi), tag])
    def block(s, mat, lo, hi, b=.03, tint=(1, 1, 1), solid=False, tag="", turn=0.0, about=None, emit=0.0):      # a box whose edges are cut, so they catch the light
        lo, hi = np.minimum(lo, hi).astype(float), np.maximum(lo, hi).astype(float); b = min(b, (hi - lo).min() * .45); c = (lo + hi) / 2; h = (hi - lo) / 2; o = A(*about) if about is not None else c; ca, sa = math.cos(turn), math.sin(turn)
        def put(P):
            P = np.array(P); n = np.cross(P[1] - P[0], P[2] - P[0])
            if n @ (P.mean(0)) < 0: P = P[::-1]; n = -n
            W = P + c; uv = s.flat(W, n); Q = W - o; W = np.stack([o[0] + Q[:, 0] * ca + Q[:, 2] * sa, W[:, 1], o[2] - Q[:, 0] * sa + Q[:, 2] * ca], 1); s.poly(mat, W, uv, tint, emit)
        for ax in range(3):
            u, v = (ax + 1) % 3, (ax + 2) % 3
            for g in (-1, 1):
                Q = []
                for a, e in ((-1, -1), (1, -1), (1, 1), (-1, 1)): p = np.zeros(3); p[ax] = g * h[ax]; p[u] = a * (h[u] - b); p[v] = e * (h[v] - b); Q.append(p)
                put(Q)
            for gu in (-1, 1):
                for gv in (-1, 1):
                    Q = []
                    for e, w in ((-1, 0), (1, 0), (1, 1), (-1, 1)): p = np.zeros(3); p[ax] = e * (h[ax] - b); p[u] = gu * (h[u] - (0 if w == 0 else b)); p[v] = gv * (h[v] - (b if w == 0 else 0)); Q.append(p)
                    put(Q)
        for gx in (-1, 1):
            for gy in (-1, 1):
                for gz in (-1, 1): put([[gx * h[0], gy * (h[1] - b), gz * (h[2] - b)], [gx * (h[0] - b), gy * h[1], gz * (h[2] - b)], [gx * (h[0] - b), gy * (h[1] - b), gz * h[2]]])
        if solid: s.solid(lo, hi, tag)
    def holes(s, lo, hi, face, nx, ny, frame=DARK, deep=.30, full=.8, r=None):       # a wall of pigeonholes with post in them; face "+z", "-z", "+x", "-x": lo, hi are the box it is cut into
        r = r or s.rng; lo, hi = A(*lo), A(*hi); ax = 2 if "z" in face else 0; g = 1 if "+" in face else -1; u = 0 if ax == 2 else 2; f = hi[ax] if g > 0 else lo[ax]; W = hi[u] - lo[u]; H = hi[1] - lo[1]; t = .035
        P = lambda a, y, d: (A(a, y, f - g * d) if ax == 2 else A(f - g * d, y, a))
        def quad(mat, pts, n, tint): p = np.array(pts); s.poly(mat, p if np.cross(p[1] - p[0], p[2] - p[0]) @ n > 0 else p[::-1], None, tint)
        N = A(0, 0, g) if ax == 2 else A(g, 0, 0); X = A(1, 0, 0) if ax == 2 else A(0, 0, 1); Y = A(0, 1, 0)
        for i in range(nx + 1): a = lo[u] + (W - t) * i / nx; b_ = P(a, lo[1], 0), P(a + t, hi[1], deep); s.box("wood", *b_, tint=frame)
        for j in range(ny + 1): y = lo[1] + (H - t) * j / ny; s.box("wood", P(lo[u], y, -.012), P(hi[u], y + t, deep), tint=np.array(frame) * 1.25)
        quad("wood", [P(lo[u], lo[1], deep), P(hi[u], lo[1], deep), P(hi[u], hi[1], deep), P(lo[u], hi[1], deep)], N, np.array(frame) * .55)
        for i in range(nx):
            for j in range(ny):
                if r.random() > full: continue
                a0 = lo[u] + (W - t) * i / nx + t + .012; a1 = lo[u] + (W - t) * (i + 1) / nx - .012; y0 = lo[1] + (H - t) * j / ny + t; h = (H - t) / ny - t; k = r.random(); a = a0
                if k < .62:                      # letters on their edge, leaning a little
                    while a < a1 - .03 and r.random() < .93:
                        w = r.uniform(.012, .026); q = h * r.uniform(.55, .88); c = np.array([PAPER, (.95, .78, .55), (.70, .82, .86), (.90, .62, .52), PAPER][r.integers(5)]) * r.uniform(.85, 1.1); d = r.uniform(.02, .07); s.box("paper", P(a, y0, d), P(a + w, y0 + q, deep - .02), tint=c, skip="-y"); a += w + r.uniform(.002, .012)
                elif k < .85: n = r.integers(1, 4); [s.box("paper", P(a0 + .02 + .01 * (z % 2), y0 + z * .055, .04 + .02 * (z % 2)), P(a1 - .02, y0 + .05 + z * .055, deep - .03), tint=np.array([(.80, .56, .32), (.92, .80, .58), (.66, .40, .24)][r.integers(3)]) * r.uniform(.9, 1.1)) for z in range(n)]
                else: s.box("paper", P(a0 + .02, y0, .05), P(a1 - .02, y0 + h * .7, deep - .02), tint=(.72, .48, .28)); s.box("paint", P((a0 + a1) / 2 - .012, y0, .046), P((a0 + a1) / 2 + .012, y0 + h * .7 + .004, .05), tint=RED)
    def pendant(s, x, z, y=5.0, top=9.4, e=70, col="ffd296", shade=TEAL, r=.46):
        s.tube("black", [[x, y + .3, z], [x, top, z]], .018, 6); s.lathe("paint", [x, y, z], [[r, 0], [r * .96, .05], [r * .62, .20], [r * .24, .30], [r * .20, .42], [0, .44]], 24, tint=shade); s.lathe("paint", [x, y, z], [[r * .2, .28], [r * .58, .18], [r * .93, .03], [r, 0]], 24, tint=(1.3, 1.2, .95)); s.lathe("glow", [x, y - .02, z], [[0, -.08], [.09, -.05], [.12, .04], [.06, .16]], 14, tint=hexc(col), emit=2.4); s.light([x, y - .10, z], hexc(col), e, .16)
    def bell(s, x, y, z): s.lathe("wood", [x, y, z], [[.13, 0], [.13, .03], [0, .03]], 18, tint=DARK); s.lathe("gold", [x, y + .03, z], [[.10, 0], [.105, .02], [.08, .07], [.03, .10], [0, .105]], 18); s.lathe("gold", [x, y + .135, z], [[.012, 0], [.022, .01], [0, .025]], 10)
def pile(s, x, z, n, rmax, y=0.0, k=1.0, tint=(.86, .74, .52)):
    for i in range(n): a = i * 2.4; d = rmax * math.sqrt(i / max(1, n)); s.sack(x + d * math.cos(a), z + d * math.sin(a), y + (.0 if i % 3 else .06), k * s.rng.uniform(.9, 1.15), np.array(tint) * s.rng.uniform(.85, 1.1))
def hall():
    s = Hall(); r = np.random.default_rng(12); X, Z, H = 11.0, 8.0, 9.4; s.bound = [-X, Z, X, -Z]; s.ys = (.4, 1.4, 2.8, 4.6, 6.2); S_ = s.sign
    g1 = S_("", "SORTING HALL", "17494d", "ffe2a0"); g2 = S_("", "LAST POST  ·  12:00", "7c1f18", "ffe9b8"); g3 = S_("", "MIND YOUR HEAD", "e0a326", "3a1a10"); g4 = S_("", "WRAP IT TWICE", "2c5f3a", "fff0c4", False); g5 = S_("", "NO SLEEPING ON THE SACKS", "4a2f55", "ffe2a0"); g6 = S_("", "EVERYTHING ARRIVES", "17494d", "ffe2a0"); g7 = S_("", "UP", "7c1f18", "ffe9b8"); g8 = S_("", "WEIGH TWICE", "17494d", "ffe2a0")
    # ---- floor: big tiles in the middle, boards round the edge
    for i in range(18):
        for j in range(12):
            a = r.uniform(.88, 1.08); c = np.array((1.28, 1.16, .92) if (i + j) % 2 else (.20, .50, .50)) * a; x, z = -9 + i, -6 + j; s.poly("floor", [[x, 0, z + 1], [x + 1, 0, z + 1], [x + 1, 0, z], [x, 0, z]], [[0, 0], [1, 0], [1, 1], [0, 1]], tint=c)
    for a, b, c, d in ((-X, Z, X, 6), (-X, -6, X, -Z), (-X, 6, -9, -6), (9, 6, X, -6)): s.poly("boards", [[a, 0, b], [c, 0, b], [c, 0, d], [a, 0, d]], tint=(1.0, .70, .46))
    [s.box("gold", [-9, 0, z - .02], [9, .012, z + .02]) for z in (-6, 6)]; [s.box("gold", [x - .02, 0, -6], [x + .02, .012, 6]) for x in (-9, 9)]
    # ---- walls: panels below, warm plaster above, a rail between; beams and a glass roof
    W = [([-X, 0, -Z], [X, 0, -Z], A(0, 0, 1)), ([X, 0, -Z], [X, 0, Z], A(-1, 0, 0)), ([X, 0, Z], [-X, 0, Z], A(0, 0, -1)), ([-X, 0, Z], [-X, 0, -Z], A(1, 0, 0))]
    for a, b, n in W:
        a, b = A(*a), A(*b); L = np.linalg.norm(b - a); d = (b - a) / L; u = [[0, 0], [L, 0], [L, 1], [0, 1]]; s.poly("plaster", [a + [0, 1.5, 0], b + [0, 1.5, 0], b + [0, H, 0], a + [0, H, 0]], tint=(1.42, .98, .60)); s.poly("wood", [a, b, b + [0, 1.5, 0], a + [0, 1.5, 0]], tint=(.24, .52, .50))
        for y, h, o in ((0, .22, .06), (1.44, .10, .08), (4.30, .10, .07), (H - .3, .3, .16)): s.box("wood", a + [0, y, 0], b + n * o + [0, y + h, 0], tint=(.40, .24, .15) if y else (.12, .28, .28))
        k = int(L / 1.1)
        for i in range(k): p = a + d * (L * (i + .5) / k); s.block("wood", p - d * .42 + [0, .36, 0], p + d * .42 + n * .035 + [0, 1.30, 0], .03, tint=(.30, .62, .58))
    s.poly("wood", [[-X, H, -Z], [X, H, -Z], [X, H, Z], [-X, H, Z]], tint=(.42, .30, .22))
    for x in np.arange(-8.8, 9, 4.4): s.block("wood", [x - .16, H - .55, -Z], [x + .16, H, Z], .04, tint=(.52, .33, .21))
    for x in (-X + .22, X - .22):
        for z in (-Z + .22, Z - .22): s.block("wood", [x - .22, 0, z - .22], [x + .22, H, z + .22], .04, tint=(.46, .29, .18))
    # ---- tall windows with the moon behind them
    s.panels = []
    for wall, c in (("n", -5.5), ("n", 4.6), ("w", -1.0), ("w", 4.4), ("s", -2.9), ("e", -3.2)):
        w, y0, y1 = 1.05, 5.0, 8.1; e = lambda a, y, o: {"n": A(c + a, y, -Z + o), "s": A(c - a, y, Z - o), "w": A(-X + o, y, c - a), "e": A(X - o, y, c + a)}[wall]; T = [e(math.cos(t) * w, y1 - .1 + math.sin(t) * .75, .03) for t in np.linspace(0, np.pi, 9)]
        s.poly("glow", [e(-w, y0, .03), e(w, y0, .03), *T], [[0, 0]] * 11, tint=hexc("2f4a94"), emit=.42)
        for k in range(16): sa, sy, q = r.uniform(-w * .85, w * .85), r.uniform(y0 + .5, y1 + .2), r.uniform(.010, .022); s.poly("glow", [e(sa - q, sy, .036), e(sa, sy - q, .036), e(sa + q, sy, .036), e(sa, sy + q, .036)], [[0, 0]] * 4, tint=(1, 1, 1.1), emit=1.4)
        if wall == "n" and c > 0: s.poly("glow", [e(.42 + math.cos(t) * .30, 7.45 + math.sin(t) * .30, .038) for t in np.linspace(0, 2 * np.pi, 25)[:-1]], [[0, 0]] * 24, tint=(1.0, .97, .84), emit=1.9)
        for a0, a1, yy0, yy1 in ((-w - .14, -w, y0 - .1, y1), (w, w + .14, y0 - .1, y1), (-.035, .035, y0, y1 + .62), (-w, w, 6.0, 6.07), (-w, w, 7.05, 7.12)): s.box("wood", e(a0, yy0, 0), e(a1, yy1, .13), tint=(.92, .86, .74))
        s.block("wood", e(-w - .25, y0 - .2, 0), e(w + .25, y0 - .06, .32), .03, tint=(.92, .86, .74)); s.tube("wood", [e(math.cos(t) * (w + .07), y1 - .1 + math.sin(t) * .82, .07) for t in np.linspace(0, np.pi, 13)], .085, 6, tint=(.92, .86, .74))
        n = {"n": (0, -.55, 1), "s": (0, -.55, -1), "w": (1, -.55, 0), "e": (-1, -.55, 0)}[wall]; p = e(0, 6.6, .16); s.panels.append((tuple(p), n, 1.9, 2.8, (.42, .58, 1.0), 260))
    # ---- the loading door, a hand's breadth open to the night
    s.box("black", [-9.0, 0, Z - .02], [-5.6, 3.1, Z - .01]); s.shutter(-9.0, -5.6, .30, 3.0, Z - .06, -1, tint=(.80, .42, .12)); s.block("iron", [-9.0, .22, Z - .12], [-5.6, .34, Z - .02], .02); s.poly("glow", [[-5.6, .01, Z - .03], [-9.0, .01, Z - .03], [-9.0, .22, Z - .03], [-5.6, .22, Z - .03]], tint=hexc("5f86d8"), emit=.8)
    for x in (-9.16, -5.44): s.block("wood", [x - .16, 0, Z - .22], [x + .16, 3.3, Z], .04, tint=DARK)
    s.block("wood", [-9.4, 3.1, Z - .30], [-5.2, 3.55, Z], .05, tint=DARK); s.board(g1, [[-6.2, 3.7, Z - .1], [-8.4, 3.7, Z - .1], [-8.4, 4.25, Z - .1], [-6.2, 4.25, Z - .1]], emit=.12, back=False); s.spots["start"] = [-7.3, 0, 4.7, 0.0]
    [s.box("paint", [-9.0 + i * .68, .004, Z - 1.5], [-9.0 + i * .68 + .34, .008, Z - 1.38], tint=OCHRE) for i in range(5)]
    # ---- the long table where the last parcel waits
    def table(x0, x1, z0, z1, h, tint=WOOD, legs=.11):
        s.block("wood", [x0, h - .10, z0], [x1, h, z1], .025, tint=tint, solid=False); s.solid([x0, h - .22, z0], [x1, h, z1], "wood"); s.block("wood", [x0 + .1, h - .24, z0 + .08], [x1 - .1, h - .10, z1 - .08], .02, tint=np.array(tint) * .75)
        for x in (x0 + .12, x1 - .12):
            for z in (z0 + .12, z1 - .12): s.lathe("wood", [x, 0, z], [[legs * .8, 0], [legs * .9, .06], [legs * .55, .12], [legs, .34], [legs * .8, h - .12], [legs, h - .1]], 12, tint=np.array(tint) * .8); s.solid([x - .09, 0, z - .09], [x + .09, h - .2, z + .09], "wood")
    table(-5.3, -1.9, 3.5, 5.0, .80); s.spots["parcel"] = [-3.3, .80, 3.86]
    s.lathe("paint", [-4.7, .80, 4.5], [[.10, 0], [.11, .02], [.09, .03], [.03, .06], [.025, .17], [.05, .19], [.05, .23], [0, .25]], 14, tint=RED); s.block("wood", [-4.95, .80, 3.75], [-4.35, .86, 4.15], .015, tint=PLUM); s.box("paper", [-4.9, .86, 3.8], [-4.55, .868, 4.1], tint=PAPER); s.box("paper", [-4.8, .868, 3.85], [-4.45, .874, 4.08], tint=(.95, .82, .60), turn=.3)
    for i in range(5): s.box("paper", [-2.6 + .03 * (i % 2), .80 + i * .028, 4.45 + .02 * (i % 3)], [-2.15, .826 + i * .028, 4.78], tint=np.array(PAPER) * (1.05 - .06 * (i % 3)), turn=.08 * (i % 3))
    # ---- level one: the big cabinet of pigeonholes
    y1 = 2.30; s.solid([-X, 0, -Z], [-7.0, y1, -3.2], "wood"); s.block("wood", [-X, y1 - .14, -Z], [-6.88, y1, -3.08], .04, tint=WOOD); s.block("wood", [-X, 0, -Z], [-6.94, .16, -3.14], .03, tint=np.array(DARK) * .8)
    s.holes([-X + .30, .20, -Z], [-7.14, y1 - .16, -3.2], "+z", 8, 5, r=r); s.holes([-X, .20, -Z + 1.75], [-7.0, y1 - .16, -3.34], "+x", 7, 5, r=r); s.box("wood", [-7.05, .16, -Z], [-7.0, y1 - .14, -Z + 1.76], tint=DARK)
    for x, z in ((-7.07, -3.27), (-X + .15, -3.27)): s.block("wood", [x - .09, 0, z - .09], [x + .09, y1 - .1, z + .09], .03, tint=np.array(DARK) * 1.1)
    s.board(g3, [[-6.90, 2.50, -6.25], [-6.90, 2.50, -6.26], [-6.90, 2.51, -6.26], [-6.90, 2.51, -6.25]], emit=0, back=False) if False else None
    s.spots["lever"] = [-7.75, y1, -5.55]
    s.block("wood", [-X, y1, -4.8], [-X + .55, y1 + .7, -3.6], .03, tint=PLUM, solid=True, tag="wood"); s.block("wood", [-X, y1 + .7, -4.6], [-X + .5, y1 + 1.2, -3.8], .03, tint=np.array(WOOD) * .9, solid=True, tag="wood"); [s.block("gold", [-X + .55, y1 + .30, z - .10], [-X + .58, y1 + .36, z + .10], .008) for z in (-4.5, -3.9)]
    s.lathe("paint", [-9.6, y1, -7.3], [[.20, 0], [.24, .05], [.26, .30], [.22, .34], [.20, .32], [0, .30]], 18, tint=(.80, .34, .18)); [s.tube("paint", [[-9.6, y1 + .3, -7.3], [-9.6 + math.cos(a) * .22, y1 + .72 + .1 * (i % 2), -7.3 + math.sin(a) * .22], [-9.6 + math.cos(a) * .48, y1 + .74 - .16 * (i % 3), -7.3 + math.sin(a) * .48]], .026, 5, tint=np.array(LEAF) * (1 + .2 * (i % 2))) for i, a in enumerate(np.linspace(0, 6, 9))]; s.solid([-9.84, y1, -7.54], [-9.36, y1 + .34, -7.06], "clay")
    # a rail in the floor for the heavy trolley
    for z in (-4.85, -3.95): s.box("steel", [-6.9, 0, z - .035], [-.2, .02, z + .035]); 
    [s.box("iron", [x, 0, -4.95], [x + .10, .012, -3.85], tint=(.6, .5, .45)) for x in np.arange(-6.7, -.3, .62)]; s.block("iron", [-.30, 0, -4.95], [-.12, .34, -3.85], .03, tint=RED, solid=True, tag="metal"); s.spots["trolley"] = [-2.0, 0, -4.4, -6.22, -1.02]
    # ---- the belt along the north wall, and the presses
    s.solid([-7.0, y1 - .34, -Z], [1.6, y1, -6.4], "belt"); s.poly("belt", [[-7.0, y1, -6.52], [1.55, y1, -6.52], [1.55, y1, -7.88], [-7.0, y1, -7.88]]); s.block("paint", [-7.0, y1 - .36, -6.54], [1.62, y1 + .02, -6.38], .03, tint=TEAL); s.box("paint", [-7.0, y1 - .36, -Z], [1.6, y1 + .02, -7.86], tint=TEAL); s.box("black", [-7.0, y1 - .30, -7.9], [1.55, y1 - .22, -6.5])
    s.lathe("belt", [1.56, y1 - .15, -7.2], [[.0, -.68], [.15, -.68], [.15, .68], [0, .68]], 16, axis="z")
    for x in np.arange(-6.4, 1.6, 1.55): [s.block("iron", [x - .06, 0, z - .06], [x + .06, y1 - .34, z + .06], .015, tint=(.35, .5, .5)) for z in (-6.55, -7.8)]; s.tube("iron", [[x, .5, -6.55], [x, 1.3, -7.8]], .025, 5); s.lathe("gold", [x, y1 - .17, -6.375], [[0, -.0], [.055, 0], [.055, .02], [0, .03]], 12, axis="z"); s.solid([x - .08, 0, -6.63], [x + .08, y1 - .34, -6.47], "metal")
    s.spots["presses"] = [[-4.6, -7.2, 0.0], [-1.5, -7.2, 1.3]]
    for x, _, _ in s.spots["presses"]:
        for q in (-1, 1): s.block("iron", [x + q * .86 - .09, y1 - .2, -6.52], [x + q * .86 + .09, 5.1, -6.32], .02, tint=(.9, .55, .14)); s.solid([x + q * .86 - .09, y1 - .2, -6.52], [x + q * .86 + .09, 5.1, -6.32], "metal")
        s.block("iron", [x - 1.0, 5.0, -Z], [x + 1.0, 5.75, -6.25], .05, tint=TEAL); s.solid([x - 1.0, 5.0, -Z], [x + 1.0, 5.75, -6.25], "metal"); s.lathe("gold", [x, 5.38, -6.23], [[0, 0], [.20, 0], [.20, .02], [.16, .04], [0, .04]], 20, axis="z"); s.board(g3, [[x - .62, 5.82, -6.4], [x + .62, 5.82, -6.4], [x + .62, 6.28, -6.4], [x - .62, 6.28, -6.4]], emit=.10)
    # ---- the great scale
    s.spots["pans"] = [[2.92, -6.9], [6.32, -6.9], .12, 4.40, 1.02]; cx = 4.62
    s.block("wood", [cx - .55, 0, -7.75], [cx + .55, .30, -6.05], .05, tint=DARK, solid=True, tag="wood"); s.lathe("paint", [cx, .30, -6.9], [[.34, 0], [.36, .08], [.20, .20], [.15, .5], [.13, 4.2], [.12, 7.2], [.20, 7.35], [.20, 7.55], [0, 7.6]], 18, tint=(.72, .16, .10)); s.solid([cx - .15, .3, -7.05], [cx + .15, 7.9, -6.75], "metal")
    [s.lathe("gold", [cx, y, -6.9], [[.15, -.05], [.20, -.03], [.21, 0], [.20, .03], [.15, .05]], 18) for y in (.85, 2.6, 4.6, 6.6)]; s.board(g8, [[cx - .42, 1.25, -6.72], [cx + .42, 1.25, -6.72], [cx + .42, 1.60, -6.72], [cx - .42, 1.60, -6.72]], emit=.05)
    # ---- the line of hooks under the roof goes round
    s.spots["line"] = [[2.7, -5.15], [9.0, -5.15], [9.0, 3.5], [2.7, 3.5]]; s.spots["line_y"] = 7.05; R_ = 1.1; pts = []
    for i, (x, z) in enumerate(s.spots["line"]):
        a0 = [np.pi, 1.5 * np.pi, 0, .5 * np.pi][i]; ox, oz = x + (R_ if x < 5 else -R_), z + (R_ if z < 0 else -R_); pts += [[ox + math.cos(a) * R_, oz + math.sin(a) * R_] for a in np.linspace(a0, a0 + np.pi / 2, 7)]
    s.spots["path"] = [[round(q, 4) for q in p] for p in pts]; pts.append(pts[0]); s.tube("iron", [[x, 7.16, z] for x, z in pts], .055, 8, tint=(.95, .6, .2)); [s.tube("iron", [[x, 7.2, z], [x, H - .5, z]], .02, 5) for x, z in ((2.7, -2), (2.7, 1.6), (9, -2), (9, 1.2), (5.8, -5.15), (5.8, 3.5))]
    # ---- the balcony with the chute, under the clock
    yb = 4.40; bx, bz = 7.2, 2.2; s.solid([bx, yb - .3, bz], [X, yb, Z], "wood"); s.block("wood", [bx, yb - .30, bz], [X, yb - .08, Z], .04, tint=DARK); s.poly("boards", [[bx, yb, Z], [X, yb, Z], [X, yb, bz], [bx, yb, bz]], tint=(1.05, .72, .46)); s.block("wood", [bx - .08, yb - .12, bz - .08], [X, yb + .001, bz + .10], .03, tint=WOOD); s.block("wood", [bx - .08, yb - .12, bz - .08], [bx + .10, yb + .001, Z], .03, tint=WOOD)
    for x in np.arange(bx + .4, X, .9): s.block("wood", [x - .07, yb - .52, bz + .05], [x + .07, yb - .28, Z], .02, tint=np.array(DARK) * .9)
    for x, z in ((bx + .15, bz + .15), (bx + .15, 5.2)): s.block("wood", [x - .14, 0, z - .14], [x + .14, yb - .3, z + .14], .035, tint=(.72, .16, .10)); s.solid([x - .14, 0, z - .14], [x + .14, yb - .3, z + .14], "wood"); [s.block("wood", [x - .20, y, z - .20], [x + .20, y + .14, z + .20], .03, tint=GOLD) for y in (0, yb - .62)]
    def rail(a, b):
        a, b = A(*a), A(*b); L = np.linalg.norm(b - a); n = int(L / .22); d = (b - a) / L; w = A(abs(d[2]), 0, abs(d[0])) * .05; s.block("wood", a - w + [0, .78, 0], b + w + [0, .88, 0], .025, tint=WOOD); s.box("wood", a - w * .6 + [0, .08, 0], b + w * .6 + [0, .14, 0], tint=DARK); s.solid(a - w, b + w + [0, .88, 0], "wood")
        for i in range(n): p = a + d * L * (i + .5) / n; s.lathe("wood", p, [[.028, .14], [.042, .26], [.022, .36], [.036, .52], [.022, .70], [.03, .78]], 7, tint=(.92, .84, .68))
        for p in (a, b): s.block("wood", p - [.07, 0, .07], p + [.07, 1.0, .07], .02, tint=(.72, .16, .10)); s.lathe("gold", p + [0, 1.0, 0], [[.05, 0], [.075, .05], [.05, .11], [0, .13]], 12)
    rail([bx + .06, yb, 4.6], [bx + .06, yb, Z - .1]); rail([10.0, yb, bz + .06], [X - .1, yb, bz + .06])
    s.spots["drop"] = [9.0, 3.1]
    # the chute: a brass horn in the wall, and glass pipe up to the roof
    cz = 6.3; s.lathe("gold", [X - 1.05, yb + .98, cz], [[.72, 0], [.80, .02], [.80, .08], [.70, .14], [.52, .40], [.44, .70], [.42, 1.05]], 30, axis="x"); s.lathe("black", [X - 1.02, yb + .98, cz], [[.70, .02], [.50, .40], [.41, .70], [0, .72]][::-1], 30, axis="x"); s.solid([X - 1.05, yb, cz - .62], [X, yb + .34, cz + .62], "metal"); s.block("wood", [X - .95, yb, cz - .55], [X, yb + .34, cz + .55], .04, tint=TEAL); s.solid([X - .55, yb + .3, cz - .6], [X, yb + 1.7, cz + .6], "chute"); s.spots["chute"] = [X - .95, yb + .98, cz]
    s.tube("gold", [[X - .30, yb + 1.6, cz], [X - .30, yb + 2.0, cz], [X - .30, H, cz]], .30, 16); [s.lathe("iron", [X - .30, y, cz], [[.30, -.05], [.35, -.04], [.35, .04], [.30, .05]], 18, tint=(.4, .7, .7)) for y in (yb + 1.9, yb + 2.9, yb + 3.9)]; s.board(g6, [[X - .06, yb + 1.05, cz - 2.55], [X - .06, yb + 1.05, cz - 1.05], [X - .06, yb + 1.6, cz - 1.05], [X - .06, yb + 1.6, cz - 2.55]], emit=.15, back=False)
    s.lathe("glow", [X - 1.02, yb + .98, cz], [[.74, 0], [.78, .01]], 30, axis="x", tint=hexc("ffb648"), emit=1.2); s.light([X - 1.5, yb + 1.5, cz], hexc("ffc070"), 16, .2)
    # the clock over it all, on the east wall between the gallery and the roof
    ck = A(X - .10, 7.4, 0.9); s.lathe("wood", ck, [[0, -.10], [1.28, -.10], [1.32, -.04], [1.22, .06], [1.12, .06]][::-1], 40, axis="x", tint=DARK); s.lathe("glow", ck - [.02, 0, 0], [[0, 0], [1.14, 0]], 40, axis="x", tint=hexc("ffe9b8"), emit=.55); s.spots["clock"] = [float(ck[0] - .06), 7.4, .9]
    for i in range(12): a = i * np.pi / 6; q = ck + [-.045, math.cos(a) * .95, math.sin(a) * .95]; s.box("black", q - [.01, .05 + .04 * (i % 3 == 0), .022], q + [.01, .05 + .04 * (i % 3 == 0), .022]) if i % 6 == 0 else s.lathe("black", q, [[0, -.01], [.045 if i % 3 == 0 else .028, -.01], [.045 if i % 3 == 0 else .028, .01], [0, .01]], 8, axis="x")
    s.light([X - 1.2, 7.4, .9], hexc("ffe0a0"), 26, .5); s.board(g2, [[X - .05, 5.45, .0], [X - .05, 5.45, 1.8], [X - .05, 5.95, 1.8], [X - .05, 5.95, .0]], emit=.15, back=False)
    # ---- a ladder down from the balcony
    lx, lz = bx - .10, 3.55; [s.tube("wood", [[lx, 0, lz + q], [lx, yb + .55, lz + q]], .045, 8, tint=OCHRE) for q in (-.30, .30)]; [s.tube("wood", [[lx, y, lz - .30], [lx, y, lz + .30]], .030, 7, tint=WOOD) for y in np.arange(.28, yb + .1, .28)]; s.spots["ladder"] = [lx, lz, 0, yb, 1.0]; s.board(g7, [[bx - .02, 1.1, lz + .55], [bx - .02, 1.1, lz + 1.05], [bx - .02, 1.45, lz + 1.05], [bx - .02, 1.45, lz + .55]], emit=.1) if False else None
    # ---- under the balcony: the counter, the bell, the stove corner
    s.solid([7.9, 0, 3.4], [8.7, 1.05, 7.0], "wood"); s.block("wood", [7.9, 0, 3.4], [8.7, .97, 7.0], .03, tint=TEAL); s.block("wood", [7.78, .95, 3.28], [8.82, 1.05, 7.12], .03, tint=WOOD); [s.block("wood", [7.86, .18, z - .38], [7.90, .84, z + .38], .02, tint=np.array(TEAL) * 1.4) for z in (3.95, 4.85, 5.75, 6.6)]; s.bell(8.2, 1.05, 4.2); s.spots["bell"] = [8.2, 1.05, 4.2]
    s.block("wood", [8.0, 1.05, 5.3], [8.6, 1.08, 6.2], .01, tint=PLUM); s.block("iron", [8.1, 1.08, 5.5], [8.5, 1.28, 6.0], .05, tint=(.2, .2, .22)); s.block("iron", [8.2, 1.26, 5.55], [8.32, 1.38, 5.95], .03, tint=(.3, .3, .32)); s.box("paper", [8.24, 1.36, 5.6], [8.25, 1.62, 5.9], tint=PAPER); s.solid([8.05, 1.05, 5.4], [8.55, 1.3, 6.1], "metal")
    s.holes([X - .45, .3, 3.4], [X, 3.3, 7.4], "-x", 9, 7, r=r); s.solid([X - .45, 0, 3.3], [X, 3.4, 7.5], "wood"); s.block("wood", [X - .5, 0, 3.3], [X, .30, 7.5], .03, tint=DARK); s.block("wood", [X - .52, 3.3, 3.28], [X, 3.42, 7.52], .03, tint=WOOD); s.pendant(9.3, 5.2, 2.9, yb - .3, 30, r=.34, shade=(.72, .16, .10))
    s.lathe("iron", [9.9, 0, -6.7], [[.42, .16], [.50, .20], [.52, .30], [.44, .40], [.44, .95], [.54, 1.02], [.50, 1.10], [.30, 1.16], [.14, 1.20], [.14, 9.3]], 22, tint=(.32, .34, .38)); [s.tube("iron", [[9.9 + math.cos(a) * .34, .2, -6.7 + math.sin(a) * .34], [9.9 + math.cos(a) * .48, 0, -6.7 + math.sin(a) * .48]], .04, 6) for a in (.8, 2.4, 3.9, 5.5)]; s.solid([9.42, 0, -7.18], [10.38, 1.14, -6.22], "metal"); s.box("glow", [9.72, .52, -6.25], [10.08, .76, -6.23], tint=hexc("ff8a30"), emit=2.2); [s.box("iron", [9.70 + i * .09, .50, -6.24], [9.72 + i * .09, .78, -6.21]) for i in range(5)]; s.light([9.9, .7, -5.7], hexc("ff8a3a"), 22, .25)
    s.block("cloth", [9.0, .36, -4.4], [9.9, .54, -3.5], .07, tint=(.75, .20, .14)); s.block("cloth", [9.72, .50, -4.4], [9.95, 1.22, -3.5], .08, tint=(.75, .20, .14)); [s.block("wood", [x - .04, 0, z - .04], [x + .04, .38, z + .04], .01, tint=DARK) for x in (9.1, 9.84) for z in (-4.3, -3.6)]; [s.block("wood", [9.1, .72, z - .05], [9.85, .80, z + .05], .02, tint=DARK) for z in (-4.42, -3.48)]; s.solid([9.0, 0, -4.45], [9.95, .54, -3.45], "cloth"); s.solid([9.72, .5, -4.45], [9.95, 1.22, -3.45], "cloth")
    s.lathe("wood", [10.3, 0, -1.6], [[.26, 0], [.26, .04], [.05, .08], [.035, 1.0], [.045, 1.7], [.02, 1.95], [0, 1.98]], 14, tint=DARK); [s.tube("wood", [[10.3, 1.7, -1.6], [10.3 + math.cos(a) * .2, 1.72, -1.6 + math.sin(a) * .2], [10.3 + math.cos(a) * .27, 1.86, -1.6 + math.sin(a) * .27]], .018, 6, tint=DARK) for a in (0, 2.1, 4.2)]; s.lathe("cloth", [10.05, 1.66, -1.62], [[.14, 0], [.15, .02], [.10, .05], [.09, .16], [0, .18]], 16, tint=(.10, .30, .32)); s.solid([10.18, 0, -1.72], [10.42, 1.98, -1.48], "wood")
    # ---- the sacks by the west wall, and the shelf that is too high
    pile(s, -9.7, .7, 17, 1.15, 0, 1.55); pile(s, -9.7, .7, 8, .62, .42, 1.45); s.solid([-10.75, 0, -.35], [-8.65, .78, 1.75], "sacks"); s.block("wood", [-X, 4.02, -.9], [-X + 1.15, 4.16, 2.4], .04, tint=WOOD); s.solid([-X, 3.98, -.9], [-X + 1.15, 4.16, 2.4], "wood"); [s.tube("iron", [[-X + .02, 3.45, z], [-X + .95, 4.0, z]], .035, 6) for z in (-.6, 2.1)]; s.board(g5, [[-X + .05, 1.75, 1.9], [-X + .05, 1.75, .1], [-X + .05, 2.35, .1], [-X + .05, 2.35, 1.9]], emit=.08, back=False)
    [s.block("paper", [-X + .15, 4.16, z], [-X + .15 + w, 4.16 + h, z + d], .01, tint=c) for z, w, h, d, c in ((-.7, .5, .34, .45, (.74, .50, .28)), (-.2, .42, .22, .4, (.86, .66, .40)), (1.75, .55, .42, .5, (.66, .42, .24)))]
    # ---- two tall shelves with just enough room between them
    for x0, x1, f in ((-1.35, -.45, "+x"), (1.05, 1.95, "-x")):
        s.solid([x0, 0, 5.55], [x1, 3.9, Z], "wood"); s.block("wood", [x0 - .05, 3.78, 5.5], [x1 + .05, 3.92, Z], .04, tint=WOOD); s.block("wood", [x0 - .02, 0, 5.53], [x1 + .02, .22, Z], .03, tint=DARK); s.box("wood", [x0, .2, 5.6], [x1, 3.8, Z], tint=np.array(TEAL) * .9, skip=f); s.holes([x0 + .04, .26, 5.55], [x1 - .04, 3.74, 6.0], "-z", 2, 8, r=r, deep=.05 if False else .24); s.holes([x0, .26, 5.9], [x1, 3.74, Z - .05], f, 4, 8, r=r, deep=.22, full=.7)
        for z in (5.58,): [s.block("wood", [x - .05, 0, z - .06], [x + .05, 3.8, z + .06], .015, tint=DARK) for x in (x0 + .03, x1 - .03)]
    # ---- a tall rack in the middle of the room: the line goes past its top
    s.solid([2.0, 0, 2.7], [3.6, 3.6, 4.0], "wood"); [s.block("wood", [x - .07, 0, z - .07], [x + .07, 3.5, z + .07], .02, tint=DARK) for x in (2.07, 3.53) for z in (2.77, 3.93)]
    for y in (.12, 1.0, 1.88, 2.76, 3.5): s.block("wood", [1.98, y, 2.68], [3.62, y + .10, 4.02], .025, tint=WOOD)
    for y in (.22, 1.1, 1.98, 2.86):
        x = 2.18
        while x < 3.25: w, h, d = r.uniform(.28, .5), r.uniform(.25, .58), r.uniform(.6, .95); c = np.array([(.80, .54, .30), (.68, .42, .24), (.90, .72, .46), (.30, .46, .46), (.74, .28, .20)][r.integers(5)]); x1 = min(x + w, 3.45); s.block("paper", [x, y, 3.35 - d / 2], [x1, y + h, 3.35 + d / 2], .012, tint=c); m = (x + x1) / 2; s.box("paint", [m - .015, y, 3.35 - d / 2 - .004], [m + .015, y + h + .004, 3.35 + d / 2 + .004], tint=np.array(c) * .45); s.box("paint", [x - .003, y + h * .5 - .012, 3.35 - d / 2 - .004], [x1 + .003, y + h * .5 + .012, 3.35 + d / 2 + .004], tint=np.array(c) * .45); x = x1 + .05
    # ---- notice board, map, bits on the walls
    s.block("wood", [-4.6, 1.75, -Z], [-3.0, 1.76, -Z + .01], .002) if False else None
    s.block("wood", [-X, 1.9, 4.9], [-X + .07, 3.4, 7.2], .02, tint=DARK); s.poly("cloth", [[-X + .075, 2.0, 7.1], [-X + .075, 2.0, 5.0], [-X + .075, 3.3, 5.0], [-X + .075, 3.3, 7.1]], tint=(.95, .62, .34)); [s.poly("paper", [[-X + .08, y, z + w], [-X + .08, y, z], [-X + .08, y + h, z + .02], [-X + .08, y + h, z + w + .02]], tint=np.array([PAPER, (.70, .82, .86), (.96, .78, .50)][i % 3]) * 1.1) for i, (y, z, w, h) in enumerate(((2.1, 5.15, .45, .55), (2.75, 5.3, .5, .4), (2.15, 5.85, .55, .42), (2.7, 6.05, .38, .5), (2.1, 6.6, .4, .6), (2.8, 6.6, .42, .36)))]
    s.board(g4, [[-3.6, 2.2, Z - .06], [-5.0, 2.2, Z - .06], [-5.0, 2.75, Z - .06], [-3.6, 2.75, Z - .06]], emit=.08, back=False)
    s.barrel(-10.3, 3.4, .36, .95); s.solid([-10.62, 0, 3.08], [-9.98, .95, 3.72], "wood"); s.block("paper", [4.6, 0, 6.9], [5.7, .8, 7.8], .015, tint=(.78, .52, .30), solid=True, tag="wood"); s.box("paint", [5.12, 0, 6.895], [5.18, .803, 7.8], tint=(.3, .18, .1)); s.block("paper", [5.75, 0, 7.0], [6.6, .55, 7.75], .015, tint=(.88, .66, .42), solid=True, tag="wood"); s.block("paper", [4.75, .8, 7.05], [5.45, 1.25, 7.7], .015, tint=(.32, .50, .50), solid=True, tag="wood"); s.box("paint", [4.75, 1.0, 7.045], [5.45, 1.04, 7.7], tint=RED)
    s.poly("cloth", [[-9.2, .006, 6.9], [-5.4, .006, 6.9], [-5.4, .006, 5.4], [-9.2, .006, 5.4]], tint=(.62, .14, .10)); s.poly("cloth", [[-9.0, .008, 6.7], [-5.6, .008, 6.7], [-5.6, .008, 5.6], [-9.0, .008, 5.6]], tint=(.85, .55, .24))
    # ---- lamps
    for x, z, y, e in ((-7.2, 3.6, 4.9, 95), (-3.4, 4.2, 4.6, 80), (-7.4, -4.6, 5.6, 80), (-2.6, -2.2, 5.1, 95), (3.2, .2, 5.3, 85), (6.2, -4.0, 6.2, 70), (5.4, 5.2, 5.0, 70), (-2.9, -5.6, 6.5, 40)): s.pendant(x, z, y, H, e, shade=TEAL if x < 3 else (.72, .16, .10))
    s.pendant(8.6, 6.9, 7.0, H, 60, shade=TEAL); s.pendant(.3, 7.0, 6.2, H, 34, shade=(.72, .16, .10))
    # ---- what is not nailed down
    s.spots["crates"] = [[.2, 0, 2.5], [.95, 0, 2.75]]; s.spots["sacks"] = [[4.0, 0, -3.6], [7.9, 0, -2.6], [5.2, 0, .8]]; s.spots["letters"] = [[-X + .55, 4.16, .9], [1.5, 3.92, 6.6], [2.8, 3.6, 3.3]]
    return s
def props():                                      # each round its own middle: things to carry stand on y 0
    s = Hall(); r = np.random.default_rng(3)
    def g(n): s.group = n
    g("parcel"); s.block("paper", [-.24, 0, -.21], [.24, .40, .21], .022, tint=(.92, .62, .34)); s.box("paint", [-.030, -.003, -.216], [.030, .404, .216], tint=(.86, .10, .08)); s.box("paint", [-.246, -.003, -.028], [.246, .404, .028], tint=(.86, .10, .08))
    for q in (-1, 1): s.lathe("paint", [q * .075, .43, 0], [[0, -.075], [.030, -.05], [.042, 0], [.026, .05], [0, .075]], 12, tint=(.94, .14, .10), axis="x"); s.tube("paint", [[0, .425, 0], [q * .05, .415, .07], [q * .09, .405, .13]], .012, 5, tint=(.86, .10, .08))
    s.lathe("paint", [0, .43, 0], [[0, -.03], [.03, 0], [0, .03]], 10, tint=(.70, .07, .06)); s.box("paper", [-.20, .16, .211], [-.06, .30, .214], tint=(1.0, .95, .8)); s.box("paint", [.10, .25, .211], [.19, .35, .215], tint=(.16, .5, .5)); s.box("paper", [.112, .262, .213], [.178, .338, .217], tint=(1.0, .9, .6))
    g("crate"); s.block("wood", [-.29, .02, -.29], [.29, .56, .29], .01, tint=(.80, .54, .30))
    for a in (-1, 1):
        for b in (-1, 1): s.block("wood", [a * .30 - .035, 0, b * .30 - .035], [a * .30 + .035, .58, b * .30 + .035], .012, tint=(1.05, .74, .42)); s.block("wood", [-.30, .29 + b * .25 - .04, a * .305 - .018], [.30, .29 + b * .25 + .04, a * .305 + .018], .008, tint=(1.05, .74, .42)); s.block("wood", [a * .305 - .018, .29 + b * .25 - .04, -.30], [a * .305 + .018, .29 + b * .25 + .04, .30], .008, tint=(1.05, .74, .42))
    g("sack"); s.lathe("cloth", [0, 0, 0], [[0, 0], [.22, .01], [.30, .08], [.315, .20], [.27, .36], [.15, .47], [.075, .50], [.075, .53], [.13, .60], [.10, .60], [0, .54]], 20, tint=(.90, .74, .48), ribs=.05); s.lathe("paint", [0, .515, 0], [[.075, -.025], [.098, 0], [.075, .025]], 14, tint=(.72, .14, .10)); s.box("paint", [-.10, .16, .305], [.10, .28, .312], tint=(.12, .40, .42))
    g("trolley"); s.block("wood", [-.62, .92, -.50], [.62, 1.05, .50], .03, tint=(.95, .60, .34)); s.block("wood", [-.60, .24, -.48], [.60, .36, .48], .02, tint=(.50, .30, .18)); [s.block("iron", [x - .05, .24, z - .05], [x + .05, .94, z + .05], .015, tint=(.16, .55, .55)) for x in (-.54, .54) for z in (-.42, .42)]
    [s.lathe("iron", [x, .14, z], [[0, -.05], [.14, -.05], [.14, -.025], [.115, -.02], [.115, .05], [0, .05]], 18, axis="z", tint=(.9, .55, .14)) for x in (-.42, .42) for z in (-.45, .45)]; [s.tube("iron", [[x * .62, .74, -.30], [x * .72, .78, -.30], [x * .72, .78, .30], [x * .62, .74, .30]], .028, 8, tint=(.95, .62, .16)) for x in (-1, 1)]
    for x, z, w, h, c in ((-.3, -.2, .4, .3, (.80, .54, .30)), (.2, .1, .45, .42, (.30, .46, .46)), (.28, -.28, .3, .26, (.90, .72, .46))): s.block("paper", [x - w / 2, .36, z - .16], [x + w / 2, .36 + h, z + .18], .01, tint=c)
    g("press"); s.block("iron", [-.66, .22, -.66], [.66, .95, .66], .05, tint=(.85, .16, .10)); s.block("iron", [-.60, 0, -.60], [.60, .22, .60], .03, tint=(.28, .28, .32)); [s.box("paint", [-.665 + i * .19, .30, .662], [-.665 + i * .19 + .095, .42, .667], tint=(.95, .70, .16)) for i in range(7)]; s.lathe("steel", [0, .95, 0], [[.20, 0], [.20, 3.2]], 16, tint=(.9, .9, .92)); s.lathe("iron", [0, .95, 0], [[.34, 0], [.34, .10], [.22, .16]], 18, tint=(.9, .55, .14))
    g("pan"); s.block("wood", [-1.02, -.16, -1.02], [1.02, 0, 1.02], .04, tint=(.95, .60, .34)); s.box("wood", [-.92, 0, -.92], [.92, .004, .92], tint=(.70, .42, .25)); [s.block("iron", [x * .98 - .06, -.18, z * .98 - .06], [x * .98 + .06, .10, z * .98 + .06], .015, tint=(.95, .62, .16)) for x in (-1, 1) for z in (-1, 1)]; [s.box("wood", [-.92 + i * .368 - .01, .004, -.92], [-.92 + i * .368 + .01, .007, .92], tint=(.3, .17, .1)) for i in range(1, 5)]
    g("beam"); s.block("wood", [-1.95, -.12, -.12], [1.95, .12, .12], .04, tint=(.72, .16, .10)); [s.lathe("gold", [x, 0, 0], [[0, -.15], [.16, -.15], [.16, .15], [0, .15]], 18, axis="z") for x in (-1.7, 0, 1.7)]; s.tube("iron", [[0, .1, 0], [0, .62, 0]], .03, 6, tint=(.95, .62, .16))
    g("hook"); s.lathe("iron", [0, 1.32, 0], [[0, -.07], [.12, -.07], [.12, .07], [0, .07]], 16, axis="z", tint=(.9, .55, .14)); s.tube("steel", [[0, 1.30, 0], [0, .30, 0]], .024, 8); s.lathe("paint", [0, .30, 0], [[.03, 0], [.06, .03], [.06, .14], [.03, .17]], 12, tint=(.85, .16, .10)); s.tube("steel", [[0, .30, 0], [0, .16, 0], [.02, .10, 0], [.02, .06, 0]], .024, 8); s.tube("wood", [[-.27, 0, 0], [-.10, .0, 0], [.10, 0, 0], [.27, 0, 0]], .030, 10, tint=(.95, .62, .16)); s.tube("steel", [[-.25, .0, 0], [0, .17, 0], [.25, .0, 0]], .014, 6)
    g("lever"); s.tube("steel", [[0, 0, 0], [0, .62, 0]], .026, 8); s.lathe("paint", [0, .62, 0], [[0, -.05], [.055, -.02], [.062, .03], [.04, .075], [0, .09]], 14, tint=(.88, .14, .10))
    g("leverbox"); s.block("iron", [-.20, 0, -.16], [.20, .34, .16], .04, tint=(.14, .46, .46)); s.box("black", [-.13, .335, -.03], [.13, .345, .03]); s.box("glow", [-.13, .16, .158], [-.05, .24, .165], tint=(.9, .3, .1)); s.box("paint", [.02, .12, .158], [.15, .27, .163], tint=(.95, .70, .16))
    g("letter"); s.block("paper", [-.17, -.115, -.012], [.17, .115, .012], .006, tint=(1.05, .98, .82)); s.lathe("paint", [0, .01, .014], [[0, .010], [.036, .006], [.040, 0]][::-1], 14, axis="z", tint=(.86, .10, .08)); s.tube("paint", [[-.165, .108, .013], [0, .0, .014], [.165, .108, .013]], .004, 4, tint=(.70, .56, .38)); s.box("paint", [.08, .04, -.0145], [.145, .10, -.012], tint=(.16, .5, .5))
    g("hand"); s.block("paint", [-.02, -.12, -.035], [.02, .80, .035], .012, tint=(.05, .05, .06))
    return s
KINDS = {"wood": "wood", "iron": "metal", "steel": "metal", "gold": "metal", "cloth": "cloth", "paper": "paper", "paint": "paint", "black": "paint", "glow": "glow"}
def write_props(s, out):
    import bpy
    from mathutils.bvhtree import BVHTree
    from mathutils import Vector
    blob = []; pos = 0; made = {}; D = np.random.default_rng(1).normal(size=(32, 3)); D /= np.linalg.norm(D, axis=1, keepdims=True)
    def put(a): nonlocal pos; b = np.ascontiguousarray(a).tobytes(); q = [pos, int(a.size)]; blob.append(b); pos += len(b); return q
    for g in sorted({g for g, _ in s.parts}):
        allv, allf, at = [], [], 0
        for (h, m), L in s.parts.items():
            if h == g:
                for v, f, *_ in L: allv.append(v); allf.append(f + at); at += len(v)
        tree = BVHTree.FromPolygons([Vector(p) for p in np.concatenate(allv)], [tuple(map(int, q)) for q in np.concatenate(allf)]); kinds = {}
        for (h, m), L in s.parts.items():
            if h == g:
                mean = {"gold": (.95, .62, .20), "steel": (.62, .64, .68), "iron": (.62, .62, .62), "black": (.05, .05, .06)}.get(m, (1, 1, 1)); [kinds.setdefault(KINDS[m], []).append((v, f, np.clip(t[:, :3] * mean, 0, 1))) for v, f, u, t in L]
        for k, L in kinds.items():
            V = np.concatenate([v for v, _, _ in L]); C = np.concatenate([c for _, _, c in L]); F = []; a = 0
            for v, f, _ in L: F.append(f + a); a += len(v)
            F = np.concatenate(F); fn = np.cross(V[F[:, 1]] - V[F[:, 0]], V[F[:, 2]] - V[F[:, 0]]); ok = np.linalg.norm(fn, axis=1) > 1e-10; F = F[ok]; fn = fn[ok]; N = np.zeros_like(V); np.add.at(N, F.ravel(), np.repeat(fn, 3, 0)); N /= np.maximum(np.linalg.norm(N, axis=1, keepdims=True), 1e-9)
            ao = np.array([1 - .8 * sum(tree.ray_cast(Vector(p + q * .006), Vector(d if d @ q > 0 else -d), .30)[0] is not None for d in D) / len(D) for p, q in zip(V, N)]); lo, hi = V.min(0), V.max(0); assert len(V) < 65536
            made.setdefault(g, []).append({"kind": k, "n": len(V), "lo": lo.round(4).tolist(), "hi": hi.round(4).tolist(), "p": put(np.round((V - lo) / (hi - lo + 1e-9) * 65535).astype(np.uint16)), "nn": put(np.round(N * 127).astype(np.int8)), "c": put(np.round(np.column_stack([C ** (1 / 2.2), ao]) * 255).astype(np.uint8)), "f": put(F[:, ::-1].astype(np.uint16))})
    data = b"".join(blob); open(out + "/things.txt", "w").write(json.dumps(made, separators=(",", ":")) + "\n" + str(len(data)) + "\n" + base64.b64encode(zlib.compress(data, 9)).decode() + "\n"); print("things", {k: sum(p["f"][1] // 3 for p in v) for k, v in made.items()}, os.path.getsize(out + "/things.txt") // 1024, "KB")
if __name__ == "__main__":
    out = sys.argv[1]; os.makedirs(out, exist_ok=True)
    if sys.argv[2:3] == ["props"]: write_props(props(), out); sys.exit()
    size = int(sys.argv[2]) if len(sys.argv) > 2 else 2048; smp = int(sys.argv[3]) if len(sys.argv) > 3 else 48; s = hall(); s.sheet(f"{out}/hall_signs.jpg", 1100); s.solids = []; s.rounds = []; s.finish("hall", out, MATS, None, size=size, samples=smp, sky=(.02, .03, .06), extra={"boxes": s.boxes, "spots": s.spots, "sky": "0c1226"}, power=6.0)
