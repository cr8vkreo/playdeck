#!/bin/bash
# The finished launcher, the way players get it: does its home screen come up
# with games on it, and does it read every script it has?
#   tests/finished.sh PROGRAM
#   tests/finished.sh ENGINE PACK     the pack, on the bare engine players have
set -u
exe=$(realpath "$1"); home=$(mktemp -d); log="$home/log"
if [ $# -gt 1 ]; then
	ln -s "$(realpath "$2")" "$home/play.pck"; cp "$exe" "$home/play"; chmod +x "$home/play"; exe="$home/play"
fi
XDG_DATA_HOME="$home" timeout 60 "$exe" --headless -- --check-home >"$log" 2>&1
if grep -q "^Home ready" "$log" && ! grep -qE "SCRIPT ERROR|Failed to load script" "$log"; then
	grep "^Home ready" "$log"; exit 0
fi
echo "The launcher does not open:"; grep -E "^Home|ERROR|at:" "$log" | head -30
exit 1
