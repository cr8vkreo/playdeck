#!/bin/bash
# Finished game packages on the engine players have, which is stricter than the
# one games are made with: is every script read, does the game open, and is
# every file it asks for really in the package? Drawn, not only thought:
# a missing mesh does no harm until somebody tries to show it.
# TOUR holds what to do in the game after that, one call a line, for example g.begin('roam'):
# a page or a mode nobody opened here is one that first breaks for a player.
#   [TOUR=...] tests/finished_game.sh PACKAGE.deck...
set -u
here=$(cd "$(dirname "$0")" && pwd); work=$(mktemp -d); bad=0
cp -r "$here/player" "$work/player"
(cd "$work/player" && timeout 60 godot --headless --path . --export-release p "$work/play" >/dev/null 2>&1)
look=(--headless); command -v xvfb-run >/dev/null && look=(--rendering-driver opengl3 --audio-driver Dummy --resolution 320x200)
tour=(); [ -n "${TOUR:-}" ] && mapfile -t tour <<<"$TOUR"
for deck in "$@"; do
	n=$(basename "$deck"); mkdir -p "$work/$n"
	run=("$work/play" "${look[@]}" -- "$(realpath "$deck")" 6 "${tour[@]}")
	[ "${look[0]}" = --headless ] || run=(xvfb-run -a "${run[@]}")
	XDG_DATA_HOME="$work/$n" timeout ${LIMIT:-60} "${run[@]}" >"$work/$n/log" 2>&1; code=$?
	wrong=$(grep -A1 -E "^Game broken|SCRIPT ERROR|^ERROR|Segmentation" "$work/$n/log" | grep -v -E "still in use at exit|leaked at exit|^--" | grep -A1 -E "^Game|ERROR|Segm")
	if grep -q "^Game ready" "$work/$n/log" && [ -z "$wrong" ] && [ $code = 0 ]; then echo "PASS $n: $(grep '^Game ready' "$work/$n/log")"
	else bad=1; echo "FAIL $n (left with $code)"; echo "$wrong" | head -12; fi
done
exit $bad
