#!/bin/bash
# Clash: the rules, the eight fighters, the choosing, and everything with a controller only.
set -u
module=$(realpath "$(dirname "$0")/../games/clash"); work=$(mktemp -d); trap 'rm -rf "$work"' EXIT
printf 'config_version=5\n[application]\nconfig/name="Clash checks"\n[display]\nwindow/size/viewport_width=1280\nwindow/size/viewport_height=800\n[rendering]\nrenderer/rendering_method="gl_compatibility"\n' > "$work/project.godot"
for f in "$module"/*; do ln -s "$f" "$work/$(basename "$f")"; done
godot --headless --path "$work" --import >/dev/null 2>&1 || true
one() { XDG_DATA_HOME="$work/home_$1" timeout ${LIMIT:-170} godot --headless --fixed-fps 60 --path "$work" -s "check_$1.gd" > "$work/$1.log" 2>&1; echo "code $?" >> "$work/$1.log"; }
parts=${PARTS:-"clash eight select hands solid"}
for p in $parts; do while [ "$(jobs -rp | wc -l)" -ge 2 ]; do wait -n; done; one "$p" & done; wait
bad=0; for p in $parts; do if grep -qE "^(FAIL |WRONG)|SCRIPT ERROR|^code [1-9]" "$work/$p.log" || ! grep -qE "PASS|^ok" "$work/$p.log"; then bad=1; echo "NOT GOOD: $p"; grep -E "^(FAIL |WRONG)|SCRIPT ERROR|^code" -A2 "$work/$p.log" | head -20; else echo "$p good, $(grep -cE '^(PASS|ok)' "$work/$p.log") checks"; fi; done
exit $bad
