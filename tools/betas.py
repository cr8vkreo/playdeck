"""Publish beta builds and say who may see them.

  python3 tools/betas.py OUT --key PEM

OUT is the checkout of the updates branch, after publish.py. Betas come from
two places:

  * every branch beta/NAME of this repository, for each game it changed.
    A game main has moved on with since is not a beta;
  * every line of developers.json: a developer's own repository with one game
    in it. They can change that repository as they like and nothing else:
    no keys, no other game, and never the version players have.

The environment variable DEVELOPERS (a repository secret) holds one line per
person, "name : code : games", where games is * or a list like
"ringside, bowl". Only a slow hash of each code is published. With no
DEVELOPERS secret nobody sees betas (launchers before 0.38.1: everybody).
tools/codes.py keeps the list and sends it.
"""
import argparse, base64, hashlib, json, os, pathlib, re, shutil, subprocess, sys, tempfile, time
sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import keep, native
P = pathlib.Path
ROOT = P(__file__).resolve().parent.parent
SALT, ROUNDS = b'cr8v-station-access-1', 300000
SLUG = re.compile('[^a-z0-9]')

def git(*a, cwd=ROOT):
    # Links are checked out as plain files, so none can point at this machine.
    return subprocess.run(['git', '-c', 'core.symlinks=false', '-c', 'protocol.file.allow=user', *a], cwd=cwd, check=True, capture_output=True, text=True, timeout=120).stdout.strip()

def sign(meta, key):
    data = json.dumps(meta, separators=(',', ':'), sort_keys=True).encode()
    sig = subprocess.run(['openssl', 'dgst', '-sha256', '-sign', str(key)], input=data, stdout=subprocess.PIPE, check=True).stdout
    return (base64.b64encode(data) + b'.' + base64.b64encode(sig)).decode()

def first_line(deck):
    with deck.open('rb') as f:
        return f.readline(8192).strip().decode()

def opened(line):
    try: return json.loads(base64.b64decode(line.split('.')[0]))
    except Exception: return {}

def plain(code): return re.sub('[^A-Z0-9]', '', code.upper())
def hashed(code): return hashlib.sha256(hashlib.pbkdf2_hmac('sha256', plain(code).encode(), SALT, ROUNDS)).hexdigest()

def people(text):
    """The list in the secret. A mistake stops here, by line number: never by what the line says."""
    out = []
    for n, line in enumerate(text.splitlines(), 1):
        if not line.strip() or line.strip().startswith('#'): continue
        part = [x.strip() for x in line.split(':')]
        if len(part) != 3: raise SystemExit(f'::error::DEVELOPERS line {n} should look like  name : code : games')
        name, code, games = part
        if len(plain(code)) < 12: raise SystemExit(f'::error::DEVELOPERS line {n}: the code needs at least 12 letters and numbers.')
        games = ['*'] if games == '*' else [g.strip() for g in games.split(',') if g.strip()]
        if not games or not all(g == '*' or re.fullmatch('[a-z][a-z0-9_]{0,31}', g) for g in games): raise SystemExit(f'::error::DEVELOPERS line {n}: games is * or a list of ids such as ringside')
        out.append({'name': name[:20], 'games': games, 'hash': hashed(code)})
    if len({p['hash'] for p in out}) != len(out): raise SystemExit('::error::DEVELOPERS: two people have the same code.')
    return out

def history(tmp):
    """Where to look up what main had before. A shallow copy lacks it: then only the list of changes is fetched, never the files, which are far too big by now."""
    if git('rev-parse', '--is-shallow-repository') != 'true': return ROOT
    here = tmp / 'history'; git('clone', '-q', '--bare', '--filter=blob:none', '--no-tags', '--single-branch', '--branch', 'main', git('remote', 'get-url', 'origin'), str(here)); return here

def past(folder, tree, where):
    """Whether main had this very version of the folder before."""
    for c in git('log', '--format=%H', 'main' if where != ROOT else 'HEAD', '--', folder, cwd=where).split():
        try:
            if git('rev-parse', f'{c}:{folder}', cwd=where) == tree: return True
        except subprocess.CalledProcessError: pass
    return False

def found(tmp):
    """(game folder, short name, label, minute of the last change) of every beta."""
    out = []
    heads = git('ls-remote', '--heads', 'origin', 'refs/heads/beta/*').splitlines()
    where = history(tmp) if heads else ROOT
    for line in heads:
        branch = line.split('refs/heads/')[1]; slug = SLUG.sub('', branch[5:].lower())[:14]
        if not slug: continue
        try:
            git('fetch', '-q', '--depth', '1', 'origin', f'refs/heads/{branch}'); commit = git('rev-parse', 'FETCH_HEAD'); at = int(git('show', '-s', '--format=%ct', commit)) // 60
            here = tmp / f'branch-{slug}'; git('worktree', 'add', '-q', '--detach', str(here), commit)
            for spec in sorted(here.glob('games/*/game.json')):
                folder = spec.parent.relative_to(here).as_posix()
                try: same = git('rev-parse', f'HEAD:{folder}') == git('rev-parse', f'{commit}:{folder}')
                except subprocess.CalledProcessError: same = False      # a new game
                if not same and past(folder, git('rev-parse', f'{commit}:{folder}'), where): continue      # main has moved on, the branch never touched it
                if not same: out.append((spec.parent, slug, 'BETA' if slug in ('beta', 'next') else branch[5:].upper(), at, None))
        except Exception as e: print(f'::warning::Skipped branch {branch}: {type(e).__name__}')
    listed = ROOT / 'developers.json'
    for row in json.loads(listed.read_text())['developers'] if listed.is_file() else []:
        name = str(row.get('name', '')); slug = SLUG.sub('', name.lower())[:14]
        try:
            repo, branch, game = row['repository'], row.get('branch', 'main'), row['game']
            assert slug and re.fullmatch(r'[\w.-]+/[\w.-]+', repo) and re.fullmatch(r'[\w][\w./-]*', branch) and re.fullmatch('[a-z][a-z0-9_]{0,31}', game)
            here = tmp / f'person-{slug}-{game}'; git('clone', '-q', '--depth', '1', '--branch', branch, f'https://github.com/{repo}.git', str(here), cwd=tmp)
            spec = here / 'game.json'
            if not spec.is_file(): spec = next(iter(sorted(here.glob('*/game.json')) + sorted(here.glob('games/*/game.json'))))
            assert json.loads(spec.read_text())['id'] == game, 'a different game'
            out.append((spec.parent, slug, name.upper(), int(git('show', '-s', '--format=%ct', 'HEAD', cwd=here)) // 60, game))
        except Exception as e: print(f'::warning::Skipped the game of {name}: {type(e).__name__}')
    return out

def main():
    ap = argparse.ArgumentParser(); ap.add_argument('out', type=P); ap.add_argument('--key', type=P, required=True); a = ap.parse_args()
    path = a.out / 'feed.json'; feed = json.loads(path.read_text()); before = {m['id']: (m, line) for line in feed.get('beta', []) if (m := opened(line))}
    decks = a.out / 'decks'; decks.mkdir(exist_ok=True); lines = {}; tmp = P(tempfile.mkdtemp())
    try:
        for folder, slug, label, at, only in found(tmp):
            try:
                deck = tmp / f'{slug}.deck'; pack = lambda build: subprocess.run([sys.executable, str(ROOT / 'tools/pack.py'), str(folder), str(deck), '--key', str(a.key), '--beta', slug, '--label', label, '--build', str(build)], check=True, stdout=subprocess.DEVNULL, stderr=subprocess.PIPE)
                # The time of the push says nothing about one game: it stays as it was, number and all, until something in it has changed.
                spec = json.loads((folder / 'game.json').read_text()); gid = f"{spec['id']}__{slug}"; was = before.get(gid)
                if spec.get('native'):
                    if only: print(f'::warning::{gid}: Godot projects of other people are not opened here. It needs the old kind of package.'); continue
                    if was and was[0].get('source') == native.source(folder): lines.setdefault(gid, was[1]); continue
                    pack(native.next_build(was and was[0], at)); line = first_line(deck); m = opened(line)
                else:
                    if was: pack(was[0]['build']); line = first_line(deck); m = opened(line)
                    if not was or m != was[0]: pack(native.next_build(was and was[0], at)); line = first_line(deck); m = opened(line)
                if m['id'] in lines: print(f"::warning::Two betas are called {m['id']}. The first one stays."); continue
                target = decks / f"{m['id']}-{m['build']}.deck"
                if deck.with_suffix('.pck').is_file(): shutil.move(deck.with_suffix('.pck'), target.with_suffix('.pck'))
                shutil.copy(deck, target); keep.beside(deck, m, a.out)
                lines[m['id']] = line; print(f"beta {m['title']} {m['version']} build {m['build']}")
            except subprocess.CalledProcessError as e:
                print(f'::warning::Could not pack the beta {slug}: {e.stderr.decode().strip().splitlines()[-1][:200] if e.stderr else ""}')
                if was: lines.setdefault(gid, was[1])      # better the build people have than none
    finally:
        shutil.rmtree(tmp, ignore_errors=True); git('worktree', 'prune')
    feed['beta'] = [lines[k] for k in sorted(lines)]
    who = people(os.environ.get('DEVELOPERS', ''))
    if opened(feed.get('access', '')).get('people') != who: feed['access'] = sign({'format': 1, 'kind': 'access', 'made': int(time.time()), 'people': who}, a.key)
    path.write_text(json.dumps(feed, indent=1) + '\n'); keep.tidy(a.out); print(f'{len(lines)} beta builds, {len(who)} developer codes')
if __name__ == '__main__': main()
