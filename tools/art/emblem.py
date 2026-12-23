# Turns the CR8V mark into a bevelled 3D emblem for the launcher.
#   python emblem.py app/logo.png out.json        (needs bpy, numpy, skimage)
# tools/art/emblem.gd then stores it as app/emblem.res.
import json, sys
import bpy, numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter
from skimage.measure import find_contours, approximate_polygon

src, out = sys.argv[1:3]
im = np.asarray(Image.open(src).convert('RGBA')).astype(float)
h, w = im.shape[:2]
a = np.pad(gaussian_filter(im[..., 3]/255, 1.6), 4)
bpy.ops.wm.read_factory_settings(use_empty=True)
curve = bpy.data.curves.new('mark', 'CURVE')
curve.dimensions = '2D'
curve.fill_mode = 'BOTH'
curve.extrude = .055
curve.bevel_depth = .034
curve.bevel_resolution = 1
curve.offset = -.020
for c in find_contours(a, .5):
    c = approximate_polygon(c, 1.1)[:-1] - 4
    if len(c) < 8: continue
    s = curve.splines.new('POLY')
    s.points.add(len(c) - 1)
    s.use_cyclic_u = True
    for p, (y, x) in zip(s.points, c): p.co = ((x - w/2)/w*2, (h/2 - y)/w*2, 0, 1)
ob = bpy.data.objects.new('mark', curve)
bpy.context.scene.collection.objects.link(ob)
me = ob.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh()
me.calc_loop_triangles()
v = np.array([p.co for p in me.vertices])
pos, nor, col = [], [], []
# The logo's own colours, taken from just inside its edge.
rgb = np.stack([gaussian_filter(im[..., k]*im[..., 3]/255, 4)/np.maximum(gaussian_filter(im[..., 3]/255, 4), .02) for k in range(3)], -1)/255
for t in me.loop_triangles:
    q = v[list(t.vertices)]
    n = np.cross(q[1] - q[0], q[2] - q[0])
    if np.linalg.norm(n) < 1e-9: continue
    n /= np.linalg.norm(n)
    for p in q[::-1]:            # Godot winds the other way
        pos.append([round(float(x), 4) for x in p])
        nor.append([round(float(x), 4) for x in n])
        x = int(np.clip((p[0]/2*w + w/2), 0, w - 1)); y = int(np.clip(h/2 - p[1]/2*w, 0, h - 1))
        col.append([round(float(c), 3) for c in rgb[y, x]])
json.dump(dict(pos=pos, nor=nor, col=col), open(out, 'w'))
print('triangles', len(pos)//3)
