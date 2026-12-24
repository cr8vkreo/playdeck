#!/bin/bash
# CR8V Redline: whole races with computer drivers, a clumsy person at the wheel, the police, every page, what is kept.
set -u
module=$(realpath "$(dirname "$0")/../games/redline"); work=$(mktemp -d); trap 'rm -rf "$work"' EXIT
printf 'config_version=5\n[application]\nconfig/name="Redline checks"\n[rendering]\nrenderer/rendering_method="gl_compatibility"\n' > "$work/project.godot"
for f in "$module"/*; do ln -s "$f" "$work/$(basename "$f")"; done
godot --headless --path "$work" --import >/dev/null 2>&1 || true
one() { PART=$1 XDG_DATA_HOME="$work/home_$1" timeout 110 godot --headless --path "$work" -s check_redline.gd > "$work/$1.log" 2>&1; }
parts=${PARTS:-"pages race:coast race:canyon race:neon hand:coast hand:neon chase keep"}
for p in $parts; do while [ "$(jobs -rp | wc -l)" -ge 2 ]; do wait -n; done; one "$p" & done; wait
bad=0; for p in $parts; do grep -E "WRONG|^race |^hand |^chase |ERROR|REDLINE" -A2 "$work/$p.log" | grep -v "^--\|still in use\|leaked\|cleanup\|clear (core\|Pages in use\|PagedAlloc" | cut -c1-260 | sort | uniq -c | sort -rn | head -${LINES_:-14}; grep -q "REDLINE $p ALL GOOD" "$work/$p.log" && ! grep -q "SCRIPT ERROR\|SHADER ERROR" "$work/$p.log" || { bad=1; echo "NOT GOOD: $p"; }; done
exit $bad
