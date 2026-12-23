#!/bin/bash
# Accounts against a real login server and database on this machine.
# Needs PostgreSQL, root, and SUPABASE_AUTH and POSTGREST (see accounts_server.py).
set -u
cd "$(dirname "$0")/.."; T=$(mktemp -d /var/tmp/accounts.XXXX); chmod 711 "$T"; bad=0; PORT=${PORT:-7500}; APP=${PROJECT:-app}
python3 tests/accounts_server.py "$T/w" $PORT > "$T/log" 2>&1 & server=$!
trap 'kill $server 2>/dev/null; wait $server 2>/dev/null; rm -rf "$T"' EXIT
for i in $(seq 80); do grep -q READY "$T/log" && break; kill -0 $server 2>/dev/null || break; sleep 0.25; done
grep -q READY "$T/log" || { tail -5 "$T/log"; echo "FAILURES 1"; exit 1; }
# What the workflow writes, and what it refuses.
openssl genrsa -out "$T/k.pem" 2048 2>/dev/null; openssl pkey -in "$T/k.pem" -pubout -out "$T/k.pub"; mkdir "$T/out"; echo '{"format":1,"games":["g"]}' > "$T/out/feed.json"
python3 - "$T" <<'P' || bad=1
import base64,io,json,os,sys,contextlib; sys.path.insert(0,'tools/accounts'); import publish as p
T=sys.argv[1]; look=lambda: json.load(open(T+'/out/feed.json')); sys.argv=['publish',T+'/out','--key',T+'/k.pem']; U='https://abcdefghijklmnopqrst.supabase.co'
def go(url,key,why=''):
    os.environ.update(ACCOUNTS_URL=url,ACCOUNTS_KEY=key); s=io.StringIO()
    with contextlib.redirect_stdout(s): p.main(lambda u,k: why)
    return s.getvalue()
go('',''); assert 'accounts' not in look()
jwt=lambda role: 'a.'+base64.urlsafe_b64encode(json.dumps({'role':role}).encode()).decode().rstrip('=')+'.c'
for k in ('sb_secret_abcdefghijklmnop',jwt('service_role'),'','x'): out=go(U,k); assert 'accounts' not in look() and (not k or len(k)<9 or k not in out),k
assert 'accounts' not in look() and go('http://evil.example',"sb_publishable_abcdefghijk") and 'accounts' not in look()
assert 'asleep' in go(U,'sb_publishable_abcdefghijk','asleep') and 'accounts' not in look()
go(U+'/','sb_publishable_abcdefghijk'); d=p.opened(look()['accounts']); assert (d['url'],d['key'])==(U,'sb_publishable_abcdefghijk') and look()['games']==['g']
one=look()['accounts']; go(U,'sb_publishable_abcdefghijk','asleep'); assert look()['accounts']==one; go(U,jwt('anon')); assert look()['accounts']!=one
open(T+'/line','w').write(one); open(T+'/elsewhere','w').write(p.sign({'format':1,'kind':'accounts','url':'https://evil.example','key':'k'},T+'/k.pem')); go('',''); assert 'accounts' not in look()
print('PASS the workflow publishes working accounts and refuses secret keys')
P
python3 tests/accounts_rules.py $PORT > "$T/rules" || bad=1; grep "^F" "$T/rules" || { bad=1; tail -3 "$T/rules"; }
step() { # device step [pick]
  XDG_DATA_HOME="$T/$1" STEP=$2 PICK=${3:-} SERVER=http://127.0.0.1:$PORT LINE=$(cat "$T/line") ELSEWHERE=$(cat "$T/elsewhere") PUB=$(cat "$T/k.pub") timeout 60 godot --headless --path "$APP" -s "$PWD/tests/accounts.gd" 2>&1 | grep -E "^(PASS|FAIL)|: failures|SCRIPT ERROR|   at: .*\.gd"; [ ${PIPESTATUS[0]} = 0 ] || bad=$((bad+1)); }
step units units; step one first; step two second; step one later
cp -r "$T/two" "$T/three"; step two both account; step three both here
step five launcher; step four reset; step one shut_out; step one gone
echo "FAILURES $bad"; exit $((bad>0))
