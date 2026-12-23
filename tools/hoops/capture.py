# Carries CMU motion capture (mocap.cs.cmu.edu, BVH) over to our skeleton.
import numpy as np, sys, os, functools
from scipy.spatial.transform import Rotation as R
import human as H
CMU = os.environ.get("CMU", "/tmp/claude-0/s/910950779066/scratchpad/cmu")
@functools.lru_cache(None)
def bvh(name, step=4):                       # 120 to 30 a second
    names, parent, off, stack, chans = [], [], [], [], []; f = open(f"{CMU}/{name}.bvh").read().split("\n"); k = 0
    for k, line in enumerate(f):
        p = line.split()
        if not p: continue
        if p[0] in ("ROOT", "JOINT"): names.append(p[1]); parent.append(stack[-1] if stack else -1); off.append(None); stack.append(len(names) - 1)
        elif p[0] == "End": stack.append(-9)
        elif p[0] == "OFFSET" and stack[-1] != -9: off[stack[-1]] = [float(c) for c in p[1:]]
        elif p[0] == "}": stack.pop()
        elif p[0] == "MOTION": break
    D = np.array([[float(c) for c in l.split()] for l in f[k + 3:] if l.strip()])[1:]   # first row is the T-pose
    D = D[::step]; n = len(names); pos = D[:, :3]; E = D[:, 3:].reshape(len(D), n, 3); Q = []
    off = np.array(off); P = np.zeros((len(D), n, 3))
    for j in range(n):
        loc = R.from_euler("ZYX", E[:, j], degrees=True)
        if parent[j] < 0: Q.append(loc); P[:, j] = pos
        else: Q.append(Q[parent[j]] * loc); P[:, j] = P[:, parent[j]] + Q[parent[j]].apply(off[j])
    return names, off, Q, P
def frame(d, ref):
    d = d / np.linalg.norm(d); z = np.cross(d, ref); z /= np.linalg.norm(z); return np.stack([d, np.cross(z, d), z], 1)
LOOK = {"eth": {"african": 1}, "muscle": .8, "weight": .45, "height": .7, "tall": 1.98}
P0 = H.shape(LOOK); J = dict(zip(H.NAMES, H.joints(P0))); T = H.tips(P0)
KEEP = ["hips", "spine", "chest", "neck", "head"] + [b + s for s in "LR" for b in ("clav", "arm", "fore", "hand", "thigh", "shin", "foot", "toe")]
FROM = {"hips": "Hips", "spine": "Spine", "chest": "Spine1", "neck": "Neck1", "head": "Head"}
for s, S_ in (("L", "Left"), ("R", "Right")): FROM.update({"clav" + s: S_ + "Shoulder", "arm" + s: S_ + "Arm", "fore" + s: S_ + "ForeArm", "hand" + s: S_ + "Hand", "thigh" + s: S_ + "UpLeg", "shin" + s: S_ + "Leg", "foot" + s: S_ + "Foot", "toe" + s: S_ + "ToeBase"})
Y, Z = np.array([0, 1.0, 0]), np.array([0, 0, 1.0])
def aligns(names, off):
    A = {b: np.eye(3) for b in ("hips", "spine", "chest", "neck", "head")}; o = lambda n: off[names.index(n)]
    for s, S_ in (("L", "Left"), ("R", "Right")):
        up, fo = J["fore" + s] - J["arm" + s], J["hand" + s] - J["fore" + s]; hinge = np.cross(up, fo)
        fa, ff = o(S_ + "ForeArm"), o(S_ + "Hand"); hb = np.cross(fa, Z)
        index = H.joint(P0, "finger2-1." + s) - H.joint(P0, "finger5-1." + s)
        pairs = {"clav": (J["arm" + s] - J["clav" + s], Y, o(S_ + "Arm"), Y), "arm": (up, hinge, fa, hb), "fore": (fo, hinge, ff, hb), "hand": (T["hand" + s] - J["hand" + s], index, ff, Z),
                 "thigh": (J["shin" + s] - J["thigh" + s], Z, o(S_ + "Leg"), Z), "shin": (J["foot" + s] - J["shin" + s], Z, o(S_ + "Foot"), Z), "foot": (J["toe" + s] - J["foot" + s], Y, o(S_ + "ToeBase"), Y)}
        for b, (d, r, e, q) in pairs.items(): A[b + s] = frame(e, q) @ frame(d, r).T
        A["toe" + s] = np.eye(3)
    return A
LEG = np.linalg.norm(J["shinL"] - J["thighL"]) + np.linalg.norm(J["footL"] - J["shinL"])
@functools.lru_cache(None)
def carry(name):              # global turns of our bones, hips in leg lengths, the way he faces
    names, off, Q, P = bvh(name); A = aligns(names, off); i = names.index
    leg = np.linalg.norm(off[i("LeftLeg")]) + np.linalg.norm(off[i("LeftFoot")])
    G = {b: Q[i(FROM[b])] * R.from_matrix(A[b]) for b in KEEP}
    hip = (P[:, i("LeftUpLeg")] + P[:, i("RightUpLeg")]) / 2 / leg
    f = Q[0].apply(Z); yaw = np.unwrap(np.arctan2(f[:, 0], f[:, 2]))
    feet = np.stack([P[:, i("LeftToeBase")], P[:, i("RightToeBase")]], 1) / leg; hands = np.stack([P[:, i("LeftHand")], P[:, i("RightHand")]], 1) / leg
    floor = np.percentile(feet[..., 1], 3)
    hip[:, 1] -= floor; feet[..., 1] -= floor; hands[..., 1] -= floor
    return G, hip, yaw, feet, hands
from scipy.ndimage import gaussian_filter1d as soft
def table(name, every=8):
    G, hip, yaw, feet, hands = carry(name); h = soft(hip, 4, axis=0); v = np.gradient(h, 1 / 30, axis=0) * 0.93; y = soft(yaw, 4)
    fw = v[:, 0] * np.sin(y) + v[:, 2] * np.cos(y); lf = v[:, 0] * np.cos(y) - v[:, 2] * np.sin(y)
    print(name, len(hip) / 30, "s | t: forward left yaw hip handL handR")
    print(" ".join(f"{t/30:.1f}:{fw[t]:+.1f}{lf[t]:+.1f}y{np.degrees(y[t]):.0f}h{hip[t,1]:.2f}({hands[t,0,1]:.1f},{hands[t,1,1]:.1f})" for t in range(0, len(hip), every)))
if __name__ == "__main__":
    for n in sys.argv[1:]: table(n)
