"""Renew the relay that hides players' IP addresses from each other.

  python3 tools/relay.py OUT --key PEM

Reads TURN_KEY_ID and TURN_KEY_API_TOKEN (repository secrets, from Cloudflare:
Realtime, TURN Server), asks for a name and password that last two days, and
puts them signed into OUT/feed.json. The key itself never leaves the workflow.
With no secrets the entry is removed and connections are direct.
"""
import argparse, base64, json, os, pathlib, sys, time, urllib.error, urllib.request
sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
from betas import opened, sign
TTL = 172800

def ask(key_id, token):
    req = urllib.request.Request(f'https://rtc.live.cloudflare.com/v1/turn/keys/{key_id}/credentials/generate-ice-servers', json.dumps({'ttl': TTL}).encode(), {'Authorization': f'Bearer {token}', 'Content-Type': 'application/json', 'User-Agent': 'game-launcher'})
    with urllib.request.urlopen(req, timeout=20) as r: return json.load(r)

def usable(answer):
    got = answer.get('iceServers', []); got = got if isinstance(got, list) else [got]; out = []
    for s in got:
        urls = s.get('urls', []); urls = [urls] if isinstance(urls, str) else urls
        # The launcher speaks UDP to a relay, and port 53 is often blocked.
        urls = [u for u in urls if u.startswith('turn:') and 'transport=tcp' not in u and ':53?' not in u]
        if urls and s.get('username') and s.get('credential'): out.append({'urls': urls, 'username': s['username'], 'credential': s['credential']})
    return out

def main(ask=ask):
    ap = argparse.ArgumentParser(); ap.add_argument('out', type=pathlib.Path); ap.add_argument('--key', type=pathlib.Path, required=True); a = ap.parse_args()
    path = a.out / 'feed.json'; feed = json.loads(path.read_text()); key_id, token = os.environ.get('TURN_KEY_ID', '').strip(), os.environ.get('TURN_KEY_API_TOKEN', '').strip(); now = int(time.time())
    if not key_id or not token:
        feed.pop('relay', None); print('no relay is set up')
    elif opened(feed.get('relay', '')).get('until', 0) - now > TTL * 0.85: print('the relay is still fresh')
    else:
        try: servers = usable(ask(key_id, token))
        except (OSError, ValueError) as e:
            # Never say what was sent, and keep what players have.
            print(f'::warning::The relay could not be renewed ({type(e).__name__} {getattr(e, "code", "")}). Check TURN_KEY_ID and TURN_KEY_API_TOKEN.'); return
        if not servers: print('::warning::The relay service answered without a usable server.'); return
        feed['relay'] = sign({'format': 1, 'kind': 'relay', 'made': now, 'until': now + TTL, 'servers': servers}, a.key); print('relay renewed for two days')
    path.write_text(json.dumps(feed, indent=1) + '\n')
if __name__ == '__main__': main()
