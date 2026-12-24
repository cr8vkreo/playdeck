#!/bin/bash
# Trophies of the beta games: every one can be won, they reach CR8V Station, and they are kept.
set -u
here=$(realpath "$(dirname "$0")"); bad=0; work=$(mktemp -d); trap 'rm -rf "$work"' EXIT
one() {
	d="$work/$1"; mkdir "$d"
	printf 'config_version=5\n[application]\nconfig/name="Trophies"\n[rendering]\nrenderer/rendering_method="gl_compatibility"\n' > "$d/project.godot"
	for f in "$here/../games/$1"/*; do ln -s "$(realpath "$f")" "$d/$(basename "$f")"; done; ln -s "$here/cups.gd" "$d/check_cups.gd"
	godot --headless --path "$d" --import >/dev/null 2>&1 || true
	GAME=$1 XDG_DATA_HOME="$d/home" timeout 60 godot --headless --path "$d" -s check_cups.gd > "$d/log" 2>&1
}
for g in ${GAMES:-clash hoops recoil scraps redline wheelies vigil}; do while [ "$(jobs -rp | wc -l)" -ge 2 ]; do wait -n; done; one "$g" & done; wait
for g in ${GAMES:-clash hoops recoil scraps redline wheelies vigil}; do
	grep -E "WRONG|SCRIPT ERROR" -A2 "$work/$g/log" | head -12
	if grep -q "CUPS $g GOOD" "$work/$g/log" && ! grep -q "SCRIPT ERROR" "$work/$g/log"; then echo "$g good"; else echo "NOT GOOD: $g"; tail -3 "$work/$g/log"; bad=1; fi
done
exit $bad
