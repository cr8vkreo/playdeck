# Jersey and shorts: cut out of the body's own surface, let out, and draped by
# Blender's cloth solver so the folds are the folds of real cloth. Made once on
# one body; every player gets them fitted (fit.py).
import sys, numpy as np, bpy
import human as H
from scipy.spatial import cKDTree
import scipy.sparse as sp

def tris(quads):
    out = []
    for f in quads:
        i = [c[0] for c in f]
        out.append(i[:3])
        if len(i) == 4: out.append([i[0], i[2], i[3]])
    return np.array(out)
def normals(V, F):
    n = np.cross(V[F[:, 1]] - V[F[:, 0]], V[F[:, 2]] - V[F[:, 0]]); N = np.zeros_like(V)
    for k in range(3): np.add.at(N, F[:, k], n)
    return N / np.maximum(np.linalg.norm(N, axis=1, keepdims=True), 1e-12)
def used(V, F):
    u, inv = np.unique(F, return_inverse=True); return V[u], inv.reshape(F.shape), u
def split(V, F):          # every triangle in four
    e = np.sort(np.concatenate([F[:, [0, 1]], F[:, [1, 2]], F[:, [2, 0]]]), 1); u, inv = np.unique(e, axis=0, return_inverse=True); inv = inv.reshape(3, -1) + len(V)
    M = (V[u[:, 0]] + V[u[:, 1]]) / 2; a, b, c = inv
    return np.vstack([V, M]), np.vstack([np.stack([F[:, 0], a, c], 1), np.stack([a, F[:, 1], b], 1), np.stack([c, b, F[:, 2]], 1), np.stack([a, b, c], 1)])
def cut(V, F, g):         # keep what is above zero, with a clean edge
    V = list(map(tuple, V)); g = list(g); made = {}; out = []
    def mid(i, j):
        k = (min(i, j), max(i, j))
        if k not in made:
            t = np.clip(g[i] / (g[i] - g[j]), 0.02, 0.98); made[k] = len(V); V.append(tuple(np.array(V[i]) * (1 - t) + np.array(V[j]) * t)); g.append(0.0)
        return made[k]
    for f in F:
        s = [g[i] > 0 for i in f]; n = sum(s)
        if n == 3: out.append(list(f))
        elif n == 1:
            k = s.index(True); a, b, c = f[k], f[(k + 1) % 3], f[(k + 2) % 3]; out.append([a, mid(a, b), mid(a, c)])
        elif n == 2:
            k = s.index(False); a, b, c = f[k], f[(k + 1) % 3], f[(k + 2) % 3]; p, q = mid(a, b), mid(a, c); out += [[p, b, c], [p, c, q]]
    V, F, _ = used(np.array(V), np.array(out)); return V, F
def ring(n, F):           # neighbour averaging
    e = np.unique(np.sort(np.concatenate([F[:, [0, 1]], F[:, [1, 2]], F[:, [2, 0]]]), 1), axis=0)
    A = sp.coo_matrix((np.ones(len(e) * 2), (np.r_[e[:, 0], e[:, 1]], np.r_[e[:, 1], e[:, 0]])), (n, n)).tocsr(); return sp.diags(1 / np.maximum(np.asarray(A.sum(1)).ravel(), 1)) @ A
def even(V, F, size):     # one density all over: tiny triangles crumple under the solver
    import bmesh
    b = bmesh.new(); vs = [b.verts.new(p) for p in V]
    for f in F:
        try: b.faces.new([vs[i] for i in f])
        except ValueError: pass
    bmesh.ops.remove_doubles(b, verts=b.verts[:], dist=size); bmesh.ops.triangulate(b, faces=b.faces[:]); bmesh.ops.dissolve_degenerate(b, edges=b.edges[:], dist=1e-4)
    b.verts.ensure_lookup_table(); b.verts.index_update(); V = np.array([v.co[:] for v in b.verts]); F = np.array([[v.index for v in f.verts] for f in b.faces if len(f.verts) == 3]); b.free(); V, F, _ = used(V, F); return V, F
def relax(V, F, n):
    A = ring(len(V), F); e = np.unique(border(F)); W = V.copy()
    for _ in range(n): W = W * 0.4 + (A @ W) * 0.6; W[e] = V[e]
    return W
def border(F):
    e = np.sort(np.concatenate([F[:, [0, 1]], F[:, [1, 2]], F[:, [2, 0]]]), 1); u, c = np.unique(e, axis=0, return_counts=True); return u[c == 1]
smooth = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1))

def body(look):
    P = H.shape(look); F = tris(H.body_faces()); return P, F

def jersey(P, F):
    J = dict(zip(H.NAMES, H.joints(P))); sh = J["armL"]; nk = J["neck"]; crotch = J["thighL"][1] - 0.055
    V, G, _ = used(P, F)
    V, G = cut(V, G, V[:, 1] - (crotch - 0.045)); V, G = cut(V, G, 0.62 * sh[0] + 0.17 - np.abs(V[:, 0]))
    V = relax(V, G, 6); V, G = even(V, G, 0.017); V, G = split(V, G)
    x, y, z = np.abs(V[:, 0]), V[:, 1], V[:, 2]
    # arm holes: deep, as on a basketball shirt
    hole = ((x - (sh[0] + 0.020)) / 0.068) ** 2 + ((y - (sh[1] - 0.075)) / 0.155) ** 2 - 1
    hole = np.where((x > sh[0] + 0.02) & (y > sh[1] - 0.23), -1, hole)
    hole = np.where((x > sh[0] + 0.01) & (y > sh[1] - 0.05), -1, hole)
    front = z > J["neck"][2] - 0.005
    neck = (x / 0.088) ** 2 + ((y - (nk[1] + 0.01)) / np.where(front, 0.150, 0.062)) ** 2 - 1
    neck = np.where(y > nk[1] + 0.02, -1, neck)
    g = np.minimum(np.minimum(hole * 0.06, neck * 0.06), y - crotch)
    V, G = cut(V, G, g)
    # below the waist it hangs as one tube, past the hips
    y = V[:, 1].copy(); w = J["spine"][1] + 0.02; t = np.clip((w - y) / (w - crotch), 0, 1); c = np.array([0, J["hips"][2] + 0.055])
    hips = V[(y < w)][:, [0, 2]] - c
    a = np.linspace(-np.pi, np.pi, 73); d = np.stack([np.cos(a), np.sin(a)], 1); reach = (hips @ d.T).max(0)
    q = V[:, [0, 2]] - c; ang = np.arctan2(q[:, 1], q[:, 0]); R = np.linalg.norm(q, axis=1)
    # the widest outline of the hips, from its supporting lines
    r = np.array([min(reach[k] / max(np.cos(a[k] - b), 1e-3) for k in range(73) if np.cos(a[k] - b) > 0.2) for b in ang])
    s = smooth(0.0, 0.55, t); k = (R * (1 - s) + r * s) / np.maximum(R, 1e-6)
    V[:, [0, 2]] = c + q * k[:, None]; V[:, 1] = y - 0.085 * t
    return V, G, J

def shorts(P, F):
    J = dict(zip(H.NAMES, H.joints(P))); top = J["hips"][1] + 0.035; knee = J["shinL"][1]
    V, G, _ = used(P, F); V, G = cut(V, G, 0.36 - np.abs(V[:, 0])); V, G = cut(V, G, np.minimum(top + 0.03 - V[:, 1], V[:, 1] - knee)); V = relax(V, G, 5); V, G = even(V, G, 0.02); V, G = split(V, G)
    V, G = cut(V, G, np.minimum(top - V[:, 1], V[:, 1] - (knee + 0.055)))
    return V, G, J

def drape(P, F, V, G, pin, name, frames=70, tension=12.0, bend=0.35):
    bpy.ops.wm.read_factory_settings(use_empty=True); sc = bpy.context.scene
    def obj(n, V, F):
        m = bpy.data.meshes.new(n); m.from_pydata([(a, -c, b) for a, b, c in V], [], [list(map(int, f)) for f in F]); m.update(); o = bpy.data.objects.new(n, m); sc.collection.objects.link(o); return o
    U, K, _ = used(P, F); b = obj("body", U, K); c = b.modifiers.new("c", "COLLISION"); b.collision.thickness_outer = 0.006; b.collision.cloth_friction = 6
    o = obj(name, V, G)
    g = o.vertex_groups.new(name="pin")
    for i, w in enumerate(pin):
        if w > 0: g.add([i], float(w), "REPLACE")
    m = o.modifiers.new("cloth", "CLOTH"); s = m.settings; s.quality = 7; s.mass = 0.18; s.tension_stiffness = s.compression_stiffness = tension; s.shear_stiffness = 4; s.bending_stiffness = bend; s.vertex_group_mass = "pin"; s.pin_stiffness = 1.0; s.air_damping = 1.5
    m.collision_settings.collision_quality = 4; m.collision_settings.distance_min = 0.004; m.collision_settings.use_self_collision = True; m.collision_settings.self_distance_min = 0.003
    m.point_cache.frame_end = frames; sc.frame_end = frames
    for f in range(1, frames + 1): sc.frame_set(f)
    e = o.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh(); A = np.zeros(len(e.vertices) * 3); e.vertices.foreach_get("co", A); A = A.reshape(-1, 3)
    return np.stack([A[:, 0], A[:, 2], -A[:, 1]], 1)

def let_out(P, F, V, G, by):
    A = ring(len(V), G); N = normals(V, G); edge = np.unique(border(G)); W = V.copy()
    for _ in range(14): W = W * 0.5 + (A @ W) * 0.5 if _ % 1 == 0 else W; W[edge] = W[edge] * 0.4 + V[edge] * 0.6
    N = normals(W, G)
    for _ in range(6): N = A @ N
    N /= np.linalg.norm(N, axis=1, keepdims=True)
    W = W + N * by[:, None]
    # never inside the body
    U, K, _ = used(P, F); BN = normals(U, K); t = cKDTree(U)
    for _ in range(3):
        d, i = t.query(W); depth = ((W - U[i]) * BN[i]).sum(1); W += BN[i] * np.maximum(0.008 - depth, 0)[:, None]
    return W

if __name__ == "__main__":
    out = sys.argv[1]
    look = {"eth": {"african": 1}, "muscle": 0.80, "weight": 0.45, "height": 0.7, "tall": 1.98}
    P, F = body(look); stuff = {}
    V, G, J = shorts(P, F); y = V[:, 1]; hi = y.max(); lo = y.min(); hem = J["thighL"][1] - 0.14
    W = let_out(P, F, V, G, 0.007 + 0.050 * smooth(hem + 0.05, lo + 0.10, y)); pin = np.where(y > hi - 0.05, 1.0, 0)
    S = drape(P, F, W, G, pin, "shorts"); stuff.update(sV=S, sF=G, sR=V); print("shorts", len(S), len(G))
    P2 = np.vstack([P, S]); F2 = np.vstack([F, G + len(P)])
    V, G, J = jersey(P, F); y = V[:, 1]; top = J["armL"][1]
    W = let_out(P2, F2, V, G, 0.008 + 0.034 * smooth(top - 0.10, top - 0.42, y)); pin = np.where(y > top - 0.035, 1.0, 0)
    D = drape(P2, F2, W, G, pin, "jersey"); stuff.update(jV=D, jF=G, jR=V); print("jersey", len(D), len(G))
    np.savez(out, **stuff, P=P, F=F)
