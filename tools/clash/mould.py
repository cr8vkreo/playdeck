"""A real body for the fighters: the CC0 human of MakeHuman, stretched to heroic
proportions, laid out with straight arms and legs, and turned into a solid that
clothes can be cut from. tools/hoops/human.py reads the human (set MAKEHUMAN)."""
import functools, hashlib, json, os, pathlib, sys, tempfile
import numpy as np
from scipy.ndimage import gaussian_filter, map_coordinates
from scipy.spatial import cKDTree
sys.path.insert(0, str(pathlib.Path(__file__).resolve().parents[1] / 'hoops'))
import human as H
from solid import V, melt

SKIN = np.array([q for q in H.FACES['body']], dtype=object)
QUADS = np.array([[c[0] for c in q] for q in H.FACES['body'] if len(q) == 4]); COUNT = QUADS.max() + 1
TAKES = dict(hip=['root', 'spine05', 'pelvis', 'spine04'], belly=['spine03'], chest=['spine02', 'spine01', 'breast', 'clavicle', 'shoulder01'], neck=['neck01', 'neck02', 'neck03'], head=['head'],
             uarm=['upperarm01', 'upperarm02'], farm=['lowerarm01', 'lowerarm02'], hand=['wrist', 'metacarpal1', 'metacarpal2', 'metacarpal3', 'metacarpal4', 'finger1-1', 'finger1-2', 'finger1-3'],
             fing=[f'finger{k}-1' for k in '2345'], tips=[f'finger{k}-{j}' for k in '2345' for j in '23'], thigh=['upperleg01', 'upperleg02'], shin=['lowerleg01', 'lowerleg02'], foot=['foot'], toe=[f'toe{k}-{j}' for k in '12345' for j in '123'])
OWNER = {}
for k_, v_ in TAKES.items():
    for q_ in v_:
        for s_, t_ in (('r', '.R'), ('l', '.L')): OWNER[q_ + t_] = k_ if k_ in ('hip', 'belly', 'chest', 'neck', 'head') else k_ + s_
        OWNER[q_] = k_

@functools.lru_cache(None)
def shares(names):
    W = np.zeros((COUNT, len(names)))
    for bone, rows in H.WEIGHTS.items():
        q = bone
        while q not in OWNER: q = H.RIG['bones'][q]['parent']
        i = names.index(OWNER[q])
        for v, w in rows:
            if v < COUNT: W[v, i] += w
    W[W.sum(1) == 0, names.index('head')] = 1; return W / W.sum(1, keepdims=True)

def axes(d, ref):
    d = d / np.linalg.norm(d); z = ref - d * (ref @ d); z = z / np.linalg.norm(z); return np.stack([np.cross(d, z), d, z], 1)

class Solid:
    """Distances kept on a grid."""
    def __init__(self, lo, step, d): self.lo, self.step, self.d = lo, step, d; self.box = (lo + 3 * step, lo + (np.array(d.shape) - 4) * step)
    def __call__(self, p):
        q = (p - self.lo) / self.step; far = np.linalg.norm(p - np.clip(p, self.lo, self.lo + (np.array(self.d.shape) - 1) * self.step), axis=1)
        return map_coordinates(self.d, q.T, order=1, mode='nearest') + far
    def soft(self, r): return Solid(self.lo, self.step, gaussian_filter(self.d, r / self.step))
    def sharp(self, r, k):
        """Muscles drawn harder than life."""
        return Solid(self.lo, self.step, self.d + (self.d - gaussian_filter(self.d, r / self.step)) * k)

def dense(P, F):
    """Many points on the skin, and which way is out."""
    a, b, c, d = (P[F[:, i]] for i in range(4)); n = np.cross(c - a, d - b); n = n / np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-12); pts, nn = [], []; vn = np.zeros_like(P)
    for i in range(4): np.add.at(vn, F[:, i], n)
    vn = vn / np.maximum(np.linalg.norm(vn, axis=1, keepdims=True), 1e-12); A, B, C, D = (vn[F[:, i]] for i in range(4))
    for u in (0.0, 1 / 3, 2 / 3):
        for v in (0.0, 1 / 3, 2 / 3):
            w = ((1 - u) * (1 - v), u * (1 - v), u * v, (1 - u) * v); pts.append(a * w[0] + b * w[1] + c * w[2] + d * w[3]); m = A * w[0] + B * w[1] + C * w[2] + D * w[3]; nn.append(m)
    n = np.concatenate(nn); return np.concatenate(pts), n / np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-12)

def solid(P, F, lo, hi, step):
    pts, n = dense(P, F); t = cKDTree(pts); lo = V(*lo); size = np.ceil((V(*hi) - lo) / step).astype(int) + 1
    g = np.stack(np.meshgrid(*[lo[i] + np.arange(size[i]) * step for i in range(3)], indexing='ij'), -1).reshape(-1, 3); far, i = t.query(g, 5, workers=2)
    way = np.einsum('ijk,ijk->ij', g[:, None] - pts[i], n[i]); w = 1 / (far + 1e-4) ** 2; s = np.sign((way * w).sum(1)); near = np.abs(way[:, 0]); d = np.where(far[:, 0] < step * 1.2, near, far[:, 0]) * s
    return Solid(lo, step, d.reshape(size))

class Mould:
    """look: for human.shape. legs, arms, trunk, wide, head, hands, feet: how much longer or bigger than life. thick: of arms and legs."""
    def __init__(self, look, legs=1.06, arms=1.03, trunk=0.95, wide=1.06, head=1.16, hands=1.16, feet=1.08, thick=1.0, chest=1.0, waist=1.0):
        P = H.shape({**dict(eth={'asian': .5, 'caucasian': .5}, height=.6, tall=1.0, ideal=1.0), **look})[:COUNT]; Pj = H.shape({**dict(eth={'asian': .5, 'caucasian': .5}, height=.6, tall=1.0, ideal=1.0), **look})
        j = lambda b, e='head': H.joint(Pj, b, e); X = V(1, 0, 0); src, dst = {}, {}
        th = (j('upperleg01.L') + j('upperleg01.R')) / 2; hip0 = V(0, th[1] + .02, th[2]); belly0 = j('spine03'); chest0 = j('spine02') * .55 + j('spine01') * .45; neck0 = j('neck01') + V(0, -.004, 0); head0 = V(0, j('head')[1] - .012, j('head')[2] - .006)
        L = lambda a, b: float(np.linalg.norm(a - b)); wr, f1, f2 = j('wrist.L'), j('finger3-1.L'), j('finger3-2.L')
        thigh = L(j('upperleg01.L'), j('lowerleg01.L')) * legs; shin = L(j('lowerleg01.L'), j('foot.L')) * legs; ankle = j('foot.L')[1] * feet * 1.02; uarm = L(j('upperarm01.L'), j('lowerarm01.L')) * arms; farm = L(j('lowerarm01.L'), wr) * arms; hand = (L(wr, f1) + L(f1, f2) + L(f2, j('finger3-3.L', 'tail'))) * hands / 2.8; foot = L(j('foot.L') * V(1, 0, 1), j('toe2-1.L') * V(1, 0, 1)) * feet / .75
        hip = ankle + shin + thigh + .02; up = lambda y: hip + (y - hip0[1]) * trunk
        d = dict(hip=hip, belly=up(belly0[1]), chest=up(chest0[1]), neck=up(neck0[1]), head=up(neck0[1]) + (head0[1] - neck0[1]) * 1.0, wide=j('upperarm01.L')[0] * wide, uarm=uarm, farm=farm, legw=abs(j('upperleg01.L')[0]) * wide * .92, thigh=thigh, shin=shin, hand=hand, foot=foot)
        top = d['head'] + (P[:, 1].max() - head0[1]) * head; k = 1.0 / top; self.dim = {q: v * k for q, v in d.items()}; self.k = k; d = self.dim; sh = d['neck'] - .035
        # From each bone of the human to the same one of the figure.
        self.names = ('hip', 'belly', 'chest', 'neck', 'head') + tuple(b + n for n in 'rl' for b in ('uarm', 'farm', 'hand', 'fing', 'tips')) + tuple(b + n for n in 'rl' for b in ('thigh', 'shin', 'foot', 'toe')); M = {}
        def seg(name, a, e, ref, a2, e2, ref2, fat): A, B = axes(e - a, ref), axes(e2 - a2, ref2); s = L(e2, a2) / L(e, a); M[name] = (B @ np.diag([fat * k, s, fat * k]) @ A.T, a, a2)
        up_ = V(0, 1, 0); fw = V(0, 0, 1); row = [('hip', hip0, 0), ('belly', belly0, waist), ('chest', chest0, chest), ('neck', neck0, 1.0)]; ends = [belly0, chest0, neck0, head0]; tops = [d['hip'], d['belly'], d['chest'], d['neck'], d['head']]
        for i, (n, a, w) in enumerate(row): f_ = {'hip': wide, 'belly': waist, 'chest': wide * chest, 'neck': 1.0}[n]; M[n] = (np.diag([f_ * k, (tops[i + 1] - tops[i]) / (ends[i][1] - a[1]), k * {'chest': chest}.get(n, 1.0)]), a, V(0, tops[i], 0))
        M['head'] = (np.eye(3) * head * k, head0, V(0, d['head'], 0))
        for n, s, t in (('l', 1, '.L'), ('r', -1, '.R')):
            q = lambda b, e='head': j(b + t, e); a, b, c, f1, f2, f3 = q('upperarm01'), q('lowerarm01'), q('wrist'), q('finger3-1'), q('finger3-2'), q('finger3-3', 'tail'); inner = (c - b) - (b - a) * ((c - b) @ (b - a)) / ((b - a) @ (b - a)); thumb = q('finger2-1') - q('finger5-1'); x = d['wide']; A = V(s * x, sh, 0); B = A + V(s * d['uarm'], 0, 0); C = B + V(s * d['farm'], 0, 0); h = d['hand']
            seg('uarm' + n, a, b, inner, A, B, fw, thick); seg('farm' + n, b, c, thumb * .7 + inner / np.linalg.norm(inner) * .03, B, C, fw, thick); seg('hand' + n, c, f1, thumb, C, C + V(s * h * 1.15, 0, 0), fw, hands); seg('fing' + n, f1, f2, thumb, C + V(s * h * 1.15, 0, 0), C + V(s * h * 1.95, 0, 0), fw, hands); seg('tips' + n, f2, f3, thumb, C + V(s * h * 1.95, 0, 0), C + V(s * h * 2.8, 0, 0), fw, hands)
            lx = d['legw']; y = d['hip'] - .02; a, b, c, e = q('upperleg01'), q('lowerleg01'), q('foot'), q('toe2-1'); A = V(s * lx, y, 0); B = A - V(0, d['thigh'], 0); C = B - V(0, d['shin'], 0); seg('thigh' + n, a, b, fw, A, B, fw, thick); seg('shin' + n, b, c, fw, B, C, fw, thick)
            go = (e - c) * V(1, 0, 1); turn = axes(up_, go); flat = np.eye(3) @ turn.T; M['foot' + n] = (np.diag([feet * k, C[1] / c[1], feet * k]) @ flat, c, C); M['toe' + n] = M['foot' + n]
        W = shares(self.names); Q = np.zeros((COUNT, 3))
        for i, n in enumerate(self.names):
            m, a, a2 = M[n]; Q += W[:, i:i + 1] * ((P - a) @ m.T + a2)
        self.v, self.w, self.map = Q, W, M; self.tree = cKDTree(Q); self.eye = [(M['head'][0] @ (j('eye' + t) - head0) + V(0, d['head'], 0)) for t in ('.R', '.L')]
        r = d['wide'] + d['uarm'] + d['farm'] + .05; key = hashlib.md5(json.dumps([look, legs, arms, trunk, wide, head, hands, feet, thick, chest, waist, 3], sort_keys=True).encode()).hexdigest(); kept = pathlib.Path(tempfile.gettempdir() if 'KEEP' not in os.environ else os.environ['KEEP']) / f'mould_{key}.npz'
        if kept.exists(): z = np.load(kept); self.body = Solid(z['lo'], .0062, z['d'])
        else: self.body = solid(Q, QUADS, (-r, -.02, -.16), (r, 1.0, .20), .0062); np.savez(kept, lo=self.body.lo, d=self.body.d)
    def weigh(self, p, names, k=6):
        far, i = self.tree.query(p, k, workers=2); g = 1 / (far + .004) ** 2; w = (self.w[i] * (g / g.sum(1, keepdims=True))[..., None]).sum(1); out = np.zeros((len(p), len(names)))
        for a, n in enumerate(self.names): out[:, names.index(n)] = w[:, a]
        return out
