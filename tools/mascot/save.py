# Packs Knox or one of the crew for a game: joints, points, colours with their shade, bones.   save.py IN.npz OUT.txt HOW_FINE
import sys, os, json, zlib, base64, numpy as np, bpy
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import knox as K
from solid import thin_out
from mathutils.bvhtree import BVHTree
from mathutils import Vector
from scipy.spatial import cKDTree
d = dict(np.load(sys.argv[1], allow_pickle=True)); part = sys.argv[4] if len(sys.argv) > 4 else ""; d = {k[len(part):]: v for k, v in d.items() if k.startswith(part)}; rig = d.pop("_rig", None); info = {"iris": ["8f4d03", "ffb813"], "lid": "d19f6c", "lash": "15121c", "size": 1.0}
if rig is not None: rig = rig.item(); K.NAMES[:] = rig["names"]; K.J.clear(); K.J.update({k: (p, np.array(a)) for k, (p, a) in rig["J"].items()}); info.update({k: list(v) if isinstance(v, tuple) else v for k, v in rig["info"].items()})
if part: K.NAMES[:] = ["all"]; K.J.clear(); K.J["all"] = (None, np.zeros(3))
fine = float(sys.argv[3]); rnd = np.random.default_rng(4); made = []
def eye(v, c, r, R): q = ((v - c) @ R) / r; return np.stack([q[:, 0] * .5 + .5, q[:, 1] * .5 + .5, (q[:, 2] > -.05) * 1.0], 1)
for n, m in d.items():
    m = m.item(); want = max(24, int(m["tris"] * fine * (1.5 if n.startswith("eye_") else 1))); v, f = thin_out(m["v"], m["f"], want) if want < len(m["f"]) else (m["v"], m["f"]); v = np.asarray(v, float); f = np.asarray(f); near, i = cKDTree(m["v"]).query(v, k=3); w = 1 / (near + 1e-5); w /= w.sum(1, keepdims=True)
    pick = lambda a: (a[i] * w[:, :, None]).sum(1); nn = pick(m["n"]); nn /= np.maximum(np.linalg.norm(nn, axis=1, keepdims=True), 1e-9); made.append((n, "quiff" if n == "quiff" and rig is None else m["kind"], v, f, nn, eye(v, *m["eye"]) if m["kind"] == "eyes" else pick(m["c"]), pick(m["w"])))
VV = np.concatenate([m[2] for m in made]); a = np.cumsum([0] + [len(m[2]) for m in made]); FF = np.concatenate([m[3] + k for m, k in zip(made, a)]); tree = BVHTree.FromPolygons([Vector(p) for p in VV], [tuple(map(int, f)) for f in FF]); D = rnd.normal(size=(36, 3)); D /= np.linalg.norm(D, axis=1, keepdims=True); blob = []; pos = 0; parts = []; groups = {}
def put(x): global pos; b = np.ascontiguousarray(x).tobytes(); r = [pos, int(x.size)]; blob.append(b); pos += len(b); return r
for n, kind, v, f, nn, c, w in made:
    ao = 1 - .85 * np.array([sum(tree.ray_cast(Vector(p + q * .006), Vector(e if e @ q > 0 else -e), .16)[0] is not None for e in D) / len(D) for p, q in zip(v, nn)]); groups.setdefault(kind, []).append((v, nn, np.column_stack([np.clip(c, 0, 1), ao]), w, f))
for kind, L in groups.items():
    v, nn, c, w = (np.concatenate([x[i] for x in L]) for i in range(4)); k = np.cumsum([0] + [len(x[0]) for x in L]); F = np.concatenate([x[4] + q for x, q in zip(L, k)])[:, ::-1]; w = np.pad(w, ((0, 0), (0, max(0, 4 - w.shape[1])))); o = np.argsort(-w, 1)[:, :4]; ww = np.take_along_axis(w, o, 1); ww /= ww.sum(1, keepdims=True); lo, hi = v.min(0), v.max(0); assert len(v) < 65536
    parts.append({"kind": kind, "n": len(v), "lo": lo.round(5).tolist(), "hi": hi.round(5).tolist(), "p": put(np.round((v - lo) / (hi - lo) * 65535).astype(np.uint16)), "nn": put(np.round(nn * 127).astype(np.int8)), "c": put(np.round(c * 255).astype(np.uint8)), "b": put(o.astype(np.uint8)), "w": put(np.round(ww * 65535).astype(np.uint16)), "f": put(F.astype(np.uint16).ravel())})
data = b"".join(blob); head = {"info": info, "bones": [[k, K.NAMES.index(K.J[k][0]) if K.J[k][0] else -1] for k in K.NAMES], "joints": [K.J[k][1].round(5).tolist() for k in K.NAMES], "parts": parts}
open(sys.argv[2], "w").write(json.dumps(head, separators=(",", ":")) + "\n" + str(len(data)) + "\n" + base64.b64encode(zlib.compress(data, 9)).decode() + "\n"); print(sum(p["f"][1] for p in parts) // 3, "triangles", os.path.getsize(sys.argv[2]) // 1024, "KB", {p["kind"]: p["f"][1] // 3 for p in parts})
