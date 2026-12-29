# Adds clips to a file of movements a game already has, without touching one byte of the
# old ones: add.py FROM GAME/moves.txt NAME...   (a name may end in *; one that is there is replaced)
# compile.py and pick.py write a whole file anew and need every source for it; this does not.
import sys, os, glob, json, base64, zlib, fnmatch, numpy as np, compile as C
def raw(path): a, b = open(path).read().split("\n")[:2]; h = json.loads(a); return h, np.frombuffer(zlib.decompress(base64.b64decode(b)), "<i2").reshape(-1, h["width"])
def add(src, out, want):
    old, d = raw(out); rows = {}; at = 0; clips = {}; data = []; new = []
    for f in sorted(glob.glob(src + "/*.txt")):
        h, r = raw(f)
        for k, e in h["clips"].items():
            if any(fnmatch.fnmatch(k, w) for w in want): rows[k] = ({a: b for a, b in e.items() if a not in ("src", "from", "bad", "slide", "seam")}, r[e["at"]:e["at"] + e["n"]])
    for w in want:
        if not any(fnmatch.fnmatch(k, w) for k in rows): raise SystemExit(f"no such movement: {w}")
    for k, e in old["clips"].items():
        if k not in rows: clips[k] = {**e, "at": at}; data.append(d[e["at"]:e["at"] + e["n"]]); at += e["n"]
    for k, (e, r) in rows.items(): clips[k] = {**e, "at": at}; data.append(r); at += e["n"]; new.append(k)
    old["clips"] = clips; t = json.dumps(old, separators=(",", ":")) + "\n" + base64.b64encode(zlib.compress(np.concatenate(data).tobytes(), 9)).decode() + "\n"
    open(out, "w", newline="\n").write(t); return new, len(clips)
if __name__ == "__main__": new, n = add(sys.argv[1], sys.argv[2], sys.argv[3:]); print(len(new), "added or replaced,", n, "clips", os.path.getsize(sys.argv[2]) // 1024, "KB")
