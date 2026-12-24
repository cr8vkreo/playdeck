# The weapons as other people hold them: every part joined and thinned out.   afar.py GUNS_DIR OUT
import sys, os, json, base64, zlib, numpy as np, bpy
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)) + "/../redline")
import shapes as S
def load(path):
    head, size, blob = open(path).read().split("\n")[:3]; head = json.loads(head); b = zlib.decompress(base64.b64decode(blob)); out = []; at = 0
    for k, p in head["parts"].items():
        if k == "glass": continue
        n = p["n"]; lo, hi = np.array(p["lo"]), np.array(p["hi"]); a = np.frombuffer(b, "<u2", n * 3, p["p"][0]).reshape(-1, 3) / 65535 * (hi - lo) + lo + np.array(p["at"]); c = np.frombuffer(b, "u1", n * 4, p["c"][0]).reshape(-1, 4) / 255; f = np.frombuffer(b, "<u2", p["f"][1], p["f"][0]).reshape(-1, 3); out.append((a, c, f + at)); at += n
    return head, *(np.concatenate([o[i] for o in out]) for i in range(3))
def thin(V, C, F, want):
    me = bpy.data.meshes.new("g"); me.from_pydata(V.tolist(), [], F.tolist()); o = bpy.data.objects.new("g", me); bpy.context.collection.objects.link(o); w = o.modifiers.new("w", "WELD"); w.merge_threshold = 0.0008; d = o.modifiers.new("d", "DECIMATE"); d.ratio = min(1, want / len(F)); e = o.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh(); e.calc_loop_triangles(); v = np.array([q.co[:] for q in e.vertices]); f = np.array([t.vertices[:] for t in e.loop_triangles]); bpy.data.objects.remove(o)
    from scipy.spatial import cKDTree
    _, i = cKDTree(V).query(v[f].mean(1)); return v, f, C[i]
out = {}; info = {"name": "afar"}
for g, want in (("rifle", 2600), ("smg", 2200), ("shotgun", 2200), ("sniper", 2400), ("pistol", 1100)):
    head, V, C, F = load(sys.argv[1] + "/" + g + ".txt"); v, f, c = thin(V, C, F, want); P, N, K, Q = S.dress(v, f[:, ::-1], c, 50.0, False); out[g] = (P, N, K, Q[:, ::-1]); info[g] = head["points"]; print(g, len(F), "->", len(Q), V.min(0).round(3), V.max(0).round(3))
S.save(sys.argv[2] + "/afar.txt", out, info); p = sys.argv[2] + "/afar.txt"; h, r = open(p).read().split("\n", 1); h = json.loads(h); h["points"] = {}; [q.update(at=[0, 0, 0]) for q in h["parts"].values()]; open(p, "w").write(json.dumps(h, separators=(",", ":")) + "\n" + r)
