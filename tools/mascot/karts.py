# The four karts: a high-top shoe, a boombox, a skateboard and a hot rod, carved from soft solids. Metres, the nose looks along +z.
#   karts.py OUT.npz [kart ...]     then   save.py karts OUT.npz TXT 1 kicks/
# A layer of kind "paint" takes the colour the driver chose: its own colour says how bright it is there.
import sys, os, numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)) + "/../clash")
from solid import Layer, cone, egg, box, ring, tube as links, lathe, turn, thin_out, melt
A = lambda *v: np.array(v, float); hexc = lambda h: np.array([int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)])
GOLD, CHROME, BLACK, INK, WHITE, CREAM, RUBBER, RED, HOT, SUN = map(hexc, ("ffbe2a", "e4e9f0", "26252e", "17161d", "f7f3ea", "e8dcc4", "22222a", "e8291c", "ff6a14", "ffc62a"))
NAMES = ["all"]; J = {"all": (None, A(0, 0, 0))}; SETS = {}; HEADER = {}
ss = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1)); mix = lambda a, b, w: a * (1 - np.clip(w, 0, 1)[:, None]) + b * np.clip(w, 0, 1)[:, None]
def tube(points, radii, fine=5):
    q = np.column_stack([np.array(points, float), np.broadcast_to(radii, len(points))]); q = np.vstack([2 * q[0] - q[1], q, 2 * q[-1] - q[-2]]); out = []
    for i in range(1, len(q) - 2):
        a, b, c, d = q[i - 1:i + 3]
        for t in np.arange(fine) / fine: out.append(.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
    out.append(q[-2]); out = np.array(out); return links([tuple(p[:3]) for p in out], [max(.001, float(p[3])) for p in out])
def solid(f, lo, hi): f.box = (A(*lo), A(*hi)); return f
SET = None
def layer(name, kind, col, step=.012, tris=900): l = Layer(name, 0, ["all"], step=step, tris=tris); l.kind = kind; l.col = col; SETS.setdefault(SET, []).append(l); return l
def two(l, make, k=.02, cut=False):
    for g in (1, -1): (l.cut if cut else l.add)(make(g), k)
    return l
def on_top(f, x, z, lo=.1, hi=1.4, n=500):                                       # how high the outside lies here
    y = np.linspace(hi, lo, n); d = f(np.stack([np.full(n, x), y, np.full(n, z)], 1)); return y[np.argmax(d < 0)]
def on_side(f, y, z, g, far=.9, n=500):
    x = np.linspace(far, 0, n); d = f(np.stack([x * g, np.full(n, y), np.full(n, z)], 1)); return x[np.argmax(d < 0)] * g
def on_front(f, x, y, far=1.5, n=600, way=1):
    z = np.linspace(far, 0, n) * way; d = f(np.stack([np.full(n, x), np.full(n, y), z], 1)); return z[np.argmax(d < 0)]
def curl(g, y, z, r, probe, lift=.004, n=26, wide=.030, a0=200, a1=-190):       # the horn, the mark of Knox: drawn on a side
    t = np.linspace(0, 1, n); a = np.radians(a0 + (a1 - a0) * t); R = r * (1 - .62 * t); pts = [(on_side(probe, y + R[i] * np.sin(a[i]), z + R[i] * np.cos(a[i]) * 1.15, g) + lift * g, y + R[i] * np.sin(a[i]), z + R[i] * np.cos(a[i]) * 1.15) for i in range(n)]; return tube(pts, wide * (1 - t) ** .6 + .006, 2)
TILT = turn(x=-.9273)                                                             # its face looks back and up at the driver: +y is that way
def steer(y=.68, z=.20):                                                          # only the column; the wheel itself is a set of its own and turns with the hands
    s = layer("column", "metal", CHROME, .009, 200); d = TILT @ A(0, -1, 0); s.add(cone(tuple(A(0, y, z) + d * .015), tuple(A(0, y, z) + d * .24), .024), 0)
def pipes(xs, y, z0, z1, r=.052, up=.05):
    p = layer("pipes", "metal", CHROME, .010, 900)
    for x in xs: p.add(tube([(x, y, z0), (x, y, (z0 + z1) / 2), (x * 1.04, y + up, z1)], r), 0); p.add(cone((x * 1.03, y + up * .8, z1 + .05), (x * 1.04, y + up, z1 - .03), r * 1.15, r * 1.32), .01); p.cut(cone((x * 1.03, y + up * .85, z1 + .06), (x * 1.045, y + up * 1.3, z1 - .12), r * .85, r * 1.05), .004)
def rolls(y0, y1, z, r):                                                         # a seat of leather, sewn in rolls
    l = layer("back", "gloss", BLACK, .010, 1900)
    for i in range(-3, 4): h = y1 - .012 * i * i; l.add(cone((.078 * i, y0, z), (.078 * i, h, z - .10), r), .010)
    e = layer("piping", "gloss", RED, .008, 700); e.add(tube([(-.305, y0, z), (-.315, y1 - .12, z - .08), (-.20, y1 + .025, z - .10), (0, y1 + .058, z - .10), (.20, y1 + .025, z - .10), (.315, y1 - .12, z - .08), (.305, y0, z)], .022), 0)
# ---- wheels: x is the axle; made round, put in place by the game
def ax(prof, c=(0, 0, 0)): return lathe(prof, c, rot=turn(z=np.pi / 2))
def tyre(r, w, col=RUBBER, tris=900, hole=.62, tread=20):
    t = layer("tyre", "rubber", col, .011, tris); t.add(ax([(-w, r * .80), (-w * .86, r * .95), (-w * .55, r), (w * .55, r), (w * .86, r * .95), (w, r * .80)]), 0); t.cut(ax([(-w - .1, r * hole), (w + .1, r * hole)]), .008)
    for i in range(tread): a = i * 2 * np.pi / tread; t.cut(box((0, np.cos(a) * r * 1.02, np.sin(a) * r * 1.02), (w * 1.3, r * .075, r * .030), .004, turn(x=a)), .004)
def rim(r, w, col, spokes=5, wide=.030, kind="metal", tris=1000, dish=.35):
    m = layer("rim", kind, col, .0085, tris); m.add(ax([(-w * .92, r * .66), (w * .92, r * .66)]), 0); m.cut(ax([(-w - .1, r * .54), (w + .1, r * .54)]), .006)
    for i in range(spokes):
        a = i * 2 * np.pi / spokes; d = A(0, np.cos(a), np.sin(a)) * r * .60
        for g in (1, -1): m.add(cone((w * g * (1 - dish), 0, 0), tuple(d + A(w * g * .72, 0, 0)), wide * 1.25, wide), .010)
    m.add(ax([(-w * .80, r * .17), (w * .80, r * .17)]), .012)
# ================ KICKS: a high-top
SET = "kicks"
bend = lambda p: np.column_stack([p[:, 0], p[:, 1] - .16 * np.clip((p[:, 2] - .55) / .55, 0, 1.3) ** 2, p[:, 2]])
def outline(p, by=0): q = p.copy(); q[:, 1] = 0; return melt(egg((0, 0, .47), (.500 + by, .5, .62 + by))(q), egg((0, 0, -.42), (.455 + by, .5, .60 + by))(q), .22)
def slab(y0, y1, by=0, rnd=.02):
    def f(p): q = bend(p); d = np.stack([outline(q, by) + rnd, np.abs(q[:, 1] - (y0 + y1) / 2) - (y1 - y0) / 2 + rnd], 1); return np.linalg.norm(np.maximum(d, 0), axis=1) + np.minimum(d.max(1), 0) - rnd
    return solid(f, (-.56, y0 - .03, -1.08), (.56, y1 + .30, 1.15))
def sidewall(p): q = bend(p); return mix(np.tile(WHITE, (len(p), 1)), RED * .9, (np.abs(q[:, 1] - .235) < .018) * 1.0)
l = layer("midsole", "gloss", sidewall, .013, 2200); l.add(slab(.155, .315, 0, .045), 0)
l = layer("outsole", "rubber", INK, .012, 1200); l.add(slab(.115, .162, -.012, .012), 0)
for z in np.arange(-.92, 1.1, .13): l.cut(box((0, .10 + .16 * max(0, (z - .55) / .55) ** 2, z), (.7, .022, .022), .004), .003)
TOP = lambda z: np.interp(z, [-1.02, -.80, -.55, -.25, .02, .20, .32], [1.10, 1.08, .92, .74, .665, .66, .70])
def bulk(p, by=0):
    q = bend(p); d = melt(egg((0, .34, .52), (.445 + by, .275 + by, .56 + by))(q), egg((0, .46, .06), (.430 + by, .300 + by, .46 + by))(q), .20); d = melt(d, egg((0, .42, -.46), (.420 + by, .46 + by, .53 + by))(q), .20); return melt(d, cone((0, .50, -.58), (0, 1.02, -.62), .385 + by, .335 + by)(q), .16)
def upper(p): return np.max([bulk(p), .27 - p[:, 1], p[:, 1] - TOP(p[:, 2])], 0)
def hollow(p): return np.max([bulk(p, -.075), .30 - p[:, 1], p[:, 2] - .27], 0)
B = ((-.53, .24, -1.08), (.53, 1.2, 1.15)); solid(upper, *B); solid(hollow, (-.45, .28, -1.0), (.45, 1.3, .30))
l = layer("upper", "paint", lambda p: np.ones((len(p), 3)), .013, 4200); l.add(upper, 0); l.cut(solid(lambda p: np.max([bulk(p, -.075), .30 - p[:, 1], p[:, 2] - .27], 0), (-.45, .28, -1.), (.45, 1.3, .3)), .02)
def over(where, by=.012): return solid(lambda p: np.maximum(np.maximum(upper(p) - by, -hollow(p) + .015), where(p)), (B[0][0] - .02, B[0][1], B[0][2] - .02), (B[1][0] + .02, B[1][1] + .02, B[1][2] + .02))
l = layer("toecap", "gloss", WHITE, .0075, 2000); l.add(over(lambda p: .76 - p[:, 2] + .35 * np.abs(p[:, 0]) ** 2 * 2), 0)
l = layer("foxing", "gloss", BLACK, .0075, 2300); l.add(over(lambda p: np.maximum(p[:, 2] + .44 + .28 * (p[:, 1] - .5), p[:, 1] - .74)), 0); l.add(over(lambda p: np.max([p[:, 1] - .43 + .10 * (p[:, 2] - .2), p[:, 2] - .60, -p[:, 2] - .46], 0), .008), 0)
l = layer("eyestay", "gloss", BLACK, .009, 1300); l.add(over(lambda p: np.max([.225 - p[:, 2], p[:, 2] - .74, np.abs(np.abs(p[:, 0]) - .155 - .05 * (.7 - p[:, 2])) - .050, .4 - p[:, 1]], 0), .014), 0)
l = layer("tongue", "cloth", WHITE * .92, .010, 700); l.add(over(lambda p: np.max([.25 - p[:, 2], p[:, 2] - .72, np.abs(p[:, 0]) - .12, .4 - p[:, 1]], 0), .006), 0); l.add(box((0, .77, .285), (.135, .10, .030), .028, turn(x=.25)), .03)
l = layer("laces", "cloth", WHITE, .0075, 1500)
for i, z in enumerate((.33, .43, .53, .63)): x = .185 - .012 * i; l.add(tube([(k * x, on_top(upper, k * x, z + .02 * k * (1 if i % 2 else -1)) + .020 - .012 * abs(k), z + .03 * k * (1 if i % 2 else -1)) for k in (-1, -.5, 0, .5, 1)], .021, 3), 0)
l = layer("collar", "cloth", BLACK, .011, 1600)
rim_ = []
for k in np.linspace(-1, 1, 41):
    z = .10 - .92 * (1 - abs(k) ** 1.4); zz = max(z, -.905); w = np.clip(abs(k) ** .55, 0, 1); y = float(TOP(zz)) - .004
    rim_.append((w * np.sign(k), y, zz))
pts = []
for a in np.radians(np.linspace(-215, 35, 44)):                                 # round the opening, where outside and inside meet
    d = A(np.cos(a), 0, np.sin(a)); r = np.linspace(.05, 1.2, 300); q = A(0, 0, -.42) + r[:, None] * d; q[:, 1] = TOP(q[:, 2]) - .01; i = np.argmax(bulk(q, -.037) > 0); pts.append(tuple(q[i]))
l.add(links(pts, [.044] * len(pts)), 0)
l = layer("strap", "gloss", WHITE, .0075, 1300); l.add(over(lambda p: np.abs(p[:, 1] - .83 - .28 * (p[:, 2] + .62)) - .052, .020), 0)
l = layer("mark", "metal", GOLD, .0065, 1700); two(l, lambda g: curl(g, .535, -.10, .150, upper, .014), 0); two(l, lambda g: box((on_side(upper, .835, -.60, g) + .016 * g, .835, -.60), (.022, .062, .055), .014), 0); l.add(tube([(0, 1.06, on_front(upper, 0, 1.06, way=-1) + .01), (0, 1.075, -1.075), (0, .98, -1.095), (0, .93, on_front(upper, 0, .93, way=-1) + .01)], .022), 0)
steer(); pipes((-.20, .20), .34, -.86, -1.20)
SET = "kickswheel"; tyre(.30, .115); rim(.30, .115, GOLD, 5, .030); l = layer("hub", "gloss", RED, .008, 160); l.add(ax([(-.106, .034), (.106, .034)]), 0)
# ================ BOOMBOX
SET = "boom"
def shell(p, by=0): return np.minimum(box((0, .44, .10), (.50 + by, .235 + by, .76 + by), .055)(p), box((0, .62, -.70), (.54 + by, .42 + by, .24 + by), .055)(p))
SH = ((-.6, .15, -1.0), (.6, 1.1, .92)); l = layer("case", "paint", lambda p: np.where((p[:, 1] < .30)[:, None], .42, 1.0) * np.ones((len(p), 3)), .013, 4200); l.add(solid(shell, *SH), 0); l.cut(box((0, .72, -.14), (.385, .42, .33), .05), .02); two(l, lambda g: box((.50 * g, .70, -.12), (.20, .10, .24), .05), .03, True)
l = layer("trim", "metal", CHROME, .010, 1800); l.add(box((0, .235, .10), (.525, .026, .785), .015), 0); l.cut(box((0, .23, .10), (.46, .1, .72), .01), .004); two(l, lambda g: tube([(.50 * g, .98, -.70), (.50 * g, 1.20, -.72), (.42 * g, 1.27, -.725), (0, 1.28, -.73)], .034), .02)
for x in (-.27, .27): l.add(ring((x, .455, .872), .205, .022, turn(x=np.pi / 2)), 0)
for x in (-.27, .27): l.add(ring((x, .635, -.952), .228, .024, turn(x=np.pi / 2)), 0)
l = layer("cones", "rubber", lambda p: np.tile(INK, (len(p), 1)) * (1 + 1.2 * (np.mod(np.hypot(np.abs(p[:, 0]) - .27, p[:, 1] - np.where(p[:, 2] > 0, .455, .635)) * 26, 1) < .25))[:, None], .010, 1700)
for x, y, z, w, r in ((.27, .455, .868, 1, .20), (-.27, .455, .868, 1, .20), (.27, .635, -.948, -1, .222), (-.27, .635, -.948, -1, .222)): l.add(cone((x, y, z - .035 * w), (x, y, z - .012 * w), r * .95), 0) if False else l.add(lathe([(-.02, r), (.012, r)], (x, y, z - .012 * w), rot=turn(x=np.pi / 2)), 0); l.cut(egg((x, y, z + .045 * w), (r * .86, r * .86, .058)), .008); l.add(box((x, y, z - .035 * w), (r * .6, r * .6, .014), .004), 0)
l = layer("domes", "metal", GOLD, .008, 700)
for x, y, z, w, r in ((.27, .455, .836, 1, .068), (-.27, .455, .836, 1, .068), (.27, .635, -.915, -1, .076), (-.27, .635, -.915, -1, .076)): l.add(egg((x, y, z), (r, r, r * .62)), 0)
l = layer("face", "gloss", BLACK, .009, 1200); l.add(box((0, .682, .53), (.355, .018, .245), .015), 0); l.add(box((0, .455, .862), (.052, .185, .016), .010), 0); l.add(box((0, .955, -.942), (.42, .055, .016), .010), 0)
def bars(p): k = np.clip((p[:, 1] - .30) / .30, 0, 1); return mix(mix(np.tile(hexc("22e07a"), (len(p), 1)), SUN, ss(.35, .55, k)), RED, ss(.65, .8, k))
l = layer("bars", "glow", bars, .006, 900)
for i in range(9): l.add(box((0, .305 + .0375 * i, .880), (.034, .012, .006), .003), 0)
l = layer("tail", "glow", RED, .007, 700)
for i in range(11): l.add(box((-.36 + .072 * i, .955, -.960), (.026, .012 + .022 * abs(np.sin(i * 1.9)), .006), .003), 0)
l = layer("deck", "gloss", lambda p: mix(np.tile(CREAM, (len(p), 1)), HOT, (np.abs(p[:, 2] - .57) < .028) * 1.0), .008, 900); l.add(box((0, .702, .535), (.215, .012, .135), .008), 0)
for x in (-.085, .085): l.cut(cone((x, .68, .52), (x, .74, .52), .042), .003)
l = layer("reels", "metal", CHROME, .006, 700)
for x in (-.085, .085): l.add(ring((x, .708, .52), .034, .008), 0); l.add(cone((x - .03, .706, .52), (x + .03, .706, .52), .006), 0); l.add(cone((x, .706, .49), (x, .706, .55), .006), 0)
for i in range(5): l.add(box((-.24 + .12 * i, .706, .728), (.045, .020, .024), .008), 0)
l = layer("knobs", "metal", GOLD, .007, 700)
for i in range(3): two(l, lambda g: cone((.300 * g, .69, .37 + .12 * i), (.300 * g, .735, .37 + .12 * i), .034, .029), 0)
l = layer("aerial", "metal", CHROME, .007, 420); l.add(cone((-.44, 1.02, -.80), (-.60, 1.66, -.98), .014, .008), 0); l.add(egg((-.602, 1.67, -.982), (.026, .026, .026)), 0)
steer(); pipes((-.36, .36), .30, -.80, -1.10)
SET = "boomwheel"
l = layer("record", "gloss", lambda p: np.tile(INK, (len(p), 1)) * (1 + 1.5 * (np.mod(np.hypot(p[:, 1], p[:, 2]) * 52, 1) < .3))[:, None], .010, 900); l.add(ax([(-.085, .298), (-.075, .315), (.075, .315), (.085, .298)]), 0)
l = layer("label", "paint", lambda p: np.ones((len(p), 3)), .009, 320); l.add(ax([(-.092, .135), (.092, .135)]), 0)
l = layer("spin", "metal", GOLD, .007, 420); l.add(ax([(-.112, .030), (.112, .030)]), 0); [l.add(cone((g * .092, .085, 0), (g * .100, .085, 0), .018), 0) for g in (1, -1)]
l = layer("grip", "rubber", RUBBER, .011, 700); l.add(ax([(-.125, .305), (-.10, .335), (.10, .335), (.125, .305)]), 0); l.cut(ax([(-.2, .275), (.2, .275)]), .004)
# ================ DECK: a skateboard with spray cans for engines
SET = "deck"
def board(p): u = np.abs(p[:, 2]); q = p.copy(); q[:, 1] -= .20 * ss(.72, 1.30, u) * 1.5 + .10 * p[:, 0] ** 2 / .16 * (1 - ss(.7, .9, u)); return q
def plank(y0, y1, by=0):
    def f(p):
        q = board(p); r = np.hypot(np.maximum(np.abs(q[:, 0]) - .09, 0), np.maximum(np.abs(q[:, 2]) - .86, 0)) - .33 - by; return np.maximum(np.minimum(np.maximum(np.maximum(np.abs(q[:, 0]) - .42 - by, np.abs(q[:, 2]) - .86), -9), r) if False else r, np.abs(q[:, 1] - (y0 + y1) / 2) - (y1 - y0) / 2)
    return solid(f, (-.46, y0 - .03, -1.24), (.46, y1 + .42, 1.24))
WOOD = [hexc(h) for h in ("d99a55", "e8291c", "e2b071", "26252e", "d99a55")]
def plies(p): q = board(p); i = np.clip(((q[:, 1] - .395) / .070 * 5).astype(int), 0, 4); return np.array(WOOD)[i]
for i, (y0, by) in enumerate(((.395, 0), (.409, .004), (.423, 0), (.437, .004), (.451, 0))): l = layer(f"ply{i}", "gloss", WOOD[i], .0085, 900); l.add(plank(y0 - .001, y0 + .016, by), 0)
l = layer("grip", "rubber", INK * 1.3, .010, 1500); l.add(plank(.462, .474, -.012), 0)
l = layer("belly", "paint", lambda p: np.ones((len(p), 3)), .010, 1300); l.add(plank(.386, .398, -.014), 0)
l = layer("arrow", "gloss", SUN, .008, 700)
def chev(z0): return solid(lambda p: np.maximum(np.abs(p[:, 2] - z0 + np.abs(p[:, 0]) * .8) - .050, np.maximum(plank(.470, .482, -.05)(p), np.abs(p[:, 0]) - .24)), (-.3, .44, z0 - .4), (.3, .9, z0 + .2))
for z0 in (.94, 1.08): l.add(chev(z0), 0)
l = layer("trucks", "metal", CHROME, .010, 1500)
for z in (-.62, .62): l.add(cone((-.56, .28, z), (.56, .28, z), .034), 0); l.add(box((0, .335, z), (.13, .050, .10), .02), .04); l.add(cone((-.26, .29, z), (.26, .29, z), .055), .03)
def tub(p, by=0): return melt(egg((0, .62, -.42), (.34 + by, .30 + by, .24 + by))(p), box((0, .54, -.16), (.31 + by, .10 + by, .32 + by), .08)(p), .12)
l = layer("seat", "paint", lambda p: np.ones((len(p), 3)), .012, 2200); l.add(solid(lambda p: np.max([tub(p), .455 - p[:, 1]], 0), (-.4, .43, -.75), (.4, 1., .24)), 0); l.cut(solid(lambda p: np.maximum(tub(p, -.055), .50 - p[:, 1]), (-.3, .49, -.7), (.3, 1.2, .2)), .02); l.cut(box((0, .90, .06), (.5, .32, .42), .06), .03)
rolls(.60, 1.06, -.565, .052)
l = layer("mark", "metal", GOLD, .0065, 700); t = np.linspace(0, 1, 26); a = np.radians(200 - 390 * t); R = .125 * (1 - .62 * t); l.add(tube([(R[i] * np.cos(a[i]), .89 + R[i] * np.sin(a[i]), -.700 - .16 * R[i] * np.sin(a[i])) for i in range(26)], .024 * (1 - t) ** .6 + .006, 2), 0)
l = layer("cowl", "paint", lambda p: np.ones((len(p), 3)), .011, 1100); l.add(cone((-.17, .53, .44), (.17, .53, .44), .115, .115), 0); l.cut(box((0, .40, .4), (.5, .062, .4), .005), .004)
l = layer("lamps", "glow", hexc("fff3cf"), .008, 260); two(l, lambda g: egg((.12 * g, .545, .545), (.058, .058, .024)), 0)
l = layer("cans", "metal", CHROME, .010, 1400)
CAN = lambda g, z: tuple(A(.30 * g, .600, -.50) + A(.02 * g, .055, -1) * z)
two(l, lambda g: cone(CAN(g, 0), CAN(g, .10), .080, .098), 0); two(l, lambda g: links([CAN(g, .10), CAN(g, .56)], [.103, .103]), 0); two(l, lambda g: cone(CAN(g, .56), CAN(g, .62), .100, .050), .01)
l = layer("labels", "paint", lambda p: np.ones((len(p), 3)), .010, 700); two(l, lambda g: links([CAN(g, .20), CAN(g, .50)], [.010, .010]), 0); l.ops = []; 
def label(g):
    a, b = A(*CAN(g, .16)), A(*CAN(g, .52)); d = (b - a) / np.linalg.norm(b - a)
    def f(p): k = (p - a) @ d; return np.maximum(np.linalg.norm(p - a - k[:, None] * d, axis=1) - .110, np.abs(k - np.linalg.norm(b - a) / 2) - np.linalg.norm(b - a) / 2)
    return solid(f, np.minimum(a, b) - .13, np.maximum(a, b) + .13)
two(l, label, 0)
l = layer("caps", "gloss", SUN, .008, 320); two(l, lambda g: cone(CAN(g, .62), CAN(g, .70), .044, .040), 0); two(l, lambda g: cone(CAN(g, .68), CAN(g, .80), .020, .020), 0, True)
steer(.70, .22)
SET = "deckwheel"
l = layer("urethane", "gloss", lambda p: np.tile(CREAM, (len(p), 1)), .010, 900); l.add(ax([(-.125, .185), (-.095, .255), (-.06, .275), (.06, .275), (.095, .255), (.125, .185)]), 0); l.cut(ax([(-.2, .12), (.2, .12)]), .01)
l = layer("core", "paint", lambda p: np.ones((len(p), 3)), .008, 520); l.add(ax([(-.10, .135), (.10, .135)]), 0); l.cut(ax([(-.2, .075), (.2, .075)]), .004); [l.cut(cone((-.2, np.cos(a) * .105, np.sin(a) * .105), (.2, np.cos(a) * .105, np.sin(a) * .105), .016), .003) for a in np.arange(6) * np.pi / 3]
l = layer("bearing", "metal", CHROME, .007, 420); l.add(ax([(-.092, .078), (.092, .078)]), 0); l.add(ax([(-.125, .028), (.125, .028)]), 0)
# ================ THE ROD: long nose, a motor in the open, flames
SET = "rod"
W_ = lambda z: np.interp(z, [-1.08, -.95, -.6, -.1, .3, .75, 1.12], [.24, .33, .405, .400, .33, .255, .205]); H_ = lambda z: np.interp(z, [-1.08, -.9, -.6, -.2, .1, .3, .75, 1.12], [.44, .60, .74, .66, .66, .645, .575, .54])
def rod(p, by=0):
    z = p[:, 2]; w, h = W_(z) + by, H_(z) + by; lo = .20 - by; m = (h + lo) / 2; s = (h - lo) / 2; q = np.stack([np.abs(p[:, 0]) - (w - .12), np.abs(p[:, 1] - m) - (s - .12)], 1); d = np.linalg.norm(np.maximum(q, 0), axis=1) + np.minimum(q.max(1), 0) - .12; return np.maximum(d * .9, np.abs(z - .02) - 1.10 - by)
RB = ((-.5, .12, -1.14), (.5, .92, 1.18)); solid(rod, *RB); cock = lambda k=0: solid(lambda p: np.max([rod(p, -.05), .30 - p[:, 1], np.abs(p[:, 2] + .24) - .43], 0), (-.4, .28, -.7), (.4, 1.0, .25))
l = layer("body", "paint", lambda p: np.ones((len(p), 3)), .013, 4200); l.add(rod, 0); l.cut(cock(), .02); l.cut(box((0, .74, .515), (.18, .13, .215), .03), .01)
def flame(p):                                                                    # tongues that lick back from the nose
    z, y = p[:, 2], p[:, 1]; a = np.where(np.abs(p[:, 0]) > .17, y * 1.0, .62 + (.17 - np.abs(p[:, 0]))); s = np.abs(np.mod(a * 6.2 + .35 * np.sin(z * 5), 1) - .5) * 2; k = np.abs(np.sin(np.floor(a * 6.2) * 2.4)); return (.98 - (.52 + .50 * k) * (1 - s) ** .8 - z) * .45 if False else (z - (1.02 - (.30 + .62 * k) * s ** 1.3)) * -.45
def flamecol(p): return mix(mix(np.tile(hexc("f0320a"), (len(p), 1)), hexc("ff7a0c"), ss(.25, .62, p[:, 2])), hexc("ffc020"), ss(.66, 1.05, p[:, 2]))
l = layer("flames", "gloss", flamecol, .0085, 5200); l.add(solid(lambda p: np.max([rod(p, .006), -rod(p, -.02), flame(p), -box((0, .74, .515), (.18, .13, .215), .03)(p) + .004, p[:, 2] - 1.085], 0), *RB), 0)
l = layer("grille", "metal", CHROME, .009, 1500); l.add(solid(lambda p: np.max([rod(p, .014), 1.075 - p[:, 2]], 0), RB[0], (.5, .92, 1.22)), 0); l.cut(box((0, .372, 1.14), (.158, .128, .040), .04), .004)
for i in range(7): l.add(cone((-.135 + .045 * i, .25, 1.115), (-.135 + .045 * i, .49, 1.115), .0105), 0)
l.add(box((0, .372, 1.092), (.16, .13, .006), .004), 0)
l = layer("lamps", "glow", hexc("fff3cf"), .008, 320); two(l, lambda g: egg((.33 * g, .50, 1.02), (.074, .074, .030)), 0)
l = layer("buckets", "metal", CHROME, .009, 900); two(l, lambda g: egg((.33 * g, .50, .965), (.092, .092, .085)), 0); two(l, lambda g: egg((.33 * g, .50, 1.05), (.076, .076, .055)), .004, True); two(l, lambda g: cone((.20 * g, .42, .90), (.32 * g, .48, .95), .022), .01); two(l, lambda g: cone((.20 * g, .30, .74), (.56 * g, .26, .74), .026), 0)
l = layer("block", "metal", hexc("a7b0bc"), .010, 1300); l.add(box((0, .62, .515), (.115, .10, .185), .02), 0); two(l, lambda g: box((.115 * g, .715, .515), (.050, .050, .185), .02, turn(z=-.6 * g)), .01)
l = layer("covers", "gloss", RED, .008, 700); two(l, lambda g: box((.140 * g, .755, .515), (.050, .022, .180), .018, turn(z=-.6 * g)), 0)
l = layer("blower", "metal", CHROME, .009, 1500); l.add(box((0, .780, .515), (.066, .045, .135), .02), 0); l.add(box((0, .882, .545), (.098, .052, .100), .035), .02); l.cut(box((0, .884, .640), (.078, .034, .080), .02), .006); l.add(cone((-.08, .884, .610), (.08, .884, .610), .008), 0)
for i in range(4): two(l, lambda g: tube([(.155 * g, .690, .37 + .097 * i), (.235 * g, .690, .37 + .097 * i), (.315 * g, .640, .34 + .097 * i), (.36 * g, .560 - .0, .27 + .097 * i)], .021, 4), 0)
two(l, lambda g: tube([(.365 * g, .545, .60), (.430 * g, .47, .20), (.475 * g, .41, -.10), (.505 * g, .40, -.32)], [.036, .042, .044, .050]), .01); two(l, lambda g: cone((.500 * g, .40, -.26), (.512 * g, .40, -.42), .036, .040), .004, True)
l = layer("gold", "metal", GOLD, .0065, 1700); two(l, lambda g: curl(g, .44, -.34, .115, rod, .008), 0); two(l, lambda g: tube([(on_side(rod, .57, z, g) + .004 * g, .57, z) for z in np.linspace(-.86, .10, 9)], [.003] + [.010] * 7 + [.003], 3), 0)
rolls(.62, 1.02, -.60, .055)
l = layer("tail", "glow", RED, .008, 260); two(l, lambda g: egg((.17 * g, .42, -1.085), (.050, .050, .022)), 0)
steer(); pipes((-.10, .10), .27, -.90, -1.24, .046)
SET = "rodwheel"; tyre(.34, .15, tread=22); rim(.34, .15, CHROME, 5, .034, dish=.5); l = layer("white", "gloss", WHITE, .008, 700); l.add(ax([(-.151, .246), (.151, .246)]), 0); l.cut(ax([(-.3, .222), (.3, .222)]), .004); l = layer("hub", "metal", GOLD, .008, 200); l.add(ax([(-.140, .046), (.140, .046)]), 0)
SET = "wheel"; l = layer("rim", "gloss", INK, .009, 900); l.add(ring((0, 0, 0), .170, .024), 0); l = layer("mark", "gloss", RED, .008, 90); l.add(box((0, 0, .170), (.030, .026, .027), .012), 0); l = layer("spokes", "metal", GOLD, .008, 520); [l.add(cone((0, 0, 0), (np.cos(a) * .165, 0, np.sin(a) * .165), .020, .014), .01) for a in np.radians((90, 210, 330))]; l.add(egg((0, .010, 0), (.046, .022, .046)), .01)
if __name__ == "__main__":
    out, only = sys.argv[1], sys.argv[2:]; keep = dict(np.load(out, allow_pickle=True)) if only and os.path.exists(out) else {}
    for s, L in SETS.items():
        if only and s not in only: continue
        for k in [k for k in keep if k.startswith(s + "/")]: del keep[k]
        for l in L:
            v, f = l.mesh(); v, f = thin_out(v, f, l.tris * 2); v = np.asarray(v); f = np.asarray(f); n = l.slope(v); t = np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]]); f = f if (t * n[f[:, 0]]).sum() > 0 else f[:, ::-1]; col = l.col(v) if callable(l.col) else np.tile(l.col, (len(v), 1))
            keep[f"{s}/{l.name}"] = np.array({"kind": l.kind, "v": v.astype("f4"), "f": f, "n": n.astype("f4"), "c": np.clip(col, 0, 1).astype("f4"), "w": np.ones((len(v), 1), "f4"), "tris": l.tris}, dtype=object); print(s, l.name, len(f), end="  ", flush=True)
    np.savez(out, **keep); print()
