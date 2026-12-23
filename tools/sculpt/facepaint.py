"""Everything drawn on a face, on the shared grid of face.py."""
from paint import *
from face import *
from hair import off_face
W, HI = 1024, 512
def grid(face):
    """Position and normal of each texel of the head's picture."""
    keep = [r for r in range(face.rows) if r != SLIT]; P = face.p[:-1].reshape(face.rows, face.cols, 3)[keep]; M = face.n[:-1].reshape(face.rows, face.cols, 3)[keep]
    v_ = (np.arange(HI) + .5) / HI * (len(keep) - 1); u = (np.arange(W) + .5) / W * COLS; r = np.minimum(v_.astype(int), len(keep) - 2); c = np.minimum(u.astype(int), COLS - 1); fr = (v_ - r)[:, None, None]; fc = (u - c)[None, :, None]
    def at(A): return (A[r][:, c] * (1 - fr) * (1 - fc) + A[r + 1][:, c] * fr * (1 - fc) + A[r][:, c + 1] * (1 - fr) * fc + A[r + 1][:, c + 1] * fr * fc).reshape(-1, 3).astype(F)
    p = settle(face.f, at(P), 3, .006); return p, slope(face.f, p, .0015)
def noise(p, k, seed=0):
    g = np.random.default_rng(seed); o = np.zeros(len(p), F)
    for i in range(6): d = unit(g.normal(0, 1, 3)); o += np.sin(p @ d * k * (1 + .23 * i) + g.random() * 6.3)
    return o / 6
def lips(p):
    y, q, x = p[:, 1], np.abs(p[:, 2]), p[:, 0]; u = np.clip(q / .030, 0, 1); hi = -.0862 + .0115 * (1 - u ** 2.2) - .0018 * np.exp(-(q / .004) ** 2); lo = -.0862 - .0150 * (1 - u ** 2) ** .8
    return smooth(-.0012, .0012, np.minimum(hi - y, y - lo)) * (x > .06) * smooth(.031, .028, q)
def beards(p):
    y, q, x = p[:, 1], np.abs(p[:, 2]), p[:, 0]; s = .0016; inn = lambda d: smooth(-s, s, d); lip = lips(p)
    stache = lambda thick, wide: inn(np.minimum(np.minimum(-.0600 - .012 * (q / .03) ** 2 - .0012 * np.exp(-(q / .003) ** 2) - y + 0, y - (-.0600 - thick - .0205 * (q / .03) ** 2.4)), wide - q)) * (x > .07)
    chin = lambda wide, top: inn(np.minimum(np.minimum(wide - q - .10 * np.maximum(0, -.150 - y), top - .35 * q - y), x - .045)) * (y > -.185)
    soul = inn(np.minimum(.0085 - q, np.minimum(-.100 - y, y + .118))) * (x > .07)
    sides = inn(np.minimum(np.minimum(q - .0295 + .010 * smooth(-.100, -.125, y), .0380 - q), np.minimum(-.066 - y, y + .150))) * (x > .06)
    cheek = -.030 - .062 * smooth(-.01, .085, x) ; low = inn(np.minimum(cheek - y, x + .006 + .0 * y)) * (1 - smooth(-.158, -.176, y - .45 * np.minimum(0, x - .05)) * 1)
    burns = inn(np.minimum(np.minimum(.016 - y, y + .04), np.minimum(x + .004, .026 - x))) * (q > .06)
    low = low * smooth(-.205, -.180, y + .5 * np.maximum(0, .06 - x)); hole = 1 - lip * 1.0
    full = np.maximum(np.maximum(low, burns), stache(.0150, .036)) * hole
    strap = np.maximum(burns, low * inn(np.maximum(-.112 - .55 * np.maximum(0, .085 - x) * .62 - y + .02 * 0, .018 - x)) ) * hole
    stub = np.clip(np.maximum(low, stache(.0150, .036)) * (.50 + .22 * noise(p, 900, 2)), 0, 1) * hole
    m = stache(.0092, .0335)
    oval = lambda cy, rz, ry: (1 - np.sqrt((q / rz) ** 2 + ((y - cy) / ry) ** 2)) * min(rz, ry); goat = np.maximum(np.maximum(stache(.0105, .034), soul), inn(np.minimum(np.minimum(oval(-.112, .0385, .054), -oval(-.0865, .0295, .0185)), -.066 - y) + .0022 * (noise(p, 900, 2) - .5)) * (x > .045)) * hole
    beard = np.maximum(np.maximum(m, soul), chin(.030, -.1155)) * hole
    # A thin moustache that turns down past the corners, a dark patch under the lip, hair along the edge of the chin, and a day's growth on the jaw.
    thin = inn(np.minimum(np.minimum(-.0632 - .0118 * (q / .03) ** 2 - .0022 * np.exp(-(q / .004) ** 2) - y, y - (-.0700 - .0150 * (q / .03) ** 1.9)), .0400 - q)) * (x > .06)
    tuft = inn(np.minimum(.0125 - q - .25 * np.maximum(0, -.106 - y), np.minimum(-.1015 - y, y + .119))) * (x > .07); edge_ = smooth(-.0045, .0045, np.minimum(np.minimum(.056 - q, -.1290 + .30 * np.maximum(0, q - .012) - y), x - .030)) * (y > -.190)
    shade_ = smooth(.022, -.022, y - cheek + .012) * smooth(-.012, .035, x) * smooth(-.200, -.150, y)
    mine = np.maximum(np.maximum(thin * (.80 + .20 * noise(p, 800, 6)), tuft), np.maximum(edge_ * (.92 + .16 * noise(p, 900, 7)), shade_ * (.17 + .10 * noise(p, 900, 9)))) * hole
    return dict(stubble=stub, moustache=stache(.0140, .037) * hole, goatee=goat, chin=beard, strap=strap, full=full, mine=np.clip(mine, 0, 1))
def scalps(p):
    line = -off_face(p, .084, -.075); solid = smooth(-.0015, .0015, line) ; y = p[:, 1]; q = np.abs(p[:, 2]); a = np.arctan2(p[:, 2], p[:, 0] + .05)
    grain = .5 + .5 * noise(p, 1300, 3); fade = solid * smooth(-.030, .085, y) ** 1.2
    wave = solid * (.72 + .28 * np.sin(np.sqrt((p[:, 0] + .05) ** 2 + p[:, 2] ** 2 * 1.2 + (y - .16) ** 2) * 640)); rows = solid * (1 - .62 * np.exp(-((((p[:, 2] / (1.05 - .35 * ((p[:, 0] + .02) / .13) ** 2)) / .02286 + 100.5) % 1 - 0) ** 2 / .012)))
    return dict(solid=solid, buzz=solid * (.80 + .20 * grain), fade=fade * (.88 + .12 * grain), waves=wave, rows=rows, shadow=solid * .34 * (.8 + .2 * grain))
def marks(p):
    y, z, x = p[:, 1], p[:, 2], p[:, 0]; q = np.abs(z); f = x > .02; s = .0014
    slash = lambda a, b, w: 1 - smooth(w * .6, w * 1.3, cone(p, a, b, .0001, .0001))
    star = poly([(np.cos(t) * r, np.sin(t) * r) for t, r in [(np.pi / 2 + k * np.pi / 5, .036 if k % 2 == 0 else .016) for k in range(10)]], z - .046, y - .002) * f
    paint = np.maximum(line(y + .024 + .28 * (q - .03), .0048) * (q > .028) * (q < .085), line(y + .040 + .28 * (q - .03), .0048) * (q > .034) * (q < .078)) * f
    return dict(brow_scar=slash((.112, .055, .044), (.106, .012, .052), .0030), cheek_scar=np.maximum(slash((.110, -.028, .040), (.075, -.070, .072), .0028), 0), eye_black=smooth(-s, s, np.minimum(np.minimum(.0070 - np.abs(y + .0265 + .15 * (q - .04)), q - .022), .064 - q)) * f,
                war_paint=paint, strip=smooth(-s, s, np.minimum(.0068 - np.abs(y + .014), .026 - q)) * f, star=star)
def base(face, p, n):
    ao = shade(lambda x: face.h.whole(x), p, n, .045); nostril = np.exp(-(((np.abs(p[:, 2]) - .0125) / .0050) ** 2 + ((p[:, 1] + .0505) / .0030) ** 2)) * (p[:, 0] > .10); ao = ao * (1 - .80 * nostril)
    q = np.abs(p[:, 2]); ao = ao * (1 - .55 * np.exp(-((p[:, 1] + .0862) / .0016) ** 2) * smooth(.033, .026, q) * (p[:, 0] > .07)); g = np.random.default_rng(8)
    def freck(n_, seed, big):
        g = np.random.default_rng(seed); z = g.normal(0, .036, n_); y = -.030 + g.normal(0, .0135, n_) - .10 * np.maximum(0, np.abs(z) - .05); c = cast(face.f, np.stack([0 * z - .02, y, 0 * z], 1).astype(F), np.stack([np.sqrt(np.maximum(.0025, .012 - z * z)), 0 * z, z], 1).astype(F) / np.sqrt(np.maximum(.0025, .012 - z * z) + z * z)[:, None]); r = big * (.65 + .6 * g.random(n_)); o = np.zeros(len(p), F)
        for a, b in zip(c, r): d = length(p - a); o = np.maximum(o, 1 - smooth(b * .7, b * 1.25, d))
        return o * (np.abs(p[:, 1]) < .075)
    return ao, lips(p), freck(34, 5, .0013), freck(86, 6, .0015)
def atlas(face):
    """Eight 1024 x 512 pictures: which channel holds what is listed in SPOTS."""
    p, n = grid(face); ao, lip, few, many = base(face, p, n); b = beards(p); s = scalps(p); m = marks(p); cells = [(ao, lip, few), (many, b['stubble'], b['moustache']), (b['goatee'], b['chin'], b['strap']), (b['full'], s['solid'], s['buzz']), (s['fade'], s['waves'], s['rows']), (s['shadow'], m['brow_scar'], m['cheek_scar']), (m['eye_black'], m['war_paint'], m['strip']), (m['star'], b['mine'], 0 * ao)]
    A = np.zeros((HI * 4, W * 2, 3), np.uint8)
    for i, c in enumerate(cells): A[(i // 2) * HI:(i // 2 + 1) * HI, (i % 2) * W:(i % 2 + 1) * W] = np.stack([np.clip(x, 0, 1).reshape(HI, W) * 255 for x in c], -1)
    return A
SPOTS = dict(few=(0, 2), many=(1, 0), stubble=(1, 1), moustache=(1, 2), goatee=(2, 0), chin=(2, 1), strap=(2, 2), full=(3, 0), solid=(3, 1), buzz=(3, 2), fade=(4, 0), waves=(4, 1), rows=(4, 2), shadow=(5, 0), brow_scar=(5, 1), cheek_scar=(5, 2), eye_black=(6, 0), war_paint=(6, 1), strip=(6, 2), star=(7, 0), mine=(7, 1))
THICK = dict(moustache=.0032, goatee=.0052, chin=.0062, strap=.0036, full=.0080, mine=.0036)
