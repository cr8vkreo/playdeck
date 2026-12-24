# show.py LIBRARY OUT [family or name ...]: every clip as twelve small figures.
import sys, glob, os, numpy as np, skeleton as K, compile as M
from pictures import shapes, draw
from PIL import Image, ImageDraw
def rows(lib, only):
    out = []
    for f in sorted(glob.glob(lib + "/*.txt")):
        fam = os.path.basename(f)[:-4]
        for n, (e, P, root) in M.load(f).items():
            if not only or fam in only or n in only: out.append((fam, n, e, P, root))
    return out
def sheet(out, R, per=90, wide=3, n=12, cw=62, ch=80, view=-.75):
    c, s = np.cos(view), np.sin(view); made = []
    for g in range(0, len(R), per):
        part = R[g:g + per]; im = Image.new("RGB", (cw * n * wide, ch * int(np.ceil(len(part) / wide))), "#1b1e28"); d = ImageDraw.Draw(im)
        for i, (fam, name, e, P, root) in enumerate(part):
            x0, y0 = (i % wide) * n * cw, (i // wide) * ch; J = P.joints(); px = ch / 2.4; base = y0 + ch - 9; ks = np.round(np.linspace(0, len(P) - 1, n)).astype(int); lift = max(0, J[:, :, 1].max() - 2.15)
            for j, k in enumerate(ks):
                o = P.hip[k] * K.LEG; X = lambda p: (x0 + j * cw + cw / 2 + ((p[2] - o[2]) * c + (p[0] - o[0]) * s) * px, base - (p[1] + ((p[0] - o[0]) * c - (p[2] - o[2]) * s) * .1) * px, (p[2] - o[2]) * s - (p[0] - o[0]) * c)
                d.line([(x0 + j * cw, base), (x0 + (j + 1) * cw, base)], fill="#3a4050"); draw(d, im, shapes(P, k, J), X, px)
                if "live" in e and e["live"][0] <= k <= e["live"][1]: d.rectangle([x0 + j * cw + 2, base + 3, x0 + (j + 1) * cw - 2, base + 6], fill="#ff5a5f")
            d.rectangle([x0, y0, x0 + n * cw - 2, y0 + ch - 1], outline="#4a5068"); d.text((x0 + 3, y0 + 1), f"{name} {e['n']}{' LOOP %.1fm/s' % e['speed'] if e['loop'] else ''}{' hit %d' % e['hit'] if 'hit' in e else ''}", fill="#fff")
        p = out.replace(".png", f"_{len(made)}.png"); im.save(p); made.append(p)
    return made
if __name__ == "__main__": print(sheet(sys.argv[2], rows(sys.argv[1], sys.argv[3:])))
