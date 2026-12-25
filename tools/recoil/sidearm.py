# How a pistol is held with two hands: a high firing hand, thumbs forward, the other hand's
# fingers over the first hand's fingers. All joints of a hand are worked out together, so that
# skin lies on steel and on the other hand, and nowhere in it.
# sidearm.py GUNS_DIR GRIPS.json      (WORK holds arms.npz; only the pistol's grip, safe and fore change)
import sys, os
from scipy import ndimage as nd
from scipy.optimize import minimize as least
from scipy.spatial.transform import Rotation as Ro
HERE = os.path.dirname(os.path.abspath(__file__)); GRIPS = sys.argv[2]
exec(open(HERE + "/grips.py").read().split("exec(open(")[0])
STEP = 0.0015; LO = np.array([-0.13, -0.19, -0.16]); N = np.array([190, 160, 250])
def solid(parts, bones=()):          # signed distance to the outside of things: positive is air
    full = np.zeros(N, bool)
    for V, F in parts:
        T = V[F]; L = np.linalg.norm(np.stack([T[:, 1] - T[:, 0], T[:, 2] - T[:, 1], T[:, 0] - T[:, 2]]), axis=2).max(0)
        for t, l in zip(T, L):
            k = max(2, int(l / STEP) + 2); a, b = np.meshgrid(np.linspace(0, 1, k), np.linspace(0, 1, k)); m = a + b <= 1.0001; a, b = a[m], b[m]
            q = np.round((t[0] + a[:, None] * (t[1] - t[0]) + b[:, None] * (t[2] - t[0]) - LO) / STEP).astype(int); q = q[((q >= 0) & (q < N)).all(1)]; full[tuple(q.T)] = True
    for a, b, r in bones:
        G = np.stack(np.meshgrid(*[np.arange(n) * STEP + o for n, o in zip(N, LO)], indexing="ij"), -1); d = b - a; u = np.clip(((G - a) @ d) / (d @ d), 0, 1); full |= np.linalg.norm(G - a - u[..., None] * d, axis=-1) < r
    air, _ = nd.label(~full); out = air == air[0, 0, 0]
    return (nd.distance_transform_edt(out) - nd.distance_transform_edt(~out) - 0.5) * STEP
def far(sdf, p): return nd.map_coordinates(sdf, ((p - LO) / STEP).T, order=1, mode="nearest")
class Lay:
    def __init__(s, side, sdf, wrist, fwd, palm, goals, base, touch, firm=0.1):
        s.h = HANDS[side]; s.sdf = sdf; s.goals = goals; s.base = np.array(base, float); s.touch = touch; s.firm = firm; f = unit(fwd); p = np.asarray(palm, float); p = unit(p - f * (p @ f)); s.R0 = np.stack([f, p, np.cross(f, p)], 1) @ s.h.rest.T; s.w0 = np.array(wrist) / 1000
    def frame(s, x): R = Ro.from_rotvec(x[3:6]).as_matrix() @ s.R0; w = s.w0 + x[:3] / 50; return [R, w - R @ s.h.J["hand"]]
    def pose(s, x): return {k: list(x[6 + (k - 1) * 4: 10 + (k - 1) * 4]) for k in range(1, 6)}
    def cost(s, x, tell=False):
        h = s.h; H = s.frame(x); P = s.pose(x); c = 0.0; say = {}
        palm = far(s.sdf, GV[h.pv] @ H[0].T + H[1]); c += (np.minimum(palm + 0.0015, 0) ** 2).sum() * 4e5 * s.push; near = np.sort(palm)[:14].mean(); c += s.push * s.touch.get("palm", 0) * (near ** 2) * 1e5; say["palm"] = (palm.min(), near)
        pts = [h.points(P, k, j, H)[::2] for k in range(1, 6) for j in range(1, 4)]; cuts = np.cumsum([len(p) for p in pts])[:-1]; say_ = dict(zip([(k, j) for k in range(1, 6) for j in range(1, 4)], np.split(far(s.sdf, np.concatenate(pts)), cuts)))
        for k in range(1, 6):
            for j in range(1, 4):
                d = say_[k, j]; c += (np.minimum(d + (0.0022 if j == 3 else 0.0014), 0) ** 2).sum() * 9e5 * s.push
                n = np.sort(d)[:6].mean(); say[k, j] = (d.min(), n); c += s.push * s.touch.get((k, j), 0) * n * n * 1e5
        for name, (g, w) in s.goals.items():
            if name == "web": p = H[0] @ (0.52 * h.J["f11"] + 0.48 * h.J["f21"] + 0.004 * h.fwd) + H[1]
            elif name.startswith("pad"): p = h.pad(P, int(name[3]), H)
            else: p = H[0] @ h.J[name] + H[1]
            say[name] = np.round(1000 * p, 0); c += s.pull * w * ((p - np.array(g) / 1000) ** 2).sum() * 1e4
        q = x[6:26].reshape(5, 4); c += 0.35 * ((q - s.base) ** 2).sum()
        for k in range(1, 5):       # fingers fold the way tendons let them: the last joint half as much as the middle one, none of them backwards
            c += 1.6 * (q[k, 3] - 0.55 * q[k, 2]) ** 2 + 30 * (np.minimum(q[k, 1:], 0) ** 2).sum() + 30 * (np.maximum(q[k, 1:] - [1.55, 1.85, 1.1], 0) ** 2).sum() + 14 * max(0, abs(q[k, 0]) - 0.16) ** 2
        for k in range(2, 5): c += 1.0 * (q[k, 1] - q[k - 1, 1]) ** 2 * (0 if k == 2 and s.touch.get("free") else 1)
        c += 20 * (np.maximum(np.abs(q[0]) - [0.6, 0.5, 0.55, 0.6], 0) ** 2).sum() + s.firm * (x[3:6] ** 2).sum()
        if tell:
            for a, b in say.items(): print("  ", a, (1000 * np.array(b)).round(1) if isinstance(b, tuple) else b, end=";")
            print()
        return c
    def go(s):
        x = np.concatenate([np.zeros(6), s.base.ravel()])
        for i, (s.push, s.pull) in enumerate([(0.0, 3.0), (0.08, 3.0), (1.0, 2.0), (1.0, 1.0)]):      # first to the right place, then out of the steel, then onto it
            r = least(s.cost, x, method="L-BFGS-B", options=dict(maxiter=45, eps=1e-4)); x = r.x + (np.random.default_rng(i).normal(0, 0.006, 26) if i < 3 else 0)
        s.x = r.x; print(s.h.s, "cost", round(float(r.fun), 2)); s.cost(r.x, True); return s
    def out(s): H = s.frame(s.x); w = H[0] @ s.h.J["hand"] + H[1]; return dict(side=s.h.s, at=w.round(5).tolist(), turn=H[0].round(5).ravel().tolist(), fingers=[[round(float(v), 3) for v in k] for k in s.pose(s.x).values()])
def bones(r):          # the inside of a finished hand, so that it counts as solid
    h = HANDS[r["side"]]; R = np.array(r["turn"]).reshape(3, 3); at = np.array(r["at"]) - R @ h.J["hand"]; P = {k + 1: r["fingers"][k] for k in range(5)}; out = []
    for k in range(1, 6):
        c, t = h.fk(P, k); q = [R @ c[j][1] + at for j in range(3)] + [R @ t + at]; out += [(q[0], q[1], 0.007), (q[1], q[2], 0.006), (q[2], q[3], 0.004)]
        if k > 1: out.append((R @ h.J["hand"] + at, q[0], 0.009))
    return out + [(R @ (h.J["hand"] - 0.03 * h.fwd) + at, R @ (h.J["hand"] + 0.05 * h.fwd) + at, 0.022)]
GUN = triangles("pistol", ("trigger",)); exec(open(HERE + "/two_hands.py").read())
