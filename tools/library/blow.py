# One step above author.py, for blows with weight in them. The weapon is told as
# angles round the breast, so its way is an arc whatever the keys; the steps are
# real, the body goes where the feet carry it, and the eyes stay ahead.
#   a = Blow(seconds)
#   a.body((t, x, y, z,  yaw, bow, lean,  yaw, bow, lean), ...)   hips; pelvis; chest on top of it
#   a.look((t, yaw, bow), ...)        where the head looks, in the world
#   a.swing((t, az, el, far, blade az, blade el), ...[, gap=])   the leading hand seen from between
#       the shoulders, and where the weapon points: az 0 ahead, + to his left, - to his right,
#       180 behind; el 0 level, 90 up, and on over the top: 180 is level behind him
#   a.carry((t, grip xyz, blade xyz), ...)   or held close, told in the chest's own frame
#   a.shield((t, az, el, far), ...)   the left wrist told the same way, elbow by itself
#   a.cuts = [(hit, from, to), ...]   a.hits is the first of them; a.marks what a game wants to know
import numpy as np, skeleton as K, clean as C
from author import Act, curve, eul
from skeleton import R, I, Pose, soft, unit
def way(az, el): a, e = np.radians(az), np.radians(el); return np.stack([np.sin(a) * np.cos(e), np.sin(e), np.cos(a) * np.cos(e)], -1)
class Blow(Act):
    def __init__(s, sec): super().__init__(sec); s.marks = {}; s.cuts = []; s.looks = [(0, 0, 4)]
    def body(s, *k): s.hip(*[x[:4] for x in k]); s.pelvis(*[(x[0], *x[4:7]) for x in k]); s.chest(*[(x[0], *x[7:10]) for x in k]); return s
    def look(s, *k): s.looks = list(k); return s
    @property
    def hits(s): return s.cuts[:1]
    def trunk(s):                                        # between the shoulders, and how the chest is turned there
        p, c = eul(s.get("pelvis", (0, 0, 0))), s.get("chest", (0, 0, 0)); at = s.get("hip", (0, .93, 0)); q = p
        at = at + q.apply(K.OFF[1])
        for w, o in ((.3, 2), (.35, 3)): q = q * eul(c * w); at = at + q.apply(K.OFF[o])
        q = q * eul(c * .35); return at + q.apply([0, .115, 0]), q
    def swing(s, *k, gap=None, lead="r"):
        s.swings = (k, gap, lead); return s
    def shield(s, *k): s.shields = k; return s
    def carry(s, *k): s.carried = k; return s            # (t, grip, blade) in the chest's own frame, from between the shoulders: for rolls
    def retime(s, *pairs):                               # the same movement on another clock: (old, new), ...
        a, b = zip(*pairs); f = lambda t: float(np.interp(t, a, b)); g = lambda ks: [(f(k[0]), *k[1:]) for k in ks]; s.k = {n: g(k) for n, k in s.k.items()}; s.looks = g(s.looks)
        if hasattr(s, "swings"): s.swings = (g(s.swings[0]), *s.swings[1:])
        for n in ("shields", "carried"):
            if hasattr(s, n): setattr(s, n, g(getattr(s, n)))
        s.cuts = [tuple(f(t) for t in c) for c in s.cuts]; s.marks = {n: f(t) for n, t in s.marks.items()}; s.sec = b[-1]; s.t = np.arange(int(round(s.sec * 30)) + 1) / 30; return s
    def toes(s):                                         # a heel that comes up turns round the ball of the foot, which stays on the floor
        for f in ("foot_l", "foot_r"):
            if f not in s.k: continue
            v = curve(s.k[f], s.t); o = K.OFF[I["ball_l"]]; q = lambda tip: R.from_euler("YX", np.stack([v[:, 3], tip], 1), degrees=True).apply(np.tile(o, (len(v), 1))); d = q(0 * v[:, 4]) - q(v[:, 4]); under = K.SOLE_BALL - (v[:, 1] + q(v[:, 4])[:, 1]); w = np.where(d[:, 1] > .002, np.clip(under / np.maximum(d[:, 1], .002), 0, 1), 0); v[:, :3] += d * w[:, None]
            s.k[f] = [(t, *x) for t, x in zip(s.t, v)]
    def leash(s):                                        # a foot is never further off than a leg on its toes can reach: it trails after him, or lands a little later
        pel = eul(s.get("pelvis", (0, 0, 0))); hip = s.get("hip", (0, .93, 0))
        for f, g in (("foot_l", 1), ("foot_r", -1)):
            if f not in s.k or "own_" + f in s.k: continue
            v = curve(s.k[f], s.t); hp = hip + pel.apply([.095 * g, 0, 0]); o = K.OFF[I["ball_l"]]; q = lambda tip: R.from_euler("YX", np.stack([v[:, 3], tip], 1), degrees=True).apply(np.tile(o, (len(v), 1))); up = np.maximum(v[:, 4], 46); a = np.where((v[:, 1] < .30)[:, None], v[:, :3] + q(v[:, 4]) - q(up), v[:, :3]); d = (hp - a) * [1, 0, 1]; far = np.linalg.norm(d, axis=1); most = np.sqrt(np.maximum(.04, .885 ** 2 - (hp - a)[:, 1] ** 2)); pull = np.maximum(0, far - most)
            if pull.max() < .004: continue
            n = np.maximum(pull, soft(pull, 1.2, mode="nearest")); v[:, :3] += d / np.maximum(far, 1e-6)[:, None] * n[:, None]; ahead = (a - hp)[:, 2] > 0; v[:, 1] += np.where(ahead & (v[:, 1] < .12), np.minimum(n * .35, .035), 0); s.k[f] = [(t, *x) for t, x in zip(s.t, v)]; s.miss["leash " + f] = (round(float(n.max()), 3), round(float(s.t[n.argmax()]), 2))
    def pose(s, tidy=True):
        s.toes(); s.leash()
        at, q = s.trunk(); want = curve(s.looks, s.t); r = (q.inv() * eul(np.concatenate([want, 0 * want[:, :1]], 1))).as_euler("YXZ", degrees=True); r = np.stack([np.clip(r[:, 0], -72, 72), np.clip(r[:, 1], -50, 45), np.clip(-r[:, 2], -30, 30)], 1); s.k.setdefault("head", [(t, *x) for t, x in zip(s.t, soft(r, 1.0, axis=0, mode="nearest"))])
        if hasattr(s, "swings"):
            k, gap, lead = s.swings; v = curve([x[:6] for x in k], s.t); p = at + way(v[:, 0], v[:, 1]) * v[:, 2:3]; b = way(v[:, 3], v[:, 4])
            if gap is not None and any(len(x) > 6 for x in k): g = curve([(x[0], x[6] if len(x) > 6 else gap) for x in k], s.t)[:, 0]
            else: g = np.full(len(s.t), gap or 0.0)
            s.weapon(*[(t, *x, *y, z) for t, x, y, z in zip(s.t, p, b, g)], gap=gap, lead=lead); s.path = p
        if hasattr(s, "carried"): v = curve(s.carried, s.t); s.weapon(*[(t, *x, *y) for t, x, y in zip(s.t, at + q.apply(v[:, :3]), q.apply(unit(v[:, 3:6])))], gap=None)
        if hasattr(s, "shields"): v = curve(s.shields, s.t); s.hand("l", *[(t, *x) for t, x in zip(s.t, at + way(v[:, 0], v[:, 1]) * v[:, 2:3])])
        P = super().pose(tidy); n = getattr(s, "round", 0); return P.cut(n, 2 * n) if n else P      # a loop is told three times round and the middle one kept
def stride(clip, sec, go, back=False, fam="move"):       # the legs of a recorded run, `sec` long and `go` metres far, along +z: hips and, for each foot, its ball from the hips, yaw, tip
    import os, compile as M
    global SEEN
    if fam not in SEEN: SEEN[fam] = M.load(os.path.dirname(os.path.abspath(__file__)) + "/../../library/moves/" + fam + ".txt")
    e, P, _ = SEEN[fam][clip]; n = len(P) - 1; m = int(round(sec * 30)); J = P.joints(); h = P.hip * K.LEG; long = h[-1, 2] - h[0, 2]; u = np.arange(m + 1) / m * n; u = n - u if back else u; r = lambda v: np.stack([np.interp(u, np.arange(n + 1), c) for c in v.T], 1)
    t = np.arange(n + 1) / n; mid = np.stack([h[:, 0] * 0 + h[:-1, 0].mean(), 0 * t, h[0, 2] + long * t], 1); mid[:, 2] += (h - mid)[:-1, 2].mean(); k = go / long; out = {"hip": r(h - mid), "pelvis": r(P.q("pelvis").as_euler("YXZ", degrees=True) * [1, 1, -1])}
    for s_ in "lr":
        q = P.q("foot_" + s_); f = q.apply([0, 0, 1.0]); yaw = np.degrees(np.arctan2(f[:, 0], f[:, 2])); ok = np.hypot(f[:, 0], f[:, 2]) * np.sign(f[:, 2]) > .5; m_ = np.arange(-n, 2 * n + 1); g = np.tile(ok[:n], 3); g = np.append(g, ok[0]); y3 = np.append(np.tile(yaw[:n], 3), yaw[0]); yaw = np.interp(np.arange(n + 1), m_[g], y3[g]); c = np.radians(yaw); tip = np.degrees(np.arctan2(-f[:, 1], f[:, 0] * np.sin(c) + f[:, 2] * np.cos(c)));      # a foot that hangs straight down says nothing of where it looks
        d = J[:, I["ball_" + s_]] - mid; out[s_] = r(np.stack([d[:, 0], d[:, 1], d[:, 2] * k, yaw, tip], 1))
    return out
SEEN = {}
