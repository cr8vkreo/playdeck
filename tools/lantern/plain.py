# After tools/people/tailor.py: takes the print off the tee shirt and the maker's line out of the empty corners of the pictures.   plain.py PEOPLE_DIR
import sys, numpy as np
from PIL import Image, ImageFilter
d = sys.argv[1]
def put(name, *jobs):
    im = Image.open(f"{d}/{name}.jpg").convert("RGB"); w = im.width; a = np.asarray(im, np.float32).copy()
    for to, dx, dy in jobs:
        x0, y0, x1, y1 = (int(q * w) for q in to); X, Y = int(dx * w), int(dy * w); m = np.zeros((y1 - y0, x1 - x0)); e = max(2, int(.008 * w)); m[e:-e, e:-e] = 1; m = np.asarray(Image.fromarray((m * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(e / 2.2)), np.float32)[..., None] / 255
        a[y0:y1, x0:x1] = a[y0:y1, x0:x1] * (1 - m) + a[y0 + Y:y1 + Y, x0 + X:x1 + X] * m
    Image.fromarray(a.clip(0, 255).astype(np.uint8)).save(f"{d}/{name}.jpg", quality=88)
put("male_casualsuit04", ([.484, .09, .632, .24], -.39, 0), ([.83, .955, 1, 1], 0, -.06))
for n, box in (("male_casualsuit03", (.835, .965, 1, 1)), ("male_casualsuit05", (.835, 0, 1, .032))):
    im = Image.open(f"{d}/{n}.jpg").convert("RGB"); w = im.width; im.paste((0, 0, 0), tuple(int(q * w) for q in box)); im.save(f"{d}/{n}.jpg", quality=88)
