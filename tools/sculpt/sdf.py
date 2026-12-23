"""Signed distance shapes and the ways to blend them. Points are (N,3) arrays,
x forward, y up, z to the fighter's right, in metres."""
import numpy as np

F = np.float32
def v(*a): return np.array(a, F)
def unit(a):
    a = np.asarray(a, F); return a / max(1e-9, float(np.linalg.norm(a)))
def length(a): return np.sqrt(np.einsum('ij,ij->i', a, a))
def smooth(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)
def mix(a, b, t): return a + (b - a) * t

def basis(y, x=(1, 0, 0)):
    """Rows are the local axes: y along the limb, x as close to `x` as it gets."""
    y = unit(y); x = np.asarray(x, F); x = unit(x - y * float(x @ y)); return np.stack([x, y, np.cross(x, y)])
def turn(rx=0, ry=0, rz=0):
    a, b, c = np.radians([rx, ry, rz])
    X = np.array([[1, 0, 0], [0, np.cos(a), -np.sin(a)], [0, np.sin(a), np.cos(a)]])
    Y = np.array([[np.cos(b), 0, np.sin(b)], [0, 1, 0], [-np.sin(b), 0, np.cos(b)]])
    Z = np.array([[np.cos(c), -np.sin(c), 0], [np.sin(c), np.cos(c), 0], [0, 0, 1]])
    return (Y @ Z @ X).T.astype(F)

def ball(p, c, r): return length(p - np.asarray(c, F)) - r
def egg(p, c, r, m=None):
    q = p - np.asarray(c, F)
    if m is not None: q = q @ m.T
    r = np.asarray(r, F); k0 = length(q / r); k1 = length(q / (r * r))
    return k0 * (k0 - 1) / np.maximum(k1, 1e-6)
def cone(p, a, b, ra, rb, flat=None):
    """A limb between two points. flat=(axis,scale) squeezes it sideways."""
    a = np.asarray(a, F); d = np.asarray(b, F) - a; q = p - a
    h = np.clip(q @ d / float(d @ d), 0, 1); w = q - h[:, None] * d
    if flat is not None:
        n = unit(flat[0]); s = w @ n; w = w + np.outer(s * (1 / flat[1] - 1), n)
    return length(w) - (ra + (rb - ra) * h)
def box(p, c, half, r=0.0, m=None):
    q = p - np.asarray(c, F)
    if m is not None: q = q @ m.T
    q = np.abs(q) - (np.asarray(half, F) - r)
    return length(np.maximum(q, 0)) + np.minimum(q.max(1), 0) - r
def ring(p, c, axis, R, r):
    q = p - np.asarray(c, F); n = unit(axis); h = q @ n; w = length(q - np.outer(h, n)) - R
    return np.sqrt(w * w + h * h) - r

def join(a, b, k):
    h = np.maximum(k - np.abs(a - b), 0) / k; return np.minimum(a, b) - h * h * k * 0.25
def cut(a, b, k): return -join(-a, b, k)
def common(a, b, k): return -join(-a, -b, k)
def joins(k, *ds):
    d = ds[0]
    for e in ds[1:]: d = join(d, e, k)
    return d

def slope(f, p, e=0.0008):
    k = np.array([[1, -1, -1], [-1, -1, 1], [-1, 1, -1], [1, 1, 1]], F); g = np.zeros_like(p)
    for row in k: g += row * f(p + row * e)[:, None]
    return g / np.maximum(length(g), 1e-9)[:, None]
def settle(f, p, steps=6, most=0.03):
    """Move points onto the surface along the slope."""
    p = p.astype(F).copy()
    for _ in range(steps):
        d = np.clip(f(p), -most, most); p -= slope(f, p) * d[:, None]
    return p

def shell(f, low, high, step, chunk=600000):
    """The surface as triangles, by marching cubes."""
    from skimage.measure import marching_cubes
    low = np.asarray(low, F); n = np.ceil((np.asarray(high, F) - low) / step).astype(int) + 1
    axes = [low[i] + step * np.arange(n[i], dtype=F) for i in range(3)]
    grid = np.stack(np.meshgrid(*axes, indexing='ij'), -1).reshape(-1, 3)
    out = np.concatenate([f(grid[i:i + chunk]) for i in range(0, len(grid), chunk)]).reshape(n)
    # marching_cubes winds clockwise from outside for a field that grows outward.
    p, t, _, _ = marching_cubes(out, 0.0, spacing=(step,) * 3, gradient_direction='ascent')
    return p.astype(F) + low, t.astype(np.int32)
