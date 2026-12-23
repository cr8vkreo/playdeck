"""A small Supabase on this machine, for tests: the real login server and the
real database interface behind one address, and a mailbox instead of email.

  python3 tests/accounts_server.py WORKDIR PORT

SUPABASE_AUTH: folder with the `auth` program and its migrations
(github.com/supabase/auth, releases). POSTGREST: the postgrest program.
Needs PostgreSQL installed. GET /mail/ADDRESS gives the last code sent there.
"""
import base64, hashlib, hmac, http.server, json, os, pathlib, re, shutil, signal, socketserver, subprocess, sys, threading, time, urllib.error, urllib.request
P = pathlib.Path; ROOT = P(__file__).resolve().parent.parent; work = P(sys.argv[1]).resolve(); port = int(sys.argv[2])
AUTH, REST = P(os.environ['SUPABASE_AUTH']), os.environ['POSTGREST']; bin_ = sorted(P('/usr/lib/postgresql').glob('*/bin'))[-1]
SECRET = 'only-for-tests-' + '0' * 32; KEY = 'sb_publishable_test'; DB, MAIL, GO, PG = port + 1, port + 2, port + 3, port + 4
b64 = lambda b: base64.urlsafe_b64encode(b).rstrip(b'=').decode()
def jwt(role):
    body = b64(b'{"alg":"HS256","typ":"JWT"}') + '.' + b64(json.dumps({'role': role, 'iss': 'test', 'exp': int(time.time()) + 86400}).encode())
    return body + '.' + b64(hmac.new(SECRET.encode(), body.encode(), hashlib.sha256).digest())
ANON = jwt('anon'); mail = {}; down = {'on': False}; children = []
work.mkdir(parents=True, exist_ok=True); shutil.chown(work, 'postgres'); data = work / 'db'      # postgres must be able to reach it
as_pg = ['runuser', '-u', 'postgres', '--']
sql = lambda text, user='postgres': subprocess.run([*as_pg, str(bin_ / 'psql'), '-h', str(work), '-p', str(DB), '-U', user, '-v', 'ON_ERROR_STOP=1', '-qAt', 'postgres'], input=text, text=True, check=True, capture_output=True).stdout
subprocess.run([*as_pg, str(bin_ / 'initdb'), '-D', str(data), '-A', 'trust', '--no-sync'], check=True, stdout=subprocess.DEVNULL)
children.append(subprocess.Popen([*as_pg, str(bin_ / 'postgres'), '-D', str(data), '-p', str(DB), '-k', str(work), '-c', 'fsync=off', '-c', 'listen_addresses=127.0.0.1'], stdout=open(work / 'db.log', 'w'), stderr=subprocess.STDOUT))
for _ in range(100):
    try: sql('select 1'); break
    except subprocess.CalledProcessError: time.sleep(0.1)
# The same open defaults a Supabase project has, so the rules have to hold by themselves.
sql('''create role anon nologin; create role authenticated nologin; create role service_role nologin bypassrls; create role authenticator noinherit login; grant anon, authenticated, service_role to authenticator;
create role supabase_auth_admin login createrole; create schema auth authorization supabase_auth_admin; alter role supabase_auth_admin set search_path = auth; grant create on database postgres to supabase_auth_admin;
grant usage on schema public, auth to anon, authenticated, service_role;
alter default privileges in schema public grant all on tables to anon, authenticated, service_role; alter default privileges in schema public grant all on functions to anon, authenticated, service_role;''')

class Mailbox(socketserver.StreamRequestHandler):
    def handle(self):
        say = lambda s: self.wfile.write((s + '\r\n').encode()); say('220 test'); to = ''
        while line := self.rfile.readline().decode(errors='replace').strip():
            word = line.split(' ')[0].upper()
            if word in ('EHLO', 'HELO'): say('250 test')
            elif word == 'RCPT': to = re.search('<(.*)>', line)[1].lower(); say('250 ok')
            elif word == 'DATA':
                say('354 go'); body = ''
                while (l := self.rfile.readline().decode(errors='replace')) not in ('.\r\n', ''): body += l
                body = body.replace('=\r\n', ''); code = re.search(r'<b>(\d+)</b>', body); mail[to] = {'code': code[1] if code else '', 'n': mail.get(to, {}).get('n', 0) + 1}; say('250 ok')
            elif word == 'QUIT': say('221 bye'); return
            else: say('250 ok')

class Gate(http.server.BaseHTTPRequestHandler):
    protocol_version = 'HTTP/1.1'
    def log_message(self, *a): pass
    def answer(self, code, body, kind='application/json'):
        self.send_response(code); self.send_header('Content-Type', kind); self.send_header('Content-Length', str(len(body))); self.end_headers(); self.wfile.write(body)
    def go(self):
        body = self.rfile.read(int(self.headers.get('Content-Length', 0)))
        if self.path.startswith('/mail/'): return self.answer(200, json.dumps(mail.get(self.path[6:], {})).encode())
        if self.path.startswith('/letter/'): return self.answer(200, (ROOT / 'tools/accounts' / P(self.path).name).read_bytes(), 'text/html')
        if self.path.startswith('/down/'): down['on'] = self.path.endswith('1'); return self.answer(200, b'{}')
        if down['on']: return self.answer(503, b'')
        if self.headers.get('apikey') != KEY: return self.answer(401, b'{"message":"Invalid API key"}')
        for start, to in (('/auth/v1', GO), ('/rest/v1', PG)):
            if self.path.startswith(start + '/'):
                req = urllib.request.Request(f'http://127.0.0.1:{to}{self.path[len(start):]}', body or None, {k: v for k, v in self.headers.items() if k.lower() in ('content-type', 'authorization', 'accept', 'prefer', 'user-agent')}, method=self.command)
                if to == PG and not req.has_header('Authorization'): req.add_header('Authorization', 'Bearer ' + ANON)
                try:
                    with urllib.request.urlopen(req, timeout=20) as r: return self.answer(r.status, r.read(), r.headers.get('Content-Type') or 'application/json')
                except urllib.error.HTTPError as e: return self.answer(e.code, e.read())
        self.answer(404, b'{}')
    do_GET = do_POST = do_PUT = do_PATCH = do_DELETE = go

class Many(socketserver.ThreadingTCPServer): allow_reuse_address = True; daemon_threads = True
for p, h in ((port, Gate), (MAIL, Mailbox)): threading.Thread(target=Many(('127.0.0.1', p), h).serve_forever, daemon=True).start()
here = f'http://127.0.0.1:{port}'
env = {'PATH': os.environ['PATH'], 'NO_PROXY': '*', 'GOTRUE_DB_DRIVER': 'postgres', 'DATABASE_URL': f'postgres://supabase_auth_admin@127.0.0.1:{DB}/postgres?sslmode=disable', 'GOTRUE_DB_MIGRATIONS_PATH': str(AUTH / 'migrations'), 'GOTRUE_API_HOST': '127.0.0.1', 'PORT': str(GO), 'API_EXTERNAL_URL': here + '/auth/v1', 'GOTRUE_SITE_URL': here, 'GOTRUE_JWT_SECRET': SECRET, 'GOTRUE_JWT_EXP': '3600', 'GOTRUE_JWT_AUD': 'authenticated', 'GOTRUE_JWT_DEFAULT_GROUP_NAME': 'authenticated', 'GOTRUE_JWT_ADMIN_ROLES': 'service_role',
    'GOTRUE_EXTERNAL_EMAIL_ENABLED': 'true', 'GOTRUE_MAILER_AUTOCONFIRM': 'false', 'GOTRUE_MAILER_OTP_LENGTH': '6', 'GOTRUE_MAILER_OTP_EXP': '3600', 'GOTRUE_PASSWORD_MIN_LENGTH': '8', 'GOTRUE_SMTP_HOST': '127.0.0.1', 'GOTRUE_SMTP_PORT': str(MAIL), 'GOTRUE_SMTP_ADMIN_EMAIL': 'games@example.com', 'GOTRUE_SMTP_MAX_FREQUENCY': os.environ.get('EVERY', '1s'), 'GOTRUE_RATE_LIMIT_EMAIL_SENT': '1000', 'GOTRUE_MAILER_TEMPLATES_CONFIRMATION': here + '/letter/confirm.html', 'GOTRUE_MAILER_TEMPLATES_RECOVERY': here + '/letter/reset.html', 'GOTRUE_SECURITY_REFRESH_TOKEN_ROTATION_ENABLED': 'true', 'GOTRUE_SECURITY_REFRESH_TOKEN_REUSE_INTERVAL': '10', 'GOTRUE_LOG_LEVEL': 'warn'}
log = open(work / 'auth.log', 'w')
subprocess.run([str(AUTH / 'auth'), 'migrate'], env=env, check=True, stdout=log, stderr=log, cwd=AUTH)
children.append(subprocess.Popen([str(AUTH / 'auth'), 'serve'], env=env, stdout=log, stderr=log, cwd=AUTH))
setup = (ROOT / 'tools/accounts/setup.sql').read_text(); sql(setup); sql(setup)      # twice: running it again must do no harm
children.append(subprocess.Popen([REST], env={'PATH': os.environ['PATH'], 'PGRST_DB_URI': f'postgres://authenticator@127.0.0.1:{DB}/postgres', 'PGRST_DB_SCHEMAS': 'public', 'PGRST_DB_ANON_ROLE': 'anon', 'PGRST_JWT_SECRET': SECRET, 'PGRST_SERVER_PORT': str(PG), 'PGRST_SERVER_HOST': '127.0.0.1'}, stdout=open(work / 'rest.log', 'w'), stderr=subprocess.STDOUT))
def stop(*_):
    for c in reversed(children[1:]): c.send_signal(signal.SIGINT)
    # runuser does not pass this on, so the database hears it directly.
    os.kill(int((work / 'db/postmaster.pid').read_text().split()[0]), signal.SIGINT)
    for c in children: c.wait(10)
    os._exit(0)
signal.signal(signal.SIGTERM, stop); signal.signal(signal.SIGINT, stop)
for _ in range(150):
    try:
        for path in ('/auth/v1/health', '/rest/v1/rpc/name_state?wanted=Nobody'): urllib.request.urlopen(urllib.request.Request(here + path, headers={'apikey': KEY}), timeout=5)
        break
    except OSError: time.sleep(0.1)
else: print('the test server did not start'); stop()
print('READY', flush=True)
while True: signal.pause()
