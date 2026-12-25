# The coach builder. coach.py OUT/ [ids] : cars shaped from their own lines (nose, tail, shoulder, bonnet, roof), wheel arches cut out,
# and a skin for each one: windows, shut lines, grilles and lamps, painted flat from the side, from above, from the front and from behind.
# Every car here is made up.
import sys, os, json, zlib, base64, math, numpy as np, bpy
from mathutils import Vector
from mathutils.bvhtree import BVHTree
from scipy.interpolate import PchipInterpolator
from PIL import Image, ImageDraw
PAINT, SECOND, GLASS, DARK, METAL, HEAD, TAIL, SIGNAL, TYRE, CARBON, DRL, SKIN = range(12)
SIDE, TOP, FRONT, BACK, WELL = 1, 2, 3, 4, 5
def smooth(a, b, v): t = np.clip((v - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)
def bump(v, w): return np.exp(-(v / w) ** 2)
def curve(pts): a = np.array(pts, float); a = a[np.argsort(a[:, 0])]; f = PchipInterpolator(a[:, 0], a[:, 1]); return lambda v: f(np.clip(v, a[0, 0], a[-1, 0]))
def grid(P):
    r, c = P.shape[:2]; V = P.reshape(-1, 3); i = np.arange(r * c).reshape(r, c); a, b, d, e = i[:-1, :-1].ravel(), i[:-1, 1:].ravel(), i[1:, :-1].ravel(), i[1:, 1:].ravel(); return V, np.concatenate([np.stack([a, d, b], 1), np.stack([b, d, e], 1)])
def outward(V, F):
    v = V[F]; vol = np.einsum("ij,ij->i", v[:, 0], np.cross(v[:, 1], v[:, 2])).sum(); return F if vol > 0 else F[:, ::-1]
def solid(P, kind):
    P = np.asarray(P, float); P = np.concatenate([P, P[:, :1]], 1); V, F = grid(P); r, c = P.shape[:2]; n = len(V); V = np.vstack([V, P[0].mean(0), P[-1].mean(0)]); i = np.arange(c - 1); F = np.vstack([F, np.stack([np.full(c - 1, n), i, i + 1], 1), np.stack([np.full(c - 1, n + 1), (r - 1) * c + i + 1, (r - 1) * c + i], 1)]); return V, outward(V, F), np.full(len(F), kind)
def join(parts): V = np.vstack([p[0] for p in parts]); off = np.cumsum([0] + [len(p[0]) for p in parts[:-1]]); return V, np.vstack([p[1] + o for p, o in zip(parts, off)]), np.concatenate([p[2] for p in parts])
# ------------------------------------------------------------------ the body
class Body:
    def __init__(s, **k):
        s.__dict__.update(dict(nF=5.0, nR=5.0, sweepF=0.16, sweepR=0.10, flare=(0.03, 0.04), hump=(0.03, 0.04), arch=0.045, side=[(0, 0.93), (0.28, 0.975), (0.52, 1.0), (0.74, 0.99), (0.90, 0.955), (1, 0.90)], waist=[(-3, 1), (3, 1)], crown=2.6, ng=4.5, ngr=3.6, gsweep=0.22, gback=0.10, gwaist=0.90, bow=0.10, roofcrown=0.035, dent=[])); s.__dict__.update(k)
        s.zf, s.zr = s.axles; s.bot, s.bel, s.top_ = curve(s.bottom), curve(s.belt), curve(s.top); s.nose_, s.tail_, s.sec, s.wz = curve(s.nose), curve(s.tail), curve(s.side), curve(s.waist)
        n = 400; a = np.linspace(0, math.pi, n); x, z = s.ring_(a, np.array([0.6])); d = np.hypot(np.gradient(x[0]), np.gradient(z[0])) + 0.004 * 0; dens = d * (1 + 1.6 * bump(z[0] - s.zf, 0.5) + 1.6 * bump(z[0] - s.zr, 0.5)); c = np.cumsum(dens); c = (c - c[0]) / (c[-1] - c[0]); s.a = np.interp(np.linspace(0, 1, s.__dict__.get("n", 104)), c, a)
    def ring_(s, a, t):
        t = np.asarray(t)[:, None]; mid = (s.zf + s.zr) / 2; c, q = np.cos(a), np.sin(a); front = c > 0; Zf, Zr = s.nose_(t), s.tail_(t); nn = np.where(front, s.nF, s.nR); u = np.abs(q) ** (2 / nn); w = np.abs(c) ** (2 / nn); x = np.broadcast_to(u, (len(t), len(a))) * s.W; z = np.where(front, mid + (Zf - mid) * w - s.sweepF * u ** 2 * w, mid + (Zr - mid) * w + s.sweepR * u ** 2 * w); x = x * s.sec(t) * s.wz(z); return x, z
    def lower(s):
        t = np.concatenate([np.linspace(0, 0.80, 17), 1 - 0.20 * np.cos(np.linspace(0.18, 1, 6) * math.pi / 2)]); x, z = s.ring_(s.a, t); tt = t[:, None]; b, h = s.bot(z), s.bel(z); y = b + (h - b) * tt
        rnd = smooth(0.80, 1.0, tt); x = x * (1 - 0.055 * rnd ** 2); near = (np.abs(x) / s.W) ** 6
        for i, za in enumerate((s.zf, s.zr)): r = np.hypot(z - za, y - s.R[i]); x = x + s.flare[i] * near * bump(np.maximum(r - s.R[i] - s.arch, 0), 0.15) * smooth(1.02, 0.80, tt)
        for f in s.dent: x = x + near * f(z, y, tt)
        P = np.stack([x, y, z], 2); q = np.cos(np.linspace(0, math.pi / 2, 12)[1:]) ** 0.85; X, Zz = P[-1, :, 0], P[-1, :, 2]; Yb = P[-1, :, 1]; Yt = np.maximum(s.top_(Zz), Yb - 0.02); L = [P[-1]]
        for v in q:
            yy = Yb + (Yt - Yb) * (1 - v ** s.crown)
            for i, za in enumerate((s.zf, s.zr)): yy = yy + s.hump[i] * bump(Zz - za, 0.42) * bump(v - 0.72, 0.20)
            L.append(np.stack([X * v, yy, Zz], 1))
        D = np.array(L); view = np.zeros(len(s.a) - 1, int); dx, dz = np.diff(x[8]), np.diff(z[8]); nx, nz = -dz, dx; l = np.hypot(nx, nz) + 1e-9; nz = nz / l; mz = (z[8][1:] + z[8][:-1]) / 2; view = np.where(np.abs(nz) < 0.62, SIDE, np.where(mz > 0, FRONT, BACK)); s.view = view
        V1, F1 = grid(P); K1 = np.tile(np.tile(view, len(t) - 1), 2); V2, F2 = grid(D); K2 = np.full(len(F2), TOP); base = np.stack([P[0] * [v, 1, 1] for v in (1.0, 0.5, 0.0)]); V3, F3 = grid(base); K3 = np.full(len(F3), WELL)
        V, F, K = join([(V1, F1, K1), (V2, F2, K2), (V3, F3[:, ::-1], K3)]); s.P, s.D = P, D; return s.cut(*mirror(V, F, K))
    def cut(s, V, F, K):
        key = np.round(V * 20000).astype(np.int64); _, first, inv = np.unique(key, axis=0, return_index=True, return_inverse=True); V = V[first]; F = inv.ravel()[F]; ok = (F[:, 0] != F[:, 1]) & (F[:, 1] != F[:, 2]) & (F[:, 0] != F[:, 2]); F, K = F[ok], K[ok]; F = outward(V, F); me = bpy.data.meshes.new("b"); me.from_pydata(V.tolist(), [], F.tolist()); mats = [bpy.data.materials.get(str(i)) or bpy.data.materials.new(str(i)) for i in range(6)]
        for m in mats: me.materials.append(m)
        me.polygons.foreach_set("material_index", K.tolist()); o = bpy.data.objects.new("b", me); bpy.context.collection.objects.link(o)
        for i, za in enumerate((s.zf, s.zr)):
            for sd in (-1, 1):
                a = np.linspace(0, 2 * math.pi, 49)[:-1]; R = s.R[i] + s.arch; q = [np.stack([np.full(48, X), s.R[i] + np.sin(a) * R * rr, za + np.cos(a) * R * rr], 1) for X, rr in ((sd * 0.52, 0.96), (sd * 1.4, 1.0))]; cv, cf, _ = solid(np.array(q), 0); cm = bpy.data.meshes.new("c"); cm.from_pydata(cv.tolist(), [], cf.tolist()); [cm.materials.append(m) for m in mats]; cm.polygons.foreach_set("material_index", [WELL] * len(cf)); c = bpy.data.objects.new("c", cm); bpy.context.collection.objects.link(c); m = o.modifiers.new("x", "BOOLEAN"); m.operation = "DIFFERENCE"; m.solver = "EXACT"; m.object = c
        me2 = bpy.data.meshes.new_from_object(o.evaluated_get(bpy.context.evaluated_depsgraph_get())); me2.calc_loop_triangles(); V = np.array([v.co for v in me2.vertices]); F = np.array([t.vertices for t in me2.loop_triangles]); K = np.array([t.material_index for t in me2.loop_triangles])
        for q in list(bpy.data.objects): bpy.data.objects.remove(q)
        return V, F, K
    # the cabin: glass all round, a roof on top. cowl and hips: where screen and back window start, roof: from where to where, high, wide at foot and roof
    def cabin(s):
        t = np.concatenate([np.linspace(0, 0.9, 13), [0.94, 0.975, 1.0]]); a = np.concatenate([np.linspace(0, 0.62, 12), np.linspace(0.62, 2.55, 34)[1:], np.linspace(2.55, math.pi, 12)[1:]]); s.ca = a; X, Y, Z = s.cab(a[None, :], t[:, None]); P = np.stack([X, Y, Z], 2); s.C = P; L = [P[-1]]
        xm = X[-1].max(); zm, zh = (Z[-1].max() + Z[-1].min()) / 2, np.ptp(Z[-1]) / 2; up = lambda v: s.roofcrown * (1 - np.abs(X[-1] * v / xm) ** 2.4) * (1 - np.abs((Z[-1] - zm) / zh) ** 3)
        for v in np.cos(np.linspace(0, math.pi / 2, 9)[1:]): L.append(np.stack([X[-1] * v, Y[-1] + np.maximum(up(v) - up(1.0), 0), Z[-1]], 1))
        V1, F1 = grid(P); m = (a[1:] + a[:-1]) / 2; k = np.where((m < s.A) | (m > s.C_), TOP, SIDE); K1 = np.tile(np.tile(k, len(t) - 1), 2); V2, F2 = grid(np.array(L)); V, F, K = join([(V1, F1, K1), (V2, F2, np.full(len(F2), TOP))]); V, F, K = mirror(V, F, K); c = V.mean(0) - [0, 0.3, 0]; v = V[F]; n = np.cross(v[:, 1] - v[:, 0], v[:, 2] - v[:, 0]); flip = ((v.mean(1) - c) * n).sum(1) < 0; F[flip] = F[flip][:, ::-1]; return V, F, K
    A = 0.62; C_ = 2.50
    def cab(s, a, t):
        a, t = np.broadcast_arrays(np.asarray(a, float), np.asarray(t, float)); c, q = np.cos(a), np.sin(a); fr = c > 0; e = t + s.bow * t * (1 - t) * 2; zc = np.where(fr, s.cowl + (s.roof[0] - s.cowl) * e, s.hips + (s.roof[1] - s.hips) * e); mid = (s.roof[0] + s.roof[1]) / 2; nn = np.where(fr, s.ng, s.ngr); u = np.abs(q) ** (2 / nn); w = np.abs(c) ** (2 / nn); z = mid + (zc - mid) * w; z = z + np.where(fr, -s.gsweep, s.gback) * u ** 2 * w; wd = s.wide[0] + (s.wide[1] - s.wide[0]) * (t ** 1.15); g = 1 - (1 - s.gwaist) * smooth(mid, s.hips, z); x = u * wd * g; yb = s.top_(z) - 0.05; rf = s.high - s.roofcrown - 0.012 * smooth(mid, s.roof[1], z); y = yb + (rf - yb) * t; x = x * (1 - 0.06 * smooth(0.9, 1.0, t) ** 2); return x, y, z
def mirror(V, F, K): V2 = V * [-1, 1, 1]; return np.vstack([V, V2]), np.vstack([F, F[:, ::-1] + len(V)]), np.concatenate([K, K])
# ------------------------------------------------------------------ the skin
SS = 2; N = 1024; VIEW = {SIDE: (0, 0, 1024, 340, -2.6, 2.6, 1.70), TOP: (0, 340, 1024, 230, -2.6, 2.6, 1.15), FRONT: (0, 570, 512, 454, 0.0, 1.15, 1.02), BACK: (512, 570, 512, 454, 0.0, 1.15, 1.02)}      # x, y, w, h in the picture; what it shows across, and how high
class Skin:
    def __init__(s): s.l = {k: Image.new("L", (N * SS, N * SS), v) for k, v in dict(glass=0, trim=0, shade=255).items()}; s.lamp = Image.new("RGB", (N * SS, N * SS)); s.paint = {}
    def px(s, view, p):
        x0, y0, w, h, a, b, top = VIEW[view]; p = np.asarray(p, float); u = x0 + (p[:, 0] - a) / (b - a) * w; v = y0 + h - p[:, 1] / top * h; return [(float(q), float(r)) for q, r in zip(u * SS, v * SS)]
    def size(s, view, m): x0, y0, w, h, a, b, top = VIEW[view]; return m / (b - a) * w * SS
    def im(s, layer): return s.lamp if layer == "lamp" else s.l[layer]
    def clip(s, view, f):
        x0, y0, w, h = VIEW[view][:4]
        for n in ("glass", "trim", "shade", "lamp"):
            im = s.im(n); tile = im.crop((x0 * SS, y0 * SS, (x0 + w) * SS, (y0 + h) * SS)); d = ImageDraw.Draw(tile); f(n, d); im.paste(tile, (x0 * SS, y0 * SS))
    def poly(s, view, pts, layer, v=255, r=0.0):
        pts = np.asarray(pts, float); pts = soften(pts, r) if r else pts; x0, y0 = VIEW[view][:2]; o = [(a - x0 * SS, b - y0 * SS) for a, b in s.px(view, pts)]; s.clip(view, lambda n, d: d.polygon(o, fill=v) if n == layer else None); return s
    def line(s, view, pts, width, layer, v=0, closed=False, r=0.0):
        pts = np.asarray(pts, float); pts = soften(pts, r, closed) if r else pts; x0, y0 = VIEW[view][:2]; o = [(a - x0 * SS, b - y0 * SS) for a, b in s.px(view, pts)]; o = o + o[:2] if closed else o; w = max(1, round(s.size(view, width))); s.clip(view, lambda n, d: d.line(o, fill=v, width=w, joint="curve") if n == layer else None); return s
    def disc(s, view, c, r, layer, v=255, ry=None): a = np.linspace(0, 2 * math.pi, 40)[:-1]; return s.poly(view, np.stack([c[0] + np.cos(a) * r, c[1] + np.sin(a) * (ry or r)], 1), layer, v)
    def mesh(s, view, pts, step, r=0.0, v=60):        # a grille: black, with a net in front
        s.poly(view, pts, "trim", 255, r); s.poly(view, pts, "shade", 40, r); pts = np.asarray(pts, float); mask = Image.new("L", (N * SS, N * SS)); ImageDraw.Draw(mask).polygon(s.px(view, soften(pts, r) if r else pts), fill=255); net = Image.new("L", (N * SS, N * SS)); d = ImageDraw.Draw(net); lo, hi = pts.min(0), pts.max(0)
        for q in np.arange(lo[1], hi[1], step): d.line(s.px(view, [[lo[0], q], [hi[0], q]]), fill=v, width=max(1, round(s.size(view, step * 0.32))))
        for q in np.arange(lo[0], hi[0], step * 1.7): d.line(s.px(view, [[q, lo[1]], [q, hi[1]]]), fill=v, width=max(1, round(s.size(view, step * 0.25))))
        both = Image.fromarray(np.where((np.array(mask) > 0) & (np.array(net) > 0), 255, 0).astype(np.uint8)); s.l["shade"].paste(140, mask=both)
    def slats(s, view, pts, step, r=0.0, up=False):
        s.poly(view, pts, "trim", 255, r); s.poly(view, pts, "shade", 30, r); pts = np.asarray(pts, float); lo, hi = pts.min(0), pts.max(0); mask = Image.new("L", (N * SS, N * SS)); ImageDraw.Draw(mask).polygon(s.px(view, soften(pts, r) if r else pts), fill=255); net = Image.new("L", (N * SS, N * SS)); d = ImageDraw.Draw(net)
        for q in np.arange(lo[0 if up else 1] + step / 2, hi[0 if up else 1], step): d.line(s.px(view, [[q, lo[1]], [q, hi[1]]] if up else [[lo[0], q], [hi[0], q]]), fill=255, width=max(1, round(s.size(view, step * 0.5))))
        s.l["shade"].paste(150, mask=Image.fromarray(np.where((np.array(mask) > 0) & (np.array(net) > 0), 255, 0).astype(np.uint8)))
    def gap(s, view, pts, r=0.0, closed=False, w=0.009): s.line(view, [[a, b - 0.006] for a, b in pts], w * 1.3, "shade", 285 if False else 255, closed, r); return s.line(view, pts, w, "shade", 40, closed, r)
    # a lamp behind clear cover: dark bowl, bright eyes, a strip
    def bowl(s, view, pts, r=0.02, tone=(26, 28, 32)): s.poly(view, pts, "glass", 255, r); s.poly(view, pts, "lamp", tone, r); return s.line(view, pts, 0.007, "shade", 30, True, r)
    def eye(s, view, c, r, ry=None): s.disc(view, c, r, "lamp", (120, 124, 130), ry); s.disc(view, c, r * 0.80, "lamp", (34, 36, 42), (ry or r) * 0.80); s.disc(view, c, r * 0.60, "lamp", (235, 240, 250), (ry or r) * 0.60); return s
    def red(s, view, pts, r=0.02, v=(150, 6, 8)): s.poly(view, pts, "glass", 255, r); s.poly(view, pts, "lamp", v, r); return s.line(view, pts, 0.007, "shade", 30, True, r)
    def save(s, path):
        q = lambda im: im.resize((N, N), Image.LANCZOS); Image.merge("RGB", [q(s.l["glass"]), q(s.l["trim"]), q(s.l["shade"])]).save(path + "_coat.jpg", quality=93, subsampling=0); q(s.lamp).save(path + "_lamp.jpg", quality=92, subsampling=0)
class Wrap:
    # draws on the front (or the back) and round the corner onto the side in one go. w = metres along the body from the middle, y = height
    def __init__(s, k, b, rear=False): s.k, s.b, s.view = k, b, BACK if rear else FRONT; a = np.linspace(0, math.pi, 1500); a = a[::-1] if rear else a; x, z = b.ring_(a, np.array([0.6])); s.a = a; s.w = np.concatenate([[0], np.cumsum(np.hypot(np.diff(x[0]), np.diff(z[0])))])
    def on(s, pts, closed=True):
        p = np.asarray(pts, float); q = np.vstack([p, p[:1]]) if closed else p; q = np.vstack([np.stack([np.linspace(q[i, k], q[i + 1, k], 14)[:-1] for k in (0, 1)], 1) for i in range(len(q) - 1)] + [q[-1:]]); a = np.interp(q[:, 0], s.w, s.a); f, d = [], []
        for ai, y in zip(a, q[:, 1]):
            t = 0.6
            for _ in range(5): x, z = s.b.ring_(np.array([ai]), np.array([t])); z = z[0, 0]; t = float(np.clip((y - s.b.bot(z)) / (s.b.bel(z) - s.b.bot(z)), 0, 1))
            f.append((x[0, 0], y)); d.append((z, y))
        return ((s.view, f), (SIDE, d))
    def poly(s, pts, layer, v=255, r=0.0):
        for view, p in s.on(soften(np.asarray(pts, float), r) if r else pts): s.k.poly(view, p, layer, v)
    def line(s, pts, width, layer, v=0, closed=False, r=0.0):
        for view, p in s.on(soften(np.asarray(pts, float), r, closed) if r else pts, closed): s.k.line(view, p, width, layer, v)
    def gap(s, pts, r=0.0): s.line(pts, 0.010, "shade", 40, False, r)
    def ring(s, c, r, v, ry=None): a = np.linspace(0, 2 * math.pi, 30)[:-1]; s.poly(np.stack([c[0] + np.cos(a) * r, c[1] + np.sin(a) * (ry or r)], 1), "lamp", v)
    def bowl(s, pts, r=0.02, tone=(26, 28, 32)): s.poly(pts, "glass", 255, r); s.poly(pts, "lamp", tone, r); s.line(pts, 0.010, "shade", 30, True, r)
    def eye(s, c, r): s.ring(c, r, (125, 128, 134)); s.ring(c, r * 0.80, (34, 36, 42)); s.ring(c, r * 0.60, (235, 240, 250))
    def red(s, pts, r=0.02, v=(150, 6, 8)): s.bowl(pts, r, v)
def soften(p, r, closed=True):
    out = []; n = len(p)
    for i in range(n):
        if not closed and i in (0, n - 1): out.append(p[i]); continue
        a, b, c = p[i - 1], p[i], p[(i + 1) % n]; u, v = a - b, c - b; lu, lv = np.linalg.norm(u) + 1e-9, np.linalg.norm(v) + 1e-9; k = min(r, lu * 0.45, lv * 0.45); p0, p1 = b + u / lu * k, b + v / lv * k
        for t in np.linspace(0, 1, 6): out.append((1 - t) ** 2 * p0 + 2 * t * (1 - t) * b + t * t * p1)
    return np.array(out)
def glaze(b, k, posts=(), back=True, front=True, belt=0.10, head=0.93, a0=None, a1=None, quarter=None):
    # windows, straight from the shape of the cabin
    def on(a, t): x, y, z = b.cab(np.asarray(a, float), np.asarray(t, float)); return x, y, z
    if front: al = np.linspace(0, b.A - 0.10, 20); x, y, z = on(al, np.full(20, 0.10)); x2, y2, z2 = on(al[::-1], np.full(20, 0.955)); p = np.concatenate([np.stack([z, x], 1), np.stack([z2, x2], 1)]); k.poly(TOP, p, "glass"); k.line(TOP, p, 0.018, "trim", 255, True); k.line(TOP, p, 0.018, "shade", 70, True)
    if back: al = np.linspace(math.pi, b.C_ + 0.12, 20); x, y, z = on(al, np.full(20, 0.14)); x2, y2, z2 = on(al[::-1], np.full(20, 0.93)); p = np.concatenate([np.stack([z, x], 1), np.stack([z2, x2], 1)]); k.poly(TOP, p, "glass"); k.line(TOP, p, 0.016, "trim", 255, True); k.line(TOP, p, 0.016, "shade", 70, True)
    a0 = a0 or b.A + 0.10; a1 = a1 or b.C_ - 0.16; al = np.linspace(a0, a1, 44); lo = np.full(44, belt); hi = np.full(44, head); x, y, z = on(al, lo); x2, y2, z2 = on(al[::-1], hi); p = np.concatenate([np.stack([z, y], 1), np.stack([z2, y2], 1)]); p = soften(p[[0, 11, 22, 33, 43, 44, 55, 66, 77, 87]], 0.03); k.poly(SIDE, p, "glass"); k.line(SIDE, p, 0.020, "trim", 255, True); k.line(SIDE, p, 0.020, "shade", 60, True)
    for z0, lean, w in posts: y0 = float(b.bel(z0)) + 0.01; q = np.array([[z0, y0], [z0 + lean * (b.high + 0.05 - y0) / (b.high - 0.5), b.high + 0.05]]); k.line(SIDE, q, w, "glass", 0); k.line(SIDE, q, w, "trim", 255); k.line(SIDE, q, w, "shade", 120)
    return p
# ------------------------------------------------------------------ things to bolt on
def foil(chord, thick, camber, n=9): x = (1 - np.cos(np.linspace(0, math.pi, n))) / 2; t = thick * (1.48 * np.sqrt(x) - 0.63 * x - 1.76 * x ** 2 + 1.42 * x ** 3 - 0.51 * x ** 4) * 2; c = camber * 4 * x * (1 - x); up = np.stack([x * chord, c + t], 1); lo = np.stack([x * chord, c - t], 1)[::-1]; return np.vstack([up, lo[1:-1]])
def wing(width, chord, y, z, tilt=0.14, kind=CARBON, gull=0.0, plates=0.16, posts=(0.42,), foot=0.9, sweep=0.0, thick=0.05):
    C = foil(chord, thick * chord, -0.06 * chord); L = []; out = []
    for x in np.linspace(-width / 2, width / 2, 15): u = abs(x) / (width / 2); L.append(np.stack([np.full(len(C), x), y + C[:, 1] + np.sin(tilt) * C[:, 0] + gull * (1 - u ** 2), z - C[:, 0] * math.cos(tilt) - sweep * u ** 2], 1))
    out.append(solid(np.array(L), kind))
    for s in (-1, 1):
        if plates > 0: X = s * width / 2; q = np.array([[z + 0.03, y + 0.05], [z - chord - 0.05, y + 0.10 + tilt * chord], [z - chord - 0.06, y - plates * 0.7], [z - chord * 0.3, y - plates], [z + 0.03, y - plates * 0.45]]); a = np.stack([np.full(5, X - 0.009), q[:, 1], q[:, 0]], 1); out.append(solid(np.array([a, a + [0.018, 0, 0]]), kind))
        for p in posts: X = s * p; a = np.array([[z - chord * 0.25, y + 0.01], [z - chord * 0.75, y + 0.03], [z - chord * 0.55, foot], [z + 0.10, foot]]); a = np.stack([np.full(4, X - 0.011), a[:, 1], a[:, 0]], 1); out.append(solid(np.array([a, a + [0.022, 0, 0]]), DARK))
    return out
def pipe(at, r, length=0.16, kind=METAL, oval=1.0):
    a = np.linspace(0, 2 * math.pi, 19)[:-1]; ring = lambda rr, z: np.stack([at[0] + np.cos(a) * rr * oval, at[1] + np.sin(a) * rr, np.full(18, at[2] + z)], 1); V, F = grid(np.concatenate([np.array([ring(r, length), ring(r, 0), ring(r * 0.86, 0), ring(r * 0.80, length)]), np.array([ring(r, length)[:0]] * 0).reshape(0, 18, 3)])); i = np.arange(18); 
    P = np.array([ring(r, length), ring(r, 0.004), ring(r * 0.97, 0), ring(r * 0.86, 0.0), ring(r * 0.82, length * 0.7)]); P = np.concatenate([P, P[:, :1]], 1); V, F = grid(P); v = V[F]; n = np.cross(v[:, 1] - v[:, 0], v[:, 2] - v[:, 0]); c = v.mean(1) - at; good = (n[:, :2] * c[:, :2]).sum(1); o = np.arange(len(F)) % (len(F) // 2) // 18; F = np.where((((o < 3) == (good > 0)))[:, None], F, F[:, ::-1]); cap = np.stack([np.full(18, len(V)), 4 * 19 + i, 4 * 19 + i + 1], 1); return [(np.vstack([V, [at[0], at[1], at[2] + length * 0.7]]), np.vstack([F, cap]), np.concatenate([np.full(len(F), kind), np.full(18, DARK)]))]
def rounded(c, s, kind, r=0.35, n=4.0):         # a soft box
    u = np.linspace(-math.pi / 2, math.pi / 2, 9); v = np.linspace(0, 2 * math.pi, 21)[:-1]; f = lambda q, e: np.sign(q) * np.abs(q) ** (2 / e); L = [np.stack([c[0] + s[0] / 2 * f(np.cos(p) * np.ones(20), n) * f(np.cos(v), n), np.full(20, c[1] + s[1] / 2 * f(np.sin(p), n)), c[2] + s[2] / 2 * f(np.cos(p) * np.ones(20), n) * f(np.sin(v), n)], 1) for p in u[1:-1]]; return solid(np.array(L), kind)
def mirrors(b, z, y, x, kind=PAINT, size=(0.19, 0.115, 0.15), arm=0.10):
    out = []
    for s in (-1, 1): out += [rounded((s * (x + arm + size[0] / 2), y, z), size, kind, n=3.2), rounded((s * (x + arm + size[0] / 2), y + 0.002, z - size[2] * 0.44), (size[0] * 0.86, size[1] * 0.78, size[2] * 0.25), METAL, n=3.5)]; a = np.array([[s * (x - 0.04), y - 0.07, z + 0.05], [s * (x - 0.04), y - 0.07, z - 0.03], [s * (x + arm + 0.05), y - 0.02, z - 0.03], [s * (x + arm + 0.05), y - 0.02, z + 0.04]]); out.append(solid(np.array([a, a + [0, 0.022, 0]]), DARK))
    return out
def lip(b, t, out_, y, thick=0.016, kind=CARBON, a0=0.0, a1=1.0, rear=False):          # a blade that follows the foot of the body
    a = np.linspace(a0, a1, 24); a = math.pi - a if rear else a; x, z = b.ring_(a, np.array([t])); x, z = x[0], z[0]; d = -out_ if rear else out_; X = np.concatenate([-x[::-1], x[1:]]); Z = np.concatenate([z[::-1], z[1:]]); Y = np.full(len(X), y); I = np.stack([X * 0.80, Y, Z - (0.30 if not rear else -0.30)], 1); O = np.stack([X * (1 + 0.35 * out_), Y, Z + d], 1); R = np.stack([I, O, O + [0, thick, 0], I + [0, thick, 0]], 1); return [solid(R, kind)]
def skirt(b, z0, z1, y, out_=0.03, high=0.05, kind=CARBON):
    L = []; o = []
    for s in (-1, 1):
        z = np.linspace(z0, z1, 8); x = b.W * b.sec(0.05) * b.wz(z); L = np.array([[[s * (q - 0.06), y, w], [s * (q + out_), y, w], [s * (q + out_), y + 0.012, w], [s * (q - 0.02), y + high, w]] for q, w in zip(x, z)]); o.append(solid(L, kind))
    return o
def turned(prof, kind, n=40): a = np.linspace(0, 2 * math.pi, n + 1); P = np.array([[[x, r * math.cos(t), r * math.sin(t)] for t in a] for x, r in prof]); V, F = grid(P); return V, F, np.full(len(F), kind)
def wheel(style):          # standing in the y/z plane, outside towards +x, the tyre's radius 1
    X = [turned([(-0.44, 0.70), (-0.49, 0.80), (-0.49, 0.92), (-0.44, 0.975), (-0.36, 1.0), (0.36, 1.0), (0.44, 0.975), (0.49, 0.92), (0.50, 0.81), (0.45, 0.715)], TYRE), turned([(0.45, 0.715), (0.475, 0.735), (0.47, 0.705), (0.42, 0.68), (0.14, 0.655), (-0.42, 0.67)], METAL if style != 2 else DARK), turned([(0.02, 0.56), (0.02, 0.20)], METAL), turned([(-0.05, 0.655), (-0.05, 0.0)], DARK, 24)]
    a = np.linspace(-0.55, 0.55, 8) + math.pi * 0.5; L = [[[x, r * math.cos(t + 1.57), r * math.sin(t + 1.57)] for x, r in ((-0.02, 0.36), (0.16, 0.36), (0.16, 0.60), (-0.02, 0.60))] for t in a]; X.append(solid(np.array(L), SIGNAL))
    def spoke(a0, w0, w1, r0, r1, x0, x1, kind, deep=0.09, lean=0.0, bend=1.6):
        L = []
        for u in np.linspace(0, 1, 6): r = r0 + (r1 - r0) * u; w = w0 + (w1 - w0) * u; x = x0 + (x1 - x0) * u ** bend; a = a0 + lean * u; c = np.array([math.cos(a), math.sin(a)]); q = np.array([-math.sin(a), math.cos(a)]); L.append([[xx, *(c * r + q * ww)] for ww, xx in ((-w, x - deep * 0.35), (-w * 0.55, x), (w * 0.55, x), (w, x - deep * 0.35), (w * 0.8, x - deep), (-w * 0.8, x - deep))])
        return solid(np.array(L), kind)
    T = 2 * math.pi
    if style == 0: X += [spoke(T * (i + s * 0.13) / 5, 0.045, 0.034, 0.10, 0.69, 0.33, 0.44, METAL, lean=s * 0.12) for i in range(5) for s in (-1, 1)]
    elif style == 1: X += [spoke(T * i / 10, 0.036, 0.030, 0.10, 0.69, 0.30, 0.45, METAL, lean=0.0) for i in range(10)]
    elif style == 2: X += [spoke(T * i / 5, 0.10, 0.125, 0.10, 0.68, 0.24, 0.38, DARK, 0.12) for i in range(5)] + [turned([(0.455, 0.72), (0.485, 0.70), (0.455, 0.67), (0.33, 0.655)], METAL)]
    elif style == 3: X += [spoke(T * i / 6, 0.055, 0.045, 0.10, 0.69, 0.32, 0.42, SECOND, 0.10) for i in range(6)]
    elif style == 4: X += [spoke(T * (i + s * 0.10) / 7, 0.028, 0.026, 0.12, 0.69, 0.27, 0.45, DARK, lean=s * 0.10) for i in range(7) for s in (-1, 1)] + [turned([(0.455, 0.72), (0.480, 0.705), (0.455, 0.69)], SIGNAL)]
    else: X += [turned([(0.42, 0.68), (0.36, 0.50), (0.35, 0.16), (0.38, 0.0)], METAL)] + [spoke(T * i / 8, 0.05, 0.05, 0.30, 0.58, 0.352, 0.395, DARK, 0.03) for i in range(8)]
    X += [turned([(0.28, 0.14), (0.38, 0.125), (0.405, 0.085), (0.405, 0.0)], METAL if style not in (2, 4) else DARK, 18)]; return join(X)
# ------------------------------------------------------------------ normals, darkness in the corners, and into the file
def tree_of(V, F): return BVHTree.FromPolygons([Vector(p) for p in V], [tuple(map(int, f)) for f in F])
def dress(V, F, K, W=None, hard=34.0, ao=True):
    W_ = np.zeros(len(F), int) if W is None else W; v = V[F]; n = np.cross(v[:, 1] - v[:, 0], v[:, 2] - v[:, 0]); area = np.linalg.norm(n, axis=1); ok = area > 1e-9; F, K, W_, n, area = F[ok], K[ok], W_[ok], n[ok], area[ok]; u = n / area[:, None]
    key = np.round(V * 2500).astype(np.int64); _, weld = np.unique(key, axis=0, return_inverse=True); weld = weld.ravel(); Q = weld[F].ravel(); fa = np.repeat(np.arange(len(F)), 3); order = np.argsort(Q); cut = np.flatnonzero(np.diff(Q[order])) + 1; Nn = np.zeros((len(F) * 3, 3)); c = math.cos(math.radians(hard))
    for g in np.split(order, cut): f = fa[g]; m = (u[f] @ u[f].T) > c; Nn[g] = m @ (u[f] * area[f][:, None])
    Nn /= np.linalg.norm(Nn, axis=1)[:, None] + 1e-12; P = V[F].reshape(-1, 3); KK = np.repeat(K, 3); WW = np.repeat(W_, 3); A = np.ones(len(P))
    if ao:
        t = tree_of(V, F); D = np.random.default_rng(3).normal(size=(40, 3)); D /= np.linalg.norm(D, axis=1)[:, None]; q = np.round(np.hstack([P * 200, Nn * 4])).astype(np.int64); _, first, back = np.unique(q, axis=0, return_index=True, return_inverse=True); val = np.ones(len(first))
        for i, j in enumerate(first):
            p, nn = P[j] + Nn[j] * 0.012, Nn[j]; d = np.where((D @ nn)[:, None] < 0, -D, D); hit = w = 0.0
            for e in d: k = float(e @ nn); w += k; h = t.ray_cast(Vector(p), Vector(e), 1.4); g = (h[0] is None) and not (e[1] < -0.02 and p[1] / -e[1] < 1.2); hit += k * g + (0.35 * k if h[0] is None and not g else 0)
            val[i] = hit / w
        A = val[back.ravel()]
    q = np.round(np.hstack([P * 4000, Nn * 60, KK[:, None], WW[:, None], A[:, None] * 40])).astype(np.int64); _, first, back = np.unique(q, axis=0, return_index=True, return_inverse=True); return P[first], Nn[first], KK[first], A[first], WW[first], back.reshape(-1, 3)
def save(path, name, parts, info):
    blob = []; at = 0; head = dict(name=name, info=info, parts={})
    def put(a):
        nonlocal at
        a = np.ascontiguousarray(a); s = at; blob.append(a.tobytes()); at += a.nbytes; return [s, int(a.size)]
    for p, (V, Nn, K, A, W, F, *mark) in parts.items(): lo, hi = V.min(0), V.max(0) + 1e-6; head["parts"][p] = dict(n=len(V), lo=lo.round(5).tolist(), hi=hi.round(5).tolist(), p=put(np.round((V - lo) / (hi - lo) * 65535).astype("<u2")), nn=put(np.round(Nn * 127).astype(np.int8)), c=put(np.stack([K * 20 + 10, np.round(np.clip(A, 0, 1) * 255), W * 40 + 20, mark[0] if mark else np.full(len(K), 255)], 1).astype(np.uint8)), f=put(F.astype("<u2")))
    data = b"".join(blob); open(path, "w").write(json.dumps(head, separators=(",", ":")) + "\n" + str(len(data)) + "\n" + base64.b64encode(zlib.compress(data, 9)).decode() + "\n"); return {k: (len(v[0]), len(v[-1])) for k, v in parts.items()}
def thin(V, F, K, W, share):
    out = []; ww = []
    for k in np.unique(K * 10 + W):
        m = K * 10 + W == k; f = F[m]; ids, inv = np.unique(f, return_inverse=True); me = bpy.data.meshes.new("t"); me.from_pydata(V[ids].tolist(), [], inv.reshape(-1, 3).tolist()); o = bpy.data.objects.new("t", me); bpy.context.collection.objects.link(o); d = o.modifiers.new("d", "DECIMATE"); d.ratio = share; m2 = bpy.data.meshes.new_from_object(o.evaluated_get(bpy.context.evaluated_depsgraph_get())); m2.calc_loop_triangles(); v2 = np.array([v.co for v in m2.vertices]); f2 = np.array([t.vertices for t in m2.loop_triangles]); bpy.data.objects.remove(o)
        if len(f2): out.append((v2, f2, np.full(len(f2), k // 10))); ww.append(np.full(len(f2), k % 10))
    return (*join(out), np.concatenate(ww))
CARS = {}
def car(f): CARS[f.__name__] = f; return f
def build(id, f, out):
    for o in list(bpy.data.objects): bpy.data.objects.remove(o)
    b, k, X, info = f(); V1, F1, W1 = b.lower(); V2, F2, W2 = b.cabin(); parts = [(V1, F1, np.where(W1 == WELL, DARK, SKIN)), (V2, F2, np.full(len(F2), SKIN))]; W = [np.where(W1 == WELL, 0, W1), W2]
    for q in X: parts.append(q); W.append(np.zeros(len(q[1]), int))
    V, F, K = join(parts); W = np.concatenate(W); wh = wheel(info["style"]); info["size"] = [round(float(v), 3) for v in np.concatenate([V.min(0), V.max(0)])]; info["track"] = [round(b.W * 0.985 - info["tyre"][i] / 2 - 0.005 + b.flare[i] * 0.7, 3) for i in (0, 1)]; info["rim"] = list(b.R); info["axles"] = list(b.axles); print(id, save(out + id + ".txt", info["name"], dict(body=dress(V, F, K, W), far=dress(*thin(V, F, K, W, 0.22), 50.0), wheel=dress(*wh, None, 40.0, False)), info), "%.2f long, %.2f wide, %.2f high" % (V[:, 2].max() - V[:, 2].min(), 2 * b.W, V[:, 1].max())); k.save(out + id)
