# What a person can do, and feet that stay where they are put.
# clean(pose) -> pose whose knees and elbows only bend the way they bend, inside
# the reach of living joints, feet pinned while they stand and never under the floor.
import numpy as np, skeleton as K
from scipy.ndimage import median_filter
from scipy.ndimage import maximum_filter1d
from skeleton import R, I, Pose, soft, unit, arc
# Reach of the joints in degrees (from, to), generous enough for an acrobat.
LIMIT = {"knee": (0, 158), "elbow": (0, 150), "hip ahead": (-50, 150), "hip out": (-50, 110), "ankle": (-55, 45), "neck bow": (-65, 60), "neck turn": (-85, 85), "back bow": (-65, 95), "back lean": (-45, 45), "back turn": (-65, 65), "wrist": (0, 85), "fore turn": (-100, 100)}
AX = {"x": np.array([1.0, 0, 0]), "y": np.array([0, 1.0, 0]), "z": np.array([0, 0, 1.0])}
def spin(axis, a): return R.from_rotvec(np.asarray(a, float).reshape(-1, 1) * AX[axis])
def twist(q, axis):                                      # how far q turns round axis
    v = q.as_quat(); a = 2 * np.arctan2(v[:, :3] @ np.asarray(axis, float), v[:, 3]); return (a + np.pi) % (2 * np.pi) - np.pi
def angles(P):
    out = {}; rel = lambda a, b: P.q(a).inv() * P.q(b)
    for s, g in (("_l", 1), ("_r", -1)):
        d = rel("thigh" + s, "calf" + s).apply([0, -1, 0]); out["knee" + s] = np.degrees(np.arctan2(-d[:, 2], -d[:, 1]))
        d = rel("upperarm" + s, "lowerarm" + s).apply([g, 0, 0]); out["elbow" + s] = np.degrees(np.arctan2(d[:, 2], d[:, 0] * g))
        d = rel("pelvis", "thigh" + s).apply([0, -1, 0]); v = np.degrees(np.arctan2(d[:, 2], -d[:, 1])); out["hip ahead" + s] = np.where(np.hypot(d[:, 1], d[:, 2]) < .5, 0, np.where(v < -100, v + 360, v)); out["hip out" + s] = np.degrees(np.arcsin(np.clip(d[:, 0] * g, -1, 1)))
        d = rel("calf" + s, "foot" + s).apply([0, 0, 1]); out["ankle" + s] = np.degrees(np.arcsin(np.clip(d[:, 1], -1, 1)))
        d = rel("lowerarm" + s, "hand" + s).apply([g, 0, 0]); out["wrist" + s] = np.degrees(np.arccos(np.clip(d[:, 0] * g, -1, 1))); out["fore turn" + s] = np.degrees(twist(rel("upperarm" + s, "lowerarm" + s), [1, 0, 0]))
    for n, a, b in (("back", "pelvis", "spine_03"), ("neck", "spine_03", "Head")):
        q = rel(a, b); u = q.apply([0, 1, 0]); out[n + " bow"] = np.degrees(np.arctan2(u[:, 2], u[:, 1])); out[n + " turn"] = np.degrees(twist(q, [0, 1, 0]))
        if n == "back": out["back lean"] = np.degrees(np.arcsin(np.clip(u[:, 0], -1, 1)))
    return out
def broken(P):                                           # {joint: worst degrees beyond its reach}
    out = {}
    for k, v in angles(P).items():
        lo, hi = LIMIT[k[:-2] if k.endswith(("_l", "_r")) else k]; w = float(max(lo - v.min(), v.max() - hi))
        if w > 0.5: out[k] = round(w, 1)
    return out
def hinge(P, up, lo):
    # The bend decides how the upper part is rolled; the more it is bent the surer.
    a = P.q(up); d = (a.inv() * P.q(lo)).apply(K.WAY[lo]); arm = "arm" in up
    roll = np.arctan2(d[:, 1], d[:, 2]) if arm else np.arctan2(d[:, 0], -d[:, 2]); bent = np.sqrt(np.maximum(0, 1 - (d @ K.WAY[up]) ** 2)); back = np.abs(roll) > np.pi / 2
    w = np.clip((bent - .12) / .2, 0, 1); roll = np.where(back, 0, roll) * w
    q = a * (spin("x", -roll) if arm else spin("y", -roll)); low = P.q(lo); P.put(up, q)
    # and the lower part keeps its line, turned about itself to sit in the hinge
    want = q.inv() * low; d = want.apply(K.WAY[lo]); g = K.WAY[up][0]
    flex = np.arctan2(d[:, 2], d[:, 0] * g) if arm else np.arctan2(-d[:, 2], -d[:, 1]); top = np.radians(LIMIT["elbow" if arm else "knee"][1]); fine = np.clip(flex, 0, top); g_ = K.WAY[lo]
    base = arc(np.broadcast_to(g_, d.shape), np.where((np.abs(fine - flex) > 1e-4)[:, None], np.stack([np.cos(fine) * g, 0 * fine, np.sin(fine)], 1) if arm else np.stack([0 * fine, -np.cos(fine), -np.sin(fine)], 1), d))
    left = base.inv() * want; tw = np.unwrap(twist(left, [1, 0, 0])) if arm else twist(left, [0, 1, 0]); lim = np.radians(95 if arm else 25)
    P.put(lo, q * base * spin("x" if arm else "y", np.clip(tw, -lim, lim)))
def bound(P):                                            # back, neck, wrists and ankles inside their reach
    for a, bs in (("pelvis", ("spine_01", "spine_02", "spine_03")), ("spine_03", ("neck_01", "Head"))):
        n = "back" if a == "pelvis" else "neck"; q = P.q(a).inv() * P.q(bs[-1]); e = q.as_rotvec(); big = np.degrees(np.linalg.norm(e, axis=1)); top = 95 if n == "back" else 85; over = np.maximum(0, big - top) / np.maximum(big, 1e-6)
        if over.max() > 0:
            for i, b in enumerate(bs):
                r = P.q(a).inv() * P.q(b); P.put(b, P.q(a) * R.from_rotvec(r.as_rotvec() * (1 - over[:, None])))
    for s, g in (("_l", 1), ("_r", -1)):
        for a, b, top in (("lowerarm", "hand", 80), ("calf", "foot", 46)):
            e = (P.q(a + s).inv() * P.q(b + s)).as_rotvec(); big = np.degrees(np.linalg.norm(e, axis=1)); k = np.where(big > top, top / np.maximum(big, 1e-6), 1); P.put(b + s, P.q(a + s) * R.from_rotvec(e * k[:, None]))
def toes(P):                                             # they only bend up and down, and a lost marker does not make them flip
    for s in ("_l", "_r"):
        d = (P.q("foot" + s).inv() * P.q("ball" + s)).apply([0, 0, 1.0]); a = np.arctan2(-d[:, 1], d[:, 2]); a = np.where(np.abs(a) > 1.5, 0, a)
        a = np.clip(a, np.radians(-50), np.radians(28)); a = soft(median_filter(a, 5, mode="nearest"), .9, mode="nearest"); P.put("ball" + s, P.q("foot" + s) * R.from_euler("x", a[:, None]))
def despike(P):                                          # a marker lost for a moment
    P.steady()
    if len(P) >= 7:
        m = median_filter(P.hip, (5, 1), mode="nearest"); w = np.clip((np.linalg.norm(P.hip - m, axis=1) - .07) / .05, 0, 1)[:, None]; P.hip = P.hip * (1 - w) + m * w
    for i in range(K.N):
        t = P.turn[:, i]
        if len(t) < 7: continue
        m = soft(t, 1.6, axis=0, mode="nearest"); m /= np.linalg.norm(m, axis=1, keepdims=True); ang = 2 * np.degrees(np.arccos(np.clip(np.abs((m * t).sum(1)), 0, 1))); v = np.degrees(2 * np.arccos(np.clip(np.abs((t[1:] * t[:-1]).sum(1)), 0, 1)))
        w = np.clip((ang - 22) / 20, 0, 1)[:, None]; t = t * (1 - w) + m * w; P.turn[:, i] = t / np.linalg.norm(t, axis=1, keepdims=True)
def spans(on, least=3, gap=2):
    out = []; k = 0; n = len(on)
    while k < n:
        if on[k]:
            j = k
            while j + 1 < n and (on[j + 1] or (j + 1 + gap < n and on[j + 1:j + 2 + gap].any())): j += 1
            if j - k + 1 >= least: out.append((k, j))
            k = j + 1
        else: k += 1
    return out
def stands(P, floor=0.0, fast=.42):                      # when each foot is on the ground
    J = P.joints(); out = {}
    for s in ("_l", "_r"):
        b = soft(J[:, I["ball" + s]], .7, axis=0, mode="nearest"); a = soft(J[:, I["foot" + s]], .7, axis=0, mode="nearest"); vb = np.linalg.norm(np.gradient(b, axis=0), axis=1) * 30 if len(b) > 1 else np.zeros(1); va = np.linalg.norm(np.gradient(a, axis=0), axis=1) * 30 if len(b) > 1 else np.zeros(1)
        on = (np.minimum(vb, va) < fast) & (b[:, 1] - K.SOLE_BALL - floor < .075); out[s] = spans(on)
    return out
def limb_to(P, root, up, lo, end, T, w):                 # two bones carried so that the end is at T
    J = P.joints(); a, b, c = J[:, I[up]], J[:, I[lo]], J[:, I[end]]; la, lb = np.linalg.norm(K.OFF[I[lo]]), np.linalg.norm(K.OFF[I[end]]); T = c + (T - c) * w[:, None]
    bend = np.array([0, 0, 1.0]) if "thigh" in up else np.array([0, 0, -1.0]); d = T - a; L = np.linalg.norm(d, axis=1); most = (la + lb) * .9995; L2 = np.clip(L, abs(la - lb) + .01, most); u = unit(d); side = P.q(up).apply(bend); side = side - u * (side * u).sum(1, keepdims=True); sn = np.linalg.norm(side, axis=1, keepdims=True); side = np.where(sn > 1e-4, side / np.maximum(sn, 1e-6), 0)
    ca = np.clip((la * la + L2 * L2 - lb * lb) / (2 * la * L2), -1, 1); knee = a + (u * ca[:, None] + side * np.sqrt(1 - ca ** 2)[:, None]) * la; T2 = a + u * L2[:, None]
    q1 = arc(b - a, knee - a) * P.q(up); q2 = arc(c - b, T2 - knee) * P.q(lo); P.put(up, q1); P.put(lo, q2)
def reach(P, goals, spare=.996):                         # hips come down where a leg would have to stretch
    J = P.joints(); need = np.zeros(len(P)); most = K.LEG * spare
    for s, (T, W) in goals.items():
        h = J[:, I["thigh" + s]]; d = np.hypot(T[:, 0] - h[:, 0], T[:, 2] - h[:, 2]); y = np.sqrt(np.maximum(0, most ** 2 - np.minimum(d, most) ** 2)); need = np.maximum(need, np.where(W > .5, h[:, 1] - (T[:, 1] + y), 0))
    need = np.clip(need, 0, .12)
    if need.max() > 1e-4: P.hip[:, 1] -= np.maximum(need, soft(maximum_filter1d(need, 5), 2, mode="nearest")) / K.LEG
def plant(P, on, blend=4, level=True):                   # feet pinned while they stand, never under the floor
    n = len(P); goals = {}
    for s in ("_l", "_r"):
        J = P.joints(); a = J[:, I["foot" + s]]; b = J[:, I["ball" + s]]; T = a.copy(); W = np.zeros(n); Q = P.q("foot" + s)
        for x, y in on[s]:
            # the ball is what stands; the ankle may roll over it
            c = np.median(b[x:y + 1], 0); lift = b[x:y + 1, 1].min() - K.SOLE_BALL
            if level: c[1] = max(K.SOLE_BALL, K.SOLE_BALL if abs(lift) < .06 else c[1])
            k = np.arange(max(0, x - blend), min(n, y + blend + 1)); w = np.clip(1 - np.maximum(x - k, k - y) / (blend + 1), 0, 1); w = w * w * (3 - 2 * w); better = w > W[k]
            kk = k[better]; T[kk] = a[kk] + (c - b[kk]); W[kk] = w[better]
        goals[s] = (T.copy(), W.copy())
    reach(P, goals)
    for s in ("_l", "_r"):
        J = P.joints(); a = J[:, I["foot" + s]]; b = J[:, I["ball" + s]]; Q = P.q("foot" + s); T, W = goals[s]
        T = a + (T - a) * W[:, None]; under = np.maximum(0, np.maximum(K.SOLE_BALL - (b[:, 1] + (T - a)[:, 1]), (K.SOLE - .02) - T[:, 1]))
        if level: T[:, 1] += np.minimum(under, .25)
        for again in range(3):
            limb_to(P, "pelvis", "thigh" + s, "calf" + s, "foot" + s, T, np.ones(n)); P.put("foot" + s, Q)
            d = (P.q("calf" + s).inv() * Q).apply([0, 0, 1]); over = np.degrees(np.arcsin(np.clip(d[:, 1], -1, 1))) - LIMIT["ankle"][1] + 1
            if over.max() <= 0: break
            # an ankle has only so much give: the heel comes up, round the ball
            Q2 = Q * spin("x", np.radians(soft(np.maximum(0, over), 1, mode="nearest"))); T = T + Q.apply(K.OFF[I["ball" + s]]) - Q2.apply(K.OFF[I["ball" + s]]); Q = Q2
    return P
def slide(P, on):                                        # worst drift of a standing foot, metres a second
    J = P.joints(); w = 0.0
    for s in on:
        for x, y in on[s]:
            if y - x >= 4: b = J[x:y + 1, I["ball" + s]]; w = max(w, float(np.percentile(np.linalg.norm(np.diff(b, axis=0), axis=1) * 30, 80)))
    return w
def clean(P, on=None, level=True, pin=True):
    P = Pose(P.hip.copy(), P.turn.copy(), dict(P.info)); despike(P)
    for s in ("_l", "_r"): hinge(P, "upperarm" + s, "lowerarm" + s); hinge(P, "thigh" + s, "calf" + s)
    bound(P); on = stands(P) if on is None else on
    if not pin:                                          # free feet: only what truly stands still is held
        J = P.joints(); on = {s: [(x, y) for x, y in v if np.linalg.norm(np.ptp(J[x:y + 1, I["ball" + s]], 0)) < .16] for s, v in on.items()}
    plant(P, on, level=level, blend=4 if pin else 3)
    for s in ("_l", "_r"): hinge(P, "thigh" + s, "calf" + s)
    toes(P); P.info["on"] = on; return P.steady()
