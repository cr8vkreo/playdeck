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
        t.vis = gaussian_filter(vis, 0.5); t.ao = np.clip(0.75 + (t.H - gaussian_filter(t.H, 4)) / 26, 0.25, 1.0); parts = {n: g for n, g, *_ in props.all_parts()}; V, F, n = [], [], 0; r, c = t.H.shape; gv, gf = S.grid(np.stack([X, t.H - 0.4, Z], 2)); keep = ~getattr(t, "hole", np.zeros((r - 1) * (c - 1), bool)); gf = gf[np.tile(keep, 2)]; V.append(gv); F.append(gf); n = len(gv)
        for o in objects:
            if o[0] not in parts: continue
            v, f, _ = parts[o[0]]; v = S.turn(v * np.array(o[5:8]), o[4]) + np.array(o[1:4]); V.append(v); F.append(f + n); n += len(v)
        tr = S.tree(np.vstack(V), np.vstack(F)); ns = int(t.len / res[0]); w = t.half + 2.5; nd = int(2 * w / res[1]); s = (np.arange(ns) + 0.5) * t.len / ns; d = (np.arange(nd) + 0.5) / nd * 2 * w - w; SS, DD = np.meshgrid(s, d); p = t.at(SS.ravel(), DD.ravel(), 0.15); out = np.zeros(len(p)); rr = np.random.default_rng(1); J = [Vector(sun + rr.normal(size=3) * soft) for _ in range(3)]
        for i, q in enumerate(p): v = Vector(q); a = [tr.ray_cast(v, j, 900)[0] is None for j in J]; out[i] = sum(a) / 3
        return gaussian_filter(out.reshape(SS.shape), (0.5, 0.35)), w
def save(t, info, objects, light, glow=None, tcol=None):
    blob = []; at = 0; head = dict(info=info, objects=[[o[0]] + [round(float(x), 3) for x in o[1:]] for o in objects]); 
    def put(k, a, ty):
        nonlocal at
        a = np.ascontiguousarray(np.asarray(a).astype(ty)); head[k] = [at, int(a.size)]; blob.append(a.tobytes()); at += a.nbytes
    info.update(n=t.n, len=round(t.len, 3), half=t.half, gx=[float(t.gx[0]), len(t.gx)], gz=[float(t.gz[0]), len(t.gz)], cell=t.cell, hlo=float(t.H.min()), hhi=float(t.H.max()), lw=t.lw); put("path", np.hstack([t.P, t.bank[:, None], t.k[:, None], t.d[:, None], t.v[:, None]]), "<f4"); put("land", (t.H - t.H.min()) / (t.H.max() - t.H.min()) * 65535, "<u2"); put("shade", np.stack([t.vis, t.ao, tcol if tcol is not None else t.vis * 0], 2) * 255, "u1"); put("hole", getattr(t, "hole", np.zeros((len(t.gz) - 1) * (len(t.gx) - 1))), "u1"); put("kind", getattr(t, "kind", np.zeros(t.n)), "u1")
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
def track(f): ALL[f.__name__] = f; return f
@track
def coast():
    t = Track("coast", [(-500, -150, 200), (-150, -330, 160), (150, -180, 120), (480, -330, 180), (760, -80, 220), (640, 250, 120), (800, 480, 120), (520, 700, 160), (250, 480, 110), (20, 620, 130), (-280, 520, 180), (-250, 250, 90), (-560, 180, 130)], 7.5, [(0.0, 9), (0.10, 8), (0.22, 22), (0.33, 34), (0.45, 20), (0.55, 9), (0.66, 26), (0.78, 40), (0.88, 18)], 1.0, 0.03, 4.0, 0.56).line(); r = np.random.default_rng(4); ins = -1.0 if t.k.sum() < 0 else 1.0; t.kind = np.zeros(t.n); 
    def nat(X, Z, dist, sd, i, sh): e = dist * np.sign(sd) * ins; f = fbm(sh, 26, 3, 5); inn = t.P[i, 1] + 6 + 95 * smooth(10, 330, e) + f * (6 + 30 * smooth(20, 200, e)) + 14 * smooth(6, 34, e); out = t.P[i, 1] * (1 - smooth(4, 42, -e)) - 9 * smooth(10, 60, -e) + f * 7 * smooth(4, 20, -e) * smooth(95, 40, -e) + np.maximum(0, fbm(sh, 14, 9, 3) - 0.75) * 34 * smooth(20, 60, -e) * smooth(230, 120, -e); return np.where(e > 0, inn, out)
    t.land(nat, soft=34, near=4); info = dict(name="Cape Solano", theme="coast", sun=[-0.62, 0.30, -0.45], inside=ins, laps=2)
    # the tunnel: land closes over the road, with a clean hole for the tube
    a, b = 0.345, 0.405; i0, i1 = int(a * t.n), int(b * t.n); t.kind[i0:i1] = 1; pre = (t.dist < 60) & (t.idx > i0 + 1) & (t.idx < i1 - 1); w = np.clip(1 - t.dist / 60, 0, 1) ** 0.4; t.H = np.where(pre, np.maximum(t.H, t.P[t.idx, 1] + 13 + 14 * w), t.H); cx, cz = np.meshgrid(t.gx[:-1] + 5, t.gz[:-1] + 5); dd, ii, _ = t.side(np.stack([cx.ravel(), cz.ravel()], 1)); t.hole = (dd < t.half + 13) & (ii >= i0 - 2) & (ii <= i1 + 1); info["tunnels"] = [[i0 * t.ds, i1 * t.ds]]
    O = []
    for s in np.arange(20, t.len, 21):
        if t.kind[int(s / t.ds) % t.n]: continue
        if fbmd(s, 300, 1) > -0.1: x, y, z, w = beside(t, s, -ins, 4.2 + r.uniform(0, 1.2)); O.append(["palm", x, y - 0.2, z, r.uniform(0, 6.28), *([r.uniform(0.85, 1.25)] * 3)]) if y > 2 else None
        if fbmd(s, 260, 7) > 0.0: x, y, z, w = beside(t, s + 9, ins, 4.6 + r.uniform(0, 2)); O.append(["palm", x, y - 0.2, z, r.uniform(0, 6.28), *([r.uniform(0.8, 1.2)] * 3)])
    scatter(t, O, r, 520, lambda x, z, d, e, y: e * ins > 9 and y > 4 and d < 330, [("pine", 0.8, 1.9, 5), ("bush", 1.0, 2.6, 4), ("rock", 0.6, 2.2, 2)], "9a8468"); scatter(t, O, r, 90, lambda x, z, d, e, y: e * ins < -8 and -3 < y < 12 and d < 190, [("rock", 1.0, 3.6, 1), ("rock2", 0.8, 2.6, 1)], "8d7a62")
    for _ in range(400):
        x, z = r.uniform(t.gx[0] + 60, t.gx[-1] - 60), r.uniform(t.gz[0] + 60, t.gz[-1] - 60); d, i, e = t.side(np.array([[x, z]]))
        if e[0] * ins < 0 and 90 < d[0] < 260 and t.height(x, z)[0] < -5 and sum(o[0] == "yacht" for o in O) < 9: O.append(["yacht", x, 0, z, r.uniform(0, 6.28), *([r.uniform(0.9, 1.7)] * 3)])
    info["ramps"] = [[0.255 * t.len, 0, 0]]; info["events"] = [dict(kind="tanker", s=round(0.115 * t.len), side=int(ins)), dict(kind="tower", s=round(0.505 * t.len), side=int(ins)), dict(kind="lift", s=round(0.615 * t.len), side=0), dict(kind="drop", s=round(0.86 * t.len), side=int(ins))]; dressing(t, O, info, r); L, t.lw = t.light(info["sun"], O); L[:, [j for j in range(L.shape[1]) if t.kind[int(j / L.shape[1] * t.n)]]] = 0; green = smooth(0.0, 0.5, fbm(t.H.shape, 9, 30, 3) * 0.6 + 0.35) * smooth(3, 8, t.H); save(t, info, O, L, None, green); return t, info, O
def fbmd(s, cell, seed): r = np.random.default_rng(seed); g = r.normal(size=64); x = s / cell; i = int(x) % 64; f = x - int(x); f = f * f * (3 - 2 * f); return g[i] * (1 - f) + g[(i + 1) % 64] * f
def scatter(t, O, r, n, ok, kinds, rockcol):
    w = np.array([k[3] for k in kinds], float); w /= w.sum(); got = 0; tries = 0
    while got < n and tries < 60:
        tries += 1; X = np.stack([r.uniform(t.gx[1], t.gx[-2], 400), r.uniform(t.gz[1], t.gz[-2], 400)], 1); d, i, e = t.side(X); Y = t.height(X[:, 0], X[:, 1]); near = r.random(400) < np.exp(-np.maximum(d - 40, 0) / 70)
        for (x, z), dd, ee, y, q in zip(X, d, e, Y, near):
            if q and got < n and dd > t.half + 5 and ok(x, z, dd, ee, y): k = kinds[r.choice(len(kinds), p=w)]; g = r.uniform(k[1], k[2]); 
            else: continue
            if k[0].startswith("rock") and dd < t.half + 4 + 2.6 * g: continue
            O.append([k[0], x, y - 0.15 * g, z, r.uniform(0, 6.28), g, g * r.uniform(0.8, 1.2), g]); got += 1
def dressing(t, O, info, r):
    # arrows outside the corners, tyre stacks, boards on the straights, the start
    s = 0.0
    while s < t.len:
        i = int(s / t.ds) % t.n
        if abs(t.k[i]) > 1 / 190 and t.v[(i - 3) % t.n] < 66 and not getattr(t, "kind", np.zeros(t.n))[i]: x, y, z, w = beside(t, s, -np.sign(t.k[i]), 2.6); p = t.at(np.array(s), np.array(-np.sign(t.k[i]) * (t.half + 2.6))); O.append(["chevron", p[0], p[1] - 0.3, p[2], t.yaw(s) + math.pi, 1.0 * (1 if t.k[i] > 0 else -1), 1, 1]); s += 26
        else: s += 8
    p = t.P[0]; O.append(["gantry", p[0], p[1], p[2], t.yaw(0), (t.half + 2.6) / 13.4, 1, 1]); last = -999; info["boards"] = []; k = 0
    for s in np.arange(60, t.len - 60, 12):
        i = int(s / t.ds) % t.n
        if s - last > 230 and np.abs(np.take(t.k, range(i - 2, i + 6), mode="wrap")).max() < 1 / 420 and not getattr(t, "kind", np.zeros(t.n))[i] and all(abs(s - e["s"]) > 45 for e in info["events"]):
            side = 1 if k % 2 else -1; x, y, z, w = beside(t, s, side, 10.5)
            if clear(t, x, z, 8) and abs(y - t.P[i, 1]) < 9: O.append(["boardframe", x, y - 0.3, z, t.yaw(s) + math.pi - side * 0.5, 1, 1, 1]); info["boards"].append([round(v, 2) for v in (x, y - 0.3, z, t.yaw(s) + math.pi - side * 0.5)] + [k % 6]); last = s; k += 1
@track
def canyon():
    t = Track("canyon", [(-400, 0, 160), (200, -60, 200), (560, -200, 150), (860, 60, 180), (700, 360, 110), (420, 260, 110), (260, 480, 120), (480, 760, 150), (120, 900, 170), (-180, 640, 130), (-420, 800, 140), (-700, 520, 180), (-500, 260, 110), (-720, 60, 120)], 8.5, [(0.0, 20), (0.12, 14), (0.24, 34), (0.36, 48), (0.47, 24), (0.58, 12), (0.70, 30), (0.82, 44), (0.92, 26)], 0.86, 0.02, 4.0, 0.62).line(); r = np.random.default_rng(8); t.kind = np.zeros(t.n)
    def nat(X, Z, dist, sd, i, sh): f = fbm(sh, 34, 21, 5); g = fbm(sh, 13, 40, 4); wall = smooth(14, 48, dist + g * 14); hill = 24 + f * 20 + 44 * wall * smooth(-0.9, 0.35, f + 0.25 * g); st = 15.0; q = hill / st; fl = np.floor(q); fr = q - fl; return (fl + smooth(0.62, 0.98, fr) * 0.9 + fr * 0.1) * st * 0.72 + t.P[i, 1] * 0.55 * smooth(400, 40, dist)
    t.land(nat, soft=30, near=6); info = dict(name="Red Mesa Run", theme="canyon", sun=[0.55, 0.42, -0.45], inside=1, laps=2, tunnels=[]); O = []
    scatter(t, O, r, 420, lambda x, z, d, e, y: d < 300, [("cactus", 0.7, 1.4, 3), ("bush", 0.5, 1.3, 4), ("rock", 0.5, 2.4, 4), ("rock2", 0.6, 2.4, 2)], "b06a44")
    for q in (0.17, 0.655): s = q * t.len; p = t.P[int(q * t.n)]; O.append(["arch", p[0], p[1] - 3, p[2], t.yaw(s), 1, 1, 1])
    info["ramps"] = [[0.065 * t.len, 0, 0], [0.425 * t.len, 2.5, 0], [0.735 * t.len, -2.0, 0]]; info["events"] = [dict(kind="spire", s=round(0.135 * t.len), side=1), dict(kind="tanker", s=round(0.31 * t.len), side=-1), dict(kind="lift", s=round(0.535 * t.len), side=0), dict(kind="tower", s=round(0.80 * t.len), side=1), dict(kind="spire", s=round(0.93 * t.len), side=-1)]; dressing(t, O, info, r); L, t.lw = t.light(info["sun"], O); save(t, info, O, L, None, smooth(-0.2, 0.9, fbm(t.H.shape, 12, 60, 3))); return t, info, O
@track
def neon():
    t = Track("neon", [(-300, 0, 90), (420, 0, 75), (420, 260, 60), (640, 260, 70), (640, 600, 110), (200, 660, 90), (60, 420, 70), (-150, 420, 62), (-150, 640, 75), (-430, 600, 110), (-480, 200, 130)], 8.5, [(0.0, 3), (0.15, 3), (0.27, 7), (0.40, 3), (0.52, 9), (0.64, 4), (0.76, 3), (0.88, 6)], 1.06, 0.045, 4.0, 0.85).line(); r = np.random.default_rng(12); t.kind = np.zeros(t.n)
    t.land(lambda X, Z, dist, sd, i, sh: t.P[i, 1] * smooth(200, 60, dist) + 2.0 - 9 * smooth(110, 130, Z - 640 * 1.06 - 30), soft=90, near=10, drop=0.9); info = dict(name="Neon Quay", theme="neon", sun=[0.3, 0.8, 0.4], inside=1, laps=2, tunnels=[]); O = []; B = []; W = 2048; Hh = 40; glow = np.zeros((2 * Hh, W, 3)); nl = int(t.len / 2); lw = t.lw = t.half + 2.5; nd = int(2 * lw); lit = np.zeros((nd, nl, 3)); ds, dd = np.arange(nl) * t.len / nl, (np.arange(nd) + 0.5) - lw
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
            if all(t.kd.query([q[0], q[2]])[0] > t.half + set_ - 1.6 for q in cs) and all(abs(p[0] - b[1]) + abs(p[2] - b[3]) > 14 for b in B) and not (p[2] > 640 * 1.06 + 40):
                seed = r.random(); y = float(t.height(p[0], p[2])[0]); B.append(["build", p[0], y - 1.0, p[2], t.yaw(c) + (math.pi / 2 if side > 0 else -math.pi / 2), w - 0.6, h, dep, seed, side]); mirror(c, side, 0, 4.4, w - 1.5, hex3(["ffd9a0", "ff9ac0", "9fe8ff", "fff0c8"][int(seed * 40) % 4]), 0.75); mirror(c, side, 6, min(h, 40), w - 2, hex3(["ffcf8a", "a9c8ff", "ffe6c0"][int(seed * 90) % 3]), 0.10); shine(c, side * (t.half + 2), hex3(["ffd9a0", "ff9ac0", "9fe8ff", "fff0c8"][int(seed * 40) % 4]), 0.16, w * 0.4, 5)
                for slot in r.permutation(3)[:r.integers(1, 4)]:
                    col = NEON[r.integers(8)]; kind = r.integers(12); q = c + (slot - 1) * w / 3; j = int(q / t.ds) % t.n; tall = r.random() < 0.55; hh = r.uniform(7, 12) if tall else r.uniform(5.2, 7.5); sz = (2.0, 7.0) if tall else (min(7.5, w / 3 - 0.6), min(7.5, w / 3 - 0.6) * 0.3); base = t.P[j] + t.R[j] * side * (t.half + set_ - (1.3 if tall else 0.25)); signs.append([round(float(v), 2) for v in (base[0], t.P[j, 1] + hh, base[2])] + [round(t.yaw(q) + (math.pi if tall else (math.pi / 2 if side > 0 else -math.pi / 2)), 3), sz[0], sz[1], int(kind), col, int(tall)]); mirror(q, side, hh - sz[1] / 2, hh + sz[1] / 2, 1.2 if tall else sz[0], hex3(col), 1.0); shine(q, side * (t.half + 1), hex3(col), 0.22, 7, 6)
                s += w + (r.uniform(1, 3) if r.random() < 0.8 else 9)
            else: s += 7
    for _ in range(1500):
        x, z = r.uniform(t.gx[4], t.gx[-5]), r.uniform(t.gz[4], 640 * 1.06 + 20); d = t.kd.query([x, z])[0]
        if d < t.half + 48 or d > 300 or len(B) > 330 or min(abs(x - b[1]) + abs(z - b[3]) for b in B) < 46: continue
        B.append(["build", x, float(t.height(x, z)[0]) - 1, z, r.integers(4) * math.pi / 2, r.uniform(24, 40), r.uniform(50, 190), r.uniform(24, 40), r.random(), 0])
    for j, s in enumerate(np.arange(14, t.len, 34)):
        side = 1 if j % 2 else -1; p = t.at(np.array(s), np.array(side * (t.half + 2.1))); O.append(["lamp", p[0], p[1] - 0.1, p[2], t.yaw(s) + (0 if side < 0 else math.pi), 1, 1, 1]); warm = np.array([1.0, 0.72, 0.42]); shine(s, side * (t.half - 1.0), warm, 0.62, 8.5, 6.0); mirror(s, side, 8.6, 10.4, 2.2, warm, 1.0)
    info["ramps"] = [[0.105 * t.len, -3.0, 0], [0.80 * t.len, 0, 0]]; info["events"] = [dict(kind="drop", s=round(0.165 * t.len), side=1), dict(kind="tanker", s=round(0.33 * t.len), side=-1), dict(kind="drop", s=round(0.455 * t.len), side=1), dict(kind="lift", s=round(0.585 * t.len), side=0), dict(kind="tower", s=round(0.90 * t.len), side=1)]; info["signs"] = signs; dressing(t, O, info, r); O = [o for o in O if o[0] != "boardframe"]; info["boards"] = []; t.vis = np.ones(t.H.shape); t.ao = np.ones(t.H.shape); save(t, info, O + B, np.sqrt(np.clip(lit + 0.03, 0, 1)), np.sqrt(np.clip(gaussian_filter(glow, (0.5, 0.6, 0)), 0, 1))); return t, info, O + B
for k, f in ALL.items():
    if not ONLY or k in ONLY: plot(*f())
