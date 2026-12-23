"""Tell launchers where accounts live, and see that the service is awake.

  python3 tools/accounts/publish.py OUT --key PEM

Reads ACCOUNTS_URL and ACCOUNTS_KEY (repository secrets, from Supabase: Project
Settings, API Keys, the *publishable* key) and puts them signed into
OUT/feed.json. Both end up in every launcher, so they are public by nature. A
secret key would open every account, so one is refused here, unseen. With no
secrets the entry is removed and launchers show no account page.
"""
import argparse, base64, json, os, pathlib, re, sys, time, urllib.error, urllib.request
sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent.parent))
from betas import opened, sign

def public(key):
    """Only keys made to be public: sb_publishable_..., or the older kind for the role "anon"."""
    if re.fullmatch(r'sb_publishable_[\w-]{10,200}', key): return True
    try:
        part = key.split('.')[1]; return key.count('.') == 2 and json.loads(base64.urlsafe_b64decode(part + '=' * (-len(part) % 4))).get('role') == 'anon'
    except (IndexError, ValueError, AttributeError): return False

def awake(url, key):
    """Asks the database something harmless. '' when it answers, else what to look at."""
    req = urllib.request.Request(url + '/rest/v1/rpc/name_state', b'{"wanted":"Hello"}', {'apikey': key, 'Content-Type': 'application/json', 'User-Agent': 'game-launcher'})
    try:
        with urllib.request.urlopen(req, timeout=20) as r: return '' if json.load(r) in ('free', 'taken') else 'an odd answer'
    except urllib.error.HTTPError as e: return {404: 'setup.sql was not run yet', 401: 'the key does not belong to this project'}.get(e.code, f'it answered {e.code}')
    except (OSError, ValueError) as e: return f'no answer ({type(e).__name__}). A free project sleeps when nobody uses it: open it in Supabase to wake it'

def main(awake=awake):
    ap = argparse.ArgumentParser(); ap.add_argument('out', type=pathlib.Path); ap.add_argument('--key', type=pathlib.Path, required=True); a = ap.parse_args()
    path = a.out / 'feed.json'; feed = json.loads(path.read_text()); url, key = os.environ.get('ACCOUNTS_URL', '').strip().rstrip('/'), os.environ.get('ACCOUNTS_KEY', '').strip(); was = opened(feed.get('accounts', ''))
    if not url and not key:
        feed.pop('accounts', None); print('accounts are not set up')
    elif not re.fullmatch(r'https://[a-z0-9]{10,40}\.supabase\.co', url): print('::warning::ACCOUNTS_URL should look like https://abcdefghijklmnop.supabase.co . Accounts stay as they were.'); return
    elif not public(key): print('::warning::ACCOUNTS_KEY is not the publishable key. NEVER use a secret key here: if that was one, make a new one in Supabase now. Accounts stay as they were.'); return
    else:
        why = awake(url, key)
        if why: print('::warning::Accounts: ' + why + '.')
        # A launcher only learns of accounts once they work.
        if (was.get('url'), was.get('key')) == (url, key): print('accounts are published already')
        elif why: return
        else: feed['accounts'] = sign({'format': 1, 'kind': 'accounts', 'made': int(time.time()), 'url': url, 'key': key}, a.key); print('accounts are on')
    path.write_text(json.dumps(feed, indent=1) + '\n')
if __name__ == '__main__': main()
