# The people in the town: dressed on the same mannequin the moves were made on (see tools/vigil).
#   soldiers.py body.json OUT   -> folk.txt.   Masked, all of them; nobody in particular.
# What a surface is (CUSTOM0.w): 0 cloth 1 leather 2 steel 3 camouflage 4 painted 5 glow 6 the team's cloth 7 the team's paint 8 dark glass 9 rubber
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)) + '/../vigil')
import smith
from smith import *
CLO, LEA, STE, CAMO, PAINT, GLO, TEAM, TPAINT, GLASS, RUB = range(10)
TAN, COY, OLIVE, DARK, GREY, BLACKK = 'b8a27a', 'a89068', '8a8c68', '4a4b4e', '6c6e72', '34363a'
def pouch(m, y, x, size, w, col=COY, off=.055, flap=True):
    p = SHAPE(np.array([y]), np.array([x]))[0] + V(np.sin(x), 0, -np.cos(x)) * off; c, s = np.cos(x), np.sin(x); T = np.array([[c, 0, -s], [0, 1, 0], [s, 0, c]]).T; T = T if abs(T @ V(0, 0, 1) @ V(-np.sin(x), 0, np.cos(x))) > .9 else T.T
    m.box(p, size, w, col, CLO, .85, turn=T, bevel=.22)
    if flap: m.box(p + V(0, size[1] * .36, 0) + V(np.sin(x), 0, -np.cos(x)) * size[2] * .10, (size[0] * 1.04, size[1] * .34, size[2] * 1.02), w, col, CLO, .8, turn=T, bevel=.25)
    return p, T
def vest(m, col=COY):
    bulge = lambda T, Z: .012 * (1 - np.abs(Z) ** 6) + .010 * np.sin(T * PI) * (1 - Z ** 2) - .010 * ss(.86, 1, T)
    m.trunk(SHAPE, (1.09, 1.425), (-1.02, 1.02), col, CLO, .85, off=.030, shape=bulge, full=False, n=24, m=8, power=3.0, rim=.003); m.trunk(SHAPE, (1.09, 1.44), (PI - 1.05, PI + 1.05), col, CLO, .85, off=.030, shape=bulge, full=False, n=22, m=8, power=3.0, rim=.003)
    m.trunk(SHAPE, (1.10, 1.21), (0, 2 * PI), col, CLO, .85, off=.024, n=30, m=3, power=2.6, rim=.003)
    for i in range(4): a = np.linspace(-.92, .92, 14); y = 1.29 + i * .030; P = SHAPE(np.full(14, y), a, 3.0) + np.stack([np.sin(a), 0 * a, -np.cos(a)], -1) * .050; m.grid(np.stack([P + V(0, h, 0) for h in (-.008, .008)]), m.spine(np.stack([P, P])), '6a5a3e', CLO, .8, away=np.stack([np.sin(a), 0 * a, -np.cos(a)], -1)[None], lip=.004, into=-np.broadcast_to(np.stack([np.sin(a), 0 * a, -np.cos(a)], -1), (2, 14, 3)))
    for sd in (-1, 1):
        p = [V(sd * .112, 1.40, -.135), V(sd * .118, 1.475, -.085), V(sd * .118, 1.500, .01), V(sd * .112, 1.43, .115)]; t = np.linspace(0, 3, 13); q = np.array([np.interp(t, range(4), [c[k] for c in p]) for k in range(3)]).T; q[1:-1] = (q[:-2] + q[1:-1] * 2 + q[2:]) / 4
        m.grid(np.stack([q + V(dx, dy, 0) for dx, dy in ((-.030, -.010), (-.026, .004), (.026, .004), (.030, -.010))], 1), {'spine_03': .8, f'clavicle_{"l" if sd < 0 else "r"}': .2}, col, CLO, .85, away=np.broadcast_to(V(0, 1, 0), (13, 4, 3)))
    # three magazines, two of them the wrong way up, as happens
    for x in (-.40, 0, .40): p, T = pouch(m, 1.165, x, (.078, .13, .036), m.weights({'spine_01': .5, 'spine_02': .5}, 24), off=.072, flap=False); m.box(p + V(0, .060, 0), (.056, .055, .024), {'spine_01': .5, 'spine_02': .5}, BLACKK, PAINT, .5, turn=T); m.box(p + V(0, .030, 0) + V(np.sin(x), 0, -np.cos(x)) * .020, (.020, .070, .006), {'spine_01': .5, 'spine_02': .5}, '4d4230', CLO, .8, turn=T)
    pouch(m, 1.15, 1.62, (.09, .13, .060), {'spine_01': .6, 'spine_02': .4}, off=.062); p, T = pouch(m, 1.26, -1.35, (.062, .13, .040), {'spine_02': .7, 'spine_03': .3}, off=.052, col=BLACKK, flap=False); m.tube([p + V(.0, .06, 0), p + V(-.005, .16, .012), p + V(-.012, .33, .035)], [.005, .004, .0025], {'spine_03': 1}, BLACKK, RUB, .6, n=6)
    p = SHAPE(np.array([1.36]), np.array([-.52]), 3.0)[0]; m.box(p + V(0, 0, -.052), (.085, .040, .006), 'spine_03', 'ffffff', TEAM, .8)
def patch(m, s):      # the team's colour where you look for it: both arms, a band round them
    u = ARM[s][0]; m.sheath(u, (.48, .68), (0, 2 * PI), f'upperarm_{s}', 'ffffff', TEAM, .85, off=.022 - .0, n=16, m=3, full=True, rim=.003)
def pads(m, s, col=DARK):
    t, c = LEG[s]; th, ca = f'thigh_{s}', f'calf_{s}'; w = {th: .4, ca: .6}
    m.sheath(c, (-.10, .20), (-1.25, 1.25), w, col, PAINT, .55, off=.034, n=16, m=7, rim=.004, shape=lambda T, Z: .022 * np.exp(-((T - .45) / .30) ** 2 - (Z / .6) ** 4) - .003); m.sheath(c, (.02, .10), (0, 2 * PI), w, '3a3a38', CLO, .9, off=.034, n=16, m=2, full=True, rim=.002)
    l = ARM[s][1]; m.sheath(l, (-.09, .17), (-1.3, 1.3), {f'lowerarm_{s}': .6, f'upperarm_{s}': .4}, col, PAINT, .55, off=.024, n=14, m=5, rim=.003, shape=lambda T, Z: .016 * np.exp(-((T - .5) / .28) ** 2 - (Z / .45) ** 2)); m.sheath(l, (.74, .94), (0, 2 * PI), f'lowerarm_{s}', DARK, LEA, .7, off=.008, full=True, n=16, m=3, rim=.003)
    # boots: a shaft with a collar over the ankle, and a sole
    m.sheath(c, (.64, 1.0), (0, 2 * PI), ca, '8e6e4a', LEA, .75, off=.013, full=True, n=18, m=6, rim=.004, shape=lambda T, Z: .004 * np.sin(T * 30) + .006 * ss(.3, 0, T)); m.sheath(c, (.52, .70), (0, 2 * PI), ca, OLIVE, CAMO, .9, off=.028, full=True, n=18, m=4, rim=0, shape=lambda T, Z: .012 * np.sin(T * PI))
    A = B.at[f'foot_{s}']; Z = B.at[f'ball_{s}']; mid = (A[0] + Z[0]) / 2; a = np.linspace(0, 2 * PI, 22, endpoint=False); zc = (A[2] + .045 + Z[2] - .085) / 2; zl = (A[2] + .045 - Z[2] + .085) / 2; ring = np.stack([mid + np.sin(a) * (.047 + .006 * np.cos(a)), 0 * a, zc - np.cos(a) * zl], -1); W = np.zeros((22, len(B.names))); g = ss(Z[2] + .02, Z[2] - .02, ring[:, 2]); W[:, B.i(f'ball_{s}')] = g; W[:, B.i(f'foot_{s}')] = 1 - g
    m.grid(np.stack([ring * V(1, 0, 1) + V(0, y, 0) + (ring - V(mid, 0, zc)) * V(k, 0, k) for y, k in ((.002, -.06), (.002, 0), (.022, .02), (.030, .0))]), np.stack([W] * 4), '26221d', RUB, .9, around=True, away=(ring - V(mid, 0, zc))[None])
def belts(m):
    belt(m, '4a4436', buckle=BLACKK, pouch=False, off=.026); pouch(m, .985, -1.9, (.10, .12, .07), {'pelvis': .85, 'thigh_l': .15}, off=.062, col=OLIVE); pouch(m, .985, 2.5, (.13, .13, .07), 'pelvis', off=.062, col=COY)
    # the holster on the right thigh
    L = LEG['r'][0]; o = L['A'] + L['y'] * L['L'] * .30 + V(.118, 0, -.01); m.box(o, (.040, .17, .085), {'thigh_r': 1}, DARK, PAINT, .5, bevel=.3); m.box(o + V(.002, .095, .022), (.028, .075, .042), {'thigh_r': 1}, BLACKK, PAINT, .45, turn=[[1, 0, 0], [0, .95, -.3], [0, .3, .95]]); m.sheath(L, (.26, .33), (0, 2 * PI), 'thigh_r', '3a3a38', CLO, .9, off=.036, full=True, n=16, m=2, rim=.002)
def head(m, col=BLACKK, hide=None):      # a balaclava: the head is there, the face is not
    prof = [(-.150, .062), (-.12, .066), (-.095, .070), (-.075, .079), (-.04, .090), (.0, .097), (.04, .100), (.08, .090), (.11, .064), (.128, .030), (.134, .0)]; f = shellhead(m, prof, col, CLO, .95, squash=(1.10, .90), rows=20, n=26)
    P = f(np.array([-.020, -.033, -.043]), np.zeros(3), .0); m.tube(np.stack([P[0] + V(0, 0, -.004), P[1] + V(0, 0, -.018), P[2] + V(0, 0, -.004)]), [.010, .013, .008], 'Head', col, CLO, .95, n=8); return f
def goggles(m, f, y=.016, up=False):
    a = np.linspace(-1.02, 1.02, 20); h = np.linspace(-.030, .030, 6); A, H = np.meshgrid(a, h); r = .016 + .012 * np.cos(H / .030 * 1.3) - .010 * np.exp(-(A / .16) ** 2) * ss(.0, -.03, H) ; edge = np.minimum(1, (1.02 - np.abs(A)) / .18); r = r * (0.35 + .65 * edge)
    pts = f(H + y, A, r); W = 'Head'; D = np.stack([np.sin(A), 0 * A, -np.cos(A)], -1); m.grid(pts, W, '0d1114', GLASS, .12, away=D)
    k = np.concatenate([np.stack([a, np.full(20, -.031)], 1), np.stack([[1.06, 1.06], [-.012, .012]], 1), np.stack([a[::-1], np.full(20, .031)], 1), np.stack([[-1.06, -1.06], [.012, -.012]], 1)]); q = np.array([f(np.array([h_ + y]), np.array([a_]), .014 * (min(1, (1.10 - abs(a_)) / .2) * .6 + .4))[0] for a_, h_ in k]); m.tube(q, .0065, W, DARK, RUB, .7, n=6, closed=True)
    b = np.linspace(1.05, 2 * PI - 1.05, 22); m.grid(np.stack([f(np.full(22, y + dy), b, .013) for dy in (-.013, .013)]), W, '34342f', CLO, .9, away=np.stack([np.sin(b), 0 * b, -np.cos(b)], -1)[None])
def helmet(m, col='6e6a52'):
    c = lambda h, a: (h < .040 - .020 * np.cos(a) * 0 - .045 * ss(1.0, 1.7, np.abs(a)) - .018 * ss(2.2, 2.8, np.abs(a)))
    f = shellhead(m, [(-.07, .122), (-.03, .124), (.02, .125), (.05, .124), (.085, .114), (.115, .091), (.138, .058), (.150, .022), (.152, 0)], col, TPAINT, .6, open_=lambda h, a: c(h, a), squash=(1.14, .96), rows=30, n=44)
    a = np.linspace(-PI, PI, 44, endpoint=False); e = .040 - .045 * ss(1.0, 1.7, np.abs(a)) - .018 * ss(2.2, 2.8, np.abs(a)); m.tube(f(e, a, .001), .0045, 'Head', '3c3a2f', RUB, .7, n=6, closed=True)
    m.box(f(np.array([.075]), np.array([0.]))[0] + V(0, .0, -.008), (.036, .040, .016), 'Head', BLACKK, PAINT, .5)
    for s in (-1, 1): h = np.array([.030, .034, .034, .030]); aa = s * np.array([1.10, 1.4, 1.75, 2.05]); m.tube(f(h, aa, .006), .0075, 'Head', BLACKK, PAINT, .5, n=6); p = HEAD + V(s * .100, -.012, .006); m.lathe([[0, .034], [.026, .034], [.036, .026], [.040, .010], [.038, -.012]], p, (s, 0, 0), 'Head', '3a3c36', PAINT, .6, n=16, squash=(1.0, 1.0)); m.tube([p + V(0, .03, 0), p + V(-s * .004, .075, 0)], .006, 'Head', BLACKK, PAINT, .5, n=6)
    m.tube([HEAD + V(-.108, -.022, -.01), HEAD + V(-.095, -.070, -.075), HEAD + V(-.030, -.082, -.108)], [.004, .003, .003], 'Head', BLACKK, RUB, .6, n=6); m.ball(HEAD + V(-.022, -.082, -.110), (.011, .009, .009), 'Head', BLACKK, RUB, .8, n=8)
    for s in (-1, 1): m.tube([HEAD + V(s * .102, .01, .012), HEAD + V(s * .080, -.075, -.03), HEAD + V(s * .03, -.112, -.062), HEAD + V(0, -.116, -.066)], .0055, 'Head', '3c3a2f', CLO, .9, n=6)
    m.box(f(np.array([.085]), np.array([PI]))[0] + V(0, 0, .006), (.060, .032, .012), 'Head', 'ffffff', TEAM, .8, bevel=.3)
def cap(m):
    f = shellhead(m, [(-.01, .112), (.03, .114), (.06, .113), (.09, .104), (.118, .080), (.134, .045), (.140, 0)], 'ffffff', TEAM, .85, open_=lambda h, a: h < .030 - .012 * ss(1.6, 2.6, np.abs(a)), squash=(1.12, .97), rows=24, n=36); a = np.linspace(-1.0, 1.0, 16); t = np.linspace(0, 1, 5); A, T = np.meshgrid(a, t); b = f(np.full(A.shape, .034), A, .002); out = np.stack([np.sin(A) * .35, -.20 - .30 * (A / 1.0) ** 2, -np.cos(A)], -1); L = .072 * np.sqrt(np.clip(1.02 - (A / 1.0) ** 2 * .8, 0, 1)); P = b + out * (T * L)[..., None]
    m.grid(P + V(0, .003, 0), 'Head', 'ffffff', TEAM, .85, away=V(0, 1, 0)); m.grid(P - V(0, .003, 0), 'Head', '2a2a28', CLO, .9, away=V(0, -1, 0))
    for s in (-1, 1): p = HEAD + V(s * .096, -.006, .004); m.lathe([[0, .036], [.028, .036], [.038, .028], [.042, .010], [.040, -.012]], p, (s, 0, 0), 'Head', BLACKK, PAINT, .5, n=16)
    t = np.linspace(-1.45, 1.45, 18); m.grid(np.stack([HEAD + np.stack([np.sin(t) * .112, .012 + np.cos(t) * .140, np.full(18, .004 + dz)], -1) for dz in (-.014, .014)]), 'Head', BLACKK, PAINT, .5, away=np.stack([np.sin(t), np.cos(t), 0 * t], -1)[None]); m.tube([HEAD + V(-.108, -.022, -.01), HEAD + V(-.095, -.070, -.075), HEAD + V(-.030, -.082, -.108)], [.004, .003, .003], 'Head', BLACKK, RUB, .6, n=6); m.ball(HEAD + V(-.022, -.082, -.110), (.012, .010, .010), 'Head', BLACKK, RUB, .8, n=8)
def scarf(m, col):
    a = np.linspace(0, 2 * PI, 34, endpoint=False); t = np.linspace(0, 1, 8); A, T = np.meshgrid(a, t); y = 1.590 - .105 * T - .035 * np.exp(-(np.angle(np.exp(1j * A)) / .5) ** 2) * T ** 2 + .006 * np.sin(A * 5 + T * 6); rr = .078 + .034 * np.sin(np.clip(T, 0, 1) * PI) ** .7 + .030 * T + .007 * np.sin(A * 3 + T * 17); P = np.stack([np.sin(A) * rr * 1.02, y, -np.cos(A) * rr * 1.12 - .004], -1); W = np.zeros(A.shape + (len(B.names),)); W[..., B.i('neck_01')] = (1 - T) * .8 + .1; W[..., B.i('spine_03')] = 1 - W[..., B.i('neck_01')]; m.grid(P, W, col, CLO, .95, around=True, away=np.stack([np.sin(A), 0 * A + .3, -np.cos(A)], -1))
def pack(m, col=OLIVE): m.box((0, 1.275, .185), (.26, .30, .10), {'spine_02': .5, 'spine_03': .5}, col, CLO, .9, bevel=.35); m.box((0, 1.215, .242), (.20, .14, .040), {'spine_02': .6, 'spine_03': .4}, col, CLO, .9, bevel=.4); [m.box((x, 1.28, .238), (.022, .28, .006), {'spine_02': .5, 'spine_03': .5}, '3a3a30', CLO, .85) for x in (-.07, .07)]; m.lathe([[.0, 0], [.040, .004], [.043, .02], [.043, .20], [.040, .216], [0, .22]], (.165, 1.10, .15), (0, 1, 0), {'spine_01': .4, 'spine_02': .6}, '4a5a48', PAINT, .6, n=12)
def fists(q):         # faces the right way round, and the left hand closed like the right one
    P, F, W, N = q; F = F[:, ::-1]; N = -N; main = W.argmax(1); l, r = B.i('hand_l'), B.i('hand_r'); swap = [B.names.index(n[:-2] + {'_l': '_r', '_r': '_l'}[n[-2:]]) if n[-2:] in ('_l', '_r') else i for i, n in enumerate(B.names)]
    f = main[F]; keep = F[~(f == l).all(1)]; right = F[(f == r).any(1)]; n = len(P); return np.concatenate([P, P * V(-1, 1, 1)]), np.concatenate([keep, right[:, ::-1] + n]), np.concatenate([W, W[:, swap]]), np.concatenate([N, N * V(-1, 1, 1)])
def under_(m, top, bottom):
    bodywear(m, top, bottom, DARK, kind=CAMO, lkind=CAMO, puff=.013, feet='5a452f')
    for s in 'lr': t, c = LEG[s]; m.sheath(t, (.10, 1.0), (0, 2 * PI), f'thigh_{s}', '7a7050', CAMO, .9, off=.030, full=True, n=18, m=8, rim=0, shape=lambda T, Z: .010 * np.sin(T * 9) * np.sin(Z * 5) - .016 * ss(.25, 0, T) + .006 * np.sin(T * 23)); m.sheath(c, (.0, .60), (0, 2 * PI), {f'calf_{s}': 1}, '7a7050', CAMO, .9, off=.030, full=True, n=18, m=6, rim=0, shape=lambda T, Z: .008 * np.sin(T * 11 + Z * 4)); o = t['A'] + t['y'] * t['L'] * .62 + V(SIDE[s] * .092, 0, .0); m.box(o, (.035, .15, .12), f'thigh_{s}', '7a7050', CAMO, .9, bevel=.4)
def trooper():
    m = Work(B); under_(m, '7a7050', '7a7050'); vest(m); f = head(m, '4c4a44'); goggles(m, f); helmet(m); belts(m); pack(m)
    for s in 'lr': pads(m, s); patch(m, s)
    return m
def scout():
    m = Work(B); under_(m, '6a6c62', '7a7050'); vest(m, '74776a'); f = head(m, '6e6654'); goggles(m, f); cap(m); scarf(m, 'a08e6a'); belts(m)
    for s in 'lr': pads(m, s, '3c3a30'); patch(m, s)
    return m
if __name__ == '__main__': smith.U = fists(under(.24)); save(OUT + '/folk.txt', {k: f().finish() for k, f in dict(trooper=trooper, scout=scout).items()}, dict(bones=B.names))
