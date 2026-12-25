# Knox, the face of CR8V: a young ram with horns of gold, black wool, a deep violet jacket and red boots to run in.
# Our own character, modelled here from soft solids.   knox.py OUT.npz [parts]    look.py shows him, save.py packs him for a game.
import sys, os, numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)) + "/../clash")
from solid import Layer, cone, egg, box, ring, tube as links, lathe, turn, thin_out, melt
def tube(points, radii, fine=5):
    """A round rope through the points, bent smoothly instead of link by link."""
    q = np.column_stack([np.array(points, float), radii]); q = np.vstack([2 * q[0] - q[1], q, 2 * q[-1] - q[-2]]); out = []
    for i in range(1, len(q) - 2):
        a, b, c, d = q[i - 1:i + 3]
        for t in np.arange(fine) / fine: out.append(.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
    out.append(q[-2]); out = np.array(out); return links([tuple(p[:3]) for p in out], [max(.001, float(p[3])) for p in out])
A = lambda *v: np.array(v, float); hexc = lambda h: np.array([int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)])
FACE, MUZZ, PINK, WOOL, HORN, HORND, VIOLET, VIOLD, GOLD, BLACK, RED, REDD, WHITE, HOOF, NOSE = map(hexc, ("e2ab74", "ffe2bd", "dd8069", "2b2540", "ffd034", "dd9a12", "8427d6", "5b1899", "ffbe2a", "2b2a3a", "f5331c", "b81a10", "fff6ea", "2a2028", "3b1c25"))
# ---- joints, metres, arms out, looking along +z; the left is on +x
J = {"pelvis": (None, A(0, .53, 0)), "spine_01": ("pelvis", A(0, .60, 0)), "spine_02": ("spine_01", A(0, .69, 0)), "spine_03": ("spine_02", A(0, .78, 0)), "neck_01": ("spine_03", A(0, .92, 0)), "Head": ("neck_01", A(0, .98, .01))}
SH, AY, HX = .165, .865, .122
for s, g in (("l", 1), ("r", -1)):
    J |= {f"clavicle_{s}": ("spine_03", A(.03 * g, AY, 0)), f"upperarm_{s}": (f"clavicle_{s}", A(SH * g, AY, 0)), f"lowerarm_{s}": (f"upperarm_{s}", A(.350 * g, AY, 0)), f"hand_{s}": (f"lowerarm_{s}", A(.525 * g, AY, 0)),
          f"fing_{s}": (f"hand_{s}", A(.640 * g, AY, 0)), f"tips_{s}": (f"fing_{s}", A(.694 * g, AY, 0)), f"thumb_{s}": (f"hand_{s}", A(.565 * g, AY - .01, .055)), f"index_{s}": (f"hand_{s}", A(.640 * g, AY, .052)), f"index2_{s}": (f"index_{s}", A(.694 * g, AY, .054)),
          f"thigh_{s}": ("pelvis", A(HX * g, .52, 0)), f"calf_{s}": (f"thigh_{s}", A(HX * g, .315, .004)), f"foot_{s}": (f"calf_{s}", A(HX * g, .105, 0)), f"ball_{s}": (f"foot_{s}", A(HX * g, .045, .105)),
          f"brow_{s}": ("Head", A(.075 * g, 1.275, .165)), f"ear_{s}": ("Head", A(.165 * g, 1.095, .035))}
J |= {"quiff": ("Head", A(0, 1.30, .07)), "charm": ("spine_03", A(0, .83, .14)), "tail": ("pelvis", A(0, .56, -.15))}
NAMES = list(J); END = {k: J[k][1] + A(0, .06, 0) for k in J}
for k, (p, a) in J.items():
    if p and not k.startswith(("brow", "ear", "quiff", "charm", "tail", "thumb", "index_", "clavicle", "thigh")): END[p] = a
END |= {"Head": A(0, 1.36, .0), "quiff": A(0, 1.45, .14), "charm": A(0, .76, .17), "tail": A(0, .60, -.24), "pelvis": A(0, .60, 0), "spine_03": A(0, .92, 0)}
for s, g in (("l", 1), ("r", -1)): END |= {f"tips_{s}": A(.76 * g, AY, 0), f"index2_{s}": A(.76 * g, AY, .055), f"thumb_{s}": A(.635 * g, AY - .03, .115), f"ball_{s}": A(HX * g, .04, .21), f"brow_{s}": J[f"brow_{s}"][1], f"clavicle_{s}": J[f"upperarm_{s}"][1], f"ear_{s}": A(.33 * g, 1.03, .06), f"hand_{s}": A(.64 * g, AY, 0)}
LAYERS = []; ONLY = None
def layer(name, kind, bones, col, step=.012, tris=1500): l = Layer(name, 0, bones, step=step, tris=tris); l.kind = kind; l.col = col; LAYERS.append(l); return l
def two(l, make, k=.03, cut=False):
    for g in (ONLY,) if ONLY else (1, -1): (l.cut if cut else l.add)(make(g), k)
    return l
mix = lambda a, b, w: a * (1 - np.clip(w, 0, 1)[:, None]) + b * np.clip(w, 0, 1)[:, None]
near = lambda p, c, r: np.linalg.norm((p - A(*c)) / r, axis=1)
# ---- the head: a broad brow, a long soft muzzle, a grin on one side
def facec(p):
    c = np.tile(FACE, (len(p), 1)); c = mix(c, MUZZ, (1.16 - near(p, (0, 1.030, .215), [.140, .092, .165])) / .10); c = mix(c, PINK, (1.05 - np.minimum(near(p, (.128, 1.055, .125), [.040, .028, .06]), near(p, (-.128, 1.055, .125), [.040, .028, .06]))) * .9); return c
h = layer("head", "skin", ["Head"], facec, .009, 4200)
h.add(egg((0, 1.155, .0), (.188, .175, .168)), 0).add(egg((0, 1.06, .055), (.158, .110, .125)), .08).add(cone((0, .90, .0), (0, 1.0, .01), .082, .088), .03)
h.add(egg((0, 1.058, .185), (.118, .078, .125)), .055); two(h, lambda g: egg((.056 * g, 1.058, .262), (.070, .058, .062)), .03); h.add(egg((0, .990, .200), (.070, .040, .082)), .03)          # muzzle, lips, chin
h.add(egg((0, 1.145, .165), (.050, .072, .105)), .05)                                                                                                         # the bridge of the nose
h.add(egg((.128, 1.092, .165), (.040, .040, .050)), .035)
two(h, lambda g: egg((.080 * g, 1.185, .160), (.060, .078, .030), turn(z=.05 * g)), .03, True)
h.cut(tube([(-0.104, 1.078, 0.246), (-0.08, 1.046, 0.288), (-0.036, 1.018, 0.32), (0.014, 1.008, 0.326), (0.064, 1.02, 0.31), (0.108, 1.06, 0.256), (0.128, 1.108, 0.196)], [.005, .008, .012, .018, .024, .023, .007]), .010)
mo = layer("mouth", "gloss", ["Head"], hexc("4a0f1c"), .008, 260); mo.add(tube([(-0.0998, 1.078, 0.228), (-0.0768, 1.046, 0.27), (-0.0346, 1.018, 0.302), (0.0134, 1.008, 0.308), (0.0614, 1.02, 0.292), (0.1037, 1.06, 0.238), (0.1229, 1.108, 0.178)], [.005, .008, .012, .018, .024, .022, .006]), 0)
no = layer("nose", "gloss", ["Head"], NOSE, .006, 700); no.add(egg((0, 1.112, .305), (.050, .028, .032)), 0); two(no, lambda g: egg((.028 * g, 1.103, .314), (.028, .022, .025)), .014); no.add(cone((0, 1.095, .325), (0, 1.045, .3275), .008, .004), .012); two(no, lambda g: egg((.032 * g, 1.101, .342), (.011, .008, .014), turn(z=.5 * g)), .006, True)
to = layer("teeth", "gloss", ["Head"], hexc("fff8ea"), .005, 300); to.add(tube([(-.066, 1.0385, .2925), (-.036, 1.0245, .3080), (.014, 1.0175, .3130), (.062, 1.0310, .2985), (.102, 1.0690, .2470), (.119, 1.1030, .1960)], [.0035, .0070, .0125, .0165, .0150, .0040]), 0); to.cut(tube([(-.09, 1.030, .30), (-.036, 1.0060, .322), (.014, .9975, .326), (.066, 1.0085, .310), (.112, 1.0500, .256), (.134, 1.100, .20)], [.008, .008, .010, .013, .012, .006]), .002)
for s, g in (("l", 1), ("r", -1)):
    R = turn(z=.05 * g); C = A(.079 * g, 1.182, .128); r = A(.056, .073, .050); e = layer("eye_" + s, "eyes", ["Head"], None, .006, 900); e.add(egg(C, r, R), 0); e.eye = C, r, R
    up = .034 if g > 0 else .0; b = layer("brow_" + s, "hair", [f"brow_{s}"], WOOL, .0065, 520); b.add(tube([(.026 * g, 1.266 + up * .6, .196), (.060 * g, 1.284 + up, .192), (.106 * g, 1.283 + up, .166), (.150 * g, 1.248 + up * .5, .118)], [.013, .023, .021, .007]), 0)
for s, g in (("l", 1), ("r", -1)):
    R = turn(z=-.38 * g, y=-.25 * g); c = A(.262 * g, 1.062, .050)
    def earc(p, c=c, R=R): q = (p - c) @ R; return mix(np.tile(FACE, (len(p), 1)), PINK, (1.0 - np.hypot(q[:, 0] / .058, q[:, 1] / .024)) * 3 * (q[:, 2] > .003))
    ea = layer("ear_" + s, "skin", [f"ear_{s}"], earc, .007, 700); ea.add(egg(c, (.092, .043, .021), R), 0); ea.add(cone((.150 * g, 1.098, .030), (.222 * g, 1.078, .046), .026, .031), .03); ea.cut(egg(c + R @ A(.018 * g, 0, .026), (.056, .026, .014), R), .008)
    if g > 0: er = layer("hoop", "metal", ["ear_l"], GOLD, .0045, 500); er.add(ring((.332, 1.006, .058), .024, .0062, turn(x=np.pi / 2, y=.0)), 0)
# ---- the horns: once round and a bit, thick at the root, the tip turned out
groove = lambda t: np.exp(-((np.mod(t * 15, 1) - .5) / .13) ** 2) * (t < .90)
def horn(g, n=150):
    t = np.linspace(0, 1, n); a = np.radians(84 + 440 * t); R = .176 * (1 - .60 * t); c = A(.215, 1.215, .000); yaw = np.radians(44); u, v = R * np.cos(a), R * np.sin(a); out_ = -.050 + .150 * t    # a coil whose flat side looks forward and out
    P = np.stack([(c[0] - u * np.sin(yaw) + out_ * np.cos(yaw)) * g, c[1] + v, c[2] + u * np.cos(yaw) * .9 + out_ * np.sin(yaw) - .035], 1)
    return P, (.060 * (1 - t) ** .72 + .005) * (1 - .10 * groove(t)), t
def hornc(p):
    g = 1 if p[:, 0].mean() > 0 else -1; P, w, t = horn(g, 240); i = np.argmin(((p[:, None] - P[None]) ** 2).sum(2), 1) if len(p) < 9000 else np.concatenate([np.argmin(((q[:, None] - P[None]) ** 2).sum(2), 1) for q in np.array_split(p, 12)])
    u = t[i]; return mix(mix(np.tile(HORN, (len(p), 1)), HORND, groove(u) * .9), hexc("fff0b8"), (u - .82) * 5)
for s, g in (("l", 1), ("r", -1)): P, w, t = horn(g); ho = layer("horn_" + s, "horn", ["Head"], hornc, .0062, 3800); ho.add(links([tuple(q) for q in P], list(w)), 0)
# ---- the wool: tight curls round the head, a tall wave in front
rnd = np.random.default_rng(3); wo = layer("wool", "hair", ["Head"], WOOL, .010, 4200); wo.add(egg((0, 1.200, -.045), (.172, .165, .158)), 0)
for i in range(120):
    a = i * 2.39996; y = 1 - 1.55 * (i + .5) / 120; r = np.sqrt(max(0, 1 - y * y)); d = A(r * np.cos(a), y, r * np.sin(a)); q = A(0, 1.180, -.030) + d * A(.176, .176, .160)
    if d[2] > .30 and q[1] < 1.325 or d[2] > .05 and q[1] < 1.22 or q[1] < .985: continue
    k = .040 + .014 * rnd.random(); wo.add(egg(q, (k, k, k)), .010)
wo.cut(box((0, .90, 0), (.4, .125, .4), .01), .02)
qu = layer("quiff", "hair", ["quiff"], WOOL * 1.15, .009, 2400)                                                                                                    # up, forward, and curled over at the end
for a, w in (([(-.03, 1.31, .02), (-.045, 1.370, .06), (-.03, 1.425, .115), (.015, 1.440, .180), (.062, 1.405, .222), (.070, 1.362, .216), (.052, 1.345, .196)], [.085, .086, .078, .062, .042, .024, .010]), ([(.06, 1.285, .02), (.085, 1.350, .05), (.108, 1.392, .095), (.140, 1.385, .135), (.150, 1.352, .140)], [.066, .062, .046, .028, .010]), ([(-.09, 1.275, .02), (-.112, 1.330, .055), (-.118, 1.362, .100), (-.102, 1.350, .145)], [.056, .050, .034, .010])): qu.add(tube(a, w), .014)
# ---- the jacket: broad shoulders, open in front, gold at the edges
TOR = [egg((0, .800, -.004), (.190, .135, .142)), egg((0, .665, .012), (.163, .150, .143))]
torso = lambda p: melt(TOR[0](p), TOR[1](p), .10)
torso.box = (A(-.2, .5, -.16), A(.2, .95, .17))
def grown(by, box_=None):
    f = lambda p: torso(p) - by
    f.box = box_ or (torso.box[0] - by, torso.box[1] + by); return f
sh = layer("shirt", "cloth", ["pelvis", "spine_01", "spine_02", "spine_03", "neck_01"], BLACK, .011, 1500); sh.add(grown(-.010), 0); sh.add(cone((0, .88, .0), (0, .935, .004), .092, .088), .02); sh.cut(box((0, .47, 0), (.4, .09, .4), .01), .01); two(sh, lambda g: box((.32 * g, .72, 0), (.222, .40, .4), .002), .004, True)
opening = lambda p: .030 + .055 * np.clip((p[:, 1] - .60) / .30, 0, 1) ** 1.2
def jacketf(p):
    d = np.maximum(torso(p) - .026, -(torso(p) - .004)); w = opening(p); d = np.maximum(d, -np.maximum(np.abs(p[:, 0]) - w, .02 - p[:, 2])); return np.max([d, .575 - p[:, 1], p[:, 1] - .925], 0)
jacketf.box = (A(-.23, .56, -.19), A(.23, .93, .19))
ARM = ["clavicle_l", "clavicle_r", "upperarm_l", "upperarm_r", "lowerarm_l", "lowerarm_r"]
ja = layer("jacket", "cloth", ["pelvis", "spine_01", "spine_02", "spine_03"] + ARM, VIOLET, .0095, 5200); ja.add(jacketf, 0); two(ja, lambda g: cone((.135 * g, AY - .012, -.004), (.350 * g, AY, 0), .092, .070), .035); two(ja, lambda g: cone((.350 * g, AY, 0), (.470 * g, AY, 0), .070, .078), .012); ja.cut(cone((0, .86, .06), (0, 1.0, .02), .085, .10), .012)
def edgef(p): x = np.abs(p[:, 0]); w = opening(p); return np.max([jacketf(p) - .0045, x - w - .017, w - .004 - x, .02 - p[:, 2]], 0)
edgef.box = (A(-.13, .56, .0), A(.13, .94, .20)); ed = layer("edging", "cloth", ["spine_01", "spine_02", "spine_03"], GOLD, .0042, 2600); ed.add(edgef, 0); ed.cut(cone((0, .86, .06), (0, 1.0, .02), .085, .10), .006)
sl = layer("stripes", "cloth", ARM, GOLD, .006, 1500)
for q in (.255, .293): two(sl, lambda g: ring((q * g, AY - .012 * (.35 - q) / .215, -.002), .092 - .022 * (q - .135) / .215 - .003, .0085, turn(z=np.pi / 2), 1.0), 0)
cu = layer("cuffs", "cloth", ["lowerarm_l", "lowerarm_r"], GOLD, .009, 1100); two(cu, lambda g: cone((.476 * g, AY, 0), (.512 * g, AY, 0), .064, .060), 0)
def hemf(p): d = np.maximum(torso(p) - .033, -(torso(p) - .002)); return np.max([d, np.abs(p[:, 1] - .572) - .024, -np.maximum(np.abs(p[:, 0]) - .036, .02 - p[:, 2])], 0)
hemf.box = (A(-.23, .53, -.20), A(.23, .61, .20)); he = layer("hem", "cloth", ["pelvis", "spine_01"], GOLD, .008, 1500); he.add(hemf, 0)
co = layer("collar", "cloth", ["spine_03", "neck_01"], VIOLD, .008, 1500); co.add(ring((0, .925, -.012), .108, .030, turn(x=.30), 1.25), 0); co.cut(box((0, .93, .14), (.052, .09, .075), .01), .012)
# ---- a chain, and a curl of gold on it
ch = layer("chain", "metal", ["spine_03", "spine_02"], GOLD, .0055, 1500)
def front(x, y):
    z = np.linspace(.20, .0, 160); d = torso(np.stack([np.full(160, x), np.full(160, y), z], 1)); i = np.argmax(d < 0); return z[i]
pts = [(x, y, front(x, y) + .006) for x, y in ((-.066, .895), (-.058, .862), (-.040, .828), (-.018, .803), (0, .796), (.018, .803), (.040, .828), (.058, .862), (.066, .895))]; ch.add(tube(pts, [.0095] * len(pts)), 0)
an = np.radians(np.linspace(48, 330, 20)); cz = front(0, .755) + .016; me = layer("charm", "metal", ["charm"], HORN, .005, 900); me.add(tube([(.036 * np.cos(q), .752 + .036 * np.sin(q), cz) for q in an], list(np.linspace(.006, .0135, 10)) + list(np.linspace(.0135, .006, 10))), 0)
# ---- black trousers with a gold stripe, gathered over big red boots
tr = layer("trousers", "cloth", ["pelvis", "thigh_l", "thigh_r", "calf_l", "calf_r"], BLACK * 1.15, .010, 2800); tr.add(egg((0, .535, .004), (.163, .080, .140)), 0); two(tr, lambda g: cone((HX * g, .50, 0), (HX * g, .315, .004), .092, .078), .03); two(tr, lambda g: cone((HX * g, .315, .004), (HX * g, .215, -.004), .078, .074), .01)
pi_ = layer("piping", "cloth", ["thigh_l", "thigh_r", "calf_l", "calf_r"], GOLD, .006, 700); two(pi_, lambda g: tube([((HX + .080) * g, .500, 0), ((HX + .086) * g, .455, 0), ((HX + .077) * g, .315, .004), ((HX + .072) * g, .222, -.004)], [.007, .011, .011, .010]), 0)
for ONLY, s in ((1, "l"), (-1, "r")):
    B = ["calf_" + s, "foot_" + s, "ball_" + s]
    bo = layer("boot_" + s, "gloss", B, RED, .008, 2400); toe = lambda g: egg((HX * 1.05 * g, .092, .125), (.106, .088, .150)); two(bo, lambda g: cone((HX * g, .205, -.010), (HX * g, .09, -.012), .086, .084), 0); two(bo, toe, .05); two(bo, lambda g: egg((HX * g, .180, .075), (.044, .066, .032), turn(x=-.35)), .02); bo.cut(box((0, -.10, 0), (.5, .135, .5), .002), .004)
    ca = layer("toecap_" + s, "gloss", B[1:], WHITE, .005, 1500)
    def capf(p, t=toe(ONLY)): return np.max([t(p) - .006, .176 - p[:, 2], .035 - p[:, 1]], 0)
    capf.box = (A(HX * ONLY - .14, .03, .15), A(HX * ONLY + .14, .20, .30)); ca.add(capf, 0)
    ru = layer("collar_" + s, "cloth", B[:1], REDD, .008, 700); two(ru, lambda g: ring((HX * g, .222, -.010), .066, .027), 0)
    ba = layer("bolt_" + s, "cloth", B[1:2], GOLD, .006, 500)
    for z0 in (.012, .046): ba.add(cone((ONLY * (HX + .098), .070, z0 + .040), (ONLY * (HX + .076), .150, z0 - .012), .011, .009), 0)
    def solef(p, g=ONLY):
        q = p.copy(); q[:, 1] = .08; d = melt(egg((HX * 1.05 * g, .082, .125), (.114, .09, .161))(q), egg((HX * g, .08, -.012), (.094, .09, .098))(q), .05); return np.maximum(d, np.abs(p[:, 1] - .027) - .026)
    solef.box = (A(HX * ONLY - .15, 0, -.13), A(HX * ONLY + .15, .055, .30)); so = layer("sole_" + s, "cloth", B[1:], WHITE, .007, 1300); so.add(solef, 0)
    la = layer("lace_" + s, "cloth", B[1:2], WHITE, .006, 420)
    for y, z in ((.162, .118), (.184, .102), (.140, .142)): two(la, lambda g: cone(((HX - .030) * g, y, z), ((HX + .034) * g, y, z), .0085), 0)
ONLY = None
# ---- hands: three fingers and a thumb, hoof at the ends
def handc(p): x = np.abs(p[:, 0]); th = (p[:, 1] < AY - .012) & (p[:, 2] > .100); return mix(np.tile(FACE, (len(p), 1)), HOOF, np.where(th & (p[:, 2] > .100), (p[:, 2] - .112) * 160, (x - .718) * 160))
ha = layer("hands", "skin", [b + s for b in ("hand_", "fing_", "tips_", "thumb_", "index_", "index2_") for s in "lr"], handc, .0078, 5200)
two(ha, lambda g: cone((.50 * g, AY, 0), (.545 * g, AY, 0), .044, .052), 0); two(ha, lambda g: egg((.598 * g, AY, .002), (.078, .054, .086)), .02)
for z, L, k in ((.060, .060, .037), (0, .068, .039), (-.058, .055, .036)): two(ha, lambda g: cone((.640 * g, AY, z), (.700 * g, AY - .002, z * 1.06), k, k), .010); two(ha, lambda g: cone((.700 * g, AY - .002, z * 1.06), ((.700 + L) * g, AY - .005, z * 1.08), k, k * .95), .002)
two(ha, lambda g: cone((.572 * g, AY - .008, .058), (.636 * g, AY - .028, .122), .038, .037), .016)
ta = layer("tail", "hair", ["tail"], WOOL, .009, 700)
for q, k in (((0, .575, -.165), .040), ((0, .60, -.205), .046), ((.03, .625, -.215), .036), ((-.03, .62, -.22), .036), ((0, .650, -.225), .034)): ta.add(egg(q, (k, k, k)), .012)
HEADS = {"Head", "quiff", "brow_l", "brow_r", "ear_l", "ear_r"}; GROW, NECK = 1.42, A(0, .955, .005)
for k in HEADS: J[k] = (J[k][0], NECK + (J[k][1] - NECK) * GROW); END[k] = NECK + (END[k] - NECK) * GROW
def segs(p, bones):
    out = np.zeros((len(p), len(NAMES)))
    for b in bones:
        a, e = J[b][1], END[b]; d = e - a; k = np.clip((p - a) @ d / max(d @ d, 1e-9), 0, 1); r = np.linalg.norm(p - a - k[:, None] * d, axis=1); w = 1 / (r + .012) ** 5
        if b[-2:] in ("_l", "_r"): g = 1 if b.endswith("_l") else -1; w = w * np.clip(.5 + p[:, 0] * g / .03, 0, 1) if b.startswith(("clav", "spine")) else np.where(p[:, 0] * g > -.001, w, 0)
        out[:, NAMES.index(b)] = w
    return out / np.maximum(out.sum(1, keepdims=True), 1e-12)
if __name__ == "__main__":
    out, only = sys.argv[1], sys.argv[2:]; keep = dict(np.load(out, allow_pickle=True)) if only and os.path.exists(out) else {}
    for l in LAYERS:
        if only and not any(l.name.startswith(o) for o in only): continue
        v, f = l.mesh(); v, f = thin_out(v, f, l.tris * 2); v = np.asarray(v); f = np.asarray(f); n = l.slope(v); t = np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]]); f = f if (t * n[f[:, 0]]).sum() > 0 else f[:, ::-1]
        if l.kind == "eyes": c, r, R = l.eye; q = ((v - c) @ R) / r; col = np.stack([q[:, 0] * .5 + .5, q[:, 1] * .5 + .5, (q[:, 2] > 0) * 1.0], 1)
        else: col = l.col(v) if callable(l.col) else np.tile(l.col, (len(v), 1))
        if set(l.bones) & HEADS: v = NECK + (v - NECK) * GROW
        keep[l.name] = np.array({"kind": l.kind, "v": v.astype("f4"), "f": f, "n": n.astype("f4"), "c": np.clip(col, 0, 1).astype("f4"), "w": segs(v, l.bones).astype("f4"), "tris": l.tris}, dtype=object); keep[l.name].item().update({"eye": (NECK + (l.eye[0] - NECK) * GROW, l.eye[1] * GROW, l.eye[2])} if l.kind == "eyes" else {}); print(l.name, len(f), end="  ", flush=True)
    np.savez(out, **keep); print()
