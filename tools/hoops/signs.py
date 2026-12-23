# Shirt numbers and crew words: signs.py FONT OUT
import sys, numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter
W, H = 1280, 1024; im = Image.new("L", (W, H), 0)
def put(text, box, squeeze=1.0):
    f = ImageFont.truetype(sys.argv[1], 400); b = f.getbbox(text); g = Image.new("L", (b[2] - b[0] + 80, b[3] - b[1] + 80), 0); ImageDraw.Draw(g).text((40 - b[0], 40 - b[1]), text, fill=255, font=f)
    w, h = box[2] - box[0], box[3] - box[1]; g = g.resize((int(w), int(h)), Image.LANCZOS)
    # soft edge: the shader cuts letter and outline out of one gradient
    k = w * 40 / (b[2] - b[0] + 80); big = g.filter(ImageFilter.GaussianBlur(7)); a = np.maximum(np.asarray(g).astype(float) * 1.0, np.asarray(g.filter(ImageFilter.MaxFilter(17)).filter(ImageFilter.GaussianBlur(2))).astype(float) * 0.45); im.paste(Image.fromarray(a.clip(0, 255).astype(np.uint8)), (int(box[0]), int(box[1])))
for d in range(10): x, y = d % 5 * 256, d // 5 * 256; put(str(d), (x + 34, y + 34, x + 222, y + 222))
for k, t in enumerate(["UPTOWN", "HARBOR", "CROWNS", "VIPERS"]): x, y = k % 2 * 640, 512 + k // 2 * 256; put(t, (x + 34, y + 34, x + 606, y + 222))
im.save(sys.argv[2], quality=93)
