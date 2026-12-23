"""Turns the pictures of fans.gd into the crowd sheet, and prints the canvas.
python sheets.py FANS.png GAME_FOLDER"""
import sys
import numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter
from scipy import ndimage
src, game = sys.argv[1], sys.argv[2]
a = np.asarray(Image.open(src).convert('RGBA')).astype(np.float32); hard = a[..., 3] > 200
i = ndimage.distance_transform_edt(~hard, return_distances=False, return_indices=True); rgb = a[..., :3][i[0], i[1]]
Image.fromarray(rgb.astype(np.uint8)).save(game + '/tex/fans.jpg', quality=84); Image.fromarray(a[..., 3].astype(np.uint8)).save(game + '/tex/fans_mask.jpg', quality=80)

# The canvas: red channel in the main ink, green in the second ink.
N = 2048; font = lambda n: ImageFont.truetype(sys.argv[3], n)
R = Image.new('L', (N, N)); G = Image.new('L', (N, N)); r, g = ImageDraw.Draw(R), ImageDraw.Draw(G); c = N / 2; M = N / 7.0   # pixels a metre
def ring(d, rad, w): d.ellipse([c - rad * M, c - rad * M, c + rad * M, c + rad * M], outline=255, width=int(w * M))
ring(r, 1.62, .055); ring(r, 1.53, .016); ring(g, 1.10, .030); ring(r, 1.05, .012)
def around(d, text, rad, size, start, flip=False):
    f = font(int(size * M)); widths = [f.getlength(x) + .045 * M for x in text]; at = -sum(widths) / 2
    for x, w in zip(text, widths):
        ang = (at + w / 2) / (rad * M); at += w; t = Image.new('L', (400, 400)); ImageDraw.Draw(t).text((200, 200), x, 255, font=f, anchor='mm')
        k = ang; p = start + k; t = t.rotate(-np.degrees(k) if not flip else np.degrees(k), Image.BICUBIC); x_, y_ = (np.sin(k), -np.cos(k)) if not flip else (np.sin(k), np.cos(k))
        d.im.paste(255, (int(c + x_ * rad * M) - 200, int(c + y_ * rad * M) - 200, int(c + x_ * rad * M) + 200, int(c + y_ * rad * M) + 200), t.im)
around(r, 'RINGSIDE  BOXING', 1.315, .30, 0); around(r, 'CR8V  STATION', 1.315, .30, 0, True)
for s in (-1, 1):
    for k in (-1, 0, 1): x, y = c + s * 1.315 * M * np.cos(k * .13), c + 1.315 * M * np.sin(k * .13); g.polygon([(x + np.cos(q * np.pi / 5 - np.pi / 2) * (.075 if q % 2 == 0 else .032) * M, y + np.sin(q * np.pi / 5 - np.pi / 2) * (.075 if q % 2 == 0 else .032) * M) for q in range(10)], fill=255)
f = font(int(1.42 * M)); r.text((c, c - .02 * M), 'R', 255, font=f, anchor='mm')
g.rectangle([c - .80 * M, c + .06 * M, c + .80 * M, c + .10 * M], fill=0)
# Names along the edges, read from each side, and the four corners.
for q in range(4):
    t = Image.new('L', (N, N)); d = ImageDraw.Draw(t); d.text((c, N - .72 * M), 'RINGSIDE', 255, font=font(int(.46 * M)), anchor='mm'); d.rectangle([c - 2.8 * M, N - .40 * M, c + 2.8 * M, N - .375 * M], fill=255); R.paste(255, (0, 0), t.rotate(90 * q))
    t = Image.new('L', (N, N)); d = ImageDraw.Draw(t); d.polygon([(N, N), (N - 1.25 * M, N), (N, N - 1.25 * M)], fill=255); d.polygon([(N, N - 1.36 * M), (N - 1.36 * M, N), (N - 1.42 * M, N), (N, N - 1.42 * M)], fill=255)
    if q % 2 == 0: G.paste(255, (0, 0), t.rotate(90 * q))
    else: R.paste(255, (0, 0), t.rotate(90 * q))
Image.merge('RGB', [R.resize((1024, 1024), Image.LANCZOS), G.resize((1024, 1024), Image.LANCZOS), Image.new('L', (1024, 1024))]).save(game + '/tex/canvas.jpg', quality=88, subsampling=0)
