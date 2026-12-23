"""Quick clay pictures through Blender, to judge a sculpt."""
import bpy, numpy as np, math
def clear():
    bpy.ops.wm.read_factory_settings(use_empty=True)
def add(name, p, t, color=(.62, .33, .19), rough=.45, smooth=True):
    me = bpy.data.meshes.new(name); me.from_pydata([(a, -c, b) for a, b, c in p.tolist()], [], t.tolist())
    if smooth: me.shade_smooth()
    o = bpy.data.objects.new(name, me); bpy.context.scene.collection.objects.link(o)
    mat = bpy.data.materials.new(name); mat.use_nodes = True; b = mat.node_tree.nodes['Principled BSDF']
    b.inputs['Base Color'].default_value = (*color, 1); b.inputs['Roughness'].default_value = rough; me.materials.append(mat); return o
def shoot(path, at, dist, yaws, size=(520, 900), lens=70, high=0.05, samples=20):
    """at: a point in game axes. yaw 0 looks at the front."""
    s = bpy.context.scene; s.render.engine = 'CYCLES'; s.cycles.samples = samples; s.cycles.use_denoising = False; s.cycles.max_bounces = 3
    s.render.resolution_x, s.render.resolution_y = size; s.view_settings.view_transform = 'Standard'
    w = bpy.data.worlds.new('w'); s.world = w; w.use_nodes = True; w.node_tree.nodes['Background'].inputs[0].default_value = (.10, .11, .16, 1)
    cam = bpy.data.objects.new('c', bpy.data.cameras.new('c')); s.collection.objects.link(cam); s.camera = cam; cam.data.lens = lens
    lamps = []
    for e, off, col, big in ((60, .75, (1, .95, .88), .9), (26, -1.2, (.55, .7, 1), 1.5), (55, 2.6, (1, .9, .8), .7)):
        l = bpy.data.lights.new('l', 'AREA'); l.energy = e; l.color = col; l.size = big; o = bpy.data.objects.new('l', l); s.collection.objects.link(o); lamps.append((o, off))
    from mathutils import Vector
    c = Vector((at[0], -at[2], at[1])); out = []
    for yaw in yaws:
        a = math.radians(yaw)
        def put(o, ang, r, h):
            o.location = c + Vector((r * math.cos(ang), r * math.sin(ang), h)); o.rotation_euler = (c - o.location).to_track_quat('-Z', 'Y').to_euler()
        put(cam, a, dist, dist * high)
        for o, off in lamps: put(o, a + off, 2.4, 1.5)
        s.render.filepath = f'{path}_{yaw}.png'; bpy.ops.render.render(write_still=True); out.append(s.render.filepath)
    from PIL import Image
    ims = [Image.open(x).convert('RGB') for x in out]; W = Image.new('RGB', (size[0] * len(ims), size[1]))
    for i, im in enumerate(ims): W.paste(im, (i * size[0], 0))
    W.save(path + '.png')
