"""How much of the past stays online: the build players have and the two before it.

  python3 tools/keep.py UPDATES        remove large content on Releases that nothing uses any more

Every version of a game can be made again from the source, which Git keeps for
good. The builds here are the quick way back. feed.json is never touched.
"""
import base64, json, os, pathlib, re, shutil, subprocess, sys
P = pathlib.Path
BUILDS = 3

def opened(line):
    try: return json.loads(base64.b64decode(line.split('.')[0]))
    except Exception: return {}

def beside(deck, meta, out):
    """What came with a package: its cover goes where launchers look for it, and the list of a new base to where native.py does."""
    made = P(os.environ.get('PLAYDECK_NATIVE') or '/nowhere') / f"{meta['id']}-{meta['build']}.base.json"
    if made.is_file(): (out / 'bases').mkdir(exist_ok=True); shutil.copy(made, out / 'bases' / f"{meta['id']}.json")
    f = P(deck).with_suffix('.case')
    if not f.is_file(): return
    (out / 'cases').mkdir(exist_ok=True); shutil.move(f, out / 'cases' / f"{meta['case']['sha256']}.case")

def tidy(out):
    feed = json.loads((out / 'feed.json').read_text()); now = {m['id']: m for x in feed.get('games', []) + feed.get('native', []) + feed.get('beta', []) if (m := opened(x)).get('id')}
    # What was published, newest first. It outlives the packages, as large ones lie on Releases.
    path = out / 'kept.json'; kept = json.loads(path.read_text()) if path.is_file() else {}; fresh = {}
    for gid, m in now.items():
        past = {x['build']: x for x in kept.get(gid, [])}
        for f in (out / 'decks').glob(f'{gid}-*.deck'):
            with f.open('rb') as src: old = opened(src.readline(8192).strip().decode('ascii', 'replace'))
            if old.get('id') == gid: past[old['build']] = {k: old[k] for k in ('build', 'version', 'sha256', 'extra', 'case', 'delivery') if k in old}
        past[m['build']] = {k: m[k] for k in ('build', 'version', 'sha256', 'extra', 'case', 'delivery') if k in m}
        fresh[gid] = [past[b] for b in sorted((b for b in past if b <= m['build']), reverse=True)[:BUILDS]]
    path.write_text(json.dumps(fresh, indent=1, sort_keys=True) + '\n')
    decks = {f"{gid}-{x['build']}" for gid, past in fresh.items() for x in past}; cases = {x['case']['sha256'] for past in fresh.values() for x in past if 'case' in x}
    for f in (out / 'decks').glob('*'):
        if f.stem not in decks: f.unlink()
    for f in (out / 'bases').glob('*'):
        if f.stem not in now: f.unlink()
    for f in (out / 'cases').glob('*'):
        if f.stem not in cases: f.unlink()

def releases(out):
    """Content releases (tools/publish_media.py) of builds that are gone. Nothing else on that page is ever touched."""
    used = {'content-' + y['sha256'] for past in json.loads((out / 'kept.json').read_text()).values() for x in past for y in (x, x.get('extra')) if y}
    gh = lambda *a: subprocess.run(['gh', *a, '--repo', os.environ['GITHUB_REPOSITORY']], check=True, capture_output=True, text=True).stdout
    for r in json.loads(gh('release', 'list', '--limit', '1000', '--json', 'tagName')):
        tag = r['tagName']
        if re.fullmatch('content-[0-9a-f]{64}(-[0-9]+)?', tag) and tag[:72] not in used: gh('release', 'delete', tag, '--yes', '--cleanup-tag'); print('removed', tag)

if __name__ == '__main__': releases(P(sys.argv[1]))
