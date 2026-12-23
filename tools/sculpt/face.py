"""The production head: one grid of vertices for every face, with eyelids, brows,
teeth and the expressions as offsets of the same vertices."""
from sdf import *
from head import Head
from body import HEAD

COLS = 60
# Each row: front ray (height, elevation) and back ray. Rays start on the axis.
ROWS = [((-.210, 0), (-.184, 0)), ((-.194, 0), (-.168, 0)), ((-.177, 0), (-.151, 0)), ((-.120, -38), (-.140, 0)), ((-.100, -36), (-.116, 0)),
        ((-.085, -32), (-.094, 0)), ((-.080, -24), (-.076, 0)), ((-.122, 0), (-.060, 0)), ((-.108, 0), (-.046, 0)), ((-.1000, 0), (-.038, 0)), ((-.0930, 0), (-.030, 0)),
        ((-.0862, 0), (-.022, 0)), ((-.0862, 0), (-.022, 0)), ((-.0800, 0), (-.014, 0)), ((-.0735, 0), (-.007, 0)), ((-.064, 0), (.001, 0)), ((-.055, 0), (.008, 0)), ((-.0485, 0), (.013, 0)), ((-.042, 0), (.018, 0)), ((-.035, 0), (.023, 0)),
        ((-.026, 0), (.029, 0)), ((-.016, 0), (.036, 0)), ((-.005, 0), (.042, 0)), ((.006, 0), (.049, 0)), ((.017, 0), (.055, 0)), ((.030, 0), (.063, 0)), ((.046, 0), (.071, 0)),
        ((.066, 0), (.080, 0)), ((.090, 0), (.092, 0)), ((.072, 30), (.072, 30)), ((.060, 48), (.060, 48)), ((.055, 64), (.055, 64)), ((.052, 78), (.052, 78))]
SLIT = 11            # rows 11 and 12 are the lower and the upper lip edge
GAPE = 6             # the mouth opens between columns -GAPE and GAPE
def spread(t):       # denser in front
    a = np.abs(t); return np.sign(t) * np.pi * (.50 * a + .50 * a ** 2.2)
ANG = spread(np.arange(-COLS // 2, COLS // 2 + 1) / (COLS // 2))     # the seam is at the back, twice
ANG = ANG.astype(F)

def rays(long=1.0):
    o = []; d = []
    for f, b in ROWS:
        fy, fe = f; low = fy < -.09
        if low and fe == 0 and fy > -.13: fy = -.09 + (fy + .09) * (1 + (long - 1) * 1.6)
        for a in ANG:
            w = smooth(-.35, .75, np.cos(a)); y = b[0] + (fy - b[0]) * w; e = np.radians(b[1] + (fe - b[1]) * w)
            x = -.03 if fe < 0 else -.022
            o.append((x, y, 0)); d.append((np.cos(e) * np.cos(a), np.sin(e), np.cos(e) * np.sin(a)))
    return np.array(o, F), np.array(d, F)

def cast(f, o, d, far=.24):
    t = np.full(len(o), far, F)
    for _ in range(70):
        t -= np.clip(f(o + d * t[:, None]), -.01, .03) * .8
        t = np.maximum(t, .01)
    return o + d * t[:, None]

def triangles():
    n = COLS + 1; t = []
    for r in range(len(ROWS) - 1):
        for c in range(COLS):
            k = c - COLS // 2
            if r == SLIT and True: continue
            a, b, x, y = r * n + c, r * n + c + 1, (r + 1) * n + c, (r + 1) * n + c + 1
            t += [(a, x, b), (b, x, y)] if (c + r) % 2 else [(a, x, y), (a, y, b)]
    top = len(ROWS) * n
    for c in range(COLS): t.append(((len(ROWS) - 1) * n + c, top, (len(ROWS) - 1) * n + c + 1))
    # Rows 10 and 11 share every point outside the mouth, so nothing is missing there.
    return np.array(t, np.int32)

class Face:
    """One head: points, normals and the pieces that ride on it, all measured
    from the head joint."""
    def __init__(s, body, **dials):
        s.h = Head(**dials); s.b = body; h = s.h
        s.f = lambda p: join(h.skull(p), s.b(p + HEAD), .032)
        o, d = rays(h.long); p = cast(s.f, o, d); n = COLS + 1
        p[SLIT * n:(SLIT + 1) * n] = p[(SLIT + 1) * n:(SLIT + 2) * n]
        top = cast(s.f, v(-.022, .05, 0)[None], v(0, 1, 0)[None]); s.p = np.concatenate([p, top]); s.n = slope(s.f, s.p)
        s.t = triangles()
        s.rows = len(ROWS); s.cols = n
        col = np.tile(np.arange(n) / COLS, s.rows); row = np.repeat(np.arange(s.rows), n)
        rowv = np.where(row > SLIT, row - 1, row) / (s.rows - 1)
        s.uv = np.concatenate([np.stack([col, rowv], 1), [[.5, 1.]]]).astype(F)
        s.lower = np.concatenate([row <= SLIT, [False]])
        s.k = np.concatenate([np.tile(np.arange(n) - COLS // 2, s.rows), [0]])
        s.row = np.concatenate([row, [s.rows]])

    # ---- eyes ---------------------------------------------------------------
    def eye_at(s): return v(.0800, .0005, .0425 * (.5 + .5 * s.h.wide)), .0275 * s.h.eye
    def eye_dir(s, a, e, r):
        """A point on the eyeball: a sideways and e up, in radians from straight ahead."""
        c, R = s.eye_at(); a = np.asarray(a, F) + .22
        return c + np.stack([np.cos(e) * np.cos(a), np.sin(e), np.cos(e) * np.sin(a)], -1) * (np.asarray(r)[..., None] if np.ndim(r) else r)
    WIDE = 0.83      # half the opening, in radians
    def edges(s, u, up=1.0, low=1.0, slant=.10):
        g = s.h.woman; arch = np.sqrt(np.maximum(0, 1 - np.abs(u) ** 2.4))
        return slant * u + up * (.32 + .05 * g) * s.h.lid * arch * (1 - .10 * u), slant * u - low * .215 * arch

# ---- expressions: where each point of a face goes ---------------------------
def jaw(p, amount, lower, still=None):
    """Swing the lower jaw down. lower marks the points below the mouth."""
    c = v(-.004, -.040, 0); q = p - c; y = p[:, 1]; x = p[:, 0]
    w = smooth(-.190, -.158, y) * smooth(-.030, .055, x)
    w = np.where(lower, w, w * 0)
    side = smooth(.095, .030, np.abs(p[:, 2])); w = w * mix(.55, 1, side)
    a = -amount * w; ca, sa = np.cos(a), np.sin(a)
    out = np.stack([ca * q[:, 0] - sa * q[:, 1], sa * q[:, 0] + ca * q[:, 1], q[:, 2] * (1 - .05 * w * amount)], 1)
    return out + c - p
def near(p, c, r):
    q = p.copy(); q[:, 2] = np.abs(q[:, 2]); return np.exp(-((q - np.asarray(c, F)) ** 2 / np.asarray(r, F) ** 2).sum(1))
def pull(p, c, r, by):
    """Move what is around c (and its mirror image) by `by`."""
    w = near(p, c, r); s = np.sign(p[:, 2]); s[np.abs(p[:, 2]) < 1e-5] = 0
    return np.stack([w * by[0], w * by[1], w * by[2] * s], 1).astype(F)
SHAPES = ['angry', 'yell', 'hurt', 'happy', 'blink']
def moved(shape, p, lower):
    z = np.zeros_like(p)
    if shape == 'angry':
        z += pull(p, (.112, .030, .018), (.03, .018, .022), (.003, -.0085, -.0045)) + pull(p, (.10, .034, .066), (.03, .016, .02), (0, .004, 0))
        z += pull(p, (.118, -.040, .022), (.02, .016, .014), (0, .004, .003)) + pull(p, (.108, -.079, .012), (.02, .008, .02), (.001, .0022, 0))
        z += pull(p, (.10, -.087, .031), (.02, .012, .012), (-.002, -.0065, .002)) + jaw(p, .035, lower)
    if shape == 'yell':
        z += jaw(p, .36, lower) + pull(p, (.112, .030, .018), (.03, .018, .022), (.003, -.0075, -.004))
        z += pull(p, (.108, -.079, .010), (.02, .010, .030), (.0, .0065, .001)) + pull(p, (.10, -.086, .031), (.02, .016, .012), (-.004, -.006, -.001))
        z += pull(p, (.10, -.040, .055), (.03, .02, .025), (.003, .005, .001))
    if shape == 'hurt':
        z += jaw(p, .15, lower) + pull(p, (.112, .030, .016), (.03, .016, .020), (.002, .0035, -.005)) + pull(p, (.10, .034, .064), (.03, .016, .022), (0, -.0065, 0))
        z += pull(p, (.108, -.079, .014), (.02, .010, .026), (0, .0065, .002)) + pull(p, (.10, -.087, .031), (.02, .016, .013), (-.004, -.003, .0075))
        z += pull(p, (.10, -.030, .055), (.03, .018, .025), (.004, .0075, 0))
    if shape == 'happy':
        z += jaw(p, .13, lower) + pull(p, (.10, .032, .040), (.03, .018, .05), (0, .0045, 0))
        z += pull(p, (.10, -.087, .031), (.024, .018, .016), (-.007, .0165, .0120)) + pull(p, (.108, -.080, .010), (.02, .009, .020), (-.001, .0010, .001))
        z += pull(p, (.10, -.030, .058), (.03, .020, .026), (.004, .0065, .002))
    return z
# How far each expression shuts the lids: (upper, lower) opening left.
LIDS = {None: (1, 1, .10), 'angry': (.66, .80, .20), 'yell': (.74, .72, .22), 'hurt': (.10, .12, -.12), 'happy': (.86, .55, .06), 'blink': (-.70, .95, .10)}
