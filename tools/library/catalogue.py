# Reads library/moves and writes library/CATALOGUE.md: every movement with what
# a game needs to know to choose it. Run after compile.py.
import json, glob, os
here = os.path.dirname(os.path.abspath(__file__)) + "/../../library"
WORD = {"move": "Getting about", "style": "Ways to walk", "jump": "Jumps and drops", "climb": "Climbing, vaults, ledges, ladders", "sneak": "Low and quiet", "acro": "Rolls, flips, slides", "box": "Fists", "kick": "Kicks, martial arts, blocks", "pair": "Two people (grabs, throws, greetings)", "blade": "Swords, spears, axes, shields, bows", "souls": "Slow, heavy sword fights (Vigil)", "gun": "Guns", "hurt": "Being hit, falling, getting up", "ball": "Basketball and other sports", "ride": "Horse and motorbike", "life": "Everyday", "dance": "Dancing"}
out = ["# Every movement", "", "Written by `tools/library/catalogue.py`; do not edit by hand. Seconds; `go` is metres forward for one run of it on a body of 1.80 m; for a blow: the frame it lands (30 a second), how far it reaches and at what height.", ""]; many = 0
for fam in WORD:
    p = f"{here}/moves/{fam}.txt"
    if not os.path.exists(p): continue
    c = json.loads(open(p).readline())["clips"]; many += len(c); out += [f"## {WORD[fam]}  (`{fam}`, {len(c)})", "", "| name | what | s | go | starts, ends | blow |", "|---|---|---|---|---|---|"]
    for k, e in c.items():
        hit = f"{e.get('limb', 'hand_r')} at {e['hit']}, {e.get('reach', 0):.2f} m, {e.get('height', 0):.2f} m high" if e.get("hit") else ""; mate = f" with `{e['with']}`" if e.get("with") else ""
        out.append(f"| `{k}` | {' '.join(t for t in e['tags'])}{mate} | {e['sec']:.1f}{' loop' if e.get('loop') else ''} | {e['go'][1]:.1f} | {e['start']}, {e['end']} | {hit} |")
    out.append("")
out.insert(2, f"{many} movements.\n"); open(f"{here}/CATALOGUE.md", "w", newline="\n").write("\n".join(out)); print(many)
