"""The fighters of CR8V Clash. Every costume, face and head of hair is our own;
the bodies under them are cast by mould.py from a CC0 human."""
import numpy as np
from solid import *
from mould import Mould

HAND = ['uarm', 'farm', 'hand', 'fing', 'tips']; LEG = ['hip', 'thigh', 'shin', 'foot', 'toe']; TRUNK = ['hip', 'belly', 'chest']; PI = np.pi

class Figure:
    """Joints in the resting pose: arms straight out, legs straight down. `tall`, `broad`, `deep`: of the head."""
    def __init__(self, name, look, tall=0.084, broad=0.066, deep=0.074, **k):
        self.name = name; self.layers = []; self.chains = []; m = self.m = Mould(look, **k); d = self.dim = {a: round(float(b), 5) for a, b in m.dim.items()}; hip, belly, chest, neck, head, wide, uarm, farm, leg_w, thigh, shin, hand, foot = (d[q] for q in 'hip belly chest neck head wide uarm farm legw thigh shin hand foot'.split())
        j = self.joints = dict(hip=V(0, hip, 0), belly=V(0, belly, 0), chest=V(0, chest, 0), neck=V(0, neck, 0), head=V(0, head, 0)); self.ends = dict(hip=V(0, hip - 0.03, 0), belly=V(0, chest, 0), chest=V(0, neck - 0.03, 0), neck=V(0, head, 0), head=V(0, head + 0.10, 0)); sh = self.sh = neck - 0.035
        for n, s in (('r', -1), ('l', 1)):
            j['uarm' + n] = V(s * wide, sh, 0); j['farm' + n] = V(s * (wide + uarm), sh, 0); w = wide + uarm + farm; j['hand' + n] = V(s * w, sh, 0); j['fing' + n] = V(s * (w + hand * 1.15), sh, 0); j['tips' + n] = V(s * (w + hand * 1.95), sh, 0)
            for a, b in (('uarm', 'farm'), ('farm', 'hand'), ('hand', 'fing'), ('fing', 'tips')): self.ends[a + n] = j[b + n]
            self.ends['tips' + n] = V(s * (w + hand * 2.8), sh, 0)
            j['thigh' + n] = V(s * leg_w, hip - 0.02, 0); j['shin' + n] = V(s * leg_w, hip - 0.02 - thigh, 0); y = hip - 0.02 - thigh - shin; j['foot' + n] = V(s * leg_w, y, 0); j['toe' + n] = V(s * leg_w, y - 0.03, foot * 0.75)
            for a, b in (('thigh', 'shin'), ('shin', 'foot'), ('foot', 'toe')): self.ends[a + n] = j[b + n]
            self.ends['toe' + n] = V(s * leg_w, y - 0.03, foot * 1.3)
        self.ankle = y; self.xe = wide + uarm; self.xw = self.xe + farm; self.knee = hip - 0.02 - thigh
        self.names = ['hip', 'belly', 'chest', 'neck', 'head'] + [b + n for n in 'rl' for b in HAND] + [b + n for n in 'rl' for b in LEG[1:]]
        self.face_size = (broad, tall, deep); self.hc = V(0, neck + 0.010 + tall * 0.98, 0.012); self.cloth = m.body.soft(0.011); self.cut_ = m.body.sharp(0.016, 0.9)
    def layer(self, name, slot, bones, **k):
        out = []
        for b in bones: out += [b] if b in self.joints else [b + 'r', b + 'l']
        l = Layer(name, slot, out, **k); l.ride = None; self.layers.append(l); return l
    def chain(self, name, points, holds):
        """A row of bones that swings behind `holds`."""
        first = len(self.names)
        for i in range(len(points) - 1):
            n = f'{name}{i}'; self.names.append(n); self.joints[n] = V(*points[i]); self.ends[n] = V(*points[i + 1])
        self.chains.append(dict(first=first, n=len(points) - 1, holds=holds)); return [f'{name}{i}' for i in range(len(points) - 1)]
    # ---- Cut from the body
    def zone(self, y0=-9, y1=9, x0=-9, x1=9, z0=-9, z1=9, also=None):
        def z(p):
            a = np.abs(p[:, 0]); d = np.max([y0 - p[:, 1], p[:, 1] - y1, x0 - a, a - x1, z0 - p[:, 2], p[:, 2] - z1], axis=0); return np.maximum(d, also(p)) if also else d
        r = self.xw + 0.03; X = min(x1, r); z.box = (V(-X, max(y0, 0), max(z0, -0.13)), V(X, min(y1, 0.96), min(z1, 0.17))); return z
    def over(self, out, z, base=None):
        b = base or self.cloth
        def f(p): return np.maximum(b(p) - (out(p) if callable(out) else out), z(p))
        f.box = z.box; return f
    def wear(self, name, slot, bones, out, z, base=None, **k): l = self.layer(name, slot, bones, **k); l.add(self.over(out, z, base), 0); return l
    def belt(self, l, y, h, out, tilt=0.0, x1=0.20): z = self.zone(x1=x1); g = lambda p: np.maximum(np.abs(p[:, 1] - y - tilt * p[:, 0]) - h, np.abs(p[:, 0]) - x1); g.box = (V(-x1, y - h - abs(tilt) * x1, -0.13), V(x1, y + h + abs(tilt) * x1, 0.16)); return l.add(self.over(out, g), 0)

# ---- Parts most of them share ------------------------------------------------
def skin(f, y0=0.5, x1=9.0, **k): return f.wear('skin2', 3, TRUNK + ['neck', 'head', 'uarm', 'farm', 'hand'], 0.0, f.zone(y0=y0, y1=f.hc[1] - 0.03, x1=min(x1, f.xw + 0.015)), f.cut_, **{**dict(step=0.0082, tris=4200), **k})

def hands(f, slot, r, gloss=0.0, long=1.0):
    """Palm, four fingers in two joints, a thumb."""
    J = f.joints; l = f.layer('hand', slot, ['farm', 'hand', 'fing', 'tips'], step=0.0058, gloss=gloss, tris=1700, ink=0.8)
    for n, s in (('r', -1), ('l', 1)):
        w, k = J['hand' + n], J['fing' + n]; y = w[1]
        l.add(cone(w - V(s * r * 0.5, 0, 0), w + V(s * r * 0.35, 0, 0), r * 0.62, r * 0.68), 0.01); l.add(box((w + k) / 2 + V(s * r * 0.12, 0, 0), (r * 0.76, r * 0.40, r * 0.90), r * 0.30), r * 0.5)
        for i in range(4):
            z = (i - 1.5) * r * 0.47; ln = [0.86, 1.0, 0.95, 0.76][i] * r * long; a = k + V(-s * r * 0.1, r * 0.02, -z); b = a + V(s * ln, 0, -z * 0.05); c = b + V(s * ln * 0.80, -r * 0.03, 0); l.add(cone(a, b, r * 0.27, r * 0.245), r * 0.10); l.add(cone(b, c, r * 0.245, r * 0.19), 0.0)
        a = w + V(s * r * 0.35, -r * 0.05, r * 0.62); b = a + V(s * r * 0.55, -r * 0.18, r * 0.52); l.add(cone(a, b, r * 0.32, r * 0.28), r * 0.25); l.add(cone(b, b + V(s * r * 0.55, -r * 0.10, r * 0.02), r * 0.28, r * 0.20), 0.0)
    return l

def head(f, slot=3, jaw=0.80, chin=0.30, ear=0.021, nose=0.0125, cheek=0.0):
    """A drawn-looking head: round above, cut narrow below, a small sharp nose."""
    w, t, d = f.face_size; c = f.hc; l = f.layer('skin', slot, ['head'], step=0.0068, tris=2600)
    l.add(egg(c + V(0, 0.018, -0.008), (w, t * 0.86, d)), 0); l.add(egg(c + V(0, -t * 0.36, d * 0.14), (w * jaw * 1.06, t * 0.46, d * 0.80)), 0.035)
    l.add(tube([c + V(-w * jaw * 0.70, -t * 0.56, -d * 0.10), c + V(-w * chin * 0.62, -t * 0.88, d * 0.52), c + V(w * chin * 0.62, -t * 0.88, d * 0.52), c + V(w * jaw * 0.70, -t * 0.56, -d * 0.10)], [w * 0.24, w * 0.17, w * 0.17, w * 0.24]), 0.035)
    if cheek: l.both(lambda s: egg(c + V(s * w * 0.62, -t * 0.30, d * 0.52), (w * 0.26, t * 0.16, d * 0.26)), cheek)
    l.both(lambda s: egg(c + V(s * w * 0.99, -t * 0.12, -d * 0.05), (ear * 0.38, ear, ear * 0.62), turn(0, s * 0.35, 0)), 0.006)
    l.add(tube([c + V(0, -t * 0.02, d * 0.90), c + V(0, -t * 0.29, d * 1.03)], [nose * 0.40, nose * 0.62]), 0.014); l.add(egg(c + V(0, -t * 0.31, d * 0.99), (nose * 0.80, nose * 0.62, nose * 0.80)), 0.008)
    f.face = l; return l

def shoe(l, f, long, wide, tall, toe=1.0, shaft=0.0, out=0.008):
    for n, s in (('r', -1), ('l', 1)):
        a = f.joints['foot' + n]; top = max(tall * 1.5, a[1])
        l.add(egg(V(a[0], 0.56 * tall, long * 0.52), (wide * toe, tall * 0.58, long * 0.44)), 0.0); l.add(egg(V(a[0], 0.62 * tall, -long * 0.02), (wide * 0.86, tall * 0.72, long * 0.34)), 0.03); l.add(cone(V(a[0], tall * 0.7, 0.002), V(a[0], top, -0.004), wide * 0.80, wide * 0.74), 0.025)
        l.cut(box(V(a[0], -0.10, 0.03), (0.3, 0.10, 0.4), 0.002), 0.004)
    if shaft: l.add(f.over(out, f.zone(y0=top - 0.02, y1=shaft, x1=0.16)), 0.012)
    return l

def sole(f, slot, long, wide, tall, **k):
    l = f.layer('sole', slot, ['foot', 'toe'], step=0.0078, tris=640, **k)
    for n in 'rl': x = f.joints['foot' + n][0]; l.add(box(V(x, tall * 0.5, long * 0.62), (wide * 1.08, tall * 0.5, long * 0.37), tall * 0.45), 0); l.add(box(V(x, tall * 0.5, long * 0.02), (wide * 0.92, tall * 0.5, long * 0.40), tall * 0.45), 0.03)
    return l

def baggy(f, l, top, full=0.016, tight=0.004, hem=None, stack=0.012):
    """Wide trousers: loose on the thigh, over the knee, gathered above the ankle."""
    k, a = f.knee, f.ankle; hem = a + 0.045 if hem is None else hem
    def out(p): y = p[:, 1]; u = np.clip((y - hem) / (f.dim['hip'] - hem), 0, 1); return tight + full * np.interp(u, [0, 0.08, 0.20, 0.45, 0.62, 0.88, 1.0], [0.05, 0.75, 1.05, 0.70, 0.95, 0.62, 0.0]) + 0.0
    l.add(f.over(out, f.zone(y0=hem, y1=top, x1=0.19)), 0); s0 = f.dim['legw']
    l.folds = creases([((s * s0, k + 0.01, 0.03), 0.06, 170, (0, 1, 0.5)) for s in (-1, 1)] + [((s * s0, hem + 0.045, 0.0), 0.05, 200, (0, 1, 0.1)) for s in (-1, 1)] + [((s * s0 * 0.7, f.dim['hip'] - 0.05, 0.05), 0.05, 150, (s, 1, 0)) for s in (-1, 1)], 0.0032); return l

def creases(places, amp):
    """Folds in cloth, strongest near the given points."""
    def f(p):
        out = np.zeros(len(p))
        for q, r, freq, way in places:
            d = np.linalg.norm(p - V(*q), axis=1); w = np.exp(-(d / r) ** 2); u = (p - V(*q)) @ V(*way); out += w * np.sin(u * freq + 2.2 * np.sin(p[:, 0] * 31 + p[:, 2] * 27))
        return out * amp
    return f

def lock(l, pts, radii, k=0.010): l.add(tube([V(*p) for p in pts], radii), k)
def spike(l, a, way, long, r, droop=0.0, flat=1.0, k=0.012):
    """A lock of hair that starts thick, bends and ends in a point."""
    a, d = V(*a), V(*way); d = d / np.linalg.norm(d); pts = [a + d * long * t - V(0, droop * long * t * t, 0) for t in (0, 0.35, 0.68, 1.0)]; l.add(tube(pts, [r, r * 0.86, r * 0.50, 0.0025]), k)

def drape(f, name, slot, y0, y1, r0, r1, flat, holds, chains=6, seg=4, gap=0.5, thick=0.005, wave=0.012, waves=9, back=False, z=0.0, step=0.0088, tris=2600, dip=None, slit=(), round_=0.0, **k):
    """Cloth that hangs all the way round (a coat) or down the back (a cape), carried by several chains."""
    span = PI - gap; an = lambda p: np.arctan2(p[:, 0], -(p[:, 2] - z) / flat); mid = np.linspace(-span * 0.90, span * 0.90, chains); yy = np.linspace(y0, y1, seg + 1); bones = []
    want = lambda y: r0 + (r1 - r0) * np.clip((y0 - y) / (y0 - y1), 0, 1.1) ** 0.85
    for i, a in enumerate(mid): bones.append(f.chain(f'{name}{"abcdefghij"[i]}', [(np.sin(a) * want(y), y, z - np.cos(a) * want(y) * flat) for y in yy], holds))
    def g(p):
        a = an(p); y = p[:, 1]; t = np.clip((y0 - y) / (y0 - y1), 0, 1); rad = np.hypot(p[:, 0], (p[:, 2] - z) / flat); w = want(y) * (1 - 0.55 * np.clip(1 - (y0 - y) / round_, 0, 1) ** 2.2 if round_ else 1.0) + wave * t ** 0.7 * np.sin(a * waves) + wave * 0.4 * t * np.sin(a * waves * 2.3 + 1); lean = np.sqrt((np.cos(a) * flat) ** 2 + np.sin(a) ** 2); d = (np.abs(rad - w) * lean - thick) * 0.80
        low = y1 + (dip(a) if dip else 0.0); d = np.maximum(d, np.maximum(y - y0, low - y)); d = np.maximum(d, (np.abs(a) - span) * np.maximum(rad, 0.02))
        for q, h in slit: d = np.maximum(d, np.minimum((0.018 - np.abs(a - q) * rad), 0.09) - np.maximum(y - h, 0) * 1.0 - 0.0)
        return d
    R = max(r0, r1) + wave * 1.5 + thick; g.box = (V(-R, y1 - 0.01, z - R * flat), V(R, y0, z + (R * flat if gap < PI / 2 else 0.02))); l = f.layer(name, slot, [holds] + sum(bones, []), step=step, tris=tris, **k); l.add(g, 0)
    idx = np.array([[f.names.index(b) for b in q] for q in bones])
    def ride(p):
        a = np.interp(an(p), mid, np.arange(chains)); i = np.clip(np.floor(a).astype(int), 0, chains - 2); u = a - i; t = np.clip((y0 - p[:, 1]) / (y0 - y1) * seg - 0.5, 0, seg - 1.0001); n = np.floor(t).astype(int); v = t - n; n2 = np.minimum(n + 1, seg - 1)
        return np.stack([idx[i, n], idx[i, n2], idx[i + 1, n], idx[i + 1, n2]], 1), np.stack([(1 - u) * (1 - v), (1 - u) * v, u * (1 - v), u * v], 1)
    l.ride = ride; return l, bones, ride

def tresses(f, name, slot, pts, radii, holds='head', side=0.0, strands=5, tris=1500, gloss=0.35, step=0.0080):
    """Long hair: one chain, several locks laid round it that end at different heights."""
    pts = [V(*p) for p in pts]; bones = f.chain(name, pts, holds); l = f.layer(name, slot, [holds] + bones, step=step, gloss=gloss, tris=tris); rng = np.random.RandomState(len(name) + strands)
    for i in range(strands):
        a = i / strands * 2 * PI + 0.4; cut = 1.0 - 0.26 * rng.rand() * (i > 0); m = max(3, int(round(len(pts) * cut))); q = []
        for t in range(m): r = radii[t] * 0.75; q.append(pts[t] + V(np.cos(a) * r * (1.0 + side), 0, np.sin(a) * r * 0.62))
        rr = [radii[t] * 0.62 for t in range(m)]; rr[-1] = 0.003; l.add(tube(q, rr), 0.008)
    return l

def scarf(f, slot, y, r, fat, tilt=0.15, up=0.0, tris=1500):
    l = f.layer('scarf', slot, ['chest', 'neck'], step=0.0078, tris=tris); l.add(ring((0, y, 0.004), r, fat, turn(tilt, 0, 0), 1.25), 0); l.add(ring((0, y - fat * 1.1, 0.008), r * 1.16, fat * 0.92, turn(tilt * 1.6, 0.4, 0.06), 1.1), 0.005)
    l.folds = lambda p: 0.0030 * np.sin(np.arctan2(p[:, 0], p[:, 2]) * 7 + p[:, 1] * 230); return l

def ribbon(f, name, slot, a, way, n=5, long=0.08, wide=0.024, holds='chest', tris=620):
    """A flat tail of cloth that flies behind."""
    pts = [V(*a) + V(*way) * long * i for i in range(n)]; bones = f.chain(name, [tuple(p) for p in pts], holds); l = f.layer(name, slot, bones, step=0.0078, tris=tris); y = a[1]; g = tube(pts, [wide * 0.5] + [wide * (0.7 + 0.08 * i) for i in range(1, n)]); l.add(squash(g, y, max(0.24, 0.0062 / wide)), 0); l.folds = lambda p: 0.0016 * np.sin(p[:, 2] * 150 + p[:, 0] * 90); return l

def squash(f, y, k):
    """Flattens a shape towards a height, for ribbons."""
    def g(p): q = p.copy(); q[:, 1] = y + (q[:, 1] - y) / k; return f(q) * k
    g.box = f.box; return g

def bands(f, l, xs, h, out):
    for x in xs: l.add(f.over(out, f.zone(x0=x - h, x1=x + h, y0=0.5)), 0)
    return l

def ink_(f, slot, bones, pattern, z, tris=1600, step=0.0068):
    """Tattoos: a skin over the skin wherever the pattern is below zero."""
    l = f.layer('ink', slot, bones, step=step, tris=tris, ink=0.0); l.add(f.over(0.0022, f.zone(**z, also=pattern), f.cut_), 0); return l

# ---- Kite: runs messages over the roofs ---------------------------------------
def kite():
    f = Figure('kite', dict(muscle=.95, weight=.36, eth={'asian': .7, 'caucasian': .3}), legs=1.10, wide=1.06, hands=1.24, feet=1.16, head=1.1, thick=1.12); y, c, hip, xe, xw = f.sh, f.hc, f.dim['hip'], f.xe, f.xw; top = f.joints['neck'][1]
    head(f, jaw=0.76, chin=0.26); f.wear('arm', 3, ['uarm', 'farm', 'chest'], 0.0, f.zone(y0=0.72, x0=f.dim['wide'] + 0.03, x1=xw), f.cut_, step=0.0080, tris=2000)
    f.wear('suit', 2, TRUNK + ['uarm', 'neck'], 0.004, f.zone(y0=hip - 0.03, y1=top + 0.012, x1=f.dim['wide'] + 0.050), f.m.body.soft(0.006), step=0.0082, tris=2200)
    j = f.wear('jacket', 0, TRUNK + ['uarm', 'neck'], lambda p: 0.013 + 0.012 * np.clip((0.80 - p[:, 1]) / 0.12, 0, 1), f.zone(y0=0.655, y1=top + 0.004, x1=f.dim['wide'] + 0.062), step=0.0082, tris=3000)
    j.cut(lambda_box(lambda p: np.maximum(np.abs(p[:, 0]) - 0.020 - 0.30 * np.clip(0.80 - p[:, 1], 0, 0.2), 0.02 - p[:, 2]), (-0.1, 0.6, 0.0), (0.1, 0.9, 0.2)), 0.006); j.add(lathe([[top - 0.030, 0.062], [top + 0.026, 0.066], [top + 0.034, 0.060]], flat=0.95), 0.012); j.cut(lathe([[top - 0.012, 0.050], [top + 0.05, 0.052]], flat=0.95), 0.004); j.cut(box((0, top + 0.01, 0.06), (0.030, 0.06, 0.05), 0.01), 0.006)
    j.folds = creases([((s * 0.10, 0.76, 0.03), 0.05, 150, (s, 0.8, 0)) for s in (-1, 1)] + [((s * 0.08, 0.68, 0.0), 0.05, 180, (0.2, 1, 0)) for s in (-1, 1)], 0.0026)
    t = f.layer('trim', 1, ['uarm', 'chest', 'belly'], step=0.0072, tris=1100); w = f.dim['wide']; bands(f, t, [w + 0.056], 0.006, 0.019); t.add(f.over(lambda p: 0.0285, f.zone(y0=0.650, y1=0.664, x1=w)), 0); t.cut(box((0, 0.66, 0.1), (0.055, 0.03, 0.08), 0.004), 0.003)
    g = f.wear('wrap', 4, ['farm', 'hand'], 0.0050, f.zone(x0=xe + 0.018, x1=xw + 0.004, y0=0.6), f.cut_, step=0.0068, tris=1200); g.folds = lambda p: 0.0020 * np.sin(np.abs(p[:, 0]) * 430 + p[:, 1] * 70 + p[:, 2] * 40)
    hands(f, 7, f.dim['hand'] * 0.96, 0.3); k = f.layer('knuckle', 1, ['hand', 'fing'], step=0.0064, tris=420, gloss=0.4)
    k.both(lambda s: box((s * (xw + f.dim['hand'] * 0.92), y + 0.013, 0), (0.011, 0.0075, 0.036), 0.004), 0)
    p = f.layer('trousers', 2, LEG[:3] + ['belly'], step=0.0088, tris=3400); baggy(f, p, hip + 0.035, 0.022)
    st = f.wear('side', 0, LEG[:3], 0.0, f.zone(y0=9), step=0.0076, tris=700); st.ops = []; st.add(f.over(lambda q: p_out(p, q) + 0.0022, f.zone(y0=f.ankle + 0.07, y1=hip + 0.01, x0=f.dim['legw'], also=lambda q: np.abs(q[:, 2] + 0.004) - 0.010)), 0)
    b = f.layer('sash', 1, ['hip', 'belly'], step=0.0076, tris=1300); f.belt(b, hip + 0.040, 0.021, 0.015, 0.10); b.folds = lambda q: 0.0024 * np.sin(q[:, 1] * 300 + q[:, 0] * 60)
    ribbon(f, 'scarfc', 1, (-0.098, hip + 0.02, -0.02), (-0.25, -0.75, -0.35), 4, 0.062, 0.017, 'hip', 420)
    sh = f.layer('shoe', 0, ['shin', 'foot', 'toe'], step=0.0078, gloss=0.3, tris=2000); shoe(sh, f, 0.128, 0.040, 0.054, 1.04, f.ankle + 0.050, 0.013); sole(f, 4, 0.132, 0.041, 0.024)
    r = f.layer('strap', 1, ['foot', 'shin', 'toe'], step=0.0068, tris=600); r.both(lambda s: ring((s * f.dim['legw'], f.ankle + 0.030, -0.002), 0.036, 0.0065, turn(0.12, 0, 0)), 0); r.both(lambda s: tube([V(s * f.dim['legw'] - 0.03, 0.050, 0.055), V(s * f.dim['legw'], 0.066, 0.060), V(s * f.dim['legw'] + 0.03, 0.050, 0.055)], [0.0085] * 3), 0)
    s_ = scarf(f, 1, top + 0.030, 0.054, 0.024, 0.16); s_.add(egg(c + V(0, -0.066, 0.030), (0.052, 0.034, 0.052)), 0.02)            # over the mouth
    for n, s in (('scarfa', -1), ('scarfb', 1)): ribbon(f, n, 1, (s * 0.024, top + 0.018, -0.062), (s * 0.10, 0.02, -1.0), 6, 0.078, 0.027)
    h = f.layer('hair', 5, ['head'], step=0.0070, gloss=0.30, tris=4200); h.add(egg(c + V(0, 0.030, -0.020), (0.072, 0.074, 0.074)), 0); h.cut(egg(c + V(0, -0.050, 0.074), (0.066, 0.078, 0.062)), 0.008)
    for a, b_, l_, r_ in ((0, 1.25, 0.085, 0.030), (0.9, 1.0, 0.080, 0.028), (-0.9, 1.0, 0.080, 0.028), (2.2, 0.85, 0.100, 0.030), (-2.2, 0.85, 0.100, 0.030), (3.14, 0.95, 0.110, 0.032), (1.6, 0.55, 0.080, 0.027), (-1.6, 0.55, 0.080, 0.027), (2.6, 0.30, 0.100, 0.028), (-2.6, 0.30, 0.100, 0.028), (3.14, 0.05, 0.085, 0.027), (1.9, 0.0, 0.070, 0.024), (-1.9, 0.0, 0.070, 0.024)):
        d = V(np.sin(a) * np.cos(b_), np.sin(b_), np.cos(a) * np.cos(b_)); spike(h, c + V(0, 0.030, -0.020) + d * 0.050, d + V(0, 0.15, -0.35), l_, r_, 0.05)
    for x, l_, dx in ((-0.046, 0.066, -0.3), (-0.022, 0.078, 0.10), (0.004, 0.070, 0.30), (0.030, 0.064, 0.5), (0.052, 0.060, 0.4)): lock(h, [c + V(x * 0.7, 0.070, 0.036), c + V(x + dx * 0.006, 0.062, 0.064 - abs(x) * 0.2), c + V(x + dx * 0.022, 0.066 - l_ * 0.72, 0.080 - abs(x) * 0.45), c + V(x + dx * 0.046, 0.066 - l_ * 1.12, 0.074 - abs(x) * 0.5)], [0.016, 0.0145, 0.009, 0.0022], 0.004)
    hb = f.layer('band', 1, ['head'], step=0.0068, tris=700); hb.add(ring(c + V(0, 0.030, -0.006), 0.0735, 0.0075, turn(-0.16, 0, 0), 1.7), 0); return f

def p_out(l, q): return 0.0265
class lambda_box:
    """A plain formula with the space it fills."""
    def __init__(self, g, lo, hi): self.g = g; self.box = (V(*lo), V(*hi))
    def __call__(self, p): return self.g(p)

# ---- Brick: runs the harbour, and everybody in it ------------------------------
def brick():
    f = Figure('brick', dict(muscle=1.0, weight=.72, eth={'african': .6, 'caucasian': .4}), 0.074, 0.062, 0.068, legs=0.94, wide=1.42, arms=1.06, trunk=1.0, thick=1.42, chest=1.30, waist=1.24, hands=1.35, feet=1.30, head=1.0); y, c, hip, xe, xw, w = f.sh, f.hc, f.dim['hip'], f.xe, f.xw, f.dim['wide']; top = f.joints['neck'][1]
    head(f, jaw=1.0, chin=0.52, ear=0.018, nose=0.0155); skin(f, hip - 0.02, tris=5200)
    ink_(f, 7, ['uarm', 'farm', 'chest'], lambda p: 0.0060 - np.abs(np.sin(np.abs(p[:, 0]) * 95 + 1.6 * np.sin(p[:, 1] * 60 + p[:, 2] * 45) + 1.2 * np.sin(p[:, 2] * 70))) * 0.012, dict(y0=0.60, x0=w * 0.72, x1=xe + 0.06), 2600)
    st = f.layer('stone', 1, ['farm', 'hand', 'fing', 'tips'], step=0.0085, tris=3600, gloss=0.15); H_ = f.dim['hand']                      # fists cast in concrete
    for s in (-1, 1):
        st.add(cone((s * (xw - 0.070), y, 0), (s * (xw - 0.008), y, 0), 0.050, 0.060), 0); st.add(box((s * (xw + H_ * 0.52), y, 0), (H_ * 0.66, 0.058, 0.062), 0.018), 0.006)
        for i in range(4): z = (i - 1.5) * 0.0315; st.add(box((s * (xw + H_ * 1.46), y + 0.006, -z), (H_ * 0.40, 0.036, 0.0145), 0.010), 0.003); st.add(box((s * (xw + H_ * 2.18), y - 0.002, -z), (H_ * 0.36, 0.031, 0.0140), 0.010), 0.003)
        st.add(box((s * (xw + H_ * 0.62), y - 0.012, 0.072), (0.036, 0.025, 0.022), 0.012, turn(0, -s * 0.4, 0)), 0.005)
    st.folds = lambda p: 0.0030 * np.sin(p[:, 0] * 97 + 1.7 * np.sin(p[:, 1] * 83)) * np.sin(p[:, 1] * 71 + p[:, 2] * 88)
    gr = f.layer('gold', 6, ['farm', 'hand', 'fing', 'chest', 'neck'], step=0.0072, gloss=1.0, tris=2300); gr.both(lambda s: ring((s * (xw - 0.066), y, 0), 0.053, 0.0085, turn(0, 0, PI / 2)), 0); gr.both(lambda s: ring((s * (xw - 0.004), y, 0), 0.062, 0.0075, turn(0, 0, PI / 2)), 0)
    for i in range(21):                                    # a heavy chain
        a = PI * (0.5 + 1.72 * (i / 20 - 0.5)) ; x = 0.082 * np.cos(a); yy = top - 0.006 - 0.092 * np.sin(np.clip(a, 0, PI)) ** 1.5; zz = max(front(f, yy, 0.0, x, f.cut_), 0.02); gr.add(egg((x, yy, zz + 0.002), (0.0098, 0.0072, 0.0072), turn(0, 0, np.cos(a) * 1.0)), 0)
    zz = front(f, top - 0.116, 0.0, 0, f.cut_) + 0.006; gr.add(box((0, top - 0.116, zz), (0.022, 0.024, 0.007), 0.004), 0); gr.cut(box((0, top - 0.116, zz + 0.007), (0.012, 0.014, 0.006), 0.002), 0)
    p = f.layer('trousers', 2, LEG[:3] + ['belly'], step=0.0095, tris=3000); baggy(f, p, hip + 0.030, 0.013, 0.006, f.ankle + 0.030)
    b = f.layer('belt', 7, ['hip', 'belly'], step=0.0082, gloss=0.5, tris=1200); f.belt(b, hip + 0.030, 0.017, 0.018); bu = f.layer('buckle', 6, ['hip', 'belly'], step=0.0068, gloss=1.0, tris=420); z = 0.112
    for r_ in np.arange(0.08, 0.17, 0.004):
        if f.cloth(V([0, hip + 0.03, r_]))[0] > 0.018: z = r_; break
    bu.add(box((0, hip + 0.030, z), (0.034, 0.026, 0.008), 0.006), 0); bu.cut(box((0, hip + 0.030, z + 0.009), (0.022, 0.014, 0.006), 0.003), 0); bu.add(egg((0, hip + 0.030, z + 0.003), (0.012, 0.011, 0.007)), 0)
    shoe(f.layer('shoe', 7, ['shin', 'foot', 'toe'], step=0.0085, gloss=0.8, tris=1700), f, 0.128, 0.042, 0.052, 1.0, f.ankle + 0.045, 0.010); sole(f, 1, 0.132, 0.044, 0.020)
    fu = f.layer('fur', 4, ['chest', 'neck'], step=0.0085, tris=3000, gloss=0.0); rng = np.random.RandomState(4)              # a fur collar on the coat
    pts = [V(np.sin(a) * (0.100 + 0.075 * abs(np.sin(a))), top + 0.012 - 0.052 * abs(np.sin(a)) - (0.10 * max(0.0, np.cos(a)) ** 1.5), 0.010 + np.cos(a) * (0.072 if np.cos(a) > 0 else 0.085)) for a in np.linspace(0.62, 2 * PI - 0.62, 15)]
    for a in pts: fu.add(egg(a, (0.038, 0.034, 0.036)), 0.012)
    for a in pts:
        for i in range(4): d = V(*rng.normal(size=3)); d = d / np.linalg.norm(d) + V(np.sign(a[0]) * 0.5, -0.3, 0); spike(fu, a, d, 0.050, 0.017, 0.12, k=0.006)
    co, bones, ride = drape(f, 'cape', 0, top + 0.010, 0.215, 0.212, 0.275, 0.56, 'chest', 6, 4, 0.90, 0.0066, 0.014, 8, step=0.0086, tris=4600, z=-0.018, round_=0.075)
    hm = f.layer('hem', 6, ['chest'], step=0.0085, tris=1100, gloss=0.8); hm.ride = ride; hm.add(over_hem(co, 0.215, 0.018), 0)
    h = f.layer('hair', 5, ['head'], step=0.0066, tris=3000, gloss=0.25); h.add(egg(c + V(0, 0.028, -0.014), (0.0655, 0.058, 0.068)), 0); h.cut(egg(c + V(0, -0.034, 0.062), (0.062, 0.066, 0.052)), 0.004); h.add(box(c + V(0, 0.076, -0.004), (0.058, 0.026, 0.062), 0.020), 0.018)     # a flat top
    h.add(egg(c + V(0, -0.056, 0.028), (0.056, 0.036, 0.050)), 0); h.both(lambda s: egg(c + V(s * 0.058, -0.022, 0.006), (0.0095, 0.046, 0.018)), 0.012); h.add(egg(c + V(0, -0.082, 0.052), (0.030, 0.026, 0.024)), 0.018); h.cut(egg(c + V(0, -0.040, 0.082), (0.021, 0.009, 0.030)), 0.004)
    g = f.layer('shades', 7, ['head'], step=0.0056, gloss=1.0, tris=1000, ink=0.7); g.both(lambda s: box(c + V(s * 0.0285, -0.012, 0.0690), (0.0245, 0.0165, 0.0055), 0.0055, turn(0, s * 0.30, 0)), 0); g.add(box(c + V(0, -0.003, 0.0755), (0.012, 0.0045, 0.004), 0.002), 0.002); g.both(lambda s: cone(c + V(s * 0.051, -0.006, 0.060), c + V(s * 0.066, -0.006, -0.010), 0.0042), 0.002)
    nk = f.layer('cigar', 7, ['head'], step=0.0052, tris=200, ink=0.6); nk.add(cone(c + V(0.012, -0.037, 0.066), c + V(0.036, -0.043, 0.112), 0.0062, 0.0070), 0); li = f.layer('ember', 8, ['head'], step=0.0050, tris=90, ink=0.0); li.add(egg(c + V(0.0365, -0.0432, 0.113), (0.0072, 0.0072, 0.0060)), 0); return f

def over_hem(l, y, h):
    """The lowest part of a cloth, a little thicker."""
    g0 = l.ops[0][1]
    def g(p): return np.maximum(g0(p) - 0.0016, p[:, 1] - y - h)
    g.box = (g0.box[0], V(g0.box[1][0], y + h + 0.004, g0.box[1][2])); return g

# ---- Sable: a duellist in a long coat --------------------------------------------
def sable():
    f = Figure('sable', dict(muscle=.62, weight=.32, sex='female', eth={'caucasian': .6, 'asian': .4}), 0.083, 0.064, 0.072, legs=1.12, wide=1.0, hands=1.10, feet=1.0, thick=1.03, head=1.1); y, c, hip, xe, xw, w = f.sh, f.hc, f.dim['hip'], f.xe, f.xw, f.dim['wide']; top = f.joints['neck'][1]; wa = f.dim['belly'] - 0.008
    head(f, jaw=0.74, chin=0.22, ear=0.018, nose=0.0105); f.wear('neck', 3, ['chest', 'neck', 'head'], 0.0, f.zone(y0=top - 0.03, y1=c[1] - 0.03, x1=0.06), f.cut_, step=0.008, tris=420)
    t = f.wear('coat', 0, TRUNK + ['uarm', 'farm', 'neck'], lambda p: 0.0085 + 0.010 * np.clip((np.abs(p[:, 0]) - xe) / (xw - xe), 0, 1) ** 1.5, f.zone(y0=wa - 0.005, y1=top + 0.004, x1=xw - 0.012), step=0.0080, tris=4000); t.folds = creases([((s * xe, y, 0), 0.035, 190, (1, 0.4, 0)) for s in (-1, 1)] + [((s * 0.09, 0.76, 0.03), 0.045, 160, (s, 0.9, 0)) for s in (-1, 1)] + [((0, wa + 0.03, 0.05), 0.05, 190, (0.3, 1, 0))], 0.0020)
    tr = f.layer('trim', 1, TRUNK + ['farm', 'neck'], step=0.0070, tris=2200)
    tr.add(f.over(0.0125, f.zone(y0=wa, y1=top, x1=0.1, z0=0.0, also=lambda p: np.abs(p[:, 0] - 0.016 - 0.10 * np.clip(p[:, 1] - 0.70, 0, 1)) - 0.0060)), 0); bands(f, tr, [xw - 0.018], 0.0085, 0.024); tr.both(lambda s: tube([V(s * 0.052, top - 0.02, 0.040), V(s * 0.085, top - 0.055, 0.066), V(s * 0.050, top - 0.105, 0.088)], [0.0055] * 3), 0)
    co = f.layer('collar', 0, ['chest', 'neck'], step=0.0072, tris=1300); co.add(lathe([[top - 0.030, 0.050], [top + 0.010, 0.050], [top + 0.066, 0.076], [top + 0.072, 0.074]], flat=0.98), 0); co.cut(lathe([[top - 0.035, 0.042], [top + 0.010, 0.043], [top + 0.09, 0.077]], flat=0.98), 0.002); co.cut(box((0, top + 0.05, 0.080), (0.036, 0.09, 0.055), 0.016, turn(-0.15)), 0.008)
    pa = f.layer('shoulder', 6, ['uarm', 'chest'], step=0.0072, gloss=0.9, tris=1500)                       # steel on the sword arm
    for i in range(3): pa.add(f.over(0.0205 - i * 0.002, f.zone(x0=w - 0.022 + i * 0.024, x1=w + 0.006 + i * 0.024, y0=y - 0.012 + i * 0.006, also=lambda p: p[:, 0])), 0.002)
    be = f.layer('belt', 1, ['hip', 'belly'], step=0.0072, tris=1500, gloss=0.3); f.belt(be, wa + 0.004, 0.016, 0.0165, -0.05); f.belt(be, wa - 0.028, 0.0065, 0.022, 0.22); cl = f.layer('clasp', 6, ['hip', 'belly', 'chest'], step=0.0056, gloss=1.0, tris=600); zz = front(f, wa + 0.004, 0.017); cl.add(egg((0, wa + 0.004, zz), (0.017, 0.017, 0.008)), 0)
    for q in (0.045, 0.080, 0.115): cl.add(egg((-0.018, wa + q, front(f, wa + q, 0.009, -0.018)), (0.0060, 0.0060, 0.0050)), 0)
    hands(f, 2, f.dim['hand'] * 0.96, 0.4)
    f.wear('legs', 2, LEG[:3] + ['belly'], 0.0035, f.zone(y0=f.knee - 0.02, y1=wa + 0.01, x1=0.16), f.m.body.soft(0.007), step=0.0082, tris=2200)
    b = f.layer('boot', 7, ['thigh', 'shin', 'foot', 'toe'], step=0.0076, gloss=0.7, tris=2800); shoe(b, f, 0.112, 0.031, 0.046, 0.94, f.knee + 0.050, 0.0085); bt = f.layer('boottop', 1, ['thigh', 'shin', 'foot'], step=0.0070, tris=1100, gloss=0.4); bt.add(f.over(0.0125, f.zone(y0=f.knee + 0.042, y1=f.knee + 0.054, x1=0.16)), 0); bt.add(f.over(0.0120, f.zone(y0=f.ankle + 0.026, y1=f.ankle + 0.036, x1=0.16)), 0); sole(f, 2, 0.114, 0.031, 0.016)
    g = f.layer('greave', 6, ['shin'], step=0.0070, gloss=0.9, tris=700); g.add(f.over(0.0135, f.zone(y0=f.ankle + 0.055, y1=f.knee + 0.010, x1=0.16, also=lambda p: np.abs(np.abs(p[:, 0]) - f.dim['legw']) - 0.020 + np.clip(0.004 - p[:, 2], 0, 1) * 9)), 0)
    sk, bones, ride = drape(f, 'tail', 0, wa + 0.010, 0.165, 0.090, 0.166, 0.86, 'hip', 7, 4, 0.55, 0.0060, 0.014, 10, step=0.0080, tris=5000, slit=((0.0, 0.42),)); hm = f.layer('hem', 1, ['hip'], step=0.0080, tris=1300); hm.ride = ride; hm.add(over_hem(sk, 0.165, 0.016), 0)
    h = f.layer('hair', 5, ['head'], step=0.0068, gloss=0.40, tris=3600); h.add(egg(c + V(0, 0.026, -0.018), (0.0715, 0.072, 0.074)), 0); h.cut(egg(c + V(0.004, -0.050, 0.070), (0.058, 0.078, 0.056)), 0.006); h.add(egg(c + V(0, -0.030, -0.040), (0.060, 0.060, 0.042)), 0.02)
    for x0, x1, x2, y2, r in ((0.010, -0.034, -0.062, -0.030, 0.017), (0.010, -0.052, -0.070, -0.080, 0.016), (0.012, 0.004, -0.030, 0.012, 0.013), (0.014, 0.046, 0.066, -0.040, 0.017), (0.014, 0.058, 0.072, -0.095, 0.015), (0.014, 0.034, 0.044, 0.004, 0.013)): lock(h, [c + V(x0, 0.090, 0.022), c + V((x0 + x1) * 0.55, 0.080, 0.058), c + V(x1, 0.045, 0.074 - abs(x1) * 0.45), c + V(x2, y2, 0.058 - abs(x2) * 0.50)], [r * 0.85, r, r * 0.9, 0.0025], 0.005)
    h.folds = lambda p: 0.0013 * np.sin(p[:, 0] * 260 + p[:, 2] * 150)
    for n, x in (('ponya', -0.030), ('ponyb', 0.030), ('ponyc', 0.0)): tresses(f, n, 5, [c + V(x, 0.030 - i * 0.082, -0.066 - 0.030 * min(i, 2) - (0.012 if x == 0 else 0.0)) for i in range(6)], [0.030, 0.034, 0.034, 0.030, 0.022, 0.012], 'head', 0.25, 5, 1150, 0.40)
    return f

def front(f, y, out, x=0.0, base=None):
    """Where the cloth is, looking in from the front."""
    q = np.arange(0.20, 0.0, -0.001); d = (base or f.cloth)(np.stack([np.full(len(q), x), np.full(len(q), y), q], 1)); return float(q[np.argmax(d < out)])

# ---- Juno: never quite touches the ground ------------------------------------------
def juno():
    f = Figure('juno', dict(muscle=.60, weight=.38, sex='female', eth={'african': .8, 'caucasian': .2}), 0.083, 0.066, 0.073, legs=1.10, wide=1.0, hands=1.12, feet=1.02, thick=1.05, head=1.1); y, c, hip, xe, xw, w = f.sh, f.hc, f.dim['hip'], f.xe, f.xw, f.dim['wide']; top = f.joints['neck'][1]; wa = f.dim['belly']; b0 = f.m.body.soft(0.007)
    head(f, jaw=0.78, chin=0.24, ear=0.019, nose=0.0115); f.wear('neck', 3, ['chest', 'neck', 'head'], 0.0, f.zone(y0=top - 0.02, y1=c[1] - 0.03, x1=0.06), f.cut_, step=0.008, tris=420)
    f.wear('suit', 2, TRUNK + ['uarm', 'farm', 'neck', 'thigh', 'shin'], 0.0038, f.zone(y0=f.ankle + 0.05, y1=top + 0.020, x1=xw), b0, step=0.0086, tris=5200, gloss=0.35)
    pl = f.layer('plate', 1, TRUNK + ['uarm', 'neck'], step=0.0076, tris=2800, gloss=0.55)                                       # a white breastplate, cut in a V
    pl.add(f.over(0.0125, f.zone(y0=wa + 0.028, y1=top + 0.006, x1=w - 0.012, also=lambda p: wa + 0.028 + np.abs(p[:, 0]) * 0.75 - p[:, 1])), 0); pl.cut(lathe([[top - 0.018, 0.046], [top + 0.05, 0.050]], flat=0.95), 0.004); pl.both(lambda s: egg((s * (w + 0.010), y + 0.024, 0), (0.046, 0.026, 0.044), turn(0, 0, -s * 0.30)), 0.004); pl.add(f.over(0.0110, f.zone(y0=hip - 0.045, y1=hip + 0.050, x1=0.2, also=lambda p: np.abs(p[:, 1] - hip - 0.046 + 1.15 * np.clip(0.105 - np.abs(p[:, 0]), 0, 1)) - 0.0145)), 0)
    pk = f.layer('pink', 0, TRUNK + ['uarm', 'farm', 'neck', 'thigh', 'shin'], step=0.0072, tris=3200, gloss=0.3); bands(f, pk, [w + 0.064], 0.006, 0.0100); bands(f, pk, [xw - 0.062], 0.0055, 0.0170); pk.add(f.over(0.0065, f.zone(y0=f.knee + 0.030, y1=hip - 0.040, x0=f.dim['legw'], also=lambda p: np.abs(p[:, 2] + 0.002) - 0.0085)), 0); pk.add(ring((0, top + 0.020, 0.002), 0.046, 0.0095, turn(0.12, 0, 0), 1.3), 0)
    ga = f.wear('gauntlet', 1, ['farm', 'hand'], lambda p: 0.0070 + 0.016 * np.clip((xw - np.abs(p[:, 0])) / 0.07, 0, 1.2) ** 2, f.zone(x0=xw - 0.066, x1=xw + 0.004, y0=0.6), step=0.0070, tris=1100, gloss=0.5)
    z0 = front(f, y - 0.035, 0.013); em = f.layer('star', 6, ['chest'], step=0.0050, tris=700, gloss=1.0)
    for i in range(4): a = PI / 2 * i; r_ = 0.040 if i % 2 else 0.028; em.add(cone((0, y - 0.035, z0 + 0.001), (np.cos(a) * r_ * (0.72 if i % 2 == 0 else 0), y - 0.035 + np.sin(a) * r_, z0 - 0.004), 0.0085, 0.0014), 0.003)
    gm = f.layer('gem', 8, ['chest'], step=0.0048, tris=160, gloss=1.0, ink=0.4); gm.add(egg((0, y - 0.035, z0 + 0.005), (0.0092, 0.0092, 0.0062)), 0)
    hands(f, 0, f.dim['hand'] * 0.96, 0.25)
    b = f.layer('boot', 1, ['thigh', 'shin', 'foot', 'toe'], step=0.0078, gloss=0.55, tris=2500); shoe(b, f, 0.108, 0.033, 0.048, 0.95, f.knee - 0.010, 0.0110); b.both(lambda s: egg((s * f.dim['legw'], f.knee + 0.006, front(f, f.knee, 0.012, s * f.dim['legw']) - 0.012), (0.026, 0.036, 0.018)), 0.012); bt = f.layer('bootband', 0, ['shin', 'foot', 'toe'], step=0.0070, gloss=0.4, tris=1200); bt.add(f.over(0.0145, f.zone(y0=f.ankle + 0.030, y1=f.ankle + 0.042, x1=0.16)), 0); sole(bt, 0, 0, 0, 0) if False else None; sole(f, 0, 0.110, 0.033, 0.020)
    cp, bones, ride = drape(f, 'cape', 0, top - 0.004, 0.330, 0.085, 0.185, 0.80, 'chest', 5, 4, 1.35, 0.0058, 0.012, 8, step=0.0080, tris=3400, z=-0.004, dip=lambda a: 0.20 * np.clip(np.abs(a) / 1.6, 0, 1) ** 1.4); hm = f.layer('capehem', 6, ['chest'], step=0.0080, tris=1100, gloss=0.8); hm.ride = ride; g0 = cp.ops[0][1]
    def edge(p): return np.maximum(g0(p) - 0.0015, p[:, 1] - 0.330 - 0.013 - 0.20 * np.clip(np.abs(np.arctan2(p[:, 0], -(p[:, 2] + 0.004) / 0.80)) / 1.6, 0, 1) ** 1.4)
    edge.box = (g0.box[0], V(g0.box[1][0], 0.56, g0.box[1][2])); hm.add(edge, 0)
    h = f.layer('hair', 5, ['head'], step=0.0072, tris=4200, gloss=0.25); h.add(egg(c + V(0, 0.028, -0.018), (0.0725, 0.074, 0.074)), 0); h.cut(egg(c + V(0, -0.048, 0.072), (0.061, 0.076, 0.058)), 0.008); h.both(lambda s: egg(c + V(s * 0.074, 0.074, -0.022), (0.046, 0.048, 0.046)), 0.006)              # two big puffs
    for x in (-0.050, -0.026, 0.000, 0.026, 0.050): lock(h, [c + V(x * 0.6, 0.090, 0.026), c + V(x, 0.074, 0.060 - abs(x) * 0.25), c + V(x * 1.14 + 0.004, 0.034, 0.072 - abs(x) * 0.42)], [0.017, 0.016, 0.0035], 0.006)
    h.both(lambda s: tube([c + V(s * 0.064, 0.030, 0.026), c + V(s * 0.072, -0.030, 0.020), c + V(s * 0.066, -0.098, 0.020)], [0.015, 0.012, 0.0025]), 0.008); h.folds = lambda p: 0.0020 * np.sin(p[:, 0] * 230 + 1.5 * np.sin(p[:, 1] * 160)) * np.sin(p[:, 1] * 190 + p[:, 2] * 170)
    ti = f.layer('tiara', 6, ['head'], step=0.0056, gloss=1.0, tris=1100); ti.both(lambda s: ring(c + V(s * 0.050, 0.058, -0.021), 0.030, 0.0060, turn(0, 0, -s * 0.90), 1.4), 0); ti.add(tube([c + V(-0.060, 0.030, 0.030), c + V(-0.032, 0.040, 0.064), c + V(0, 0.030, 0.0775), c + V(0.032, 0.040, 0.064), c + V(0.060, 0.030, 0.030)], [0.0042] * 5), 0); t2 = f.layer('tiaragem', 8, ['head'], step=0.0046, gloss=1.0, tris=120, ink=0.4); t2.add(egg(c + V(0, 0.030, 0.080), (0.0070, 0.0105, 0.0055)), 0)
    bn = f.chain('halo', [(0, 0.585, 0), (0, 0.605, 0)], 'hip'); r = f.layer('halo', 0, bn, step=0.0100, gloss=0.8, tris=1500); r.add(ring((0, 0.585, 0), 0.205, 0.0110, flat=1.5), 0); g = f.layer('halolamp', 8, bn, step=0.0078, gloss=1.0, tris=900, ink=0.0)
    for i in range(8): a = i * PI / 4; g.add(egg((np.cos(a) * 0.214, 0.585, np.sin(a) * 0.214), (0.011, 0.013, 0.011)), 0)
    return f

# ---- Pepper: cooks in the street, and settles things there --------------------
def pepper():
    f = Figure('pepper', dict(muscle=1.0, weight=.42, eth={'african': .55, 'asian': .45}), 0.082, 0.065, 0.073, legs=1.05, wide=1.14, hands=1.34, feet=1.14, thick=1.20, chest=1.06, head=1.08); y, c, hip, xe, xw, w = f.sh, f.hc, f.dim['hip'], f.xe, f.xw, f.dim['wide']; top = f.joints['neck'][1]; wa = f.dim['belly']
    head(f, jaw=0.86, chin=0.36, nose=0.0135); skin(f, wa - 0.01)
    j = f.wear('jacket', 0, TRUNK + ['uarm', 'neck'], lambda p: 0.0115 + 0.010 * np.clip((0.78 - p[:, 1]) / 0.12, 0, 1), f.zone(y0=wa + 0.012, y1=top + 0.002, x1=w + 0.010), step=0.0082, tris=3000); j.cut(lambda_box(lambda p: np.maximum(np.abs(p[:, 0]) - 0.052 - 0.20 * np.clip(0.80 - p[:, 1], 0, 0.2), 0.0 - p[:, 2]), (-0.2, 0.6, 0.0), (0.2, 0.9, 0.2)), 0.006)
    j.folds = creases([((s * 0.10, 0.74, 0.03), 0.05, 150, (s, 0.8, 0)) for s in (-1, 1)] + [((0, 0.72, -0.07), 0.07, 130, (0.3, 1, 0))], 0.0026); fr = f.layer('fray', 0, ['uarm', 'chest'], step=0.0072, tris=1100)
    for s in (-1, 1):                                       # sleeves torn off
        for i in range(11): a = i / 11 * 2 * PI; r_ = 0.047; q = V(s * (w + 0.002), y + np.sin(a) * r_, np.cos(a) * r_); fr.add(cone(q, q + V(s * (0.022 + 0.012 * (i % 3)), np.sin(a) * 0.004, np.cos(a) * 0.004), 0.0135, 0.0025), 0.004)
    co = f.layer('collar', 1, ['chest', 'neck'], step=0.0072, tris=1300); co.add(lathe([[top - 0.030, 0.062], [top + 0.012, 0.062], [top + 0.052, 0.074], [top + 0.058, 0.070]], flat=0.98), 0); co.cut(lathe([[top - 0.035, 0.053], [top + 0.012, 0.054], [top + 0.09, 0.076]], flat=0.98), 0.002); co.cut(box((0, top + 0.03, 0.080), (0.046, 0.10, 0.075), 0.014), 0.006)
    s_ = f.wear('sarashi', 4, ['hip', 'belly', 'chest'], 0.0050, f.zone(y0=hip + 0.012, y1=wa + 0.055, x1=0.2), f.m.body.soft(0.006), step=0.0076, tris=1700); s_.folds = lambda p: 0.0018 * np.sin(p[:, 1] * 330 + p[:, 0] * 45)
    be = f.layer('beads', 6, ['chest', 'neck'], step=0.0066, gloss=0.8, tris=1700)
    for i in range(17): a = PI * (0.5 + 1.5 * (i / 16 - 0.5)); q = V(0.064 * np.cos(a), top - 0.016 - 0.056 * np.clip(np.sin(a), 0, 1) ** 1.4, 0); q[2] = max(0.030, front(f, q[1], 0.010, q[0])) if np.sin(a) > 0.15 else 0.02; be.add(egg(q, (0.0098, 0.0098, 0.0098)), 0)
    p = f.layer('trousers', 2, LEG[:3] + ['belly'], step=0.0088, tris=3400); baggy(f, p, hip + 0.022, 0.026, 0.006, f.ankle + 0.045)
    fl = f.layer('flames', 1, ['thigh', 'shin'], step=0.0074, tris=1800, ink=0.3); fl.add(f.over(lambda q: trouser(f, q, 0.026, 0.006, f.ankle + 0.045) + 0.0018, f.zone(y0=f.ankle + 0.050, y1=f.knee + 0.06, x1=0.19, also=lambda q: q[:, 1] - f.ankle - 0.095 - 0.060 * np.abs(np.sin(np.arctan2(np.abs(q[:, 0]) - f.dim['legw'], q[:, 2]) * 2.5 + 0.4)) ** 0.7)), 0); fl.folds = p.folds
    sa = f.layer('sash', 1, ['hip', 'belly'], step=0.0076, tris=1300); f.belt(sa, hip + 0.022, 0.016, 0.019, -0.08); sa.folds = lambda q: 0.0022 * np.sin(q[:, 1] * 300 + q[:, 0] * 60)
    for n, x in (('scarfa', 0.070), ('scarfb', 0.092)): ribbon(f, n, 1, (x, hip + 0.01, 0.055), (0.18, -0.95, 0.05), 4, 0.058, 0.021, 'hip', 460)
    hands(f, 4, f.dim['hand'] * 1.0, 0.1); g = f.wear('wrap', 4, ['farm', 'hand'], 0.0055, f.zone(x0=xe + 0.030, x1=xw + 0.004, y0=0.6), f.cut_, step=0.0068, tris=1200); g.folds = lambda q: 0.0020 * np.sin(np.abs(q[:, 0]) * 410 + q[:, 1] * 80 + q[:, 2] * 40)
    kn = f.layer('knuckle', 7, ['hand', 'fing', 'farm'], step=0.0066, tris=1700, gloss=0.6); H_ = f.dim['hand']; kn.both(lambda s: box((s * (xw + H_ * 0.62), y + 0.012, 0), (H_ * 0.62, 0.0165, 0.044), 0.010), 0); kn.both(lambda s: box((s * (xw + H_ * 1.45), y + 0.010, 0), (H_ * 0.30, 0.0150, 0.041), 0.009), 0.004); bands(f, kn, [xw - 0.030], 0.013, 0.0125)
    la = f.layer('ember', 8, ['hand', 'fing'], step=0.0056, tris=700, ink=0.0)
    for s in (-1, 1):
        for i in range(3): la.add(egg((s * (xw + H_ * 1.10), y + 0.0275, (i - 1) * 0.026), (0.0085, 0.0045, 0.0085)), 0)
    sh = f.layer('boot', 7, ['shin', 'foot', 'toe'], step=0.0078, gloss=0.4, tris=1900); shoe(sh, f, 0.126, 0.039, 0.054, 1.04, f.ankle + 0.055, 0.014); sole(f, 1, 0.130, 0.040, 0.024)
    h = f.layer('hair', 5, ['head'], step=0.0072, gloss=0.35, tris=4400); h.add(egg(c + V(0, 0.030, -0.018), (0.0715, 0.072, 0.074)), 0); h.cut(egg(c + V(0, -0.050, 0.074), (0.066, 0.082, 0.064)), 0.008)                    # up like a flame
    for x, z, dx, dz, l_, r_ in ((0, 0.040, 0.05, 0.10, 0.120, 0.031), (-0.030, 0.030, -0.30, 0.0, 0.112, 0.029), (0.030, 0.030, 0.30, 0.0, 0.112, 0.029), (0, -0.004, 0.0, -0.25, 0.150, 0.034), (-0.042, -0.010, -0.55, -0.25, 0.115, 0.029), (0.042, -0.010, 0.55, -0.25, 0.115, 0.029), (-0.020, -0.044, -0.2, -0.75, 0.125, 0.030), (0.020, -0.044, 0.2, -0.75, 0.125, 0.030), (-0.052, -0.040, -0.8, -0.85, 0.080, 0.025), (0.052, -0.040, 0.8, -0.85, 0.080, 0.025)): spike(h, c + V(x, 0.066 - abs(x) * 0.5 - max(0, -z) * 0.4, z), V(dx, 1.0, dz), l_, r_, -0.02)
    for x, l_ in ((-0.040, 0.040), (0.044, 0.044), (0.014, 0.030)): lock(h, [c + V(x * 0.8, 0.078, 0.044), c + V(x, 0.060, 0.072 - abs(x) * 0.3), c + V(x * 1.25, 0.060 - l_, 0.078 - abs(x) * 0.5)], [0.015, 0.012, 0.0022], 0.005)
    b = f.layer('band', 0, ['head'], step=0.0068, tris=900); b.add(ring(c + V(0, 0.034, -0.006), 0.0725, 0.0095, turn(-0.18, 0, 0), 1.5), 0)
    for n, s in (('scarfc', -1), ('scarfd', 1)): ribbon(f, n, 0, (s * 0.010, c[1] + 0.018, -0.082), (s * 0.20, -0.10, -1.0), 4, 0.050, 0.015, 'head', 380)
    return f

def trouser(f, p, full, tight, hem): u = np.clip((p[:, 1] - hem) / (f.dim['hip'] - hem), 0, 1); return tight + full * np.interp(u, [0, 0.08, 0.20, 0.45, 0.62, 0.88, 1.0], [0.05, 0.75, 1.05, 0.70, 0.95, 0.62, 0.0])

# ---- Mako: grew up on the docks, fights like it --------------------------------
def mako():
    f = Figure('mako', dict(muscle=1.0, weight=.58, eth={'asian': .6, 'african': .4}), 0.078, 0.064, 0.071, legs=1.0, wide=1.28, arms=1.05, hands=1.42, feet=1.24, thick=1.32, chest=1.18, waist=1.10, head=1.04); y, c, hip, xe, xw, w = f.sh, f.hc, f.dim['hip'], f.xe, f.xw, f.dim['wide']; top = f.joints['neck'][1]; wa = f.dim['belly']
    head(f, jaw=0.94, chin=0.44, nose=0.0145, ear=0.012); skin(f, hip - 0.01, tris=4800)
    ink_(f, 7, ['uarm', 'farm', 'chest'], lambda p: np.minimum(np.abs((np.abs(p[:, 0]) - w) % 0.052 - 0.026) - 0.0085 - 0.006 * np.sin(np.arctan2(p[:, 1] - y, p[:, 2]) * 5), 9), dict(y0=0.6, x0=w + 0.045, x1=xw - 0.03), 2600)
    j = f.wear('hoodie', 0, TRUNK + ['uarm', 'neck'], lambda p: 0.0130 + 0.012 * np.clip((0.76 - p[:, 1]) / 0.14, 0, 1), f.zone(y0=hip + 0.052, y1=top + 0.004, x1=w + 0.022), step=0.0088, tris=3400); j.cut(lambda_box(lambda p: np.maximum(np.abs(p[:, 0]) - 0.040 - 0.16 * np.clip(0.80 - p[:, 1], 0, 0.3), 0.0 - p[:, 2]), (-0.2, 0.5, 0.0), (0.2, 0.9, 0.2)), 0.006); j.folds = creases([((s * 0.13, 0.72, 0.03), 0.06, 130, (s, 0.8, 0)) for s in (-1, 1)] + [((s * 0.10, hip + 0.09, 0.02), 0.06, 150, (0.3, 1, 0)) for s in (-1, 1)], 0.0032)
    ho = f.layer('hood', 0, ['head', 'neck', 'chest'], step=0.0080, tris=3800); ho.add(egg(c + V(0, 0.020, -0.012), (0.088, 0.092, 0.092)), 0); ho.add(tube([c + V(0, 0.090, -0.030), c + V(0, 0.085, 0.045), c + V(0, 0.070, 0.092)], [0.040, 0.036, 0.021]), 0.05); ho.add(egg(c + V(0, -0.078, -0.028), (0.094, 0.040, 0.080)), 0.03)       # the snout reaches over the brow
    ho.cut(egg(c + V(0, -0.036, 0.066), (0.0655, 0.083, 0.100)), 0.006); ho.cut(egg(c + V(0, 0.010, -0.010), (0.0745, 0.079, 0.079)), 0.0); fin(ho, c + V(0, 0.095, -0.012), c + V(0, 0.186, -0.084), 0.058, 0.009)
    ho.ride = None; fi = f.layer('fin', 0, ['chest'], step=0.0085, tris=900); fin(fi, V(0, 0.775, -0.070), V(0, 0.800, -0.196), 0.074, 0.011, up=True)
    te = f.layer('teeth', 4, ['head'], step=0.0054, tris=2400, ink=0.7)
    for i in range(13):
        a = -1.30 + 2.60 * i / 12; q = c + V(np.sin(a) * 0.0690, 0.044 * np.cos(a) - 0.008, 0.052 + 0.024 * np.cos(a)); te.add(cone(q, q + V(-np.sin(a) * 0.010, -0.020 - 0.006 * (i % 2), 0.002), 0.0072, 0.0010), 0)
    ey = f.layer('sharkeye', 7, ['head'], step=0.0054, tris=420, gloss=1.0, ink=0.0); ey.both(lambda s: egg(c + V(s * 0.0665, 0.062, 0.046), (0.0100, 0.0115, 0.0125), turn(0, s * 0.45, 0)), 0); wh = f.layer('sharkwhite', 4, ['head'], step=0.0056, tris=420, ink=0.0); wh.both(lambda s: egg(c + V(s * 0.0640, 0.061, 0.045), (0.0110, 0.0165, 0.0185), turn(0, s * 0.45, 0)), 0)
    zi = f.layer('lining', 1, ['chest', 'belly', 'hip', 'neck', 'uarm'], step=0.0074, tris=2100); bands(f, zi, [w + 0.018], 0.0075, 0.0165); zi.add(f.over(lambda p: 0.0290, f.zone(y0=hip + 0.048, y1=hip + 0.062, x1=0.24)), 0); zi.cut(box((0, hip + 0.05, 0.12), (0.080, 0.05, 0.085), 0.004), 0.003)
    ch = f.layer('chain', 6, ['chest', 'neck', 'hip', 'thigh'], step=0.0064, gloss=1.0, tris=1500)
    for i in range(15): a = PI * (0.5 + 1.4 * (i / 14 - 0.5)); q = V(0.056 * np.cos(a), top - 0.022 - 0.070 * np.clip(np.sin(a), 0, 1) ** 1.3, 0); q[2] = front(f, q[1], 0.007, q[0]) if np.sin(a) > 0.1 else 0.02; ch.add(egg(q, (0.0080, 0.0062, 0.0062), turn(0, 0, np.cos(a))), 0)
    q = V(0, top - 0.106, 0); q[2] = front(f, q[1], 0.006); ch.add(cone(q, q + V(0, -0.034, -0.002), 0.0095, 0.0012), 0.003)
    p = f.layer('shorts', 2, ['hip', 'belly', 'thigh', 'shin'], step=0.0092, tris=3000); p.add(f.over(lambda q: 0.007 + 0.026 * np.clip((hip + 0.02 - q[:, 1]) / 0.28, 0, 1) ** 0.8, f.zone(y0=f.knee - 0.020, y1=hip + 0.036, x1=0.21)), 0); p.folds = creases([((s * f.dim['legw'], f.knee + 0.06, 0.04), 0.07, 140, (0.5, 1, 0.4)) for s in (-1, 1)] + [((s * 0.05, hip - 0.05, 0.05), 0.05, 150, (s, 1, 0)) for s in (-1, 1)], 0.0036)
    st = f.layer('stripe', 1, ['hip', 'belly', 'thigh', 'shin'], step=0.0080, tris=1100, ink=0.4); st.add(f.over(lambda q: 0.0092 + 0.026 * np.clip((hip + 0.02 - q[:, 1]) / 0.28, 0, 1) ** 0.8, f.zone(y0=f.knee - 0.019, y1=hip + 0.028, x0=f.dim['legw'], also=lambda q: np.abs(q[:, 2] + 0.05 * np.sin(q[:, 1] * 24)) - 0.013)), 0); st.folds = p.folds
    be = f.layer('belt', 7, ['hip', 'belly'], step=0.0080, gloss=0.5, tris=1200); f.belt(be, hip + 0.030, 0.016, 0.0150); z0 = front(f, hip + 0.03, 0.016); bu = f.layer('buckle', 6, ['hip', 'belly'], step=0.0062, gloss=1.0, tris=500); bu.add(ring((0, hip + 0.030, z0), 0.020, 0.0062, turn(PI / 2, 0, 0)), 0); bu.add(cone((0, hip + 0.044, z0), (0, hip + 0.012, z0 + 0.002), 0.0075, 0.0014), 0.002)
    f.wear('legskin', 3, ['shin', 'thigh', 'foot'], 0.0, f.zone(y0=f.ankle - 0.01, y1=f.knee + 0.02, x1=0.2), f.cut_, step=0.0084, tris=1300)
    hands(f, 3, f.dim['hand'] * 1.02); wr = f.layer('bracer', 7, ['farm', 'hand'], step=0.0072, gloss=0.5, tris=1400); wr.add(f.over(0.0090, f.zone(x0=xw - 0.062, x1=xw - 0.004, y0=0.6)), 0); sp = f.layer('studs', 6, ['farm'], step=0.0060, gloss=1.0, tris=1400)
    for s in (-1, 1):
        for i in range(8):
            for m in (0, 1): a = i / 8 * 2 * PI + m * 0.39; r_ = 0.040; q = V(s * (xw - 0.046 + m * 0.026), y + np.sin(a) * r_, np.cos(a) * r_); sp.add(cone(q, q + V(0, np.sin(a), np.cos(a)) * 0.014, 0.0072, 0.0010), 0)
    sh = f.layer('boot', 1, ['shin', 'foot', 'toe'], step=0.0084, gloss=0.35, tris=1900); shoe(sh, f, 0.130, 0.046, 0.060, 1.04, f.ankle + 0.075, 0.012); sole(f, 4, 0.134, 0.047, 0.028); la = f.layer('laces', 4, ['shin', 'foot', 'toe'], step=0.0066, tris=700); la.both(lambda s: tube([V(s * f.dim['legw'] - 0.022, 0.082, 0.045), V(s * f.dim['legw'] + 0.022, 0.092, 0.042)], [0.0055] * 2), 0); la.both(lambda s: tube([V(s * f.dim['legw'] - 0.024, 0.068, 0.066), V(s * f.dim['legw'] + 0.024, 0.074, 0.064)], [0.0055] * 2), 0)
    h = f.layer('hair', 5, ['head'], step=0.0068, tris=1500, gloss=0.3)
    for x, l_, dx in ((-0.036, 0.050, -0.2), (-0.012, 0.062, 0.3), (0.018, 0.050, 0.5), (0.044, 0.056, 0.2)): lock(h, [c + V(x * 0.8, 0.074, 0.040), c + V(x, 0.052, 0.068 - abs(x) * 0.25), c + V(x + dx * 0.03, 0.062 - l_, 0.078 - abs(x) * 0.45)], [0.014, 0.012, 0.0022], 0.005)
    return f

def fin(l, a, b, w, thin, up=False):
    """A shark's fin: from the middle of its foot to its tip."""
    a, b = V(*a), V(*b); d = b - a; n = 7
    for i in range(n):
        k = i / (n - 1); q = a + V(0, 0, (k - 0.5) * w * 1.5) if not up else a + V(0, (k - 0.5) * w * 1.5, 0); e = a + d * (1.0 - 0.10 * abs(k - (0.15 if not up else 0.8))); l.add(cone(q, a + d * 0.55 + (q - a) * 0.42, thin, thin * 0.8), 0.006); l.add(cone(a + d * 0.55 + (q - a) * 0.42, b, thin * 0.8, thin * 0.35), 0.006)

# ---- Wren: watches from above --------------------------------------------------
def wren():
    f = Figure('wren', dict(muscle=.66, weight=.34, sex='female', eth={'caucasian': .5, 'african': .3, 'asian': .2}), 0.082, 0.064, 0.072, legs=1.12, wide=1.0, hands=1.12, feet=1.02, thick=1.04, head=1.1); y, c, hip, xe, xw, w = f.sh, f.hc, f.dim['hip'], f.xe, f.xw, f.dim['wide']; top = f.joints['neck'][1]; wa = f.dim['belly']; b0 = f.m.body.soft(0.007)
    head(f, jaw=0.76, chin=0.23, nose=0.0110, ear=0.018); f.wear('arm', 3, ['uarm', 'farm', 'chest', 'neck', 'head'], 0.0, f.zone(y0=0.74, y1=c[1] - 0.03, x1=xw), f.cut_, step=0.0080, tris=2300)
    f.wear('shirt', 1, TRUNK + ['uarm', 'neck'], 0.0040, f.zone(y0=wa - 0.02, y1=top + 0.008, x1=w + 0.040), b0, step=0.0080, tris=2300)
    bo = f.wear('bodice', 7, TRUNK, 0.0095, f.zone(y0=hip - 0.004, y1=y - 0.030, x1=w - 0.006, also=lambda p: p[:, 1] - (y - 0.040) - 0.10 * np.clip(np.abs(p[:, 0]) - 0.02, 0, 0.07)), step=0.0076, tris=2300, gloss=0.4); bo.folds = lambda p: 0.0010 * np.sin(np.abs(p[:, 0]) * 260)
    la = f.layer('lace', 6, TRUNK, step=0.0060, tris=1100, gloss=0.7)
    for i in range(4): q = wa - 0.010 + i * 0.030; z0 = front(f, q, 0.0110); la.add(tube([V(-0.017, q, z0 - 0.001), V(0.017, q + 0.012, z0 - 0.001)], [0.0034] * 2), 0); la.add(tube([V(0.017, q, z0 - 0.001), V(-0.017, q + 0.012, z0 - 0.001)], [0.0034] * 2), 0)
    f.belt(la, hip + 0.030, 0.0045, 0.0190, 0.12); bt = f.layer('belt', 7, ['hip', 'belly', 'thigh'], step=0.0074, tris=1700, gloss=0.4); f.belt(bt, hip + 0.030, 0.012, 0.0165, 0.12); bt.both(lambda s: box((s * 0.092, hip - 0.004, 0.030), (0.014, 0.026, 0.022), 0.008, turn(0, s * 0.6, 0)), 0.004)
    f.wear('legs', 2, LEG[:3] + ['belly'], 0.0036, f.zone(y0=f.knee - 0.05, y1=hip + 0.035, x1=0.16), b0, step=0.0082, tris=2200)
    b = f.layer('boot', 7, ['thigh', 'shin', 'foot', 'toe'], step=0.0078, gloss=0.4, tris=2500); shoe(b, f, 0.112, 0.032, 0.046, 0.95, f.knee + 0.004, 0.0100); f_ = f.layer('fold', 0, ['shin', 'thigh', 'foot'], step=0.0070, tris=1500); f_.add(f.over(0.0165, f.zone(y0=f.knee - 0.018, y1=f.knee + 0.008, x1=0.16)), 0); f_.add(f.over(0.0135, f.zone(y0=f.ankle + 0.050, y1=f.ankle + 0.060, x1=0.16)), 0); sole(f, 2, 0.114, 0.032, 0.018)
    br = f.layer('bracer', 0, ['farm', 'hand'], step=0.0070, tris=1300, gloss=0.3); br.add(f.over(lambda p: 0.0075 + 0.004 * np.clip((xw - 0.02 - np.abs(p[:, 0])) / 0.09, 0, 1), f.zone(x0=xe + 0.030, x1=xw - 0.006, y0=0.6)), 0); bg = f.layer('bracergold', 6, ['farm'], step=0.0060, tris=900, gloss=0.9); bands(f, bg, [xe + 0.034, xw - 0.012], 0.0040, 0.0135); hands(f, 7, f.dim['hand'] * 0.96, 0.2)
    ho = f.layer('hood', 0, ['head', 'neck', 'chest'], step=0.0078, tris=3800); ho.add(egg(c + V(0, 0.022, -0.016), (0.083, 0.088, 0.088)), 0); ho.add(tube([c + V(0, 0.082, 0.010), c + V(0, 0.074, -0.075), c + V(0, 0.046, -0.120)], [0.032, 0.030, 0.008]), 0.035); ho.add(tube([c + V(0, 0.090, 0.018), c + V(0, 0.078, 0.080)], [0.024, 0.006]), 0.03); ho.add(egg((0, top + 0.014, -0.010), (0.092, 0.036, 0.074)), 0.03); ho.add(egg((0, top - 0.010, -0.002), (0.130, 0.032, 0.078)), 0.02); ho.cut(egg(c + V(0, -0.034, 0.066), (0.0605, 0.084, 0.092)), 0.006); ho.cut(egg(c + V(0, 0.004, -0.010), (0.0725, 0.080, 0.078)), 0.0)
    ho.folds = creases([((0, top + 0.02, 0.06), 0.07, 170, (0.4, 1, 0)), ((0, c[1], -0.09), 0.07, 140, (0.4, 1, 0))], 0.0028); go = f.layer('hoodgold', 6, ['chest', 'neck'], step=0.0060, tris=300, gloss=1.0); go.add(egg((0, top - 0.018, front(f, top - 0.018, 0.026)), (0.013, 0.013, 0.007)), 0)
    fe = f.layer('mantle', 0, ['chest', 'uarm'], step=0.0078, tris=2600)
    for i in range(15): a = PI * (0.12 + 1.76 * i / 14) + PI / 2 - PI * 0.5 * 0 ; q = V(np.sin(a) * 0.118, top - 0.030 - 0.020 * abs(np.sin(a)), -0.006 + np.cos(a) * 0.066); d = V(np.sin(a) * 0.9, -0.75, np.cos(a) * 0.75); spike(fe, q, d, 0.066, 0.0195, 0.03, k=0.004)     # feathers over the shoulders
    cp, bones, ride = drape(f, 'cape', 0, top - 0.020, 0.300, 0.122, 0.205, 0.64, 'chest', 6, 4, 0.95, 0.0060, 0.011, 9, step=0.0082, tris=4200, z=-0.004, dip=lambda a: 0.050 * np.abs(np.sin(a * 4.5))); tp, b_, r_ = cp, bones, ride; li = f.layer('feathers', 1, ['chest'], step=0.0084, tris=1700); li.ride = ride; g0 = cp.ops[0][1]
    def tips(p): return np.maximum(g0(p) - 0.0016, p[:, 1] - 0.300 - 0.040 - 0.050 * np.abs(np.sin(np.arctan2(p[:, 0], -(p[:, 2] + 0.004) / 0.64) * 4.5)))
    tips.box = (g0.box[0], V(g0.box[1][0], 0.40, g0.box[1][2])); li.add(tips, 0)
    h = f.layer('hair', 5, ['head'], step=0.0066, gloss=0.35, tris=1900)
    for x0, x1, y2, r in ((-0.004, -0.040, 0.004, 0.015), (0.004, -0.018, 0.022, 0.013), (0.010, 0.030, 0.006, 0.015), (0.012, 0.050, -0.020, 0.015), (-0.010, -0.052, -0.030, 0.014)): lock(h, [c + V(x0, 0.082, 0.040), c + V(x1 * 0.6, 0.070, 0.068), c + V(x1, 0.044, 0.072 - abs(x1) * 0.35), c + V(x1 * 1.12, y2, 0.072 - abs(x1) * 0.55)], [r * 0.8, r, r * 0.8, 0.0025], 0.005)
    tresses(f, 'pony', 5, [c + V(0.052, -0.050, 0.030), c + V(0.060, -0.110, 0.066), c + V(0.058, -0.175, 0.094), c + V(0.056, -0.240, 0.094), c + V(0.054, -0.295, 0.090)], [0.016, 0.019, 0.019, 0.016, 0.009], 'chest', 0.0, 4, 900, 0.35); tie = f.layer('tie', 6, ['chest'], step=0.0060, tris=260, gloss=0.8); tie.add(ring(c + V(0.0555, -0.250, 0.094), 0.014, 0.0050), 0)
    qu = f.layer('quiver', 7, ['chest', 'hip', 'belly'], step=0.0080, gloss=0.4, tris=1000); qu.add(cone((0.090, 0.560, -0.118), (-0.062, 0.795, -0.112), 0.024, 0.031), 0); ar = f.layer('arrows', 1, ['chest'], step=0.0066, tris=1100)
    for i in range(5): a = V(-0.060 + (i - 2) * 0.010, 0.795, -0.112 + 0.012 * (i % 2)); d = V(-0.54, 0.84, 0); ar.add(cone(a, a + d * 0.090, 0.0032), 0); ar.add(box(a + d * 0.076, (0.0100, 0.0190, 0.0030), 0.002, turn(0, i * 0.8, 0.57)), 0.002)
    return f

# ---- Pip: built in a shed, out of the best parts ---------------------------------
def pip():
    f = Figure('pip', dict(muscle=.70, weight=.40, eth={'asian': 1.0}), 0.098, 0.084, 0.088, legs=0.92, wide=1.10, arms=1.0, hands=1.75, feet=1.60, trunk=0.94, thick=1.05, head=1.30); y, c, hip, xe, xw, w = f.sh, f.hc, f.dim['hip'], f.xe, f.xw, f.dim['wide']; top = f.joints['neck'][1]; wa = f.dim['belly']; b0 = f.m.body.soft(0.010); H_ = f.dim['hand']; lx = f.dim['legw']
    l = f.layer('skin', 7, ['head'], step=0.0072, tris=1800, gloss=1.0); l.add(egg(c + V(0, 0.000, 0.002), (0.079, 0.080, 0.080)), 0); f.face = l; f.face_size = (0.079, 0.086, 0.080)                        # a dark visor with eyes of light
    he = f.layer('helmet', 1, ['head'], step=0.0078, gloss=0.6, tris=3800); he.add(egg(c + V(0, 0.012, -0.010), (0.094, 0.098, 0.096)), 0); he.add(egg(c + V(0, -0.074, 0.028), (0.052, 0.030, 0.056)), 0.02); he.cut(egg(c + V(0, -0.004, 0.092), (0.070, 0.056, 0.066)), 0.010); he.cut(egg(c + V(0, 0, 0), (0.0835, 0.084, 0.084)), 0)
    cr = f.layer('crest', 0, ['head'], step=0.0072, gloss=0.5, tris=2400); cr.add(tube([c + V(0, 0.070, 0.078), c + V(0, 0.112, 0.030), c + V(0, 0.122, -0.040), c + V(0, 0.095, -0.115)], [0.010, 0.017, 0.018, 0.006]), 0); cr.both(lambda s: egg(c + V(s * 0.094, -0.006, -0.010), (0.017, 0.034, 0.034)), 0); cr.both(lambda s: tube([c + V(s * 0.102, 0.010, -0.014), c + V(s * 0.118, 0.066, -0.050), c + V(s * 0.122, 0.118, -0.088)], [0.014, 0.011, 0.0025]), 0.008)
    el = f.layer('earlamp', 8, ['head'], step=0.0056, tris=420, gloss=1.0, ink=0.0); el.both(lambda s: egg(c + V(s * 0.108, -0.006, -0.010), (0.0060, 0.017, 0.017)), 0)
    su = f.wear('suit', 2, TRUNK + ['uarm', 'farm', 'neck', 'thigh', 'shin', 'head', 'hand'], 0.0025, f.zone(y0=f.ankle, y1=top + 0.045, x1=xw), b0, step=0.0088, tris=4600, gloss=0.2); su.folds = lambda p: 0.0016 * np.sin(p[:, 1] * 300) * (np.abs(p[:, 1] - wa) < 0.045) * (np.abs(p[:, 0]) < 0.12)
    ch = f.layer('chest', 1, TRUNK + ['neck', 'uarm'], step=0.0080, tris=3000, gloss=0.6); ch.add(f.over(0.0190, f.zone(y0=wa + 0.040, y1=top - 0.004, x1=w - 0.018, also=lambda p: wa + 0.040 + 0.55 * np.abs(p[:, 0]) - p[:, 1])), 0); ch.add(f.over(0.0150, f.zone(y0=hip - 0.045, y1=hip + 0.040, x1=0.2, also=lambda p: hip - 0.052 + 0.95 * np.abs(p[:, 0]) - p[:, 1])), 0); ch.cut(box((0, y - 0.030, 0.13), (0.0035, 0.09, 0.05), 0.001), 0.002)
    ye = f.layer('armour', 0, TRUNK + ['uarm', 'farm', 'thigh', 'shin', 'foot'], step=0.0082, tris=5200, gloss=0.55); ye.both(lambda s: egg((s * (w + 0.018), y + 0.014, 0), (0.050, 0.044, 0.052), turn(0, 0, -s * 0.2)), 0); ye.both(lambda s: egg((s * (w + 0.058), y + 0.040, -0.006), (0.040, 0.018, 0.034), turn(0, 0, s * 0.45)), 0.006)
    ye.add(f.over(lambda p: 0.0130 + 0.012 * np.clip((np.abs(p[:, 0]) - xe - 0.03) / 0.09, 0, 1), f.zone(x0=xe + 0.026, x1=xw - 0.010, y0=0.5)), 0); ye.add(f.over(0.0125, f.zone(y0=f.knee + 0.050, y1=hip - 0.050, x1=0.2, also=lambda p: -p[:, 2] - 0.012)), 0); ye.add(f.over(lambda p: 0.0130 + 0.016 * np.clip((f.knee - p[:, 1]) / 0.12, 0, 1), f.zone(y0=f.ankle + 0.030, y1=f.knee - 0.012, x1=0.2)), 0); ye.both(lambda s: egg((s * lx, f.knee + 0.010, 0.040), (0.030, 0.036, 0.024)), 0)
    z0 = front(f, y - 0.040, 0.020); re = f.layer('core', 8, ['chest'], step=0.0056, tris=420, gloss=1.0, ink=0.0); re.add(egg((0, y - 0.040, z0), (0.018, 0.018, 0.008)), 0); rr = f.layer('corering', 6, ['chest', 'belly', 'hip'], step=0.0062, tris=900, gloss=1.0); rr.add(ring((0, y - 0.040, z0 - 0.002), 0.024, 0.0060, turn(PI / 2 - 0.1, 0, 0)), 0); f.belt(rr, hip + 0.045, 0.006, 0.0170)
    ha = hands(f, 1, H_ * 0.98, 0.5); kn = f.layer('knuckle', 0, ['hand', 'fing'], step=0.0072, tris=1300, gloss=0.5); kn.both(lambda s: box((s * (xw + H_ * 0.62), y + 0.018, 0), (H_ * 0.66, H_ * 0.30, H_ * 0.92), 0.012), 0); kn.both(lambda s: box((s * (xw + H_ * 1.55), y + 0.013, 0), (H_ * 0.34, H_ * 0.24, H_ * 0.90), 0.010), 0.003)
    sh = f.layer('boot', 1, ['shin', 'foot', 'toe'], step=0.0085, gloss=0.55, tris=1900); shoe(sh, f, 0.138, 0.052, 0.066, 1.02, f.ankle + 0.045, 0.014); tc = f.layer('toecap', 0, ['toe', 'foot'], step=0.0078, tris=700, gloss=0.5); tc.both(lambda s: egg(V(s * lx, 0.036, 0.098), (0.053, 0.036, 0.044)), 0); tc.cut(box(V(0, -0.10, 0.03), (0.3, 0.10, 0.4), 0.002), 0.002); sole(f, 2, 0.140, 0.053, 0.026)
    pk = f.layer('pack', 7, ['chest', 'belly'], step=0.0085, tris=1500, gloss=0.6); pk.add(box((0, y - 0.050, -0.104), (0.062, 0.058, 0.030), 0.018), 0); pk.both(lambda s: cone((s * 0.050, y - 0.030, -0.128), (s * 0.064, y - 0.140, -0.130), 0.024, 0.030), 0.004); pk.both(lambda s: cone((s * 0.064, y - 0.134, -0.130), (s * 0.066, y - 0.170, -0.130), 0.022, 0.0), 0.0, cut=True); jl = f.layer('jet', 8, ['chest', 'belly'], step=0.0066, tris=300, ink=0.0); jl.both(lambda s: egg((s * 0.063, y - 0.122, -0.130), (0.016, 0.012, 0.016)), 0)
    wi = f.layer('wing', 0, ['chest', 'belly'], step=0.0076, tris=900, gloss=0.5)
    for s in (-1, 1): wi.add(tube([V(s * 0.055, y - 0.020, -0.128), V(s * 0.120, y + 0.030, -0.150), V(s * 0.175, y + 0.040, -0.172)], [0.013, 0.010, 0.003]), 0.006); wi.add(tube([V(s * 0.055, y - 0.045, -0.128), V(s * 0.115, y - 0.020, -0.150), V(s * 0.150, y - 0.022, -0.166)], [0.011, 0.008, 0.003]), 0.006)
    s_ = scarf(f, 5, top + 0.022, 0.050, 0.018, 0.10, tris=1200)
    for n, s in (('scarfa', -1), ('scarfb', 1)): ribbon(f, n, 5, (s * 0.022, top + 0.012, -0.056), (s * 0.16, 0.04, -1.0), 5, 0.070, 0.022)
    return f

ALL = dict(kite=kite, brick=brick, sable=sable, juno=juno, pepper=pepper, mako=mako, wren=wren, pip=pip)
