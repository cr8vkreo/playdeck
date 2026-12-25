# The CC0 human (MakeHuman base mesh) shaped into basketball players.
# DATA is the folder makehuman/data of github.com/makehumancommunity/makehuman.
import os, json, functools, numpy as np
DATA = os.environ.get("MAKEHUMAN", "/home/user/makehumancommunity/makehuman/makehuman/data")

def load_obj(path):
    v, vt, faces, group = [], [], {}, "body"
    for line in open(path, encoding="utf8", errors="ignore"):
        p = line.split()
        if not p: continue
        if p[0] == "v": v.append([float(c) for c in p[1:4]])
        elif p[0] == "vt": vt.append([float(c) for c in p[1:3]])
        elif p[0] == "g": group = p[1]
        elif p[0] == "f": faces.setdefault(group, []).append([tuple(int(c or 0) - 1 for c in q.split("/")[:2]) for q in p[1:]])
    return np.array(v), np.array(vt), faces

BASE, UV, FACES = load_obj(DATA + "/3dobjs/base.obj")
RIG = json.load(open(DATA + "/rigs/default.mhskel"))
WEIGHTS = json.load(open(DATA + "/rigs/default_weights.mhw"))["weights"]

@functools.lru_cache(None)
def target(name):
    i, d = [], []
    for line in open(f"{DATA}/targets/{name}.target"):
        if line[0] == "#": continue
        p = line.split()
        if len(p) == 4: i.append(int(p[0])); d.append([float(c) for c in p[1:]])
    return np.array(i, int), np.array(d).reshape(-1, 3)

def blend(e, names): return [(names[0], 1 - e * 2), (names[1], e * 2)] if e < 0.5 else [(names[1], 2 - e * 2), (names[2], e * 2 - 1)]

# look: {eth: {african: 1}, muscle, weight, height (0..1), ideal, mods: {name: w}, tall: metres, sex}
def shape(look):
    P = BASE.copy()
    def add(name, w):
        if abs(w) < 1e-4: return
        i, d = target(name); P[i] += d * w
    sex = look.get("sex", "male")
    for e, w in look["eth"].items(): add(f"macrodetails/{e}-{sex}-young", w)
    for m, mw in blend(look["muscle"], ["minmuscle", "averagemuscle", "maxmuscle"]):
        for n, nw in blend(look["weight"], ["minweight", "averageweight", "maxweight"]):
            if mw * nw < 1e-4: continue
            add(f"macrodetails/universal-{sex}-young-{m}-{n}", mw * nw)
            h = look.get("height", 0.5) * 2 - 1
            add(f"macrodetails/height/{sex}-young-{m}-{n}-" + ("minheight" if h < 0 else "maxheight"), mw * nw * abs(h))
            q = look.get("ideal", 0.6)
            add(f"macrodetails/proportions/{sex}-young-{m}-{n}-idealproportions", mw * nw * q)
    for name, w in look.get("mods", {}).items():
        for n in ([name.replace("*", s) for s in "lr"] if "*" in name else [name]): add(n, w)
    ground = P[:13380, 1].min()
    k = look["tall"] / (P[:13380, 1].max() - ground)
    P = P - np.array([0, ground, 0])
    return P * k

def joint(P, bone, end="head"): return P[RIG["joints"][RIG["bones"][bone][end]]].mean(0)

# ---- Our own, smaller skeleton. name: (parent, joint it turns about, the bones it stands for)
def both(name, parent, at, takes):
    out = {}
    for s, t in (("L", ".L"), ("R", ".R")):
        p = parent if parent in ("hips", "chest") else parent + s
        out[name + s] = (p, at + t, [q + t for q in takes])
    return out
BONES = {
    "hips": (None, "root", ["root", "spine05", "pelvis.L", "pelvis.R"]),
    "spine": ("hips", "spine04", ["spine04", "spine03"]),
    "chest": ("spine", "spine02", ["spine02", "spine01", "breast.L", "breast.R"]),
    "neck": ("chest", "neck01", ["neck01", "neck02", "neck03"]),
    "head": ("neck", "head", ["head"])}
for n in ("L", "R"):
    b = {**both("clav", "chest", "clavicle", ["clavicle", "shoulder01"]), **both("arm", "clav", "upperarm01", ["upperarm01"]), **both("armt", "arm", "upperarm02", ["upperarm02"]),
         **both("fore", "armt", "lowerarm01", ["lowerarm01"]), **both("foret", "fore", "lowerarm02", ["lowerarm02"]), **both("hand", "foret", "wrist", ["wrist", "metacarpal1", "metacarpal2", "metacarpal3", "metacarpal4"]),
         **both("thumb", "hand", "finger1-1", ["finger1-1"]), **both("thumbt", "thumb", "finger1-2", ["finger1-2", "finger1-3"]),
         **both("fing", "hand", "finger3-1", [f"finger{k}-1" for k in "2345"]), **both("fingt", "fing", "finger3-2", [f"finger{k}-{j}" for k in "2345" for j in "23"]),
         **both("thigh", "hips", "upperleg01", ["upperleg01", "upperleg02"]), **both("shin", "thigh", "lowerleg01", ["lowerleg01", "lowerleg02"]), **both("foot", "shin", "foot", ["foot"]),
         **both("toe", "foot", "toe2-1", [f"toe{k}-{j}" for k in "12345" for j in "123"])}
    BONES.update({k: v for k, v in b.items() if k.endswith(n)})
NAMES = list(BONES)
OWNER = {}
for k, (_, _, takes) in BONES.items():
    for q in takes: OWNER[q] = NAMES.index(k)

def weights(count=len(BASE)):
    W = np.zeros((count, len(NAMES)))
    for bone, list_ in WEIGHTS.items():
        q = bone
        while q not in OWNER:
            q = RIG["bones"][q]["parent"]
        for v, w in list_: W[v, OWNER[q]] += w
    s = W.sum(1, keepdims=True); W[s[:, 0] == 0, NAMES.index("head" if "head" in NAMES else "Head")] = 1
    return W / np.maximum(W.sum(1, keepdims=True), 1e-9)

def joints(P):
    out = np.array([joint(P, BONES[n][1]) for n in NAMES])
    return out
# Where a bone ends, for the ones that matter when motion is carried over.
def tips(P):
    t = {"head": P[:13380][P[:13380, 1].argmax()]}
    for s in "LR":
        t["hand" + s] = joint(P, "finger3-1." + s); t["fingt" + s] = joint(P, "finger3-3." + s, "tail"); t["toe" + s] = joint(P, "toe2-3." + s, "tail"); t["thumbt" + s] = joint(P, "finger1-3." + s, "tail")
    return t

def body_faces(): return FACES["body"]
