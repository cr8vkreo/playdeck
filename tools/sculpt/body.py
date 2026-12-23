"""The bodies: one anatomy with dials. All in the rest pose below, whose joints
match the ones the fight moves (games/ringside/model.gd)."""
from sdf import *

HIP = v(0, .839, 0); CHEST = v(0, 1.305, 0); HEAD = v(.07, 1.605, 0)
SHOULDER = v(0, 1.338, .225); ELBOW = v(-.035, 1.085, .43); HAND = v(.145, .835, .52)
THIGH = v(0, .839, .105); KNEE = v(.035, .455, .14); FOOT = v(0, .076, .16)

# muscle, waist, shoulder width, chest depth, belly, neck, leg, definition
BUILDS = {
    'lean':     dict(m=.86, waist=.90, wide=-.012, chest=.92, belly=0., neck=.92, leg=.89, cutup=1.0),
    'athletic': dict(m=1.0, waist=.98, wide=0., chest=1.0, belly=0., neck=1.0, leg=1.0, cutup=1.0),
    'powerful': dict(m=1.20, waist=1.08, wide=.020, chest=1.14, belly=0., neck=1.12, leg=1.10, cutup=.9),
    'heavy':    dict(m=1.27, waist=1.27, wide=.030, chest=1.20, belly=1., neck=1.20, leg=1.19, cutup=.5),
}
WOMEN = {
    'lean':     dict(m=.72, waist=.80, wide=-.026, chest=.84, belly=0., neck=.72, leg=.90, cutup=.5, woman=1.),
    'athletic': dict(m=.80, waist=.84, wide=-.02, chest=.88, belly=0., neck=.76, leg=.97, cutup=.65, woman=1.),
    'powerful': dict(m=.92, waist=.92, wide=-.008, chest=.95, belly=0., neck=.86, leg=1.06, cutup=.6, woman=1.),
    'heavy':    dict(m=.96, waist=1.08, wide=-.004, chest=1.0, belly=.6, neck=.92, leg=1.13, cutup=.3, woman=1.),
    # The round card crew: small, with a dancer's waist, hips and legs.
    'crew':     dict(m=.56, waist=.74, wide=-.036, chest=.84, belly=0., neck=.66, leg=1.02, cutup=.15, woman=1., hips=1.),
}

class Body:
    def __init__(s, m=1, waist=1, wide=0, chest=1, belly=0, neck=1, leg=1, cutup=1, woman=0, hips=0):
        s.__dict__.update(m=m, waist=waist, wide=wide, chest=chest, belly=belly, neck=neck, leg_=leg, cutup=cutup, woman=woman, hips=hips)
        s.sh = SHOULDER + v(0, 0, wide); s.el = ELBOW + v(0, 0, wide); s.ha = HAND + v(0, 0, wide)

    def toward(s, o, t):
        """The body a part t of the way from this one to another."""
        return Body(**{k: (1 - t) * getattr(s, a) + t * getattr(o, a) for k, a in (('m', 'm'), ('waist', 'waist'), ('wide', 'wide'), ('chest', 'chest'), ('belly', 'belly'), ('neck', 'neck'), ('leg', 'leg_'), ('cutup', 'cutup'), ('woman', 'woman'), ('hips', 'hips'))}) if t < 1 else o
    @staticmethod
    def half(p):
        q = p.copy(); q[:, 2] = np.abs(q[:, 2]); return q

    def torso(s, p):
        """Trunk and neck base, without the shoulders."""
        q = s.half(p); w = s.waist; c = s.chest; m = s.m; g = s.wide; girl = s.woman; k = s.cutup
        d = joins(.09, egg(p, (0, .86, 0), (.118 * w, .125, .148 * (w + .10 * girl))),
                  egg(p, (0, 1.03, 0), (.104 * w, .20, .132 * w)),
                  egg(p, (-.006, 1.215, 0), (.128 * c, .165, .172 * c)))
        d = join(d, egg(p, (-.012, 1.315, 0), (.100 * c, .092, .20 + g)), .07)
        if s.hips: d = join(d, egg(q, (-.030, .850, .078), (.104, .098, .088)), .055)
        # Lats run from under the arm to the waist: the V.
        d = join(d, egg(q, (-.034, 1.215, .132 * c + g * .5), (.070 * m, .150, .062 * m), turn(rx=17)), .06)
        # Shoulder blades and the two columns beside the spine.
        d = join(d, egg(q, (-.092 * c, 1.285, .098), (.040 * m, .074, .070)), .04)
        d = join(d, cone(q, (-.076 * w, .92, .038), (-.092 * c, 1.17, .046), .034, .032), .04)
        d = cut(d, cone(p, (-.136 * w, .90, 0), (-.158 * c, 1.36, 0), .012, .020), .035)
        if s.belly: d = join(d, egg(p, (.05, 1.0, 0), (.098 * w, .135, .128 * w)), .07)
        d = join(d, egg(q, (.010, 1.0, .098 * w), (.066, .085, .040)), .05)
        # Stomach: two long columns. Their rows are cut in by relief().
        if not s.belly: d = join(d, egg(q, (.070 * w, 1.065, .034), (.030, .135, .037)), .022)
        if s.belly:   # A big stomach: soft creases pressed into the surface instead of blocks.
            on = smooth(.02, .08, p[:, 0]) * smooth(.94, .98, p[:, 1]) * smooth(1.215, 1.17, p[:, 1])
            deep = np.exp(-(p[:, 2] / .010) ** 2)
            for y in (1.03, 1.105, 1.175): deep = np.maximum(deep, np.exp(-((p[:, 1] - y - .10 * q[:, 2] ** 1.5) / .010) ** 2) * smooth(.105, .070, q[:, 2]))
            d = d + .0030 * on * deep
        # Traps: a slope from the point of the shoulder that runs out low on the
        # side of the neck, well under the jaw, and a sheet down to the back.
        t = m ** .7
        d = join(d, cone(q, (-.036, 1.374, .158 + g * .6), (-.036, 1.424, .044), .034 * t, .031 * t), .045)
        d = join(d, cone(q, (-.040, 1.440, .022), (-.080 * c, 1.300, .050), .030, .034 * t), .045)
        # Collar bones, from the pit of the throat out to the shoulder.
        d = join(d, cone(q, (.050 * c, 1.370, .024), (.020, 1.383, .118 + g), .0085, .0045), .024)
        if girl:
            d = join(d, egg(q, (.066, 1.236, .070), (.070, .072, .074), turn(ry=-10)), .038)
            d = join(d, egg(p, (.058, 1.218, 0), (.057, .057, .080)), .03)
        else:
            chest = egg(q, (.066 * c, 1.268, .104 + g * .4), (.060 * m ** .7, .088 * m, .118 + g * .5), turn(rx=-6, ry=-20))
            chest = common(chest, .004 - q[:, 2], .016)      # the cleft in the middle
            chest = common(chest, 1.200 - .06 * q[:, 2] - p[:, 1], .022)   # and a flat lower edge
            d = join(d, chest, .018)
            d = join(d, egg(q, (.058 * c, 1.335, .10 + g * .5), (.044, .040, .09)), .05)
        return d

    def neck_(s, p):
        n = s.neck; q = s.half(p)
        # A column that leans forward to carry the head, a little deeper than wide.
        d = cone(p, (-.026, 1.36, 0), (.020, 1.530, 0), .071 * n, .060 * n)
        if s.hips: return d
        # The two muscles from behind the ear to the pit of the throat, and the windpipe between them.
        d = join(d, cone(q, (.052, 1.384, .012), (.006, 1.525, .046 * n), .011, .012), .024)
        return join(d, cone(p, (.040, 1.400, 0), (.066, 1.500, 0), .014, .016), .028)

    def arm(s, p):
        q = s.half(p); m = s.m; S, E, H = s.sh, s.el, s.ha; u = unit(E - S); L = float(np.linalg.norm(E - S))
        f = unit(H - E); fl = float(np.linalg.norm(H - E)); hinge = unit(np.cross(u, f))
        fro = unit(np.cross(hinge, u)); U = basis(u, fro)     # x to the biceps side
        d = cone(q, S, E, .056 * m, .040 * m)
        d = join(d, egg(q, S + u * .026 + v(-.004, .0, .010), (.090 * m, .106 * m ** .9, .080 * m), basis(u, fro)), .035)
        d = join(d, egg(q, S + u * .120 + v(0, .012, .024), (.058 * m, .100, .046 * m), U), .03)         # its point, down the arm
        d = join(d, egg(q, S + u * (L * .62) + fro * .032 * m, (.050 * m, .092, .056 * m), U), .016)       # biceps
        d = join(d, egg(q, S + u * (L * .55) - fro * .034 * m, (.050 * m, .116, .062 * m), U), .020)       # triceps
        d = join(d, egg(q, E - fro * .012, (.046 * m ** .5, .048, .050 * m ** .5), U), .035)
        V = basis(f, hinge)
        o = cone(q, E, H, .046 * m, .033 * m ** .5)
        o = join(o, egg(q, E + f * (fl * .27) - hinge * .026 * m, (.046 * m, .108, .050 * m), V), .035)
        o = join(o, egg(q, E + f * (fl * .30) + hinge * .024 * m, (.044 * m, .104, .048 * m), V), .035)
        return join(d, o, .03)

    def legs(s, p):
        q = s.half(p); l = s.leg_; H, K, A = THIGH, KNEE, FOOT; u = unit(K - H); f = unit(A - K)
        U = basis(u); V = basis(f); kl = float(np.linalg.norm(K - H)); al = float(np.linalg.norm(A - K))
        d = cone(q, H, K, .098 * l, .058 * l)
        d = join(d, egg(q, H + u * (kl * .50) + v(.026, 0, .010) * l, (.068 * l, .165, .070 * l), U), .03)
        d = join(d, egg(q, H + u * (kl * .80) + v(.020, 0, -.030) * l, (.034 * l, .058, .030 * l), U), .022)
        d = join(d, egg(q, H + u * (kl * .78) + v(.018, 0, .032) * l, (.032 * l, .066, .028 * l), U), .022)
        d = join(d, egg(q, H + u * (kl * .55) - v(.036, 0, 0) * l, (.050 * l, .155, .058 * l), U), .03)
        if s.hips: d = join(d, egg(q, H + u * (kl * .26) + v(.006, 0, .012), (.092, .150, .086), U), .05)
        o = cone(q, K, A, .055 * l, .042)
        o = join(o, egg(q, K + v(.030, .004, 0), (.026, .036, .031)), .022)
        o = join(o, egg(q, K + f * (al * .30) - v(.027, 0, -.013) * l, (.050 * l, .098, .043 * l), V), .02)
        o = join(o, egg(q, K + f * (al * .27) - v(.024, 0, .017) * l, (.047 * l, .090, .037 * l), V), .02)
        # The sock is one size: the calf ends above it.
        c = p[:, 1] - .360; w = np.hypot(q[:, 0] - A[0] + .013, q[:, 2] - A[2] + .008) - .0545 - .9 * np.maximum(0, c)
        o = np.where(c < .05, common(o, w, .012), o)
        return join(d, o, .03)

    # ---- what the relief picture adds: how each muscle parts from the next ------
    def arm_at(s, p):
        """Along the upper arm and the forearm (0 to 1 each) and the angle round
        them: 0 at the biceps, half pi outside, pi at the triceps."""
        q = s.half(p); u = unit(s.el - s.sh); f = unit(s.ha - s.el); hinge = unit(np.cross(u, f)); L, M = float(np.linalg.norm(s.el - s.sh)), float(np.linalg.norm(s.ha - s.el))
        if hinge[2] < 0: hinge = -hinge
        d = q - s.sh; e = q - s.el; fu, ff = np.cross(hinge, u), np.cross(hinge, f); fu = fu * np.sign(fu[0]); ff = ff * np.sign(fu @ ff)
        return d @ u / L, np.arctan2(d @ hinge, d @ fu), e @ f / M, np.arctan2(e @ hinge, e @ ff)

    def relief(s, p):
        """Height over the plain skin, in metres. The body has few triangles, so
        this is only ever seen as light and shadow."""
        q = s.half(p); x, y, z = p[:, 0], p[:, 1], q[:, 2]; k = s.cutup; w = s.waist; g = s.wide
        arm = s.arm(p); on = smooth(.012, .030, arm - s.torso(p)); front = smooth(-.01, .03, x) * on; back = smooth(.0, -.04, x) * on
        o = np.zeros(len(p), F)
        def cut_(pts, wide, deep, mask, ends=.012):
            """A groove along points given as (height, distance from the middle)."""
            best = np.full(len(p), 9., F)
            for (a, b), (c, d) in zip(pts, pts[1:]):
                n = max(1e-9, (c - a) ** 2 + (d - b) ** 2); t = np.clip(((y - a) * (c - a) + (z - b) * (d - b)) / n, 0, 1)
                best = np.minimum(best, np.hypot(y - a - t * (c - a), z - b - t * (d - b)))
            return -deep * np.exp(-(best / wide) ** 2) * mask
        def rise(cy, cz, ry, rz, high, mask): return high * np.exp(-((y - cy) / ry) ** 2 - ((z - cz) / rz) ** 2) * mask
        if not s.belly:
            col = .064 * w
            o += cut_([(1.205, 0), (.925, 0)], .0065, .0032, front)
            o += cut_([(1.178, col * .92), (1.10, col * 1.06), (1.02, col * 1.00), (.93, col * .62)], .0150, .0030, front)
            for a, deep in ((1.166, .0026), (1.106, .0031), (1.044, .0030), (.984, .0020)):
                o += cut_([(a - .004, .000), (a + .004, col * .45), (a - .003, col * .88)], .0066 + .0040 * smooth(.3, 1., z / col), deep, front * mix(1., .35, smooth(.35, .95, z / col)))
            for a in (1.136, 1.075, 1.014): o += rise(a, col * .46, .022, col * .42, .0032, front)
            # The arch of the ribs, the slips of muscle along it, and the flank.
            o += cut_([(1.196, .020), (1.160, .070), (1.105, .108), (1.060, .130)], .012, .0024, front)
            turned = np.arctan2(z, x + .02); slips = np.sin((y + .055 * (turned - .9)) * 2 * np.pi / .037)
            o += .0021 * slips * np.exp(-((turned - 1.06) / .27) ** 2) * smooth(1.045, 1.085, y) * smooth(1.215, 1.175, y) * on
            o += cut_([(1.000, .150 * w), (.955, .125 * w), (.900, .080 * w)], .011, .0040, smooth(-.03, .02, x) * on)
        o -= .0060 * np.exp(-(((y - .985) / .0085) ** 2 + (z / .0060) ** 2)) * front
        if not s.woman:
            # Chest: where it meets the shoulder, and its lower edge.
            o += cut_([(1.372, .118 + g * .5), (1.325, .168 + g * .8), (1.262, .196 + g)], .0105, .0034, smooth(-.01, .03, x))
            o += cut_([(1.385, 0), (1.205, 0)], .0060, .0020, front)
            o += cut_([(1.200, .012), (1.190, .070), (1.200, .125), (1.236, .176 + g), (1.262, .196 + g)], .0085, .0040, front) + rise(1.222, .090, .020, .060, .0022, front)
        # Collar bones stand clear of the hollows above and below them.
        o += .0022 * np.exp(-((y - 1.374 - .10 * z) / .0075) ** 2) * front * smooth(.018, .035, z) * smooth(.165, .12, z)
        # Back: columns along the spine, blades, the kite of the trapezius and the edge of the lats.
        o += cut_([(1.37, 0), (.93, 0)], .0090, .0034, back)
        o += cut_([(1.13, .062 * w), (1.02, .068 * w), (.93, .060 * w)], .012, .0032, back)
        o += cut_([(1.365, .070), (1.290, .066), (1.215, .078), (1.200, .105)], .0110, .0040, back)
        o += cut_([(1.212, .100), (1.236, .140), (1.258, .176 + g)], .0095, .0032, back) + cut_([(1.318, .085), (1.336, .135), (1.342, .180 + g)], .0100, .0032, back)
        o += rise(1.278, .122, .030, .034, .0032, back) + rise(1.085, .036, .070, .020, .0026, back)
        o += cut_([(1.255, .058), (1.180, .032), (1.110, .008)], .0095, .0028, back) + cut_([(1.165, .112), (1.080, .096), (1.000, .060)], .0110, .0030, back)
        o *= smooth(.905, .925, y)
        # Arms.
        t, a, r, b = s.arm_at(p); limb = smooth(.020, .006, arm); up = limb * smooth(1.04, .98, t); lo = limb * smooth(-.02, .05, r); da = lambda q0, c: np.arctan2(np.sin(q0 - c), np.cos(q0 - c))
        out = np.abs(da(a, np.pi / 2 + .10)); edge = .56 - .30 * out                        # the shoulder ends in a point outside
        o -= up * .0046 * np.exp(-((t - edge) / .042) ** 2) * smooth(1.75, 1.35, out) * smooth(.02, .12, t)
        for c in (.55, 2.15): o -= up * .0024 * np.exp(-(da(a, c) / .13) ** 2) * smooth(.46, .30, t) * smooth(-.12, .04, t)
        o -= up * .0046 * np.exp(-(da(a, 1.62) / .17) ** 2) * smooth(.48, .60, t) * smooth(1.0, .90, t)           # biceps from triceps, outside
        o -= up * .0050 * np.exp(-(da(a, -1.50) / .19) ** 2) * smooth(.18, .34, t) * smooth(1.0, .92, t)          # and inside
        o += up * .0030 * np.exp(-(da(a, .05) / .55) ** 2 - ((t - .66) / .16) ** 2)
        o -= up * .0034 * np.exp(-(da(a, 2.95) / .15) ** 2) * smooth(.40, .52, t) * smooth(.84, .72, t)           # the two heads of the triceps
        o -= up * .0036 * np.exp(-((t - .80 + .14 * np.abs(da(a, 2.95))) / .034) ** 2) * smooth(.95, .60, np.abs(da(a, 2.95)))
        for c, deep, bend in ((.75, .0030, .5), (1.75, .0034, .3), (2.45, .0026, .1), (-1.3, .0026, -.3), (-2.3, .0022, -.2)):
            o -= lo * deep * np.exp(-(da(b, c - bend * r) / .16) ** 2) * smooth(.10, .20, r) * smooth(.74, .50, r)
        o -= lo * .0022 * np.exp(-((r - .04) / .035) ** 2) * smooth(1.0, .5, np.abs(da(b, 0)))                     # the fold of the elbow
        if k > .85:   # Veins: over the biceps and down the forearm.
            vein = lambda along, round_, c, amp, hz, on_: on_ * .0011 * np.exp(-(da(round_, c + amp * np.sin(along * hz)) * .042 / .0021) ** 2)
            o += vein(t, a, .38, .12, 9., up * smooth(.44, .52, t)) + vein(r, b, .45, .22, 8., lo * smooth(.04, .1, r)) + vein(r, b, 1.25, .16, 11., lo * smooth(.22, .30, r)) + vein(r, b, -.55, .20, 9., lo * smooth(.12, .2, r))
        # Legs: the kneecap, the shin and the two heads of the calf.
        K, A = KNEE, FOOT; n = unit(A - K); e = q - K; h = e @ n; c = np.arctan2(e[:, 2] - h * n[2], e[:, 0] - h * n[0]); leg = smooth(.62, .58, y)
        ring_ = np.hypot(q[:, 1] - K[1] - .004, q[:, 2] - K[2]); o += leg * smooth(.0, .03, e[:, 0]) * (.0030 * np.exp(-(ring_ / .022) ** 2) - .0034 * np.exp(-((ring_ - .037) / .0085) ** 2))
        o -= leg * .0040 * np.exp(-(da(c, np.pi) / .16) ** 2) * smooth(.03, .06, h) * smooth(.19, .14, h)
        o -= leg * .0034 * np.exp(-((h - .185 + .030 * np.abs(np.sin(c))) / .011) ** 2) * smooth(1.5, 2.1, np.abs(c))
        for c0 in (.62, -.55, 1.55): o -= leg * .0026 * np.exp(-(da(c, c0) / .14) ** 2) * smooth(.03, .07, h) * smooth(.24, .17, h)
        return (o * k * (.72 if s.woman else 1.)).astype(F)

    def fine(s, p): return s.skin(p) - s.relief(p)

    def skin(s, p):
        d = join(s.torso(p), s.neck_(p), .035)
        d = join(d, s.arm(p), .026 + .030 * s.hips)
        return join(d, s.legs(p), .03)
