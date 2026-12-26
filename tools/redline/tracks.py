# The roads. tracks.py OUT/ [ids] : the course, the fastest line round it, the land beside it, what stands there, and all light and shadow, worked out once.
import sys, math, json, zlib, base64, numpy as np
from scipy.interpolate import PchipInterpolator, CubicSpline
from scipy.ndimage import gaussian_filter, gaussian_filter1d, map_coordinates
from scipy.optimize import lsq_linear
from scipy.sparse import diags
from scipy.spatial import cKDTree
import shapes as S, props
from mathutils import Vector
from PIL import Image
OUT = sys.argv[1].rstrip("/") + "/"; ONLY = sys.argv[2].split(",") if len(sys.argv) > 2 else None; STEP = 4.0
def fillet(pts, scale=1.0, tight=1.0):
    P = np.array([[p[0], p[1]] for p in pts], float) * scale; R = np.array([p[2] for p in pts], float) * scale * tight; out = []
    for i in range(len(P)):
        a, b, c = P[i - 1], P[i], P[(i + 1) % len(P)]; u, v = (a - b) / np.linalg.norm(a - b), (c - b) / np.linalg.norm(c - b); th = math.acos(np.clip(u @ v, -1, 1)); t = min(R[i] / math.tan(th / 2), 0.49 * np.linalg.norm(a - b), 0.49 * np.linalg.norm(c - b)); r = t * math.tan(th / 2); m = (u + v) / np.linalg.norm(u + v); ctr = b + m * r / math.sin(th / 2); p0, p1 = b + u * t, b + v * t; a0 = math.atan2(*(p0 - ctr)[::-1]); a1 = math.atan2(*(p1 - ctr)[::-1]); da = (a1 - a0 + math.pi) % (2 * math.pi) - math.pi; n = max(4, int(abs(da) * r / 2)); A = a0 + da * np.linspace(0, 1, n); out += [ctr + r * np.array([math.cos(x), math.sin(x)]) for x in A]
    return np.array(out)
def even(P, n=None):
    Q = np.vstack([P, P[:1]]); d = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(Q, axis=0), axis=1))]); n = n or int(round(d[-1] / STEP)); t = np.arange(n) * d[-1] / n; return np.stack([np.interp(t, d, Q[:, k]) for k in range(P.shape[1])], 1), d[-1]
def noise(shape, cell, seed): r = np.random.default_rng(seed); g = r.normal(size=(int(shape[0] / cell) + 6, int(shape[1] / cell) + 6)); yy, xx = np.mgrid[0:shape[0], 0:shape[1]] / cell + 2; return map_coordinates(g, [yy, xx], order=3) 
def fbm(shape, cell, seed, o=4): return sum(noise(shape, max(cell / 2 ** k, 1.5), seed + k) * 0.5 ** k for k in range(o)) / 1.6
def smooth(a, b, v): t = np.clip((v - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)
class Track:
    def __init__(t, name, pts, half, heights, scale=1.0, start=0.0, sm=5.0, tight=1.0):
        t.name, t.half = name, half; P = even(fillet(pts, scale, tight), 4000)[0]; P = gaussian_filter1d(P, sm * 4000 / 4000 * 2.4, axis=0, mode="wrap"); P, _ = even(P); P = np.roll(P, -int(start * len(P)), axis=0); P, t.len = even(P); n = t.n = len(P); t.ds = t.len / n
        hs = np.array(heights, float); y = PchipInterpolator(np.concatenate([hs[:, 0] - 1, hs[:, 0], hs[:, 0] + 1]), np.tile(hs[:, 1], 3))(np.arange(n) / n); y = gaussian_filter1d(y, 9, mode="wrap"); t.P = np.stack([P[:, 0], y, P[:, 1]], 1); t.frame()
    keep = (); lanes = ()
    def frame(t):
        T = np.roll(t.P, -1, 0) - np.roll(t.P, 1, 0); t.T = T / np.linalg.norm(T, axis=1)[:, None]; flat = np.stack([-t.T[:, 2], np.zeros(t.n), t.T[:, 0]], 1); t.R = flat / np.linalg.norm(flat, axis=1)[:, None]; t.k = gaussian_filter1d(((np.roll(t.T, -1, 0) - np.roll(t.T, 1, 0)) * t.R).sum(1) / (2 * t.ds), 2, mode="wrap"); t.bank = gaussian_filter1d(np.clip(t.k * 14, -0.16, 0.16), 6, mode="wrap"); t.kd = cKDTree(t.P[:, [0, 2]])
    def at(t, s, d, h=0.0):
        i = (np.asarray(s) / t.ds) % t.n; a = np.floor(i).astype(int) % t.n; b = (a + 1) % t.n; f = (i - np.floor(i))[..., None]; m = lambda q: q[a] * (1 - f) + q[b] * f; d = np.asarray(d, float); p = m(t.P) + m(t.R) * d[..., None]; p[..., 1] += h - d * np.tan(m(t.bank[:, None])[..., 0]); return p
    def yaw(t, s): i = int(s / t.ds) % t.n; return math.atan2(t.T[i, 0], t.T[i, 2])
    def side(t, xz): dist, i = t.kd.query(xz); q = xz - t.P[i][:, [0, 2]]; return dist, i, (q * t.R[i][:, [0, 2]]).sum(1)
    def line(t, margin=2.0, grip=27.0, brake=28.0, vmax=86.0):
        # least bent line inside the road; then how fast it can be driven
        n = t.n; P, R = t.P[:, [0, 2]], t.R[:, [0, 2]]; D2 = lambda q: np.roll(q, 1, 0) - 2 * q + np.roll(q, -1, 0); import scipy.sparse as sp; I = np.arange(n); L = sp.coo_matrix((np.concatenate([np.ones(n), -2 * np.ones(n), np.ones(n)]), (np.tile(I, 3), np.concatenate([(I - 1) % n, I, (I + 1) % n]))), (n, n)).tocsr(); A = sp.vstack([L @ sp.diags(R[:, 0]), L @ sp.diags(R[:, 1]), sp.identity(n) * 0.0006]); b = np.concatenate([-D2(P)[:, 0], -D2(P)[:, 1], np.zeros(n)]); w = t.half - margin; r = lsq_linear(A.tocsr(), b, bounds=(-w, w), tol=1e-7, max_iter=60); t.d = gaussian_filter1d(r.x, 2, mode="wrap"); Q = P + R * t.d[:, None]; k = np.abs(np.linalg.norm(D2(Q), axis=1) / (np.linalg.norm(np.roll(Q, -1, 0) - Q, axis=1) ** 2)); k = gaussian_filter1d(k, 2.5, mode="wrap"); v = np.minimum(vmax, np.sqrt(grip / np.maximum(k, 1e-5)))
        for _ in range(2):
            for i in range(n - 1, -1, -1): v[i] = min(v[i], math.sqrt(v[(i + 1) % n] ** 2 + 2 * brake * t.ds))
        t.v = v; return t
    def land(t, natural, cell=10.0, pad=360.0, soft=70.0, near=7.0, drop=0.9):
        lo, hi = t.P.min(0) - pad, t.P.max(0) + pad; t.gx, t.gz = np.arange(lo[0], hi[0] + cell, cell), np.arange(lo[2], hi[2] + cell, cell); t.cell = cell; X, Z = np.meshgrid(t.gx, t.gz); shape = X.shape; dist, i, sd = t.side(np.stack([X.ravel(), Z.ravel()], 1)); dist, i, sd = dist.reshape(shape), i.reshape(shape), sd.reshape(shape); t.dist, t.sd, t.idx = dist, sd, i; base = t.P[i, 1] - np.clip(sd, -t.half - 3, t.half + 3) * np.tan(t.bank[i]) - drop; H = natural(X, Z, dist, sd, i, shape); w = smooth(t.half + near, t.half + near + soft, dist); t.H = base * (1 - w) + H * w; return t
    def height(t, x, z): return map_coordinates(t.H, [(np.atleast_1d(z) - t.gz[0]) / t.cell, (np.atleast_1d(x) - t.gx[0]) / t.cell], order=1, mode="nearest")
    def light(t, sun, objects, soft=0.02, res=(2.0, 1.0)):
        # Land: is the sun hidden behind higher land, and how deep does a place lie. Road: rays towards the sun through everything that stands there.
        sun = np.array(sun) / np.linalg.norm(sun); X, Z = np.meshgrid(t.gx, t.gz); vis = np.ones(X.shape); st = np.concatenate([np.arange(8, 60, 8), np.arange(60, 600, 24)]); h = math.hypot(sun[0], sun[2])
        for d in st: q = map_coordinates(t.H, [(Z + sun[2] / h * d - t.gz[0]) / t.cell, (X + sun[0] / h * d - t.gx[0]) / t.cell], order=1, mode="nearest") - (t.H + sun[1] / h * d + 0.8); vis = np.minimum(vis, 1 - np.clip(q / (0.6 + d * 0.03), 0, 1))
        t.vis = gaussian_filter(vis, 0.5); t.ao = np.clip(0.75 + (t.H - gaussian_filter(t.H, 4)) / 26, 0.25, 1.0); import winter; import works as steel; parts = {n: g for n, g, *_ in [*props.all_parts(), *winter.all_parts(), *steel.all_parts()]}; import green; import garden; leafy = {n: (v, f, None) for n, v, f in [*green.shadows(), *garden.shadows()]}; V, F, n = [], [], 0; r, c = t.H.shape; gv, gf = S.grid(np.stack([X, t.H - 0.4, Z], 2)); keep = ~getattr(t, "hole", np.zeros((r - 1) * (c - 1), bool)); gf = gf[np.tile(keep, 2)]; V.append(gv); F.append(gf); n = len(gv)
        for o in objects:
            if o[0] in ("rails", "tuft", "dry", "scrub", "plume", "fern", "dot"): continue
            if o[0] in leafy: v, f, _ = leafy[o[0]]; v = S.turn(v * np.array(o[5:8]), o[4]) + np.array(o[1:4]); V.append(v); F.append(f + n); n += len(v)
            if o[0] not in parts: continue
            v, f, _ = parts[o[0]]; v = S.turn(v * np.array(o[5:8]), o[4]) + np.array(o[1:4]); V.append(v); F.append(f + n); n += len(v)
        tr = S.tree(np.vstack(V), np.vstack(F)); ns = int(t.len / res[0]); w = t.half + 2.5; nd = int(2 * w / res[1]); s = (np.arange(ns) + 0.5) * t.len / ns; d = (np.arange(nd) + 0.5) / nd * 2 * w - w; SS, DD = np.meshgrid(s, d); p = t.at(SS.ravel(), DD.ravel(), 0.15); out = np.zeros(len(p)); rr = np.random.default_rng(1); J = [Vector(sun + rr.normal(size=3) * soft) for _ in range(3)]
        for i, q in enumerate(p): v = Vector(q); a = [tr.ray_cast(v, j, 900)[0] is None for j in J]; out[i] = sum(a) / 3
        for l in getattr(t, "lanes", []):
            p = np.concatenate([l.P + l.R * d for d in (-l.half * 0.6, 0, l.half * 0.6)]) + [0, 0.15, 0]; g = np.array([sum(tr.ray_cast(Vector(q), j, 900)[0] is None for j in J) / 3 for q in p]).reshape(3, l.n); l.light = gaussian_filter(g, (0.3, 0.5))
        return gaussian_filter(out.reshape(SS.shape), (0.5, 0.35)), w
class Lane:
    # A short cut. It leaves the road at s0 on one side, runs across the inside of a corner and comes back at s1. Each of its points belongs to a point of
    # the road, so progress is told the same way on both; it is only that a metre of road is less than a metre here.
    def __init__(l, t, s0, s1, side, half, soil, lift=0.0):
        l.t, l.side, l.half, l.soil = t, side, half, soil; l.i0, l.i1 = int(round(s0 / t.ds)), int(round(s1 / t.ds)); n = l.n = l.i1 - l.i0 + 1; g = l.g = int(round((78 if soil == "alley" else 100) / t.ds)); far = t.half + half + 3.7; near = t.half - half - 0.2; u = smooth(0, g, np.arange(n)) ; w = smooth(0, g, np.arange(n)[::-1]); off = near + (far - near) * np.minimum(u, w); I = (l.i0 + np.arange(n)) % t.n
        Q = t.P[I] + t.R[I] * (off * side)[:, None]; Q[:, 1] -= off * side * np.tan(t.bank[I]); a, b = g, n - 1 - g; A, B = Q[a], Q[b]; Ta, Tb = A - Q[a - 1], B - Q[b + 1]; h = np.linalg.norm(A - B) * 0.42; Ta, Tb = Ta / np.linalg.norm(Ta) * h, Tb / np.linalg.norm(Tb) * h; v = np.linspace(0, 1, 400)[:, None]; C = (1 - v) ** 3 * A + 3 * v * (1 - v) ** 2 * (A + Ta) + 3 * v ** 2 * (1 - v) * (B + Tb) + v ** 3 * B
        d = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(C, axis=0), axis=1))]); m = b - a + 1; l.len = d[-1]; s = np.linspace(0, d[-1], m); Q[a:b + 1] = np.stack([np.interp(s, d, C[:, k]) for k in range(3)], 1); mid = Q[:, 1].copy(); mid[a:b + 1] += lift * np.sin(np.linspace(0, math.pi, m)) ** 2; Q[:, 1] = gaussian_filter1d(mid, 2, mode="nearest"); l.P = Q
        T = np.gradient(Q, axis=0); l.step = np.linalg.norm(T, axis=1); l.T = T / l.step[:, None]; f = np.stack([-l.T[:, 2], np.zeros(n), l.T[:, 0]], 1); l.R = f / np.linalg.norm(f, axis=1)[:, None]; l.k = gaussian_filter1d((np.gradient(l.T, axis=0) * l.R).sum(1) / l.step, 2, mode="nearest"); l.mps = l.step / t.ds; l.off = off; l.kd = cKDTree(l.P[:, [0, 2]])
        print("   lane at", round(s0), "road", round((b - a) * t.ds), "m, lane", round(l.len), "m, tightest", round(1 / np.abs(l.k[a:b]).max()), "m, steepest", round(float(np.abs(np.gradient(Q[:, 1]) / l.step).max()), 3))
    def carve(l):
        t = l.t; X, Z = np.meshgrid(t.gx, t.gz); d, i = l.kd.query(np.stack([X.ravel(), Z.ravel()], 1)); d, i = d.reshape(X.shape), i.reshape(X.shape); y = l.P[i, 1] - 0.9; w = smooth(l.half + 9, l.half + 34, d) if l.soil != "alley" else smooth(l.half + 12, l.half + 50, d); keep = t.dist < t.half + 9; t.H = np.where(keep, np.minimum(t.H, np.where(d < l.half + 9, y, 1e9)), y * (1 - w) + t.H * w)
    def free(l, o): r = {"build": 0.62 * max(o[5], o[7]) if o[0] == "build" else 0, "arch": 0}.get(o[0], 1.6 + 1.3 * (o[5] if o[0].startswith("rock") else 0.4)); return o[0] == "arch" or l.kd.query([o[1], o[3]])[0] > l.half + 2.4 + r
# ---- places for what people have built: a flat bit of ground, and nothing else growing on it
def pad(t, x, z, r, y, soft=16): X, Z = np.meshgrid(t.gx, t.gz); d = np.hypot(X - x, Z - z); w = 1 - smooth(r, r + soft, d); t.H = np.where(t.dist < t.half + 8, t.H, t.H * (1 - w) + y * w)
def shut(t, s): i = int(s / t.ds) % t.n; return bool(getattr(t, "kind", np.zeros(t.n))[i])
def spare(t, x, z, r): return t.kd.query([x, z])[0] > t.half + min(r, 5.5) and all(l.kd.query([x, z])[0] > l.half + 2.5 + r for l in getattr(t, "lanes", [])) and all(math.hypot(x - a, z - b) > r + c for a, b, c in t.keep)
def house(t, O, name, s, side, off, r, up=0.0, turn=0.0, size=1.0, ground=True):
    i = int(s / t.ds) % t.n; q = t.P[i] + t.R[i] * side * (t.half + off); 
    if shut(t, s) or not spare(t, q[0], q[2], r): print("   no room for", name, s); return
    a = -t.R[i] * side; y = t.P[i, 1] + up; 
    if ground: pad(t, q[0], q[2], r, y)
    t.keep.append((q[0], q[2], r)); O.append([name, q[0], y, q[2], math.atan2(a[2], -a[0]) + turn, size, size, size])
def posts(t, O, info, spec):          # where the police stand: level ground beside a straight bit, wide enough for two cars, a building behind them
    info["posts"] = []; ev = [e["s"] for e in info["events"]] + [q[0] + 20 for q in info["ramps"]]
    for s0, side, kind in spec:
        best = None
        for ds in sorted(range(-260, 264, 4), key=abs):
            s = (s0 + ds) % t.len; i = int(s / t.ds) % t.n; J = np.arange(i - 6, i + 16) % t.n; q = t.P[i] + t.R[i] * side * (t.half + 12)
            if s < 90 or s > t.len - 60 or np.abs(t.k[J]).max() > 1 / 125 or np.asarray(getattr(t, "kind", np.zeros(t.n)))[J].any() or any(abs(s - e) < 75 for e in ev) or any(abs(s - p['s']) < 330 for p in info['posts']) or t.kd.query([q[0], q[2]])[0] < t.half + 11.5 or any(math.hypot(q[0] - a, q[2] - b) < 16 + c for a, b, c in t.keep) or any(l.kd.query([q[0], q[2]])[0] < l.half + 22 for l in t.lanes) or any(l.side == side and l.i0 - 8 < i < l.i0 + l.n + 4 for l in t.lanes): continue
            best = (s, i); break
        if best is None: print("   no room for the police at", s0); continue
        s, i = best; m = s + 4; j = int(m / t.ds) % t.n; flat = lambda o: t.P[j] + t.R[j] * side * (t.half + o); y = t.P[j, 1] - side * (t.half + 3) * math.tan(t.bank[j]) - 0.02; q = flat(12); pad(t, q[0], q[2], 17, y - 0.12, 20); t.keep += [(q[0], q[2], 15), (*flat(4)[[0, 2]], 9)]; a = -t.R[j] * side; w = math.atan2(a[2], -a[0])
        info["posts"].append(dict(s=round(float(s), 1), side=int(side), kind=kind, y=round(float(y), 3)))
        if kind == "station": q = t.P[i] + t.R[i] * side * (t.half + 20); O.append(["precinct", q[0], y, q[2], w, 1, 1, 1])
        q = t.at(np.array(s - 6.5), np.array(side * (t.half + 3.6))); O.append(["beacon", q[0], y, q[2], t.yaw(s) - math.pi / 2, 1, 1, 1])
    print("   police at", [(p["s"], p["side"], p["kind"]) for p in info["posts"]])
    info["fuel"] = []          # gas stations: the same level ground, somewhere between the police
    for s in np.arange(120, t.len - 80, 12):
        for side in (1, -1):
            i = int(s / t.ds) % t.n; J = np.arange(i - 6, i + 20) % t.n; q = t.P[i] + t.R[i] * side * (t.half + 14)
            if len(info["fuel"]) > 3 or np.abs(t.k[J]).max() > 1 / 260 or np.abs(t.bank[J]).max() > 0.045 or np.asarray(getattr(t, "kind", np.zeros(t.n)))[J].any() or any(abs(s - e) < 80 for e in ev) or any(abs(s - p["s"]) < 70 for p in info["posts"]) or any(abs(s - p["s"]) < 620 for p in info["fuel"]) or t.kd.query([q[0], q[2]])[0] < t.half + 13 or any(math.hypot(q[0] - a, q[2] - b) < 13 + c for a, b, c in t.keep) or any(l.kd.query([q[0], q[2]])[0] < l.half + 22 for l in t.lanes) or any(l.side == side and l.i0 - 8 < i < l.i0 + l.n + 8 for l in t.lanes): continue
            m = s + 5; j = int(m / t.ds) % t.n; flat = lambda o, z=0: t.P[j] + t.R[j] * side * (t.half + o) + t.T[j] * z; y = t.P[j, 1] - side * (t.half + 3) * math.tan(t.bank[j]) - 0.02; q = flat(13); pad(t, q[0], q[2], 19, y - 0.12, 20); t.keep += [(q[0], q[2], 16), (*flat(5, 16)[[0, 2]], 10)]; a = -t.R[j] * side; O.append(["fuel", *(lambda p: (p[0], y, p[2]))(flat(12)), math.atan2(a[2], -a[0]), 1, 1, 1]); info["fuel"].append(dict(s=round(float(m), 1), side=int(side), y=round(float(y), 3)))
    print("   gas stations at", [(p["s"], p["side"]) for p in info["fuel"]])
def by(t, O, name, s, side, off, turn=0.0, size=1.0, tint=None, dy=0.0, floor=None):          # something small beside the road
    if shut(t, s): return
    i = int(s / t.ds) % t.n; q = t.P[i] + t.R[i] * side * (t.half + off); 
    if any(l.kd.query([q[0], q[2]])[0] < l.half + 2.2 for l in t.lanes) or any(math.hypot(q[0] - a, q[2] - b) < c for a, b, c in t.keep): return
    x, y, z, w = beside(t, s, side, off, dy); y = y if floor is None else t.P[i, 1] + floor; O.append([name, x, y, z, w + turn, size, size, size] + ([tint] if tint else []))
def line(t, info, O, s0, s1, side, off, step=38):          # poles with wires from one to the next
    got = []
    for s in np.arange(s0, s1, step):
        n = len(O); by(t, O, "pole", s, side, off, 0)
        if len(O) > n: o = O[-1]; got.append([round(float(v), 2) for v in (o[1], o[2], o[3], o[4])])
        else: info["wires"].append(got); got = []
    info["wires"].append(got)
def cross(t, O, s, reach=36, mouths=True):          # rails over the road, and a hole in the hill at each end
    i = int(s / t.ds) % t.n; X, Z = np.meshgrid(t.gx, t.gz); p = t.P[i]; u = (X - p[0]) * t.R[i, 0] + (Z - p[2]) * t.R[i, 2]; v = (X - p[0]) * t.T[i, 0] + (Z - p[2]) * t.T[i, 2]; w = (1 - smooth(9, 20, np.abs(v))) * (np.abs(u) < reach + 12) * (t.dist > t.half + 2); t.H = t.H * (1 - w) + np.minimum(t.H, p[1] - 0.4) * w; O.append(["rails", p[0], p[1], p[2], math.atan2(-t.R[i, 2], t.R[i, 0]), 1, 1, 1])
    for k in np.linspace(-reach, reach, 9): q = p + t.R[i] * k; t.keep.append((q[0], q[2], 8))
    for side in (-1, 1): q = p + t.R[i] * side * reach; a = -t.R[i] * side; O.append(["portal", q[0], p[1] - 0.2, q[2], math.atan2(a[2], -a[0]), 1, 1, 1]) if mouths else None
def verge(t, O, r, names, step, sides=(-1, 1), lo=3.0, hi=8.0, size=(0.7, 1.4)):          # what grows along the edge
    for side in sides:
        for s in np.arange(4, t.len, step):
            if r.random() < 0.72: by(t, O, names[r.integers(len(names))], s + r.uniform(0, step), side, r.uniform(lo, hi), r.uniform(0, 6.28), r.uniform(*size))
def lanes(t, *spec): t.lanes = [Lane(t, *q) for q in spec]; [l.carve() for l in t.lanes]
def save(t, info, objects, light, glow=None, tcol=None):
    blob = []; at = 0; head = dict(info=info, objects=[[o[0]] + [x if isinstance(x, str) else round(float(x), 3) for x in o[1:]] for o in objects]); 
    def put(k, a, ty):
        nonlocal at
        a = np.ascontiguousarray(np.asarray(a).astype(ty)); head[k] = [at, int(a.size)]; blob.append(a.tobytes()); at += a.nbytes
    info.update(n=t.n, len=round(t.len, 3), half=t.half, gx=[float(t.gx[0]), len(t.gx)], gz=[float(t.gz[0]), len(t.gz)], cell=t.cell, hlo=float(t.H.min()), hhi=float(t.H.max()), lw=t.lw); put("path", np.hstack([t.P, t.bank[:, None], t.k[:, None], t.d[:, None], t.v[:, None]]), "<f4"); info["lanes"] = [dict(i0=l.i0, n=l.n, g=l.g, side=l.side, half=l.half, soil=l.soil) for l in getattr(t, "lanes", [])]; put("lanes", np.concatenate([np.hstack([l.P, l.k[:, None], l.mps[:, None], l.off[:, None], l.light.T]) for l in t.lanes]) if getattr(t, "lanes", []) else np.zeros((0, 9)), "<f4"); put("land", (t.H - t.H.min()) / (t.H.max() - t.H.min()) * 65535, "<u2"); put("shade", np.stack([t.vis, t.ao, tcol if tcol is not None else t.vis * 0], 2) * 255, "u1"); put("hole", getattr(t, "hole", np.zeros((len(t.gz) - 1) * (len(t.gx) - 1))), "u1"); put("kind", getattr(t, "kind", np.zeros(t.n)), "u1")
    data = b"".join(blob); open(OUT + t.name + ".txt", "w").write(json.dumps(head, separators=(",", ":")) + "\n" + str(len(data)) + "\n" + base64.b64encode(zlib.compress(data, 9)).decode() + "\n"); L = light if light.ndim == 3 else np.repeat(light[:, :, None], 3, 2); Image.fromarray((np.clip(L, 0, 1) * 255).astype(np.uint8)).save(OUT + t.name + "_light.jpg", quality=93, subsampling=0)
    if glow is not None: Image.fromarray((np.clip(glow, 0, 1) * 255).astype(np.uint8)).save(OUT + t.name + "_glow.jpg", quality=92, subsampling=0)
    print(t.name, "length", round(t.len), "samples", t.n, "land", t.H.shape, "objects", len(objects), "lap about", round(float((t.ds / t.v).sum()), 1), "s, slowest", round(float(t.v.min() * 3.6)), "km/h")
def clear(t, x, z, r): return t.kd.query([x, z])[0] > t.half + r
def beside(t, s, side, off, dy=0.0):          # a place next to the road, on the land; turned so that -x looks at the road
    i = int(s / t.ds) % t.n; p = t.P[i] + t.R[i] * side * (t.half + off); y = float(t.height(p[0], p[2])[0]) + dy; a = -t.R[i] * side; return p[0], y, p[2], math.atan2(a[2], -a[0])
def plot(t, info, objects):
    from PIL import ImageDraw; k = 1000 / max(np.ptp(t.gx), np.ptp(t.gz)); H = (t.H - t.H.min()) / np.ptp(t.H); sh = np.clip(0.35 + 0.65 * t.vis, 0, 1) * (0.35 + 0.65 * H); im = Image.fromarray((np.clip(sh, 0, 1) * 200).astype(np.uint8)).resize((int(np.ptp(t.gx) * k), int(np.ptp(t.gz) * k))).convert("RGB"); d = ImageDraw.Draw(im); q = lambda p: ((p[0] - t.gx[0]) * k, (p[2] - t.gz[0]) * k)
    for i in range(t.n): c = np.clip((t.v[i] - 30) / 56, 0, 1); d.line([q(t.P[i]), q(t.P[(i + 1) % t.n])], fill=(int(255 * (1 - c)), int(255 * c), 40), width=5)
    for i in range(0, t.n, 25): d.text(q(t.P[i]), str(int(i * t.ds)), fill=(255, 255, 255))
    for o in objects: x, y = q(o[1:4]); d.point((x, y), fill=(255, 220, 0)) if o[0] != "build" else d.rectangle([x - 1, y - 1, x + 1, y + 1], fill=(90, 160, 255))
    for e in info["events"] + [dict(kind="ramp", s=r[0]) for r in info["ramps"]]: x, y = q(t.P[int(e["s"] / t.ds) % t.n]); d.text((x + 8, y - 12), e["kind"], fill=(255, 90, 255))
    im.save("/tmp/claude-0/s/910950779066/scratchpad/t/map_%s.png" % t.name)
ALL = {}
def track(f): ALL[f.__name__.strip("_")] = f; return f
@track
def coast():
    t = Track("coast", [(-500, -150, 200), (-150, -330, 160), (150, -180, 120), (480, -330, 180), (760, -80, 220), (640, 250, 120), (800, 480, 120), (520, 700, 160), (250, 480, 110), (20, 620, 130), (-280, 520, 180), (-250, 250, 90), (-560, 180, 130)], 10.8, [(0.0, 9), (0.10, 8), (0.22, 22), (0.33, 34), (0.45, 20), (0.55, 9), (0.66, 26), (0.78, 40), (0.88, 18)], 1.0, 0.03, 4.0, 0.56).line(); r = np.random.default_rng(4); ins = -1.0 if t.k.sum() < 0 else 1.0; t.kind = np.zeros(t.n); 
    def nat(X, Z, dist, sd, i, sh): e = dist * np.sign(sd) * ins; f = fbm(sh, 26, 3, 5); inn = t.P[i, 1] + 6 + 95 * smooth(10, 330, e) + f * (6 + 30 * smooth(20, 200, e)) + 14 * smooth(6, 34, e); out = t.P[i, 1] * (1 - smooth(4, 42, -e)) - 9 * smooth(10, 60, -e) + f * 7 * smooth(4, 20, -e) * smooth(95, 40, -e) + np.maximum(0, fbm(sh, 14, 9, 3) - 0.75) * 34 * smooth(20, 60, -e) * smooth(230, 120, -e); return np.where(e > 0, inn, out)
    t.land(nat, soft=34, near=4); lanes(t, (2303 - 200, 2303 + 200, 1, 3.6, "dirt", 1.5), (3734 - 200, 3734 + 200, 1, 3.6, "dirt", 1.0)); info = dict(name="Cape Solano", theme="coast", sun=[-0.62, 0.30, -0.45], inside=ins, laps=2)
    # the tunnel: land closes over the road, with a clean hole for the tube
    a, b = 0.345, 0.405; i0, i1 = int(a * t.n), int(b * t.n); t.kind[i0:i1] = 1; pre = (t.dist < 60) & (t.idx > i0 + 1) & (t.idx < i1 - 1); w = np.clip(1 - t.dist / 60, 0, 1) ** 0.4; t.H = np.where(pre, np.maximum(t.H, t.P[t.idx, 1] + 13 + 14 * w), t.H); cx, cz = np.meshgrid(t.gx[:-1] + 5, t.gz[:-1] + 5); dd, ii, _ = t.side(np.stack([cx.ravel(), cz.ravel()], 1)); t.hole = (dd < t.half + 13) & (ii >= i0 - 2) & (ii <= i1 + 1); info["tunnels"] = [[i0 * t.ds, i1 * t.ds]]
    O = []; t.keep = []; info["wires"] = []; info["ramps"] = []; info["events"] = [dict(kind="wave", s=150, side=int(-ins)), dict(kind="rocks", s=505, side=int(ins)), dict(kind="wave", s=838, side=int(-ins)), dict(kind="rocks", s=1800, side=int(ins)), dict(kind="wave", s=2100, side=int(-ins)), dict(kind="rocks", s=3040, side=int(ins)), dict(kind="swing", s=3330, side=int(ins))]
    posts(t, O, info, ((330, ins, "station"), (1290, ins, "bay"), (2440, -ins, "bay"), (2740, ins, "station"), (3560, -ins, "bay"), (3900, -ins, "bay")))
    p = t.P[int(3330 / t.ds)] + t.R[int(3330 / t.ds)] * ins * (t.half + 6.5); pad(t, p[0], p[2], 7, p[1]); t.keep.append((p[0], p[2], 6)); house(t, O, "lighthouse", 1975, -ins, 26, 7, 1.0)
    for s, name, off, up, turn, size in ((90, "villa", 19, 3.0, 0, 1), (210, "cottage", 14, 2.0, 0.2, 1), (395, "villa", 21, 4.5, 0.1, 1.05), (420, "cottage", 40, 13, -0.3, 1), (700, "cottage", 13, 1.6, 0, 1.1), (735, "villa", 22, 3.5, -0.15, 1), (775, "villa", 40, 14, 0.2, 1), (905, "cottage", 15, 2.5, 0.1, 1), (1130, "villa", 20, 4, 0, 1), (1180, "cottage", 38, 15, 0.4, 1), (1240, "cottage", 14, 2.4, -0.1, 1), (1880, "villa", 21, 4, 0.1, 1), (2560, "villa", 20, 3, 0, 1), (2720, "cottage", 14, 2, 0, 1), (2760, "villa", 21, 4, 0.1, 1), (2805, "cottage", 40, 15, -0.2, 1), (3110, "villa", 22, 4, 0, 1), (3480, "villa", 22, 4, 0, 1), (3990, "cottage", 14, 2, 0, 1), (4060, "villa", 20, 3, 0.1, 1)):
        house(t, O, name, s, ins, off, 9 if name == "villa" else 6.5, up, turn, size)
        if t.keep and t.keep[-1][2] in (9, 6.5):
            for q in (-13, 12): by(t, O, "cypress", s + q, ins, off - 4 + r.uniform(-1, 1), 0, r.uniform(0.8, 1.15))
            by(t, O, "bloom", s + 7, ins, 4.2, 0.2, 1.2)
    for s, side in ((640, ins), (2850, ins), (3960, -ins)): by(t, O, "stop", s, side, 4.0, 0, 1, None, 0.0, 0.0); by(t, O, "bench", s + 6, side, 3.4, 0, 1, None, 0, 0.0)
    line(t, info, O, 330, 1390, ins, 4.6); line(t, info, O, 1700, 2090, ins, 4.6); line(t, info, O, 2540, 3300, ins, 4.6)
    for s in np.arange(1700, 1960, 6.6): by(t, O, "hedge", s, ins, 3.4, math.pi / 2, 1.0)
    for s in np.arange(690, 930, 6.6): by(t, O, "hedge", s, ins, 3.2, math.pi / 2, 1.0)
    verge(t, O, r, ["tuft", "tuft", "dry", "agave", "bush"], 5.5); verge(t, O, r, ["tuft", "dry"], 4.0, (-1, 1), 2.6, 4.0, (0.6, 1.1))
    for s in np.arange(20, t.len, 21):
        if t.kind[int(s / t.ds) % t.n]: continue
        if fbmd(s, 300, 1) > -0.1: x, y, z, w = beside(t, s, -ins, 4.2 + r.uniform(0, 1.2)); O.append(["palm", x, y - 0.2, z, r.uniform(0, 6.28), *([r.uniform(0.85, 1.25)] * 3)]) if y > 2 else None
        if fbmd(s, 260, 7) > 0.0: x, y, z, w = beside(t, s + 9, ins, 4.6 + r.uniform(0, 2)); O.append(["palm", x, y - 0.2, z, r.uniform(0, 6.28), *([r.uniform(0.8, 1.2)] * 3)])
    scatter(t, O, r, 520, lambda x, z, d, e, y: e * ins > 9 and y > 4 and d < 330, [("pine", 0.75, 1.35, 5), ("cypress", 0.7, 1.3, 2), ("bush", 1.0, 2.2, 4), ("scrub", 1.0, 2.0, 3), ("rock", 0.6, 2.2, 2)], "9a8468"); scatter(t, O, r, 90, lambda x, z, d, e, y: e * ins < -8 and -3 < y < 12 and d < 190, [("rock", 1.0, 3.6, 1), ("rock2", 0.8, 2.6, 1)], "8d7a62")
    for _ in range(400):
        x, z = r.uniform(t.gx[0] + 60, t.gx[-1] - 60), r.uniform(t.gz[0] + 60, t.gz[-1] - 60); d, i, e = t.side(np.array([[x, z]]))
        if e[0] * ins < 0 and 90 < d[0] < 260 and t.height(x, z)[0] < -5 and sum(o[0] == "yacht" for o in O) < 9: O.append(["yacht", x, 0, z, r.uniform(0, 6.28), *([r.uniform(0.9, 1.7)] * 3)])
    for _ in range(600):
        x, z = r.uniform(t.gx[0] + 60, t.gx[-1] - 60), r.uniform(t.gz[0] + 60, t.gz[-1] - 60); d, i, e = t.side(np.array([[x, z]]))
        if e[0] * ins < 0 and 60 < d[0] < 330 and t.height(x, z)[0] < -4 and sum(o[0] == "sail" for o in O) < 22: O.append(["sail", x, 0, z, r.uniform(0, 6.28), *([r.uniform(0.9, 1.5)] * 3)])
    dressing(t, O, info, r); O[:] = [o for o in O if o[0] in ("cushion", "way") or all(l.free(o) for l in t.lanes)]; info["boards"] = [b for b in info["boards"] if all(l.kd.query([b[0], b[2]])[0] > l.half + 9 for l in t.lanes)]; L, t.lw = t.light(info["sun"], O); L[:, [j for j in range(L.shape[1]) if t.kind[int(j / L.shape[1] * t.n)]]] = 0; green = smooth(0.0, 0.5, fbm(t.H.shape, 9, 30, 3) * 0.6 + 0.35) * smooth(3, 8, t.H); save(t, info, O, L, None, green); return t, info, O
def fbmd(s, cell, seed): r = np.random.default_rng(seed); g = r.normal(size=64); x = s / cell; i = int(x) % 64; f = x - int(x); f = f * f * (3 - 2 * f); return g[i] * (1 - f) + g[(i + 1) % 64] * f
def scatter(t, O, r, n, ok, kinds, rockcol):
    w = np.array([k[3] for k in kinds], float); w /= w.sum(); got = 0; tries = 0
    while got < n and tries < 60:
        tries += 1; X = np.stack([r.uniform(t.gx[1], t.gx[-2], 400), r.uniform(t.gz[1], t.gz[-2], 400)], 1); d, i, e = t.side(X); Y = t.height(X[:, 0], X[:, 1]); near = r.random(400) < np.exp(-np.maximum(d - 40, 0) / 70)
        for (x, z), dd, ee, y, q in zip(X, d, e, Y, near):
            if q and got < n and dd > t.half + 5 and ok(x, z, dd, ee, y) and all((x - a) ** 2 + (z - b) ** 2 > (c + 1.5) ** 2 for a, b, c in t.keep): k = kinds[r.choice(len(kinds), p=w)]; g = r.uniform(k[1], k[2]); 
            else: continue
            if k[0].startswith("rock") and dd < t.half + 4 + 2.6 * g: continue
            O.append([k[0], x, y - 0.15 * g, z, r.uniform(0, 6.28), g, g * r.uniform(0.8, 1.2), g]); got += 1
def dressing(t, O, info, r):
    # arrows outside the corners, tyre stacks, boards on the straights, the start
    for l in t.lanes:          # where a short cut begins and ends
        for k, a in ((l.g, 0), (l.n - 1 - l.g, math.pi)): m = (l.P[k] + l.R[k] * -l.side * (l.half + 1.85)); O.append(["cushion", m[0], m[1] - 0.05, m[2], math.atan2(l.T[k, 0], l.T[k, 2]) * 1.0 + a, 1, 1, 1])
        k = max(l.g - 9, 1); m = l.P[k] + l.R[k] * l.side * (l.half + 2.4); O.append(["way", m[0], m[1] - 0.2, m[2], math.atan2(l.T[k, 0], l.T[k, 2]) , -l.side, 1, 1])
    s = 0.0
    while s < t.len:
        i = int(s / t.ds) % t.n
        if abs(t.k[i]) > 1 / 190 and t.v[(i - 3) % t.n] < 66 and not getattr(t, "kind", np.zeros(t.n))[i] and spare(t, *t.at(np.array(s), np.array(-np.sign(t.k[i]) * (t.half + 2.6)))[[0, 2]], 0.5): x, y, z, w = beside(t, s, -np.sign(t.k[i]), 2.6); p = t.at(np.array(s), np.array(-np.sign(t.k[i]) * (t.half + 2.6))); O.append(["chevron", p[0], p[1] - 0.3, p[2], t.yaw(s) + math.pi, 1.0 * (1 if t.k[i] > 0 else -1), 1, 1]); s += 26
        else: s += 8
    p = t.P[0]; O.append(["gantry", p[0], p[1], p[2], t.yaw(0), (t.half + 2.6) / 13.4, 1, 1]); last = -999; info["boards"] = []; k = 0
    for s in np.arange(60, t.len - 60, 12):
        i = int(s / t.ds) % t.n
        if s - last > 230 and np.abs(np.take(t.k, range(i - 2, i + 6), mode="wrap")).max() < 1 / 420 and not getattr(t, "kind", np.zeros(t.n))[i] and all(abs(s - e["s"]) > 60 for e in info["events"]):
            side = 1 if k % 2 else -1; x, y, z, w = beside(t, s, side, 10.5)
            if clear(t, x, z, 8) and spare(t, x, z, 6) and abs(y - t.P[i, 1]) < 9: O.append(["boardframe", x, y - 0.3, z, t.yaw(s) + math.pi - side * 0.5, 1, 1, 1]); info["boards"].append([round(v, 2) for v in (x, y - 0.3, z, t.yaw(s) + math.pi - side * 0.5)] + [k % 6]); last = s; k += 1
@track
def canyon():
    t = Track("canyon", [(-400, 0, 160), (200, -60, 200), (560, -200, 150), (860, 60, 180), (700, 360, 110), (420, 260, 110), (260, 480, 120), (480, 760, 150), (120, 900, 170), (-180, 640, 130), (-420, 800, 140), (-700, 520, 180), (-500, 260, 110), (-720, 60, 120)], 10.8, [(0.0, 20), (0.12, 14), (0.24, 34), (0.36, 48), (0.47, 24), (0.58, 12), (0.70, 30), (0.82, 44), (0.92, 26)], 0.86, 0.02, 4.0, 0.62).line(); r = np.random.default_rng(8); t.kind = np.zeros(t.n)
    def nat(X, Z, dist, sd, i, sh): f = fbm(sh, 34, 21, 5); g = fbm(sh, 13, 40, 4); wall = smooth(14, 48, dist + g * 14); hill = 24 + f * 20 + 44 * wall * smooth(-0.9, 0.35, f + 0.25 * g); st = 15.0; q = hill / st; fl = np.floor(q); fr = q - fl; return (fl + smooth(0.62, 0.98, fr) * 0.9 + fr * 0.1) * st * 0.72 + t.P[i, 1] * 0.55 * smooth(400, 40, dist)
    t.land(nat, soft=30, near=6); lanes(t, (1367 - 180, 1367 + 180, 1, 3.8, "dirt", 0.0), (2383 - 200, 2383 + 200, 1, 3.8, "dirt", 2.0)); info = dict(name="Red Mesa Run", theme="canyon", sun=[0.55, 0.42, -0.45], inside=1, laps=2, tunnels=[]); O = []; t.keep = []; info["wires"] = []; info["ramps"] = []; info["events"] = [dict(kind="rocks", s=585, side=1), dict(kind="twister", s=930, side=-1), dict(kind="twister", s=1960, side=1), dict(kind="rocks", s=2560 + 260, side=-1), dict(kind="train", s=3384, side=1), dict(kind="rocks", s=3860, side=-1)]
    cross(t, O, 3384); posts(t, O, info, ((420, 1, "bay"), (800, -1, "station"), (1330, -1, "bay"), (2230, -1, "bay"), (2600, -1, "station"), (3090, 1, "bay")))
    for name, s, side, off, rr, up, turn in (("fuel", 1010, -1, 19, 21, 0.2, 0), ("motel", 1755, 1, 19, 15, 0.3, 0), ("shack", 110, 1, 15, 7, 1, 0.1), ("shack", 165, 1, 17, 7, 1.5, -0.2), ("shack", 2640, -1, 15, 7, 1, 0.2), ("shack", 3090, 1, 14, 7, 1, 0), ("shack", 3320, -1, 16, 7, 0.6, 0.3), ("shack", 3625, 1, 15, 7, 1, 0)): house(t, O, name, s, side, off, rr, up, turn)
    for s, side, off in ((190, -1, 16), (1130, -1, 15), (2115, -1, 17), (3150, 1, 16)): by(t, O, "windpump", s, side, off, 0.6)
    house(t, O, "tower", 850, 1, 24, 8, 1.0)
    for s, side, off, c in ((1003, -1, 15.5, "c9b48a"), (1016, -1, 19.5, "7fa3b4"), (1743, 1, 11.5, "b5523c"), (1751, 1, 11.5, "e2ddd0"), (1766, 1, 11.5, "4f6d6a"), (120, 1, 8.5, "8a7a5a"), (3095, 1, 7.5, "a8b8b0"), (3330, -1, 8.5, "c0653c")): i = int(s / t.ds); q = t.P[i] + t.R[i] * side * (t.half + off); O.append(["van", q[0], float(t.height(q[0], q[2])[0]) + 0.02, q[2], t.yaw(s) + r.uniform(-0.2, 0.2) + (0 if s > 500 else 1.2), 1, 1, 1, c])
    line(t, info, O, 20, 820, -1, 5.0, 44); line(t, info, O, 1560, 2170, 1, 5.0, 44); line(t, info, O, 2590, 3340, 1, 5.0, 44)
    for s0, s1, side in ((60, 420, 1), (1640, 1900, -1), (2600, 2900, 1), (3040, 3280, -1)): [by(t, O, "fence", s, side, 4.2, 0) for s in np.arange(s0, s1, 6.6)]
    for s, side in ((104, 1), (1000, -1), (3086, 1), (2634, -1)): [by(t, O, "barrel", s + r.uniform(-4, 4), side, r.uniform(5, 7.5), 0, 1.0, c) for c in ("a8432e", "3f6b7a", "8d8a80")]; by(t, O, "crates", s + 6, side, 6.5, r.uniform(0, 3))
    verge(t, O, r, ["dry", "dry", "scrub", "agave", "tuft"], 5.5); verge(t, O, r, ["dry", "scrub"], 5.0, (-1, 1), 2.6, 4.4, (0.6, 1.1)); scatter(t, O, r, 760, lambda x, z, d, e, y: d < 300, [("cactus", 0.7, 1.4, 3), ("scrub", 0.8, 1.9, 6), ("agave", 0.9, 1.9, 3), ("dry", 1.0, 1.8, 4), ("rock", 0.5, 2.4, 4), ("rock2", 0.6, 2.4, 2)], "b06a44")
    for q in (0.17, 0.655): s = q * t.len; p = t.P[int(q * t.n)]; O.append(["arch", p[0], p[1] - 3, p[2], t.yaw(s), 1, 1, 1])
    dressing(t, O, info, r); O[:] = [o for o in O if o[0] in ("cushion", "way") or all(l.free(o) for l in t.lanes)]; info["boards"] = [b for b in info["boards"] if all(l.kd.query([b[0], b[2]])[0] > l.half + 9 for l in t.lanes)]; L, t.lw = t.light(info["sun"], O); save(t, info, O, L, None, smooth(-0.2, 0.9, fbm(t.H.shape, 12, 60, 3))); return t, info, O
@track
def neon():
    t = Track("neon", [(-300, 0, 90), (420, 0, 75), (420, 260, 60), (640, 260, 70), (640, 600, 110), (200, 660, 90), (60, 420, 70), (-150, 420, 62), (-150, 640, 75), (-430, 600, 110), (-480, 200, 130)], 10.8, [(0.0, 3), (0.15, 3), (0.27, 7), (0.40, 3), (0.52, 9), (0.64, 4), (0.76, 3), (0.88, 6)], 1.06, 0.045, 4.0, 0.85).line(); r = np.random.default_rng(12); t.kind = np.zeros(t.n)
    t.land(lambda X, Z, dist, sd, i, sh: t.P[i, 1] * smooth(200, 60, dist) + 2.0 - 9 * smooth(110, 130, Z - 640 * 1.06 - 30), soft=90, near=10, drop=0.9); lanes(t, (1071 - 152, 1071 + 158, 1, 3.6, "alley", 0.0), (2551 - 152, 2551 + 158, 1, 3.6, "alley", 0.0)); info = dict(name="Neon Quay", theme="neon", sun=[0.3, 0.8, 0.4], inside=1, laps=2, tunnels=[]); O = []; B = []; t.keep = []; info["wires"] = []; info["ramps"] = []; info["events"] = [dict(kind="burst", s=185, side=1), dict(kind="swing", s=735, side=1), dict(kind="tram", s=1290, side=1), dict(kind="burst", s=1660, side=-1), dict(kind="burst", s=2000, side=1), dict(kind="tram", s=3085, side=-1), dict(kind="burst", s=3360, side=1)]; cross(t, O, 1290, 33); cross(t, O, 3085, 33); posts(t, O, info, ((520, -1, 'station'), (980, -1, 'bay'), (1520, 1, 'bay'), (2240, -1, 'station'), (2900, -1, 'bay'), (3480, -1, 'bay'))); p = t.P[int(735 / t.ds)] + t.R[int(735 / t.ds)] * (t.half + 9.5); t.keep.append((p[0], p[2], 6)); 
    for l in t.lanes: l.light = np.full((3, l.n), 0.5)
    tram_ = [(t.P[int(s / t.ds)], t.R[int(s / t.ds)], t.T[int(s / t.ds)]) for s in (1290, 3085)]; open_ = lambda q: all(abs((q - a) @ c) > 9.0 or abs((q - a) @ b) > 62 for a, b, c in tram_) and all(math.hypot(q[0] - a, q[2] - b) > c + (3 if c == 6 else 1) for a, b, c in t.keep if c in (6, 15, 9)); W = 2048; Hh = 40; glow = np.zeros((2 * Hh, W, 3)); nl = int(t.len / 2); lw = t.lw = t.half + 2.5; nd = int(2 * lw); lit = np.zeros((nd, nl, 3)); ds, dd = np.arange(nl) * t.len / nl, (np.arange(nd) + 0.5) - lw
    def hex3(c): return np.array([int(c[i:i + 2], 16) / 255 for i in (0, 2, 4)]) ** 2.0
    def shine(s, d, col, a, ss, sd): q = (ds - s + t.len / 2) % t.len - t.len / 2; lit[:] += (np.exp(-(q / ss) ** 2)[None, :] * np.exp(-((dd - d) / sd) ** 2)[:, None])[:, :, None] * np.array(col) * a
    def mirror(s, side, h0, h1, wide, col, a):
        # what the wet road shows: rows = height (0 to 40 m), one half for each side
        x0 = (s - wide / 2) / t.len * W; q = (np.arange(W) - x0) % W; m = np.clip(np.minimum(q + 0.5, wide / t.len * W - q + 0.5), 0, 1) * (q < wide / t.len * W + 2); hh = (np.arange(Hh) + 0.5) / Hh * 40; v = np.clip(np.minimum(hh - h0 + 0.5, h1 - hh + 0.5), 0, 1); o = 0 if side < 0 else Hh; glow[o:o + Hh] = np.maximum(glow[o:o + Hh], (v[:, None] * m[None])[:, :, None] * np.array(col) * a)
    NEON = ["ff2a6d", "05d9e8", "ffd319", "b14bff", "2bff88", "ff6b1a", "3a7bff", "ff3df0"]; signs = []
    for side in (-1, 1):
        s = 6.0
        while s < t.len - 8:
            w = r.uniform(17, 34); dep = r.uniform(18, 30); h = r.choice([18, 26, 36, 52, 74, 100], p=[.15, .25, .22, .18, .12, .08]) * r.uniform(0.85, 1.15); c = s + w / 2; i = int(c / t.ds) % t.n; set_ = 6.5; p = t.P[i] + t.R[i] * side * (t.half + set_ + dep / 2); X, Z = t.T[i], t.R[i]; cs = [p + X * a * w / 2 + Z * b * dep / 2 for a in (-1, 0, 1) for b in (-1, 0, 1)]
            if all(t.kd.query([q[0], q[2]])[0] > t.half + set_ - 1.6 for q in cs) and all(l.kd.query([q[0], q[2]])[0] > l.half + 3.4 for q in cs for l in t.lanes) and all(open_(q) for q in cs) and all(abs(p[0] - b[1]) + abs(p[2] - b[3]) > 14 for b in B) and not (p[2] > 640 * 1.06 + 40):
                seed = r.random(); y = float(t.height(p[0], p[2])[0]); B.append(["build", p[0], y - 1.0, p[2], t.yaw(c) + (math.pi / 2 if side > 0 else -math.pi / 2), w - 0.6, h, dep, seed, side]); mirror(c, side, 0, 4.4, w - 1.5, hex3(["ffd9a0", "ff9ac0", "9fe8ff", "fff0c8"][int(seed * 40) % 4]), 0.75); mirror(c, side, 6, min(h, 40), w - 2, hex3(["ffcf8a", "a9c8ff", "ffe6c0"][int(seed * 90) % 3]), 0.10); shine(c, side * (t.half + 2), hex3(["ffd9a0", "ff9ac0", "9fe8ff", "fff0c8"][int(seed * 40) % 4]), 0.16, w * 0.4, 5)
                for slot in r.permutation(3)[:r.integers(1, 4)]:
                    col = NEON[r.integers(8)]; kind = r.integers(12); q = c + (slot - 1) * w / 3; j = int(q / t.ds) % t.n; tall = r.random() < 0.55; hh = r.uniform(7, 12) if tall else r.uniform(5.2, 7.5); sz = (2.0, 7.0) if tall else (min(7.5, w / 3 - 0.6), min(7.5, w / 3 - 0.6) * 0.3); base = t.P[j] + t.R[j] * side * (t.half + set_ - (1.3 if tall else 0.25)); signs.append([round(float(v), 2) for v in (base[0], t.P[j, 1] + hh, base[2])] + [round(t.yaw(q) + (math.pi if tall else (math.pi / 2 if side > 0 else -math.pi / 2)), 3), sz[0], sz[1], int(kind), col, int(tall)]); mirror(q, side, hh - sz[1] / 2, hh + sz[1] / 2, 1.2 if tall else sz[0], hex3(col), 1.0); shine(q, side * (t.half + 1), hex3(col), 0.22, 7, 6)
                s += w + (r.uniform(1, 3) if r.random() < 0.8 else 9)
            else: s += 7
    for _ in range(1500):
        x, z = r.uniform(t.gx[4], t.gx[-5]), r.uniform(t.gz[4], 640 * 1.06 + 20); d = t.kd.query([x, z])[0]
        if d < t.half + 48 or d > 300 or len(B) > 330 or min(abs(x - b[1]) + abs(z - b[3]) for b in B) < 46 or not all(open_(np.array([x + a, 0, z + b])) for a in (-20, 0, 20) for b in (-20, 0, 20)) or any(l.kd.query([x, z])[0] < 32 for l in t.lanes): continue
        B.append(["build", x, float(t.height(x, z)[0]) - 1, z, r.integers(4) * math.pi / 2, r.uniform(24, 40), r.uniform(50, 190), r.uniform(24, 40), r.random(), 0])
    for j, s in enumerate(np.arange(14, t.len, 34)):
        side = 1 if j % 2 else -1; p = t.at(np.array(s), np.array(side * (t.half + 2.1))); side_ = side; near = any(-7 < s - q['s'] < 16 and q['side'] == side for q in info['posts'])
        if near: continue
        O.append(["lamp", p[0], p[1] - 0.1, p[2], t.yaw(s) + (0 if side < 0 else math.pi), 1, 1, 1]); warm = np.array([1.0, 0.72, 0.42]); shine(s, side * (t.half - 1.0), warm, 0.62, 8.5, 6.0); mirror(s, side, 8.6, 10.4, 2.2, warm, 1.0)
    # life on the pavement: 5 m of it between the wall and the houses
    COATS = ["8a2f3c", "2f4a6e", "d8c9a8", "3c5a48", "b0762c", "56406e", "c4ccd4", "22262e"]; dy = 0.14
    for side in (-1, 1):
        s = 10.0
        while s < t.len - 6:
            q = r.random(); near_ = lambda k: abs((s - 17 * (side > 0) - 14 + k) % 34 - 17) 
            if q < 0.30: by(t, O, "tree", s, side, 3.3, r.uniform(0, 6), r.uniform(0.85, 1.1), None, 0, dy)
            elif q < 0.42: [by(t, O, "vending", s + k * 1.15, side, 5.6, 0, 1, c, 0, dy) for k, c in zip(range(r.integers(1, 4)), ("ffffff", "ff9a9a", "9ac8ff"))]
            elif q < 0.52: by(t, O, "stall", s, side, 4.6, 0, 1, None, 0, dy); [by(t, O, "folk%d" % r.integers(1, 4), s + k, side, 2.75, math.pi + r.uniform(-0.4, 0.4), r.uniform(0.94, 1.06), COATS[r.integers(8)], 0, dy) for k in (-0.8, 0.6)]
            elif q < 0.58: by(t, O, "stop", s, side, 4.0, 0, 1, None, 0, dy); by(t, O, "folk2", s + 0.6, side, 3.5, r.uniform(-0.5, 0.5), 1, COATS[r.integers(8)], 0, dy)
            elif q < 0.64: by(t, O, "bench", s, side, 3.6, 0, 1, None, 0, dy)
            for _ in range(r.integers(0, 4)): by(t, O, "folk%d" % r.integers(1, 4), s + r.uniform(3, 9), side, r.uniform(2.6, 5.0), r.uniform(-0.7, 0.7) if r.random() < 0.75 else r.uniform(0, 6.28), r.uniform(0.92, 1.07), COATS[r.integers(8)], 0, dy)
            s += r.uniform(9, 15)
    for s, side in ((560, -1), (560, 1), (820, -1), (1330, -1), (1430, 1), (1810, -1), (2090, 1), (2760, -1), (3180, 1), (3450, 1)): by(t, O, "lights", s, side, 2.0, 0, 1, None, 0, dy)
    info["strings"] = [[s, 8.2 + 0.6 * (k % 2)] for a, b in ((60, 340), (1700, 1790), (2140, 2330), (2780, 2880)) for k, s in enumerate(np.arange(a, b, 22).tolist())]; info["mono"] = [3215.0, 560.0, -1, 3.9, 9.4]
    info["signs"] = signs; dressing(t, O, info, r); O = [o for o in O if o[0] != "boardframe" and (o[0] in ("cushion", "way") or all(l.free(o) for l in t.lanes))]; info["boards"] = [];
    t.vis = np.ones(t.H.shape); t.ao = np.ones(t.H.shape); save(t, info, O + B, np.sqrt(np.clip(lit + 0.03, 0, 1)), np.sqrt(np.clip(gaussian_filter(glow, (0.5, 0.6, 0)), 0, 1))); return t, info, O + B
@track
def hollow():          # a road over the snow: along a frozen lake, through a village, up to the pass and down again. The hill is outside, the lake inside
    t = Track("hollow", [(-520, -200, 190), (-120, -350, 210), (240, -250, 170), (540, -420, 140), (860, -260, 170), (800, 60, 140), (540, 140, 105), (600, 420, 150), (880, 580, 160), (660, 850, 170), (310, 700, 125), (40, 880, 160), (-290, 740, 150), (-250, 440, 105), (-540, 390, 140), (-740, 90, 180)], 10.8, [(0.0, 12), (0.10, 9), (0.20, 14), (0.31, 34), (0.40, 24), (0.50, 44), (0.60, 64), (0.70, 50), (0.80, 30), (0.90, 16)], 0.92, 0.02, 4.0, 0.66).line(); r = np.random.default_rng(23); lake = 1.0 if t.k.sum() > 0 else -1.0; hill = -lake; t.kind = np.zeros(t.n); LAKE = 3.0
    def nat(X, Z, dist, sd, i, sh): e = dist * np.sign(sd) * hill; f = fbm(sh, 28, 3, 5); g = np.abs(fbm(sh, 18, 31, 4)); up = t.P[i, 1] + 4 + 118 * smooth(12, 330, e) + f * (5 + 34 * smooth(24, 220, e)) + 12 * smooth(6, 40, e) + 26 * smooth(0.5, 0.0, g) * smooth(40, 200, e); down = LAKE + (t.P[i, 1] - LAKE) * (1 - smooth(6, 120, -e)) ** 1.3 + f * 6 * smooth(8, 40, -e) * smooth(150, 60, -e); return np.where(e > 0, up, np.maximum(down, LAKE))
    t.land(nat, soft=36, near=5); lanes(t, *[(s - 200, s + 200, lake, 3.7, "dirt", 0.8) for s in (1430, 3420)]); info = dict(name="White Hollow", theme="snow", sun=[-0.70, 0.24, 0.30], inside=hill, laps=2, lake=LAKE); info["tunnels"] = []
    a, b = 0.435, 0.485; i0, i1 = int(a * t.n), int(b * t.n); t.kind[i0:i1] = 1; pre = (t.dist < 60) & (t.idx > i0 + 1) & (t.idx < i1 - 1); w = np.clip(1 - t.dist / 60, 0, 1) ** 0.4; t.H = np.where(pre, np.maximum(t.H, t.P[t.idx, 1] + 13 + 15 * w), t.H); cx, cz = np.meshgrid(t.gx[:-1] + 5, t.gz[:-1] + 5); dd, ii, _ = t.side(np.stack([cx.ravel(), cz.ravel()], 1)); t.hole = (dd < t.half + 13) & (ii >= i0 - 2) & (ii <= i1 + 1); info["tunnels"] = [[i0 * t.ds, i1 * t.ds]]
    O = []; t.keep = []; info["wires"] = []; info["ramps"] = []; at = lambda q: q * t.len; h = int(hill); info["events"] = [dict(kind="slide", s=at(0.135), side=h), dict(kind="rocks", s=at(0.255), side=h), dict(kind="slide", s=at(0.385), side=h), dict(kind="slide", s=at(0.575), side=h), dict(kind="train", s=at(0.715), side=h), dict(kind="slide", s=at(0.86), side=h)]; cross(t, O, at(0.715))
    posts(t, O, info, ((at(0.07), hill, "station"), (at(0.30), hill, "bay"), (at(0.53), -hill, "bay"), (at(0.64), hill, "station"), (at(0.79), -hill, "bay"), (at(0.93), hill, "bay")))
    for q, off, up, turn, size in ((0.015, 17, 1.4, 0, 1), (0.026, 34, 9, 0.2, 0.95), (0.040, 16, 1.2, -0.12, 1.05), (0.052, 35, 10, 0.15, 1), (0.175, 17, 2, 0.1, 1), (0.190, 34, 9, -0.2, 1), (0.205, 16, 1.5, 0, 1), (0.335, 18, 2, 0, 1), (0.505, 17, 1.5, 0.1, 1), (0.618, 16, 1.5, 0, 1.1), (0.660, 18, 2, -0.1, 1), (0.672, 36, 10, 0.2, 0.95), (0.770, 17, 2, 0, 1), (0.895, 17, 1.5, 0.1, 1), (0.905, 35, 9, -0.1, 1), (0.972, 16, 1.4, 0, 1), (0.985, 33, 8, 0.2, 1)): house(t, O, "chalet", at(q), hill, off, 8, up, turn, size)
    for q, side in ((0.022, hill), (0.182, hill), (0.665, hill), (0.90, hill)): by(t, O, "stop", at(q), side, 4.0, 0, 1, None, 0, 0.0); by(t, O, "bench", at(q) + 6, side, 3.4, 0, 1, None, 0, 0.0)
    for q, side in ((0.235, -hill), (0.60, hill), (0.955, -hill)): i = int(at(q) / t.ds); p = t.P[i] + t.R[i] * side * (t.half + 5.6); (pad(t, p[0], p[2], 5, p[1] - 0.1), t.keep.append((p[0], p[2], 5)), O.append(["plough", p[0], p[1] - 0.05, p[2], t.yaw(at(q)) + 0.12, 1, 1, 1])) if spare(t, p[0], p[2], 4) else print("   no room for a plough", q)
    line(t, info, O, at(0.0), at(0.24), hill, 5.0, 42); line(t, info, O, at(0.60), at(0.70), hill, 5.0, 42); line(t, info, O, at(0.76), at(0.99), hill, 5.0, 42)
    # the cable car: from the shore up over the road to the ridge, rope on both sides of its masts
    i = int(at(0.112) / t.ds); p, q = t.P[i], t.R[i] * hill; way = [p + q * k for k in (-150, -70, 26, 120, 230, 330)]; way = [[float(v[0]), float(t.height(v[0], v[2])[0]), float(v[2])] for v in way]; yaw_ = math.atan2(q[0], q[2]); [O.append(["pylon", v[0], v[1], v[2], yaw_, 1, 1, 1]) or t.keep.append((v[0], v[2], 4)) for v in way]; info["lift"] = [[round(v[0], 2), round(v[1] + 14.9, 2), round(v[2], 2)] for v in way]; info["lift_yaw"] = round(yaw_, 4)
    n = 0
    for _ in range(3000):          # small huts of those who fish through the ice
        x, z = r.uniform(t.gx[0] + 60, t.gx[-1] - 60), r.uniform(t.gz[0] + 60, t.gz[-1] - 60); d, j, e = t.side(np.array([[x, z]]))
        if n < 9 and e[0] * hill < 0 and 90 < d[0] < 260 and t.height(x, z)[0] < LAKE + 0.05 and spare(t, x, z, 14): O.append(["hut", x, LAKE - 0.1, z, r.uniform(0, 6.28), 1, 1, 1]); t.keep.append((x, z, 12)); n += 1
    verge(t, O, r, ["drift", "drift2", "drift", "fir2"], 11.0, (-1, 1), 3.4, 6.4, (0.7, 1.15)); O[:] = [[*o[:4], (t.yaw(t.kd.query([o[1], o[3]])[1] * t.ds) + r.uniform(-0.15, 0.15)), *o[5:]] if o[0] in ("drift", "drift2") else o for o in O]
    scatter(t, O, r, 560, lambda x, z, d, e, y: y > LAKE + 1.2 and d > t.half + 7 and d < 330, [("fir", 0.8, 1.3, 6), ("fir2", 0.8, 1.35, 4), ("fir3", 0.8, 1.2, 3), ("rock", 0.7, 2.2, 1)], "6b7280")
    dressing(t, O, info, r); O[:] = [o for o in O if o[0] in ("cushion", "way") or all(l.free(o) for l in t.lanes)]; info["boards"] = [b for b in info["boards"] if all(l.kd.query([b[0], b[2]])[0] > l.half + 9 for l in t.lanes)]; L, t.lw = t.light(info["sun"], O); L[:, [j for j in range(L.shape[1]) if t.kind[int(j / L.shape[1] * t.n)]]] = 0; wood = smooth(-0.35, 0.45, fbm(t.H.shape, 9, 30, 3)) * smooth(LAKE + 2, LAKE + 9, t.H); save(t, info, O, L, None, wood); return t, info, O
@track
def works():          # a steelworks at night: long straights between halls, square corners, liquid steel in open runners beside the road
    t = Track("works", [(-560, -230, 95), (-160, -300, 150), (120, -250, 70), (170, -40, 85), (560, -60, 100), (690, 180, 90), (520, 400, 75), (250, 350, 80), (170, 640, 95), (-180, 680, 90), (-250, 430, 65), (-520, 420, 100), (-660, 100, 130)], 11.2, [(0.0, 4), (0.12, 4), (0.24, 8), (0.36, 13), (0.47, 8), (0.58, 4), (0.70, 6), (0.82, 11), (0.92, 6)], 1.10, 0.03, 4.0, 0.80).line(); r = np.random.default_rng(41); t.kind = np.zeros(t.n)
    t.land(lambda X, Z, dist, sd, i, sh: t.P[i, 1] * smooth(230, 60, dist) + 3.0 + 7 * fbm(sh, 22, 9, 4) * smooth(60, 200, dist), soft=90, near=26, drop=0.35)
    info = dict(name="Ironworks", theme="works", sun=[0.4, 0.55, -0.3], inside=1, laps=2, tunnels=[], wires=[], ramps=[], strings=[], signs=[], boards=[]); O = []; t.keep = []; at = lambda q: q * t.len; W = 2048; Hh = 40; K = np.abs(t.k)
    lanes(t, *[(s - 170, s + 170, sd, 3.9, "alley", 0.0) for s, sd in LANES_WORKS(t)])
    for l in t.lanes: l.light = np.full((3, l.n), 0.55)
    info["events"] = [dict(kind=k, s=round(at(q), 1), side=sd) for k, q, sd in (("spill", 0.085, 1), ("train", 0.205, 1), ("spill", 0.33, -1), ("swing", 0.445, 1), ("spill", 0.565, 1), ("train", 0.70, -1), ("spill", 0.80, 1), ("spill", 0.945, -1))]; [cross(t, O, e["s"], 40, False) for e in info["events"] if e["kind"] == "train"]
    for e in info["events"]:
        if e["kind"] == "swing": i = int(e["s"] / t.ds); p = t.P[i] + t.R[i] * e["side"] * (t.half + 9.5); t.keep.append((p[0], p[2], 6))
    posts(t, O, info, ((at(0.05), 1, "station"), (at(0.16), -1, "bay"), (at(0.38), 1, "station"), (at(0.51), -1, "bay"), (at(0.64), 1, "bay"), (at(0.87), -1, "station")))
    glow = np.zeros((2 * Hh, W, 3)); nl = int(t.len / 2); lw = t.lw = t.half + 2.5; nd = int(2 * lw); lit = np.zeros((nd, nl, 3)); ds, dd = np.arange(nl) * t.len / nl, (np.arange(nd) + 0.5) - lw
    def hex3(c): return np.array([int(c[i:i + 2], 16) / 255 for i in (0, 2, 4)]) ** 2.0
    def shine(s, d, col, a, ss, sd): q = (ds - s + t.len / 2) % t.len - t.len / 2; lit[:] += (np.exp(-(q / ss) ** 2)[None, :] * np.exp(-((dd - d) / sd) ** 2)[:, None])[:, :, None] * np.array(col) * a
    def mirror(s, side, h0, h1, wide, col, a): x0 = (s - wide / 2) / t.len * W; q = (np.arange(W) - x0) % W; m = np.clip(np.minimum(q + 0.5, wide / t.len * W - q + 0.5), 0, 1) * (q < wide / t.len * W + 2); hh = (np.arange(Hh) + 0.5) / Hh * 40; v = np.clip(np.minimum(hh - h0 + 0.5, h1 - hh + 0.5), 0, 1); o = 0 if side < 0 else Hh; glow[o:o + Hh] = np.maximum(glow[o:o + Hh], (v[:, None] * m[None])[:, :, None] * np.array(col) * a)
    HOT, SOD, HALO = hex3("ff7a24"), np.array([1.0, 0.66, 0.34]), []; info["flames"] = []; info["runners"] = []; info["cranes"] = []; info["steam"] = []
    halo = lambda p, kind, w, h, col: HALO.append([round(float(v), 2) for v in (*p, kind, w, h)] + [col]); used = []
    def big(name, s, side, off, hx, hz, turn=0.0, tint=None, need=6.0):          # something large: all of its foot has to keep clear of the road, the short cuts, the rails and its neighbours
        i = int(s / t.ds) % t.n; p = t.P[i] + t.R[i] * side * (t.half + off); a = -t.R[i] * side; w = math.atan2(a[2], -a[0]) + turn; X = np.array([math.cos(w), 0, -math.sin(w)]); Z = np.array([math.sin(w), 0, math.cos(w)]); rad = math.hypot(hx, hz) * 0.86
        cs = [p + X * hx * u + Z * hz * v for u in np.linspace(-1, 1, 5) for v in np.linspace(-1, 1, 7)]
        if any(t.kd.query([q[0], q[2]])[0] < t.half + need for q in cs) or any(l.kd.query([q[0], q[2]])[0] < l.half + 3.6 for q in cs for l in t.lanes) or any(math.hypot(q[0] - a_, q[2] - b_) < c_ + 1 for q in cs for a_, b_, c_ in t.keep) or any(math.hypot(p[0] - u[0], p[2] - u[2]) < rad + u[3] for u in used): return None
        ys = [float(t.height(q[0], q[2])[0]) for q in cs]; y = min(ys) + 0.35 * (max(ys) - min(ys)); used.append((p[0], 0, p[2], rad)); O.append([name, p[0], y - 0.1, p[2], w, 1, 1, 1] + ([tint] if tint else [])); return np.array([p[0], y, p[2]]), X, Z
    # open runners: liquid steel in a trough along the road, fed from a spout
    for q, side, long in ((0.030, -1, 120), (0.140, 1, 150), (0.285, 1, 130), (0.415, -1, 140), (0.60, -1, 130), (0.745, 1, 140), (0.905, 1, 120)):
        s0 = at(q); run = np.arange(s0, s0 + long, 4.0); bad = lambda s: any(l.kd.query(t.at(np.array(float(s)), np.array(side * (t.half + 5.4)))[[0, 2]])[0] < l.half + 4 for l in t.lanes) or any(math.hypot(*(t.at(np.array(float(s)), np.array(side * (t.half + 5.4)))[[0, 2]] - [a, b])) < c + 1.5 for a, b, c in t.keep)
        good = [s for s in run if not bad(s)]; good = [s for j, s in enumerate(good) if s - good[0] == j * 4.0]
        if len(good) < 12: print("   no runner at", round(q, 3), len(good)); continue
        k0 = t.at(np.array(float(good[-1])), np.array(side * (t.half + 5.4))); O.append(["spout", k0[0], k0[1] - 0.3, k0[2], t.yaw(good[-1]), 1, 1, 1]); fw = t.at(np.array(float(good[-1] + 7.6)), np.array(side * (t.half + 5.4))); t.keep.append((fw[0], fw[2], 3.4)); halo(k0 + [0, 5, 0], 0, 20, 17, "ff6a1e"); shine(good[-1], side * (t.half + 1), HOT, 0.5, 9, 9); mirror(good[-1], side, 2.0, 7.8, 1.2, HOT * [2, 1.6, 1.4], 1.0)
        info["runners"].append([round(good[0], 1), round(good[-1], 1), side, 5.4, 1.5]); [t.keep.append((*t.at(np.array(float(s)), np.array(side * (t.half + 5.4)))[[0, 2]], 2.4)) for s in good]
        for s in good[1:-1:2]: shine(s, side * (t.half + 1), HOT, 0.42, 7, 6.5); mirror(s, side, 0.2, 1.7, 9, HOT * [1.6, 1.3, 1.1], 1.0)
        for s in good[2::5]: halo(t.at(np.array(float(s)), np.array(side * (t.half + 5.4)), 1.2), 0, 17, 6.5, "c8481a")
    # the great pieces first, then halls, then what fills the gaps
    for q, side in ((0.075, -1), (0.355, 1), (0.660, -1), (0.835, -1)):
        for j in sorted(range(-40, 41, 4), key=abs):
            b = big("furnace", at(q) + j, side, 31, 12, 24, 0.0)
            if b: break
        if not b: print("   no room for a furnace", q); continue
        p, X, Z = b; info["flames"] += [[round(float(v), 2) for v in p + [0, 49, 0] + X * d] + [4.2, 11] for d in (-1.6, 1.6)]; s = at(q) + j; halo(p + [0, 53, 0], 0, 46, 46, "b04a16"); halo(p - X * 11.8 + [0, 3.0, 0], 0, 30, 14, "ff6a1e"); shine(s, side * t.half, HOT, 0.55, 20, 9); mirror(s, side, 0.6, 5.0, 14, HOT * [1.5, 1.2, 1], 1.0); mirror(s, side, 14, 38, 11, hex3("a8644a"), 0.35); [halo(p + [0, y, 0], 2, 1.5, 1.5, "ff3a24") for y in (45.5,)]
    for q, side in ((0.012, 1), (0.115, 1), (0.18, -1), (0.24, -1), (0.30, -1), (0.40, 1), (0.47, 1), (0.53, 1), (0.545, -1), (0.62, 1), (0.69, 1), (0.77, -1), (0.79, 1), (0.88, 1), (0.93, 1), (0.975, -1), (0.99, 1)):
        for j in sorted(range(-60, 61, 5), key=abs):
            s = at(q) + j; b = big("mill", s, side, 21, 11, 26) if K[(np.arange(int((s - 30) / t.ds), int((s + 30) / t.ds))) % t.n].max() < 1 / 300 else None
            if b: break
        if not b: print("   no hall", q); continue
        [mirror(s + z, side, 7.9, 11.3, 2.7, hex3("ff8a34"), 0.7) for z in range(-22, 23, 4)]; mirror(s + 9 * -side, side, 0.2, 6.8, 7, HOT * [1.4, 1.15, 1], 1.0); shine(s + 9 * -side, side * (t.half + 1), HOT, 0.45, 9, 8); shine(s, side * (t.half + 1), hex3("ff9a50"), 0.16, 22, 6); halo(b[0] - b[1] * 11.6 + b[2] * 9 + [0, 3.4, 0], 0, 17, 10, "ff6a1e")
    n = {k: 0 for k in ("cooler", "stack", "tank", "heap", "coils", "pot", "rack", "container")}
    for name, count, hx, lo, hi in (("cooler", 7, 26, 45, 190), ("stack", 16, 4, 16, 150), ("tank", 9, 13, 24, 120)):
        for _ in range(900):
            if n[name] >= count: break
            b = big(name, r.uniform(0, t.len), r.choice([-1, 1]), r.uniform(lo, hi), hx, hx, r.uniform(0, 6.28), None, 14)
            if not b: continue
            n[name] += 1; p = b[0]
            if name == "stack": [halo(p + [0, y, 0], 2, 1.6, 1.6, "ff3a24") for y in (61.5, 40)]; info["flames"].append([round(float(v), 2) for v in p + [0, 62, 0]] + [3.4, 9.5]) if n[name] % 4 == 1 else None; halo(p + [0, 66, 0], 0, 34, 34, "a84414") if n[name] % 4 == 1 else None
            if name == "cooler": info["steam"].append([round(float(v), 2) for v in p + [0, 56, 0]] + [38, 64])
    for q in (0.125, 0.268, 0.49, 0.635, 0.765, 0.915):          # what crosses over the road
        s = at(q); i = int(s / t.ds); p = t.P[i]; w = math.atan2(-t.R[i, 2], t.R[i, 0]); kind = ("belt", "overcrane")[len(info["cranes"]) < 3 and len([o for o in O if o[0] == "belt"]) > len(info["cranes"])]; legs = (17, 2.6) if kind == "belt" else (19, 4.6)
        ok = [d for d in sorted(range(-60, 61, 6), key=abs) if all(spare(t, *(lambda j, e: t.P[j] + t.R[j] * e * legs[0] + t.T[j] * f)(int((s + d) / t.ds) % t.n, e)[[0, 2]], 1.0) and t.kd.query((lambda j: t.P[j] + t.R[j] * e * legs[0] + t.T[j] * f)(int((s + d) / t.ds) % t.n)[[0, 2]])[0] > t.half + 5 and all(math.hypot(*((lambda j: t.P[j] + t.R[j] * e * legs[0] + t.T[j] * f)(int((s + d) / t.ds) % t.n)[[0, 2]] - [u[0], u[2]])) > u[3] * 0.92 for u in used) for e in (-1, 1) for f in (-legs[1], 0, legs[1])) and all(abs(s + d - e["s"]) > 40 for e in info["events"])]
        if not ok: print("   nothing crosses at", q); continue
        s += ok[0]; i = int(s / t.ds) % t.n; p = t.P[i]; w = math.atan2(-t.R[i, 2], t.R[i, 0]); O.append([kind, p[0], p[1], p[2], w, 1, 1, 1]); [t.keep.append((*(p + t.R[i] * e * legs[0])[[0, 2]], 4.5)) for e in (-1, 1)]
        if kind == "overcrane": info["cranes"].append([round(float(v), 2) for v in (p[0], p[1] + 13.3, p[2])] + [round(w, 4)]); shine(s, 0, SOD, 0.30, 8, 10)
    for _ in range(2600):
        name = r.choice(["heap", "coils", "pot", "container", "rack", "rack"]); lim = dict(heap=26, coils=60, pot=16, container=46, rack=80)[name]
        if n[name] >= lim: continue
        s = r.uniform(0, t.len); side = r.choice([-1, 1]); hx, hz, off, tint = dict(heap=(9.5, 9.5, r.uniform(16, 90), r.choice(["4a3026", "26262a", "5a4030", "3a3634"])), coils=(1.2, 4.0, r.uniform(5.2, 11), None), pot=(1.4, 3.8, r.uniform(5.2, 12), None), container=(1.3, 6.2, r.uniform(5.6, 40), r.choice(["6a3a26", "2f4a5a", "8a6a28", "4c5648"])), rack=(2.2, 8.1, r.uniform(4.6, 6.2), None))[name]
        if K[int(s / t.ds) % t.n] > 1 / 260 and name in ("rack", "container"): continue
        b = big(name, s, side, off, hx, hz, 0.0 if name != "heap" else r.uniform(0, 6), tint, 3.0)
        if b: n[name] += 1; (halo(b[0] + [0, 3.8, 0], 0, 9, 5, "ff6a1e"), shine(s, side * (t.half + 1), HOT, 0.2, 5, 5)) if name == "pot" else None
    print("   ", n, "runners", len(info["runners"]), "cranes", len(info["cranes"]))
    for j, s in enumerate(np.arange(14, t.len, 38)):
        side = 1 if j % 2 else -1; p = t.at(np.array(s), np.array(side * (t.half + 2.1)))
        if any(-7 < s - q["s"] < 16 and q["side"] == side for q in info["posts"]) or any(math.hypot(p[0] - a, p[2] - b) < 5 and c > 4 for a, b, c in t.keep): continue
        O.append(["lamp", p[0], p[1] - 0.1, p[2], t.yaw(s) + (0 if side < 0 else math.pi), 1, 1, 1]); shine(s, side * (t.half - 2.5), SOD, 1.05, 10.5, 8.5); mirror(s, side, 8.6, 10.4, 2.2, SOD, 1.0); g = t.at(np.array(float(s)), np.array(side * (t.half - 0.9)), 9.3); halo(g, 0, 4.2, 4.2, "ff9a48"); halo(g, 1, 8.5, 9.0, "d8803c")
    for e in info["events"]:
        if e["kind"] == "spill": [halo(t.at(np.array(e["s"] + z), np.array(e["side"] * (t.half + 4)), 1.5), 0, 9, 5, "c8481a") for z in (-7, 0, 7)]; shine(e["s"], e["side"] * (t.half + 1), HOT, 0.30, 11, 5)
    COATS = ["d8841c", "c4ccd4", "d8a51c", "3b4a58"]; [by(t, O, f"folk{r.integers(1, 4)}", r.uniform(0, t.len), r.choice([-1, 1]), r.uniform(2.8, 6.0), r.uniform(-0.7, 0.7), r.uniform(0.95, 1.05), COATS[r.integers(4)], 0, 0.02) for _ in range(46)]; [by(t, O, ("barrel", "crates", "fence")[r.integers(3)], r.uniform(0, t.len), r.choice([-1, 1]), r.uniform(3.0, 5.0), 0, 1) for _ in range(120)]
    dressing(t, O, info, r); O[:] = [o for o in O if o[0] in ("cushion", "way", "belt", "overcrane", "gantry", "rails") or all(l.free(o) for l in t.lanes)]; gone = [o for o in O if o[0] == "boardframe" and any(math.hypot(o[1] - u[0], o[3] - u[2]) < u[3] * 0.9 + 6 for u in used)]; O[:] = [o for o in O if not any(o is g for g in gone)]; info["boards"] = [b for b in info["boards"] if any(o[0] == "boardframe" and abs(o[1] - b[0]) < 0.1 and abs(o[3] - b[2]) < 0.1 for o in O)]
    info["halos"] = HALO; t.vis = np.ones(t.H.shape); t.ao = np.ones(t.H.shape); save(t, info, O, np.sqrt(np.clip(lit + 0.05, 0, 1)), np.sqrt(np.clip(gaussian_filter(glow, (0.5, 0.6, 0)), 0, 1))); return t, info, O
def LANES_WORKS(t):          # the two calmest places for a short cut
    return ((t.len * 0.255 + 60, -1), (t.len * 0.735 - 250, 1))
@track
def pass_():          # a mountain at night: down on one side by hairpins, up the other in fast bends. For sliding, not for racing
    t = Track("pass", [(20, -10, 70), (-70, -62, 60), (-150, 0, 55), (-235, -25, 50), (-318, 34, 18), (-318, 70, 18), (-235, 72, 60), (-160, 122, 60), (-70, 78, 50), (8, 96, 17), (14, 132, 17), (-60, 152, 60), (-140, 205, 60), (-225, 152, 50), (-300, 196, 60), (-392, 180, 30), (-420, 246, 26), (-340, 276, 50), (-262, 238, 60), (-180, 300, 55), (-95, 268, 45), (-32, 316, 18), (-46, 352, 18), (-130, 352, 55), (-190, 410, 48), (-285, 398, 36), (-320, 470, 34), (-240, 535, 60), (-150, 490, 60), (-60, 560, 60), (40, 505, 60), (120, 560, 55), (225, 500, 36), (215, 410, 40), (300, 350, 36), (270, 262, 36), (182, 222, 30), (205, 130, 36), (300, 118, 34), (330, 30, 36), (255, -35, 40), (265, -120, 34), (160, -130, 45), (105, -40, 40)], 5.5, [(0.0, 120), (0.10, 111), (0.22, 92), (0.35, 72), (0.46, 52), (0.56, 34), (0.66, 28), (0.76, 44), (0.88, 86), (0.96, 114)], 1.0, 0.0, 2.0, 1.0).line(1.9); t.kind = np.zeros(t.n); r = np.random.default_rng(31)
    def nat(X, Z, dist, sd, i, sh):          # the mountain between its roads: every place is as high as the roads near it, less one the closer
        y = np.zeros(X.size); w = np.zeros(X.size); q = np.stack([X.ravel(), Z.ravel()], 1)
        for j in range(0, t.n, 3): g = 1 / (40 + ((q - t.P[j][[0, 2]]) ** 2).sum(1)) ** 1.6; y += g * t.P[j, 1]; w += g
        y = (y / w).reshape(sh); f = fbm(sh, 22, 60, 5); return y - 0.32 * np.maximum(dist - 60, 0) * smooth(60, 200, dist) + f * (3 + 26 * smooth(20, 160, dist)) + 6 * smooth(6, 30, dist) * smooth(60, 20, dist) * np.sign(np.sin(X * 0.011 + Z * 0.017))
    t.land(nat, cell=7.0, pad=300, soft=16, near=3, drop=0.7); info = dict(name="Kuromori Pass", theme="pass", sun=[-0.45, 0.30, 0.40], inside=1, laps=1, tunnels=[], wires=[], ramps=[], events=[], posts=[], strings=[], signs=[], boards=[]); O = []; t.keep = []
    LP = []; WARM, SODIUM, COOL, RED = (1.0, .74, .42), (1.0, .56, .22), (.62, .82, 1.0), (1.0, .30, .16); outer = lambda s: -int(np.sign(t.k[int(s / t.ds) % t.n]) or 1); K = np.abs(t.k); runs = []; q = K > 1 / 45
    for i in range(1, t.n):          # the tight bends, each with its middle
        if q[i] and not q[i - 1]: a = i
        if q[i - 1] and not q[i] and i - a > 6: runs.append((a + i) / 2 * t.ds)
    def glowing(s, side, off, up, col, a, reach): p = t.at(np.array(float(s)), np.array(side * (t.half + off)), up); LP.append((*p, *col, a, reach))
    def lamp(s, side, col=SODIUM, a=1.0): p = t.at(np.array(float(s)), np.array(side * (t.half + 2.5))); i = int(s / t.ds) % t.n; w = -t.R[i] * side; O.append(["lamp", p[0], p[1] - 0.25, p[2], math.atan2(w[2], -w[0]), 1, 1, 1]); glowing(s, side, -0.6, 9.4, col, a, 13); g = p + w * 3.0 + [0, 9.2, 0]; halo(g, 0, 3.6, 3.6, ORANGE if col == SODIUM else AMBER); halo(g, 1, 9.0, 9.0, ORANGE if col == SODIUM else AMBER)
    def ledge(s, side, off, rad): i = int(s / t.ds) % t.n; p = t.P[i] + t.R[i] * side * (t.half + off); pad(t, p[0], p[2], rad, t.P[i, 1] - side * t.half * math.tan(t.bank[i]) - 0.15, 9) if spare(t, p[0], p[2], rad - 2.5) else print("   no ledge at", s)
    COATS = ["8c2f39", "2f4858", "d9d2c5", "3d405b", "f2cc8f", "1f6f5c", "e07a5f", "4a4e69", "b8c0cc", "26272b"]
    def people(s0, s1, side, n, lo=3.4, hi=6.5):
        for _ in range(n): by(t, O, f"folk{r.integers(1, 4)}", r.uniform(s0, s1), side, r.uniform(lo, hi), r.uniform(-0.5, 0.5), r.uniform(0.94, 1.06), COATS[r.integers(len(COATS))])
    H = []; hold = lambda p, off, rad: t.keep.append((p[0], p[2], rad)); info["falls"] = []
    def halo(p, kind, w, h, col): H.append([round(float(v), 2) for v in (*p, kind, w, h)] + [col])          # 0 a soft glow, 1 a shaft of light under a lamp, 2 a light far away, 3 a breath of mist
    ORANGE, AMBER, ICE, ROSE = "ff9a48", "ffc27a", "9fd0ff", "ff5a34"
    spot = lambda s, side, off, up=0.0: t.at(np.array(float(s)), np.array(side * (t.half + off)), up); place = lambda s, side, off: (lambda i: t.P[i] + t.R[i] * side * (t.half + off))(int(s / t.ds) % t.n)
    def free(s, side, off, rad): q = place(s, side, off); return spare(t, q[0], q[2], min(rad, 5.4)) and t.kd.query([q[0], q[2]])[0] > t.half + rad and all(math.hypot(q[0] - a, q[2] - b) > rad + c for a, b, c in t.keep)
    def rise(s, side, off): q = place(s, side, off); return float(t.height(q[0], q[2])[0]) - q[1]
    info["parked"] = []; PC = ["wasp", "vesper", "mako", "bruiser", "halo"]
    def parked(s, side, off, turn): x, y, z, w = beside(t, s, side, off); info["parked"].append([round(float(v), 2) for v in (x, t.P[int(s / t.ds) % t.n, 1] - 0.13, z, w + turn)] + [PC[len(info["parked"]) % 5], len(info["parked"]) * 3 % 11]); t.keep.append((x, z, 3.0))
    # the top: tea house, drinks machines, cars that came to watch, lanterns over the road
    top = 96; sd = next((k for k in (1, -1) if spare(t, *(t.P[int(top / t.ds)] + t.R[int(top / t.ds)] * k * (t.half + 13))[[0, 2]], 9)), 1); [ledge(s, sd, 12, 13) for s in range(62, 150, 8)]
    house(t, O, "teahouse", top, sd, 16, 9, -0.12, 0, 1.0, False); [by(t, O, "vending", top + 12 + k * 1.3, sd, 10.5, 0, 1) for k in range(4)]; [by(t, O, "toro", top + d, sd, 8.6, 0, 1.1) for d in (-9, 9)]; [by(t, O, "bench", top + d, sd, 9.6) for d in (-5, 5)]; glowing(top, sd, 11, 2.4, WARM, 1.0, 11); glowing(top + 14, sd, 8.5, 1.4, COOL, 0.8, 5); [glowing(top + d, sd, 8.6, 1.4, SODIUM, 0.35, 4) for d in (-9, 9)]
    [parked(s, sd, 5.6, w) for s, w in ((66, 0.5), (71, 0.5), (76, 0.45), (126, -0.5), (131, -0.55))]; people(80, 122, sd, 16, 3.6, 9.0); FEST = [*range(58, 160, 14), *range(2436, 2560, 18), *range(3352, 3480, 18)]; info["strings"] = [[s, 7.4] for s in FEST]; [glowing(s, d, -5, 5.5, RED, 0.42, 9) for s in FEST for d in (-1, 1)]; [halo(spot(s, 1, -t.half + d, 6.2), 0, 7.0, 4.2, ROSE) for s in FEST for d in (-5, 0, 5)]; halo(spot(top, sd, 12, 2.4), 0, 17, 8, AMBER); halo(spot(top + 14, sd, 9.6, 1.5), 0, 6, 4, ICE); [halo(spot(top + d, sd, 8.6, 1.5), 0, 2.6, 2.6, AMBER) for d in (-9, 9)]
    far = lambda s, L: min(min(abs(s - v), t.len - abs(s - v)) for v in L) if L else 9e9; seen = []; SPOTS = np.arange(160, t.len - 40, 12); flat = lambda a, b, k: K[[int(s / t.ds) % t.n for s in np.arange(a, b, 4)]].max() < k
    # an open gallery against the hill: stone on one side, posts and the view on the other
    info["sheds"] = []
    for goal, L in ((1500, 104), (3010, 96)):
        c = [s for s in SPOTS if flat(s - 10, s + L + 10, 1 / 75) and far(s + L / 2, runs) > L / 2 + 16 and far(s + L / 2, [top]) > 160 and far(s + L / 2, FEST) > L / 2 + 20 and far(s + L / 2, [x[0] + 50 for x in info["sheds"]]) > 500]
        if not c: print("   no gallery near", goal); continue
        a = min(c, key=lambda s: abs(s - goal) * 0.02 - abs(np.mean([rise(s + d, 1, 9) - rise(s + d, -1, 9) for d in range(0, L, 12)]))); hill_ = 1 if np.mean([rise(a + d, 1, 9) - rise(a + d, -1, 9) for d in range(0, L, 12)]) > 0 else -1; info["sheds"].append([int(a), L, hill_]); seen.append(a + L / 2)
        for k, s in enumerate(np.arange(a, a + L, 4.0)):
            i = int(s / t.ds) % t.n; q = t.P[i]; O.append(["gallerylit" if k % 3 == 1 else "gallery", q[0], q[1], q[2], math.atan2(-t.R[i, 2] * hill_, t.R[i, 0] * hill_), 1, 1, 1]); [hold(place(s, sg, 4.5), 0, 4.0) for sg in (-1, 1)]
            if k % 3 == 1: glowing(s, -hill_, 0.6, 3.4, WARM, 1.15, 6.5); glowing(s, hill_, 0.4, 3.4, WARM, 0.8, 6.0); glowing(s, 1, -t.half, 3.6, WARM, 1.0, 5.5); halo(spot(s, 1, -t.half, 4.3), 0, 6.0, 3.0, AMBER); halo(spot(s, 1, -t.half, 4.4), 1, 7.0, 4.6, AMBER); halo(spot(s, -hill_, 2.4, 3.75), 0, 3.4, 3.4, AMBER); halo(spot(s, hill_, 2.0, 3.6), 0, 3.0, 3.0, AMBER)
    # great gates over the road, lit from their feet
    for goal in (236, 1180, 2400, 3320):
        c = [s for s in SPOTS if flat(s - 26, s + 26, 1 / 90) and far(s, runs) > 40 and far(s, seen) > 90 and all(free(s, k, 3.2, 1.0) for k in (-1, 1))]
        if not c: print("   no gate near", goal); continue
        s = min(c, key=lambda v: abs(v - goal)); seen.append(s); i = int(s / t.ds) % t.n; q = t.P[i]; O.append(["bigtorii", q[0], q[1] - 0.1, q[2], math.atan2(-t.R[i, 2], t.R[i, 0]), 1, 1, 1])
        for k in (-1, 1): hold(place(s, k, 3.2), 0, 4.5); glowing(s - 3, k, 1.6, 1.6, WARM, 0.8, 6); glowing(s + 3, k, 1.6, 1.6, WARM, 0.8, 6); [(by(t, O, "toro", s + d, k, 7.9, 0, 1.25), halo(spot(s + d, k, 7.9, 1.6), 0, 2.8, 2.8, AMBER)) for d in (-6, 6)]; halo(spot(s, k, 2.9, 5.5), 0, 7, 13, "ff6a3a")
    info["gates"] = [int(s) for s in seen[len(info["sheds"]):]]
    # the pagoda, on the highest ground beside the road
    c = [(rise(s, k, off) + 0.1 * off, s, k, off) for s in SPOTS for k in (-1, 1) for off in (24, 32, 40) if far(s, seen) > 60 and free(s, k, off, 13)]; _, s, k, off = max(c); q = place(s, k, off); y = float(t.height(q[0], q[2])[0]) + 1.5; pad(t, q[0], q[2], 8, y, 14); O.append(["pagoda", q[0], y, q[2], t.yaw(int(s / t.ds)), 1.15, 1.15, 1.15]); hold(q, 0, 13); [t.keep.append((q[0] - d, q[2] - 8 * d / 58, 5 + d * 0.13)) for d in range(12, 72, 6)]; seen.append(s); info["pagoda"] = [round(float(v), 1) for v in (q[0], y, q[2])]; print("   pagoda", s, k, off, round(y - q[1], 1))
    for h_ in (4, 11, 18): halo((q[0], y + h_, q[2]), 0, 24 - h_ * 0.5, 14, AMBER)
    LP.append((q[0], y + 3, q[2], *WARM, 1.0, 15)); [(O.append(["cherry", q[0] + math.cos(a) * 11.5, float(t.height(q[0] + math.cos(a) * 11.5, q[2] + math.sin(a) * 11.5)[0]), q[2] + math.sin(a) * 11.5, a, 1.1, 1.1, 1.1])) for a in np.linspace(0, 6.28, 8)[:-1]]
    # water coming down a wall of rock, where the hill is steepest
    for n in range(2):
        c = [(rise(s, k, 27), s, k) for s in SPOTS for k in (-1, 1) if far(s, seen) > 90 and free(s, k, 23, 13)]
        if not c: print("   no fall"); continue
        _, s, k = max(c); i = int(s / t.ds) % t.n; q = place(s, k, 22); w = -t.R[i] * k; yaw = math.atan2(w[2], -w[0]); y = q[1]; pad(t, q[0], q[2], 6, y - 1.0, 9); O.append(["cliff", q[0], y - 0.5, q[2], yaw, 1, 1, 1]); hold(q, 0, 12); hold(place(s, k, 12), 0, 5); seen.append(s); p = q + w * 1.5; info["falls"].append([round(float(v), 2) for v in (p[0], y - 1.2, p[2], yaw, 5.2, 19.6)]); print("   fall", s, k, round(_, 1))
        for d in (0, 1.5, 3): halo(p + w * d + [0, 1.0 + d * 0.3, 0], 3, 9 + 3 * d, 5, "b8c8e8")
        LP.append((*(p + w * 5 + [0, 1.5, 0]), *COOL, 1.3, 11)); [by(t, O, "rock2", s + d, k, 13 + abs(d) * 0.3, d, 0.9) for d in (-9, 8, 12)]; [by(t, O, "fern", s + d, k, 9.5 + (d % 3), d, 1.5) for d in range(-10, 11, 2)]
    # a stairway of gates up the hillside
    c = [(min(rise(s, k, off + 8) - rise(s, k, off) for off in (8, 14, 20, 26)), s, k) for s in SPOTS for k in (-1, 1) if far(s, seen) > 50 and all(free(s, k, off, 3.5) for off in (9, 16, 23, 30, 36))]
    for n in range(2):
        c = [v for v in c if far(v[1], seen) > 60]
        if not c: print("   no stairway"); continue
        _, s, k = max(c); seen.append(s); print("   stairway", s, k, round(_, 1))
        for j in range(13): off = 6.0 + j * 2.6; by(t, O, "torii", s, k, off, 0, 1.12); halo(spot(s, k, off, rise(s, k, off) + 2.6), 0, 4.5, 4.0, ROSE) if j % 3 == 0 else None; glowing(s, k, off, 1.5, RED, 0.5, 6) if j % 2 == 0 else None
        [(by(t, O, "toro", s + d, k, off, 0, 1.0), halo(spot(s + d, k, off, rise(s, k, off) + 1.3), 0, 2.2, 2.2, AMBER)) for d in (-3.2, 3.2) for off in (5.2, 13, 21, 29)]; glowing(s, k, 5.0, 2.0, WARM, 0.8, 8); [hold(place(s, k, off), 0, 4) for off in (8, 15, 22, 29, 36)]
    # lay-bys: cold light of drinks machines, someone's car, a bench
    done = 0
    for s in SPOTS:
        if done == 4 or far(s, seen) < 110 or far(s, runs) < 40 or not flat(s - 14, s + 14, 1 / 60): continue
        k = next((k for k in (1, -1) if free(s, k, 8, 6) and free(s + 9, k, 8, 4)), 0)
        if k: done += 1; seen.append(s); [ledge(s + d, k, 7, 8) for d in (-6, 2, 10)]; [by(t, O, "vending", s + j * 1.3, k, 8.4, 0, 1) for j in range(4)]; by(t, O, "bench", s - 3, k, 7.6); glowing(s + 2, k, 6.4, 1.6, COOL, 1.0, 7); halo(spot(s + 2, k, 7.4, 1.6), 0, 8, 5, ICE); people(s - 4, s + 6, k, 4, 4.4, 6.4); parked(s + 11, k, 6.4, 0.5); by(t, O, "maple", s - 7, k, 9.5, 1.0, 1.1); hold(place(s, k, 8), 0, 7)
    for n, s in enumerate(runs):          # every tight bend: light, a mirror, and people behind the rail
        o = outer(s); [ledge(s + d, o, 6, 6) for d in (-12, 0, 12)]; lamp(s, o, SODIUM, 1.25); by(t, O, "mirror", s + 5, o, 2.3, 0, 1); people(s - 20, s + 18, o, 12 if n % 2 == 0 else 7); glowing(s, o, 2.0, 3.0, WARM, 0.35, 9)
        if n % 3 == 1: parked(s - 27, o, 6.2, 1.3) if spare(t, *(t.P[int((s - 27) / t.ds)] + t.R[int((s - 27) / t.ds)] * o * (t.half + 6.2))[[0, 2]], 3) else None
    for s in np.arange(30, t.len - 20, 88):
        if min(abs(s - v) for v in runs) > 48 and abs(s - top) > 40: lamp(s, outer(s) if K[int(s / t.ds)] > 1 / 200 else (1 if int(s / 88) % 2 else -1), WARM if int(s / 88) % 4 == 0 else SODIUM, 0.9)
    dressing(t, O, info, r); info["boards"] = []
    for a, b, off in ((10, 420, 5.6), (2420, 2700, 5.6), (3330, 3700, 5.6), (1230, 1420, 6)):          # cherry trees where the road opens up
        for side in (-1, 1): [by(t, O, "cherry", s + r.uniform(-1.5, 1.5), side, off + r.uniform(-0.4, 1.6), r.uniform(0, 6.28), r.uniform(1.0, 1.35)) for s in np.arange(a, b, 11)]; [glowing(s, side, 4.5, 1.0, (1.0, .72, .62), 0.38, 8) for s in np.arange(a + 5, b, 22)]
    for s in runs[1::2]: o = -outer(s); by(t, O, "weeping", s, o, 7.5, 0, 1.0) if free(s, o, 7.5, 1.0) else None; glowing(s, o, 5.0, 1.5, (1.0, .72, .62), 0.7, 9)
    for a, b in ((800, 930), (2010, 2140), (3080, 3200)): [by(t, O, "bamboo", s, side, off + r.uniform(-0.6, 0.6), r.uniform(0, 6.28), r.uniform(0.9, 1.25)) for side in (-1, 1) for off in (5.0, 7.6, 10.2) for s in np.arange(a, b, 3.6)]
    blossom = [(o[1], o[3]) for o in O if o[0] in ("cherry", "weeping")]; t.keep += [(x, z, 3.5) for x, z in blossom]
    verge(t, O, r, ["tuft", "plume", "fern", "plume"], 4.0, lo=2.7, hi=5.0, size=(0.7, 1.25)); verge(t, O, r, ["shrub", "fern", "rock", "plume"], 11, lo=4.5, hi=8, size=(0.6, 1.2))
    scatter(t, O, r, 2300, lambda x, z, d, e, y: y > -40, [("fir", 0.75, 1.4, 10), ("shrub", 0.8, 1.6, 1.6), ("cherry", 0.9, 1.3, 0.5), ("rock", 0.6, 1.6, 0.5)], None)
    # the town far below
    a = 0
    while a < 620:
        x, z = r.uniform(t.gx[0] - 700, t.gx[-1] + 700), r.uniform(t.gz[0] - 700, t.gz[-1] + 700); inside = t.gx[2] < x < t.gx[-3] and t.gz[2] < z < t.gz[-3]
        if not inside and math.sin(x * 0.006) + math.cos(z * 0.0072) + r.normal() * 0.5 > 0.7: g = r.uniform(3.0, 6.0); halo((x, float(t.H.min()) + r.uniform(4, 12), z), 2, g, g, ["ffb866", "ffd9a0", "ff9a4a", "cfe0ff"][r.integers(4)]); a += 1
    M, w = t.light(info["sun"], O, 0.03); t.lw = w; D = M.shape; ns, nd = D[1], D[0]; SS, DD = np.meshgrid((np.arange(ns) + 0.5) * t.len / ns, (np.arange(nd) + 0.5) / nd * 2 * w - w); G = t.at(SS.ravel(), DD.ravel(), 0.1)
    def pools(P): o = np.zeros((len(P), 3)); [np.add.at(o, slice(None), np.outer(l[6] / (1 + (((P - l[:3]) * [1, 0.5, 1]) ** 2).sum(1) / l[7] ** 2) ** 2.6, l[3:6])) for l in LP]; return o
    L = np.clip(M[:, :, None] * np.array((.20, .27, .42)) * 0.85 + pools(G).reshape(nd, ns, 3) * 0.62, 0, 1) ** (1 / 2.2)
    # from above: moonlight through the trees, warm light, cold light
    st = 2.0; X, Z = np.meshgrid(np.arange(t.gx[0], t.gx[-1], st), np.arange(t.gz[0], t.gz[-1], st)); sh = X.shape; Y = t.height(X.ravel(), Z.ravel()); P = np.stack([X.ravel(), Y, Z.ravel()], 1); c = pools(P + [0, 1.0, 0]); vis = map_coordinates(t.vis, [(P[:, 2] - t.gz[0]) / t.cell, (P[:, 0] - t.gx[0]) / t.cell], order=1, mode="nearest"); sun = np.array(info["sun"]) / np.linalg.norm(info["sun"]); C = np.array([(o[1], o[2], o[3], o[5]) for o in O if o[0] == "fir"]); info["halos"] = H; info["fire"] = [[float(t.gx[-1]) + 420, 150.0, float(t.gz.mean()) - 60], [float(t.gx.mean()) + 80, 150.0, float(t.gz[-1]) + 380]]; fold = np.ones(sh)
    for x, y, z, g in C:          # every tall tree lays a soft stripe of shade
        for h in (5, 8, 11, 14):
            px, pz = x - sun[0] / sun[1] * h * g, z - sun[2] / sun[1] * h * g; i, j = int((pz - t.gz[0]) / st), int((px - t.gx[0]) / st)
            if 1 < i < sh[0] - 2 and 1 < j < sh[1] - 2: fold[i - 1:i + 2, j - 1:j + 2] *= 0.62
    Image.fromarray((np.clip(np.stack([vis.reshape(sh) * (0.2 + 0.8 * gaussian_filter(fold, 0.7)), np.sqrt(np.clip(c[:, 0].reshape(sh) * 0.7, 0, 1)), np.sqrt(np.clip(np.maximum(c[:, 2] - c[:, 0] * 0.45, 0).reshape(sh), 0, 1))], 2), 0, 1) * 255).astype(np.uint8)).save(OUT + "pass_chart.jpg", quality=92, subsampling=0); info["chart"] = [float(t.gx[0] - st / 2), float(t.gz[0] - st / 2), sh[1] * st, sh[0] * st]
    print("   tight bends", [round(v) for v in runs], "lamps", len(LP), "parked", len(info["parked"])); save(t, info, O, L); return t, info, O
for k, f in ALL.items():
    if not ONLY or k in ONLY: plot(*f())
