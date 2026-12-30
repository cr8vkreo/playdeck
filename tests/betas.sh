#!/bin/bash
# Beta builds and developer codes, published from a throwaway repository.
set -u
cd "$(dirname "$0")/.."; ROOT=$PWD; T=$(mktemp -d); export PYTHONDONTWRITEBYTECODE=1; trap 'rm -rf "$T"' EXIT
bad=0; ok() { if eval "$2"; then echo "ok   $1"; else echo "FAIL $1"; bad=$((bad+1)); fi; }
g() { git -c user.name=t -c user.email=t@example.com -c commit.gpgsign=false "$@"; }
openssl genrsa -out "$T/key.pem" 2048 2>/dev/null
mkdir -p "$T/src/games/toy" "$T/out"; cp -r tools "$T/src/"; rm -rf "$T/src/tools/__pycache__"; echo '{"developers": []}' > "$T/src/developers.json"
cat > "$T/src/games/toy/game.json" <<J
{"id":"toy","version":"1.0.0","build":3,"title":"Toy","genre":"g","players":"p","notes":"n","controls":"c"}
J
echo '[gd_scene format=3]' > "$T/src/games/toy/Ring.tscn"; cp -r "$T/src/games/toy" "$T/src/games/other"; sed -i 's/"toy"/"other"/' "$T/src/games/other/game.json"
cd "$T/src"; g init -qb main; g add -A; g commit -qm one; git clone -q --bare . "$T/origin.git"; git remote add origin "$T/origin.git"; git fetch -q
run() { DEVELOPERS="${1:-}" python3 tools/betas.py "$T/out" --key "$T/key.pem"; }
look() { python3 -I - "$T/out/feed.json" "$1" <<'P'
import base64,json,sys
o=lambda l:json.loads(base64.b64decode(l.split('.')[0])); f=json.load(open(sys.argv[1])); b=[o(x) for x in f['beta']]; a=o(f['access'])['people']
print(eval(sys.argv[2]))
P
}
echo '{"format":1,"games":["g"],"launcher":"l"}' > "$T/out/feed.json"
run >/dev/null; ok "nothing to try yet" '[ "$(look "b==[] and a==[] and f[\"games\"]==[\"g\"] and f[\"launcher\"]==\"l\"")" = True ]'
g checkout -qb beta/Mike; echo '; new' >> games/toy/Ring.tscn; g commit -qam two; git push -q origin beta/Mike; g checkout -q main
run "Darius : AAAA-BBBB-CCCC : *
Mike:aaaabbbbdddd:toy, other" >/dev/null
ok "only the changed game becomes a beta" '[ "$(look "[(x[\"id\"],x[\"base\"],x[\"title\"],x[\"beta\"]) for x in b]==[(\"toy__mike\",\"toy\",\"Toy · MIKE\",True)]")" = True ]'
ok "its package is there" 'ls "$T"/out/decks/toy__mike-*.deck >/dev/null'
ok "codes are only published as hashes" '[ "$(look "[x[\"games\"] for x in a]==[[\"*\"],[\"toy\",\"other\"]] and \"AAAA\" not in str(a) and all(len(x[\"hash\"])==64 for x in a)")" = True ]'
one=$(look 'b[0]["build"]'); run "Darius:AAAABBBBCCCC:*
Mike:AAAABBBBDDDD:toy,other" > "$T/log"; ok "running again changes nothing" '[ "$(look "b[0][\"build\"]")" = "$one" ] && [ "$(ls "$T/out/decks" | wc -l)" = 1 ]'
g checkout -q beta/Mike; echo '; newer' >> games/toy/Ring.tscn; g commit -qam three; git push -q origin beta/Mike; g checkout -q main
run "" >/dev/null; ok "a new change gets a higher build" '[ "$(look "b[0][\"build\"]")" -gt "$one" ] && [ "$(ls "$T/out/decks" | wc -l)" = 2 ]'
g checkout -qb beta/pair main; for k in toy other; do echo '; pair' >> games/$k/Ring.tscn; done; g commit -qam pair; git push -q origin beta/pair; g checkout -q main; run "" >/dev/null
pair() { look "[x[\"build\"] for x in b if x[\"id\"]==\"$1__pair\"][0]"; }; toy=$(pair toy); other=$(pair other); sum=$(sha256sum "$T"/out/decks/other__pair-*.deck)
g checkout -q beta/pair; echo '; only this one' >> games/toy/Ring.tscn; GIT_COMMITTER_DATE="@$(($(date +%s) + 7200)) +0000" g commit -qam 'one of two'; git push -q origin beta/pair; g checkout -q main; run "" >/dev/null
ok "a change to one game of a branch updates that game" '[ "$(pair toy)" -gt "$toy" ]'; ok "and leaves its neighbour alone" '[ "$(pair other)" = "$other" ] && [ "$(sha256sum "$T"/out/decks/other__pair-*.deck)" = "$sum" ]'
g checkout -q beta/pair; sed -i 's/"notes":"n"/"notes":"new words"/' games/other/game.json; GIT_COMMITTER_DATE="@$(($(date +%s) + 7300)) +0000" g commit -qam notes; git push -q origin beta/pair; g checkout -q main; run "" >/dev/null
ok "new notes count as a change" '[ "$(pair other)" -gt "$other" ]'; git push -q origin :beta/pair; run "" >/dev/null
echo '; released' >> games/other/Ring.tscn; g commit -qam release; git push -q origin main; git clone -q --depth 1 "file://$T/origin.git" "$T/thin"; cp tools/betas.py "$T/thin/tools/"
(cd "$T/thin" && run "" >/dev/null); ok "a game only main moved on with is no beta" '[ "$(look "[x[\"id\"] for x in b]==[\"toy__mike\"]")" = True ]'
echo not-for-anybody > "$T/private"; ln -s "$T/private" games/toy/leak.txt; g checkout -qb beta/evil; g add -A; g commit -qm link; git push -q origin beta/evil; g checkout -q main; rm -f games/toy/leak.txt
run "" >/dev/null 2>&1; ok "the link itself did reach the test" 'git cat-file -e beta/evil:games/toy/leak.txt'; ok "a link never reads this machine" 'for d in "$T"/out/decks/*evil*.deck; do [ ! -f "$d" ] || ! unzip -p "$d" 2>/dev/null | grep -q not-for-anybody; done'
run "Mike:short:*" > "$T/log" 2>&1; ok "a short code is refused, and not repeated" '[ $? != 0 ] || grep -q "line 1" "$T/log" && ! grep -q short: "$T/log"'
git push -q origin :beta/Mike :beta/evil; run "" >/dev/null; ok "a removed branch takes its beta along" '[ "$(look "b==[]")" = True ] && [ -z "$(ls "$T/out/decks")" ]'
cd "$ROOT"; echo "FAILURES $bad"; exit $((bad>0))
