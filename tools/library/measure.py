# Measures blows in the finished data, not in what was written down for them: measure.py GAME/moves.txt OUT.md
# The point of the weapon is followed through the world, the way of the body included.
import sys, numpy as np, compile as C, skeleton as K
from skeleton import I
def tip(e, P, far):
    J = P.joints(); h = P.q("hand_r"); return J[:, I["hand_r"]] + h.apply([-.085, -.022, 0]) + h.apply([0, 0, 1.0]) * far
def look(name, e, P):
    far = 1.08 if name.startswith("bw") else .85; n = len(P); f = lambda k: round(k / 30, 2); X = tip(e, P, far) - P.hip * [1, 0, 1] * K.LEG; v = np.linalg.norm(np.gradient(X, axis=0), axis=1) * 30; out = {"v": v}; cuts = e.get("cuts") or ([e["live"]] if "live" in e else [])
    out["cuts"] = [(f(a), f(b)) for a, b in cuts]; out["ahead"] = [f(a + int(np.argmax(X[a:b + 1, 2]))) for a, b in cuts]; out["top"] = [round(float(v[a:b + 1].max()), 1) for a, b in cuts]
    if cuts:
        a = cuts[0][0]; k = np.arange(max(1, a)); slow = [i for i in k if v[i] < max(1.3, .16 * out["top"][0]) and X[i:a + 1].std() > 0 and np.linalg.norm(X[i] - X[max(0, a - 1)]) < .9 and i > 2]; out["ready"] = f(slow[0]) if slow else f(max(0, a - int(np.argmin(v[a::-1][:12]))))
        b = cuts[-1][1]; z = b
        while z < n - 1 and v[z] > .14 * out["top"][-1]: z += 1
        out["held"] = f(z); w = z + 2
        while w < n - 1 and np.linalg.norm(X[w] - X[z]) < .30: w += 1
        out["back"] = f(w)
    r = P.hip * K.LEG; out["go"] = [round(float((r[-1] - r[0])[i]), 2) for i in (0, 2)]; out["at"] = lambda t: round(float(r[min(n - 1, int(round(t * 30))), 2] - r[0, 2]), 2); return out
def main(path, md):
    import importlib; have = C.load(path); T = {m["name"]: m for m in C.table(__file__.replace("measure.py", "moves.txt")) if m["family"] == "souls"}; txt = open(md, encoding="utf8").read() if __import__("os").path.exists(md) else ""
    for w, size in (("ds_", 1.0), ("bw_", 1.55)):
        rows = ["| clip | length | wind-up ready | cut from-to | straight ahead at | end pose reached | way back starts | travel | travel at the end of the cut | point at most | other marks |", "|---|---|---|---|---|---|---|---|---|---|---|"]
        for k, (e, P, _) in have.items():
            if not k.startswith(w): continue
            m = look(k, e, P); mod, fn = T[k]["src"][2:].split("."); A = getattr(importlib.import_module(mod), fn)(); q = {a: b for a, b in getattr(A, "marks", {}).items() if a not in ("ready", "out")}; g = [x * size for x in m["go"]]; far = " ".join(s for s in (f"{g[1]:+.2f} ahead" if abs(g[1]) > .04 else "", f"{g[0]:+.2f} to his left" if abs(g[0]) > .06 else "") if s) or "0"
            if e["loop"]: far = f"{far}, {e['speed'] * size:.2f} m/s" if e["speed"] > .05 else "0"
            rows.append(f"| `{k}` | {e['sec']:.2f}{' loop' if e['loop'] else ''} | {m.get('ready', '')} | {', '.join('%.2f-%.2f' % c for c in m['cuts'])} | {', '.join('%.2f' % x for x in m.get('ahead', []))} | {m.get('held', '')} | {m.get('back', '')} | {far} | {', '.join('%.2f' % (m['at'](b) * size) for _, b in m['cuts'])} | {', '.join('%.0f m/s' % (t * size) for t in m['top'])} | {', '.join('%s %.2f' % (a, b) for a, b in q.items())} |")
        a, b = f"<!-- {w} -->", f"<!-- /{w} -->"
        if a in txt: txt = txt[:txt.index(a)] + a + "\n" + "\n".join(rows) + "\n" + txt[txt.index(b):]
        else: txt += a + "\n" + "\n".join(rows) + "\n" + b + "\n"
    open(md, "w", newline="\n", encoding="utf8").write(txt)
if __name__ == "__main__": main(sys.argv[1], sys.argv[2])
