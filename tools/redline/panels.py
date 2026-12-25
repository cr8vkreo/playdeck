# Marks on each finished car which corners belong to which piece of it, and adds those pieces once more by themselves, so that they can work loose, hang, and come off in a crash.
# panels.py DIR car car ... : reads and rewrites DIR/car.txt. Run it once after garage.py (running it again changes nothing).
import sys, json, zlib, base64, numpy as np
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components
NAMES = ["bonnet", "boot", "nose", "tail", "door1", "door2", "wing1", "wing2", "hip1", "hip2", "mirror1", "mirror2", "lip", "skirt1", "skirt2", "spoiler", "pipes", "scoop"]          # numbered from 1; 1 and 2 at the end: left and right. The first ten are skin: what is under them shows. The rest are things of their own.
STEP = 12          # a corner tells its piece as number times this
def which(p, n, size, style):
    x0, y0, z0, x1, y1, z1 = size; x, y, z = p.T; ax = abs(x); k = np.zeros(len(p), int); lid = {3: 0.86}.get(style, 1.12)
    side = (y > 0.27) & (y < 0.96); k[side & (z > 0.58) & (z < z1 - 0.32) & (ax > 0.60)] = 7; k[side & (z < -0.50) & (z > z0 + 0.22) & (ax > 0.64)] = 9; k[(k > 0) & (x < 0)] += 1
    k[(z > z1 - lid) & (z < z1 - 0.30) & (n[:, 1] > 0.45) & (ax < 0.66)] = 1
    k[(z < z0 + 0.72) & (z > z0 - 0.1) & (n[:, 1] > 0.35) & (ax < 0.68) & (y > 0.6)] = 2
    k[(z > z1 - 0.34) & (y < 0.60)] = 3; k[(z < z0 + 0.24) & (y < 0.62)] = 4
    side = (z > -0.52) & (z < 0.60) & (y > 0.24) & (y < 0.80) & (ax > 0.70); k[side & (x > 0)] = 5; k[side & (x < 0)] = 6; return k
def islands(P, F):          # which corners hang together
    _, w = np.unique(np.round(P * 500).astype(int), axis=0, return_inverse=True); w = w.ravel(); W = w[F]; m = w.max() + 1; _, l = connected_components(coo_matrix((np.ones(len(W) * 2), (np.r_[W[:, 0], W[:, 1]], np.r_[W[:, 1], W[:, 2]])), (m, m)), False); return l[w]
def thing(lo, hi, size):          # a thing by itself, told by where it is
    x0, y0, z0, x1, y1, z1 = size; mid = (lo + hi) / 2; left = 0 if mid[0] > 0 else 1; wide, high, long_ = hi - lo
    if abs(mid[0]) > 0.74 and mid[1] > 0.68 and mid[2] > 0.0 and long_ < 0.35 and wide < 0.35: return 11 + left
    if hi[1] < 0.35 and lo[2] > 0.9 and wide > 1.0: return 13
    if hi[1] < 0.40 and long_ > 1.4 and abs(mid[0]) > 0.5: return 14 + left
    if mid[2] < z0 + 0.72 and mid[1] > 0.90 and mid[2] < -1.2: return 16
    if hi[1] < 0.75 and mid[2] < z0 + 0.45 and wide < 0.3: return 17
    if mid[1] > 0.9 and wide < 0.7 and mid[2] > -0.6: return 18
    return 0
if __name__ == "__main__":
    for c in sys.argv[2:]:
        f = open("%s/%s.txt" % (sys.argv[1], c)); head = json.loads(f.readline()); f.readline(); b = zlib.decompress(base64.b64decode(f.readline())); f.close(); out = []; at = 0; parts = {}; size = head["info"]["size"]
        def put(a, ty):
            global at
            a = np.ascontiguousarray(a.astype(ty)); r = [at, int(a.size)]; out.append(a.tobytes()); at += a.nbytes; return r
        def add(name, P, N, C, F): lo, hi = P.min(0), P.max(0); parts[name] = dict(n=len(P), lo=[float(v) for v in lo], hi=[float(v) for v in hi], p=put((P - lo) / np.maximum(hi - lo, 1e-9) * 65535, "<u2"), nn=put(np.clip(np.round(N * 127), -127, 127), "i1"), c=put(C, "u1"), f=put(F, "<u2"))
        for name, d in head["parts"].items():
            if name in NAMES: continue
            n = d["n"]; P = np.frombuffer(b, "<u2", n * 3, d["p"][0]).reshape(-1, 3) / 65535 * (np.array(d["hi"]) - d["lo"]) + d["lo"]; N = np.frombuffer(b, "i1", n * 3, d["nn"][0]).reshape(-1, 3) / 127.0; C = np.frombuffer(b, "u1", n * 4, d["c"][0]).reshape(-1, 4).copy(); F = np.frombuffer(b, "<u2", d["f"][1], d["f"][0]).reshape(-1, 3)
            if name == "wheel": C[:, 3] = 0; add(name, P, N, C, F.ravel()); continue
            K = np.round(C[:, 0] / 255 * 12.75 - 0.5); L = islands(P, F); big = np.bincount(L).argmax(); k = np.zeros(n, int); skin = which(P, N, size, head["info"]["style"]); skin[(K != 11) & (K != 0) & (K != 1) & (K != 3)] = 0
            for i in range(L.max() + 1):
                q = L == i
                if q.sum() < 3: continue
                if q.sum() > 0.1 * n: k[q] = np.where((skin[q] > 6) & (K[q] == 3), 0, skin[q])
                else: k[q] = thing(P[q].min(0), P[q].max(0), size)
            C[:, 3] = k * STEP; add(name, P, N, C, F.ravel())
            if name == "body":
                for i, q in enumerate(NAMES, 1):
                    t = F[(k[F] == i).sum(1) >= 2]; u, inv = np.unique(t, return_inverse=True); Q = C[u].copy(); Q[:, 3] = 0
                    if len(t) > 8: add(q, P[u], N[u], Q, inv.ravel())
        data = b"".join(out); head["parts"] = parts; open("%s/%s.txt" % (sys.argv[1], c), "w").write(json.dumps(head, separators=(",", ":")) + "\n" + str(len(data)) + "\n" + base64.b64encode(zlib.compress(data, 9)).decode() + "\n"); print(c, {q: parts[q]["f"][1] // 3 for q in NAMES if q in parts}, len(data) // 1024, "KB")
