"""Soft solids for figures: shapes that melt into each other, turned into meshes.

A figure is a list of layers (skin, jacket, hair ...). A layer is one solid made
of simple shapes; each becomes a mesh of its own, so the borders between cloth
and skin are sharp. Units: the fighter's height is 1. Y is up, the face looks
along +Z and the right hand is on the side of -X.
"""
import numpy as np
from skimage.measure import marching_cubes

V = lambda *a: np.array(a, float)

# ---- Shapes: points in, distances out ---------------------------------------
def cone(a, b, r1, r2=None):
    """A bone with a radius at each end."""
    a, b, r2 = V(*a), V(*b), r1 if r2 is None else r2; d = b - a; l2 = max(1e-9, d @ d)
    def f(p):
        k = np.clip((p - a) @ d / l2, 0, 1); return np.linalg.norm(p - a - k[:, None] * d, axis=1) - (r1 + (r2 - r1) * k)
    f.box = (np.minimum(a - r1, b - r2), np.maximum(a + r1, b + r2)); return f

def turn(x=0, y=0, z=0):
    cx, sx, cy, sy, cz, sz = np.cos(x), np.sin(x), np.cos(y), np.sin(y), np.cos(z), np.sin(z)
    return V([1, 0, 0], [0, cx, -sx], [0, sx, cx]) if not (y or z) else np.array([[cz, -sz, 0], [sz, cz, 0], [0, 0, 1]]) @ np.array([[cy, 0, sy], [0, 1, 0], [-sy, 0, cy]]) @ np.array([[1, 0, 0], [0, cx, -sx], [0, sx, cx]])

def egg(c, r, rot=None):
    c, r = V(*c), V(*r); m = np.eye(3) if rot is None else rot
    def f(p):
        q = (p - c) @ m; k0 = np.linalg.norm(q / r, axis=1); k1 = np.linalg.norm(q / (r * r), axis=1); return k0 * (k0 - 1) / np.maximum(k1, 1e-6)
    e = np.abs(m) @ r; f.box = (c - e, c + e); return f

def box(c, h, rnd=0.01, rot=None):
    c, h = V(*c), V(*h); m = np.eye(3) if rot is None else rot
    def f(p):
        q = np.abs((p - c) @ m) - (h - rnd); return np.linalg.norm(np.maximum(q, 0), axis=1) + np.minimum(q.max(1), 0) - rnd
    e = np.abs(m) @ h; f.box = (c - e, c + e); return f

def ring(c, big, small, rot=None, flat=1.0):
    """A torus lying in the XZ plane."""
    c = V(*c); m = np.eye(3) if rot is None else rot
    def f(p):
        q = (p - c) @ m; a = np.hypot(q[:, 0], q[:, 2] / 1.0) - big; return np.hypot(a, q[:, 1] / flat) - small
    e = np.abs(m) @ V(big + small, small * max(1, flat), big + small); f.box = (c - e, c + e); return f

def tube(points, radii):
    parts = [cone(points[i], points[i + 1], radii[i], radii[i + 1]) for i in range(len(points) - 1)]
    def f(p): return np.min([q(p) for q in parts], axis=0)
    f.box = (np.min([q.box[0] for q in parts], axis=0), np.max([q.box[1] for q in parts], axis=0)); return f

def lathe(rings, c=(0, 0, 0), flat=1.0, rot=None):
    """Turned round Y: [[height, radius], ...], flattened from front to back."""
    c = V(*c); rr = V(*rings) if False else np.array(rings, float); m = np.eye(3) if rot is None else rot
    def f(p):
        q = (p - c) @ m; rad = np.hypot(q[:, 0], q[:, 2] / flat); y = q[:, 1]
        want = np.interp(y, rr[:, 0], rr[:, 1]); d = (rad - want) * min(1.0, flat) * 0.85
        return np.maximum(d, np.maximum(rr[0, 0] - y, y - rr[-1, 0]))
    big = rr[:, 1].max(); e = V(big, 0, big * flat); lo = V(-big, rr[0, 0], -big * flat); hi = V(big, rr[-1, 0], big * flat); r = np.abs(m) @ np.maximum(np.abs(lo), np.abs(hi)); f.box = (c - r, c + r); return f

def melt(a, b, k):
    if k <= 0: return np.minimum(a, b)
    h = np.maximum(k - np.abs(a - b), 0) / k; return np.minimum(a, b) - h * h * k * 0.25

class Layer:
    """slot: which colour of the outfit. gloss: 0 cloth, 0.5 leather, 1 metal.
    bones: the ones it may follow. step: how fine it is meshed. thin: outline width."""
    def __init__(self, name, slot, bones, step=0.011, gloss=0.0, ink=1.0, tris=1200):
        self.name, self.slot, self.bones, self.step, self.gloss, self.ink, self.tris = name, slot, bones, step, gloss, ink, tris; self.ops = []; self.folds = None; self.tint = None
    def add(self, f, k=0.03): self.ops.append(('+', f, k)); return self
    def cut(self, f, k=0.01): self.ops.append(('-', f, k)); return self
    def both(self, make, k=0.03, cut=False):
        """The same on either side: make(side) with side -1 (right) and 1 (left)."""
        for s in (-1, 1): (self.cut if cut else self.add)(make(s), k)
        return self
    def at(self, p):
        d = np.full(len(p), 9.0)
        for op, f, k in self.ops: d = melt(d, f(p), k) if op == '+' else -melt(-d, f(p), k)
        if self.folds is not None: d = d + self.folds(p)
        return d
    def slope(self, p, e=0.0025):
        g = np.stack([self.at(p + V(*(e if i == a else 0 for i in range(3)))) - self.at(p - V(*(e if i == a else 0 for i in range(3)))) for a in range(3)], 1); return g / np.maximum(np.linalg.norm(g, axis=1, keepdims=True), 1e-9)
    def mesh(self):
        adds = [f.box for op, f, k in self.ops if op == '+']; pad = self.step * 2.5 + 0.012; lo = np.min([b[0] for b in adds], 0) - pad; hi = np.max([b[1] for b in adds], 0) + pad
        n = np.ceil((hi - lo) / self.step).astype(int) + 1; axes = [lo[i] + np.arange(n[i]) * self.step for i in range(3)]
        g = np.stack(np.meshgrid(*axes, indexing='ij'), -1).reshape(-1, 3); d = np.concatenate([self.at(g[i:i + 200000]) for i in range(0, len(g), 200000)]).reshape(n)
        if d.min() >= 0 or d.max() <= 0: raise ValueError(f'nothing to see: {self.name} {d.min():.4f} {d.max():.4f} {lo} {hi}')
        v, t, _, _ = marching_cubes(d, 0.0, spacing=(self.step,) * 3); v = v + lo
        return v, t[:, ::-1].copy()

def thin_out(v, t, want):
    """Fewer triangles, same shape."""
    if len(t) <= want: return v, t
    import bpy
    me = bpy.data.meshes.new('m'); me.from_pydata(v.tolist(), [], t.tolist()); ob = bpy.data.objects.new('m', me); bpy.context.collection.objects.link(ob)
    mod = ob.modifiers.new('d', 'DECIMATE'); mod.ratio = want / len(t); ev = ob.evaluated_get(bpy.context.evaluated_depsgraph_get()); out = ev.to_mesh(); out.calc_loop_triangles()
    nv = np.array([x.co[:] for x in out.vertices]); nt = np.array([x.vertices[:] for x in out.loop_triangles]); bpy.data.objects.remove(ob); return nv, nt
