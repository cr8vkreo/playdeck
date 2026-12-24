# Hard surface modelling with Blender's modifiers. Millimetres; x right, y up, z back (the muzzle points to -z).
import bpy, bmesh, math, json, zlib, base64, numpy as np
from mathutils import Vector, Matrix
from mathutils.bvhtree import BVHTree
STEEL, POLY, TAN, BARE, BRASS, RUBBER, MARK, GLASS, WOOD, RED, COPPER, DOT = range(12)
for o in list(bpy.data.objects): bpy.data.objects.remove(o)
MA = [bpy.data.materials.new(n) for n in ("face", "edge")]

class Gun:
    def __init__(s, name): s.name = name; s.parts = {}; s.pivot = {}; s.points = {}
    def add(s, part, mesh, mat, soft=48.0): s.parts.setdefault(part, []).append(finish(mesh, mat, soft))

def new(bm):
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces); m = bpy.data.meshes.new("m"); bm.to_mesh(m); bm.free(); o = bpy.data.objects.new("o", m); bpy.context.collection.objects.link(o)
    for q in MA: m.materials.append(q)
    return o
def loft(rings, cap=True, closed=False):
    bm = bmesh.new(); R = [[bm.verts.new(p) for p in r] for r in rings]; n = len(R[0])
    for a, b in zip(R, R[1:] + (R[:1] if closed else [])):
        if a is R[-1] and not closed: break
        for i in range(n): 
            q = [a[i], a[(i + 1) % n], b[(i + 1) % n], b[i]]
            bm.faces.new(q)
    if cap and not closed: bm.faces.new(R[0]); bm.faces.new(R[-1])
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=0.001); bmesh.ops.dissolve_degenerate(bm, edges=bm.edges, dist=0.001)
    return new(bm)
# side view (z, y) pulled from x0 to x1
def plate(pts, x0, x1): return loft([[(x0, y, z) for z, y in pts], [(x1, y, z) for z, y in pts]])
# front view (x, y) pulled from z0 to z1
def bar(pts, z0, z1): return loft([[(x, y, z0) for x, y in pts], [(x, y, z1) for x, y in pts]])
def mirror(half): return half + [(-x, y) for x, y in reversed(half) if abs(x) > 1e-6]
def box(x0, x1, y0, y1, z0, z1): return plate([(z0, y0), (z1, y0), (z1, y1), (z0, y1)], x0, x1)
def rrect(w, h, r, k=4):
    r = min(r, w / 2 - 0.01, h / 2 - 0.01); out = []
    for cx, cy, a in ((w / 2 - r, h / 2 - r, 0), (-w / 2 + r, h / 2 - r, 90), (-w / 2 + r, -h / 2 + r, 180), (w / 2 - r, -h / 2 + r, 270)):
        for i in range(k + 1): t = math.radians(a + 90 * i / k); out.append((cx + r * math.cos(t), cy + r * math.sin(t)))
    return out
# rounded sections along a path in the side view: (z, y, width, depth, corner), each square to the path
def sweep(sec, k=4, turn=None):
    P = [Vector((0, s[1], s[0])) for s in sec]; rings = []
    for i, s in enumerate(sec):
        d = (P[min(i + 1, len(P) - 1)] - P[max(i - 1, 0)]).normalized() if turn is None else turn
        u = Vector((0, d.z, -d.y)); rings.append([tuple(P[i] + Vector((a, 0, 0)) + u * b) for a, b in rrect(s[2], s[3], s[4], k)])
    return loft(rings)
# (z, r) turned about an axis along z, or along x with axis="x", y with axis="y"
def lathe(prof, at=(0, 0), seg=28, axis="z", hole=0.0):
    rings = []
    def put(t, r, a):
        c, s_ = r * math.cos(a), r * math.sin(a)
        return (at[0] + c, at[1] + s_, t) if axis == "z" else (t, at[0] + c, at[1] + s_) if axis == "x" else (at[0] + c, t, at[1] + s_)
    for t, r in prof: rings.append([put(t, max(r, 0.01), 2 * math.pi * i / seg) for i in range(seg)])
    if hole:
        for t, r in reversed(prof[:1] + prof[-1:]): rings.append([put(t, hole, 2 * math.pi * i / seg) for i in range(seg)])
        return loft(rings, closed=True)
    return loft(rings)
def ring(center, R, r, seg=32, k=10, axis="z", sy=1.0):
    out = []
    for i in range(seg):
        a = 2 * math.pi * i / seg; u = Vector((math.cos(a), math.sin(a) * sy, 0)); out.append([tuple(Vector(center) + u * (R + r * math.cos(2 * math.pi * j / k)) + Vector((0, 0, r * math.sin(2 * math.pi * j / k)))) for j in range(k)])
    return loft(out, closed=True)
def join(objs):
    objs = list(objs); bm = bmesh.new()
    for o in objs: bm.from_mesh(o.data); bpy.data.objects.remove(o)
    return new(bm)
def move(o, m): o.data.transform(m); return o
def turned(o, deg, axis, at=(0, 0, 0)): return move(o, Matrix.Translation(at) @ Matrix.Rotation(math.radians(deg), 4, axis) @ Matrix.Translation(-Vector(at)))
def shifted(o, x=0, y=0, z=0): return move(o, Matrix.Translation((x, y, z)))
def copy(o): q = bpy.data.objects.new("o", o.data.copy()); bpy.context.collection.objects.link(q); return q
def cut(o, *tools, mode="DIFFERENCE"):
    for t in tools:
        for f in t.data.polygons: f.material_index = 0
        m = o.modifiers.new("b", "BOOLEAN"); m.operation = mode; m.object = t; m.solver = "EXACT"
        bake(o); bpy.data.objects.remove(t)
    return o
def bake(o):
    dg = bpy.context.evaluated_depsgraph_get(); m = bpy.data.meshes.new_from_object(o.evaluated_get(dg)); o.modifiers.clear(); o.data = m
def bevel(o, w=0.8, seg=2, angle=34):
    bm = bmesh.new(); bm.from_mesh(o.data); bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=0.002); bmesh.ops.dissolve_limit(bm, angle_limit=math.radians(1.5), verts=bm.verts, edges=bm.edges); bm.to_mesh(o.data); bm.free()
    m = o.modifiers.new("v", "BEVEL"); m.width = w; m.segments = seg; m.limit_method = "ANGLE"; m.angle_limit = math.radians(angle); m.use_clamp_overlap = True; m.material = 1; m.miter_outer = "MITER_ARC"
    bake(o); return o
# to arrays: position, normal weighted by the size of the faces around, wear, material
def finish(o, mat, soft):
    me = o.data; bm = bmesh.new(); bm.from_mesh(me)
    zs = [v.co.z for v in bm.verts]; step = 24.0
    for q in np.arange(math.ceil(min(zs) / step) * step, max(zs), step):       # more corners, so shade can lie on long faces
        bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], plane_co=(0, 0, q), plane_no=(0, 0, 1), dist=0.05)
    bmesh.ops.triangulate(bm, faces=[f for f in bm.faces if len(f.verts) > 4]); bm.normal_update(); bm.faces.ensure_lookup_table()
    lim = math.cos(math.radians(soft)); key = {}; V = []; F = []
    for f in bm.faces:
        if f.calc_area() < 1e-5: continue
        ids = []
        for v in f.verts:
            n = Vector()
            for g in v.link_faces:
                if g.normal.dot(f.normal) > lim: n += g.normal * (g.calc_area() + 1e-6)
            n = n.normalized() if n.length > 0 else f.normal; k = (v.index, round(n.x, 2), round(n.y, 2), round(n.z, 2), f.material_index)
            if k not in key: key[k] = len(V); V.append((*v.co, *n, f.material_index, mat))
            ids.append(key[k])
        for j in range(1, len(ids) - 1): F.append((ids[0], ids[j], ids[j + 1]))
    bm.free(); bpy.data.objects.remove(o); return np.array(V, float).reshape(-1, 8), np.array(F, int).reshape(-1, 3)

# ---- bits every gun has
def rail(g, z0, z1, top, part="body", mat=STEEL):          # top = height of the teeth
    base = mirror([(7.9, top - 9), (7.9, top - 5.6), (10.6, top - 3.2), (10.6, top - 3.0)]); g.add(part, bevel(bar(base, z0, z1), 0.3, 1), mat)
    tooth = mirror([(7.9, top - 5.6), (10.6, top - 3.0), (10.6, top - 1.9), (8.4, top)]); z = z0 + 1.0
    while z + 5.2 < z1: g.add(part, bevel(bar(tooth, z, z + 5.2), 0.45, 1), mat); z += 10.0
def pin(g, x, y, z, r=2.6, part="body", mat=STEEL, slot=True):
    s = 1 if x > 0 else -1; o = lathe([(x - s * 2, r), (x + s * 0.5, r)], (y, z), 16, "x")
    if slot: o = cut(o, lathe([(x - s * 0.4, r * 0.55), (x + s * 2, r * 0.55)], (y, z), 6, "x"))
    g.add(part, bevel(o, 0.25, 1), mat)
FONT = None
def words(g, text, x, y, z, size, part="body", mat=MARK, side=-1):       # raised a hair on the left (-1) or right side
    global FONT
    if FONT is None: FONT = bpy.data.fonts.load(TTF)
    c = bpy.data.curves.new("t", "FONT"); c.body = text; c.size = size; c.font = FONT; c.resolution_u = 2; o = bpy.data.objects.new("t", c); bpy.context.collection.objects.link(o)
    me = bpy.data.meshes.new_from_object(o.evaluated_get(bpy.context.evaluated_depsgraph_get())); bpy.data.objects.remove(o); o = bpy.data.objects.new("w", me); bpy.context.collection.objects.link(o)
    for q in MA: me.materials.append(q)
    M = Matrix(((0, 0, side, x), (0, 1, 0, y), (-side * -1 if side > 0 else 1, 0, 0, z), (0, 0, 0, 1)))
    # left side: letters run from the muzzle to the back as seen from the left
    M = Matrix(((0, 0, -1, x), (0, 1, 0, y), (1, 0, 0, z), (0, 0, 0, 1))) if side < 0 else Matrix(((0, 0, 1, x), (0, 1, 0, y), (-1, 0, 0, z), (0, 0, 0, 1)))
    move(o, M); g.add(part, o, mat)
TTF = ""

def shade(g):          # occlusion of the whole gun as it stands
    Vs, Fs, n = [], [], 0
    for p, L in g.parts.items():
        for V, F in L: Vs.append(V[:, :3]); Fs.append(F + n); n += len(V)
    A = np.vstack(Vs); tree = BVHTree.FromPolygons([Vector(p) for p in A], [tuple(map(int, f)) for f in np.vstack(Fs)]); rng = np.random.default_rng(5); d = rng.normal(size=(26, 3)); d /= np.linalg.norm(d, axis=1, keepdims=True); far = 42.0
    for p, L in g.parts.items():
        for i, (V, F) in enumerate(L):
            ao = np.empty(len(V))
            for j, q in enumerate(V):
                nn = q[3:6]; e = d + nn * 1.02; e /= np.linalg.norm(e, axis=1, keepdims=True); o = Vector(q[:3] + nn * 0.35); hit = 0.0
                for r in e:
                    t = tree.ray_cast(o, Vector(r), far)
                    if t[0] is not None: hit += 1 - t[3] / far
                ao[j] = 1 - hit / len(d)
            L[i] = (np.column_stack([V, np.clip(ao, 0, 1)]), F)
def save(g, path):
    shade(g); blob = []; at = 0; head = {"name": g.name, "parts": {}, "points": {k: [round(c / 1000, 5) for c in v] for k, v in g.points.items()}}; tot = 0
    def put(a):
        nonlocal at
        a = np.ascontiguousarray(a); s = at; blob.append(a.tobytes()); at += a.nbytes; return [s, a.size]
    for p, L in g.parts.items():
        V = np.vstack([v for v, _ in L]); off = np.cumsum([0] + [len(v) for v, _ in L[:-1]]); F = np.vstack([f + o for (_, f), o in zip(L, off)]); piv = np.array(g.pivot.get(p, (0, 0, 0)), float)
        X = (V[:, :3] - piv) / 1000; lo, hi = X.min(0), X.max(0); hi = np.maximum(hi, lo + 1e-6); assert len(V) < 65536
        c = np.stack([V[:, 8] * 255, V[:, 6] * 255, V[:, 7] * 16, np.zeros(len(V))], 1).round().clip(0, 255).astype(np.uint8)
        head["parts"][p] = {"n": len(V), "lo": lo.round(6).tolist(), "hi": hi.round(6).tolist(), "at": (piv / 1000).round(6).tolist(), "p": put(np.round((X - lo) / (hi - lo) * 65535).astype(np.uint16)), "nn": put(np.round(V[:, 3:6] * 127).astype(np.int8)), "c": put(c), "f": put(F[:, ::-1].astype(np.uint16))}; tot += len(F)
    data = b"".join(blob); z = base64.b64encode(zlib.compress(data, 9)).decode(); open(path, "w").write(json.dumps(head, separators=(",", ":")) + "\n" + str(len(data)) + "\n" + z + "\n"); print(g.name, "triangles", tot, "bytes", len(z), list(head["parts"]))
