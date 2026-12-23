"""Does the server keep people apart? Asks the test server what an attacker would.  python3 tests/accounts_rules.py PORT"""
import json, sys, time, urllib.error, urllib.request
BASE = f'http://127.0.0.1:{sys.argv[1]}'; bad = 0; opener = urllib.request.build_opener(urllib.request.ProxyHandler({}))
def ask(method, path, body=None, token=None, **more):
    req = urllib.request.Request(BASE + path, json.dumps(body).encode() if body is not None else None, {'apikey': 'sb_publishable_test', 'Content-Type': 'application/json', **({'Authorization': 'Bearer ' + token} if token else {}), **more}, method=method)
    try:
        with opener.open(req, timeout=10) as r: raw = r.read(); return r.status, json.loads(raw) if raw else None
    except urllib.error.HTTPError as e: raw = e.read(); return e.code, json.loads(raw) if raw[:1] in (b'{', b'[') else None
def ok(what, good, got=''):
    global bad; bad += not good; print(('ok   ' if good else 'FAIL ') + what, '' if good else got)
rpc = lambda name, body, token=None: ask('POST', '/rest/v1/rpc/' + name, body, token)
def join(who, password='correct horse 1'):
    email = f'{who}@example.com'; code, d = ask('POST', '/auth/v1/signup', {'email': email, 'password': password}); assert code == 200, d
    letter = ask('GET', f'/mail/{email}')[1]; code, d = ask('POST', '/auth/v1/verify', {'type': 'signup', 'email': email, 'token': letter['code']}); assert code == 200, d
    return d['access_token'], d['user']['id'], d
a, ida, _ = join('ann'); b, idb, _ = join('bob')
code, d = ask('POST', '/auth/v1/signup', {'email': 'cat@example.com', 'password': 'correct horse 1'}); ok('no session before the email is proven', 'access_token' not in d, d)
code, d = ask('POST', '/auth/v1/token?grant_type=password', {'email': 'cat@example.com', 'password': 'correct horse 1'}); ok('no sign-in before that either', code == 400 and d.get('error_code') == 'email_not_confirmed', d)
code, d = ask('POST', '/auth/v1/signup', {'email': 'ann@example.com', 'password': 'something else 2'}); ok('a taken email is not given away', 'access_token' not in d and code in (200, 422), d); print('     taken email answers', code, {k: d.get(k) for k in ('error_code', 'identities')})
code, d = ask('POST', '/auth/v1/signup', {'email': 'dan@example.com', 'password': 'short'}); ok('a short password is refused', code == 422 and d.get('error_code') == 'weak_password', d)
ok('claiming a name', rpc('claim_name', {'wanted': 'Da_Rius'}, a)[1] == 'free'); ok('nobody else gets it, however it is written', rpc('claim_name', {'wanted': 'DARIUS'}, b)[1] == 'taken'); ok('a stranger sees it is taken', rpc('name_state', {'wanted': 'da rius'})[1] == 'taken'); ok('its owner may write it differently', rpc('claim_name', {'wanted': 'Darius'}, a)[1] == 'free')
ok('odd names are refused', all(rpc('claim_name', {'wanted': w}, b)[1] == 'bad' for w in ('', 'x', '--', 'a' * 19, 'Dаrius', "a'; drop table saves", ' lead', 'line\nbreak')))
ok('a new account has no save', rpc('put_save', {'base': 3, 'made_on': 'x', 'body': 'x'}, a)[1] == 0)
ok('the first save', rpc('put_save', {'base': 0, 'made_on': 'laptop', 'body': 'one'}, a)[1] == 1); ok('not twice as the first', rpc('put_save', {'base': 0, 'made_on': 'car', 'body': 'other'}, a)[1] == -1); ok('the next one', rpc('put_save', {'base': 1, 'made_on': 'laptop', 'body': 'two'}, a)[1] == 2); ok('an old computer cannot write over it', rpc('put_save', {'base': 1, 'made_on': 'car', 'body': 'old'}, a)[1] == -2)
ok('its owner reads it', [r['data'] for r in ask('GET', '/rest/v1/saves?select=*', token=a)[1]] == ['two']); ok('another account sees nothing', ask('GET', '/rest/v1/saves?select=*', token=b)[1] == [] and ask('GET', '/rest/v1/profiles?select=*', token=b)[1] == [])
ok('a stranger sees nothing', all(ask('GET', f'/rest/v1/{t}?select=*')[0] in (401, 403) for t in ('saves', 'profiles')))
for who, t in (('another account', b), ('the owner past the rules', a), ('a stranger', None)):
    got = [ask('POST', '/rest/v1/saves', {'id': ida, 'data': 'hacked', 'version': 99}, t)[0], ask('PATCH', f'/rest/v1/saves?id=eq.{ida}', {'data': 'hacked'}, t)[0], ask('DELETE', f'/rest/v1/saves?id=eq.{ida}', None, t)[0], ask('PATCH', f'/rest/v1/profiles?id=eq.{ida}', {'name': 'Hacked'}, t)[0]]
    ok(f'no direct writing for {who}', all(c in (401, 403) for c in got), got)
ok('the functions want somebody signed in', all(rpc(n, b_)[0] in (401, 403, 404) for n, b_ in (('put_save', {'base': 0, 'made_on': '', 'body': 'x'}), ('claim_name', {'wanted': 'Zed'}), ('delete_account', {}))))
ok('helpers are not on offer', all(rpc(n, {'wanted': 'x'}, a)[0] in (401, 403, 404) for n in ('plain_name', 'good_name')))
ok('a huge save is refused', rpc('put_save', {'base': 2, 'made_on': 'x', 'body': 'x' * 1500001}, a)[0] == 400); ok('the save is untouched after all that', [(r['version'], r['data']) for r in ask('GET', '/rest/v1/saves?select=*', token=a)[1]] == [(2, 'two')])
ok('the list of logins cannot be read', ask('GET', '/rest/v1/users?select=*', token=a, **{'Accept-Profile': 'auth'})[0] in (404, 406) and ask('GET', '/auth/v1/admin/users', token=a)[0] in (401, 403))
time.sleep(1.1); ask('POST', '/auth/v1/recover', {'email': 'ann@example.com'}); letter = ask('GET', '/mail/ann@example.com')[1]
ok('a wrong code does nothing', ask('POST', '/auth/v1/verify', {'type': 'recovery', 'email': 'ann@example.com', 'token': '000000' if letter['code'] != '000000' else '111111'})[0] == 403); ok('a code is for one email only', ask('POST', '/auth/v1/verify', {'type': 'recovery', 'email': 'bob@example.com', 'token': letter['code']})[0] == 403)
code, d = ask('POST', '/auth/v1/recover', {'email': 'nobody@example.com'}); ok('asking for an unknown email looks the same', code == 200 and d == {}, d)
ok('deleting takes only your own', rpc('delete_account', {}, b)[0] in (200, 204) and len(ask('GET', '/rest/v1/saves?select=id', token=a)[1]) == 1); ok('deleted means gone', ask('POST', '/auth/v1/token?grant_type=password', {'email': 'bob@example.com', 'password': 'correct horse 1'})[0] == 400)
rpc('delete_account', {}, a); ok('the name is free again', rpc('name_state', {'wanted': 'Darius'})[1] == 'free')
print('FAILURES', bad); sys.exit(bad > 0)
