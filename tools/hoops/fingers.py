# Gives the finished players of games/hoops/people a joint for every finger, so
# that a hand can close round a ball. Changes the files where they are; bones
# are added at the end, everything else stays as it was.
#   python fingers.py ../../games/hoops/people
import sys, os, json, glob, zlib, base64, numpy as np
from scipy.spatial import cKDTree
import human as H
from players import PLAYERS
D = sys.argv[1].rstrip("/") + "/"
NEW = [f"f{k}{t}{s}" for s in "LR" for k in "245" for t in ("", "t")]        # fing/fingt stay the middle finger
SHARED = [n for n in NEW]
def read(p): a = open(p).read().split("\n"); return json.loads(a[0]), bytearray(zlib.decompress(base64.b64decode(a[2])))
def write(p, head, b): open(p, "w").write(json.dumps(head, separators=(",", ":")) + "\n" + str(len(b)) + "\n" + base64.b64encode(zlib.compress(bytes(b), 9)).decode() + "\n")
def arr(b, d): return np.frombuffer(bytes(b), dtype=d[2], count=d[1], offset=d[0])
head, blob = read(D + "body.txt"); names = [q[0] for q in head["bones"]]; first = "fing2" not in names and "f2L" not in names
if first:
    base = list(names); names += NEW
    for n in NEW:
        k, t, s = n[1], n[2:-1], n[-1]; head["bones"].append([n, names.index("hand" + s) if t == "" else names.index(f"f{k}{s}")])
    # which vertex of the base mesh every point of the body is
    who = next(iter(PLAYERS)); ph, pb = read(D + who + ".txt"); d = ph["parts"]["body"]; lo, hi = np.array(d["lo"]), np.array(d["hi"]); V = lo + arr(pb, d["p"]).reshape(-1, 3) / 65535 * (hi - lo); P = H.shape(PLAYERS[who]); far, i = cKDTree(P[:13380]).query(V); print("matched within", far.max())
    per = {}                                                                     # vertex -> what each finger joint has of it
    for bone, rows in H.WEIGHTS.items():
        if not bone.startswith("finger") or bone.startswith("finger1"): continue
        k, rest = bone[6], bone[8:]; j, s = rest.split("."); t = "" if j == "1" else "t"; n = (f"f{k}{t}{s}" if k != "3" else f"fing{t}{s}")
        for v, w in rows: per.setdefault(v, {}); per[v][n] = per[v].get(n, 0) + w
    part = head["parts"]["body"]; B = arr(blob, part["b"]).reshape(-1, 4).copy(); W = arr(blob, part["w"]).reshape(-1, 4).astype(float) / 65535; moved = 0
    group = [names.index(a + s) for a in ("fing", "fingt") for s in "LR"]
    for q in np.nonzero((np.isin(B, group) & (W > 0)).any(1))[0]:
        w = {}
        for b, x in zip(B[q], W[q]):
            if b not in group: w[int(b)] = w.get(int(b), 0) + x
        left = 1 - sum(w.values()); own = per.get(int(i[q]), {}); tot = sum(own.values())
        if tot <= 0: continue
        for n, x in own.items(): w[names.index(n)] = w.get(names.index(n), 0) + left * x / tot
        top = sorted(w.items(), key=lambda a: -a[1])[:4]; s = sum(x for _, x in top); B[q] = [b for b, _ in top] + [0] * (4 - len(top)); W[q] = [x / s for _, x in top] + [0] * (4 - len(top)); moved += 1
    blob[part["b"][0]:part["b"][0] + B.size] = B.astype(np.uint8).tobytes(); ww = np.round(W * 65535).astype(np.uint16).tobytes(); blob[part["w"][0]:part["w"][0] + len(ww)] = ww; print("points shared out", moved, "of", len(B)); write(D + "body.txt", head, blob)
for who, look in PLAYERS.items():
    if not os.path.exists(D + who + ".txt"): continue
    h, b = read(D + who + ".txt"); P = H.shape(look); h["joints"] = h["joints"][:len(names) - len(NEW)]
    for n in NEW: k, t, s = n[1], n[2:-1], n[-1]; h["joints"].append(H.joint(P, f"finger{k}-{'1' if t == '' else '2'}.{s}").round(5).tolist())
    for s in "LR":
        for k in "245": h["tips"][f"f{k}t{s}"] = H.joint(P, f"finger{k}-3.{s}", "tail").round(4).tolist()
    # where the pads are: under the last joint of each finger, on the palm's side
    write(D + who + ".txt", h, b); print(who, len(h["joints"]))
