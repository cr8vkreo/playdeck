#!/bin/bash
set -e
cd "$(dirname "$0")/../app"
tempdir=$(mktemp -d)
export XDG_CONFIG_HOME="$tempdir/config" XDG_CACHE_HOME="$tempdir/cache"
testscript=$(realpath ../tests/check.gd)
fixture=$(realpath ../feed/Corner-0.2.0.deck)
XDG_DATA_HOME="$tempdir/server" godot --headless "$@" -s "$testscript" -- --isolated --host "$tempdir/stop" "$fixture" >"$tempdir/host.log" 2>&1 &
pid=$!
trap 'touch "$tempdir/stop"' EXIT
for t in {1..80}; do grep -q READY "$tempdir/host.log" && break; sleep 0.1; done
cat "$tempdir/host.log"
XDG_DATA_HOME="$tempdir/client" godot --headless "$@" -s "$testscript" --quit-after 1250 -- --isolated --touch "$fixture"
touch "$tempdir/stop"
wait "$pid"
cat "$tempdir/host.log"
