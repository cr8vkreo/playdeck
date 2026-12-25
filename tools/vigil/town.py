# The drowned town of Vigil, from the jetty to the lighthouse, with its lamplight
# baked in. Writes town.txt (meshes and what is solid) for land.gd and world.gd.
#   python town.py OUT_DIR [draft]
import sys, json, base64, zlib, multiprocessing as mp
import numpy as np
from mason import *
PI = np.pi; t = Town(); R = np.random.default_rng(7)
WARM = (1.0, .60, .26); COLD = (.45, .75, 1.0); marks = dict(lanterns=[], foes=[], items=[], gates=[], notes=[], fogs=[], water=[], flames=[], bosses=[])
def L(x, y, z, *a, **k): t.at(); t.lamp(x, y, z, *a, **k)
def H(x, z, side, w, d, h, y, seed, **k):
    """side: which way it looks: e, w, s, n."""
    t.at(x, y, z, dict(e=PI / 2, w=-PI / 2, s=0, n=PI)[side]); t.house(w, d, h, seed=seed, **k); t.at()
def rail(a, b, y, h=1.0, posts=True, solid=True):
    a, b = np.array(a, float), np.array(b, float); n = np.linalg.norm(b - a); k = max(1, int(n / .55)); keep = t.T, t.yaw; t.at(a[0], y, a[1], np.arctan2(-(b - a)[1], (b - a)[0])); t.box((n / 2, h - .08, 0), (n + .2, .16, .38), STONE, bottom=True); t.box((n / 2, .10, 0), (n + .1, .20, .34), STONE)
    for i in range(k): t.lathe(((i + .5) * n / k, .2, 0), [[.10, 0], [.06, .10], [.11, .30], [.06, .52], [.10, h - .36]], STONE, n=6)
    for x in (0, n): t.box((x, h / 2 + .06, 0), (.46, h + .12, .46), STONE); t.prism((x, h + .12, 0), [[.26, 0], [0, .22]], STONE)
    if solid: t.solid(n / 2, 0, n / 2 + .2, .2, 0, h + 1.2, low=True)
    t.T, t.yaw = keep

# ---- A: the landing, y 1
for z in np.arange(16, .4, -.42): t.box((R.uniform(-.06, .06), .96, z), (4.4 + R.uniform(-.1, .2), .10, .38), WOOD, tuple(np.array([.55, .50, .46]) * R.uniform(.75, 1.1)), bottom=True)
for z in np.arange(15.5, 0, -3.0):
    for x in (-2.1, 2.1): h = R.uniform(1.5, 2.1); t.lathe((x, -1.5, z), [[.17, 0], [.16, h + 1.4], [.10, h + 1.5], [0, h + 1.5]], WOOD, (.45, .40, .37), n=8)
    t.box((0, .84, z), (4.3, .16, .2), WOOD, (.4, .36, .34), bottom=True)
t.solid(0, 8, 2.2, 8.2, -2, 1.0)
t.slab(0, -7, 26, 14, 1.0, edge=True); marks['start'] = [0, 1, 12.5]
rail((-13, -.2), (-2.6, -.2), 1.0); rail((2.6, -.2), (13, -.2), 1.0)
marks['lanterns'].append(dict(at=[-4.2, 1, -5.2], name='The Landing'))
def boat(x, y, z, yaw, k=1.0, tilt=.0):
    t.at(x, y, z, yaw); u = np.linspace(-1, 1, 13); v = np.linspace(-1, 1, 9); U, W = np.meshgrid(u, v); b = (1 - np.abs(U) ** 2.6) * .85 * k; hh = .55 + .35 * U ** 2; P = np.stack([U * 2.3 * k, hh * (np.abs(W) ** 1.8) * k + tilt * W * b, W * b], -1); t.grid(P, WOOD, (.42, .36, .33)); t.grid(P + V(0, .04, 0), WOOD, (.36, .31, .28), flip=True)
    for sg in (0, -1): t.tube(P[sg], .045, WOOD, (.5, .44, .4), n=5)
    for x_ in (-.9, .2, 1.1): t.box((x_ * k, .42 * k, 0), (.28, .05, 1.35 * k * (1 - abs(x_ / 2.3) ** 2.6)), WOOD, (.5, .44, .4), bottom=True)
    t.at()
boat(3.4, .05, 9.5, PI / 2 + .06, 1.0); boat(-8.5, 1.05, -2.6, .5, 1.0, .25); t.solid(-8.5, -2.6, 2, .8, 1, 2, low=True, yaw=.5)
for i, (x, z) in enumerate(((7.6, -2.0), (8.5, -2.4), (7.9, -3.0))): t.crate(x, 1, z, .8 if i else .95, .3 * i)
t.crate(8.1, 1.85, -2.45, .7, .5, solid=False); t.barrel(9.7, 1, -2.2); t.barrel(5.9, 1, -1.8); t.barrel(-11, 1, -7.5); [t.lathe((x, 1, -1.1), [[.2, 0], [.16, .1], [.14, .45], [.24, .5], [.22, .62], [0, .66]], IRON, n=10) for x in (-3.4, 3.4)]
H(-11.4, -11.6, 's', 5.6, 7, 6.5, 1, 1, jetty=True); H(-13, -5.8, 'e', 5, 6, 7.5, 1, 2); H(13, -4.6, 'w', 6, 6, 6.6, 1, 3); H(12.4, -11, 'w', 5.6, 6, 8.4, 1, 5); L(5.2, 1, -9.8, 1.2); L(-3.0, 1, 1.0, .8); t.tree(-7.4, 1, -10.5, 5.5, 4)
marks['notes'] += [dict(at=[0, 1, 8.0], text='move'), dict(at=[0, 1, -1.5], text='camera'), dict(at=[-1.8, 1, -9.5], text='attack'), dict(at=[1.7, 1, -12.6], text='guard')]
t.wall((-8.4, -14), (-3.6, -14), 4.6, .8, BRICK, plinth=.5, y=1, cornice=.2); t.wall((3.6, -14), (9.4, -14), 4.6, .8, BRICK, plinth=.5, y=1, cornice=.2)
for x in (-3.9, 3.9): t.box((x, 3.6, -14), (1.0, 5.2, 1.2), BRICK, solid=True); t.pinnacle(x, 6.2, -14, 2.2, .42)
L(-3.9, 4.0, -13.3, .9, kind='wall'); L(3.9, 4.0, -13.3, .9, kind='wall')

# ---- B: Ferry Street, up from 1 to 5
t.slab(0, -17, 8, 6, 1.0, edge=False); t.steps(0, -20, -24, 8, 1, 3, side=False); t.slab(0, -31, 8, 14, 3.0, edge=False); t.steps(0, -38, -42, 8, 3, 5, side=False); t.slab(0, -46, 8, 8, 5.0, edge=False)
for i, (z, w, h, y) in enumerate(((-16.9, 5.6, 9.5, 1), (-22.8, 6.0, 9.6, 1.6), (-34.6, 5.4, 8.6, 3), (-40.6, 6.4, 8.8, 3.6), (-46.8, 5.8, 9.6, 5))): H(-4, z, 'e', w, 8, h, y, 11 + i)
for i, (z, w, h, y) in enumerate(((-17.2, 6.2, 8.4, 1), (-23.4, 6.0, 10.8, 1.6), (-29.4, 5.8, 8.6, 3), (-35.4, 6.0, 10.4, 3), (-41.4, 5.8, 9.0, 3.6), (-47.2, 5.6, 8.4, 5))): H(4, z, 'w', w, 8, h, y, 21 + i)
# An alley on the left with a yard at its end.
t.slab(-10, -28.8, 12, 4.4, 3.0, edge=False); t.slab(-19, -28.8, 9, 11, 3.0, edge=False); t.wall((-15, -24), (-15, -26.6), 5, .5, y=3); t.wall((-15, -31), (-15, -34), 5, .5, y=3); t.wall((-23.5, -23.5), (-15, -23.5), 6, .6, y=3, plinth=.4); t.wall((-15, -34.2), (-23.5, -34.2), 6, .6, y=3, plinth=.4); t.wall((-23.4, -34.2), (-23.4, -23.5), 7, .6, y=3, plinth=.4, holes=[(5.4, 1.1, 1.0, 3.0, 'gothic', (DARK, (.1, .13, .17)))])
t.lathe((-19.5, 3, -29), [[1.1, 0], [1.1, .8], [1.25, .86], [1.25, 1.0], [.95, 1.0], [.95, .5], [0, .5]], STONE, n=14); t.post(-19.5, -29, 1.2, 3, 4, low=True); t.tree(-21.6, 3, -25.4, 5.0, 9); L(-16.4, 3, -33.0, 1.1); t.barrel(-22.4, 3, -32.8); t.barrel(-21.6, 3, -33.3); t.crate(-16.2, 3, -24.6, .9, .2)
marks['items'].append(dict(at=[-22.2, 3, -29], what='oil')); marks['foes'] += [dict(kind='husk', at=[-19.8, 3, -26.2], yaw=-1.6, near=6), dict(kind='husk', at=[-20.6, 3, -32.0], yaw=-1.6, near=5)]
for x, y, z in ((-3.2, 1, -19.2), (3.3, 3, -25.4), (-3.3, 3, -33.6), (3.3, 5, -43.4)): L(x, y, z, 1.0) if x < 0 else (t.at(x, y, z, PI), t.lamp(0, 0, 0, 1.0), t.at())
marks['notes'].append(dict(at=[0, 3, -24.8], text='behind')); marks['foes'] += [dict(kind='husk', at=[.6, 1, -18.6], yaw=PI), dict(kind='husk', at=[-1.2, 3, -28.4], yaw=.15), dict(kind='husk', at=[2.3, 3, -31.8], yaw=1.2, sit=True), dict(kind='soldier', at=[0, 3, -36.0], yaw=PI), dict(kind='husk', at=[-2.0, 5, -44.4], yaw=PI)]
t.crate(2.9, 3, -33.0, .8, .4); t.barrel(-3.0, 3, -25.0); t.crate(-3.0, 1, -16.0, .8, .1); t.rubble(2.6, -44.6, 5, 1.0, 9, .5, 3); t.rubble(-2.8, -30.9, 3, .8, 7, .4, 4)
t.wall((-4.2, -50), (4.2, -50), 8.5, 1.4, BRICK, [(4.2, 1.9, 0, 3.2, 'gothic')], y=5, cornice=.3)
for x in (-3.6, 3.6): t.buttress(x, -49.3, 7.5, .9, 1.0, y=5)
t.at(0, 5, -49.3); t.banner(-1.0, 7.8, .02, .9, 2.0, seed=1); t.banner(1.0, 7.8, .02, .9, 2.0, seed=2); t.at()

# ---- C: Tidewell Square, y 5
t.slab(0, -67.5, 38, 35, 5.0)
marks['lanterns'].append(dict(at=[-9.5, 5, -55.0], name='Tidewell Square'))
for i, (x, w, h) in enumerate(((-14.6, 7.4, 10.5), (-7.9, 5.8, 9.0), (8.0, 6.0, 9.6), (14.6, 7.2, 11.6))): H(x, -51.0, 'n', w, 7, h, 5, 41 + i)
for i, (z, w, h) in enumerate(((-55.6, 6.4, 9), (-62.4, 6.6, 11), (-69.2, 6.4, 9.6))): H(18.6, z, 'w', w, 8, h, 5, 51 + i)
for i, (z, w, h) in enumerate(((-55.8, 6.6, 10.4), (-62.6, 6.4, 8.8))): H(-18.6, z, 'e', w, 8, h, 5, 61 + i)
# West side: a gate that opens only from behind.
t.wall((-18.6, -65.9), (-18.6, -84.4), 7.5, .9, BRICK, [(8.3, 1.3, 0, 2.7, 'gothic')], y=5, plinth=.5, cornice=.3); marks['gates'].append(dict(at=[-18.6, 5, -74.2], yaw=PI / 2, w=2.6, h=4.2, id='short', from_=[-1, 0]))
# East side: the sea wall gave way.
rail((18.8, -73), (18.8, -76.5), 5); t.wall((18.8, -72.9), (18.8, -72.4), 5, .9, y=5); t.rubble(17.6, -79.5, 5, 2.4, 22, .9, 5, mat=BRICK, solid=True); t.wall((18.8, -84.6), (18.8, -82.0), 6.5, .9, y=5, top=lambda u: 6.5 - .9 * np.asarray(u) - .4 * np.sin(np.asarray(u) * 3)); t.solid(19.3, -79, .4, 3.4, 5, 8, low=True)
# The well in the middle and its keeper of stone.
t.prism((0, 5, -67), [[3.4, 0], [3.4, .28], [3.0, .28], [3.0, .56], [2.6, .56], [2.6, .62], [2.4, .62]], STONE, 8); t.prism((0, 5, -67), [[2.4, .62], [2.4, 1.35], [2.5, 1.40], [2.5, 1.55], [2.1, 1.55], [2.1, 1.0], [0, 1.0]], STONE, 8); t.prism((0, 5, -67), [[.95, .9], [.95, 1.5], [.72, 1.7], [.72, 2.9], [.98, 3.05], [.98, 3.3], [0, 3.3]], STONE, 4); t.post(0, -67, 2.75, 4, 9); t.post(0, -67, 3.2, 4, 5.4, low=True); marks['statue'] = [0, 8.3, -67]
for a in range(4): q = a * PI / 2 + PI / 4; t.candles(np.cos(q) * 2.75, 5.56, -67 + np.sin(q) * 2.75, 5, .2, a, .5)
for x, z, yw in ((-13.5, -80.2, .15), (-9.0, -81.6, -.1), (10.8, -79.2, .1)):
    t.at(x, 5, z, yw); t.box((0, .85, 0), (2.8, .08, 1.1), WOOD, (.6, .5, .42), bottom=True); [t.box((a * 1.3, .42, b * .45), (.09, .84, .09), WOOD, (.5, .42, .36), top=False) for a in (-1, 1) for b in (-1, 1)]; [t.box((a * 1.35, 1.35 + (b < 0) * .15, b * .6), (.08, 2.7 + (b < 0) * .3, .08), WOOD, (.5, .42, .36)) for a in (-1, 1) for b in (-1, 1)]; u = np.linspace(-1, 1, 9); v = np.linspace(0, 1, 6); U, W = np.meshgrid(u, v); P = np.stack([U * 1.6, 3.05 - W * .4 - .16 * (1 - U ** 2) * np.sin(W * PI), -.75 + W * 1.7], -1); c = tuple(np.array([[.50, .22, .20], [.24, .36, .46], [.52, .42, .24]][int(abs(x)) % 3])); t.grid(P, CLOTH, c, flip=True); t.grid(P - V(0, .02, 0), CLOTH, c); t.crate(.6, 0, .1, .6, .2, solid=False); t.barrel(-.7, 0, .2, .8, solid=False); t.solid(0, 0, 1.5, .7, 0, 2.6, low=True); t.at()
t.tree(12.6, 5, -57.6, 6.5, 12); t.tree(-13.0, 5, -70.0, 6.0, 13); t.barrel(16.8, 5, -72.6); t.crate(16.4, 5, -71.4, .9, .3); t.rubble(9, -73, 5, 1.4, 10, .5, 8)
for x, z, r in ((-6.2, -60.5, 0), (6.8, -60.5, PI), (-7.0, -75.5, 0), (7.2, -75.5, PI)): t.at(x, 5, z, r); t.lamp(0, 0, 0, 1.25); t.at()
marks['foes'] += [dict(kind='soldier', at=[6.2, 5, -65.0], yaw=.2), dict(kind='husk', at=[-11.8, 5, -65.5], yaw=2.0), dict(kind='husk', at=[11.5, 5, -69.0], yaw=.5, sit=True), dict(kind='husk', at=[-10.6, 5, -78.6], yaw=2.8), dict(kind='knight', at=[0, 5, -78.0], yaw=PI)]
marks['items'] += [dict(at=[15.6, 5, -82.0], what='shard'), dict(at=[15.8, 5, -57.4], what='light')]; marks['notes'].append(dict(at=[-2.2, 5, -57.0], text='roll'))
# North: grand steps to the Bell Court, y 7
t.wall((-18.6, -85), (-5.2, -85), 8.5, 1.0, BRICK, [(3.6, .8, 1.6, 4.0, 'gothic', (DARK, (.1, .13, .17))), (8.6, .8, 1.6, 4.0, 'gothic', (GLOW, (.9, .5, .2)))], y=5, plinth=.6, cornice=.3); t.wall((5.2, -85), (18.6, -85), 8.5, 1.0, BRICK, [(4.8, .8, 1.6, 4.0, 'gothic', (GLOW, (.9, .5, .2))), (9.8, .8, 1.6, 4.0, 'gothic', (DARK, (.1, .13, .17)))], y=5, plinth=.6, cornice=.3)
[t.buttress(x, -84.5, 8, .9, 1.3, y=5) for x in (-17.6, -12.1, -6.2, 6.2, 12.6, 17.6)]
t.steps(0, -84.4, -89, 10.4, 5, 7); t.slab(0, -92, 10.4, 6, 7.0); [t.wall((x, -85.2), (x, -95), 6, .7, BRICK, y=6.5) for x in (-5.4, 5.4)]
for x in (-4.6, 4.6): t.box((x, 7.6, -89.6), (.9, 1.3, .9), STONE, solid=True); t.lamp(x, 8.25, -89.6, 1.0, kind='stand', big=1.5)

# ---- D: the Bell Court, round, y 7, middle (0, -113), radius 18
C0 = V(0, 7, -113); ra = 18.0
for r0, r1, m in ((0, 5, COBBLE), (5, 5.6, STONE), (5.6, 12, COBBLE), (12, 12.6, STONE), (12.6, 18.8, COBBLE)):
    r = np.linspace(r0, r1, max(2, int((r1 - r0) / 1.1) + 2)); a = np.linspace(0, 2 * PI, 49); RR, A = np.meshgrid(r, a, indexing='ij'); P = np.stack([np.cos(A) * RR, 0 * A + 7 + (.012 if m == STONE else 0), np.sin(A) * RR - 113], -1); t.grid(P, m, N=V(0, 1, 0), U=P[..., [0, 2]])
t.post(0, -113, 18.9, 2, 7)
n = 20
for i in range(n):
    a0, a1 = (i - .5) * 2 * PI / n, (i + .5) * 2 * PI / n; p, q = [(np.cos(a) * ra, -113 + np.sin(a) * ra) for a in (a1, a0)]; am = i * 2 * PI / n; gap = i in (5, 15); w = np.hypot(p[0] - q[0], p[1] - q[1]); br = 7.5 if i not in (0, 1, 2, 18) else 4.0 - .6 * abs(i % 18 - 1); f = R.uniform(-.5, .5, 3)
    if gap: t.wall(p, q, 8.5, 1.2, BRICK, [(w / 2, 1.8, 0, 3.4, 'gothic')], y=7, cornice=.3)
    else: t.wall(p, q, br, 1.0, BRICK, [(w / 2, 1.25, .9, 2.6, 'gothic', (GLOW, (.55, .30, .13)) if i % 5 == 1 else None if br > 5 else None)] if br > 5 else (), y=7, plinth=.55, cornice=.3 if br > 7 else 0, top=None if br > 7 else (lambda br, f: lambda u: br + f[0] * np.sin(np.asarray(u) * 2.3) + f[1] * np.sin(np.asarray(u) * 5))(br, f))
    x, z = np.cos(a0) * (ra - .5), np.sin(a0) * (ra - .5); keep = t.T; t.at(x, 7, z - 113, -a0 - PI / 2); t.buttress(0, 0, 7.0 if br > 7 else 3.4, .8, 1.1, pin=br > 7); t.at()
for a in (.55, 2.1, 2.75, 3.9, 5.5): x, z = np.cos(a) * 15.6, np.sin(a) * 15.6 - 113; t.lathe((x, 7, z), [[.42, 0], [.34, .12], [.12, .3], [.10, .9], [.20, 1.0], [.46, 1.15], [.50, 1.35], [.40, 1.3], [0, 1.2]], IRON, n=10); t.lamps.append([x, 8.75, z, 1.5, 1.0, .52, .2]); marks['flames'].append([round(x, 2), 8.3, round(z, 2), 1.0]); t.post(x, z, .45, 7, 8.4, low=True)
t.bell(12.6, 7.5, -122.4, 1.7, (.7, .5, .3)); t.bell(-11.2, 7.3, -121.0, 1.0, (-.5, .3, .8)); t.rubble(13, -104.5, 7, 2.0, 14, .7, 21, BRICK, solid=True); t.rubble(-13.8, -109, 7, 1.4, 10, .5, 22, BRICK)
# The belfry behind, broken off.
t.at(0, 7, -142); 
marks['fogs'].append(dict(at=[0, 7, -94.9], w=4.4, h=5.4, id='bellward')); marks['bosses'].append(dict(id='bellward', at=[0, 7, -118], r=16.6, mid=[0, 7, -113], enter=[0, 7, -97.5], out=[0, 7, -131.4])); t.at()
for x in (-13, 13): t.box((x, 12, -138), (7, 34, 7), BRICK, solid=False, only='sew'); [t.pinnacle(x + a * 3.1, 29, -138 + b * 3.1, 5, .6) for a in (-1, 1) for b in (-1, 1)]; t.prism((x, 29, -138), [[3.3, 0], [3.0, 1], [.05, 15]], TILE, 8, (.45, .52, .62))
for x in (-13, 13): t.at(x, 7, -134.45); t.wall((-1.4, 0), (1.4, 0), 9, .3, BRICK, [(1.4, .9, 1, 6.4, 'gothic', (GLOW, (.9, .5, .2)))], y=10, solid=False, back=False); t.at()

# ---- E: the Hall of Ropes, y 7, and down to the cloister, y 3
t.slab(0, -137.5, 14, 13.4, 7.0); [t.wall((x, -131), (x, -144), 8, .8, BRICK, [(6.5, .7, 1.8, 4.2, 'gothic', (GLOW, (.35, .45, .60)))], y=7, plinth=.5) for x in (-6.6, 6.6)]
for z in (-134.5, -141.0): [t.column(x, z, 7.4, .34, 7) for x in (-4.6, 4.6)]; u = np.linspace(-1, 1, 17); t.tube(np.stack([u * 4.6, 14.2 + 2.6 * np.sqrt(1 - .92 * u ** 2), 0 * u + z], -1), .16, STONE, n=6)
t.at(); t.tube([(1.2, 18, -138), (1.2, 9.2, -138)], .03, WOOD, (.8, .7, .5), n=5); t.tube([(-1.5, 18, -139), (-1.5, 8.6, -139)], .03, WOOD, (.8, .7, .5), n=5)
marks['lanterns'].append(dict(at=[-3.4, 7, -137.6], name='Hall of Ropes')); t.candles(4.6, 7, -138, 9, .5, 3, .8); L(4.9, 9.6, -133.2, .7, kind='wall')
t.wall((-6.6, -144), (6.6, -144), 8.5, 1, BRICK, [(6.6, 1.7, 0, 3.2, 'gothic')], y=7, cornice=.3)
t.slab(0, -145, 5, 2, 7, edge=False); t.steps(0, -146, -154.5, 5, 7, 3, side=False); [t.wall((x, -144), (x, -155), 10, .8, BRICK, y=2.6) for x in (-2.9, 2.9)]; L(-2.4, 7.4, -149, .8, kind='wall') if 0 else None; t.at(-2.5, 7.0, -150, PI / 2); t.lamp(0, 0, 0, .9, kind='wall'); t.at()

# ---- F: the Cloister, y 3, its garden under water
t.slab(0, -174, 33, 39, 3.0); cl = (-16.6, 16.6, -155, -193.2)
t.wall((-16.6, -155), (16.6, -155), 6.5, .8, BRICK, [(16.6, 1.8, 0, 3.0, 'gothic')], y=3, plinth=.5, cornice=.3); t.wall((16.6, -193.2), (-16.6, -193.2), 6.5, .8, BRICK, [(16.6, 2.0, 0, 3.2, 'gothic')], y=3, plinth=.5, cornice=.3)
dk = (DARK, (.1, .13, .17)); t.wall((16.6, -155), (16.6, -193.2), 6.5, .8, BRICK, [(6 + 6.5 * i, .8, 1.4, 3.2, 'gothic', (GLOW, (.30, .42, .58))) for i in range(5)], y=3, plinth=.5, cornice=.3); t.wall((-16.6, -193.2), (-16.6, -155), 6.5, .8, BRICK, [(8.0 + 6.5 * i, .8, 1.4, 3.2, 'gothic', (GLOW, (.30, .42, .58))) if i != 1 else (14.5, 1.3, 0, 2.8, 'gothic') for i in range(5)], y=3, plinth=.5, cornice=.3)
for (a, b, k) in (((-10.6, -161.6), (10.6, -161.6), 7), ((10.6, -186.6), (-10.6, -186.6), 7), ((10.6, -161.6), (10.6, -186.6), 8), ((-10.6, -186.6), (-10.6, -161.6), 8)):
    W = np.hypot(b[0] - a[0], b[1] - a[1]); g = W / k; hs = [((i + .5) * g, g / 2 - .28, 0 if i == k // 2 else .75, 2.2, 'gothic') for i in range(k)]; t.wall(a, b, 4.6, .5, STONE, hs, y=3, cornice=.2, step=.9, camera=False, col=(.92, .92, .95))
for sg, x in ((1, -13.6), (-1, 13.6)): P = np.stack(np.meshgrid(np.linspace(-1, 1, 5), np.linspace(-155.2, -193, 30), indexing='ij'), -1); Q = np.stack([x + P[..., 0] * 3.3, 7.9 - P[..., 0] * sg * 1.1, P[..., 1]], -1); t.grid(Q, TILE, (.5, .58, .7), flip=sg > 0 and False); t.grid(Q - V(0, .16, 0), WOOD, (.4, .35, .33), flip=True)
for z0, sg in ((-158.4, 1), (-190, -1)): P = np.stack(np.meshgrid(np.linspace(-16.4, 16.4, 28), np.linspace(-1, 1, 5), indexing='ij'), -1); Q = np.stack([P[..., 0], 7.9 + P[..., 1] * sg * 1.1, z0 + P[..., 1] * 3.3], -1); t.grid(Q, TILE, (.5, .58, .7)); t.grid(Q - V(0, .16, 0), WOOD, (.4, .35, .33), flip=True)
marks['water'].append([0, 3.13, -174.1, 20.8, 24.6]); t.tree(0, 3, -174, 8.5, 31, (.62, .58, .55)); t.rubble(-6.4, -181, 3, 1.6, 9, .6, 33); t.rubble(6.8, -167, 3, 1.4, 8, .5, 34)
for x, z in ((-5.5, -168.0), (5.2, -180.4), (-6.2, -176)): t.box((x, 3.5, z), (.9, 1.3, .22), STONE); t.prism((x, 4.15, z), [[.45, 0], [0, .35]], STONE); t.solid(x, z, .5, .2, 3, 4.3, low=True)
for x, z in ((-13.6, -158.4), (13.6, -158.4), (13.6, -189.9), (-13.6, -189.9), (0, -190.2)): t.candles(x + 1.8, 3, z - 1.2, 8, .45, int(abs(x + z)), .9)
marks['foes'] += [dict(kind='soldier', at=[-13.4, 3, -167], yaw=0.0), dict(kind='husk', at=[4.2, 3, -169.5], yaw=2.2), dict(kind='husk', at=[-4.0, 3, -178.6], yaw=3.6), dict(kind='husk', at=[6.0, 3, -183.0], yaw=3.0, sit=True), dict(kind='soldier', at=[13.4, 3, -178], yaw=PI), dict(kind='knight', at=[0, 3, -189.6], yaw=PI)]
marks['items'] += [dict(at=[13.8, 3, -191.2], what='oil'), dict(at=[0, 3.0, -171.2], what='light')]
# G: the back lane to the square.
t.slab(-20.4, -178.6, 8, 4, 3.0, edge=False); t.slab(-22.4, -150, 4, 62, 3.0, edge=False); t.steps(-22.4, -119, -115, 4, 3, 5, side=False); t.slab(-22.4, -94, 4, 42, 5.0, edge=False); t.slab(-20, -74.2, 4, 4, 5.0, edge=False)
t.wall((-24.6, -181), (-24.6, -71.6), 7, .7, BRICK, y=3, plinth=.4); t.wall((-20.2, -86), (-20.2, -176.4), 7, .7, BRICK, y=3, plinth=.4); t.wall((-24.6, -71.6), (-18.6, -71.6), 7, .7, BRICK, y=3); t.wall((-16.9, -181), (-24.6, -181), 7, .7, BRICK, y=3); t.wall((-17, -176.4), (-20.4, -176.4), 7, .7, BRICK, y=3); t.wall((-20.2, -76.8), (-20.2, -86), 7, .7, BRICK, y=3); t.wall((-18.6, -76.8), (-20.4, -76.8), 6, .7, BRICK, y=5)
for z in (-88, -104, -125, -142, -160): t.at(-24.2, 5.4 if z < -118 else 7.4, z, PI / 2); t.lamp(0, 0, 0, .9, kind='wall'); t.at()
marks['foes'] += [dict(kind='husk', at=[-22.4, 3, -160], yaw=PI), dict(kind='husk', at=[-22.0, 3, -134], yaw=0.0)]; marks['items'].append(dict(at=[-22.4, 5, -100], what='shard')); t.barrel(-23.6, 3, -148); t.crate(-23.4, 5, -96, .9, .2)

# ---- H: the Drowned Nave, y 3
t.slab(0, -196, 9, 5, 3.0, edge=False); [t.wall((x, -193.6), (x, -199), 9, .8, BRICK, y=3) for x in (-4.6, 4.6)]; marks['fogs'].append(dict(at=[0, 3, -199.2], w=4.6, h=5.8, id='maren'))
t.slab(0, -223.5, 30, 50, 3.0); nz0, nz1 = -199.2, -248
t.wall((-14, nz0), (14, nz0), 17, 1.2, BRICK, [(14, 2.1, 0, 3.6, 'gothic'), (5, 1.0, 3, 8, 'gothic', dk), (23, 1.0, 3, 8, 'gothic', dk), (14, 2.6, 7.6, 10.0, 'gothic', (GLOW, (.35, .5, .7)))], y=3, plinth=.6, top=lambda u: 17 - .0 * np.asarray(u))
for x, a, b in ((-14, nz0, nz1), (14, nz0, nz1)):
    p, q = ((x, b), (x, a)) if x < 0 else ((x, a), (x, b)); t.wall(p, q, 13, 1.0, BRICK, [(4.2 + 6.8 * i, 1.35, 2.2, 7.0, 'gothic', None if i in (2, 5) else (GLOW, tuple(np.array([[.25, .42, .62], [.20, .50, .55], [.34, .36, .60]][i % 3])))) for i in range(7)], y=3, plinth=.6, cornice=.3)
    for i in range(8): z = nz0 - .9 - 6.8 * i; t.at(x * .96, 3, z, PI / 2 if x < 0 else -PI / 2); t.lathe((0, 0, 0), [[.4, 0], [.4, .4], [.24, .6], [.24, 9.6], [.42, 10]], STONE, n=8); t.at(x * 1.035, 3, z, -PI / 2 if x < 0 else PI / 2); t.buttress(0, 0, 11, .9, 2.2, solid=False); t.at()
for i in range(7):
    z = nz0 - 4.3 - 6.8 * i
    for x in (-8, 8):
        if (i, x) in ((3, 8), (5, -8)): t.column(x, z, 3.4 + i * .3, .62, 3); t.rubble(x * .8, z + 1.8, 3, 1.5, 9, .7, 60 + i); continue
        t.column(x, z, 10.6, .62, 3)
    u = np.linspace(-1, 1, 25)
    if i != 3: t.tube(np.stack([u * 8, 13.4 + 6.4 * np.sqrt(np.maximum(0, 1 - np.abs(u) ** 1.7)), 0 * u + z], -1), .24, STONE, n=6)
    for sg in (-1, 1): v = np.linspace(0, 1, 9); t.tube(np.stack([sg * (8 + 6 * v), 13.2 + 1.5 * np.sin(v * PI) - v * 1.4, 0 * v + z], -1), .18, STONE, n=6)
# The great window, its glass gone, the moon behind.
t.wall((14, nz1), (-14, nz1), 21, 1.2, BRICK, [(14, 5.6, 4.6, 8.2, 'gothic'), (14, 1.8, 0, 3.0, 'gothic'), (4.4, 1.2, 3, 8.2, 'gothic', (GLOW, (.25, .42, .62))), (23.6, 1.2, 3, 8.2, 'gothic', (GLOW, (.25, .42, .62)))], y=3, plinth=.6, top=lambda u: 21 - np.abs(np.asarray(u) - 14) * .55)
for x in (-2.8, 0, 2.8): t.box((x, 3 + (4.6 + 16) / 2 - (x != 0) * 1.0, nz1), (.26, 11.6 - (x != 0) * 2.2, .3), STONE, top=False)
a = np.linspace(0, 2 * PI, 33); [t.tube(np.stack([np.cos(a) * r + cx, np.sin(a) * r + cy, 0 * a + nz1], -1), .12, STONE, n=6) for r, cx, cy in ((1.7, 0, 15.6), (1.2, -2.9, 13.6), (1.2, 2.9, 13.6))]
marks['water'].append([0, 3.16, -223.6, 27.6, 48.4]); marks['bosses'].append(dict(id='maren', at=[0, 3, -236], r=13.0, box=[-12.6, 12.6, -247, -200.4], mid=[0, 3, -224], enter=[0, 3, -201.8], out=[0, 3, -248]))
for x, z, s_ in ((-11.6, -206, 1), (11.6, -215, 2), (-11.6, -229, 3), (11.6, -243, 4), (-11.4, -244.5, 5), (11.6, -203.5, 6)): t.box((x, 3.35, z), (1.4, .7, 1.4), STONE, solid=True); t.candles(x, 3.7, z, 11, .55, 70 + s_, 1.0); marks['flames'].append([x, 4.1, z, .35])

# ---- I: the Long Bridge, 3 to 9, over the sea
t.slab(0, -253, 12, 9, 3.0); rail((-6, -248.8), (-6, -257), 3); rail((6, -257), (6, -248.8), 3); marks['lanterns'].append(dict(at=[-3.6, 3, -252.4], name='Sea Door')); L(4.6, 3, -250.0, 1.0)
rail((-6, -257.4), (-3.2, -257.4), 3); rail((3.2, -257.4), (6, -257.4), 3)
y = 3.0; z = -257.2
for i in range(5):
    t.slab(0, z - 4.4, 5.6, 8.8, y, thick=1.4); u = np.linspace(-1, 1, 13)
    for x in (-2.8, 2.8):
        P = np.stack([np.stack([np.full(13, x), np.full(13, y - 1.3), z - 4.4 + u * 4.4], -1), np.stack([np.full(13, x), y - 1.3 - 3.2 * np.abs(u) ** 2.4, z - 4.4 + u * 4.4], -1)]); t.grid(P, BRICK, N=V(np.sign(x), 0, 0), U=np.stack([P[..., 2], P[..., 1]], -1))
    t.box((0, y - 6.4, z), (6.2, 10, 1.8), BRICK, (.8, .8, .85))
    brk = {1: 1, 3: -1}.get(i)
    for x in (-2.75, 2.75):
        if brk and np.sign(x) == brk: rail((x, z - .4), (x, z - 2.6), y); rail((x, z - 7.0), (x, z - 8.4), y)
        else: rail((x, z - .3), (x, z - 8.5), y)
    z -= 8.8
    if i < 4: t.steps(0, z, z - 2.4, 5.6, y, y + 1.5); [t.wall((x, z), (x, z - 2.4), 2.6, .4, BRICK, y=y - .3) for x in (-2.8, 2.8)]; y += 1.5; z -= 2.4
marks['bridge_end'] = [0, y, z]
for i, zz in enumerate((-260, -271, -282.6, -293.6)): t.at(-2.3, 3 + 1.5 * min(i, 4), zz, 0); t.lamp(0, 0, 0, 1.0); t.at()
marks['foes'] += [dict(kind='soldier', at=[.6, 4.5, -273], yaw=PI), dict(kind='husk', at=[-1.2, 4.5, -270], yaw=PI, sit=True), dict(kind='knight', at=[0, 7.5, -295], yaw=PI), dict(kind='soldier', at=[-.8, 6, -285], yaw=PI)]

# ---- J: Lamp Rock, y 9
ry = y; cz = z - 21.0
for r0, r1, m in ((0, 3.4, STONE), (3.4, 9.4, COBBLE), (9.4, 10.0, STONE), (10.0, 21, EARTH)):
    r = np.linspace(r0, r1, max(2, int((r1 - r0) / 1.1) + 2)); a = np.linspace(0, 2 * PI, 57); RR, A = np.meshgrid(r, a, indexing='ij'); P = np.stack([np.cos(A) * RR, 0 * A + ry + (.012 if m == STONE else 0) + (m == EARTH) * (.05 * np.sin(A * 9) * np.sin(RR) + .0), np.sin(A) * RR + cz], -1); t.grid(P, m, N=V(0, 1, 0), U=P[..., [0, 2]])
t.post(0, cz, 21, ry - 5, ry); g = np.random.default_rng(5)
for i in range(46):
    a = i / 46 * 2 * PI; 
    if abs(np.angle(np.exp(1j * (a - PI / 2)))) < .17: continue
    k = g.uniform(1.3, 2.6); t.rock((np.cos(a) * (20.4 + k * .3), ry + g.uniform(-.5, .3), cz + np.sin(a) * (20.4 + k * .3)), k * g.uniform(.8, 1.3, 3), g, EARTH, (.62, .64, .70)); t.rock((np.cos(a) * 22, ry - 4, cz + np.sin(a) * 22), V(4, 5, 4) * g.uniform(.8, 1.2, 3), g, EARTH, (.55, .57, .63))
marks['ring'] = [0, ry, cz, 19.2]
ly = cz - 31; t.lathe((0, ry - 8, ly), [[13, 0], [11, 6], [9.0, 8], [8.6, 9.5], [8.0, 9.6], [6.6, 22], [5.6, 36], [5.2, 44], [6.6, 45], [6.8, 46], [6.8, 46.6], [3.6, 46.7]], STONE, (.80, .82, .88), n=28); t.lathe((0, ry - 8, ly), [[3.4, 46.6], [3.5, 47], [3.3, 47.2]], IRON, n=16)
for i in range(12): a = i * PI / 6; t.tube([(np.cos(a) * 3.3, ry + 38.8, ly + np.sin(a) * 3.3), (np.cos(a) * 3.3, ry + 44, ly + np.sin(a) * 3.3)], .10, IRON, n=5); t.tube([(np.cos(a) * 6.5, ry + 38.6, ly + np.sin(a) * 6.5), (np.cos(a) * 6.5, ry + 39.8, ly + np.sin(a) * 6.5)], .05, IRON, n=4)
a = np.linspace(0, 2 * PI, 33); t.tube(np.stack([np.cos(a) * 6.5, 0 * a + ry + 39.8, ly + np.sin(a) * 6.5], -1), .06, IRON, n=5); t.lathe((0, ry + 44, ly), [[3.9, 0], [4.1, .4], [3.4, 1.4], [1.6, 3.2], [.3, 4.4], [.15, 7]], IRON, (.6, .65, .7), n=16); marks['great'] = [0, ry + 41.4, ly]
t.at(0, ry, cz - 20); t.steps(0, 2, -5, 5, 0, 2.6, side=True); t.at(0, ry + 1.6, ly + 8.35); t.wall((-1.8, 0), (1.8, 0), 6, .5, STONE, [(1.8, 1.1, 0, 2.8, 'gothic', (WOOD, (.34, .24, .2)))], back=False, solid=False); t.at()
for i in range(7): a = PI / 2 + .5 + i * (2 * PI - 1.0) / 6; x, zz = np.cos(a) * 16.4, cz + np.sin(a) * 16.4; t.prism((x, ry, zz), [[.7, 0], [.7, .3], [.45, .4], [.40, 3.0 - (i % 3) * .7], [.55, 3.2 - (i % 3) * .7], [0, 3.3 - (i % 3) * .7]], STONE, 4); t.post(x, zz, .6, ry, ry + 3); (t.lamp(x, ry + 3.25 - (i % 3) * .7, zz, .9, kind='stand', big=1.5) if i % 2 == 0 else None)
marks['fogs'].append(dict(at=[0, ry, z - .4], w=5.4, h=5.0, id='king')); marks['bosses'].append(dict(id='king', at=[0, ry, cz - 4], r=18.6, mid=[0, ry, cz], enter=[0, ry, z - 3.0], out=None))
# Rocks in the sea and towers far off.
for i in range(60):
    a = g.random() * 6.3; x, zz = g.choice([-1, 1]) * g.uniform(14, 60), g.uniform(-335, -240); k = g.uniform(1, 4); t.rock((x, -.6, zz), k * g.uniform(.6, 1.4, 3), g, EARTH, (.5, .52, .58))
for i in range(26):
    sg = 1 if i % 2 else -1; x, zz = sg * g.uniform(44, 105), g.uniform(-230, 10); w = g.uniform(5, 9); h = g.uniform(14, 34); t.box((x, h / 2 - 2, zz), (w, h, w), BRICK, (.6, .6, .7), step=8); t.prism((x, h - 2, zz), [[w * .62, 0], [.05, w * g.uniform(1.6, 3.0)]], TILE, 4, (.4, .46, .56)); [t.box((x - sg * (w / 2 + .02), q, zz + e), (.05, 1.4, .7), GLOW, (1.0, .6, .25), step=9) for q in np.arange(5, h - 4, 4.2) for e in (-1.4, 1.4) if g.random() < .35]
# Land under and behind the houses.
for x, zz, w, d, yy in ((0, -9, 40, 19, .6), (-17, -34, 26, 34, 2.5), (17, -34, 26, 34, 2.5), (-29, -67, 20, 40, 4.4), (31, -62, 24, 26, 4.4), (24, -108, 14, 48, 5.5), (-32, -130, 14, 104, 2.6), (22, -174, 14, 44, 2.4)): t.quad((x - w / 2, yy, zz + d / 2), (w, 0, 0), (0, 0, -d), EARTH, (.6, .6, .62), 5); [t.quad(o, u, (0, yy + 3, 0), BRICK, (.55, .55, .6), 5) for o, u in (((x - w / 2, -3, zz + d / 2), (w, 0, 0)), ((x + w / 2, -3, zz + d / 2), (0, 0, -d)), ((x - w / 2, -3, zz - d / 2), (0, 0, d)))]
for i in range(26): z_ = g.uniform(-190, -10); sg = g.choice([-1, 1]); x = sg * g.uniform(27, 38); H(x, z_, 'w' if sg > 0 else 'e', g.uniform(6, 8), 7, g.uniform(8, 13), 2.4 if z_ > -50 or z_ < -86 else 4.4, 200 + i, door=False, solid=False, lit=.25)

# ---- what people left behind
# The landing: nets out to dry, the catch, ropes.
t.net(-7.0, 1, -3.4, .35); t.fishrack(-9.6, 1, -4.6, 1.2); t.coil(4.1, 1, -1.3); t.coil(-2.0, 1.0, 10.4, .26); t.bucket(-6.0, 1, -4.6); t.bucket(-5.65, 1, -4.25, .9); t.sack(5.6, 1, -2.9, 1, 4); t.sack(6.1, 1, -3.2, .9, 5); t.bench(8.8, 1, -7.4, -PI / 2, 1.7); t.cart(7.2, 1, -10.6, 2.5); t.crate(1.75, 1, 12.9, .6, .2); t.bucket(-1.8, 1, 5.4)
# Ferry Street: signs over the doors, washing from wall to wall, wood for a winter that did not end.
for x, y, z, w, c in ((-3.8, 4.0, -19.0, 'fish', (.24, .34, .42)), (3.8, 6.0, -29.2, 'cup', (.42, .24, .20)), (-3.8, 6.4, -37.4, 'key', (.30, .34, .24)), (3.8, 8.2, -44.2, 'ring', (.40, .30, .20))): t.sign(x, y, z, PI / 2 if x < 0 else -PI / 2, w, c)
for y0, y1, z0, z1, k in ((6.6, 6.9, -21.4, -22.6, 1), (8.4, 8.0, -30.2, -29.0, 2), (8.8, 9.2, -34.8, -35.6, 3), (10.4, 10.2, -44.6, -43.4, 4)): t.washing((-3.75, y0, z0), (3.75, y1, z1), .5, k)
t.firewood(-3.55, 3, -36.2, PI / 2, 1.6); t.firewood(3.55, 1, -15.6, PI / 2, 1.3, 4); t.bench(3.5, 3, -29.4, -PI / 2, 1.4); t.sack(3.3, 3, -34.0, 1, 6); t.sack(3.0, 3, -34.5, .85, 7); t.bucket(-3.4, 3, -26.0); t.cart(-2.9, 5, -47.0, .12, False); t.bowl(-3.25, 3, -31.9, 41); t.bowl(3.3, 5, -48.6, 42); t.crate(3.35, 5, -46.5, .7, .3)
# The yard, where somebody did the washing.
t.washing((-22.9, 6.2, -26.5), (-15.4, 6.0, -27.2), .5, 5); t.bucket(-18.2, 3, -28.0); t.bucket(-18.0, 3, -30.2, .9); t.firewood(-19.0, 3, -24.1, 0, 1.8, 6); t.bench(-17.6, 3, -33.6, PI, 1.5)
# Tidewell Square: what is left of a market.
def stall(x, z, yaw, c, goods):
    def b():
        t.box((0, .85, 0), (2.6, .08, 1.0), WOOD, (.6, .5, .42), bottom=True); t.box((0, .42, .46), (2.6, .78, .05), WOOD, (.46, .38, .32)); [t.box((a * 1.25, 1.3 + (e < 0) * .15, e * .55), (.08, 2.6 + (e < 0) * .3, .08), WOOD, (.5, .42, .36)) for a in (-1, 1) for e in (-1, 1)]; v = np.linspace(0, 1, 5)
        for i in range(8):
            u = np.linspace(-1.5 + i * .375, -1.5 + (i + 1) * .375, 3); U_, W = np.meshgrid(u, v); P_ = np.stack([U_, 2.98 - W * .42 - .14 * (1 - (U_ / 1.5) ** 2) * np.sin(W * PI), -.72 + W * 1.6], -1); k = c if i % 2 else (.74, .70, .60); t.grid(P_, CLOTH, k, flip=True); t.grid(P_ - V(0, .015, 0), CLOTH, k); hang = np.stack([P_[-1], P_[-1] - np.array([[0, .16 + .06 * (j == 1), 0] for j in range(3)])]); t.grid(hang, CLOTH, k, N=V(0, 0, 1)); t.grid(hang - V(0, 0, .01), CLOTH, k, N=V(0, 0, -1))
        if goods == 'fish': [t.lathe((-1.0 + i * .28, .93, .05 + .12 * (i % 2)), [[0, -.22], [.045, -.12], [.06, .02], [.03, .16], [.06, .22], [0, .2]], IRON, (.60, .66, .70), n=6, up=(.2, 0, 1)) for i in range(8)]
        elif goods == 'pots': [t.lathe((-1.0 + i * .4, .89, .05 * (i % 3)), np.array([[0, 0], [.09, 0], [.15, .14], [.12, .26], [.07, .30], [.09, .34], [.06, .33], [0, .1]]) * (.8 + .12 * (i % 3)), TILE, (.85, .55, .42), n=9) for i in range(6)]
        else: [t.sack(-.95 + i * .48, .89, 0, .62, 20 + i) for i in range(5)]
        t.solid(0, 0, 1.35, .6, 0, 2.6, low=True)
    t.put(x, 5, z, yaw, b)
stall(-15.6, -58.4, PI / 2 - .1, (.52, .22, .20), 'fish'); stall(15.4, -66.2, -PI / 2 + .12, (.22, .36, .46), 'pots'); stall(-4.2, -82.6, 0, (.50, .38, .20), 'grain')
t.cart(9.8, 5, -55.6, 1.9); t.cart(-14.6, 5, -77.0, .5, False); t.bench(-4.6, 5, -67.0, PI / 2, 1.7); t.bench(4.6, 5, -68.6, -PI / 2, 1.7); t.sack(14.0, 5, -64.0, 1, 8); t.sack(14.2, 5, -68.2, 1, 9); t.sack(13.8, 5, -68.6, .8, 10); t.crate(-14.0, 5, -60.6, .8, .5); t.crate(-14.3, 5, -61.6, .6, .1); t.bucket(3.0, 5, -64.6); t.bucket(-3.3, 5, -69.4, .9); t.firewood(14.0, 5, -55.0, 0, 1.6); t.net(16.6, 5, -76.4, -1.2)
for x, y, z, yw, w, c in ((-14.8, 8.2, -57.6, PI / 2, 'fish', (.24, .34, .42)), (14.8, 8.2, -59.6, -PI / 2, 'cup', (.42, .24, .20)), (8.8, 8.2, -54.3, PI, 'ring', (.40, .30, .20)), (-9.4, 8.2, -54.3, PI, 'key', (.30, .34, .24))): t.sign(x, y, z, yw, w, c)
for a in range(5): q = a * 1.2 + .3; t.bowl(np.cos(q) * 3.2, 5.28, -67 + np.sin(q) * 3.2, 50 + a)
# The cloister: the ones who kept the lamp before you.
for i, (x, z, yw, k) in enumerate(((-7.4, -165.4, .1, 0), (-8.0, -171.6, -.1, 1), (-7.8, -182.4, .2, 0), (7.6, -164.8, -.1, 1), (8.0, -171.4, .1, 0), (7.6, -177.4, 0, 2), (3.4, -164.6, .1, 0), (-3.2, -184.0, .1, 1), (3.0, -183.6, -.1, 0))): t.grave(x, 3, z, yw, k)
t.bench(-15.6, 3, -171.0, PI / 2, 1.7, False); t.bench(-15.6, 3, -182.0, PI / 2, 1.7, False); t.bench(15.6, 3, -169.0, -PI / 2, 1.7, False); [t.bowl(x, 3, z, 60 + i) for i, (x, z) in enumerate(((-12.0, -163.0), (12.0, -174.0), (-12.0, -186.0), (12.0, -187.0)))]
# Hall of Ropes and the back lane.
[t.coil(x, 7, z, r) for x, z, r in ((-5.4, -141.8, .34), (-4.9, -142.6, .28), (5.5, -141.6, .32))]; t.bench(5.9, 7, -135.6, -PI / 2, 1.4); t.firewood(-23.9, 3, -152.0, PI / 2, 1.6); t.cart(-23.4, 5, -106.0, .06); t.sack(-23.8, 3, -130.0, 1, 11); t.sack(-23.9, 3, -130.6, .9, 12); t.bucket(-21.2, 3, -141.0); t.bowl(-23.9, 3, -169.0, 70)
# Sea door and bridge.
t.coil(-4.9, 3, -256.0); t.crate(4.9, 3, -255.8, .8, .3); t.bucket(4.2, 3, -256.4); t.bowl(2.2, 4.5, -274.6, 71); t.bowl(-2.2, 7.5, -297.4, 72)

# ---- light
P, N, U, C, F, M = t.done(); lamps = np.array(t.lamps); print('points', len(P), 'faces', len(F), 'solids', len(t.boxes), 'lamps', len(lamps), flush=True)
draft = 'draft' in sys.argv
def fib(n): i = np.arange(n) + .5; a = i * PI * (3 - np.sqrt(5)); y = np.sqrt(1 - i / n); return np.stack([np.cos(a) * np.sqrt(1 - y * y), y, np.sin(a) * np.sqrt(1 - y * y)], -1)
DIRS = fib(10 if draft else 22); G = None
def bake(part):
    from mathutils import Vector
    keys, idx = part; out = np.zeros((len(idx), 4)); hit = G.ray_cast
    for j, i in enumerate(idx):
        p, n = P[i], N[i]; o = p + n * .035; q = V(0, 0, 1) if abs(n[2]) < .9 else V(1, 0, 0); x = unit(np.cross(n, q)); y = np.cross(n, x); D = DIRS[:, :1] * x + DIRS[:, 1:2] * n + DIRS[:, 2:] * y; v = Vector(o); ao = 0.0
        for d in D:
            r = hit(v, Vector(d), 5.0)[3]; ao += 1.0 if r is None else min(1.0, (r / 5.0) ** .7) * .75
        out[j, 3] = ao / len(D); d = lamps[:, :3] - o; r = np.linalg.norm(d, axis=1)
        for k in np.where(r < 11 * np.sqrt(lamps[:, 3]))[0]:
            c = d[k].dot(n) / max(r[k], 1e-3)
            if c < -.25: continue
            f = lamps[k, 3] * (max(c, 0) * .85 + .15 * (c + .25) / 1.25) * (1 - r[k] / (11 * np.sqrt(lamps[k, 3]))) ** 2 / (.35 + .16 * r[k] ** 2) * 2.4
            if f < .004: continue
            if r[k] > .8 and hit(v, Vector(d[k] / r[k]), r[k] - .75)[3] is not None: continue
            out[j, :3] += lamps[k, 4:7] * f
    return idx, out
def main():
    global G
    from mathutils.bvhtree import BVHTree
    solid = M != GLOW; G = BVHTree.FromPolygons(P.tolist(), F[solid].tolist()); key = np.round(np.c_[P, N * 2], 2); _, first, inv = np.unique(key, axis=0, return_index=True, return_inverse=True); inv = inv.ravel(); far = np.abs(P[first][:, 0]) > 42; near = first[~far]; print('to light', len(near), flush=True)
    parts = [(0, near[i::48]) for i in range(48)]; light = np.zeros((len(P), 4)); light[first[far], 3] = .8
    with mp.Pool(2) as pool:
        for idx, o in pool.imap_unordered(bake, parts): light[idx] = o
    light = light[first][inv]; light[:, 3] = np.clip(light[:, 3], 0, 1) ** 1.25
    # Pieces, 26 m of the way at a time, left, middle and right.
    mid = P[F].mean(1); cell = np.floor(-(mid[:, 2] - 20) / 26).astype(int) * 4 + np.digitize(mid[:, 0], [-26, 0, 26]); lines, index = [], []; chunks = []
    for c in np.unique(cell):
        surf = []
        for m in np.unique(M[cell == c]):
            f = F[(cell == c) & (M == m)]; use, nf = np.unique(f, return_inverse=True); nf = nf.reshape(-1, 3); col = np.sqrt(np.clip(C[use], 0, 4) / 4); lit = np.sqrt(np.clip(light[use], 0, 4) / 4); lit[:, 3] = light[use, 3]
            b = P[use].round(3).astype('<f4').tobytes() + N[use].round(2).astype('<f4').tobytes() + U[use].round(3).astype('<f4').tobytes() + np.c_[(np.c_[col, np.zeros(len(use))] * 255).round()].astype('u1').tobytes() + ((lit * 255).round() / 255).astype('<f4').tobytes() + nf[:, ::-1].astype('<i4').tobytes(); surf.append([int(m), len(use), len(nf), len(b)]); lines.append(base64.b64encode(zlib.compress(b, 9)).decode())
        chunks.append(surf)
    rnd = lambda o: [rnd(x) for x in o] if isinstance(o, (list, tuple, np.ndarray)) else {k: rnd(v) for k, v in o.items()} if isinstance(o, dict) else round(float(o), 3) if isinstance(o, (float, np.floating)) else o
    near = lamps[:, 3] > .45; head = dict(chunks=chunks, solids=rnd(t.boxes), lamps=rnd(lamps[near]), marks=rnd(marks)); open(sys.argv[1] + '/town.txt', 'w').write('\n'.join([json.dumps(head)] + lines) + '\n'); print('chunks', len(chunks), 'surfaces', len(lines), 'size', sum(map(len, lines)) // 1000, 'kB', 'rock', ry, cz, ly)
if __name__ == '__main__': main()
