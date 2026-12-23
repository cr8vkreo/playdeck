# Fighter models

Blender's Python module sculpts, paints and rigs every fighter from code. The
result goes into `flesh/` in each Ringside module, which `flesh.gd` turns into
meshes, skins and expressions when the game starts. `looks.gd` says who wears what.

    pip install bpy numpy scipy scikit-image pillow fonttools brotli
    python tools/sculpt/build.py out
    cp out/* games/ringside/flesh/ && cp out/* games/ringside_i/flesh/

- `body.py` builds, `face.py` and `headparts.py` heads and expressions,
  `hair.py` hair and headwear, `kit.py` gloves, trunks and boots, `shirts.py`,
  `robot.py`.
- `rig.py` bones and weights. The bone names have to match `flesh.gd`.
- `build.py` holds the proportions of each head (`FACES`) and writes the files.

The models only follow the joints in `model.gd`. They never feed the rules, so
they cannot change a fight or an online match.
