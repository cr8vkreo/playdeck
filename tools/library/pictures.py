# Pictures of motion: a solid figure, near side orange, far side blue, seen from
# the front and side. sheet(path, [(label, Pose, first frame), ...]).
import numpy as np, skeleton as K
from PIL import Image, ImageDraw
I = K.I
TH = [("pelvis", "spine_02", .13), ("spine_02", "neck_01", .155), ("clavicle_l", "upperarm_l", .055), ("clavicle_r", "upperarm_r", .055)] + [(a + s, b + s, w) for s in ("_l", "_r") for a, b, w in (("upperarm", "lowerarm", .05), ("lowerarm", "hand", .04), ("thigh", "calf", .075), ("calf", "foot", .052), ("foot", "ball", .04))]
def shapes(P, k, J, held=None):
    out = []
    for a, b, w in TH: out.append((J[k, I[a]], J[k, I[b]], w, "l" if a.endswith("_l") else "r" if a.endswith("_r") else "t"))
    he = J[k, I["Head"]]; q = P.q("Head")[k]; out.append((he + q.apply([0, .07, .01]), he + q.apply([0, .12, .02]), .10, "t")); out.append((he + q.apply([0, .08, .09]), he + q.apply([0, .08, .125]), .025, "n"))
    for s in ("_l", "_r"):
        h = J[k, I["hand" + s]]; g = 1 if s == "_l" else -1; q = P.q("hand" + s)[k]; out.append((h + q.apply([.03 * g, 0, 0]), h + q.apply([.10 * g, 0, 0]), .04, s[1])); out.append((h + q.apply([.04 * g, 0, .03]), h + q.apply([.08 * g, -.01, .06]), .018, "n"))
        b = J[k, I["ball" + s]]; out.append((b, b + P.q("ball" + s)[k].apply([0, 0, .05]), .035, s[1]))
        if held and s in held: out.append((h + q.apply(np.array(held[s][0]) * [g, 1, 1]), h + q.apply(np.array(held[s][1]) * [g, 1, 1]), .016, "n"))
    return out
COL = {"l": (90, 170, 255), "r": (255, 140, 80), "t": (205, 205, 215), "n": (255, 240, 120)}
def draw(d, im, sh, X, px, light=True):
    cam = [(X(a), X(b), w * px, c) for a, b, w, c in sh]; cam.sort(key=lambda s: s[0][2] + s[1][2])
    lo = min(min(s[0][2], s[1][2]) for s in cam); hi = max(max(s[0][2], s[1][2]) for s in cam) + 1e-6
    for a, b, w, c in cam:
        for rim in (1, 0):
            f = .28 if rim else .62 + .38 * ((a[2] + b[2]) / 2 - lo) / (hi - lo); col = tuple(int(v * f) for v in COL[c]); r = w + rim * 1.5
            d.line([a[:2], b[:2]], fill=col, width=max(1, int(2 * r)))
            for p in (a, b): d.ellipse([p[0] - r, p[1] - r, p[0] + r, p[1] + r], fill=col)
def sheet(path, rows, n=20, cw=92, ch=120, view=-.6, follow=True, frames=None, held=None):
    im = Image.new("RGB", (cw * n, ch * len(rows)), "#1b1e28"); d = ImageDraw.Draw(im); c, s = np.cos(view), np.sin(view)
    for r, row in enumerate(rows):
        lab, P, t0 = row[:3]; J = P.joints(); px = ch / 2.25
        ks = row[3] if len(row) > 3 else np.round(np.linspace(0, len(P) - 1, n)).astype(int)
        base = (r + 1) * ch - 12
        for i, k in enumerate(ks[:n]):
            o = P.hip[k] * K.LEG if follow else P.hip[0] * K.LEG
            x0 = i * cw + cw / 2; X = lambda p: (x0 + ((p[2] - o[2]) * c + (p[0] - o[0]) * s) * px, base - (p[1] + ((p[0] - o[0]) * c - (p[2] - o[2]) * s) * .10) * px, (p[2] - o[2]) * s - (p[0] - o[0]) * c)
            d.line([(i * cw, base), ((i + 1) * cw, base)], fill="#3a4050"); d.line([(i * cw, r * ch), (i * cw, (r + 1) * ch)], fill="#262a36")
            draw(d, im, shapes(P, k, J, held), X, px); d.text((i * cw + 3, r * ch + 12), str(t0 + int(k)), fill="#9aa")
        d.text((3, r * ch + 1), lab, fill="#fff")
    im.save(path)
def upright(P):                                         # starts out looking to the right of the picture
    return P.turned(-P.facing()[0], (P.hip[0, 0], P.hip[0, 2]))
if __name__ == "__main__":
    import sys
    rows = []
    for a in sys.argv[2:]:
        src, _, r = a.partition("@"); P = K.take(src); x, y = [int(v) for v in r.split("-")] if r else (0, len(P) - 1); y = min(y, len(P) - 1); m = max(1, int(np.ceil((y - x) / 20 / 14)))
        P = upright(P.cut(x, y)); step = (y - x) // m
        for k in range(m): rows.append((f"{src} {len(P)}f" if k == 0 else "", P, x, np.linspace(k * step, (k + 1) * step - (0 if k == m - 1 else 1), 20).astype(int)))
    sheet(sys.argv[1], rows)
