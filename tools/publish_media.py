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
EACH = 900      # pieces in one release: GitHub takes 1000 files at most. app/parts.gd counts the same way
BATCH = 32      # pieces on the disk at a time

def check(src, meta):
    """The content is what was signed, and nothing follows it. Leaves src where it was."""
    at = src.tell(); digest = hashlib.sha256(); left = int(meta['size'])
    if left <= 0: raise ValueError('Invalid content size')
    while left:
        data = src.read(min(PART, left))
        if not data: raise ValueError('Truncated content')
        digest.update(data); left -= len(data)
    if src.read(1) or digest.hexdigest() != meta['sha256']: raise ValueError('Content differs from its signed descriptor')
    src.seek(at)

def releases(meta):
    """(tag, first piece, number of pieces) of every release the content fills."""
    count = -(-int(meta['size']) // PART)
    return [(f"content-{meta['sha256']}" + (f'-{n // EACH}' if n else ''), n, min(EACH, count - n)) for n in range(0, count, EACH)]

def pieces(src, meta, first, count, folder):
    """Lists of files, a few at a time. Each list is gone when the next one is asked for."""
    at = src.tell(); end = int(meta['size'])
    for n in range(first, first + count, BATCH):
        some = []
        for i in range(n, min(n + BATCH, first + count)):
            src.seek(at + i * PART); path = folder / f'part-{i:03d}.bin'; path.write_bytes(src.read(min(PART, end - i * PART))); some.append(path)
        yield some
        for path in some: path.unlink()
    src.seek(at)

def sizes(meta, first, count): return {f'part-{i:03d}.bin': min(PART, int(meta['size']) - i * PART) for i in range(first, first + count)}

def upload(tag, wanted, batches):
    def gh(*args, **kw):
        return subprocess.run(['gh','release',*args,'--repo',os.environ['GITHUB_REPOSITORY']],
                              text=True, capture_output=True, **kw)
    result = gh('view', tag, '--json','isDraft,apiUrl')
    if result.returncode:
        # Only when it is really not there. Any other trouble must not make a second one beside it.
        if 'release not found' not in result.stderr: raise RuntimeError(f'Could not look up {tag}: {result.stderr.strip()[:200]}')
        gh('create',tag,'--draft','--prerelease','--latest=false','--title',tag,
           '--notes','CR8V Station game content. The launcher verifies the download.',
           '--target','main', check=True)
        state = {'isDraft':True}
    else:
        state = json.loads(result.stdout)
    if state['isDraft']:
        for some in batches: gh('upload',tag,*map(str,some),'--clobber', check=True)
        gh('edit',tag,'--draft=false','--prerelease','--latest=false', check=True)
    else:
        # A release says how many files it has, but lists them a page at a time.
        pages = subprocess.run(['gh','api','--paginate',state['apiUrl'] + '/assets?per_page=100','--jq','.[] | [.name,.size] | @tsv'],
                               text=True, capture_output=True, check=True).stdout
        there = {n: int(size) for n, size in (x.split('\t') for x in pages.splitlines())}
        if any(there.get(name) != size for name, size in wanted.items()): raise RuntimeError(f'Incomplete published release {tag}')
    print('Ready:', tag, len(wanted), 'parts')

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
                    check(src, meta)
                    for tag, first, count in releases(meta): send(tag, sizes(meta, first, count), pieces(src, meta, first, count, Path(work)))
            path.unlink()  # now delivered by Releases, never committed to Git
    if any(p.suffix == '.pck' or p.stat().st_size > 32*1024**2+8192 for p in (out/'decks').glob('*')):
        raise RuntimeError('Refusing to push unhandled media to Git')

if __name__ == '__main__':
    ap = argparse.ArgumentParser()
    ap.add_argument('out',type=Path)
    publish(ap.parse_args().out)
