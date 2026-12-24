#!/bin/bash
# CR8V Hoops: the stick, the shots, the pages, and games played by random keys.
set -u
module=$(realpath "$(dirname "$0")/../games/hoops"); work=$(mktemp -d); trap 'rm -rf "$work"' EXIT
printf 'config_version=5\n[application]\nconfig/name="Hoops checks"\n[rendering]\nrenderer/rendering_method="gl_compatibility"\n' > "$work/project.godot"
for f in "$module"/*; do ln -s "$f" "$work/$(basename "$f")"; done
godot --headless --path "$work" --import >/dev/null 2>&1 || true
one() { PART=$1 XDG_DATA_HOME="$work/$1" timeout 100 godot --headless --fixed-fps 60 --path "$work" -s check_hoops.gd > "$work/$1.log" 2>&1; }
one soak & (one rules; one menus; one solid) & wait
bad=0; for p in rules menus solid soak; do grep -E "WRONG|greens|soak:|SCRIPT ERROR|HOOPS" -A2 "$work/$p.log" | head -20; grep -q "HOOPS $p ALL GOOD" "$work/$p.log" && ! grep -q "SCRIPT ERROR" "$work/$p.log" || bad=1; done
exit $bad
