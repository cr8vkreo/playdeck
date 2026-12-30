"""Build the online update feed in a checkout of the public update repository.

  python3 tools/publish.py OUT [--launcher DIR] [--key PEM]

Packs the newest build of every game under games/ into OUT/decks/, keeps the
launcher entry already in OUT/feed.json unless --launcher names a folder of
freshly built launcher files, and writes OUT/feed.json. It stops if a game's
files changed but its build number did not, because players who already have
that build would never receive the change.
"""
import argparse, base64, hashlib, json, os, pathlib, re, subprocess, sys
sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import keep, native
P = pathlib.Path
ROOT = P(__file__).resolve().parent.parent
FILES = {"Android": "Playdeck-Android.apk", "Linux": "Playdeck-Linux.x86_64",
         "Windows": "CR8V-Launcher-Windows.zip", "macOS": "CR8V-Launcher-macOS.zip"}

ap = argparse.ArgumentParser()
ap.add_argument('out', type=P)
ap.add_argument('--launcher', type=P)
ap.add_argument('--key', type=P, default=P(os.environ.get('PLAYDECK_KEY', '../DeckPrivate/catalog.pem')))
args = ap.parse_args()

def sign(meta: bytes) -> str:
    sig = subprocess.run(['openssl', 'dgst', '-sha256', '-sign', str(args.key)], input=meta,
                         stdout=subprocess.PIPE, check=True).stdout
    return (base64.b64encode(meta) + b'.' + base64.b64encode(sig)).decode()

def digest(path):
    if path.stat().st_size > 512 * 1024**2:
        sys.exit(f"{path.name} exceeds the launcher limit")
    with path.open('rb') as f:
        return hashlib.file_digest(f, 'sha256').hexdigest()

def header(path: P) -> dict:
    with path.open('rb') as f:
        line = f.readline(8192).strip().decode()
    meta = json.loads(base64.b64decode(line.split('.')[0]))
    meta['line'] = line
    return meta

feed_path = args.out / 'feed.json'
old = json.loads(feed_path.read_text()) if feed_path.exists() else {"format": 1, "games": [], "launcher": ""}
published = {}
for line in old.get("games", []) + old.get("native", []):
    m = json.loads(base64.b64decode(line.split('.')[0]))
    published[m['id']] = m

newest = {}
for spec in sorted(ROOT.glob('games/*/game.json')):
    d = json.loads(spec.read_text())
    if d['id'] not in newest or newest[d['id']][1]['build'] < d['build']:
        newest[d['id']] = (spec.parent, d)

decks = args.out / 'decks'
decks.mkdir(parents=True, exist_ok=True)
lines = []
changes = []
for gid, (folder, d) in sorted(newest.items()):
    target = decks / f"{gid}-{d['build']}.deck"
    before = published.get(gid)
    if d.get('native') and before and before['build'] == d['build']:
        # Godot's export is made once for each build. What it is made of tells whether it is still the same.
        if before.get('source') != native.source(folder): sys.exit(f"{gid}: files changed but build is still {d['build']}. Raise build in game.json.")
        lines.append(next(x for x in old['native'] if json.loads(base64.b64decode(x.split('.')[0]))['id'] == gid)); changes.append((d['title'], before['version'], None, '')); continue
    subprocess.run([sys.executable, str(ROOT / 'tools/pack.py'), str(folder), str(target), '--key', str(args.key)],
                   check=True, stdout=subprocess.DEVNULL)
    meta = header(target)
    keep.beside(target, meta, args.out)
    if before and before['build'] > meta['build']:
        sys.exit(f"{gid}: build {meta['build']} is older than the published build {before['build']}.")
    if before and before['build'] == meta['build'] and (before['sha256'], before.get('extra'), before.get('case')) != (meta['sha256'], meta.get('extra'), meta.get('case')):
        sys.exit(f"{gid}: files changed but build is still {meta['build']}. Raise build in game.json.")
    lines.append(meta['line'])
    changes.append((d['title'], before['version'] if before else None, meta['version'], d['notes']) if not before or before['build'] != meta['build'] else (d['title'], meta['version'], None, ''))
    print(f"{gid} {meta['version']} build {meta['build']}")

launcher = old.get("launcher", "")
if args.launcher:
    version = re.search(r'config/version="([0-9.]+)"', (ROOT / 'app/project.godot').read_text()).group(1)
    files = {}
    for platform, name in FILES.items():
        f = args.launcher / name
        if f.is_file():
            files[platform] = {"sha256": digest(f), "size": f.stat().st_size}
    assert files, "no launcher files found"
    meta = {"format": 2, "kind": "launcher", "version": version, "files": files}
    pack = args.launcher / 'CR8V-Launcher.pck'
    if pack.is_file():
        # What start.gd in the installed program needs to run this pack.
        base = int(re.search(r'^const BASE := (\d+)', (ROOT / 'app/start.gd').read_text(), re.M).group(1))
        engine = '.'.join(os.environ.get('GODOT_VERSION', '4.8').split('.')[:2])
        meta["pack"] = {"sha256": digest(pack), "size": pack.stat().st_size,
                        "base": base, "engine": engine}
    notes = ROOT / 'app/WHATS-NEW.txt'
    if notes.is_file():
        meta["notes"] = ' '.join(notes.read_text().split())[:600]
    changes.insert(0, ('Launcher', None, version, meta.get('notes', '')))
    launcher = sign(json.dumps(meta, separators=(',', ':'), sort_keys=True).encode())
    print(f"launcher {version} {', '.join(files)}")

# The original v0.17.0 feed predates the separately signed Android export.
# Only extend that exact, verified launcher entry. Leave future feeds alone.
if not args.launcher and hashlib.sha256(launcher.encode()).hexdigest() == (
        "85b50c829df259159256ee73dadfa2f46a9114c3653aebf0c9907aac292b652c"):
    meta = json.loads(base64.b64decode(launcher.split('.')[0]))
    meta["files"]["Android"] = {
        "size": 83644240,
        "sha256": "1a68ddb58f4ca50442baf18b69c5cea2bb1992309b758f09b9fb789e60324397",
    }
    launcher = sign(json.dumps(meta, separators=(',', ':'), sort_keys=True).encode())
    changes.insert(0, ('Android', None, meta["version"], 'ATOTO installer added to the existing release.'))

# Betas and developer access are the business of betas.py.
kept = {k: old[k] for k in ('beta', 'access', 'relay', 'accounts') if k in old}
# Launchers before 0.40 refuse the whole list over one line they cannot read, so
# native builds have a list of their own, which those never look at.
is_native = lambda x: json.loads(base64.b64decode(x.split('.')[0]))['format'] == 2
modern = [x for x in lines if is_native(x)]
if modern: kept["native"] = modern
feed_path.write_text(json.dumps({"format": 1, "games": [x for x in lines if not is_native(x)], "launcher": launcher, **kept}, indent=1) + '\n')
print(feed_path)

# What players will actually receive, for the workflow's summary page.
table = ['| | Published | What changed |', '|---|---|---|']
if not args.launcher and launcher == old.get("launcher", ""):
    table.append('| Launcher | unchanged | |')
for title, old_version, new_version, notes in changes:
    table.append(f"| {title} | **{new_version}** | {notes} |" if new_version else f"| {title} | unchanged ({old_version}) | |")
print('\n'.join(table))
if os.environ.get('GITHUB_STEP_SUMMARY'):
    with open(os.environ['GITHUB_STEP_SUMMARY'], 'a') as f:
        f.write('\n'.join(table) + '\n')
