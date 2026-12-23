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
        d = join(b.torso(p) - .014, tube, .10); u = unit(b.el - b.sh); t = (q - b.sh) @ u / .33
        if s.k == 'tee': d = join(d, np.maximum(join(b.arm(p) - .015, cone(q, b.sh, b.sh + u * .20, .098 * b.m, .088 * b.m), .03), t - .60), .035)
        else: d = join(d, np.maximum(b.arm(p) - .010, t + .02), .03)
        if fine:
            a = np.arctan2(p[:, 2], p[:, 0]); d = d - .0035 * np.sin(a * 7 + 3 * np.sin(y * 11)) * smooth(1.12, .92, y) - .0026 * np.sin((q[:, 2] - y) * 62 + p[:, 0] * 20) * np.exp(-((q[:, 2] - .16) / .06) ** 2) * smooth(1.15, 1.25, y)
        return d
    def f(s, p, fine=False):
        b = s.b; q = b.half(p); y = p[:, 1]; o = s.outer(p, fine); d = np.maximum(o, s.HEM - y); hole = np.maximum(b.neck_(p) - (.016 if s.k == 'tee' else .024), 1.32 - y + .5 * np.maximum(0, .05 - p[:, 0]) * 0)
        d = np.maximum(d, y - 1.455); d = np.maximum(d, -hole) if s.k == 'vest' else np.maximum(d, -np.maximum(b.neck_(p) - .010, 1.36 - y))   # solid: whatever is inside is hidden by the body
        if s.k == 'vest':
            hood = join(egg(p, (-.105, 1.405, 0), (.055, .062, .105)), cone(q, (-.085, 1.42, .080), (.055, 1.352, .045), .030, .018), .03); hood = np.maximum(hood, -(b.neck_(p) - .012)); d = join(d, hood, .012)
            d = np.minimum(d, np.maximum(np.abs(p[:, 2]) - .0045, np.maximum(np.abs(o) - .003, np.maximum(-p[:, 0], y - 1.33))))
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
def chain(body, n=26):
    """A gold chain lying on the chest: small beads."""
    a = np.linspace(-np.pi, np.pi, n, endpoint=False); f = lambda p: np.minimum(join(body.torso(p), body.neck_(p), .035), 1); y = 1.325 + .085 * smooth(.6, -1, np.cos(a)) - .085 * np.exp(-(a / .55) ** 2)
    o = np.stack([np.full(n, -.01), y, 0 * a], 1).astype(F); w = np.stack([np.cos(a), 0 * a, np.sin(a)], 1).astype(F); r = np.full(n, .22, F)
    wide = np.interp(np.abs(a), [0, .4, 1.4, np.pi], [.0, .3, .9, 1]); r = np.minimum(r, .30)
    for _ in range(70): r -= np.clip(f(o + w * r[:, None]), -.01, .02) * .8
    c = o + w * np.minimum(r, .125)[:, None]; c = settle(f, c, 4) + slope(f, settle(f, c, 4)) * .0045; P = []; t = []
    from kit import loft
    for i in range(n):
        p, tt, _ = loft([(-.0075, .001), (-.004, .0062), (.004, .0062), (.0075, .001)], 6); d = unit(c[(i + 1) % n] - c[i - 1]); t.append(tt + sum(map(len, P))); P.append(p @ basis(d) + c[i])
    return np.concatenate(P).astype(F), np.concatenate(t).astype(np.int32)
