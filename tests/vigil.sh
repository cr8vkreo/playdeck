#!/bin/bash
# CR8V Vigil: the rules one by one, a whole night from the jetty to the lamp, the three alone, what is kept, the pages.
set -u
module=$(realpath "$(dirname "$0")/../games/vigil"); work=$(mktemp -d); trap 'rm -rf "$work"' EXIT
printf 'config_version=5\n[application]\nconfig/name="Vigil checks"\n[rendering]\nrenderer/rendering_method="gl_compatibility"\n' > "$work/project.godot"
for f in "$module"/*; do ln -s "$f" "$work/$(basename "$f")"; done
godot --headless --path "$work" --import >/dev/null 2>&1 || true
one() { PART=$1 XDG_DATA_HOME="$work/home_$1" timeout ${LIMIT:-170} godot --headless --fixed-fps 60 --path "$work" -s check_vigil.gd > "$work/$1.log" 2>&1; }
solid() { WHAT=$1 LONG=60 XDG_DATA_HOME="$work/home_s$1" timeout 100 godot --headless --fixed-fps 60 --path "$work" -s check_solid.gd > "$work/solid_$1.log" 2>&1; }          # nobody stands in anybody
parts=${PARTS:-"night rules stairs fights keep pages"}; three=${SOLID-"night bellward maren king"}
for p in $parts; do while [ "$(jobs -rp | wc -l)" -ge 2 ]; do wait -n; done; one "$p" & done
for p in $three; do while [ "$(jobs -rp | wc -l)" -ge 2 ]; do wait -n; done; solid "$p" & done; wait
XDG_DATA_HOME="$work/hands" timeout 100 godot --headless --fixed-fps 60 --path "$work" -s check_hands.gd > "$work/hands.log" 2>&1; grep -q "^FAILURES 0" "$work/hands.log" && ! grep -q "SCRIPT ERROR" "$work/hands.log" && echo "hands good" || { grep -E "WRONG|SCRIPT ERROR" -A2 "$work/hands.log"; hands=1; }
bad=${hands:-0}; for p in $three; do grep "VIGIL\|SCRIPT ERROR" "$work/solid_$p.log"; grep -q "ALL GOOD" "$work/solid_$p.log" && ! grep -q "SCRIPT ERROR" "$work/solid_$p.log" || { bad=1; grep "^solid" "$work/solid_$p.log" | cut -c1-160; }; done
for p in $parts; do grep -E "WRONG|^fell |^night|^rules|won .* of|^    |SCRIPT ERROR|VIGIL" -A2 "$work/$p.log" | grep -v "^--" | cut -c1-420 | head -${LINES_:-40}; grep -q "VIGIL $p ALL GOOD" "$work/$p.log" && ! grep -q "SCRIPT ERROR" "$work/$p.log" || { bad=1; echo "NOT GOOD: $p"; tail -3 "$work/$p.log"; }; done
exit $bad
