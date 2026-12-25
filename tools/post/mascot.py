# The one who carries the post: a round little night postman, modelled here from soft solids.
# Our own character from the boots up.   mascot.py OUT_DIR
import sys, os, json, zlib, base64, numpy as np
here = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, here + "/../clash")
from solid import Layer, cone, egg, box, ring, tube, lathe, turn, thin_out, melt
import bpy
from mathutils.bvhtree import BVHTree
from mathutils import Vector
A = lambda *v: np.array(v, float)
hexc = lambda h: np.array([int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)])
SKIN, NOSE, HAIR, COAT, COATD, TRIM, BRASS, GLOVE, TROUS, BOOT, SOLE, LEATHER, STRAP = map(hexc, ("ffc9a3", "f58f70", "f29a3e", "2fa5a8", "23868c", "ffd15c", "ffd35c", "fff8e8", "7d5a8f", "a8643a", "4a3a34", "c98142", "8d5630"))
# ---- joints, metres, arms out, looking along +z; the left is on +x
J = {"pelvis": (None, A(0, .47, 0)), "spine_01": ("pelvis", A(0, .54, 0)), "spine_02": ("spine_01", A(0, .64, 0)), "spine_03": ("spine_02", A(0, .73, 0)), "neck_01": ("spine_03", A(0, .86, 0)), "Head": ("neck_01", A(0, .92, .01))}
for s, g in (("l", 1), ("r", -1)):
    J |= {f"clavicle_{s}": ("spine_03", A(.03 * g, .80, 0)), f"upperarm_{s}": (f"clavicle_{s}", A(.155 * g, .80, 0)), f"lowerarm_{s}": (f"upperarm_{s}", A(.335 * g, .80, 0)), f"hand_{s}": (f"lowerarm_{s}", A(.50 * g, .80, 0)),
          f"fing_{s}": (f"hand_{s}", A(.605 * g, .80, 0)), f"tips_{s}": (f"fing_{s}", A(.655 * g, .80, 0)), f"thumb_{s}": (f"hand_{s}", A(.535 * g, .79, .055)),
          f"thigh_{s}": ("pelvis", A(.088 * g, .46, 0)), f"calf_{s}": (f"thigh_{s}", A(.088 * g, .275, .004)), f"foot_{s}": (f"calf_{s}", A(.088 * g, .095, 0)), f"ball_{s}": (f"foot_{s}", A(.088 * g, .045, .092)),
          f"brow_{s}": ("Head", A(.075 * g, 1.245, .185)), f"tail_{s}": ("pelvis", A(.075 * g, .54, -.13))}
J |= {"cap": ("Head", A(0, 1.27, -.01)), "bag": ("spine_02", A(0, .74, -.17)), "tuft": ("Head", A(0, 1.27, .15))}
NAMES = list(J); END = {k: J[k][1] + A(0, .06, 0) for k in J}
for k, (p, a) in J.items():
    if p and not k.startswith(("brow", "tail", "cap", "bag", "tuft", "thumb", "clavicle", "thigh")): END[p] = a
END["Head"] = A(0, 1.3, .01); END["cap"] = A(0, 1.42, 0); END["bag"] = A(0, .56, -.2); END["pelvis"] = A(0, .54, 0); END["spine_03"] = A(0, .86, 0)
for s, g in (("l", 1), ("r", -1)): END[f"tips_{s}"] = A(.72 * g, .79, 0); END[f"thumb_{s}"] = A(.60 * g, .77, .105); END[f"ball_{s}"] = A(.088 * g, .04, .19); END[f"tail_{s}"] = A(.10 * g, .27, -.20); END[f"brow_{s}"] = J[f"brow_{s}"][1]; END[f"clavicle_{s}"] = J[f"upperarm_{s}"][1]
LAYERS = []
def layer(name, kind, bones, col, step=.012, tris=1500): l = Layer(name, 0, bones, step=step, tris=tris); l.kind = kind; l.col = col; LAYERS.append(l); return l
ONLY = None                          # one side by itself, so the two never grow together
def two(l, make, k=.03, cut=False):
    for g in (ONLY,) if ONLY else (1, -1): (l.cut if cut else l.add)(make(g), k)
    return l
rnd = np.random.default_rng(4)
# ---- the head
HC = A(0, 1.10, .015)
def face(p):
    c = np.tile(SKIN, (len(p), 1)); d = np.linalg.norm((p - A(0, 1.065, .235)) / [.075, .07, .09], axis=1); w = np.clip(1.35 - d, 0, 1)[:, None]; c = c * (1 - w) + NOSE * w
    for g in (1, -1): d = np.linalg.norm((p - A(.125 * g, 1.035, .17)) / [.055, .042, .08], axis=1); w = (np.clip(1.2 - d, 0, 1) * .55)[:, None]; c = c * (1 - w) + NOSE * w
    return c
h = layer("head", "skin", ["Head"], face, .010, 3800)
h.add(egg(HC, (.202, .20, .19)), 0).add(egg((0, 1.015, .035), (.198, .135, .178)), .10).add(cone((0, .86, 0), (0, .95, 0), .075, .085), .03)
two(h, lambda g: egg((.10 * g, 1.03, .115), (.092, .078, .085)), .06); h.add(egg((0, .955, .125), (.085, .058, .066)), .05)                   # cheeks, chin
two(h, lambda g: egg((.075 * g, 1.17, .183), (.062, .083, .028)), .03, True)                                                                       # where the eyes sit
h.cut(tube([(-.082, 1.003, .222), (-.05, .982, .216), (0, .973, .214), (.05, .982, .216), (.082, 1.003, .222)], [.010, .016, .019, .016, .010]), .012)
h.add(egg((0, 1.068, .235), (.068, .060, .066)), .018)                                                                                              # the nose
two(h, lambda g: egg((.205 * g, 1.10, -.005), (.034, .058, .045), turn(y=.35 * g)), .02); two(h, lambda g: egg((.232 * g, 1.10, .018), (.016, .034, .024)), .012, True)
m = layer("mouth", "gloss", ["Head"], hexc("5a1420"), .010, 200); m.add(tube([(-.075, 1.003, .203), (-.05, .985, .197), (0, .975, .194), (.05, .985, .197), (.075, 1.003, .203)], [.009, .015, .018, .015, .009]), .0)
for s, g in (("l", 1), ("r", -1)): e = layer("eye_" + s, "eyes", ["Head"], None, .008, 420); e.add(egg((.073 * g, 1.17, .158), (.057, .078, .046)), 0); e.eye = A(.073 * g, 1.17, .158), A(.057, .078, .046)
for s, g in (("l", 1), ("r", -1)): b = layer("brow_" + s, "hair", [f"brow_{s}"], HAIR * .82, .0075, 260); b.add(tube([(.020 * g, 1.228, .220), (.062 * g, 1.258, .214), (.112 * g, 1.258, .186), (.142 * g, 1.238, .152)], [.018, .025, .022, .011]), 0)
w = layer("whiskers", "hair", ["Head"], HAIR, .010, 1700)                                                                                          # big side whiskers, and hair at the back
for g in (1, -1):
    for (x, y, z), r in (((.196, 1.155, .045), .036), ((.200, 1.10, .070), .045), ((.193, 1.045, .088), .052), ((.172, .995, .105), .051), ((.148, .955, .118), .040), ((.232, 1.03, .062), .040), ((.222, .975, .072), .038), ((.236, 1.085, .045), .032), ((.190, 1.185, .005), .036), ((.196, 1.175, -.045), .042), ((.185, 1.10, -.070), .050), ((.170, 1.18, -.085), .055)): w.add(egg((x * g, y, z), (r, r * 1.05, r)), .016)
for x, y, z, r in ((0, 1.10, -.125, .105), (.09, 1.08, -.10, .09), (-.09, 1.08, -.10, .09), (.05, 1.00, -.125, .07), (-.05, 1.00, -.125, .07), (0, .965, -.115, .06), (.14, 1.04, -.055, .062), (-.14, 1.04, -.055, .062)): w.add(egg((x, y, z), (r, r, r)), .022)
cr = layer("crop", "hair", ["Head"], HAIR, .011, 700); cr.add(egg((0, 1.115, .000), (.209, .205, .200)), 0); cr.cut(box((0, 1.12, .30), (.4, .4, .235), .01), .01); cr.cut(box((0, .84, 0), (.4, .28, .4), .01), .01)   # short, up to the cap
q = layer("tuft", "hair", ["tuft"], HAIR * 1.06, .0085, 700)
for a, b, c in (((.0, 1.285, .165), (.045, 1.315, .222), (.092, 1.288, .232)), ((-.03, 1.285, .165), (-.015, 1.318, .226), (.028, 1.280, .246)), ((-.06, 1.280, .150), (-.075, 1.306, .205), (-.052, 1.268, .228))): q.add(tube([a, b, c], [.032, .029, .010]), .012)
# ---- the cap: round, flat on top, a brass letter on the front, sitting a little askew
T = turn(x=-.13, z=-.13); O = A(0, 1.275, -.020); at = lambda *v: O + T @ A(*v)
c = layer("cap", "cloth", ["cap"], COAT, .011, 1700); c.add(lathe([[-.01, .185], [.0, .202], [.045, .205], [.10, .196], [.140, .182], [.156, .165], [.160, .0]], O, .97, T), 0); c.cut(lathe([[-.03, .178], [.03, .178], [.031, .0]], O, .97, T), .006)
t = layer("cap_trim", "cloth", ["cap"], TRIM, .009, 1100); t.add(ring(at(0, .022, 0), .203, .015, T, 1.25), 0); t.add(ring(at(0, .150, 0), .176, .0095, T), 0)
v = layer("visor", "gloss", ["cap"], SOLE * 1.1, .009, 700); v.add(egg(at(0, .006, .190), (.150, .017, .105), T @ turn(x=.20)), 0); v.cut(lathe([[-.2, .188], [.2, .188]], O, .97, T), .004)
k = layer("badge", "metal", ["cap"], BRASS, .006, 500); k.add(box(at(0, .083, .205), (.050, .035, .012), .008, T @ turn(x=-.08)), 0); k.add(tube([at(-.046, .113, .216), at(0, .080, .222), at(.046, .113, .216)], [.006, .007, .006]), .003)
# ---- the coat
def coatc(p):
    c = np.tile(COAT, (len(p), 1)); f = (np.abs(p[:, 0]) < .012) & (p[:, 2] > .05) & (p[:, 1] < .82); c[f] = COATD; return c
c = layer("coat", "cloth", ["pelvis", "spine_01", "spine_02", "spine_03", "clavicle_l", "clavicle_r", "upperarm_l", "upperarm_r", "lowerarm_l", "lowerarm_r"], coatc, .012, 4200)
c.add(egg((0, .635, .025), (.232, .185, .212)), 0).add(egg((0, .775, .0), (.172, .125, .142)), .09); two(c, lambda g: cone((.10 * g, .80, 0), (.335 * g, .80, 0), .088, .068), .05); two(c, lambda g: cone((.335 * g, .80, 0), (.47 * g, .80, 0), .068, .066), .01)
c.cut(box((0, .40, 0), (.4, .085, .4), .01), .02)
u = layer("cuffs", "cloth", ["lowerarm_l", "lowerarm_r"], TRIM, .010, 900); two(u, lambda g: cone((.452 * g, .80, 0), (.485 * g, .80, 0), .073, .080), 0)
n = layer("collar", "cloth", ["spine_03", "neck_01"], TRIM, .010, 900); n.add(ring((0, .872, .008), .102, .034, turn(x=.16), 1.0), 0); two(n, lambda g: egg((.055 * g, .835, .130), (.052, .030, .022), turn(x=.4, z=-.75 * g)), .02)
b = layer("belt", "gloss", ["pelvis", "spine_01"], LEATHER * .8, .011, 1100)
def beltf(p): d = egg((0, .635, .025), (.232, .185, .212))(p) - .010; return np.maximum(d, np.abs(p[:, 1] - .535) - .024)
beltf.box = (A(-.26, .50, -.24), A(.26, .57, .28)); b.add(beltf, 0)
bk = layer("buckle", "metal", ["spine_01", "pelvis"], BRASS, .007, 420); zf = lambda x, y: .025 + .212 * np.sqrt(max(0, 1 - (x / .232) ** 2 - ((y - .635) / .185) ** 2)); bk.add(box((0, .535, zf(0, .535) + .012), (.040, .031, .010), .007), 0); bk.cut(box((0, .535, zf(0, .535) + .022), (.024, .016, .012), .004), 0)
g_ = layer("buttons", "metal", ["spine_01", "spine_02", "spine_03"], BRASS, .006, 900)
for y in (.61, .685, .76): two(g_, lambda g: egg((.058 * g, y, zf(.058, y) + .004 if y < .75 else .158), (.018, .018, .010)), 0)
ta = layer("tails", "cloth", ["tail_l", "tail_r"], COATD, .010, 1700)
def tail(g):
    def f(p):
        t = np.clip((.56 - p[:, 1]) / .28, 0, 1); a = np.arctan2(p[:, 0] * g, -(p[:, 2] - .01)); r = np.hypot(p[:, 0], p[:, 2] - .01); R = .212 + .050 * t; return np.max([np.abs(r - R) - .010, (np.abs(a - .62) - (.60 + .10 * t)) * R, p[:, 1] - .56, .275 + .06 * np.clip(a - .3, 0, 1) - p[:, 1]], axis=0)
    f.box = (A(-.29, .26, -.29), A(.29, .57, .1)); return f
two(ta, tail, 0)
tb = layer("tail_trim", "cloth", ["tail_l", "tail_r"], TRIM, .009, 1500)
def hem(g):
    t = tail(g)
    def f(p): a = np.arctan2(p[:, 0] * g, -(p[:, 2] - .01)); return np.maximum(t(p) - .005, np.minimum(p[:, 1] - (.297 + .06 * np.clip(a - .3, 0, 1)), (a - .115) * .22))
    f.box = (A(-.29, .25, -.29), A(.29, .57, .1)); return f
two(tb, hem, 0)
# ---- legs and boots
tr = layer("trousers", "cloth", ["pelvis", "thigh_l", "thigh_r", "calf_l", "calf_r"], TROUS, .012, 1700); tr.add(egg((0, .475, .005), (.172, .085, .152)), 0); two(tr, lambda g: cone((.088 * g, .44, 0), (.088 * g, .275, .004), .090, .078), .03); two(tr, lambda g: cone((.088 * g, .275, .004), (.088 * g, .165, 0), .078, .074), .01)
def sole(g):
    e = [egg((.092 * g, .078, .095), (.098, .09, .122)), egg((.088 * g, .07, .0), (.080, .09, .088))]
    def f(p): q = p.copy(); q[:, 1] = .075; return np.maximum(melt(e[0](q), e[1](q), .05), np.abs(p[:, 1] - .017) - .015)
    f.box = (np.minimum(e[0].box[0], e[1].box[0]) * [1, 0, 1], np.maximum(e[0].box[1], e[1].box[1]) * [1, 0, 1] + [0, .034, 0]); return f
for ONLY, s_ in ((1, "l"), (-1, "r")):
    bo = layer("boots" + s_, "gloss", [b + s_ for b in ("calf_", "foot_", "ball_")], BOOT, .010, 1300); two(bo, lambda g: cone((.088 * g, .19, -.004), (.088 * g, .09, -.004), .083, .074), 0); two(bo, lambda g: ring((.088 * g, .205, -.004), .072, .021), .008); two(bo, lambda g: egg((.092 * g, .078, .095), (.088, .068, .112)), .05); two(bo, lambda g: egg((.088 * g, .07, .0), (.070, .062, .078)), .04); bo.cut(box((0, -.03, 0), (.4, .052, .4), .001), .002).cut(box((-.3 * ONLY + .003 * ONLY, .1, 0), (.3, .3, .5), .0005), 0)
    so = layer("soles" + s_, "cloth", ["foot_" + s_, "ball_" + s_], SOLE, .010, 650)
    two(so, sole, 0); so.cut(box((-.3 * ONLY + .003 * ONLY, .1, 0), (.3, .3, .5), .0005), 0)
ONLY = None
# ---- gloves: three thick fingers and a thumb
gl = layer("gloves", "cloth", ["hand_l", "hand_r", "fing_l", "fing_r", "tips_l", "tips_r", "thumb_l", "thumb_r"], GLOVE, .0085, 4200)
two(gl, lambda g: ring((.503 * g, .80, 0), .048, .024, turn(z=np.pi / 2)), 0); two(gl, lambda g: egg((.560 * g, .80, .002), (.066, .046, .068)), .02)
for z, L in ((.047, .050), (0, .060), (-.045, .048)):
    two(gl, lambda g: cone((.595 * g, .80, z), (.655 * g, .798, z * 1.05), .030, .031), .014); two(gl, lambda g: cone((.655 * g, .798, z * 1.05), ((.655 + L) * g, .794, z * 1.05), .031, .030), .002)
two(gl, lambda g: cone((.538 * g, .790, .050), (.592 * g, .772, .098), .031, .030), .016)
# ---- the satchel on his back
ba = layer("bag", "gloss", ["bag"], lambda p: np.where((p[:, 1] > .655 + .03 * np.cos(p[:, 0] * 14))[:, None], LEATHER * .82, LEATHER), .011, 1500); ba.add(box((0, .655, -.235), (.140, .105, .058), .035), 0); ba.add(box((0, .700, -.246), (.147, .066, .062), .030), .004)
bb = layer("clasps", "metal", ["bag"], BRASS, .007, 400); two(bb, lambda g: box((.065 * g, .640, -.308), (.014, .022, .008), .005), 0)
le = layer("letters", "cloth", ["bag"], hexc("fff6e2"), .008, 400); le.add(box((.05, .765, -.225), (.050, .045, .006), .003, turn(z=-.16)), 0); le.add(box((-.045, .770, -.240), (.046, .042, .006), .003, turn(z=.22)), 0)
st = layer("strap", "gloss", ["spine_01", "spine_02", "spine_03", "clavicle_l", "clavicle_r"], STRAP, .009, 1300)
def strapf(p):
    d = np.minimum(np.minimum.reduce([egg((0, .635, .025), (.232, .185, .212))(p), egg((0, .775, .0), (.172, .125, .142))(p)]), cone((.10, .80, 0), (.335, .80, 0), .088, .068)(p)); d = np.minimum(d, 1); n = A(.80, .60, 0); return np.max([d - .018, -(d + .006), np.abs((p - A(-.02, .69, 0)) @ np.array([.70, -.714, 0])) - .021], axis=0)
strapf.box = (A(-.28, .5, -.24), A(.28, .92, .28)); st.add(strapf, 0)

HEADS = {"Head", "cap", "tuft", "brow_l", "brow_r"}; GROW, NECK = 1.13, A(0, .90, .01)
for k in HEADS: J[k] = (J[k][0], NECK + (J[k][1] - NECK) * GROW); END[k] = NECK + (END[k] - NECK) * GROW
def segs(p, bones):
    out = np.zeros((len(p), len(NAMES)))
    for b in bones:
        a, e = J[b][1], END[b]; d = e - a; k = np.clip((p - a) @ d / max(d @ d, 1e-9), 0, 1); r = np.linalg.norm(p - a - k[:, None] * d, axis=1); w = 1 / (r + .012) ** 5
        if b[-2:] in ("_l", "_r"): g = 1 if b.endswith("_l") else -1; w = w * np.clip(.5 + p[:, 0] * g / .03, 0, 1) if b.startswith(("clav", "spine")) else np.where(p[:, 0] * g > -.001, w, 0)
        out[:, NAMES.index(b)] = w
    return out / np.maximum(out.sum(1, keepdims=True), 1e-12)
if __name__ == "__main__":
    out = sys.argv[1]; made = []
    for l in LAYERS: v, f = l.mesh(); v, f = thin_out(v, f, l.tris); v = np.asarray(v); n = l.slope(v); v = NECK + (v - NECK) * GROW if set(l.bones) & HEADS else v; made.append((l, v, np.asarray(f), n))
    VV = np.concatenate([m[1] for m in made]); FF = []; at_ = 0
    for m in made: FF.append(m[2] + at_); at_ += len(m[1])
    FF = np.concatenate(FF); tree = BVHTree.FromPolygons([Vector(p) for p in VV], [tuple(map(int, f)) for f in FF]); D = rnd.normal(size=(40, 3)); D /= np.linalg.norm(D, axis=1, keepdims=True); blob = []; pos = 0; parts = []
    def put(a): global pos; b = np.ascontiguousarray(a).tobytes(); r = [pos, int(a.size)]; blob.append(b); pos += len(b); return r
    groups = {}
    for l, v, f, n in made:
        e = 1e-9; t = np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]]); s = np.sign((t * n[f[:, 0]]).sum(1).sum()); f = f if s > 0 else f[:, ::-1]
        ao = np.array([sum(0 if tree.ray_cast(Vector(p + q * .006), Vector(d if d @ q > 0 else -d), .16)[0] is None else 1 for d in D) / len(D) for p, q in zip(v, n)]); ao = 1 - ao * .85
        if l.kind == "eyes": c, r = l.eye; uv = (NECK + (v - NECK) / GROW - c) / r; col = np.stack([uv[:, 0] * .5 + .5, uv[:, 1] * .5 + .5, (uv[:, 2] > 0) * 1.0], 1)
        else: col = l.col(v) if callable(l.col) else np.tile(l.col, (len(v), 1))
        groups.setdefault(l.kind, []).append((v, n, np.column_stack([np.clip(col, 0, 1), ao]), segs(v, l.bones), f))
    for kind, L in groups.items():
        v, n, c, w = (np.concatenate([x[i] for x in L]) for i in range(4)); a, F = 0, []
        for x in L: F.append(x[4] + a); a += len(x[0])
        F = np.concatenate(F)[:, ::-1]; o = np.argsort(-w, 1)[:, :4]; ww = np.take_along_axis(w, o, 1); ww /= ww.sum(1, keepdims=True); lo, hi = v.min(0), v.max(0)
        parts.append({"kind": kind, "n": len(v), "lo": lo.round(5).tolist(), "hi": hi.round(5).tolist(), "p": put(np.round((v - lo) / (hi - lo) * 65535).astype(np.uint16)), "nn": put(np.round(n * 127).astype(np.int8)), "c": put(np.round(c * 255).astype(np.uint8)), "b": put(o.astype(np.uint8)), "w": put(np.round(ww * 65535).astype(np.uint16)), "f": put(F.astype(np.uint16))})
    data = b"".join(blob); head = {"bones": [[k, NAMES.index(J[k][0]) if J[k][0] else -1] for k in NAMES], "joints": [J[k][1].round(5).tolist() for k in NAMES], "parts": parts}
    os.makedirs(out, exist_ok=True); open(out + "/tuck.txt", "w").write(json.dumps(head, separators=(",", ":")) + "\n" + str(len(data)) + "\n" + base64.b64encode(zlib.compress(data, 9)).decode() + "\n"); print(sum(p["f"][1] for p in parts) // 3, "triangles", os.path.getsize(out + "/tuck.txt") // 1024, "KB", {k: len(v) for k, v in groups.items()})
