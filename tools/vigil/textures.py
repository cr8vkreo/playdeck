# Surfaces for the town, from Quaternius' Medieval Village MegaKit (CC0).
#   python textures.py KIT_DIR OUT_DIR
import sys, numpy as np
from PIL import Image
K, O = sys.argv[1:3]; op = lambda n: Image.open(f'{K}/T_{n}.png').convert('RGB')
def grey(im, keep, gain=1.0, gam=1.0): a = np.asarray(im, float) / 255; g = a.mean(-1, keepdims=True); return np.clip((g + (a - g) * keep) ** gam * gain, 0, 1)
def out(name, a, size=1024): Image.fromarray((np.clip(a, 0, 1) * 255).astype('uint8')).resize((size, size), Image.LANCZOS).save(f'{O}/{name}.jpg', quality=84)
def norm(name, im, size=1024): im.resize((size, size), Image.LANCZOS).save(f'{O}/{name}_n.jpg', quality=86)
out('brick', grey(op('Brick_BaseColor'), .45, 1.0, 1.15)); norm('brick', op('Brick_Normal'))
out('stone', grey(op('Plaster_BaseColor'), .25, 1.02, 1.5), 768); norm('stone', op('Plaster_Normal'), 768)
out('cobble', grey(op('UnevenBrick_BaseColor'), .4, 1.05, 1.25)); norm('cobble', op('UnevenBrick_Normal'))
out('tile', grey(op('RoundTiles_BaseColor'), .12, 1.5, 1.0), 768); norm('tile', op('RoundTiles_Normal'), 768)
def strip(n): a = op(n); return a.crop((0, 0, 2048, 640))
w = np.asarray(strip('WoodTrim_BaseColor'), float) / 255; out('wood', grey(Image.fromarray((np.concatenate([w, w[::-1]]) * 255).astype('uint8')), .7, 1.1), 768)
q = np.asarray(strip('WoodTrim_Normal')).copy(); r = q[::-1].copy(); r[..., 1] = 255 - r[..., 1]; norm('wood', Image.fromarray(np.concatenate([q, r])), 768)
