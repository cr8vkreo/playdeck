#!/bin/bash
# Run the Ringside module's check_*.gd suites in a temporary standalone
# project that links to games/ringside. Usage: bash tests/ringside.sh [suite...]
set -e
module=$(realpath "$(dirname "$0")/../games/ringside")
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
cat >"$work/project.godot" <<'EOF'
config_version=5
[application]
config/name="Ringside checks"
run/main_scene="res://Ring.tscn"
[display]
window/size/viewport_width=1280
window/size/viewport_height=800
window/stretch/mode="canvas_items"
[rendering]
renderer/rendering_method="gl_compatibility"
renderer/rendering_method.mobile="gl_compatibility"
EOF
for f in "$module"/*; do ln -s "$f" "$work/$(basename "$f")"; done
ln -s "$module/../../app/rollback.gd" "$work/rollback.gd"
export XDG_DATA_HOME="$work/data" XDG_CONFIG_HOME="$work/config" XDG_CACHE_HOME="$work/cache"
godot --headless --path "$work" --import >/dev/null 2>&1 || true
suites=("$@")
[ ${#suites[@]} -eq 0 ] && suites=($(cd "$module" && ls check_*.gd | sed 's/\.gd$//'))
status=0
for s in "${suites[@]}"; do
	fast=(); [ "$s" = check_mash ] && fast=(--fixed-fps 60)          # minutes of play, not at the speed of life
	out=$(godot --headless "${fast[@]}" --path "$work" -s "$s.gd" 2>&1) || status=1
	echo "$out" | grep -E "ailures|SCRIPT ERROR|^ERROR" | grep -v "ALSA" | head -12
	echo "$out" | grep -q "ailures: 0" || status=1
done
exit $status
