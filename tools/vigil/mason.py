# Building blocks for the drowned town: arches, houses, roofs, columns.
import numpy as np
V = lambda *a: np.array(a, float)
unit = lambda a: a / np.maximum(np.linalg.norm(a, axis=-1, keepdims=True), 1e-9)
BRICK, STONE, COBBLE, TILE, WOOD, IRON, GLOW, CLOTH, EARTH, DARK = range(10)
SIZE = {BRICK: 3.0, STONE: 3.2, COBBLE: 3.4, TILE: 2.2, WOOD: 1.6, IRON: 1.0, GLOW: 1.0, CLOTH: 1.6, EARTH: 5.0, DARK: 1.0}

class Town:
    def __init__(s): s.P, s.N, s.U, s.C, s.F, s.M, s.n = [], [], [], [], [], [], 0; s.boxes = []; s.lamps = []; s.pots = []; s.T = np.eye(4)[:3]; s.yaw = 0.0
    # Where things are built: a turn about the upright and a place.
    def at(s, x=0, y=0, z=0, yaw=0): c, q = np.cos(yaw), np.sin(yaw); s.T = np.array([[c, 0, q, x], [0, 1, 0, y], [-q, 0, c, z]]); s.yaw = yaw; return s
    def go(s, P): return P @ s.T[:, :3].T + s.T[:, 3]
    def add(s, P, N, U, F, mat, col=(1, 1, 1)):
        P = np.asarray(P, float).reshape(-1, 3); N = np.asarray(N, float).reshape(-1, 3); F = np.asarray(F).reshape(-1, 3)
        n = np.cross(P[F[:, 1]] - P[F[:, 0]], P[F[:, 2]] - P[F[:, 0]]); ok = np.linalg.norm(n, axis=1) > 1e-9; F, n = F[ok], n[ok]
        if not len(F): return
        bad = (n * N[F].sum(1)).sum(1) < 0; F[bad] = F[bad][:, ::-1]
        s.P.append(s.go(P)); s.N.append(N @ s.T[:, :3].T); s.U.append(np.asarray(U, float).reshape(-1, 2) / SIZE[mat]); s.C.append(np.broadcast_to(np.asarray(col, float), (len(P), 3))); s.F.append(F + s.n); s.M.append(np.full(len(F), mat)); s.n += len(P)
    def grid(s, P, mat, col=(1, 1, 1), N=None, U=None, flip=False, smooth=False):
        """P[r][c]: a sheet. Its normals from its own shape."""
        P = np.asarray(P, float); r, c = P.shape[:2]
        if N is None:
            du = np.gradient(P, axis=1) if c > 1 else np.zeros_like(P); dv = np.gradient(P, axis=0); N = unit(np.cross(du, dv)); N = -N if flip else N
        N = np.broadcast_to(np.asarray(N, float), P.shape)
        if U is None:
            a = np.concatenate([np.zeros((r, 1)), np.cumsum(np.linalg.norm(np.diff(P, axis=1), axis=-1), 1)], 1); b = np.concatenate([np.zeros((1, c)), np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=-1), 0)], 0); U = np.stack([a.max(0, keepdims=True).repeat(r, 0) if 0 else a, b], -1)
        i = np.arange(r * c).reshape(r, c); F = np.stack([np.stack([i[:-1, :-1], i[:-1, 1:], i[1:, 1:]], -1), np.stack([i[:-1, :-1], i[1:, 1:], i[1:, :-1]], -1)], 2); s.add(P, N, U, F, mat, col)
    def quad(s, o, u, v, mat, col=(1, 1, 1), step=1.2, uv0=None, N=None):
        """A flat piece from o along u and v, cut fine enough to hold light."""
        o, u, v = V(*o), V(*u), V(*v); lu, lv = np.linalg.norm(u), np.linalg.norm(v)
        if lu < 1e-6 or lv < 1e-6: return
        a, b = np.linspace(0, 1, max(2, int(np.ceil(lu / step)) + 1)), np.linspace(0, 1, max(2, int(np.ceil(lv / step)) + 1)); B, A = np.meshgrid(b, a, indexing='ij'); P = o + A[..., None] * u + B[..., None] * v; n = unit(np.cross(u, v)) if N is None else V(*N)
        w = s.go(P); g = s.T[:, :3] @ n; t = s.T[:, :3] @ (u / lu); U = np.stack([w @ t, w @ (s.T[:, :3] @ (v / lv))], -1)
        if abs(g[1]) > .9: U = w[..., [0, 2]]
        s.grid(P, mat, col, N=n, U=U)
    def box(s, c, size, mat, col=(1, 1, 1), solid=False, bottom=False, step=1.2, top=True, only=None):
        x, y, z = c; w, h, d = size; a, b, e, f = x - w / 2, x + w / 2, z - d / 2, z + d / 2; g, t = y - h / 2, y + h / 2
        for k, (o, u, v) in dict(s=((a, g, f), (w, 0, 0), (0, h, 0)), n=((b, g, e), (-w, 0, 0), (0, h, 0)), e=((b, g, f), (0, 0, -d), (0, h, 0)), w=((a, g, e), (0, 0, d), (0, h, 0))).items():
            if only is None or k in only: s.quad(o, u, v, mat, col, step)
        if top: s.quad((a, t, f), (w, 0, 0), (0, 0, -d), mat, col, step)
        if bottom: s.quad((a, g, e), (w, 0, 0), (0, 0, d), mat, col, step)
        if solid: s.solid(x, z, w / 2, d / 2, g, t)
    def solid(s, x, z, hx, hz, y0, y1, slope=0.0, low=False, yaw=0.0):
        p = s.go(V(x, 0, z)); base = s.T[1, 3]; s.boxes.append([p[0], p[2], hx, hz, s.yaw + yaw, y0 + base, y1 + base, slope, int(low)])
    def post(s, x, z, r, y0, y1, low=False): p = s.go(V(x, 0, z)); s.boxes.append([p[0], p[2], r, -1, 0, y0 + s.T[1, 3], y1 + s.T[1, 3], 0, int(low)])
    def lathe(s, at, prof, mat, col=(1, 1, 1), n=10, sq=0.0, turn=0.0, up=None):
        prof = np.array(prof, float); a = np.linspace(0, 2 * np.pi, n + 1) + turn; r, y = prof[:, 0], prof[:, 1]; dy, dr = np.gradient(y), np.gradient(r); P = np.stack([np.cos(a)[None] * r[:, None], y[:, None].repeat(n + 1, 1), np.sin(a)[None] * r[:, None]], -1); k = unit(np.stack([dy, -dr], -1)); N = np.stack([np.cos(a)[None] * k[:, :1], k[:, 1:].repeat(n + 1, 1), np.sin(a)[None] * k[:, :1]], -1)
        U = np.stack([(a[None] * np.maximum(r.max(), .05)).repeat(len(r), 0), np.concatenate([[0], np.cumsum(np.hypot(np.diff(r), np.diff(y)))])[:, None].repeat(n + 1, 1)], -1)
        if up is not None:
            up = unit(V(*up)); q = V(0, 0, 1) if abs(up[2]) < .9 else V(1, 0, 0); x = unit(np.cross(up, q)); M = np.stack([x, up, np.cross(x, up)], 1); P, N = P @ M.T, N @ M.T
        s.grid(P + V(*at), mat, col, N=N, U=U)
    def prism(s, at, prof, mat, n=4, col=(1, 1, 1), turn=None):
        """Flat-sided, like a spire: prof [[r, y]...]."""
        prof = np.array(prof, float); a = np.linspace(0, 2 * np.pi, n + 1) + (np.pi / n if turn is None else turn); k = 1 / np.cos(np.pi / n)
        for i in range(n):
            for j in range(len(prof) - 1):
                (r0, y0), (r1, y1) = prof[j], prof[j + 1]; p = [V(np.cos(q) * r * k, y, np.sin(q) * r * k) for r, y, q in ((r0, y0, a[i + 1]), (r0, y0, a[i]), (r1, y1, a[i]), (r1, y1, a[i + 1]))]; m = unit(V(np.cos((a[i] + a[i + 1]) / 2) * (y1 - y0), r0 - r1, np.sin((a[i] + a[i + 1]) / 2) * (y1 - y0))); rows = max(2, int(abs(y1 - y0) / 1.5) + 2); t = np.linspace(0, 1, rows)[:, None, None]; P = np.stack([p[0], p[1]])[None] * (1 - t) + np.stack([p[3], p[2]])[None] * t; w = np.linalg.norm(p[1] - p[0]); L = np.linalg.norm(p[3] - p[0]); s.grid(P + V(*at), mat, col, N=m, U=np.stack([np.array([[0, w]]).repeat(rows, 0) + i * 1.7, (y0 + t[..., 0] * L).repeat(2, 1)], -1))
    def tube(s, pts, r, mat, col=(1, 1, 1), n=6):
        p = np.array(pts, float); r = np.broadcast_to(r, len(p)); t = unit(np.gradient(p, axis=0)); u = np.zeros_like(p); q = V(0, 1, 0) if abs(t[0][1]) < .8 else V(1, 0, 0); u[0] = unit(q - t[0] * q.dot(t[0]))
        for i in range(1, len(p)): u[i] = unit(u[i - 1] - t[i] * u[i - 1].dot(t[i]))
        a = np.linspace(0, 2 * np.pi, n + 1); D = np.cos(a)[None, :, None] * u[:, None] + np.sin(a)[None, :, None] * np.cross(t, u)[:, None]; s.grid(p[:, None] + D * r[:, None, None], mat, col, N=D)
    # ---- walls
    @staticmethod
    def arch(du, half, spring, kind='gothic'):
        """How high an opening is at du from its middle."""
        d = np.clip(np.abs(du) / half, 0, 1)
        if kind == 'flat': return spring + 0 * d
        if kind == 'round': return spring + half * np.sqrt(1 - d ** 2)
        R = 1.9; return spring + half * (np.sqrt(np.maximum(R ** 2 - (d + R - 1) ** 2, 0)))    # two arcs meeting in a point
    def wall(s, a, b, h, t=.5, mat=BRICK, holes=(), col=(1, 1, 1), y=0.0, top=None, back=True, trim=True, plinth=0.0, cornice=0.0, solid=True, ends=True, glass=None, step=1.1, tcol=(1, 1, 1), camera=True):
        """From a to b (x, z), with openings [(where, half width, sill, spring, kind, glass)]. top(u): height along it."""
        a, b = np.array(a, float), np.array(b, float); L = np.linalg.norm(b - a); d = (b - a) / L; n = np.array([-d[1], d[0]]); keep = s.T, s.yaw; ang = np.arctan2(-d[1], d[0]); o = s.go(V(a[0], y, a[1])); s.at(*o, s.yaw + ang)   # now x along, z out of the front
        H = (lambda u: np.full_like(np.asarray(u, float), h)) if top is None else top; us = set(np.linspace(0, L, max(2, int(L / step) + 1)))
        for q in holes: us |= set(q[0] + q[1] * np.sin(np.linspace(-np.pi / 2, np.pi / 2, 5 if q[4] == 'flat' else 13)))
        us = np.array(sorted(us)); us = us[np.concatenate([[True], np.diff(us) > 1e-4])]
        for sgn in ((1, -1) if back else (1,)):
            z = sgn * t / 2
            for u0, u1 in zip(us[:-1], us[1:]):
                m = (u0 + u1) / 2; h0, h1 = float(H(u0)), float(H(u1)); segs = [(0, 0, h0, h1)]
                for q in holes:
                    if abs(m - q[0]) < q[1]:
                        t0, t1 = s.arch(np.array([u0, u1]) - q[0], q[1], q[3], q[4]); new = []
                        for y0, y1, y2, y3 in segs:
                            if q[2] > y0 + .01 and q[2] < y2: new.append((y0, y1, q[2], q[2]))
                            new.append((max(t0, y0), max(t1, y1), max(y2, t0), max(y3, t1)))
                        segs = new
                for y0, y1, y2, y3 in segs:
                    if max(y2 - y0, y3 - y1) < .005: continue
                    k = max(2, int(max(y2 - y0, y3 - y1) / step) + 2); g = np.linspace(0, 1, k); A = np.stack([np.full(k, u0 - .004), y0 + (y2 - y0) * g, np.full(k, z)], -1); B = np.stack([np.full(k, u1 + .004), y1 + (y3 - y1) * g, np.full(k, z)], -1); P = np.stack([A, B], 1); w = s.go(P); s.grid(P, mat, col, N=V(0, 0, sgn), U=np.stack([P[..., 0] * sgn + a[0] * .37 + a[1] * .61, w[..., 1]], -1))
        P = np.stack([np.stack([us, H(us), np.full_like(us, t / 2 * k)], -1) for k in (1, -1)]); s.grid(P, mat if top is not None else STONE, col if top is not None else tcol, N=V(0, 1, 0))
        if ends:
            for u, sg in ((0, -1), (L, 1)): s.quad((u, 0, t / 2 * sg), (0, 0, -t * sg), (0, float(H(np.array(u))), 0), mat, col)
        for q in holes:
            c, w, y0, sp, kind = q[:5]; e = np.linspace(-1, 1, 5 if kind == 'flat' else 15); x = np.sin(e * np.pi / 2) * w; top_ = s.arch(x, w, sp, kind); line = np.concatenate([[[c - w, y0]], np.stack([c + x, top_], -1), [[c + w, y0]]]); T = .15 if trim else 0
            m = np.array([c, (y0 + sp) / 2 + .0]); out = unit(line - np.array([c, min(sp, y0 + (sp - y0) * .98)])); out[0], out[-1] = (-1, 0), (1, 0); out[1:-1][line[1:-1, 1] <= sp + 1e-6] = np.sign(line[1:-1][line[1:-1, 1] <= sp + 1e-6] - [c, 0]) * [1, 0]
            depth = t / 2 + (.05 if trim else 0); s.grid(np.stack([np.c_[line, np.full(len(line), depth)], np.c_[line, np.full(len(line), -depth)]]), STONE if trim else mat, tcol, N=np.c_[-out, np.zeros(len(out))][None].repeat(2, 0))
            if trim:
                for sg in ((1, -1) if back else (1,)):
                    I = np.c_[line, np.full(len(line), depth * sg)]; O = np.c_[line + out * T, np.full(len(line), depth * sg)]; J = np.c_[line + out * T, np.full(len(line), t / 2 * sg)]; s.grid(np.stack([I, O]), STONE, tcol, N=V(0, 0, sg)); s.grid(np.stack([O, J]), STONE, tcol, N=np.c_[out, np.zeros(len(out))][None].repeat(2, 0))
                if y0 > .1: s.box((c, y0 - .07, 0), (2 * w + .5, .14, t + .22), STONE, tcol, bottom=True)
            g = q[5] if len(q) > 5 else glass
            if g is not None:
                gm, gc = g; pts = np.stack([c + x, top_], -1); lo = np.stack([c + x, np.full_like(x, y0)], -1); r = 5; k = np.linspace(0, 1, r)[:, None, None]; Q = lo[None] * (1 - k) + pts[None] * k; zz = -.02
                s.grid(np.concatenate([Q, np.full(Q.shape[:2] + (1,), zz)], -1), gm, gc, N=V(0, 0, 1), U=Q); 
                if back: s.grid(np.concatenate([Q, np.full(Q.shape[:2] + (1,), zz - .01)], -1), gm, gc, N=V(0, 0, -1), U=Q)
                # Lead and mullions.
                for dx in ([0] if w < .8 else [-w * .34, w * .34, 0]): s.box((c + dx, (y0 + float(s.arch(np.array(dx), w, sp, kind))) / 2, .02), (.05, float(s.arch(np.array(dx), w, sp, kind)) - y0, .06), IRON if w < .8 else STONE, top=False)
                for f in np.arange(y0 + .55, sp + .1, .62): s.box((c, f, .02), (2 * w, .035, .05), IRON, top=False)
        if plinth: s.box((L / 2, plinth / 2, 0), (L + .02, plinth, t + .16), STONE, tcol) if not any(q[2] < .1 for q in holes) else [s.box(((p + r) / 2, plinth / 2, 0), (r - p, plinth, t + .16), STONE, tcol) for p, r in s.gaps(L, holes)]
        if cornice: s.box((L / 2, h - .12, 0), (L + .1, .24, t + .30), STONE, tcol, bottom=True); s.box((L / 2, h - .34, 0), (L + .04, .14, t + .16), STONE, tcol, bottom=True)
        if solid:
            for p, r in s.gaps(L, holes): s.solid((p + r) / 2, 0, (r - p) / 2, t / 2 + (.04 if plinth else 0), 0, h, low=not camera)
            for q in holes:
                if q[2] < .1: s.solid(q[0], 0, q[1], t / 2, q[3] * 1.05 + q[1] * .6, h, low=not camera)
        s.T, s.yaw = keep
    @staticmethod
    def gaps(L, holes):
        o, p = [], 0.0
        for q in sorted((q for q in holes if q[2] < .1), key=lambda q: q[0]):
            if q[0] - q[1] > p + .01: o.append((p, q[0] - q[1]))
            p = q[0] + q[1]
        if L > p + .01: o.append((p, L))
        return o
    def roof(s, w, d, y, rise, over=.35, col=(1, 1, 1), hip=0.0, curve=.12, ends=True, gm=BRICK, gcol=(1, 1, 1)):
        """Ridge along x. w along it, d across."""
        for sg in (-1, 1):
            t = np.linspace(0, 1, 7); z = sg * (d / 2 + over) * (1 - t); yy = y - over * rise / (d / 2) * .8 + (rise + over * .8 * rise / (d / 2)) * (t + curve * (t ** 2 - t)); x = np.linspace(-1, 1, max(2, int(w / 1.2) + 2)); hx = (w / 2 + over) - hip * t; P = np.stack([x[None] * hx[:, None], yy[:, None].repeat(len(x), 1), z[:, None].repeat(len(x), 1)], -1); s.grid(P, TILE, col, flip=sg < 0, U=np.stack([P[..., 0], np.concatenate([[0], np.cumsum(np.hypot(np.diff(yy), np.diff(z)))])[:, None].repeat(len(x), 1)], -1))
            s.grid(P[:2] * V(1, 1, 1) - V(0, .10, 0), WOOD, (.5, .5, .5), N=V(0, -1, 0)); s.box((0, yy[0] - .06, z[0]), (w + 2 * over, .14, .10), WOOD, (.55, .5, .5), bottom=True)
        s.tube([(-w / 2 - over + hip, y + rise + .03, 0), (w / 2 + over - hip, y + rise + .03, 0)], .09, STONE, (.6, .6, .65))
        if ends and not hip:
            for sg in (-1, 1):
                t = np.linspace(-1, 1, 9); k = 1 - np.abs(t); g = y + rise * (k + curve * (k ** 2 - k)); P = np.stack([np.stack([np.full(9, sg * w / 2), np.full(9, y - .02), t * d / 2], -1), np.stack([np.full(9, sg * w / 2), g - .05, t * d / 2], -1)]); s.grid(P, gm, gcol, N=V(sg, 0, 0), U=np.stack([P[..., 2], P[..., 1]], -1))
                for q in (-1, 1): e = np.linspace(0, 1, 6); s.tube(np.stack([np.full(6, sg * (w / 2 + over * .8)), y - over * rise / (d / 2) * .8 + (rise + over * .8 * rise / (d / 2)) * (e + curve * (e ** 2 - e)) - .02, q * (d / 2 + over) * (1 - e)], -1), .07, WOOD, (.5, .45, .45), n=5)
    # ---- pieces
    def column(s, x, z, h, r=.42, y=0.0, col=(1, 1, 1), shafts=True, solid=True):
        s.prism((x, y, z), [[r * 1.7, 0], [r * 1.7, .32], [r * 1.45, .42]], STONE, 8, col); s.lathe((x, y, z), [[r * 1.4, .42], [r * 1.42, .50], [r * 1.15, .58], [r, .66], [r, h * .5], [r, h - .75], [r * 1.12, h - .70], [r * 1.05, h - .62], [r * 1.35, h - .30], [r * 1.6, h - .12]], STONE, col, n=10); s.prism((x, y, z), [[r * 1.65, h - .12], [r * 1.65, h], [0, h]], STONE, 8, col)
        if shafts: [s.lathe((x + np.cos(a) * r * .98, y, z + np.sin(a) * r * .98), [[r * .24, .5], [r * .24, h * .5], [r * .24, h - .6]], STONE, col, n=6) for a in np.arange(4) * np.pi / 2 + np.pi / 4]
        if solid: s.post(x, z, r * 1.3, y, y + h)
    def buttress(s, x, z, h, w=.8, d=1.3, y=0.0, pin=True, col=(1, 1, 1), mat=BRICK, solid=True):
        """Against a wall behind it (towards -z); steps back as it climbs."""
        lv = [(0, h * .42, d), (h * .42, h * .74, d * .68), (h * .74, h, d * .40)]
        for y0, y1, dd in lv:
            s.box((x, y + (y0 + y1) / 2, z + dd / 2), (w, y1 - y0, dd), mat, col, top=False); s.quad((x - w / 2 - .05, y + y1 - .02, z + dd + .06), (w + .1, 0, 0), (0, .42, -dd * .5 - .06), STONE, col); 
            for sg in (-1, 1): s.add([(x + sg * w / 2, y + y1 - .02, z + dd), (x + sg * w / 2, y + y1 - .02, z + dd * .5), (x + sg * w / 2, y + y1 + .40, z + dd * .5)], [[sg, 0, 0]] * 3, [[0, 0], [1, 0], [1, 1]], [[0, 1, 2]], STONE, col)
        if pin: s.pinnacle(x, y + h, z + d * .22, 1.0 + h * .12, w * .34, col)
        if solid: s.solid(x, z + d / 2, w / 2, d / 2, y, y + h)
    def pinnacle(s, x, y, z, h, r=.3, col=(1, 1, 1)): s.prism((x, y, z), [[r, 0], [r, h * .35], [r * 1.3, h * .38], [r * 1.3, h * .43], [r * .95, h * .45], [.02, h]], STONE, 4, col); s.lathe((x, y + h, z), [[0, -.08], [.10, 0], [.05, .10], [0, .22]], STONE, col, n=6)
    def steps(s, x, z0, z1, w, y0, y1, mat=STONE, col=(1, 1, 1), n=None, side=True):
        """Climbs from (z0, y0) to (z1, y1)."""
        n = n or max(1, int(round(abs(y1 - y0) / .19))); dz = (z1 - z0) / n; dy = (y1 - y0) / n
        for i in range(n):
            a, b = z0 + dz * i, z0 + dz * (i + 1); y = y0 + dy * (i + 1) if dy > 0 else y0 + dy * i; lo = min(y0, y1) - .3; s.box((x, (lo + y) / 2, (a + b) / 2), (w, y - lo, abs(dz)), mat, col, step=1.0, only='sn' + ('ew' if side else ''))
        lo, hi = (y0, y1); mid = (z0 + z1) / 2; s.solid(x, mid, w / 2, abs(z1 - z0) / 2, min(y0, y1) - 3, (y0 + y1) / 2, slope=(y1 - y0) / (z1 - z0))
    def slab(s, x, z, w, d, y, mat=COBBLE, col=(1, 1, 1), thick=3.0, edge=True, step=1.1): s.quad((x - w / 2, y, z + d / 2), (w, 0, 0), (0, 0, -d), mat, col, step); s.solid(x, z, w / 2, d / 2, y - thick, y); [s.box((x, y - thick / 2, z), (w, thick, d), BRICK, (.75, .75, .75), top=False)] if edge else None
    def lamp(s, x, y, z, power=1.0, col=(1.0, .62, .28), kind='post', big=1.0, light=True):
        if kind == 'post':
            s.lathe((x, y, z), [[.20, 0], [.20, .12], [.12, .22], [.06, .34], [.05, 1.4], [.05, 2.7], [.09, 2.76], [.04, 2.82]], IRON, n=8); s.tube([(x, y + 2.75, z), (x + .15, y + 3.05, z), (x + .42, y + 3.08, z), (x + .55, y + 2.95, z)], .03, IRON, n=5); s.post(x, z, .16, y, y + 3, low=True); x, y = x + .55, y + 2.42
        elif kind == 'wall': s.tube([(x, y, z), (x, y + .22, z + .12), (x, y + .22, z + .38), (x, y + .10, z + .45)], .025, IRON, n=5); y, z = y - .42, z + .45
        if kind != 'candle':
            k = big; s.prism((x, y, z), [[.11 * k, 0], [.12 * k, .04], [.10 * k, .06]], IRON, 6); s.prism((x, y, z), [[.085 * k, .06], [.10 * k, .36 * k]], GLOW, 6, col); s.prism((x, y, z), [[.15 * k, .36 * k], [.09 * k, .46 * k], [.02, .54 * k]], IRON, 6); [s.box((x + np.cos(a) * .10 * k, y + .20 * k, z + np.sin(a) * .10 * k), (.015, .32 * k, .015), IRON, top=False) for a in np.arange(6) * np.pi / 3]; s.tube([(x, y + .52 * k, z), (x, y + .60 * k, z)], .01, IRON, n=4); y += .2
        p = s.go(V(x, y, z)); 
        if light: s.lamps.append([*p, power, *col])
    def candles(s, x, y, z, n=6, spread=.3, seed=0, light=.35):
        g = np.random.default_rng(seed)
        for i in range(n): a, r = g.random() * 6.3, spread * np.sqrt(g.random()); h = .08 + .16 * g.random(); q = (x + np.cos(a) * r, y, z + np.sin(a) * r); s.lathe(q, [[.035, 0], [.032, h], [0, h]], STONE, (1.3, 1.2, 1.0), n=6); s.lathe(q, [[.002, h], [.014, h + .03], [.001, h + .09]], GLOW, (1.0, .72, .34), n=5)
        if light: p = s.go(V(x, y + .35, z)); s.lamps.append([*p, light, 1.0, .60, .26])
    def rubble(s, x, z, y, r, n=8, size=.4, seed=0, mat=STONE, col=(.9, .9, .9), solid=False):
        g = np.random.default_rng(seed)
        for i in range(n):
            a, q = g.random() * 6.3, r * np.sqrt(g.random()); k = size * (.35 + g.random() ** 2); s.rock((x + np.cos(a) * q, y + k * .25, z + np.sin(a) * q), k * np.array([1, .7, 1]) * g.uniform(.7, 1.3, 3), g, mat, col)
        if solid: s.post(x, z, r * .8, y, y + size * 1.2, low=True)
    def rock(s, c, r, g, mat=EARTH, col=(1, 1, 1), rough=.25, n=7):
        import bpy, bmesh
        from mathutils import Vector
        p = unit(g.normal(size=(int(n * 2.2), 3))) * (1 + g.uniform(-rough, rough, (int(n * 2.2), 1))); bm = bmesh.new(); [bm.verts.new(Vector(q)) for q in p]; bmesh.ops.convex_hull(bm, input=bm.verts); bm.verts.index_update(); bmesh.ops.triangulate(bm, faces=bm.faces)
        for f in bm.faces: q = np.array([v.co[:] for v in f.verts]) * r + V(*c); n_ = unit(np.cross(q[1] - q[0], q[2] - q[0])); n_ = -n_ if n_.dot(q.mean(0) - V(*c)) < 0 else n_; k = np.argmax(np.abs(n_)); s.add(q, [n_] * 3, q[:, [i for i in range(3) if i != k]], [[0, 1, 2]], mat, col)
        bm.free()
    def tree(s, x, y, z, h=5, seed=0, col=(.5, .46, .44)):
        g = np.random.default_rng(seed)
        def branch(p, d, L, r, k):
            pts = [p]; n = 5
            for i in range(n): d = unit(d + g.normal(size=3) * .22 + V(0, .04, 0)); pts.append(pts[-1] + d * L / n)
            s.tube(pts, np.linspace(r, r * .55 if k else .006, n + 1), WOOD, col, n=6 if k > 1 else 4)
            if k:
                for i in range(3): a = g.random() * 6.3; e = unit(d + 1.0 * V(np.cos(a), .15, np.sin(a))); branch(pts[-1 - (i == 2)], e, L * g.uniform(.55, .8), r * .55, k - 1)
        branch(V(x, y, z), V(g.uniform(-.2, .2), 1, g.uniform(-.2, .2)), h * .45, .05 * h, 3); s.post(x, z, .3, y, y + h, low=True)
    def crate(s, x, y, z, k=.8, yaw=0.0, solid=True):
        keep = s.T, s.yaw; o = s.go(V(x, y, z)); s.at(*o, s.yaw + yaw); c = (.75, .62, .5); s.box((0, k / 2, 0), (k * .94, k * .94, k * .94), WOOD, c)
        for a in (-1, 1):
            for b in (-1, 1): e = .10 * k; f = k / 2 - e / 2; s.box((a * f, k / 2, b * f), (e, k, e), WOOD, (.55, .45, .36)); s.box((0, k / 2 + b * f, a * f), (k, e, e), WOOD, (.55, .45, .36), bottom=True); s.box((a * f, k / 2 + b * f, 0), (e, e, k), WOOD, (.55, .45, .36), bottom=True)
        if solid: s.solid(0, 0, k / 2, k / 2, 0, k, low=True)
        s.T, s.yaw = keep
    def barrel(s, x, y, z, k=1.0, solid=True): s.lathe((x, y, z), [[.30 * k, 0], [.36 * k, .22 * k], [.38 * k, .45 * k], [.36 * k, .68 * k], [.30 * k, .9 * k], [.27 * k, .9 * k], [.27 * k, .86 * k], [0, .86 * k]], WOOD, (.75, .6, .48), n=10); [s.lathe((x, y, z), [[r * k, h * k], [(r + .012) * k, h * k], [(r + .012) * k, (h + .06) * k], [r * k, (h + .06) * k]], IRON, n=10) for r, h in ((.345, .12), (.35, .70))]; s.post(x, z, .36 * k, y, y + .9 * k, low=True) if solid else None
    def house(s, w, d, h, seed=0, lit=.35, door=True, jetty=True, solid=True, side=True, axis=None):
        """Front towards +z, its middle at the origin of the place set with at()."""
        g = np.random.default_rng(seed); warm = (1.0, .60, .24); stone = tuple(np.array([.92, .90, .92]) * g.uniform(.8, 1.05)); h1 = min(3.4, h * .45) if jetty else h; out = .35 if jetty else 0; pl = tuple(np.array([[.80, .76, .70], [.62, .66, .70], [.74, .62, .52], [.58, .60, .56]][g.integers(4)]) * g.uniform(.85, 1.05))
        glass = lambda: (GLOW, tuple(np.array(warm) * g.uniform(.55, 1))) if g.random() < lit else (DARK, (.10, .13, .17)); holes = []; n = max(1, int((w - .8) / 1.9)); cx = np.linspace(-1, 1, n) * (w / 2 - 1.15) + w / 2 if n > 1 else [w / 2]; di = g.integers(n) if door else -1
        for i, c in enumerate(cx): holes.append((c, .58, 0, 1.75, 'gothic', (WOOD, (.42, .30, .24))) if i == di else (c, .42, 1.05, 1.95, 'gothic', glass()))
        s.wall((-w / 2, 0), (w / 2, 0), h1, .4, BRICK, holes, stone, solid=False, back=False, plinth=.45, ends=False)
        if di >= 0: s.box((cx[di] - w / 2, .06, .55), (1.7, .12, .7), STONE); s.lamp(cx[di] - w / 2 + .95, 2.25, .2, .9, kind='wall') if g.random() < .6 else None
        if jetty:
            up = h - h1; k = int(max(1, round(up / 2.6)))
            for f in range(k):
                y0 = h1 + f * up / k; u = up / k; z = out * (f + 1) if f < 2 else out * 2; hs = [(c, .40, .85, 1.55, 'gothic' if seed % 2 else 'flat', glass()) for c in cx if g.random() < .85]; s.wall((-w / 2, z), (w / 2, z), u, .3, STONE, hs, pl, y=y0, solid=False, back=False, ends=False)
                s.box((0, y0 + .02, z - .1), (w + .16, .26, .62), WOOD, (.5, .42, .38), bottom=True); beams = np.linspace(-w / 2, w / 2, n + 1)
                for x in beams: s.box((x, y0 + u / 2, z + .17), (.17, u, .10), WOOD, (.5, .42, .38), top=False)
                for i in range(n):
                    if g.random() < .5: a, b = beams[i], beams[i + 1]; sg = 1 if g.random() < .5 else -1; p0, p1 = (a, b) if sg > 0 else (b, a); s.tube([(p0, y0 + .15, z + .18), (p1, y0 + .85, z + .18)], .07, WOOD, (.5, .42, .38), n=4)
                for x in np.linspace(-w / 2 + .1, w / 2 - .1, n * 2 + 1): s.box((x, y0 - .16, z - .02), (.13, .16, .5), WOOD, (.45, .38, .34), bottom=True)
                for sg in (-1, 1): s.quad((sg * w / 2, y0, z if sg > 0 else -d), (0, 0, (-d - z) if sg > 0 else (d + z)), (0, u, 0), STONE, pl, 1.4)
            z = out * min(k, 2)
        else: z = 0
        for sg in (-1, 1): s.quad((sg * w / 2, 0, .2 if sg > 0 else -d), (0, 0, (-d - .2) if sg > 0 else (d + .2)), (0, h1, 0), BRICK, stone, 1.4)
        if axis is None: axis = g.random() < .6
        slate = tuple(np.array([.50, .58, .70]) * g.uniform(.75, 1.05)); keep = s.T, s.yaw; dd = d + z
        if axis: s.at(*s.go(V(0, 0, (z - d) / 2)), s.yaw + np.pi / 2); s.roof(dd, w, h, w * g.uniform(.75, 1.05), col=slate, gm=STONE if jetty else BRICK, gcol=pl if jetty else stone)
        else: s.at(*s.go(V(0, 0, (z - d) / 2)), s.yaw); s.roof(w, dd, h, dd * g.uniform(.55, .7), col=slate, gm=STONE if jetty else BRICK, gcol=pl if jetty else stone)
        s.T, s.yaw = keep; x = g.choice([-1, 1]) * w * .28; s.box((x, h + 1.6, -d * .6), (.7, 4.2, .7), BRICK, stone); s.box((x, h + 3.7, -d * .6), (.9, .2, .9), STONE, bottom=True); [s.lathe((x + e, h + 3.8, -d * .6), [[.12, 0], [.10, .4], [.07, .4]], TILE, (.8, .5, .4), n=7) for e in (-.18, .18)]
        if solid: s.solid(0, -d / 2 + .1, w / 2, d / 2 + .12, -1, h + 4)
    def banner(s, x, y, z, w=1.0, h=3.0, col=(.25, .36, .55), seed=0):
        g = np.random.default_rng(seed); u = np.linspace(-1, 1, 7); v = np.linspace(0, 1, 9); U, VV = np.meshgrid(u, v); P = np.stack([x + U * w / 2, y - VV * h - (.25 * (1 - np.abs(U)) + g.uniform(-.2, .2, 7)[None] * .6) * VV ** 6, z + .06 * np.sin(VV * 7 + U * 2) * VV + .10], -1)
        for f in (1, -1): s.grid(P + V(0, 0, .004 * f), CLOTH, col, N=V(0, 0, f), U=np.stack([U * w / 2, VV * h], -1))
        s.tube([(x - w * .6, y + .02, z + .10), (x + w * .6, y + .02, z + .10)], .03, IRON, n=5)
    def bell(s, x, y, z, k=1.0, up=(0, 1, 0), solid=True): s.lathe((x, y, z), np.array([[.0, 1.02], [.12, 1.05], [.30, 1.0], [.42, .86], [.47, .60], [.55, .34], [.70, .12], [.80, .0], [.74, -.02], [.60, .10], [.40, .5], [0, .8]]) * k, IRON, (.95, .72, .38), n=20, up=up); s.post(x, z, .75 * k, y - k, y + k, low=k < 1.4) if solid else None
    # ---- what people left behind. Each stands at its own place, turned by yaw, and is solid where a body would meet it.
    def put(s, x, y, z, yaw, build):
        keep = s.T, s.yaw; o = s.go(V(x, y, z)); s.at(*o, s.yaw + yaw); build(); s.T, s.yaw = keep
    def wheel(s, c, r, col=(.52, .42, .34), up=(1, 0, 0), spokes=8):
        s.lathe(c, [[r, -.035], [r, .035], [r - .07, .035], [r - .07, -.035], [r, -.035]], WOOD, col, n=16, up=up); s.lathe(c, [[0, -.09], [.09, -.09], [.09, .09], [0, .09]], WOOD, col, n=8, up=up)
        q = V(0, 1, 0) if abs(up[1]) < .8 else V(1, 0, 0); w = np.cross(unit(V(*up)), q)
        for i in range(spokes): a = i * 2 * np.pi / spokes; d = q * np.cos(a) + w * np.sin(a); s.tube([V(*c) + d * .07, V(*c) + d * (r - .05)], .022, WOOD, col, n=4)
    def cart(s, x, y, z, yaw=0.0, load=True):
        def b():
            c = (.62, .50, .40); d = (.48, .38, .30); s.box((0, .62, 0), (1.15, .07, 1.9), WOOD, c, bottom=True)
            for a in (-1, 1): s.box((a * .56, .82, 0), (.06, .36, 1.9), WOOD, d, bottom=True); s.wheel((a * .70, .48, .1), .48); s.tube([(a * .45, .60, .9), (a * .42, .50, 1.6), (a * .40, .34, 2.25)], .035, WOOD, d, n=5)
            s.box((0, .82, -.93), (1.1, .36, .06), WOOD, d, bottom=True); s.tube([(-.75, .48, .1), (.75, .48, .1)], .04, IRON, n=6); s.tube([(-.40, .34, 2.2), (.40, .34, 2.2)], .03, WOOD, d, n=5)
            if load: s.sack(-.25, .65, -.5, .9, 1); s.sack(.25, .65, -.45, .95, 2); s.sack(.02, .65, .1, .9, 3); s.crate(.05, .98, -.52, .42, .3, solid=False)
            s.solid(0, .0, .78, 1.0, 0, 1.2, low=True)
        s.put(x, y, z, yaw, b)
    def sack(s, x, y, z, k=1.0, seed=0):
        g = np.random.default_rng(seed); c = tuple(np.array([.62, .54, .40]) * g.uniform(.75, 1.05)); s.lathe((x, y, z), np.array([[0, .02], [.20, 0], [.27, .10], [.27, .26], [.20, .42], [.07, .50], [.06, .53], [.12, .60], [0, .57]]) * k, CLOTH, c, n=9, turn=seed)
    def firewood(s, x, y, z, yaw=0.0, w=1.5, rows=5):
        def b():
            g = np.random.default_rng(int(abs(x * 7 + z * 3))); r = .085
            for j in range(rows):
                for i in range(int(w / (2 * r)) - j % 2): s.lathe((-w / 2 + r + i * 2 * r + (j % 2) * r, r + j * r * 1.75, g.uniform(-.04, .04)), [[0, -.26], [r * .97, -.26], [r, .26], [0, .26]], WOOD, tuple(np.array([.62, .48, .36]) * g.uniform(.7, 1.15)), n=6, up=(0, 0, 1), turn=g.random())
            for a in (-1, 1): s.box((a * (w / 2 + .05), .5, 0), (.07, 1.0, .5), WOOD, (.42, .34, .28))
            s.solid(0, 0, w / 2 + .08, .28, 0, .9, low=True)
        s.put(x, y, z, yaw, b)
    def bench(s, x, y, z, yaw=0.0, w=1.5, back=True):
        def b():
            c = (.55, .44, .36); s.box((0, .44, 0), (w, .06, .38), WOOD, c, bottom=True); [s.box((a * (w / 2 - .12), .21, 0), (.09, .42, .34), WOOD, c, top=False) for a in (-1, 1)]
            if back: s.box((0, .80, -.19), (w, .22, .05), WOOD, c, bottom=True); [s.box((a * (w / 2 - .12), .66, -.19), (.07, .5, .06), WOOD, c) for a in (-1, 1)]
            s.solid(0, 0, w / 2, .2, 0, .5, low=True)
        s.put(x, y, z, yaw, b)
    def bucket(s, x, y, z, k=1.0, fill=None): s.lathe((x, y, z), np.array([[0, .02], [.13, 0], [.17, .30], [.15, .30], [.13, .24], [0, .24]]) * k, WOOD, (.60, .48, .38), n=9); s.lathe((x, y, z), np.array([[.165, .22], [.178, .22], [.178, .26], [.165, .26]]) * k, IRON, n=9)
    def coil(s, x, y, z, r=.30): a = np.linspace(0, 8 * np.pi, 49); q = r - .02 * np.sin(a * .7); s.tube(np.stack([x + np.cos(a) * q, y + .04 + a / (2 * np.pi) * .055, z + np.sin(a) * q], -1), .030, CLOTH, (.70, .58, .40), n=5)
    def sign(s, x, y, z, yaw=0.0, what='cup', col=(.40, .28, .22)):
        """On a wall that looks to +z: an iron arm and a painted board that hangs from it."""
        def b():
            s.tube([(0, .62, 0), (0, .62, 1.0)], .025, IRON, n=5); s.tube([(0, .15, 0), (0, .40, .22), (0, .60, .62)], .018, IRON, n=5); [s.tube([(0, .62, q), (0, .50, q)], .010, IRON, n=4) for q in (.32, .82)]
            s.box((0, .14, .57), (.05, .72, .74), WOOD, col, bottom=True); gold = (1.0, .78, .40)
            for a in (-1, 1):
                X = a * .035; up = (1, 0, 0)
                if what == 'cup': s.lathe((X, .06, .57), [[0, -.012], [.13, -.012], [.13, .012], [0, .012]], IRON, gold, n=10, up=up); s.box((X, .24, .57), (.02, .20, .28), IRON, gold); s.box((X, -.10, .57), (.02, .05, .24), IRON, gold)
                elif what == 'fish': s.lathe((X, .14, .57), [[0, -.24], [.05, -.18], [.10, -.02], [.05, .14], [.02, .18], [.09, .26], [0, .24]], IRON, gold, n=6, up=(0, 0, 1))
                elif what == 'key': s.wheel((X, .30, .57), .12, gold, spokes=0); s.box((X, .05, .57), (.02, .34, .05), IRON, gold); s.box((X, -.06, .63), (.02, .05, .12), IRON, gold); s.box((X, .03, .63), (.02, .05, .09), IRON, gold)
                else: s.lathe((X, .14, .57), [[.14, -.012], [.17, -.012], [.17, .012], [.14, .012], [.14, -.012]], IRON, gold, n=14, up=up); s.tube([(X, .14, .57), (X, .25, .57)], .012, IRON, gold, n=4); s.tube([(X, .14, .57), (X, .14, .66)], .012, IRON, gold, n=4)
        s.put(x, y, z, yaw, b)
    def washing(s, a, b, sag=.45, seed=0):
        """A line from wall to wall with what was never taken in."""
        g = np.random.default_rng(seed); a, b = V(*a), V(*b); L = np.linalg.norm(b - a); f = lambda q: a + (b - a) * q - V(0, 1, 0) * sag * 4 * q * (1 - q); s.tube([f(q) for q in np.linspace(0, 1, 13)], .012, CLOTH, (.7, .6, .45), n=4); n = unit(np.cross(b - a, V(0, 1, 0))); q = .10
        while q < .84:
            w = g.uniform(.55, 1.1) / L; h = g.uniform(.7, 1.25); c = tuple(np.array([[.78, .76, .70], [.52, .30, .28], [.36, .46, .56], [.66, .58, .42], [.80, .78, .74]][g.integers(5)])); u = np.linspace(0, 1, 5); v = np.linspace(0, 1, 5); rag = g.uniform(0, .18, 5)
            P = np.array([[f(q + w * i) - V(0, 1, 0) * (j * h * (1 - rag[k] * (j > .8))) + n * .10 * np.sin(j * 3 + i * 5 + seed) * j for k, i in enumerate(u)] for j in v]); [s.grid(P + n * .004 * e, CLOTH, c, N=n * e) for e in (1, -1)]; q += w + g.uniform(.03, .10)
    def net(s, x, y, z, yaw=0.0, w=2.4, h=1.9):
        """A fishing net hung out to dry on two poles."""
        def b():
            for a in (-1, 1): s.tube([(a * w / 2, 0, 0), (a * w / 2, h + .15, 0)], .05, WOOD, (.48, .40, .34), n=6); s.post(a * w / 2, 0, .10, 0, h, low=True)
            s.tube([(-w / 2 - .1, h, 0), (w / 2 + .1, h, 0)], .035, WOOD, (.48, .40, .34), n=5); H = lambda i, j: V(-w / 2 + i * w, h - j * (h - .35) - (.55 * np.sin(np.pi * i) + .16 * np.sin(np.pi * i * 5)) * j ** .7, .22 * np.sin(np.pi * j) * (1 - .4 * i)); rope = (.60, .54, .42); k = 6
            for d in (1, -1):
                for i in range(-k, k + 1):
                    q = [(i / k + d * j * .8, j) for j in np.linspace(0, 1, 7)]; q = [p for p in q if -1e-6 <= p[0] <= 1.000001]
                    if len(q) > 1: s.tube([H(*p) for p in q], .009, CLOTH, rope, n=3)
            for i in np.linspace(.08, .92, 6): s.lathe(H(i, 1.0) - V(0, .05, 0), [[0, 0], [.05, .03], [.05, .09], [0, .12]], WOOD, (.75, .55, .35), n=6)
            s.solid(0, .06, w / 2, .10, 0, h, low=True)
        s.put(x, y, z, yaw, b)
    def fishrack(s, x, y, z, yaw=0.0, w=1.9):
        def b():
            c = (.46, .38, .32)
            for a in (-1, 1): s.tube([(a * w / 2, 0, -.35), (a * w / 2, 1.75, 0)], .04, WOOD, c, n=5); s.tube([(a * w / 2, 0, .35), (a * w / 2, 1.75, 0)], .04, WOOD, c, n=5)
            s.tube([(-w / 2 - .15, 1.7, 0), (w / 2 + .15, 1.7, 0)], .035, WOOD, c, n=5)
            for i in np.linspace(-w / 2 + .2, w / 2 - .2, 7): s.lathe((i, 1.22, 0), [[.075, 0], [.02, .07], [.055, .17], [.065, .28], [.04, .40], [0, .46]], IRON, (.62, .66, .70), n=6, sq=.4)
            s.solid(0, 0, w / 2, .25, 0, 1.7, low=True)
        s.put(x, y, z, yaw, b)
    def grave(s, x, y, z, yaw=0.0, kind=0, lean=0.0):
        def b():
            c = (.80, .82, .84)
            if kind == 0: s.box((0, .42, 0), (.72, .84, .16), STONE, c); u = np.linspace(0, np.pi, 9); P = np.array([[V(np.cos(a) * .36 * r, .84 + np.sin(a) * .30 * r, .08) for a in u] for r in (0, 1)]); s.grid(P, STONE, c, N=V(0, 0, 1)); s.grid(P - V(0, 0, .16), STONE, c, N=V(0, 0, -1)); E = np.array([[V(np.cos(a) * .36, .84 + np.sin(a) * .30, q) for a in u] for q in (-.08, .08)]); s.grid(E, STONE, c, N=np.array([[V(np.cos(a), np.sin(a), 0) for a in u]] * 2))
            elif kind == 1: s.box((0, .10, 0), (.7, .2, .5), STONE, c); s.box((0, .75, 0), (.18, 1.2, .16), STONE, c); s.box((0, .98, 0), (.66, .17, .15), STONE, c, bottom=True)
            else: s.box((0, .22, 0), (.95, .44, 2.0), STONE, c); s.box((0, .48, 0), (1.08, .10, 2.14), STONE, c, bottom=True)
            s.solid(0, 0, .5 if kind == 2 else .36, 1.0 if kind == 2 else .14, 0, .5 if kind == 2 else 1.2, low=True)
        s.put(x, y, z, yaw, b)
    def bowl(s, x, y, z, seed=0): s.lathe((x, y, z), [[0, .02], [.10, 0], [.22, .10], [.20, .11], [.10, .05], [0, .05]], IRON, (.8, .62, .45), n=10); s.candles(x, y + .04, z, 4, .11, seed, .40)
    def done(s): return np.concatenate(s.P), np.concatenate(s.N), np.concatenate(s.U), np.concatenate(s.C), np.concatenate(s.F), np.concatenate(s.M)
