#!/bin/bash
# Run It Back: everything with a controller and on the keys, whole jobs played by a robot (three takes; three gold records), getting caught, and that nobody ends up inside a wall or herself.
set -u
module=$(realpath "$(dirname "$0")/../games/runback"); work=$(mktemp -d); trap 'rm -rf "$work"' EXIT
printf 'config_version=5\n[application]\nconfig/name="Run It Back checks"\n[rendering]\nrenderer/rendering_method="gl_compatibility"\n' > "$work/project.godot"
for f in "$module"/*; do ln -s "$f" "$work/$(basename "$f")"; done
godot --headless --path "$work" --import >/dev/null 2>&1 || true
one() { s=check_job.gd; [ "$1" = hands ] && s=check_hands.gd; PART=$1 XDG_DATA_HOME="$work/h$1" timeout ${LIMIT:-100} godot --headless --fixed-fps 60 --path "$work" -s $s > "$work/$1.log" 2>&1; }
parts=${PARTS:-"hands three caught perfect solid"}
for p in $parts; do while [ "$(jobs -rp | wc -l)" -ge 2 ]; do wait -n; done; one "$p" & done; wait
bad=0; for p in $parts; do
	if grep -q "^FAILURES 0" "$work/$p.log" && ! grep -q "SCRIPT ERROR" "$work/$p.log"; then echo "good: $p"; else bad=1; echo "NOT GOOD: $p"; grep -E "WRONG|SCRIPT ERROR" -A2 "$work/$p.log" | cut -c1-220 | head -12; tail -3 "$work/$p.log" | cut -c1-220; fi
done; exit $bad
