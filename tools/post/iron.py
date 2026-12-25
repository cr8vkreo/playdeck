# Painted cast iron for the hall: smooth, a little uneven, hardly worn. iron.py OUT
import sys, numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter as G
O = sys.argv[1].rstrip("/") + "/"; N = 512; r = np.random.default_rng(4)
def cloud(s): x = G(r.normal(size=(N, N)), s, mode="wrap"); return (x - x.mean()) / x.std()
slow, mid, fine = cloud(40), cloud(9), cloud(1.6)
wear = np.clip(cloud(3.0) - 2.55, 0, 1)
h = mid * .5 + fine * .10 - wear * 1.5
c = 118 + slow * 4 + mid * 2.6 + fine * 1.4 - wear * 34
Image.fromarray(np.clip(np.stack([c, c, c * 1.01], 2), 0, 255).astype(np.uint8)).save(O + "iron.jpg", quality=90)
gx, gy = (np.roll(h, 1, 1) - np.roll(h, -1, 1)) * .55, (np.roll(h, 1, 0) - np.roll(h, -1, 0)) * .55
n = np.stack([gx, -gy, np.ones_like(h)], 2); n /= np.linalg.norm(n, axis=2, keepdims=True)
Image.fromarray(((n * .5 + .5) * 255).astype(np.uint8)).save(O + "iron_n.jpg", quality=92, subsampling=0)
m = np.clip(.55 + slow * .03 + mid * .03 + wear * .4, 0, 1) * 255
Image.fromarray(np.stack([m, m * 0 + 128, m * 0], 2).astype(np.uint8)).save(O + "iron_m.jpg", quality=90)
