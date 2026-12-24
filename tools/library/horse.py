# A riding horse with saddle and bridle, shaped from muscles and bones, 15.2
# hands. Stands at the origin, looks to +z here (the file turns it to -z).
#   python horse.py OUT.txt [bay|black|grey|chestnut]
import sys, json, zlib, base64, numpy as np
from scipy.spatial import cKDTree
from skimage.measure import marching_cubes
V = lambda *a: np.array(a, float)
BONES = ["body", "neck1", "neck2", "head", "tail1", "tail2"]; UP = [-1, 0, 1, 2, 0, 4]
AT = {"body": V(0, 1.10, -.05), "neck1": V(0, 1.20, .50), "neck2": V(0, 1.55, .80), "head": V(0, 1.80, 1.00), "tail1": V(0, 1.31, -.94), "tail2": V(0, 1.03, -1.10)}
for s, g in (("l", 1), ("r", -1)):
    for n, up, p in (("arm_", "body", V(.17 * g, .90, .36)), ("cannon_", "arm_", V(.155 * g, .50, .40)), ("hoof_", "cannon_", V(.155 * g, .185, .385)), ("thigh_", "body", V(.16 * g, 1.12, -.62)), ("shank_", "thigh_", V(.20 * g, .88, -.45)), ("hock_", "shank_", V(.155 * g, .54, -.80)), ("heel_", "hock_", V(.155 * g, .185, -.745))):
        AT[n + s] = p; BONES.append(n + s); UP.append(BONES.index(up if up == "body" else up + s))
P = []                                                   # a, b, ra, rb, narrow in x, bone, soft, colour
def part(a, b, ra, rb, bone, sx=1.0, k=.05, col="coat"): P.append((np.array(a, float), np.array(b, float), ra, rb, sx, bone, k, col))
def both(a, b, ra, rb, bone, sx=1.0, k=.05, col="coat"):
    for s, g in (("l", 1), ("r", -1)): m = lambda p: (p[0] * g, p[1], p[2]); part(m(a), m(b), ra, rb, bone if bone in BONES else bone + s, sx, k, col)
# trunk: ribs, belly, loin, croup, breast
part((0, 1.03, .32), (0, 1.075, -.42), .335, .295, "body", .84, .10); part((0, 1.10, -.45), (0, 1.13, -.70), .305, .285, "body", .93, .10); part((0, 1.36, .34), (0, 1.32, .02), .105, .07, "body", .75, .09); part((0, 1.06, .50), (0, 1.12, .60), .27, .20, "body", .88, .10); part((0, 1.33, -.45), (0, 1.27, -.86), .11, .085, "body", 1.0, .10)
both((.13, 1.24, .30), (.17, 1.02, .56), .13, .115, "body", .7, .07); both((.155, 1.10, -.66), (.19, .95, -.55), .205, .155, "thigh_", .78, .08); both((.13, 1.12, -.84), (.17, .84, -.70), .12, .075, "thigh_", .8, .07)
# neck deep and narrow, crest above, throat below
part((0, 1.19, .50), (0, 1.50, .76), .235, .160, "neck1", .58, .09); part((0, 1.50, .76), (0, 1.77, .97), .160, .112, "neck2", .60, .06); part((0, 1.42, .52), (0, 1.80, .87), .085, .05, "neck2", .60, .06)
# head: brow, cheek, nose, lips
part((0, 1.81, 1.03), (0, 1.60, 1.27), .098, .070, "head", .82, .05); part((0, 1.69, 1.05), (0, 1.62, 1.12), .105, .085, "head", .62, .04); part((0, 1.60, 1.27), (0, 1.475, 1.385), .064, .058, "head", .92, .04, "nose"); part((0, 1.455, 1.35), (0, 1.445, 1.37), .038, .034, "head", 1.0, .025, "nose"); both((.066, 1.772, 1.092), (.07, 1.755, 1.108), .024, .020, "head", 1, .02, "eye")
both((.045, 1.885, .995), (.070, 1.995, 1.005), .034, .007, "head", 1, .015); both((.042, 1.52, 1.375), (.046, 1.505, 1.385), .020, .014, "head", 1, .012, "nostril")
# legs: forearm, knee, cannon, sinew, fetlock, pastern, hoof
both((.165, .95, .38), (.157, .55, .40), .098, .050, "arm_", .85, .06); both((.155, .52, .402), (.155, .47, .402), .050, .044, "cannon_", .9, .03, "sock"); both((.155, .47, .405), (.155, .22, .398), .032, .029, "cannon_", .9, .03, "sock"); both((.155, .45, .378), (.155, .22, .366), .020, .020, "cannon_", .9, .03, "sock"); both((.155, .19, .378), (.155, .185, .39), .041, .039, "hoof_", .95, .025, "sock"); both((.155, .17, .395), (.155, .09, .435), .033, .038, "hoof_", 1, .02, "sock"); both((.155, .066, .446), (.155, .022, .462), .049, .066, "hoof_", 1, .008, "hoof")
both((.195, .92, -.50), (.165, .62, -.76), .125, .048, "shank_", .75, .06); both((.155, .60, -.82), (.155, .52, -.79), .036, .046, "hock_", .85, .03, "sock"); both((.155, .60, -.835), (.155, .575, -.85), .026, .022, "hock_", .8, .03, "sock"); both((.155, .52, -.79), (.155, .22, -.752), .036, .031, "hock_", .9, .03, "sock"); both((.155, .50, -.825), (.155, .22, -.782), .020, .021, "hock_", .9, .03, "sock"); both((.155, .19, -.755), (.155, .185, -.745), .042, .040, "heel_", .95, .025, "sock"); both((.155, .17, -.74), (.155, .09, -.700), .034, .039, "heel_", 1, .02, "sock"); both((.155, .066, -.687), (.155, .022, -.671), .049, .065, "heel_", 1, .008, "hoof")
# hair
crest = [V(0, 1.50, .40), V(0, 1.62, .55), V(0, 1.74, .68), V(0, 1.86, .80), V(0, 1.93, .92)]
for i in range(4):
    for j in range(3): u = (j + .5) / 3; c = crest[i] * (1 - u) + crest[i + 1] * u; part(c, c + V(-.085, -.13 - .05 * np.sin(i * 3 + j * 2), .045 + .02 * np.sin(j * 5 + i)), .040, .017, "neck1" if i < 2 else "neck2", 1, .035, "hair")
part((0, 1.93, .98), (.015, 1.80, 1.115), .030, .012, "head", 1, .02, "hair")
part((0, 1.31, -.93), (0, 1.10, -1.07), .042, .066, "tail1", 1, .03, "hair"); part((0, 1.10, -1.07), (0, .72, -1.13), .068, .062, "tail2", 1, .03, "hair"); part((0, .72, -1.13), (0, .44, -1.10), .062, .015, "tail2", 1, .03, "hair")
# tack
def dist(X, p):
    a, b, ra, rb, sx = p[:5]; x = X.copy(); m = (a[0] + b[0]) / 2; x[:, 0] = m + (x[:, 0] - m) / sx; ab = b - a; t = np.clip(((x - a) @ ab) / max(ab @ ab, 1e-9), 0, 1); return (np.linalg.norm(x - a - t[:, None] * ab, axis=1) - (ra + (rb - ra) * t)) * min(sx, 1)
def field(X, parts):
    d = np.full(len(X), 9.0); own = np.zeros(len(X), int); near = np.full(len(X), 9.0)
    for i, p in parts:
        e = dist(X, p); k = p[6]; w = np.maximum(k - np.abs(d - e), 0) / k; d = np.minimum(d, e) - w * w * k * .25; c = e < near; own[c] = i; near = np.minimum(near, e)
    return d, own
def skin(parts, h):
    lo = np.min([np.minimum(p[0], p[1]) - (max(p[2], p[3]) * max(1, p[4]) + .05) for _, p in parts], 0); hi = np.max([np.maximum(p[0], p[1]) + (max(p[2], p[3]) * max(1, p[4]) + .05) for _, p in parts], 0); n = np.ceil((hi - lo) / h).astype(int) + 1; G = np.stack(np.meshgrid(*[lo[i] + np.arange(n[i]) * h for i in range(3)], indexing="ij"), -1).reshape(-1, 3); d = np.empty(len(G))
    for i in range(0, len(G), 200000): d[i:i + 200000] = field(G[i:i + 200000], parts)[0]
    v, f, _, _ = marching_cubes(d.reshape(n), 0, spacing=(h,) * 3); return v + lo, f[:, ::-1]
def slim(v, f, want):                                    # fewer triangles where it is flat
    import bpy
    m = bpy.data.meshes.new("m"); m.from_pydata(v.tolist(), [], f.tolist()); o = bpy.data.objects.new("m", m); bpy.context.collection.objects.link(o); d = o.modifiers.new("d", "DECIMATE"); d.ratio = min(1, want / len(f)); d.use_symmetry = False; g = o.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh(); g.calc_loop_triangles(); return np.array([x.co[:] for x in g.vertices]), np.array([t.vertices[:] for t in g.loop_triangles])
def sheet(flesh, zs, turns, off, colour):                 # a cloth that lies on the horse: rows along it, round its back
    Z, A = np.meshgrid(zs, turns, indexing="ij"); z, a = Z.ravel(), np.radians(A.ravel()); o = np.stack([0 * z, 0 * z + 1.10, z], 1); d = np.stack([np.sin(a), np.cos(a), 0 * a], 1); lo, hi = np.full(len(z), .05), np.full(len(z), .75)
    for _ in range(18): m = (lo + hi) / 2; inside = field(o + d * m[:, None], flesh)[0] < 0; lo = np.where(inside, m, lo); hi = np.where(inside, hi, m)
    r = lo + off(z, np.degrees(a)); v = o + d * r[:, None]; c = np.array([colour(x, np.degrees(y)) for x, y in zip(z, a)]); k, l = Z.shape; q = np.arange(k * l).reshape(k, l); f = np.concatenate([np.stack([q[:-1, :-1], q[1:, :-1], q[1:, 1:]], -1).reshape(-1, 3), np.stack([q[:-1, :-1], q[1:, 1:], q[:-1, 1:]], -1).reshape(-1, 3)]); return v, f, c
def tack(flesh):
    blue, gold, hide, dark = rgb("2f3b5c"), rgb("a98f4e"), rgb("4a2a18"), rgb("2c1a10"); L = np.linspace; J = lambda *x: np.unique(np.concatenate(x).round(4)); out = []
    out.append(sheet(flesh, J(L(-.40, .235, 12), [-.385, -.372, .207, .220]), J(L(-88, 88, 25), [-86.5, -83, 83, 86.5]), lambda z, a: .014 + 0 * z, lambda z, a: gold if -.386 <= z <= -.371 or .206 <= z <= .221 or 82.9 <= abs(a) <= 86.6 else blue))
    for g in (1, -1): out.append(sheet(flesh, J(L(-.17, .19, 8)), L(18, 82, 12)[::g] * g, lambda z, a: .026 - .010 * (np.abs(a) > 80), lambda z, a: dark if z < -.165 or z > .185 or abs(a) > 78 else hide))
    def seat(z, a): u = np.abs(a) / 34; rise = .050 + .055 * np.exp(-((z + .275) / .055) ** 2) + .060 * np.exp(-((z - .165) / .042) ** 2) * np.exp(-(a / 16) ** 2) + .018 * np.exp(-((z - .13) / .07) ** 2); return np.where((u > .97) | (z < -.318) | (z > .208), .012, .026 + rise * np.sqrt(np.clip(1 - u ** 4, 0, 1)))
    out.append(sheet(flesh, J(L(-.32, .21, 22)), L(-34, 34, 17), seat, lambda z, a: hide * (1.0 if abs(a) < 26 else .75)))
    out.append(sheet(flesh, L(.06, .14, 3), J(L(80, 280, 17)), lambda z, a: .012 + 0 * z, lambda z, a: dark)); out.append(sheet(flesh, L(.52, .555, 2), J(L(60, 175, 10)), lambda z, a: .010 + 0 * z, lambda z, a: dark)) if 0 else None
    return out
COATS = {"bay": dict(coat="6b3a1e", sock="241812", nose="2b1c16", hair="17110f", hoof="3a332c"), "black": dict(coat="201d1f", sock="1a181a", nose="191719", hair="100f11", hoof="2c2927"), "grey": dict(coat="a3a4a6", sock="6e6f73", nose="4d4a4c", hair="d2d0cb", hoof="55504a"), "chestnut": dict(coat="8a4a22", sock="e4ddd2", nose="5a3420", hair="a8662f", hoof="6d6154")}
def rgb(h): return np.array([int(h[i:i + 2], 16) for i in (0, 2, 4)], float) / 255
def build(coat):
    C = dict(COATS[coat], eye="0c0a0a", nostril="120c0c", leather="4a2c1a"); vs, fs, cs, bs, ws = [], [], [], [], []; at = 0; ALL = list(enumerate(P))
    flesh = [(i, p) for i, p in ALL if p[7] not in ("hair", "leather")]; hair = [(i, p) for i, p in ALL if p[7] == "hair"]
    for parts, h, want in ((flesh, .0165, 9000), (hair, .013, 2200)):
        v, f = skin(parts, h); v, f = slim(v, f, want); v[:, 1] = np.maximum(v[:, 1], 0); d, own = field(v, parts); col = np.array([rgb(C[P[i][7]]) for i in own])
        # weights: by how near each bone's own muscles are
        D = np.full((len(v), len(BONES)), 9.0)
        for i, p in parts: b = BONES.index(p[5]); D[:, b] = np.minimum(D[:, b], dist(v, p))
        side = np.sign(v[:, 0])
        for j, b in enumerate(BONES):
            if b.endswith(("_l", "_r")): D[side * (1 if b.endswith("_l") else -1) < 0, j] = 9
        wide = .055; W = np.exp(-np.maximum(D - D.min(1, keepdims=True), 0) / wide * 2.2); W[W < .06] = 0; k = np.argsort(-W, 1)[:, :4]; w = np.take_along_axis(W, k, 1); w /= w.sum(1, keepdims=True)
        n = np.random.default_rng(3).normal(size=len(v)) * .012; e = np.stack([field(v + np.eye(3)[a] * .004, parts)[0] - field(v - np.eye(3)[a] * .004, parts)[0] for a in range(3)], 1); N = e / np.linalg.norm(e, axis=1, keepdims=True)
        if parts is flesh:                               # darker below and in the folds, lighter over the muscle; blanket, girth, bridle painted on
            shade = 1 + .16 * np.clip(N[:, 1], -1, 1) + n; soot = np.clip((.62 - v[:, 1]) / .25, 0, 1)[:, None]; leg = np.isin(own, [i for i, p in flesh if p[5][:3] in ("arm", "sha", "can", "hoc")]); base = rgb(C["coat"]); s = rgb(C["sock"]); mix = np.where(leg[:, None], soot, 0); col = np.where((col == base).all(1)[:, None], base * (1 - mix) + s * mix, col); col = col * shade[:, None]
            H = np.isin(own, [i for i, p in flesh if p[5] == "head" and p[7] in ("coat", "nose")]); ax = V(0, -.21, .24) / np.linalg.norm(V(0, -.21, .24)); u = (v - V(0, 1.81, 1.03)) @ ax; y = v[:, 1]; strap = H & ((np.abs(u - .335) < .013) | (np.abs(u - .02) < .013) & (y > 1.60)); x = v[:, 0]; y = v[:, 1]; cheek = H & (np.abs((v - V(0, 1.81, 1.03)) @ np.cross(ax, V(1, 0, 0)) - .012) < .011) & (u > 0) & (u < .45) & (np.abs(x) > .035); col[strap | cheek] = rgb("2e1a10"); v = v + N * np.where(strap | cheek, .006, 0)[:, None]
        else: col = col * (1 + .16 * np.sin(v[:, 0] * 160 + v[:, 2] * 90 + v[:, 1] * 25) * (parts is hair) + .12 * N[:, 1] + n)[:, None]
        vs.append(v); fs.append(f + at); cs.append(np.clip(col, 0, 1)); bs.append(k); ws.append(w); at += len(v)
    for v, f, c in tack(flesh): n = len(v); vs.append(v); fs.append(f + at); cs.append(c); bs.append(np.zeros((n, 4), int)); ws.append(np.tile([1., 0, 0, 0], (n, 1))); at += n
    return np.concatenate(vs), np.concatenate(fs), np.concatenate(cs), np.concatenate(bs), np.concatenate(ws)
if __name__ == "__main__":
    out = {"bones": BONES, "up": UP, "at": [(AT[b] * [-1, 1, -1]).round(4).tolist() for b in BONES], "coats": {}}; body = []
    for i, coat in enumerate(sys.argv[2:] or ["bay"]):
        v, f, c, b, w = build(coat)
        if i == 0: body = [(v * [-1, 1, -1]).astype("<f4").tobytes(), f.astype("<i4").tobytes(), b.astype("<i4").tobytes(), w.astype("<f4").tobytes()]; out["n"], out["m"] = len(v), len(f)
        out["coats"][coat] = base64.b64encode(zlib.compress((c * 255).astype("u1").tobytes(), 9)).decode()
    raw = b"".join(body); out["size"] = len(raw); open(sys.argv[1], "w").write(json.dumps(out, separators=(",", ":")) + "\n" + base64.b64encode(zlib.compress(raw, 9)).decode() + "\n"); print(out["n"], "points", out["m"], "triangles")
