"""Blender does the housekeeping: thinning a sculpt to a game mesh, unwrapping it."""
import bpy, numpy as np
def _to(p, t):
    me = bpy.data.meshes.new('m'); me.from_pydata(p.tolist(), [], t[:, ::-1].tolist()); me.validate(); o = bpy.data.objects.new('m', me)
    bpy.context.scene.collection.objects.link(o)
    for x in bpy.context.selected_objects: x.select_set(False)
    o.select_set(True); bpy.context.view_layer.objects.active = o; return o
def _from(o):
    me = o.data; p = np.empty(len(me.vertices) * 3, np.float32); me.vertices.foreach_get('co', p)
    me.calc_loop_triangles(); t = np.empty(len(me.loop_triangles) * 3, np.int32); me.loop_triangles.foreach_get('vertices', t); return p.reshape(-1, 3), t.reshape(-1, 3)[:, ::-1].copy()
def thin(p, t, goal):
    o = _to(p, t); m = o.modifiers.new('d', 'DECIMATE'); m.ratio = min(1, goal / len(t)); bpy.ops.object.modifier_apply(modifier='d'); out = _from(o); bpy.data.objects.remove(o); return out
def quads(p, t, goal, mirror=False):
    """Even quads that follow the form, from QuadriFlow."""
    o = _to(p, t); m = o.modifiers.new('r', 'REMESH'); m.mode = 'VOXEL'; m.voxel_size = .006; bpy.ops.object.modifier_apply(modifier='r')
    bpy.ops.object.quadriflow_remesh(mode='FACES', target_faces=goal, use_mesh_symmetry=mirror, use_preserve_boundary=True, seed=3); out = _from(o); bpy.data.objects.remove(o); return out
def unwrap(p, t, angle=66, margin=.01):
    """UVs per corner, islands packed into the unit square."""
    o = _to(p, t); bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT')
    bpy.ops.uv.smart_project(angle_limit=np.radians(angle), island_margin=margin, area_weight=.2, rotate_method='AXIS_ALIGNED'); bpy.ops.object.mode_set(mode='OBJECT')
    uv = np.empty(len(o.data.loops) * 2, np.float32); o.data.uv_layers.active.data.foreach_get('uv', uv); idx = np.empty(len(o.data.loops), np.int32); o.data.loops.foreach_get('vertex_index', idx)
    bpy.data.objects.remove(o); return uv.reshape(-1, 3, 2)[:, ::-1].copy(), idx.reshape(-1, 3)[:, ::-1].copy()
