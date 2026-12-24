# One skeleton for every game. A body stands in a T with its palms down, looks
# down +z, has its left on +x and +y up; a pose is where the middle of the hip
# joints is, in leg lengths, and how each of 22 bones is TURNED from that T.
# "No turn anywhere" is therefore the T itself, whatever body it is put on.
# Everything captured, whoever measured it, is first brought to this.
#   CMU: the CMU Graphics Lab motion capture database (free for any use).
#   UAL: Quaternius' Universal Animation Library 1 and 2, CC0.
import os, json, base64, zlib, functools, numpy as np
from scipy.spatial.transform import Rotation as R
from scipy.ndimage import gaussian_filter1d as soft
CMU, UAL, CACHE = (os.environ.get(k, "") for k in ("CMU", "UAL", "CACHE"))
BONES = ["pelvis", "spine_01", "spine_02", "spine_03", "neck_01", "Head", "clavicle_l", "upperarm_l", "lowerarm_l", "hand_l", "clavicle_r", "upperarm_r", "lowerarm_r", "hand_r", "thigh_l", "calf_l", "foot_l", "ball_l", "thigh_r", "calf_r", "foot_r", "ball_r"]
PARENT = [-1, 0, 1, 2, 3, 4, 3, 6, 7, 8, 3, 10, 11, 12, 0, 14, 15, 16, 0, 18, 19, 20]
I = {b: i for i, b in enumerate(BONES)}
N = len(BONES)
SWAP = [I[b[:-2] + {"_l": "_r", "_r": "_l"}[b[-2:]]] if b[-2:] in ("_l", "_r") else i for i, b in enumerate(BONES)]
FOOT = np.array([0, -0.48, 0.877])                       # ankle to ball, foot flat
WAY = {}                                                 # which way each bone points in the T
for b_ in BONES:
    WAY[b_] = np.array([0, 1.0, 0])
    if b_[:-2] in ("clavicle", "upperarm", "lowerarm", "hand"): WAY[b_] = np.array([1.0 if b_.endswith("l") else -1.0, 0, 0])
    if b_[:-2] in ("thigh", "calf"): WAY[b_] = np.array([0, -1.0, 0])
    if b_[:-2] == "foot": WAY[b_] = FOOT / np.linalg.norm(FOOT)
    if b_[:-2] == "ball": WAY[b_] = np.array([0, 0, 1.0])
# A grown person 1.80 m tall, joint to joint, in metres: what clips are cleaned on.
LEG = 0.90
SIZE = {"pelvis": (0, 0, 0), "spine_01": (0, .085, -.01), "spine_02": (0, .125, -.005), "spine_03": (0, .135, 0), "neck_01": (0, .165, -.01), "Head": (0, .115, .015)}
for s_, g_ in (("_l", 1), ("_r", -1)):
    SIZE.update({"clavicle" + s_: (.025 * g_, .115, 0), "upperarm" + s_: (.155 * g_, 0, 0), "lowerarm" + s_: (.285 * g_, 0, 0), "hand" + s_: (.26 * g_, 0, 0), "thigh" + s_: (.095 * g_, 0, 0), "calf" + s_: (0, -.455, 0), "foot" + s_: (0, -.445, 0), "ball" + s_: tuple(WAY["foot_l"] * .155)})
OFF = np.array([SIZE[b] for b in BONES], float)
SOLE = 0.077                                             # ankle above the floor
SOLE_BALL = SOLE + OFF[I["ball_l"]][1]                   # and the ball of the foot

unit = lambda v: v / np.maximum(1e-9, np.linalg.norm(v, axis=-1, keepdims=True))
def arc(a, b):                                           # the shortest turn from a to b
    a, b = np.broadcast_arrays(unit(np.asarray(a, float)), unit(np.asarray(b, float))); w = 1 + (a * b).sum(-1, keepdims=True); c = np.cross(a, b)
    return R.from_quat(np.where(w < 1e-6, [1.0, 0, 0, 0], np.concatenate([c, w], -1)))
def spin(axis, ang): return R.from_rotvec(np.asarray(axis)[None] * np.asarray(ang)[:, None])
def stack(q): return np.stack(q, 1)                      # frames, bones, 4

# ---- Poses ---------------------------------------------------------------------
class Pose:                                              # many frames of one body
    def __init__(s, hip, turn, info=None): s.hip, s.turn, s.info = np.asarray(hip, float), np.asarray(turn, float), info or {}
    def __len__(s): return len(s.hip)
    def cut(s, a, b): return Pose(s.hip[a:b + 1].copy(), s.turn[a:b + 1].copy(), dict(s.info))
    def q(s, b): return R.from_quat(s.turn[:, I[b] if isinstance(b, str) else b])
    def put(s, b, q): s.turn[:, I[b] if isinstance(b, str) else b] = q.as_quat()
    def joints(s, off=OFF, leg=LEG):
        P = np.zeros((len(s), N, 3))
        for i in range(N): P[:, i] = s.hip * leg if PARENT[i] < 0 else P[:, PARENT[i]] + s.q(PARENT[i]).apply(off[i])
        return P
    def tip(s, b, v): return s.joints()[:, I[b]] + s.q(b).apply(v)
    def turned(s, ang, about=(0, 0)):                    # the whole of it round the upright
        t = R.from_euler("y", ang); h = s.hip.copy(); h[:, [0, 2]] -= about; h = t.apply(h); h[:, [0, 2]] += about
        return Pose(h, np.stack([(t * s.q(i)).as_quat() for i in range(N)], 1), dict(s.info))
    def moved(s, d): return Pose(s.hip + np.asarray(d), s.turn.copy(), dict(s.info))
    def mirrored(s):
        t = s.turn[:, SWAP].copy(); t[..., 1] *= -1; t[..., 2] *= -1; h = s.hip.copy(); h[:, 0] *= -1
        return Pose(h, t, dict(s.info))
    def facing(s): return heading(s.q("pelvis"), s.q("spine_03"))
    def steady(s):
        t = s.turn
        for k in range(1, len(t)):
            d = (t[k] * t[k - 1]).sum(-1) < 0; t[k, d] *= -1
        return s
    def smooth(s, w):
        s.steady(); t = soft(s.turn, w, axis=0, mode="nearest"); return Pose(soft(s.hip, w, axis=0, mode="nearest"), t / np.linalg.norm(t, axis=-1, keepdims=True), dict(s.info))
def heading(*q):                                         # which way a body looks, unwrapped; good lying down too
    out = 0
    for t in q:
        z = t.apply([0, 0, 1.0]); y = t.apply([0, 1.0, 0]); lie = np.clip((np.abs(z[:, 1]) - .75) / .2, 0, 1)[:, None]
        out = out + z * (1 - lie) - y * np.sign(z[:, 1:2]) * lie
    return np.unwrap(np.arctan2(out[:, 0], out[:, 2]))

# ---- CMU -------------------------------------------------------------------------
MAP = {"pelvis": "Hips", "spine_01": "LowerBack", "spine_02": "Spine", "spine_03": "Spine1", "neck_01": "Neck1", "Head": "Head"}
for s_, S_ in (("_l", "Left"), ("_r", "Right")): MAP.update({"clavicle" + s_: S_ + "Shoulder", "upperarm" + s_: S_ + "Arm", "lowerarm" + s_: S_ + "ForeArm", "hand" + s_: S_ + "Hand", "thigh" + s_: S_ + "UpLeg", "calf" + s_: S_ + "Leg", "foot" + s_: S_ + "Foot", "ball" + s_: S_ + "ToeBase"})
# Gravity gives them away: these were filmed at half the pace of the others, though their files say otherwise.
SLOW = {"75", "87", "88", "90_08", "90_11"}
def slow(name): return name in SLOW or name.split("_")[0] in SLOW
def raw(name):                                           # turns of their own rest, 30 a second
    c = f"{CACHE}/{name}{'.60' if slow(name) else ''}.npz"
    if os.path.exists(c): z = np.load(c); return z["hip"], z["turn"], z["rest"]
    names, parent, off, st = [], [], [], []; txt = open(f"{CMU}/{name}.bvh").read(); head, body = txt.split("MOTION", 1)
    for line in head.split("\n"):
        p = line.split()
        if not p: continue
        if p[0] in ("ROOT", "JOINT"): names.append(p[1]); parent.append(st[-1] if st else -1); off.append(None); st.append(len(names) - 1)
        elif p[0] == "End": st.append(-9)
        elif p[0] == "OFFSET" and st[-1] != -9: off[st[-1]] = [float(v) for v in p[1:]]
        elif p[0] == "}": st.pop()
    lines = body.strip().split("\n")[2:]; D = np.array([np.array(l.split(), float) for l in lines[1::2 if slow(name) else 4]]); n = len(names); E = D[:, 3:].reshape(len(D), n, 3); off = np.array(off); Q = []; P = np.zeros((len(D), n, 3))
    for j in range(n):
        loc = R.from_euler("ZYX", E[:, j], degrees=True)
        if parent[j] < 0: Q.append(loc); P[:, j] = D[:, :3]
        else: Q.append(Q[parent[j]] * loc); P[:, j] = P[:, parent[j]] + Q[parent[j]].apply(off[j])
    i = names.index; leg = (np.linalg.norm(off[i("LeftLeg")]) + np.linalg.norm(off[i("LeftFoot")]) + np.linalg.norm(off[i("RightLeg")]) + np.linalg.norm(off[i("RightFoot")])) / 2
    hip = (P[:, i("LeftUpLeg")] + P[:, i("RightUpLeg")]) / 2 / leg; turn = np.stack([Q[i(MAP[b])].as_quat() for b in BONES], 1)
    nxt = {"thigh_l": "LeftLeg", "calf_l": "LeftFoot", "foot_l": "LeftToeBase", "thigh_r": "RightLeg", "calf_r": "RightFoot", "foot_r": "RightToeBase", "clavicle_l": "LeftArm", "clavicle_r": "RightArm"}
    rest = np.array([off[i(nxt[b])] if b in nxt else WAY[b] for b in BONES]); rest = unit(rest)
    for b in ("clavicle_l", "clavicle_r"): rest[I[b]] = WAY[b]
    t = f"{CACHE}/{os.getpid()}.npz"; np.savez_compressed(t, hip=hip, turn=turn, rest=rest); os.replace(t, c); return hip, turn, rest
def first(name):                                         # onto the T by the way the bones point
    hip, turn, rest = raw(name); q = np.stack([(R.from_quat(turn[:, i]) * arc(WAY[b], rest[i])).as_quat() for i, b in enumerate(BONES)], 1)
    return Pose(hip, q)
def hinges(P):                                           # round which axis his knees and elbows really bend
    out = {}
    for up, lo in (("upperarm_l", "lowerarm_l"), ("upperarm_r", "lowerarm_r"), ("thigh_l", "calf_l"), ("thigh_r", "calf_r")):
        d = (P.q(up).inv() * P.q(lo)).apply(WAY[lo]); bent = np.degrees(np.arccos(np.clip(d @ WAY[up], -1, 1))) > 35
        a = np.arctan2(d[:, 1], d[:, 2]) if "arm" in up else np.arctan2(d[:, 0], -d[:, 2])
        out[up] = np.exp(1j * a[bent]).sum() if bent.any() else 0j
    return out
def still(P):                                            # frames each foot stands
    J = P.joints(); out = {}
    for s in ("_l", "_r"):
        b = J[:, I["ball" + s]]; a = J[:, I["foot" + s]]; v = np.linalg.norm(np.gradient(soft(b, 1, axis=0), axis=0), axis=1) * 30; va = np.linalg.norm(np.gradient(soft(a, 1, axis=0), axis=0), axis=1) * 30
        out[s] = (v < .12) & (va < .15) & (b[:, 1] < np.percentile(b[:, 1], 5) + .05)
    return out
@functools.lru_cache(None)
def person(sub):                                         # how this subject was measured: axes and flat feet
    c = f"{CACHE}/who_{sub}.json"
    if os.path.exists(c): return json.load(open(c))
    H = {}; F = {"_l": [], "_r": []}
    for f in sorted(os.listdir(CMU)):
        if not f.startswith(sub + "_"): continue
        P = first(f[:-4])
        if len(P) < 12: continue
        for k, v in hinges(P).items(): H[k] = H.get(k, 0) + v
        for s, on in still(P).items():
            if on.sum() > 10: F[s].append(P.q("foot" + s)[on].apply(WAY["foot_l"]))
    flat = {}
    for s in F:
        if F[s]: d = np.concatenate(F[s]); flat[s] = float(np.median(np.arctan2(d[:, 1], np.hypot(d[:, 0], d[:, 2]))) - np.arctan2(FOOT[1], FOOT[2]))
        if abs(flat.get(s, 9) - .21) > .16: flat[s] = .21        # too little to go by: as most of them
    out = {"hinge": {k: float(np.angle(v)) if abs(v) > 0 else None for k, v in H.items()}, "sure": {k: float(abs(v)) for k, v in H.items()}, "flat": flat}
    json.dump(out, open(c, "w")); return out
def cmu(name):
    P = first(name); w = person(name.rsplit("_", 1)[0])
    for up, a in w["hinge"].items():
        if a is None or abs(a) > 2: continue
        # turned about its own length until the joint bends the way it should
        P.put(up, P.q(up) * (R.from_euler("x", -a) if "arm" in up else R.from_euler("y", -a)))
    for s in ("_l", "_r"):
        for b in ("foot", "ball"): P.put(b + s, P.q(b + s) * R.from_euler("x", w["flat"][s]))
    J = P.joints(); low = np.minimum(J[:, I["ball_l"], 1] - SOLE_BALL, J[:, I["ball_r"], 1] - SOLE_BALL); P.hip[:, 1] -= np.percentile(low, 4) / LEG
    return P

# ---- UAL -------------------------------------------------------------------------
@functools.lru_cache(None)
def ual_all():
    L = open(UAL + "/motion.txt").read().split("\n"); return json.loads(L[0]), np.frombuffer(zlib.decompress(base64.b64decode(L[1])), "<i2")
HALF = R.from_euler("y", np.pi)
def ual_raw(name):
    h, r = ual_all(); a, n = h["clips"][name][:2]; w = 3 + 3 * N; F = r[a * w:(a + n) * w].reshape(n, w).astype(float); rest = np.array(h["rest"]); Q = []; at = HALF.apply(rest[:, :3])
    for i in range(N):
        v = F[:, 3 + 3 * i:6 + 3 * i] / 32767; q = R.from_quat(np.concatenate([v, np.sqrt(np.maximum(0, 1 - (v ** 2).sum(1)))[:, None]], 1)); Q.append(q if PARENT[i] < 0 else Q[PARENT[i]] * q)
    T = [HALF * Q[i] * R.from_quat(rest[i][3:7]).inv() * HALF.inv() for i in range(N)]
    nxt = {"clavicle": "upperarm", "upperarm": "lowerarm", "lowerarm": "hand", "thigh": "calf", "calf": "foot", "foot": "ball"}; t = []
    for i, b in enumerate(BONES):
        k = nxt.get(b[:-2]); way = at[I[k + b[-2:]]] - at[i] if k and b[:-2] != "clavicle" else WAY[b]
        if b[:-2] == "hand": way = at[i] - at[I["lowerarm" + b[-2:]]]
        t.append((T[i] * arc(WAY[b], way)).as_quat())
    leg = np.linalg.norm(at[I["thigh_l"]] - at[I["calf_l"]]) + np.linalg.norm(at[I["calf_l"]] - at[I["foot_l"]])
    hip = (HALF.apply(F[:, :3] / 8000) + T[0].apply((at[I["thigh_l"]] + at[I["thigh_r"]]) / 2 - at[0])) / leg
    return Pose(hip, np.stack(t, 1))
@functools.lru_cache(None)
def ual_hinge():
    H = {}
    for c in ual_all()[0]["clips"]:
        for k, v in hinges(ual_raw(c)).items(): H[k] = H.get(k, 0) + v
    return {k: float(np.angle(v)) for k, v in H.items()}
def ual(name):
    P = ual_raw(name); P.hip[:, 1] -= .036 / LEG             # thicker soles than ours
    for up, a in ual_hinge().items(): P.put(up, P.q(up) * (R.from_euler("x", -a) if "arm" in up else R.from_euler("y", -a)))
    return P
def take(src): return ual(src[2:]) if src.startswith("u:") else cmu(src)
