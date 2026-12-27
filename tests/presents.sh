#!/bin/bash
# "CR8V GAMES presents" in every game: bash tests/presents.sh [game ...]
root=$(realpath "$(dirname "$0")/.."); work=$(mktemp -d); trap 'rm -rf "$work"' EXIT
same() { sed -n '/^# ---- the same in every game/,$p' "$root/games/$1/presents.gd" | md5sum; }
one() {
	local p="$work/$1"; mkdir -p "$p"; printf 'config_version=5\n[application]\nconfig/name="%s presents"\n[display]\nwindow/size/viewport_width=1280\nwindow/size/viewport_height=800\n[rendering]\nrenderer/rendering_method="gl_compatibility"\n' $1 > "$p/project.godot"
	for f in "$root/games/$1"/*; do ln -s "$f" "$p/"; done; [ -e "$p/Ring.tscn" ] || ln -s "$p"/[A-Z]*.tscn "$p/Ring.tscn"; ln -s "$root/tests/presents.gd" "$p/presents_.gd"
	timeout 60 godot --headless --path "$p" --import >/dev/null 2>&1
	GAME=$1 XDG_DATA_HOME="$p/home" timeout 60 godot --headless --fixed-fps 60 --path "$p" -s presents_.gd > "$p/log" 2>&1
	grep -E "WRONG|PRESENTS|SCRIPT ERROR" -A1 "$p/log" | grep -v "^--" | cut -c1-200 | head -12; grep -q "PRESENTS $1 ALL GOOD" "$p/log" && ! grep -q "SCRIPT ERROR" "$p/log"
}
bad=0; for g in ${*:-clash hoops recoil scraps redline wheelies vigil lantern post runback}; do one $g || { bad=1; echo "NOT GOOD: $g"; }; [ "$(same $g)" = "$(same clash)" ] || { bad=1; echo "NOT GOOD: $g has another core"; }; done; exit $bad
