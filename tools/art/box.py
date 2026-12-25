# Box art for the station's games, in the manner of a shelf around 2002:
# computer renders with hard rim light on a smoky, tinted stage, a metal title
# that belongs to one game only, and the maker's mark with its trademark.
#   python box.py CUTS FONTS app [name ...]
# CUTS holds renders of the games' own models on a clear background, FONTS the
# title faces as TrueType: all of them open fonts, only drawn into the picture.
import sys
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont
from scipy import ndimage as nd
cuts, faces, app = sys.argv[1:4]
W, H = 1376, 1736
rng = np.random.default_rng(12)
yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
hx = lambda s: np.array([int(s[i:i + 2], 16) for i in (0, 2, 4)], np.float32) / 255
ss = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1))
blur = lambda a, r: nd.gaussian_filter(a, (r, r) + (0,) * (a.ndim - 2))
mix = lambda a, b, k: a + (b - a) * (k[..., None] if np.ndim(k) == 2 else k)

def ramp(stops, v):
    p = [s[0] for s in stops]
    return np.stack([np.interp(v, p, [hx(s[1])[k] for s in stops]) for k in range(3)], -1).astype(np.float32)

def cloud(scale=300, octaves=5, seed=1, stretch=1.0):
    g = np.random.default_rng(seed); out = np.zeros((H, W), np.float32); amp = 1.0; tot = 0
    for o in range(octaves):
        s = scale / 2 ** o
        n = g.random((int(H / s) + 4, int(W / (s * stretch)) + 4)).astype(np.float32)
        out += amp * nd.map_coordinates(n, [yy / s, xx / (s * stretch)], order=3, mode='reflect'); tot += amp; amp *= 0.55
    return np.clip(out / tot, 0, 1)

def halo(cx, cy, r, p=2.0): return np.exp(-(np.hypot(xx - cx, yy - cy) / r) ** p)

def rays(cx, cy, n, seed=2, sharp=2.0):
    g = np.random.default_rng(seed); a = np.arctan2(yy - cy, xx - cx); v = np.zeros((H, W), np.float32)
    for i in range(n): v += np.exp(-(np.angle(np.exp(1j * (a - g.random() * 6.283))) / g.uniform(0.012, 0.07)) ** 2) * g.uniform(0.3, 1)
    return np.clip(v, 0, 1.6) ** sharp

def zoom(im, cx, cy, much=0.12, n=18):
    out = np.zeros_like(im)
    for i in range(n):
        k = 1 - much * i / n; m = [k, k]; o = [cy * (1 - k), cx * (1 - k)]
        for c in range(im.shape[2]): out[..., c] += nd.affine_transform(im[..., c], m, o, order=1, mode='nearest')
    return out / n

def load(name, h=None, w=None, flip=False, turn=0.0, box=None):
    im = Image.open(f'{cuts}/{name}.png').convert('RGBA')
    if box: im = im.crop(box)
    im = im.crop(im.getchannel('A').point(lambda v: 255 if v > 8 else 0).getbbox())
    if flip: im = im.transpose(Image.FLIP_LEFT_RIGHT)
    s = h / im.height if h else w / im.width
    im = im.convert('RGBa').resize((int(im.width * s), int(im.height * s)), Image.LANCZOS)
    if turn: im = im.rotate(turn, Image.BICUBIC, expand=True)
    return np.asarray(im.convert('RGBA')).astype(np.float32) / 255

def place(cut, cx, cy):
    """Full size colour and matte for a cut-out whose middle is at cx, cy."""
    c = np.zeros((H, W, 3), np.float32); a = np.zeros((H, W), np.float32); h, w = cut.shape[:2]; x, y = int(cx - w / 2), int(cy - h / 2)
    X0, Y0, X1, Y1 = max(0, x), max(0, y), min(W, x + w), min(H, y + h)
    if X1 > X0 and Y1 > Y0: s = cut[Y0 - y:Y1 - y, X0 - x:X1 - x]; c[Y0:Y1, X0:X1] = s[..., :3]; a[Y0:Y1, X0:X1] = s[..., 3]
    return c, a

def stand(im, cut, cx, cy, rim=None, rim2=None, way=(-1, -0.5), wide=9, power=1.0, shadow=0.6, tone=None, curve=1.0, foot=None, rich=1.0):
    """Set a figure on the stage: contact shadow, tone, and two coloured edges of light."""
    c, a = place(cut, cx, cy); c = np.clip(c, 0, 1) ** curve
    if rich != 1: c = np.clip(mix((c @ np.array([.3, .59, .11], np.float32))[..., None], c, rich), 0, 1)
    if tone: g = c @ np.array([.3, .59, .11], np.float32); c = mix(c, ramp(tone[0], g), tone[1])
    n = np.hypot(*way)
    for col, d in ((rim, 1), (rim2, -1)):
        if col is None: continue
        off = nd.shift(blur(a, wide * .5), (-d * way[1] / n * wide, -d * way[0] / n * wide), order=1)
        e = np.clip(a - off, 0, 1) * a; c = c + (e ** .8 * power * 1.5)[..., None] * hx(col)
    if foot: k = ss(foot[0], foot[1], yy); c = mix(c, c * np.array(hx(foot[2])), k)
    if shadow: im = im * (1 - shadow * np.clip(nd.shift(blur(a, 26), (30, 18), order=1), 0, 1))[..., None]
    if rim: im = im + (np.clip(blur(a, 34) - a * .3, 0, 1) * .30 * power)[..., None] * hx(rim)
    return mix(im, c, a)

def sparks(im, n, col, seed=4, long=(8, 70), way=None, area=(0, 0, W, H), thick=(1, 4), cx=None, cy=None):
    g = np.random.default_rng(seed); L = Image.new('L', (W, H)); d = ImageDraw.Draw(L)
    for i in range(n):
        x, y = g.uniform(area[0], area[2]), g.uniform(area[1], area[3]); a = np.arctan2(y - cy, x - cx) if cx is not None else way + g.normal(0, .25)
        l = g.uniform(*long) * g.random(); d.line([x, y, x + np.cos(a) * l, y + np.sin(a) * l], fill=int(g.uniform(110, 255)), width=int(g.uniform(*thick)))
    m = np.asarray(L).astype(np.float32) / 255
    return im + (m + blur(m, 5) * 1.6 + blur(m, 18) * 1.3)[..., None] * hx(col) + (m ** 2)[..., None] * .5

def flare(im, cx, cy, col, k=1.0, wide=520):
    s = np.exp(-(np.abs(yy - cy) / 5)) * np.exp(-(np.abs(xx - cx) / wide)) * .8 + halo(cx, cy, 26) * 1.6 + halo(cx, cy, 150, 1.0) * .45
    a = np.arctan2(yy - cy, xx - cx); r = np.hypot(xx - cx, yy - cy); s += (np.abs(np.cos(a * 3 + .4)) ** 60) * np.exp(-r / 150) * .5
    out = im + (s * k)[..., None] * hx(col)
    for t, r0, b in ((1.35, 60, .10), (1.6, 26, .20), (0.55, 44, .10), (0.3, 90, .06)):
        x, y = cx + (W / 2 - cx) * t * 1.4, cy + (H / 2 - cy) * t * 1.4; q = np.hypot(xx - x, yy - y); out += ((ss(r0, r0 - 6, q) * (.5 + .5 * ss(r0 * .5, r0, q))) * b * k)[..., None] * hx(col)
    return out

def ghost(im, cut, cx, cy, col, k=.5, fade=(H * .3, H * .75)):
    c, a = place(cut, cx, cy); g = np.clip(c @ np.array([.3, .59, .11], np.float32) * 1.25, 0, 1); m = blur(a, 2) * (1 - ss(fade[0], fade[1], yy)) * k
    return mix(im, ramp(col, g), m)

def floor_dark(im, y0, y1, col, k=.92): return mix(im, np.broadcast_to(hx(col), im.shape), ss(y0, y1, yy) * k)

CHROME = [(0, '1c2c4c'), (.18, '6f8fbe'), (.36, 'e9f4ff'), (.49, 'ffffff'), (.505, '27324a'), (.62, '5c6c8c'), (.82, 'c9d6ea'), (1, 'ffffff')]
def title(im, text, face, size, cx, cy, body=CHROME, edge=(('0a0c14', 26),), rimc='ffffff', side='10131f', deep=26, bevel=11, wide=W - 150, lean=0.0, arc=0.0, gap=0, glow=None, squash=1.0, scuff=0.0, shine=1.0, turn=0.0):
    f = ImageFont.truetype(f'{faces}/{face}.ttf', size); L = Image.new('L', (W * 3, size * 3)); d = ImageDraw.Draw(L); x = 100
    for ch in text: d.text((x, size), ch, 255, f, anchor='ls' if False else None); x += f.getlength(ch) + gap
    L = L.crop(L.getbbox()); w = min(wide, L.width * squash); L = L.resize((int(w), int(L.height * w / (L.width * squash))), Image.LANCZOS)
    P = 120; m = np.zeros((L.height + 2 * P, L.width + 2 * P), np.float32); m[P:P + L.height, P:P + L.width] = np.asarray(L) / 255.; h, w = m.shape
    Y, X = np.mgrid[0:h, 0:w].astype(np.float32); u = (X - w / 2) / (w / 2)
    if lean or arc or turn: m = nd.map_coordinates(m, [Y + arc * (u * u - .5) + turn * (X - w / 2), X + lean * (Y - h / 2)], order=1)
    M = np.zeros((H, W), np.float32); x0, y0 = int(cx - w / 2), int(cy - h / 2); X0, Y0, X1, Y1 = max(0, x0), max(0, y0), min(W, x0 + w), min(H, y0 + h); M[Y0:Y1, X0:X1] = m[Y0 - y0:Y1 - y0, X0 - x0:X1 - x0]
    solid = M > .5; ys = np.where(solid.any(1))[0]; top, low = ys[0], ys[-1]
    if scuff: wear = cloud(46, 4, 9); M = M * (1 - ss(.66, .74, wear) * scuff); solid = M > .5
    out = nd.distance_transform_edt(~solid); inn = nd.distance_transform_edt(solid)
    if glow: im = im + (np.exp(-out / 60) * .85 + np.exp(-out / 18) * .5)[..., None] * hx(glow[0]) * glow[1]
    sh = blur(np.roll((out < 34).astype(np.float32), (26, 16), (0, 1)), 16); im = im * (1 - .72 * sh)[..., None]
    ex = M.copy()                                                             # the depth of the letters
    for i in range(1, deep): ex = np.maximum(ex, np.roll(M, (i, int(i * .55)), (0, 1)))
    exo = nd.distance_transform_edt(ex < .5)
    for col, r in edge: im = mix(im, np.broadcast_to(hx(col), im.shape), np.clip(r + .5 - exo, 0, 1))
    im = mix(im, np.broadcast_to(hx(rimc), im.shape), np.clip(6.5 - exo, 0, 1) * .95)
    im = mix(im, hx(side) * (0.55 + .9 * ss(low + deep, top, yy))[..., None], np.clip(ex * 1.0, 0, 1))
    ht = np.minimum(inn, bevel) / bevel; ht = blur(ht.astype(np.float32), 1.3); gy, gx = np.gradient(ht); s = bevel
    nx, ny = -gx * s, -gy * s; nl = np.sqrt(nx * nx + ny * ny + .55); nx /= nl; ny /= nl
    v = np.clip((yy - top) / max(1, low - top), 0, 1) + .035 * np.sin(xx * .012) + .02 * np.sin(xx * .031)
    col = ramp(body, v); lit = -(nx * .55 + ny * .83); slope = np.clip(np.hypot(nx, ny) * 1.6, 0, 1)
    col = mix(col, ramp([(0, '05060a'), (.5, '8a8f9c'), (1, 'ffffff')], np.clip(.5 + lit * .75, 0, 1)) * (.35 + .65 * np.clip(col * 1.35, 0, 1)) + np.clip(lit, 0, 1)[..., None] * .35, slope * .85)
    spec = np.exp(-((xx - cx + 220 - (yy - cy) * .5) / 60) ** 2) * .38 * shine; col = col + spec[..., None]
    return mix(im, np.clip(col, 0, 1.4), M)

def words(im, s, face, size, cx, cy, col='ffffff', gap=0, edge='07080d', turn=0.0):
    f = ImageFont.truetype(f'{faces}/{face}.ttf', size); w = sum(f.getlength(c) + gap for c in s) - gap; L = Image.new('L', (W, H)); d = ImageDraw.Draw(L); x = cx - w / 2
    for c in s: d.text((x, cy), c, 255, f, anchor='ls'); x += f.getlength(c) + gap
    m = np.asarray(L).astype(np.float32) / 255
    if turn: m = nd.map_coordinates(m, [yy + turn * (xx - cx), xx], order=1)
    o = nd.distance_transform_edt(m < .5); im = im * (1 - .8 * np.exp(-(o / 14) ** 2))[..., None]
    im = mix(im, np.broadcast_to(hx(edge), im.shape), np.clip(5.5 - o, 0, 1)); return mix(im, np.broadcast_to(hx(col), im.shape), m)

def maker(im, x=W - 108, y=H - 74, w=236, col='ffffff'):
    """The mark of the maker with its trademark, in the lower corner like on any box."""
    lg = Image.open(f'{app}/logo_white.png').convert('RGBA').getchannel('A'); lg = lg.resize((w, int(w * lg.height / lg.width)), Image.LANCZOS)
    L = Image.new('L', (W, H)); L.paste(lg, (int(x - w), int(y - lg.height))); f = ImageFont.truetype(f'{faces}/disp.ttf', 38); ImageDraw.Draw(L).text((x + 8, y - lg.height - 6), 'TM', 255, f, anchor='lt')
    m = np.asarray(L).astype(np.float32) / 255; im = im * (1 - np.clip(blur(m, 12) * 1.5, 0, .8))[..., None]
    return mix(im, np.broadcast_to(hx(col), im.shape), m)

def print_(im, name, warm=(1, 1, 1), con=1.12, grain=.012, vig=.45, soft=.35):
    """Bloom, a curve, a little of the ink and paper, and out."""
    im = np.clip(im, 0, 3); hot = np.clip(im - .72, 0, 1); im = im + blur(hot, 14) * .5 + blur(hot, 46) * .55
    im = im * (1 - vig * ss(.42, 1.0, np.hypot((xx - W / 2) / W, (yy - H * .45) / H) * 1.25))[..., None]
    im = np.clip(im, 0, 1); im = np.clip((im - .5) * con + .5, 0, 1) ** np.array([1 / w for w in warm], np.float32)
    small = np.asarray(Image.fromarray((im * 255).astype(np.uint8)).resize((688, 868), Image.LANCZOS)).astype(np.float32) / 255
    small = small * (1 - soft * .25) + nd.gaussian_filter(small, (1, 1, 0)) * soft * .25 + rng.normal(0, grain, (868, 688, 1))
    Image.fromarray((np.clip(small, 0, 1) * 255).astype(np.uint8)).save(f'{app}/cover_{name}.jpg', quality=90); print(name)

# ---- The boxes --------------------------------------------------------------

def redline():
    full = np.asarray(Image.open(f'{cuts}/sv_rc_00.png').convert('RGB').resize((W, H), Image.LANCZOS)).astype(np.float32) / 255; car = np.asarray(Image.open(f'{cuts}/sv_rc_cut00.png').convert('RGBA').resize((W, H), Image.LANCZOS)).astype(np.float32) / 255
    up = 150; full = np.pad(full, ((up, 0), (0, 0), (0, 0)), 'reflect')[:H] if False else full
    a = car[..., 3] * ss(410, 430, yy); a = np.clip((a - .55) / .4, 0, 1); vx, vy = 610, 500
    bg = zoom(full, vx, vy, .22, 26); g = bg @ np.array([.3, .59, .11], np.float32); bg = mix(bg, ramp([(0, '05020c'), (.35, '3a0b2e'), (.7, 'ff4a2a'), (1, 'ffe2b0')], np.clip(g * 1.5, 0, 1)), .45) * 1.25
    bg += (rays(vx, vy, 26, 5) * ss(120, 900, np.hypot(xx - vx, yy - vy)) * .20)[..., None] * hx('ff5a3a')
    im = mix(bg, np.clip(full * 1.22, 0, 1) ** .92, a); e = np.clip(a - nd.shift(blur(a, 5), (7, 0), order=1), 0, 1) * a; im += (e * 1.1)[..., None] * hx('ff8a5a')
    for x, y, c, k in ((212, 668, 'ff2a2a', .8), (300, 665, '3a5cff', .8), (497, 607, 'ff2a2a', .5), (557, 607, '3a5cff', .5), (815, 588, 'ff2a2a', .7), (885, 585, '3a5cff', .7)): im = flare(im, x, y, c, k * .55, 120)
    im = sparks(im, 190, 'ffb060', 6, (20, 150), area=(0, 760, W, 1250), cx=vx, cy=vy); im = floor_dark(im, 1010, 1330, '07030a')
    im = title(im, 'REDLINE', 'racing-sans-one', 420, W / 2 - 10, 1335, body=[(0, 'ffd0a0'), (.2, 'ff5a3a'), (.47, 'c80f1c'), (.5, '3a0208'), (.7, 'a00a18'), (1, 'ff6a4a')], rimc='f4f7ff', side='3a0610', turn=.06, glow=('ff2a1a', .55))
    print_(maker(im), 'redline', (1.04, 1, 1.02))

def recoil():
    n = cloud(420, 6, 3, 1.6); v = yy / H + (n - .5) * .35; im = ramp([(0, '1a0d08'), (.25, '6a2a0c'), (.45, 'e07a1c'), (.6, 'ffc45a'), (.75, '6a2c0e'), (1, '0c0605')], v)
    im += (halo(690, 760, 420) * .75)[..., None] * hx('ffd080'); im *= (.72 + .5 * cloud(120, 5, 8, 2.2))[..., None]; im += (rays(690, 760, 22, 3) * .22 * ss(60, 500, np.hypot(xx - 690, yy - 760)))[..., None] * hx('ffb060')
    L = Image.new('L', (W, H)); d = ImageDraw.Draw(L); g = np.random.default_rng(8); base = 900        # a yard in the haze
    d.line([(1130, base), (1150, 520)], 255, 7); d.line([(1230, base), (1210, 520)], 255, 7); d.ellipse([1110, 440, 1250, 550], 255); d.rectangle([1105, 520, 1255, 540], 255)
    for k in range(6): d.line([(1132 + k * 3, base - k * 64), (1226 - k * 3, base - 60 - k * 64)], 255, 4)
    for x in (130, 215): d.line([(x, base), (172, 430)], 255, 6)
    for k in range(8): d.line([(135 + k * 5, base - k * 58), (210 - k * 5, base - 40 - k * 58)], 255, 3)
    x = 0
    while x < W: w = int(g.uniform(60, 190)); d.rectangle([x, base - g.uniform(20, 105), x + w, H], 255); x += w
    m = blur(np.asarray(L).astype(np.float32) / 255, 3); im = mix(im, np.broadcast_to(hx('3a1508'), im.shape), m * (.80 - .35 * cloud(200, 3, 4)))
    im = stand(im, load('rv_gc_shotgun1', w=1120, turn=16), 905, 470, 'ffb050', '5a86c0', (1, -.8), 7, .9, .6, curve=.74)
    im = stand(im, load('rv_gc_rifle0', w=1330, turn=5), 700, 790, 'ffc060', '6a9ad8', (.6, -1), 7, 1.0, .85, curve=.66)
    im = sparks(im, 260, 'ff9a3a', 9, (10, 120), way=-1.9, area=(0, 250, W, 1350)); im = flare(im, 1160, 250, 'ffb060', .9, 460)
    smoke = ss(.5, .85, cloud(260, 6, 15, 1.5)) * ss(760, 1180, yy); im = mix(im, np.broadcast_to(hx('8a4418'), im.shape), smoke * .55); im = floor_dark(im, 1020, 1350, '080403')
    im = title(im, 'RECOIL', 'black-ops-one', 420, W / 2, 1345, body=[(0, 'fff0c8'), (.22, 'c9b48a'), (.47, '8a7046'), (.5, '2a1f10'), (.72, '86683a'), (1, 'f0d49a')], rimc='14100a', edge=(('d8842a', 12), ('0a0603', 9)), side='1a1006', scuff=.75, bevel=9, glow=('ff7a1a', .5))
    print_(maker(im), 'recoil', (1.05, 1, .94), 1.16)

def hoops():
    bg = np.asarray(Image.open(f'{cuts}/sc_n_00.png').convert('RGB').resize((W, H))).astype(np.float32) / 255; bg = zoom(bg, 640, 420, .30, 22); g = blur(bg @ np.array([.3, .59, .11], np.float32), 6)
    im = ramp([(0, '12042a'), (.25, '4a0f52'), (.5, 'e0401c'), (.75, 'ffa42a'), (1, 'fff0b0')], np.clip(g * 1.35 - .08 + (cloud(260, 5, 6) - .5) * .35, 0, 1))
    im += (rays(560, 260, 30, 7) * .30 * ss(80, 600, np.hypot(xx - 560, yy - 260)))[..., None] * hx('ffd070'); im += (halo(560, 260, 330) * .30)[..., None] * hx('ffd890')
    q = 13; dots = np.hypot((xx + yy) % q - q / 2, (xx - yy) % q - q / 2); im = mix(im, im * .62, (dots < 7.4 * ss(200, 1300, np.hypot(xx - 560, yy - 260))).astype(np.float32) * .55)
    spray = ss(.52, .60, cloud(330, 6, 21)) * ss(300, 1100, np.hypot(xx - 560, yy - 300)); im = mix(im, np.broadcast_to(hx('16c6c0'), im.shape), spray * .34)
    big = load('sc_hc_10', h=1900); im = ghost(im, big, 1010, 1120, [(0, '2a0640'), (.5, 'd83a2a'), (1, 'ffd27a')], .42, (900, 1500))
    im = stand(im, load('sc_hc_10', h=1330), 690, 665, 'ffc860', '38e0ff', (1, -.6), 9, 1.1, .7, curve=.82)
    im = sparks(im, 130, 'ffd070', 3, (10, 90), area=(0, 0, W, 1200), cx=560, cy=260); im = flare(im, 1180, 150, 'ffd890', .6, 420); im = floor_dark(im, 1040, 1370, '10041c')
    im = title(im, 'HOOPS', 'knewave', 470, W / 2, 1330, body=[(0, 'fff6c0'), (.3, 'ffc42a'), (.62, 'ff6a14'), (1, 'd4261a')], rimc='ffffff', edge=(('2a0838', 24), ('18d0cc', 13)), side='4a0c10', turn=.07, bevel=16, shine=.6)
    print_(maker(im), 'hoops', (1.03, .99, 1.02), 1.15)

def clash():
    k = ss(-90, 90, xx - W * .52 + (yy - 640) * .22 + (cloud(170, 5, 5) - .5) * 520); r = np.hypot(xx - W * .5, yy - 620); n = cloud(300, 6, 11)
    v = np.clip(r / 1050 + (n - .5) * .55, 0, 1); hot = ramp([(0, 'fff6c0'), (.18, 'ffb02a'), (.45, 'e0341a'), (.75, '5a0a1e'), (1, '14030e')], v); ice = ramp([(0, 'f0ffff'), (.18, '5ad8ff'), (.45, '2450e0'), (.75, '1a0c5a'), (1, '06031a')], v); im = mix(hot, ice, k)
    im += (rays(W * .5, 620, 36, 13) * .34 * ss(60, 700, r))[..., None] * mix(np.broadcast_to(hx('ffd070'), im.shape), np.broadcast_to(hx('80d8ff'), im.shape), k); im = zoom(np.clip(im, 0, 1.6), W * .5, 620, .10, 12)
    for nm, h, x, y, t, fl, ri, r2 in (('nM', 470, 330, 250, 4, False, 'ffd070', '7ac8ff'), ('nJ2', 470, 1060, 250, 4, True, '80d8ff', 'ff9ad8'), ('nB', 860, 300, 660, 3, False, 'ffb050', 'ffe0a0'), ('nS', 800, 1040, 660, -4, True, '70d0ff', 'c0a0ff'), ('nP', 700, 250, 1000, 4, False, 'ffc050', 'ff7a3a'), ('nI', 430, 1090, 1090, 0, True, 'ffe070', '70d0ff'), ('nK', 980, 760, 800, -6, False, 'ffe27a', '60c8ff')):
        im = stand(im, load('cut_' + nm, h=h, turn=t, flip=fl), x, y, ri, r2, (-1, -.7) if x < 700 else (1, -.7), 8, 1.05, .75, curve=.95)
    im = sparks(im, 240, 'ffd080', 14, (10, 130), area=(0, 0, W * .5, 1250), cx=W * .5, cy=620); im = sparks(im, 240, '90dcff', 15, (10, 130), area=(W * .5, 0, W, 1250), cx=W * .5, cy=620); im = floor_dark(im, 1060, 1380, '0a0416')
    im = title(im, 'CLASH', 'russo-one', 470, W / 2, 1350, rimc='ffe27a', edge=(('0a0416', 28), ('d8301a', 14)), side='0e1530', lean=.16, turn=.05, bevel=14, glow=('ff7a2a', .5))
    print_(maker(im), 'clash', con=1.15)

def scraps():
    v = np.clip(yy / 1250, 0, 1); im = ramp([(0, '1a6ae0'), (.45, '5ac4ff'), (.8, 'd8f6ff'), (1, 'fff2c0')], v); sx, sy = 1080, 210
    im += (rays(sx, sy, 24, 4) * .22)[..., None] * hx('fff0b0') + (halo(sx, sy, 170) * .8)[..., None] * hx('fff2b0')
    c = ss(.50, .72, cloud(330, 6, 31, 2.0)) * (1 - ss(850, 1100, yy)); im = mix(im, np.broadcast_to(hx('ffffff'), im.shape), c * .85); im = mix(im, np.broadcast_to(hx('a8c8f0'), im.shape), c * ss(.55, .8, cloud(330, 6, 31, 2.0)) * .3)
    felt = .80 + .4 * cloud(9, 2, 5)                                            # hills of felt with stitches along the edge
    for y0, amp, f, ph, c1, c2 in ((840, 70, .0052, .4, '58b858', '2a7a48'), (960, 90, .0040, 2.4, '86cc3c', '3c8a28'), (1120, 60, .0060, 4.4, 'f0b43a', 'b8641c')):
        e = y0 - amp * np.sin(xx * f + ph); m = np.clip(yy - e, 0, 1); im = im * (1 - .35 * np.exp(-np.clip(e - yy, 0, 99) / 22) * (yy < e))[..., None]
        im = mix(im, mix(np.broadcast_to(hx(c1), im.shape), np.broadcast_to(hx(c2), im.shape), ss(0, 330, yy - e)) * felt[..., None], m); st = (np.abs(yy - e - 24) < 4) & (np.mod(xx, 46) < 27); im = mix(im, np.broadcast_to(hx('fffbe8'), im.shape), blur(st.astype(np.float32), .8) * .9)
    for nm, h, x, y, t in (('dc_31', 560, 1050, 470, -14), ('dc_21', 640, 330, 440, 13), ('dc_11', 660, 1010, 960, -7), ('dc_01', 830, 480, 900, 8)): im = stand(im, load(nm, h=h, turn=t), x, y, 'fff4c0', '80d8ff', (1, -1), 10, .34, .5, curve=.80, rich=1.35)
    im = floor_dark(im, 1160, 1420, '3a1408', .80)
    im = title(im, 'SCRAPS', 'lilita-one', 430, W / 2, 1320, body=[(0, 'ffffff'), (.35, 'ffe45a'), (.7, 'ff9a2a'), (1, 'f0482a')], rimc='ffffff', edge=(('3a1050', 30), ('e8306a', 15)), side='8a1a2a', arc=60, bevel=20, shine=.5)
    print_(maker(im), 'scraps', con=1.10, vig=.25)

def splash(cx, cy, r, seed, drips=9, rough=.42):
    """Paint thrown at a wall: a burst with drops around it and runs below. 0 to 1."""
    g = np.random.default_rng(seed); a = np.arctan2(yy - cy, xx - cx); d = np.hypot(xx - cx, yy - cy); e = np.zeros((H, W), np.float32)
    for f, k in ((5, .5), (9, .34), (17, .30), (31, .26)): e += np.sin(a * f + g.uniform(0, 6.28)) * k
    arms = np.clip(e, 0, 2) ** 2.2; m = (d < r * (1 + rough * (arms - .12) + .10 * (cloud(60, 4, seed) - .5))).astype(np.float32)
    for i in range(90): q = g.uniform(0, 6.283); l = r * g.uniform(1.05, 1.75); s = g.uniform(2, 15) * (1.9 - l / r) + 2; m = np.maximum(m, (np.hypot(xx - cx - np.cos(q) * l, yy - cy - np.sin(q) * l) < s).astype(np.float32))
    for i in range(drips):
        x = cx + r * g.uniform(-.75, .75); y0 = cy + np.sqrt(max(0, r * r - (x - cx) ** 2)) * .8; l = g.uniform(90, 360); w = g.uniform(5, 11); m = np.maximum(m, ((np.abs(xx - x) < w * (1 - .3 * ss(y0, y0 + l, yy))) & (yy > y0 - 80) & (yy < y0 + l)).astype(np.float32)); m = np.maximum(m, (np.hypot(xx - x, yy - y0 - l) < w * 1.35).astype(np.float32))
    return blur(m, 1.4)

def curl(cx, cy, r, w, flip=1):                                                  # a horn, as sprayed by hand
    L = Image.new('L', (W, H)); d = ImageDraw.Draw(L)
    for t in np.linspace(0, 1, 400): a = np.radians(200 - 420 * t); R = r * (1 - .66 * t); q = w * (1 - t) ** .55 + 3; x, y = cx + flip * R * np.cos(a), cy - R * np.sin(a); d.ellipse([x - q, y - q, x + q, y + q], 255)
    return np.asarray(L).astype(np.float32) / 255

def wheelies():
    bh, bw = 74, 176; row = np.floor(yy / bh); bx = np.mod(xx + (row % 2) * bw / 2, bw); by = np.mod(yy, bh); g = np.random.default_rng(3); tint = g.random((40, 24))[row.astype(int) % 40, (np.floor((xx + (row % 2) * bw / 2) / bw)).astype(int) % 24]
    edge = np.minimum(np.minimum(bx, bw - bx), np.minimum(by, bh - by)); wall = ramp([(0, '120a26'), (.5, '2a1650'), (1, '3f2272')], np.clip(.25 + .4 * tint + .55 * (cloud(26, 5, 4) - .4), 0, 1)); wall = mix(np.broadcast_to(hx('0c0718'), wall.shape), wall, ss(2, 7, edge)); wall = wall + (ss(9, 5, by) * ss(1, 4, by) * .10)[..., None] * hx('a080ff')
    im = wall; spray = lambda im, m, col, k=.96: mix(im, col * (.72 + .4 * ss(2, 8, edge) * (.6 + .6 * cloud(30, 4, 8)))[..., None], m * k)
    teal = splash(1120, 380, 270, 21, 7); im = spray(im, teal, np.broadcast_to(hx('12c2b0'), im.shape))
    hot = splash(650, 620, 520, 8, 12, .36); q = np.hypot(xx - 650, yy - 620) / 700; col = ramp([(0, 'ffd23a'), (.42, 'ff9a14'), (.75, 'ff4a12'), (1, 'd81a1c')], q); im = im * (1 - .6 * blur(np.roll(hot, (16, 12), (0, 1)), 10))[..., None]; im = spray(im, hot, col, 1.0)
    dots = (np.hypot(np.mod(xx + yy, 30) - 15, np.mod(xx - yy, 30) - 15) < 13 * ss(.35, .95, q)).astype(np.float32) * hot; im = mix(im, np.broadcast_to(hx('b01018'), im.shape), blur(dots, 1) * .38)
    for x, y, r, w, f, c in ((1130, 330, 150, 34, 1, 'fff4dc'), (150, 250, 120, 27, -1, 'ffc62a'), (1240, 930, 100, 22, 1, '8a3cff')): m = curl(x, y, r, w, f); im = mix(im, np.broadcast_to(hx('120a26'), im.shape), np.clip(blur(m, 7) * 1.6, 0, 1) * .8); im = mix(im, np.broadcast_to(hx(c), im.shape), blur(m, 1.2) * (.80 + .3 * cloud(20, 3, 5)))
    im = im + (rays(650, 560, 26, 5) * .10)[..., None] * hx('fff0c0'); gy = 1120; road = ss(gy, gy + 5, yy); z = 1 / np.clip((yy - gy + 60) / 200, .05, 99); tar = ramp([(0, '0a0814'), (1, '2c2440')], np.clip(.3 + .5 * (cloud(7, 2, 6) - .3), 0, 1)); refl = im[np.clip((2 * gy - yy).astype(int), 0, H - 1), xx.astype(int)]; tar = tar + blur(refl.astype(np.float32), 16) * .34; im = mix(im, tar.astype(np.float32), road); im = im * (1 - .55 * np.exp(-np.abs(yy - gy) / 16))[..., None]
    smoke = ss(.38, .75, cloud(190, 6, 14)) * np.clip(halo(1190, 1070, 420, 2.0) + .8 * halo(980, 1180, 300) + .6 * halo(180, 1190, 300), 0, 1); im = mix(im, np.broadcast_to(hx('ffd8b8'), im.shape), smoke * .62)
    c = load('wk', w=1290); a = place(c, 690, 770)[1]; d = np.clip(blur(nd.shift(a, (70, 10), order=1), 46), 0, 1) * ss(900, 1150, yy); im = im * (1 - .85 * d)[..., None]
    im = stand(im, c, 690, 770, 'ffc850', '58e8ff', (1, -.9), 9, .5, .75, curve=.92, rich=1.14)
    smoke = ss(.46, .82, cloud(150, 6, 31)) * np.clip(halo(1290, 1150, 270) + .8 * halo(700, 1300, 240), 0, 1); im = mix(im, np.broadcast_to(hx('ffe0c4'), im.shape), smoke * .55)
    im = sparks(im, 220, 'ffb030', 6, (20, 150), area=(200, 900, W, 1340), cx=560, cy=1240); im = flare(im, 345, 958, 'fff0c8', .55, 260); im = floor_dark(im, 1210, 1450, '0d0620', .93)
    im = title(im, 'WHEELIES', 'rammetto-one', 330, W / 2 - 10, 1385, body=[(0, 'fff8c0'), (.28, 'ffd22a'), (.50, 'ff8a10'), (.53, 'e8280e'), (.80, 'ff5a14'), (1, 'ffc23a')], rimc='ffffff', edge=(('0d0620', 34), ('7a22e0', 17)), side='4a0a10', arc=46, turn=-.055, bevel=18, shine=.6, wide=1240)
    print_(maker(im), 'wheelies', con=1.10, vig=.32)

def vigil():
    v = yy / H + (cloud(420, 6, 17, 1.7) - .5) * .30; im = ramp([(0, '04070f'), (.22, '0c1a34'), (.42, '27456e'), (.52, '6a86a8'), (.62, '16243c'), (1, '04060c')], v)
    im += (halo(300, 330, 300) * .35)[..., None] * hx('a8c8f0'); im = mix(im, np.broadcast_to(hx('dfeaf6'), im.shape), ss(92, 87, np.hypot(xx - 300, yy - 300)) * (.80 + .3 * (cloud(60, 4, 6) - .5)))
    tx, ty = 1010, 214; w = 62 + (yy - ty) * .070; t = ss(1, -1, np.abs(xx - tx) - w) * ss(ty, ty + 2, yy) * ss(1200, 900, yy)    # the lighthouse, and what it throws out
    for a0, k in ((np.arctan2(330, -1010), 1.0), (np.arctan2(-90, 500), .8)): a = np.angle(np.exp(1j * (np.arctan2(yy - ty + 30, xx - tx) - a0))); im += (np.exp(-(a / .085) ** 2) * np.exp(-np.hypot(xx - tx, yy - ty) / 1300) * k * (.65 + .7 * cloud(170, 5, 9)))[..., None] * hx('ffd48a')
    im = mix(im, ramp([(0, '0a1424'), (.45, '2c466a'), (1, '060a14')], np.clip((xx - tx + w) / (2 * w), 0, 1)) * (.7 + .5 * cloud(40, 4, 3, .4))[..., None], t)
    L = Image.new('L', (W, H)); d = ImageDraw.Draw(L); g = np.random.default_rng(12); d.rectangle([tx - 84, ty - 6, tx + 84, ty + 14], 255); d.polygon([(tx - 58, ty - 78), (tx, ty - 150), (tx + 58, ty - 78)], 255); d.rectangle([tx - 3, ty - 190, tx + 3, ty - 120], 255)
    for q in (-46, -16, 16, 46): d.rectangle([tx + q - 3, ty - 80, tx + q + 3, ty], 255)
    x = -20
    while x < W:                                                                # the town that went under
        b = g.uniform(70, 170); h = g.uniform(690, 860); d.rectangle([x, h, x + b, H], 255); d.polygon([(x - 8, h), (x + b / 2, h - g.uniform(60, 240)), (x + b + 8, h)], 255); x += b * .8
    m = blur(np.asarray(L).astype(np.float32) / 255, 1.5); im = mix(im, np.broadcast_to(hx('070d1a'), im.shape), m * ss(1300, 700, yy) * .94)
    im = flare(im, tx, ty - 38, 'ffd890', 1.0, 380)
    im = ghost(im, load('vg_1', h=1500), 690, 700, [(0, '03050b'), (.35, '1c3354'), (.7, '5a86b8'), (1, 'e0f0ff')], .80, (820, 1240))
    k = load('vg_1', h=1500); c, a = place(k, 690, 700); hot = np.clip((c[..., 0] - c[..., 2] * 1.6 - .30) * 2.2, 0, 1) * a; im += (hot * 1.1 + blur(hot, 16) * 1.5 + blur(hot, 60) * 1.4)[..., None] * hx('ff7a22')
    fog = ss(.42, .80, cloud(300, 6, 23, 2.4)) * ss(620, 1000, yy); im = mix(im, np.broadcast_to(hx('3c5a80'), im.shape), fog * .55)
    im = stand(im, load('vg_0', h=1120), 700, 830, 'ffc070', '8ac0ff', (-1, -.5), 8, 1.0, .85, curve=.72, foot=(1050, 1390, '20304a'))
    im = sparks(im, 150, 'ffb050', 6, (4, 34), way=-1.4, area=(0, 380, W, 1330)); im = floor_dark(im, 1080, 1360, '04060c', .94)
    im = title(im, 'Vigil', 'grenze', 640, W / 2, 1380, body=[(0, 'fff4d0'), (.28, 'f0bc62'), (.48, 'a8661c'), (.52, '3a1c08'), (.72, '9a5a1c'), (1, 'ffdc90')], rimc='fff0c8', edge=(('05070e', 24),), side='2a1406', bevel=10, glow=('ff8a2a', .45), shine=.7)
    print_(maker(im), 'vigil', (1.02, 1, 1.02), 1.14)

def ropes(im, y, cols, tilt=0.0):
    for i, c in enumerate(cols):
        e = y + i * 150 + tilt * (xx - W / 2) * (1 - i * .6); d = np.abs(yy - e) / 17; m = np.clip((1 - d) * 9, 0, 1); im = im * (1 - .4 * np.exp(-np.clip(np.abs(yy - e - 22) / 30, 0, 9)))[..., None]; im = mix(im, hx(c) * (np.sqrt(np.clip(1 - d * d, 0, 1)) * .95 + .12)[..., None] + (np.exp(-((yy - e + 7) / 4) ** 2) * .5)[..., None], m)
    return im

def lamps(im, spots, col):
    for x, t, w in spots: a = np.arctan2(xx - x, yy + 60) - t; im = im + (np.exp(-(a / w) ** 2) * np.exp(-yy / 900) * (.7 + .6 * cloud(180, 4, 7)) * .55)[..., None] * hx(col)
    return im

def ring_one():
    im = ramp([(0, '1c0704'), (.35, '7a2408'), (.62, 'd8641a'), (1, '2a0a04')], yy / H + (cloud(380, 6, 2) - .5) * .4); im += (halo(690, 560, 520) * .5)[..., None] * hx('ffb050')
    im = lamps(im, ((150, .28, .11), (520, .06, .09), (900, -.10, .09), (1250, -.30, .11)), 'ffe0a0'); im = ropes(im, 760, ('b0201c', 'e8e0d0', '1c3c8c'), .05)
    im = ghost(im, load('cover_brass', h=1250), 1080, 500, [(0, '3a0c04'), (.5, 'd8561a'), (1, 'ffd890')], .45, (500, 1000))
    im = stand(im, load('cover_anvil', h=1420), 910, 750, 'ffd070', 'ff6a2a', (1, -.6), 9, 1.1, .5, curve=.92, foot=(950, 1350, '6a3020')); im = stand(im, load('cover_kite', h=1230), 440, 740, 'ffb84a', 'ff5a2a', (-1, -.6), 9, 1.1, .7, curve=.95, foot=(900, 1300, '6a3020'))
    im = sparks(im, 120, 'ffb050', 5, (6, 50), way=-1.6, area=(0, 200, W, 1250)); im = flare(im, 150, 90, 'ffe0a0', .7, 420); im = flare(im, 1240, 70, 'ffe0a0', .6, 420); im = floor_dark(im, 1010, 1330, '1a0504')
    im = title(im, 'RINGSIDE', 'b900i', 420, W / 2, 1330, body=[(0, 'fff8d0'), (.25, 'ffd457'), (.47, 'c8780f'), (.5, '4a1c04'), (.7, 'c87a1a'), (1, 'ffe48a')], rimc='fff0c8', edge=(('1a0504', 26), ('a81a14', 13)), side='4a1204', turn=.06, bevel=12, glow=('ff7a1a', .45))
    im = words(im, 'CITY GLOVES', 'disp', 92, 480, 1600, 'ffe9c0', 14, '1a0504'); print_(maker(im), 'one', (1.05, 1, .95), 1.15)

def ring_two():
    im = ramp([(0, '05020f'), (.4, '1c0c50'), (.66, '5a1a9a'), (1, '05020f')], yy / H + (cloud(380, 6, 4) - .5) * .4); g = np.random.default_rng(3)
    for i in range(70): x, y, r = g.uniform(0, W), g.uniform(420, 1050), g.uniform(10, 48); q = np.hypot(xx - x, yy - y); im += (ss(r, r - 5, q) * (.5 + .5 * ss(r * .6, r, q)) * g.uniform(.08, .34))[..., None] * hx(['ff3fae', '38c8ff', 'ffb050', '9a5aff'][i % 4])
    im = lamps(im, ((260, .22, .10), (1150, -.25, .10)), '9a70ff'); im = ghost(im, load('cover_shark', h=1500), 400, 560, [(0, '0c0530'), (.5, '4a2ac0'), (1, 'c8a8ff')], .72, (520, 1120))
    im = ropes(im, 800, ('ff2f9a', '30c8ff', '7a3aff'), -.05); im = stand(im, load('cover_darius', h=1330), 870, 760, 'ff4ab8', '38d8ff', (1, -.5), 10, 1.25, .85, curve=.90, foot=(980, 1330, '3a2070'))
    L = Image.new('L', (W, H)); d = ImageDraw.Draw(L)
    for i in range(420): x, y, l = g.uniform(-50, W), g.uniform(-50, 1300), g.uniform(20, 110); d.line([x, y, x - l * .16, y + l], fill=int(g.uniform(50, 170)), width=2)
    im = im + (np.asarray(L).astype(np.float32) / 255 * .55)[..., None] * hx('c0d8ff'); im = flare(im, 1190, 120, 'ff70c8', .75, 480); im = floor_dark(im, 1040, 1340, '070214')
    im = title(im, 'II', 'b900i', 560, 1165, 1190, body=[(0, 'ffd0f0'), (.4, 'ff3fae'), (.5, '6a0a4a'), (1, 'ff6ac8')], rimc='ffd8f4', edge=(('070214', 18),), side='3a0630', turn=.06, glow=('ff2fa0', .6), wide=330)
    im = title(im, 'RINGSIDE', 'b900i', 420, W / 2, 1360, rimc='bff0ff', edge=(('070214', 26), ('2a5ae0', 13)), side='0c1640', turn=.06, bevel=12, glow=('3a7aff', .5))
    im = words(im, 'AFTER DARK', 'disp', 92, 470, 1620, 'ffd0f0', 14, '070214'); print_(maker(im), 'two', con=1.15)

def letter(w, turn, face='fff3d6', seal='c8302a'):
    """An envelope with its flap and a drop of wax."""
    h = int(w * .64); k = 3; im = Image.new('RGBA', (w * k, h * k)); d = ImageDraw.Draw(im); c = tuple(int(v * 255) for v in hx(face)); s = tuple(int(v * .82) for v in c)
    d.rounded_rectangle([0, 0, w * k - 1, h * k - 1], 10 * k, fill=c + (255,)); q = [(0, 0), (w * k, 0), (w * k / 2, h * k * .58)]; d.polygon(q, fill=s + (255,)); d.line([q[0], q[2], q[1]], fill=(150, 112, 74, 255), width=int(3 * k))
    r = w * k * .085; x, y = w * k / 2, h * k * .56; d.ellipse([x - r, y - r, x + r, y + r], fill=tuple(int(v * 255) for v in hx(seal)) + (255,))
    im = im.convert('RGBa').rotate(turn, Image.BICUBIC, expand=True); im = im.resize((im.width // k, im.height // k), Image.LANCZOS)
    return np.asarray(im.convert('RGBA')).astype(np.float32) / 255

def post():
    vx, vy = 640, 640; bg = np.asarray(Image.open(f'{cuts}/hall0.png').convert('RGB').resize((W, int(W * 1130 / 900)), Image.LANCZOS)).astype(np.float32) / 255; im = np.zeros((H, W, 3), np.float32); im[:min(H, bg.shape[0])] = bg[:H]
    im = zoom(im, vx, vy, .13, 20); g = im @ np.array([.3, .59, .11], np.float32)
    im = mix(im, ramp([(0, '07102e'), (.40, '123a80'), (.72, 'd07a3a'), (1, 'ffe8a8')], np.clip(g * 1.25, 0, 1)), .66) * .80
    im += (rays(vx, vy, 28, 11) * ss(160, 1000, np.hypot(xx - vx, yy - vy)) * .16)[..., None] * hx('ffd080') + (halo(vx, vy, 520, 1.7) * .20)[..., None] * hx('ffb050')
    g = np.random.default_rng(23)
    for x, y, w, t in ((150, 250, 210, 24), (1180, 200, 250, -18), (1010, 90, 120, 30), (420, 110, 130, -26), (90, 610, 170, -14), (1290, 560, 190, 22), (1180, 850, 150, -34), (150, 930, 200, 32)):
        c = letter(w, t); h = 5 if w < 160 else 3                             # the far ones a little soft
        im = stand(im, nd.gaussian_filter(c, (h * .4, h * .4, 0)), x, y, 'ffd890', '5aa0ff', (1, -1), 6, .5, .45)
    im = sparks(im, 170, 'ffd070', 8, (16, 120), area=(0, 0, W, 1250), cx=vx, cy=vy)
    im = stand(im, load('top5', h=1120, turn=5), 690, 640, 'ffd890', '5ab0ff', (1, -.8), 8, .42, .75, curve=1.02, rich=1.12)
    for x, y, w, t in ((250, 1130, 330, -16), (1160, 1110, 300, 20)): im = stand(im, letter(w, t), x, y, 'ffe2a0', '5ab0ff', (1, -1), 8, .6, .7)
    im = floor_dark(im, 1130, 1400, '07102e', .9)
    im = title(im, 'NIGHT', 'bowlby-one', 270, W / 2 - 60, 1232, body=[(0, 'ffffff'), (.4, 'fff0b0'), (.75, 'ffc23a'), (1, 'e8871a')], rimc='ffffff', edge=(('07102e', 28), ('0f7a5a', 14)), side='7a3a0a', turn=-.05, bevel=16, shine=.5, wide=880)
    im = title(im, 'POST', 'bowlby-one', 320, W / 2 - 130, 1460, body=[(0, 'ffffff'), (.4, 'fff0b0'), (.75, 'ffc23a'), (1, 'e8871a')], rimc='ffffff', edge=(('07102e', 28), ('0f7a5a', 14)), side='7a3a0a', turn=-.05, bevel=18, shine=.5, wide=930)
    print_(maker(im), 'post', con=1.10, vig=.35)

def runback():
    """She works with herself: the last three takes run beside her, out of the grooves of a gold record."""
    tones = ('ff8a1e', '19d3c5', 'ff3d8b', 'ffe14a'); cx, cy, R = 700, 640, 600; v = yy / H + (cloud(420, 5, 6) - .5) * .25; im = ramp([(0, '1a0c22'), (.4, '3a1230'), (.7, '5a1c1c'), (1, '0a0508')], v)
    im += (halo(cx, cy, 760, 1.6) * .30)[..., None] * hx('ff9a3a'); im += (rays(cx, cy, 34, 11) * .10)[..., None] * hx('ffd890')
    d = np.hypot(xx - cx, yy - cy); a = np.arctan2(yy - cy, xx - cx); m = ss(R + 1.5, R - 1.5, d); im = im * (1 - .7 * np.exp(-np.clip(np.hypot(xx - cx - 26, yy - cy - 34) - R, 0, 999) / 46) * (1 - m))[..., None]
    sheen = sum(np.abs(np.cos((a - q) / 2)) ** k * w for q, k, w in ((-.7, 26, 1.0), (2.45, 26, .9), (.9, 70, .45), (-2.2, 70, .45))); groove = .84 + .16 * np.sin(d * 1.05) * ss(230, 240, d); groove = groove * (1 - .5 * sum(np.exp(-((d - q) / 3) ** 2) for q in (330, 420, 505)))
    disc = ramp([(0, '5a2c04'), (.35, 'b8730e'), (.65, 'f0b428'), (.88, 'ffe07a'), (1, 'fff8d8')], np.clip(.34 + .60 * sheen, 0, 1)) * groove[..., None]; im = mix(im, disc, m)
    lab = ss(212, 209, d); im = mix(im, np.broadcast_to(hx('8a1420'), im.shape) * (.9 + .2 * cloud(8, 2, 4))[..., None], lab)
    for i, c in enumerate(tones): im = mix(im, np.broadcast_to(hx(c), im.shape), ss(2, 0, np.abs(d - 176 + i * 22) - 8) * lab)
    for i, c in enumerate(tones):                                                 # four tracks run off the record and down the box
        x0 = 1010 + i * 62; y = yy - 250 + 0 * xx; path = x0 + 150 * np.sin((yy - 100) / 520.) * 1.0 - (yy - 200) * .02; b = ss(27, 25, np.abs(xx - path)); wave = .82 + .18 * np.sign(np.sin(yy * .21 + i) + .8 * np.sin(yy * .053 * (i + 2))); im = mix(im, hx(c) * (wave * (.65 + .4 * ss(1500, 200, yy)))[..., None], b * .92)
    for nm, h, x, y, rim, k in (('rb3', 1010, 1130, 600, 'ffe14a', .80), ('rb2', 1070, 270, 630, 'ff3d8b', .86), ('rb1', 1150, 960, 690, '19d3c5', .92)):
        c = load(nm, h=h); q, al = place(c, x, y); g = np.clip(q @ np.array([.3, .59, .11], np.float32) * 1.55, 0, 1) ** .9; tone = ramp([(0, '08060e'), (.45, rim), (1, 'ffffff')], g); q = mix(q * 1.5, tone, .62) * (.86 + .14 * np.sign(np.sin(yy * 1.1)))[..., None]; glow = np.clip(blur(al, 30) - al * .4, 0, 1); im = im + (glow * .55 * k)[..., None] * hx(rim); im = mix(im, q, al * k)
        e = np.clip(al - nd.shift(blur(al, 3), (0, 6), order=1), 0, 1) + np.clip(al - nd.shift(blur(al, 3), (0, -6), order=1), 0, 1); im = im + (np.clip(e, 0, 1) * al * .9)[..., None] * hx(rim)
    im = stand(im, load('rb0', h=1270), 610, 745, 'ffb050', '30e0d8', (-1, -.7), 9, .55, .8, curve=.80, rich=1.18)
    im = sparks(im, 120, 'ffd060', 5, (6, 60), way=2.6, area=(0, 700, W, 1300)); im = floor_dark(im, 1130, 1400, '0c0610', .95)
    rings = (('0c0610', 58), ('ffe14a', 46), ('ff3d8b', 36), ('19d3c5', 26), ('ff8a1e', 16)); body = [(0, 'ffffff'), (.45, 'fff3d6'), (.55, 'ffe2a6'), (1, 'fff8e8')]
    im = title(im, 'Run it back', 'shrikhand', 330, W / 2, 1360, body=body, rimc='1a0a16', edge=rings, side='3a1220', turn=-.07, deep=10, bevel=12, shine=.25, wide=1190)
    im = words(im, 'A FOUR TRACK HEIST', 'disp', 58, W / 2 - 200, 1610, 'fff3d6', 10)
    print_(maker(im), 'runback', con=1.10, vig=.36)

ALL = dict(runback=runback, post=post, vigil=vigil, one=ring_one, two=ring_two, clash=clash, hoops=hoops, recoil=recoil, scraps=scraps, wheelies=wheelies, redline=redline)
for k in (sys.argv[4:] or ALL): ALL[k]()
