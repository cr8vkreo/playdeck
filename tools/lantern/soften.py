# Takes the grain out of a baked light picture: every texel is averaged with those near it in the room (not in the picture) that face the same way,
# so nothing leaks round a corner and no seam shows where one surface was cut in two. What is far too bright is rolled off.
#   soften.py NAME DIR [reach in metres] [knee]
import sys, json, zlib, base64, numpy as np
from PIL import Image
from scipy.spatial import cKDTree
def load(path):
    f = open(path); h = json.loads(f.readline()); f.readline(); return h, zlib.decompress(base64.b64decode(f.readline()))
def places(h, b, size):
    P = np.full((size, size, 3), np.nan, np.float32); N = np.zeros((size, size, 3), np.float32)
    for c in h["chunks"]:
        g = lambda k, t, w: np.frombuffer(b, t, c[k][1], c[k][0]).reshape(-1, w).astype(np.float64)
        lo, hi = np.array(c["lo"]), np.array(c["hi"]); p = lo + g("p", np.uint16, 3) / 65535 * (hi - lo); n = g("nn", np.int8, 3) / 127; uv = g("u2", np.uint16, 2) / 65535 * size; f = g("f", np.uint16, 3).astype(int)
        fn = np.cross(p[f[:, 1]] - p[f[:, 0]], p[f[:, 2]] - p[f[:, 0]]); fn /= np.maximum(np.linalg.norm(fn, axis=1, keepdims=True), 1e-12); s = np.sign((fn * n[f].mean(1)).sum(1, keepdims=True)); fn *= np.where(s == 0, 1, s)
        for t in range(len(f)):
            q = uv[f[t]]; a, d = np.floor(q.min(0) - 1).astype(int).clip(0, size - 1), np.ceil(q.max(0) + 1).astype(int).clip(0, size - 1); x, y = np.meshgrid(np.arange(a[0], d[0] + 1), np.arange(a[1], d[1] + 1)); X = np.stack([x + .5, y + .5], -1) - q[0]
            e1, e2 = q[1] - q[0], q[2] - q[0]; D = e1[0] * e2[1] - e1[1] * e2[0]
            if abs(D) < 1e-9: continue
            u = (X[..., 0] * e2[1] - X[..., 1] * e2[0]) / D; v = (e1[0] * X[..., 1] - e1[1] * X[..., 0]) / D; m = .75 / max(abs(D) ** .5, .5); k = (u > -m) & (v > -m) & (u + v < 1 + m)
            w = np.stack([1 - u - v, u, v], -1)[k]; yy, xx = y[k], x[k]; w = np.clip(w, 0, 1); w /= w.sum(1, keepdims=True); new = np.isnan(P[yy, xx, 0]) | (u[k] >= 0) & (v[k] >= 0) & (u[k] + v[k] <= 1); P[yy[new], xx[new]] = (w @ p[f[t]])[new]; N[yy[new], xx[new]] = fn[t]
    return P, N
DIM = {"row": [(-37.6, -18.3, .42), (-69.0, -53.6, .8)], "dye": [(-59.0, -35.6, .62)], "ledger": [(-37.6, -20.2, .62)]}          # rooms that came out too bright: from z, to z, how much stays
def soften(name, out, reach=.55, knee=1.5):
    im = Image.open(f"{out}/{name}_light.jpg").convert("RGB"); size = im.width; h, b = load(f"{out}/{name}.txt"); P, N = places(h, b, size); ok = ~np.isnan(P[..., 0]); R = np.asarray(im, np.float32) / 255 * h["scale"] ** .5; p = P[ok]; n = N[ok]; r = R[ok]; L = r * r
    # six numbers a texel: where it is, and which way it faces, so that near means near and facing the same way
    key = np.hstack([p, n * reach * 2.4]); tree = cKDTree(key); K = 64; A = np.empty_like(L); rng = np.random.default_rng(1)
    for i in range(0, len(p), 60000):
        d, j = tree.query(key[i:i + 60000], K, distance_upper_bound=reach, workers=2, eps=.3); w = np.exp(-(d / reach) ** 2 * 3.0); w[~np.isfinite(d)] = 0; j = np.minimum(j, len(p) - 1); A[i:i + 60000] = (r[j] * w[..., None]).sum(1) / np.maximum(w.sum(1), 1e-6)[:, None]
    # a second time, on what the first one left: the reach grows, the shapes of the shadows stay
    q = A.copy()
    for i in range(0, len(p), 60000):
        d, j = tree.query(key[i:i + 60000], K, distance_upper_bound=reach, workers=2, eps=.3); w = np.exp(-(d / reach) ** 2 * 3.0); w[~np.isfinite(d)] = 0; j = np.minimum(j, len(p) - 1); c = ((q[j] - q[i:i + 60000][:, None]) ** 2).sum(2); w = w * np.exp(-c / .06); A[i:i + 60000] = (q[j] * w[..., None]).sum(1) / np.maximum(w.sum(1), 1e-6)[:, None]
    L = A * A
    for a, b_, k in DIM.get(name, []): L[(p[:, 2] > a) & (p[:, 2] < b_)] *= k
    m = L.max(1, keepdims=True); L = L * np.where(m > knee * .5, (knee * .5 + (m - knee * .5) / (1 + (m - knee * .5) / knee)) / np.maximum(m, 1e-6), 1); O = R.copy(); O[ok] = np.sqrt(L)
    # what lies between the pieces takes the colour of the nearest one
    from scipy.ndimage import distance_transform_edt; ix = distance_transform_edt(~ok, return_distances=False, return_indices=True); O = O[ix[0], ix[1]]
    Image.fromarray((np.clip(O / h["scale"] ** .5, 0, 1) * 255 + .5).astype(np.uint8)).save(f"{out}/{name}_light.jpg", quality=90, subsampling=0); print("softened", name, ok.mean().round(3), "neighbours", K, "brightest", L.max().round(2), flush=True)
if __name__ == "__main__": soften(sys.argv[1], sys.argv[2], *(float(x) for x in sys.argv[3:]))
