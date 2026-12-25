#!/bin/bash
# The d-pad on every page of the launcher, with the games that are out now.
#   tests/rows.sh [feed.json]
set -eu
cd "$(dirname "$0")/.."; tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
feed=${1:-$tmp/feed.json}
[ $# -gt 0 ] || curl -fsS https://raw.githubusercontent.com/cr8vkreo/playdeck/updates/feed.json -o "$feed"
XDG_DATA_HOME="$tmp/data" timeout 90 godot --headless --path app -s "$PWD/tests/rows.gd" -- "$(realpath "$feed")"
