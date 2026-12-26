#!/bin/bash
# CR8V Scraps: every level played through by the computer, the small games, the board, the maker, the pages, the players.
set -u
module=$(realpath "$(dirname "$0")/../games/scraps"); work=$(mktemp -d); trap 'rm -rf "$work"' EXIT
printf 'config_version=5\n[application]\nconfig/name="Scraps checks"\n[rendering]\nrenderer/rendering_method="gl_compatibility"\n' > "$work/project.godot"
for f in "$module"/*; do ln -s "$f" "$work/$(basename "$f")"; done
godot --headless --path "$work" --import >/dev/null 2>&1 || true
one() { local s=check_scraps.gd; [ $1 = solid ] && s=check_solid.gd; PART=$1 XDG_DATA_HOME="$work/home_$1" timeout 110 godot --headless --fixed-fps 60 --path "$work" -s $s > "$work/$1.log" 2>&1; }
parts=${PARTS:-"levels:8 levels:0,1 levels:2,3 levels:4,5 levels:6,7 levels:9 minis:rain+biscuit+hot minis:climb+king+pegs board maker menus keys solid"}
for p in $parts; do while [ "$(jobs -rp | wc -l)" -ge 2 ]; do wait -n; done; one "$p" & done; wait
bad=0; for p in $parts; do grep -E "WRONG|^level |^mini |^board |SCRIPT ERROR|SCRAPS" -A1 "$work/$p.log" | grep -v "^--" | cut -c1-260 | head -${LINES_:-14}; grep -q "SCRAPS $p ALL GOOD" "$work/$p.log" && ! grep -q "SCRIPT ERROR" "$work/$p.log" || { bad=1; echo "NOT GOOD: $p"; }; done
exit $bad
