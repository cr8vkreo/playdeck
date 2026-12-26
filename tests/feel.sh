#!/bin/bash
# How many pictures until a press shows, per game: bash tests/feel.sh [game ...]
root=$(realpath "$(dirname "$0")/.."); work=$(mktemp -d); trap 'rm -rf "$work"' EXIT
declare -A who live setup keys calm eye
add() { setup[$1]=$2; who[$1]=$3; live[$1]=$4; keys[$1]=$5; calm[$1]=${6:-200}; eye[$1]=$7; }
add recoil "g.to_line()" "g.man.cam.global_position" game "LS RS A B X Y L1 R1 L2 R2" 200 1
add hoops "[g.to_select(true), g.random_rest()]" "Vector3(g.world.men[g.mine[0]].pos.x, 0.0, g.world.men[g.mine[0]].pos.y)" game "LS RS A X Y B R2"
add clash "g.begin(true)" "" fight "LS A B X Y L1 R1 R2 RS" 300
add vigil "g.start(0)" "g.play.you.position" "game" "LS A B X Y L1 R1 L2 R2" 300
add scraps "g.play_level(0)" "" game "LS A X B R1 R2" 200
add lantern "g.only(3)" "g.play.you.position" "game" "LS A B X Y L1 R1 L2 R2" 500
add post "g.start()" "g.play.hero.feet" game "LS A X B Y R1 R2 L2" 700
add runback "g.arm(0)" "g.job.you.position" "rec" "LS A B X Y L1 R1 R2" 300
bad=0; for g in ${*:-recoil hoops clash vigil scraps lantern post runback}; do
	p="$work/$g"; mkdir -p "$p"; printf 'config_version=5\n[application]\nconfig/name="%s feel"\n[display]\nwindow/size/viewport_width=1280\nwindow/size/viewport_height=800\nwindow/stretch/mode="canvas_items"\n[rendering]\nrenderer/rendering_method="gl_compatibility"\n' "$g" > "$p/project.godot"
	for f in "$root/games/$g"/*; do ln -s "$f" "$p/"; done; [ -e "$p/Ring.tscn" ] || ln -s "$p"/[A-Z]*.tscn "$p/Ring.tscn"; ln -s "$root/tests/feel.gd" "$p/feel_.gd"; for again in 1 2; do timeout 60 godot --headless --path "$p" --import >/dev/null 2>&1 < /dev/null && break; done
	[ -n "${eye[$g]}" ] && export EYE=1 || unset EYE
	[ $g = lantern ] && export ALONE="g.play.clear_()" || unset ALONE
	[ $g = hoops ] && export ONLY=head || unset ONLY
	GAME=$g SETUP=${setup[$g]} WHO=${who[$g]} LIVE=${live[$g]} KEYS=${KEYS:-${keys[$g]}} CALM=${calm[$g]} XDG_DATA_HOME="$p/home" timeout -k 2 70 godot --headless --fixed-fps 60 --path "$p" -s feel_.gd < /dev/null > "$p/log" 2>&1
	grep -q "ALL GOOD" "$p/log" || bad=1; grep -E "FEEL|SCRIPT ERROR" -A1 "$p/log" | grep -v "^--\|leaked" | cut -c1-${WIDE:-300} | head -8
done; exit $bad
