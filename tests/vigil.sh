#!/bin/bash
# CR8V Vigil: the rules one by one, a whole night from the jetty to the lamp, the three alone, what is kept, the pages.
set -u
module=$(realpath "$(dirname "$0")/../games/vigil"); work=$(mktemp -d); trap 'rm -rf "$work"' EXIT
printf 'config_version=5\n[application]\nconfig/name="Vigil checks"\n[rendering]\nrenderer/rendering_method="gl_compatibility"\n' > "$work/project.godot"
for f in "$module"/*; do ln -s "$f" "$work/$(basename "$f")"; done
godot --headless --path "$work" --import >/dev/null 2>&1 || true
one() { PART=$1 XDG_DATA_HOME="$work/home_$1" timeout ${LIMIT:-170} godot --headless --fixed-fps 60 --path "$work" -s check_vigil.gd > "$work/$1.log" 2>&1; }
solid() { WHAT=$1 LONG=60 XDG_DATA_HOME="$work/home_s$1" timeout 100 godot --headless --fixed-fps 60 --path "$work" -s check_solid.gd > "$work/solid_$1.log" 2>&1; }          # nobody stands in anybody
# Somebody with human eyes and hands, and how it answers the thumbs. Numbers, not rules, so only when asked for:
#   HUMAN="bellward maren king" [SKILL=average ARM=sword EASE=1 LEVEL=0 TIMES=16] tests/vigil.sh        FEEL=1 [BOSS=bellward] tests/vigil.sh
if [ -n "${HUMAN:-}${FEEL:-}" ]; then
  for b in ${HUMAN:-}; do for ((f = 0; f < ${TIMES:-16}; f += 8)); do while [ "$(jobs -rp | wc -l)" -ge 4 ]; do wait -n; done
    n=$((${TIMES:-16} - f)); BOSS=$b FROM=$f TIMES=$((n < 8 ? n : 8)) OUT="$work/$b.$f.json" XDG_DATA_HOME="$work/home_$b$f" timeout ${LIMIT:-170} godot --headless --fixed-fps 60 --path "$work" -s check_human.gd > "$work/$b.$f.log" 2>&1 & done; done
  [ -z "${FEEL:-}" ] || for p in press move roll feet eye blows; do while [ "$(jobs -rp | wc -l)" -ge 4 ]; do wait -n; done
    PART=$p XDG_DATA_HOME="$work/home_f$p" timeout ${LIMIT:-170} godot --headless --fixed-fps 60 --path "$work" -s check_feel.gd > "$work/feel_$p.log" 2>&1 & done
  wait; bad=0; ! grep -A2 "SCRIPT ERROR" "$work"/*.log || bad=1
  for b in ${HUMAN:-}; do l=$(ls "$work/$b".*.json 2>/dev/null | paste -sd,); [ -n "$l" ] && MERGE=$l XDG_DATA_HOME="$work/home_m" godot --headless --path "$work" -s check_human.gd 2>&1 | grep "^HUMAN\|^  " | grep -v "^   *at: " || { bad=1; echo "NOTHING CAME OUT: $b"; }; done
  [ -z "${FEEL:-}" ] || for p in press move roll feet eye blows; do grep "^FEEL\|^  " "$work/feel_$p.log" | grep -v "^   *at: " || { bad=1; echo "NOTHING CAME OUT: $p"; }; done
  exit $bad
fi
parts=${PARTS:-"night rules stairs fights keep pages"}; three=${SOLID-"night bellward maren king"}
for p in $parts; do while [ "$(jobs -rp | wc -l)" -ge 2 ]; do wait -n; done; one "$p" & done
for p in $three; do while [ "$(jobs -rp | wc -l)" -ge 2 ]; do wait -n; done; solid "$p" & done; wait
XDG_DATA_HOME="$work/hands" timeout 100 godot --headless --fixed-fps 60 --path "$work" -s check_hands.gd > "$work/hands.log" 2>&1; grep -q "^FAILURES 0" "$work/hands.log" && ! grep -q "SCRIPT ERROR" "$work/hands.log" && echo "hands good" || { grep -E "WRONG|SCRIPT ERROR" -A2 "$work/hands.log"; hands=1; }
bad=${hands:-0}; for p in $three; do grep "VIGIL\|SCRIPT ERROR" "$work/solid_$p.log"; grep -q "ALL GOOD" "$work/solid_$p.log" && ! grep -q "SCRIPT ERROR" "$work/solid_$p.log" || { bad=1; grep "^solid" "$work/solid_$p.log" | cut -c1-160; }; done
for p in $parts; do grep -E "WRONG|^fell |^night|^rules|won .* of|^    |SCRIPT ERROR|VIGIL" -A2 "$work/$p.log" | grep -v "^--" | cut -c1-420 | head -${LINES_:-40}; grep -q "VIGIL $p ALL GOOD" "$work/$p.log" && ! grep -q "SCRIPT ERROR" "$work/$p.log" || { bad=1; echo "NOT GOOD: $p"; tail -3 "$work/$p.log"; }; done
exit $bad
