#!/bin/bash
# Lantern Row: what every movement and blow does, then whole chapters fought by a robot (nobody stands in anybody, nobody is stuck), the long night, the story to its end.
set -u
module=$(realpath "$(dirname "$0")/../games/lantern"); work=$(mktemp -d); trap 'rm -rf "$work"' EXIT
printf 'config_version=5\n[application]\nconfig/name="Lantern checks"\n[rendering]\nrenderer/rendering_method="gl_compatibility"\n' > "$work/project.godot"
for f in "$module"/*; do ln -s "$f" "$work/$(basename "$f")"; done
godot --headless --path "$work" --import >/dev/null 2>&1 || true
one() {          # hands | CH:SEED[:EASE[:ALL]]
	if [ "$1" = hands ]; then XDG_DATA_HOME="$work/h" timeout 100 godot --headless --fixed-fps 60 --path "$work" -s check_hands.gd > "$work/$1.log" 2>&1; return; fi
	IFS=: read -r c s e a <<< "$1"; env CH=$c SEED=$s EASE=${e:-1} ${a:+ALL=$a} SECS=${SECS:-420} XDG_DATA_HOME="$work/h$1" timeout ${LIMIT:-160} godot --headless --fixed-fps 60 --path "$work" -s check_night.gd > "$work/$1.log" 2>&1; }
parts=${PARTS:-"hands 0:1 1:2 2:3 3:4 0:5:0:1"}
for p in $parts; do while [ "$(jobs -rp | wc -l)" -ge 2 ]; do wait -n; done; one "$p" & done; wait
bad=0; for p in $parts; do
	if [ "$p" = hands ]; then ok="^FAILURES 0"; else ok="^NIGHT ALL GOOD"; fi
	if grep -q "$ok" "$work/$p.log" && ! grep -q "SCRIPT ERROR" "$work/$p.log"; then echo "good: $p"; else bad=1; echo "NOT GOOD: $p"; grep -E "WRONG|SCRIPT ERROR|closest|ends" -A2 "$work/$p.log" | cut -c1-220 | head -12; tail -4 "$work/$p.log" | cut -c1-220; fi
done; exit $bad
