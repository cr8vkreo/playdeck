# The photographer: karts and drivers together, drawn with Cycles, with or without a floor. Used for covers and to check a model.
import sys, os, numpy as np, bpy, math
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from mathutils import Vector
MAT = {"skin": (.55, 0, .25), "cloth": (.85, 0, .1), "gloss": (.22, 0, .5), "metal": (.16, 1, .5), "hair": (.62, 0, .35), "horn": (.25, .45, .6), "eyes": (.06, 0, .8), "paint": (.20, 0, .6), "tint": (.42, 0, .4), "rubber": (.62, 0, .3), "glow": (.4, 0, .2), "scale": (.38, 0, .4), "flat": (.9, 0, .05)}
B = lambda v: np.stack([v[:, 0], -v[:, 2], v[:, 1]], 1); hexc = lambda h: np.array([int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)])
def rot(yaw=0., pitch=0., roll=0.):
    a, b, c = np.radians((yaw, pitch, roll)); Y = np.array([[np.cos(a), 0, np.sin(a)], [0, 1, 0], [-np.sin(a), 0, np.cos(a)]]); X = np.array([[1, 0, 0], [0, np.cos(b), -np.sin(b)], [0, np.sin(b), np.cos(b)]]); Z = np.array([[np.cos(c), -np.sin(c), 0], [np.sin(c), np.cos(c), 0], [0, 0, 1]]); return Y @ X @ Z
class Stage:
    def __init__(s, world=(.30, .24, .50), power=.5): bpy.ops.wm.read_factory_settings(use_empty=True); s.S = bpy.context.scene; s.mats = {}; w = bpy.data.worlds.new("w"); w.use_nodes = True; w.node_tree.nodes["Background"].inputs[0].default_value = (*world, 1); w.node_tree.nodes["Background"].inputs[1].default_value = power; s.S.world = w; s.n = 0
    def mat(s, kind):
        if kind not in s.mats:
            m = bpy.data.materials.new(kind); m.use_nodes = True; t = m.node_tree; b = t.nodes["Principled BSDF"]; r, me, sp = MAT[kind]; b.inputs["Roughness"].default_value = r; b.inputs["Metallic"].default_value = me; b.inputs["Specular IOR Level"].default_value = sp; a = t.nodes.new("ShaderNodeVertexColor"); a.layer_name = "c"; t.links.new(a.outputs[0], b.inputs["Base Color"])
            if kind == "skin": b.inputs["Subsurface Weight"].default_value = .15; b.inputs["Subsurface Radius"].default_value = (.03, .012, .006)
            if kind in ("paint", "gloss"): b.inputs["Coat Weight"].default_value = .6; b.inputs["Coat Roughness"].default_value = .06
            if kind == "glow": t.links.new(a.outputs[0], b.inputs["Emission Color"]); b.inputs["Emission Strength"].default_value = 4.0
            s.mats[kind] = m
        return s.mats[kind]
    def add(s, parts, at=(0, 0, 0), R=np.eye(3), size=1.0, tone="ff7a2b", eyes=None, skip=()):
        for n, m in parts.items():
            m = m.item() if isinstance(m, np.ndarray) else m; kind = m["kind"]
            if n in skip: continue
            v, nn, f, c = m["v"], m["n"], m["f"], m["c"]
            if kind == "eyes":                                                   # finer, then the pupil is painted on
                for _ in range(3):
                    e = np.sort(np.concatenate([f[:, [0, 1]], f[:, [1, 2]], f[:, [2, 0]]]), 1); u, inv = np.unique(e, axis=0, return_inverse=True); inv = inv.ravel(); k = len(v); a_, b_, c_ = (inv[i * len(f):(i + 1) * len(f)] + k for i in range(3)); v = np.concatenate([v, v[u].mean(1)]); nn = np.concatenate([nn, nn[u].mean(1)]); c = np.concatenate([c, c[u].mean(1)]); f = np.concatenate([np.stack(x, 1) for x in ((f[:, 0], a_, c_), (a_, f[:, 1], b_), (c_, b_, f[:, 2]), (a_, b_, c_))])
                c = eyes(c, 1 if n.endswith("l") else -1)
            if kind in ("paint", "tint"): c = np.clip(c[:, :1] * hexc(tone), 0, 1)
            nn = nn / np.maximum(np.linalg.norm(nn, axis=1, keepdims=True), 1e-9); v = v @ (R.T * size) + np.array(at, float); nn = nn @ R.T; s.n += 1; me = bpy.data.meshes.new(f"m{s.n}"); me.from_pydata(B(v).tolist(), [], np.asarray(f).tolist()); a = me.color_attributes.new("c", "FLOAT_COLOR", "POINT"); a.data.foreach_set("color", np.column_stack([np.clip(c, 0, 1) ** 2.2, np.ones(len(c))]).ravel()); me.shade_smooth(); me.normals_split_custom_set_from_vertices(B(nn).tolist()); me.materials.append(s.mat(kind)); o = bpy.data.objects.new(me.name, me); s.S.collection.objects.link(o)
    def light(s, at, power, size, col, aim=(0, .7, 0)):
        L = bpy.data.lights.new("l", "AREA"); L.energy = power; L.size = size; L.color = col; o = bpy.data.objects.new("l", L); o.location = Vector(B(np.array([at], float))[0]); o.rotation_euler = (Vector(B(np.array([aim], float))[0]) - o.location).to_track_quat("-Z", "Y").to_euler(); s.S.collection.objects.link(o)
    def floor(s, col=(.06, .05, .09), rough=.35):
        me = bpy.data.meshes.new("floor"); q = 60; me.from_pydata([(-q, -q, 0), (q, -q, 0), (q, q, 0), (-q, q, 0)], [], [(0, 1, 2, 3)]); m = bpy.data.materials.new("f"); m.use_nodes = True; b = m.node_tree.nodes["Principled BSDF"]; b.inputs["Base Color"].default_value = (*col, 1); b.inputs["Roughness"].default_value = rough; me.materials.append(m); s.S.collection.objects.link(bpy.data.objects.new("floor", me))
    def shoot(s, out, eye, aim, size, lens=50, samples=16, clear=False, roll=0.0):
        c = bpy.data.cameras.new("c"); c.lens = lens; o = bpy.data.objects.new("c", c); o.location = Vector(B(np.array([eye], float))[0]); q = (Vector(B(np.array([aim], float))[0]) - o.location).to_track_quat("-Z", "Y"); o.rotation_euler = q.to_euler(); o.rotation_euler.rotate_axis("Z", math.radians(roll)); s.S.collection.objects.link(o); S = s.S; S.camera = o; S.render.engine = "CYCLES"; S.cycles.samples = samples; S.cycles.use_denoising = True; S.cycles.max_bounces = 5; S.render.resolution_x, S.render.resolution_y = size; S.view_settings.view_transform = "Standard"; S.render.film_transparent = clear; S.render.image_settings.color_mode = "RGBA" if clear else "RGB"; S.render.filepath = out; bpy.ops.render.render(write_still=True); bpy.data.objects.remove(o)
def studio(s): s.light((-2.6, 3.4, 3.4), 210, 2.2, (1, .96, .90)); s.light((3.2, 1.8, 2.0), 70, 2.0, (.70, .66, 1)); s.light((2.2, 2.8, -2.8), 260, 1.2, (1, .60, .25)); s.light((-2.6, 2.4, -2.6), 180, 1.2, (.66, .40, 1))
def kart(s, npz, name, tone, at=(0, 0, 0), R=np.eye(3), skip=(), steer=0., spin=0.):
    d = dict(np.load(npz, allow_pickle=True)); pick = lambda k: {n[len(k) + 1:]: m for n, m in d.items() if n.startswith(k + "/")}; s.add(pick(name), at, R, 1, tone, skip=skip)
    for sx in (-1, 1):
        for front in (1, 0): x, y, z, k = WHEELS[name][1 - front]; s.add(pick(name + "wheel"), tuple(np.array(at) + R @ np.array([sx * x, y, z])), R @ rot(steer if front else 0) @ rot(0, spin) @ (rot(180) if sx < 0 else np.eye(3)), k, tone)
WHEELS = {"kicks": ((.62, .27, .62, .90), (.62, .30, -.62, 1.0)), "boom": ((.64, .29, .60, .86), (.66, .32, -.62, .96)), "deck": ((.60, .26, .62, .95), (.60, .26, -.62, .95)), "rod": ((.60, .26, .74, .76), (.62, .34, -.60, 1.0))}   # x, y, z, size: front, back
if __name__ == "__main__":
    # shoot.py KARTDIR KART TONE OUT yaw [WxH] [samples]
    dir_, k, tone, out, yaw = sys.argv[1:6]; s = Stage(); studio(s); s.floor(); kart(s, f"{dir_}/{k}.npz", k, tone); y = math.radians(float(yaw)); size = tuple(map(int, sys.argv[6].split("x"))) if len(sys.argv) > 6 else (700, 520); s.shoot(out, (math.sin(y) * 4.6, 1.9, math.cos(y) * 4.6), (0, .55, 0), size, 62, int(sys.argv[7]) if len(sys.argv) > 7 else 12)
