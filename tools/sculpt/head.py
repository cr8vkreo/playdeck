"""The head: a grid of rays from inside the skull, so every face has the same
vertices and shares its texture, beards, scalps and expressions."""
from sdf import *
from body import HEAD

# Dials for one face. Lengths in metres unless they are factors.
FACE = dict(wide=1., jaw=1., chin=1., long=1., nose=1., bridge=1., tip=1., hook=0., brow=1., cheek=1., lip=1., ear=1., eye=1., flat=0., crooked=0., full=0., woman=0., mouth=1., soft=0., hollow=0., lid=.92, arch=.72, low=0.)

class Head:
    def __init__(s, **dials): s.__dict__.update({**FACE, **dials})
    def skull(s, p):
        """p is measured from the head joint."""
        q = p.copy(); q[:, 2] = np.sqrt(q[:, 2] ** 2 + 1e-6); w = s.wide; g = s.woman; y = p[:, 1]
        long = s.long
        d = egg(p, (-.022, .052, 0), (.122, .106, .100 * w))                         # cranium
        d = join(d, egg(p, (.030, .030, 0), (.082, .090, .090 * w)), .04)               # forehead
        d = join(d, egg(p, (.024, -.035, 0), (.082, .092 * long, .084 * w)), .05)         # face
        jaw = cone(q, (-.014, -.068, .074 * w * s.jaw), (.066, -.128 * long, .030 * s.chin * s.jaw), .025, .024)
        d = join(d, jaw, .050)
        d = join(d, egg(p, (.074, -.122 * long, 0), (.034, .030, .041 * s.chin)), .028)      # chin
        if s.soft: d = join(d, egg(q, (.062, -.052, .040 * w), (.036, .040, .030)), .045)      # full, smooth cheeks
        if s.full: d = join(d, egg(q, (.045, -.075, .055 * w), (.040, .045, .034 * s.full)), .04)
        d = join(d, egg(q, (.066, -.026, .060 * w), (.030, .020, .030 * s.cheek)), .034)      # cheekbone
        if s.hollow: d = cut(d, egg(q, (.060, -.066, .092 * w), (.034, .030, .015 * s.hollow), turn(rx=8, ry=-24)), .034)   # lean cheeks under the bone
        # Eye sockets under a heavy brow.
        d = cut(d, egg(q, (.122, -.001, .043), (.026 - .006 * s.soft, .019, .031), turn(ry=-18)), .026)
        d = join(d, cone(q, (.103, .028, .014), (.080, .030, .072 * w), .0125 * s.brow, .010 * s.brow), .022)
        d = join(d, egg(p, (.074, .066, 0), (.036, .048, .066 * w)), .05)
        # Nose: bridge, tip, wings.
        n = s.nose; z = p[:, 2] - s.crooked * smooth(.02, -.03, y); nq = p.copy(); nq[:, 2] = z; aq = nq.copy(); aq[:, 2] = np.sqrt(z * z + 1e-6)
        b = s.bridge
        no = cone(nq, (.104, .018, 0), (.123 + .008 * s.hook, -.022, 0), .0105 * b, .0125 * b)
        no = join(no, egg(nq, (.1275 + .004 * s.tip, -.039 - .004 * s.hook, 0), (.0170 * s.tip, .0150 * s.tip, .0185 * n)), .012)
        no = join(no, egg(aq, (.115, -.043, .0195 * n), (.0150, .0120, .0110 * n)), .008)
        d = join(d, no, .016)
        # Mouth: a muzzle, two lips and the corner folds.
        l = s.lip; m = s.mouth
        d = join(d, egg(p, (.088, -.078, 0), (.030, .034, .040 * m)), .025)
        d = join(d, cone(q, (.1155, -.0790, 0), (.1000, -.0835, .029 * m), .0072 * l, .0030), .008)
        d = join(d, cone(q, (.1165, -.0805, .0065), (.1080, -.0825, .017 * m), .0048 * l, .0030), .005)   # the two peaks of the upper lip
        d = join(d, cone(q, (.1135, -.0945, 0), (.1000, -.0870, .027 * m), .0088 * l, .0030), .008)
        d = cut(d, egg(p, (.1225, -.0650, 0), (.0035, .0070, .0038)), .004)   # the groove above the lips
        d = cut(d, cone(q, (.1265, -.0862, 0), (.1065, -.0855, .031 * m), .0022, .0012), .006)
        d = cut(d, egg(p, (.121, -.110 * (1 + (long - 1) * .5), 0), (.011, .007, .020)), .012)
        return d
    def ears(s, p):
        q = p.copy(); q[:, 2] = np.abs(q[:, 2]); e = s.ear; c = v(-.016, -.020, .100 * s.wide); m = turn(ry=30, rz=8)
        d = egg(q, c, (.024 * e, .037 * e, .013), m)
        d = cut(d, egg(q, c + v(.007, .003, .012), (.0140 * e, .025 * e, .0100), m), .005)
        d = join(d, egg(q, c + v(-.003, 0, .004), (.008, .013, .006), m), .006)
        return d
    def whole(s, p): return join(s.skull(p), s.ears(p), .012)
