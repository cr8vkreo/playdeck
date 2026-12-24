# Swords and kitchen knives of our own, built from measurements of how such things are really made: a blade is a cross
# section carried along a line, with a spine, a ground edge and a tip; everything else is turned, bent or cut from plate.
# The hand is at the origin, the blade goes up +y, the edge looks along -x (a sword with two edges has them on both sides).
#   python blades.py OUT.txt [PICTURE.obj folder]
import sys, json, zlib, base64, numpy as np
STEEL, IRON, BRASS, WOOD, LEATHER, CLOTH, BLACK = range(7); PI = np.pi
def V(*a): return np.array(a, float)
def ss(a, b, x): t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)
class Thing:
    def __init__(s, **k): s.P, s.F, s.U, s.M, s.C = [], [], [], [], []; s.n = 0; s.k = k
    def add(s, P, F, U, mat, col): s.P.append(np.asarray(P, float).reshape(-1, 3)); s.U.append(np.asarray(U, float).reshape(-1, 2)); s.F.append(np.asarray(F) + s.n); s.M += [mat] * len(F); s.C.append(np.tile([int(col[i:i + 2], 16) / 255 for i in (0, 2, 4)], (len(s.P[-1]), 1))); s.n += len(s.P[-1])
    def skin(s, R, mat, col='ffffff', caps=(True, True), unit=.25):          # rings of points, each the same number, closed round
        R = np.asarray(R, float); n, m = R.shape[:2]; a = np.arange(n - 1)[:, None] * (m + 1); b = np.arange(m)[None]; q = (a + b).ravel(); Q = np.concatenate([R, R[:, :1]], 1); round_ = np.concatenate([np.zeros((n, 1)), np.cumsum(np.linalg.norm(np.diff(Q, axis=1), axis=-1), 1)], 1); long = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(R.mean(1), axis=0), axis=-1))])
        s.add(Q, np.concatenate([np.stack([q, q + 1, q + m + 2], 1), np.stack([q, q + m + 2, q + m + 1], 1)]), np.stack([round_ / unit, np.repeat(long[:, None], m + 1, 1) / unit], -1), mat, col)
        for k, c in ((0, caps[0]), (-1, caps[1])):
            if c: p = np.concatenate([R[k], [R[k].mean(0)]]); i = np.arange(m); t = np.stack([i, np.full(m, m), (i + 1) % m], 1); s.add(p, t[:, ::-1] if k else t, p[:, [0, 2]] / unit, mat, col)
    def rod(s, P, r, mat, col='ffffff', n=10, flat=1.0, closed=False, up=(0, 0, 1)):          # round bar along a line; flat < 1 presses it along `up`
        P = np.asarray(P, float); r = np.broadcast_to(r, len(P)); T = np.gradient(P, axis=0) if not closed else np.roll(P, -1, 0) - np.roll(P, 1, 0); T /= np.linalg.norm(T, axis=1, keepdims=True); X = np.cross(np.broadcast_to(V(*up), T.shape), T); X /= np.linalg.norm(X, axis=1, keepdims=True); Z = np.cross(T, X); a = np.linspace(0, 2 * PI, n, endpoint=False)
        R = P[:, None] + r[:, None, None] * (np.cos(a)[None, :, None] * X[:, None] + flat * np.sin(a)[None, :, None] * Z[:, None]); s.skin(np.concatenate([R, R[:1]]) if closed else R, mat, col, (not closed,) * 2)
    def turned(s, prof, mat, col='ffffff', n=14, oval=1.0):          # [radius, height] turned round the grip, pressed flat along z
        a = np.linspace(0, 2 * PI, n, endpoint=False); s.skin([[(r * np.cos(-t), y, r * oval * np.sin(-t)) for t in a] for r, y in prof], mat, col)
    def plate(s, line, th, mat, col='ffffff', bevel=.0015):          # an outline in the x,y plane, cut from plate, its edges broken
        L = np.asarray(line, float); area = np.sum(L[:, 0] * np.roll(L[:, 1], -1) - np.roll(L[:, 0], -1) * L[:, 1]); L = L if area > 0 else L[::-1]; e = np.roll(L, -1, 0) - L; e /= np.linalg.norm(e, axis=1, keepdims=True); nrm = np.stack([e[:, 1], -e[:, 0]], 1); m = nrm + np.roll(nrm, 1, 0); m /= np.maximum(np.linalg.norm(m, axis=1, keepdims=True), .35); inn = L - m * bevel; h = th / 2
        ring = lambda q, z: np.concatenate([q, np.full((len(q), 1), z)], 1); s.skin([ring(inn, -h), ring(L, -h + bevel), ring(L, h - bevel), ring(inn, h)], mat, col, (False, False)); t = ears(inn); n = len(inn); s.add(ring(inn, h), t, inn / .25, mat, col); s.add(ring(inn, -h), t[:, ::-1], inn / .25, mat, col)
    def two(s, y0, L, w0, w1, th, mat=STEEL, col='ffffff', tip=.06, ridge=1.0, fuller=0.0, n=14, wave=0.0):          # two edges; ridge along the middle or a groove in it
        t = np.concatenate([np.linspace(0, 1 - tip / L, n - 5), 1 - tip / L * (1 - np.array([.28, .55, .78, .93, 1.0]))]); q = np.clip((t - (1 - tip / L)) / (tip / L), 0, 1); w = (w0 + (w1 - w0) * t) * np.sqrt(np.clip(1 - q ** 1.8, 0, 1)) + .0006; h = th * (1 - .35 * t) * np.sqrt(np.clip(1 - q ** 2, 0, 1)) + .0004; x = wave * np.sin(t * 9)
        S = [(-1, .02), (-.72, .52), (-.24, 1 if not fuller else .92), (0, ridge if not fuller else 1 - fuller), (.24, 1 if not fuller else .92), (.72, .52), (1, .02)]; S = S + [(a, -b) for a, b in S[1:-1][::-1]]
        if not fuller: S = [(a, np.sign(b) * min(abs(b), ridge * (1 - abs(a) * .93))) for a, b in S]
        s.skin([[(x[i] + a * w[i] / 2, y0 + t[i] * L, b * h[i] / 2) for a, b in S] for i in range(len(t))], mat, col, (True, True))
    def one(s, y, edge, spine, th, mat=STEEL, col='ffffff', grind=.5, thin=.45):          # one edge: x of edge and spine at every y; grind: share of the width that is ground
        y, e, b = (np.asarray(q, float) for q in (y, edge, spine)); k = np.nonzero(b - e < .0008)[0]; k = k[k > 3]
        if len(k): y, e, b = (np.append(q[:k[0]], q[k[0] - 1] + (q[k[0]] - q[k[0] - 1]) * f) for q in (y, e, b) for f in [((b - e)[k[0] - 1] - .0008) / max((b - e)[k[0] - 1] - (b - e)[k[0]], 1e-9)])          # edge and back meet: that is the tip
        t = np.linspace(0, 1, len(y)); h = th * (1 - (1 - thin) * t); w = b - e; g = e + w * grind; hh = np.minimum(h, np.maximum(w, .0002) * .8)
        s.skin([[(e[i], y[i], .0001), (g[i], y[i], hh[i] / 2), (b[i] - .0006, y[i], hh[i] / 2), (b[i], y[i], hh[i] * .3), (b[i], y[i], -hh[i] * .3), (b[i] - .0006, y[i], -hh[i] / 2), (g[i], y[i], -hh[i] / 2), (e[i], y[i], -.0001)] for i in range(len(y))], mat, col)
    def done(s):
        P, F, U, C, M = np.concatenate(s.P), np.concatenate(s.F), np.concatenate(s.U), np.concatenate(s.C), np.array(s.M); fn = np.cross(P[F[:, 1]] - P[F[:, 0]], P[F[:, 2]] - P[F[:, 0]]); ar = np.linalg.norm(fn, axis=1); ok = ar > 1e-12; F, fn, M, ar = F[ok], fn[ok], M[ok], ar[ok]; u = fn / ar[:, None]
        _, w = np.unique(np.round(P, 6), axis=0, return_inverse=True); w = w.ravel(); at = {}
        for i, f in enumerate(F):
            for v in f: at.setdefault((w[v], M[i]), []).append(i)
        key, src, N, G = {}, [], [], np.zeros_like(F)
        for i, f in enumerate(F):
            for j, v in enumerate(f):
                l = np.array(at[w[v], M[i]]); n = fn[l[u[l] @ u[i] > .80]].sum(0); n /= np.linalg.norm(n); k = (v, M[i], *np.round(n, 2))
                if k not in key: key[k] = len(src); src.append(v); N.append(n)
                G[i, j] = key[k]
        return P[src], np.array(N), U[src], C[src], G, M
def ears(L):          # an outline into triangles
    I = list(range(len(L))); out = []; cr = lambda a, b, c: (b[0] - a[0]) * (c[1] - a[1]) - (b[1] - a[1]) * (c[0] - a[0])
    while len(I) > 3:
        best = None
        for k in range(len(I)):
            a, b, c = L[I[k - 1]], L[I[k]], L[I[(k + 1) % len(I)]]; z = cr(a, b, c)
            if z <= 1e-13 or any(cr(a, b, L[q]) > 0 and cr(b, c, L[q]) > 0 and cr(c, a, L[q]) > 0 for q in I if q not in (I[k - 1], I[k], I[(k + 1) % len(I)])): continue
            q = z / max(np.linalg.norm(a - c), 1e-9) ** 1.0; best = max(best, (q, k)) if best else (q, k)
        k = best[1] if best else 0
        if best: out.append((I[k - 1], I[k], I[(k + 1) % len(I)]))
        I.pop(k)
    return np.array(out + [tuple(I)])
def curve(*p, n=24):          # a smooth line through points
    p = np.array(p, float); d = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(p, axis=0), axis=1))]); t = np.linspace(0, d[-1], n); m = np.gradient(p, d, axis=0); i = np.clip(np.searchsorted(d, t) - 1, 0, len(d) - 2); h = (d[i + 1] - d[i])[:, None]; u = ((t - d[i])[:, None]) / h
    return (2 * u ** 3 - 3 * u ** 2 + 1) * p[i] + (u ** 3 - 2 * u ** 2 + u) * h * m[i] + (-2 * u ** 3 + 3 * u ** 2) * p[i + 1] + (u ** 3 - u ** 2) * h * m[i + 1]
def mirror(L): L = np.asarray(L, float); return np.concatenate([L, (L * V(-1, 1))[::-1]])
def wrapped(m, y0, y1, r, col, mat=CLOTH, turns=9, oval=.72, core='241c18'):          # cord wound round a grip
    m.turned([[r * .96, y0], [r, (y0 + y1) / 2], [r * .96, y1]], WOOD, core, 12, oval); t = np.linspace(0, 1, turns * 12); a = t * turns * 2 * PI
    m.rod(np.stack([np.cos(a) * (r + .0004), y0 + (y1 - y0) * (.03 + .94 * t), np.sin(a) * (r + .0004) * oval], -1), (y1 - y0) / turns * .46, mat, col, 5, .55, up=(0, 1, 0.01))
def tassel(m, y, col, L=.20, x=.0):
    m.rod(curve((x, y, 0), (x + .012, y - .02, .004), (x + .014, y - .05, 0), n=8), .0016, CLOTH, col, 5); m.rod([(x + .014, y - .048, 0), (x + .014, y - .054, 0), (x + .014, y - .066, 0), (x + .014, y - .071, 0)], [.004, .0075, .0075, .004], CLOTH, col, 8); g = np.random.default_rng(3)
    for k in range(9): a = k * 2.4; d = V(np.cos(a), 0, np.sin(a)); m.rod(curve(V(x + .014, y - .068, 0) + d * .004, V(x + .014, y - .068 - L * .5, 0) + d * .011, V(x + .014, y - .068 - L * g.uniform(.88, 1), 0) + d * .010, n=5), [.0028, .0034, .0032, .0028, .0008], CLOTH, col, 4)
def things():
    o = {}
    # ---- swords
    m = o['jian'] = Thing(name='Straight sword', long=.76, two=True); m.two(.100, .76, .031, .023, .0068, tip=.045); wing = curve((.0, .070), (.020, .071), (.040, .062), (.052, .068), (.050, .080), (.030, .092), (.014, .106), (.0, .109), n=16); m.plate(mirror(wing[1:-1])[:], .017, BRASS); wrapped(m, -.058, .070, .0142, '7a1f1c', turns=13); m.turned([[.014, -.058], [.017, -.062], [.018, -.070], [.024, -.082], [.022, -.094], [.012, -.101], [.004, -.103]], BRASS, oval=.55); tassel(m, -.100, 'a01f1c')
    m = o['wide'] = Thing(name='Bronze age sword', long=.58, two=True); m.two(.095, .58, .058, .036, .0105, BRASS, 'c9b27a', tip=.10); m.plate(mirror([(.004, .078), (.034, .074), (.038, .082), (.034, .096), (.004, .106)]), .020, BRASS, 'a88a4c'); m.turned([[.0125, -.062], [.0125, .078]], BRASS, 'a88a4c', 12, .8); [m.turned([[.0125, y - .006], [.0185, y - .002], [.0185, y + .002], [.0125, y + .006]], BRASS, 'c9b27a', 14, .85) for y in (-.018, .026)]; m.turned([[.012, -.060], [.022, -.066], [.030, -.070], [.030, -.075], [.012, -.075]], BRASS, 'a88a4c', 16)
    m = o['dao'] = Thing(name='Curved sabre', long=.70, two=False); t = 1 - (1 - np.linspace(0, 1, 26)) ** 1.7; bend = -.075 * t ** 2.1 + .010 * np.sin(t * PI); wide = .034 + .020 * ss(.25, .78, t); wide = np.where(t > .80, wide * np.sqrt(np.clip(1 - np.clip((t - .80) / .20, 0, 1) ** 2.2, 0, 1)), wide) + .0006; back = .017 - bend * -1 * 1.0; m.one(.098 + t * .70, back - wide, back, .0072, grind=.62); m.turned([[.010, .078], [.040, .080], [.043, .086], [.040, .092], [.010, .094]], IRON, oval=.72, n=18); g = curve((0, -.075, 0), (.006, -.03, 0), (0, .03, 0), (0, .078, 0), n=10); m.rod(g, .0135, WOOD, '2a1c16', 10, .72); tt = np.linspace(0, 1, 100); a = tt * 11 * 2 * PI; c = np.stack([np.interp(tt, np.linspace(0, 1, 10), g[:, k]) for k in range(3)], -1); m.rod((c + np.stack([np.cos(a) * .0135, 0 * a, np.sin(a) * .0098], -1))[4:-4], .0058, CLOTH, '1c1a1c', 5, .5, up=(0, 1, .01)); an = np.linspace(0, 2 * PI, 18, endpoint=False); m.rod(np.stack([.020 * np.cos(an), -.098 + .021 * np.sin(an), 0 * an], -1), .0042, IRON, n=7, closed=True)
    m = o['short'] = Thing(name='Short sword', long=.40, two=True); m.two(.080, .40, .044, .040, .0080, tip=.11, fuller=.35); m.plate(mirror([(.003, .064), (.040, .062), (.046, .070), (.040, .078), (.003, .082)]), .016, IRON); m.turned([[.013, -.055], [.0155, -.030], [.0135, 0], [.0155, .03], [.013, .065]], LEATHER, '5a3a26', 14, .8); m.turned([[.012, -.053], [.020, -.060], [.0235, -.072], [.018, -.085], [.004, -.089]], IRON, oval=.7)
    m = o['needle'] = Thing(name='Slender sword', long=.86, two=True); m.two(.110, .86, .022, .010, .0085, tip=.03); m.turned([[.009, .092], [.018, .096], [.024, .099], [.018, .103], [.009, .112]], BRASS, oval=.8); m.turned([[.0115, -.085], [.0125, 0], [.0105, .094]], WOOD, '3a1c14', 8, .85); m.turned([[.0115, -.083], [.016, -.086], [.016, -.098], [.010, -.103]], BRASS, oval=.85)
    m = o['twin'] = Thing(name='Butterfly sword', long=.34, two=False); y = 1 - (1 - np.linspace(0, 1, 22)) ** 1.5; ed = -.036 - .012 * ss(0, .7, y) + .064 * np.clip((y - .76) / .24, 0, 1) ** 1.9; m.one(.070 + y * .34, ed, .018 - .003 * ss(.8, 1, y), .0062, grind=.42); m.turned([[.0125, -.052], [.0145, 0], [.0125, .062]], WOOD, '5b2c1a', 12, .78); m.plate([(-.050, .062), (.020, .062), (.020, .072), (-.050, .072)], .020, BRASS); m.rod(curve((-.046, .066, 0), (-.052, .03, 0), (-.052, -.03, 0), (-.030, -.062, 0), (.002, -.060, 0), n=16), .0048, BRASS, n=8, flat=.7); m.rod(curve((.016, .070, 0), (.034, .080, 0), (.036, .104, 0), (.032, .112, 0), n=9), np.linspace(.0045, .002, 9), BRASS, n=7); m.turned([[.013, -.050], [.016, -.058], [.012, -.066]], BRASS, oval=.8)
    # ---- the kitchen
    def grip(m, y0, y1, col, w=.0115, x=.004, rivets=3, heel=.0, mat=WOOD):          # two scales on a full tang, held by rivets
        n = 12; t = np.linspace(0, 1, n); belly = w * (1 + .16 * np.sin(t * PI * 1.0) - .10 * np.sin(t * 2 * PI)); c = x + heel * (1 - t) ** 2; a = np.linspace(0, 2 * PI, 12, endpoint=False); sq = lambda v: np.sign(v) * np.abs(v) ** .62; k = np.where((t == 0) | (t == 1), .8, 1)
        for sd in (-1, 1): m.skin([[(c[i] + sq(np.cos(q)) * belly[i] * k[i], y0 + (y1 - y0) * t[i], sd * .0052 + sq(np.sin(-q)) * .0040 * k[i]) for q in a] for i in range(n)], mat, col)
        m.plate([(c[i] - belly[i] - .0004, y0 + (y1 - y0) * t[i]) for i in range(n)] + [(c[i] + belly[i] + .0004, y0 + (y1 - y0) * t[i]) for i in range(n)][::-1], .0026, STEEL, bevel=.0004)
        for r in np.linspace(.16, .84, rivets): p = y0 + (y1 - y0) * r; cc = np.interp(r, t, c); an = np.linspace(0, 2 * PI, 10, endpoint=False); m.skin([[(cc + q * np.cos(-w_), p + q * np.sin(-w_), z) for w_ in an] for q, z in ((.0032, -.0097), (.0034, -.0092), (.0034, .0092), (.0032, .0097))][::-1], BRASS)
    def knife(key, name, L, edge, spine, col, th=.0024, y0=.068, grind=.92, bolster=True, back=.066, rivets=3, n=20, heel=0.0, w=.0115, mat=WOOD, x=.004):
        m = o[key] = Thing(name=name, long=L, two=False); t = np.linspace(0, 1, n) if n > 40 else 1 - (1 - np.linspace(0, 1, n + 6)) ** 1.5; m.one(y0 + t * L, edge(t), spine(t), th, grind=grind, thin=.4); grip(m, -.062, back, col, w, x, rivets, heel, mat)
        if bolster: m.skin([[(x + np.sign(np.cos(q)) * abs(np.cos(q)) ** .6 * w * k, back + d, np.sign(np.sin(-q)) * abs(np.sin(q)) ** .6 * h) for q in np.linspace(0, 2 * PI, 12, endpoint=False)] for d, k, h in ((-.002, 1.0, .0094), (.001, 1.02, .0094), (.007, .98, .0050), (.010, .95, .0018))], STEEL)
        return m
    knife('chef', "Chef's knife", .21, lambda t: -.034 + .049 * ss(.30, 1.12, t) ** 1.25, lambda t: .014 - .003 * t - .002 * ss(.7, 1, t), '2b2320')
    knife('santoku', 'Santoku', .175, lambda t: -.031 + .022 * ss(.45, 1.1, t) ** 1.5, lambda t: .014 - .030 * np.clip((t - .72) / .28, 0, 1) ** 2.4, '8a5a34', bolster=False, rivets=0)
    knife('cleaver', 'Cleaver', .185, lambda t: -.076 + .004 * (2 * t - 1) ** 2, lambda t: .014 - .001 * t, '6a4428', th=.0042, grind=.30, rivets=3)
    knife('chopper', 'Vegetable cleaver', .20, lambda t: -.064 + .010 * ss(.55, 1.15, t) ** 2, lambda t: .013 + 0 * t, '1e1c1e', th=.0022, mat=BLACK)
    knife('paring', 'Paring knife', .085, lambda t: -.011 + .017 * ss(.35, 1.1, t) ** 1.2, lambda t: .009 - .001 * t, '2b2320', w=.0092, x=.002, rivets=2, back=.050, y0=.052)
    knife('boning', 'Boning knife', .155, lambda t: -.010 - .004 * np.sin(t * PI * 1.1) + .024 * ss(.60, 1.02, t) ** 1.3, lambda t: .012 + .006 * t ** 2, '1e1c1e', w=.0108, x=.003, mat=BLACK, rivets=2)
    knife('bread', 'Bread knife', .24, lambda t: -.018 + .0022 * np.abs(np.sin(t * PI * 13)) + .030 * np.clip((t - .90) / .10, 0, 1) ** 2, lambda t: .013 + 0 * t, '8a5a34', n=80, grind=.35)
    knife('slicer', 'Long slicer', .27, lambda t: -.014 + .026 * np.clip((t - .80) / .20, 0, 1) ** 2, lambda t: .012 - .002 * t, '3a2018', th=.0019)
    # ---- what else is at hand in a fight indoors
    m = o['pipe'] = Thing(name='Steel pipe', long=.62, two=False); a = np.linspace(0, 2 * PI, 14, endpoint=False); ring = lambda r, y: [(r * np.cos(-q), y, r * np.sin(-q)) for q in a]; m.skin([ring(.0135, -.10), ring(.0165, -.10), ring(.0165, .62), ring(.0135, .62), ring(.0135, .56)], IRON, caps=(False, True)); m.skin([ring(.0135, -.04), ring(.0135, -.10)], IRON, '555555', (True, False)); m.skin([ring(.0166, .56), ring(.021, .56), ring(.021, .60), ring(.0166, .60)], IRON, caps=(False, False))
    m = o['staff'] = Thing(name='Staff', long=.95, two=False); m.rod([(0, y, 0) for y in np.linspace(-.85, .95, 9)], [.0135, .0145, .015, .0155, .0155, .0155, .015, .0145, .0135], WOOD, 'a9743f', 12); [m.turned([[.0145, y], [.0158, y + .004], [.0158, y + .036], [.0145, y + .040]], IRON) for y in (-.86, .92)]
    m = o['bat'] = Thing(name='Wooden bat', long=.62, two=False); m.turned([[.010, -.135], [.022, -.134], [.025, -.126], [.020, -.117], [.0135, -.108], [.0125, -.05], [.0135, .05], [.018, .18], [.026, .33], [.0315, .46], [.033, .56], [.032, .63], [.026, .665], [.012, .680]], WOOD, 'c08d55', 18); m.turned([[.0128, -.105], [.0140, -.102], [.0140, .062], [.0140, .066]], CLOTH, '26262a', 16)
    return o
if __name__ == '__main__':
    out, T = {}, things(); raw = b''; index = {}
    for k, m in T.items():
        P, N, U, C, G, M = m.done(); parts = []
        order = np.argsort(M, kind='stable'); G, M = G[order], M[order]
        e = P[G].reshape(-1, 3, 3); vol = np.einsum('ij,ij->i', e[:, 0], np.cross(e[:, 1], e[:, 2])).sum() / 6
        for s in np.unique(M): parts.append([int(s), int((M < s).sum()), int((M == s).sum())])
        b = P.astype('<f4').tobytes() + N.astype('<f4').tobytes() + U.astype('<f4').tobytes() + np.round(C * 255).astype('u1').tobytes() + G.astype('<u2').tobytes()
        index[k] = dict(m.k, at=len(raw), points=len(P), faces=len(G), parts=parts, low=float(np.round(P[:, 1].min(), 3)), high=float(np.round(P[:, 1].max(), 3))); raw += b; print(f'{k:8s} {m.k["name"]:20s} {len(P):5d} points {len(G):5d} faces  {P[:, 1].min():.3f} .. {P[:, 1].max():.3f}  inside {vol * 1e6:7.1f} cm3')
        assert vol > 0, k
    open(sys.argv[1], 'w').write(json.dumps(index) + '\n' + base64.b64encode(zlib.compress(raw, 9)).decode() + '\n'); print(len(raw), 'bytes')
