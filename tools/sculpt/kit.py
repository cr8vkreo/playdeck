"""Gloves, fists, trunks and boots. Gloves and fists are measured from the middle
of the fist: y towards the knuckles, x to the palm, z to the thumb."""
from sdf import *
from body import THIGH, KNEE, FOOT

# ---- gloves -----------------------------------------------------------------
def glove(p, fine=False):
    d = egg(p, (-.012, .008, 0), (.086, .094, .082))
    d = join(d, box(p, (-.016, .020, 0), (.060, .064, .066), .046), .05)
    d = join(d, egg(p, (.030, .046, 0), (.056, .052, .072)), .045)                          # the curl of the fingers
    d = cut(d, cone(p, (.100, -.016, -.06), (.100, -.016, .05), .024, .024), .030)          # and the hollow under it
    d = join(d, cone(p, (-.004, -.10, 0), (-.004, -.055, 0), .050, .058), .045)
    t = cone(p, (.004, -.052, .062), (.040, .012, .086), .032, .031); t = join(t, egg(p, (.050, .030, .082), (.030, .032, .028)), .02)
    d = join(d, t, .010)
    if fine:
        # Seams, padding and creases, too small for the mesh.
        seam = np.abs(length((p - v(-.012, .01, 0)) * v(1, .1, 1)) - .058); a = np.arctan2(p[:, 2], p[:, 0] + .02)
        d = d + .0016 * np.exp(-(np.abs(p[:, 0] - .034) / .0022) ** 2) * (p[:, 2] < .05)
        crease = np.sin(p[:, 1] * 420 + 2.5 * np.sin(a * 3)); d = d - .0007 * crease * smooth(-.045, -.07, p[:, 1])
        d = d - .0004 * np.sin(p[:, 0] * 260 + np.sin(p[:, 2] * 90) * 2) * np.sin(p[:, 2] * 240 + np.sin(p[:, 1] * 80) * 2)
    return d
def loft(profile, n=20, flat=(1, 1), at=(0, 0, 0)):
    """Rings of (y, radius) with uv: u around, v up."""
    P = []; uv = []; a = np.linspace(0, 2 * np.pi, n + 1); s = 0; L = [0]
    for i in range(1, len(profile)): L.append(L[-1] + np.hypot(profile[i][0] - profile[i - 1][0], profile[i][1] - profile[i - 1][1]))
    for i, (y, r) in enumerate(profile):
        P.append(np.stack([np.cos(a) * r * flat[0] + at[0], np.full(n + 1, y + at[1]), np.sin(a) * r * flat[1] + at[2]], 1)); uv.append(np.stack([a / (2 * np.pi), np.full(n + 1, L[i] / L[-1])], 1))
    t = []
    for r in range(len(profile) - 1):
        for c in range(n):
            i, j, x, y = r * (n + 1) + c, r * (n + 1) + c + 1, (r + 1) * (n + 1) + c, (r + 1) * (n + 1) + c + 1; t += [(i, j, x), (j, y, x)]
    return np.concatenate(P).astype(F), np.array(t, np.int32), np.concatenate(uv).astype(F)
def cuff():
    """The wrapped wrist of a glove: four soft rolls and a dark band."""
    prof = [(-.176, .040), (-.180, .050)]
    for i in range(4): y = -.176 + i * .0195; prof += [(y + .004, .0585 + .0010 * i), (y + .014, .0590 + .0010 * i), (y + .0185, .0555 + .001 * i)]
    prof += [(-.096, .0610), (-.083, .0620), (-.080, .054)]; return loft(prof, 18, (1.0, .96), (-.004, 0, 0))
def fist(p, fine=False):
    d = box(p, (-.018, -.010, 0), (.026, .050, .045), .020)
    d = join(d, cone(p, (-.012, -.13, 0), (-.012, -.05, 0), .030, .037, ((0, 0, 1), 1.12)), .03)
    for i in range(4):
        z = (i - 1.5) * .0225; y = -.003 * abs(i - 1.2); r = .0128 - .0008 * abs(i - 1)
        f = join(cone(p, (-.026, .034 + y, z), (.022, .040 + y, z * .98), r, r), join(cone(p, (.022, .040 + y, z * .98), (.034, .004 + y, z * .95), r, r * .95), cone(p, (.034, .004 + y, z * .95), (.010, -.008, z * .92), r * .95, r * .9), .006), .008)
        d = join(d, f, .006)
    t = join(cone(p, (-.014, -.045, .038), (.022, -.014, .050), .0165, .0145), cone(p, (.022, -.014, .050), (.046, .006, .022), .0142, .0125), .008)
    return join(d, t, .008)

# ---- the crew's skirt ---------------------------------------------------------
def skirt(body, n=96):
    """Short and pleated, standing off the hips."""
    a = np.linspace(0, 2 * np.pi, n + 1); w = np.stack([np.cos(a), 0 * a, np.sin(a)], 1).astype(F); f = lambda p: join(body.torso(p), body.legs(p), .03); P = []; hold = 0; rows = np.linspace(0, 1, 7)
    for i, k in enumerate(rows):
        y = .965 - .285 * k; o = np.tile(v(0, y, 0), (n + 1, 1)); r = np.full(n + 1, .27, F)
        for _ in range(60): r -= np.clip(f(o + w * r[:, None]), -.01, .02) * .8
        r = np.convolve(np.r_[r[-9:-1], r, r[1:9]], np.ones(17) / 17, 'valid') if k > 0 else r; r = np.maximum(r + (.011 if i == 0 else .021) + .026 * k, hold + (.012 if i else 0)); hold = r
        P.append(o + w * (r + .0085 * k * np.sign(np.sin(a * 24)) * np.abs(np.sin(a * 24)) ** .5)[:, None])
    t = []; m = n + 1
    for r in range(len(rows) - 1):
        for c in range(n): i, j, x, y = r * m + c, r * m + c + 1, (r + 1) * m + c, (r + 1) * m + c + 1; t += [(i, j, x), (j, y, x)]
    uv = np.stack([np.tile(a / 2 / np.pi, len(rows)), np.repeat(rows, m)], 1); return np.concatenate(P).astype(F), np.array(t, np.int32), uv.astype(F)

# ---- trunks -----------------------------------------------------------------
class Trunks:
    TOP = .912; HEM = .555
    def __init__(s, body): s.b = body; s.w = body.waist * (1 + .05 * body.belly) + .05 * body.woman; s.l = body.leg_; s.short = .035 * body.woman
    def band_at(s, y):
        """Half depth and half width of the waistband at a height."""
        k = s.w; return (.128 * k + .006, .152 * k + .006)
    def outer(s, p, fine=False):
        q = s.b.half(p); w = s.w; l = s.l
        d = egg(p, (.002, .865, 0), (.139 * w, .135, .172 * w)); d = join(d, egg(p, (-.028, .80, 0), (.125 * w, .105, .158 * w)), .05)
        a, b = v(.002, .86, .080 * w), v(.018, .545, .150 + .012 * (l - 1))
        leg = cone(q, a, b, .110 * w, .127 * l); ang = np.arctan2(q[:, 2] - .125, p[:, 0]); down = smooth(.80, .57, p[:, 1])
        ripple = .0052 * np.sin(ang * 5 + .6) + .0030 * np.sin(ang * 9 + 2 + p[:, 1] * 9)
        d = join(d, leg - ripple * down, .025)
        if fine:   # gathered under the band, and folds from the crotch
            back = np.arctan2(p[:, 2], p[:, 0]); d = d - .0022 * np.sin(back * 34 + np.sin(back * 7) * 2) * smooth(.80, .905, p[:, 1])
            f = p[:, 1] - .80 + .9 * np.maximum(0, q[:, 2] - .02); d = d - .0024 * np.sin(f * 95) * np.exp(-(q[:, 2] / .10) ** 2) * smooth(.62, .70, p[:, 1]) * smooth(.86, .80, p[:, 1])
            d = d - .0006 * np.sin(ang * 22 + p[:, 1] * 30) * down
        return d
    def f(s, p, fine=False):
        q = s.b.half(p); d = s.outer(p, fine); hem = s.HEM + s.short + .10 * (q[:, 2] - .14) * 0
        edge = -(p[:, 1] - hem) ; d = np.maximum(d, edge); d = np.maximum(d, p[:, 1] - s.TOP)
        wall = .017; inner = s.outer(p) + wall; d = np.maximum(d, -np.maximum(inner, p[:, 1] - hem - .085))
        # A thicker hem.
        lip = np.maximum(np.maximum(s.outer(p, fine) - .0022, edge), p[:, 1] - hem - .026); lip = np.maximum(lip, -inner)
        return np.minimum(d, lip)
    def band(s, n=28):
        a, b = s.band_at(0); y0, y1 = .902, .992; r = lambda t: 1.0; prof = [(y0, .93)]
        for i in range(4): y = y0 + .002 + i * .0215; prof += [(y + .003, 1.015), (y + .011, 1.035), (y + .0185, 1.010)]
        prof += [(y1 - .002, 1.0), (y1 - .004, .93)]; p, t, uv = loft(prof, n); p[:, 0] = p[:, 0] * a; p[:, 2] = p[:, 2] * b
        # Follow the body: a little narrower on top, forward over a belly.
        p[:, 0] += .004 + s.b.belly * .012; return p, t, uv
    def plate(s, back=False):
        """The name plate on the front of the band."""
        a, b = s.band_at(0); W = .064; H = .040; y = .948; n = 9; z = np.linspace(-1, 1, n); rows = []
        def at(zz, yy, lift):
            c = np.sqrt(np.maximum(0, 1 - (zz / (b * 1.035)) ** 2)); return np.stack([a * 1.035 * c + .004 + s.b.belly * .012 + lift, np.full(len(zz), yy), zz], 1)
        for yy, lift, in_ in ((-H, -.006, 1), (-H, .0065, 1), (-H + .005, .0095, .94), (H - .005, .0095, .94), (H, .0065, 1), (H, -.006, 1)): rows.append(at(z * W * in_, y + yy, lift))
        side = [np.concatenate([[r[0] - v(.014, 0, 0)], r, [r[-1] - v(.014, 0, 0)]]) for r in rows]; m = n + 2; P = np.concatenate(side).astype(F); t = []
        for r in range(5):
            for c in range(m - 1): i, j, x, w = r * m + c, r * m + c + 1, (r + 1) * m + c, (r + 1) * m + c + 1; t += [(i, x, j), (j, x, w)]
        uv = np.stack([np.clip(.5 - P[:, 2] / W * .5, 0, 1), np.clip(.5 - (P[:, 1] - y) / H * .5, 0, 1)], 1); return P, np.array(t, np.int32), uv.astype(F)

# ---- boots: from the ankle, x forward, z out ----------------------------------
def upper(p):
    s = p - v(0, 0, .004); y = p[:, 1]
    toe = egg(s, (.122, -.024, .002), (.080, .050, .056)); mid = egg(s, (.050, .000, 0), (.10, .064, .052)); heel = egg(s, (-.040, -.012, 0), (.058, .066, .048))
    up = joins(.04, toe, mid, heel, cone(p, (-.006, .02, 0), (-.012, .215, -.006), .062, .071))
    return np.maximum(up, y - .200 + .16 * np.maximum(0, p[:, 0] + .02))
def front(y):
    """Where the front of the boot is at each height."""
    y = np.atleast_1d(np.asarray(y, F)); x = np.full(len(y), .22, F)
    f = lambda p: joins(.04, egg(p, (.122, -.024, 0), (.080, .050, .056)), egg(p, (.050, 0, 0), (.10, .064, .052)), cone(p, (-.006, .02, 0), (-.012, .30, -.006), .062, .071))
    for _ in range(60): x -= np.clip(f(np.stack([x, y, 0 * y], 1)), -.01, .02) * .7
    return x
LY = np.linspace(.016, .165, 7); LX = front(LY)
def boot(p, fine=False):
    s = p - v(0, 0, .004); y = p[:, 1]
    sole = box(s, (.052, -.058, 0), (.152, .0175, .060), .012); waist = np.exp(-((p[:, 0] - .02) / .055) ** 2)
    sole = np.maximum(sole, np.abs(s[:, 2]) - (.0605 - .009 * waist - .030 * smooth(.13, .21, p[:, 0]) - .016 * smooth(-.04, -.11, p[:, 0])))
    d = np.maximum(upper(p), -np.maximum(cone(p, (-.010, .14, 0), (-.014, .30, -.006), .059, .061), .155 - y))      # hollow for the sock
    # The tongue stands up behind the laces and out over the top.
    tx = np.interp(y, np.linspace(0, .25, 9), front(np.linspace(0, .25, 9))) + .020 * smooth(.17, .25, y)
    tongue = np.maximum(np.abs(p[:, 0] - tx + 6.0 * p[:, 2] ** 2) - .0065, np.abs(p[:, 2]) - .034 - .006 * smooth(.10, .22, y)); tongue = np.maximum(np.maximum(tongue, y - .246), -y)
    d = join(d, tongue, .006); d = join(d, sole, .005)
    for i in range(len(LY) - 1):
        wide = .025 + .004 * (i > 2); r = .0058; up = (.010, .004)
        for sgn in (1, -1):
            a = v(LX[i] + .001, LY[i] + .004, -wide * sgn); b = v(LX[i + 1] + .001, LY[i + 1], wide * sgn); m = (a + b) / 2 + v(.013, .006, 0)
            d = np.minimum(d, np.minimum(cone(p, a, m, r, r), cone(p, m, b, r, r)))
    if fine:
        d = d + .0012 * np.exp(-((toe_line(p)) / .0016) ** 2) * (y > -.045) + .0012 * np.exp(-(panel(p) / .0016) ** 2) * (y > -.045)
        d = d - .0010 * smooth(-.4, .4, np.sin(p[:, 0] * 420)) * (y < -.047) * (y > -.070)
    return d
def lace(p):
    """How near a point is to a lace, for painting them."""
    d = np.full(len(p), 1., F)
    for i in range(len(LY) - 1):
        wide = .025 + .004 * (i > 2)
        for sgn in (1, -1):
            a = v(LX[i] + .001, LY[i] + .004, -wide * sgn); b = v(LX[i + 1] + .001, LY[i + 1], wide * sgn); m = (a + b) / 2 + v(.013, .006, 0)
            d = np.minimum(d, np.minimum(cone(p, a, m, .0058, .0058), cone(p, m, b, .0058, .0058)))
    return d
def on_tongue(p): return (np.abs(p[:, 2]) < .037) & (p[:, 0] > front_at(p[:, 1]) - .010) & (p[:, 1] > .02)
def front_at(y): return np.interp(y, np.linspace(0, .25, 9), front(np.linspace(0, .25, 9))) + .020 * smooth(.17, .25, y)
def toe_line(p): return p[:, 0] - .118 + 1.2 * np.maximum(0, p[:, 1] + .02)                # >0: toe cap
def panel(p): return np.maximum(-.022 - p[:, 0] - .10 * (p[:, 1] - .06), .0 * p[:, 0] - 1)      # >0: heel and ankle
def sock(): return loft([(.15, .050), (.20, .058), (.262, .0585), (.275, .0600), (.281, .0585), (.279, .047)], 14, (1, 1), (-.013, 0, -.008))

def belt(p):
    """A champion's belt over the waistband of the athletic body: one big plate, two small ones."""
    from body import Body, BUILDS
    a, b = Trunks(Body(**BUILDS['athletic'])).band_at(0); x = (p[:, 0] - .004) / a; z = p[:, 2] / b; r = (np.sqrt(x * x + z * z) - 1.05) * a; ang = np.arctan2(p[:, 2], p[:, 0] - .004); y = p[:, 1] - .944; s = ang * .150
    def medal(at, R, h):
        u = np.hypot(s - at, y); d = np.maximum(u - R, np.abs(r - h * .5) - h * .5); d = np.minimum(d, np.maximum(np.abs(u - R + .005) - .004, np.abs(r - h * .5) - h * .5 - .004)); return d
    star = np.hypot(s, y); k = np.cos(((np.arctan2(s, y) / (2 * np.pi) * 5 + 50.5) % 1 - .5) * 2 * np.pi / 5); d = medal(0, .066, .011); d = np.minimum(d, np.maximum(star * k * (.55 + .45 * k) - .021, np.abs(r - .008) - .008))
    for at in (-.128, .128): d = np.minimum(d, medal(at, .036, .009)); d = np.minimum(d, np.maximum(np.hypot(s - at, y) - .016, np.abs(r - .007) - .007))
    return d
def tassel(p):
    """Strands over the laces, for the ones who like a show."""
    q = p.copy(); q[:, 2] = np.abs(q[:, 2]); d = np.full(len(p), 1., F)
    for z0, z1, y1 in ((.006, .010, .085), (.010, .030, .080), (.013, .050, .092)):
        a = v(LX[5] + .012, LY[5], z0); b = v(LX[4] + .030, LY[4] + .006, (z0 + z1) / 2); c = v(LX[3] + .020, y1, z1); d = np.minimum(d, np.minimum(cone(q, a, b, .0042, .0050), cone(q, b, c, .0050, .0066)))
    return np.minimum(d, ball(p, (LX[5] + .012, LY[5], 0), .013))
