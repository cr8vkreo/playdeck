"""Loose tops, knee pads, chains and wraps, worn over a body."""
from sdf import *
from body import *
from kit import loft
class Shirt:
    """kind 'tee' or 'vest' (a sleeveless hoodie)."""
    HEM = .842
    def __init__(s, body, kind): s.b = body; s.k = kind; s.w = body.waist * (1 + .05 * body.belly) + .05 * body.woman
    def outer(s, p, fine=False):
        b = s.b; q = b.half(p); w = s.w; y = p[:, 1]; flare = .010 * smooth(1.0, .85, y)
        a, c = .150 * w + flare, .174 * w + flare; tube = np.maximum((np.sqrt((p[:, 0] / a) ** 2 + (p[:, 2] / c) ** 2) - 1) * a, .30 * (y - 1.02) - .004)
        d = join(join(b.torso(p), b.neck_(p), .035) - .014, tube, .10); u = unit(b.el - b.sh); t = (q - b.sh) @ u / .33
        if s.k == 'tee': d = join(d, np.maximum(join(b.arm(p) - .015, cone(q, b.sh, b.sh + u * .20, .098 * b.m, .088 * b.m), .03), t - .60), .035)
        if fine:
            a = np.arctan2(p[:, 2], p[:, 0]); d = d - .0035 * np.sin(a * 7 + 3 * np.sin(y * 11)) * smooth(1.12, .92, y) - .0026 * np.sin((q[:, 2] - y) * 62 + p[:, 0] * 20) * np.exp(-((q[:, 2] - .16) / .06) ** 2) * smooth(1.15, 1.25, y)
            # Folds: pulled down and in from the armpits, slack above the hem, rings on the sleeves.
            crease = lambda k: (1 - np.abs(np.sin(k))) ** 2.2; r = np.hypot(q[:, 2] - .165, 1.300 - y); way = np.arctan2(.165 - q[:, 2], 1.300 - y); trunk = smooth(1.31, 1.27, y)
            d = d - .0046 * crease(way * 4.2 + .6 + 7 * r) * np.exp(-((r - .10) / .09) ** 2) * trunk
            d = d - .0040 * crease(y * 38 + 1.5 * np.sin(a * 2 + 1) + a * .8) * smooth(1.06, .95, y) * smooth(.845, .875, y)
            if s.k == 'tee': d = d - .0030 * crease(t * 11 + 1.2 * q[:, 0] * 20) * smooth(.18, .30, t) * smooth(.60, .52, t)
        return d
    def neckline(s, p):
        """Below zero inside the hole for the neck: a crew neck, or a wider one."""
        return np.minimum(length(np.stack([(p[:, 0] - .020) * np.where(p[:, 0] < .020, 1.28, 1), (p[:, 1] - 1.484) * .95, p[:, 2]], 1)) - (.106 if s.k == 'tee' else .120), 1.468 - p[:, 1])
    def f(s, p, fine=False):
        b = s.b; q = b.half(p); y = p[:, 1]; o = s.outer(p, fine); d = np.maximum(o, s.HEM - y)
        d = np.maximum(d, -s.neckline(p))   # solid: whatever is inside is hidden by the body
        if s.k == 'vest':
            hood = join(egg(p, (-.105, 1.405, 0), (.055, .062, .105)), cone(q, (-.085, 1.42, .080), (.055, 1.352, .045), .030, .018), .03); hood = np.maximum(hood, -(b.neck_(p) - .012)); d = join(d, hood, .012)
        return d
def around(f, a, b, spans, grow, n=16):
    """A sleeve around a limb from a to b: spans are (position, extra distance)."""
    a, b = np.asarray(a, F), np.asarray(b, F); u = unit(b - a); M = basis(u); ang = np.linspace(0, 2 * np.pi, n + 1); P = []
    for t, d in spans:
        o = a + (b - a) * t; w = (np.outer(np.cos(ang), M[0]) + np.outer(np.sin(ang), M[2])).astype(F); r = np.full(n + 1, .16, F)
        for _ in range(60): r -= np.clip(f(o + w * r[:, None]), -.01, .02) * .8
        P.append(o + w * (r + grow + d)[:, None])
    t = []; m = n + 1
    for r in range(len(spans) - 1):
        for c in range(n): i, j, x, y = r * m + c, r * m + c + 1, (r + 1) * m + c, (r + 1) * m + c + 1; t += [(i, j, x), (j, y, x)]
    uv = np.stack([np.tile(ang / 2 / np.pi, len(spans)), np.repeat(np.linspace(0, 1, len(spans)), m)], 1); return np.concatenate(P).astype(F), np.array(t, np.int32), uv.astype(F)
def nearest(P, V, T, many=24):
    """The closest spots on a mesh: triangle, shares of its corners, the spot and which way it faces."""
    from scipy.spatial import cKDTree
    A, B, C = V[T[:, 0]], V[T[:, 1]], V[T[:, 2]]; tree = cKDTree(np.concatenate([(A + B + C) / 3, (A + B) / 2, (B + C) / 2, (C + A) / 2])); _, k = tree.query(P, many); k = k % len(T); n = len(P)
    a, b, c = A[k], B[k], C[k]; p = P[:, None]; e0, e1, w = b - a, c - a, p - a; dot = lambda x, y: (x * y).sum(-1); d00, d01, d11, d20, d21 = dot(e0, e0), dot(e0, e1), dot(e1, e1), dot(w, e0), dot(w, e1); den = np.maximum(d00 * d11 - d01 * d01, 1e-14); y = (d11 * d20 - d01 * d21) / den; z = (d00 * d21 - d01 * d20) / den
    s = np.stack([1 - y - z, y, z], -1); s = np.maximum(s, 0); s /= s.sum(-1, keepdims=True); q = (s[..., None] * np.stack([a, b, c], 2)).sum(2); i = np.argmin(((q - p) ** 2).sum(-1), 1); r = np.arange(n); return T[k[r, i]], s[r, i].astype(F), q[r, i].astype(F)
def chain(body, f, V, T, n=56):
    """A gold chain with a small medal: from the nape, over the slope beside the neck, down to the breastbone. Returns points, triangles, and for every link the drawn triangle it hangs on."""
    from kit import loft
    u = np.linspace(0, 1, 40); wide = .082 * body.neck ** .8; front = np.stack([mix(.09, -.020, u ** 1.3), mix(1.222, 1.485, u), wide * np.sin(u * np.pi / 2) ** .85], 1); fo = np.stack([np.cos(u * 1.25), np.sin(u * 1.25), 0 * u], 1); back = np.stack([mix(-.020, -.09, u ** .8), mix(1.485, 1.425, u ** 1.5), wide * np.cos(u * np.pi / 2) ** .85], 1); bo = np.stack([-np.sin(u * 1.35), np.cos(u * 1.35), 0 * u], 1)
    g = np.concatenate([front, back[1:]]).astype(F); o = np.concatenate([fo, bo[1:]]).astype(F); r = np.full(len(g), .16, F)
    for _ in range(80): r -= np.clip(f(g + o * r[:, None]), -.01, .02) * .8
    h = g + o * r[:, None]; h[0, 2] = h[-1, 2] = 0; h = np.concatenate([h, h[-2:0:-1] * v(1, 1, -1)])
    for _ in range(3): h = settle(f, (np.roll(h, 1, 0) + 2 * h + np.roll(h, -1, 0)) / 4, 2)
    ring = np.r_[h, h[:1]]; L = np.r_[0, np.cumsum(length(ring[1:] - ring[:-1]))]; at = np.linspace(0, L[-1], n, endpoint=False); c = np.stack([np.interp(at, L, ring[:, i]) for i in range(3)], 1).astype(F); c = np.r_[c, [c[0] - v(0, .020, 0)]]; c = settle(f, c, 4)
    tri, share, c = nearest(c, V, T); up = slope(f, c, .004); c = c + up * .0062; size = L[-1] / n / .0184 * 1.22; P = []; t = []; which = []
    for i in range(n):
        ahead = unit(c[(i + 1) % n] - c[i - 1]); M = np.stack([np.cross(ahead, up[i]), ahead, up[i]]).astype(F); M /= length(M)[:, None]
        # Flat links, every other one turned.
        p, tt, _ = loft([(-.0092, .0014), (-.0062, .0052), (.0062, .0052), (.0092, .0014)], 6); p = p * v(1.25, size, .62) if i % 2 else p * v(.80, size, .95); t.append(tt + sum(map(len, P))); P.append(p @ M + c[i]); which.append(np.full(len(p), i))
    a = up[n]; M = np.stack([v(0, 0, 1), a, np.cross(v(0, 0, 1), a)]).astype(F); M /= length(M)[:, None]
    p, tt, _ = loft([(-.0030, .0010), (-.0030, .0165), (.0022, .0165), (.0034, .0137), (.0022, .0120), (.0022, .0010)], 14); t.append(tt + sum(map(len, P))); P.append(p @ M + c[n]); which.append(np.full(len(p), n))
    return np.concatenate(P).astype(F), np.concatenate(t).astype(np.int32), tri, share, np.concatenate(which)
