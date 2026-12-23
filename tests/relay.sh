#!/bin/bash
# The relay that hides IP addresses. PROJECT is a launcher with the WebRTC add-on.
set -u
cd "$(dirname "$0")/.."; T=$(mktemp -d); bad=0
command -v turnserver >/dev/null || { echo "Install coturn first."; exit 1; }
turnserver -n -L 127.0.0.1 -p 34780 -a -u u:p -r test --allow-loopback-peers --cli-password=none --no-cli --no-tls --no-dtls --min-port 41000 --max-port 41999 --log-file "$T/turn.log" --pidfile "$T/pid" --userdb "$T/db" >/dev/null 2>&1 & turn=$!
trap 'kill $turn 2>/dev/null; rm -rf "$T"' EXIT; sleep 1
# What the workflow writes.
openssl genrsa -out "$T/k.pem" 2048 2>/dev/null; mkdir "$T/out"; echo '{"format":1,"games":[]}' > "$T/out/feed.json"
TURN_KEY_ID=id TURN_KEY_API_TOKEN=secret-token python3 - "$T" <<'P' || bad=1
import json,sys,urllib.error; sys.path.insert(0,'tools'); import relay
T=sys.argv[1]; argv=['relay',T+'/out','--key',T+'/k.pem']; look=lambda: json.load(open(T+'/out/feed.json'))
real={'iceServers':[{'urls':['stun:stun.cloudflare.com:3478']},{'urls':['turn:turn.cloudflare.com:3478?transport=udp','turn:turn.cloudflare.com:53?transport=udp','turn:turn.cloudflare.com:80?transport=tcp','turns:turn.cloudflare.com:443?transport=tcp'],'username':'x','credential':'y'}]}
sys.argv=argv; relay.main(lambda i,t: real); d=relay.opened(look()['relay']); assert d['servers']==[{'urls':['turn:turn.cloudflare.com:3478?transport=udp'],'username':'x','credential':'y'}] and 'secret-token' not in json.dumps(d)
one=look()['relay']; open(T+'/line','w').write(one)
def never(i,t): raise AssertionError
relay.main(never); assert look()['relay']==one
d['until']=0; f=look(); import pathlib; f['relay']=relay.sign(d,T+'/k.pem'); json.dump(f,open(T+'/out/feed.json','w'))
def down(i,t): raise urllib.error.URLError('no')
relay.main(down); assert 'relay' in look()
import os; os.environ['TURN_KEY_ID']=''; relay.main(never); assert 'relay' not in look()
print('PASS the workflow renews, keeps and removes the entry')
P
openssl pkey -in "$T/k.pem" -pubout -out "$T/k.pub"
RELAY_LINE=$(cat "$T/line") RELAY_PUB=$T/k.pub XDG_DATA_HOME=$T timeout 90 godot --headless --path "${PROJECT:-app}" -s "$PWD/tests/relay.gd" 2>&1 | grep -E "^(PASS|FAIL|Relay)|SCRIPT ERROR" ; [ ${PIPESTATUS[0]} = 0 ] || bad=1
echo "FAILURES $bad"; exit $bad
