# Game covers, disc labels and profile pictures for the launcher.
#   python covers.py SHOTS app DISPLAY.ttf
# SHOTS holds the pictures from portraits.gd and faces.gd; DISPLAY.ttf is
# games/ringside/fonts/barlow-900-italic.woff2 saved as a TrueType font.
import random, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont, ImageChops
shots, app, face = sys.argv[1:4]
W, H = 688, 868
rng = np.random.default_rng(5)
random.seed(5)
hexa = lambda s: tuple(int(s[i:i+2], 16) for i in (0, 2, 4))

def ramp(stops, w=W, h=H):
    y = np.linspace(0, 1, h)
    c = np.stack([np.interp(y, [s[0] for s in stops], [hexa(s[1])[k] for s in stops]) for k in range(3)], -1)
    return Image.fromarray(np.repeat(c[:, None], w, 1).astype(np.uint8))

def add(base, light, k=1.):
    return Image.fromarray(np.clip(np.asarray(base).astype(float) + np.asarray(light.convert('RGB')).astype(float)*k, 0, 255).astype(np.uint8))

def rays(cx, cy, n, col, k, soft=2):
    y, x = np.mgrid[0:H, 0:W]
    a = np.arctan2(y - cy, x - cx)
    v = np.clip(np.sin(a*n)*6 + .5, 0, 1)*np.clip(np.hypot(x - cx, y - cy)/260, 0, 1)
    im = Image.fromarray((v[..., None]*np.array(hexa(col))*k).astype(np.uint8))
    return im.filter(ImageFilter.GaussianBlur(soft))

def halo(cx, cy, r, col, k):
    y, x = np.mgrid[0:H, 0:W]
    v = np.exp(-((x - cx)**2 + (y - cy)**2)/r**2)
    return Image.fromarray((v[..., None]*np.array(hexa(col))*k).clip(0, 255).astype(np.uint8))

def skyline(base, y, lo, hi, col, lit=None, step=(26, 70), chance=.3):
    d = ImageDraw.Draw(base)
    x = -10
    while x < W:
        w = random.randint(*step); top = y - random.randint(lo, hi)
        d.rectangle([x, top, x + w, H], fill=hexa(col))
        if random.random() < .3: d.rectangle([x + w//2 - 1, top - random.randint(14, 40), x + w//2 + 1, top], fill=hexa(col))
        if lit:
            for yy in range(top + 8, y + 40, 11):
                for xx in range(x + 5, x + w - 6, 9):
                    if random.random() < chance: d.rectangle([xx, yy, xx + 3, yy + 5], fill=hexa(random.choice(lit)))
        x += w + random.randint(0, 5)
    return base

def star(name, scale, x, y, tone=None, rim=None):
    """A cut-out fighter: returns (picture, place); x is the middle, y the top of its frame."""
    im = Image.open(f'{shots}/cover_{name}.png').convert('RGBA')
    im = im.resize((int(im.width*scale), int(im.height*scale)), Image.LANCZOS)
    if tone:
        g = np.asarray(im.convert('L')).astype(float)/255
        g = np.clip((g - .05)*1.5, 0, 1)[..., None]
        c = np.array(hexa(tone[0]))*(1 - g) + np.array(hexa(tone[1]))*g
        im = Image.fromarray(np.dstack([c, np.asarray(im)[..., 3]]).astype(np.uint8), 'RGBA')
    if rim:
        a = im.getchannel('A').filter(ImageFilter.MaxFilter(9)).filter(ImageFilter.GaussianBlur(1))
        back = Image.new('RGBA', im.size, hexa(rim) + (0,)); back.putalpha(a); back.alpha_composite(im); im = back
    return im, (int(x - im.width/2), int(y))

def paste(base, s, shadow=0):
    im, at = s
    if shadow:
        sh = Image.new('RGBA', base.size); m = Image.new('L', base.size); m.paste(im.getchannel('A'), at)
        m = ImageChops.offset(m, 10, 14).filter(ImageFilter.GaussianBlur(16)).point(lambda v: int(v*shadow))
        base.paste((6, 4, 10), (0, 0), m)
    base.paste(im, at, im)

def words(s, px, fill, y, edge=(), glow=None, squash=1., lean=0, gap=0, cx=W/2):
    """Centred lettering with a vertical colour ramp and stacked outlines."""
    f = ImageFont.truetype(face, px)
    L = Image.new('L', (W*2, px*2)); d = ImageDraw.Draw(L)
    x = 60
    for ch in s: d.text((x, px*.3), ch, 255, f); x += f.getlength(ch) + gap
    box = L.getbbox(); L = L.crop(box); L = L.resize((max(1, int(L.width*squash)), L.height), Image.LANCZOS)
    pad = 60
    m = Image.new('L', (L.width + pad*2, L.height + pad*2)); m.paste(L, (pad, pad))
    if lean: m = m.rotate(lean, Image.BICUBIC, expand=True)
    out = Image.new('RGBA', m.size)
    if glow:
        for r, k in ((26, 1.), (10, 1.), (4, .8)):
            g = m.filter(ImageFilter.GaussianBlur(r)).point(lambda v: min(255, int(v*k*1.3)))
            lay = Image.new('RGBA', m.size, hexa(glow) + (0,)); lay.putalpha(g); out.alpha_composite(lay)
    for r, col, dy in edge:
        g = m.filter(ImageFilter.GaussianBlur(r*.55)).point(lambda v: 255 if v > 14 else int(v*18))
        lay = Image.new('RGBA', m.size, hexa(col) + (0,)); lay.putalpha(ImageChops.offset(g, 0, dy)); out.alpha_composite(lay)
    t = ramp(fill, m.width, L.height); body = Image.new('RGB', m.size, hexa(fill[-1][1])); body.paste(t, (0, (m.height - L.height)//2))
    # A bevel: light from the upper left.
    e = np.asarray(m.filter(ImageFilter.GaussianBlur(2.2))).astype(float)/255
    gy, gx = np.gradient(e)
    b = np.clip(np.asarray(body).astype(float) + (-(gx + gy)*900)[..., None], 0, 255)
    lay = Image.fromarray(np.dstack([b, np.asarray(m)]).astype(np.uint8), 'RGBA'); out.alpha_composite(lay)
    return out, (int(cx - out.width/2), int(y - pad))

def finish(im, k, warm):
    a = np.asarray(im).astype(float)
    a += rng.normal(0, k, a.shape[:2])[..., None]
    y, x = np.mgrid[0:H, 0:W]
    a *= (1 - .42*np.clip(np.hypot((x - W/2)/W, (y - H*.45)/H)*1.35 - .35, 0, 1))[..., None]
    a = (a.clip(0, 255)/255)**np.array(warm)*255
    return Image.fromarray(a.clip(0, 255).astype(np.uint8))

# ---- Ringside I, City Gloves: sundown over the ward, warm and dusty --------
c = ramp([(0, 'c9341c'), (.22, 'ef6a1e'), (.45, 'ffb23a'), (.62, 'ffe08a'), (1, 'f6a04a')])
c = add(c, rays(W/2, 500, 15, 'ffcf66', .32))
c = add(c, halo(W/2, 470, 190, 'fff0b0', .8))
skyline(c, 560, 60, 230, 'b4502a', step=(30, 60))
skyline(c, 620, 40, 170, '6e2718', ['ffc861', 'ffdf9a'], chance=.16)
d = ImageDraw.Draw(c)
for i in range(3): d.line([(0, 610 + i*26), (W, 596 + i*30)], fill=[(235, 60, 40), (250, 240, 225), (40, 24, 22)][i], width=7)
paste(c, star('kite', .68, 214, 20, rim='ffd98a'), .5)
paste(c, star('anvil', .86, 452, -52, rim='ffb75a'), .6)
floor = Image.new('L', (W, H)); ImageDraw.Draw(floor).polygon([(0, 632), (W, 572), (W, H), (0, H)], fill=235)
c.paste(ramp([(0, 'a3201a'), (.7, 'a3201a'), (1, '3c0b0c')]), (0, 0), floor)
ImageDraw.Draw(c).line([(0, 632), (W, 572)], fill=(255, 214, 120), width=6)
for s in (words('RINGSIDE', 190, [(0, 'fff6d8'), (.48, 'ffd257'), (.52, 'f08a1c'), (1, 'ffbf45')], 604, [(15, '2a0a08', 5), (7, 'fff3dc', 0), (4, '7a1610', 2)], lean=5, squash=.94),
          words('CITY GLOVES', 62, [(0, 'ffffff'), (1, 'ffe9c0')], 772, [(5, '2a0a08', 2)], lean=5, gap=9)): c.paste(s[0], s[1], s[0])
finish(c, 5, (.96, 1, 1.05)).save(f'{app}/cover_one.jpg', quality=88)

# ---- Ringside II, After Dark: rain, neon and the champion overhead ----------
c = ramp([(0, '05030f'), (.35, '1a0b3e'), (.62, '5a1470'), (.72, 'b51e7c'), (1, '12061f')])
c = add(c, halo(W*.52, 250, 300, '5b2be0', .75))
paste(c, star('crown', .84, 226, -60, tone=('0a0420', '9a6bff')))
fade = ramp([(0, '000000'), (.38, '000000'), (.6, 'ffffff'), (1, 'ffffff')]).convert('L')
c.paste(ramp([(0, '05030f'), (.62, '3a0f5e'), (.72, '8a1a76'), (1, '12061f')]), (0, 0), fade)
city = c.copy(); skyline(city, 600, 60, 210, '0b0524', ['19e0ff', 'ff3fae', 'ffd86b', '7a5cff'], chance=.2); c = city
c = add(c, halo(110, 560, 130, '19e0ff', .55)); c = add(c, halo(600, 540, 140, 'ff3fae', .6))
paste(c, star('darius', .80, 408, 76, rim='19e0ff'), .8)
wet = Image.new('L', (W, H)); ImageDraw.Draw(wet).rectangle([0, 640, W, H], fill=225)
c.paste(ramp([(0, '0a0418'), (1, '0a0418')]), (0, 0), wet.filter(ImageFilter.GaussianBlur(26)))
r = Image.new('L', (W, H)); d = ImageDraw.Draw(r)
for i in range(330):
    x, y, l = random.randint(-60, W), random.randint(-40, H), random.randint(14, 54); d.line([(x, y), (x + l*.22, y + l)], fill=random.randint(40, 150), width=1 + (i % 9 == 0))
c = add(c, Image.merge('RGB', [r.point(lambda v: int(v*k)) for k in (.55, .75, 1.)]), .8)
for s in (words('II', 420, [(0, 'ff3fae'), (1, '7a1cff')], 478, [(5, '12061f', 0)], glow='ff2f9e', cx=580, lean=3),
          words('RINGSIDE', 182, [(0, 'ffffff'), (.46, '9fe9ff'), (.5, '1a4a8c'), (1, 'c9f6ff')], 618, [(14, '0a0418', 4), (6, '19e0ff', 0), (3, '0a0418', 0)], glow='1286ff', squash=.92, lean=3),
          words('AFTER DARK', 66, [(0, 'fff0fa'), (1, 'ffc3e6')], 768, (), glow='ff2f9e', gap=10, lean=3)): c.paste(s[0], s[1], s[0])
finish(c, 5, (1.03, 1.02, .95)).save(f'{app}/cover_two.jpg', quality=88)

# ---- Profile pictures: one sheet of 6 x 3 -----------------------------------
INK = ['ff9d2e', 'ff5a3c', '2ec27e', 'b8763c', '9a5cff', '19c8ff', 'ffd23f', '3d8bff', 'ff4f9a', '8fa3b8', 'dfe8f5', '29d6c0', 'c6e23a', 'd3262b', '4c6bff', 'ff7ad1', 'e0342c', '2ea8ff']
E = 144
sheet = Image.new('RGB', (E*6, E*3))
for i in range(18):
    f = Image.open(f'{shots}/face_{i}.png').convert('RGBA')
    p = np.array(hexa(INK[i])); y, x = np.mgrid[0:E, 0:E]
    g = np.clip(1.15 - np.hypot(x - E*.5, y - E*.35)/E*1.1, .2, 1)[..., None]
    tile = Image.fromarray((p*g).astype(np.uint8)); s = f.crop((14, 6, 226, 218)).resize((E, E), Image.LANCZOS); tile.paste(s, (0, 0), s)
    sheet.paste(tile, (i % 6*E, i//6*E))
sheet.save(f'{app}/faces.jpg', quality=86)
