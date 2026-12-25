# Pictures of Knox: poses him and draws him.   look.py IN.npz OUT.png POSE yaw,pitch,dist,height [WxH] [samples]
import sys, numpy as np, bpy, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import knox as K
from mathutils import Matrix, Quaternion, Vector
# bone: turns about x, y, z in degrees, in the frame of the whole body (arms out, face to +z)
def fists(s, a, skip=()):
    g = 1 if s == "l" else -1; d = {}
    for b, k in (("fing", 80), ("tips", 92), ("index", 80), ("index2", 92)):
        if b not in skip: d[f"{b}_{s}"] = (0, 0, -g * a * k)
    if "thumb" not in skip: d[f"thumb_{s}"] = (0, g * a * 42, -g * a * 30)
    return d
POSES = {
 "out": {},
 "stand": {"upperarm_l": (0, -8, -66), "lowerarm_l": (0, -28, -8), "upperarm_r": (0, 8, 66), "lowerarm_r": (0, 28, 8), "thigh_l": (0, 0, 5), "thigh_r": (0, 0, -5), "foot_l": (0, 14, -5), "foot_r": (0, -14, 5), **fists("l", .45), **fists("r", .45)},
 "cool": {"pelvis": (0, -10, 3), "spine_02": (-3, -4, -4), "spine_03": (0, -4, -3), "Head": (0, 14, 6), "upperarm_l": (0, 4, -62), "lowerarm_l": (0, -96, 14), "upperarm_r": (-8, 12, 58), "lowerarm_r": (0, 44, 14), "thigh_l": (-6, 0, 10), "calf_l": (8, 0, 0), "foot_l": (0, 34, -13), "thigh_r": (4, 0, -9), "foot_r": (-4, -10, 6), "quiff": (-6, 0, 0), "brow_l": (0, 0, 8), "brow_r": (0, 0, 4), **fists("l", .8, ("thumb",)), "thumb_l": (0, -20, 40), **fists("r", .5)},
}
def posed(d, pose):
    N = K.NAMES; rot = {b: np.eye(3) for b in N}; G = {}
    for b, (x, y, z) in pose.items():
        x, y, z = np.radians((x, y, z)); rot[b] = K.turn(z=z) @ K.turn(x=0, y=y, z=0) @ K.turn(x=x)
    for b in N:
        up, at = K.J[b]
        if up is None: G[b] = (rot[b], at)
        else: R, o = G[up]; G[b] = (R @ rot[b], R @ (at - K.J[up][1]) + o)
    Rs = np.array([G[b][0] for b in N]); T = np.array([G[b][1] - G[b][0] @ K.J[b][1] for b in N]); out = {}
    for n, m in d.items():
        m = m.item(); w = m["w"]; v = np.einsum("ij,jkl,il->ik", w, Rs, m["v"]) + w @ T; nn = np.einsum("ij,jkl,il->ik", w, Rs, m["n"]); out[n] = m | {"v": v, "n": nn / np.linalg.norm(nn, axis=1, keepdims=True)}
    low = min(m["v"][:, 1].min() for m in out.values())
    for m in out.values(): m["v"][:, 1] -= low
    return out
MAT = {"skin": (.55, 0, .25), "cloth": (.85, 0, .1), "gloss": (.28, 0, .5), "metal": (.22, 1, .5), "hair": (.62, 0, .35), "horn": (.27, .35, .6), "eyes": (.06, 0, .8)}
def material(kind, look=(0, 0), lid=.15):
    m = bpy.data.materials.new(kind); m.use_nodes = True; t = m.node_tree; b = t.nodes["Principled BSDF"]; r, me, sp = MAT[kind]; b.inputs["Roughness"].default_value = r; b.inputs["Metallic"].default_value = me; b.inputs["Specular IOR Level"].default_value = sp
    a = t.nodes.new("ShaderNodeVertexColor"); a.layer_name = "c"; t.links.new(a.outputs[0], b.inputs["Base Color"])
    if kind == "skin": b.inputs["Subsurface Weight"].default_value = .15; b.inputs["Subsurface Radius"].default_value = (.03, .012, .006)
    return m
def eyecol(c, g, look, lid):
    p = c[:, :2] * 2 - 1; out = np.tile([.96, .95, .92], (len(p), 1)); q = p * [.77, 1] - np.array(look) - [-.10 * g, -.04]; d = np.linalg.norm(q, axis=1); lin = lambda a, b, x: np.clip((x - a) / (b - a), 0, 1)[:, None]
    ir = np.array([1.0, .62, .05]) * .55 + np.array([.55, .30, .02]) * lin(.5, -.4, q[:, 1]) ; out = np.where(d[:, None] < .50, np.array([.16, .06, .02]), out); out = np.where(d[:, None] < .455, ir, out); out = np.where(d[:, None] < .255, np.array([.02, .012, .02]), out)
    for a, r in (((-.15, .19), .115), ((.14, -.15), .05)): out = np.where((np.linalg.norm(q - a, axis=1) < r)[:, None], 1.0, out)
    lid = lid * (1.3 if g < 0 else .5); top = 1 - lid * 2 - .05 * p[:, 0] * g; shut = p[:, 1] > top; out = np.where(shut[:, None], K.FACE * .93, out); return np.where((np.abs(p[:, 1] - top) < .075)[:, None], K.WOOL * .8, out)
def scene(d, cam, size, samples, out, back=((.22, .08, .55), (.95, .50, .10)), look=(0, 0), lid=.15):
    bpy.ops.wm.read_factory_settings(use_empty=True); S = bpy.context.scene; mats = {k: material(k) for k in MAT}; toB = lambda v: np.stack([v[:, 0], -v[:, 2], v[:, 1]], 1)
    for n, m in d.items():
        me = bpy.data.meshes.new(n); me.from_pydata(toB(m["v"]).tolist(), [], m["f"].tolist()); c = m["c"]
        if m["kind"] == "eyes":                                                  # drawn finer than the points lie
            f = m["f"]; q = m["v"]; nn = m["n"]
            for _ in range(3):
                e = np.sort(np.concatenate([f[:, [0, 1]], f[:, [1, 2]], f[:, [2, 0]]]), 1); u, inv = np.unique(e, axis=0, return_inverse=True); inv = inv.ravel(); k = len(q); a_, b_, c_ = (inv[i * len(f):(i + 1) * len(f)] + k for i in range(3)); q = np.concatenate([q, q[u].mean(1)]); nn = np.concatenate([nn, nn[u].mean(1)]); c = np.concatenate([c, c[u].mean(1)]); f = np.concatenate([np.stack(x, 1) for x in ((f[:, 0], a_, c_), (a_, f[:, 1], b_), (c_, b_, f[:, 2]), (a_, b_, c_))])
            nn /= np.linalg.norm(nn, axis=1, keepdims=True); m = m | {"v": q, "n": nn, "f": f}; bpy.data.meshes.remove(me); me = bpy.data.meshes.new(n); me.from_pydata(toB(q).tolist(), [], f.tolist()); c = eyecol(c, 1 if n.endswith("l") else -1, look, lid)
        at = me.color_attributes.new("c", "FLOAT_COLOR", "POINT"); at.data.foreach_set("color", np.column_stack([c ** 2.2, np.ones(len(c))]).ravel()); me.shade_smooth(); me.normals_split_custom_set_from_vertices(toB(m["n"]).tolist()); me.materials.append(mats[m["kind"]]); o = bpy.data.objects.new(n, me); S.collection.objects.link(o)
    fl = bpy.data.meshes.new("floor"); s = 90; fl.from_pydata([(-s, -s, 0), (s, -s, 0), (s, s, 0), (-s, s, 0)], [], [(0, 1, 2, 3)]); fm = bpy.data.materials.new("f"); fm.use_nodes = True; fb = fm.node_tree.nodes["Principled BSDF"]; fb.inputs["Base Color"].default_value = (*back[0], 1); fb.inputs["Roughness"].default_value = .35; fl.materials.append(fm); S.collection.objects.link(bpy.data.objects.new("floor", fl))
    w = bpy.data.worlds.new("w"); w.use_nodes = True; w.node_tree.nodes["Background"].inputs[0].default_value = (.30, .22, .55, 1); w.node_tree.nodes["Background"].inputs[1].default_value = .55; S.world = w
    for loc, e, sz, col in (((-1.8, -2.6, 2.6), 95, 1.6, (1, .95, .88)), ((2.4, -1.2, 1.4), 34, 1.6, (.62, .60, 1)), ((1.4, 2.0, 2.2), 130, .9, (1, .62, .25)), ((-1.8, 1.8, 1.8), 90, .9, (.70, .40, 1))):
        L = bpy.data.lights.new("l", "AREA"); L.energy = e; L.size = sz; L.color = col; o = bpy.data.objects.new("l", L); o.location = loc; o.rotation_euler = (Vector((0, 0, .8)) - Vector(loc)).to_track_quat("-Z", "Y").to_euler(); S.collection.objects.link(o)
    yaw, pitch, dist, high = cam; y, p = np.radians((yaw, pitch)); c = bpy.data.cameras.new("c"); c.lens = 70; co = bpy.data.objects.new("c", c); aim = Vector((0, 0, high)); co.location = aim + Vector((np.sin(y) * np.cos(p), -np.cos(y) * np.cos(p), np.sin(p))) * dist; co.rotation_euler = (aim - co.location).to_track_quat("-Z", "Y").to_euler(); S.collection.objects.link(co); S.camera = co
    S.render.engine = "CYCLES"; S.cycles.samples = samples; S.cycles.use_denoising = True; S.cycles.max_bounces = 4; S.render.resolution_x, S.render.resolution_y = size; S.view_settings.view_transform = "Standard"; S.render.filepath = out; bpy.ops.render.render(write_still=True)
if __name__ == "__main__":
    d = dict(np.load(sys.argv[1], allow_pickle=True)); d = posed(d, POSES[sys.argv[3]]); size = tuple(int(x) for x in (sys.argv[5] if len(sys.argv) > 5 else "480x640").split("x")); scene(d, tuple(float(x) for x in sys.argv[4].split(",")), size, int(sys.argv[6]) if len(sys.argv) > 6 else 12, sys.argv[2])
