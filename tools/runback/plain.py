# After tools/people/tailor.py: the empty paper round the cut-out trousers takes the colour of the cloth beside it, so no white shows at the hems.   plain.py PEOPLE_DIR
import sys, numpy as np
from PIL import Image
from scipy import ndimage as ND
p = sys.argv[1] + "/female_casualsuit01.jpg"; a = np.asarray(Image.open(p).convert("RGB")).astype(float); y, x = np.mgrid[0:a.shape[0], 0:a.shape[1]] / a.shape[0]
m = (np.ptp(a, axis=2) < 26) & (a.mean(2) > 95) & (y > .42) & (x < .72); m |= (y > .955); m = ND.binary_dilation(ND.binary_opening(m, iterations=1), iterations=5); i = ND.distance_transform_edt(m, return_distances=False, return_indices=True); b = a[tuple(i)]; w = len(b); x0, y0, x1, y1 = (int(q * w) for q in (.69, .16, .89, .35)); g = np.zeros((y1 - y0, x1 - x0)); g[12:-12, 12:-12] = 1; g = ND.gaussian_filter(g, 5)[..., None]; d = int(.46 * w); b[y0:y1, x0:x1] = b[y0:y1, x0:x1] * (1 - g) + b[y0:y1, x0 - d:x1 - d] * g; Image.fromarray(b.astype(np.uint8)).save(p, quality=88); print("filled", m.mean().round(3))
