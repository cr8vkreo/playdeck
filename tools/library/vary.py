# New movements shaped from the Universal Animation Library (CC0). The originals stay as they
# are; here a copy of one is slowed or joined to another, turned, bent, and a hand or a leg is
# led somewhere else. Everything starts and ends in the library's own fighting stance, so any
# blow of it goes into any other.
#   V = V("Punch_Cross")  or  V("Punch_Jab", 0, seconds)      a clip, or one of its frames held
#   V.hip((t, x, y, z), ...)            moves the hips, metres
#   V.pelvis((t, yaw, bow, lean), ...)  turns everything above the hips; legs stay on their feet
#   V.chest / V.head                    the same further up
#   V.foot("l", (t, x, y, z, yaw, tip, own, share), ...)   ankle; own = 1: foot goes along with the shin, toes stretched by tip
#   V.knee("l", (t, x, y, z), ...)      which way it points
#   V.hand("l", (t, x, y, z, share), ...)   wrist, from the breastbone in the chest's frame
#   V.elbow("l", (t, x, y, z), ...)     which way it points, in the chest's frame
import numpy as np, skeleton as K, clean as C, author as A
from skeleton import R, I, Pose, soft, unit, arc
curve, eul = A.curve, A.eul
def joined(*names):                                      # one after the other, the first frame of the next is the last of the one before
    P = [K.take("u:" + n) for n in names]; Q = P[0]
    for p in P[1:]: Q = Pose(np.concatenate([Q.hip, p.hip[1:]]), np.concatenate([Q.turn, p.turn[1:]]))
    return Q.steady()
def at(P, f):                                            # any moment of it, also between two frames
    f = np.clip(f, 0, len(P) - 1); a = np.floor(f).astype(int); b = np.minimum(a + 1, len(P) - 1); w = (f - a)[:, None]; P.steady(); y = P.turn[b] * np.where((P.turn[a] * P.turn[b]).sum(-1, keepdims=True) < 0, -1, 1); t = P.turn[a] * (1 - w[..., None]) + y * w[..., None]; return Pose(P.hip[a] * (1 - w) + P.hip[b] * w, t / np.linalg.norm(t, axis=-1, keepdims=True))
def mixed(P, Q, w):
    w = np.asarray(w, float)[:, None]; s = np.where((P.turn * Q.turn).sum(-1, keepdims=True) < 0, -1, 1); t = P.turn * (1 - w[..., None]) + Q.turn * s * w[..., None]; return Pose(P.hip * (1 - w) + Q.hip * w, t / np.linalg.norm(t, axis=-1, keepdims=True))
GUARD = None
def guard(n):
    global GUARD
    if GUARD is None: GUARD = K.take("u:Punch_Jab")
    return at(GUARD, np.zeros(n))
class V:
    tilt = None
    def __init__(s, src, frame=None, sec=None, map_=None):
        P = src if isinstance(src, Pose) else K.take("u:" + src)
        if frame is not None: P = at(P, np.full(int(round(sec * 30)) + 1, frame, float))
        elif map_: n = int(round(map_[-1][0] * 30)) + 1; P = at(P, curve(map_, np.arange(n) / 30)[:, 0])
        s.P = P; s.t = np.arange(len(P)) / 30; s.k = {}; s.miss = {}; s.sec = s.t[-1]
    def __getattr__(s, name):
        if name in ("hip", "pelvis", "chest", "head"): return lambda *k: s.k.__setitem__(name, list(k)) or s
        if name in ("hand", "foot", "elbow", "knee"): return lambda side, *k: s.k.__setitem__(name + "_" + side, list(k)) or s
        raise AttributeError(name)
    def get(s, n, d): return curve(s.k[n] if n in s.k else [(0, *d)], s.t)
    def turn(s, P, bones, q, about=None):
        for b in bones: P.put(b, q * P.q(b))
    def pose(s):
        P = Pose(s.P.hip.copy(), s.P.turn.copy()); J0 = P.joints(); F0 = {x: (J0[:, I["foot_" + x]].copy(), P.q("foot_" + x), unit(J0[:, I["calf_" + x]] - (J0[:, I["thigh_" + x]] + J0[:, I["foot_" + x]]) / 2)) for x in "lr"}
        P.hip = P.hip + s.get("hip", (0, 0, 0)) / K.LEG; up = K.BONES[1:14]
        q = eul(s.get("pelvis", (0, 0, 0))); s.turn(P, ["pelvis"] + up, q); leg_turn = q
        g = P.q("pelvis"); d = g * eul(s.get("chest", (0, 0, 0))) * g.inv(); v = d.as_rotvec()
        for b, w in (("spine_01", .3), ("spine_02", .65)): s.turn(P, [b], R.from_rotvec(v * w))
        s.turn(P, up[2:], d); g = P.q("spine_03"); d = g * eul(s.get("head", (0, 0, 0))) * g.inv(); s.turn(P, ["neck_01"], R.from_rotvec(d.as_rotvec() * .5)); s.turn(P, ["Head"], d)
        for side, g in (("l", 1), ("r", -1)):
            S = "_" + side; top = P.q("spine_03"); J = P.joints(); sh = J[:, I["upperarm" + S]]
            if "hand" + S in s.k:
                v = s.get("hand" + S, None); T = J[:, I["spine_03"]] + top.apply(v[:, :3]); w = np.clip(v[:, 3:4], 0, 1); a = J[:, I["upperarm" + S]]; h = J[:, I["hand" + S]]; e = J[:, I["lowerarm" + S]]
                T = h + (T - h) * w; m = unit(e - (a + h) / 2); pole = top.apply(s.get("elbow" + S, (.5 * g, -1, -.3))); pole = unit(m * (1 - w) + unit(pole) * w); far = np.linalg.norm(T - a, axis=1) - .545; s.miss["hand" + S] = (round(float(far.max()), 3), round(float(s.t[far.argmax()]), 2)); act = A.Act(s.sec); wr = P.q("lowerarm" + S).inv() * P.q("hand" + S); tw = P.q("upperarm" + S).inv() * P.q("lowerarm" + S)
                qu, lo, _ = act.bones(a, T, pole, g); lo = lo * R.from_euler("x", C.twist(tw, [1, 0, 0])[:, None] * .85); keep = R.from_rotvec(wr.as_rotvec() * (1 - .95 * w)); P.put("upperarm" + S, qu); P.put("lowerarm" + S, lo); P.put("hand" + S, lo * keep)
        for side, g in (("l", 1), ("r", -1)):
            S = "_" + side; T, fq, kn = F0[side]; hp = P.joints()[:, I["thigh" + S]]; own = np.zeros(len(P)); tip = own
            if "foot" + S in s.k:
                v = s.get("foot" + S, None); w = np.clip(v[:, 7:8], 0, 1) if v.shape[1] > 7 else np.ones((len(P), 1)); T = T + (v[:, :3] - T) * w; f2 = R.from_euler("YX", v[:, 3:5], degrees=True); fq = R.from_rotvec((f2 * fq.inv()).as_rotvec() * w) * fq; own = np.clip(v[:, 5], 0, 1); tip = v[:, 4]
            else:                                        # a heel may come up when the hips go away from it
                ft = np.zeros((len(P), 5)); e = fq.as_euler("YXZ", degrees=True); ft[:, 3] = e[:, 0]; ft[:, 4] = e[:, 1]; T2, f3 = A.Act(s.sec).heel(T, ft, hp); lift = R.from_euler("YX", f3[:, 3:5], degrees=True) * R.from_euler("YX", ft[:, 3:5], degrees=True).inv(); T = T2; fq = lift * fq
            if "knee" + S in s.k: v = s.get("knee" + S, None); kn = v[:, :3] if v.shape[1] < 4 else unit(kn) * (1 - v[:, 3:4]) + unit(v[:, :3]) * v[:, 3:4]
            d = T - hp; L = np.linalg.norm(d, axis=1); a, b = .455, .445; over = L - .9; s.miss["foot" + S] = (round(float(over.max()), 3), round(float(s.t[over.argmax()]), 2)); L = np.clip(L, .2, .8995); u = unit(d); k = unit(kn - u * (kn * u).sum(1, keepdims=True)); ca = np.clip((a * a + L * L - b * b) / (2 * a * L), -1, 1); k_ = hp + (u * ca[:, None] + k * np.sqrt(1 - ca ** 2)[:, None]) * a; an = hp + u * L[:, None]
            y = -unit(k_ - hp); z = unit(k - y * (k * y).sum(1, keepdims=True)); P.put("thigh" + S, R.from_matrix(np.stack([np.cross(y, z), y, z], 2))); P.put("calf" + S, arc(-y, unit(an - k_)) * P.q("thigh" + S)); mine = P.q("calf" + S) * R.from_euler("x", tip[:, None], degrees=True); fq = R.from_rotvec((mine * fq.inv()).as_rotvec() * own[:, None]) * fq
            fl = P.q("ball" + S); was = s.P.q("foot" + S); rel = was.inv() * fl; r_ = P.q("calf" + S).inv() * fq; vv = np.degrees(np.arcsin(np.clip(r_.apply([0, 0, 1])[:, 1], -1, 1))); fq = P.q("calf" + S) * r_ * R.from_euler("x", (vv - np.clip(vv, -52, 42))[:, None], degrees=True); P.put("foot" + S, fq); P.put("ball" + S, fq * R.from_rotvec(rel.as_rotvec() * (1 - own)[:, None]))
        s.miss = {k: v for k, v in s.miss.items() if v[0] > .02}; P.steady(); return P.smooth(.7)
def hits(v, t, a, b): v.hits = [(t, a, b)]; return v
def ends(P, a, b):                                       # out of the stance and back into it, a and b frames
    n = len(P); k = np.arange(n); w = np.minimum(np.clip(k / a, 0, 1) if a else np.ones(n), np.clip((n - 1 - k) / b, 0, 1) if b else np.ones(n)); return mixed(guard(n), P, w * w * (3 - 2 * w))
R0 = (-.18, .08, -.28); L0 = (.21, .08, .15)
def rf(t, x, y, z, yaw=0, tip=0, own=1, share=1): return (t, x, y, z, yaw, tip, own, share)
def rest_r(t): return (t, *R0, -40, 0, 0, 0)
def turn_l(t, yaw, x=0, z=0, up=0, sh=1): return (t, L0[0] + x, L0[1] + up, L0[2] + z, yaw, 0, 0, sh)
def arms(v, *k):                                         # both hands stay between him and the other one; the right one swings down against the kick
    v.hand("l", *[(t, *a, w) for t, a, b, w in k]); v.hand("r", *[(t, *b, w) for t, a, b, w in k]); return v
# ---- stances
def idle():
    v = V("Punch_Jab", 0, 1.6); t = v.t / 1.6 * 2 * np.pi; s_ = lambda a, n, p: a * np.sin(n * t + p)
    v.k["hip"] = [(x, .012 * np.sin(y), -.018 + .012 * np.sin(2 * y), .010 * np.sin(y + 1)) for x, y in zip(v.t, t)]; v.k["chest"] = [(x, 2.0 * np.sin(y), 1.2 * np.sin(2 * y + .8), 1.0 * np.sin(y)) for x, y in zip(v.t, t)]; v.k["hand_l"] = [(x, *h, 0) for x, h in zip(v.t, np.zeros((len(t), 3)))]; return v
# ---- fists
def hook_l():                                            # from their jab's stance: the front hip whips round, the elbow comes up behind the fist
    v = V("Punch_Jab", 0, .93); v.hip((0, 0, 0, 0), (.15, .07, -.07, .02), (.28, .03, -.04, .20), (.40, .01, -.04, .20), (.93, 0, 0, 0)).pelvis((0, 0, 0, 0), (.15, 28, 6, 8), (.28, -30, 3, 0), (.40, -38, 3, -2), (.93, 0, 0, 0)).chest((0, 0, 0, 0), (.15, 18, 3, 3), (.28, -20, 0, 0), (.40, -26, 0, 0), (.93, 0, 0, 0)).head((0, 0, 0, 0), (.15, -40, 0, -4), (.28, 42, 0, 0), (.40, 54, 0, 0), (.93, 0, 0, 0))
    v.hand("l", (0, .16, .05, .30, 0), (.08, .28, .02, .22, 1), (.17, .42, .04, .10, 1), (.28, .20, .25, .50, 1), (.36, .02, .25, .47, 1), (.52, .08, .08, .32, 1), (.75, .16, .05, .30, 0), (.93, .16, .05, .30, 0)).elbow("l", (0, .5, -1, -.3), (.17, .9, -.3, -.6), (.28, 1.0, .10, -.2), (.36, 1, .10, 0), (.6, .6, -.9, -.2)).foot("l", turn_l(0, 8, sh=0), turn_l(.15, 14), turn_l(.30, -42, up=.04), turn_l(.42, -46, up=.04), turn_l(.75, 0), turn_l(.93, 8, sh=0)); return hits(v, .24, .19, .34)
def body():                                              # the cross, sunk down to the ribs
    v = V("Punch_Cross", map_=[(0, 0), (.13, 4.5), (.27, 9.6), (.40, 12), (.9, 30)]); v.hip((0, 0, 0, 0), (.13, -.02, -.10, .02), (.27, -.02, -.20, .09), (.40, -.02, -.18, .08), (.9, 0, 0, 0)).pelvis((0, 0, 0, 0), (.13, -10, 8, -4), (.27, 8, 15, 2), (.42, 6, 13, 2), (.9, 0, 0, 0)).head((0, 0, 0, 0), (.27, 0, -12, 0), (.42, 0, -10, 0), (.9, 0, 0, 0)); return hits(v, .27, .20, .37)
def body_l():
    v = V("Punch_Jab", 0, .93); v.hip((0, 0, 0, 0), (.15, .06, -.13, .02), (.28, .03, -.13, .17), (.42, .02, -.11, .16), (.93, 0, 0, 0)).pelvis((0, 0, 0, 0), (.15, 24, 10, 12), (.28, -26, 8, 4), (.42, -30, 8, 2), (.93, 0, 0, 0)).chest((0, 0, 0, 0), (.15, 16, 5, 5), (.28, -18, 2, 0), (.42, -20, 2, 0), (.93, 0, 0, 0)).head((0, 0, 0, 0), (.15, -34, 0, -6), (.28, 38, 0, 0), (.42, 42, 0, 0), (.93, 0, 0, 0))
    v.hand("l", (0, .16, .05, .30, 0), (.08, .24, -.10, .20, 1), (.17, .34, -.24, .06, 1), (.28, .20, -.16, .47, 1), (.36, .02, -.13, .46, 1), (.52, .10, -.02, .34, 1), (.75, .16, .05, .30, 0), (.93, .16, .05, .30, 0)).elbow("l", (0, .5, -1, -.3), (.17, .7, -.7, -.7), (.28, 1.0, -.25, -.2), (.36, 1, -.2, 0), (.6, .6, -.9, -.2)); return hits(v, .26, .20, .36)
def upper(big=False):                                    # sinks, then rises with the whole leg behind it
    v = V("Punch_Jab", 0, 1.0); v.hip((0, 0, 0, 0), (.17, -.07, -.16, .02), (.31, .00, .0, .08), (.42, .01, .0, .08), (1.0, 0, 0, 0)).pelvis((0, 0, 0, 0), (.17, -22, 14, -14), (.31, 34, -4, 2), (.42, 38, -7, 3), (1.0, 0, 0, 0)).chest((0, 0, 0, 0), (.17, -14, 10, -6), (.31, 20, -6, 2), (.42, 24, -9, 3), (1.0, 0, 0, 0)).head((0, 0, 0, 0), (.17, 28, -16, 8), (.31, -46, 2, 0), (.42, -50, 6, 0), (1.0, 0, 0, 0))
    v.hand("r", (0, -.18, .03, .20, 0), (.09, -.24, -.16, .16, 1), (.19, -.24, -.34, .10, 1), (.25, -.16, -.16, .34, 1), (.31, -.09, .12, .42, 1), (.38, -.07, .34, .34, 1), (.50, -.10, .26, .32, 1), (.80, -.18, .03, .20, 0), (1.0, -.18, .03, .20, 0)).elbow("r", (0, -.4, -1, -.3), (.19, -.4, -.6, -1), (.31, -.25, -1, .1), (.38, -.2, -1, .5), (.8, -.4, -1, -.3)); return hits(v, .31, .24, .40)
def upper_l():
    P = upper().pose().mirrored(); return hits(V(ends(P, 6, 14)), .31, .24, .40)
def elbow():                                             # their hook with the forearm folded away
    P = joined("Melee_Hook", "Melee_Hook_Rec"); P = at(P, curve([(0, 0), (.14, 4.0), (.27, 7.4), (.37, 9), (.9, 32)], np.arange(28) / 30)[:, 0]); P = ends(P, 4, 10); v = V(P).hip((0, 0, 0, 0), (.14, 0, .06, 0), (.27, 0, .14, .02), (.37, 0, .14, .0), (.9, 0, 0, 0)).pelvis((0, 0, 0, 0), (.14, -12, -4, 0), (.27, 16, -16, 0), (.37, 22, -18, 0), (.9, 0, 0, 0)).chest((0, 0, 0, 0), (.27, 4, -4, 0), (.37, 6, -5, 0), (.9, 0, 0, 0)).head((0, 0, 0, 0), (.27, -40, 0, 0), (.37, -50, 0, 0), (.9, 0, 0, 0))
    v.hand("r", (0, -.18, .03, .20, 0), (.12, -.24, .06, .08, 1), (.27, -.10, .13, .20, 1), (.37, .02, .12, .20, 1), (.55, -.12, .06, .22, 1), (.8, -.18, .03, .2, 0), (.9, -.18, .03, .2, 0)).elbow("r", (0, -.5, -1, -.3), (.12, -1, -.1, -.5), (.27, -.7, .10, 1), (.37, -.1, .10, 1), (.6, -.6, -.8, 0)); return hits(v, .28, .18, .38)
# ---- knee and feet. The standing foot turns on its ball, the hips go with the kick, the trunk leans the other way.
GL, GR = (.13, .06, .28), (-.14, .07, .22)
def knee():
    v = V("Punch_Jab", 0, 1.0); v.hip((0, 0, 0, 0), (.13, .08, -.03, .10), (.29, .12, .035, .30), (.42, .12, .03, .30), (.70, .04, -.02, .10), (1, 0, 0, 0)).pelvis((0, 0, 0, 0), (.13, 4, 8, 0), (.29, 30, -20, 6), (.42, 32, -22, 6), (.7, 10, 2, 0), (1, 0, 0, 0)).chest((0, 0, 0, 0), (.29, -14, 6, 0), (.42, -14, 8, 0), (1, 0, 0, 0)).head((0, 0, 0, 0), (.29, -14, 10, 0), (.42, -16, 10, 0), (1, 0, 0, 0))
    v.foot("r", rest_r(0), rf(.10, -.17, .16, -.22, -20, 30, .3, .8), rf(.20, -.10, .40, .22, 0, 40, 1), rf(.29, -.02, .58, .66, 0, 45, 1), rf(.42, -.02, .56, .64, 0, 45, 1), rf(.62, -.12, .32, .10, -20, 20, .6), rf(.80, -.18, .10, -.27, -40, 0, 0), rest_r(1.0)).knee("r", (0, -.4, 0, 1, 0), (.2, -.15, .5, 1, 1), (.29, .0, .8, 1, 1), (.42, 0, .8, 1, 1), (.7, -.3, .2, 1, .5), (1, -.4, 0, 1, 0)).foot("l", turn_l(0, 8, sh=0), turn_l(.14, 14), turn_l(.29, 26, up=.05), turn_l(.45, 26, up=.04), turn_l(.75, 12), turn_l(1.0, 8, sh=0))
    arms(v, (0, GL, GR, 0), (.14, (.12, .16, .42), (-.12, .16, .40), 1), (.29, (.16, -.10, .24), (-.18, -.10, .24), 1), (.42, (.16, -.10, .24), (-.18, -.10, .24), 1), (.72, GL, GR, 1), (1, GL, GR, 0)); return hits(v, .29, .19, .42)
def front():                                             # knee up first, then the heel goes straight through
    v = V("Punch_Jab", 0, 1.13); v.hip((0, 0, 0, 0), (.17, .12, -.015, .05), (.33, .15, -.02, .16), (.44, .14, -.02, .15), (.64, .10, -.01, .06), (.9, .02, -.02, .02), (1.13, 0, 0, 0)).pelvis((0, 0, 0, 0), (.17, 8, -5, 5), (.33, 22, -24, 8), (.44, 22, -25, 8), (.64, 10, -8, 4), (1.13, 0, 0, 0)).chest((0, 0, 0, 0), (.33, -12, 10, 0), (.44, -12, 11, 0), (1.13, 0, 0, 0)).head((0, 0, 0, 0), (.33, -8, 14, 0), (.44, -8, 14, 0), (1.13, 0, 0, 0))
    v.foot("r", rest_r(0), rf(.09, -.16, .16, -.20, -20, 25, .3, .8), rf(.18, -.06, .60, .12, 0, 5, .7), rf(.24, -.03, .80, .34, 0, -10, .5), rf(.33, .0, 1.00, .98, 0, -62, 0), rf(.42, .0, .99, .97, 0, -62, 0), rf(.56, -.05, .70, .36, 0, 0, .6), rf(.76, -.17, .20, -.16, -30, 5, .2), rf(.90, -.18, .08, -.28, -40, 0, 0), rest_r(1.13)).knee("r", (0, -.4, 0, 1, 0), (.18, -.1, .9, 1, 1), (.33, -.1, 1, .4, 1), (.44, -.1, 1, .4, 1), (.6, -.2, .7, 1, 1), (.85, -.4, 0, 1, .4), (1.13, -.4, 0, 1, 0)).foot("l", turn_l(0, 8, sh=0), turn_l(.17, 24), turn_l(.33, 42), turn_l(.46, 42), turn_l(.8, 18), turn_l(1.13, 8, sh=0))
    arms(v, (0, GL, GR, 0), (.17, (.15, .05, .27), (-.17, .04, .20), 1), (.33, (.17, .02, .27), (-.28, -.22, .02), 1), (.44, (.17, .02, .27), (-.28, -.22, .02), 1), (.75, GL, GR, 1), (1.13, GL, GR, 0)); return hits(v, .33, .25, .45)
def around(h=1.25, lean=26, far=.98, yaw=84):            # hips open, the shin comes round like a gate
    v = V("Punch_Jab", 0, 1.2); u = (h - .3) / .95; v.hip((0, 0, 0, 0), (.16, .13, -.03, .06), (.36, .17, -.015, .14), (.48, .16, -.02, .13), (.75, .08, -.03, .05), (1.2, 0, 0, 0)).pelvis((0, 0, 0, 0), (.16, 22, -2, 4 + 6 * u), (.36, yaw, -4, lean), (.48, yaw + 14, -3, lean), (.72, 40, 0, lean * .35), (1.2, 0, 0, 0)).chest((0, 0, 0, 0), (.16, 8, 0, 0), (.36, -26, 5, -lean * .25), (.48, -20, 6, -lean * .25), (.75, -10, 3, 0), (1.2, 0, 0, 0)).head((0, 0, 0, 0), (.16, -26, 4, 0), (.36, -46, 4, -lean * .4), (.48, -60, 4, -lean * .4), (.75, -26, 0, 0), (1.2, 0, 0, 0))
    v.foot("r", rest_r(0), rf(.09, -.24, .15, -.27, -20, 25, .3, .8), rf(.20, -.42, .20 + .50 * u, -.16, 30, 45, 1), rf(.28, -.44, .28 + .78 * u, .34, 60, 48, 1), rf(.36, .02, h, far, 80, 50, 1), rf(.44, .30, h - .02, far - .12, 95, 50, 1), rf(.58, .10, .30 + .42 * u, .32, 60, 40, .8), rf(.80, -.16, .16, -.16, -20, 10, .3), rf(.95, -.18, .08, -.28, -40, 0, 0), rest_r(1.2)).knee("r", (0, -.4, 0, 1, 0), (.2, -.8, .35 * u, .9, 1), (.28, -.5, .45 * u, 1, 1), (.36, .1, .5, 1, 1), (.46, .5, .5, .7, 1), (.6, .1, .3, 1, 1), (.85, -.4, 0, 1, .4), (1.2, -.4, 0, 1, 0)).foot("l", turn_l(0, 8, sh=0), turn_l(.14, 40), turn_l(.34, 96, up=.03), turn_l(.48, 104, up=.03), turn_l(.72, 60), turn_l(.95, 20), turn_l(1.2, 8, sh=0))
    arms(v, (0, GL, GR, 0), (.16, (.12, .08, .30), (-.18, .04, .22), 1), (.36, (.10, .08, .24), (-.40, -.22, -.08), 1), (.48, (.10, .08, .24), (-.40, -.20, -.10), 1), (.8, GL, GR, 1), (1.2, GL, GR, 0)); return hits(v, .36, .29, .46)
def low(): return around(.42, 6, .92, 66)
def mid(): return around(1.10, 22, .98, 82)
def high():
    return around(1.62, 40, .84, 88)
def side():                                              # a long step of the hips, then the edge of the foot like a door
    v = V("Punch_Jab", 0, 1.27); v.hip((0, 0, 0, 0), (.20, .12, -.02, .14), (.40, .12, -.03, .26), (.52, .12, -.03, .25), (.80, .06, -.03, .10), (1.27, 0, 0, 0)).pelvis((0, 0, 0, 0), (.20, 66, 0, 10), (.40, 106, 0, 44), (.52, 106, 0, 45), (.80, 46, 0, 12), (1.27, 0, 0, 0)).chest((0, 0, 0, 0), (.20, -12, 0, 0), (.40, -14, 0, -8), (.52, -14, 0, -8), (1.27, 0, 0, 0)).head((0, 0, 0, 0), (.20, -48, 0, 0), (.40, -66, 0, -28), (.52, -66, 0, -28), (.8, -30, 0, 0), (1.27, 0, 0, 0))
    v.foot("r", rest_r(0), rf(.10, -.16, .18, -.14, 0, 20, .3, .9), rf(.24, -.02, .72, .24, 60, 0, .5), rf(.30, .02, .84, .36, 80, 0, .2), rf(.40, .06, 1.10, 1.12, 96, 8, 0), rf(.50, .06, 1.09, 1.11, 96, 8, 0), rf(.64, .02, .74, .42, 70, 0, .4), rf(.88, -.16, .18, -.14, -10, 5, .2), rf(1.03, -.18, .08, -.28, -40, 0, 0), rest_r(1.27)).knee("r", (0, -.4, 0, 1, 0), (.24, .2, .5, 1, 1), (.40, .8, .4, .3, 1), (.52, .8, .4, .3, 1), (.66, .3, .4, 1, 1), (.9, -.4, 0, 1, .4), (1.27, -.4, 0, 1, 0)).foot("l", turn_l(0, 8, sh=0), turn_l(.18, 70), turn_l(.38, 140, up=.02), turn_l(.52, 142), turn_l(.82, 60), turn_l(1.03, 20), turn_l(1.27, 8, sh=0))
    arms(v, (0, GL, GR, 0), (.20, (.12, .06, .26), (-.15, .06, .24), 1), (.40, (.13, .04, .24), (-.34, -.10, .06), 1), (.52, (.13, .04, .24), (-.34, -.10, .06), 1), (.85, GL, GR, 1), (1.27, GL, GR, 0)); return hits(v, .40, .31, .53)
# ---- their sword cuts, whole: the cut and the way back
def cut_a(): return hits(V(joined("Sword_Regular_A", "Sword_Regular_A_Rec")), .20, .10, .33)
def cut_b(): return hits(V(joined("Sword_Regular_B", "Sword_Regular_B_Rec")), .25, .13, .36)
def cut_hook(): return hits(V(joined("Melee_Hook", "Melee_Hook_Rec")), .30, .18, .40)
def both(P, gap=.24):                                    # the other hand comes to the handle
    n = len(P); q = P.q("hand_r"); J = P.joints(); grip = J[:, I["hand_r"]] + q.apply([-.085, -.022, 0]); b = q.apply([0, 0, 1.0]); T = grip - b * gap; hl = q * R.from_euler("y", 180, degrees=True); T = T - q.apply([.085, -.022, 0]); return P, T
