# What everybody in the family is built from: Knox's bones, and hands, boots, clothes and grins that fit any of them.
# A character sets the build with rig(), then adds layers. crew.py holds the characters.
import sys, os, numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import knox as K
from knox import A, hexc, mix, near, tube, layer, two, cone, egg, box, ring, links, turn, melt, NAMES, J, END
BASE = {k: (p, a.copy()) for k, (p, a) in J.items()}; EBASE = {k: v.copy() for k, v in END.items()}
AY, HX = K.AY, K.HX; ARM = K.ARM; LEG = ["thigh_l", "thigh_r", "calf_l", "calf_r"]; TOR = ["pelvis", "spine_01", "spine_02", "spine_03"]
def decal(name, base, col, region, kind="cloth", off=.0035, step=.006, tris=1100, deep=.010):
    """A thin piece lying on a layer, cut by region(p) < 0: stripes and marks with clean edges."""
    l = layer(name, kind, base.bones, col, step, tris); at = base.at; add = [f.box for op, f, k in base.ops if op == "+"]; f = lambda p: (lambda d: np.max([d - off, -d - deep, region(p)], 0))(at(p)); f.box = (np.min([b[0] for b in add], 0) - off, np.max([b[1] for b in add], 0) + off); base.ops = list(base.ops); l.add(f, 0); return l
B = {}                                       # the build: w shoulders, d depth, belly, arm, leg, X how far the arms are moved out
ext = {"tail2": ("tail", A(0, .60, -.30)), "tail3": ("tail2", A(0, .70, -.42))}
for k, v in ext.items(): J[k] = v; END[k] = v[1]; NAMES.append(k); BASE[k] = v; EBASE[k] = v[1]
def rig(w=1., d=1., belly=1., arm=1., leg=1., tail=None):
    K.LAYERS.clear(); B.clear(); B.update(w=w, d=d, belly=belly, arm=arm, leg=leg, X=.165 * (w - 1))
    for k, (p, a) in BASE.items(): J[k] = (p, a.copy()); END[k] = EBASE[k].copy()
    for k in J:
        if k[-2:] in ("_l", "_r") and k.split("_")[0] in ("upperarm", "lowerarm", "hand", "fing", "tips", "thumb", "index", "index2"): g = 1 if k.endswith("l") else -1; J[k][1][0] += B["X"] * g; END[k][0] += B["X"] * g
    for s in "lr": END["clavicle_" + s] = J["upperarm_" + s][1].copy()
    if tail:
        for k, a, e in zip(("tail", "tail2", "tail3"), tail[:-1], tail[1:]): J[k] = (J[k][0], A(*a)); END[k] = A(*e)
def torso(p): w, d, b = B["w"], B["d"], B["belly"]; return melt(egg((0, .800, -.004), (.190 * w, .135, .142 * d))(p), egg((0, .665, .012), (.163 * b, .150, .143 * b))(p), .10)
def reach(): m = max(B["w"], B["belly"], B["d"]); return A(-.21 * m, .5, -.18 * m), A(.21 * m, .95, .19 * m)
def reach_(): lo, hi = reach(); return tuple(lo - .05), tuple(hi + .05)
def solid(f, lo, hi): f.box = (A(*lo), A(*hi)); return f
def over(by, thick=.022, y=(.575, .925), gap=None, side=0):
    """Cloth over the body: how far off it, from where to where, open in front by gap(y). side: only front (1) or back (-1)."""
    lo, hi = reach()
    def f(p):
        t = torso(p); d = np.max([t - by, -(t - by + thick), y[0] - p[:, 1], p[:, 1] - y[1]], 0)
        if gap: d = np.maximum(d, -np.maximum(np.abs(p[:, 0]) - (gap(p[:, 1]) if callable(gap) else gap), .02 - p[:, 2]))
        return np.maximum(d, -p[:, 2] * side - .0) if side else d
    return solid(f, (lo[0] - by, y[0] - .01, lo[2] - by), (hi[0] + by, y[1] + .01, hi[2] + by))
def snap(l, pts, off=0.):
    """Points moved onto the skin of a layer (or off it)."""
    p = np.array(pts, float)
    for _ in range(12): p = p - (l.at(p) - off)[:, None] * l.slope(p)
    return p
def onbody(x, y, off=.0, back=False):
    z = np.linspace(.32, 0, 220) * (-1 if back else 1); d = torso(np.stack([np.full(220, x), np.full(220, y), z], 1)); i = np.argmax(d < 0); return z[i] + (off if not back else -off)
def shirt(col, sleeve=0., r=None, neck=.092, kind="cloth", low=.56, tris=2200):
    X, a = B["X"], B["arm"]; sh = layer("shirt", kind, TOR + ["neck_01"] + (ARM if sleeve else []), col, .010, tris); sh.add(over(-.002 if not sleeve else .006, .06, (.50, .93)), 0); sh.add(cone((0, .88, .0), (0, .935, .004), neck, neck * .96), .02)
    if sleeve:
        for g in (1, -1): sh.add(cone((.135 * g * B["w"], AY - .012, -.004), ((sleeve + X) * g, AY, 0), .090 * a, (r or .074) * a), .035)
    else: two(sh, lambda g: box(((.32 + X) * g, .72, 0), (.222, .40, .4), .002), .004, True)
    sh.cut(box((0, low - .1, 0), (.6, .1, .6), .01), .01); return sh
def coat(col, by=.026, y=(.575, .925), gap=None, cuff=.47, r=.078, tris=4600, kind="cloth", name="jacket", neck=True):
    X, a = B["X"], B["arm"]; ja = layer(name, kind, TOR + ARM, col, .0098, tris); ja.add(over(by, .024, y, gap), 0)
    if cuff:
        for g in (1, -1): ja.add(cone((.135 * g * B["w"], AY - .012, -.004), ((.350 + X) * g, AY, 0), .092 * a, .072 * a), .035); ja.add(cone(((min(.35, cuff) + X) * g, AY, 0), ((cuff + X) * g, AY, 0), .072 * a, r * a), .012)
    if neck: ja.cut(cone((0, .86, .06), (0, 1.0, .02), .085, .10), .012)
    return ja
def cuffs(col, x=(.476, .512), r=.064, name="cuffs", kind="cloth"): l = layer(name, kind, ARM, col, .008, 1000); two(l, lambda g: cone(((x[0] + B["X"]) * g, AY, 0), ((x[1] + B["X"]) * g, AY, 0), r * B["arm"], r * .95 * B["arm"]), 0); return l
def arms(col, r=.062, frm=.20, kind="skin"): l = layer("arms", kind, ARM, col, .0095, 1800); X, a = B["X"], B["arm"]; two(l, lambda g: cone(((frm + X) * g, AY, 0), ((.350 + X) * g, AY, 0), r * 1.1 * a, r * .92 * a), 0); two(l, lambda g: cone(((.35 + X) * g, AY, 0), ((.42 + X) * g, AY, 0), r * .92 * a, r * 1.0 * a), .02); two(l, lambda g: cone(((.42 + X) * g, AY, 0), ((.530 + X) * g, AY, 0), r * a, .046 * a), .02); return l
def hands(col, tip, tipfrom=.718, big=1., claws=None, kind="skin"):
    X = B["X"]; b = [q + s for q in ("hand_", "fing_", "tips_", "thumb_", "index_", "index2_") for s in "lr"]; C = None if callable(col) else col
    def c(p):
        x = np.abs(p[:, 0]) - X; th = (p[:, 1] < AY - .012) & (p[:, 2] > .100); base = col(p) if callable(col) else np.tile(C, (len(p), 1)); return mix(base, tip, np.where(th, (p[:, 2] - .112) * 160, (x - tipfrom) * 160))
    ha = layer("hands", kind, b, c, .0080, 4600); ha.add(cone(((.50 + X), AY, 0), ((.545 + X), AY, 0), .044 * big, .052 * big), 0); ha.add(cone((-(.50 + X), AY, 0), (-(.545 + X), AY, 0), .044 * big, .052 * big), 0); two(ha, lambda g: egg(((.598 + X) * g, AY, .002), (.078, .054 * big, .086)), .02)
    for z, L, k in ((.060, .060, .037), (0, .068, .039), (-.058, .055, .036)):
        k *= .5 + .5 * big
        two(ha, lambda g: cone(((.640 + X) * g, AY, z), ((.700 + X) * g, AY - .002, z * 1.06), k, k), .010); two(ha, lambda g: cone(((.700 + X) * g, AY - .002, z * 1.06), ((.700 + X + L) * g, AY - .005, z * 1.08), k, k * .95), .002)
    two(ha, lambda g: cone(((.572 + X) * g, AY - .008, .058), ((.636 + X) * g, AY - .028, .122), .038, .037), .016)
    if claws is not None:
        cl = layer("claws", "gloss", b, claws, .0055, 900)
        for z, L in ((.060, .060), (0, .068), (-.058, .055)): two(cl, lambda g: cone(((.722 + X + L) * g, AY + .006, z * 1.08), ((.768 + X + L) * g, AY - .016, z * 1.08), .017, .004), 0)
    return ha
def trousers(col, r=1., to=.215, kind="cloth", tris=2600):
    k = B["leg"] * r; b = B["belly"]; tr = layer("trousers", kind, ["pelvis"] + LEG, col, .010, tris); tr.add(egg((0, .535, .004), (.163 * max(1, b * .98), .080, .140 * max(1, b * .98))), 0); two(tr, lambda g: cone((HX * g, .50, 0), (HX * g, .315, .004), .092 * k, .078 * k), .03); two(tr, lambda g: cone((HX * g, .315, .004), (HX * g, to, -.004), .078 * k, .074 * k), .01); return tr
def boots(col, toe, trim, sole, lace, tall=.205, cuff=None, k=1., kind="gloss"):
    for g, s in ((1, "l"), (-1, "r")):
        b = ["calf_" + s, "foot_" + s, "ball_" + s]; bo = layer("boot_" + s, kind, b, col, .008, 2200); t = egg((HX * 1.05 * g, .092, .125), (.106 * k, .088, .150)); bo.add(cone((HX * g, tall, -.010), (HX * g, .09, -.012), .086 * k, .084 * k), 0); bo.add(t, .05); bo.add(egg((HX * g, tall - .025, .075), (.044, .066, .032), turn(x=-.35)), .02); bo.cut(box((0, -.10, 0), (.5, .135, .5), .002), .004)
        if toe is not None: ca = layer("toecap_" + s, "gloss", b[1:], toe, .0055, 1200); ca.add(solid(lambda p, t=t: np.max([t(p) - .006, .176 - p[:, 2], .035 - p[:, 1]], 0), (HX * g - .15, .03, .15), (HX * g + .15, .20, .30)), 0)
        ru = layer("collar_" + s, "cloth", b[:1], cuff if cuff is not None else trim, .008, 600); ru.add(ring((HX * g, tall + .017, -.010), .066 * k, .027), 0)
        st = layer("bolt_" + s, "cloth", b[1:2], trim, .006, 500)
        for z0 in (.012, .046): st.add(cone((g * (HX + .098 * k), .070, z0 + .040), (g * (HX + .076 * k), .150, z0 - .012), .011, .009), 0)
        def so(p, g=g): q = p.copy(); q[:, 1] = .08; return np.maximum(melt(egg((HX * 1.05 * g, .082, .125), (.114 * k, .09, .161))(q), egg((HX * g, .08, -.012), (.094 * k, .09, .098))(q), .05), np.abs(p[:, 1] - .027) - .026)
        l = layer("sole_" + s, "cloth", b[1:], sole, .0072, 1200); l.add(solid(so, (HX * g - .16, 0, -.14), (HX * g + .16, .055, .30)), 0); la = layer("lace_" + s, "cloth", b[1:2], lace, .006, 420)
        for y, z in ((.162, .118), (.184, .102), (.140, .142)): la.add(cone(((HX - .030) * g, y, z), ((HX + .034) * g, y, z), .0085), 0)
def paws(col, claw, k=1.):
    for g, s in ((1, "l"), (-1, "r")):
        b = ["calf_" + s, "foot_" + s, "ball_" + s]; l = layer("paw_" + s, "skin", b, col, .009, 1800); l.add(cone((HX * g, .24, -.006), (HX * g, .08, -.012), .062, .070), 0); l.add(egg((HX * g, .060, .070), (.088 * k, .055, .130)), .05)
        for i in (-1, 0, 1): l.add(egg((HX * g + i * .052 * k, .046, .185 - abs(i) * .016), (.036, .040, .046)), .012)
        l.cut(box((0, -.1, 0), (.5, .1, .6), .002), .004); c = layer("nails_" + s, "gloss", b[2:], claw, .0055, 500)
        for i in (-1, 0, 1): c.add(cone((HX * g + i * .052 * k, .050, .222 - abs(i) * .016), (HX * g + i * .054 * k, .022, .268 - abs(i) * .016), .017, .005), 0)
def eyes(c=(.079, 1.182, .128), r=(.056, .073, .050), z=.05, y=0., x=0., head=None, sock=None, right=None):
    for g, s in ((1, "l"), (-1, "r")):
        q = right if right and g < 0 else r; R = turn(z=z * g, y=y * g) @ turn(x=x); C = A(c[0] * g, *c[1:]); e = layer("eye_" + s, "eyes", ["Head"], None, .006, 900); e.add(egg(C, q, R), 0); e.eye = C, A(*q), R
        if head: k = sock or 1.06; head.cut(egg(C + R @ A(0, 0, q[2] * .55), (q[0] * k, q[1] * k, q[2] * .75), R), .022)
def brows(col, pts, rad, up=(.034, 0.), kind="hair", step=.0065, head=None, off=.008):
    for g, s, u in ((1, "l", up[0]), (-1, "r", up[1])):
        q = [(x * g, y + u * (1 if i < len(pts) - 1 else .5), z) for i, (x, y, z) in enumerate(pts)]
        if head is not None: q = snap(head, q, off)
        layer("brow_" + s, kind, ["brow_" + s], col, step, 520).add(tube(q, rad), 0)
def grin(head, pts, rad, dark=hexc("4a0f1c"), teeth=hexc("fff8ea"), kind="gloss", up=.0095, fangs=None, sink=.018, bones=("Head",)):
    """A mouth cut along the points, dark inside, a row of teeth along the upper lip; fangs: (n, length, both rows)."""
    p = snap(head, pts); n = head.slope(p); r = np.array(rad, float); q = tube(p, r); ins = tube(p - n * sink, r * .98); u = A(0, 1, 0)
    if fangs:
        ins = tube(p - n * (sink + .012), r * .98)
        N, L, two_ = fangs; t = np.linspace(.07, .93, N); s = np.linspace(0, 1, len(p)); at = np.stack([np.interp(t, s, p[:, i]) for i in range(3)], 1); nn = np.stack([np.interp(t, s, n[:, i]) for i in range(3)], 1); rr = np.interp(t, s, r); te = layer("teeth", kind, list(bones), teeth, .0048, 2600)
        for i in range(N):
            dn = -1 if not two_ or i % 2 == 0 else 1; k = L * min(1., rr[i] / r.max() + .25); a = at[i] - nn[i] * (k * .20) - u * dn * rr[i] * .92; te.add(cone(a, a + u * dn * k + nn[i] * k * .30, k * .36, .0014), 0)
    elif teeth is not None:
        te = layer("teeth", kind, list(bones), teeth, .005, 500); te.add(tube(p - n * .013 + u * up, r * .80 + .0005), 0); te.cut(tube(p - n * .008 - u * (r[:, None] * .55), r * .72), .002)
    head.cut(q, .010); layer("mouth", "gloss", list(bones), dark, .008, 500).add(ins, 0); return p, n
def blade(poly, x=0., thick=.012, rnd=.006, R=np.eye(3), at=(0, 0, 0), taper=0.):
    """A flat piece: an outline in (z, y), so thick, turned and put somewhere. taper: thinner to the top."""
    P = np.array(poly, float); at = A(*at)
    def f(p):
        q = (p - at) @ R; u = q[:, [2, 1]]; d = np.full(len(u), 1e9); s = np.ones(len(u)); n = len(P)
        for i in range(n):
            a, b = P[i], P[i - 1]; e = b - a; w = u - a; h = w - np.clip((w @ e) / max(e @ e, 1e-12), 0, 1)[:, None] * e; d = np.minimum(d, (h * h).sum(1)); c = np.stack([u[:, 1] >= a[1], u[:, 1] < b[1], e[0] * w[:, 1] > e[1] * w[:, 0]]); s = np.where(c.all(0) | (~c).all(0), -s, s)
        d = s * np.sqrt(d) + rnd; t = thick * (1 - taper * np.clip((u[:, 1] - P[:, 1].min()) / np.ptp(P[:, 1]), 0, 1)); e = np.abs(q[:, 0] - x) - t + rnd; return np.hypot(np.maximum(d, 0), np.maximum(e, 0)) + np.minimum(np.maximum(d, e), 0) - rnd
    c = np.array([[x + sx * thick, y, z] for z, y in P for sx in (-1, 1)]) @ R.T + at; f.box = (c.min(0) - .01, c.max(0) + .01); return f
def chain(col, y=.796, r=.0095, drop=.10, kind="metal", off=.006, open_=.066): pts = [(x * open_, .895 - (.895 - y) * (1 - abs(x) ** 1.8), 0) for x in np.linspace(-1, 1, 11)]; ch = layer("chain", kind, ["spine_03", "spine_02"], col, .0055, 1300); ch.add(tube([(x, y_, onbody(x, y_, off)) for x, y_, _ in pts], [r] * 11), 0); return ch
def wag(points, radii, col, kind="skin", tris=1500, step=.010, name="tail"): l = layer(name, kind, ["tail", "tail2", "tail3"], col, step, tris); l.add(tube(points, radii), 0); return l
def spots(seed, n, r, where, ring_=.55, soft=.12):
    """Rosettes: dark rings on the skin. where(p) says how much of them is wanted."""
    g = np.random.default_rng(seed); c = g.normal(size=(n * 6, 3)); c /= np.linalg.norm(c, axis=1, keepdims=True); keep = []
    for q in c:
        if all(np.linalg.norm(q - k) > r[2] for k in keep): keep.append(q)
        if len(keep) >= n: break
    keep = np.array(keep); size = g.uniform(r[0], r[1], len(keep))
    def f(d): q = np.linalg.norm(d[:, None] - keep[None], axis=2) / size; i = q.argmin(1); v = q[np.arange(len(q)), i]; return np.clip((1 - v) / soft, 0, 1) * np.clip((v - ring_) / soft + .35, 0, 1)
    return f
