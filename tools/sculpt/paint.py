"""Baking and painting: every picture is a function of the point on the surface."""
from sdf import *
from PIL import Image, ImageDraw, ImageFont, ImageFilter
import os, io
FONT = os.path.join(os.path.dirname(__file__), '../../games/ringside/fonts/barlow-900-italic.woff2')
def font(size, italic=True):
    from fontTools.ttLib import TTFont
    f = TTFont(FONT if italic else FONT.replace('900-italic', '700-normal')); f.flavor = None; b = io.BytesIO(); f.save(b); b.seek(0); return ImageFont.truetype(b, size)
def raster(uv, idx, size):
    """For each texel: which triangle, and where in it."""
    W, H = size; tri = np.full((H, W), -1, np.int32); bar = np.zeros((H, W, 3), F); q = uv * np.array([W, H], F)
    for i, (a, b, c) in enumerate(q):
        lo = np.floor(np.minimum(np.minimum(a, b), c) - 1).astype(int); hi = np.ceil(np.maximum(np.maximum(a, b), c) + 1).astype(int)
        lo = np.maximum(lo, 0); hi = np.minimum(hi, [W, H]); den = (b[1] - c[1]) * (a[0] - c[0]) + (c[0] - b[0]) * (a[1] - c[1])
        if (hi <= lo).any() or abs(den) < 1e-9: continue
        x, y = np.meshgrid(np.arange(lo[0], hi[0]) + .5, np.arange(lo[1], hi[1]) + .5)
        u = ((b[1] - c[1]) * (x - c[0]) + (c[0] - b[0]) * (y - c[1])) / den; w = ((c[1] - a[1]) * (x - c[0]) + (a[0] - c[0]) * (y - c[1])) / den
        k = 1 - u - w; e = -.6 / max(1., np.sqrt(abs(den))) ; inside = (u >= e) & (w >= e) & (k >= e)
        old = tri[lo[1]:hi[1], lo[0]:hi[0]]; new = inside & ((old < 0) | ((u >= 0) & (w >= 0) & (k >= 0))); old[new] = i; bar[lo[1]:hi[1], lo[0]:hi[0]][new] = np.stack([u, w, k], -1)[new]
    return tri, bar
def spread(img, have, rounds=14):
    """Bleed colours past the island edges so mipmaps stay clean."""
    img = img.copy(); have = have.copy()
    for _ in range(rounds):
        s = np.zeros_like(img); n = np.zeros(have.shape, F)
        for dy, dx in ((0, 1), (0, -1), (1, 0), (-1, 0), (1, 1), (-1, -1), (1, -1), (-1, 1)):
            h = np.roll(have, (dy, dx), (0, 1)); s += np.roll(img, (dy, dx), (0, 1)) * h[..., None]; n += h
        new = ~have & (n > 0); img[new] = (s[new] / n[new][:, None]); have |= new
    return img
def shade(f, p, n, reach=.055):
    """How open a spot is to the light, 0 to 1."""
    o = np.zeros(len(p), F); w = 1.
    for i in range(1, 6): h = reach * i / 5; o += w * np.maximum(0, h - f(p + n * h)) / h; w *= .72
    return np.clip(1 - o / 2.4 * 1.25, 0, 1)
class Cell:
    """The texels of one part."""
    def __init__(s, P, N, uv, idx, size, T=None, Tw=None):
        s.size = size; s.tri, s.bar = raster(uv[idx], idx, size); s.have = s.tri >= 0; t = s.tri[s.have]; b = s.bar[s.have][:, :, None]
        s.t = idx[t]; mixd = lambda a: (a[s.t] * b).sum(1); s.p = mixd(P).astype(F); s.n = mixd(N); s.n /= length(s.n)[:, None]
        if T is not None: s.T = mixd(T); s.B = np.cross(s.n, s.T) * Tw[s.t[:, 0]][:, None]
    def image(s, *channels, empty=(0, 0, 255)):
        img = np.zeros((*s.have.shape, 3), F); img[:] = empty
        for i, c in enumerate(channels): img[..., i][s.have] = np.clip(c, 0, 1) * 255
        return spread(img, s.have)
    def normal(s, f, smooth_f=None):
        """Tangent space normals of the fine surface, seen from the coarse mesh."""
        q = settle(smooth_f or f, s.p, 3, .008); g = slope(f, q, .0007)
        x = (g * s.T).sum(1); y = (g * s.B).sum(1); z = np.maximum((g * s.n).sum(1), .15); l = np.sqrt(x * x + y * y + z * z); return x / l * .5 + .5, y / l * .5 + .5, q, g
def tangents(P, N, uv, idx):
    """One tangent per vertex, along u, and which way the other one goes."""
    a, b, c = (P[idx[:, i]] for i in range(3)); ua, ub, uc = (uv[idx[:, i]] for i in range(3)); e1, e2 = b - a, c - a; d1, d2 = ub - ua, uc - ua
    r = d1[:, 0] * d2[:, 1] - d2[:, 0] * d1[:, 1]; r = np.where(np.abs(r) < 1e-12, 1e-12, r); t = (e1 * d2[:, 1:2] - e2 * d1[:, 1:2]) / r[:, None]; b_ = (e2 * d1[:, 0:1] - e1 * d2[:, 0:1]) / r[:, None]
    ar = np.abs(r)[:, None]; T = np.zeros_like(P); B = np.zeros_like(P)
    for i in range(3): np.add.at(T, idx[:, i], t * ar); np.add.at(B, idx[:, i], b_ * ar)
    T -= N * (T * N).sum(1, keepdims=True); l = length(T); bad = l < 1e-12; T[bad] = np.cross(N[bad], v(.3, .5, .8)); T /= np.maximum(length(T), 1e-9)[:, None]; w = np.where((np.cross(N, T) * B).sum(1) < 0, -1., 1.); return T.astype(F), w.astype(F)
def weld(P, uvc, idxc, *more):
    """One vertex per (point, uv)."""
    key = np.concatenate([idxc.reshape(-1, 1).astype(np.int64), np.round(uvc.reshape(-1, 2) * 16384).astype(np.int64)], 1); u, first, inv = np.unique(key, axis=0, return_index=True, return_inverse=True)
    return idxc.reshape(-1)[first], uvc.reshape(-1, 2)[first], inv.reshape(-1, 3).astype(np.int32)

# ---- marks and letters -------------------------------------------------------
def words(text, size, box, italic=False, pad=.10):
    """White letters filling a box, as 0..1."""
    f = font(size, italic); im = Image.new('L', (4000, size * 2)); d = ImageDraw.Draw(im); d.text((40, size // 4), text, 255, font=f); im = im.crop(im.getbbox()); w, h = box
    im = im.resize((int(w * (1 - 2 * pad)), int(h * (1 - 2 * pad))), Image.LANCZOS); o = Image.new('L', box); o.paste(im, (int(w * pad), int(h * pad))); return np.asarray(o, F) / 255
def sample(img, u, v_):
    """Read a picture at 0..1 (0,0 is the top left); nothing outside."""
    h, w = img.shape; x = np.clip(u * w - .5, 0, w - 1.001); y = np.clip(v_ * h - .5, 0, h - 1.001); i = x.astype(int); j = y.astype(int); a, b = x - i, y - j
    o = img[j, i] * (1 - a) * (1 - b) + img[j, i + 1] * a * (1 - b) + img[j + 1, i] * (1 - a) * b + img[j + 1, i + 1] * a * b; return o * ((u >= 0) & (u <= 1) & (v_ >= 0) & (v_ <= 1))
_r = None
def emblem():
    """The R: (outline, letter)."""
    global _r
    if _r is None:
        l = words('R', 300, (256, 256), True, .20); im = Image.fromarray((l * 255).astype(np.uint8)); fat = im.filter(ImageFilter.MaxFilter(27)).filter(ImageFilter.GaussianBlur(1.5)); _r = np.asarray(fat, F) / 255, l
    return _r
def line(x, half, soft=.0012): return 1 - smooth(half - soft, half + soft, np.abs(x))
def poly(points, u, w, soft=.0016):
    """Inside a polygon, softly."""
    P = np.array(points, F); d = np.full(len(u), 9., F); inside = np.zeros(len(u), bool); q = np.stack([u, w], 1)
    for i in range(len(P)):
        a, b = P[i], P[(i + 1) % len(P)]; e = b - a; r = q - a; h = np.clip(r @ e / (e @ e), 0, 1); d = np.minimum(d, np.sqrt(((r - h[:, None] * e) ** 2).sum(1))); inside ^= ((a[1] > w) != (b[1] > w)) & (u < (b[0] - a[0]) * (w - a[1]) / (b[1] - a[1] + 1e-12) + a[0])
    return smooth(-soft, soft, np.where(inside, d, -d))
