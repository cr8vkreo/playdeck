# Movements nobody recorded, told the way a coach would: where the weight is,
# where each hand and foot is held, and when. A body is solved into that, so a
# hand on a rein stays on the rein. Also what a filmed movement is written down in.
#   A = Act(seconds)
#   A.hip((t, x, y, z), ...)        middle of the hip joints, metres
#   A.pelvis((t, yaw, bow, lean)..) degrees; bow forward +, lean to his left +
#   A.chest / A.head                 the same, on top of what is below it
#   A.hand("l", (t, x, y, z[, "hold"]), ...)  where the wrist is
#   A.palm("l", (t, (fingers), (palm)), ...)  which way fingers and palm look
#   A.foot("l", (t, x, y, z, yaw, tip), ...)  ankle; tip = toes down, degrees
#   A.elbow / A.knee("l", (t, x, y, z)..)     which way it points
#   A.steps("l", (x, z, yaw), (t0, t1, x, z, yaw[, lift]), ...)   feet that walk
#   A.weapon((t, grip xyz, blade xyz[, gap]), ...)  one or two hands on a handle:
#       the weapon's own path is written down, hands and elbows follow it
#   A.gun((t, grip xyz, muzzle xyz), ...)   a rifle, both hands
#   A.grab("r", other pose, bone, (x, y, z), t0, t1)  holds on to somebody
# Everything between two keys is eased; a key given twice in a row holds still.
import numpy as np, skeleton as K, clean as C
from scipy.interpolate import PchipInterpolator
from skeleton import R, I, Pose, soft, unit, arc
FPS = 30
def curve(keys, t):
    k = sorted(keys, key=lambda x: x[0]); T = np.array([x[0] for x in k], float); V = np.array([x[1:] for x in k], float)
    if len(k) == 1: return np.repeat(V, len(t), 0)
    return PchipInterpolator(T, V, axis=0)(np.clip(t, T[0], T[-1]))
def eul(v): return R.from_euler("YXZ", np.stack([v[:, 0], v[:, 1], -v[:, 2]], 1), degrees=True)
GRIP = np.array([.085, -.022, .0])                       # wrist to the middle of the handle: fingers, palm side, thumb
class Act:
    def __init__(s, sec): s.arm = {}; s.sec = sec; s.t = np.arange(int(round(sec * FPS)) + 1) / FPS; s.k = {}; s.miss = {}; s.base = None
    def __getattr__(s, name):
        if name in ("hip", "pelvis", "chest", "head"): return lambda *k: s.k.__setitem__(name, list(k)) or s
        if name in ("hand", "foot", "elbow", "knee", "palm", "wrist"): return lambda side, *k: s.k.__setitem__(name + "_" + side, list(k)) or s
        raise AttributeError(name)
    def get(s, name, default): return curve(s.k[name] if name in s.k else [(0, *default)], s.t)
    def steps(s, side, at, *w):
        k = [(0, at[0], K.SOLE, at[1], at[2], 0)]
        for v in w:
            t0, t1, x, z, yaw = v[:5]; up = v[5] if len(v) > 5 else .07; o = k[-1]; d = t1 - t0; far = np.hypot(x - o[1], z - o[3]); hx = np.sin(np.radians(yaw)) * (x - o[1]) + np.cos(np.radians(yaw)) * (z - o[3]); g = np.clip(hx / .5, -1, 1); mid = lambda u: (o[1] + (x - o[1]) * u, o[3] + (z - o[3]) * u, o[4] + (yaw - o[4]) * u)
            k += [(t0, *o[1:])]
            for u, h, tip in ((.12, .035 * abs(g), 28 * max(g, 0) - 8 * max(-g, 0)), (.42, up, 18 * g), (.75, up * .55, -8 * g), (.93, .008, -14 * max(g, 0) + 10 * max(-g, 0))): m = mid(np.clip((u - .06) / .88, 0, 1) ** 1.05); k.append((t0 + d * u, m[0], K.SOLE + h, m[1], m[2], tip))
            k.append((t1, x, K.SOLE, z, yaw, 0))
        s.k["foot_" + side] = k; return s
    def weapon(s, *keys, gap=.21, lead="r"):             # gap: how far the other hand is behind the leading one, along the blade
        k = [(*x[:7], x[7] if len(x) > 7 else gap) for x in keys]; v = curve(k, s.t); b = unit(v[:, 3:6]); o = "l" if lead == "r" else "r"; s.blade = (v[:, :3], b)
        s.arm[lead] = lambda n, f: s.fist(lead, v[:, :3], b, f); s.arm[o] = (lambda n, f: s.fist(o, v[:, :3] - b * v[:, 6:7], b, f)) if gap is not None else None
        if gap is None: s.arm.pop(o)
        return s
    def fist(s, side, at, b, fore):                      # thumb up the handle, fingers as near to the forearm's way as the handle lets them
        g = 1 if side == "l" else -1; p = unit(fore - b * (fore * b).sum(1, keepdims=True)); x = p * g; y = np.cross(b, x); h = R.from_matrix(np.stack([x, y, b], 2)); return at - h.apply(GRIP * [g, 1, 1]), h
    def gun(s, *keys, fore=.36):
        v = curve([x[:7] for x in keys], s.t); d = unit(v[:, 3:6]); left = unit(np.cross([0, 1.0, 0], d)); up = np.cross(d, left); s.blade = (v[:, :3], d); s.gunframe = R.from_matrix(np.stack([left, up, d], 2)); G = s.gunframe
        hand = lambda g, fi, th: R.from_matrix(np.stack([fi * g, np.cross(th, fi * g), th], 2))
        def r(n, f): fi = unit(d * .88 - up * .42 + left * .12); th = unit(up - fi * (up * fi).sum(1, keepdims=True)); h = hand(-1, fi, th); return v[:, :3] - h.apply(GRIP * [-1, 1, 1]), h
        def l(n, f): fi = unit(d * .62 - left * .62 + up * .30); th = unit(-left * .1 + d * .7 + left * .7); th = unit(th - fi * (th * fi).sum(1, keepdims=True)); h = hand(1, fi, th); return v[:, :3] + d * fore + up * .035 - h.apply([.085, -.03, 0]), h
        s.arm["r"], s.arm["l"] = r, l; return s
    def busy(s, side, *keys, ease=.12):                  # that hand leaves the gun for a while; places in the gun's own frame (left, up, ahead)
        was = s.arm[side]; v = curve([x[:4] for x in keys], s.t); a, b = keys[0][0], keys[-1][0]; w = np.clip(np.minimum((s.t - a) / ease, (b - s.t) / ease), 0, 1); w = w * w * (3 - 2 * w)
        def f(n, fo):
            p, h = was(n, fo); q = s.blade[0] + s.gunframe.apply(v[:, :3]); return p + (q - p) * w[:, None], h
        s.arm[side] = f; return s
    def grab(s, side, other, bone, off, t0, t1, ease=.12, thumb=(0, 1, 0)):
        J = other.joints()[:, I[bone]] + other.q(bone).apply(off); n = len(s.t); J = J[np.minimum(np.arange(n), len(J) - 1)]; w = np.clip(np.minimum((s.t - t0) / ease + 1, (t1 - s.t) / ease + 1), 0, 1); w = w * w * (3 - 2 * w); was = s.arm.get(side)
        def f(n_, fo):
            if was: p, h = was(n_, fo)
            else: p, h = None, None
            g = 1 if side == "l" else -1; th = unit(np.tile(np.array(thumb, float), (n, 1)) - fo * (np.array(thumb) * fo).sum(1, keepdims=True)); hh = R.from_matrix(np.stack([fo * g, np.cross(th, fo * g), th], 2)); at = J - hh.apply(np.array([.06 * g, -.03, 0])); p = at if p is None else p; base = curve([x[:4] for x in s.k["hand_" + side]], s.t) if "hand_" + side in s.k else (p if was else at)
            return base + (at - base) * w[:, None], hh
        s.arm[side] = f; return s
    def short(s, what, by):
        over = np.nonzero(by > .012)[0]
        if len(over): s.miss[what] = (round(float(by.max()), 3), round(float(s.t[by.argmax()]), 2), round(float(s.t[over[0]]), 2), round(float(s.t[over[-1]]), 2))
    def elb(s, side, top, sh, T, g):
        S = "_" + side; d = T - sh; L = np.linalg.norm(d, axis=1); u = unit(d); pole = s.get("elbow_" + side, None) if "elbow_" + side in s.k else top.apply([.55 * g, -1.0, -.45]); el = unit(pole - u * (pole * u).sum(1, keepdims=True)); la, lb = .285, .26; L = np.clip(L, .08, (la + lb) * .999); ca = np.clip((la * la + L * L - lb * lb) / (2 * la * L), -1, 1); return sh + (u * ca[:, None] + el * np.sqrt(1 - ca ** 2)[:, None]) * la
    def pose(s, tidy=True):
        s.hands = {}; n = len(s.t); P = Pose(s.get("hip", (0, .93, 0)) / K.LEG, np.tile(np.array([0, 0, 0, 1.0]), (n, K.N, 1))); pel = eul(s.get("pelvis", (0, 0, 0))); P.put("pelvis", pel); ch = s.get("chest", (0, 0, 0)); hd = s.get("head", (0, 0, 0)); q = pel
        for b, w in (("spine_01", .3), ("spine_02", .35), ("spine_03", .35)): q = q * eul(ch * w); P.put(b, q)
        top = q
        for b, w in (("neck_01", .45), ("Head", .55)): q = q * eul(hd * w); P.put(b, q)
        for side, g in (("l", 1), ("r", -1)):
            S = "_" + side
            for b in ("clavicle", "upperarm", "lowerarm", "hand"): P.put(b + S, top)
            J = P.joints(); sh = J[:, I["upperarm" + S]]; T = s.get("hand_" + side, None) if "hand_" + side in s.k else sh + top.apply([.08 * g, -.53, .06])
            if s.arm.get(side):                          # the hand is wherever what it holds says
                fo = unit(top.apply(np.tile([0, -.2, 1.0], (n, 1))))
                for _ in range(6):
                    T, hq_ = s.arm[side](n, fo); el_ = s.elb(side, top, sh, T, g); fo = unit(T - el_)
                s.hands[side] = hq_
            d = top.inv().apply(T - sh); L = np.linalg.norm(d, axis=1); most = K.OFF[I["lowerarm" + S]][0] * g + K.OFF[I["hand" + S]][0] * g
            hq = None
            # the shoulder goes along with a long or a high reach
            up = np.clip(d[:, 1] / .55, 0, 1) * 24; fw = np.clip((d[:, 2]) / .55, -.6, 1) * 16 * np.clip(L / most, 0, 1); cl = R.from_euler("ZY", np.stack([up * g, -fw * g], 1), degrees=True); P.put("clavicle" + S, top * cl); J = P.joints(); sh = J[:, I["upperarm" + S]]
            d = T - sh; L = np.linalg.norm(d, axis=1); s.short("hand " + side, L - most); u = unit(d)
            pole = s.get("elbow_" + side, None) if "elbow_" + side in s.k else top.apply([.55 * g, -1.0, -.45]); el = unit(pole - u * (pole * u).sum(1, keepdims=True))
            la, lb = K.OFF[I["lowerarm" + S]][0] * g, K.OFF[I["hand" + S]][0] * g; L = np.clip(L, .08, (la + lb) * .999); ca = np.clip((la * la + L * L - lb * lb) / (2 * la * L), -1, 1); e = sh + (u * ca[:, None] + el * np.sqrt(1 - ca ** 2)[:, None]) * la; w = sh + u * L[:, None]
            x = unit(e - sh) * g; bendto = -el; z = unit(bendto - x * (bendto * x).sum(1, keepdims=True)); y = np.cross(z, x); qu = R.from_matrix(np.stack([x, y, z], 2)); P.put("upperarm" + S, qu); lo = arc(x, unit(w - e) * g) * qu; P.put("lowerarm" + S, lo)
            if s.arm.get(side): T2, hq = s.arm[side](n, unit(w - e)); hq_ = hq
            if hq is None and "palm_" + side in s.k:
                k = s.k["palm_" + side]; fi = curve([(a, *b) for a, b, c in k], s.t); pa = curve([(a, *c) for a, b, c in k], s.t); x = unit(fi) * g; y = -unit(pa); y = unit(y - x * (y * x).sum(1, keepdims=True)); hq = R.from_matrix(np.stack([x, y, np.cross(x, y)], 2))
            if hq is not None:
                r = (lo.inv() * hq); tw = C.twist(r, [1, 0, 0]); half = np.clip(tw * .8, -np.radians(95), np.radians(95)); lo = lo * C.spin("x", half); over = C.twist(qu.inv() * lo, [1, 0, 0]); lo = lo * C.spin("x", np.clip(over, -1.7, 1.7) - over); r = lo.inv() * hq; tw = C.twist(r, [1, 0, 0]); r = C.spin("x", np.clip(tw, -.5, .5)) * C.spin("x", -tw) * r if False else r * C.spin("x", np.clip(tw, -.6, .6) - tw); v = r.as_rotvec(); a = np.linalg.norm(v, axis=1, keepdims=True); r = R.from_rotvec(v * np.minimum(1, 1.35 / np.maximum(a, 1e-6))); P.put("lowerarm" + S, lo); P.put("hand" + S, lo * r)
            else: P.put("hand" + S, lo)
            ft = s.get("foot_" + side, None) if "foot_" + side in s.k else np.concatenate([np.tile([.10 * g, K.SOLE, 0], (n, 1)), np.zeros((n, 2))], 1); hp = P.joints()[:, I["thigh" + S]]; F = ft[:, :3]; d = F - hp; L = np.linalg.norm(d, axis=1); a, b = .455, .445; s.short("foot " + side, L - a - b); u = unit(d); L = np.clip(L, .2, (a + b) * .9992)
            fq = R.from_euler("YX", ft[:, 3:5], degrees=True); pole = s.get("knee_" + side, None) if "knee_" + side in s.k else pel.apply([.12 * g, 0, 1.0]) + fq.apply([0, 0, .6]); kn = unit(pole - u * (pole * u).sum(1, keepdims=True)); ca = np.clip((a * a + L * L - b * b) / (2 * a * L), -1, 1); k_ = hp + (u * ca[:, None] + kn * np.sqrt(1 - ca ** 2)[:, None]) * a; an = hp + u * L[:, None]
            y = -unit(k_ - hp); z = unit(kn - y * (kn * y).sum(1, keepdims=True)); P.put("thigh" + S, R.from_matrix(np.stack([np.cross(y, z), y, z], 2))); P.put("calf" + S, arc(-y, unit(an - k_)) * P.q("thigh" + S)); r_ = P.q("calf" + S).inv() * fq; v = np.degrees(np.arcsin(np.clip(r_.apply([0, 0, 1])[:, 1], -1, 1))); fq = P.q("calf" + S) * r_ * R.from_euler("x", (v - np.clip(v, -52, 40))[:, None], degrees=True); P.put("foot" + S, fq); low = np.clip(ft[:, 4], 0, 50) * (F[:, 1] + fq.apply(K.OFF[I["ball" + S]])[:, 1] < K.SOLE_BALL + .02); P.put("ball" + S, fq * R.from_euler("x", -low[:, None], degrees=True))
        P.steady(); return P.smooth(.8) if tidy else P
