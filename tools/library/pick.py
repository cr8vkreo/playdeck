# What a game takes along: pick.py FROM OUT.txt NAME... (a name may end in *; tag:sword takes a whole tag)
# Also: pick.py FROM --find word word...   lists what there is, best match first.
import sys, os, glob, json, fnmatch, compile as C
src, out, want = sys.argv[1], sys.argv[2], sys.argv[3:]; have = {}
for f in sorted(glob.glob(src + "/*.txt")): have.update(C.load(f)) if out != "--find" else have.update({k: (v,) for k, v in json.loads(open(f).readline())["clips"].items()})
if out == "--find":
    s = sorted(((sum(w in e[0]["tags"] or w in k for w in want), k) for k, e in have.items()), key=lambda x: (-x[0], x[1]))
    for n, k in s:
        if n == s[0][0]: e = have[k][0]; print(f"{k:22} {e['sec']:5.2f}s {'loop' if e['loop'] else '    '} {e['start']}>{e['end']:6} {' '.join(e['tags'])}" + (f"  hit {e['hit']}" if "hit" in e else "") + (f"  {e['speed']} m/s" if e.get("speed") else ""))
    sys.exit()
rows = []
for w in want:
    got = [k for k, v in have.items() if (w[4:] in v[0]["tags"] if w.startswith("tag:") else fnmatch.fnmatch(k, w))]
    if not got: sys.exit(f"no such movement: {w}")
    for k in got:
        if k not in [r[0] for r in rows]: e = {a: b for a, b in have[k][0].items() if a not in ("at", "feet", "src", "from", "bad", "slide", "seam")}; rows.append((k, "", e, have[k][1], have[k][2]))
d, n = os.path.split(os.path.abspath(out)); C.write(d, n[:-4], rows); print(len(rows), "clips", sum(r[2]["n"] for r in rows), "frames", os.path.getsize(out) // 1024, "KB")
