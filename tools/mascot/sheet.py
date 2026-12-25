# The sheet that shows who he is.   sheet.py IN.npz POSES.json OUT_DIR [small]
import sys, json, numpy as np, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import look as L, knox as K
def by_game(d, P):
    P = np.array(P); Rs = P[:, :9].reshape(-1, 3, 3); T = np.array([P[i, 9:] - Rs[i] @ K.J[b][1] for i, b in enumerate(K.NAMES)]); out = {}
    for n, m in d.items(): m = m.item(); w = m["w"]; v = np.einsum("ij,jkl,il->ik", w, Rs, m["v"]) + w @ T; q = np.einsum("ij,jkl,il->ik", w, Rs, m["n"]); out[n] = m | {"v": v, "n": q / np.linalg.norm(q, axis=1, keepdims=True)}
    low = min(m["v"][:, 1].min() for m in out.values())
    for m in out.values(): m["v"][:, 1] -= low
    return out
if __name__ == "__main__":
    d = dict(np.load(sys.argv[1], allow_pickle=True)); P = json.load(open(sys.argv[2])); o = sys.argv[3]; k = .5 if len(sys.argv) > 4 else 1; back = ((.10, .02, .22), (0, 0, 0)); s = lambda a, b: (int(a * k), int(b * k))
    which = os.environ.get("SHOTS", "hero,face,side,back,win").split(",")
    for n, pose, cam, size, lk, lid in (("hero", "stand", (14, 3, 4.5, .87), s(1100, 1500), (0, 0), .15), ("face", "stand", (-20, 2, 1.95, 1.24), s(1000, 740), (.12, 0), .15), ("side", "stand", (100, 3, 4.5, .87), s(500, 740), (0, 0), .15), ("back", "stand", (196, 6, 4.5, .87), s(500, 740), (0, 0), .15), ("win", "glad", (-12, -2, 4.8, .95), s(500, 740), (0, 0), .06)):
        if n in which: L.scene(by_game(d, P[pose]), cam, size, 14 if k < 1 else 48, f"{o}/sheet_{n}.png", back, lk, lid)
