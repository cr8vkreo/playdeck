#!/bin/bash
# Needs the WebRTC add-on in app/addons.
set -e
cd "$(dirname "$0")/.."
export XDG_DATA_HOME="$(mktemp -d)"
# The time limit also catches a launcher that cannot close after connecting.
timeout 90 godot --headless --path app -s "$(realpath tests/friends.gd)"
