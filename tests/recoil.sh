#!/bin/bash
# CR8V Recoil: every weapon, the body, the course and the pages.
set -u
module=$(realpath "$(dirname "$0")/../games/recoil"); work=$(mktemp -d); trap 'rm -rf "$work"' EXIT
printf 'config_version=5\n[application]\nconfig/name="Recoil checks"\n[rendering]\nrenderer/rendering_method="gl_compatibility"\n' > "$work/project.godot"
for f in "$module"/*; do ln -s "$f" "$work/$(basename "$f")"; done
godot --headless --path "$work" --import >/dev/null 2>&1 || true
one() { PART=$1 XDG_DATA_HOME="$work/home_$1" timeout 100 godot --headless --fixed-fps 60 --path "$work" -s check_recoil.gd > "$work/$1.log" 2>&1; }
wrists() { XDG_DATA_HOME="$work/home_wrists" timeout 100 godot --headless --path "$work" -s check_wrists.gd > "$work/wrists.log" 2>&1; }          # how far every wrist is bent in every move
solid() { SECS=45 XDG_DATA_HOME="$work/home_solid" timeout 108 godot --headless --fixed-fps 60 --path "$work" -s check_solid.gd > "$work/solid.log" 2>&1; }          # nobody in anybody, nothing through a wall
(one hands; wrists; solid) & (one body; one course; one menus; one keys) & wait
bad=0; for p in hands body course menus keys wrists solid; do grep -E "WRONG|ready again|course in|SCRIPT ERROR|RECOIL" -A2 "$work/$p.log" | head -20; grep -q "RECOIL $p ALL GOOD" "$work/$p.log" && ! grep -q "SCRIPT ERROR" "$work/$p.log" || bad=1; done
exit $bad
