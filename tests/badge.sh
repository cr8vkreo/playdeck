#!/bin/bash
# The picture of the program outside its own window, see app/badge.gd.
set -eu
cd "$(dirname "$0")/.."; work=$(mktemp -d); cp -a app "$work/app"; test=$(realpath tests/badge.gd)
export XDG_DATA_HOME="$work/data"
for again in 1 2; do timeout 100 godot --headless --path "$work/app" --import >/dev/null 2>&1 </dev/null && break; done
timeout 60 godot --headless --path "$work/app" -s "$test" </dev/null
