"""Puts a whole head together: skin, ears, lids, eyes, brows, mouth."""
from face import *
_ear = None
def ear_mesh():
    """Ear template: marching cubes once, thinned out in Blender."""
    global _ear
    if _ear is None:
        import tidy
        h = Head(); f = lambda p: np.where(p[:, 2] < .05, 1., h.ears(p))
        _ear = tidy.thin(*shell(f, (-.06, -.075, .07), (.03, .035, .135), .003), 130)
    return _ear
def strip(rows):
    """Triangles of a grid given as a list of equally long rows of points."""
    n = len(rows[0]); t = []
    for r in range(len(rows) - 1):
        for c in range(n - 1):
            a, b, x, y = r * n + c, r * n + c + 1, (r + 1) * n + c, (r + 1) * n + c + 1; t += [(a, x, b), (b, x, y)]
    return np.concatenate(rows), np.array(t, np.int32)
def normals(p, t):
    n = np.zeros_like(p); a, b, c = p[t[:, 0]], p[t[:, 1]], p[t[:, 2]]; g = np.cross(c - a, b - a)
    for i in range(3): np.add.at(n, t[:, i], g)
    return n / np.maximum(length(n), 1e-12)[:, None]
def mirror(p, t): return p * v(1, 1, -1), t[:, ::-1]

U = np.linspace(-1, 1, 11)
def lids(face, shape):
    """Upper and lower lid of the right eye: skin from the edge to the socket."""
    up, low, slant = LIDS[shape]; hi, lo = face.edges(U, up, low, slant); a = U * face.WIDE; R = face.eye_at()[1]
    if shape == 'hurt': hi = lo + .05
    if shape == 'blink': hi = lo + .02
    H, L = face.edges(U, 1, 1, .10); out = []
    for edge, rest, way in ((hi, H, 1), (lo, L, -1)):
        # The upper lid folds over; the lower one lies flat, or it looks like a bag.
        far = rest + way * (.42 + (.30 if way > 0 else .26) * (1 - U ** 2)); wide = a * 1.10; hi_, mid, out_, end = (.0032, .0030, .0005, .008) if way > 0 else (.0017, .0011, .0004, .0042)
        rows = [face.eye_dir(a, edge, R + .0004), face.eye_dir(a, edge + way * .035, R + hi_), face.eye_dir(a * 1.02, mix(edge, far, .45), R + mid),
                face.eye_dir(wide, mix(edge, far, .80), R + out_), face.eye_dir(wide * 1.08, far, R - end)]
        for x in rows: x += (np.array([-.0035, 0, 0]) * (np.abs(U) ** 8)[:, None]).astype(F)   # the corners stay under the skin
        out.append(rows)
    return out
def ball_(face):
    rows = [face.eye_dir(np.linspace(-1.05, 1.05, 9), np.full(9, e), face.eye_at()[1]) for e in np.linspace(-.62, .62, 7)]
    p, t = strip(rows); uv = np.stack([np.tile(np.linspace(-1.05, 1.05, 9), 7), np.repeat(np.linspace(-.62, .62, 7), 9)], 1); return p, t, uv

BROWS = {0: (.0062, .0012), 1: (.0084, .0017), 2: (.0112, .0024), 3: (.0084, .0017)}   # half height, relief: the shader draws hairs with ragged ends on it
def brow(face, kind, thick=1.0):
    """A raised, tapered brow that follows the bone."""
    h, deep = BROWS[kind]; g = face.h.woman; h *= 1 - .22 * g; T = np.linspace(0, 1, 9); rows = []
    z = mix(.0135, .0730, T) * (.5 + .5 * face.h.wide); y = .0265 - face.h.low + .0165 * max(face.h.arch, face.h.woman) * np.sin(np.pi * np.minimum(1, T * .78) * .9) - .004 * T ** 3 + .003 * g + .0075 * face.h.soft * (1 - T) ** 1.5
    tall = h * np.interp(T, [0, .12, .55, 1], [.72, 1.05, .92, .16])
    for e, off in ((-1.0, -.0015), (-.72, .8), (0, 1), (.72, .8), (1.0, -.0015)):
        o = np.stack([np.full(9, -.02), y + e * tall, z * .25], 1).astype(F); aim = np.stack([np.full(9, .13), y + e * tall, z * 1.02], 1).astype(F) - o
        aim /= length(aim)[:, None]; p = cast(face.f, o, aim, .2); nn = slope(face.f, p)
        lift = deep * np.interp(T, [0, .1, .7, 1], [.7, 1, .8, .3]) * off if off > 0 else np.full(9, off)
        rows.append(p + nn * np.asarray(lift, F)[:, None])
    return *strip(rows), np.stack([np.tile(T, 5), np.repeat(np.linspace(0, 1, 5), 9)], 1).astype(F)
def mouth_parts(face):
    """The dark behind the lips, two rows of teeth and the tongue. Lower ones marked."""
    m = face.h.mouth; a = np.linspace(-1, 1, 9); out = []
    def arc(y, x0, w, back): return np.stack([x0 - back * a ** 2, np.full(9, y), a * w * m], 1).astype(F)
    pocket = [arc(-.062, .102, .035, .020), arc(-.066, .066, .036, -.020), arc(-.088, .052, .036, -.034), arc(-.110, .066, .036, -.020), arc(-.114, .101, .035, .020)]   # its ends come forward, so no light shows through the corners
    p, t = strip(pocket); out.append(('dark', p, t, np.repeat([False, False, False, True, True], 9)))
    for name, y0, y1, low in (('teeth', -.0690, -.0925, False), ('teeth', -.1060, -.0870, True)):
        rows = [arc(y0, .1060, .027, .022), arc(mix(y0, y1, .6), .1075, .0272, .022), arc(y1, .1062, .027, .022), arc(y1, .0985, .025, .020)]
        p, t = strip(rows); out.append((name, p, t if not low else t[:, ::-1], np.full(len(p), low)))
    rows = [arc(-.100, .101, .015, .010), arc(-.0915, .096, .017, .008), arc(-.092, .070, .017, .004)]
    p, t = strip(rows); out.append(('tongue', p, t[:, ::-1], np.full(len(p), True)))
    return out
def fix(p, t, away):
    """Turn a strip so that it faces the camera side. Clockwise is the front."""
    a, b, c = p[t[:, 0]], p[t[:, 1]], p[t[:, 2]]; g = np.cross(c - a, b - a).sum(0); return t if g @ np.asarray(away, F) > 0 else t[:, ::-1]

def build(body, dials, brow_kind=1):
    """{name: (points, normals, triangles, uv, {shape: points})} from the head joint."""
    f = Face(body, **dials); out = {}
    def put(name, p, n, t, uv, shapes): out[name] = (p, n, t, uv, shapes)
    sh = {s: f.p + moved(s, f.p, f.lower) for s in SHAPES}
    # The lips stay joined at the corners.
    c = COLS + 1
    for s in SHAPES:
        q = sh[s]
        for k in range(c):
            if abs(k - COLS // 2) >= GAPE:
                m = (q[SLIT * c + k] + q[(SLIT + 1) * c + k]) / 2
                if abs(k - COLS // 2) > GAPE: m = q[SLIT * c + k]
                q[SLIT * c + k] = m; q[(SLIT + 1) * c + k] = m
        # Rounded, not cut out with a knife: the lip rises towards the corners.
        for r, much in ((SLIT, 1), (SLIT - 1, .55), (SLIT - 2, .22)):
            for k in range(COLS // 2 - GAPE + 1, COLS // 2 + GAPE):
                side = SLIT * c + COLS // 2 + (GAPE if k > COLS // 2 else -GAPE); u = abs(k - COLS // 2) / GAPE; low = u ** 1.5
                q[r * c + k] += ((q[side] - f.p[side]) - (q[r * c + k] - f.p[r * c + k])) * low * much
        # Rows above the corner give way a little, so the cheek follows the jaw.
        for r in range(SLIT + 2, SLIT + 7):
            fade = 1 - (r - SLIT - 1) / 6
            for k in range(c):
                if abs(k - COLS // 2) >= GAPE:
                    q[r * c + k] += (q[SLIT * c + k] - f.p[SLIT * c + k] - moved(s, f.p[SLIT * c + k][None], np.array([False]))[0]) * fade ** 1.5 * .9
    put('skin', f.p, f.n, f.t, f.uv, sh)
    ep, et = ear_mesh(); ep = settle(f.h.ears, ep); en = slope(f.h.ears, ep)
    for side in (1, -1):
        p, n, t = (ep, en, et) if side > 0 else (ep * v(1, 1, -1), en * v(1, 1, -1), et[:, ::-1]); put(f'ear{side}', p, n, t, None, {s: p for s in SHAPES})
    base = lids(f, None)
    for side in (1, -1):
        m = v(1, 1, side)
        for i, name in enumerate(('upper', 'lower')):
            p, t = strip(base[i]); t = fix(p, t, (1, 0, .2)); q = {s: strip(lids(f, s)[i])[0] for s in SHAPES}
            if side < 0: t = t[:, ::-1]
            uv = np.stack([np.tile(U, 5), np.repeat(np.arange(5) / 4, 11)], 1)
            put(f'{name}{side}', p * m, normals(p * m, t), t, uv, {s: x * m for s, x in q.items()})
        p, t, uv = ball_(f); t = fix(p, t, (1, 0, .2)); t = t if side > 0 else t[:, ::-1]
        c0 = f.eye_at()[0]; put(f'eye{side}', p * m, (p - c0) / f.eye_at()[1] * m, t, uv * v(side, 1), {s: p * m for s in SHAPES})
        p, t, uv = brow(f, brow_kind); t = fix(p, t, (1, 0, .2)); t = t if side > 0 else t[:, ::-1]; p = p * m
        put(f'brow{side}', p, normals(p, t), t, uv, {s: p + moved(s, p, np.zeros(len(p), bool)) * (1.25, 1.35, 1) for s in SHAPES})
    for i, (name, p, t, low) in enumerate(mouth_parts(f)):
        t = fix(p, t, (1, 0, 0) if name != 'tongue' else (.3, 1, 0))
        put(f'{name}_{i}', p, normals(p, t), t, None, {s: p + jaw(p, {'angry': .035, 'yell': .36, 'hurt': .15, 'happy': .13, 'blink': 0}[s], low) for s in SHAPES})
    return f, out
