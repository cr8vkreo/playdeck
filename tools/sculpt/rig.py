"""Which bone moves which point. The same names, in the same order, are in
games/ringside/flesh.gd."""
from sdf import *
from body import *
BONES = ['hip', 'waist', 'body', 'neck', 'head'] + [b + s for s in ('1', '0') for b in ('shoulder', 'arm', 'elbow', 'fore', 'groin', 'leg', 'knee', 'shin', 'boot')]
N = {b: i for i, b in enumerate(BONES)}
def chain(W, at, t, bones, stops):
    """Blend along a chain: bones[i] is alone at t == stops[i]."""
    for i, b in enumerate(bones):
        w = np.ones_like(t)
        if i > 0: w = np.minimum(w, np.clip((t - stops[i - 1]) / (stops[i] - stops[i - 1]), 0, 1))
        if i < len(bones) - 1: w = np.minimum(w, np.clip((stops[i + 1] - t) / (stops[i + 1] - stops[i]), 0, 1))
        W[:, N[b]] += at * w
def spine(W, at, y): chain(W, at, y, ['hip', 'waist', 'body', 'neck', 'head'], [.90, 1.02, 1.14, 1.455, 1.50])
def limb(W, at, p, a, b, c, names, wide):
    """Upper bone, joint, lower bone, split by the plane that halves the bend."""
    u, f = unit(b - a), unit(c - b); n = unit(u + f); chain(W, at, (p - b) @ n, names, [-wide, 0, wide])
def skin(body, p, raw=False):
    W = np.zeros((len(p), len(BONES)), F); side = np.where(p[:, 2] >= 0, 1, 0)
    q = body.half(p); arm = smooth(-.045, .045, np.minimum(join(body.torso(p), body.neck_(p), .035), .2) - body.arm(p)) * smooth(.10, .16, q[:, 2])
    for s in (1, 0):
        on = side == s; k = str(s); w = np.zeros((on.sum(), len(BONES)), F); a = arm[on]; r = q[on]; y = r[:, 1]
        leg = smooth(.90, .74, y); rest = np.maximum(0, 1 - a - leg * (a < .01)); leg = leg * (a < .01)
        spine(w, np.maximum(0, 1 - 2 * a) * (1 - leg), y)
        w[:, N['shoulder' + k]] += 1 - np.abs(2 * a - 1); top = np.maximum(0, 2 * a - 1)
        limb(w, top, r, body.sh, body.el, body.ha, ['arm' + k, 'elbow' + k, 'fore' + k], .062)
        low = np.maximum(0, 2 * leg - 1); w[:, N['groin' + k]] += (1 - np.abs(2 * leg - 1)) * (leg > 0)
        w[:, N['hip']] -= 0; limb(w, low, r, THIGH, KNEE, FOOT, ['leg' + k, 'knee' + k, 'shin' + k], .07)
        # what the leg took from the spine's half
        W[on] = w
    return W if raw else four(W)
def cloth(body, p):
    """Trunks and long shirts: hip above, each leg below, halves in the middle."""
    W = np.zeros((len(p), len(BONES)), F); y = p[:, 1]; leg = smooth(.885, .70, y); right = smooth(-.035, .035, p[:, 2])
    up = 1 - leg; spine(W, np.maximum(0, up), np.maximum(y, .85))
    for k, share in (('1', right), ('0', 1 - right)): W[:, N['groin' + k]] += leg * share * (1 - leg); W[:, N['leg' + k]] += leg * share * leg
    return four(W)
def shoe(p, k):
    W = np.zeros((len(p), len(BONES)), F); w = smooth(.055, .125, p[:, 1]); W[:, N['shin' + k]] = w; W[:, N['boot' + k]] = 1 - w; return four(W)
def solid(p, name): W = np.zeros((len(p), len(BONES)), F); W[:, N[name]] = 1; return four(W)
def four(W):
    W = np.maximum(W, 0); i = np.argsort(-W, 1)[:, :4]; w = np.take_along_axis(W, i, 1); w = w / np.maximum(w.sum(1, keepdims=True), 1e-6); w = np.round(w * 255) / 255; w[:, 0] = 1 - w[:, 1:].sum(1); return i.astype(np.int32), w.astype(F)
