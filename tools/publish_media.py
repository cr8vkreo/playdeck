"""Publish content before advertising the feed. Run from the trusted main checkout."""
import argparse
import base64
import hashlib
import json
import os
from pathlib import Path
import re
import subprocess
import tempfile

PART = 16 * 1024**2

def split(src, meta, folder):
    digest = hashlib.sha256()
    left = int(meta['size'])
    if not 0 < left <= 512 * 1024**2:
        raise ValueError('Invalid content size')
    parts = []
    while left:
        data = src.read(min(PART, left))
        if not data:
            raise ValueError('Truncated content')
        path = folder / f'part-{len(parts):03d}.bin'
        path.write_bytes(data)
        digest.update(data)
        parts.append(path)
        left -= len(data)
    if src.read(1) or digest.hexdigest() != meta['sha256']:
        raise ValueError('Content differs from its signed descriptor')
    return parts

def upload(tag, parts):
    def gh(*args, **kw):
        return subprocess.run(['gh','release',*args,'--repo',os.environ['GITHUB_REPOSITORY']],
                              text=True, capture_output=True, **kw)
    result = gh('view', tag, '--json','isDraft,assets')
    if result.returncode:
        # A transient view error cannot overwrite an existing release.
        gh('create',tag,'--draft','--prerelease','--latest=false','--title',tag,
           '--notes','CR8V Station game content. The launcher verifies the download.',
           '--target','main', check=True)
        state = {'assets':[], 'isDraft':True}
    else:
        state = json.loads(result.stdout)
    sizes = {a['name']:a['size'] for a in state['assets']}
    if state['isDraft']:
        gh('upload',tag,*map(str,parts),'--clobber', check=True)
        gh('edit',tag,'--draft=false','--prerelease','--latest=false', check=True)
    elif any(sizes.get(p.name) != p.stat().st_size for p in parts):
        raise RuntimeError(f'Incomplete published release {tag}')
    print('Ready:', tag, len(parts), 'parts')

def publish(out, send=upload):
    feed = json.loads((out / 'feed.json').read_text())
    for line in feed['games'] + feed.get('native', []) + feed.get('beta', []):
        d = json.loads(base64.b64decode(line.split('.')[0]))
        if not re.fullmatch('[a-z][a-z0-9_]{0,31}', d['id']):
            raise ValueError('Unexpected game ID')
        deck = out/'decks'/f"{d['id']}-{int(d['build'])}.deck"
        for path, meta in [(deck, d if d.get('delivery') == 'parts-v1' else None),
                           (deck.with_suffix('.pck'), d.get('extra'))]:
            if not meta: continue
            # What Godot packed is sent once. After that only the line stays, and the content is on Releases.
            if d.get('format') == 2 and not path.exists(): continue
            with tempfile.TemporaryDirectory() as work:
                with path.open('rb') as src:
                    if path == deck and src.readline(8192).rstrip() != line.encode():
                        raise ValueError('Deck header differs from feed')
                    pieces = split(src, meta, Path(work))
                send('content-' + meta['sha256'], pieces)
            path.unlink()  # now delivered by Releases, never committed to Git
    if any(p.suffix == '.pck' or p.stat().st_size > 32*1024**2+8192 for p in (out/'decks').glob('*')):
        raise RuntimeError('Refusing to push unhandled media to Git')

if __name__ == '__main__':
    ap = argparse.ArgumentParser()
    ap.add_argument('out',type=Path)
    publish(ap.parse_args().out)
