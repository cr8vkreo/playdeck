#!/bin/bash
# Random hands on the controller through every mode of every game: bash tests/mash.sh [game[:mode] ...]   SECS=90 SEED=1
root=$(realpath "$(dirname "$0")/.."); work=$(mktemp -d); trap 'rm -rf "$work"' EXIT
declare -A who live modes setup need
add() { modes[$1]="${modes[$1]:-} $2"; setup[$1:$2]=$3; who[$1:$2]=$4; live[$1:$2]=$5; need[$1:$2]=${6:-0.5}; }
add recoil fight "g.to_fight()" "g.man.position" game
add recoil range "g.to_line()" "g.man.position" game
add recoil tale "g.to_tale()" "g.man.position" game
add recoil night "g.to_night()" "g.man.position" game
add hoops game "[g.to_select(false), g.random_rest()]" "g.world.men[g.mine[0]].pos" game
add hoops practice "[g.to_select(true), g.random_rest()]" "g.world.men[g.mine[0]].pos" game
add clash fight "g.begin(false)" "g.world.fighters[0].pos" fight
add clash lab "g.begin(true)" "g.world.fighters[0].pos" fight
add redline run "g.begin('run')" "g.race.me.total" race 3
add redline race "g.begin('race')" "g.race.me.total" race 3
add redline hunt "g.begin('hunt')" "g.race.me.total" race 3
add redline drift "g.begin('drift')" "g.race.me.total" race 3
add redline tandem "g.begin('tandem')" "g.race.me.total" race 3
add redline roam "g.begin('roam')" "g.race.me.v" race 1
add redline pair "g.pair.set_out()" "g.race.me.total" race 3
add wheelies race "g.start_race()" "g.show_.seen[0].p" race 2
add wheelies trial "g.start_trial()" "g.show_.seen[0].p" race 2
add vigil night "g.start(0)" "g.play.you.position" "game rest"
add scraps level "g.play_level(0)" "g.stage.pals[0].p" game
add scraps board "g.start_party(1)" "" "game board"
add scraps maker "g.open_maker(0)" "" maker
add lantern chapter "g.start(0)" "g.play.you.position" "game scene"
add lantern night "g.only(3)" "g.play.you.position" "game scene"
add post room "g.start()" "g.play.hero.feet" game
add runback job "g.arm(0)" "g.job.you.position" "rec arm count final cut open reel"
one() {
	local g=$1 m=$2 p="$work/$1"; local n="$g:$m"
	GAME=$g PART=$m SETUP=${setup[$n]} WHO=${who[$n]} LIVE=${live[$n]} NEED=${need[$n]} XDG_DATA_HOME="$work/home_$g$m" timeout -k 2 ${MOST:-105} godot --headless --fixed-fps 60 --path "$p" -s mash_.gd < /dev/null > "$work/$n.log" 2>&1
}
all=(); for a in ${*:-recoil hoops clash redline wheelies vigil scraps lantern post runback}; do if [[ $a = *:* ]]; then all+=($a); else for m in ${modes[$a]}; do all+=($a:$m); done; fi; done
for g in $(printf '%s\n' "${all[@]}" | cut -d: -f1 | sort -u); do
	p="$work/$g"; mkdir -p "$p"; printf 'config_version=5\n[application]\nconfig/name="%s mash"\n[display]\nwindow/size/viewport_width=1280\nwindow/size/viewport_height=800\nwindow/stretch/mode="canvas_items"\n[rendering]\nrenderer/rendering_method="gl_compatibility"\n' "$g" > "$p/project.godot"
	for f in "$root/games/$g"/*; do ln -s "$f" "$p/"; done; [ -e "$p/Ring.tscn" ] || ln -s "$p"/[A-Z]*.tscn "$p/Ring.tscn"; ln -s "$root/tests/mash.gd" "$p/mash_.gd"; for again in 1 2; do timeout 60 godot --headless --path "$p" --import >/dev/null 2>&1 < /dev/null && break; done
done
for n in "${all[@]}"; do while [ "$(jobs -rp | wc -l)" -ge 2 ]; do wait -n; done; one ${n%%:*} ${n#*:} & done; wait
bad=0; for n in "${all[@]}"; do l="$work/$n.log"; grep -q "ALL GOOD" "$l" && ! grep -q "SCRIPT ERROR" "$l" || { bad=1; echo "NOT GOOD: $n"; }; grep -E "WRONG|MASH|SCRIPT ERROR" -A1 "$l" | grep -v "^--" | cut -c1-330 | sort | uniq -c | sort -rn | head -${N:-10}; done; exit $bad
