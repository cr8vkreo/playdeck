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
def thin(V, C, F, want):          # every loose part on its own, so that no barrel or grip is eaten to feed a screw; a part must keep its size
    from scipy.spatial import cKDTree
    from scipy.sparse import coo_matrix
    from scipy.sparse.csgraph import connected_components
    _, w = np.unique(np.round(V / .0004), axis=0, return_inverse=True); w = w.ravel(); W = w[F]; n = w.max() + 1; e = np.concatenate([W[:, [0, 1]], W[:, [1, 2]]]); _, part = connected_components(coo_matrix((np.ones(len(e)), (e[:, 0], e[:, 1])), (n, n)), directed=False); lab = part[W[:, 0]]
    area = np.linalg.norm(np.cross(V[F[:, 1]] - V[F[:, 0]], V[F[:, 2]] - V[F[:, 0]]), axis=1) / 2; todo = []
    for k in np.unique(lab):
        f = F[lab == k]; q = V[np.unique(f)]; size = np.ptp(q, axis=0)
        if np.sort(size)[1] < .004 or np.linalg.norm(size) < .014: continue          # a pin or a screw: nobody sees it across a street
        todo.append((area[lab == k].sum(), f, size))
    total = sum(np.sqrt(t[0]) for t in todo); vo, fo, co, at = [], [], [], 0
    for ar, f, size in todo:
        ids, g = np.unique(f, return_inverse=True); g = g.reshape(-1, 3); goal = max(16, want * np.sqrt(ar) / total); ratio = min(1, goal / len(f))
        while True:
            me = bpy.data.meshes.new("g"); me.from_pydata(V[ids].tolist(), [], g.tolist()); o = bpy.data.objects.new("g", me); bpy.context.collection.objects.link(o); m = o.modifiers.new("w", "WELD"); m.merge_threshold = .0004; d = o.modifiers.new("d", "DECIMATE"); d.ratio = ratio; ev = o.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh(); ev.calc_loop_triangles(); v = np.array([q.co[:] for q in ev.vertices]).reshape(-1, 3); t = np.array([q.vertices[:] for q in ev.loop_triangles]).reshape(-1, 3); bpy.data.objects.remove(o)
            now = np.linalg.norm(np.cross(v[t[:, 1]] - v[t[:, 0]], v[t[:, 2]] - v[t[:, 0]]), axis=1).sum() / 2 if len(t) else 0
            if ratio >= 1 or (len(t) and np.all(np.ptp(v[np.unique(t)], axis=0) > size * .90 - .0015) and now > ar * .78): break
            ratio = min(1, ratio * 1.6)
        _, i = cKDTree(V).query(v[t].mean(1)); vo.append(v); fo.append(t + at); co.append(C[i]); at += len(v)
    return np.concatenate(vo), np.concatenate(fo), np.concatenate(co)
out = {}; info = {"name": "afar"}
for g, want in (("rifle", 2600), ("smg", 2200), ("shotgun", 2200), ("sniper", 2400), ("pistol", 1100)):
    head, V, C, F = load(sys.argv[1] + "/" + g + ".txt"); v, f, c = thin(V, C, F, want); P, N, K, Q = S.dress(v, f[:, ::-1], c, 50.0, False); out[g] = (P, N, K, Q[:, ::-1]); info[g] = head["points"]; print(g, len(F), "->", len(Q), V.min(0).round(3), V.max(0).round(3))
S.save(sys.argv[2] + "/afar.txt", out, info); p = sys.argv[2] + "/afar.txt"; h, r = open(p).read().split("\n", 1); h = json.loads(h); h["points"] = {}; [q.update(at=[0, 0, 0]) for q in h["parts"].values()]; open(p, "w").write(json.dumps(h, separators=(",", ":")) + "\n" + r)
