# Shapes for the smith: every plate follows the body it is made for.
import json
import numpy as np
from scipy.spatial import cKDTree
V = lambda *a: np.array(a, float)
unit = lambda a: a / np.maximum(np.linalg.norm(a, axis=-1, keepdims=True), 1e-9)
ss = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((np.asarray(x, float) - a) / (b - a), 0, 1))
def hexa(s): return np.array([int(s[i:i + 2], 16) / 255 for i in (0, 2, 4)])
# What a surface is, for the shader: 0 cloth, 1 leather, 2 steel, 3 mail, 4 bone, 5 glow, 6 hair, 7 wood
CLOTH, LEATHER, STEEL, MAIL, BONE, GLOW, HAIR, WOOD = range(8)

class Body:
    def __init__(s, path):
        d = json.load(open(path)); s.names = d['bones']; s.v = np.array(d['v']); s.f = np.array(d['f']).reshape(-1, 3)
        s.rest = np.array(d['rest']).reshape(-1, 4, 3); s.at = {n: s.rest[i][3] for i, n in enumerate(s.names)}
        s.w = np.zeros((len(s.v), len(s.names)))
        for i, l in enumerate(d['w']):
            for b, g in l: s.w[i, b] = g
        s.main = s.w.argmax(1); s.tree = cKDTree(s.v)
    def i(s, n): return s.names.index(n)
    def of(s, *names): return np.isin(s.main, [s.i(n) for n in names])

class Work:
    """One figure or thing on the bench."""
    def __init__(s, body=None): s.b = body; s.P, s.W, s.C, s.K, s.F, s.G, s.n = [], [], [], [], [], [], 0; s.part = 0
    def weights(s, w, n):
        out = np.zeros((n, len(s.b.names) if s.b else 1))
        if not s.b: out[:, 0] = 1; return out
        if isinstance(w, str): out[:, s.b.i(w)] = 1
        elif isinstance(w, dict):
            for k, g in w.items(): out[:, s.b.i(k)] = g
        else: return w
        return out / out.sum(1, keepdims=True)
    def add(s, P, F, w, col, kind, rough=.5, away=None):
        """away: a direction for every point that leads out of the thing; turns the faces the right way."""
        P = np.asarray(P, float).reshape(-1, 3); F = np.asarray(F)
        if away is not None:
            n = np.cross(P[F[:, 1]] - P[F[:, 0]], P[F[:, 2]] - P[F[:, 0]])
            if (n * np.asarray(away, float).reshape(-1, 3)[F].mean(1)).sum() < 0: F = F[:, ::-1]
        c = np.broadcast_to(hexa(col) if isinstance(col, str) else col, (len(P), 3))
        s.P.append(P); s.W.append(s.weights(w, len(P))); s.C.append(c); s.K.append(np.tile([kind, rough], (len(P), 1))); s.F.append(np.asarray(F) + s.n); s.G.append(np.full(len(F), s.part)); s.part += 1; s.n += len(P)
    def grid(s, P, w, col, kind, rough=.5, around=False, lip=0.0, into=None, away=None):
        """P[rows][cols]. lip: how far the edges turn in, towards `into` (points or a direction per point)."""
        P = np.asarray(P, float); r, c = P.shape[:2]; A = np.broadcast_to(-into if away is None else away, P.shape) if away is not None or into is not None else None; W = None if isinstance(w, (str, dict)) else np.asarray(w).reshape(r, c, -1)
        if lip:
            D = unit(into) * lip if into is not None else np.zeros_like(P)
            row = lambda i: P[i] + D[i]
            P2 = np.concatenate([row(0)[None], P, row(-1)[None]])
            if W is not None: W = np.concatenate([W[:1], W, W[-1:]])
            A = np.concatenate([A[:1], A, A[-1:]])
            if not around:
                D2 = np.concatenate([D[:1], D, D[-1:]]); P2 = np.concatenate([P2[:, :1] + D2[:, :1], P2, P2[:, -1:] + D2[:, -1:]], 1)
                if W is not None: W = np.concatenate([W[:, :1], W, W[:, -1:]], 1)
                A = np.concatenate([A[:, :1], A, A[:, -1:]], 1)
            P = P2; r, c = P.shape[:2]
        i = np.arange(r * c).reshape(r, c); n = np.roll(i, -1, 1) if around else None
        a, b, d, e = (i[:-1], n[:-1], i[1:], n[1:]) if around else (i[:-1, :-1], i[:-1, 1:], i[1:, :-1], i[1:, 1:])
        F = np.stack([np.stack([a, b, e], -1), np.stack([a, e, d], -1)], 2).reshape(-1, 3)
        s.add(P, F, w if W is None else W.reshape(-1, W.shape[-1]), col, kind, rough, A)
    def lathe(s, prof, at, up, w, col, kind, rough=.5, n=20, ref=None, squash=(1, 1), arc=None):
        """prof: [[radius, height]...]"""
        up = unit(V(*up)); ref = V(*(ref or ((0, 0, -1) if abs(up[2]) < .9 else (0, 1, 0)))); ref = unit(ref - up * ref.dot(up)); side = np.cross(up, ref); prof = np.array(prof, float)
        a = np.linspace(0, 2 * np.pi, n, endpoint=False) if arc is None else np.linspace(*arc, n)
        ring = np.cos(a)[:, None] * ref * squash[0] + np.sin(a)[:, None] * side * squash[1]
        O = prof[:, 0][:, None, None] * ring[None] + (prof[:, 1] - prof[:, 1].mean())[:, None, None] * up * .5
        s.grid(V(*at) + prof[:, 1][:, None, None] * up + prof[:, 0][:, None, None] * ring[None], w, col, kind, rough, around=arc is None, away=O)
    def ball(s, at, r, w, col, kind, rough=.5, n=12, turn=None):
        t = np.linspace(0, np.pi, n // 2 + 2)[:, None]; a = np.linspace(0, 2 * np.pi, n, endpoint=False)[None]
        P = np.stack([np.sin(t) * np.cos(a), np.cos(t) * np.ones_like(a), -np.sin(t) * np.sin(a)], -1) * np.broadcast_to(r, 3)
        P = P if turn is None else P @ turn.T; s.grid(P + V(*at), w, col, kind, rough, around=True, away=P)
    def tube(s, pts, r, w, col, kind, rough=.5, n=8, caps=True, closed=False):
        p = np.array(pts, float); r = np.broadcast_to(r, len(p)).astype(float); t = unit(np.gradient(p, axis=0)) if not closed else unit(np.roll(p, -1, 0) - np.roll(p, 1, 0))
        u = np.zeros_like(p); q = V(0, 1, 0) if abs(t[0][1]) < .8 else V(1, 0, 0); u[0] = unit(q - t[0] * q.dot(t[0]))
        for i in range(1, len(p)): u[i] = unit(u[i - 1] - t[i] * u[i - 1].dot(t[i]))
        a = np.linspace(0, 2 * np.pi, n, endpoint=False); x = np.cross(t, u)
        P = p[:, None] + (np.cos(a)[None, :, None] * u[:, None] + np.sin(a)[None, :, None] * x[:, None]) * r[:, None, None]
        O = P - p[:, None]
        if closed: P = np.concatenate([P, P[:1]]); O = np.concatenate([O, O[:1]])
        elif caps: P = np.concatenate([np.repeat(p[:1, None], n, 1), P, np.repeat(p[-1:, None], n, 1)]); O = np.concatenate([np.repeat(-t[:1, None], n, 1) * .001, O, np.repeat(t[-1:, None], n, 1) * .001])
        if not isinstance(w, (str, dict)): w = np.repeat(np.concatenate([w[:1], w, w[-1:]]) if caps and not closed else np.concatenate([w, w[:1]]) if closed else w, n, 0)
        s.grid(P, w, col, kind, rough, around=True, away=O)
    def box(s, at, size, w, col, kind, rough=.5, turn=None, bevel=.18):
        q = np.array([[x, y, z] for x in (-1, 1) for y in (-1, 1) for z in (-1, 1)], float); h = np.array(size, float) / 2; k = min(h) * bevel * 2; P = []; F = []
        faces = [((0, 1, 2), 1), ((1, 2, 0), 1), ((2, 0, 1), 1)]
        idx = {}
        for c, corner in enumerate(q):
            for a in range(3): p = corner * (h - k); p[a] = corner[a] * h[a]; idx[c, a] = len(P); P.append(p)
        name = lambda x, y, z: int((x > 0) * 4 + (y > 0) * 2 + (z > 0))
        for a in range(3):
            b, c = (a + 1) % 3, (a + 2) % 3
            for sg in (-1, 1):
                l = []
                for i, j in ((-1, -1), (1, -1), (1, 1), (-1, 1)): v = [0, 0, 0]; v[a], v[b], v[c] = sg, i, j; l.append(idx[name(*v), a])
                F += [[l[0], l[1], l[2]], [l[0], l[2], l[3]]] if sg > 0 else [[l[0], l[2], l[1]], [l[0], l[3], l[2]]]
        for c1 in range(8):
            x = q[c1]; t = [idx[c1, 0], idx[c1, 1], idx[c1, 2]]; F.append(t if x.prod() > 0 else t[::-1])
            for a in range(3):
                y = x.copy(); y[a] *= -1; c2 = name(*y)
                if c2 > c1:
                    b, c = (a + 1) % 3, (a + 2) % 3; l = [idx[c1, b], idx[c2, b], idx[c2, c], idx[c1, c]]; n = x.copy(); n[a] = 0
                    m = np.cross(P[l[1]] - P[l[0]], P[l[2]] - P[l[0]]); l = l if m.dot(n) > 0 else l[::-1]; F += [[l[0], l[1], l[2]], [l[0], l[2], l[3]]]
        P = np.array(P); s.add((P if turn is None else P @ np.asarray(turn).T) + V(*at), F, w, col, kind, rough)
    # ---- plates on the body
    def limb(s, bone, child, ref, order=3):
        """Radius of the body round a bone, smoothed: r(t, angle)."""
        b = s.b; A, B = b.at[bone], b.at[child]; L = np.linalg.norm(B - A); y = (B - A) / L; ref = V(*ref); r = unit(ref - y * ref.dot(y)); x = np.cross(y, r)
        q = b.v[b.of(bone) | (b.of(child) if 'foot' in child else False)] - A; t = q @ y / L; a = np.arctan2(q @ x, q @ r); d = np.hypot(q @ x, q @ r)
        rows = np.linspace(0, 1, 9); K = []
        for t0 in rows:
            m = np.exp(-((t - t0) / .08) ** 2) + 1e-6; M = np.stack([np.ones_like(a)] + [g(k * a) for k in range(1, order + 1) for g in (np.cos, np.sin)], 1)
            K.append(np.linalg.solve((M * m[:, None]).T @ M + np.eye(M.shape[1]) * .02 * m.sum(), (M * m[:, None]).T @ d))
        K = np.array(K)
        def f(t, a):
            c = np.stack([np.interp(np.clip(t, 0, 1), rows, K[:, j]) for j in range(K.shape[1])], -1); M = np.stack([np.ones_like(a)] + [g(k * a) for k in range(1, order + 1) for g in (np.cos, np.sin)], -1); return (c * M).sum(-1)
        return dict(A=A, y=y, r=r, x=x, L=L, f=f)
    def sheath(s, L, t, arc, w, col, kind, rough=.4, off=.012, shape=None, n=18, rim=.005, m=9, full=False, lip=.012):
        """A plate round part of a limb, with rolled rims. shape(T, U) adds to the radius: T along 0..1, U across -1..1."""
        e = .035; T = np.concatenate([[0, e * .5, e, e * 1.6], np.linspace(.13, .87, m), [1 - e * 1.6, 1 - e, 1 - e * .5, 1]]); roll = np.concatenate([[.7, 1, .8, 0], np.zeros(m), [0, .8, 1, .7]]) * rim
        a = np.linspace(arc[0], arc[1], n, endpoint=not full); U = np.linspace(-1, 1, n); tt = t[0] + (t[1] - t[0]) * T
        TT, AA = np.meshgrid(tt, a, indexing='ij'); R = L['f'](TT, AA) + off + roll[:, None]
        if shape: R = R + shape(*np.meshgrid(T, U, indexing='ij'))
        D = np.cos(AA)[..., None] * L['r'] + np.sin(AA)[..., None] * L['x']; P = L['A'] + TT[..., None] * L['L'] * L['y'] + D * R[..., None]
        s.grid(P, w(TT, AA) if callable(w) else w, col, kind, rough, around=full, lip=lip, into=-D)
    def torso(s):
        """Half widths of the trunk by height, as a rounded box."""
        b = s.b; q = b.v[b.of('pelvis', 'spine_01', 'spine_02', 'spine_03') ]; ys = np.linspace(.86, 1.46, 25); X, F, B = [], [], []
        for y in ys: m = np.abs(q[:, 1] - y) < .025; p = q[m]; X.append(np.percentile(np.abs(p[:, 0]), 96)); c = p[np.abs(p[:, 0]) < .11]; F.append(-np.percentile(c[:, 2], 4)); B.append(np.percentile(c[:, 2], 96))
        sm = lambda a: np.convolve(np.pad(a, 2, 'edge'), [.1, .2, .4, .2, .1], 'valid'); X, F, B = sm(np.minimum(X, .20)), sm(F), sm(B)
        def f(y, a, p=2.4):
            x, fr, ba = np.interp(y, ys, X), np.interp(y, ys, F), np.interp(y, ys, B); c, q = np.cos(a), np.sin(a); mid = (ba - fr) / 2; dz = (ba + fr) / 2
            r = (np.abs(q) ** p + np.abs(c) ** p) ** (-1 / p); return np.stack([q * r * x, y * np.ones_like(a), mid - c * r * dz], -1)
        return f
    def trunk(s, f, y, arc, col, kind, rough=.4, off=.015, shape=None, n=28, rim=.005, m=9, full=True, lip=.012, w=None, power=2.4):
        e = .03; T = np.concatenate([[0, e * .5, e, e * 1.6], np.linspace(.12, .88, m), [1 - e * 1.6, 1 - e, 1 - e * .5, 1]]) if rim else np.linspace(0, 1, m); roll = np.concatenate([[.7, 1, .8, 0], np.zeros(m), [0, .8, 1, .7]]) * rim if rim else np.zeros(m)
        a = np.linspace(arc[0], arc[1], n, endpoint=not full); U = np.linspace(-1, 1, n); Y, AA = np.meshgrid(y[0] + (y[1] - y[0]) * T, a, indexing='ij'); P = f(Y, AA, power); D = unit(np.stack([np.sin(AA), 0 * AA, -np.cos(AA)], -1))
        R = off + roll[:, None] + (shape(*np.meshgrid(T, U, indexing='ij')) if shape else 0); P = P + D * (R[..., None] if np.ndim(R) == 2 else R)
        s.grid(P, s.spine(P) if w is None else w(P) if callable(w) else w, col, kind, rough, around=full, lip=lip, into=-D)
    def spine(s, P):
        y = P[..., 1]; o = np.zeros(P.shape[:-1] + (len(s.b.names),)); h = [('pelvis', .93), ('spine_01', 1.08), ('spine_02', 1.22), ('spine_03', 1.36)]
        for i, (n, c) in enumerate(h):
            g = np.interp(y, [q[1] for q in h], [float(j == i) for j in range(4)]); o[..., s.b.i(n)] = g
        return o
    def skirt(s, f, y0, y1, flare, col, kind, rough=.9, off=.02, n=36, m=8, folds=.012, arc=None, cuts=None, much=.95, seed=0, rag=0.0, lip=0.0):
        g = np.random.default_rng(seed); T = np.linspace(0, 1, m); a = np.linspace(0, 2 * np.pi, n, endpoint=False) if arc is None else np.linspace(*arc, n); TT, AA = np.meshgrid(T, a, indexing='ij'); k = g.integers(7, 12); ph = g.random(3) * 6
        hang = y1 + rag * (np.sin(a * 3 + ph[0]) * .5 + g.uniform(-1, 1, n) * .5); Y = y0 + (hang[None] - y0) * TT; P = f(np.full_like(Y, max(y0, .90)), AA); P[..., 1] = Y
        D = np.stack([np.sin(AA), 0 * AA, -np.cos(AA)], -1); R = off + flare * TT ** 1.15 + folds * TT * (np.sin(AA * k + ph[1]) + .5 * np.sin(AA * (k * 2 + 1) + ph[2])); P = P + D * R[..., None]
        W = np.zeros(P.shape[:-1] + (len(s.b.names),)); th = much * ss(.0, .55, TT); l = ss(.07, -.07, P[..., 0]); W[..., s.b.i('thigh_l')] = th * l * .8; W[..., s.b.i('thigh_r')] = th * (1 - l) * .8; W[..., s.b.i('calf_l')] = th * l * .2 * ss(.75, .45, Y); W[..., s.b.i('calf_r')] = th * (1 - l) * .2 * ss(.75, .45, Y); W[..., 0] = np.clip(1 - W.sum(-1), 0, 1)
        s.grid(P, W, col, kind, rough, around=arc is None, lip=lip, into=-D)
    # ---- done
    def finish(s, crease=42):
        P, W, C, K, F, G = np.concatenate(s.P), np.concatenate(s.W), np.concatenate(s.C), np.concatenate(s.K), np.concatenate(s.F), np.concatenate(s.G)
        q, inv = np.unique(np.round(P, 5), axis=0, return_inverse=True); inv = inv.ravel(); n = np.cross(P[F[:, 1]] - P[F[:, 0]], P[F[:, 2]] - P[F[:, 0]]); ar = np.linalg.norm(n, axis=1); ok = ar > 1e-10; F, n, ar, G = F[ok], n[ok], ar[ok], G[ok]; u = n / ar[:, None]
        corners = {}
        for i, f in enumerate(F):
            for v in f: corners.setdefault((inv[v], G[i]), []).append(i)
        lim = np.cos(np.radians(crease)); key = {}; out = []; FF = np.zeros_like(F); N = []; src = []
        for i, f in enumerate(F):
            for j, v in enumerate(f):
                l = np.array(corners[inv[v], G[i]]); m = u[l] @ u[i] > lim; nn = (n[l[m]]).sum(0); nn /= max(np.linalg.norm(nn), 1e-12); k = (v, *np.round(nn, 2))
                if k not in key: key[k] = len(N); N.append(nn); src.append(v)
                FF[i, j] = key[k]
        src = np.array(src); N = np.array(N); P, W, C, K = P[src], W[src], C[src], K[src]
        # Worn where it sticks out, dirty where it goes in.
        E = np.concatenate([FF[:, [0, 1]], FF[:, [1, 2]], FF[:, [2, 0]]]); acc = np.zeros(len(P)); cnt = np.zeros(len(P)); d = unit(P[E[:, 1]] - P[E[:, 0]])
        np.add.at(acc, E[:, 0], -(d * N[E[:, 0]]).sum(1)); np.add.at(acc, E[:, 1], (d * N[E[:, 1]]).sum(1)); np.add.at(cnt, E.ravel(), 1); wear = np.clip(.5 + acc / np.maximum(cnt, 1) * 1.2, 0, 1)
        return dict(P=P, N=N, W=W, C=C, K=K, A=wear, F=FF)
def save(path, things, header):
    """name -> finished mesh. Text, because a package carries text: one line of json, then a line each."""
    import base64, zlib
    head = dict(header); head['things'] = {}; lines = []
    for name, m in things.items():
        o = np.argsort(-m['W'], 1)[:, :4]; w = np.take_along_axis(m['W'], o, 1); w /= w.sum(1, keepdims=True) if w.shape[1] else 1
        if o.shape[1] < 4: o = np.pad(o, ((0, 0), (0, 4 - o.shape[1]))); w = np.pad(w, ((0, 0), (0, 4 - w.shape[1])))
        col = np.concatenate([m['C'], m['A'][:, None]], 1)
        raw = m['P'].astype('<f4').tobytes() + m['N'].astype('<f4').tobytes() + (np.clip(col, 0, 1) * 255).round().astype('u1').tobytes() + np.stack([m['K'][:, 0], m['K'][:, 1]], 1).astype('<f4').tobytes() + o.astype('<i4').tobytes() + w.astype('<f4').tobytes() + m['F'][:, ::-1].astype('<i4').tobytes()
        head['things'][name] = [len(m['P']), len(m['F']), len(raw)]; lines.append(base64.b64encode(zlib.compress(raw, 9)).decode())
    open(path, 'w').write('\n'.join([json.dumps(head)] + lines) + '\n')
    for k, v in head['things'].items(): print(k, v)
