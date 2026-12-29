# moves.txt -> library/*.txt: every movement cut, cleaned, turned to face +z,
# looped where it repeats, and described well enough to be found and joined to
# any other. compile.py OUT [family ...]
import os, sys, json, base64, zlib, time, numpy as np, skeleton as K, clean as C
from concurrent.futures import ProcessPoolExecutor
from skeleton import R, I, Pose, soft
FPS = 30
GO = {"fwd": 0.0, "back": np.pi, "left": np.pi / 2, "right": -np.pi / 2}
yturn = lambda a: R.from_rotvec(np.outer(np.asarray(a, float), [0, 1.0, 0]))
def table(path):
    out = []; fam = ""
    for n, line in enumerate(open(path), 1):
        line = line.split("#")[0].strip()
        if not line: continue
        if line.startswith("["): fam = line.strip("[]"); continue
        f = [x.strip() for x in line.split("|")]
        if len(f) < 3: raise SystemExit(f"moves.txt {n}: {line}")
        o = {}
        for w in (f[3].split() if len(f) > 3 else []): k, _, v = w.partition("="); o[k] = v if v else "1"
        out.append({"name": f[0], "family": fam, "src": f[1], "tags": f[2].split(), "o": o})
    names = [m["name"] for m in out]; twice = {x for x in names if names.count(x) > 1}
    if twice: raise SystemExit(f"twice: {twice}")
    return out
def rel(P):                                              # what a pose looks like, wherever it stands and looks
    J = P.joints(); f = P.facing(); q = yturn(-f); o = P.hip * K.LEG * [1, 0, 1]; X = np.stack([q.apply(J[:, i] - o) for i in range(K.N)], 1).reshape(len(P), -1)
    V = np.gradient(X, axis=0) * 30 if len(X) > 2 else X * 0
    return X, V, f
def find_loop(P, lo, hi, straight=True, go="", calm=False):
    X, V, f = rel(P); F = np.concatenate([X, V * .12], 1); way = np.gradient(soft(P.hip[:, [0, 2]], 3, axis=0), axis=0) * 30 * K.LEG; sp = np.linalg.norm(way, axis=1); usual = np.percentile(sp, 65); busy = np.linalg.norm(V.reshape(len(V), -1, 3), axis=2).mean(1); full = np.percentile(busy, 65); off = np.zeros(len(P))
    if go: a = np.arctan2(way[:, 0], way[:, 1]) - f - GO.get(go, 0); off = np.where(sp > .15, np.abs((a + np.pi) % (2 * np.pi) - np.pi), 1.0); off = np.convolve(off, np.ones(15) / 15, "same")
    best = (1e9, 0, 0); n = len(P)
    for L in range(lo, min(hi, n - 4) + 1):
        d = np.sqrt(((F[2:n - L - 2] - F[2 + L:n - 2]) ** 2).mean(1)) * 10
        if straight: d = d + np.abs(f[2 + L:n - 2] - f[2:n - L - 2]) * 1.2
        d = d + np.abs(sp[2:n - L - 2] - sp[2 + L:n - 2]) * .3 + np.maximum(0, usual * .85 - np.minimum(sp[2:n - L - 2], sp[2 + L:n - 2])) * 1.5
        m = np.convolve(busy, np.ones(L) / L, "valid")[2:n - L - 2]; d = d + (m / full * .8 if calm else np.maximum(0, .9 - m / full) * 3); d = d + np.maximum(0, off[2 + L // 2:n - L - 2 + L // 2] - .25) * 1.5
        if len(d) and d.min() < best[0]: best = (float(d.min()), int(d.argmin()) + 2, L)
    return best
def close(P, turn=False, climb=False):                                # the last frame becomes the first one again
    n = len(P) - 1; f = P.facing(); t = np.arange(n + 1) / n; yaw = f[-1] - f[0] if turn else 0.0
    if not turn:                                         # walk it straight
        drift = f[-1] - f[0]; Pn = Pose(P.hip.copy(), P.turn.copy(), dict(P.info)); h = P.hip.copy(); g = np.gradient(h, axis=0); q = yturn(-drift * t); g = q.apply(g); Pn.hip = np.concatenate([[h[0]], h[0] + np.cumsum((g[1:] + g[:-1]) / 2, 0)])
        for i in range(K.N): Pn.put(i, q * P.q(i))
        P = Pn
    back = R.from_euler("y", yaw)
    for i in range(K.N):
        q = P.q(i); d = (back * q[0] * q[-1].inv()).as_rotvec(); P.put(i, R.from_rotvec(d * t[:, None]) * q)
    if not climb: P.hip[:, 1] += (P.hip[0, 1] - P.hip[-1, 1]) * t
    return P, yaw
def tiled(P, yaw, m=3, climb=False):
    n = len(P) - 1; hips, turns = [], []; d = P.hip[-1] - P.hip[0]; d[1] *= climb; at = np.zeros(3); a = 0.0; o = P.hip[0] * [1, 0, 1]
    for k in range(m):
        q = R.from_euler("y", a); hips.append(q.apply(P.hip[:n] - o) + at); turns.append(np.stack([(q * P.q(i)[:n]).as_quat() for i in range(K.N)], 1)); at = at + q.apply(d); a += yaw
    q = R.from_euler("y", a); hips.append((q.apply(P.hip[:1] - o) + at)); turns.append(np.stack([(q * P.q(i)[:1]).as_quat() for i in range(K.N)], 1))
    return Pose(np.concatenate(hips), np.concatenate(turns), dict(P.info))
def twin(P):                                             # a loop whose last frame is its first once more would stand still for a frame
    d = lambda i, j: float(np.degrees((P.q("thigh_l")[i].inv() * P.q("thigh_l")[j]).magnitude() + (P.q("thigh_r")[i].inv() * P.q("thigh_r")[j]).magnitude() + (P.q("upperarm_r")[i].inv() * P.q("upperarm_r")[j]).magnitude())); n = len(P) - 1; return d(0, n) < .35 * d(0, 1) + .05
def walk_on(P, go, pace=None):                                      # captured on the spot: the standing foot tells how fast it goes
    J = P.joints(); n = len(P); v = []
    for s in ("_l", "_r"):
        b = J[:, I["ball" + s]]; vel = np.gradient(b, axis=0) * 30; low = b[:, 1] < b[:, 1].min() + .035; v.append(vel[low])
    v = -np.median(np.concatenate(v), 0) if v else np.zeros(3); a = GO.get(go, 0.0); way = np.array([np.sin(a), 0, np.cos(a)]); sp = float(pace) if pace else max(0, v @ way)
    P = Pose(P.hip.copy(), P.turn.copy(), dict(P.info)); P.hip += way * sp * np.arange(n)[:, None] / 30 / K.LEG; return P
def posture(P, k):
    J = P.joints()[k]; up = P.q("spine_03")[k].apply([0, 1, 0])[1]; hip = J[0, 1]; low = min(J[I["ball_l"], 1], J[I["ball_r"], 1]); hands = max(J[I["hand_l"], 1], J[I["hand_r"], 1])
    if low > .22: return "hang" if hands > J[I["Head"], 1] + .15 and hands > 1.9 else "air"
    if hip < .38 and up < .55: f = P.q("spine_03")[k].apply([0, 0, 1])[1]; return "back" if f > .5 else "face" if f < -.5 else "side"
    if up < -.2: return "upside"
    if hip < .30: return "floor"
    if hip < .62: return "low"
    return "stand"
def told(m):                                             # a movement from author.py; it stands where it was told to
    import importlib
    o = m["o"]; mod, fn = m["src"][2:].split("."); A = getattr(importlib.import_module(mod), fn)(); P = A.pose(); C.bound(P)
    if "mirror" in o: P = P.mirrored()
    if "rev" in o: P = Pose(P.hip[::-1].copy(), P.turn[::-1].copy())
    if "loop" in o: P, _ = close(P)
    h = getattr(A, "hits", None)
    if h: o.setdefault("hit", str(round(h[0][0] * 30))); m["live"] = [round(h[0][1] * 30), round(h[0][2] * 30)]
    if len(getattr(A, "cuts", ())) > 1: m["cuts"] = [[round(b * 30), round(c * 30)] for _, b, c in A.cuts]      # more than one blow in it
    if A.tilt: m["tilt"] = [[round(t * 30), d] for t, d in A.tilt]
    at = P.hip[0] * [1, 0, 1]; m["place"] = [round(float(v) * K.LEG, 3) for v in at[[0, 2]]]; return P, C.stands(P), {k: v for k, v in A.miss.items() if v[0] > .10}
def make(m):
    o = m["o"]
    if m["src"].startswith("a:"): Q, on, far = told(m); return finish(m, Q, on, {}, "loop" in o, 0.0, 0, False, "")
    src, _, rg = m["src"].partition("@"); P = K.take(src)
    a, b = [int(x) for x in rg.split("-")] if rg else (0, len(P) - 1); b = min(b, len(P) - 1); looped = "loop" in o; ual = src.startswith("u:"); info = {}
    if "mirror" in o: P = P.mirrored()
    if "smooth" in o: P = P.smooth(float(o["smooth"]))
    limb = o.get("limb", ""); go = o.get("go", ""); pin = o.get("pin", "1") != "0"; level = o.get("level", "1") != "0"; turn = o.get("yaw") == "turn"
    if looped:
        if ual: P = P.cut(a, b) if rg else P; P = P.cut(0, len(P) - 2) if twin(P) else P; Q = walk_on(P, go, o.get("pace")) if go else P; yaw = 0.0; seam = 0.0; Q, yaw = close(Q, turn)
        else:
            lo, hi = [int(x) for x in o["loop"].split("-")] if "-" in o["loop"] else (18, 44); P = P.cut(a, b); seam, i, L = find_loop(P, lo, hi, not turn, go, "calm" in o); info["from"] = [src, a + i, a + i + L]; Q, yaw = close(P.cut(i, i + L), turn, "climb" in o)
        n = len(Q) - 1; T = C.clean(tiled(Q, yaw, climb="climb" in o), level=level, pin=pin)
        on = {s: [[max(0, x - n), min(n, y - n)] for x, y in v if y > n and x < 2 * n] for s, v in T.info["on"].items()}; Q = T.cut(n, 2 * n); info["seam"] = round(seam, 2)
        # looks and goes where the table says
        if go in GO and np.linalg.norm((Q.hip[-1] - Q.hip[0])[[0, 2]]) > .05: d = Q.hip[-1] - Q.hip[0]; ang = GO[go] - np.arctan2(d[0], d[2])
        else: f = Q.facing(); ang = -np.arctan2(np.sin(f).mean(), np.cos(f).mean()) if not turn else -f[0]
        ang += np.radians(float(o.get("face", 0))); Q = Q.turned(ang, (Q.hip[0, 0], Q.hip[0, 2])); m["ang"] = float(ang)
    else:
        pad = 6; x, y = max(0, a - pad), min(len(P) - 1, b + pad); W = P.cut(x, y)
        if ual and go: W = walk_on(W, go, o.get("pace"))
        Q = C.clean(W, level=level, pin=pin); on = {s: [[max(0, p - (a - x)), min(b - a, q - (a - x))] for p, q in v if q > a - x and p < b - x] for s, v in Q.info["on"].items()}; Q = Q.cut(a - x, b - x)
        f = Q.facing(); ang = -np.arctan2(np.sin(f[:5]).mean(), np.cos(f[:5]).mean())
        if "hit" in o and limb and o.get("aim", "1") != "0" and "at" not in o: h = int(o["hit"]) - a; J = Q.joints(); d = J[h, I[limb]] - J[0, 0]; ang = -np.arctan2(d[0], d[2])
        elif go in GO: d = Q.hip[-1] - Q.hip[0]; ang = GO[go] - np.arctan2(d[0], d[2])
        ang += np.radians(float(o.get("face", 0))); Q = Q.turned(ang, (Q.hip[0, 0], Q.hip[0, 2])); m["ang"] = float(ang)
    if "arm" in o: import author; keep = Q.info; Q = author.rearm(Q, "l" if o["arm"] == "left" else "r"); Q.info = keep
    if "lift" in o: Q.hip[:, 1] += float(o["lift"]) / K.LEG
    return finish(m, Q, on, info, looped, yaw if looped else 0.0, a, ual and not rg, limb, turn)
def finish(m, Q, on, info, looped, yaw, a, whole, limb, turn=False):
    o = m["o"]; limb = o.get("limb", ""); n = len(Q) - 1; was = [float(Q.hip[0, 0]), float(Q.hip[0, 2]), m.get("ang", 0.0)]; Q = Q.moved(-Q.hip[0] * [1, 0, 1]).steady(); f = Q.facing()
    # The path of the whole body, apart from how it sways over it.
    if looped: d = Q.hip[n] - Q.hip[0]; t = np.arange(n + 1) / n; root = np.stack([d[0] * t, d[2] * t, (yaw if turn else 0) * t], 1); off = (Q.hip - np.stack([root[:, 0], 0 * t, root[:, 1]], 1)).mean(0); root[:, 0] += 0; Q.hip -= [off[0], 0, off[2]]
    else: s = soft(Q.hip, 3, axis=0, mode="nearest"); w = np.clip(np.minimum(np.arange(n + 1), np.arange(n, -1, -1)) / 5, 0, 1)[:, None]; s = Q.hip * (1 - w) + s * w; root = np.stack([s[:, 0], s[:, 2], soft(f - f[0], 3, mode="nearest") if turn else 0 * f], 1)
    if turn and looped: root[:, :2] = np.stack([Q.hip[:, 0], Q.hip[:, 2]], 1)
    J = Q.joints(); sp = np.linalg.norm(np.gradient(Q.hip[:, [0, 2]], axis=0), axis=1) * 30 * K.LEG if n > 1 else np.zeros(n + 1); bad = {k: v for k, v in C.broken(Q).items() if v > 6}
    e = {"n": n + 1, "tags": m["tags"], "loop": looped, "sec": round(n / 30, 3), "go": [round(float((Q.hip[n] - Q.hip[0])[i]) * K.LEG, 3) for i in (0, 2)], "yaw": round(float(root[n, 2]), 3), "on": {s[1]: v for s, v in on.items()}, "start": posture(Q, 0), "end": posture(Q, n), "low": round(float(J[:, 0, 1].min()), 2), "high": round(float(J[:, 0, 1].max()), 2), "in": round(float(sp[:3].mean()), 2), "out": round(float(sp[-3:].mean()), 2), "src": m["src"], "slide": round(C.slide(Q, {s: v for s, v in on.items()}), 2)}
    if "with" in o and "ang" in m: e["was"] = was
    for k in ("place", "live", "tilt", "cuts"):
        if k in m: e[k] = m[k]
    if looped: e["speed"] = round(float(np.hypot(*e["go"])) / (n / 30), 2); e["seam"] = info.get("seam", 0)
    for k in ("start", "end"):
        if k in o: e[k] = o[k]
    if "bridge" in o: e["bridge"] = True
    if "climb" in o: e["rise"] = round(float(Q.hip[n, 1] - Q.hip[0, 1]) * K.LEG, 3)
    if "from" in info: e["from"] = info["from"]
    if bad: e["bad"] = bad
    if limb: e["limb"] = limb
    for k in ("hit", "hit2", "hit3", "hold", "let"):
        if k in o: e[k] = int(o[k]) - (0 if whole else a)
    if "hit" in e and limb:                              # when the blow becomes one and when it stops being one
        lb = [limb]; tip = J[:, I[limb]] - J[:, 0]; v = np.linalg.norm(np.gradient(tip, axis=0), axis=1) * 30; h = min(e["hit"], n); top = v[max(0, h - 8):h + 2].max(); i = h
        while i > 0 and v[i - 1] > top * .45: i -= 1
        j = h
        while j < n and j < h + 4 and v[j + 1] > top * .5: j += 1
        if o.get("prop") not in (None, "shield", "ball"): i = min(i, h - 3); j = max(j, h + 2)      # an edge cuts on its way in
        e["live"] = m["live"] if m["src"].startswith("a:vary") and "live" in m else [int(max(i, 0)), int(max(j, h + 1))]; e["reach"] = round(float(np.hypot(J[h, I[limb], 0] - J[0, 0, 0], J[h, I[limb], 2] - J[0, 0, 2])), 2); e["height"] = round(float(J[h, I[limb], 1]), 2); e["power"] = round(float(top), 1)
    for k in ("with", "hands", "prop", "note", "gap", "carry"):
        if k in o: e[k] = o[k].replace("_", " ") if k == "note" else o[k]
    return m["name"], m["family"], e, Q, root
def local(t, back=False):                                # turns as seen from the bone above; that is what blends well
    out = np.empty_like(t)
    for i in range(K.N):
        p = K.PARENT[i]
        if p < 0: out[:, i] = t[:, i]
        else: out[:, i] = (R.from_quat(out[:, p]) * R.from_quat(t[:, i])).as_quat() if back else (R.from_quat(t[:, p]).inv() * R.from_quat(t[:, i])).as_quat()
    return out
def pack(Q, root):                                       # hip and path in 1/3000 leg lengths, turns as three numbers
    t = local(Q.turn); t = t / np.linalg.norm(Q.turn, axis=-1, keepdims=True); t = t * np.where(t[..., 3:] < 0, -1, 1); r = np.concatenate([np.round(Q.hip * 3000), np.round(root * [3000, 3000, 5000]), np.round(t[..., :3] * 32767).reshape(len(t), -1)], 1); return np.clip(r, -32767, 32767).astype("<i2")
def unpack(r):
    r = r.astype(float); v = r[:, 6:].reshape(len(r), K.N, 3) / 32767; w = np.sqrt(np.maximum(0, 1 - (v ** 2).sum(-1, keepdims=True))); return Pose(r[:, :3] / 3000, local(np.concatenate([v, w], -1), True)), r[:, 3:6] / [3000, 3000, 5000]
def load(path):
    a, b = open(path).read().split("\n")[:2]; h = json.loads(a); W = h["width"]; d = np.frombuffer(zlib.decompress(base64.b64decode(b)), "<i2").reshape(-1, W); out = {}
    for k, e in h["clips"].items(): out[k] = (e, *unpack(np.cumsum(d[e["at"]:e["at"] + e["n"]].astype(np.int32), 0).astype(np.int16)))
    return out
def work(m):
    try: return make(m)
    except Exception as x: return m["name"], m["family"], {"error": f"{type(x).__name__}: {x}"}, None, None
def feet(Q, root):                                       # where the feet are under the body, 2 cm a step: to join clips on the right foot
    J = Q.joints(); q = yturn(-root[:, 2]); o = np.stack([root[:, 0], 0 * root[:, 0], root[:, 1]], 1) * K.LEG; f = np.stack([q.apply(J[:, I[b]] - o)[:, k] for b in ("foot_l", "foot_r") for k in (0, 1, 2)], 1); return base64.b64encode(np.clip(np.round(f / .02), -127, 127).astype(np.int8).tobytes()).decode()
def write(out, fam, rows):
    at = 0; clips = {}; data = []
    for name, _, e, Q, root in rows:
        e["feet"] = feet(Q, root); r = pack(Q, root); d = np.diff(r.astype(np.int32), axis=0, prepend=np.zeros((1, r.shape[1]), np.int32)).astype("<i2"); clips[name] = {"at": at, **e}; at += len(r); data.append(d)
    head = {"format": 1, "family": fam, "fps": FPS, "bones": K.BONES, "width": 6 + 3 * K.N, "clips": clips}
    open(f"{out}/{fam}.txt", "w", newline="\n").write(json.dumps(head, separators=(",", ":")) + "\n" + base64.b64encode(zlib.compress(np.concatenate(data).tobytes(), 9)).decode() + "\n")
def leg_of(name):                                        # as this person was measured
    w, L = "", {}
    for l in open(f"{K.CMU}/{name}.bvh"):
        p = l.split()
        if p[0] == "MOTION": break
        if p[0] in ("ROOT", "JOINT"): w = p[1]
        elif p[0] == "OFFSET" and w: L[w] = float(np.linalg.norm([float(v) for v in p[1:]])); w = ""
    return (L["LeftLeg"] + L["LeftFoot"] + L["RightLeg"] + L["RightFoot"]) / 2
def together(rows):                                      # two people recorded at once: where the second stands, seen from the first
    E = {r[0]: r[2] for r in rows}
    for k, e in E.items():
        if "was" not in e or not k.endswith("_a"): continue
        f = E[e["with"]]; la, lb = (leg_of(x["src"].split("@")[0]) for x in (e, f)); d = (np.array(f["was"][:2]) * lb - np.array(e["was"][:2]) * la) * K.LEG * 2 / (la + lb); c, s = np.cos(e["was"][2]), np.sin(e["was"][2])
        e["place"] = [0, 0]; f["place"] = [round(float(d[0] * c + d[1] * s), 3), round(float(d[1] * c - d[0] * s), 3)]; f["face"] = round(float((e["was"][2] - f["was"][2] + np.pi) % (2 * np.pi) - np.pi), 3)
    for e in E.values(): e.pop("was", None)
if __name__ == "__main__":
    out = sys.argv[1]; os.makedirs(out, exist_ok=True); T = table(os.path.dirname(os.path.abspath(__file__)) + "/moves.txt"); only = sys.argv[2:]; t0 = time.time()
    T = [m for m in T if not only or m["family"] in only]; T.sort(key=lambda m: m["family"])
    with ProcessPoolExecutor(2) as ex: res = list(ex.map(work, T, chunksize=4))
    together([r for r in res if r[3] is not None])
    fails = [(r[0], r[2]["error"]) for r in res if r[3] is None]
    for fam in dict.fromkeys(m["family"] for m in T): rows = [r for r in res if r[1] == fam and r[3] is not None]; rows and write(out, fam, rows)
    for r in res:
        if r[3] is None: print("FAIL", r[0], r[2]["error"]); continue
        e = r[2]; w = [k for k, bad in (("slide %.2f" % e["slide"], e["slide"] > .25), ("seam %.2f" % e.get("seam", 0), e.get("seam", 0) > 1.6), ("joints %s" % e.get("bad"), "bad" in e)) if bad]
        if w: print("look", r[1], r[0], *w)
    print(len(res) - len(fails), "clips", sum(r[2]["n"] for r in res if r[3] is not None), "frames", "%.0fs" % (time.time() - t0))
