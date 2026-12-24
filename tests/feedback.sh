#!/bin/bash
set -e
cd "$(dirname "$0")/.."
export XDG_DATA_HOME="$(mktemp -d)"
timeout 60 godot --headless --path app -s "$(realpath tests/feedback.gd)"
