# The cars. car.py CONCEPT.glb OUT/ : takes the Khronos/DGG "Car Concept" (CC BY 4.0, from a CC0 model) apart, leaves out the
# logos and the cabin, and shapes five bodies from it, each with its own proportions, lights, wings and vents.
import sys, os, json, zlib, base64, math, numpy as np, bpy, bmesh
from mathutils import Vector
from mathutils.bvhtree import BVHTree
from scipy.interpolate import PchipInterpolator
SRC, OUT = sys.argv[1], sys.argv[2].rstrip("/") + "/"; ONLY = sys.argv[3].split(",") if len(sys.argv) > 3 else None
PAINT, SECOND, GLASS, DARK, METAL, HEAD, TAIL, SIGNAL, TYRE, CARBON, DRL = range(11)
for o in list(bpy.data.objects): bpy.data.objects.remove(o)
bpy.ops.import_scene.gltf(filepath=SRC)
KIND = {"Paint 1": PAINT, "Paint 2": SECOND, "Glass": GLASS, "Headlight": HEAD, "Brakelight": TAIL, "Signallight": SIGNAL, "Mirror": METAL, "Hardware": METAL, "Rim1": METAL, "Rim2": DARK, "Tireside": TYRE, "Tiretread": TYRE, "Disc": METAL, "Brake": SIGNAL}
SKIP = ("Interior", "BodyWindshieldWipers", "License", "BodyDoorLHandle", "BodyDoorRHandle", "Engine", "Axles", "BodyHoodInterior02", "BodyWindshieldGasket")
KEEP = {"BodyUnderside": 0.5, "BodyHood": 0.30, "BodyRearPanelsColor1": 0.34, "BodyPanelsColor2": 0.22, "BodyPillars": 0.30, "BodyRoofPanel": 0.35, "BodyRearwindow": 0.22, "BodyWindshield": 0.22, "BodyHoodInterior01": 0.25, "BodyHoodTopgrill": 0.3, "BodyDoorLWindow": 0.3, "BodyDoorRWindow": 0.3, "BodyWindowsRearSides": 0.4}
def take(o, share, turn=None):
    # A clean copy: seams welded, thinned out, as arrays with a kind for every corner.
    me = o.data.copy(); me.transform(o.matrix_world if turn is None else turn @ o.matrix_world); bm = bmesh.new(); bm.from_mesh(me); bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=0.0004); bm.to_mesh(me); bm.free()
    if share < 1.0:
        c = bpy.data.objects.new("c", me); bpy.context.collection.objects.link(c); m = c.modifiers.new("d", "DECIMATE"); m.ratio = share; dg = bpy.context.evaluated_depsgraph_get(); me2 = bpy.data.meshes.new_from_object(c.evaluated_get(dg)); bpy.data.objects.remove(c); me = me2
    me.calc_loop_triangles(); V = np.array([v.co for v in me.vertices]); F = np.array([t.vertices for t in me.loop_triangles]); mats = [m.name if m else "" for m in (o.data.materials or [None])]
    K = np.array([next((k for n, k in KIND.items() if mats[t.material_index].startswith(n)), DARK) for t in me.loop_triangles]); return V, F, K
def join(parts):
    V = np.vstack([p[0] for p in parts]); off = np.cumsum([0] + [len(p[0]) for p in parts[:-1]]); return V, np.vstack([p[1] + o for p, o in zip(parts, off)]), np.concatenate([p[2] for p in parts])
body = []; rim = None
for o in list(bpy.data.objects):
    if o.type != "MESH": continue
    n = o.name.split(".")[0]
    if n == "WheelRearLRim":
        V, F, K = take(o, 0.16); at = next(x for x in bpy.data.objects if x.name == "WheelRearL").matrix_world.translation; rim = (V - np.array(at), F, K); continue
    if n.startswith("Wheel") or n.startswith("Mesh_8") or n.startswith("Mesh_9") and o.data.vertices[0].co.length >= 0 and len(o.data.polygons) < 600 or n.startswith(SKIP): continue
    body.append(take(o, KEEP.get(n, 0.5)))
V0, F0, K0 = join(body)
mid = (V0[:, 0].min() + V0[:, 0].max()) / 2; V0[:, 0] -= mid
# from here on: x to the right, y up, z forward (metres), the middle between the axles at 0
V0 = np.stack([V0[:, 0], V0[:, 2], -(V0[:, 1] + 0.085)], 1); F0 = F0[:, :]
FRONT, REAR, RADIUS = 1.40, -1.40, 0.385
print('left', [o.name for o in bpy.data.objects if o.type=='MESH' and not o.name.startswith(SKIP) and not o.name.startswith(('Body','Wheel'))]); print("base", len(F0), V0.min(0).round(2), V0.max(0).round(2), "rim", len(rim[1]))
def pmap(a, b): f = PchipInterpolator(a, b, extrapolate=True); return lambda v: np.where(v < a[0], b[0] + (v - a[0]), np.where(v > a[-1], b[-1] + (v - a[-1]), f(np.clip(v, a[0], a[-1]))))
def bump(v, at, w): return np.exp(-((v - at) / w) ** 2)
def smooth(a, b, v): t = np.clip((v - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)
# ---- things to add
def grid(P):
    # P: rows x cols x 3 points -> a sheet
    r, c = P.shape[:2]; V = P.reshape(-1, 3); i = np.arange(r * c).reshape(r, c); a, b, d, e = i[:-1, :-1].ravel(), i[:-1, 1:].ravel(), i[1:, :-1].ravel(), i[1:, 1:].ravel(); return V, np.concatenate([np.stack([a, d, b], 1), np.stack([b, d, e], 1)])
def solid(P, kind):
    # closed ring sections (rows), capped at both ends
    P = np.concatenate([P, P[:, :1]], 1); V, F = grid(P); r, c = P.shape[:2]; ca = P[0].mean(0); cb = P[-1].mean(0); n = len(V); V = np.vstack([V, ca, cb]); i = np.arange(c - 1); F = np.vstack([F, np.stack([np.full(c - 1, n), i, i + 1], 1), np.stack([np.full(c - 1, n + 1), (r - 1) * c + i + 1, (r - 1) * c + i], 1)]); v = V[F] - V.mean(0); F = F if np.einsum("ij,ij->i", v[:, 0], np.cross(v[:, 1], v[:, 2])).sum() > 0 else F[:, ::-1]; return V, F, np.full(len(F), kind)
def foil(chord, thick, camber, n=9):
    x = (1 - np.cos(np.linspace(0, math.pi, n))) / 2; t = thick * (1.48 * np.sqrt(x) - 0.63 * x - 1.76 * x ** 2 + 1.42 * x ** 3 - 0.51 * x ** 4) * 2; c = camber * 4 * x * (1 - x); up = np.stack([x * chord, c + t], 1); lo = np.stack([x * chord, c - t], 1)[::-1]; return np.vstack([up, lo[1:-1]])
def wing(width, chord, y, z, tilt=0.14, kind=CARBON, gull=0.0, plates=0.16, posts=(0.42,), foot=0.9, sweep=0.0, thick=0.05):
    S = foil(chord, thick * chord, -0.06 * chord); L = []; out = []
    for x in np.linspace(-width / 2, width / 2, 15):
        u = abs(x) / (width / 2); yy = S[:, 1] * 1.0 + np.sin(tilt) * S[:, 0] + gull * (1 - u ** 2); zz = -S[:, 0] * math.cos(tilt) - sweep * u ** 2; L.append(np.stack([np.full(len(S), x), y + yy, z + zz], 1))
    out.append(solid(np.array(L), kind))
    if plates > 0:
        for s in (-1, 1):
            X = s * width / 2; q = np.array([[z + 0.03, y + 0.05], [z - chord - 0.05, y + 0.10 + tilt * chord], [z - chord - 0.06, y - plates * 0.7], [z - chord * 0.3, y - plates], [z + 0.03, y - plates * 0.45]]); a = np.stack([np.full(5, X - 0.009), q[:, 1], q[:, 0]], 1); b = a + [0.018, 0, 0]; out.append(solid(np.array([a, b]), kind))
    for p in posts:
        for s in (-1, 1):
            X = s * p; a = np.array([[z - chord * 0.25, y + 0.01], [z - chord * 0.75, y + 0.03], [z - chord * 0.55, foot], [z + 0.10, foot]]); a = np.stack([np.full(4, X - 0.011), a[:, 1], a[:, 0]], 1); out.append(solid(np.array([a, a + [0.022, 0, 0]]), DARK))
    return out
def blade(pts, half, kind=CARBON, thick=0.012):
    # a flat plate along pts (z, x half width) mirrored, at height
    z, x, y = [np.array(a, float) for a in zip(*pts)]; top = []; 
    P = np.stack([np.stack([-x, y, z], 1), np.stack([x, y, z], 1)], 1); R = np.concatenate([P, P[:, ::-1] - [0, thick, 0]], 1); return [solid(R, kind)]
def pipe(at, r, length=0.16, kind=METAL):
    a = np.linspace(0, 2 * math.pi, 15)[:-1]; ring = lambda rr, z: np.stack([at[0] + np.cos(a) * rr, at[1] + np.sin(a) * rr, np.full(14, at[2] + z)], 1); V, F = grid(np.concatenate([np.array([ring(r, length), ring(r, 0), ring(r * 0.84, 0), ring(r * 0.80, length * 0.8)])] , 0)[:, list(range(14)) + [0]]); c = ring(r * 0.80, length * 0.8); n = len(V); V = np.vstack([V, c.mean(0), c]); F2 = np.stack([np.full(14, n), n + 1 + np.arange(14), n + 1 + (np.arange(14) + 1) % 14], 1); return [(V, F, np.full(len(F), kind)), (V, F2, np.full(14, DARK))]
def box(c, s, kind, bevel=0.0): 
    x, y, z = np.array(s) / 2; a = np.array([[-x, -y, 0], [x, -y, 0], [x, y, 0], [-x, y, 0]]); return [solid(np.array([a + [c[0], c[1], c[2] - z], a + [c[0], c[1], c[2] + z]]), kind)]
def strip(tree, pts, width, kind, frm, lift=0.006, n=26, mirror=True):
    if kind in (HEAD, TAIL, DRL): return strip(tree, pts, width + 0.034, CARBON, frm, lift * 0.55, n, mirror) + strip_(tree, pts, width, kind, frm, lift + 0.004, n, mirror)
    return strip_(tree, pts, width, kind, frm, lift, n, mirror)
def strip_(tree, pts, width, kind, frm, lift, n, mirror):
    # A line of light laid onto the body: pts (x, y or z in the view), shot at it from `frm` ("front", "back", "top", "side").
    p = np.array(pts, float); d = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(p, axis=0), axis=1))]); t = np.linspace(0, d[-1], n); q = np.stack([np.interp(t, d, p[:, i]) for i in range(2)], 1); tn = np.gradient(q, axis=0); tn /= np.linalg.norm(tn, axis=1)[:, None] + 1e-9; nn = np.stack([-tn[:, 1], tn[:, 0]], 1); w = width * np.minimum(1, np.minimum(np.arange(n), np.arange(n)[::-1]) / 3.0 + 0.25)
    out = []
    for s in ((-1, 1) if mirror else (1,)):
        R = []
        for e in (-1, 1):
            L = []; last = None
            for (a, b), (na, nb), ww in zip(q, nn, w):
                a2, b2 = a + na * e * ww / 2, b + nb * e * ww / 2; o, dr = {"front": ((a2 * s, b2, 4), (0, 0, -1)), "back": ((a2 * s, b2, -4), (0, 0, 1)), "top": ((a2 * s, 4, b2), (0, -1, 0)), "side": ((4 * s, b2, a2), (-s, 0, 0))}[frm]; h = tree.ray_cast(Vector(o), Vector(dr)); 
                if h[0] is not None: last = np.array(h[0]) + np.array(h[1]) * lift * (1 if np.dot(h[1], dr) < 0 else -1)
                if last is None: last = np.array(o) * 0
                L.append(last)
            R.append(L)
        V, F = grid(np.array(R)); v = V[F]; F = F if (np.cross(v[:, 1] - v[:, 0], v[:, 2] - v[:, 0]) @ np.array(dr)).sum() < 0 else F[:, ::-1]; out.append((V, F, np.full(len(F), kind)))
    return out
# ---- five shapes
Z = [-1.95, -1.80, -1.40, -1.00, -0.55, 0.0, 0.45, 1.00, 1.40, 1.80, 2.33]            # tail, arch, rear axle, arch, roof back, roof front, screen, arch, front axle, arch, nose
def shape(V, z, width=1.0, low=1.0, roof=1.0, flare=(0, 0), nose=0.0, tail=0.0, tuck=0.0, haunch=0.0, belly=0.0, square=0.0):
    x, y, zz = V.T.copy(); arch = np.maximum(bump(zz, FRONT, 0.42), bump(zz, REAR, 0.42)); ny = y.copy(); ny += (roof - 1.0) * smooth(0.80, 1.12, y) * 0.34; ny += haunch * bump(zz, REAR, 0.55) * smooth(0.55, 0.95, y) * smooth(0.45, 0.95, np.abs(x)); ny += nose * smooth(1.55, 2.4, zz) * smooth(0.25, 0.75, y); ny += tail * smooth(-1.45, -1.95, zz) * smooth(0.35, 0.95, y); ny += belly * (1 - arch) * smooth(0.45, 0.15, y)
    out = smooth(0.55, 1.05, np.abs(x)) * smooth(1.02, 0.80, y); nx = x * width + np.sign(x) * (flare[0] * bump(zz, FRONT, 0.40) + flare[1] * bump(zz, REAR, 0.46)) * out - np.sign(x) * tuck * out * (1 - arch) * smooth(0.95, 0.35, y); nx *= 1 - square * 0.0; nz = pmap(np.array(Z), np.array(z))(zz)
    return np.stack([nx, ny, nz], 1)
def lights(V, F, K, keep_head=True, keep_tail=True, keep_signal=True):
    K = K.copy(); 
    if not keep_head: K[K == HEAD] = DARK
    if not keep_tail: K[K == TAIL] = DARK
    if not keep_signal: K[K == SIGNAL] = DARK
    return K
def zed(front=1.40, rear=-1.40, nose=2.33, tail=-1.95, roof_f=0.0, roof_b=-0.55, screen=0.45): return [tail, rear - 0.40, rear, rear + 0.40, roof_b, roof_f, screen, front - 0.40, front, front + 0.40, nose]
CARS = {}
def car(f): CARS[f.__name__] = f; return f
def tree_of(V, F): return BVHTree.FromPolygons([Vector(p) for p in V], [tuple(map(int, f)) for f in F])
@car
def vesper():        # the first one: a mid-engined coupe, clean, with a small lip
    z = zed(); V = shape(V0, z, flare=(0.0, 0.015)); K = lights(V, F0, K0); t = tree_of(V, F0); X = []
    X += strip(t, [(0.30, 0.60), (0.55, 0.635), (0.86, 0.70)], 0.012, DRL, "front"); X += strip(t, [(0.0, 0.905), (0.45, 0.905), (0.80, 0.90)], 0.022, TAIL, "back"); X += blade([(2.28, 0.60, 0.125), (2.36, 0.50, 0.125), (2.40, 0.30, 0.125), (2.41, 0.0, 0.125)], 0); X += pipe((0.16, 0.42, -2.03), 0.055) + pipe((-0.16, 0.42, -2.03), 0.055)
    return V, K, X, dict(name="Vesper", axles=[1.40, -1.40], track=[0.965, 0.985], rim=[0.385, 0.385], tyre=[0.27, 0.31], style=0)
@car
def mako():          # long bonnet, cabin far back, a grand tourer
    z = zed(1.62, -1.38, 2.60, -2.02, -0.30, -0.92, 0.16); V = shape(V0, z, width=0.975, roof=1.12, flare=(0.0, 0.02), nose=0.05, tail=-0.05, tuck=0.03, haunch=0.03); K = lights(V, F0, K0, keep_head=False, keep_signal=False); t = tree_of(V, F0); X = []
    for y in (0.60, 0.645): X += strip(t, [(0.52, y - 0.02), (0.72, y), (0.90, y + 0.035)], 0.020, HEAD, "front")
    X += strip(t, [(0.45, 0.70), (0.72, 0.715), (0.94, 0.76)], 0.010, DRL, "front"); X += strip(t, [(0.36, 0.83), (0.60, 0.86), (0.86, 0.80), (0.86, 0.74), (0.60, 0.78), (0.36, 0.77)], 0.018, TAIL, "back")
    for i in range(4): X += strip(t, [(1.02 - i * 0.085, 0.50 + i * 0.01), (0.97 - i * 0.085, 0.72)], 0.030, DARK, "side", 0.004, 8)
    X += wing(1.36, 0.20, 0.985, -1.72, 0.10, PAINT, 0.03, 0.0, (), 0.9, 0.10); X += sum([pipe((s * a, 0.36, -2.10), 0.045) for s in (-1, 1) for a in (0.44, 0.56)], []); X += blade([(2.40, 0.62, 0.13), (2.54, 0.48, 0.13), (2.62, 0.0, 0.13)], 0)
    return V, K, X, dict(name="Mako", axles=[1.62, -1.38], track=[0.945, 0.965], rim=[0.395, 0.395], tyre=[0.27, 0.32], style=1)
@car
def bruiser():       # square shoulders, high waist, arches bolted on, air through the bonnet
    z = zed(1.50, -1.42, 2.28, -2.05, -0.12, -0.86, 0.26); V = shape(V0, z, width=1.0, roof=1.42, flare=(0.065, 0.085), nose=0.13, tail=0.05, haunch=0.05, belly=0.0); K = lights(V, F0, K0, keep_head=False, keep_tail=False, keep_signal=False); t = tree_of(V, F0); X = []
    for x in (0.60, 0.78): X += strip(t, [(x - 0.055, 0.68), (x + 0.055, 0.70)], 0.075, HEAD, "front", 0.008, 6)
    X += strip(t, [(0.47, 0.60), (0.47, 0.765), (0.92, 0.80), (0.92, 0.66)], 0.014, DRL, "front"); X += sum([strip(t, [(x, 0.80), (x, 0.92)], 0.075, TAIL, "back", 0.008, 8) for x in (0.50, 0.63, 0.76)], [])
    X += [solid(np.array([[[-w, y0, zz], [w, y0, zz], [w * 0.86, y0 + h, zz], [-w * 0.86, y0 + h, zz]] for w, y0, h, zz in ((0.24, 0.80, 0.05, 1.86), (0.25, 0.80, 0.135, 1.78), (0.25, 0.80, 0.13, 1.35), (0.21, 0.80, 0.06, 0.95))]), SECOND)] + box((0, 0.875, 1.80), (0.40, 0.07, 0.05), DARK)
    X += wing(1.62, 0.24, 1.10, -1.78, 0.18, SECOND, 0.0, 0.10, (0.55,), 0.92); X += sum([pipe((s * 0.50, 0.33, -2.10), 0.07) for s in (-1, 1)], []); X += blade([(2.10, 0.92, 0.12), (2.34, 0.74, 0.12), (2.42, 0.0, 0.12)], 0) + box((0.55, 0.13, 2.30), (0.02, 0.14, 0.02), METAL) + box((-0.55, 0.13, 2.30), (0.02, 0.14, 0.02), METAL)
    return V, K, X, dict(name="Bruiser", axles=[1.50, -1.42], track=[1.03, 1.07], rim=[0.40, 0.40], tyre=[0.31, 0.37], style=2)
@car
def wasp():          # short, wide, winged, made for the time trial
    z = zed(1.22, -1.16, 1.96, -1.66, 0.02, -0.50, 0.40); V = shape(V0, z, width=0.92, roof=1.34, flare=(0.09, 0.11), nose=0.06, tail=0.04, tuck=0.02, haunch=0.04); K = lights(V, F0, K0, keep_tail=False, keep_signal=False); t = tree_of(V, F0); X = []
    X += strip(t, [(0.36, 0.665), (0.62, 0.70), (0.84, 0.76)], 0.040, HEAD, "front", 0.007); X += strip(t, [(0.34, 0.62), (0.84, 0.69)], 0.012, DRL, "front"); X += strip(t, [(0.30, 0.86), (0.74, 0.90), (0.80, 0.83), (0.62, 0.80)], 0.026, TAIL, "back")
    X += wing(1.72, 0.30, 1.42, -1.42, 0.16, CARBON, 0.0, 0.24, (0.40,), 0.98); X += blade([(1.78, 0.98, 0.12), (2.02, 0.84, 0.12), (2.14, 0.60, 0.12), (2.17, 0.0, 0.12)], 0)
    for s in (-1, 1):
        for y, q in ((0.34, 0.0), (0.46, 0.05)): a = np.array([[s * 0.90, y, 1.78 - q], [s * 1.10, y + 0.02, 1.52 - q], [s * 0.90, y + 0.06, 1.46 - q]]); X += [solid(np.array([a, a + [0, 0.012, 0]]), CARBON)]
    X += pipe((0.0, 0.40, -1.76), 0.065) + [solid(np.array([[[-w, y0, zz], [w, y0, zz], [w * 0.7, y0 + h, zz], [-w * 0.7, y0 + h, zz]] for w, y0, h, zz in ((0.16, 1.22, 0.02, 0.10), (0.17, 1.22, 0.13, 0.04), (0.15, 1.20, 0.13, -0.30), (0.10, 1.14, 0.03, -0.70))]), CARBON)] + box((0, 1.29, 0.045), (0.24, 0.08, 0.05), DARK)
    return V, K, X, dict(name="Wasp", axles=[1.22, -1.16], track=[0.975, 1.00], rim=[0.37, 0.37], tyre=[0.30, 0.34], style=3)
@car
def halo():          # endurance prototype: low, long tail, fin and a wing over the whole width
    z = zed(1.55, -1.50, 2.62, -2.55, 0.22, -0.40, 0.66); V = shape(V0, z, width=1.02, roof=0.88, flare=(0.06, 0.05), nose=-0.07, tail=-0.12, tuck=0.05, haunch=0.07); K = lights(V, F0, K0, keep_head=False, keep_tail=False, keep_signal=False); t = tree_of(V, F0); X = []
    for q in (0.0, 0.055, 0.11): X += strip(t, [(0.70 + q, 0.52), (0.78 + q, 0.64)], 0.030, HEAD, "front", 0.008, 8)
    X += strip(t, [(0.0, 0.50), (0.60, 0.53), (0.98, 0.70)], 0.010, DRL, "front"); X += strip(t, [(0.72, 0.50), (0.86, 0.60), (0.90, 0.78)], 0.030, TAIL, "back")
    fin = np.array([[1.10, 0.10], [1.135, -0.55], [1.17, -1.4], [1.22, -2.25], [0.74, -2.35], [0.86, -1.3], [0.98, -0.4]]); X += [solid(np.array([np.stack([np.full(7, x), fin[:, 0], fin[:, 1]], 1) for x in (-0.012, 0.012)]), SECOND)]
    X += wing(1.98, 0.32, 1.02, -2.32, 0.12, CARBON, 0.0, 0.32, (0.30,), 0.72); X += wing(1.90, 0.12, 1.10, -2.60, 0.42, CARBON, 0.0, 0.0, (), 0.72); X += blade([(2.35, 0.92, 0.11), (2.56, 0.82, 0.11), (2.68, 0.50, 0.11), (2.72, 0.0, 0.11)], 0); X += pipe((0.62, 0.30, -2.40), 0.05) + pipe((-0.62, 0.30, -2.40), 0.05)
    return V, K, X, dict(name="Halo", axles=[1.55, -1.50], track=[1.00, 1.02], rim=[0.385, 0.40], tyre=[0.31, 0.36], style=4)
# ---- wheels: standing in the y/z plane, outside towards +x, radius 1 tyre
def turned(prof, kind, n=36):
    a = np.linspace(0, 2 * math.pi, n + 1); P = np.array([[[x, r * math.cos(t), r * math.sin(t)] for t in a] for x, r in prof]); V, F = grid(P); return V, F, np.full(len(F), kind)
def wheel(style):
    X = [turned([(-0.44, 0.66), (-0.48, 0.80), (-0.46, 0.93), (-0.36, 0.99), (0.0, 1.0), (0.36, 0.99), (0.46, 0.93), (0.49, 0.80), (0.44, 0.665)], TYRE), turned([(0.44, 0.665), (0.46, 0.70), (0.43, 0.68), (0.38, 0.645), (0.10, 0.60), (-0.42, 0.62)], METAL if style != 3 else SECOND), turned([(0.02, 0.60), (0.0, 0.0)], DARK, 24), turned([(0.10, 0.50), (0.10, 0.22)], METAL, 28)]
    def spoke(a0, w0, w1, r0, r1, x0, x1, kind, deep=0.10, lean=0.0):
        L = []
        for u in np.linspace(0, 1, 5):
            r = r0 + (r1 - r0) * u; w = w0 + (w1 - w0) * u; x = x0 + (x1 - x0) * u ** 1.6; a = a0 + lean * u; c = np.array([math.cos(a), math.sin(a)]); s = np.array([-math.sin(a), math.cos(a)]); q = [(-w, x - deep * 0.3), (-w * 0.6, x), (w * 0.6, x), (w, x - deep * 0.3), (w * 0.8, x - deep), (-w * 0.8, x - deep)]; L.append([[xx, *(c * r + s * ww)] for ww, xx in q])
        return solid(np.array(L), kind)
    T = 2 * math.pi
    if style == 0: X += [spoke(T * (i + s * 0.16) / 5, 0.055, 0.035, 0.10, 0.66, 0.30, 0.42, METAL, lean=s * 0.10) for i in range(5) for s in (-1, 1)]
    elif style == 1: X += [spoke(T * i / 14, 0.030, 0.024, 0.10, 0.66, 0.28, 0.43, METAL, lean=0.35) for i in range(14)]
    elif style == 2: X += [spoke(T * i / 5, 0.105, 0.135, 0.10, 0.65, 0.18, 0.34, DARK) for i in range(5)] + [turned([(0.44, 0.67), (0.47, 0.645), (0.44, 0.62), (0.30, 0.60)], METAL)]
    elif style == 3: X += [spoke(T * i / 6, 0.05, 0.045, 0.10, 0.66, 0.30, 0.42, SECOND) for i in range(6)] + [spoke(T * (i + 0.5) / 6, 0.02, 0.02, 0.30, 0.66, 0.33, 0.42, SECOND) for i in range(6)]
    else: X += [turned([(0.44, 0.655), (0.40, 0.42), (0.36, 0.14), (0.37, 0.0)], CARBON)] + [spoke(T * i / 9, 0.016, 0.03, 0.16, 0.64, 0.385, 0.455, METAL, 0.05, 0.25) for i in range(9)]
    X += [turned([(0.24, 0.13), (0.36, 0.12), (0.39, 0.08), (0.39, 0.0)], METAL if style != 4 else DARK, 16)]; return join(X)
# ---- normals, darkness in the corners, and into the file
def dress(V, F, K, hard=38.0, ao=True, floor=0.0):
    v = V[F]; n = np.cross(v[:, 1] - v[:, 0], v[:, 2] - v[:, 0]); area = np.linalg.norm(n, axis=1); ok = area > 1e-10; F, K, n, area = F[ok], K[ok], n[ok], area[ok]; u = n / area[:, None]
    key = np.round(V * 2500).astype(np.int64); _, weld = np.unique(key, axis=0, return_inverse=True); weld = weld.ravel(); W = weld[F].ravel(); fa = np.repeat(np.arange(len(F)), 3); order = np.argsort(W); cut = np.flatnonzero(np.diff(W[order])) + 1; N = np.zeros((len(F) * 3, 3)); c = math.cos(math.radians(hard))
    for g in np.split(order, cut):
        f = fa[g]; m = (u[f] @ u[f].T) > c; N[g] = m @ (u[f] * area[f][:, None])
    N /= np.linalg.norm(N, axis=1)[:, None] + 1e-12; P = V[F].reshape(-1, 3); KK = np.repeat(K, 3); A = np.ones(len(P))
    if ao:
        t = tree_of(V, F); rng = np.random.default_rng(3); D = rng.normal(size=(40, 3)); D /= np.linalg.norm(D, axis=1)[:, None]; q = np.round(np.hstack([P * 200, N * 4])).astype(np.int64); _, first, back = np.unique(q, axis=0, return_index=True, return_inverse=True); val = np.empty(len(first))
        for i, j in enumerate(first):
            p, nn = P[j] + N[j] * 0.012, N[j]; d = np.where((D @ nn)[:, None] < 0, -D, D); hit = 0.0; w = 0.0
            for e in d: k = float(e @ nn); w += k; h = t.ray_cast(Vector(p), Vector(e), 1.4); g = (h[0] is None) and not (e[1] < -0.02 and p[1] / -e[1] < 1.2); hit += k * g + (0.35 * k if h[0] is None and not g else 0)
            val[i] = hit / w
        A = val[back.ravel()]; A = np.where(KK == GLASS, np.maximum(A, 0.75), A)
    q = np.round(np.hstack([P * 4000, N * 60, KK[:, None], A[:, None] * 40])).astype(np.int64); _, first, back = np.unique(q, axis=0, return_index=True, return_inverse=True); return P[first], N[first], KK[first], A[first], back.reshape(-1, 3)
def save(path, name, parts, info):
    blob = []; at = 0; head = dict(name=name, info=info, parts={})
    def put(a):
        nonlocal at
        a = np.ascontiguousarray(a); s = at; blob.append(a.tobytes()); at += a.nbytes; return [s, int(a.size)]
    for p, (V, N, K, A, F) in parts.items():
        lo, hi = V.min(0), V.max(0) + 1e-6; head["parts"][p] = dict(n=len(V), lo=lo.round(5).tolist(), hi=hi.round(5).tolist(), p=put(np.round((V - lo) / (hi - lo) * 65535).astype("<u2")), nn=put(np.round(N * 127).astype(np.int8)), c=put(np.stack([K * 20 + 10, np.clip(A * 255, 0, 255), K * 0, K * 0 + 255], 1).astype(np.uint8)), f=put(F.astype("<u4") if len(V) > 65535 else F.astype("<u2"))); print("  ", name, p, len(F), len(V))
    data = b"".join(blob); open(path, "w").write(json.dumps(head, separators=(",", ":")) + "\n" + str(len(data)) + "\n" + base64.b64encode(zlib.compress(data, 9)).decode() + "\n")
def thin(V, F, K, share):
    out = []
    for k in np.unique(K):
        f = F[K == k]; ids, inv = np.unique(f, return_inverse=True); me = bpy.data.meshes.new("t"); me.from_pydata(V[ids].tolist(), [], inv.reshape(-1, 3).tolist()); o = bpy.data.objects.new("t", me); bpy.context.collection.objects.link(o); m = o.modifiers.new("d", "DECIMATE"); m.ratio = share if len(f) > 60 else 1.0; e = o.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh(); e.calc_loop_triangles(); v2 = np.array([v.co for v in e.vertices]); f2 = np.array([t.vertices for t in e.loop_triangles]).reshape(-1, 3); bpy.data.objects.remove(o)
        if len(f2): out.append((v2, f2, np.full(len(f2), k)))
    return join(out)
os.makedirs(OUT, exist_ok=True)
for id, f in CARS.items():
    if ONLY and id not in ONLY: continue
    V, K, X, info = f(); W = wheel(info["style"]); all_ = join([(V, F0, K)] + X); lo = thin(*all_, 0.20); info["size"] = [round(float(v), 3) for v in np.concatenate([V.min(0), V.max(0)])]
    save(OUT + id + ".txt", info["name"], dict(body=dress(*all_), far=dress(*lo, 50.0), wheel=dress(*W, 40.0, False)), info)
