# Where every hand goes and how its fingers close: each finger turns until it touches the weapon.
# grips.py GUNS_DIR OUT      (WORK holds arms.npz)
import sys, os, json, base64, zlib, numpy as np
from scipy.optimize import minimize
import bpy
from mathutils.bvhtree import BVHTree
from mathutils import Vector
GUNS = sys.argv[1].rstrip("/") + "/"; Z = np.load(os.environ["WORK"] + "/arms.npz"); INFO = json.loads(str(Z["info"])); BONES = [b[0] for b in json.loads(str(Z["bones"]))]; IX = {n: i for i, n in enumerate(BONES)}
GV, GW, GN, GF = Z["glove_V"], Z["glove_W"], Z["glove_N"], Z["glove_F"]
def unit(v): v = np.asarray(v, float); return v / np.linalg.norm(v)
def rot(ax, a): x, y, z = ax; c, s = np.cos(a), np.sin(a); K = np.array([[0, -z, y], [z, 0, -x], [-y, x, 0]]); return np.eye(3) + s * K + (1 - c) * K @ K
def gun(name, only=None, without=()):
    f = open(GUNS + name + ".txt"); h = json.loads(f.readline()); f.readline(); b = zlib.decompress(base64.b64decode(f.readline())); V = []; F = []; n = 0
    for p, d in h["parts"].items():
        if p == "glass" or p in without or (only and p not in only): continue
        lo, hi = np.array(d["lo"]), np.array(d["hi"]); v = np.frombuffer(b, np.uint16, d["n"] * 3, d["p"][0]).reshape(-1, 3) / 65535 * (hi - lo) + lo + d["at"]; f_ = np.frombuffer(b, np.uint16, d["f"][1], d["f"][0]).reshape(-1, 3)[:, ::-1].astype(int); V.append(v); F.append(f_ + n); n += len(v)
    return BVHTree.FromPolygons([Vector(p) for p in np.vstack(V)], [tuple(map(int, f)) for f in np.vstack(F)])
def deep(tree, pts):       # how far inside (positive), or how far away (negative)
    out = np.empty(len(pts))
    for i, p in enumerate(pts):
        a = tree.find_nearest(Vector(p), 0.06)
        if a[0] is None: out[i] = -0.06; continue
        d = np.array(p) - np.array(a[0]); s = d @ np.array(a[1]); out[i] = -a[3] if s >= 0 else (a[3] if a[3] < 0.022 else -a[3])
    return out

class Hand:
    def __init__(s, side):
        s.s = side; s.i = INFO[side]; s.J = {k: np.array(v) for k, v in s.i["joints"].items()}; s.fwd, s.palm = np.array(s.i["fwd"]), np.array(s.i["palm"]); s.rest = np.stack([s.fwd, s.palm, np.cross(s.fwd, s.palm)], 1)
        s.side = unit(s.J["f21"] - s.J["f51"]); s.v = {}
        own = GW[:, [IX[f"{n}{side}"] for n in ["hand", "twist"] + [f"f{k}{j}" for k in range(1, 6) for j in range(1, 4)]]]; mine = own.sum(1) > 0.9
        for k in range(1, 6):
            for j in range(1, 4):
                q = np.where(mine & (GW[:, IX[f"f{k}{j}{side}"]] > 0.55))[0]; q = q[(GN[q] @ s.inner(k, j)) > -0.2]; s.v[k, j] = q[:: max(1, len(q) // 70)]
        q = np.where(mine & (GW[:, IX["hand" + side]] > 0.9) & (GN @ s.palm > 0.3))[0]; s.pv = q[:: max(1, len(q) // 160)]
        c = s.J["hand"] * 0.38 + s.J["f31"] * 0.62; d = GV[q] - c; off = np.linalg.norm(d - np.outer(d @ s.palm, s.palm), axis=1); s.c = GV[q[off.argmin()]]
    def inner(s, k, j): return unit(np.cross(np.array(s.i["flex"][f"f{k}{j}"]), s.J[f"f{k}{j+1}"] - s.J[f"f{k}{j}"] if j < 3 else np.array(s.i["tails"][str(k)]) - s.J[f"f{k}{j}"]))
    def fk(s, pose, k):       # turns of one finger, in the hand's rest frame: [spread, a, b, c]
        a = pose[k]; R = rot(s.palm if k > 1 else s.fwd, a[0]); at = s.J[f"f{k}1"]; out = []
        for j in range(1, 4):
            R = R @ rot(np.array(s.i["flex"][f"f{k}{j}"]), a[j]); out.append((R, at)); nxt = s.J[f"f{k}{j+1}"] if j < 3 else np.array(s.i["tails"][str(k)]); at = at + R @ (nxt - s.J[f"f{k}{j}"])
        return out, at
    def points(s, pose, k, j, H):
        (R, t) = s.fk(pose, k)[0][j - 1]; p = (GV[s.v[k, j]] - s.J[f"f{k}{j}"]) @ R.T + t; return p @ H[0].T + H[1]
    def pad(s, pose, k, H): c, t = s.fk(pose, k); R = c[2][0]; q = t * 0.62 + c[2][1] * 0.38 + R @ s.inner(k, 3) * 0.0085; return H[0] @ q + H[1]
    def place(s, at, palm, fwd):
        f = unit(fwd); p = np.asarray(palm, float); p = unit(p - f * (p @ f)); R = np.stack([f, p, np.cross(f, p)], 1) @ s.rest.T; return [R, np.asarray(at) / 1000 - R @ s.c]
HANDS = {"R": Hand("R"), "L": Hand("L")}
REST = {1: [0, 0, 0, 0], 2: [0, 0.10, 0.10, 0.05], 3: [0, 0.12, 0.12, 0.06], 4: [0, 0.14, 0.14, 0.08], 5: [0, 0.16, 0.16, 0.1]}
LIM = {1: [0, 0.75, 0.75, 0.85], 2: [0, 1.45, 1.75, 1.15], 3: [0, 1.5, 1.8, 1.15], 4: [0, 1.5, 1.8, 1.15], 5: [0, 1.5, 1.8, 1.15]}

def close(side, tree, at, palm, fwd, squash=0.0015, thumb=(0.0, -0.15, 0.0, 0.0), spread=0.03, reach=None, most=None, slide=True, only=None, fixed=None, start=None, H=None):
    h = HANDS[side]; given = H is not None; H = H or h.place(at, palm, fwd); p = unit(np.asarray(palm, float) - unit(fwd) * (np.asarray(palm, float) @ unit(fwd)))
    if slide and tree and not given:
        best = None
        for step in np.arange(-0.045, 0.05, 0.001):
            d = deep(tree, GV[h.pv] @ H[0].T + H[1] + p * step).max()
            if d > squash: break
            best = step
        if best is not None: H[1] = H[1] + p * best
    pose = {k: list(v) for k, v in (start or REST).items()}; sg = 1 if (np.cross(h.palm, h.fwd) @ h.side) > 0 else -1
    for k in range(2, 6): pose[k][0] = spread * sg * (3.4 - k)
    pose[1] = list(thumb)
    if fixed: pose.update({k: list(v) for k, v in fixed.items()})
    for k in range(1, 6):
        if (fixed and k in fixed) or not tree: continue
        lim = [min(a, b) for a, b in zip(LIM[k], (most or {}).get(k, LIM[k]))]; free = [1, 2, 3] ; step = 0.05
        for turn in range(90):
            if not free: break
            for j in list(free):
                old = pose[k][j]; pose[k][j] = old + step * (1 if j < 3 else 0.7)
                bad = pose[k][j] > lim[j] or max(deep(tree, h.points(pose, k, i, H)).max() for i in range(j, 4)) > 0.0016
                if bad: pose[k][j] = old; free.remove(j) if j in free else None
    for k, goal in (reach or {}).items():
        g = np.array(goal) / 1000; x0 = np.array([0.0, 0.5, 0.5, 0.25]) if k > 1 else np.array([0.1, 0.1, 0.1, 0.1])
        def cost(x):
            q = {**pose, k: list(x)}; c = 4e4 * ((h.pad(q, k, H) - g) ** 2).sum(); c += 3 * max(0, abs(x[0]) - 0.35) ** 2 * 100 + 40 * (np.minimum(x[1:] + 0.12, 0) ** 2).sum() + 40 * (np.maximum(x[1:] - np.array(LIM[k][1:]), 0) ** 2).sum() + 0.15 * (x[3] - 0.6 * x[2]) ** 2 + 0.05 * x[0] ** 2
            if tree: c += sum((np.maximum(deep(tree, h.points(q, k, j, H)[::3]) - 0.0012, 0) ** 2).sum() for j in (1, 2, 3)) * 2e4
            return c
        r = min((minimize(cost, x, method="Nelder-Mead", options=dict(maxiter=320, xatol=1e-3, fatol=1e-4)) for x in (x0, np.array([0.1, 0.9, 0.7, 0.3]), np.array([-0.1, 0.2, 0.9, 0.5]))), key=lambda r: r.fun); pose[k] = [float(v) for v in r.x]; print("   reach", k, "off by mm", round(1000 * float(np.linalg.norm(h.pad(pose, k, H) - g)), 1))
    d = [round(1000 * float(max(deep(tree, h.points(pose, k, j, H)).max() for j in (1, 2, 3))), 1) for k in range(1, 6)] if tree else []
    w = H[0] @ h.J["hand"] + H[1]      # where the wrist goes; the turn is that of the bone
    return dict(side=side, at=w.round(5).tolist(), turn=H[0].round(5).ravel().tolist(), fingers=[[round(float(v), 3) for v in pose[k]] for k in range(1, 6)]), d
def triangles(name, without=()):
    f = open(GUNS + name + ".txt"); h = json.loads(f.readline()); f.readline(); b = zlib.decompress(base64.b64decode(f.readline())); V = []; F = []; n = 0
    for p, d in h["parts"].items():
        if p == "glass" or p in without: continue
        lo, hi = np.array(d["lo"]), np.array(d["hi"]); v = np.frombuffer(b, np.uint16, d["n"] * 3, d["p"][0]).reshape(-1, 3) / 65535 * (hi - lo) + lo + d["at"]; F.append(np.frombuffer(b, np.uint16, d["f"][1], d["f"][0]).reshape(-1, 3)[:, ::-1].astype(int) + n); V.append(v); n += len(v)
    return np.vstack(V), np.vstack(F)
def posed(side, r):            # the glove of a finished hold, as a thing the other hand can lie on
    h = HANDS[side]; R = np.array(r["turn"]).reshape(3, 3); at = np.array(r["at"]) - R @ h.J["hand"]; pose = {k + 1: r["fingers"][k] for k in range(5)}; out = np.zeros_like(GV); w = np.zeros(len(GV))
    for n in ("hand", "twist"): q = GW[:, IX[n + side]]; out += q[:, None] * GV; w += q
    for k in range(1, 6):
        c, _ = h.fk(pose, k)
        for j in range(1, 4): q = GW[:, IX[f"f{k}{j}{side}"]]; out += q[:, None] * ((GV - h.J[f"f{k}{j}"]) @ c[j - 1][0].T + c[j - 1][1]); w += q
    ok = w > 0.98; f = GF.reshape(-1, 3); f = f[ok[f].all(1)]; use, back = np.unique(f, return_inverse=True); return (out[use] @ R.T + at), back.reshape(-1, 3)
def tree_of(*parts):
    V = []; F = []; n = 0
    for v, f in parts: V.append(v); F.append(f + n); n += len(v)
    return BVHTree.FromPolygons([Vector(p) for p in np.vstack(V)], [tuple(map(int, f)) for f in np.vstack(F)])
# A hand laid around something as a whole: joints and pads are told where to be, the skin stays outside.
def settle(side, tree, at, palm, fwd, goals, thumb=(0.0, 0.1, 0.1, 0.1), soft=0.002, face=None, turns=3):
    h = HANDS[side]; H0 = h.place(at, palm, fwd); mine = np.concatenate([h.pv[::2]] + [h.v[k, 1][::3] for k in range(2, 6)])
    from scipy.spatial.transform import Rotation as Ro
    def frame(x): R = Ro.from_rotvec(x[3:6]).as_matrix() @ H0[0]; c = H0[0] @ h.c + H0[1] + x[:3] / 100; return [R, c - R @ h.c]
    def cost(x, tell=False):
        H = frame(x); pose = {**REST, 1: list(x[6:10])}; c = 0.0
        for k, (g, w) in goals.items():
            g = np.array(g) / 1000
            if k == "thumb": p = h.pad(pose, 1, H)
            elif k == "web": p = H[0] @ (0.52 * h.J["f11"] + 0.48 * h.J["f21"] + 0.004 * h.fwd) + H[1]
            else: p = H[0] @ h.J[k] + H[1]
            if tell: print("   ", k, np.round(1000 * (p - g), 1))
            c += w * ((p - g) ** 2).sum() * 1e4
        c += 6 * (np.maximum(0, -x[7:10] - 0.25) ** 2).sum() + 6 * (np.maximum(0, x[7:10] - np.array([0.7, 0.75, 0.8])) ** 2).sum() + 3 * max(0, abs(x[6]) - 0.6) ** 2 + 0.02 * (x[7:10] ** 2).sum() + 0.15 * (x[3:6] ** 2).sum()
        d = deep(tree, GV[mine] @ H[0].T + H[1]); c += (np.maximum(d - soft, 0) ** 2).sum() * 6e4
        for j in (1, 2, 3): c += (np.maximum(deep(tree, h.points(pose, 1, j, H)[::2]) - 0.001, 0) ** 2).sum() * 6e4
        return c
    x = np.concatenate([np.zeros(6), thumb])
    for i in range(turns): r = minimize(cost, x, method="Powell", options=dict(maxiter=6, xtol=1e-3, ftol=1e-4)); x = r.x
    cost(x, True); print("    settled", round(float(r.fun), 3), "turned", np.round(np.degrees(x[3:6])), "thumb", np.round(x[6:10], 2)); return frame(x), [float(v) for v in x[6:10]]
def flat(side, at, palm, fwd, fingers): return close(side, None, at, palm, fwd, slide=False, fixed=fingers)
OUT = {}
def add(gun_, name, r): OUT.setdefault(gun_, {})[name] = r[0]; print(gun_, name, r[1])
exec(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "holds.py")).read())
json.dump(OUT, open(sys.argv[2], "w"), separators=(",", ":"))
