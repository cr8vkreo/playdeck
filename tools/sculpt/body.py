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
        # Stomach: three rows in two columns.
        depth = (.094 if not s.belly else .119) * w
        for y, r, x in () if s.belly else ((1.138, .036, .012), (1.066, .036, .007), (.994, .036, .001)):
            d = join(d, box(q, (depth + x - .012, y, .0375), (.026 * k, r - .001, .0365), .020 * k + .001), .010)
        if s.belly:   # A big stomach: soft creases pressed into the surface instead of blocks.
            on = smooth(.02, .08, p[:, 0]) * smooth(.94, .98, p[:, 1]) * smooth(1.215, 1.17, p[:, 1])
            deep = np.exp(-(p[:, 2] / .010) ** 2)
            for y in (1.03, 1.105, 1.175): deep = np.maximum(deep, np.exp(-((p[:, 1] - y - .10 * q[:, 2] ** 1.5) / .010) ** 2) * smooth(.105, .070, q[:, 2]))
            d = d + .0055 * on * deep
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
        d = cone(q, S, E, .062 * m, .050 * m)
        d = join(d, egg(q, S + u * .026 + v(-.004, .0, .010), (.090 * m, .106 * m ** .9, .080 * m), basis(u, fro)), .035)
        d = join(d, egg(q, S + u * .120 + v(0, .012, .024), (.058 * m, .100, .046 * m), U), .03)         # its point, down the arm
        d = join(d, egg(q, S + u * (L * .62) + fro * .032 * m, (.050 * m, .092, .056 * m), U), .016)       # biceps
        d = join(d, egg(q, S + u * (L * .55) - fro * .034 * m, (.050 * m, .116, .062 * m), U), .020)       # triceps
        d = join(d, egg(q, E - fro * .012, (.046 * m ** .5, .048, .050 * m ** .5), U), .035)
        V = basis(f, hinge)
        o = cone(q, E, H, .052 * m, .040 * m ** .5)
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
        return join(d, o, .03)

    def skin(s, p):
        d = join(s.torso(p), s.neck_(p), .035)
        d = join(d, s.arm(p), .026 + .030 * s.hips)
        return join(d, s.legs(p), .03)
