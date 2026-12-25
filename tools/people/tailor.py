# People from public-domain parts (MakeHuman, CC0): body, skin, clothes, hair and
# shoes, fitted to one another, on the library's own 22 bones plus real fingers.
#   ASSETS=.../assets [GOWN=gown.npz] tailor.py CAST.py OUT_DIR [name ...]
# CAST.py holds CAST = {name: {...}}, see games/lantern (tools/lantern/cast.py).
# OUT_DIR gets NAME.txt for everybody and the pictures they need.
import sys, os, json, base64, zlib, runpy, numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)) + "/../hoops")
import human as H, cloth as C, packfile as pack
from scipy.spatial import cKDTree
from scipy import ndimage as ND
from PIL import Image
from mathutils.bvhtree import BVHTree
from mathutils import Vector
A = os.environ["ASSETS"].rstrip("/") + "/"; NB = 13380
# ---- bones: name -> (parent, joint, what it stands for)
B = {"pelvis": (None, "root", ["root", "spine05", "pelvis.L", "pelvis.R"]), "spine_01": ("pelvis", "spine04", ["spine04"]), "spine_02": ("spine_01", "spine03", ["spine03"]), "spine_03": ("spine_02", "spine02", ["spine02", "spine01", "breast.L", "breast.R"]),
     "neck_01": ("spine_03", "neck01", ["neck01", "neck02", "neck03"]), "Head": ("neck_01", "head", ["head"])}
for s, t in (("l", ".L"), ("r", ".R")):
    def add(n, par, at, takes): B[f"{n}_{s}"] = (par if par in B else f"{par}_{s}", at + t, [k + t for k in takes])
    add("clavicle", "spine_03", "clavicle", ["clavicle", "shoulder01"]); add("upperarm", "clavicle", "upperarm01", ["upperarm01", "upperarm02"]); add("lowerarm", "upperarm", "lowerarm01", ["lowerarm01"]); add("lowtwist", "lowerarm", "lowerarm02", ["lowerarm02"])
    add("hand", "lowerarm", "wrist", ["wrist"] + [f"metacarpal{k}" for k in "1234"])
    for f in "12345":
        for j, p in ((1, "hand"), (2, f"f{f}1"), (3, f"f{f}2")): add(f"f{f}{j}", p, f"finger{f}-{j}", [f"finger{f}-{j}"])
    add("thigh", "pelvis", "upperleg01", ["upperleg01", "upperleg02"]); add("calf", "thigh", "lowerleg01", ["lowerleg01", "lowerleg02"]); add("foot", "calf", "foot", ["foot"]); add("ball", "foot", "toe2-1", [f"toe{k}-{j}" for k in "12345" for j in "123"])
H.BONES = B; H.NAMES = NAMES = list(B); H.OWNER = {q: NAMES.index(k) for k, v in B.items() for q in v[2]}
WB = H.weights()
def shape(look):                                   # young and old mixed
    old = look.get("old", 0.0); P = H.shape(look)
    if old:
        for e, w in look["eth"].items():
            for kind, k in (("old", old), ("young", -old)): i, d = H.target(f"macrodetails/{e}-{look.get('sex', 'male')}-{kind}"); P[i] += d * w * k * look["tall"] / 17.0
    return P
def quads_to(quads, uvs):
    key, V, T, F = {}, [], [], []
    for f in quads:
        ids = []
        for c in f:
            if c not in key: key[c] = len(V); V.append(c[0]); T.append(uvs[c[1]])
            ids.append(key[c])
        for j in range(1, len(ids) - 1): F.append([ids[0], ids[j], ids[j + 1]])
    return np.array(V), np.array(T), np.array(F)
def proxy(name, P):
    m, a = pack.read(A + "proxies/" + name + ".pack"); n = m["vertexCount"]; r = a["refs"].reshape(n, 3).astype(int); w = a["weights"].reshape(n, 3); o = a["offsets"].reshape(n, 3)
    s = np.array([abs(P[i][k] - P[j][k]) / size for k, (i, j, size) in enumerate(m["scale"])]); X = (P[r] * w[..., None]).sum(1) + o * s
    uv = a["uvs"].reshape(-1, 2); q = []; k = 0
    for c in map(int, a["faceSizes"]): q.append([(int(a["faceVerts"][j]), int(a["faceUVs"][j])) for j in range(k, k + c)]); k += c
    v, t, f = quads_to(q, uv); W = np.einsum("nk,nkd->nd", np.abs(w), WB[r]); W /= np.maximum(W.sum(1, keepdims=True), 1e-9); return X, v, t, f, W, a["deleteVerts"], m
def shade(V, N, tree, rays=26, far=.32):
    rng = np.random.default_rng(3); d = rng.normal(size=(rays, 3)); d /= np.linalg.norm(d, axis=1, keepdims=True); out = np.zeros(len(V))
    for i, (p, n) in enumerate(zip(V, N)):
        e = d + n * 1.02; e /= np.linalg.norm(e, axis=1, keepdims=True); o = Vector(p + n * .005); hit = 0.
        for q in e:
            r = tree.ray_cast(o, Vector(q), far)
            if r[0] is not None: hit += 1 - r[3] / far
        out[i] = 1 - hit / rays
    return out
class Sheet:
    def __init__(s): s.b = []; s.at = 0
    def put(s, a): a = np.ascontiguousarray(a); r = [s.at, a.size]; s.b.append(a.tobytes()); s.at += a.nbytes; return r
def oct_(N): return np.round(N * 127).astype(np.int8)
def surface(sh, V, N, uv, F, W, col):
    F = F[(F[:, 0] != F[:, 1]) & (F[:, 1] != F[:, 2]) & (F[:, 0] != F[:, 2])]; lo, hi = V.min(0), V.max(0); i = np.argsort(-W, 1)[:, :4]; w = np.take_along_axis(W, i, 1); w = w / w.sum(1, keepdims=True); big = len(V) > 65535; assert not big
    return {"n": len(V), "lo": lo.round(5).tolist(), "hi": hi.round(5).tolist(), "p": sh.put(np.round((V - lo) / (hi - lo + 1e-9) * 65535).astype(np.uint16)), "nn": sh.put(oct_(N)), "uv": sh.put(np.round(np.clip(uv, -1.9, 1.9) * 16384).astype(np.int16)),
            "f": sh.put(F[:, ::-1].astype(np.uint16)), "b": sh.put(i.astype(np.uint8)), "w": sh.put(np.round(w * 65535).astype(np.uint16)), "c": sh.put(np.round(np.clip(col, 0, 1) * 255).astype(np.uint8))}
def border(V, F): return V[np.unique(C.border(F))]
# ---- the draped gown, carried over to this body
GOWN = np.load(os.environ["GOWN"]) if os.environ.get("GOWN") else None
def gown(P, BF, look):
    g = GOWN; ref = g["P"][:NB]; N = C.normals(P, BF); D = P[:NB] - ref; T = cKDTree(ref); out = []
    def near(q): d, i = T.query(q, k=8); w = 1 / (d + .012) ** 2; return i, w / w.sum(1, keepdims=True)
    def spread(q, F, val, n):
        i, w = near(q); X = np.einsum("nk,nkd->nd", w, val[i]); R = C.ring(len(q), F)
        for _ in range(n): X = X * .4 + (R @ X) * .6
        return X
    J = dict(zip(NAMES, H.joints(P))); waist = J["spine_01"][1] + .035; t = cKDTree(P[:NB])
    for part, v, f, r in (("legs", g["sV"], g["sF"], g["sR"]), ("coat", g["jV"], g["jF"], g["jR"])):
        K = v + spread(r, f, D, 10); W = spread(r, f, WB[:NB], 8)
        if part == "coat":                         # a sash holds it in at the waist
            m = np.abs(K[:, 0]) < .24; c = np.array([0, J["spine_01"][2]]); q = K[:, [0, 2]] - c; R = np.linalg.norm(q, axis=1); pull = np.exp(-((K[:, 1] - waist) / .045) ** 2) * m; K[:, [0, 2]] = c + q * (1 - .13 * pull)[:, None]
            for s in "lr": a = W[:, NAMES.index("thigh_" + s)]; W[:, NAMES.index("pelvis")] += a * .45; W[:, NAMES.index("thigh_" + s)] = a * .55
        for _ in range(4): d, i = t.query(K); dep = ((K - P[i]) * N[i]).sum(1); K += N[i] * np.where(d < .06, np.maximum(.007 - dep, 0), 0)[:, None]
        e = cKDTree(border(v, f)).query(v)[0]; out.append((part, K, f, W / W.sum(1, keepdims=True), e))
    V, F, W, E = [], [], [], []; at = 0
    for part, K, f, w, e in out: V.append(K); F.append(f + at); W.append(w); at += len(K); E.append(np.stack([np.clip(e / .05, 0, 1), np.full(len(K), 1. if part == "legs" else 0.)], 1))
    coat = out[1]
    def bits(q, f, kind):                          # small things on the cloth: they move with the cloth under them
        nonlocal at
        i = cKDTree(coat[1]).query(q)[1]; V.append(q); F.append(f + at); W.append(coat[3][i]); at += len(q); E.append(np.tile([1., kind], (len(q), 1)))
    def tube(path, r, n=8, flat=1.0):
        path = np.array(path); a = np.linspace(0, 2 * np.pi, n, endpoint=False); q = []; T_ = np.gradient(path, axis=0); T_ /= np.linalg.norm(T_, axis=1, keepdims=True)
        for p, d in zip(path, T_): x = np.cross(d, [0, 0, 1.]); x = x / max(np.linalg.norm(x), 1e-6); y = np.cross(x, d); q.append(p + np.outer(np.cos(a), x) * r + np.outer(np.sin(a), y) * r * flat)
        m = len(path); f = [[i * n + j, i * n + (j + 1) % n, (i + 1) * n + (j + 1) % n] for i in range(m - 1) for j in range(n)] + [[i * n + j, (i + 1) * n + (j + 1) % n, (i + 1) * n + j] for i in range(m - 1) for j in range(n)]; return np.concatenate(q), np.array(f)[:, ::-1]
    front = coat[1][(np.abs(coat[1][:, 0]) < .055) & (coat[1][:, 2] > J["spine_02"][2])]
    def skin_(x, y): i = cKDTree(front[:, :2]).query([x, y], k=4)[1]; return front[i, 2].max() + .003
    hi = J["neck_01"][1] - .035
    for y in np.linspace(waist + .06, hi, 6): bits(*tube([[x, y + .0025 * np.sin(x * 160), skin_(x, y) + .001] for x in np.linspace(-.036, .036, 9)], .0032), 2.0 / 4); bits(*tube([[0, y + k, skin_(0, y) + .006] for k in np.linspace(-.006, .006, 5)], .0062), 2.0 / 4)
    c = np.array([0, J["spine_01"][2]]); a = np.linspace(0, 2 * np.pi, 48, endpoint=False); band = coat[1][np.abs(coat[1][:, 1] - waist) < .03]; band = band[np.abs(band[:, 0]) < .24][:, [0, 2]] - c; rr = np.array([max((band @ [np.cos(k), np.sin(k)]).max(), .08) for k in a])
    rr = np.array([min(rr[j] / max(np.cos(a[j] - k), 1e-3) for j in range(48) if np.cos(a[j] - k) > .3) for k in a]); rows = []
    for dy, dr in ((-.030, .000), (-.028, .007), (-.010, .010), (0, .007), (.012, .010), (.028, .007), (.030, .000)): R = rr + dr + .0015 * np.sin(a * 9 + dy * 70); rows.append(np.stack([np.cos(a) * R, np.full(48, waist + dy + .004 * np.sin(a)), c[1] + np.sin(a) * R], 1))
    q = np.concatenate(rows); f = np.array([k for i in range(6) for j in range(48) for k in ([i * 48 + j, (i + 1) * 48 + j, (i + 1) * 48 + (j + 1) % 48], [i * 48 + j, (i + 1) * 48 + (j + 1) % 48, i * 48 + (j + 1) % 48])]); bits(q, f, 3.0 / 4)
    k = np.array([.085, waist, skin_(.05, waist) - .004])
    for dx, L in ((-.010, .20), (.018, .26)): path = [k + [dx * t_ * 2 + .006 * np.sin(t_ * 5), -L * t_, .012 - .012 * t_ + .004 * np.sin(t_ * 7 + dx * 90)] for t_ in np.linspace(0, 1, 9)]; bits(*tube(path, .014, 8, .35), 3.0 / 4)
    bits(*tube([k + [x, .002, .014] for x in (-.018, -.010, 0, .010, .018)], .013, 8, .9), 3.0 / 4)
    V = np.concatenate(V); F = np.concatenate(F); return V, F, np.concatenate(W), np.concatenate(E), out
# ---- pictures
def region_paint(im, spec):                        # [[x0, y0, x1, y1] in 0..1, "rrggbb" or None, strength]: a cloth of another colour, its creases kept, prints gone
    a = np.asarray(im.convert("RGB")).astype(float) / 255; n = a.shape[0]
    for (x0, y0, x1, y1), col, *more in spec:
        s = (slice(int(y0 * n), int(y1 * n)), slice(int(x0 * n), int(x1 * n))); p = a[s]; L = p.mean(2); calm = ND.median_filter(L, 31); fold = ND.gaussian_filter(np.clip(L / np.maximum(calm, .02), .8, 1.2), .8); far = np.abs(p - np.median(p.reshape(-1, 3), 0)).sum(2)
        if col: c = np.array([int(col[i:i + 2], 16) for i in (0, 2, 4)]) / 255; k = more[0] if more else 1.0; big = ND.gaussian_filter(L, 6); big = big / max(np.median(big), .02); q = c * (fold * np.clip(1 + (big - 1) * .5, .7, 1.25) if k >= 1 else (L / max(np.median(L), .02)) ** .9)[..., None]; a[s] = q
    rng = np.random.default_rng(1); a *= 1 + .05 * (ND.gaussian_filter(rng.normal(size=a.shape[:2]), .7))[..., None]; return Image.fromarray((np.clip(a, 0, 1) * 255).astype(np.uint8))
def find(name):
    for d in ("web/textures/", "textures/"):
        for e in (".jpg", ".png"):
            if os.path.exists(A + d + name + e): return A + d + name + e
    raise SystemExit("no picture " + name)
def picture(out, name, src, size, spec=None, q=86):
    p = f"{out}/{name}.jpg"; im = Image.open(find(src)).convert("RGB")
    if spec: im = region_paint(im.resize((1024, 1024)), spec)
    im.resize((size, size), Image.LANCZOS).save(p, quality=q); return name
def strands(out, name, src, size):                 # hair: how light, and where there is any
    im = np.asarray(Image.open(find(src)).convert("RGBA").resize((size, size), Image.LANCZOS)).astype(float); L = im[..., :3].mean(2); al = im[..., 3]; L = np.clip((L - np.percentile(L[al > 128], 3)) / max(np.ptp(np.percentile(L[al > 128], [3, 97])), 1) * 255, 0, 255); Image.fromarray(np.stack([L, al, L], -1).astype(np.uint8)).save(f"{out}/{name}.jpg", quality=88); return name
def make(who, k, out):
    look = {"sex": "male", "ideal": .6, **k}; P = shape(look); BF = C.tris(H.body_faces()); N = C.normals(P, BF); sh = Sheet(); parts = []; hide = np.zeros(NB, bool); J = H.joints(P); solid = [(P, BF)]; todo = []
    if k["wear"] == "gown":
        V, F, W, E, cl = gown(P, BF, look); q = np.concatenate([c[1] for c in cl]); d = cKDTree(q).query(P[:NB])[0]; b = np.concatenate([border(c[1], c[2]) for c in cl]); e = cKDTree(b).query(P[:NB])[0]; hide |= (d < .055) & (e > .045) & (P[:NB, 1] < J[4][1] - .01); uv = np.stack([V[:, 0] * np.where(V[:, 2] > J[1][2], 1, -1), V[:, 1]], 1); w = J[NAMES.index("spine_01")][1] + .035
        hide |= (np.abs(P[:NB, 1] - w) < .12) & (np.abs(P[:NB, 0]) < .25); todo.append(("gown", V, uv, F, W, E, None, None)); solid.append((V, F))
    else:
        for o in k["wear"].split("+"): X, v, t, f, W, dele, m = proxy("outfit_" + o, P); hide[dele[dele < NB]] = True; todo.append(("cloth", X[v], t * [1, -1] + [0, 1], f, W[v], None, o, (X, v))); solid.append((X[v], f))
    if k.get("shoes"): X, v, t, f, W, dele, m = proxy("shoes_shoes" + k["shoes"], P); hide[dele[dele < NB]] = True; todo.append(("shoes", X[v], t * [1, -1] + [0, 1], f, W[v], None, "shoes" + k["shoes"], (X, v))); solid.append((X[v], f))
    if k.get("hat"): X, v, t, f, W, dele, m = proxy("hat_" + k["hat"], P); todo.append(("hat", X[v], t * [1, -1] + [0, 1], f, np.eye(len(NAMES))[[NAMES.index("Head")] * len(v)], None, k["hat"], (X, v)))
    quads = [f for f in H.body_faces() if not all(hide[c[0]] for c in f)]; bv, bt, bf = quads_to(quads, H.UV); at = 0; vs, fs = [], []
    for v, f in solid: vs.append(v); fs.append(f + at); at += len(v)
    tree = BVHTree.FromPolygons([Vector(p) for p in np.vstack(vs)], [tuple(map(int, f)) for f in np.vstack(fs)]); solidN = N
    y = P[bv][:, 1]; lip = H.joint(P, "oris05", "tail"); up = H.joint(P, "oris01", "tail"); mid = (lip + up) / 2; ear = H.joint(P, "jaw"); p = P[bv]; zf = P[:NB][P[:NB, 1] > mid[1], 2].max(); dp = (p[:, 2] - ear[2]) / (zf - ear[2]); top = mid[1] + .017 + (1 - np.clip(dp * 1.25, 0, 1)) * .05; low = mid[1] - .062
    beard = C.smooth(-.004, .006, top - y) * C.smooth(-.012, .012, y - low) * C.smooth(-.06, .02, dp) * (y > J[4][1] + .03) * C.smooth(.8, 1.3, (p[:, 0] / .027) ** 2 + ((y - mid[1]) / .0105) ** 2); crown = P[:NB, 1].max(); scalp = C.smooth(crown - .115, crown - .085, y + .05 * np.clip(-dp, 0, 1) - .035 * np.clip(dp, 0, 1.2))
    ao = shade(p, N[bv], tree); parts.append(("skin", surface(sh, p, N[bv], bt * [1, -1] + [0, 1], bf, WB[bv], np.stack([ao, beard, scalp, np.zeros(len(bv))], 1)), {"tex": k["skin"]}))
    for kind, V, uv, F, W, E, tex, raw in todo:
        if raw: X, v = raw; n = C.normals(X, v[F])[v]
        else: n = C.normals(V, F)
        a = shade(V, n, tree, 18); col = np.stack([a, E[:, 0], E[:, 1], np.ones(len(V))], 1) if E is not None else np.stack([a] * 4, 1); parts.append((kind, surface(sh, V, n, uv, F, W, col), {"tex": k.get("pics", {}).get(tex, tex)} if tex else {}))
    head = np.eye(len(NAMES))[NAMES.index("Head")]
    for kind, name in (("eyes", "eyes_low-poly"), ("brows", "eyebrows_" + k.get("brows", "eyebrow001"))):
        X, v, t, f, W, _, _ = proxy(name, P); parts.append((kind, surface(sh, X[v], C.normals(X, v[f])[v], t * [1, -1] + [0, 1], f, np.tile(head, (len(v), 1)), np.ones((len(v), 4))), {}))
    if k.get("hair"): X, v, t, f, W, _, m = proxy("hair_" + k["hair"], P); n = C.normals(X, v[f])[v]; parts.append(("hair", surface(sh, X[v], n, t * [1, -1] + [0, 1], f, W[v], np.stack([shade(X[v], n, tree, 14)] * 4, 1)), {"tex": k["hair"]}))
    data = b"".join(sh.b); sole = min(p_["lo"][1] for _, p_, _ in parts); tips = {f"f{f}3_{s}": H.joint(P, f"finger{f}-3.{t}", "tail").round(4).tolist() for f in "12345" for s, t in (("l", "L"), ("r", "R"))}
    head_ = {"bones": [[n, NAMES.index(B[n][0]) if B[n][0] else -1] for n in NAMES], "joints": J.round(5).tolist(), "tips": tips, "ground": round(float(sole), 4), "tall": k["tall"], "look": {a: k[a] for a in ("tone", "beard", "dye", "stubble", "eyes", "grey", "scalp", "tint") if a in k}, "parts": [{"kind": a, **b, **c} for a, b, c in parts]}
    open(f"{out}/{who}.txt", "w").write(json.dumps(head_, separators=(",", ":")) + "\n" + str(len(data)) + "\n" + base64.b64encode(zlib.compress(data, 9)).decode() + "\n"); tr = sum(p_["f"][1] // 3 for _, p_, _ in parts); print(who, tr, "triangles", os.path.getsize(f"{out}/{who}.txt") // 1024, "KB")
def shoe(out, name, src, upper, accent, sole):    # our own shoe, painted by tools/hoops/textures.py: shade, accent, sole
    a = np.asarray(Image.open(src).convert("RGB")).astype(float) / 255; c = [np.array([int(q[i:i + 2], 16) for i in (0, 2, 4)]) / 255 for q in (upper, accent, sole)]; q = c[0] * (1 - a[..., 1:2]) + c[1] * a[..., 1:2]; q = q * (1 - a[..., 2:3]) + c[2] * a[..., 2:3]; Image.fromarray((np.clip(q * (a[..., :1] * 1.15), 0, 1) * 255).astype(np.uint8)).save(f"{out}/{name}.jpg", quality=88)
def one(a): make(*a)
if __name__ == "__main__":
    from concurrent.futures import ProcessPoolExecutor
    m = runpy.run_path(sys.argv[1]); cast = m["CAST"]; out = sys.argv[2].rstrip("/"); os.makedirs(out, exist_ok=True); only = sys.argv[3:]; cast = {a: b for a, b in cast.items() if not only or a in only}
    for n, src, *c in m.get("SHOES", []): shoe(out, n, os.path.dirname(os.path.abspath(__file__)) + "/../../" + src, *c)
    for d in m["PICTURES"]: kind, name, src, size, *rest = d; (strands(out, name, src, size) if kind == "hair" else picture(out, name, src, size, *(rest or [None])))
    with ProcessPoolExecutor(2) as ex: list(ex.map(one, [(a, b, out) for a, b in cast.items()]))
