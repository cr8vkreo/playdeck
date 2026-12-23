# The ten street players: how each is shaped. Everything here is made up.
import human as H
def men(**k): return {"sex": "male", "ideal": 0.7, **k}
ARMS = {"armslegs/*-upperarm-shoulder-muscle-incr": 0.45, "armslegs/*-upperarm-muscle-incr": 0.35, "armslegs/*-lowerarm-muscle-incr": 0.4, "armslegs/*-lowerleg-muscle-incr": 0.35, "measure/measure-upperarm-length-incr": 0.25, "measure/measure-lowerarm-length-incr": 0.3, "armslegs/*-hand-scale-incr": 0.35}
PLAYERS = {
    "vale": men(eth={"african": 1}, muscle=0.72, weight=0.38, height=0.6, tall=1.86, skin="african", tone=1.06, hair="fade", eyes="brown",
        mods={**ARMS, "head/head-oval": 0.5, "nose/nose-width2-decr": 0.3, "chin/chin-width-decr": 0.3, "eyes/*-eye-scale-incr": 0.25}),
    "cruz": men(eth={"caucasian": 0.6, "african": 0.4}, muscle=0.75, weight=0.42, height=0.62, tall=1.94, skin="caucasian", tone=0.74, hair="short02", dye=0.22, eyes="brown",
        mods={**ARMS, "head/head-square": 0.45, "nose/nose-hump-incr": 0.3, "chin/chin-prominent-incr": 0.4, "forehead/forehead-scale-vert-decr": 0.3}),
    "booker": men(eth={"african": 1}, muscle=0.98, weight=0.68, height=0.75, tall=2.07, skin="african2", tone=0.86, hair="none", beard=1.0, eyes="brown",
        mods={**ARMS, "head/head-square": 0.7, "neck/neck-scale-horiz-incr": 0.5, "chin/chin-width-incr": 0.6, "nose/nose-scale-horiz-incr": 0.3, "torso/torso-scale-horiz-incr": 0.35, "armslegs/*-upperarm-scale-depth-incr": 0.4}),
    "reyes": men(eth={"african": 0.55, "caucasian": 0.45}, muscle=0.78, weight=0.40, height=0.68, tall=1.99, skin="african", tone=1.35, hair="pony", eyes="brown",
        mods={**ARMS, "head/head-diamond": 0.5, "cheek/*-cheek-bones-incr": 0.4, "nose/nose-width3-decr": 0.3, "mouth/mouth-scale-horiz-incr": 0.2}),
    "stahl": men(eth={"caucasian": 1}, muscle=0.80, weight=0.52, height=0.9, tall=2.13, skin="caucasian", tone=0.86, hair="short04", dye=0.45, beard=0.6, eyes="blue",
        mods={**ARMS, "head/head-rectangular": 0.6, "nose/nose-scale-vert-incr": 0.4, "chin/chin-height-incr": 0.4, "eyes/*-eye-scale-decr": 0.3}),
    "mori": men(eth={"asian": 1}, muscle=0.70, weight=0.36, height=0.55, tall=1.81, skin="asian", tone=0.84, hair="short03", dye=0.10, eyes="brown",
        mods={**ARMS, "head/head-invertedtriangular": 0.4, "chin/chin-triangle": 0.3, "cheek/*-cheek-bones-incr": 0.3}),
    "osei": men(eth={"african": 1}, muscle=0.88, weight=0.45, height=0.68, tall=1.97, skin="african2", tone=0.72, hair="fade", beard=0.5, eyes="brown",
        mods={**ARMS, "head/head-rectangular": 0.4, "forehead/forehead-nubian-incr": 0.4, "mouth/mouth-lowerlip-volume-incr": 0.3, "eyes/*-eye-corner2-up": 0.3}),
    "monroe": {"sex": "female", "ideal": 0.5, "eth": {"african": 0.85, "caucasian": 0.15}, "muscle": 0.78, "weight": 0.36, "height": 0.65, "tall": 1.84, "skin": "woman", "tone": 1.0, "hair": "pony", "eyes": "brown",
        "mods": {"armslegs/*-upperarm-shoulder-muscle-incr": 0.3, "armslegs/*-lowerarm-muscle-incr": 0.3, "torso/torso-scale-depth-decr": 0.35, "eyes/*-eye-scale-incr": 0.2}},
    "crowe": men(eth={"african": 1}, muscle=0.84, weight=0.36, height=0.7, tall=1.96, skin="african", tone=0.95, hair="afro", eyes="brown",
        mods={**ARMS, "head/head-oval": 0.4, "ears/*-ear-scale-decr": 0.4, "nose/nose-point-up": 0.3, "mouth/mouth-upperlip-volume-incr": 0.3}),
    "duarte": men(eth={"caucasian": 0.55, "african": 0.3, "asian": 0.15}, muscle=0.85, weight=0.48, height=0.68, tall=2.02, skin="caucasian", tone=0.66, hair="fade", beard=0.85, eyes="brown",
        mods={**ARMS, "head/head-round": 0.3, "chin/chin-jaw-drop-incr": 0.2, "nose/nose-greek-incr": 0.3, "eyes/*-eye-eyefold-angle-down": 0.3})}
