"""DYNAMO: plate, pistons and lamps on the same joints as everybody else.
Every piece belongs to one bone, so nothing bends that should not."""
from sdf import *
from body import *
import tidy
STEEL, JOINT, PAINT, LAMP, BRASS = range(5)
B = Body(**BUILDS['powerful'])
def along(a, b):
    """Points as seen along a limb: y from a to b, starting at a."""
    a, b = np.asarray(a, F), np.asarray(b, F); M = basis(unit(b - a)); return (lambda p: (p - a) @ M.T), float(np.linalg.norm(b - a))
def rod(p, c, r, h, e=.004):
    """An upright cylinder with a small bevel."""
    q = p - v(*c); d = np.maximum(np.hypot(q[:, 0], q[:, 2]) - r + e, np.abs(q[:, 1]) - h + e); return d - e
def barrel(p, c, r, h, e=.014, k=.35):
    """A bulging sleeve of plate."""
    q = p - v(*c); return np.maximum(np.hypot(q[:, 0], q[:, 2]) - r * (1 - k * (q[:, 1] / h) ** 4 * .3) + e, np.abs(q[:, 1]) - h + e) - e
def bolt(p, c, axis=0, r=.009):
    q = np.abs(p - v(*c)); o = [i for i in range(3) if i != axis]; return np.maximum(np.maximum(q[:, o[0]], .5 * q[:, o[0]] + .866 * q[:, o[1]]) - r, q[:, axis] - .006)
def groove(d, p, axis, at, w=.0022, deep=.0035): return np.maximum(d, -np.maximum(np.abs(p[:, axis] - at) - w, -(d + deep)))
def pieces():
    """name: (bone, points local to what, [(distance, colour)], triangles)."""
    P = {}; same = lambda p: p; m = lambda p: p * v(1, 1, 1)
    def head(p):
        q = p.copy(); q[:, 2] = np.abs(q[:, 2]); helm = np.maximum(join(egg(p, (-.012, .055, 0), (.140, .118, .122)), box(p, (-.004, .0, 0), (.118, .062, .104), .03), .02), -.052 - p[:, 1]); helm = np.maximum(helm, -box(p, (.135, .010, 0), (.045, .030, .088), .008)); helm = groove(helm, p, 1, .062)
        brow = np.maximum(np.maximum(egg(p, (-.012, .055, 0), (.149, .126, .130)), np.abs(p[:, 1] - .070) - .016), -egg(p, (-.012, .055, 0), (.132, .110, .114)))
        crest = np.maximum(np.maximum(np.abs(p[:, 2]) - .0125, egg(p, (-.022, .060, 0), (.142, .150, .1))), .115 - p[:, 1])
        jaw = np.maximum(join(box(p, (.045, -.092, 0), (.066, .042, .064), .022), box(p, (.0, -.085, 0), (.072, .040, .076), .02), .015), -np.minimum.reduce([box(p, (.112, -.094, (i - 2) * .0235), (.012, .026, .0058), .002) for i in range(5)]))
        inner = np.minimum(box(p, (.030, .008, 0), (.078, .042, .090), .01), rod(p, (-.010, -.115, 0), .062, .05)); eye = np.minimum(box(p, (.112, .010, 0), (.006, .0125, .070), .005), ball(p, (-.050, .222, -.128), .011))
        ear = np.minimum(np.maximum(np.hypot(p[:, 0] + .014, p[:, 1] - .005) - .042, np.abs(q[:, 2] - .108) - .020), np.maximum(np.hypot(p[:, 0] + .014, p[:, 1] - .005) - .024, np.abs(q[:, 2] - .115) - .024) ); ant = cone(p, (-.040, .02, -.126), (-.050, .215, -.128), .0055, .0032)
        return [(helm, STEEL), (jaw, STEEL), (brow, PAINT), (crest, PAINT), (inner, JOINT), (ear, JOINT), (ant, STEEL), (eye, LAMP), (np.minimum.reduce([bolt(p, (.080, -.110, s * .062), 2, .007) for s in (1, -1)]), BRASS)]
    P['head'] = ('head', HEAD, head, 1000)
    def chest(p):
        q = p.copy(); q[:, 2] = np.abs(q[:, 2]); tub = join(egg(p, (-.004, 1.235, 0), (.165, .175, .228)), box(p, (-.012, 1.30, 0), (.105, .070, .185), .05), .05); tub = np.maximum(tub, 1.095 - p[:, 1]); tub = groove(tub, p, 1, 1.125)
        pec = box((q - v(.118, 1.285, .098)) @ turn(ry=-24, rz=-8).T, (0, 0, 0), (.044, .064, .078), .020); pec = groove(pec, q, 1, 1.285)
        core = np.maximum(np.hypot(p[:, 1] - 1.172, p[:, 2]) - .050, np.abs(p[:, 0] - .150) - .030); core = np.maximum(core, -np.maximum(np.hypot(p[:, 1] - 1.172, p[:, 2]) - .036, .162 - p[:, 0])); lamp = np.maximum(np.hypot(p[:, 1] - 1.172, p[:, 2]) - .034, np.abs(p[:, 0] - .150) - .020)
        pack = np.maximum(box(q, (-.160, 1.255, .078), (.036, .105, .058), .02), -np.minimum.reduce([box(q, (-.200, 1.20 + i * .034, .078), (.012, .007, .042), .003) for i in range(4)])); collar = np.maximum(rod(p, (-.006, 1.440, 0), .098, .024, .01), -rod(p, (-.006, 1.47, 0), .072, .04)); bolts = np.minimum.reduce([bolt(q, (.158 - .1 * (z - .06), 1.285 + y, z), 0, .0075) for y in (-.044, .044) for z in (.048, .146)])
        return [(tub, STEEL), (pec, PAINT), (core, JOINT), (lamp, LAMP), (pack, STEEL), (collar, STEEL), (bolts, BRASS)]
    P['chest'] = ('body', v(0, 0, 0), chest, 1500)
    P['neck'] = ('neck', v(0, 0, 0), lambda p: [(np.minimum.reduce([rod(p, (.004 + .010 * i, 1.448 + i * .019, 0), .066 - .002 * (i % 2), .0085, .004) for i in range(4)] + [rod(p, (.015, 1.47, 0), .055, .06)]), JOINT)], 260)
    P['belly'] = ('waist', v(0, 0, 0), lambda p: [(np.minimum.reduce([rod(p, (0, .975 + i * .031, 0), .124 + .006 * i, .0125, .006) for i in range(5)]), JOINT), (np.minimum(cone(p, (.10, .95, .085), (.115, 1.13, .095), .014, .014), cone(p, (.10, .95, -.085), (.115, 1.13, -.095), .014, .014)), BRASS)], 520)
    P['seat'] = ('hip', v(0, 0, 0), lambda p: [(rod(p, (0, .925, 0), .128, .035, .01), JOINT)], 120)
    for s, k in ((1, '1'), (-1, '0')):
        f = v(1, 1, s); sh, el, ha = B.sh * f, B.el * f, B.ha * f; th, kn, ft = THIGH * f, KNEE * f, FOOT * f; L, l = along(el, sh); G, g = along(ha, el); T_, t = along(kn, th); S_, n = along(ft, kn)
        def cap(p, sh=sh, s=s):
            q = (p - sh - v(0, .012, s * .010)) @ turn(rx=s * 16).T; d = np.maximum(egg(q, (0, 0, 0), (.128, .118, .125)), -.030 - q[:, 1]); return [(np.maximum(d, -egg(q, (0, -.02, 0), (.108, .100, .105))), PAINT), (np.maximum(np.maximum(egg(q, (0, 0, 0), (.134, .124, .131)), np.abs(q[:, 1] + .022) - .010), -egg(q, (0, 0, 0), (.112, .104, .109))), STEEL), (ball(p, sh, .076), JOINT), (bolt((p - sh) * v(1, 1, s) + v(0, 0, 0), (0, .012, .137), 2, .011), BRASS)]
        P['cap' + k] = ('shoulder' + k, v(0, 0, 0), cap, 420)
        P['arm' + k] = ('arm' + k, v(0, 0, 0), lambda p, L=L, l=l: [(groove(barrel(L(p), (0, l * .47, 0), .083, .088), L(p), 1, l * .47), STEEL), (rod(L(p), (0, l * .5, 0), .046, l * .5), JOINT)], 300)
        P['elbow' + k] = ('elbow' + k, v(0, 0, 0), lambda p, el=el: [(ball(p, el, .064), JOINT)], 120)
        P['fore' + k] = ('fore' + k, v(0, 0, 0), lambda p, G=G, g=g: [(barrel(G(p), (0, g * .50, 0), .088, .100, .016), STEEL), (np.maximum(np.maximum(barrel(G(p), (0, g * .50, 0), .093, .104, .016), np.abs(G(p)[:, 1] - g * .33) - .014), -barrel(G(p), (0, g * .5, 0), .08, .11)), PAINT), (rod(G(p), (0, g * .5, 0), .044, g * .5), JOINT), (np.minimum(rod(G(p), (.055, g * .84, 0), .011, .06), rod(G(p), (-.055, g * .84, 0), .011, .06)), BRASS)], 460)
        P['thigh' + k] = ('leg' + k, v(0, 0, 0), lambda p, T_=T_, t=t: [(barrel(T_(p), (0, t * .30, 0), .094, .070), STEEL), (rod(T_(p), (0, t * .42, 0), .062, t * .40), JOINT)], 260)
        P['knee' + k] = ('knee' + k, v(0, 0, 0), lambda p, kn=kn: [(ball(p, kn, .071), JOINT), (np.maximum(egg(p, kn + v(.022, .004, 0), (.082, .088, .066)), kn[0] + .034 - p[:, 0]), PAINT)], 260)
        P['shin' + k] = ('shin' + k, v(0, 0, 0), lambda p, S_=S_, n=n: [(barrel(S_(p), (0, n * .56, 0), .086, .105, .016), STEEL), (np.maximum(barrel(S_(p), (0, n * .56, 0), .097, .082, .012), .058 - S_(p)[:, 0]), PAINT), (rod(S_(p), (0, n * .5, 0), .046, n * .5), JOINT), (rod(S_(p), (-.052, n * .16, 0), .012, .07), BRASS)], 420)
        def boot(p, ft=ft):
            q = p - ft; d = np.maximum(join(box(q, (.072, -.022, 0), (.118, .034, .066), .028), egg(q, (.0, .010, 0), (.082, .072, .062)), .03), -.052 - q[:, 1]); return [(groove(d, q, 0, .105), STEEL), (np.maximum(box(q, (.060, -.060, 0), (.142, .0155, .074), .006), -1 * np.ones(len(q))), JOINT), (np.maximum(np.maximum(d - .005, .118 - q[:, 0]), -.030 - q[:, 1]), PAINT)]
        P['boot' + k] = ('boot' + k, v(0, 0, 0), boot, 420)
    return P
def fist():
    """Steel knuckles for the street, in the space of kit.fist."""
    def f(p): return [(box(p, (0, -.01, 0), (.046, .052, .056), .02), STEEL), (np.minimum.reduce([box(p, (.030, .030, (i - 1.5) * .029), (.030, .026, .0128), .007) for i in range(4)]), STEEL), (box(p, (-.004, -.066, 0), (.052, .014, .060), .006), PAINT), (rod(p, (-.012, -.115, 0), .040, .04), JOINT), (cone(p, (.02, -.03, .058), (.050, .012, .040), .018, .014), STEEL)]
    return f
def mesh(f, o, goal, lo, hi, step=.004):
    """(points, normals, triangles, colour code, openness), hard edges kept."""
    whole = lambda p: np.min(np.stack([d for d, _ in f(p)]), 0); p, t = shell(whole, lo, hi, step); p, t = tidy.thin(p, t, goal); p = settle(whole, p, 2, .003); c = p[t].mean(1); D = np.stack([d for d, _ in f(c)]); code = np.array([k for _, k in f(c[:1])])[D.argmin(0)]
    # Split where the colour or the direction changes sharply, so plates have edges.
    a, b, d = p[t[:, 0]], p[t[:, 1]], p[t[:, 2]]; n = np.cross(d - a, b - a); g = slope(whole, p, .0012); area = length(n); n /= np.maximum(area, 1e-12)[:, None]; P = p[t].reshape(-1, 3); near = np.repeat(n, 3, 0); N = np.zeros_like(P); idx = t.reshape(-1); order = {}
    for i, k in enumerate(idx): order.setdefault(int(k), []).append(i)
    w = np.repeat(area, 3)
    for v_ in order.values():
        v_ = np.array(v_); M = near[v_]; keep = (M @ M.T > .72) * w[v_][None]; s = keep @ M; N[v_] = s / np.maximum(length(s), 1e-9)[:, None]
    C = np.repeat(code, 3); key = np.concatenate([np.round(P * 8192), np.round(N * 32), C[:, None]], 1).astype(np.int64); _, first, inv = np.unique(key, axis=0, return_index=True, return_inverse=True); P, N, C = P[first], N[first], C[first]; from paint import shade
    return P - o * 0, N, inv.reshape(-1, 3).astype(np.int32), C, shade(whole, P + N * .001, N, .05)
def make(job):
    name = job
    if name == 'fist': return name, 'fist', mesh(fist(), v(0, 0, 0), 420, (-.09, -.17, -.09), (.09, .08, .09), .0032)
    bone, o, f, goal = pieces()[name]; g = (lambda p: f(p - o)) if name == 'head' else f
    spots = {'head': HEAD, 'chest': v(0, 1.27, 0), 'neck': v(.01, 1.47, 0), 'belly': v(0, 1.04, 0), 'seat': v(0, .925, 0)}; s = 1 if name[-1] == '1' else -1; f3 = v(1, 1, s)
    spots.update({k + e: q for e in '10' for k, q in (('cap', B.sh * f3), ('arm', (B.sh + B.el) / 2 * f3), ('elbow', B.el * f3), ('fore', (B.el + B.ha) / 2 * f3), ('thigh', (THIGH + KNEE) / 2 * f3), ('knee', KNEE * f3), ('shin', (KNEE + FOOT) / 2 * f3), ('boot', (FOOT + v(.05, 0, 0)) * f3))})
    c = spots[name]; r = {'head': .26, 'chest': .30, 'thigh': .28, 'shin': .28, 'arm': .22, 'fore': .24}.get(name.rstrip('01'), .21); return name, bone, mesh(g, o, goal, c - r, c + r, .0042)
NAMES = ['head', 'chest', 'neck', 'belly', 'seat'] + [k + s for s in '10' for k in ('cap', 'arm', 'elbow', 'fore', 'thigh', 'knee', 'shin', 'boot')] + ['fist']
