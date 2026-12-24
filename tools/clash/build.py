"""Turns the figures into games/clash/figures.txt.   python3 tools/clash/build.py [NAME ...]

Needs numpy, scikit-image and bpy (Blender as a module). Line 1 is a JSON
description, line 2 the packed numbers. games/clash/figure.gd reads it.
"""
import base64, json, pathlib, sys, zlib
from concurrent.futures import ProcessPoolExecutor
import numpy as np
sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import figures, solid
OUT = pathlib.Path(__file__).resolve().parents[2] / 'games/clash/figures.txt'

def follow(f, l, v):
    """Which bones a point goes with: the nearest ones, shared near a joint."""
    if l.ride: return l.ride(v)
    ids = [f.names.index(b) for b in l.bones]; d = []
    if all(b in f.m.names for b in l.bones):         # what the skin under it does
        w = f.m.weigh(v, f.names)[:, ids] + 1e-6
        for i, b in enumerate(l.bones):
            if b[:-1] in figures.HAND + figures.LEG: w[:, i] *= np.where(v[:, 0] * (1 if b[-1] == 'l' else -1) < -0.0005, 0, 1)
        order = np.argsort(-w, 1)[:, :4]; pick = np.take_along_axis(w, order, 1) + 1e-9; pick /= pick.sum(1, keepdims=True); pick = np.where(pick < 0.04, 0, pick); pick /= pick.sum(1, keepdims=True); ids = np.array(ids)[order]
        if ids.shape[1] < 4: n = 4 - ids.shape[1]; ids = np.pad(ids, ((0, 0), (0, n))); pick = np.pad(pick, ((0, 0), (0, n)))
        return ids, pick
    for b in l.bones:
        a, e = f.joints[b], f.ends[b]; k = np.clip((v - a) @ (e - a) / max(1e-9, (e - a) @ (e - a)), 0, 1); q = np.linalg.norm(v - a - k[:, None] * (e - a), axis=1)
        d.append(q - f.dim.get('thick', {}).get(b[:-1] if b[:-1] in figures.HAND + figures.LEG else b, {'chest': 0.045, 'belly': 0.04, 'hip': 0.035}.get(b, 0.0)))
    for i, b in enumerate(l.bones):                 # a leg never pulls at the other one
        if b[:-1] in figures.HAND + figures.LEG: d[i] = d[i] + np.where(v[:, 0] * (1 if b[-1] == 'l' else -1) < -0.0005, 1.0, 0.0)
    d = np.stack(d, 1); near = d.min(1, keepdims=True); w = np.clip(1 - (d - near) / 0.030, 0, 1) ** 2; order = np.argsort(-w, 1)[:, :4]; pick = np.take_along_axis(w, order, 1); pick = np.where(pick < 0.04, 0, pick); pick /= pick.sum(1, keepdims=True); ids = np.array(ids)[order]
    if ids.shape[1] < 4: n = 4 - ids.shape[1]; ids = np.pad(ids, ((0, 0), (0, n))); pick = np.pad(pick, ((0, 0), (0, n)))
    return ids, pick

def shade(f, v, n, own):
    """How open the place is to the sky and to us: darker in corners."""
    out = np.ones(len(v))
    for far in (0.012, 0.030, 0.065):
        p = v + n * far; d = np.min([l.at(p) for l in f.layers], axis=0); out -= 0.36 * np.clip((far - d) / far, 0, 1.2)
    return np.clip(out, 0.25, 1)

def face_patch(f, n=27):
    """A sheet over the front of the head, for the drawn face."""
    c, (w, t, d) = f.hc, f.face_size; pts, uv = [], []
    for i in range(n):
        for k in range(n):
            u, v = i / (n - 1), k / (n - 1); x, y = (u - 0.5) * 2 * w * 0.93, (0.46 - v * 1.50) * t; pts.append([c[0] + x, c[1] + y, c[2] + 0.4]); uv.append([u, v])
    p = np.array(pts); ok = np.ones(len(p), bool)
    for _ in range(70): s = f.face.at(p); p[:, 2] -= np.clip(s, -0.02, 0.05) * 0.8
    ok = (np.abs(f.face.at(p)) < 0.004) & (p[:, 2] > c[2] + d * 0.12); nn = f.face.slope(p); p = p + nn * 0.0034; tris = []
    for i in range(n - 1):
        for k in range(n - 1):
            a, b, q, r = i * n + k, (i + 1) * n + k, (i + 1) * n + k + 1, i * n + k + 1
            for tri in ((a, b, q), (a, q, r)):
                if ok[list(tri)].all(): tris.append(tri[::-1])
    used = np.unique(np.array(tris)); to = -np.ones(len(p), int); to[used] = np.arange(len(used)); return p[used], nn[used], np.array(uv)[used], to[np.array(tris)]

def one(name):
    f = figures.ALL[name](); P, N, C, B, W, T = [], [], [], [], [], []; at = 0; report = []
    for l in f.layers:                                   # a gap between the legs
        if any(b[:-1] in ('thigh', 'shin', 'foot') for b in l.bones): y = f.dim['hip'] - 0.075; l.cut(solid.box((0, y / 2 - 0.05, 0), (l.step * 0.8, y / 2 + 0.05, 0.4), 0.001), 0.004)
    for l in f.layers:
        v, t = l.mesh(); v, t = solid.thin_out(v, t, l.tris); n = l.slope(v); ids, w = follow(f, l, v); ao = shade(f, v, n, l)
        c = np.stack([np.full(len(v), l.slot / 16), np.full(len(v), l.gloss), np.full(len(v), l.ink), ao], 1); P.append(v); N.append(n); C.append(c); B.append(ids); W.append(w); T.append(t + at); at += len(v); report.append(f'{l.name} {len(t)}')
    p, n, uv, t = face_patch(f); ao = shade(f, p, n, None)
    blob = b''; where = {}
    def put(key, a, kind, step=None):
        nonlocal blob
        a = np.asarray(a, float) if step else np.asarray(a); a = np.round(a / step) * step if step else a; raw = a.astype(kind).tobytes(); where[key] = [len(blob), len(raw)]; blob += raw
    put('p', np.concatenate(P), '<f4', 1 / 8192); put('n', np.concatenate(N), '<f4', 1 / 128); put('c', np.round(np.concatenate(C) * 255), 'u1'); put('b', np.concatenate(B), '<i4'); put('w', np.concatenate(W), '<f4', 1 / 256); put('t', np.concatenate(T), '<i4')
    put('fp', p, '<f4', 1 / 8192); put('fn', n, '<f4', 1 / 128); put('fu', uv, '<f4', 1 / 1024); put('fa', np.round(ao * 255), 'u1'); put('ft', t, '<i4')
    meta = dict(dim=f.dim, ankle=f.ankle, shoulder=f.sh, bones=[[n, *np.round(f.joints[n], 5).tolist(), *np.round(f.ends[n], 5).tolist()] for n in f.names], chains=f.chains, data=where)
    return name, meta, blob, f'{name}: {at} corners, {sum(len(t) for t in T)} triangles'

def main():
    want = sys.argv[1:] or list(figures.ALL); old = {}
    if OUT.exists() and len(want) < len(figures.ALL):
        lines = OUT.read_text().split('\n'); m = json.loads(lines[0]); blob = zlib.decompress(base64.b64decode(lines[1])); old = {k: (m['who'][k], blob[m['who'][k]['from']:m['who'][k]['from'] + m['who'][k]['size']]) for k in m['who']}
    with ProcessPoolExecutor(2) as pool:
        for name, meta, blob, said in pool.map(one, want): old[name] = (meta, blob); print(said, flush=True)
    who, blob = {}, b''
    for k in old: m, b = old[k]; m.update({'from': len(blob), 'size': len(b)}); who[k] = m; blob += b
    OUT.write_text(json.dumps(dict(who=who, size=len(blob)), separators=(',', ':')) + '\n' + base64.b64encode(zlib.compress(blob, 9)).decode() + '\n'); print(OUT, OUT.stat().st_size // 1024, 'KB')
if __name__ == '__main__': main()
