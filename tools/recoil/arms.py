# First person arms from the CC0 human of tools/hoops: every finger with its own joints, gloves, sleeves.
# arms.py OUT  -> arms.txt (mesh, bones) and arms.npz (for grips.py)
import sys, os, json, base64, zlib, numpy as np
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE + "/../hoops")
import human as H, cloth as C
from scipy.spatial import cKDTree
from mathutils.bvhtree import BVHTree
from mathutils import Vector
OUT = sys.argv[1].rstrip("/") + "/"
from players import men
LOOK = men(eth={"caucasian": 0.7, "african": 0.3}, muscle=0.80, weight=0.46, height=0.6, tall=1.86, mods={"armslegs/*-lowerarm-muscle-incr": 0.5, "armslegs/*-upperarm-muscle-incr": 0.4, "armslegs/*-hand-scale-incr": 0.22})
P = H.shape(LOOK); NB = 13380; sm = C.smooth
one = ["arm", "fore", "twist", "hand"] + [f"f{k}{j}" for k in range(1, 6) for j in range(1, 4)]
up = {"arm": None, "fore": "arm", "twist": "fore", "hand": "twist"}; at = {"arm": "upperarm01", "fore": "lowerarm01", "twist": "lowerarm02", "hand": "wrist"}
src = {"arm": ["clavicle", "shoulder01", "upperarm01", "upperarm02"], "fore": ["lowerarm01"], "twist": ["lowerarm02"], "hand": ["wrist", "metacarpal1", "metacarpal2", "metacarpal3", "metacarpal4"]}
for k in range(1, 6):
    for j in range(1, 4): n = f"f{k}{j}"; up[n] = "hand" if j == 1 else f"f{k}{j-1}"; at[n] = f"finger{k}-{j}"; src[n] = [f"finger{k}-{j}"]
BONES = [n + s for s in "RL" for n in one]; IDX = {n: i for i, n in enumerate(BONES)}
WT = np.zeros((len(P), len(BONES)))
for s in "RL":
    for n in one:
        for q in src[n]:
            for v, w in H.WEIGHTS.get(q + "." + s, []): WT[v, IDX[n + s]] += w
arm_share = WT.sum(1)

def catmull(V, F, U):       # quads; V per corner point (any number of columns), U per face corner
    F = np.asarray(F); n = len(V); e = np.stack([F, np.roll(F, -1, 1)], -1); es = np.sort(e.reshape(-1, 2), 1); eu, inv, cnt = np.unique(es, axis=0, return_inverse=True, return_counts=True); inv = inv.reshape(F.shape)
    fp = V[F].mean(1); m = len(eu); acc = np.zeros((m, V.shape[1]))
    for k in range(4): np.add.at(acc, inv[:, k], fp)
    mid = V[eu].mean(1); full = cnt == 2; ep = mid.copy(); ep[full] = (V[eu[full, 0]] + V[eu[full, 1]] + acc[full]) / 4
    val = np.zeros(n); np.add.at(val, eu.ravel(), 1); fs = np.zeros_like(V); fc = np.zeros(n); es_ = np.zeros_like(V)
    for k in range(4): np.add.at(fs, F[:, k], fp); np.add.at(fc, F[:, k], 1)
    for k in range(2): np.add.at(es_, eu[:, k], mid)
    rim = np.zeros(n, bool); rim[eu[~full].ravel()] = True; vp = V.copy(); i = ~rim & (val > 2); q = val[i, None]
    vp[i] = (fs[i] / fc[i, None] + 2 * es_[i] / q + (q - 3) * V[i]) / q
    bs = np.zeros_like(V); 
    for k in range(2): np.add.at(bs, eu[~full][:, k], mid[~full])
    vp[rim] = V[rim] * 0.5 + bs[rim] * 0.25
    A = np.vstack([vp, ep, fp]); nf = []; nu = []; uc = U.mean(1)
    for k in range(4):
        nf.append(np.stack([F[:, k], n + inv[:, k], n + m + np.arange(len(F)), n + inv[:, (k + 3) % 4]], 1)); nu.append(np.stack([U[:, k], (U[:, k] + U[:, (k + 1) % 4]) / 2, uc, (U[:, k] + U[:, (k + 3) % 4]) / 2], 1))
    return A, np.vstack(nf), np.concatenate(nu)
def tri(F): return np.vstack([F[:, [0, 1, 2]], F[:, [0, 2, 3]]])

surf = {"skin": [], "glove": [], "sleeve": []}; info = {}
for s in "RL":
    J = {n: H.joint(P, at[n] + "." + s) for n in one}; tail = {k: H.joint(P, f"finger{k}-3." + s, "tail") for k in range(1, 6)}
    side = np.array([IDX[n + s] for n in one]); own = WT[:, side].sum(1); keep = own > 0.45
    Q = [f for f in H.body_faces() if len(f) == 4 and all(keep[c[0]] for c in f)]; F = np.array([[c[0] for c in f] for f in Q]); U = np.array([[H.UV[c[1]] for c in f] for f in Q])
    u, inv = np.unique(F, return_inverse=True); F = inv.reshape(F.shape); A = np.hstack([P[u], WT[u][:, side] / np.maximum(own[u][:, None], 1e-6)])
    A, F, U = catmull(A, F, U)
    X = A[:, :3]; W = A[:, 3:]; W = W / W.sum(1, keepdims=True)
    wr, el, sh = J["hand"], J["fore"], J["arm"]; ax = (wr - el) / np.linalg.norm(wr - el); L = np.linalg.norm(wr - el); t = ((X - el) @ ax) / L; hand = W[:, 3:].sum(1)
    ua = (el - sh) / np.linalg.norm(el - sh); tu = ((X - sh) @ ua) / np.linalg.norm(el - sh)
    fwd = J["f31"] - wr; fwd /= np.linalg.norm(fwd); th = J["f11"] - wr; across = J["f21"] - J["f51"]; pn = np.cross(fwd, across); pn /= np.linalg.norm(pn); pn = pn if pn @ (tail[3] - J["f32"] - fwd * (fwd @ (tail[3] - J["f32"]))) > 0 else -pn; third = np.cross(fwd, pn)
    N = C.normals(X, tri(F))
    # glove: a little thicker than the hand, hard over the knuckles, a strap at the wrist
    gm = np.maximum(hand, sm(0.80, 0.84, t)); back = np.clip(-(N @ pn), 0, 1); palm = np.clip(N @ pn, 0, 1); hard = np.zeros(len(X)); pads = np.zeros(len(X))
    for k in range(2, 6):
        a = J[f"f{k}1"] - pn * 0.012; d = np.linalg.norm((X - a - fwd * 0.004) / [1, 1, 1], axis=1); hard = np.maximum(hard, sm(0.0165, 0.0115, d) * sm(0.15, 0.5, back))
        for j, r in ((2, 0.010), (3, 0.0085)):
            a = J[f"f{k}{j}"]; b = J[f"f{k}3"] if j == 2 else tail[k]; m = a * 0.45 + b * 0.55; dd = (b - a) / np.linalg.norm(b - a); q = X - m; along = np.abs(q @ dd); off = np.linalg.norm(q - np.outer(q @ dd, dd), axis=1); near = off < 0.017; pads = np.maximum(pads, sm(1.0, 0.72, along / (np.linalg.norm(b - a) * 0.46)) * sm(0.25, 0.62, back) * near)
    cuff = sm(0.044, 0.020, np.abs((X - wr) @ ax + 0.020)); lift = 0.0013 + 0.0032 * hard + 0.0016 * pads + 0.0011 * cuff + 0.0010 * sm(0.4, 0.9, palm) * hand
    crease = 0.0005 * np.sin(((X - wr) @ fwd) * 700) * sm(0.03, 0.0, np.abs((X - wr) @ fwd)); G = X + N * (lift + crease)[:, None]
    fg = (gm[F] > 0.5).all(1); fs_ = (t[F] < 0.60).any(1) | (tu[F] < 1.0).all(1)
    ks = (~(gm[F] > 0.75).all(1)) & (t[F] > 0.18).all(1)
    def part(name, V, F_, U_, col, Wt):
        T = tri(F_); UT = np.concatenate([U_[:, [0, 1, 2]], U_[:, [0, 2, 3]]]); T = T if s == "R" else T; NN = C.normals(V, T); key = {}; idx = []; vv = []; uu = []
        for f, uvs in zip(T, UT):
            for v, w in zip(f, uvs):
                k = (v, round(float(w[0]), 5), round(float(w[1]), 5))
                if k not in key: key[k] = len(vv); vv.append(v); uu.append(w)
                idx.append(key[k])
        vv = np.array(vv); W6 = np.zeros((len(vv), len(BONES))); W6[:, side] = Wt[vv]; surf[name].append(dict(V=V[vv], N=NN[vv], U=np.array(uu), F=np.array(idx).reshape(-1, 3), W=W6, C=col[vv]))
    # rim of the glove goes back in, so the edge has thickness
    def lip(V, F_, amount, n_=None):
        T = tri(F_); b = np.unique(C.border(T)); V = V.copy(); V[b] -= (N if n_ is None else n_)[b] * amount; return V
    def even(V, F_, along, goal):      # the hem runs straight round the arm
        b = np.unique(C.border(tri(F_))); b = b[np.abs(goal - along[b]) < 0.045]; V = V.copy(); V[b] += np.outer((goal - along[b]), ax); return V
    G = even(G, F[fg], (X - el) @ ax, 0.805 * L)
    # the cuff: a knit band that lies on the arm all the way round, with a rolled edge that turns back in under itself
    skin_ = BVHTree.FromPolygons([Vector(p) for p in X], [tuple(map(int, f)) for f in F]); d_ = (G - el) @ ax; q_ = G - el - np.outer(d_, ax); rad = np.linalg.norm(q_, axis=1); band = np.unique(F[fg]); band = band[(d_[band] < 0.905 * L)]; hem = set(np.unique(C.border(tri(F[fg]))).tolist())
    Wg = W.copy(); FT = F
    for i in band:
        o = el + ax * (0.805 * L if i in hem else max(d_[i], 0.813 * L)); u_ = q_[i] / rad[i]; hit = skin_.ray_cast(Vector(o + u_ * 0.09), Vector(-u_), 0.09); r0 = 0.09 - hit[3] if hit[0] is not None else rad[i]; z_ = max(d_[i] / L, 0.805); roll = np.exp(-((z_ - 0.822) / 0.010) ** 2) * 0.0012; k_ = 1 - sm(0.865, 0.905, z_)
        r1 = r0 + 0.0024 + roll if i not in hem else r0 - 0.0012; G[i] = G[i] * (1 - k_) + (o + u_ * r1) * k_
        if hit[0] is not None: f_ = FT[hit[2]]; w_ = 1 / (np.linalg.norm(X[f_] - np.array(hit[0]), axis=1) + 1e-5) ** 2; Wg[i] = W[i] * (1 - k_) + (W[f_] * (w_ / w_.sum())[:, None]).sum(0) * k_          # and bends with the arm under it
    part("glove", G, F[fg], U[fg], np.stack([np.ones(len(X)), np.maximum(hard, pads * 0.6), sm(0.30, 0.65, palm) * sm(0.35, 0.75, hand), cuff * (np.abs(gm) > 0)], 1), Wg)
    # the band itself: fine enough to follow the arm, both edges rolled in
    e1 = np.cross(ax, [0, 1, 0.0]); e1 /= np.linalg.norm(e1); e2 = np.cross(ax, e1); NA = 56; prof = [(0.792, -0.0022), (0.792, 0.0014), (0.795, 0.0030), (0.803, 0.0036), (0.822, 0.0034), (0.845, 0.0033), (0.868, 0.0034), (0.880, 0.0036), (0.887, 0.0030), (0.889, 0.0004)]; bv, bw = [], []
    for z_, th_ in prof:
        for k_ in range(NA):
            a_ = k_ / NA * 6.283185; u_ = e1 * np.cos(a_) + e2 * np.sin(a_); o = el + ax * z_ * L; hit = skin_.ray_cast(Vector(o + u_ * 0.09), Vector(-u_), 0.09); f_ = F[hit[2]]; w_ = 1 / (np.linalg.norm(X[f_] - np.array(hit[0]), axis=1) + 1e-5) ** 2
            bv.append(o + u_ * (0.09 - hit[3] + th_ + 0.0003 * np.cos(a_ * 28))); bw.append((W[f_] * (w_ / w_.sum())[:, None]).sum(0))
    bv, bw = np.array(bv), np.array(bw); bf = np.array([[r_ * NA + k_, r_ * NA + (k_ + 1) % NA, (r_ + 1) * NA + (k_ + 1) % NA, (r_ + 1) * NA + k_] for r_ in range(len(prof) - 1) for k_ in range(NA)]); m_ = C.normals(bv, tri(bf)); mid_ = 4 * NA + 3
    if m_[mid_] @ (bv[mid_] - el - ax * ((bv[mid_] - el) @ ax)) < 0: bf = bf[:, ::-1]
    part("glove", bv, bf, np.tile(U[fg].reshape(-1, 2).mean(0), (len(bf), 4, 1)), np.tile([1.0, 0.0, 0.0, 1.0], (len(bv), 1)), bw)
    under = X - N * (0.0055 * sm(0.822, 0.836, t) * (t < 0.90))[:, None]      # the arm dips under the hem, so the edge of the glove is the edge you see
    part("skin", under, F[ks], U[ks], np.ones((len(X), 4)), W)
    # sleeve: pushed up below the elbow, folds piling up at the cuff
    st = np.where(tu < 1.0, tu - 1, t); d = (X - el) @ ax; ph = np.arctan2((X - el - np.outer(d, ax)) @ np.cross(ax, [0, 1, 0.0]), (X - el - np.outer(d, ax)) @ np.cross(ax, np.cross(ax, [0, 1, 0.0])))
    z = np.where(tu < 1, (tu - 1) * 0.3, t * L); wave = np.sin(z * 210 + 1.6 * np.sin(ph * 2 + z * 40) + ph) * 0.5 + 0.5; pile = sm(-0.14, 0.05, z); fold = 0.0052 * pile * wave ** 1.4 + 0.0030 * (np.sin(z * 95 + 2.2 * np.sin(ph + 1.0)) * 0.5 + 0.5)
    roll = sm(0.148, 0.156, z) ; Sx = X + N * (0.0062 + fold * (1 - roll) + 0.0052 * roll)[:, None]; end = 0.186; fsl = (z[F] < end).all(1) & (tu[F] > 0.12).all(1)
    Sx = even(Sx, F[fsl], (X - el) @ ax, 0.183); Sx = lip(Sx, F[fsl], 0.0085); pf = ph[F[fsl]]; pf = np.where((np.ptp(pf, axis=1) > 3.14)[:, None] & (pf < 0), pf + 6.28318, pf); part("sleeve", Sx, F[fsl], np.stack([pf / 6.2832 * 0.28, z[F[fsl]]], -1), np.stack([np.ones(len(X)), wave * pile * (1 - roll), roll, np.zeros(len(X))], 1), W)
    flex = {}
    for k in range(1, 6):
        for j in range(1, 4):
            a = J[f"f{k}{j}"]; b = J[f"f{k}{j+1}"] if j < 3 else tail[k]; d = (b - a) / np.linalg.norm(b - a); to = pn if k > 1 else (pn * 0.45 + (J["f51"] - J["f21"]) / np.linalg.norm(J["f51"] - J["f21"]) * 0.9); x = np.cross(d, to - d * (to @ d)); flex[f"f{k}{j}"] = (x / np.linalg.norm(x)).tolist()
    info[s] = dict(joints={n: J[n].round(6).tolist() for n in one}, tails={str(k): tail[k].round(6).tolist() for k in tail}, fwd=fwd.tolist(), palm=pn.tolist(), third=third.tolist(), flex=flex)
    print(s, "faces glove", fg.sum(), "skin", ks.sum(), "sleeve", fsl.sum(), "reach", np.linalg.norm(el - sh).round(3), L.round(3))

blob = []; pos = 0; head = {"bones": [[n, IDX[up[n[:-1]] + n[-1]] if up[n[:-1]] else -1] for n in BONES], "hands": info, "parts": {}}
def put(a):
    global pos
    a = np.ascontiguousarray(a); q = pos; blob.append(a.tobytes()); pos += a.nbytes; return [q, a.size]
keepz = {}
rng = np.random.default_rng(3); dirs = rng.normal(size=(24, 3)); dirs /= np.linalg.norm(dirs, axis=1, keepdims=True)
allV = np.vstack([q["V"] for L_ in surf.values() for q in L_]); off = 0; allF = []
for L_ in surf.values():
    for q in L_: allF.append(q["F"] + off); off += len(q["V"])
tree = BVHTree.FromPolygons([Vector(p) for p in allV], [tuple(map(int, f)) for f in np.vstack(allF)])
for name, L_ in surf.items():
    o = np.cumsum([0] + [len(q["V"]) for q in L_[:-1]]); V = np.vstack([q["V"] for q in L_]); N = np.vstack([q["N"] for q in L_]); F = np.vstack([q["F"] + k for q, k in zip(L_, o)]); U = np.vstack([q["U"] for q in L_]); W = np.vstack([q["W"] for q in L_]); K = np.vstack([q["C"] for q in L_])
    ao = np.empty(len(V))
    for i, (p, n) in enumerate(zip(V, N)):
        e = dirs + n * 1.02; e /= np.linalg.norm(e, axis=1, keepdims=True); hit = 0; o_ = Vector(p + n * 0.0008)
        for r in e:
            h = tree.ray_cast(o_, Vector(r), 0.03)
            if h[0] is not None: hit += 1 - h[3] / 0.03
        ao[i] = 1 - hit / len(e)
    K[:, 0] = ao; i4 = np.argsort(-W, 1)[:, :4]; w4 = np.take_along_axis(W, i4, 1); w4 /= w4.sum(1, keepdims=True); lo, hi = V.min(0), V.max(0); ulo, uhi = U.min(0), U.max(0); assert len(V) < 65536
    head["parts"][name] = {"n": len(V), "lo": lo.round(6).tolist(), "hi": hi.round(6).tolist(), "p": put(np.round((V - lo) / (hi - lo) * 65535).astype(np.uint16)), "nn": put(np.round(N * 127).astype(np.int8)), "ulo": ulo.round(6).tolist(), "uhi": uhi.round(6).tolist(), "uv": put(np.round((U - ulo) / (uhi - ulo) * 65535).astype(np.uint16)), "c": put(np.round(np.clip(K, 0, 1) * 255).astype(np.uint8)), "b": put(i4.astype(np.uint8)), "w": put(np.round(w4 * 65535).astype(np.uint16)), "f": put(F[:, ::-1].astype(np.uint16))}
    keepz |= {name + "_V": V, name + "_F": F, name + "_W": W, name + "_N": N}; print(name, len(V), len(F))
data = b"".join(blob); z = base64.b64encode(zlib.compress(data, 9)).decode(); open(OUT + "arms.txt", "w").write(json.dumps(head, separators=(",", ":")) + "\n" + str(len(data)) + "\n" + z + "\n"); print("bytes", len(z))
np.savez(os.environ["WORK"] + "/arms.npz", info=json.dumps(info), bones=json.dumps(head["bones"]), **keepz)
