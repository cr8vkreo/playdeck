#!/bin/bash
# Finished game packages on the engine players have, which is stricter than the
# one games are made with: is every script read, and does the game open?
#   tests/finished_game.sh PACKAGE.deck...
set -u
here=$(cd "$(dirname "$0")" && pwd); work=$(mktemp -d); bad=0
cp -r "$here/player" "$work/player"
(cd "$work/player" && timeout 60 godot --headless --path . --export-release p "$work/play" >/dev/null 2>&1)
for deck in "$@"; do
	n=$(basename "$deck"); mkdir -p "$work/$n"
	XDG_DATA_HOME="$work/$n" timeout 45 "$work/play" --headless -- "$(realpath "$deck")" 3 >"$work/$n/log" 2>&1
	if grep -q "^Game ready" "$work/$n/log" && ! grep -q "SCRIPT ERROR" "$work/$n/log"; then echo "PASS $n: $(grep '^Game ready' "$work/$n/log")"
	else bad=1; echo "FAIL $n"; grep -A1 -E "^Game|SCRIPT ERROR" "$work/$n/log" | head -12; fi
done
exit $bad
