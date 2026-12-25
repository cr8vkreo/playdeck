# The garage. den.py OUT/ [quality] : a workshop drawn as solids, lit by lamps that are really there (Cycles), the light painted onto it once and for all,
# and a picture all round from where the car stands, for the bodywork to mirror. Writes den.txt, den.jpg, den_floor.jpg, den_round.jpg.
import sys, os, math, json, zlib, base64, bpy, numpy as np
out = sys.argv[1].rstrip("/") + "/"; Q = float(sys.argv[2]) if len(sys.argv) > 2 else 1.0
bpy.ops.wm.read_factory_settings(use_empty=True); sc = bpy.context.scene; sc.render.engine = "CYCLES"; sc.cycles.device = "CPU"; sc.cycles.max_bounces = 5; sc.cycles.sample_clamp_indirect = 3.0; sc.view_settings.view_transform = "Standard"
MATS = {}
def mat(name, col, rough=0.6, glow=0.0, grain=0.0, scale=3.0):
    if name in MATS: return MATS[name]
    m = bpy.data.materials.new(name); m.use_nodes = True; n = m.node_tree.nodes; l = m.node_tree.links; b = n["Principled BSDF"]; c = [((int(col[i:i + 2], 16) / 255) ** 2.2) for i in (0, 2, 4)] + [1]; b.inputs["Base Color"].default_value = c; b.inputs["Roughness"].default_value = rough
    if glow: b.inputs["Emission Color"].default_value = c; b.inputs["Emission Strength"].default_value = glow
    if grain:
        co = n.new("ShaderNodeTexCoord"); a = n.new("ShaderNodeTexNoise"); a.inputs["Scale"].default_value = scale; a.inputs["Detail"].default_value = 9; a.inputs["Roughness"].default_value = 0.65; r = n.new("ShaderNodeMapRange"); r.inputs["From Min"].default_value = 0.3; r.inputs["From Max"].default_value = 0.7; r.inputs["To Min"].default_value = 1 - grain; r.inputs["To Max"].default_value = 1 + grain * 0.6; x = n.new("ShaderNodeMix"); x.data_type = "RGBA"; x.blend_type = "MULTIPLY"; x.inputs["Factor"].default_value = 1.0; x.inputs[6].default_value = c
        l.new(co.outputs["Object"], a.inputs["Vector"]); l.new(a.outputs["Fac"], r.inputs["Value"]); l.new(r.outputs["Result"], x.inputs[7]); l.new(x.outputs[2], b.inputs["Base Color"])
    MATS[name] = m; return m
# game: y up, nose +z. Blender: z up. (x, y, z) -> (x, -z, y)
B = lambda p: (p[0], -p[2], p[1])
V = []; F = []; M = []; names = []
def add(verts, faces, m):
    o = len(V); V.extend(B(v) for v in verts); names.append(m) if m not in names else None; k = names.index(m)
    for f in faces: F.append([o + i for i in f]); M.append(k)
def box(x0, x1, y0, y1, z0, z1, m):
    v = [(x, y, z) for x in (x0, x1) for y in (y0, y1) for z in (z0, z1)]; add(v, [(0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)], m)
def cyl(p, r, h, m, n=20, axis="y", r2=None):
    r2 = r if r2 is None else r2; v = []
    for k, (rr, t) in enumerate(((r, 0), (r2, h))):
        for i in range(n): a = 2 * math.pi * i / n; u, w = math.cos(a) * rr, math.sin(a) * rr; v.append({"y": (p[0] + u, p[1] + t, p[2] + w), "x": (p[0] + t, p[1] + u, p[2] + w), "z": (p[0] + u, p[1] + w, p[2] + t)}[axis])
    add(v, [(i, (i + 1) % n, n + (i + 1) % n, n + i) for i in range(n)] + [tuple(range(n)), tuple(range(n, 2 * n))], m)
def tyre(p, r, w, m="rubber", axis="y", n=22):
    pr = [(0.62, 0), (0.93, 0.02), (1.0, 0.22), (1.0, 0.78), (0.93, 0.98), (0.62, 1.0)]; v = []; f = []
    for q, t in pr:
        for i in range(n): a = 2 * math.pi * i / n; u, s = math.cos(a) * r * q, math.sin(a) * r * q; v.append({"y": (p[0] + u, p[1] + t * w, p[2] + s), "x": (p[0] + t * w, p[1] + u, p[2] + s), "z": (p[0] + u, p[1] + s, p[2] + t * w)}[axis])
    for k in range(len(pr)): 
        for i in range(n): j = (i + 1) % n; kk = (k + 1) % len(pr); f.append((k * n + i, k * n + j, kk * n + j, kk * n + i))
    add(v, f, m)
def tube(pts, r, m, n=8):
    for a, b in zip(pts, pts[1:]):
        a = np.array(a, float); b = np.array(b, float); d = (b - a) / np.linalg.norm(b - a); s = np.cross(d, [0, 1, 0] if abs(d[1]) < 0.9 else [1, 0, 0]); s /= np.linalg.norm(s); t = np.cross(d, s); v = [tuple(q + (s * math.cos(x) + t * math.sin(x)) * r) for q in (a - d * r * 0.4, b + d * r * 0.4) for x in [2 * math.pi * i / n for i in range(n)]]; add(v, [(i, (i + 1) % n, n + (i + 1) % n, n + i) for i in range(n)] + [tuple(range(n)), tuple(range(n, 2 * n))], m)
mat("wall", "5a5c60", 0.85, grain=0.35, scale=1.4); mat("dark", "26282c", 0.7, grain=0.25, scale=2.0); mat("brick", "6b3a30", 0.9, grain=0.4, scale=6); mat("mortar", "3a3432", 0.95); mat("steel", "8a8e94", 0.35, grain=0.15, scale=9); mat("black", "111214", 0.6); mat("red", "b3131c", 0.4); mat("rubber", "1a1b1d", 0.85); mat("yellow", "e0a416", 0.5); mat("white", "d6d6d0", 0.6); mat("wood", "7a5532", 0.7, grain=0.4, scale=5); mat("blue", "1f4f8f", 0.45); mat("orange", "d8581a", 0.5); mat("alu", "b9bdc2", 0.3); mat("ceil", "303237", 0.9, grain=0.25, scale=1.0); mat("paper", "c9b98f", 0.9); mat("screen", "5fb6ff", 0.4, glow=2.2); mat("green", "2f7a45", 0.6)
mat("lamp", "fff4e4", 0.5, glow=42.0); mat("strip", "ff2a22", 0.5, glow=16.0); mat("warm", "ffb869", 0.5, glow=9.0); mat("neon", "ff3528", 0.5, glow=20.0); mat("neonw", "e8f2ff", 0.5, glow=9.0); mat("epoxy", "34373c", 0.45, grain=0.35, scale=0.9); mat("line", "c9c9c2", 0.6, grain=0.3, scale=4); mat("rline", "a8141c", 0.6, grain=0.3, scale=4)
X, Z0, Z1, H = 8.6, -7.6, 7.6, 4.7
# ---- the shell
box(-X, X, H, H + 0.2, Z0, Z1, "ceil"); box(-X - 0.2, -X, 0, H, Z0, Z1, "wall"); box(X, X + 0.2, 0, H, Z0, Z1, "wall"); box(-X, X, 0, H, Z1, Z1 + 0.2, "wall"); box(-X, X, 0, H, Z0 - 0.2, Z0, "mortar")
for r in range(26):                      # back wall in brick, laid properly
    y = 0.02 + r * 0.18; x = -X + (0.0 if r % 2 else -0.21)
    while x < X: a, b = max(-X, x), min(X, x + 0.405); (box(a, b, y, y + 0.165, Z0, Z0 + 0.03, "brick") if b - a > 0.05 else None); x += 0.42
for x in (-X, X):                        # dado: dark paint to shoulder height, a red line on top of it
    s = 1 if x < 0 else -1; box(*sorted((x, x + s * 0.02)), 0, 1.35, Z0, Z1, "dark"); box(*sorted((x, x + s * 0.025)), 1.35, 1.43, Z0, Z1, "red")
box(-X, X, 0, 1.35, Z1 - 0.02, Z1, "dark"); box(-X, X, 1.35, 1.43, Z1 - 0.025, Z1, "red")
for z in (-5.2, -1.6, 2.0, 5.6): box(-X, X, H - 0.42, H, z - 0.14, z + 0.14, "steel"); box(-X, X, H - 0.46, H - 0.42, z - 0.24, z + 0.24, "steel")
for x in (-X + 0.25, X - 0.25):
    for z in (-5.2, 5.6): box(x - 0.2, x + 0.2, 0, H, z - 0.2, z + 0.2, "wall"); [box(x - 0.21, x + 0.21, 0.1 + k * 0.24, 0.22 + k * 0.24, z - 0.21, z + 0.21, "yellow") for k in range(5)]
for x, r in ((-5.6, 0.16), (-5.15, 0.09), (5.9, 0.12)): cyl((x, H - 0.75, Z0), r, Z1 - Z0, "alu" if r > 0.1 else "red", 14, "z")
# ---- lamps: a frame of light over the car, tubes along the sides, a red line behind the benches
for x in (-1.75, 1.75): box(x - 0.13, x + 0.13, 3.72, 3.84, -3.3, 3.3, "black"); box(x - 0.10, x + 0.10, 3.70, 3.72, -3.25, 3.25, "lamp")
for z in (-3.3, 3.3): box(-1.75, 1.75, 3.72, 3.84, z - 0.13, z + 0.13, "black"); box(-1.62, 1.62, 3.70, 3.72, z - 0.10, z + 0.10, "lamp")
for x in (-1.75, 1.75):
    for z in (-3.3, 3.3): tube([(x, 3.84, z), (x, H, z)], 0.012, "steel", 5)
for x in (-5.0, 5.0):
    for z in (-3.6, 3.4): box(x - 0.09, x + 0.09, 3.86, 3.94, z - 1.1, z + 1.1, "black"); box(x - 0.06, x + 0.06, 3.84, 3.86, z - 1.05, z + 1.05, "lamp"); tube([(x, 3.94, z), (x, H, z)], 0.012, "steel", 5)
box(-6.6, 6.6, 1.02, 1.05, Z0 + 0.03, Z0 + 0.07, "strip"); box(-X + 0.03, -X + 0.06, 0.10, 0.13, Z0 + 1.0, Z1 - 1.0, "strip"); box(X - 0.06, X - 0.03, 0.10, 0.13, Z0 + 1.0, Z1 - 1.0, "strip")
# ---- the back wall: benches, chests, tools on boards, the name in light
box(-6.8, -2.6, 0.86, 0.94, Z0 + 0.03, Z0 + 0.80, "wood"); box(2.6, 6.8, 0.86, 0.94, Z0 + 0.03, Z0 + 0.80, "wood")
for x0 in (-6.7, -5.35, -4.0, 2.7, 4.05, 5.4):
    red = x0 in (-6.7, -4.0, 4.05); box(x0, x0 + 1.28, 0.08, 0.86, Z0 + 0.10, Z0 + 0.74, "red" if red else "dark")
    for k in range(4): box(x0 + 0.05, x0 + 1.23, 0.13 + k * 0.185, 0.29 + k * 0.185, Z0 + 0.74, Z0 + 0.757, "red" if red else "steel"); box(x0 + 0.24, x0 + 1.04, 0.245 + k * 0.185, 0.262 + k * 0.185, Z0 + 0.757, Z0 + 0.785, "alu")
rng = np.random.default_rng(4)
for x0 in (-6.4, 3.2):
    box(x0, x0 + 3.2, 1.25, 2.55, Z0 + 0.03, Z0 + 0.06, "dark")
    for i in range(24):
        x = x0 + 0.14 + (i % 12) * 0.265; y = 2.45 - (i // 12) * 0.62; h = rng.uniform(0.22, 0.46); c = ["alu", "alu", "steel", "red", "yellow"][rng.integers(5)]; box(x - 0.016, x + 0.016, y - h, y, Z0 + 0.06, Z0 + 0.085, c); w = rng.uniform(0.03, 0.055); box(x - w, x + w, y - 0.09, y, Z0 + 0.06, Z0 + 0.09, "alu" if c != "alu" else "black"); (box(x - w * 0.8, x + w * 0.8, y - h, y - h + 0.06, Z0 + 0.06, Z0 + 0.09, "alu") if i % 3 == 0 else None)
for x, h, c in ((-6.3, 0.30, "blue"), (-6.05, 0.22, "red"), (-5.8, 0.34, "yellow"), (3.0, 0.26, "green"), (3.25, 0.34, "blue"), (6.3, 0.30, "orange")): cyl((x, 0.94, Z0 + 0.35), 0.075, h, c, 14); cyl((x, 0.94 + h, Z0 + 0.35), 0.03, 0.05, "black", 10)
box(-3.9, -3.1, 0.94, 0.98, Z0 + 0.25, Z0 + 0.60, "black"); box(-3.95, -3.05, 1.02, 1.56, Z0 + 0.16, Z0 + 0.20, "black"); box(-3.91, -3.09, 1.06, 1.52, Z0 + 0.20, Z0 + 0.205, "screen")
box(4.6, 4.9, 0.94, 1.16, Z0 + 0.25, Z0 + 0.62, "steel"); box(4.52, 4.98, 1.16, 1.24, Z0 + 0.34, Z0 + 0.52, "steel"); tube([(4.75, 1.2, Z0 + 0.62), (4.75, 1.2, Z0 + 0.85)], 0.014, "alu")
# ---- a big door on the left, a lift with a bare shell of a car beside it
for k in range(22): box(-X + 0.02, -X + (0.07 if k % 2 else 0.045), 0.02 + k * 0.165, 0.18 + k * 0.165, -3.4, 1.6, "steel")
box(-X + 0.02, -X + 0.26, 3.62, 4.06, -3.6, 1.8, "dark"); [box(-X + 0.02, -X + 0.14, 0, 3.62, z - 0.10, z + 0.10, "yellow") for z in (-3.5, 1.7)]
for k in range(10): box(-X + 0.14, -X + 0.145, 0.05 + k * 0.36, 0.23 + k * 0.36, -3.58, -3.42, "black"); box(-X + 0.14, -X + 0.145, 0.05 + k * 0.36, 0.23 + k * 0.36, 1.62, 1.78, "black")
# ---- right: racks of tyres and rims, an engine on its stand, a warm office window
for z0 in (-4.6, -2.9):
    for q in (0.0, 1.5): [box(X - 0.62, X - 0.56, 0, 3.0, z0 + q - 0.02, z0 + q + 0.02, "steel"), box(X - 0.10, X - 0.06, 0, 3.0, z0 + q - 0.02, z0 + q + 0.02, "steel")]
    for r in range(4):
        y = 0.16 + r * 0.74; tube([(X - 0.55, y, z0), (X - 0.55, y, z0 + 1.5)], 0.018, "steel", 6); tube([(X - 0.13, y, z0), (X - 0.13, y, z0 + 1.5)], 0.018, "steel", 6)
        for k in range(5): tyre((X - 0.34, y + 0.32, z0 + 0.06 + k * 0.285), 0.325, 0.24, "rubber", "z", 18); (cyl((X - 0.34, y + 0.32, z0 + 0.05 + k * 0.285), 0.20, 0.25, "alu" if r % 2 else "steel", 14, "z") if r > 1 else None)
box(X - 0.03, X, 1.15, 2.75, 1.3, 4.6, "black"); box(X - 0.05, X - 0.03, 1.22, 2.68, 1.38, 2.92, "warm"); box(X - 0.05, X - 0.03, 1.22, 2.68, 2.98, 4.52, "warm")
for k in range(9): box(X - 0.075, X - 0.06, 1.30 + k * 0.155, 1.33 + k * 0.155, 1.38, 4.52, "wood")
ex, ez = 5.6, -4.2; box(ex - 0.45, ex + 0.45, 0.06, 0.12, ez - 0.5, ez + 0.5, "blue"); [box(ex + a - 0.04, ex + a + 0.04, 0.12, 0.75, ez + b - 0.04, ez + b + 0.04, "blue") for a in (-0.4, 0.4) for b in (-0.4, 0.4)]; box(ex - 0.26, ex + 0.26, 0.55, 0.92, ez - 0.40, ez + 0.40, "steel"); box(ex - 0.20, ex + 0.20, 0.38, 0.55, ez - 0.36, ez + 0.36, "dark")
for s in (-1, 1):
    add([(ex + s * a, y, ez + b) for b in (-0.38, 0.38) for a, y in ((0.10, 0.90), (0.34, 0.80), (0.46, 1.04), (0.22, 1.14))], [(0, 1, 2, 3), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)], "red")
    for k in range(4): z = ez - 0.28 + k * 0.187; tube([(ex + s * 0.40, 0.86, z), (ex + s * 0.54, 0.80, z), (ex + s * 0.56, 0.58, z)], 0.028, "alu", 7)
box(ex - 0.12, ex + 0.12, 1.02, 1.22, ez - 0.30, ez + 0.30, "alu"); cyl((ex, 1.22, ez - 0.1), 0.15, 0.10, "black", 18); cyl((ex, 0.70, ez + 0.41), 0.14, 0.06, "black", 18, "z"); cyl((ex + 0.18, 0.95, ez + 0.41), 0.08, 0.05, "black", 14, "z")
# ---- on the floor: jack, trolley, stacks, cones, cans, compressor, hoist
for x, z, n in ((-6.9, -5.9, 4), (-6.15, -6.1, 3), (7.2, 5.8, 4), (6.5, 6.3, 2)): [tyre((x + rng.uniform(-0.03, 0.03), 0.02 + k * 0.235, z + rng.uniform(-0.03, 0.03)), 0.34, 0.23) for k in range(n)]
tx, tz = -4.6, -4.3; box(tx - 0.36, tx + 0.36, 0.14, 0.88, tz - 0.24, tz + 0.24, "red"); [box(tx - 0.33, tx + 0.33, 0.18 + k * 0.17, 0.32 + k * 0.17, tz + 0.24, tz + 0.255, "red") for k in range(4)]; [box(tx - 0.24, tx + 0.24, 0.285 + k * 0.17, 0.30 + k * 0.17, tz + 0.255, tz + 0.28, "alu") for k in range(4)]; box(tx - 0.38, tx + 0.38, 0.88, 0.91, tz - 0.26, tz + 0.26, "black"); [cyl((tx + a, 0.0, tz + b), 0.06, 0.04, "black", 12, "x") for a in (-0.3, 0.26) for b in (-0.2, 0.2)]
box(-4.0, -3.72, 0.06, 0.18, 3.2, 4.1, "red"); [cyl((-4.05, 0.07, z), 0.07, 0.38, "black", 14, "x") for z in (3.3, 4.0)]; tube([(-3.86, 0.16, 4.05), (-3.86, 0.95, 4.65)], 0.02, "alu"); cyl((-3.86, 0.18, 3.32), 0.07, 0.07, "alu", 14)
for x, z in ((-7.6, 3.6), (-7.2, 4.1), (-7.7, 4.5)): box(x - 0.18, x + 0.18, 0, 0.03, z - 0.18, z + 0.18, "orange"); cyl((x, 0.03, z), 0.13, 0.42, "orange", 14, "y", 0.03); cyl((x, 0.20, z), 0.088, 0.09, "white", 14, "y", 0.066)
for x, z, c in ((7.6, 0.4, "red"), (7.55, -0.35, "blue"), (6.95, 0.1, "yellow")): cyl((x, 0, z), 0.29, 0.88, c, 22); [cyl((x, y, z), 0.30, 0.03, c, 22) for y in (0.28, 0.58, 0.86)]
cyl((-7.4, 0.55, -4.6), 0.28, 1.1, "blue", 18, "z"); box(-7.55, -7.25, 0.83, 1.12, -4.3, -3.9, "steel"); [cyl((-7.55, 0.14, z), 0.14, 0.06, "black", 14, "x") for z in (-4.4, -3.7)]
hx, hz = 6.2, -1.9; [box(hx + a - 0.04, hx + a + 0.04, 0.08, 0.16, hz - 0.8, hz + 0.6, "orange") for a in (-0.4, 0.4)]; box(hx - 0.44, hx + 0.44, 0.08, 0.16, hz - 0.84, hz - 0.72, "orange"); box(hx - 0.05, hx + 0.05, 0.16, 1.7, hz - 0.83, hz - 0.73, "orange"); tube([(hx, 1.68, hz - 0.78), (hx, 2.15, hz + 0.5)], 0.05, "orange"); tube([(hx, 0.9, hz - 0.7), (hx, 1.9, hz - 0.1)], 0.03, "alu"); tube([(hx, 2.13, hz + 0.5), (hx, 1.75, hz + 0.5)], 0.008, "steel", 5)
for i, (x, y, w, h, c) in enumerate(((-7.6, 1.8, 0.7, 1.0, "blue"), (-3.0, 1.75, 0.62, 0.86, "paper"), (2.0, 1.8, 0.6, 0.85, "orange"))): box(x, x + w, y, y + h, Z1 - 0.03, Z1 - 0.02, c); box(x + 0.05, x + w - 0.05, y + h * 0.35, y + h * 0.42, Z1 - 0.034, Z1 - 0.03, "white"); box(x + 0.05, x + w * 0.6, y + h * 0.20, y + h * 0.25, Z1 - 0.034, Z1 - 0.03, "white")
def solidify(name, verts, faces, ms, mats_):
    me = bpy.data.meshes.new(name); me.from_pydata(verts, [], faces); [me.materials.append(MATS[n]) for n in mats_]; me.polygons.foreach_set("material_index", ms); me.update(); o = bpy.data.objects.new(name, me); sc.collection.objects.link(o); bpy.context.view_layer.objects.active = o; [q.select_set(q == o) for q in sc.objects]; bpy.ops.object.mode_set(mode="EDIT"); bpy.ops.mesh.select_all(action="SELECT"); bpy.ops.mesh.normals_make_consistent(inside=False); bpy.ops.object.mode_set(mode="OBJECT"); return o
room = solidify("room", V, F, M, names)
def letters(s, size, y, z, m, thick=0.035, tilt=0.18):         # the name in glass tubes: only the outline of the letters
    c = bpy.data.curves.new(s, "FONT"); c.body = s; c.size = size; c.align_x = "CENTER"; c.align_y = "CENTER"; c.fill_mode = "NONE"; c.bevel_depth = thick; c.bevel_resolution = 1; c.resolution_u = 4; c.shear = tilt; c.font = bpy.data.fonts.load(FONT) if FONT else c.font; o = bpy.data.objects.new(s, c); sc.collection.objects.link(o); o.location = B((0, y, z)); o.rotation_euler = (math.pi / 2, 0, 0); bpy.context.view_layer.objects.active = o; [q.select_set(q == o) for q in sc.objects]; bpy.ops.object.convert(target="MESH"); o = bpy.context.object; o.data.materials.clear(); o.data.materials.append(MATS[m]); return o
FONT = os.environ.get("FONT", "")
signs = [letters("REDLINE", 1.35, 3.25, Z0 + 0.16, "neon"), letters("GARAGE", 0.42, 2.38, Z0 + 0.12, "neonw", 0.014)]
[q.select_set(q in signs + [room]) for q in sc.objects]; bpy.context.view_layer.objects.active = room; bpy.ops.object.join(); room = bpy.context.object
# ---- the floor by itself: you see the car in it
V, F, M, names = [], [], [], []
add([(-X, 0, Z0), (X, 0, Z0), (X, 0, Z1), (-X, 0, Z1)], [(0, 1, 2, 3)], "epoxy")
for x in (-2.15, 2.15): box(x - 0.05, x + 0.05, 0, 0.002, -3.9, 3.9, "line")
for z in (-3.9, 3.9): box(-2.15, 2.15, 0, 0.002, z - 0.05, z + 0.05, "line")
for x in (-5.4, 5.4): box(x - 0.05, x + 0.05, 0, 0.002, Z0 + 1.2, Z1 - 1.0, "rline")
for k in range(9): x = -1.9 + k * 0.45; add([(x, 0.002, 4.05), (x + 0.22, 0.002, 4.05), (x + 0.42, 0.002, 4.45), (x + 0.20, 0.002, 4.45)], [(0, 1, 2, 3)], "rline")
floor = solidify("floor", V, F, M, names)
if floor.data.polygons[0].normal.z < 0: bpy.context.view_layer.objects.active = floor; bpy.ops.object.mode_set(mode="EDIT"); bpy.ops.mesh.select_all(action="SELECT"); bpy.ops.mesh.flip_normals(); bpy.ops.object.mode_set(mode="OBJECT")
w = bpy.data.worlds.new("w"); sc.world = w; w.use_nodes = True; w.node_tree.nodes["Background"].inputs[0].default_value = (0.01, 0.012, 0.016, 1)
def unwrap(o, m=0.0015):
    [q.select_set(q == o) for q in sc.objects]; bpy.context.view_layer.objects.active = o; bpy.ops.object.mode_set(mode="EDIT"); bpy.ops.mesh.select_all(action="SELECT"); bpy.ops.mesh.quads_convert_to_tris(); bpy.ops.uv.smart_project(angle_limit=1.0, island_margin=m, area_weight=0.0, scale_to_bounds=False); bpy.ops.object.mode_set(mode="OBJECT")
def bake(o, size, file, n):
    im = bpy.data.images.new(file, size, size, float_buffer=True); im.colorspace_settings.name = "Linear Rec.709"
    for s in o.material_slots: t = s.material.node_tree.nodes.new("ShaderNodeTexImage"); t.image = im; s.material.node_tree.nodes.active = t; t.select = True
    [q.select_set(q == o) for q in sc.objects]; bpy.context.view_layer.objects.active = o; sc.cycles.samples = n; bpy.ops.object.bake(type="COMBINED", pass_filter={"EMIT", "DIRECT", "INDIRECT", "DIFFUSE"}, margin=6, use_clear=True)
    a = np.array(im.pixels[:], np.float32).reshape(size, size, 4)[::-1, :, :3]; keep(a, file, 86)
def keep(a, file, q):
    from PIL import Image; from scipy.ndimage import median_filter
    if file != "den_round": from skimage.restoration import denoise_bilateral; b = np.clip(a, 0, 1.2) ** 0.5; a = np.where(a.max(2, keepdims=True) > 1.1, a, denoise_bilateral(b.astype(np.float32), win_size=5, sigma_color=0.05, sigma_spatial=1.6, channel_axis=2) ** 2)
    a = np.clip(a * 1.5, 0, None); a = np.where(a > 0.7, 0.7 + 0.3 * (1 - np.exp(-(a - 0.7) / 0.6)), a); s = np.where(a < 0.0031308, a * 12.92, 1.055 * np.power(np.maximum(a, 1e-6), 1 / 2.4) - 0.055); Image.fromarray((np.clip(s, 0, 1) * 255).astype(np.uint8)).save(out + file + ".jpg", quality=q); print(file, a.shape, os.path.getsize(out + file + ".jpg") // 1024, "KB", flush=True)
def sweep():          # what nobody can ever see, standing inside: gone; what shines: a surface of its own
    from mathutils.bvhtree import BVHTree; import bmesh
    bm = bmesh.new(); bm.from_mesh(room.data); bmesh.ops.triangulate(bm, faces=bm.faces); bm.faces.ensure_lookup_table(); t = BVHTree.FromBMesh(bm); gone = []
    for f in bm.faces:
        c = f.calc_center_median(); n = f.normal; p = c + n * 0.002; x, y, z = p.x, p.z, -p.y
        if abs(x) > X or y > H or y < 0.012 or z < Z0 - 0.001 or z > Z1 or f.calc_area() < 1e-7: gone.append(f); continue
        hit = [t.ray_cast(c.lerp(q, k_) + n * 0.002, n, 0.035)[0] is not None for q, k_ in [(c, 0)] + [(v.co, 0.9) for v in f.verts]]
        if all(hit): gone.append(f)
    k = len(bm.faces); bmesh.ops.delete(bm, geom=gone, context="FACES"); bm.to_mesh(room.data); bm.free(); print("faces", k, "seen", len(room.data.polygons))
sweep(); GLOW = {"lamp", "strip", "warm", "neon", "neonw", "screen"}
unwrap(room, 0.0007); unwrap(floor)
# what the car sees
cam = bpy.data.cameras.new("c"); cam.type = "PANO"; cam.panorama_type = "EQUIRECTANGULAR"; co = bpy.data.objects.new("c", cam); sc.collection.objects.link(co); co.location = B((0, 0.75, 0)); co.rotation_euler = (math.pi / 2, 0, math.pi); sc.camera = co; sc.render.resolution_x = 1024; sc.render.resolution_y = 512; sc.cycles.samples = int(96 * Q); sc.cycles.use_denoising = True; sc.render.image_settings.file_format = "OPEN_EXR"; sc.render.filepath = out + "round.exr"; bpy.ops.render.render(write_still=True)
im = bpy.data.images.load(out + "round.exr"); a = np.array(im.pixels[:], np.float32).reshape(512, 1024, -1)[::-1, ::-1, :3]; keep(a, "den_round", 88); os.remove(out + "round.exr")
bake(floor, 1024, "den_floor", int(120 * Q)); bake(room, 2048, "den", int(110 * Q))
head = {}; blob = b""
for n, o in (("room", room), ("floor", floor)):
    me = o.data; uv = np.zeros(len(me.loops) * 2, np.float32); me.uv_layers.active.data.foreach_get("uv", uv); uv = uv.reshape(-1, 2); P = np.array([v.co[:] for v in me.vertices], np.float32); L = np.array([l.vertex_index for l in me.loops]); T = np.arange(len(L)).reshape(-1, 3); p = P[L]; p = np.stack([p[:, 0], p[:, 2], -p[:, 1]], 1); key = np.concatenate([np.round(p * 1000), np.round(uv * 8192)], 1).astype(np.int64); _, ix, inv = np.unique(key, axis=0, return_index=True, return_inverse=True); p = p[ix].astype("<f4"); uv = uv[ix].copy(); uv[:, 1] = 1 - uv[:, 1]; f = inv.ravel()[T].astype("<i4")
    if n == "room":          # by surface: painted light first, then what shines
        mt = np.array([p_.material_index for p_ in me.polygons]); nm = [s.material.name for s in o.material_slots]; g = np.isin(mt, [i for i, q in enumerate(nm) if q in GLOW]); col = np.array([MATS[q].node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value[:3] for q in nm], np.float32)[mt[g]]; pg = P[L][T[g]].reshape(-1, 3); pg = np.stack([pg[:, 0], pg[:, 2], -pg[:, 1]], 1).astype("<f4"); cg = np.repeat(col, 3, 0).astype("<f4"); extra = pg.tobytes() + cg.tobytes(); ng = len(pg); f = f[~g]
    head[n] = [len(blob), len(p), len(f)]; blob += p.tobytes() + uv.astype("<f4").tobytes() + f.tobytes(); print(n, len(p), len(f))
head["glow"] = [len(blob), ng, 0]; blob += extra; open(out + "den.txt", "w").write(json.dumps(head) + "\n%d\n" % len(blob) + base64.b64encode(zlib.compress(blob, 9)).decode() + "\n"); print(os.path.getsize(out + "den.txt") // 1024, "KB")
