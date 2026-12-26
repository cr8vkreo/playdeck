#!/bin/bash
# Right goes right, down goes down, and the pause menu has a feedback button: bash tests/ways.sh [game ...]
root=$(realpath "$(dirname "$0")/.."); work=$(mktemp -d); trap 'rm -rf "$work"' EXIT
declare -A pages setup
pages[recoil]="main set training guns settings guide leave *pause *settings"; setup[recoil]="g.to_fight()"
setup[hoops]="[g.to_select(false), g.random_rest()]"; pages[hoops]="main play practice settings guide leave *pause *settings over"
setup[clash]="g.begin(true)"; pages[clash]="main options guide *pause *lab"
setup[redline]="g.begin('race')"; pages[redline]="main police net pair stranger drives slide locals tracks school levels garage cars parts colours rivals beats options guide leave *pause"
setup[wheelies]="g.start_race()"; pages[wheelies]="main tracks pace options guide leave *pause"
setup[vigil]="g.start(0)"; pages[vigil]="main ease fights options keys leave *pause"
setup[scraps]="g.play_level(0)"; pages[scraps]="main worlds minis rounds mine options leave *pause"
setup[lantern]="g.only(3)"; pages[lantern]="main ease chapters keys options leave over *pause *lost *result"
setup[post]="g.start()"; pages[post]="main options keys leave *pause *done"
setup[runback]="g.arm(0)"; pages[runback]="main options leave *pause *over"
one() {
	local p="$work/$1"; mkdir -p "$p"; printf 'config_version=5\n[application]\nconfig/name="%s ways"\n[display]\nwindow/size/viewport_width=1280\nwindow/size/viewport_height=800\nwindow/stretch/mode="canvas_items"\n[rendering]\nrenderer/rendering_method="gl_compatibility"\n' "$1" > "$p/project.godot"
	for f in "$root/games/$1"/*; do ln -s "$f" "$p/"; done; [ -e "$p/Ring.tscn" ] || ln -s "$p"/[A-Z]*.tscn "$p/Ring.tscn"; ln -s "$root/tests/ways.gd" "$p/ways_.gd"
	timeout 60 godot --headless --path "$p" --import >/dev/null 2>&1
	GAME=$1 PAGES=${PAGES:-${pages[$1]}} SETUP=${setup[$1]} XDG_DATA_HOME="$p/home" timeout 80 godot --headless --fixed-fps 60 --path "$p" -s ways_.gd > "$p/log" 2>&1
	grep -E "WRONG|WAYS|ERROR|^ {7}" -A1 "$p/log" | grep -v "^--" | cut -c1-200 | head -${N:-24}; grep -q "WAYS $1 ALL GOOD" "$p/log"
}
bad=0; for g in ${*:-recoil hoops clash redline wheelies vigil scraps lantern post runback}; do one $g || { bad=1; echo "NOT GOOD: $g"; }; done; exit $bad
