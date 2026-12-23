# Puts the players together: body, kit, shoes, hair, eyes, skin weights, textures.
# assemble.py CLOTH.npz PACKS_DIR(assets of the CC0 MakeHuman conversion) OUT_DIR
import sys, os, json, base64, zlib, numpy as np
from scipy.spatial import cKDTree
from PIL import Image, ImageDraw, ImageFilter
import human as H, cloth as C, packfile as pack
from players import PLAYERS
CL = np.load(sys.argv[1]); A = sys.argv[2].rstrip("/") + "/"; OUT = sys.argv[3].rstrip("/") + "/"; os.makedirs(OUT, exist_ok=True)
REF, BF = CL["P"], CL["F"]
NB = 13380                                   # the body's own vertices
WB = H.weights()

def near(points, k=8, soft=0.012):
    d, i = cKDTree(REF[:NB]).query(points, k=k); w = 1 / (d + soft) ** 2; return i, w / w.sum(1, keepdims=True)
def spread(points, F, values, turns):
    i, w = near(points); X = np.einsum("nk,nkd->nd", w, values[i]); R = C.ring(len(points), F)
    for _ in range(turns): X = X * 0.4 + (R @ X) * 0.6
    return X
def four(W):
    i = np.argsort(-W, 1)[:, :4]; w = np.take_along_axis(W, i, 1); return i.astype(np.uint8), w / w.sum(1, keepdims=True)

# ---- occlusion, once, on the reference
from mathutils.bvhtree import BVHTree
from mathutils import Vector
def ao(V, N, tree, rays=40, far=0.35):
    rng = np.random.default_rng(3); d = rng.normal(size=(rays, 3)); d /= np.linalg.norm(d, axis=1, keepdims=True); out = np.zeros(len(V))
    for i, (p, n) in enumerate(zip(V, N)):
        e = d + n * 1.02; e /= np.linalg.norm(e, axis=1, keepdims=True); o = Vector(p + n * 0.004); hit = 0.0
        for q in e:
            r = tree.ray_cast(o, Vector(q), far)
            if r[0] is not None: hit += 1 - r[3] / far
        out[i] = 1 - hit / rays
    return np.clip(out, 0, 1)

def corners(quads):       # split at texture seams: returns (vertex, uv) list and triangles
    key, V, T, F = {}, [], [], []
    for f in quads:
        ids = []
        for c in f:
            if c not in key: key[c] = len(V); V.append(c[0]); T.append(H.UV[c[1]])
            ids.append(key[c])
        F.append(ids[:3])
        if len(ids) == 4: F.append([ids[0], ids[2], ids[3]])
    return np.array(V), np.array(T), np.array(F)

def fit(proxy, P):
    m, a = pack.read(A + "proxies/" + proxy + ".pack"); n = m["vertexCount"]; r = a["refs"].reshape(n, 3).astype(int); w = a["weights"].reshape(n, 3); o = a["offsets"].reshape(n, 3)
    s = np.array([abs(P[i][k] - P[j][k]) / size for k, (i, j, size) in enumerate(m["scale"])])
    return (P[r] * w[..., None]).sum(1) + o * s, m, a
def proxy_mesh(proxy):    # topology with split seams
    m, a = pack.read(A + "proxies/" + proxy + ".pack"); uv = a["uvs"].reshape(-1, 2); key, V, T, F = {}, [], [], []; k = 0
    for n in map(int, a["faceSizes"]):
        ids = []
        for j in range(k, k + n):
            c = (int(a["faceVerts"][j]), int(a["faceUVs"][j]))
            if c not in key: key[c] = len(V); V.append(c[0]); T.append(uv[c[1]])
            ids.append(key[c])
        k += n
        for j in range(1, len(ids) - 1): F.append([ids[0], ids[j], ids[j + 1]])
    return np.array(V), np.array(T), np.array(F), m, a
def proxy_weights(a, n): 
    r = a["refs"].reshape(n, 3).astype(int); w = np.abs(a["weights"].reshape(n, 3)); W = np.einsum("nk,nkd->nd", w, WB[r]); return W / np.maximum(W.sum(1, keepdims=True), 1e-9)

# ---- what clothes cover
def border_points(V, F): return V[np.unique(C.border(F))]
def covered():
    out = np.zeros(NB, bool)
    for R, F, keep in ((CL["jR"], CL["jF"], 0.040), (CL["sR"], CL["sF"], 0.0)):
        pass
    jd = cKDTree(CL["jV"]).query(REF[:NB])[0]; jb = cKDTree(border_points(CL["jV"], CL["jF"])).query(REF[:NB])[0]
    J = dict(zip(H.NAMES, H.joints(REF)))
    x, y = np.abs(REF[:NB, 0]), REF[:NB, 1]
    out |= (jd < 0.05) & (jb > 0.062) & (y < J["neck"][1] - 0.02) & (x < J["armL"][0] + 0.03)
    out |= (y < J["hips"][1] + 0.10) & (y > J["shinL"][1] + 0.145) & (x < 0.36)
    return out
COVER = covered()
SHOE = "shoes_shoes05"
feet = np.zeros(NB, bool); feet[[v for v in pack.read(A + "proxies/" + SHOE + ".pack")[1]["deleteVerts"] if v < NB]] = True

shared = {}; blobs = []
def put(a):
    a = np.ascontiguousarray(a); at = sum(map(len, blobs)); blobs.append(a.tobytes()); return [at, a.size, a.dtype.name]
def tris_ok(F): return F[(F[:, 0] != F[:, 1]) & (F[:, 1] != F[:, 2]) & (F[:, 0] != F[:, 2])]

quads = [f for f in H.body_faces() if not (all(COVER[c[0]] for c in f) or all(feet[c[0]] for c in f))]
bv, buv, bf = corners(quads)
print("body", len(bv), len(bf))
kitF = np.vstack([CL["jF"], CL["sF"] + len(CL["jV"])]); kitV = np.vstack([CL["jV"], CL["sV"]]); kitR = np.vstack([CL["jR"], CL["sR"]]); nj = len(CL["jV"])
tree = BVHTree.FromPolygons([Vector(p) for p in np.vstack([REF[:NB], kitV])], [tuple(map(int, f)) for f in np.vstack([BF, kitF + NB])])
Nref = C.normals(REF, BF); Nkit = C.normals(kitV, kitF)
aoB = ao(REF[bv], Nref[bv], tree); aoK = ao(kitV, Nkit, tree)

# kit weights: arms pull the shirt only a little, thighs carry the shorts
def kit_weights():
    W = np.vstack([spread(CL["jR"], CL["jF"], WB[:NB], 14), spread(CL["sR"], CL["sF"], WB[:NB], 12)]); n = H.NAMES.index
    j = np.arange(len(W)) < nj
    for s in "LR":
        a = W[:, n("arm" + s)] + W[:, n("armt" + s)]; take = np.where(j, 0.55, 0) * a
        W[:, n("clav" + s)] += take; W[:, n("arm" + s)] = a - take; W[:, n("armt" + s)] = 0
        t = W[:, n("thigh" + s)] + W[:, n("shin" + s)]; W[:, n("shin" + s)] = 0; W[:, n("thigh" + s)] = np.where(j, t * 0.45, t); W[:, n("hips")] += np.where(j, t * 0.55, 0)
    return W / W.sum(1, keepdims=True)
KW = kit_weights()
edge = np.concatenate([cKDTree(border_points(CL["jV"], CL["jF"])).query(CL["jV"])[0], cKDTree(border_points(CL["sV"], CL["sF"])).query(CL["sV"])[0]])
def surface(name, F, uv, W, colour):
    i, w = four(W); w8 = np.round(w * 65535).astype(np.uint16)
    shared[name] = {"n": len(uv), "f": put(tris_ok(F)[:, ::-1].astype(np.uint16)), "uv": put(np.round(np.clip(uv, -1, 2) * 16384).astype(np.int16)), "b": put(i), "w": put(w8), "c": put(np.round(np.clip(colour, 0, 1) * 255).astype(np.uint8))}
J0 = dict(zip(H.NAMES, H.joints(REF)))
# where a beard grows, a sock ends and an arm sleeve sits
def marks():
    p = REF[bv]; x, y, z = np.abs(p[:, 0]), p[:, 1], p[:, 2]
    lipL = H.joint(REF, "oris05", "tail"); lipU = H.joint(REF, "oris01", "tail"); ear = H.joint(REF, "jaw"); chin = REF[:NB][(np.abs(REF[:NB, 0]) < 0.01) & (REF[:NB, 1] > lipL[1] - 0.07) & (REF[:NB, 1] < lipL[1])]; mid = (lipL + lipU) / 2
    head = y > J0["neck"][1] + 0.03; zf = REF[:NB][(REF[:NB, 1] > mid[1]), 2].max(); depth = (z - ear[2]) / (zf - ear[2])
    top = mid[1] + 0.017 + (1 - np.clip(depth * 1.25, 0, 1)) * 0.050          # rises to the sideburn
    low = mid[1] - 0.062 - (1 - np.clip(depth, 0, 1)) * 0.004
    b = C.smooth(-0.004, 0.006, top - y) * C.smooth(-0.012, 0.012, y - low) * C.smooth(-0.06, 0.02, depth) * head
    lips = ((x / 0.027) ** 2 + ((y - mid[1]) / 0.0105) ** 2); b *= C.smooth(0.8, 1.3, lips) * np.where(z > ear[2] - 0.01, 1, 0)
    sock = np.clip((0.235 - y) * 12 + 0.5, 0, 1) * (x < 0.4)
    arm = WB[bv][:, [H.NAMES.index(n + s) for s in "LR" for n in ("arm", "armt", "fore", "foret", "hand", "thumb", "thumbt", "fing", "fingt")]].sum(1)
    e = np.where(p[:, 0] > 0, 1, 1); aL, hL = J0["armL"], J0["handL"]; q = np.stack([x, y, z], 1); t = ((q - aL) @ (hL - aL)) / ((hL - aL) @ (hL - aL))
    sleeve = np.clip(np.minimum(t - 0.30, 0.97 - t) * 9 + 0.5, 0, 1) * (arm > 0.6)
    return b, sock, sleeve
BEARD, SOCK, SLEEVE = marks()
surface("body", bf, buv * [1, -1] + [0, 1], WB[bv], np.stack([aoB, BEARD, SOCK, SLEEVE], 1))
# kit: uv is where the cloth lies on the player (across, up); colour = front, trim, occlusion, shorts
kuv = np.stack([kitV[:, 0], kitV[:, 1] - np.where(np.arange(len(kitV)) < nj, CL["jV"][:, 1].min(), CL["sV"][:, 1].min())], 1)
surface("kit", kitF, kuv, KW, np.stack([(kitV[:, 2] > J0["chest"][2] + 0.03).astype(float), np.clip(edge / 0.10, 0, 1), aoK, (np.arange(len(kitV)) >= nj).astype(float)], 1))
sv, suv, sf, sm, sa = proxy_mesh(SHOE); surface("shoes", sf, suv * [1, -1] + [0, 1], proxy_weights(sa, sm["vertexCount"])[sv], np.ones((len(sv), 4)))
ev, euv, ef, em, ea = proxy_mesh("eyes_low-poly"); surface("eyes", ef, euv * [1, -1] + [0, 1], np.eye(len(H.NAMES))[[H.NAMES.index("head")] * len(ev)], np.ones((len(ev), 4)))
rv, ruv, rf, rm, ra = proxy_mesh("eyebrows_eyebrow001"); surface("brows", rf, ruv * [1, -1] + [0, 1], np.eye(len(H.NAMES))[[H.NAMES.index("head")] * len(rv)], np.ones((len(rv), 4)))
HAIR = {"short02": "hair_short02", "short03": "hair_short03", "short04": "hair_short04", "afro": "hair_afro01", "pony": "hair_ponytail01"}
hair = {}
for k, p in HAIR.items():
    hv, huv, hf, hm, ha = proxy_mesh(p); W = proxy_weights(ha, hm["vertexCount"])[hv]; hair[k] = (hv, p, hf); surface("hair_" + k, hf, huv * [1, -1] + [0, 1], W, np.ones((len(hv), 4)))
shared_blob = b"".join(blobs)

def oct8(N): return np.round(N * 127).astype(np.int8)
def write(path, head, data):
    z = base64.b64encode(zlib.compress(data, 9)).decode(); open(path, "w").write(json.dumps(head, separators=(",", ":")) + "\n" + str(len(data)) + "\n" + z + "\n")
write(OUT + "body.txt", {"bones": [[n, H.NAMES.index(H.BONES[n][0]) if H.BONES[n][0] else -1] for n in H.NAMES], "parts": shared}, shared_blob)

REFI = {}
for name, look in PLAYERS.items():
    P = H.shape(look); blobs.clear(); parts = {}
    def give(part, V, F, idx=None):
        N = C.normals(V, F)
        if idx is not None: V, N = V[idx], N[idx]
        lo, hi = V.min(0), V.max(0); q = np.round((V - lo) / (hi - lo) * 65535).astype(np.uint16); parts[part] = {"lo": lo.round(5).tolist(), "hi": hi.round(5).tolist(), "p": put(q), "n": put(oct8(N))}
    N = C.normals(P, BF); V = P[bv]
    lo, hi = V.min(0), V.max(0); parts["body"] = {"lo": lo.round(5).tolist(), "hi": hi.round(5).tolist(), "p": put(np.round((V - lo) / (hi - lo) * 65535).astype(np.uint16)), "n": put(oct8(N[bv]))}
    D = P[:NB] - REF[:NB]
    K = kitV + np.vstack([spread(CL["jR"], CL["jF"], D, 10), spread(CL["sR"], CL["sF"], D, 10)])
    # keep the cloth outside this body
    t = cKDTree(P[:NB]); 
    for _ in range(3):
        d, i = t.query(K); depth = ((K - P[i]) * N[i]).sum(1); K += N[i] * np.where(d < 0.06, np.maximum(0.007 - depth, 0), 0)[:, None]
    give("kit", K, kitF)
    X, _, _ = fit(SHOE, P); rawf = lambda v, f: v[f]
    give("shoes", X, tris_ok(sv[sf]), sv)
    ground = X[:, 1].min()
    X, _, _ = fit("eyes_low-poly", P); give("eyes", X, tris_ok(ev[ef]), ev)
    X, _, _ = fit("eyebrows_eyebrow001", P); give("brows", X, tris_ok(rv[rf]), rv)
    if look["hair"] in hair:
        hv, p, hf = hair[look["hair"]]; X, _, _ = fit(p, P)
        if look["hair"] == "afro":
            c = np.array([0, P[:NB, 1].max() - 0.10, H.joint(P, "head")[2]]); X = c + (X - c) * [1.20, 1.24, 1.20]
        give("hair", X, tris_ok(hv[hf]), hv)
    tips = {k: v.round(4).tolist() for k, v in H.tips(P).items()}
    write(OUT + name + ".txt", {"joints": H.joints(P).round(5).tolist(), "tips": tips, "ground": round(float(ground), 4), "tall": look["tall"], "skin": look["skin"], "tone": look["tone"], "hair": look["hair"], "dye": look.get("dye", 0), "beard": look.get("beard", 0), "eyes": look["eyes"], "parts": parts}, b"".join(blobs))
    print(name, os.path.getsize(OUT + name + ".txt"), "ground", round(float(ground), 3))
print("shared", os.path.getsize(OUT + "body.txt"), {k: v["n"] for k, v in shared.items()})
