# The pistol's two hands come from sidearm.py and two_hands.py: run two_hands.py after this one, or it is overwritten.
# The holds, in the weapon's own millimetres: where the palm lies, where it faces, where the knuckles point.
TH = (0.55, 0.15, 0.05, 0.05)
def pistol_grip(g, tree, at, tilt=0.24, trig=(3, -51, -4), rest=(15.5, -24, -46), back=62):
    # the web behind the grip, the thumb around to the left side, three fingers in front
    H, th = settle("R", tree, (12, -72, back + 2), (-0.92, 0, -0.38), (0.30, -0.25, -0.92), dict(web=((2, -42, back + 10), 3.0), thumb=((-17, -46, 18), 2.0), f31=((27, -66, back - 40), 1.2), f21=((22, -44, back - 40), 1.2), hand=((-2, -74, back + 74), 0.6)))
    base = dict(palm=(-0.9, 0, -0.4), fwd=(0.30, -0.25, -0.92), H=H, thumb=th, spread=0.01)
    fire = close("R", tree, None, **base, reach={2: trig}, fixed={1: th}); add(g, "grip", fire)
    r = close("R", tree, None, **base, reach={2: rest}, fixed={k + 1: fire[0]["fingers"][k] for k in (0, 2, 3, 4)}); add(g, "safe", r)
T = {n: gun(n, without=("trigger",)) for n in ("rifle", "smg", "pistol", "shotgun", "sniper")}
WANT = os.environ.get("ONLY", "").split(",") if os.environ.get("ONLY") else None
def go(n): return WANT is None or n in WANT
if go("rifle"):
    pistol_grip("rifle", T["rifle"], (16, -72, 74))
    add("rifle", "fore", close("L", T["rifle"], (-8, -34, -300), (0.40, 0.92, 0.0), (0.74, -0.20, -0.64), thumb=(-0.1, -0.2, 0, 0)))
    add("rifle", "mag", close("L", gun("rifle", ["mag"]), (-24, -128, -72), (0.96, 0.0, -0.20), (0.22, 0.42, -0.88), thumb=(0.0, -0.1, 0, 0)))
    add("rifle", "charge", close("L", T["rifle"], (-34, 34, 92), (0.35, -0.55, -0.75), (0.75, 0.60, -0.10), slide=False, reach={2: (-19, 23, 58), 1: (-20, 30, 80)}))
    # a flat hand on the side of the receiver: comes in until the first bit of it touches
    slap = {1: [-0.45, 0.0, 0.0, 0.0], 2: [0.03, 0, 0, 0], 3: [0.01, 0, 0.03, 0], 4: [-0.01, 0.02, 0.04, 0], 5: [-0.03, 0.04, 0.05, 0]}
    for x in range(-60, -14, 1):
        r = flat("L", (x, -46, 0), (0.97, 0.16, 0.0), (0.02, 0.16, -0.98), slap); H = [np.array(r[0]["turn"]).reshape(3, 3)]; H.append(np.array(r[0]["at"]) - H[0] @ HANDS["L"].J["hand"]); h = HANDS["L"]; d = [max(deep(T["rifle"], h.points(slap, k, i, H)).max() for i in (1, 2, 3)) for k in range(1, 6)] + [deep(T["rifle"], GV[h.pv] @ H[0].T + H[1]).max()]
        if max(d) > 0.002: break
    add("rifle", "catch", (r[0], [x] + [round(1000 * float(v), 1) for v in d]))
if go("smg"):
    pistol_grip("smg", T["smg"], (16, -72, 76), trig=(3, -49, -6), rest=(18, -26, -44))
    add("smg", "fore", close("L", T["smg"], (-8, -38, -205), (0.40, 0.92, 0.0), (0.74, -0.20, -0.64), thumb=(-0.1, -0.2, 0, 0)))
    add("smg", "mag", close("L", gun("smg", ["mag"]), (-22, -140, -84), (0.96, 0.0, -0.20), (0.22, 0.42, -0.88), thumb=(0.0, -0.1, 0, 0)))
    add("smg", "charge", close("L", gun("smg", ["charge"]), (-44, 34, -238), (0.15, -0.80, -0.58), (0.80, 0.42, -0.42), slide=False, start={k: [0, .3, .5, .3] for k in range(1, 6)}))
    add("smg", "slap", flat("L", (-34, 36, -232), (0.5, -0.86, 0.0), (0.25, 0.15, -0.95), {1: [0, -.2, 0, 0], 2: [0, .1, .1, 0], 3: [0, .1, .1, .1], 4: [0, .15, .15, .1], 5: [0, .2, .2, .1]}))
if go("pistol"):
    # web high on the backstrap, thumb along the left side, three fingers around the front
    H, th = settle("R", T["pistol"], (12, -58, 74), (-0.92, 0, -0.38), (0.30, -0.22, -0.93), dict(web=((2, -24, 86), 3.0), thumb=((-17, -20, 6), 2.0), f31=((27, -48, 34), 1.2), f21=((22, -26, 34), 1.2), hand=((-2, -56, 150), 0.6)))
    base = dict(palm=(-0.9, 0, -0.4), fwd=(0.30, -0.22, -0.93), H=H, thumb=th, spread=0.01)
    fire = close("R", T["pistol"], None, **base, reach={2: (3, -38, -10)}, fixed={1: th}); add("pistol", "grip", fire)
    r = close("R", T["pistol"], None, **base, reach={2: (15.5, -17, -48)}, fixed={k + 1: fire[0]["fingers"][k] for k in (0, 2, 3, 4)}); add("pistol", "safe", r)
    both = tree_of(triangles("pistol", ("trigger",)), posed("R", fire[0]))
    H, th = settle("L", both, (-34, -72, 40), (0.95, 0.10, 0.10), (0.10, -0.50, -0.86), dict(thumb=((-19, -22, -36), 6.0), f21=((-34, -62, -2), 2.4), f31=((-30, -80, 4), 2.4)), thumb=(0.2, 0.0, 0.1, 0.1), soft=0.004)
    add("pistol", "fore", close("L", both, None, (0.93, 0.05, 0.10), (0.20, -0.42, -0.88), H=H, fixed={1: th, 2: [0.03, 0.95, 1.15, 0.5], 3: [0.01, 1.0, 1.15, 0.55], 4: [-0.01, 1.05, 1.15, 0.55], 5: [-0.03, 1.1, 1.15, 0.55]}))
    add("pistol", "mag", close("L", gun("pistol", ["mag"]), (-26, -88, 50), (0.95, 0.1, -0.25), (0.20, 0.55, -0.80), thumb=(0.0, -0.1, 0, 0)))
    add("pistol", "charge", close("L", gun("pistol", ["slide", "body"]), (-8, 30, 44), (0.25, -0.96, 0.0), (0.86, 0.10, -0.50), thumb=(0.1, -0.2, 0, 0)))
if go("shotgun"):
    pistol_grip("shotgun", T["shotgun"], (16, -74, 80), trig=(3, -52, -2), rest=(17.5, -30, -44), back=70)
    add("shotgun", "fore", close("L", gun("shotgun", ["pump"]), (-7, -52, -292), (0.38, 0.92, 0.0), (0.74, -0.20, -0.64), thumb=(-0.1, -0.2, 0, 0)))
    add("shotgun", "shell", flat("L", (-20, -72, -52), (0.3, 0.94, -0.1), (0.35, 0.1, -0.93), {1: [.25, .35, .3, .2], 2: [0, .55, .65, .3], 3: [0, .6, .7, .35], 4: [0, .8, .9, .5], 5: [0, .95, 1.0, .6]}))
if go("sniper"):
    pistol_grip("sniper", T["sniper"], (16, -74, 76), trig=(3, -55, -4), rest=(20.5, -32, -40), back=65)
    add("sniper", "fore", close("L", T["sniper"], (-7, -44, -330), (0.38, 0.92, 0.0), (0.74, -0.20, -0.64), thumb=(-0.1, -0.2, 0, 0)))
    add("sniper", "mag", close("L", gun("sniper", ["mag"]), (-24, -98, -76), (0.96, 0.1, -0.20), (0.22, 0.42, -0.88), thumb=(0.0, -0.1, 0, 0)))
    add("sniper", "knob", close("R", gun("sniper", ["bolt"]), (86, -20, 66), (-0.80, 0.30, -0.52), (-0.10, 0.60, -0.79), slide=False, start={k: [0, .4, .5, .3] for k in range(1, 6)}))
# loose hands, belonging to no weapon
if go("any"):
    add("any", "loose", flat("L", (0, 0, 0), (0.6, -0.6, 0.0), (0.2, 0.2, -0.95), {1: [.1, 0, .1, .1], 2: [0, .25, .3, .2], 3: [0, .32, .38, .22], 4: [0, .40, .45, .25], 5: [0, .45, .5, .3]}))
    add("any", "fist", flat("L", (0, 0, 0), (0.6, -0.6, 0.0), (0.2, 0.2, -0.95), {1: [.5, .5, .5, .5], 2: [0, 1.3, 1.6, .9], 3: [0, 1.35, 1.65, .9], 4: [0, 1.4, 1.65, .9], 5: [0, 1.4, 1.6, .9]}))
