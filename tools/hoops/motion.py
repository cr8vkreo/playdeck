# Writes games/hoops/motion.txt: the captured clips the game uses.
# "The data used in this project was obtained from mocap.cs.cmu.edu. The
#  database was created with funding from NSF EIA-0196217."
import sys, json, base64, zlib, numpy as np
from scipy.spatial.transform import Rotation as R, Slerp
from capture import carry, soft, KEEP, P0, J
import human as H
# name: file, first frame, last frame (30 a second), loop
CLIPS = {"walk": ("06_01", 60, 97, 1), "carry": ("06_04", 29, 60, 1), "back": ("06_07", 108, 137, 1), "jog": ("16_35", 7, 31, 1), "run": ("16_45", 5, 26, 1), "sprint": ("102_10", 2, 21, 1),
    "slide": ("102_27", 21, 35, 1), "strafe": ("06_08", 62, 83, 1),
    "stand": ("124_05", 4, 6, 0), "ready": ("102_24", 62, 66, 0), "guard": ("102_24", 54, 58, 0), "triple": ("06_14", 28, 32, 0),
    "shot": ("124_05", 76, 128, 0), "set": ("124_03", 100, 150, 0), "layup": ("124_06", 58, 122, 0), "spin": ("102_11", 0, 43, 0), "spin2": ("102_15", 0, 44, 0), "leap": ("16_03", 0, 400, 0), "handle": ("06_13", 814, 838, 0), "lunge": ("06_13", 1016, 1042, 0), "split": ("06_13", 212, 242, 0), "flip": ("88_02", 0, 400, 0)}
def one(name):
    f, a, b, loop = CLIPS[name]; G, hip, yaw, feet, hands = carry(f); b = min(b, len(hip) - 1)
    if name == "leap":     # around the highest point
        t = hip[:, 1].argmax(); a, b = max(0, t - 24), min(len(hip) - 1, t + 24)
    if name == "flip": t = hip[:, 1].argmax(); a, b = max(0, t - 24), min(len(hip) - 1, t + 30)
    k = np.arange(a, b + 1); y = soft(yaw, 5)
    if loop: y = np.full(len(y), np.arctan2(np.sin(y[k]).mean(), np.cos(y[k]).mean()))
    elif name.startswith("spin"): y = np.full(len(y), y[a])          # the turn belongs to the clip
    elif name == "flip": y = np.full(len(y), y[a])
    turn = R.from_rotvec(np.outer(-y, [0, 1, 0])); q = np.stack([(turn * G[b_]).as_quat()[k] for b_ in KEEP], 1)
    path = soft(hip, 9, axis=0) if not loop else None
    if loop:
        t = (k - a) / (b - a); path = np.zeros_like(hip); path[k] = hip[a] * (1 - t)[:, None] + hip[b] * t[:, None]
    lift = np.minimum(feet[:, 0, 1], feet[:, 1, 1]); lift = soft(np.maximum(lift - 0.035, 0), 0.7) * (0 if loop else 1)
    o = turn.apply((hip - path) * [1, 0, 1])[k]; o[:, 1] = (hip[:, 1] - lift)[k]
    v = np.gradient(soft(feet, 1, axis=0), 1 / 30, axis=0)
    low = feet[..., 1] - np.minimum(feet[:, :1, 1], feet[:, 1:, 1]); touch = (np.linalg.norm(v[..., [0, 2]], axis=-1) < 1.1) & (feet[..., 1] - lift[:, None] < 0.10); touch = touch[k]
    speed = [0, 0]
    if loop:
        w = turn[0].apply((hip[b] - hip[a]) * [1, 0, 1]) * 0.93 / ((b - a) / 30); speed = [round(float(w[2]), 3), round(float(w[0]), 3)]
        # close the seam over the last frames, and start on the left foot's landing
        n = b - a; m = min(6, n // 3)
        for e in range(m):
            s = (e + 1) / m * 0.5 * 1.0; i, j = n - m + 1 + e, e - m + 1
            # reach the first frame exactly at the end
            u = (e + 1) / m
            for c in range(len(KEEP)):
                q0, q1 = q[i, c], q[0, c] if e == m - 1 else q[i, c]
            d = np.array([(R.from_quat(q[0, c]) * R.from_quat(q[n, c]).inv()).as_rotvec() for c in range(len(KEEP))]) if e == 0 else d
            for c in range(len(KEEP)): q[i, c] = (R.from_rotvec(d[c] * u) * R.from_quat(q[i, c])).as_quat()
            do = o[0] - o[n] if e == 0 else do; o[i] = o[i] + do * u
        q, o, touch = q[:n], o[:n], touch[:n]
        fwd = turn.apply(feet[:, 0] - hip)[a:b]; s = int(np.argmax(fwd[:, 2])) if abs(speed[0]) > abs(speed[1]) else int(np.argmax(fwd[:, 0]))
        q, o, touch = np.roll(q, -s, 0), np.roll(o, -s, 0), np.roll(touch, -s, 0)
    for c in range(q.shape[1]):          # one sign all the way
        for t in range(1, len(q)):
            if (q[t, c] * q[t - 1, c]).sum() < 0: q[t, c] *= -1
    return q, o, touch, speed, loop, lift[k]
if __name__ == "__main__":
    head, data, at = {}, [], 0
    for n in CLIPS:
        q, o, touch, sp, loop, lift = one(n); b = np.round(q * 32767).astype("<i2").tobytes() + np.round(o * 8192).astype("<i2").tobytes() + (touch[:, 0] * 1 + touch[:, 1] * 2).astype(np.uint8).tobytes()
        head[n] = {"n": len(q), "at": at, "loop": loop, "speed": sp}; data.append(b); at += len(b); print(n, len(q), sp, "hip %.2f-%.2f" % (o[:, 1].min(), o[:, 1].max()), "peak", int(lift.argmax()) if not loop else "", "touch", "".join("LRB"[(1 * t[0] + 2 * t[1]) - 1] if t.any() else "." for t in touch))
    d = b"".join(data); open(sys.argv[1], "w").write(json.dumps({"bones": KEEP, "clips": head}, separators=(",", ":")) + "\n" + str(len(d)) + "\n" + base64.b64encode(zlib.compress(d, 9)).decode() + "\n"); print(len(d))
