"""Hair and headwear, on the standard head, from the head joint. Every style is a
few large clumps, not strands."""
from sdf import *
from scipy.spatial import cKDTree
from head import Head
H = Head()
def scalp(p, grow=0.): return H.skull(p) - grow
def on(points, grow=0.):
    """Push points out (or in) to a distance from the skull, along rays from inside it."""
    o = v(-.02, .045, 0); d = np.asarray(points, F) - o; d /= np.maximum(length(d), 1e-6)[:, None]; t = np.full(len(d), .24, F)
    for _ in range(60): t -= np.clip(scalp(o + d * t[:, None], grow), -.01, .03) * .8
    return o + d * t[:, None]
def sprinkle(n, seed=1, jitter=.25):
    """Even directions over a sphere."""
    i = np.arange(n) + .5; a = np.pi * (1 + 5 ** .5) * i; y = 1 - 2 * i / n; r = np.sqrt(1 - y * y); g = np.random.default_rng(seed)
    d = np.stack([np.cos(a) * r, y, np.sin(a) * r], 1) + g.normal(0, jitter * 2 / np.sqrt(n), (n, 3)); return (d / length(d)[:, None]).astype(F)
class Balls:
    """Many soft balls at once."""
    def __init__(s, c, r, k): s.c = np.asarray(c, F); s.r = np.broadcast_to(np.asarray(r, F), len(c)); s.k = k; s.t = cKDTree(s.c)
    def __call__(s, p):
        n = min(5, len(s.c)); d, i = s.t.query(p, n); d = d - s.r[i]; d.sort(1); o = d[:, 0]
        for j in range(1, n): o = join(o, d[:, j], s.k)
        return o.astype(F)
class Tubes:
    """Many tapered tubes, each a path of points, optionally in beads."""
    def __init__(s, paths, r0, r1, beads=0., k=.004):
        c = []; r = []
        for w in paths:
            w = np.asarray(w, F); L = np.concatenate([[0], np.cumsum(length(w[1:] - w[:-1]))]); n = max(3, int(L[-1] / .0045)); u = np.linspace(0, L[-1], n)
            q = np.stack([np.interp(u, L, w[:, i]) for i in range(3)], 1); c.append(q); r.append(mix(r0, r1, u / L[-1]) * (1 + beads * np.sin(u / .018 * 2 * np.pi)))
        s.b = Balls(np.concatenate(c), np.concatenate(r), k)
    def __call__(s, p): return s.b(p)
def off_face(p, y=.082, back=-.075):
    """Positive where hair may not grow: the face, below the ears, the neck."""
    q = np.abs(p[:, 2]); face = y - p[:, 1] - 1.4 * np.maximum(0, q - .055)            # hairline, dropping at the temples
    front = np.minimum(face, p[:, 0] - (.018 + 0 * q)); ear = np.minimum(-.012 - p[:, 1], p[:, 0] + .035)
    return np.maximum(np.maximum(front, ear), back - p[:, 1])
def trim(d, p, k=.010, **a): return cut(d, -off_face(p, **a), k)
def bent(p0, p1, sag, n=8):
    """A path from p0 to p1 that leaves along `sag`."""
    t = np.linspace(0, 1, n)[:, None]; m = np.asarray(p0) + np.asarray(sag); return ((1 - t) ** 2 * p0 + 2 * t * (1 - t) * m + t * t * np.asarray(p1)).astype(F)

def afro(rad, c, lump, n, flat=1., wild=.03, seed=1, **line):
    d = sprinkle(n, seed); g = np.random.default_rng(seed + 5); size = 1 + g.normal(0, wild, n)
    P = v(*c) + d * v(rad, rad * flat, rad) * size[:, None].astype(F) - d * lump; b = Balls(P, lump * (1 + g.normal(0, .10, n)), lump * .60)
    core = lambda p: egg(p, c, (rad - lump * .75, rad * flat - lump * .75, rad - lump * .75))
    def f(p):
        o = join(b(p), core(p), lump * .8); o = cut(o, -off_face(p, **{'y': .080, 'back': -.085, **line}), .018)
        return cut(o, ball(p, (.185, -.035, 0), .118), .03)
    return f
def crinkle(p, k=1.):
    """Tight coils, too small for the mesh: only the relief sees them."""
    x, y, z = p[:, 0] * 430 * k, p[:, 1] * 430 * k, p[:, 2] * 430 * k
    return .0011 * (np.sin(x + 1.7 * np.sin(y * .7 + z * .4)) * np.sin(y + 1.7 * np.sin(z * .7)) + np.sin(z + 1.7 * np.sin(x * .7)) * np.sin(y * 1.1 - x * .5))
FINE = {'short_afro': 1.15, 'big_afro': 1., 'two_puffs': 1.1, 'curly_top': .9, 'high_top': 1.2, 'short_locs': .8, 'long_locs': .8}
def ringlets(rad, c, n, r, tube, turns, seed=3, y=.076, drop=.020, fringe=()):
    """Loose corkscrew curls all over a ball of hair, hanging a little, some over the forehead."""
    g = np.random.default_rng(seed); d = sprinkle(n, seed, .3); d = d[d[:, 1] > -.62 - .34 * smooth(.1, -.5, d[:, 0])]; rad = v(*rad); paths = []; heart = []
    def curl(at, way, long, r, tw):
        a = unit(np.cross(way, g.normal(0, 1, 3))); b = np.cross(way, a); m = int(turns * tw * 9); w = np.linspace(0, turns * tw * 2 * np.pi, m) + g.random() * 6; k = np.linspace(-.55, .55, m)
        heart.append((at + np.outer(np.linspace(-.5, .5, 5) * long, way)).astype(F)); paths.append((at + np.outer(k * long, way) + (np.outer(np.cos(w), a) + np.outer(np.sin(w), b)) * r * (1 - .25 * np.abs(k))[:, None]).astype(F))
    for e in d:
        at = v(*c) + e * rad * (1 + g.normal(0, .045)); tang = unit(np.cross(e, g.normal(0, 1, 3)) + v(0, -.9, 0) * (1 - abs(e[1])) + e * .25); curl(at - v(0, drop * .5, 0), tang, .050 + .016 * g.random(), r * (.85 + .4 * g.random()), 1)
    for z, low, x in fringe: curl(v(x, low, z), unit(v(.15, -1, .25 * np.sign(z))), .052, r * .95, 1)
    t = Tubes(paths, tube, tube * .82, 0, .0035); core = lambda p: egg(p, c, rad - r * 1.15)
    big = Tubes(heart, r + tube * .75, r * .8 + tube * .6, 0, .007)
    def f(p, fine=False):
        o = np.minimum(t(p) if fine else big(p), core(p)); free = -off_face(p, y, -.085) + (.026 if fringe else 0) * smooth(.050, .035, np.abs(p[:, 2])) * (p[:, 0] > .06) * (p[:, 1] > .040)
        return cut(cut(o, free, .010), ball(p, (.187, -.038, 0), .118), .016)
    f.fine = lambda p: f(p, True)
    return f
def cap(grow, y=.082, back=-.06, groove=0., k=.006):
    def f(p):
        o = scalp(p, grow)
        if groove: o = o - groove * np.sin(p[:, 2] * 300 + p[:, 1] * 18)
        return trim(o, p, k, y=y, back=back)
    return f
def both(*fs): return lambda p: np.min(np.stack([f(p) for f in fs]), 0)
def spots(n, seed, low=.03, front=None):
    d = sprinkle(n, seed); q = on(v(-.02, .045, 0) + d * .1); keep = -off_face(q, .088, low) > 0; return q[keep]

def styles():
    g = np.random.default_rng(4); S = {}
    S['short_afro'] = (afro(.150, (-.018, .066, 0), .0165, 190, .92, .02), 1100)
    S['big_afro'] = (afro(.205, (-.030, .092, 0), .0225, 230, .93, .022, y=.076), 1600)
    # Loose corkscrew curls, wide at the temples, a few of them over the forehead.
    S['big_curls'] = (ringlets((.176, .150, .172), (-.026, .082, 0), 120, .0150, .0074, 2.3, 3, fringe=[(-.030, .066, .118), (-.052, .070, .102), (.012, .076, .122), (.036, .060, .114), (.056, .068, .100), (-.008, .080, .124)]), 3000)
    top = spots(60, 5, .095); fluff = Balls(on(top, .012) + v(0, .006, 0), .0215 * (1 + g.normal(0, .12, len(top))), .012); under = cap(.014, .084, .075); S['curly_top'] = (lambda p: join(fluff(p), under(p), .016), 900)
    S['high_top'] = (lambda p: trim(join(box(p, (-.024, .150, 0), (.098, .062, .086), .030), scalp(p, .008), .02) - .0016 * np.sin(p[:, 0] * 190) * np.sin(p[:, 1] * 190) * np.sin(p[:, 2] * 190), p, .008, y=.085, back=.050), 320)
    rows = []
    for z in np.linspace(-.080, .080, 8):
        a = np.linspace(.62, 3.05, 15); w = np.stack([-.02 + .13 * np.cos(a), .045 + .13 * np.sin(a), z * (1.05 - .35 * np.cos(a) ** 2)], 1); rows.append(on(w, .004))
    tails = [bent(r[-1], r[-1] * v(1, 1, .75) + v(-.012, -.075, 0), v(-.012, -.03, 0)) for r in rows]
    S['cornrows'] = (both(Tubes(rows, .0085, .0080, .16), Tubes(tails, .0080, .0060, .2)), 1100)
    q = spots(46, 7, -.02); locs = [bent(a, a + (a - v(-.02, .05, 0)) * v(.32, 0, .42) + v(0, -.040 - .02 * g.random(), 0), (a - v(-.02, .02, 0)) * .42) for a in q]
    S['short_locs'] = (both(Tubes(locs, .0115, .0085, .07), cap(.006)), 1400)
    q = spots(44, 9, -.02); locs = []
    for a in q:
        out = (a - v(-.02, .05, 0)) * v(1, 0, 1); side = unit(out + v(-.03, 0, 0)); e = v(-.06, -.175 - .03 * g.random(), 0) + side * v(.115, 0, .125); locs.append(bent(a, e, (a - v(-.02, .0, 0)) * .55, 12))
    S['long_locs'] = (both(Tubes(locs, .0110, .0080, .06), cap(.006)), 1600)
    tie = v(-.142, .030, 0); br = []
    for a in spots(30, 11, -.01): m = on([(a + tie * .8) / 1.8], .010)[0]; br.append(np.concatenate([bent(a, m, (m - a) * .4, 5), bent(m, tie, v(-.01, 0, 0), 4)[1:]]))
    fall = [bent(tie + v(-.004, 0, .010 * np.cos(i)), v(-.150 - .018 * np.sin(i * 2.1), -.200 - .03 * g.random(), .042 * np.cos(i * 1.7)), v(-.060, .010, .02 * np.cos(i)), 12) for i in range(12)]
    S['box_braids'] = (both(Tubes(br, .0085, .0075, .16), Tubes(fall, .0100, .0070, .18), lambda p: ring(p, tie + v(-.004, 0, 0), (1, .2, 0), .016, .008), cap(.004)), 1500)
    knot = v(-.088, .186, 0); bun = sprinkle(16, 3); S['top_knot'] = (both(cap(.008, groove=.0012), Balls(knot + bun * .026, .021, .004), lambda p: ring(p, (-.075, .158, 0), (-.4, 1, 0), .024, .009)), 700)
    spikes = []
    for i, a in enumerate(np.linspace(.42, 2.75, 11)):
        r0 = on([v(-.02 + .13 * np.cos(a), .045 + .13 * np.sin(a), 0)], -.006)[0]; tall = .105 - .038 * abs(i - 3.4) / 5
        for z in (-.013, .013): spikes.append(bent(r0 + v(0, 0, z), r0 + v(np.cos(a) * tall - .030, np.sin(a) * tall, z * .25), v(np.cos(a), np.sin(a), 0) * tall * .55, 8))
    S['mohawk'] = (Tubes(spikes, .0235, .0045, 0, .008), 800)
    tie = v(-.128, .092, 0); S['ponytail'] = (both(cap(.008, groove=.0014), Tubes([bent(tie + v(.01, 0, z), v(-.175, -.120, z * 1.2), v(-.085, .045, 0), 12) for z in (-.016, 0, .016)], .024, .008, 0, .010), lambda p: ring(p, tie, (1, -.3, 0), .020, .009)), 700)
    S['slicked'] = (lambda p: trim(scalp(p, .013) - .0025 * np.sin(p[:, 2] * 260), p, .008, y=.078, back=-.075), 600)
    q = spots(40, 13, .035); S['spikes'] = (both(Tubes([bent(a, a + unit(a - v(-.03, .02, 0)) * (.050 + .012 * g.random()) + v(0, .012, 0), unit(a - v(-.03, .02, 0)) * .02, 6) for a in q], .0170, .0030, 0, .006), cap(.009, .084, .03)), 1000)
    puff = []
    for s in (1, -1): puff.append(afro(.078, (-.045, .150, .098 * s), .020, 46, 1., .02, y=-1, back=-9))
    S['two_puffs'] = (both(cap(.007, groove=.0010), *[lambda p, s=s: Balls(v(-.045, .152, .100 * s) + sprinkle(46, 5) * .056, .023, .006)(p) for s in (1, -1)]), 1000)
    def bob(p):
        q = np.abs(p[:, 2]); d = join(scalp(p, .022), egg(p, (-.030, -.035, 0), (.112, .115, .124)), .04) - .0018 * np.sin(np.arctan2(p[:, 2], p[:, 0] + .02) * 44)
        d = np.maximum(d, -.128 - p[:, 1]); face = np.maximum(np.maximum(p[:, 1] - .074 + .5 * q, q - .083), .015 - p[:, 0]); d = cut(d, face, .012)
        return cut(d, egg(p, (.0, -.09, 0), (.105, .115, .098)), .008)
    S['bob'] = (bob, 1000)
    # Long hair lies on the back, clear of the shoulders.
    def mane(tips, wave, seed, r0=.0175, r1=.0110):
        h = np.random.default_rng(seed); out = []
        for i in range(tips):
            u = (i + .5) / tips * 2 - 1; side = u * 2.02; root = on([v(-.02, .045, 0) + v(-np.cos(side) * .1, .062 - .034 * abs(u), np.sin(side) * .1)], -.004)[0]
            end = v(-.205 + .085 * abs(u) ** 2.2, -.262 - .020 * h.random() + .040 * abs(u) ** 2, .112 * u); w = bent(root, end, v(-.085 + .055 * abs(u), -.045, .030 * u), 16); k = np.linspace(0, 1, 16)
            w[:, 2] += (wave * np.sin(k * 15 + i * 1.3) * k).astype(F); w[:, 0] += (wave * .8 * np.cos(k * 15 + i * 1.3) * k).astype(F); out.append(w)
        return Tubes(out, r0, r1, 0, .012)
    part_ = lambda p: scalp(p, .013) + .006 * np.exp(-((p[:, 2] - .018) / .006) ** 2) * (p[:, 0] > -.06) - .0012 * np.sin(np.arctan2(p[:, 1] - .05, np.abs(p[:, 2]) + .02) * 46)
    crown_ = lambda p: trim(part_(p), p, .010, y=.080, back=-.080)
    S['long_straight'] = (both(crown_, mane(20, .0, 21)), 1500)
    S['long_waves'] = (both(lambda p: trim(part_(p) - .004, p, .010, y=.080, back=-.080), mane(17, .013, 22, .0215, .0125)), 1700)
    tie2 = v(-.105, .150, 0); S['sleek_tail'] = (both(cap(.007, groove=.0010), Tubes([bent(tie2 + v(.01, 0, z), v(-.215, -.235, z * 1.5), v(-.150, .060, 0), 16) for z in (-.018, 0, .018)], .024, .010, 0, .010), lambda p: ring(p, tie2, (1, -.9, 0), .021, .010)), 900)
    S['sides'] = (lambda p: cut(cap(.013, .084, -.075, .0012, .008)(p), np.minimum(.075 - np.abs(p[:, 2]) - .55 * np.maximum(0, .085 - p[:, 1]), 9.) * .8, .012), 420)
    return S

# ---- headwear: grids wrapped around the skull --------------------------------
def wrap(rows, n=28, stretch=1.):
    """rows: (height in front, height behind, distance from the skull)."""
    a = np.linspace(0, 2 * np.pi, n + 1); P = []
    for hf, hb, d in rows:
        y = mix(hb, hf, .5 + .5 * np.cos(a)); o = np.stack([np.full(n + 1, -.02), y, 0 * a], 1).astype(F); w = np.stack([np.cos(a), 0 * a, np.sin(a)], 1).astype(F); t = np.full(n + 1, .2, F)
        for _ in range(60): t -= np.clip(scalp(o + w * t[:, None]), -.01, .03) * .8
        P.append(o + w * (t + d)[:, None])
    m = n + 1; t = []
    for r in range(len(rows) - 1):
        for c in range(n): i, j, x, y = r * m + c, r * m + c + 1, (r + 1) * m + c, (r + 1) * m + c + 1; t += [(i, j, x), (j, y, x)]
    uv = np.stack([np.tile(a / 2 / np.pi, len(rows)), np.repeat(np.linspace(0, 1, len(rows)), m)], 1)
    return np.concatenate(P).astype(F), np.array(t, np.int32), uv.astype(F)
BAND = [(.056, .010, -.004), (.056, .010, .007), (.062, .016, .0095), (.080, .036, .0095), (.086, .042, .007), (.086, .042, -.004)]
def hats():
    g = np.random.default_rng(2); S = {}
    dome = lambda grow, low, drop: (lambda p: np.maximum(np.maximum(scalp(p, grow), low + drop * np.minimum(0, p[:, 0]) - p[:, 1]), -(scalp(p, grow - .006))))
    knot = v(-.140, .026, 0); tails = [bent(knot, knot + v(-.050, -.085, z), v(-.045, .012, z * .6), 9) for z in (-.030, .026)]
    S['knot'] = (lambda p: joins(.008, egg(p, knot, (.016, .017, .022)), *[cone(p, w[i], w[i + 1], .0085 + .0012 * i, .0085 + .0012 * i, (v(.6, 1, 0), .35)) for w in tails for i in range(len(w) - 1)]), 260)
    def beanie(p):
        q = p.copy(); a = np.arctan2(p[:, 2], p[:, 0] + .02); d = join(scalp(p, .018), egg(p, (-.030, .105, 0), (.112, .115, .104)), .04) - .0024 * np.cos(a * 30) * smooth(.23, .19, p[:, 1])
        low = .050 + .30 * np.minimum(0, p[:, 0] + .02); d = np.maximum(d, low - p[:, 1]); fold = np.maximum(scalp(p, .030) - .0028 * np.cos(a * 30), np.maximum(low - .004 - p[:, 1], p[:, 1] - low - .044)); return join(d, fold, .006)   # solid: the head hides the inside
    S['beanie'] = (beanie, 900); pom = sprinkle(30, 6); S['pom'] = (Balls(v(-.034, .238, 0) + pom * .022, .0125, .003), 260)
    def backcap(p):
        d = np.maximum(join(scalp(p, .015), egg(p, (-.024, .085, 0), (.120, .098, .106)), .03), .058 + .22 * np.minimum(0, p[:, 0]) - p[:, 1]); brim = np.maximum(np.abs(p[:, 1] - (.030 - 3.2 * p[:, 2] ** 2 + .10 * (p[:, 0] + .12))) - .0045, egg(p, (-.150, .03, 0), (.085, 1, .083)))
        d = join(d, brim, .006); d = join(d, ball(p, (-.022, .184, 0), .009), .004); return np.maximum(d, -np.maximum(scalp(p, .004), p[:, 1] - .14))
    S['cap'] = (backcap, 700)
    S['durag'] = (lambda p: join(np.maximum(scalp(p, .010) - .0012 * np.sin(p[:, 0] * 160 + 40 * np.abs(p[:, 2])), .062 + .45 * np.minimum(0, p[:, 0]) - p[:, 1]), joins(.008, *[cone(p, w[i], w[i + 1], .012, .013, (v(.6, 1, 0), .3)) for w in (bent(v(-.125, .02, 0), v(-.165, -.150, z), v(-.05, .0, 0), 7) for z in (-.022, .022)) for i in range(6)]), .008), 700)
    def crown(p):
        q = p - v(-.020, 0, 0); a = np.arctan2(q[:, 2], q[:, 0]); r = np.hypot(q[:, 0] * .86, q[:, 2]); y = p[:, 1]; top = .165 + .028 * np.abs(((a / (2 * np.pi) * 8) % 1) * 2 - 1)
        d = np.maximum(np.abs(r - .110 - .10 * (y - .10)) - .0045, np.maximum(.092 - y, y - top)); d = np.minimum(d, np.maximum(np.abs(r - .112) - .008, np.abs(y - .099) - .008))
        for i in range(8): b = (i + 0) / 8 * 2 * np.pi; d = np.minimum(d, ball(p, (-.020 + .1255 / .86 * np.cos(b), .196, .1200 * np.sin(b)), .0085))
        return d
    S['crown'] = (crown, 900)
    S['long_beard'] = (lambda p: joins(.012, *[cone(p, (.082 - .010 * abs(i), -.118, .019 * i), (.088 - .006 * abs(i), -.200 + .013 * abs(i), .013 * i), .026, .010) for i in (-2, -1, 0, 1, 2)]), 260)
    return S
# How far to look for each one.
def bounds(name): return ((-.29, -.32 if name.startswith(('long_s', 'long_w', 'sleek')) else -.26, -.24), (.19, .36, .24))
