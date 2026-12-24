# Makes the figures and weapons of Vigil out of the mannequin the moves were
# made on (body.json, see motion.gd). Nothing here is copied from anywhere.
#   python smith.py body.json OUT_DIR
import sys
import numpy as np
import bpy
from metal import *
B = Body(sys.argv[1]); OUT = sys.argv[2]; PI = np.pi
IRON, STEELC, BLACK, BRASS, NAVY, RAG, HIDE, MAILC, BONEC = '7d8188', 'a4aab2', '2c2e34', 'b88d46', '4c5262', '716a55', '5c4430', '666b72', 'c4b898'

def under(keep=.42):
    """The body itself, lighter, as what is worn beneath."""
    me = bpy.data.meshes.new('b'); me.from_pydata(B.v.tolist(), [], B.f.tolist()); o = bpy.data.objects.new('b', me); bpy.context.collection.objects.link(o); bpy.context.view_layer.objects.active = o
    w = o.modifiers.new('w', 'WELD'); w.merge_threshold = .0004; d = o.modifiers.new('d', 'DECIMATE'); d.ratio = keep; e = o.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh(); e.calc_loop_triangles()
    P = np.array([v.co[:] for v in e.vertices]); F = np.array([t.vertices[:] for t in e.loop_triangles]); k, i = B.tree.query(P, 3); g = 1 / (k + 1e-4); W = (B.w[i] * (g / g.sum(1, keepdims=True))[..., None]).sum(1); bpy.data.objects.remove(o)
    n = np.zeros_like(P); m = np.cross(P[F[:, 1]] - P[F[:, 0]], P[F[:, 2]] - P[F[:, 0]])
    for j in range(3): np.add.at(n, F[:, j], m)
    return P, F, W, unit(n)
U = under()
SHAPE = B and Work(B).torso()
ARM = {s: (Work(B).limb(f'upperarm_{s}', f'lowerarm_{s}', (0, 1, 0)), Work(B).limb(f'lowerarm_{s}', f'hand_{s}', (0, 1, 0))) for s in 'lr'}
LEG = {s: (Work(B).limb(f'thigh_{s}', f'calf_{s}', (0, 0, -1)), Work(B).limb(f'calf_{s}', f'foot_{s}', (0, 0, -1))) for s in 'lr'}
SIDE = {'l': -1, 'r': 1}
# On an arm that points out sideways, up is angle 0; the outside when it hangs. s turns "back" the same way on both.
def bodywear(m, top, legs, hands, kind=CLOTH, hide_head=True, puff=.006, lkind=None, feet=HIDE, tuck=.022):
    P, F, W, N = U; P = P.copy(); g = ss(.96, 1.02, P[:, 1]) * ss(1.45, 1.40, P[:, 1]) * ss(.20, .165, np.abs(P[:, 0])) * tuck; P -= N * g[:, None]; h = W[:, B.i('Head')][:, None]; P = P + (V(0, 1.625, -.015) + (P - V(0, 1.625, -.015)) * .80 - P) * h; main = W.argmax(1); H = [B.i('hand_l'), B.i('hand_r')]; L = [B.i(n) for n in ('thigh_l', 'calf_l', 'thigh_r', 'calf_r')]; T = [B.i(n) for n in ('foot_l', 'ball_l', 'foot_r', 'ball_r')]; Hd = B.i('Head')
    f = main[F]
    for who, col, k, r, o in ((np.isin(f, H).all(1), hands, LEATHER, .7, .003), (np.isin(f, T).all(1), feet, LEATHER, .65, .006), ((f == Hd).all(1), '08080a', CLOTH, 1, -.004), (None, None, None, None, None)):
        if who is None: break
        if hide_head and col == '08080a' or col != '08080a': m.add(P + N * o, F[who], W, col, k, r)
    done = np.isin(f, H).all(1) | np.isin(f, T).all(1) | (f == Hd).all(1); leg = np.isin(f, L).all(1) & ~done
    m.add(P + N * puff, F[leg], W, legs, kind if lkind is None else lkind, .9); m.add(P + N * puff, F[~done & ~leg], W, top, kind, .9)
def arms(m, s, col, rough=.4, kind=STEEL, upper=True, lower=True, elbow=True, trim=None, off=.012):
    u, l = ARM[s]; lo, up = f'lowerarm_{s}', f'upperarm_{s}'
    if lower:
        m.sheath(l, (.24, .90), (0, 2 * PI), lo, col, kind, rough, off=off, full=True, n=18, m=7, shape=lambda T, Z: .010 * (1 - T) + .013 * ss(.75, 1, T))
        if trim: m.sheath(l, (.80, .90), (0, 2 * PI), lo, trim, STEEL, .35, off=off + .014, full=True, n=18, m=2, rim=.003)
    if elbow: m.sheath(l, (-.10, .20), (-1.7, 1.7), {lo: .55, up: .45}, col, kind, rough, off=off + .010, n=16, m=6, shape=lambda T, Z: .020 * np.exp(-((T - .5) / .22) ** 2 - (Z / .35) ** 2) - .004)
    if upper: m.sheath(u, (.42, .88), (0, 2 * PI), up, col, kind, rough, off=off - .002, full=True, n=16, m=5)
def shoulder(m, s, col, rough=.4, lames=3, big=1.0, trim=None, kind=STEEL, spike=0):
    u = ARM[s][0]; up, cl, ch = f'upperarm_{s}', f'clavicle_{s}', 'spine_03'; c = B.at[up]; sd = SIDE[s]
    for i in range(lames):
        t0 = .02 + i * .12 * big; w = {up: .45 + .2 * i, cl: .55 - .2 * i} if i < 2 else {up: .9, cl: .1}
        m.sheath(u, (t0, t0 + .17 * big), (-1.95, 1.95), w, col, kind, rough, off=.030 * big - i * .007 + .006, n=22, m=4, rim=.004, shape=lambda T, Z: .012 * big * np.sin(T * PI) - .012 * np.abs(Z) ** 3)
    # The cap over the joint.
    a = np.linspace(-1.75, 1.75, 20); b = np.linspace(.06, 1.35, 9); A, E = np.meshgrid(a, b, indexing='xy'); r = (.098 * big + .010) * (1 + .05 * np.cos(A)); x = sd; dirs = np.stack([x * (np.cos(E) * -1.0 + .0) * .95, np.sin(E) * np.cos(A), np.sin(E) * np.sin(A) * .92], -1)
    P = c + V(sd * .055 * big, -.004, 0) + dirs * r[..., None]; m.grid(P, {cl: .6, up: .4}, col, kind, rough, away=dirs, lip=.010, into=-dirs)
    if trim: m.tube(P[-1] + dirs[-1] * .003, .006, {cl: .6, up: .4}, trim, STEEL, .35, n=6)
    for k in range(spike): q = P[4, 5 + k * 5]; d = dirs[4, 5 + k * 5]; m.lathe([[.018, 0], [.012, .04], [.0, .11]], q, d, {cl: .6, up: .4}, trim or col, STEEL, .35, n=8)
def legs(m, s, col, rough=.4, kind=STEEL, thigh=True, shin=True, knee=True, boot=True, trim=None, off=.011):
    t, c = LEG[s]; th, ca, fo = f'thigh_{s}', f'calf_{s}', f'foot_{s}'
    if thigh: m.sheath(t, (.18, .84), (-2.0, 2.0), th, col, kind, rough, off=off, n=20, m=7, shape=lambda T, Z: .006 * np.exp(-(Z / .12) ** 2))
    if knee:
        m.sheath(c, (-.13, .14), (-1.6, 1.6), {th: .5, ca: .5}, col, kind, rough, off=off + .010, n=18, m=7, shape=lambda T, Z: .022 * np.exp(-((T - .5) / .24) ** 2 - (Z / .32) ** 2))
        if trim: m.ball(c['A'] + c['r'] * (c['f'](np.array([0.]), np.array([0.]))[0] + off + .034), (.014, .014, .008), {th: .5, ca: .5}, trim, STEEL, .35, n=8)
    if shin: m.sheath(c, (.13, .93), (0, 2 * PI), ca, col, kind, rough, off=off, full=True, n=20, m=8, shape=lambda T, Z: .010 * np.exp(-((np.abs(Z) - 1) / .09) ** 2) + .012 * ss(.85, 1, T))
    if boot:
        A = B.at[fo]; Z = B.at[f'ball_{s}']
        for i in range(4):
            g = i / 3; z = A[2] - .035 - g * .155; h = .098 - g * .046; w = .050 + .008 * np.sin(g * 2.4); a = np.linspace(0, PI, 12); rows = [np.stack([A[0] + np.cos(a) * w * k, .012 + np.sin(a) * h * k, np.full(12, z + dz)], -1) for dz, k in ((.032, 1.02), (.026, 1.10), (-.010, 1.07), (-.034, 1.0))]
            P = np.array(rows); m.grid(P, {fo: .9, f'ball_{s}': .1} if i < 2 else {f'ball_{s}': .7, fo: .3}, col, kind, rough, away=P - V(A[0], .0, z))
def chest(m, col, rough=.4, trim=None, kind=STEEL, keel=.022, y=(1.02, 1.425), back=True, off=.016, power=2.3):
    # Front and back meet at the sides under straps.
    bulge = lambda T, Z: keel * np.exp(-(Z / .16) ** 2) * np.sin(np.clip(T, 0, 1) * PI) ** .7 + .020 * np.sin(np.clip(T * 1.05, 0, 1) * PI) * (1 - Z ** 2) - .012 * ss(.75, 1, T) - .02 * ss(.7, 1, T) * ss(.4, 1, np.abs(Z))
    m.trunk(SHAPE, y, (-1.5, 1.5), col, kind, rough, off=off, shape=bulge, full=False, n=30, m=11, power=power)
    if back: m.trunk(SHAPE, y, (PI - 1.5, PI + 1.5), col, kind, rough, off=off, shape=lambda T, Z: .010 * np.sin(T * PI) * (1 - Z ** 2) - .02 * ss(.7, 1, T) * ss(.4, 1, np.abs(Z)), full=False, n=24, m=8, power=power)
    for sd in (-1, 1):
        for h in (1.10, 1.22): a = np.linspace(1.36, 1.78, 6) * sd; P = SHAPE(np.full(6, h), a) + np.stack([np.sin(a), 0 * a, -np.cos(a)], -1) * (off + .008); m.tube(P, .011, m.spine(P), HIDE, LEATHER, .6, n=6)
        p = [V(sd * .125, 1.395, -.120), V(sd * .130, 1.465, -.075), V(sd * .125, 1.492, .02), V(sd * .120, 1.44, .10)]; t = np.linspace(0, 3, 12); q = np.array([np.interp(t, range(4), [c[k] for c in p]) for k in range(3)]).T
        for dx in (-.011, 0, .011): m.tube(q + V(dx, 0, 0), .010, 'spine_03', HIDE, LEATHER, .6, n=6)
    if trim: a = np.linspace(-1.42, 1.42, 26); Q = SHAPE(np.full(26, y[1] - .012), a, power) + np.stack([np.sin(a), 0 * a, -np.cos(a)], -1) * (off + .004); Q[:, 1] -= .0; m.tube(Q, .007, m.spine(Q), trim, STEEL, .35, n=6)
def faulds(m, col, rough=.4, rows=3, y=1.045, drop=.050, kind=STEEL, trim=None, arc=None, flare=.014):
    for i in range(rows):
        y0 = y - i * drop * .82; m.trunk(SHAPE, (y0, y0 - drop), arc or (0, 2 * PI), col, kind, rough, off=.022 + i * flare, full=arc is None, n=32, m=3, rim=.004, shape=lambda T, Z: .010 * T, w=(lambda i: lambda P: m.weights({'pelvis': 1 - i * .12, 'spine_01': 0} if i else {'pelvis': .5, 'spine_01': .5}, P[..., 0].size).reshape(P.shape[:-1] + (-1,)))(i))
        if trim: a = np.linspace(0, 2 * PI, 32, endpoint=False) if arc is None else np.linspace(*arc, 32); Q = SHAPE(np.full(32, max(.9, y0 - drop)), a) + np.stack([np.sin(a), 0 * a, -np.cos(a)], -1) * (.036 + i * flare); Q[:, 1] = y0 - drop; m.tube(Q, .005, {'pelvis': 1}, trim, STEEL, .35, n=5, closed=arc is None)
def tasset(m, s, col, rough=.4, kind=STEEL, n=3, trim=None):
    L = LEG[s][0]; th = f'thigh_{s}'; out = SIDE[s] * -.55
    for i in range(n): m.sheath(L, (-.06 + i * .13, .11 + i * .13), (out - .85, out + .85), {th: .55 + .15 * i, 'pelvis': .45 - .15 * i}, col, kind, rough, off=.040 - i * .003, n=14, m=3, rim=.004, shape=lambda T, Z: .006 * np.sin(T * PI))
def belt(m, col=HIDE, y=1.015, buckle=BRASS, pouch=True, off=.030):
    a = np.linspace(0, 2 * PI, 32, endpoint=False); D = np.stack([np.sin(a), 0 * a, -np.cos(a)], -1); P = np.stack([SHAPE(np.full(32, y + h), a) + D * o for h, o in ((-.024, off - .006), (-.020, off), (.020, off), (.024, off - .006))]); m.grid(P, {'pelvis': .7, 'spine_01': .3}, col, LEATHER, .55, around=True, away=D[None])
    q = SHAPE(np.array([y]), np.array([0.]))[0] + V(0, 0, -off - .006); m.box(q, (.062, .056, .010), {'pelvis': .7, 'spine_01': .3}, buckle, STEEL, .3); m.box(q + V(0, 0, -.004), (.036, .030, .010), {'pelvis': .7, 'spine_01': .3}, col, LEATHER, .6)
    if pouch:
        for x in (.8, -2.3): p = SHAPE(np.array([y - .05]), np.array([x]))[0] + V(np.sin(x), 0, -np.cos(x)) * (off + .02); c, s_ = np.cos(x), np.sin(x); m.box(p, (.085, .095, .045), 'pelvis', '5a4330', LEATHER, .7, turn=[[c, 0, -s_], [0, 1, 0], [s_, 0, c]], bevel=.3)
HEAD = V(0, 1.665, -.022)
def shellhead(m, prof, col, kind, rough=.4, open_=None, n=32, squash=(1.12, 1.0), at=None, rows=None, lip=.010, w='Head'):
    """A shell round the head. prof: height, radius. open_(height, angle) -> where there is none (cut into its own faces)."""
    prof = np.array(prof, float); h = np.linspace(prof[0, 0], prof[-1, 0], rows or 22); r = np.interp(h, prof[:, 0], prof[:, 1]); 
    r = np.convolve(np.pad(r, 1, 'edge'), [.25, .5, .25], 'valid'); r[-1] = prof[-1, 1]
    a = np.linspace(0, 2 * PI, n, endpoint=False); at = HEAD if at is None else at; A, H = np.meshgrid(a, h); R = r[:, None] * np.ones_like(A); D = np.stack([np.sin(A) * squash[1], 0 * A, -np.cos(A) * squash[0]], -1); P = at + D * R[..., None]; P[..., 1] += H; i = np.arange(P[..., 0].size).reshape(A.shape); j = np.roll(i, -1, 1)
    F = np.stack([np.stack([i[:-1], j[:-1], j[1:]], -1), np.stack([i[:-1], j[1:], i[1:]], -1)], 2); 
    if open_ is not None:
        am = np.angle(np.exp(1j * (A[:-1] + PI / n))); hm = (H[:-1] + H[1:]) / 2; F = F[~open_(hm, am)]
    m.add(P, F.reshape(-1, 3), w, col, kind, rough, away=D + V(0, 1, 0) * (H[..., None] > .06)); return lambda hh, aa, o=0.0: at + np.stack([np.sin(aa) * squash[1] * (np.interp(hh, h, r) + o), hh * np.ones_like(aa), -np.cos(aa) * squash[0] * (np.interp(hh, h, r) + o)], -1)
def eyes(m, col, gap=.031, y=.012, z=-.100, r=(.013, .006, .006)):
    for sd in (-1, 1): m.ball(HEAD + V(sd * gap, y, z), r, 'Head', col, GLOW, 0, n=8)
def hood(m, col, off=.018, rag=0.0, seed=1, deep=.045):
    g = np.random.default_rng(seed); a = np.linspace(-2.35, 2.35, 34) + PI; h = np.linspace(-.20, .165, 18); A, H = np.meshgrid(a, h); r = np.interp(H, [-.20, -.13, -.06, .02, .09, .135, .16, .165], [.150, .112, .110, .114, .100, .070, .034, 0]) + off * ss(.165, .12, H)
    f = np.abs(np.angle(np.exp(1j * (A - PI)))) / 2.35; P = np.stack([np.sin(A) * r, H, -np.cos(A) * r * 1.16], -1); P[..., 2] += -deep * ss(.72, 1, f) * ss(-.2, 0, H) + .012 + .03 * ss(.05, .16, H) * 0; P[..., 1] += .012 * ss(.6, 1, f) * ss(.05, .15, H) + .006 * np.sin(A * 7 + H * 20); P[..., 0] *= 1 + .06 * np.sin(H * 30 + A * 3) * .5
    D = np.stack([np.sin(A), 0 * A + .3, -np.cos(A)], -1); W = m.weights('Head', A.size).reshape(A.shape + (-1,)); k = ss(-.08, -.17, H); W = W * (1 - k[..., None]); W[..., B.i('spine_03')] = k * .7; W[..., B.i('neck_01')] = k * .3; m.grid(P + HEAD, W, col, CLOTH, .95, away=D, lip=.012, into=-D)
    # What lies on the shoulders.
    a = np.linspace(0, 2 * PI, 40, endpoint=False); t = np.linspace(0, 1, 7); A, T = np.meshgrid(a, t); rx = .085 + .185 * T ** .9 + off * .5; rz = .085 + .085 * T ** .9; y = 1.548 - .012 * T - .125 * T ** 2 - (rag * (g.uniform(-1, 1, 40)[None] * .5 + np.sin(A * 4)) * T ** 3) + .006 * np.sin(A * 9) * T; P = np.stack([np.sin(A) * rx, y, -np.cos(A) * rz + .012], -1)
    W = np.zeros(A.shape + (len(B.names),)); ot = ss(.12, .24, np.abs(P[..., 0])) * .55; W[..., B.i('clavicle_l')] = ot * (P[..., 0] < 0); W[..., B.i('clavicle_r')] = ot * (P[..., 0] > 0); W[..., B.i('neck_01')] = .5 * (1 - T) ** 2; W[..., B.i('spine_03')] = np.clip(1 - W.sum(-1), 0, 1); m.grid(P, W, col, CLOTH, .95, around=True, away=np.stack([np.sin(A) * .4, 0 * A + 1, -np.cos(A) * .4], -1))
def lantern(m, at, w, s=1.0, col=BRASS, glow='ffb35a'):
    at = V(*at); m.lathe([[0, .0], [.030, .0], [.032, .008], [.026, .014]], at, (0, 1, 0), w, col, STEEL, .35, n=8); m.lathe([[.020 * s, .014], [.022 * s, .040], [.018 * s, .070]], at, (0, 1, 0), w, glow, GLOW, 0, n=8)
    for i in range(6): a = i * PI / 3; p = at + V(np.sin(a) * .027, 0, np.cos(a) * .027); m.tube([p + V(0, .012, 0), p + V(0, .076, 0)], .0028, w, col, STEEL, .35, n=5)
    m.lathe([[.032, .072], [.034, .080], [.020, .096], [.008, .104], [.006, .112]], at, (0, 1, 0), w, col, STEEL, .35, n=8); t = np.linspace(0, PI, 8); m.tube(at + np.stack([np.cos(t) * .016, .112 + np.sin(t) * .022, 0 * t], -1), .0025, w, col, STEEL, .35, n=5)
def visor(h, a, y=.018, high=.013, wide=1.05): return (np.abs(h - y) < high) & (np.abs(a) < wide)

# ---- who they are
def keeper():
    """You: the last one to carry a lamp."""
    m = Work(B); bodywear(m, MAILC, '33363c', '3a2c20', kind=MAIL, lkind=CLOTH)
    chest(m, STEELC, .36, trim=BRASS); faulds(m, STEELC, .38, rows=2); belt(m)
    m.skirt(SHAPE, 1.00, .60, .075, NAVY, CLOTH, off=.030, n=40, m=8, folds=.010, rag=.02, seed=3)
    for s in 'lr': arms(m, s, STEELC, .36, trim=BRASS); legs(m, s, STEELC, .36, trim=BRASS)
    shoulder(m, 'r', STEELC, .34, lames=3, big=1.05, trim=BRASS); shoulder(m, 'l', STEELC, .36, lames=2, big=.92, trim=BRASS)
    hood(m, NAVY, off=.026, rag=.02)
    f = shellhead(m, [(-.150, .092), (-.10, .100), (-.03, .106), (.04, .105), (.09, .086), (.125, .050), (.140, .0)], STEELC, STEEL, .32, open_=lambda h, a: visor(h, a, .016, .010, .95), squash=(1.16, 1.0), rows=30, n=40)
    a = np.linspace(-1.0, 1.0, 16); m.tube(f(.030, a, .004), .0045, 'Head', BRASS, STEEL, .3, n=6); m.tube(f(.001, a, .004), .0045, 'Head', BRASS, STEEL, .3, n=6); h = np.linspace(-.145, .0, 8); m.tube(f(h, 0 * h, .003), .005, 'Head', BRASS, STEEL, .3, n=6); h = np.linspace(.03, .138, 8); m.tube(f(h, 0 * h, .004), .006, 'Head', BRASS, STEEL, .3, n=6)
    for sd in (-1, 1):
        for i in range(5): p = f(-.045 - (i % 3) * .022, np.array([sd * (.35 + (i // 2) * .16)]), .001)[0]; m.ball(p, (.0045, .0045, .0045), 'Head', '0a0a0c', LEATHER, 1, n=6)
    # The lamp at the hip.
    p = V(-.215, .875, -.065); m.tube([p + V(.02, .15, .0), p + V(.01, .13, 0)], .006, 'pelvis', BRASS, STEEL, .35, n=6); lantern(m, p, {'pelvis': .75, 'thigh_l': .25}, 1.25)
    return m
def husk():
    """What the sea gave back of the townsfolk."""
    m = Work(B); bodywear(m, '6b6a5c', '46443a', '6f7468', puff=.004, feet='55584e')
    m.trunk(SHAPE, (1.40, .98), (0, 2 * PI), RAG, CLOTH, .95, off=.014, rim=0, m=10, n=36, shape=lambda T, Z: .006 * np.sin(Z * 21 + T * 5) + .01 * T); m.skirt(SHAPE, 1.0, .56, .075, RAG, CLOTH, off=.020, rag=.10, seed=8, folds=.016)
    a = np.linspace(0, 2 * PI, 30, endpoint=False); D = np.stack([np.sin(a), 0 * a, -np.cos(a)], -1)
    for h in (1.0, 1.018): m.tube(SHAPE(np.full(30, h), a) + D * .030, .009, {'pelvis': .7, 'spine_01': .3}, '8a7a55', CLOTH, .9, n=6, closed=True)
    hood(m, '3f4238', off=.014, rag=.06, seed=5, deep=.06)
    for s in 'lr':
        l = ARM[s][1]
        for i in range(6): t = np.linspace(0, 2 * PI, 14, endpoint=False); q = .22 + i * .11 + .025 * np.sin(t + i); R = l['f'](q, t) + .007; P = l['A'] + (q * l['L'])[:, None] * l['y'] + (np.cos(t)[:, None] * l['r'] + np.sin(t)[:, None] * l['x']) * R[:, None]; m.tube(P, .010, f'lowerarm_{s}', '8d8672', CLOTH, .95, n=5, closed=True)
    skull(m, BONEC); eyes(m, '7ad8ff'); return m
def skull(m, col, s=1.0):
    f = shellhead(m, [(-.105, .052), (-.085, .064), (-.05, .072), (-.02, .083), (.02, .088), (.06, .086), (.095, .066), (.115, .036), (.122, 0)], col, BONE, .7, open_=lambda h, a: ((np.abs(np.abs(a) - .36) / .22) ** 2 + ((h - .012) / .020) ** 2 < 1) | ((np.abs(a) < .13) & (np.abs(h + .030) < .016)) | ((np.abs(a) < .62) & (np.abs(h + .068) < .006)), squash=(1.12, .92), rows=34, n=52)
def soldier():
    m = Work(B); bodywear(m, '5b5a4c', '3c3a34', '3a2c20', puff=.010)
    m.trunk(SHAPE, (1.43, .96), (0, 2 * PI), '7d6c48', CLOTH, .95, off=.020, rim=0, m=12, n=40, shape=lambda T, Z: .005 * np.abs(np.sin(Z * 28)) + .008 * T); m.skirt(SHAPE, 1.0, .64, .070, '7d6c48', CLOTH, off=.028, rag=.05, seed=12, folds=.010)
    chest(m, '7a6a58', .62, back=False, y=(1.06, 1.40), keel=.012); belt(m, pouch=False)
    shoulder(m, 'l', '6f6458', .6, lames=2, big=.95); arms(m, 'r', '6f6458', .6, upper=False, elbow=False); arms(m, 'l', '6f6458', .6, upper=False)
    for s in 'lr': legs(m, s, '6f6458', .6, thigh=False)
    skull(m, 'a49a80'); eyes(m, '7ad8ff'); W = 'Head'; m.lathe([[.150, .028], [.153, .034], [.128, .046], [.110, .052], [.104, .080], [.086, .118], [.050, .142], [0, .150]], HEAD, (0, 1, 0), W, '6f6458', STEEL, .6, n=28, squash=(1.1, 1)); a = np.linspace(0, 2 * PI, 28, endpoint=False); m.tube(HEAD + np.stack([np.sin(a) * .152, 0 * a + .030, -np.cos(a) * .167], -1), .005, W, '8a7a60', STEEL, .5, n=5, closed=True)
    return m
def knight():
    """The garrison's best. Slow, and it does not flinch."""
    m = Work(B); c = '6b747b'; bodywear(m, '34383c', '2c2e32', '24201c', kind=MAIL, puff=.006); chest(m, c, .45, trim='6e8a86', keel=.030); faulds(m, c, .45, rows=3, trim='6e8a86'); belt(m, pouch=False)
    m.skirt(SHAPE, .98, .52, .085, '2f6266', CLOTH, off=.036, rag=.06, seed=21, folds=.014)
    for s in 'lr': arms(m, s, c, .45, trim='6e8a86', off=.018); legs(m, s, c, .45, trim='6e8a86', off=.018); tasset(m, s, c, .45); shoulder(m, s, c, .42, lames=3, big=1.35, trim='6e8a86', spike=0)
    f = shellhead(m, [(-.165, .112), (-.10, .116), (0, .118), (.07, .116), (.105, .104), (.118, .070), (.122, 0)], c, STEEL, .42, open_=lambda h, a: visor(h, a, .018, .008, 1.0), squash=(1.12, 1.0), rows=34, n=40)
    a = np.linspace(-1.05, 1.05, 14); [m.tube(f(y, a, .003), .005, 'Head', '6e8a86', STEEL, .35, n=6) for y in (.034, .002)]; h = np.linspace(-.16, .10, 10); m.tube(f(h, 0 * h, .004), .007, 'Head', '6e8a86', STEEL, .35, n=6); eyes(m, '7ad8ff', z=-.108)
    for sd in (-1, 1): m.tube([HEAD + V(sd * .112, .05, 0), HEAD + V(sd * .165, .10, .01), HEAD + V(sd * .175, .185, .02), HEAD + V(sd * .150, .25, .03)], [.022, .018, .011, .002], 'Head', '8d8468', BONE, .6, n=8)
    return m
def bellward():
    """He rang the bell until the water reached it. Now he wears it."""
    m = Work(B); c = '6b5a34'; g = '7f9a78'; bodywear(m, '3a352c', '2e2a24', '2a2119', kind=MAIL, puff=.022)
    fat = lambda y, a, p=2.4: SHAPE(y, a, p) + np.stack([np.sin(a), 0 * a, -np.cos(a) * 1.25], -1) * (.075 * np.exp(-((np.asarray(y) - 1.12) / .17) ** 2) + .03)[..., None]
    m.trunk(fat, (.99, 1.44), (0, 2 * PI), c, STEEL, .5, off=.014, m=12, n=36, shape=lambda T, Z: .010 * np.sin(T * PI)); 
    for h in (1.06, 1.14, 1.30): a = np.linspace(0, 2 * PI, 36, endpoint=False); P = fat(np.full(36, h), a) + np.stack([np.sin(a), 0 * a, -np.cos(a)], -1) * .026; m.tube(P, .010, m.spine(P), g, STEEL, .45, n=6, closed=True)
    for k in range(9): a = np.array([-1.2 + k * .3]); P = fat(np.array([1.22]), a)[0] + V(np.sin(a[0]), 0, -np.cos(a[0])) * .030; m.ball(P, .014, m.spine(P[None]).repeat(1, 0) if 0 else 'spine_02', g, STEEL, .45, n=8)
    m.skirt(fat, 1.0, .40, .10, '4a4636', CLOTH, off=.022, rag=.07, seed=31, folds=.018); faulds(m, c, .5, rows=1, y=1.04, flare=.05)
    for s in 'lr': arms(m, s, c, .5, trim=g, off=.030); legs(m, s, c, .5, trim=g, off=.026); shoulder(m, s, c, .48, lames=3, big=1.7, trim=g)
    # The bell for a helm: a wide lip, a band of teeth, a slot torn in the front.
    prof = [(-.215, .222), (-.200, .226), (-.180, .205), (-.13, .176), (-.05, .160), (.05, .150), (.12, .134), (.17, .098), (.195, .050), (.20, 0)]; f = shellhead(m, prof, c, STEEL, .42, squash=(1.05, 1.05), rows=38, n=48, at=HEAD + V(0, .02, 0), open_=lambda h, a: ((np.abs(h + .004) < .013) & (np.abs(a) < .80)) | ((np.abs(a - .25) < .05) & (h > -.10) & (h < .0)))
    a = np.linspace(0, 2 * PI, 48, endpoint=False)
    for y, r in ((-.150, .008), (-.165, .006), (.105, .008), (.075, .005)): m.tube(f(y, a, .003), r, 'Head', g, STEEL, .4, n=6, closed=True)
    m.box(HEAD + V(0, .245, 0), (.05, .06, .05), 'Head', c, STEEL, .45); t = np.linspace(0, 2 * PI, 16, endpoint=False); m.tube(HEAD + V(0, .30, 0) + np.stack([np.cos(t) * .045, np.sin(t) * .045, 0 * t], -1), .014, 'Head', c, STEEL, .45, n=8, closed=True); eyes(m, 'ffca6a', gap=.045, y=.017, z=-.125, r=(.017, .008, .008))
    # Chains across.
    for k, (p, q) in enumerate(((V(-.24, 1.43, -.12), V(.27, 1.05, -.23)), (V(.22, 1.44, .15), V(-.27, 1.06, .20)))): chain(m, p, q, .07, lambda P: m.spine(P), '7a6e58', out=V(0, 0, -.09 if k == 0 else .06))
    return m
def chain(m, p, q, sag, w, col, out=V(0, 0, 0), size=.021):
    n = int(np.linalg.norm(q - p) / (size * 1.45)); 
    for i in range(n + 1):
        t = i / n; c = p + (q - p) * t + (V(0, -sag, 0) * 0 + out) * np.sin(t * PI); d = unit(q - p); u = unit(np.cross(d, V(0, 0, 1))); v = np.cross(d, u); a = np.linspace(0, 2 * PI, 10, endpoint=False); x = u if i % 2 else v; P = c + np.cos(a)[:, None] * d * size + np.sin(a)[:, None] * x * size * .62; W = w(c[None]) if callable(w) else w; m.tube(P, size * .24, np.repeat(W, 10, 0) if callable(w) else W, col, STEEL, .5, n=5, closed=True)
def maren():
    """She sang the tide in. Thin, quick, and never dry."""
    m = Work(B); c = 'c9cfd6'; robe = '34607c'; pale = 'dfe6ea'; bodywear(m, '22333f', '1a2630', 'b9c2c6', puff=.002, feet='22333f')
    m.trunk(SHAPE, (1.44, .97), (0, 2 * PI), robe, CLOTH, .8, off=.008, rim=0, m=12, n=40, shape=lambda T, Z: .003 * np.sin(Z * 30)); chest(m, c, .28, trim='6fd6e8', keel=.012, y=(1.08, 1.33), off=.012, back=False); belt(m, '3a5a68', pouch=False, buckle='6fd6e8', off=.018)
    m.skirt(SHAPE, 1.02, .05, .23, robe, CLOTH, .8, off=.014, n=52, m=12, folds=.030, rag=.05, seed=41, much=.85)
    for s in 'lr':
        arms(m, s, c, .28, trim='6fd6e8', upper=False, off=.006); shoulder(m, s, c, .28, lames=2, big=.78, trim='6fd6e8')
        l = ARM[s][1]; T, A = np.meshgrid(np.linspace(.05, .9, 7), np.linspace(PI - .9, PI + .9, 9), indexing='ij'); R = l['f'](T, A) + .02 + .22 * ((T - .05) / .85) ** 1.6 * np.cos(A - PI) ** 2; P = l['A'] + (T * l['L'])[..., None] * l['y'] + (np.cos(A)[..., None] * l['r'] + np.sin(A)[..., None] * l['x']) * R[..., None]; m.grid(P, f'lowerarm_{s}', robe, CLOTH, .8, away=np.sin(A - PI)[..., None] * l['x'])
    f = shellhead(m, [(-.115, .040), (-.09, .060), (-.05, .078), (0, .088), (.05, .090), (.09, .072), (.115, .038), (.122, 0)], pale, BONE, .35, open_=lambda h, a: ((np.abs(np.abs(a) - .37) / .20) ** 2 + ((h - .012 - .02 * (np.abs(a) - .37)) / .009) ** 2 < 1), squash=(1.08, .90), rows=40, n=56); eyes(m, '6ff0ff', z=-.084)
    # A veil down her back, and a crown of candles.
    a = np.linspace(PI - 1.95, PI + 1.95, 24); h = np.linspace(.125, -.62, 16); A, H = np.meshgrid(a, h); r = np.interp(H, [-.62, -.3, -.15, -.05, .05, .1, .125], [.24, .19, .145, .115, .105, .08, .02]); P = HEAD + np.stack([np.sin(A) * r, H, -np.cos(A) * r * 1.05 + .01], -1); D = np.stack([np.sin(A), 0 * A, -np.cos(A)], -1); P += D * (.012 * np.sin(A * 11) * ss(0, -.4, H))[..., None]; W = np.zeros(A.shape + (len(B.names),)); k = ss(-.08, -.30, H); W[..., B.i('Head')] = 1 - k; W[..., B.i('spine_03')] = k; m.grid(P, W, 'aebcc4', CLOTH, .7, away=D)
    a = np.linspace(0, 2 * PI, 28, endpoint=False); m.tube(HEAD + np.stack([np.sin(a) * .094, 0 * a + .072, -np.cos(a) * .102], -1), .007, 'Head', '6fd6e8', STEEL, .3, n=6, closed=True)
    for i in range(7): t = (i - 3) * .42; p = HEAD + V(np.sin(t) * .096, .075, -np.cos(t) * .104); H = .055 + .03 * (3 - abs(i - 3)) / 3; m.lathe([[.0085, 0], [.0085, H], [.004, H + .004]], p, (0, 1, 0), 'Head', 'e8e2d0', BONE, .5, n=7); m.lathe([[.001, H + .004], [.006, H + .013], [.0005, H + .034]], p, (0, 1, 0), 'Head', '9ff4ff', GLOW, 0, n=6)
    return m
def king():
    """The first keeper. He let the light go out to see what the dark would say."""
    m = Work(B); c = '3b3c43'; g = '9a5a2a'; bodywear(m, '1b1c20', '18191c', '141416', kind=MAIL, puff=.008); chest(m, c, .5, trim=g, keel=.034); faulds(m, c, .5, rows=3, trim=g); belt(m, '2a1d16', pouch=False, buckle=g)
    m.skirt(SHAPE, .99, .22, .13, '6a2620', CLOTH, off=.036, rag=.16, seed=51, folds=.020)
    for s in 'lr': arms(m, s, c, .48, trim=g, off=.017); legs(m, s, c, .48, trim=g, off=.016); tasset(m, s, c, .5, n=3); shoulder(m, s, c, .46, lames=3, big=1.32, trim=g, spike=3)
    f = shellhead(m, [(-.175, .070), (-.14, .092), (-.08, .104), (0, .110), (.06, .106), (.10, .086), (.128, .046), (.138, 0)], c, STEEL, .42, squash=(1.20, 1.0), rows=40, n=48, open_=lambda h, a: ((np.abs(h - .014 - .05 * np.abs(a)) < .0075) & (np.abs(a) < .85) & (np.abs(a) > .07)) | ((np.abs(np.abs(a) - .16) < .03) & (h < -.03) & (h > -.12))); eyes(m, 'ff8a2a', y=.018, z=-.112, r=(.018, .007, .006))
    h = np.linspace(-.17, .13, 12); m.tube(f(h, 0 * h, .005), .008, 'Head', g, STEEL, .4, n=6); a = np.linspace(0, 2 * PI, 30, endpoint=False); m.tube(f(.055, a, .004), .008, 'Head', g, STEEL, .4, n=6, closed=True)
    # Antlers of wrought iron, with dead lamps in them, one still lit.
    for sd in (-1, 1):
        S = [V(sd * .10, .06, .0), V(sd * .17, .13, .02), V(sd * .235, .23, .03), V(sd * .235, .35, .01), V(sd * .185, .45, -.03)]; P = np.array([HEAD + q for q in S]); t = np.linspace(0, 4, 18); P = np.array([np.interp(t, range(5), P[:, k]) for k in range(3)]).T; P[1:-1] = (P[:-2] + 2 * P[1:-1] + P[2:]) / 4; m.tube(P, np.interp(t, [0, 4], [.018, .003]), 'Head', c, STEEL, .5, n=8)
        for i, (k, d) in enumerate(((6, V(sd * .11, .06, -.05)), (10, V(sd * -.07, .09, -.06)), (13, V(sd * .09, .08, .02)))): m.tube([P[k], P[k] + d * .6 + V(0, .01, 0), P[k] + d + V(0, .05, 0)], [.011, .007, .002], 'Head', c, STEEL, .5, n=6)
        p = P[8] + V(sd * .045, -.115, -.02); m.tube([P[8], p + V(0, .11, 0)], .003, 'Head', g, STEEL, .5, n=4); lantern(m, p, 'Head', 1.0, col=c, glow='ff7a2a' if sd > 0 else '1a1412')
    return m

# ---- what they carry. The hand is at the origin, the blade along -z... up the hilt is +y here; the rig turns it.
def blade(m, L, w, th, y0=.0, col=STEELC, rough=.22, fuller=.35, tip=.14, curve=0.0, n=16, one=False, kind=STEEL):
    t = np.linspace(0, 1, n); W = w * np.where(t > 1 - tip, np.sqrt(np.clip((1 - t) / tip, 0, 1)) * .98 + .0, 1 - .12 * t); x = curve * t ** 2; sec = np.array([[1, 0], [.55, .55], [fuller * .8, .62], [0, .40], [-fuller * .8, .62], [-.55, .55], [-1, 0], [-.55, -.55], [-fuller * .8, -.62], [0, -.40], [fuller * .8, -.62], [.55, -.55]]) if not one else np.array([[1, 0], [.4, .5], [-.4, 1], [-1, .8], [-1.1, 0], [-1, -.8], [-.4, -1], [.4, -.5]])
    P = np.stack([sec[None, :, 0] * W[:, None] / 2 + x[:, None], np.repeat((y0 + t * L)[:, None], len(sec), 1), sec[None, :, 1] * th / 2 * np.where(t > .97, .3, 1)[:, None]], -1); O = P.copy(); O[..., 1] = 0; O[..., 0] -= x[:, None]; m.grid(P, None or 'x', col, kind, rough, around=True, away=O * V(1, 0, 6))
class Thing(Work):
    def weights(s, w, n): return np.ones((n, 1))
def hilt(m, L=.20, r=.014, col='3a2616', pommel=BRASS, guard=.20, gcol=BRASS, y=.0):
    m.tube(np.stack([np.zeros(9), np.linspace(y - L * .55, y + L * .45, 9), np.zeros(9)], -1), r * (1 + .10 * np.sin(np.linspace(0, 6 * PI, 9))), 'x', col, LEATHER, .7, n=8); m.ball((0, y - L * .55 - .014, 0), (.022, .020, .022), 'x', pommel, STEEL, .3, n=10)
    if guard: g = guard / 2; m.tube([(-g, y + L * .45 + .020, 0), (-g * .6, y + L * .45 + .004, 0), (0, y + L * .45, 0), (g * .6, y + L * .45 + .004, 0), (g, y + L * .45 + .020, 0)], [.011, .009, .013, .009, .011], 'x', gcol, STEEL, .3, n=8)
def things():
    o = {}
    m = Thing(); hilt(m); blade(m, .88, .058, .013, y0=.09); o['sword'] = m
    m = Thing(); hilt(m, .34, .016, guard=.30, y=-.02); blade(m, 1.28, .098, .020, y0=.13, fuller=.45, tip=.10); m.box((0, .18, 0), (.066, .14, .030), 'x', '5a4a30', STEEL, .4); o['great'] = m
    m = Thing(); m.tube([(0, -.95, 0), (0, 1.02, 0)], .0145, 'x', '4a3420', WOOD, .75, n=8); m.lathe([[.0, -.03], [.010, -.03], [.018, .02], [.015, .06]], (0, -.95, 0), (0, 1, 0), 'x', IRON, STEEL, .4, n=8); m.lathe([[.018, 0], [.022, .03], [.018, .10]], (0, 1.0, 0), (0, 1, 0), 'x', BRASS, STEEL, .35, n=8); blade(m, .34, .070, .016, y0=1.08, tip=.55); m.tube([(-.085, 1.13, 0), (0, 1.085, 0), (.085, 1.13, 0)], [.004, .010, .004], 'x', BRASS, STEEL, .35, n=6); [m.tube([(0, y, 0), (0, y + .05, 0)], .018, 'x', '2f4664', CLOTH, .9, n=8) for y in (.90, .30)]; o['spear'] = m
    m = Thing(); m.tube([(0, -.16, 0), (0, .62, 0)], .015, 'x', '4a3826', WOOD, .8, n=8); P = np.array([[[.0, .50, 0], [.0, .62, 0]], [[.05, .49, 0], [.05, .63, 0]], [[.12, .45, 0], [.12, .67, 0]], [[.155, .43, 0], [.155, .70, 0]]]); [m.grid(P + V(0, 0, z) * np.array([1, .8, .5, 0])[:, None, None], 'x', '7a7468', STEEL, .55, away=V(0, 0, z)) for z in (.013, -.013)]; m.box((-.01, .56, 0), (.05, .10, .036), 'x', '6a6458', STEEL, .55); o['axe'] = m
    m = Thing(); hilt(m, .18, .013, pommel='6a6458', gcol='6a6458', guard=.15); blade(m, .72, .055, .012, y0=.08, col='8a8478', rough=.5, tip=.2); o['rust'] = m
    m = Thing(); hilt(m, .34, .015, col='1c2c34', pommel='6fd6e8', gcol='6fd6e8', guard=.10, y=-.02); blade(m, 1.18, .050, .012, y0=.13, one=True, curve=-.20, tip=.22, col='dbe6ec', rough=.14); o['tide'] = m
    m = Thing(); m.tube([(0, -.42, 0), (0, 1.02, 0)], .021, 'x', '3a2a1c', WOOD, .8, n=10); g = '7f9a78'; c = '6b5a34'
    for y in (-.4, -.1, .3, .7): m.lathe([[.020, 0], [.027, .006], [.027, .034], [.020, .04]], (0, y, 0), (0, 1, 0), 'x', c, STEEL, .45, n=10)
    for d in (-1, 1): m.lathe([[.0, .04], [.10, .04], [.115, .06], [.118, .10], [.128, .17], [.150, .24], [.190, .29], [.195, .305], [.170, .30], [.0, .24]], (0, 1.02, 0), (d, 0, 0), 'x', c, STEEL, .42, n=24); a = np.linspace(0, 2 * PI, 24, endpoint=False); [m.tube(np.stack([np.full(24, d * x), 1.02 + np.sin(a) * r, np.cos(a) * r], -1), .007, 'x', g, STEEL, .4, n=6, closed=True) for x, r in ((.125, .122), (.262, .168))]
    m.box((0, 1.02, 0), (.12, .17, .17), 'x', c, STEEL, .45); m.lathe([[.03, 0], [.02, .06], [0, .15]], (0, 1.10, 0), (0, 1, 0), 'x', g, STEEL, .4, n=8); o['bell'] = m
    m = Thing(); hilt(m, .40, .018, col='1a1210', pommel='8a4a22', gcol='26272c', guard=.38, y=-.03); blade(m, 1.55, .135, .024, y0=.15, fuller=.4, tip=.09, col='2a2624', rough=.4); [m.lathe([[.012, 0], [.008, .03], [0, .07]], (sd * (.19), .17, 0), (sd, .6, 0), 'x', '26272c', STEEL, .45, n=6) for sd in (-1, 1)]
    P = np.stack([np.stack([np.full(14, x), np.linspace(.24, 1.50, 14), np.full(14, z)], -1) + np.stack([.006 * np.sin(np.arange(14) * 2.1), 0 * np.arange(14), 0 * np.arange(14)], -1) for x, z in ((-.009, .0085), (.009, .0085))]); [m.grid(P * V(1, 1, s), 'x', 'ff7a22', GLOW, 0, away=V(0, 0, s)) for s in (-1, 1)]; o['ember'] = m
    for nm, face, rim, h, w in (('shield', '2c4260', BRASS, .74, .50), ('plank', '5a4630', '6a6458', .62, .56)):
        m = Thing(); y, x = np.meshgrid(np.linspace(-1, 1, 15), np.linspace(-1, 1, 13), indexing='ij'); half = np.where(y > -.1, 1, np.sqrt(np.clip(1 - ((-.1 - y) / .92) ** 2.2, 0, 1)) + .02) if nm == 'shield' else np.sqrt(np.clip(1.0 - y ** 2 * .98, 0, 1)); P = np.stack([x * half * w / 2, y * h / 2, .045 * (1 - (x * half) ** 2) * (1) + .012 * np.exp(-(x / .1) ** 2) * (nm == 'shield')], -1); m.grid(P, 'x', face, WOOD if nm == 'plank' else STEEL, .55, away=V(0, 0, 1)); m.grid(P - V(0, 0, .014), 'x', '3a2a1c', WOOD, .85, away=V(0, 0, -1))
        E = np.concatenate([P[0], P[1:, -1], P[-1][::-1][1:], P[1:-1, 0][::-1]]); m.tube(E - V(0, 0, .007), .012, 'x', rim, STEEL, .4, n=6, closed=True); m.lathe([[.075, 0], [.070, .02], [.045, .045], [0, .055]], (0, .03, .045), (0, 0, 1), 'x', rim, STEEL, .35, n=16)
        if nm == 'shield': [m.tube([(sx * .02, .11, .062), (sx * .10, .22, .056)], .006, 'x', rim, STEEL, .35, n=5) for sx in (-1, 1)]; [m.box((np.sin(a) * .15, .03 + np.cos(a) * .15, .052), (.016, .06, .012), 'x', rim, STEEL, .35, turn=[[np.cos(a), np.sin(a), 0], [-np.sin(a), np.cos(a), 0], [0, 0, 1]]) for a in np.arange(8) * PI / 4]
        else: [m.tube([(x, -.30 + abs(x) * .3, .034), (x, .30 - abs(x) * .3, .034)], .004, 'x', '2a1f14', WOOD, .9, n=4) for x in (-.17, -.06, .06, .17)]
        o[nm] = m
    m = Thing(); lantern(m, (0, 0, 0), 'x', 1.4); o['lamp'] = m
    return o
if __name__ == '__main__':
    who = dict(keeper=keeper, husk=husk, soldier=soldier, knight=knight, bellward=bellward, maren=maren, king=king); only = sys.argv[3:]
    if not only or 'things' not in only: save(OUT + '/folk.txt', {k: f().finish() for k, f in who.items() if not only or k in only}, dict(bones=B.names))
    if not only or 'things' in only: save(OUT + '/arms.txt', {k: m.finish(35) for k, m in things().items()}, {})
