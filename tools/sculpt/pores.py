"""Skin up close: pores and the fine net of lines between them, one tile that
repeats. Red and green lean like a normal map, blue is how high the spot lies.

usage: python -I tools/sculpt/pores.py games/ringside/tex/pores.jpg
"""
import sys
import numpy as np
from PIL import Image
N = 512
rng = np.random.default_rng(11)

def cells(many, seed):
    """Distance to the nearest and the second nearest of scattered points."""
    g = np.random.default_rng(seed); n = int(np.sqrt(many)); i, j = np.meshgrid(np.arange(n), np.arange(n)); p = (np.stack([i, j], -1).reshape(-1, 2) + .5 + g.uniform(-.42, .42, (n * n, 2))) * N / n
    y, x = np.mgrid[0:N, 0:N].astype(np.float32); a = np.full((N, N), 1e9, np.float32); b = a.copy(); reach = 3 * N / n
    for q in p:
        dx = (x - q[0] + N / 2) % N - N / 2; dy = (y - q[1] + N / 2) % N - N / 2; d = np.hypot(dx, dy); b = np.where(d < a, a, np.minimum(b, d)); a = np.minimum(a, d)
    return a * n / N, b * n / N

def soft(img, r):
    f = np.fft.fft2(img); k = np.fft.fftfreq(N); w = np.exp(-2 * (np.pi * r) ** 2 * (k[:, None] ** 2 + k[None] ** 2)); return np.fft.ifft2(f * w).real

if __name__ == '__main__':
    a, b = cells(1156, 1); c, d = cells(256, 2)
    h = np.clip((b - a) * 2.2, 0, 1) * .55 + np.clip((d - c) * 2.5, 0, 1) * .30          # little fields with lines between
    h -= .55 * np.exp(-(a / .20) ** 2) * (rng.random((N, N)) * .3 + .85)                 # a pore in each
    h = soft(h, .9) + .35 * soft(rng.normal(0, 1, (N, N)), 1.2)
    h = (h - h.mean()) / h.std(); gx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * .5; gy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * .5
    img = np.stack([.5 - gx * .30, .5 + gy * .30, .5 + h * .17], -1)
    Image.fromarray((np.clip(img, 0, 1) * 255).astype(np.uint8)).save(sys.argv[1], quality=88, subsampling=0)
