# Captured motion for the fighters. Every clip becomes, at 30 a second and seen
# as if looking right (x forward, y up, z to the camera): where the hip is in
# leg lengths, how the five parts of the trunk are turned, and for each arm and
# leg the way of both its bones and the turn of the hand or foot. Near side
# first. The game sets that on bodies of any proportions.
# Sources: CMU Graphics Lab motion capture (env CMU), and Quaternius' Universal
# Animation Library, CC0, as turned out by tools/vigil/motion.gd (env UAL).
import os, sys, json, base64, zlib, functools, numpy as np
from scipy.spatial.transform import Rotation as R
from scipy.ndimage import gaussian_filter1d as soft
CMU, UAL = os.environ.get("CMU", ""), os.environ.get("UAL", "")
AX = R.from_matrix([[0, 0, 1.0], [0, 1, 0], [-1, 0, 0]])       # theirs to ours
SIZE = 3 + 5 * 4 + 4 * 10
ARM, LEG_ = (23, 33), (43, 53)

@functools.lru_cache(None)
def cmu(name, step=4):
    names, parent, off, stack = [], [], [], []; f = open(f"{CMU}/{name}.bvh").read().split("\n")
    for k, line in enumerate(f):
        p = line.split()
        if not p: continue
        if p[0] in ("ROOT", "JOINT"): names.append(p[1]); parent.append(stack[-1] if stack else -1); off.append(None); stack.append(len(names) - 1)
        elif p[0] == "End": stack.append(-9)
        elif p[0] == "OFFSET" and stack[-1] != -9: off[stack[-1]] = [float(c) for c in p[1:]]
        elif p[0] == "}": stack.pop()
        elif p[0] == "MOTION": break
    D = np.array([[float(c) for c in l.split()] for l in f[k + 3:] if l.strip()])[1:][::step]; n = len(names); E = D[:, 3:].reshape(len(D), n, 3); off = np.array(off); Q = []; P = np.zeros((len(D), n, 3))
    for j in range(n):
        loc = R.from_euler("ZYX", E[:, j], degrees=True)
        if parent[j] < 0: Q.append(loc); P[:, j] = D[:, :3]
        else: Q.append(Q[parent[j]] * loc); P[:, j] = P[:, parent[j]] + Q[parent[j]].apply(off[j])
    i = names.index; q = lambda b: Q[i(b)]; unit = lambda v: v / np.linalg.norm(v, axis=-1, keepdims=True)
    leg = np.linalg.norm(off[i("LeftLeg")]) + np.linalg.norm(off[i("LeftFoot")]); floor = np.percentile(np.minimum(P[:, i("LeftToeBase"), 1], P[:, i("RightToeBase"), 1]), 4)
    hip = (P[:, i("LeftUpLeg")] + P[:, i("RightUpLeg")]) / 2; hip[:, 1] -= floor; out = {"hip": hip / leg, "trunk": [q("Hips"), q("Spine"), q("Spine1"), q("Neck1"), q("Head")]}
    for s, S in (("r", "Right"), ("l", "Left")):
        out["arm" + s] = (unit(P[:, i(S + "ForeArm")] - P[:, i(S + "Arm")]), unit(P[:, i(S + "Hand")] - P[:, i(S + "ForeArm")]), q(S + "Hand"))
        # Their T-pose foot points down along the shin's end: level it by its own rest.
        t = off[i(S + "ToeBase")]; pitch = np.arctan2(t[1], t[2]) if abs(t[2]) > 1e-3 else 0
        out["leg" + s] = (unit(P[:, i(S + "Leg")] - P[:, i(S + "UpLeg")]), unit(P[:, i(S + "Foot")] - P[:, i(S + "Leg")]), q(S + "Foot"))
    return out

@functools.lru_cache(None)
def ual_all():
    L = open(UAL + "/motion.txt").read().split("\n"); h = json.loads(L[0]); raw = np.frombuffer(zlib.decompress(base64.b64decode(L[1])) if len(L) > 1 else b"", "<i2")
    return h, raw
@functools.lru_cache(None)
def ual(name):                # they look the other way: turned about first
    h, raw = ual_all(); a, n = h["clips"][name][:2]; B = h["bones"]; w = 3 + 3 * len(B); F = raw[a * w:(a + n) * w].reshape(n, w).astype(float); rest = np.array(h["rest"]); i = B.index
    def local(b):
        v = F[:, 3 + 3 * i(b):6 + 3 * i(b)] / 32767; q = np.concatenate([v, np.sqrt(np.maximum(0, 1 - (v ** 2).sum(1)))[:, None]], 1)
        return R.from_quat(q)
    glob = {}
    turn = lambda b: HALF * whole(i(b)) * R.from_quat(rest[i(b)][3:7]).inv() * HALF.inv()
    def whole(k):
        if k not in glob: glob[k] = local(B[k]) if h["parent"][k] < 0 else whole(h["parent"][k]) * local(B[k])
        return glob[k]
    at = lambda b: HALF.apply(rest[i(b)][:3]); unit = lambda v: v / np.linalg.norm(v); leg = np.linalg.norm(at("thigh_l") - at("calf_l")) + np.linalg.norm(at("calf_l") - at("foot_l"))
    pel = turn("pelvis"); hip = HALF.apply(F[:, :3] / 8000) + pel.apply((at("thigh_l") + at("thigh_r")) / 2 - at("pelvis")); out = {"hip": hip / leg, "trunk": [turn(b) for b in ("pelvis", "spine_01", "spine_03", "neck_01", "Head")]}
    for s in "rl":
        for part, (x, y, z) in (("arm", ("upperarm_", "lowerarm_", "hand_")), ("leg", ("thigh_", "calf_", "foot_"))):
            out[part + s] = (turn(x + s).apply(unit(at(y + s) - at(x + s))), turn(y + s).apply(unit(at(z + s) - at(y + s))), turn(z + s))
    return out
HALF = R.from_euler("y", np.pi)

def pose(src, name):
    return cmu(name) if src == "c" else ual(name)

# One clip: frames a to b of a source, turned so that the way it faces at frame
# `at` is forward, with the drift taken out between the marks.
def clip(src, name, a, b, at=None, turn=0.0, marks=(), keep=0.0, mirror=False, smooth=0.0, loop=False, gap=None):
    m = pose(src, name); idx = np.arange(a, b + 1); n = len(m["hip"]); idx = np.clip(idx, 0, n - 1)
    g = lambda q: q[idx]
    at = a if at is None else at
    z = m["trunk"][0][int(np.clip(at, 0, n - 1))].apply([0, 0, 1.0]); T = AX * R.from_euler("y", -np.arctan2(z[0], z[2]) - turn)
    hip = T.apply(m["hip"][idx])
    ks = [a] + [k for k in marks if a < k < b] + [b]; base = hip[[k - a for k in ks]]
    for c in (0, 2): hip[:, c] -= np.interp(idx, ks, base[:, c]) * (1 - keep) + base[0, c] * keep
    if loop: hip[:, 1] += 0
    col = [hip] + [(T * g(q) * AX.inv()).as_quat() for q in m["trunk"]]
    # A trunk basis here has x forward, y up, z right: as our figures' ahead is x.
    limb = lambda t: [T.apply(t[0][idx]), T.apply(t[1][idx]), (T * g(t[2]) * AX.inv()).as_quat()]
    parts = {k: limb(m[k]) for k in ("armr", "arml", "legr", "legl")}
    order = ["armr", "arml", "legr", "legl"]
    F = np.concatenate(col + [c for k in order for c in parts[k]], 1)
    if mirror: F = flipped(F)
    F = steady(F)
    if smooth:
        w = soft(F, smooth, axis=0, mode="nearest"); F = w
    return norm(F)

QS = [3, 7, 11, 15, 19, 29, 39, 49, 59]; DS = [23, 26, 33, 36, 43, 46, 53, 56]
def steady(F):
    F = F.copy()
    for q in QS:
        for t in range(1, len(F)):
            if F[t, q:q + 4] @ F[t - 1, q:q + 4] < 0: F[t, q:q + 4] *= -1
    return F
def norm(F):
    F = F.copy()
    for q in QS: F[:, q:q + 4] /= np.linalg.norm(F[:, q:q + 4], axis=1, keepdims=True)
    for d in DS: F[:, d:d + 3] /= np.maximum(1e-6, np.linalg.norm(F[:, d:d + 3], axis=1, keepdims=True))
    return F
def flipped(F):               # the other hand: mirrored in the plane of the screen
    G = F.copy(); G[:, 2] *= -1
    for q in QS: G[:, q] *= -1; G[:, q + 1] *= -1
    for d in DS: G[:, d + 2] *= -1
    H = G.copy(); H[:, 23:33], H[:, 33:43], H[:, 43:53], H[:, 53:63] = G[:, 33:43], G[:, 23:33], G[:, 53:63], G[:, 43:53]
    return H
def looped(F, k=5):           # the last frames run into the first
    n = len(F) - k; G = F[:n].copy()
    for i in range(k):
        w = (i + 1) / (k + 1); a, b = F[n + i].copy(), F[i]
        for q in QS:
            if a[q:q + 4] @ b[q:q + 4] < 0: a[q:q + 4] *= -1
        G[i] = a * (1 - w) + b * w
    return norm(steady(G))

# ---- Seen from the front row: stick figures of what was made ---------------
SZ = dict(hip=.56, belly=.62, chest=.70, neck=.835, head=.87, wide=.105, uarm=.165, farm=.15, legw=.052, thigh=.25, shin=.235, ankle=.045)
def joints(v, S=SZ):
    q = lambda i: R.from_quat(v[i:i + 4]); leg = S["thigh"] + S["shin"]; hip = np.array([v[0], v[1], v[2]]) * leg; up = np.array([0, 1.0, 0]); side = np.array([0, 0, 1.0])
    be = hip + q(3).apply(up * (S["belly"] - S["hip"])); ch = be + q(7).apply(up * (S["chest"] - S["belly"])); ne = ch + q(11).apply(up * (S["neck"] - S["chest"])); he = ne + q(15).apply(up * .05); top = he + q(19).apply(up * .13); nose = he + q(19).apply([.08, .06, 0])
    out = [("t", hip, be), ("t", be, ch), ("t", ch, ne), ("t", ne, top), ("t", he + (top - he) * .5, nose)]
    for s, sg, a, l in (("r", 1, 23, 43), ("l", -1, 33, 53)):
        sh = ch + q(11).apply([0, .10, sg * S["wide"]]); el = sh + v[a:a + 3] * S["uarm"]; ha = el + v[a + 3:a + 6] * S["farm"]; ti = ha + q(a + 6).apply([0, 0, sg * .07]); hp = hip + q(3).apply([0, -.02, sg * S["legw"]]); kn = hp + v[l:l + 3] * S["thigh"]; fo = kn + v[l + 3:l + 6] * S["shin"]; to = fo + q(l + 6).apply([.09, -.03, 0])
        out += [(s, ch + q(11).apply([0, .10, 0]), sh), (s, sh, el), (s, el, ha), (s, ha, ti), (s, hip, hp), (s, hp, kn), (s, kn, fo), (s, fo, to)]
    return out
def sheet(path, rows, N=16, cw=118, ch=134):
    from PIL import Image, ImageDraw
    im = Image.new("RGB", (cw * N, ch * len(rows)), "#1c1f2a"); d = ImageDraw.Draw(im)
    for r, (lab, F, t0) in enumerate(rows):
        for c in range(N):
            t = int(round((len(F) - 1) * c / (N - 1))); k = 104.0
            for s, a, b in joints(F[t]):
                X = lambda p: (c * cw + cw / 2 + (p[0] * .95 + p[2] * .30) * k, (r + 1) * ch - 12 - (p[1] - p[2] * .06) * k)
                d.line([X(a), X(b)], fill={"r": "#ff8a5a", "l": "#5ab0ff", "t": "#dddddd"}[s], width=3)
            d.text((c * cw + 2, r * ch + 2), (lab + " " if c == 0 else "") + str(t0 + t), fill="#fff")
    im.save(path)

# ---- What is taken -----------------------------------------------------------
# name: source, file, from, to, (coiled, contact, end of the follow-through), more.
# All with the near side; the game mirrors.
C = dict(
    jab=("u", "Punch_Jab", 0, 24, (3, 7, 13), dict(mirror=True)), cross=("u", "Punch_Cross", 0, 28, (5, 9, 17), {}),
    hook=("u", "Melee_Hook", 0, 14, (5, 8, 13), {}), rise=("u", "Sword_Regular_A", 0, 13, (6, 8, 12), {}), backfist=("u", "Sword_Regular_B", 2, 16, (7, 9, 14), {}),
    chop=("u", "Sword_Attack", 2, 34, (9, 12, 18), {}), hammer=("u", "OverhandThrow", 2, 38, (8, 11, 18), {}), swing=("u", "Sword_Heavy_Combo", 58, 118, (69, 78, 83), {}),
    lunge=("c", "135_09", 62, 100, (69, 76, 84), {}), leapcut=("u", "Sword_Regular_C", 4, 50, (13, 18, 27), {}), stab=("u", "Sword_Dash", 2, 44, (6, 10, 11.5), {}),
    heavy=("u", "Sword_Heavy_Combo", 4, 34, (10, 16, 24), {}),
    front=("c", "135_04", 78, 112, (88, 93, 98), {}), round=("c", "135_07", 14, 46, (23, 29, 34), {}), side=("c", "135_11", 76, 106, (82, 87, 91), {}),
    high=("c", "144_05", 184, 218, (193, 201, 206), {}), low=("c", "141_14", 96, 120, (101, 106, 111), {}), step=("c", "141_14", 54, 82, (60, 67, 74), {}),
    whirl=("c", "88_06", 5, 34, (11, 16, 22), {}), fly=("c", "90_05", 52, 86, (59, 67, 73), dict(turn=np.pi)), leap=("c", "90_07", 155, 192, (161, 167, 174), dict(turn=np.pi)),
    flip=("c", "88_01", 5, 27, (11, 15, 19), {}), saut=("c", "87_01", 45, 88, (52, 61, 70), {}), sweep=("c", "85_08", 178, 226, (190, 200, 210), {}), hands=("c", "85_05", 104, 300, (120, 136, 200), dict(step=2)),
    walk=("u", "Walk_Loop", 0, 40, (), dict(loop=1)), strut=("u", "Walk_Formal_Loop", 0, 40, (), dict(loop=1)), jog=("u", "Jog_Fwd_Loop", 0, 28, (), dict(loop=1)), sprint=("u", "Sprint_Loop", 0, 20, (), dict(loop=1)),
    up=("u", "Jump_Start", 1, 34, (), {}), ninja=("u", "NinjaJump_Start", 1, 22, (), {}), land=("u", "Jump_Land", 3, 34, (), {}), roll=("u", "Roll", 8, 36, (), {}),
    chest=("u", "Hit_Chest", 0, 10, (), {}), face=("u", "Hit_Head", 0, 13, (), {}), knock=("u", "Hit_Knockback", 2, 25, (), {}), rise_up=("c", "140_08", 30, 170, (), dict(step=2)), kip=("u", "LayToIdle", 0, 46, (), {}),
    fold=("u", "Idle_FoldArms_Loop", 0, 75, (), dict(loop=1, step=3)), dance=("u", "Dance_Loop", 0, 30, (), dict(loop=1)), climb=("u", "ClimbUp_1m", 0, 20, (), {}), guard=("c", "135_04", 60, 78, (), {}))

def made(name):
    src, file, a, b, marks, more = C[name]; more = dict(more); step = more.pop("step", 1); loop = more.pop("loop", 0)
    F = clip(src, file, a, b, marks=marks[1:2], smooth=0.6 if src == "c" else 0.0, **more)
    if step > 1: F = F[::step]
    return F, [round((m - a) / step, 2) for m in marks], step, loop

def stride(F):                # ground covered in one round, in leg lengths
    out = []
    for l in (43, 53):
        f = F[:, l:l + 3] * .52 + F[:, l + 3:l + 6] * .48 + F[:, :3]; low = f[:, 1] < np.percentile(f[:, 1], 35); d = -np.gradient(f[:, 0]); out.append(np.median(d[low]))
    return round(float(np.mean(out)) * (len(F) - 1), 3)

if __name__ == "__main__":
    if len(sys.argv) > 2: sheet(sys.argv[2], [(n, made(n)[0], 0) for n in (sys.argv[3:] or C)]); 
    raw, head, at = [], {}, 0
    for n in C:
        F, marks, step, loop = made(n); G = F.copy(); G[:, :3] /= 4; head[n] = [at, len(F), marks, step, loop, stride(F) if loop else 0]; raw.append(np.round(np.clip(G, -1, 1) * 32767).astype("<i2")); at += len(F)
    raw = np.concatenate(raw); d = np.diff(raw, axis=0, prepend=raw[:1] * 0).astype("<i2"); b = zlib.compress(d.T.tobytes(), 9)
    open(sys.argv[1], "w").write(json.dumps(dict(size=SIZE, frames=at, bytes=raw.nbytes, clips=head)) + "\n" + base64.b64encode(b).decode() + "\n"); print(at, "frames", len(b) * 4 // 3000, "KB")
