# smooth.py IN OUT : takes the grain out of a baked light picture without letting light cross an edge
import sys, numpy as np
from PIL import Image
a = np.asarray(Image.open(sys.argv[1]).convert("RGB")).astype(np.float32) / 255
def go(a, r, sc):
    lum = a.max(2, keepdims=True); num = np.zeros_like(a); den = np.zeros_like(lum)
    for y in range(-r, r + 1):
        for x in range(-r, r + 1):
            b = np.roll(a, (y, x), (0, 1)); lb = np.roll(lum, (y, x), (0, 1)); w = np.exp(-(x * x + y * y) / (r * r * .7)) * np.exp(-((lb - lum) / (sc * (lum + .12))) ** 2) * (lb > .012); num += b * w; den += w
    return np.where(den > 1e-4, num / np.maximum(den, 1e-4), a)
a = go(go(a, 2, .7), 3, .45)
Image.fromarray((a.clip(0, 1) * 255 + .5).astype(np.uint8)).save(sys.argv[2], quality=90, subsampling=0)
