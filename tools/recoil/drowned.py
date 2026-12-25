# The drowned of Halcyon Pier: people from public-domain parts (MakeHuman, CC0; see tools/people/tailor.py), thinned
# down to one light mesh and one picture each, with a jaw that opens and hands bent like claws.
#   ASSETS=.../assets MAKEHUMAN=.../data drowned.py make WORK          the full people, into a scratch folder
#   (then tools/lantern/lods.gd over WORK/*.txt)
#   ASSETS=... MAKEHUMAN=... drowned.py pack WORK OUT                   -> OUT/NAME.txt, OUT/NAME.jpg
import sys, os, json, base64, zlib, numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)) + "/../people")
import tailor as T
from PIL import Image, ImageFilter
from scipy import ndimage as ND
from scipy.spatial.transform import Rotation as R
H = T.H; B = T.B
B["jaw"] = ("Head", "jaw", ["jaw", "special04", "oris01", "oris02", "oris06.L", "oris06.R", "oris07.L", "oris07.R", "tongue00"])
H.BONES = B; H.NAMES = T.NAMES = list(B); H.OWNER = {q: T.NAMES.index(k) for k, v in B.items() for q in v[2]}; T.WB = H.weights()
THIN = {"cheek/*-cheek-volume-decr": .9, "cheek/*-cheek-bones-incr": .8, "neck/neck-scale-horiz-decr": .5, "eyes/*-eye-scale-incr": .45, "mouth/mouth-scale-horiz-incr": .4, "armslegs/*-hand-scale-incr": .7, "armslegs/*-hand-fingers-length-incr": .9}
CAST = {
 "hand": dict(eth={"caucasian": 1}, muscle=.45, weight=.22, height=.6, tall=1.82, skin="old_caucasian_male", wear="male_worksuit01", tint=(.52, .60, .72), shoes="01", hair=None, scalp=.35, beard=.7, old=.8, mods={**THIN, "head/head-rectangular": .7}),
 "lad": dict(eth={"caucasian": .6, "african": .4}, muscle=.40, weight=.20, height=.5, tall=1.76, skin="young_caucasian_male", wear="male_casualsuit06", tint=(.9, .84, .72), shoes="03", hair="short04", old=.35, mods={**THIN, "head/head-oval": .6}),
 "band": dict(eth={"caucasian": .5, "asian": .5}, muscle=.40, weight=.18, height=.6, tall=1.88, skin="middleage_caucasian_male", wear="toigo_suit_with_jacket_and_bowtie", tint=(.60, .16, .15), shoes="03", hair="short02", old=.7, mods={**THIN, "head/head-invertedtriangular": .7, "nose/nose-hump-incr": .5}),
 "dancer": dict(sex="female", eth={"caucasian": 1}, muscle=.40, weight=.22, height=.5, tall=1.69, skin="middleage_caucasian_female", wear="aethelraed_flapper_dress", tint=(.34, .66, .62), shoes=None, hair="toigo_curled_under_bob", old=.55, mods={**THIN, "head/head-oval": .5}),
 "diver": dict(eth={"caucasian": 1}, muscle=.95, weight=.90, height=.8, tall=2.06, skin="old_caucasian_male", wear="male_worksuit01", tint=(.86, .74, .50), shoes="01", hair=None, scalp=.0, beard=.3, old=.8, mods={**THIN, "torso/torso-scale-horiz-incr": .6, "neck/neck-scale-horiz-incr": .8, "neck/neck-scale-horiz-decr": 0.}),
}
KIND = dict(skin=0, cloth=1, shoes=2, hair=3, eyes=4, brows=5, teeth=6, brass=7)
def load(p):
    f = open(p); h = json.loads(f.readline()); f.readline(); b = zlib.decompress(base64.b64decode(f.readline())); g = lambda r, t: np.frombuffer(b, t, r[1] if len(r) > 1 else 0, r[0]); out = []
    whole = lambda v: int(v) if isinstance(v, float) and v == int(v) else [whole(q) for q in v] if isinstance(v, list) else v
    for d in h["parts"]:
        d = {a: v if a in ("lo", "hi") else whole(v) for a, v in d.items()}; n = d["n"]; lo, hi = np.array(d["lo"]), np.array(d["hi"]); V = np.frombuffer(b, "<u2", n * 3, d["p"][0]).reshape(-1, 3) / 65535 * (hi - lo) + lo; N = np.frombuffer(b, "i1", n * 3, d["nn"][0]).reshape(-1, 3) / 127; uv = np.frombuffer(b, "<i2", n * 2, d["uv"][0]).reshape(-1, 2) / 16384
        bo = np.frombuffer(b, "u1", n * 4, d["b"][0]).reshape(-1, 4); w = np.frombuffer(b, "<u2", n * 4, d["w"][0]).reshape(-1, 4) / 65535; c = np.frombuffer(b, "u1", n * 4, d["c"][0]).reshape(-1, 4) / 255; W = np.zeros((n, len(h["bones"]))); np.put_along_axis(W, bo.astype(int), 0, 1)
        for k in range(4): W[np.arange(n), bo[:, k]] += w[:, k]
        F = [np.frombuffer(b, "<u2", d["f"][1], d["f"][0]).reshape(-1, 3).astype(int)] + [np.frombuffer(b, "<u2", l[1], l[0]).reshape(-1, 3).astype(int) for l in d.get("lod", [])]; out.append([d["kind"], V, N, uv, F, W, c])
    return h, out
def claws(h, parts, much=.42):                      # the fingers half closed for good, and carried by the hand from then on
    nm = [b[0] for b in h["bones"]]; J = np.array(h["joints"]); up = [int(b[1]) for b in h["bones"]]; turn = {}
    for s in "lr":
        row = J[nm.index("f21_" + s)] - J[nm.index("f51_" + s)]; row /= np.linalg.norm(row)
        for f in "12345":
            a = J[nm.index(f"f{f}1_{s}")]; tip = np.array(h["tips"][f"f{f}3_{s}"]); al = (tip - a) / np.linalg.norm(tip - a); hinge = np.cross(np.cross(al, row), al); hinge /= np.linalg.norm(hinge); hinge *= 1 if s == "r" else -1
            for j, k in ((1, .35), (2, 1.35), (3, 1.0)): turn[nm.index(f"f{f}{j}_{s}")] = hinge * k * much * (.5 if f == "1" else 1) * (1 + .25 * np.sin(int(f) * 2.1 + (s == "l")))
    G = [None] * len(nm)
    for i in range(len(nm)):
        L = np.eye(4); L[:3, 3] = J[i] - (J[up[i]] if up[i] >= 0 else 0)
        if i in turn: L[:3, :3] = R.from_rotvec(turn[i]).as_matrix()
        G[i] = (G[up[i]] if up[i] >= 0 else np.eye(4)) @ L
    M = np.stack([g @ np.block([[np.eye(3), -J[i][:, None]], [np.zeros((1, 3)), np.ones((1, 1))]]) for i, g in enumerate(G)])
    for p in parts: X = np.einsum("vb,bij->vij", p[5], M); p[1] = np.einsum("vij,vj->vi", X[:, :3, :3], p[1]) + X[:, :3, 3]; n = np.einsum("vij,vj->vi", X[:, :3, :3], p[2]); p[2] = n / np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-9)
def noise(n, s, seed): r = np.random.default_rng(seed); a = ND.gaussian_filter(r.normal(size=(n, n)), s, mode="wrap"); return (a - a.min()) / np.ptp(a)
def dead(im, seed, face=True):                      # what the sea does to skin
    a = np.asarray(im.convert("RGB")).astype(float) / 255; n = a.shape[0]; L = a.mean(2, keepdims=True); a = L * .74 + a * .26; a *= np.array([.80, .93, .86]) * .60
    big, mid, fine = noise(n, n / 22, seed), noise(n, n / 70, seed + 1), noise(n, n / 300, seed + 2); v = np.abs(noise(n, n / 60, seed + 5) - .5); vein = np.clip(1 - v / .010, 0, 1) * np.clip((big - .42) * 5, 0, 1); vein = ND.gaussian_filter(vein, .8)
    a = a * (.72 + .5 * big[..., None]) ; bruise = np.clip((mid - .56) * 6, 0, 1)[..., None]; a = a * (1 - .55 * bruise) + np.array([.12, .10, .13]) * .55 * bruise; a = a * (1 - .5 * vein[..., None]) + np.array([.10, .16, .20]) * .5 * vein[..., None]
    rot = np.clip((mid * .5 + fine * .5 - .66) * 9, 0, 1)[..., None]; a = a * (1 - .75 * rot) + np.array([.10, .03, .025]) * .75 * rot; bar = np.clip((fine - .74) * 16, 0, 1)[..., None] * (big[..., None] < .45); a = a * (1 - bar) + np.array([.42, .42, .36]) * bar; return a
def soaked(im, tint, seed, plain=True):
    a = np.asarray(im.convert("RGB")).astype(float) / 255; n = a.shape[0]; L = a.mean(2); med = np.median(L); f = (L / max(med, .05)) ** .8; big, mid, fine = noise(n, n / 14, seed), noise(n, n / 50, seed + 1), noise(n, n / 260, seed + 2)
    c = np.array(tint) * .46 * np.clip(f, .25, 1.7)[..., None]; c = c * .8 + a * .10 + .0; c *= (.55 + .75 * big)[..., None]; weed = np.clip((mid - .58) * 7, 0, 1)[..., None]; c = c * (1 - .7 * weed) + np.array([.085, .105, .045]) * .7 * weed
    salt = np.clip((fine * .6 + mid * .4 - .64) * 12, 0, 1)[..., None] * .5; c = c * (1 - salt) + np.array([.46, .47, .41]) * salt; rust = np.clip((noise(n, n / 40, seed + 9) - .68) * 9, 0, 1)[..., None] * .8; c = c * (1 - rust) + np.array([.20, .035, .025]) * rust; return c
PLACE = dict(skin=(0, 0, 1024, 1024), cloth=(1024, 0, 768, 768), hair=(1024, 768, 256, 256), shoes=(1280, 768, 256, 256), eyes=(1536, 768, 128, 128), plain=(1792, 0, 256, 256))
def atlas(who, k, seed):
    A = np.zeros((1024, 2048, 3)) + .02; put = lambda n, a: A.__setitem__((slice(PLACE[n][1], PLACE[n][1] + PLACE[n][3]), slice(PLACE[n][0], PLACE[n][0] + PLACE[n][2])), np.clip(a, 0, 1)); pic = lambda n, s: Image.open(T.find(n)).convert("RGB").resize((s, s), Image.LANCZOS)
    put("skin", dead(pic("skin_" + k["skin"], 1024), seed)); put("cloth", soaked(pic("outfit_" + k["wear"], 768), k["tint"], seed + 20))
    if k["shoes"]: put("shoes", soaked(pic("outfit_shoes" + k["shoes"], 256), (.24, .19, .15), seed + 40))
    if k["hair"]: im = np.asarray(Image.open(T.find("hair_" + k["hair"])).convert("RGBA").resize((256, 256), Image.LANCZOS)).astype(float) / 255; put("hair", np.stack([im[..., :3].mean(2), im[..., 3], im[..., 3] * 0], -1))
    e = np.asarray(pic("eyes_ice", 128)).astype(float) / 255; put("eyes", e.mean(2, keepdims=True) * np.array([.95, 1., .92])); big = noise(256, 9, seed + 60); put("plain", (.35 + .6 * big)[..., None] * np.ones(3)); return A
def lathe(prof, at, axis=(0, 1, 0), n=26, code=7, bone="Head"):
    ax = np.array(axis, float); ax /= np.linalg.norm(ax); x = np.cross(ax, [0, 0, 1.] if abs(ax[2]) < .9 else [1., 0, 0]); x /= np.linalg.norm(x); y = np.cross(ax, x); a = np.linspace(0, 2 * np.pi, n + 1); P = np.array(prof); m = len(P)
    V = np.array(at) + P[:, 1][:, None, None] * ax + P[:, 0][:, None, None] * (np.cos(a)[None, :, None] * x + np.sin(a)[None, :, None] * y); i = np.arange((m - 1) * (n + 1)).reshape(m - 1, n + 1)[:, :-1].ravel(); F = np.concatenate([np.stack([i, i + 1, i + n + 2], 1), np.stack([i, i + n + 2, i + n + 1], 1)])
    V = V.reshape(-1, 3); N = T.C.normals(V, F); c = V.reshape(m, n + 1, 3).mean(1, keepdims=True); mid = np.array(at) + ax * P[:, 1].mean()
    if ((V - mid) * N).sum() < 0: N = -N; F = F[:, ::-1]
    q = N.reshape(m, n + 1, 3); s = q[:, 0] + q[:, -1]; s /= np.maximum(np.linalg.norm(s, axis=1, keepdims=True), 1e-9); q[:, 0] = q[:, -1] = s; uv = np.stack([np.tile(a / 6.2832, m), np.repeat(np.linspace(0, 1, m), n + 1)], 1); return V, q.reshape(-1, 3), uv, F, bone, code
def helmet(h):                                      # an old diver's: a copper ball, four round windows with bars, a breastplate
    nm = [b[0] for b in h["bones"]]; J = np.array(h["joints"]); c = J[nm.index("Head")] + [0, .085, .025]; out = []; t = np.linspace(-1.02, np.pi / 2, 18); out.append(lathe([[.178 * np.cos(q), .195 * np.sin(q)] for q in t[:-1]] + [[.001, .196]], c, n=30)); out.append(lathe([[.150, -.185], [.182, -.182], [.188, -.165], [.182, -.148], [.155, -.146]], c, n=30))
    for d, r in (((0, .02, 1), .068), ((1, .05, .25), .055), ((-1, .05, .25), .055), ((0, .9, .75), .045)):
        d = np.array(d, float); d /= np.linalg.norm(d); out.append(lathe([[r, .155], [r + .016, .160], [r + .020, .186], [r + .012, .204], [r - .002, .206], [r - .006, .192]], c, d, 20)); out.append(lathe([[r - .004, .190], [r * .5, .194], [.001, .195]], c, d, 16, 8))
        s = np.cross(d, [0, 1, 0]); s /= np.linalg.norm(s); u = np.cross(s, d)
        for v in (s, u): out.append(lathe([[.006, -r], [.006, r]], c + d * .203, v, 6))
    ch = J[nm.index("spine_03")] + [0, .075, .022]; k = lathe([[.105, .115], [.14, .100], [.19, .062], [.232, .010], [.246, -.050], [.240, -.058], [.225, -.050]], ch, n=30, bone="spine_03"); k[0][:, 2] = ch[2] + (k[0][:, 2] - ch[2]) * .74; out.append(k)
    for i in range(8): a = i * np.pi / 4 + .39; p = ch + [np.cos(a) * .225, -.012, np.sin(a) * .225 * .74]; out.append(lathe([[.012, 0], [.012, .016], [.001, .020]], p, (np.cos(a) * .4, 1, np.sin(a) * .4), 8, bone="spine_03"))
    return out
MOST = dict(skin=4400, cloth=3600, shoes=1100, hair=1000, eyes=90, brows=100, teeth=1500)      # triangles
def pack(work, out, only=()):
    os.makedirs(out, exist_ok=True)
    for i, (who, k) in enumerate(CAST.items()):
        if only and who not in only: continue
        h, parts = load(f"{work}/{who}.txt"); nm = [b[0] for b in h["bones"]]
        # teeth: they come with the mouth, half of them on the jaw
        look = {"sex": "male", "ideal": .6, **k}; P = T.shape(look); X, v, t, f, W, _, _ = T.proxy("teeth_teeth_shape03", P); parts.append(["teeth", X[v], T.C.normals(X, v[f])[v], t * 0 + .5, [f[:, ::-1]], W[v], np.ones((len(v), 4))])
        p = parts[-1]; g = np.unique(np.round(p[1] / .0068).astype(int), axis=0, return_inverse=True)[1].ravel(); m = g.max() + 1; mean = lambda a: np.stack([np.bincount(g, a[:, j], m) for j in range(a.shape[1])], 1) / np.bincount(g, minlength=m)[:, None]; f = g[p[4][0]]; f = f[(f[:, 0] != f[:, 1]) & (f[:, 1] != f[:, 2]) & (f[:, 0] != f[:, 2])]; f = np.unique(f, axis=0); parts[-1] = ["teeth", mean(p[1]), mean(p[2]), mean(p[3]), [f], mean(p[5]), mean(p[6])]
        claws(h, parts); main = [n for n in nm if not (n[0] == "f" and n[1].isdigit()) and not n.startswith("lowtwist")]; to = np.array([main.index(n if n in main else ("hand_" if n[0] == "f" else "lowerarm_") + n[-1]) for n in nm]); Vs, Ns, Us, Fs, Ws, Cs = [], [], [], [], [], []; at = 0; r = np.random.default_rng(i)
        for kind, V, N, uv, F, W, c in parts:
            if who == "diver" and kind in ("hair", "brows"): continue
            F = next((f for f in F if len(f) <= MOST[kind]), F[-1])
            if kind == "skin" and who == "diver": F = F[~(V[F][:, :, 1] > np.array(h["joints"])[nm.index("Head")][1] + .02).any(1)]
            use, inv = np.unique(F, return_inverse=True); V, N, uv, W, c = V[use], N[use], uv[use], W[use], c[use]; F = inv.reshape(-1, 3); W2 = np.zeros((len(V), len(main))); np.add.at(W2.T, to, W.T); x, y, w, hh = PLACE[{"brows": "plain", "teeth": "plain"}.get(kind, kind)]; m = 3
            uv = (np.clip(uv, 0, 1) if kind != "cloth" else uv - np.floor(uv.mean(0))); uv = np.clip(uv, 0, 1) * [w - 2 * m, hh - 2 * m] + [x + m, y + m]; uv = uv / [2048, 1024]; low = np.clip(1 - V[:, 1] / .75, 0, 1) ** 1.3; hairy = np.clip(c[:, 1] * k.get("beard", 0) + c[:, 2] * k.get("scalp", 0), 0, 1) if kind == "skin" else np.zeros(len(V))
            print("  ", kind, len(F), end=""); Vs.append(V); Ns.append(N); Us.append(uv); Fs.append(F + at); Ws.append(W2); Cs.append(np.stack([c[:, 0], np.full(len(V), KIND[kind] / 10), hairy, low], 1)); at += len(V)
        if who == "diver":
            for V, N, uv, F, bone, code in helmet(h):
                W2 = np.zeros((len(V), len(main))); W2[:, main.index(bone)] = 1; x, y, w, hh = PLACE["plain"]; Vs.append(V); Ns.append(N); Us.append((np.clip(uv, .02, .98) * [w, hh] + [x, y]) / [2048, 1024]); Fs.append(F[:, ::-1] + at); Ws.append(W2); Cs.append(np.tile([.9, code / 10, 0, 0], (len(V), 1))); at += len(V)
        V, N, U, F, W, C = map(np.concatenate, (Vs, Ns, Us, Fs, Ws, Cs)); sh = T.Sheet(); d = T.surface(sh, V, N, U, F[:, ::-1], W, C); J = np.array(h["joints"]); par = lambda n: main.index(B[n][0]) if B[n][0] else -1
        d["n"] = len(V); head = {"bones": [[n, par(n)] for n in main], "joints": [J[nm.index(n)].round(5).tolist() for n in main], "ground": h["ground"], "tall": k["tall"], "parts": [{"kind": "all", **d}]}; data = b"".join(sh.b)
        open(f"{out}/{who}.txt", "w").write(json.dumps(head, separators=(",", ":")) + "\n" + str(len(data)) + "\n" + base64.b64encode(zlib.compress(data, 9)).decode() + "\n"); Image.fromarray((np.clip(atlas(who, k, i * 100 + 7), 0, 1) * 255).astype(np.uint8)).save(f"{out}/{who}.jpg", quality=84); print(who, len(F), "triangles", len(V), "points", os.path.getsize(f"{out}/{who}.txt") // 1024, "KB", os.path.getsize(f"{out}/{who}.jpg") // 1024, "KB")
if __name__ == "__main__":
    if sys.argv[1] == "make":
        os.makedirs(sys.argv[2], exist_ok=True)
        for who in sys.argv[3:] or CAST: k = dict(CAST[who]); k.setdefault("tone", 1.); k.setdefault("dye", 0.); k.setdefault("eyes", "blue"); k.pop("tint"); T.make(who, k, sys.argv[2])
    else: pack(sys.argv[2], sys.argv[3], sys.argv[4:])
