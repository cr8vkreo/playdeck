#!/usr/bin/env bash
# Packs the games built into the launcher (app/*.deck) and the Corner update
# fixture (feed/Corner-0.2.0.deck) with a publisher key.
# Usage: tools/sign_bundled.sh KEY.pem [APP_DIR] [FEED_DIR]
# The publish workflow runs this with the PLAYDECK_KEY secret before it
# exports the launcher; tests run it with a throwaway key on a copy of app/.
set -euo pipefail
cd "$(dirname "$0")/.."
key=$1
app=${2:-app}
feed=${3:-feed}
python3 tools/pack.py games/ringside "$app/ringside.deck" --key "$key" >/dev/null
python3 tools/pack.py games/ringside_i "$app/ringside_i.deck" --key "$key" >/dev/null
python3 tools/pack.py games/corner "$app/corner.deck" --key "$key" >/dev/null
python3 tools/pack.py games/corner_plus "$feed/Corner-0.2.0.deck" --key "$key" >/dev/null
