#!/bin/bash
# CR8V Recoil: every weapon, the body, the course and the pages.
set -u
module=$(realpath "$(dirname "$0")/../games/recoil"); work=$(mktemp -d); trap 'rm -rf "$work"' EXIT
printf 'config_version=5\n[application]\nconfig/name="Recoil checks"\n[rendering]\nrenderer/rendering_method="gl_compatibility"\n' > "$work/project.godot"
for f in "$module"/*; do ln -s "$f" "$work/$(basename "$f")"; done
godot --headless --path "$work" --import >/dev/null 2>&1 || true
run() { local log=$1; shift; "$@" > "$log" 2>&1 & local p=$!; while kill -0 $p 2>/dev/null; do sleep 0.4; if grep -q "SCRIPT ERROR" "$log"; then sleep 0.5; kill $p 2>/dev/null; break; fi; done; wait $p 2>/dev/null; }          # a script that broke does not get to wait for its time to run out
one() { run "$work/$1.log" env PART=$1 XDG_DATA_HOME="$work/home_$1" timeout 100 godot --headless --fixed-fps 60 --path "$work" -s check_recoil.gd; }
wrists() { run "$work/wrists.log" env XDG_DATA_HOME="$work/home_wrists" timeout 100 godot --headless --path "$work" -s check_wrists.gd; }          # how far every wrist is bent in every move
tale() { run "$work/tale$1.log" env PART=tale$1 BEATS=$2 XDG_DATA_HOME="$work/home_tale$1" timeout 108 godot --headless --fixed-fps 60 --path "$work" -s check_tale.gd; }          # the first night, played from end to end
solid() { run "$work/solid.log" env SECS=45 XDG_DATA_HOME="$work/home_solid" timeout 108 godot --headless --fixed-fps 60 --path "$work" -s check_solid.gd; }          # nobody in anybody, nothing through a wall
night() { run "$work/$1.log" env PART=$1 SECS=55 TO=3 XDG_DATA_HOME="$work/home_$1" timeout 105 godot --headless --fixed-fps 60 --path "$work" -s check_night.gd; }          # the pier: every way in, everything that can be bought, and somebody who plays it
(one hands; wrists; solid; tale 1 0,1,2; night ways) & (one body; one course; one menus; one keys; one knife; tale 2 3,4; tale 3 5,6; night things; night pilot) & wait
bad=0; for p in hands body course menus keys knife wrists solid tale1 tale2 tale3 ways things pilot; do grep -E "WRONG|ready again|course in|SCRIPT ERROR|RECOIL" -A2 "$work/$p.log" | head -20; grep -q "RECOIL $p ALL GOOD" "$work/$p.log" && ! grep -q "SCRIPT ERROR" "$work/$p.log" || bad=1; done
exit $bad
