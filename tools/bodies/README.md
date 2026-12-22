# Ringside fighter bodies

`games/ringside/body/` holds the realistic fighter bodies: one skinned mesh per fighter (`body_*.res`) plus skin, eye and eyebrow textures. They're built from MakeHuman data, which its authors released under CC0 1.0 (public domain). We read that data from the `ara3d-data` npm package, which repackages it.

To rebuild after changing a fighter in `fighters.json`:

```bash
npm pack ara3d-data && mkdir -p /tmp/ara3d && tar xzf ara3d-data-*.tgz -C /tmp/ara3d
python3 tools/bodies/build.py /tmp/ara3d/package/assets /tmp/raw tools/bodies/fighters.json
```

Then bake the textures and meshes with Godot 4.7. Copy the skin, eye and eyebrow images you want into one folder first; the folder names below are examples:

```bash
godot --headless -s tools/bodies/bake.gd -- /tmp/raw games/ringside/body /tmp/tex skin_african=skin_young_african_male_bare.jpg skin_caucasian=skin_young_caucasian_male_bare.jpg skin_asian=skin_young_asian_male_bare.jpg skin_caucasian_older=skin_middleage_caucasian_male_bare.jpg skin_african_older=skin_middleage_african_male_bare.jpg eyes=eyes_brown.png brows=eyebrows_eyebrow001.png
```

How the bodies are put together:

- `body_male1591` is MakeHuman's low-poly game body, about 1,900 triangles. Hands and feet are dropped because gloves and boots cover them.
- Every MakeHuman bone maps onto one of Ringside's 15 skeleton bones. `model.gd` copies the rigid rig pieces onto those bones each frame, so the existing animation, ragdoll and hit timing all drive the real body.
- `model.gd` also widens the bones (`GIRTH`), cheaply, to give boxer proportions.
