#!/bin/bash
# Redline: nothing stands in anything else, whole races with computer drivers, a clumsy person at the wheel, endless runs, the police, what moves, short cuts, every page, what is kept.
set -u
module=$(realpath "$(dirname "$0")/../games/redline"); work=$(mktemp -d); trap 'rm -rf "$work"' EXIT
printf 'config_version=5\n[application]\nconfig/name="Redline checks"\n[rendering]\nrenderer/rendering_method="gl_compatibility"\n' > "$work/project.godot"
for f in "$module"/*; do ln -s "$f" "$work/$(basename "$f")"; done
godot --headless --path "$work" --import >/dev/null 2>&1 || true
one() {
	if [ "$1" = hands ]; then XDG_DATA_HOME="$work/home_$1" timeout 110 godot --headless --path "$work" --fixed-fps 60 -s check_hands.gd 2>&1 | sed 's/^FAILURES 0$/REDLINE hands ALL GOOD/' > "$work/$1.log"
	elif [[ $1 = solid:* ]]; then PART=${1#solid:} LONG=100 XDG_DATA_HOME="$work/home_$1" timeout 110 godot --headless --path "$work" -s check_solid.gd > "$work/$1.log" 2>&1
	elif [[ $1 = pair:* ]]; then PART=${1#pair:} XDG_DATA_HOME="$work/home_$1" timeout 110 godot --headless --path "$work" -s check_pair.gd 2>&1 | sed "s/^REDLINE /REDLINE pair:/" > "$work/$1.log"
	else PART=$1 XDG_DATA_HOME="$work/home_$1" timeout 200 godot --headless --path "$work" -s check_redline.gd > "$work/$1.log" 2>&1; fi
}
parts=${PARTS:-"hands pages keep garage hits facing again service slag mirror:coast mirror:canyon mirror:neon mirror:hollow mirror:works close street sprint school race:coast race:canyon race:neon race:hollow race:works hand:coast hand:neon run:coast run:canyon run:neon run:hollow run:works law:coast law:canyon law:hollow law:works pair:flow pair:junk pair:couch:coast pair:couch:canyon pair:couch:neon pair:couch:hollow pair:couch:works pair:wire:coast pair:wire:canyon pair:wire:neon pair:wire:hollow pair:wire:works pair:away:coast hunt:coast hunt:neon hunt:hollow hunt:works drama:coast drama:canyon drama:neon drama:hollow drama:works room:coast room:canyon room:neon room:hollow room:works movers:coast movers:canyon movers:neon movers:hollow movers:works cuts:coast cuts:canyon cuts:neon cuts:hollow cuts:works cross roam mountain slide solid:race:coast solid:race:canyon solid:race:neon solid:race:hollow solid:race:works solid:run:coast solid:run:canyon solid:run:neon solid:run:hollow solid:run:works"}
for p in $parts; do while [ "$(jobs -rp | wc -l)" -ge 2 ]; do wait -n; done; one "$p" & done; wait
bad=0; for p in $parts; do grep -E "WRONG|^race |^hand |^run |^law |^hunt |^drama |^movers |^cuts |^cross |^slide|^mountain|^tandem|^solid|^couch|^wire|^  lost|^service|^slag|^mirror|lines* through|^off the|turned round|ERROR|REDLINE" -A2 "$work/$p.log" | grep -v "^--\|still in use\|leaked\|cleanup\|clear (core\|Pages in use\|PagedAlloc" | cut -c1-260 | sort | uniq -c | sort -rn | head -${LINES_:-14}; grep -q "REDLINE $p ALL GOOD" "$work/$p.log" && ! grep -q "SCRIPT ERROR\|SHADER ERROR" "$work/$p.log" || { bad=1; echo "NOT GOOD: $p"; }; done
exit $bad
