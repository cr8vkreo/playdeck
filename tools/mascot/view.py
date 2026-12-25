# A quick look at one of the family.   view.py IN.npz OUT.png yaw[,yaw] [face] [WxH] [samples] [TONE]
import sys, numpy as np, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import knox as K, shoot as SH
hexc = K.hexc
def rigged(d):
    d = dict(d); r = d.pop("_rig", None); info = dict(iris=("8f4d03", "ffb813"), lid="d19f6c", lash="221d33", size=1.0)
    if r is not None: r = r.item(); K.NAMES[:] = r["names"]; K.J.clear(); K.J.update({k: (p, np.array(a)) for k, (p, a) in r["J"].items()}); info.update(r["info"])
    return d, info
def eyes(info, look=(0, 0), lid=.15, tone="ff7a2b"):
    a, b = hexc(info["iris"][0]), hexc(info["iris"][1]); L = hexc(tone) * .92 if info["lid"] == "tone" else hexc(info["lid"]); W = hexc(info["lash"])
    def f(c, g):
        p = c[:, :2] * 2 - 1; out = np.tile([.96, .95, .92], (len(p), 1)); q = p * [.77, 1] - np.array(look) - [-.10 * g, -.04]; d = np.linalg.norm(q, axis=1); t = np.clip((.45 - q[:, 1]) / .85, 0, 1)[:, None]
        for r, col in ((.50, a * .18), (.455, a * (1 - t) + b * t), (.255, np.array([.02, .012, .02]))): out = np.where((d < r)[:, None], col, out)
        for m, r in (((-.15, .19), .115), ((.14, -.15), .05)): out = np.where((np.linalg.norm(q - m, axis=1) < r)[:, None], 1.0, out)
        k = lid * (1.3 if g < 0 else .5); top = 1 - k * 2 - .05 * p[:, 0] * g; out = np.where((p[:, 1] > top)[:, None], L, out); return np.where((np.abs(p[:, 1] - top) < .075)[:, None], W, out)
    return f
if __name__ == "__main__":
    import look as L
    d, info = rigged(np.load(sys.argv[1], allow_pickle=True)); face = "face" in sys.argv; a = [x for x in sys.argv[4:] if x != "face"]; size = tuple(map(int, a[0].split("x"))) if a else (420, 560); d = L.posed(d, L.POSES["stand"])
    for i, y in enumerate(sys.argv[3].split(",")):
        s = SH.Stage(); SH.studio(s); s.floor((.10, .07, .16)); tone = a[2] if len(a) > 2 else "29c46a"; s.add(d, (0, 0, 0), np.eye(3), info["size"], tone, eyes(info, tone=tone)); y = np.radians(float(y)); k = info["size"]; r, h, l = (2.2, 1.24, 70) if face else (4.6, .84, 66); s.shoot(sys.argv[2].replace(".png", f"_{i}.png"), (np.sin(y) * r * k, (h + .12) * k, np.cos(y) * r * k), (0, h * k, 0), size, l, int(a[1]) if len(a) > 1 else 8)
