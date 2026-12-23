"""The fighters of CR8V Clash. Every shape here is our own."""
import numpy as np
from solid import *

HAND = ['uarm', 'farm', 'hand', 'fing', 'tips']; LEG = ['hip', 'thigh', 'shin', 'foot', 'toe']; TRUNK = ['hip', 'belly', 'chest']

class Figure:
    """Joints in the resting pose: arms straight out, legs straight down."""
    def __init__(self, name, hip, belly, chest, neck, head, wide, uarm, farm, leg_w, thigh, shin, hand=0.05, foot=0.10):
        self.name = name; self.layers = []; self.chains = []; self.dim = dict(hip=hip, belly=belly, chest=chest, neck=neck, head=head, wide=wide, uarm=uarm, farm=farm, legw=leg_w, thigh=thigh, shin=shin, hand=hand, foot=foot)
        j = self.joints = dict(hip=V(0, hip, 0), belly=V(0, belly, 0), chest=V(0, chest, 0), neck=V(0, neck, 0), head=V(0, head, 0)); self.ends = dict(hip=V(0, hip - 0.03, 0), belly=V(0, chest, 0), chest=V(0, neck - 0.03, 0), neck=V(0, head - 0.03, 0), head=V(0, head + 0.10, 0)); sh = neck - 0.035
        self.sh = sh
        for n, s in (('r', -1), ('l', 1)):
            j['uarm' + n] = V(s * wide, sh, 0); j['farm' + n] = V(s * (wide + uarm), sh, 0); w = wide + uarm + farm; j['hand' + n] = V(s * w, sh, 0); j['fing' + n] = V(s * (w + hand * 1.15), sh, 0); j['tips' + n] = V(s * (w + hand * 1.95), sh, 0)
            for a, b in (('uarm', 'farm'), ('farm', 'hand'), ('hand', 'fing'), ('fing', 'tips')): self.ends[a + n] = j[b + n]
            self.ends['tips' + n] = V(s * (w + hand * 2.8), sh, 0)
            j['thigh' + n] = V(s * leg_w, hip - 0.02, 0); j['shin' + n] = V(s * leg_w, hip - 0.02 - thigh, 0); y = hip - 0.02 - thigh - shin; j['foot' + n] = V(s * leg_w, y, 0); j['toe' + n] = V(s * leg_w, y - 0.03, foot * 0.75)
            for a, b in (('thigh', 'shin'), ('shin', 'foot'), ('foot', 'toe')): self.ends[a + n] = j[b + n]
            self.ends['toe' + n] = V(s * leg_w, y - 0.03, foot * 1.3)
        self.ankle = y
        self.names = ['hip', 'belly', 'chest', 'neck', 'head'] + [b + n for n in 'rl' for b in HAND] + [b + n for n in 'rl' for b in LEG[1:]]
    def layer(self, name, slot, bones, **k):
        out = []
        for b in bones: out += [b] if b in self.joints else [b + 'r', b + 'l']
        l = Layer(name, slot, out, **k); self.layers.append(l); return l
    def chain(self, name, points, holds):
        """A row of bones that swings behind `holds`."""
        first = len(self.names)
        for i in range(len(points) - 1):
            n = f'{name}{i}'; self.names.append(n); self.joints[n] = V(*points[i]); self.ends[n] = V(*points[i + 1])
        self.chains.append(dict(first=first, n=len(points) - 1, holds=holds)); return [f'{name}{i}' for i in range(len(points) - 1)]

# ---- Parts most of them share ------------------------------------------------
def hands(f, slot, r, gloss=0.0, bare=None, cuff=None):
    """Palm, four fingers in two joints, a thumb."""
    J = f.joints; l = f.layer('hand', slot, ['farm', 'hand', 'fing', 'tips'], step=0.0065, gloss=gloss, tris=1500, ink=0.8)
    for n, s in (('r', -1), ('l', 1)):
        w, k = J['hand' + n], J['fing' + n]; y = w[1]
        l.add(cone(w - V(s * r * 0.5, 0, 0), w + V(s * r * 0.35, 0, 0), r * 0.62, r * 0.68), 0.01); l.add(box((w + k) / 2 + V(s * r * 0.12, 0, 0), (r * 0.72, r * 0.42, r * 0.92), r * 0.32), r * 0.5)
        for i in range(4):
            z = (i - 1.5) * r * 0.47; long = [0.86, 1.0, 0.95, 0.76][i] * r; a = k + V(-s * r * 0.1, r * 0.02, -z); b = a + V(s * long, 0, -z * 0.05); c = b + V(s * long * 0.80, -r * 0.03, 0); l.add(cone(a, b, r * 0.27, r * 0.255), r * 0.10); l.add(cone(b, c, r * 0.255, r * 0.215), 0.0)
        a = w + V(s * r * 0.35, -r * 0.05, r * 0.62); b = a + V(s * r * 0.55, -r * 0.18, r * 0.52); l.add(cone(a, b, r * 0.32, r * 0.28), r * 0.25); l.add(cone(b, b + V(s * r * 0.55, -r * 0.10, r * 0.02), r * 0.28, r * 0.22), 0.0)
    return l

def head(f, slot, wide, tall, deep, jaw, chin=0.0, ear=0.03, nose=0.016):
    c = f.joints['head']; l = f.layer('skin', slot, ['head'], step=0.0085, tris=2200)
    l.add(egg(c + V(0, 0.018, -0.006), (wide, tall * 0.86, deep)), 0); l.add(egg(c + V(0, -tall * 0.42, deep * 0.16), (wide * jaw, tall * 0.56, deep * 0.80)), 0.05); l.add(egg(c + V(0, -tall * (0.80 + chin), deep * 0.46), (wide * 0.30, tall * 0.18, deep * 0.36)), 0.045)
    l.both(lambda s: egg(c + V(s * wide * 0.99, -tall * 0.12, -deep * 0.05), (ear * 0.38, ear, ear * 0.62), turn(0, s * 0.35, 0)), 0.008)
    l.add(egg(c + V(0, -tall * 0.27, deep * 1.02), (nose * 0.75, nose * 0.85, nose)), 0.016)
    f.face = l; f.face_size = (wide, tall, deep); return l

def neck(f, slot, r):
    l = f.layer('neck', slot, ['chest', 'neck', 'head'], step=0.01, tris=300); l.add(cone(V(0, f.joints['neck'][1] - 0.05, -0.006), f.joints['head'] - V(0, 0.03, 0.008), r * 1.15, r)); return l

def shoe(l, f, long, wide, tall, toe=1.0):
    for n, s in (('r', -1), ('l', 1)):
        a = f.joints['foot' + n]; y = a[1] - f.ankle
        l.add(egg(V(a[0], 0.60 * tall, long * 0.52), (wide * toe, tall * 0.60, long * 0.42)), 0.0); l.add(egg(V(a[0], 0.62 * tall, -long * 0.02), (wide * 0.86, tall * 0.72, long * 0.36)), 0.035); l.add(cone(V(a[0], tall * 0.7, 0), V(a[0], tall * 1.45, -0.004), wide * 0.80, wide * 0.76), 0.03)
        l.cut(box(V(a[0], -0.10, 0.03), (0.3, 0.10, 0.4), 0.002), 0.004)
    return l

def sole(f, slot, long, wide, tall, **k):
    l = f.layer('sole', slot, ['foot', 'toe'], step=0.0085, tris=700, **k)
    for n in 'rl':
        x = f.joints['foot' + n][0]; l.add(box(V(x, tall * 0.5, long * 0.62), (wide * 1.08, tall * 0.5, long * 0.36), tall * 0.45), 0); l.add(box(V(x, tall * 0.5, long * 0.02), (wide * 0.92, tall * 0.5, long * 0.42), tall * 0.45), 0.03)
    return l

def creases(places, amp):
    """Folds in cloth, strongest near the given points."""
    def f(p):
        out = np.zeros(len(p))
        for q, r, freq, way in places:
            d = np.linalg.norm(p - V(*q), axis=1); w = np.exp(-(d / r) ** 2); u = (p - V(*q)) @ V(*way); out += w * np.sin(u * freq + 2.2 * np.sin(p[:, 0] * 31 + p[:, 2] * 27))
        return out * amp
    return f

def lock(l, pts, radii, k=0.012): l.add(tube([V(*p) for p in pts], radii), k)

# ---- Kite: runs messages over the roofs ---------------------------------------
def kite():
    f = Figure('kite', 0.455, 0.52, 0.605, 0.755, 0.865, 0.088, 0.145, 0.135, 0.050, 0.205, 0.175, 0.040, 0.10); J = f.joints; y = f.sh
    head(f, 3, 0.088, 0.108, 0.092, 0.82); neck(f, 3, 0.031)
    t = f.layer('jacket', 0, TRUNK + ['uarm', 'neck'], step=0.0095, tris=2600)          # short, open at the bottom, sleeves pushed up
    t.add(lathe([[0.525, 0.086], [0.545, 0.094], [0.62, 0.100], [0.69, 0.106], [0.735, 0.084], [0.765, 0.045]], flat=0.74), 0); t.both(lambda s: cone((s * 0.075, y - 0.008, 0), (s * 0.175, y, 0), 0.046, 0.042), 0.035); t.both(lambda s: cone((s * 0.165, y, 0), (s * 0.205, y, 0), 0.044, 0.047), 0.008); t.cut(cone((0, 0.80, 0.05), (0, 0.72, 0.09), 0.045, 0.012), 0.01)
    t.folds = creases([((s * 0.10, 0.70, 0.02), 0.05, 150, (s, 0.7, 0)) for s in (-1, 1)] + [((0, 0.56, 0.05), 0.08, 170, (0.2, 1, 0))], 0.0022)
    b = f.layer('band', 1, TRUNK + ['uarm'], step=0.0085, tris=900); b.add(lathe([[0.517, 0.090], [0.522, 0.0985], [0.542, 0.0995], [0.548, 0.092]], flat=0.75), 0); b.both(lambda s: ring((s * 0.212, y, 0), 0.040, 0.010, turn(0, 0, np.pi / 2)), 0); b.add(tube([V(0.006, 0.545, 0.074), V(0.006, 0.64, 0.079), V(0.004, 0.715, 0.074)], [0.006, 0.006, 0.006]), 0)
    s_ = f.layer('stripe', 4, ['chest'], step=0.007, tris=260); s_.both(lambda s: box((s * 0.052, 0.655, 0.071), (0.018, 0.005, 0.006), 0.003, turn(0, s * 0.45, s * -0.35)), 0)
    a = f.layer('arm', 3, ['uarm', 'farm', 'hand'], step=0.0085, tris=900); a.both(lambda s: cone((s * 0.19, y, 0), (s * 0.235, y, 0), 0.031, 0.029), 0.01); a.both(lambda s: egg((s * 0.275, y - 0.002, 0), (0.055, 0.031, 0.031)), 0.02); a.both(lambda s: cone((s * 0.28, y, 0), (s * 0.375, y, 0), 0.027, 0.022), 0.015)
    g = f.layer('wrap', 2, ['farm', 'hand'], step=0.0075, tris=700); g.both(lambda s: cone((s * 0.315, y, 0), (s * 0.372, y, 0), 0.0315, 0.0285), 0)
    g.folds = lambda p: 0.0022 * np.sin(np.abs(p[:, 0]) * 420 + p[:, 1] * 60)
    hands(f, 1, 0.040, 0.3)
    p = f.layer('trousers', 2, LEG[:3] + ['belly'], step=0.0095, tris=2600)
    p.add(lathe([[0.40, 0.060], [0.43, 0.084], [0.47, 0.088], [0.525, 0.080], [0.535, 0.074]], flat=0.80), 0); p.both(lambda s: cone((s * 0.047, 0.43, 0), (s * 0.052, 0.25, 0.004), 0.056, 0.046), 0.022); p.both(lambda s: cone((s * 0.052, 0.25, 0.004), (s * 0.051, 0.125, -0.006), 0.046, 0.050), 0.03); p.both(lambda s: cone((s * 0.051, 0.115, -0.004), (s * 0.050, 0.085, -0.002), 0.047, 0.034), 0.015)
    p.folds = creases([((s * 0.05, 0.25, 0.02), 0.05, 190, (0, 1, 0.4)) for s in (-1, 1)] + [((s * 0.05, 0.12, 0.0), 0.045, 210, (0, 1, 0)) for s in (-1, 1)] + [((s * 0.03, 0.41, 0.05), 0.045, 170, (s, 1, 0)) for s in (-1, 1)], 0.0030)
    st = f.layer('side', 1, LEG[:3], step=0.0085, tris=500); st.both(lambda s: tube([V(s * 0.096, 0.44, 0.0), V(s * 0.0985, 0.34, 0.002), V(s * 0.0945, 0.255, 0.004), V(s * 0.0955, 0.13, -0.006)], [0.009, 0.010, 0.010, 0.010]), 0)
    shoe(f.layer('shoe', 1, ['shin', 'foot', 'toe'], step=0.0085, gloss=0.35, tris=1500), f, 0.112, 0.042, 0.060); sole(f, 4, 0.115, 0.043, 0.026)
    tg = f.layer('tongue', 0, ['foot', 'shin', 'toe'], step=0.0075, tris=420); tg.both(lambda s: tube([V(s * 0.05, 0.105, 0.030), V(s * 0.05, 0.080, 0.046), V(s * 0.05, 0.066, 0.075)], [0.016, 0.017, 0.013]), 0)
    c = J['head']; h = f.layer('hair', 5, ['head'], step=0.0085, gloss=0.25, tris=3000)
    h.add(egg(c + V(0, 0.034, -0.020), (0.095, 0.092, 0.092)), 0); h.cut(egg(c + V(0, -0.045, 0.085), (0.085, 0.085, 0.075)), 0.012)
    for x, up, back, r, l in ((-0.055, 0.075, -0.02, 0.034, 0.075), (0.0, 0.092, -0.01, 0.038, 0.090), (0.055, 0.075, -0.02, 0.034, 0.075), (-0.075, 0.035, -0.05, 0.032, 0.080), (0.075, 0.035, -0.05, 0.032, 0.080), (-0.03, 0.055, -0.075, 0.036, 0.085), (0.03, 0.055, -0.075, 0.036, 0.085), (0, 0.0, -0.085, 0.036, 0.075), (-0.05, -0.02, -0.07, 0.030, 0.06), (0.05, -0.02, -0.07, 0.030, 0.06)):
        a = c + V(x, up, back); lock(h, [a, a + V(x * 0.35, l * 0.42, -l * 0.55), a + V(x * 0.55, l * 0.55, -l * 1.05)], [r, r * 0.62, 0.004], 0.018)
    for x, l in ((-0.052, 0.050), (-0.020, 0.058), (0.018, 0.046), (0.048, 0.056)):
        a = c + V(x, 0.082, 0.060); lock(h, [a, a + V(x * 0.25 + 0.006, 0.012, 0.030), a + V(x * 0.4 + 0.016, 0.012 - l * 0.55, 0.036)], [0.022, 0.017, 0.004], 0.010)
    gg = f.layer('strap', 2, ['head'], step=0.0085, tris=700); gg.add(ring(c + V(0, 0.046, -0.004), 0.100, 0.0085, turn(-0.20, 0, 0), 1.6), 0); gg.both(lambda s: ring(c + V(s * 0.036, 0.070, 0.090), 0.027, 0.0085, turn(np.pi / 2 - 0.35, 0, -s * 0.25)), 0.004)
    gl = f.layer('glass', 6, ['head'], step=0.0065, gloss=1.0, tris=300); gl.both(lambda s: egg(c + V(s * 0.036, 0.070, 0.090), (0.027, 0.010, 0.027), turn(np.pi / 2 - 0.35, 0, -s * 0.25)), 0)
    sc = f.layer('scarf', 1, ['chest', 'neck'], step=0.0085, tris=1000); sc.add(ring((0, 0.765, 0.0), 0.047, 0.024, turn(0.16, 0, 0)), 0); sc.add(ring((0, 0.742, 0.006), 0.056, 0.020, turn(0.30, 0.3, 0)), 0.006); sc.folds = lambda p: 0.0028 * np.sin(np.arctan2(p[:, 0], p[:, 2]) * 9 + p[:, 1] * 220)
    for n, s in (('scarfa', -1), ('scarfb', 1)):
        pts = [(s * 0.022, 0.755, -0.055 - i * 0.082) for i in range(5)]; bones = f.chain(n, pts, 'chest'); t = f.layer(n, 1, bones, step=0.0085, tris=520); t.add(tube([V(*p) for p in pts], [0.012, 0.017, 0.021, 0.024, 0.019]), 0)
        t.ops = [('+', (lambda g: squash(g, 0.755, 0.42))(t.ops[0][1]), 0)]; t.folds = lambda p: 0.0015 * np.sin(p[:, 2] * 150)
    return f

def squash(f, y, k):
    """Flattens a shape towards a height, for ribbons."""
    def g(p): q = p.copy(); q[:, 1] = y + (q[:, 1] - y) / k; return f(q) * k
    g.box = f.box; return g

# ---- Brick: builds things, and takes them down ---------------------------------
def brick():
    f = Figure('brick', 0.415, 0.50, 0.60, 0.775, 0.865, 0.165, 0.165, 0.150, 0.068, 0.175, 0.160, 0.074, 0.105); J = f.joints; y = f.sh
    head(f, 3, 0.070, 0.086, 0.076, 1.02, 0.05, 0.022, 0.018); neck(f, 3, 0.060)
    c = J['head']
    sk = f.layer('arms', 3, ['chest', 'uarm', 'farm', 'hand', 'neck'], step=0.0100, tris=3000)                       # shoulders, arms, neck
    sk.both(lambda s: egg((s * 0.045, 0.762, -0.012), (0.080, 0.042, 0.048), turn(0, 0, -s * 0.30)), 0.03); sk.both(lambda s: egg((s * 0.182, y + 0.004, 0), (0.078, 0.080, 0.076)), 0.04); sk.both(lambda s: egg((s * 0.262, y + 0.012, 0.004), (0.076, 0.056, 0.058)), 0.035); sk.both(lambda s: egg((s * 0.258, y - 0.020, -0.006), (0.078, 0.046, 0.050)), 0.03); sk.both(lambda s: egg((s * 0.380, y, 0), (0.080, 0.057, 0.057)), 0.03); sk.both(lambda s: cone((s * 0.33, y, 0), (s * 0.47, y, 0), 0.044, 0.044), 0.03)
    t = f.layer('shirt', 4, TRUNK + ['neck'], step=0.0110, tris=2000); t.add(lathe([[0.44, 0.110], [0.50, 0.124], [0.58, 0.142], [0.66, 0.160], [0.72, 0.150], [0.765, 0.100], [0.785, 0.06]], flat=0.72), 0); t.both(lambda s: egg((s * 0.070, 0.680, 0.062), (0.085, 0.060, 0.050)), 0.035); t.add(egg((0, 0.53, 0.045), (0.100, 0.075, 0.062)), 0.04)
    t.folds = creases([((0, 0.52, 0.10), 0.09, 130, (0.3, 1, 0)), ((0.09, 0.60, 0.07), 0.05, 140, (1, 1, 0)), ((-0.09, 0.60, 0.07), 0.05, 140, (-1, 1, 0))], 0.0026)
    v = f.layer('vest', 0, TRUNK + ['neck'], step=0.0110, tris=2600); v.add(lathe([[0.452, 0.121], [0.50, 0.134], [0.58, 0.151], [0.66, 0.169], [0.72, 0.159], [0.762, 0.112], [0.782, 0.075]], flat=0.74), 0); v.both(lambda s: egg((s * 0.072, 0.680, 0.066), (0.086, 0.062, 0.053)), 0.035)
    v.cut(box((0, 0.60, 0.17), (0.040, 0.24, 0.12), 0.02), 0.012); v.cut(box((0, 0.785, 0.06), (0.062, 0.050, 0.10), 0.03), 0.012); v.both(lambda s: cone((s * 0.175, 0.735, -0.02), (s * 0.205, 0.665, 0.0), 0.062, 0.050), 0.01, cut=True)
    rs = f.layer('reflect', 6, TRUNK, step=0.0100, gloss=0.6, tris=1500); rs.add(lathe([[0.520, 0.135], [0.523, 0.1445], [0.553, 0.1505], [0.556, 0.142]], flat=0.745), 0); rs.both(lambda s: tube([V(s * 0.078, 0.555, 0.103), V(s * 0.086, 0.64, 0.120), V(s * 0.082, 0.72, 0.102), V(s * 0.072, 0.768, 0.045)], [0.0125] * 4), 0); rs.cut(box((0, 0.60, 0.17), (0.044, 0.24, 0.12), 0.02), 0.004)
    cu = f.layer('cuff', 0, ['farm', 'hand'], step=0.0100, tris=900, gloss=0.3); cu.both(lambda s: cone((s * 0.425, y, 0), (s * 0.462, y, 0), 0.055, 0.064), 0)
    st = f.layer('stone', 1, ['hand', 'fing', 'tips'], step=0.0100, tris=2600)                               # hands cast in concrete
    for s in (-1, 1):
        st.add(box((s * 0.525, y, 0), (0.066, 0.076, 0.072), 0.020), 0.0)
        for i in range(4): z = (i - 1.5) * 0.036; st.add(box((s * 0.600, y + 0.006, -z), (0.030, 0.046, 0.0165), 0.012), 0.004); st.add(box((s * 0.655, y - 0.002, -z), (0.030, 0.040, 0.0160), 0.012), 0.004)
        st.add(box((s * 0.545, y - 0.012, 0.082), (0.044, 0.030, 0.024), 0.014, turn(0, -s * 0.4, 0)), 0.006)
    st.folds = lambda p: 0.0030 * np.sin(p[:, 0] * 97 + 1.7 * np.sin(p[:, 1] * 83)) * np.sin(p[:, 1] * 71 + p[:, 2] * 88)
    ro = f.layer('rods', 7, ['hand'], step=0.0075, gloss=0.7, tris=700); ro.both(lambda s: cone((s * 0.500, y + 0.060, -0.035), (s * 0.470, y + 0.112, -0.052), 0.0080), 0); ro.both(lambda s: cone((s * 0.535, y + 0.060, 0.010), (s * 0.520, y + 0.125, 0.004), 0.0080), 0); ro.both(lambda s: cone((s * 0.500, y + 0.060, 0.045), (s * 0.480, y + 0.100, 0.060), 0.0080), 0)
    p = f.layer('trousers', 2, LEG[:3] + ['belly'], step=0.0110, tris=2300); p.add(lathe([[0.35, 0.09], [0.385, 0.115], [0.43, 0.122], [0.475, 0.119], [0.485, 0.11]], flat=0.80), 0); p.both(lambda s: cone((s * 0.066, 0.385, 0), (s * 0.070, 0.225, 0.006), 0.075, 0.060), 0.025); p.both(lambda s: cone((s * 0.070, 0.225, 0.006), (s * 0.069, 0.095, -0.004), 0.060, 0.062), 0.03)
    p.folds = creases([((s * 0.07, 0.22, 0.03), 0.06, 150, (0, 1, 0.4)) for s in (-1, 1)] + [((s * 0.07, 0.10, 0.0), 0.05, 170, (0, 1, 0)) for s in (-1, 1)], 0.0036)
    kn = f.layer('knee', 7, ['thigh', 'shin'], step=0.0095, gloss=0.3, tris=500); kn.both(lambda s: egg((s * 0.070, 0.222, 0.056), (0.043, 0.052, 0.027)), 0)
    be = f.layer('belt', 7, ['hip', 'belly'], step=0.0095, gloss=0.4, tris=1200); be.add(lathe([[0.448, 0.119], [0.452, 0.128], [0.482, 0.128], [0.486, 0.119]], flat=0.81), 0); be.both(lambda s: box((s * 0.118, 0.425, 0.040), (0.026, 0.036, 0.030), 0.012, turn(0, s * 0.8, 0)), 0.004); be.add(box((0.05, 0.425, -0.098), (0.030, 0.034, 0.020), 0.012), 0.004)
    bu = f.layer('buckle', 6, ['hip', 'belly'], step=0.0075, gloss=1.0, tris=300); bu.add(box((0, 0.467, 0.104), (0.026, 0.020, 0.008), 0.005), 0); bu.cut(box((0, 0.467, 0.112), (0.014, 0.009, 0.01), 0.002), 0)
    shoe(f.layer('boot', 7, ['shin', 'foot', 'toe'], step=0.0095, gloss=0.35, tris=1500), f, 0.118, 0.054, 0.066, 1.06); sole(f, 5, 0.120, 0.056, 0.026)
    h = f.layer('beard', 5, ['head'], step=0.0080, tris=2000, gloss=0.1); h.add(egg(c + V(0, -0.058, 0.026), (0.073, 0.058, 0.062)), 0); h.add(egg(c + V(0, -0.098, 0.052), (0.046, 0.040, 0.034)), 0.03); h.both(lambda s: egg(c + V(s * 0.066, -0.015, 0.012), (0.014, 0.050, 0.030)), 0.02); h.add(egg(c + V(0, -0.012, -0.036), (0.068, 0.050, 0.047)), 0.015); h.cut(egg(c + V(0, -0.010, 0.082), (0.058, 0.032, 0.040)), 0.012); h.both(lambda s: tube([c + V(0, -0.031, 0.086), c + V(s * 0.026, -0.036, 0.083), c + V(s * 0.046, -0.050, 0.070)], [0.012, 0.012, 0.005]), 0.006); h.cut(egg(c + V(0, -0.053, 0.094), (0.024, 0.0065, 0.030)), 0.004); h.folds = lambda p: 0.0018 * np.sin(p[:, 0] * 260 + 2 * np.sin(p[:, 1] * 70))
    hat = f.layer('hat', 6, ['head'], step=0.0085, gloss=0.8, tris=2200); hat.add(egg(c + V(0, 0.040, -0.004), (0.092, 0.080, 0.098)), 0); hat.cut(box(c + V(0, -0.064, 0), (0.2, 0.094, 0.2), 0.003), 0.004); hat.add(egg(c + V(0, 0.034, 0.024), (0.100, 0.0085, 0.118)), 0.012); hat.add(tube([c + V(0, 0.092, 0.080), c + V(0, 0.126, 0.03), c + V(0, 0.128, -0.03), c + V(0, 0.098, -0.080)], [0.016] * 4), 0.016); hat.both(lambda s: tube([c + V(s * 0.040, 0.082, 0.072), c + V(s * 0.044, 0.110, 0.02), c + V(s * 0.044, 0.108, -0.035), c + V(s * 0.038, 0.082, -0.076)], [0.008] * 4), 0.010)
    return f

# ---- Sable: a duellist in a long coat --------------------------------------------
def sable():
    f = Figure('sable', 0.480, 0.545, 0.625, 0.775, 0.878, 0.082, 0.150, 0.145, 0.044, 0.215, 0.195, 0.036, 0.095); J = f.joints; y = f.sh
    head(f, 3, 0.074, 0.094, 0.080, 0.78); neck(f, 3, 0.027); c = J['head']
    t = f.layer('coat', 0, TRUNK + ['uarm', 'farm', 'neck'], step=0.0092, tris=3200); t.add(lathe([[0.470, 0.092], [0.50, 0.078], [0.545, 0.070], [0.62, 0.090], [0.69, 0.099], [0.735, 0.080], [0.775, 0.042]], flat=0.74), 0); t.both(lambda s: egg((s * 0.040, 0.672, 0.038), (0.044, 0.036, 0.034)), 0.04); t.both(lambda s: cone((s * 0.070, y - 0.006, 0), (s * 0.23, y, 0), 0.041, 0.032), 0.03); t.both(lambda s: cone((s * 0.23, y, 0), (s * 0.345, y, 0), 0.032, 0.040), 0.02)
    t.folds = creases([((s * 0.235, y, 0), 0.035, 190, (1, 0.4, 0)) for s in (-1, 1)] + [((0, 0.55, 0.06), 0.06, 170, (0.3, 1, 0)), ((s := 0.08, 0.70, 0.03), 0.045, 150, (1, 0.8, 0)), ((-0.08, 0.70, 0.03), 0.045, 150, (-1, 0.8, 0))], 0.0022)
    pa = f.layer('shoulder', 1, ['uarm', 'chest'], step=0.0085, gloss=0.5, tris=900); pa.both(lambda s: egg((s * 0.110, y + 0.022, 0), (0.054, 0.030, 0.052), turn(0, 0, -s * 0.35)), 0)
    tr = f.layer('trim', 1, TRUNK + ['farm', 'neck'], step=0.0080, tris=1700); tr.add(tube([V(0.020, 0.50, 0.066), V(0.020, 0.555, 0.054), V(0.020, 0.66, 0.083), V(0.016, 0.735, 0.062)], [0.006] * 4), 0); tr.both(lambda s: ring((s * 0.346, y, 0), 0.036, 0.0095, turn(0, 0, np.pi / 2)), 0)
    co = f.layer('collar', 1, ['chest', 'neck'], step=0.0080, tris=900); co.add(lathe([[0.750, 0.054], [0.765, 0.052], [0.812, 0.066], [0.822, 0.064]], flat=0.95), 0); co.cut(lathe([[0.745, 0.044], [0.80, 0.053], [0.84, 0.060]], flat=0.95), 0.003); co.cut(box((0, 0.80, 0.075), (0.026, 0.06, 0.045), 0.012, turn(-0.2)), 0.008)
    be = f.layer('sash', 1, ['hip', 'belly'], step=0.0085, tris=900); be.add(lathe([[0.500, 0.076], [0.505, 0.085], [0.545, 0.078], [0.550, 0.068]], flat=0.78), 0); be.folds = lambda p: 0.0020 * np.sin(p[:, 1] * 260 + p[:, 0] * 40)
    bu = f.layer('clasp', 6, ['hip', 'belly', 'chest'], step=0.0065, gloss=1.0, tris=420); bu.add(egg((0.0, 0.525, 0.066), (0.016, 0.016, 0.008)), 0); bu.both(lambda s: egg((0.020 + s * 0.018, 0.655, 0.082), (0.0065, 0.0065, 0.005)), 0); bu.both(lambda s: egg((0.020 + s * 0.018, 0.615, 0.074), (0.0065, 0.0065, 0.005)), 0)
    hands(f, 2, 0.036, 0.4)
    p = f.layer('legs', 2, LEG[:3] + ['belly'], step=0.0092, tris=1800); p.add(lathe([[0.43, 0.060], [0.455, 0.079], [0.49, 0.080], [0.53, 0.066]], flat=0.80), 0); p.both(lambda s: cone((s * 0.042, 0.455, 0), (s * 0.044, 0.25, 0.004), 0.049, 0.034), 0.02); p.both(lambda s: egg((s * 0.044, 0.185, -0.008), (0.032, 0.070, 0.034)), 0.025); p.both(lambda s: cone((s * 0.044, 0.25, 0.004), (s * 0.044, 0.06, 0), 0.033, 0.026), 0.02)
    b = f.layer('boot', 0, ['shin', 'foot', 'toe', 'thigh'], step=0.0085, gloss=0.55, tris=2000); shoe(b, f, 0.104, 0.034, 0.052); b.both(lambda s: cone((s * 0.044, 0.075, 0), (s * 0.044, 0.215, -0.007), 0.035, 0.0455), 0.03); b.both(lambda s: egg((s * 0.044, 0.232, 0.018), (0.032, 0.034, 0.026)), 0.015)
    bt = f.layer('boottop', 1, ['shin', 'foot'], step=0.0080, tris=700, gloss=0.5); bt.both(lambda s: ring((s * 0.044, 0.212, -0.007), 0.0440, 0.0075), 0); bt.both(lambda s: ring((s * 0.044, 0.085, 0.0), 0.0365, 0.0065), 0); sole(f, 7, 0.106, 0.035, 0.018)
    tails = []                                        # the coat, from the waist down, in four panels that swing
    for n, x, z, w in (('taila', -0.052, -0.050, 0.046), ('tailb', 0.052, -0.050, 0.046), ('tailc', -0.082, 0.010, 0.036), ('taild', 0.082, 0.010, 0.036)):
        long = 0.075 if z < 0 else 0.062; pts = [(x * (1 + 0.13 * i), 0.500 - i * long, z * (1 + 0.16 * i)) for i in range(5)]; bones = f.chain(n, pts, 'hip'); q = f.layer(n, 0, ['hip'] + bones, step=0.0085, tris=640); a = np.arctan2(x, z)
        for i in range(4): m = (V(*pts[i]) + V(*pts[i + 1])) / 2; q.add(box(m, (w * (0.92 + 0.10 * i), long * 0.80, 0.0085), 0.0075, turn(0, a, 0)), 0.012)
        r = f.layer(n + 'hem', 1, bones, step=0.0075, tris=300); r.add(box(V(*pts[4]) + V(0, -0.002, 0), (w * 1.27, 0.0075, 0.0105), 0.006, turn(0, a, 0)), 0)
    h = f.layer('hair', 5, ['head'], step=0.0080, gloss=0.35, tris=3000); h.add(egg(c + V(0, 0.030, -0.016), (0.084, 0.084, 0.086)), 0); h.cut(egg(c + V(0.004, -0.045, 0.080), (0.070, 0.086, 0.066)), 0.010)
    h.add(egg(c + V(0, -0.030, -0.040), (0.068, 0.062, 0.046)), 0.02)
    lock(h, [c + V(-0.030, 0.092, 0.050), c + V(-0.062, 0.062, 0.070), c + V(-0.080, 0.0, 0.048), c + V(-0.078, -0.075, 0.034)], [0.020, 0.024, 0.018, 0.003]); lock(h, [c + V(-0.026, 0.096, 0.050), c + V(0.020, 0.080, 0.078), c + V(0.060, 0.040, 0.072), c + V(0.076, -0.020, 0.050)], [0.020, 0.025, 0.022, 0.004]); lock(h, [c + V(-0.024, 0.090, 0.055), c + V(-0.006, 0.070, 0.086), c + V(0.012, 0.030, 0.092)], [0.018, 0.019, 0.003]); lock(h, [c + V(0.074, 0.020, 0.030), c + V(0.082, -0.035, 0.030), c + V(0.074, -0.090, 0.028)], [0.020, 0.016, 0.003])
    h.folds = lambda p: 0.0016 * np.sin(p[:, 0] * 210 + p[:, 2] * 120)
    kn = f.layer('knot', 1, ['head'], step=0.0075, tris=300); kn.add(ring(c + V(0, 0.060, -0.098), 0.017, 0.0095, turn(1.0)), 0)
    pts = [c + V(0, 0.062, -0.094), c + V(0, 0.050, -0.150), c + V(0, 0.000, -0.190), c + V(0, -0.075, -0.205), c + V(0, -0.155, -0.205), c + V(0, -0.225, -0.198)]; bones = f.chain('pony', pts, 'head'); q = f.layer('pony', 5, bones, step=0.0085, gloss=0.35, tris=900); q.add(tube([V(*p) for p in pts], [0.018, 0.032, 0.036, 0.032, 0.024, 0.004]), 0); q.folds = lambda p: 0.0022 * np.sin(p[:, 0] * 240 + p[:, 1] * 30)
    return f

# ---- Juno: never quite touches the ground ------------------------------------------
def juno():
    f = Figure('juno', 0.430, 0.495, 0.575, 0.715, 0.840, 0.078, 0.140, 0.130, 0.046, 0.190, 0.165, 0.040, 0.085); J = f.joints; y = f.sh
    head(f, 3, 0.098, 0.112, 0.098, 0.84); neck(f, 3, 0.029); c = J['head']
    t = f.layer('suit', 1, TRUNK + ['uarm', 'farm', 'neck', 'thigh', 'shin'], step=0.0095, tris=4200, gloss=0.25); t.add(lathe([[0.39, 0.070], [0.42, 0.086], [0.465, 0.085], [0.52, 0.076], [0.59, 0.088], [0.65, 0.092], [0.69, 0.074], [0.725, 0.042]], flat=0.80), 0); t.both(lambda s: cone((s * 0.066, y - 0.004, 0), (s * 0.215, y, 0), 0.041, 0.034), 0.03); t.both(lambda s: cone((s * 0.215, y, 0), (s * 0.325, y, 0), 0.034, 0.040), 0.02); t.both(lambda s: cone((s * 0.045, 0.41, 0), (s * 0.047, 0.215, 0.004), 0.053, 0.042), 0.022); t.both(lambda s: cone((s * 0.047, 0.215, 0.004), (s * 0.046, 0.12, 0), 0.041, 0.043), 0.02)
    t.folds = creases([((s * 0.22, y, 0), 0.035, 190, (1, 0.3, 0)) for s in (-1, 1)] + [((s * 0.047, 0.215, 0.02), 0.045, 190, (0, 1, 0.3)) for s in (-1, 1)] + [((0, 0.50, 0.05), 0.06, 170, (0.3, 1, 0))], 0.0022)
    pi = f.layer('pink', 0, TRUNK + ['uarm', 'farm', 'neck', 'thigh', 'shin'], step=0.0085, tris=2400); pi.add(ring((0, 0.712, 0.002), 0.052, 0.019, turn(0.14, 0, 0)), 0); pi.both(lambda s: ring((s * 0.215, y, 0), 0.035, 0.0070, turn(0, 0, np.pi / 2)), 0); pi.both(lambda s: ring((s * 0.330, y, 0), 0.036, 0.0110, turn(0, 0, np.pi / 2)), 0); pi.both(lambda s: egg((s * 0.047, 0.216, 0.034), (0.034, 0.038, 0.021)), 0); pi.both(lambda s: tube([V(s * 0.080, 0.45, 0.012), V(s * 0.077, 0.52, 0.010), V(s * 0.090, 0.62, 0.008)], [0.009, 0.009, 0.009]), 0)
    em = f.layer('star', 6, ['chest'], step=0.0060, tris=420, gloss=0.8)
    for i in range(5): a = np.pi / 2 + i * np.pi * 0.4; em.add(cone((0, 0.628, 0.075), (np.cos(a) * 0.026, 0.628 + np.sin(a) * 0.026, 0.072), 0.012, 0.003), 0.006)
    hands(f, 0, 0.041, 0.2)
    b = f.layer('boot', 0, ['shin', 'foot', 'toe'], step=0.0090, gloss=0.3, tris=1900); shoe(b, f, 0.096, 0.045, 0.068, 1.05); b.both(lambda s: cone((s * 0.046, 0.085, 0), (s * 0.046, 0.150, 0), 0.046, 0.052), 0.02); w = f.layer('bootband', 2, ['shin', 'foot', 'toe'], step=0.0085, gloss=0.4, tris=900); w.both(lambda s: ring((s * 0.046, 0.150, 0), 0.047, 0.0100), 0); w.both(lambda s: egg((s * 0.046, 0.018, 0.045), (0.034, 0.016, 0.050)), 0)
    h = f.layer('hair', 5, ['head'], step=0.0090, tris=3400, gloss=0.2); h.add(egg(c + V(0, 0.034, -0.020), (0.107, 0.099, 0.100)), 0); h.cut(egg(c + V(0, -0.048, 0.092), (0.094, 0.094, 0.082)), 0.012); h.both(lambda s: egg(c + V(s * 0.092, 0.112, -0.020), (0.054, 0.054, 0.052)), 0.004)
    h.add(egg(c + V(0, -0.040, -0.045), (0.082, 0.062, 0.050)), 0.02)
    for x in (-0.062, -0.030, 0.004, 0.036, 0.066): lock(h, [c + V(x * 0.7, 0.105, 0.045), c + V(x, 0.078, 0.088), c + V(x * 1.12, 0.036, 0.098 - abs(x) * 0.3)], [0.022, 0.021, 0.004], 0.010)
    h.both(lambda s: tube([c + V(s * 0.094, 0.03, 0.030), c + V(s * 0.102, -0.03, 0.026), c + V(s * 0.094, -0.085, 0.020)], [0.022, 0.017, 0.003]), 0.010); h.folds = lambda p: 0.0017 * np.sin(p[:, 0] * 190 + p[:, 1] * 150)
    ph = f.layer('phones', 0, ['head'], step=0.0085, gloss=0.5, tris=1200); ph.both(lambda s: egg(c + V(s * 0.106, -0.018, -0.004), (0.020, 0.036, 0.036)), 0); ph.both(lambda s: ring(c + V(s * 0.063, 0.080, -0.018), 0.036, 0.010, turn(0, 0, -s * 0.85)), 0); p2 = f.layer('phone2', 2, ['head'], step=0.0075, gloss=0.8, tris=500); p2.both(lambda s: egg(c + V(s * 0.120, -0.018, -0.004), (0.011, 0.020, 0.020)), 0); p2.add(tube([c + V(0.112, -0.030, 0.012), c + V(0.098, -0.066, 0.062), c + V(0.055, -0.074, 0.094)], [0.0045, 0.0045, 0.0085]), 0)
    r = f.layer('halo', 2, ['halo0'], step=0.0110, gloss=0.8, tris=1500); bones = f.chain('halo', [(0, 0.44, 0), (0, 0.46, 0)], 'hip'); r.bones = bones; r.add(ring((0, 0.44, 0), 0.186, 0.0165, flat=1.25), 0); g = f.layer('halolamp', 8, bones, step=0.0085, gloss=1.0, tris=900, ink=0.0)
    for i in range(8): a = i * np.pi / 4; g.add(egg((np.cos(a) * 0.200, 0.44, np.sin(a) * 0.200), (0.012, 0.010, 0.012)), 0)
    pk = f.layer('pack', 2, ['chest'], step=0.0095, gloss=0.5, tris=700); pk.add(box((0, 0.605, -0.088), (0.046, 0.056, 0.026), 0.016), 0); pk.both(lambda s: cone((s * 0.026, 0.545, -0.092), (s * 0.026, 0.530, -0.092), 0.017, 0.013), 0.004)
    return f

# ---- Pepper: cooks in the street, for whoever is hungry -----------------------
def pepper():
    f = Figure('pepper', 0.445, 0.51, 0.595, 0.745, 0.858, 0.090, 0.142, 0.132, 0.052, 0.200, 0.170, 0.050, 0.10); J = f.joints; y = f.sh; c = J['head']
    head(f, 3, 0.088, 0.106, 0.090, 0.86); neck(f, 3, 0.031)
    t = f.layer('jacket', 4, TRUNK + ['uarm', 'neck'], step=0.0095, tris=2500)                # a cook's jacket, the sleeves rolled up
    t.add(lathe([[0.455, 0.092], [0.50, 0.090], [0.56, 0.088], [0.63, 0.098], [0.69, 0.102], [0.73, 0.080], [0.758, 0.045]], flat=0.76), 0); t.both(lambda s: egg((s * 0.038, 0.655, 0.040), (0.043, 0.036, 0.034)), 0.04); t.both(lambda s: cone((s * 0.075, y - 0.006, 0), (s * 0.205, y, 0), 0.045, 0.043), 0.03); t.both(lambda s: ring((s * 0.212, y, 0), 0.036, 0.015, turn(0, 0, np.pi / 2)), 0.006)
    t.folds = creases([((s * 0.10, 0.69, 0.02), 0.05, 150, (s, 0.7, 0)) for s in (-1, 1)] + [((0, 0.56, 0.05), 0.08, 160, (0.2, 1, 0))], 0.0021)
    co = f.layer('collar', 0, ['chest', 'neck'], step=0.0080, tris=800); co.add(ring((0, 0.752, 0.004), 0.043, 0.017, turn(0.20, 0, 0)), 0); co.both(lambda s: egg((s * 0.016, 0.722, 0.066), (0.018, 0.026, 0.010), turn(0, 0, s * 0.5)), 0.006)       # neckerchief
    a = f.layer('arm', 3, ['uarm', 'farm', 'hand'], step=0.0085, tris=900); a.both(lambda s: cone((s * 0.19, y, 0), (s * 0.235, y, 0), 0.032, 0.030), 0.01); a.both(lambda s: egg((s * 0.280, y - 0.002, 0), (0.056, 0.033, 0.033)), 0.02); a.both(lambda s: cone((s * 0.28, y, 0), (s * 0.375, y, 0), 0.028, 0.024), 0.015)
    m = f.layer('mitt', 1, ['farm', 'hand', 'fing', 'tips'], step=0.0085, tris=2400)           # oven gloves, big ones
    for s in (-1, 1): m.add(cone((s * 0.330, y, 0), (s * 0.372, y, 0), 0.040, 0.044), 0); m.add(egg((s * 0.420, y, 0), (0.058, 0.040, 0.058)), 0.02); m.add(egg((s * 0.470, y - 0.002, 0), (0.052, 0.036, 0.054)), 0.02); m.add(tube([V(s * 0.395, y - 0.006, 0.040), V(s * 0.425, y - 0.010, 0.076), V(s * 0.455, y - 0.012, 0.088)], [0.024, 0.024, 0.019]), 0.012)
    m.folds = lambda p: 0.0013 * np.sin(p[:, 0] * 150) * np.sin(p[:, 2] * 150)
    mc = f.layer('mittcuff', 0, ['farm', 'hand'], step=0.0080, tris=900); mc.both(lambda s: ring((s * 0.328, y, 0), 0.036, 0.0125, turn(0, 0, np.pi / 2)), 0)
    p = f.layer('trousers', 2, LEG[:3] + ['belly'], step=0.0095, tris=2400); p.add(lathe([[0.39, 0.066], [0.42, 0.090], [0.46, 0.092], [0.50, 0.082]], flat=0.82), 0); p.both(lambda s: cone((s * 0.050, 0.42, 0), (s * 0.053, 0.24, 0.004), 0.058, 0.048), 0.022); p.both(lambda s: cone((s * 0.053, 0.24, 0.004), (s * 0.052, 0.105, -0.004), 0.047, 0.050), 0.03)
    p.folds = creases([((s * 0.05, 0.24, 0.02), 0.05, 180, (0, 1, 0.4)) for s in (-1, 1)] + [((s * 0.05, 0.11, 0.0), 0.045, 200, (0, 1, 0)) for s in (-1, 1)], 0.0028)
    ap = f.layer('apron', 0, TRUNK, step=0.0085, tris=1700); ap.add(lathe([[0.462, 0.097], [0.50, 0.0955], [0.56, 0.0935], [0.63, 0.1035], [0.685, 0.106]], flat=0.785), 0); ap.both(lambda s: egg((s * 0.038, 0.655, 0.043), (0.045, 0.038, 0.036)), 0.04); ap.cut(box((0, 0.57, -0.115), (0.2, 0.2, 0.120), 0.004), 0.004); ap.both(lambda s: box((s * 0.105, 0.70, 0.05), (0.048, 0.085, 0.12), 0.02, turn(0, 0, s * 0.25)), 0.006, cut=True)
    be = f.layer('ties', 0, TRUNK + ['neck'], step=0.0080, tris=1000); be.add(lathe([[0.490, 0.092], [0.493, 0.0985], [0.514, 0.0975], [0.517, 0.091]], flat=0.79), 0); be.both(lambda s: tube([V(s * 0.050, 0.675, 0.080), V(s * 0.056, 0.735, 0.046), V(s * 0.042, 0.762, -0.012), V(s * 0.0, 0.748, -0.050)], [0.0085] * 4), 0); be.both(lambda s: egg((s * 0.024, 0.503, -0.086), (0.026, 0.016, 0.012), turn(0, 0, s * 0.4)), 0.004)
    bu = f.layer('buttons', 6, TRUNK, step=0.0060, gloss=0.9, tris=420)
    chi = f.layer('chilli', 1, TRUNK, step=0.0065, gloss=0.5, tris=500); chi.add(tube([V(-0.018, 0.632, 0.084), V(0.006, 0.616, 0.087), V(0.028, 0.622, 0.083), V(0.040, 0.640, 0.076)], [0.008, 0.013, 0.010, 0.003]), 0); bu.add(tube([V(-0.018, 0.632, 0.086), V(-0.026, 0.648, 0.084)], [0.0060, 0.0040]), 0)
    tails = [(-0.050, 0.052), (0.0, 0.066), (0.050, 0.052)]          # the apron below the belt swings in three panels
    for n, (x, z) in zip(('tailp', 'tailq', 'tailr'), tails):
        pts = [(x * (1 + 0.10 * i), 0.468 - i * 0.052, z * 1.10 + 0.012 * i) for i in range(4)]; bones = f.chain(n, pts, 'hip'); q = f.layer(n, 0, ['hip'] + bones, step=0.0085, tris=460); a_ = np.arctan2(x, z) * 0.7
        for i in range(3): mm = (V(*pts[i]) + V(*pts[i + 1])) / 2; q.add(box(mm, (0.031 + 0.002 * i, 0.040, 0.0085), 0.0075, turn(0, a_, 0)), 0.012)
        r = f.layer(n + 'hem', 4, bones, step=0.0075, tris=240); r.add(box(V(*pts[3]) + V(0, 0.004, 0), (0.0365, 0.0065, 0.0105), 0.006, turn(0, a_, 0)), 0)
    shoe(f.layer('shoe', 7, ['shin', 'foot', 'toe'], step=0.0090, gloss=0.4, tris=1400), f, 0.110, 0.044, 0.060, 1.05); sole(f, 1, 0.112, 0.046, 0.024)
    ld = f.layer('ladle', 6, ['chest'], step=0.0075, gloss=1.0, tris=700); ld.add(cone((-0.070, 0.560, -0.096), (0.062, 0.770, -0.108), 0.0075), 0); ld.add(egg((0.078, 0.796, -0.108), (0.038, 0.038, 0.026), turn(0, 0, -0.55)), 0.006); ld.cut(egg((0.084, 0.800, -0.132), (0.030, 0.030, 0.024)), 0.003)
    h = f.layer('hair', 5, ['head'], step=0.0085, gloss=0.15, tris=3600); h.add(egg(c + V(0, 0.032, -0.018), (0.095, 0.090, 0.090)), 0); h.cut(egg(c + V(0, -0.045, 0.086), (0.084, 0.085, 0.076)), 0.012)
    rng = np.random.RandomState(4)                                   # a cloud of curls above the band
    for i in range(30):
        a_, e = i * 2.39996, 0.15 + 1.25 * (i / 30.0); q = V(np.cos(a_) * np.cos(e), np.sin(e), np.sin(a_) * np.cos(e)); h.add(egg(c + V(0, 0.100, -0.024) + q * V(0.092, 0.070, 0.080), V(1, 1, 1) * (0.030 + 0.006 * rng.rand())), 0.004)
    h.both(lambda s: tube([c + V(s * 0.084, 0.028, 0.030), c + V(s * 0.093, -0.020, 0.030), c + V(s * 0.086, -0.056, 0.026)], [0.018, 0.017, 0.010]), 0.008); h.add(egg(c + V(0, -0.030, -0.036), (0.091, 0.064, 0.066)), 0.02)
    bd = f.layer('band', 0, ['head'], step=0.0085, tris=1100); bd.add(ring(c + V(0, 0.062, -0.008), 0.092, 0.020, turn(-0.22, 0, 0), 1.35), 0); bd.both(lambda s: egg(c + V(s * 0.030, 0.034, -0.112), (0.034, 0.020, 0.014), turn(0, 0, s * 0.5)), 0.004); bd.folds = lambda p: 0.0016 * np.sin(p[:, 1] * 260 + p[:, 0] * 30)
    er = f.layer('ear', 6, ['head'], step=0.0060, gloss=1.0, tris=260); er.both(lambda s: ring(c + V(s * 0.093, -0.052, 0.0), 0.016, 0.0046, turn(np.pi / 2, 0, 0)), 0)
    return f

# ---- Mako: a wrestler under a shark's hood ------------------------------------
def mako():
    f = Figure('mako', 0.425, 0.505, 0.605, 0.770, 0.865, 0.142, 0.158, 0.145, 0.064, 0.182, 0.163, 0.060, 0.105); J = f.joints; y = f.sh; c = J['head']
    head(f, 3, 0.072, 0.086, 0.076, 0.98, 0.04, 0.020, 0.017); neck(f, 3, 0.050)
    sk = f.layer('arms', 3, ['chest', 'uarm', 'farm', 'hand', 'neck'], step=0.0100, tris=2700); sk.both(lambda s: egg((s * 0.155, y + 0.002, 0), (0.068, 0.066, 0.064)), 0); sk.both(lambda s: egg((s * 0.232, y + 0.010, 0.004), (0.070, 0.047, 0.049)), 0.03); sk.both(lambda s: egg((s * 0.230, y - 0.018, -0.006), (0.070, 0.040, 0.044)), 0.03); sk.both(lambda s: egg((s * 0.345, y, 0), (0.070, 0.046, 0.046)), 0.03); sk.both(lambda s: cone((s * 0.30, y, 0), (s * 0.44, y, 0), 0.036, 0.035), 0.025)
    t = f.layer('hoodie', 0, TRUNK + ['neck', 'uarm'], step=0.0110, tris=2700); t.add(lathe([[0.455, 0.108], [0.475, 0.119], [0.54, 0.124], [0.62, 0.140], [0.69, 0.146], [0.735, 0.120], [0.780, 0.065]], flat=0.74), 0); t.both(lambda s: egg((s * 0.062, 0.678, 0.052), (0.074, 0.054, 0.046)), 0.04); t.both(lambda s: cone((s * 0.090, y - 0.004, 0), (s * 0.128, y, 0), 0.074, 0.079), 0.03); t.both(lambda s: ring((s * 0.142, y, 0), 0.070, 0.0095, turn(0, 0, np.pi / 2)), 0.004)
    t.folds = creases([((0, 0.52, 0.08), 0.09, 130, (0.3, 1, 0)), ((0.10, 0.70, 0.03), 0.05, 140, (1, 0.8, 0)), ((-0.10, 0.70, 0.03), 0.05, 140, (-1, 0.8, 0))], 0.0026)
    v = f.layer('belly', 4, TRUNK, step=0.0095, tris=900); v.add(lathe([[0.490, 0.122], [0.54, 0.130], [0.62, 0.146], [0.672, 0.150]], flat=0.755), 0); v.both(lambda s: egg((s * 0.062, 0.678, 0.056), (0.074, 0.054, 0.046)), 0.04); v.cut(box((0, 0.6, -0.15), (0.3, 0.3, 0.20), 0.002), 0.002); v.both(lambda s: cone((s * 0.185, 0.45, 0.10), (s * 0.150, 0.74, 0.10), 0.110, 0.100), 0.006, cut=True); v.cut(egg((0, 0.745, 0.10), (0.09, 0.055, 0.09)), 0.006)
    st = f.layer('string', 1, ['chest', 'neck'], step=0.0070, tris=420); st.both(lambda s: tube([V(s * 0.026, 0.762, 0.066), V(s * 0.030, 0.715, 0.110), V(s * 0.028, 0.655, 0.122)], [0.0060, 0.0060, 0.0060]), 0); st.both(lambda s: egg((s * 0.028, 0.648, 0.121), (0.010, 0.015, 0.010)), 0.002)
    gi = f.layer('gill', 2, TRUNK, step=0.0070, tris=600)
    for i in range(3): a = 0.92 + 0.20 * i; gi.both(lambda s: tube([V(s * np.sin(a) * r, h, np.cos(a) * r * 0.74) for r, h in ((0.140, 0.655), (0.137, 0.625), (0.132, 0.595))], [0.0040, 0.0068, 0.0040]), 0)
    fi = f.layer('fins', 0, ['farm'], step=0.0085, tris=900); fi.both(lambda s: tube([V(s * 0.330, y + 0.010, -0.036), V(s * 0.312, y + 0.030, -0.075), V(s * 0.285, y + 0.040, -0.112)], [0.024, 0.018, 0.005]), 0); fi.both(lambda s: cone((s * 0.312, y, 0), (s * 0.380, y, 0), 0.0545, 0.0500), 0.010)
    wr = f.layer('wrap', 4, ['farm', 'hand'], step=0.0080, tris=800); wr.both(lambda s: cone((s * 0.395, y, 0), (s * 0.448, y, 0), 0.041, 0.039), 0); wr.folds = lambda p: 0.0024 * np.sin(np.abs(p[:, 0]) * 380 + p[:, 1] * 50)
    hands(f, 3, 0.058)
    p = f.layer('shorts', 2, LEG[:3] + ['belly'], step=0.0110, tris=2000); p.add(lathe([[0.36, 0.080], [0.395, 0.108], [0.43, 0.116], [0.475, 0.113], [0.485, 0.104]], flat=0.80), 0); p.both(lambda s: cone((s * 0.063, 0.395, 0), (s * 0.068, 0.255, 0.004), 0.072, 0.068), 0.022); p.folds = creases([((s * 0.07, 0.29, 0.03), 0.07, 140, (s * 0.4, 1, 0.3)) for s in (-1, 1)], 0.0034)
    sd = f.layer('side', 1, LEG[:3], step=0.0085, tris=600); sd.both(lambda s: tube([V(s * 0.117, 0.43, 0.0), V(s * 0.131, 0.36, 0.002), V(s * 0.134, 0.262, 0.004)], [0.012, 0.013, 0.013]), 0)
    lg = f.layer('leg', 3, ['thigh', 'shin'], step=0.0095, tris=900); lg.both(lambda s: cone((s * 0.066, 0.28, 0.004), (s * 0.066, 0.215, 0.006), 0.052, 0.046), 0); lg.both(lambda s: egg((s * 0.066, 0.160, -0.012), (0.045, 0.060, 0.046)), 0.02)
    be = f.layer('belt', 7, ['hip', 'belly'], step=0.0095, gloss=0.4, tris=1000); be.add(lathe([[0.444, 0.115], [0.448, 0.124], [0.484, 0.124], [0.488, 0.115]], flat=0.81), 0)
    bk = f.layer('buckle', 6, ['hip', 'belly'], step=0.0070, gloss=1.0, tris=900); bk.add(egg((0, 0.466, 0.100), (0.050, 0.036, 0.014)), 0); bk.both(lambda s: egg((s * 0.066, 0.466, 0.088), (0.018, 0.026, 0.010), turn(0, s * 0.5, 0)), 0); bk.cut(ring((0, 0.466, 0.116), 0.028, 0.004, turn(np.pi / 2)), 0.002)            # a champion's belt
    b = f.layer('boot', 1, ['shin', 'foot', 'toe'], step=0.0095, gloss=0.35, tris=2000); shoe(b, f, 0.114, 0.050, 0.064, 1.04); b.both(lambda s: cone((s * 0.066, 0.085, 0), (s * 0.066, 0.165, -0.008), 0.048, 0.054), 0.025); sole(f, 4, 0.116, 0.052, 0.024)
    la = f.layer('lace', 4, ['shin', 'foot'], step=0.0070, tris=700)
    for k in range(3): la.both(lambda s: tube([V(s * 0.066 - 0.022, 0.095 + 0.024 * k, 0.042), V(s * 0.066, 0.100 + 0.024 * k, 0.050), V(s * 0.066 + 0.022, 0.095 + 0.024 * k, 0.042)], [0.0050] * 3), 0)
    h = f.layer('hood', 0, ['head', 'neck'], step=0.0090, gloss=0.15, tris=3400)                      # the shark: a snout over the brow, a fin behind
    h.add(egg(c + V(0, 0.030, -0.014), (0.102, 0.106, 0.104)), 0); h.add(egg(c + V(0, 0.084, 0.070), (0.072, 0.040, 0.082), turn(0.20, 0, 0)), 0.045); h.add(egg(c + V(0, -0.060, -0.020), (0.092, 0.062, 0.086)), 0.03); h.cut(egg(c + V(0, -0.026, 0.092), (0.070, 0.078, 0.082)), 0.012)
    h.add(tube([c + V(0, 0.105, -0.040), c + V(0, 0.170, -0.078), c + V(0, 0.205, -0.128)], [0.046, 0.030, 0.006]), 0.02); h.ops[-1] = (h.ops[-1][0], thin(h.ops[-1][1], 0.42), h.ops[-1][2])
    te = f.layer('teeth', 4, ['head', 'neck'], step=0.0065, tris=1100, gloss=0.3)
    for i in range(9): a = -1.12 + 2.24 * i / 8; te.add(cone(c + V(np.sin(a) * 0.066, 0.058 - 0.030 * (1 - np.cos(a)), 0.040 + np.cos(a) * 0.066), c + V(np.sin(a) * 0.063, 0.030 - 0.034 * (1 - np.cos(a)), 0.034 + np.cos(a) * 0.066), 0.0110, 0.002), 0)
    ey = f.layer('sharkeye', 4, ['head'], step=0.0065, tris=420, gloss=0.8); ey.both(lambda s: egg(c + V(s * 0.077, 0.088, 0.048), (0.013, 0.020, 0.022), turn(0, s * 0.45, 0)), 0); pu = f.layer('sharkpupil', 7, ['head'], step=0.0060, tris=260, gloss=1.0); pu.both(lambda s: egg(c + V(s * 0.0865, 0.086, 0.056), (0.0075, 0.011, 0.012), turn(0, s * 0.45, 0)), 0)
    hr = f.layer('hair', 5, ['head'], step=0.0080, tris=900, gloss=0.2); hr.add(egg(c + V(0, 0.046, 0.030), (0.068, 0.032, 0.050)), 0); hr.both(lambda s: egg(c + V(s * 0.066, -0.026, 0.022), (0.012, 0.044, 0.020)), 0.01); hr.add(egg(c + V(0, -0.098, 0.060), (0.022, 0.017, 0.016)), 0)
    pts = [(0, 0.440, -0.085), (0, 0.405, -0.150), (0, 0.385, -0.215), (0, 0.390, -0.275)]; bones = f.chain('rudder', pts, 'hip'); q = f.layer('rudder', 0, ['hip'] + bones, step=0.0095, tris=1100); q.add(tube([V(*p) for p in pts], [0.046, 0.036, 0.024, 0.014]), 0); q.add(tube([V(0, 0.392, -0.262), V(0, 0.450, -0.310), V(0, 0.490, -0.330)], [0.020, 0.017, 0.004]), 0.016); q.add(tube([V(0, 0.388, -0.262), V(0, 0.350, -0.300), V(0, 0.325, -0.312)], [0.018, 0.014, 0.004]), 0.016)
    return f

def thin(f, k):
    """Flattens a shape from side to side, for fins."""
    def g(p): q = p.copy(); q[:, 0] = q[:, 0] / k; return f(q) * k
    g.box = f.box; return g

# ---- Wren: a scout who would rather be above ------------------------------------
def wren():
    f = Figure('wren', 0.470, 0.535, 0.615, 0.765, 0.870, 0.080, 0.148, 0.140, 0.044, 0.210, 0.188, 0.037, 0.095); J = f.joints; y = f.sh; c = J['head']
    head(f, 3, 0.078, 0.096, 0.083, 0.80); neck(f, 3, 0.027)
    t = f.layer('tunic', 1, TRUNK + ['uarm', 'neck', 'farm'], step=0.0092, tris=2700); t.add(lathe([[0.440, 0.096], [0.475, 0.088], [0.535, 0.072], [0.61, 0.086], [0.68, 0.094], [0.725, 0.076], [0.765, 0.042]], flat=0.76), 0); t.both(lambda s: egg((s * 0.036, 0.662, 0.036), (0.040, 0.034, 0.031)), 0.04); t.both(lambda s: cone((s * 0.068, y - 0.006, 0), (s * 0.23, y, 0), 0.039, 0.031), 0.03); t.both(lambda s: cone((s * 0.225, y, 0), (s * 0.275, y, 0), 0.031, 0.030), 0.02)
    t.folds = creases([((s * 0.225, y, 0), 0.035, 190, (1, 0.4, 0)) for s in (-1, 1)] + [((0, 0.55, 0.06), 0.06, 170, (0.3, 1, 0)), ((0.05, 0.46, 0.05), 0.05, 150, (1, 0.2, 0)), ((-0.05, 0.46, 0.05), 0.05, 150, (1, 0.2, 0))], 0.0023)
    be = f.layer('strap', 7, TRUNK + ['neck'], step=0.0080, gloss=0.35, tris=1200); be.add(lathe([[0.512, 0.075], [0.516, 0.083], [0.540, 0.081], [0.544, 0.073]], flat=0.79), 0); be.add(tube([V(-0.076, 0.560, 0.030), V(-0.034, 0.620, 0.070), V(0.022, 0.690, 0.076), V(0.060, 0.738, 0.030)], [0.0085] * 4), 0); be.add(box((-0.082, 0.485, 0.010), (0.022, 0.032, 0.026), 0.010), 0.004)
    bu = f.layer('clasp', 6, TRUNK + ['neck'], step=0.0065, gloss=1.0, tris=500); bu.add(box((0, 0.528, 0.066), (0.018, 0.014, 0.007), 0.005), 0); bu.add(egg((0.0, 0.742, 0.062), (0.015, 0.015, 0.008)), 0)
    br = f.layer('bracer', 7, ['farm', 'hand'], step=0.0080, gloss=0.4, tris=1100); br.both(lambda s: cone((s * 0.262, y, 0), (s * 0.352, y, 0), 0.034, 0.029), 0)
    bw = f.layer('bow', 6, ['farm'], step=0.0070, gloss=0.8, tris=1400)                              # a small bow lies along each arm
    bw.both(lambda s: tube([V(s * 0.268, y + 0.046, -0.082), V(s * 0.318, y + 0.043, -0.056), V(s * 0.340, y + 0.040, 0.0), V(s * 0.318, y + 0.043, 0.056), V(s * 0.268, y + 0.046, 0.082)], [0.0050, 0.0085, 0.0110, 0.0085, 0.0050]), 0); bw.both(lambda s: cone((s * 0.262, y + 0.040, 0), (s * 0.352, y + 0.038, 0), 0.0075), 0.004)
    ln = f.layer('bowstring', 4, ['farm'], step=0.0060, tris=500); ln.both(lambda s: tube([V(s * 0.268, y + 0.046, -0.082), V(s * 0.258, y + 0.045, 0.0), V(s * 0.268, y + 0.046, 0.082)], [0.0032] * 3), 0)
    hands(f, 2, 0.037, 0.2)
    p = f.layer('legs', 2, LEG[:3] + ['belly'], step=0.0092, tris=1800); p.add(lathe([[0.42, 0.060], [0.445, 0.080], [0.48, 0.081], [0.52, 0.066]], flat=0.80), 0); p.both(lambda s: cone((s * 0.043, 0.445, 0), (s * 0.045, 0.245, 0.004), 0.050, 0.035), 0.02); p.both(lambda s: egg((s * 0.045, 0.180, -0.008), (0.033, 0.068, 0.035)), 0.025); p.both(lambda s: cone((s * 0.045, 0.245, 0.004), (s * 0.045, 0.06, 0), 0.034, 0.027), 0.02)
    b = f.layer('boot', 7, ['shin', 'foot', 'toe'], step=0.0085, gloss=0.35, tris=1900); shoe(b, f, 0.102, 0.036, 0.052); b.both(lambda s: cone((s * 0.044, 0.075, 0), (s * 0.044, 0.175, -0.007), 0.036, 0.0425), 0.03); b2 = f.layer('fold', 1, ['shin', 'foot'], step=0.0080, tris=700); b2.both(lambda s: ring((s * 0.044, 0.178, -0.007), 0.0405, 0.0110, flat=1.3), 0); sole(f, 7, 0.104, 0.037, 0.018)
    ca = f.layer('cape', 0, ['chest', 'uarm', 'neck'], step=0.0090, tris=2000); ca.add(lathe([[0.655, 0.128], [0.675, 0.126], [0.72, 0.098], [0.752, 0.064], [0.785, 0.056]], flat=0.80), 0); ca.both(lambda s: egg((s * 0.105, y - 0.004, -0.004), (0.062, 0.048, 0.056)), 0.03); ca.cut(box((0, 0.62, 0.115), (0.036, 0.095, 0.080), 0.02), 0.012); ca.folds = lambda p: 0.0030 * np.cos(np.arctan2(p[:, 0], p[:, 2]) * 13)
    for n, x, z in (('capea', -0.082, -0.058), ('capeb', 0.0, -0.092), ('capec', 0.082, -0.058)):           # feathers in three rows, longest in the middle
        long = 0.083 if x == 0 else 0.070; pts = [(x * (1 + 0.17 * i), 0.705 - i * long, z * (1 + 0.10 * i)) for i in range(5)]; bones = f.chain(n, pts, 'chest'); a = np.arctan2(x, z); q = f.layer(n, 0, ['chest'] + bones, step=0.0090, tris=900)
        for i in range(4):
            mm = (V(*pts[i]) + V(*pts[i + 1])) / 2; q.add(egg(mm + V(0, 0.004, 0), (0.056 + 0.003 * i, long * 1.0, 0.0125), turn(0, a, 0)), 0.022)
        r = f.layer(n + 'tip', 2, bones, step=0.0080, tris=620)
        for k in (-1, 0, 1): d = V(np.cos(a), 0, -np.sin(a)) * k * 0.034; r.add(egg(V(*pts[4]) + d + V(0, 0.004 - (0.020 if k == 0 else 0.0), 0), (0.0205, 0.050, 0.0105), turn(0, a, 0)), 0)
        w = f.layer(n + 'bar', 4, bones, step=0.0080, tris=420)
        for k in (-1, 0, 1): d = V(np.cos(a), 0, -np.sin(a)) * k * 0.034; w.add(egg(V(*pts[3]) + d + V(0, 0.010, 0), (0.0185, 0.022, 0.0125), turn(0, a, 0)), 0)
    h = f.layer('hair', 5, ['head'], step=0.0080, gloss=0.3, tris=2600); h.add(egg(c + V(0, 0.028, -0.016), (0.086, 0.086, 0.086)), 0); h.cut(egg(c + V(0, -0.045, 0.080), (0.074, 0.084, 0.068)), 0.010); h.add(egg(c + V(0, -0.034, -0.040), (0.074, 0.060, 0.050)), 0.02)
    for s in (-1, 1): lock(h, [c + V(s * 0.030, 0.074, 0.058), c + V(s * 0.066, 0.034, 0.062), c + V(s * 0.084, -0.030, 0.044), c + V(s * 0.070, -0.082, 0.038)], [0.017, 0.019, 0.015, 0.003]); lock(h, [c + V(s * 0.072, 0.0, -0.012), c + V(s * 0.081, -0.050, -0.012), c + V(s * 0.070, -0.092, -0.006)], [0.020, 0.016, 0.003])
    h.folds = lambda p: 0.0016 * np.sin(p[:, 0] * 210 + p[:, 2] * 120)
    hd = f.layer('hood', 0, ['head'], step=0.0085, tris=2300); hd.add(egg(c + V(0, 0.048, -0.022), (0.098, 0.088, 0.098)), 0); hd.cut(box(c + V(0, -0.052, 0), (0.2, 0.076, 0.2), 0.004, turn(0.16)), 0.004); hd.add(egg(c + V(0, 0.062, 0.062), (0.066, 0.026, 0.060), turn(0.30, 0, 0)), 0.03)     # a cap like a bird's head
    for s in (-1, 1):
        for k in range(3): hd.add(egg(c + V(s * (0.076 + 0.010 * k), 0.092 - 0.010 * k, -0.050 - 0.026 * k), (0.012, 0.018, 0.052), turn(0.55 - 0.18 * k, s * 0.35, 0)), 0.006)
    bk = f.layer('beak', 6, ['head'], step=0.0070, gloss=0.6, tris=700); bk.add(tube([c + V(0, 0.062, 0.100), c + V(0, 0.052, 0.140), c + V(0, 0.030, 0.166)], [0.026, 0.018, 0.004]), 0)
    ye = f.layer('capeye', 4, ['head'], step=0.0060, gloss=0.8, tris=320); ye.both(lambda s: egg(c + V(s * 0.064, 0.082, 0.058), (0.010, 0.015, 0.016), turn(0, s * 0.5, 0)), 0)
    return f

# ---- Pip: small, round, and charged ------------------------------------------------
def pip():
    f = Figure('pip', 0.330, 0.375, 0.430, 0.520, 0.690, 0.108, 0.110, 0.105, 0.070, 0.120, 0.105, 0.072, 0.105); J = f.joints; y = f.sh; c = J['head']
    sc = f.layer('screen', 3, ['head'], step=0.0110, gloss=0.7, tris=1500); sc.add(egg(c + V(0, -0.005, 0.030), (0.176, 0.140, 0.150)), 0); f.face = sc; f.face_size = (0.176, 0.140, 0.180)
    sh = f.layer('shell', 0, ['head'], step=0.0125, gloss=0.55, tris=3000); sh.add(egg(c + V(0, 0.004, -0.018), (0.212, 0.182, 0.178)), 0); sh.cut(egg(c + V(0, -0.008, 0.150), (0.166, 0.128, 0.120)), 0.012)
    rm = f.layer('rim', 2, ['head'], step=0.0095, gloss=0.4, tris=1500)
    pts = []
    for i in range(25): a = i * np.pi / 12; q = V(np.cos(a) * 0.172, -0.008 + np.sin(a) * 0.134, 0.0); pts.append(c + V(q[0], q[1], 0.108 - 0.9 * q[0] ** 2 - 0.5 * q[1] ** 2))
    rm.add(tube(pts, [0.0125] * 25), 0)
    ea = f.layer('ears', 1, ['head'], step=0.0100, gloss=0.5, tris=1300); ea.both(lambda s: egg(c + V(s * 0.212, 0.0, -0.018), (0.034, 0.062, 0.062)), 0); ea.add(tube([c + V(0, 0.170, 0.030), c + V(0, 0.186, -0.030), c + V(0, 0.160, -0.100), c + V(0, 0.080, -0.175)], [0.020, 0.024, 0.024, 0.018]), 0)
    el = f.layer('earlamp', 8, ['head'], step=0.0080, gloss=1.0, tris=420, ink=0.0); el.both(lambda s: egg(c + V(s * 0.240, 0.0, -0.018), (0.013, 0.030, 0.030)), 0)
    ap = [c + V(0, 0.186, -0.030), c + V(0, 0.236, -0.040), c + V(0, 0.286, -0.050), c + V(0, 0.330, -0.052)]; bones = f.chain('aerial', ap, 'head'); ae = f.layer('aerial', 6, ['head'] + bones, step=0.0080, gloss=0.8, tris=420); ae.add(tube([V(*p) for p in ap], [0.0095, 0.0080, 0.0070, 0.0070]), 0); ab = f.layer('bulb', 8, bones[-1:], step=0.0085, gloss=1.0, tris=420, ink=0.4); ab.add(egg(ap[3] + V(0, 0.010, 0), (0.028, 0.028, 0.028)), 0)
    nk = f.layer('rubber', 2, TRUNK + ['neck', 'head', 'uarm', 'farm', 'thigh', 'shin', 'hand'], step=0.0100, tris=2300); nk.add(cone((0, 0.47, 0), (0, 0.57, 0), 0.052, 0.050), 0); nk.both(lambda s: cone((s * 0.095, y, 0), (s * 0.300, y, 0), 0.033, 0.031), 0); nk.both(lambda s: cone((s * 0.066, 0.31, 0), (s * 0.070, 0.10, 0), 0.040, 0.038), 0); nk.folds = lambda p: 0.0036 * np.sin(np.where(np.abs(p[:, 0]) > 0.10, np.abs(p[:, 0]), p[:, 1]) * 260)
    bd = f.layer('body', 0, TRUNK + ['thigh'], step=0.0110, gloss=0.55, tris=2200); bd.add(egg((0, 0.415, 0), (0.122, 0.108, 0.104)), 0); bd.both(lambda s: egg((s * 0.106, y, 0), (0.046, 0.046, 0.046)), 0.012)
    pl = f.layer('plate', 1, TRUNK, step=0.0085, gloss=0.5, tris=1000); pl.add(lathe([[0.338, 0.094], [0.342, 0.106], [0.372, 0.121], [0.378, 0.112]], flat=0.86), 0)
    bt = f.layer('bolt', 8, ['chest', 'belly'], step=0.0065, gloss=1.0, tris=500, ink=0.5); bt.add(tube([V(0.020, 0.474, 0.094), V(-0.012, 0.432, 0.106), V(0.014, 0.430, 0.106), V(-0.018, 0.390, 0.104)], [0.0095, 0.0110, 0.0110, 0.0050]), 0)
    pk = f.layer('pack', 1, ['chest', 'belly'], step=0.0100, gloss=0.4, tris=1100); pk.both(lambda s: cone((s * 0.045, 0.460, -0.112), (s * 0.045, 0.370, -0.112), 0.036, 0.036), 0.004); pz = f.layer('nozzle', 6, ['chest', 'belly'], step=0.0085, gloss=0.9, tris=700); pz.both(lambda s: cone((s * 0.045, 0.345, -0.112), (s * 0.045, 0.318, -0.112), 0.022, 0.030), 0)
    g = f.layer('hand', 1, ['farm', 'hand', 'fing', 'tips'], step=0.0100, gloss=0.5, tris=2600)
    for s in (-1, 1):
        w = J['handl'][0]; g.add(cone((s * (w - 0.038), y, 0), (s * (w - 0.004), y, 0), 0.043, 0.052), 0); g.add(egg((s * (w + 0.040), y, 0), (0.054, 0.046, 0.058)), 0.015)
        for i in range(3): z = (i - 1) * 0.038; g.add(tube([V(s * (w + 0.066), y, -z), V(s * (w + 0.112), y, -z * 1.15), V(s * (w + 0.156), y - 0.004, -z * 1.15)], [0.0235, 0.0235, 0.0205]), 0.006)
        g.add(tube([V(s * (w + 0.022), y - 0.006, 0.044), V(s * (w + 0.050), y - 0.012, 0.082), V(s * (w + 0.084), y - 0.014, 0.090)], [0.024, 0.0235, 0.020]), 0.010)
    b = f.layer('boot', 0, ['shin', 'foot', 'toe'], step=0.0110, gloss=0.55, tris=2000); b.both(lambda s: egg((s * 0.070, 0.056, 0.038), (0.066, 0.060, 0.092)), 0); b.both(lambda s: cone((s * 0.070, 0.080, 0), (s * 0.070, 0.130, -0.002), 0.056, 0.054), 0.02); b.cut(box((0, -0.092, 0), (0.4, 0.10, 0.4), 0.002), 0.004)
    so = f.layer('sole', 1, ['foot', 'toe'], step=0.0100, gloss=0.4, tris=900); so.both(lambda s: box((s * 0.070, 0.016, 0.038), (0.070, 0.018, 0.096), 0.016), 0)
    return f

ALL = dict(kite=kite, brick=brick, sable=sable, juno=juno, pepper=pepper, mako=mako, wren=wren, pip=pip)
