# Small helpers for things made of numbers: sheets, closed forms, turned forms; light in the corners; the .txt file the game reads.
import json, zlib, base64, math, numpy as np
import bpy
from mathutils import Vector
from mathutils.bvhtree import BVHTree
def grid(P): r, c = P.shape[:2]; V = P.reshape(-1, 3); i = np.arange(r * c).reshape(r, c); a, b, d, e = i[:-1, :-1].ravel(), i[:-1, 1:].ravel(), i[1:, :-1].ravel(), i[1:, 1:].ravel(); return V, np.concatenate([np.stack([a, d, b], 1), np.stack([b, d, e], 1)])
class Form:
    def __init__(s): s.V, s.F, s.C, s.n = [], [], [], 0
    def add(s, V, F, col, glow=0.0):
        V = np.asarray(V, float); F = np.asarray(F); c = np.array([*[int(col[i:i + 2], 16) / 255 for i in (0, 2, 4)], 1 - glow]); s.V.append(V); s.F.append(F + s.n); s.C.append(np.tile(c, (len(F), 1))); s.n += len(V); return s
    def solid(s, P, col, glow=0.0):
        P = np.asarray(P, float); P = np.concatenate([P, P[:, :1]], 1); V, F = grid(P); r, c = P.shape[:2]; n = len(V); V = np.vstack([V, P[0].mean(0), P[-1].mean(0)]); i = np.arange(c - 1); F = np.vstack([F, np.stack([np.full(c - 1, n), i, i + 1], 1), np.stack([np.full(c - 1, n + 1), (r - 1) * c + i + 1, (r - 1) * c + i], 1)]); v = V[F] - V.mean(0); F = F if np.einsum("ij,ij->i", v[:, 0], np.cross(v[:, 1], v[:, 2])).sum() > 0 else F[:, ::-1]; return s.add(V, F, col, glow)
    def box(s, at, size, col, glow=0.0, yaw=0.0, pitch=0.0, roll=0.0, taper=1.0):
        x, y, z = np.array(size) / 2; a = np.array([[-x, -y, -z], [x, -y, -z], [x, -y, z], [-x, -y, z]]); b = a * [taper, -1, taper]; P = np.array([a, b]); return s.solid(turn(P, yaw, pitch, roll) + np.array(at), col, glow)
    def tube(s, pts, r, col, n=8, glow=0.0):
        pts = np.array(pts, float); r = np.broadcast_to(r, len(pts)); T = np.gradient(pts, axis=0); T /= np.linalg.norm(T, axis=1)[:, None] + 1e-9; u = np.array([0, 0, 1.0]) if abs(T[0, 2]) < 0.9 else np.array([1.0, 0, 0]); A = np.cross(T, u); A /= np.linalg.norm(A, axis=1)[:, None]; B = np.cross(T, A); a = np.linspace(0, 2 * math.pi, n + 1)[:-1]; return s.solid(pts[:, None] + r[:, None, None] * (np.cos(a)[None, :, None] * A[:, None] + np.sin(a)[None, :, None] * B[:, None]), col, glow)
    def get(s): return np.vstack(s.V), np.vstack(s.F), np.vstack(s.C)
def turn(P, yaw=0.0, pitch=0.0, roll=0.0):
    c, q = math.cos(roll), math.sin(roll); P = P @ np.array([[c, q, 0], [-q, c, 0], [0, 0, 1]]); c, q = math.cos(pitch), math.sin(pitch); P = P @ np.array([[1, 0, 0], [0, c, q], [0, -q, c]]); c, q = math.cos(yaw), math.sin(yaw); return P @ np.array([[c, 0, -q], [0, 1, 0], [q, 0, c]])
def tree(V, F): return BVHTree.FromPolygons([Vector(p) for p in V], [tuple(map(int, f)) for f in F])
def dress(V, F, C, hard=40.0, ao=True, far=6.0, rays=24):
    v = V[F]; n = np.cross(v[:, 1] - v[:, 0], v[:, 2] - v[:, 0]); area = np.linalg.norm(n, axis=1); ok = area > 1e-9; F, C, n, area = F[ok], C[ok], n[ok], area[ok]; u = n / area[:, None]; W = F.ravel(); key = np.round(V * 1000).astype(np.int64); _, w = np.unique(key, axis=0, return_inverse=True); W = w.ravel()[W]
    fa = np.repeat(np.arange(len(F)), 3); o = np.argsort(W); cut = np.flatnonzero(np.diff(W[o])) + 1; N = np.zeros((len(F) * 3, 3)); c = math.cos(math.radians(hard))
    for g in np.split(o, cut): f = fa[g]; N[g] = ((u[f] @ u[f].T) > c) @ (u[f] * area[f][:, None])
    N /= np.linalg.norm(N, axis=1)[:, None] + 1e-12; P = V[F].reshape(-1, 3); K = np.repeat(C, 3, 0); A = np.ones(len(P))
    if ao:
        t = tree(V, F); D = np.random.default_rng(3).normal(size=(rays, 3)); D /= np.linalg.norm(D, axis=1)[:, None]
        for i in range(len(P)): d = np.where((D @ N[i])[:, None] < 0, -D, D); p = Vector(P[i] + N[i] * 0.02 * far / 6); w = d @ N[i]; h = np.array([t.ray_cast(p, Vector(e), far)[0] is None and not (e[1] < 0 and P[i][1] / -e[1] < far) for e in d]); A[i] = 0.35 + 0.65 * (w * h).sum() / w.sum()
    K = K.copy(); K[:, :3] *= A[:, None]; q = np.round(np.hstack([P * 1000, N * 60, K * 60])).astype(np.int64); _, first, back = np.unique(q, axis=0, return_index=True, return_inverse=True); return P[first], N[first], K[first], back.reshape(-1, 3)
def save(path, parts, info={}):
    blob = []; at = 0; head = dict(name=info.get("name", ""), info=info, parts={})
    def put(a):
        nonlocal at
        a = np.ascontiguousarray(a); s = at; blob.append(a.tobytes()); at += a.nbytes; return [s, int(a.size)]
    for p, (V, N, C, F) in parts.items(): lo, hi = V.min(0), V.max(0) + 1e-6; assert len(V) < 65536; head["parts"][p] = dict(n=len(V), lo=lo.round(5).tolist(), hi=hi.round(5).tolist(), p=put(np.round((V - lo) / (hi - lo) * 65535).astype("<u2")), nn=put(np.round(N * 127).astype(np.int8)), c=put(np.clip(C * 255, 0, 255).astype(np.uint8)), f=put(F.astype("<u2")))
    data = b"".join(blob); open(path, "w").write(json.dumps(head, separators=(",", ":")) + "\n" + str(len(data)) + "\n" + base64.b64encode(zlib.compress(data, 9)).decode() + "\n")
