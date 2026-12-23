"""Builds everything the games need: python build.py OUTPUT_FOLDER.
Writes flesh.txt (meshes) and the shared pictures."""
import sys, hashlib, pickle, inspect, tempfile, json, zlib, base64, time, os
from concurrent.futures import ProcessPoolExecutor
from body import *
import tidy, kit, hair, rig, face as fc, headparts, facepaint, paint, shirts
from paint import *
ALL = [('m_' + k, d) for k, d in BUILDS.items()] + [('w_' + k, d) for k, d in WOMEN.items()]
FRAMES = {n: Body(**d) for n, d in ALL}
T0 = time.time()
def say(*a): print(round(time.time() - T0, 1), *a, flush=True)

# ---- faces: the dials of every fighter in the game -----------------------------
FACES = {
    'brass': dict(wide=.98, jaw=.92, chin=.94, nose=1.10, bridge=1.05, brow=.95, lip=1.15, ear=1.0),
    'fuse': dict(wide=1.05, jaw=1.12, chin=1.16, nose=1.02, bridge=1.15, hook=.5, brow=1.45, lip=.85, ear=1.12, cheek=1.1, crooked=.004),
    'kite': dict(wide=.94, jaw=.84, chin=.86, long=1.05, nose=.90, bridge=.9, tip=.92, brow=.8, lip=1.0, ear=1.08),
    'ox': dict(wide=1.10, jaw=1.16, chin=1.14, long=.98, nose=1.42, bridge=1.25, tip=1.08, brow=1.5, lip=1.35, ear=.92, cheek=1.15, full=.6),
    'vesper': dict(wide=.96, jaw=.90, chin=.90, long=1.12, nose=.94, bridge=1.1, hook=1.3, tip=1.0, brow=1.2, lip=.75, ear=1.1, cheek=1.3),
    'switch': dict(wide=1.0, jaw=.94, chin=.92, nose=.98, bridge=.75, tip=.95, brow=.75, lip=.95, ear=1.0, cheek=1.15, eye=.95),
    'crown': dict(wide=1.03, jaw=1.08, chin=1.20, long=1.03, nose=1.25, bridge=1.15, brow=1.2, lip=1.2, ear=.96, cheek=1.05),
    'banks': dict(wide=.97, jaw=.95, chin=.96, nose=1.22, bridge=.95, brow=.85, lip=1.28, ear=1.15, full=.3, mouth=1.10),
    'zip': dict(wide=.96, jaw=.86, chin=.86, long=.95, nose=1.08, bridge=.95, tip=1.05, brow=.85, lip=1.05, ear=1.22),
    'slate': dict(wide=1.09, jaw=1.20, chin=1.22, nose=1.20, bridge=1.35, brow=1.6, lip=.80, ear=1.05, cheek=1.0, crooked=-.005, full=.4),
    'ghost': dict(wide=.95, jaw=.88, chin=.86, long=1.06, nose=.88, bridge=.80, brow=.8, lip=.80, ear=.92, cheek=1.25),
    'relay': dict(wide=.98, jaw=.92, chin=1.0, nose=1.30, bridge=.95, brow=.9, lip=1.2, ear=1.05, cheek=1.1),
    'jinx': dict(wide=.99, jaw=.94, chin=.90, long=1.03, nose=1.05, bridge=1.05, hook=.9, tip=1.08, brow=1.05, lip=.95, ear=1.16, crooked=.003),
    'anvil': dict(wide=1.14, jaw=1.26, chin=1.26, long=.96, nose=1.28, bridge=1.40, brow=1.75, lip=.95, ear=.95, cheek=1.1, full=.9, eye=.93),
    'ace': dict(wide=1.0, jaw=1.02, chin=1.02, nose=1.0, bridge=1.0, brow=1.05, lip=1.0, ear=.98),
    'darius': dict(wide=.98, jaw=.98, chin=1.0, long=1.04, nose=1.10, bridge=1.08, tip=1.02, brow=1.1, lip=1.18, ear=1.02, cheek=1.05),
    'sharkiesha': dict(wide=.93, jaw=.82, chin=.78, long=.95, nose=1.12, bridge=.80, tip=.94, brow=.55, lip=1.36, ear=.85, cheek=1.15, eye=1.10, woman=1.),
    'man_slim': dict(wide=.95, jaw=.84, chin=.84, brow=.9), 'man_natural': dict(), 'man_square': dict(wide=1.05, jaw=1.18, chin=1.18, brow=1.3, bridge=1.15), 'man_round': dict(wide=1.06, jaw=1.02, chin=.98, full=.9, nose=1.15, brow=.95),
    'woman_slim': dict(wide=.90, jaw=.80, chin=.74, long=.96, nose=.88, bridge=.76, tip=.90, brow=.5, lip=1.18, ear=.82, eye=1.10, cheek=1.2, woman=1.),
    'woman_natural': dict(wide=.93, jaw=.85, chin=.80, long=.95, nose=.95, bridge=.80, tip=.94, brow=.55, lip=1.22, ear=.85, eye=1.08, cheek=1.1, woman=1.),
    'woman_square': dict(wide=.97, jaw=1.0, chin=.92, long=.96, nose=1.0, bridge=.88, brow=.65, lip=1.10, ear=.88, eye=1.04, woman=1.),
    'woman_round': dict(wide=.98, jaw=.90, chin=.84, long=.92, nose=1.05, bridge=.80, brow=.5, lip=1.28, ear=.85, eye=1.10, full=.7, woman=1.),
    # The round card crew.
    'crew_a': dict(wide=0.89, jaw=0.76, chin=0.72, long=0.97, nose=1.04, bridge=0.74, tip=0.92, brow=0.25, lip=1.36, ear=0.8, eye=1.1, cheek=1.0, mouth=0.92, soft=1., woman=1.),
    'crew_b': dict(wide=0.88, jaw=0.78, chin=0.74, long=1.0, nose=0.9, bridge=0.82, tip=0.86, brow=0.3, lip=1.24, ear=0.8, eye=1.08, cheek=1.05, mouth=0.9, soft=1., woman=1.),
    'crew_c': dict(wide=0.92, jaw=0.78, chin=0.72, long=0.95, nose=0.84, bridge=0.64, tip=0.88, brow=0.2, lip=1.14, ear=0.8, eye=1.06, cheek=1.0, mouth=0.88, soft=1., woman=1.),
    'crew_d': dict(wide=0.87, jaw=0.75, chin=0.71, long=0.99, nose=0.82, bridge=0.78, tip=0.84, brow=0.25, lip=1.18, ear=0.8, eye=1.1, cheek=1.0, mouth=0.88, soft=1., woman=1.)}

# ---- packing ------------------------------------------------------------------
class Pack:
    def __init__(s): s.head = {}; s.blob = []; s.at = 0
    def add(s, a, kind):
        a = np.ascontiguousarray(a)
        if a.dtype.kind == 'f': a = (np.round(a * 16384) / 16384 if kind == 'p' else np.round(a * 255) / 255 if kind == 'n' else np.round(a * 8192) / 8192).astype('<f4')
        else: a = a.astype('<i4')
        b = a.tobytes(); s.blob.append(b); o = s.at; s.at += len(b); return [o, len(b)]
    def write(s, path):
        raw = b''.join(s.blob); head = json.dumps(s.head, separators=(',', ':')).encode(); z = zlib.compress(raw, 9); open(path, 'w').write(base64.b64encode(head).decode() + '\n' + str(len(raw)) + '\n' + base64.b64encode(z).decode()); say('packed', len(raw), '->', os.path.getsize(path))
def outward(P, N, t):
    """Clockwise is the front: turn any triangle that disagrees with its normals."""
    a, b, c = P[t[:, 0]], P[t[:, 1]], P[t[:, 2]]; back = (np.cross(c - a, b - a) * (N[t[:, 0]] + N[t[:, 1]] + N[t[:, 2]])).sum(1) < 0; t = t.copy(); t[back] = t[back][:, ::-1]; return t
def nudge(A, B, P, q, N):
    """Carry the normals over: turned by as much as the cloth under them turned."""
    a, b = slope(A.outer, P, .002), slope(B.outer, q, .002); n = N + (b - a) * np.sign((a * N).sum(1))[:, None] * np.abs((a * N).sum(1))[:, None]; return n / np.maximum(length(n), 1e-6)[:, None]
def lit(P, t, away):
    """Normals of an open strip, pointing away from a point or line."""
    n = headparts.normals(P, t); n = seam(P, n); return n if (n * (P - away)).sum() > 0 else -n
def both(P, N, Tn, Tw, idx):
    m = v(1, 1, -1); return P * m, N * m, Tn * m, -Tw, idx[:, ::-1]

# ---- the skin of the bodies ----------------------------------------------------
def half_body():
    B = FRAMES['m_athletic']; p, t = shell(B.skin, (-.25, 0, 0), (.30, 1.70, .75), .006); keep = np.ones(len(t), bool); p, t = tidy.thin(p, t, 2700)
    from collections import Counter
    c = Counter(); e = np.sort(np.concatenate([t[:, [0, 1]], t[:, [1, 2]], t[:, [2, 0]]]), 1)
    for a in map(tuple, e.tolist()): c[a] += 1
    rim = np.zeros(len(p), bool)
    for (a, b), n in c.items():
        if n == 1: rim[a] = rim[b] = True
    rim |= p[:, 2] < .003; p = settle(B.skin, p, 3); p[rim, 2] = 0
    y = p[:, 1]; u = unit(B.ha - B.el); reach = (p - B.el) @ u; f = float(np.linalg.norm(B.ha - B.el)); arm = B.arm(p) < .02
    gone = ((y < .905) & (y > .635) & ~arm) | (arm & (reach > f - .065)) | (y > 1.425) | (y < .285)
    t = t[~gone[t].all(1)]; used = np.unique(t); back = np.full(len(p), -1); back[used] = np.arange(len(used)); return p[used], back[t].astype(np.int32), rim[used]
def fit(B, p, rim):
    """The same points on another body: along with the bones first, then onto the skin."""
    A = FRAMES['m_athletic']; q = p.copy(); q[:, 2] += smooth(.05, .23, p[:, 2]) * (p[:, 1] > 1.0) * (B.wide - A.wide)
    q = settle(B.skin, q, 10 if not B.hips else 16, .012); q[rim, 2] = 0
    # Nothing sticks out of the waistband.
    if not B.hips: a, b = kit.Trunks(B).band_at(0); x = q[:, 0] - .004 - B.belly * .012; r = np.sqrt((x / a) ** 2 + (q[:, 2] / b) ** 2); far = (p[:, 1] < 1.1) & (p[:, 1] > .80) & (np.abs(p[:, 2]) < .24); most = .93 + 3.2 * np.maximum(0, p[:, 1] - .985); k = np.where(far & (r > most), most / np.maximum(r, 1e-6), 1); q[:, 0] = x * k + .004 + B.belly * .012; q[:, 2] *= k
    # And the wrist goes inside the cuff of the glove, whatever the size of the forearm.
    u = unit(B.ha - B.el); d = q - B.ha; t = d @ u; off = d - t[:, None] * u; r = length(off); most = .043 + .55 * np.maximum(0, -t - .150); k = np.where((t > -.26) & (p[:, 2] > .3) & (r > most), most / np.maximum(r, 1e-6), 1); q = B.ha + t[:, None] * u + off * k[:, None]; q[rim, 2] = 0
    return q
TOPS = {}
def body_masks(p):
    """What each painted garment covers: tank, sports top, long compression shirt."""
    y, q, x = p[:, 1], np.abs(p[:, 2]), p[:, 0]; s = .0018; e = lambda d: smooth(-s, s, d); back = x < 0
    neck = np.where(back, 1.415 - 1.2 * np.maximum(0, .05 - q) * 0, 1.328 + 2.4 * np.maximum(0, q - .055)); strap = .112 + .30 * np.maximum(0, 1.30 - y) + .10 * np.maximum(0, 1.24 - y); armhole = np.where(y < 1.19, .212, strap + .02)
    tank = e(np.minimum(np.minimum(neck - y, armhole - q), y - .8)); sport = e(np.minimum(np.minimum(np.where(back, 1.40, 1.308 + 2.4 * np.maximum(0, q - .058)) - y, np.where(y < 1.21, .212, .098 + .40 * np.maximum(0, 1.29 - y)) - q), y - 1.128))
    return tank, sport, e(np.minimum(1.405 - y, y - .8))
def ink(p, B):
    """Tattoos: sleeve, chest, arm bands."""
    q = B.half(p); u = unit(B.el - B.sh); f = unit(B.ha - B.el); d = q - B.sh; t = d @ u / .33; low = (q - B.el) @ f / .33; hinge = unit(np.cross(u, f)); a = np.arctan2(d @ hinge, d @ np.cross(hinge, u)); on = B.arm(p) < .012; k = np.where(low > .02, 1 + low, t)
    w = lambda x: smooth(.05, .25, x); wave = np.sin(k * 26 + 2.2 * np.sin(a * 2)); leaf = np.sin(a * 3 + np.sin(k * 13) * 2.4) * np.cos(k * 17 + a); lines = np.maximum(w(np.abs(leaf) - .52), w(.16 - np.abs(wave)) * w(.75 - np.abs(leaf)))
    sleeve = lines * on * smooth(.02, .08, k) * smooth(1.62, 1.56, k) ; bands = on * np.maximum(line(t - .50, .030, .006), np.maximum(line(t - .60, .010, .005), line(t - .40, .010, .005)))
    y, z, x = p[:, 1], q[:, 2], p[:, 0]; r = np.sqrt((z - .02) ** 2 + (y - 1.33) ** 2); wing = np.sin(np.arctan2(y - 1.20, z + .01) * 15) * smooth(.045, .06, np.hypot(y - 1.20, z)) * smooth(.175, .15, np.hypot(y - 1.20, z)); chest = (x > .02) * (y > 1.19) * w(np.maximum(wing - .1, 0)) * ~on * (z < .18)
    return sleeve, chest, bands
def bake_body(args):
    name, P, N, uv, idx, Tn, Tw = args; B = FRAMES[name]; c = Cell(P, N, uv, idx, (512, 512), Tn, Tw); x, y, q, g = c.normal(B.skin); s = smooth(1.345, 1.395, c.p[:, 1]) * (np.abs(c.p[:, 2]) < .19); return name, c.image(x * (1 - s) + .5 * s, y * (1 - s) + .5 * s, s + (1 - s) * shade(B.skin, q, g, .06), empty=(128, 128, 255))

# ---- trunks --------------------------------------------------------------------
DESIGNS = ['plain', 'stripe', 'two_tone', 'flames', 'stars', 'checked', 'split', 'bolt']
def paint_trunks(p, n, T, ao, which):
    y, z, x = p[:, 1], p[:, 2], p[:, 0]; q = np.abs(z); hem = T.HEM + T.short; e = lambda d: smooth(-.0016, .0016, d)
    trim = e(hem + .028 - y); acc = 0 * y; side = np.abs(x - .004 - .02 * (.9 - y)); out = (n[:, 2] * np.sign(z) > .15) & (q > .06); down = np.clip((T.TOP - y) / (T.TOP - hem), 0, 1)
    if which == 'stripe': trim = np.maximum(trim, e(.021 + .010 * down - side) * out); acc = e(.007 + .004 * down - side) * out * (y > hem + .028)
    if which == 'two_tone': acc = e(q - .125 + .050 * down * 0 - .075 * down) * 1.0; trim = np.maximum(trim, line(q - .125 - .075 * down, .0045))
    if which == 'flames':
        a = np.arctan2(q - .13, x) * 5; h = hem + .05 + .075 * np.abs(np.sin(a)) ** .7 * (1 + .45 * np.sin(a * .5 + 1)); acc = e(h - y); trim = np.maximum(trim * 0, e(h - .034 - y))
    if which == 'stars':
        a = np.arctan2(q - .125, x) * .13; u = (a / .062 + (np.floor(y / .062) % 2) * .5) % 1 - .5; w = (y / .062) % 1 - .5; acc = poly([(np.cos(t) * r, np.sin(t) * r) for t, r in [(np.pi / 2 + k * np.pi / 5, .30 if k % 2 == 0 else .125) for k in range(10)]], u, w, .03) * (y > hem + .032)
    if which == 'checked':
        a = np.arctan2(q - .125, x) * .13; acc = ((np.floor(a / .034) + np.floor(y / .034)) % 2 == 0) * out * (np.abs(x) < .085) * (y > hem + .028) * 1.; trim = np.maximum(trim, line(np.abs(x) - .087, .004) * out)
    if which == 'split': acc = e(z)
    if which == 'bolt':
        # A lightning bolt down each side, a stripe in front of it, and the R on the right leg.
        s = (x - .01) * 1.0; w = down; bolt = poly([(-.010, .02), (.040, .02), (.018, .36), (.050, .36), (-.004, .74), (.030, .72), (-.046, 1.06), (-.020, .62), (-.050, .64), (-.014, .30), (-.042, .32)], s, w, .003) * out
        edge = poly([(.030, -.05), (.058, -.05), (.082, .40), (.060, .40), (.086, .95), (.052, .95), (.030, .50), (.054, .50)], s, w, .003) * out; trim = np.maximum(trim, edge); acc = np.maximum(acc, bolt * (1 - trim))
        fat, let = emblem(); front = (n[:, 0] > .25) & (z > .02); u, k = (z - .160) / -.092 * 1 + .5, (.668 - y) / .092 + .5; u = 1 - ((.160 - z) / .092 + .5) * 1.0; u = (.160 - z) / .092 + .5; f = sample(fat, u, k) * front; l = sample(let, u, k) * front; trim = np.maximum(trim, f); acc = np.maximum(acc * (1 - f), l); trim = trim * (1 - l)
    inside = (T.outer(p) < -.005); trim = trim * ~inside; acc = acc * ~inside; return trim, acc, ao * np.where(inside, .45, 1)
def bake_trunks(args):
    P, N, uv, idx, Tn, Tw = args; T = kit.Trunks(FRAMES['m_athletic']); c = Cell(P, N, uv, idx, (512, 512), Tn, Tw); x, y, q, g = c.normal(lambda p: T.f(p, True), T.f); ao = shade(T.f, q, g, .05)
    return c.image(x, y, 0 * x + 1, empty=(128, 128, 255)), {d: c.image(*paint_trunks(c.p, c.n, T, ao, d)) for d in DESIGNS}
def bake_glove(args):
    P, N, uv, idx, Tn, Tw = args; c = Cell(P, N, uv, idx, (512, 512), Tn, Tw); x, y, q, g = c.normal(lambda p: kit.glove(p, True), kit.glove); ao = shade(kit.glove, q, g, .04); p = c.p; e = lambda d: smooth(-.0012, .0012, d); out = {}; no = 0 * ao
    out['plain'] = c.image(no, no, ao); out['two_tone'] = c.image(e(p[:, 1] - .030 + .35 * p[:, 0]), no, ao); out['striped'] = c.image(np.maximum(line(p[:, 1] - .028, .011), line(p[:, 1] + .010, .011)), no, ao)
    # The smiley sits on the back of the hand.
    back = c.n[:, 0] < -.1; u, w = p[:, 2] + .004, p[:, 1] - .012; r = np.hypot(u, w); R = .041; disc = e(R - r); face = np.maximum(line(r - R, .0024), np.maximum(e(1 - np.hypot((u - .0125) / .0048, (w - .012) / .0092)), e(1 - np.hypot((u + .0125) / .0048, (w - .012) / .0092)))); mouth = line(np.hypot(u, w - .002) - .0225, .0026) * (w < -.004) * (np.abs(u) < .0225); mouth = np.maximum(mouth, np.maximum(e(.0040 - np.hypot(u - .0215, w + .0045)), e(.0040 - np.hypot(u + .0215, w + .0045))))
    face = np.maximum(face, mouth) * back; disc = disc * back; out['smiley'] = c.image(disc * (1 - face), face, ao); return c.image(x, y, 0 * x + 1, empty=(128, 128, 255)), out
def bake_boot(args):
    P, N, uv, idx, Tn, Tw = args; c = Cell(P, N, uv, idx, (512, 512), Tn, Tw); x, y, q, g = c.normal(lambda p: kit.boot(p, True), kit.boot); ao = shade(kit.boot, q, g, .035); p = c.p; e = lambda d: smooth(-.0010, .0010, d); h = p[:, 1]
    lace = e(.0016 - kit.lace(p)); sole = e(-.0405 - h); tongue = kit.on_tongue(p) * 1.; toe = e(kit.toe_line(p)); heel = e(kit.panel(p)); strip_ = e(.013 - np.abs(p[:, 0] - kit.front_at(h) + .040)) * (h > .02); mid = (1 - np.maximum(np.maximum(toe, heel), strip_)) * (h < .165) ; top = line(h - .190, .006)
    black = np.clip(np.maximum(mid, tongue), 0, 1) * (1 - sole) * (1 - lace); white = np.maximum(np.maximum(lace, sole), top * (1 - tongue)); inside = (h > .155) & (kit.cone(p, (-.010, .14, 0), (-.014, .30, -.006), .0605, .0625) < 0) & (tongue < .5)
    fat, let = emblem(); black = np.where(inside, 1, black); white = np.where(inside, 0, white); return c.image(x, y, 0 * x + 1, empty=(128, 128, 255)), c.image(black, white, ao)
def patch(f_at):
    """The R on the tongue is its own little patch, so that it can have its own colours."""
    rows = [];
    for h in np.linspace(.172, .240, 4): z = np.linspace(-.027, .027, 5); x = kit.front_at(np.full(5, h)) - 6.0 * z ** 2 + .0078; rows.append(np.stack([x, np.full(5, h), z], 1))
    P = np.concatenate(rows).astype(F); t = []
    for r in range(3):
        for c in range(4): i, j, x, y = r * 5 + c, r * 5 + c + 1, (r + 1) * 5 + c, (r + 1) * 5 + c + 1; t += [(i, x, j), (j, x, y)]
    return P, np.array(t, np.int32), np.stack([1 - np.tile(np.linspace(0, 1, 5), 4), 1 - np.repeat(np.linspace(0, 1, 4), 5)], 1).astype(F)
def bake_shirt(args):
    kind, P, N, uv, idx, Tn, Tw = args; S = shirts.Shirt(FRAMES['m_athletic'], kind); c = Cell(P, N, uv, idx, (512, 512), Tn, Tw); x, y, q, g = c.normal(lambda p: S.f(p, True), S.f); ao = .45 + .55 * shade(S.f, q, g, .05); x, y = .5 + (x - .5) * .7, .5 + (y - .5) * .7; p = c.p; e = lambda d: smooth(-.0014, .0014, d); b = S.b; u = unit(b.el - b.sh); t = (b.half(p) - b.sh) @ u / .33
    trim = np.maximum(e(S.HEM + .012 - p[:, 1]), e(t - .565) * (np.abs(p[:, 2]) > .30) if kind == 'tee' else e(.0035 - np.abs(p[:, 2])) * (p[:, 0] > 0) * (p[:, 1] < 1.33)); trim = np.maximum(trim, e(.026 - b.neck_(p)) * (p[:, 1] > 1.35) * (kind == 'tee')); inside = S.outer(p) < -.004
    return kind, c.image(x, y, 0 * x + 1, empty=(128, 128, 255)), c.image(trim * ~inside, 0 * trim, ao * np.where(inside, .5, 1))
def bake_hair(args):
    name, hat = args; fn, goal = (hair.hats() if hat else hair.styles())[name]; p, t = shell(fn, *hair.bounds(name), .0042); p, t = tidy.thin(p, t, goal); uvc, ix = tidy.unwrap(p, t, 60, .012); src, uv, idx = weld(p, uvc, ix); P = settle(fn, p, 2, .004)[src]; N = slope(fn, P, .0018); Tn, Tw = tangents(P, N, uv, idx)
    c = Cell(P, N, uv, idx, (256, 256), Tn, Tw); x, y, q, g = c.normal(fn); return name, P, N, uv, idx, Tn, Tw, c.image(x, y, shade(fn, q, g, .035), empty=(128, 128, 255))

def cached(job):
    """Skip work whose sources and inputs have not changed. The cache is a temporary folder."""
    fn, sources, args = job; here = os.path.dirname(os.path.abspath(__file__)); h = hashlib.sha1(pickle.dumps(args) + fn.encode())
    for s in sources.split(): h.update(open(os.path.join(here, s + '.py'), 'rb').read())
    h.update(inspect.getsource(globals()[fn]).encode()); d = os.path.join(tempfile.gettempdir(), 'sculpt-cache'); os.makedirs(d, exist_ok=True); path = os.path.join(d, h.hexdigest())
    if os.path.exists(path): return pickle.load(open(path, 'rb'))
    r = globals()[fn](args); pickle.dump(r, open(path + '.part', 'wb')); os.replace(path + '.part', path); return r
def tuck(p, n, y, low, high): return p - n * (smooth(low, high, y) * .007 + smooth(high, high + .025, y) * .030)[:, None]
def whole_face(args):
    name, dials = args; girl = dials.get('woman', 0); B = FRAMES['w_athletic' if girl else 'm_athletic']; f = lambda p: join(B.neck_(p), B.torso(p), .035); fa, parts = headparts.build(f, dials, 1 if not girl else 0); x = parts['skin']; h = x[0][:, 1]; parts['skin'] = (tuck(x[0], x[1], -h, .203, .224), x[1], x[2], x[3], {s: tuck(q, x[1], -h, .203, .224) for s, q in x[4].items()}); other = [np.concatenate([headparts.brow(fa, k)[0] * v(1, 1, s) for s in (1, -1)]) for k in ((0, 2) if not girl else (0, 1))]; return name, other, [float(x) for x in fa.eye_at()[0]], bool(girl), parts, facepaint.atlas(fa) if name == 'man_natural' else None
def make_bot(n): return robot.make(n)
KIND = {'skin': 0, 'ear': 1, 'upper': 2, 'lower': 2, 'eye': 3, 'brow': 4, 'dark': 5, 'teeth': 6, 'tongue': 7}

def main(out):
    pool = ProcessPoolExecutor(4); os.makedirs(out, exist_ok=True); K = Pack(); H = K.head; H['bones'] = rig.BONES; H['parts'] = {}
    faces = pool.map(cached, [('whole_face', 'sdf body head face headparts facepaint hair paint', x) for x in FACES.items()]); hairs = pool.map(cached, [('bake_hair', 'sdf head hair paint tidy', x) for x in [(n, False) for n in hair.styles()] + [(n, True) for n in hair.hats()]])
    bots = pool.map(cached, [('make_bot', 'sdf body robot tidy paint', n) for n in robot.NAMES])
    # Bodies.
    p, t, rim = half_body(); uvc, ix = tidy.unwrap(p, t, 62, .010); src, uv, idx = weld(p, uvc, ix); say('body', len(idx) * 2, 'triangles', len(src) * 2, 'points'); jobs = []; rec = {'var': {}, 'n': len(src) * 2}
    for name, B in FRAMES.items():
        q = fit(B, p, rim); nn = slope(B.skin, q); nn[rim, 2] = 0; nn /= length(nn)[:, None]; q = tuck(q, nn, q[:, 1], 1.422, 1.440); q[rim, 2] = 0; P, N = q[src], nn[src]; Tn, Tw = tangents(P, N, uv, idx); a = both(P, N, Tn, Tw, idx); jobs.append((name, P, N, uv, idx, Tn, Tw))
        rec['var'][name] = [K.add(np.concatenate([P, a[0]]), 'p'), K.add(np.concatenate([N, a[1]]), 'n'), K.add(np.concatenate([np.c_[Tn, Tw], np.c_[a[2], a[3]]]), 'n')]
        if name == 'm_athletic': b1, w1 = rig.skin(B, np.concatenate([P, a[0]])); A0 = P; allidx = np.concatenate([idx, a[4] + len(P)])
    UV = np.concatenate([uv, uv]); B = FRAMES['m_athletic']; AP = np.concatenate([A0, A0 * v(1, 1, -1)]); q = B.half(AP); arm = (B.arm(AP) < .012) & (q[:, 2] > .16); tank, sport, comp = body_masks(AP); armt = (q - B.sh) @ unit(B.el - B.sh) / .33
    zone = np.where(AP[:, 1] < .8, 3, np.where(arm, np.where(AP[:, 2] > 0, 1, 2), 0)); cover_tee = ((~arm) | (armt < .42)) & (AP[:, 1] > .8) & (AP[:, 1] < 1.36); cover_vest = ((~arm) & (AP[:, 1] > .8) & (AP[:, 1] < 1.30) & (q[:, 2] < .115))
    rec.update(uv=K.add(UV, 'u'), idx=K.add(allidx, 'i'), bones=K.add(b1, 'i'), weights=K.add(w1, 'n'), zone=K.add(zone, 'i'), masks={'tank': K.add(tank, 'n'), 'sports': K.add(sport, 'n'), 'compression': K.add(comp, 'n'), 'under_tee': K.add(cover_tee * 1., 'n'), 'under_vest': K.add(cover_vest * 1., 'n')}); H['parts']['body'] = rec
    baked = pool.map(cached, [('bake_body', 'sdf body paint', x) for x in jobs]); c = Cell(A0, jobs[0][2], uv, idx, (512, 512)); s = ink(c.p, B); k = body_masks(c.p); BM = np.concatenate([c.image(*s, empty=(0, 0, 0)), c.image(*k, empty=(0, 0, 0))], 1); jobs2 = []
    def part(name, P, N, idx, uv, bw, cell, ncell, extra=None):
        """cell/ncell: x, y, size in the colour and the relief sheet, 0..1, or None for a plain spot."""
        idx = outward(P, N, idx); Tn, Tw = tangents(P, N, uv, idx); r = {'n': len(P), 'idx': K.add(idx, 'i'), 'uv': K.add(uv, 'u'), 'cell': cell, 'ncell': ncell, 'var': {'': [K.add(P, 'p'), K.add(N, 'n'), K.add(np.c_[Tn, Tw], 'n')]}}
        if bw: r['bones'] = K.add(bw[0], 'i'); r['weights'] = K.add(bw[1], 'n')
        r.update(extra or {}); H['parts'][name] = r; return Tn, Tw
    def sculpted(name, fn, lo, hi, step, goal, angle=62):
        p, t = shell(fn, lo, hi, step); p, t = tidy.thin(p, t, goal); uvc, ix = tidy.unwrap(p, t, angle, .010); src, uv, idx = weld(p, uvc, ix); P = settle(fn, p, 2, .004)[src]; return P, slope(fn, P, .0015), uv, idx
    MASK, REL = 2048, 1024; M = np.zeros((MASK, MASK, 3), F); M[:] = (0, 0, 255); R = np.zeros((REL, REL, 3), F); R[:] = (128, 128, 255); half = .25; blank = [.65, .92, 0]; flat = [.9965, .9965, 0]
    def paste(sheet, img, x, y): sheet[y:y + img.shape[0], x:x + img.shape[1]] = img
    # Trunks, on each body.
    T = kit.Trunks(FRAMES['m_athletic']); P, N, uv, idx = sculpted('trunks', T.f, (-.26, .5, -.36), (.26, .94, .36), .0045, 1000); Tn, Tw = part('trunks', P, N, idx, uv, rig.cloth(T.b, P), [0, 0, half], [0, 0, .5]); f1 = pool.submit(cached, ('bake_trunks', 'sdf body kit paint', (P, N, uv, idx, Tn, Tw))); var = {}; deep = T.outer(P)
    for name, B_ in FRAMES.items():
        T2 = kit.Trunks(B_); q = P.copy(); q[:, 1] += T2.short * smooth(.80, .60, P[:, 1]); q = settle(lambda x: T2.outer(x) - deep, q, 8, .012); q[:, 1] = P[:, 1] + T2.short * smooth(.80, .60, P[:, 1]); q = settle(lambda x: T2.outer(x) - deep, q, 2, .004); nn = nudge(T, T2, P, q, N); Tn, Tw = tangents(q, nn, uv, idx); var[name] = [K.add(q, 'p'), K.add(nn, 'n'), K.add(np.c_[Tn, Tw], 'n')]
    H['parts']['trunks']['var'] = var
    for nm, make, cell in (('band', lambda t: t.band(), blank), ('plate', lambda t: t.plate(), [.5, .75, .125, .078125])):
        P, t, uv = make(T); N = lit(P, t, P * v(0, 1, 0)); part(nm, P, N, t, uv, rig.solid(P, 'hip'), cell, flat); var = {}
        for name, B_ in FRAMES.items(): q = make(kit.Trunks(B_))[0]; nn = lit(q, t, q * v(0, 1, 0)); Tn, Tw = tangents(q, nn, uv, t); var[name] = [K.add(q, 'p'), K.add(nn, 'n'), K.add(np.c_[Tn, Tw], 'n')]
        H['parts'][nm]['var'] = var
    # The crew's own clothes: fitted shorts, a pleated skirt and a gold belt.
    G = FRAMES['w_crew']; hug = lambda p: np.maximum(np.maximum(join(G.torso(p), G.legs(p), .03) + .001 - .0100 * smooth(.600, .700, p[:, 1]), .585 - p[:, 1]), p[:, 1] - .985)
    P, N, uv, idx = sculpted('shorts', hug, (-.24, .57, -.33), (.24, 1.01, .33), .0045, 2400); part('shorts', P, N, idx, uv, rig.skin(G, P), [.5, .875, .125], flat); Tn, Tw = tangents(P, N, uv, idx); c = Cell(P, N, uv, idx, (256, 256), Tn, Tw); e = lambda d: smooth(-.0022, .0022, d); hem = .715 - .10 * np.maximum(0, np.abs(c.p[:, 2]) - .05) * -1; paste(M, c.image(e(hem - c.p[:, 1]), line(c.p[:, 1] - hem - .010, .005), 0 * hem + 1), 1024, 1792)
    waist = lambda p: join(G.torso(p), G.legs(p), .03); P, t, uv = shirts.around(waist, v(0, .925, 0), v(0, .990, 0), [(-.05, .002), (-.03, .0145), (.30, .0155), (.70, .0145), (.97, .0135), (1.0, .002)], 0, 32); part('sash', P, lit(P, t, P * v(0, 1, 0)), t, uv, rig.skin(G, P), blank, flat)
    P, t, uv = kit.skirt(G); part('skirt', P, lit(P, t, P * v(0, 1, 0)), t, uv, rig.cloth(G, P + v(0, .075, 0)), blank, flat)
    # Hands: the left one as made, the right one mirrored. No weights: they hang on the wrist.
    def hands(name, P, N, idx, uv, cell, ncell):
        idx = outward(P, N, idx); Tn, Tw = tangents(P, N, uv, idx); a = both(P, N, Tn, Tw, idx); H['parts'][name] = {'n': len(P), 'uv': K.add(uv, 'u'), 'idx': K.add(idx, 'i'), 'idx1': K.add(a[4], 'i'), 'cell': cell, 'ncell': ncell, 'var': {'0': [K.add(P, 'p'), K.add(N, 'n'), K.add(np.c_[Tn, Tw], 'n')], '1': [K.add(a[0], 'p'), K.add(a[1], 'n'), K.add(np.c_[a[2], a[3]], 'n')]}}; return Tn, Tw
    P, N, uv, idx = sculpted('glove', kit.glove, (-.14, -.12, -.13), (.13, .14, .14), .0038, 620); Tn, Tw = hands('glove', P, N, idx, uv, [0, .5, half], [.5, 0, .5]); f2 = pool.submit(cached, ('bake_glove', 'sdf kit paint', (P, N, uv, idx, Tn, Tw)))
    P, N, uv, idx = sculpted('fist', kit.fist, (-.08, -.15, -.08), (.08, .08, .09), .0028, 620); hands('fist', P, N, idx, uv, blank, flat)
    P, t, uv = kit.cuff(); hands('cuff', P, lit(P, t, P * v(0, 1, 0)), t, uv, blank, flat)
    P, t, uv = kit.loft([(-.150, .036), (-.146, .0425), (-.128, .0435), (-.126, .0420), (-.108, .0435), (-.106, .0420), (-.088, .0440), (-.070, .0450), (-.066, .040)], 16, (.95, 1.04), (-.014, 0, 0)); hands('wrap', P, lit(P, t, P * v(0, 1, 0)), t, uv, blank, flat)
    # Boots, both feet.
    P, N, uv, idx = sculpted('boot', kit.boot, (-.14, -.085, -.09), (.24, .26, .09), .0036, 860); bt = P, N, uv, idx
    def feet(name, P, N, idx, uv, cell, ncell):
        idx = outward(P, N, idx); Tn, Tw = tangents(P, N, uv, idx); a = both(P, N, Tn, Tw, idx); b, w = rig.shoe(P, '1'); b0, w0 = rig.shoe(P, '0'); PP = np.concatenate([P + FOOT, a[0] + FOOT * v(1, 1, -1)])
        H['parts'][name] = {'n': len(PP), 'uv': K.add(np.concatenate([uv, uv * v(-1, 1) + v(1, 0) if name == 'tongue' else uv]), 'u'), 'idx': K.add(np.concatenate([idx, a[4] + len(P)]), 'i'), 'cell': cell, 'ncell': ncell, 'bones': K.add(np.concatenate([b, b0]), 'i'), 'weights': K.add(np.concatenate([w, w0]), 'n'), 'var': {'': [K.add(PP, 'p'), K.add(np.concatenate([N, a[1]]), 'n'), K.add(np.concatenate([np.c_[Tn, Tw], np.c_[a[2], a[3]]]), 'n')]}}; return Tn, Tw
    Tn, Tw = feet('boot', P, N, idx, uv, [0, .75, half], [0, .5, .5]); f3 = pool.submit(cached, ('bake_boot', 'sdf kit paint', (P, N, uv, idx, Tn, Tw))); P, t, uv = patch(None); feet('tongue', P, lit(P, t, P - v(1, 0, 0)), t, uv, [.625, .75, .0625, .0625], flat); P, t, uv = kit.sock(); feet('sock', P, lit(P, t, P * v(0, 1, 0) + v(-.013, 0, -.008)), t, uv, blank, flat)
    # Loose tops.
    fs = []
    for i, kind in enumerate(('tee', 'vest')):
        S0 = shirts.Shirt(FRAMES['m_athletic'], kind); P, N, uv, idx = sculpted(kind, S0.f, (-.26, .82, -.45), (.26, 1.52, .45), .0050, 1100); deep = S0.outer(P); q = P.copy(); q[:, 1] = np.maximum(q[:, 1], .93); Tn, Tw = part(kind, P, N, idx, uv, rig.skin(S0.b, q), [.25, .75, .25] if i == 0 else [.75, .75, .25], [.5, .5, .5] if i == 0 else [.5, .5, .5]); fs.append(pool.submit(cached, ('bake_shirt', 'sdf body shirts paint', (kind, P, N, uv, idx, Tn, Tw)))); var = {}
        for name, B_ in FRAMES.items(): S = shirts.Shirt(B_, kind); q = P.copy(); q[:, 2] += np.sign(P[:, 2]) * smooth(.05, .23, np.abs(P[:, 2])) * B_.wide; q = settle(lambda x: S.outer(x) - deep, q, 9, .012); nn = nudge(S0, S, P, q, N); Tn, Tw = tangents(q, nn, uv, idx); var[name] = [K.add(q, 'p'), K.add(nn, 'n'), K.add(np.c_[Tn, Tw], 'n')]
        H['parts'][kind]['var'] = var
    say('clothes')
    for nm, spans, tops in (('pad', [(-.30, -.004), (-.28, .006), (-.12, .013), (.02, .018), (.16, .011), (.27, .006), (.29, -.004)], None), ('sleeve', [(-.34, -.003), (-.33, .003), (-.1, .0035), (.1, .0035), (.30, .003), (.31, -.003)], None)):
        var = {}
        for name, B_ in FRAMES.items():
            a = KNEE + unit(THIGH - KNEE) * .0; ax = unit(unit(THIGH - KNEE) + unit(KNEE - FOOT)); P, t, uv = shirts.around(B_.legs, KNEE, KNEE - ax * .33, spans, 0); m = v(1, 1, -1); PP = np.concatenate([P, P * m]); tt = np.concatenate([t, t[:, ::-1] + len(P)]); nn = lit(P, t, np.stack([np.interp(P[:, 1], [FOOT[1], KNEE[1], THIGH[1]], [FOOT[i], KNEE[i], THIGH[i]]) for i in (0, 1, 2)], 1)); nn = np.concatenate([nn, nn * m]); uu = np.concatenate([uv, uv]); Tn, Tw = tangents(PP, nn, uu, tt)
            if name == 'm_athletic': part(nm, PP, nn, tt, uu, rig.skin(B_, PP), blank, flat)
            var[name] = [K.add(PP, 'p'), K.add(nn, 'n'), K.add(np.c_[Tn, Tw], 'n')]
        H['parts'][nm]['var'] = var
    var = {}
    for name, B_ in FRAMES.items():
        P, t = shirts.chain(B_); nn = headparts.normals(P, t); uu = P[:, :2] * 0; Tn, Tw = tangents(P, nn, uu, t)
        if name == 'm_athletic': part('chain', P, nn, t, uu, rig.solid(P, 'body'), blank, flat)
        var[name] = [K.add(P, 'p'), K.add(nn, 'n'), K.add(np.c_[Tn, Tw], 'n')]
    H['parts']['chain']['var'] = var
    e = hair.H; stud = kit.loft([(-.006, .001), (-.0045, .0058), (.0045, .0058), (.006, .001)], 6); lobe = v(-.012, -.054, .108)
    a = np.linspace(0, 2 * np.pi, 17); b = np.linspace(0, 2 * np.pi, 6); hoop = np.stack([np.outer(.026 + .0034 * np.cos(b), np.sin(a)).ravel(), -.026 + np.outer(.026 + .0034 * np.cos(b), np.cos(a)).ravel(), np.outer(.0034 * np.sin(b), np.ones(17)).ravel()], 1).astype(F); ht = headparts.strip([hoop[i * 17:i * 17 + 17] for i in range(6)])[1]
    for nm, p, t in (('stud', stud[0], stud[1]), ('hoop', hoop, ht)):
        n = headparts.normals(p, t); 
        if (n * (p - (v(0, -.026, 0) if nm == 'hoop' else 0))).sum() < 0: t = t[:, ::-1]; n = -n
        PP = np.concatenate([p + lobe, p * v(1, 1, -1) + lobe * v(1, 1, -1)]); part(nm, PP, np.concatenate([n, n * v(1, 1, -1)]), np.concatenate([t, t[:, ::-1] + len(p)]), PP[:, :2] * 0, None, blank, flat)
    P, t, uv = hair.wrap(hair.BAND); part('headband', P, lit(P, t, P * v(0, 1, 0) + v(-.02, 0, 0)), t, uv, None, blank, flat)
    # Hair and hats.
    HN = np.zeros((1024, 2048, 3), F); HN[:] = (128, 128, 255)
    for i, (name, P, N, uv, idx, Tn, Tw, img) in enumerate(hairs): paste(HN, img, i % 8 * 256, i // 8 * 256); part('hair_' + name if name in HAIR_NAMES else 'hat_' + name, P, N, idx, uv, None, blank, [i % 8 / 8, i // 8 / 4, .125, .25])
    say('hair')
    # The belt, tassels, and the machine.
    P, N, uv, idx = sculpted('belt', kit.belt, (.0, .86, -.24), (.20, 1.03, .24), .0028, 620); part('belt', P, N, idx, uv * 0, rig.solid(P, 'hip'), blank, flat); var = {}; a0, b0 = T.band_at(0)
    for name, B_ in FRAMES.items(): a, b = kit.Trunks(B_).band_at(0); q = np.stack([(P[:, 0] - .004) * a / a0 + .004 + B_.belly * .012, P[:, 1], P[:, 2] * b / b0], 1).astype(F); Tn, Tw = tangents(q, N, uv * 0, idx); var[name] = [K.add(q, 'p'), K.add(N, 'n'), K.add(np.c_[Tn, Tw], 'n')]
    H['parts']['belt']['var'] = var
    P, N, uv, idx = sculpted('tassel', kit.tassel, (.0, .04, -.08), (.2, .20, .08), .0026, 200); feet('tassel', P, N, idx, uv * 0, blank, flat)
    for name, bone, (P, N, idx, code, ao) in bots:
        n = f'bot_{name}'; P = P if name != 'head' else P - HEAD; part(n, P, N, idx, P[:, :2] * 0, None if name in ('head', 'fist') else rig.solid(P, bone), blank, flat, {'code': K.add(code, 'i'), 'open': K.add(ao, 'n')})
        if name == 'fist': Tn, Tw = tangents(P, N, P[:, :2] * 0, idx); a = both(P, N, Tn, Tw, idx); H['parts'][n]['var'] = {'0': H['parts'][n]['var'][''], '1': [K.add(a[0], 'p'), K.add(a[1], 'n'), K.add(np.c_[a[2], a[3]], 'n')]}; H['parts'][n]['idx1'] = K.add(a[4], 'i')
    # Faces: every head on the same points; the expressions are shared by frame.
    first = True; H['faces'] = {}; H['shapes'] = {}; H['eyes'] = {}; H['brows'] = {}
    for name, other, eye, girl, parts, picture in faces:
        P = np.concatenate([x[0] for x in parts.values()]); N = np.concatenate([x[1] for x in parts.values()]); H['faces'][name] = [K.add(P, 'p'), K.add(N, 'n')]; H['eyes'][name] = eye; H['brows'][name] = [K.add(x, 'p') for x in other]
        if name in ('man_natural', 'woman_natural'):
            sh = {}
            for s in fc.SHAPES:
                Q = np.concatenate([x[4][s] for x in parts.values()]); MN = []
                for x in parts.values(): nq = headparts.normals(x[4][s], x[2]) - headparts.normals(x[0], x[2]); MN.append(nq * (np.abs(x[4][s] - x[0]).max() > 1e-5))
                sh[s] = [K.add(Q - P, 'p'), K.add(np.concatenate(MN), 'n')]
            H['shapes']['w' if girl else 'm'] = sh
        if name == 'man_natural':
            i = 0; ids = []; kinds = []; uvs = []
            for k, x in parts.items(): ids.append(outward(x[0], x[1], x[2]) + i); i += len(x[0]); kinds.append(np.full(len(x[0]), KIND[k.rstrip('-10123_')])); uvs.append(x[3] if x[3] is not None else np.full((len(x[0]), 2), .5, F))
            b, w = rig.four(headw(P)); p0 = parts['skin'][0]; necks(H, K, p0); bm = facepaint.beards(p0); th = {k: np.r_[bm[k] * facepaint.THICK[k], np.zeros(len(P) - len(p0))] for k in facepaint.THICK}
            H['face'] = {'n': len(P), 'skin': len(p0), 'idx': K.add(np.concatenate(ids), 'i'), 'uv': K.add(np.concatenate(uvs), 'u'), 'kind': K.add(np.concatenate(kinds), 'i'), 'bones': K.add(b, 'i'), 'weights': K.add(w, 'n'), 'beards': {k: K.add(x, 'p') for k, x in th.items()}, 'spots': facepaint.SPOTS}; jpg(out, 'face', picture, 84); say('face', len(P), 'points', sum(map(len, ids)), 'triangles')
    # The pictures.
    nrm, cells = f1.result(); paste(R, nrm, 0, 0)
    for i, d in enumerate(DESIGNS): paste(M, cells[d], i % 4 * 512, i // 4 * 512)
    nrm, cells = f2.result(); paste(R, nrm, 512, 0)
    for i, d in enumerate(('plain', 'two_tone', 'striped', 'smiley')): paste(M, cells[d], i * 512, 1024)
    nrm, img = f3.result(); paste(R, nrm, 0, 512); paste(M, img, 0, 1536)
    for f in fs: kind, nrm, img = f.result(); paste(M, img, 512 if kind == 'tee' else 1536, 1536); paste(R, nrm, 512, 512) if kind == 'tee' else None
    t = words('RINGSIDE', 220, (256, 160), False, .12); yy, xx = np.mgrid[0:160, 0:256]; edge = np.minimum(np.minimum(xx, 255 - xx), np.minimum(yy, 159 - yy)); b = np.clip((15 - edge) / 2, 0, 1); paste(M, np.stack([b, t * (1 - b), np.ones_like(b)], -1) * 255, 1024, 1536)
    fat, let = emblem(); im = np.stack([np.clip(fat - let, 0, 1), let, 0 * let + 1], -1)[::2, ::2] * 255; paste(M, im, 1280, 1536)
    R[-8:, -8:] = (128, 128, 255)
    BN = np.zeros(((len(FRAMES) + 3) // 4 * 512, 2048, 3), F); BN[:] = (128, 128, 255)
    for i, (name, img) in enumerate(baked): paste(BN, img, i % 4 * 512, i // 4 * 512)
    H['rest'] = {n: [[round(float(x), 5) for x in j] for j in [HIP, CHEST, HEAD] + [q * f for f in (v(1, 1, -1), v(1, 1, 1)) for q in (B_.sh, B_.el, B_.ha, THIGH, KNEE, FOOT)]] for n, B_ in FRAMES.items()}; H['order'] = [n for n, _ in ALL]; H['designs'] = DESIGNS
    jpg(out, 'kit', M, 86); jpg(out, 'kit_relief', R, 92, True); jpg(out, 'body_relief', BN, 91, True); jpg(out, 'body_marks', BM, 86); jpg(out, 'hair_relief', HN, 88, True); K.write(os.path.join(out, 'flesh.txt')); say('done', sum(os.path.getsize(os.path.join(out, x)) for x in os.listdir(out)))
import robot
HAIR_NAMES = ['sides', 'short_afro', 'big_afro', 'big_curls', 'curly_top', 'high_top', 'cornrows', 'short_locs', 'long_locs', 'box_braids', 'top_knot', 'mohawk', 'ponytail', 'slicked', 'spikes', 'two_puffs', 'bob', 'long_straight', 'long_waves', 'sleek_tail']
def necks(H, K, p):
    """The neck of the head, fitted to every build."""
    pick = np.where(p[:, 1] < -.118)[0]; q0 = p[pick]; on = smooth(-.145, -.185, q0[:, 1] + .25 * np.maximum(0, q0[:, 0] + .02)); H['necks'] = {'pick': K.add(pick, 'i')}
    for name, B in FRAMES.items():
        f = lambda x: join(B.neck_(x), B.torso(x), .035); base = settle(lambda x: join(FRAMES['m_athletic'].neck_(x), FRAMES['m_athletic'].torso(x), .035), q0 + HEAD, 6, .008); q = settle(f, base, 10 if not B.hips else 18, .010); n = slope(f, q, .002); q = tuck(q, n, -(q0[:, 1]) if not B.hips else HEAD[1] - q[:, 1], .203, .224)
        H['necks'][name] = [K.add(q - HEAD, 'p'), K.add(n, 'n'), K.add(on, 'n')]
def headw(P): W = np.zeros((len(P), len(rig.BONES)), F); rig.spine(W, 1., P[:, 1] + HEAD[1]); front = smooth(-.18, -.13, P[:, 1] + .35 * np.clip(P[:, 0], 0, .1)) * smooth(-.02, .05, P[:, 0]); W *= (1 - front)[:, None]; W[:, rig.N['head']] += front; at = P + HEAD; low = smooth(1.47, 1.43, at[:, 1])[:, None]; B = FRAMES['m_athletic']; return W * (1 - low) + low * rig.skin(B, at, True)   # the skirt of the neck moves exactly like the shoulders under it
def seam(P, N):
    """Same normal wherever two points of a loft coincide."""
    key = np.round(P * 4096).astype(np.int64); _, inv = np.unique(key, axis=0, return_inverse=True); inv = inv.reshape(-1); S = np.zeros((inv.max() + 1, 3), F); np.add.at(S, inv, N); n = S[inv]; return n / np.maximum(length(n), 1e-9)[:, None]
def jpg(out, name, img, q, full=False): Image.fromarray(np.clip(img, 0, 255).astype(np.uint8)).save(os.path.join(out, name + '.jpg'), quality=q, subsampling=0 if full else 2, optimize=True)
if __name__ == '__main__': main(sys.argv[1])
