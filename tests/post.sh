#!/bin/bash
# Off the Block: the controller, every move by itself with hands and feet measured, every note and record had by a robot, and a rough player who presses everything (never inside a thing, never stuck).
set -u
module=$(realpath "$(dirname "$0")/../games/post"); work=$(mktemp -d); trap 'rm -rf "$work"' EXIT
printf 'config_version=5\n[application]\nconfig/name="Off the Block checks"\n[rendering]\nrenderer/rendering_method="gl_compatibility"\n' > "$work/project.godot"
for f in "$module"/*; do ln -s "$f" "$work/$(basename "$f")"; done
godot --headless --path "$work" --import >/dev/null 2>&1 || true
one() { IFS=: read -r n s <<< "$1"; SEED=${s:-1} MINUTES=${MINUTES:-4} XDG_DATA_HOME="$work/h$1" timeout ${LIMIT:-100} godot --headless --fixed-fps 60 --path "$work" -s "check_$n.gd" > "$work/$1.log" 2>&1; }
parts=${PARTS:-"hands moves notes records rough:1 rough:2 rough:3 rough:4"}
for p in $parts; do while [ "$(jobs -rp | wc -l)" -ge 2 ]; do wait -n; done; one "$p" & done; wait
bad=0; for p in $parts; do
	if grep -q "^FAILURES 0" "$work/$p.log" && ! grep -q "SCRIPT ERROR" "$work/$p.log"; then echo "good: $p"; else bad=1; echo "NOT GOOD: $p"; grep -E "WRONG|BAD|SCRIPT ERROR|stuck" -A2 "$work/$p.log" | cut -c1-260 | head -12; tail -3 "$work/$p.log" | cut -c1-220; fi
done; exit $bad
