#!/usr/bin/env bash
# One character with every movement in full, fingers too:
#   tools/library/native.sh OUT.glb CHARACTER.(glb|fbx) FOLDER-OR-FILE ... [-- settings.json]
# Takes Mixamo's .fbx (with or without skin), any .glb and most other rigs.
# See library/GUIDE.md, "Full skeletons".
set -e
here="$(cd "$(dirname "$0")/../.." && pwd)"
abs() { case "$1" in /*|[A-Za-z]:*|--) echo "$1";; *) echo "$PWD/$1";; esac; }
args=(); for a in "$@"; do args+=("$(abs "$a")"); done
exec "${GODOT:-godot}" --headless --path "$here/library" -s make/native.gd -- "${args[@]}"
