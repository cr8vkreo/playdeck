#!/bin/bash
# CR8V Wheelies: a whole cup, two to four on one screen, the clock with its ghost, every item, the pages.
set -u
module=$(realpath "$(dirname "$0")/../games/wheelies"); work=$(mktemp -d); trap 'rm -rf "$work"' EXIT
printf 'config_version=5\n[application]\nconfig/name="Wheelies checks"\n[rendering]\nrenderer/rendering_method="gl_compatibility"\n' > "$work/project.godot"
for f in "$module"/*; do ln -s "$f" "$work/$(basename "$f")"; done
godot --headless --path "$work" --import >/dev/null 2>&1 || true
one() { PART=$1 XDG_DATA_HOME="$work/home_$1" timeout 110 godot --headless --fixed-fps 60 --path "$work" -s check_wheelies.gd > "$work/$1.log" 2>&1; }
parts=${PARTS:-"cup shared trial rules pages"}
for p in $parts; do while [ "$(jobs -rp | wc -l)" -ge 2 ]; do wait -n; done; one "$p" & done; wait
bad=0; for p in $parts; do grep -E "WRONG|^race |^trial |SCRIPT ERROR|WHEELIES" -A2 "$work/$p.log" | grep -v "^--" | cut -c1-260 | head -${LINES_:-24}; grep -q "WHEELIES $p ALL GOOD" "$work/$p.log" && ! grep -q "SCRIPT ERROR" "$work/$p.log" || { bad=1; echo "NOT GOOD: $p"; tail -3 "$work/$p.log"; }; done
exit $bad
