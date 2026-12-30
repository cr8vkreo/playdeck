# Multiverse Brutal (working title), id `brutal`

A tag-team fighter with the speed, juggles and long combos of Ultimate Marvel vs Capcom 3, heavy and
brutal hits, comic-book look. Every character is our own: energy of the genre, but no name, costume, logo,
signature move or likeness of Marvel, DC, Mortal Kombat, Capcom or a real person.

## First version (nothing more)
One against one, two fighters, one stage, versus a second player or the computer, and a training room.
It is done when hits and juggles feel great. Built so that 3 vs 3, assists and tags can follow.
- `thunder`: a storm god. Big, slow, armoured, huge damage, lightning.
- `ninja`: a fire ninja. Small, fast, tricky, teleports, long combos, flames.

## Fixed technical decisions
1. Godot 4.8, Compatibility renderer, 3D fighters on a 2D plane (x right, y up). 1 unit = 1 metre.
2. Godot's native animation only: FBX import with BoneMap and SkeletonProfileHumanoid, AnimationLibrary,
   AnimationPlayer / AnimationTree, SkeletonModifier3D. No converter, no format of our own.
   Bones have the names of SkeletonProfileHumanoid, with all fingers.
3. The fight is a simulation of 60 ticks a second, apart from everything that is seen or heard. Whole numbers
   only (positions in millimetres), own seeded random numbers, no engine physics: same input, same fight.
   Animations follow the simulation (seek / manual advance), never the other way round. Hitstop freezes both.
4. Moves are data, not code: frames, boxes, damage, hitstun, launch, cancels, sounds, effects.
5. The simulation reports events (hit, block, launch, bounce, super, ko ...); picture, sound and display listen.
6. Files that can be packed: .gd .tscn .gdshader .tres .json .txt .ogg .jpg .png .webp .wav .woff2 .ttf .glb.
   No .res, .scn or .fbx. Raw Mixamo files never go into the repository. Entry scene `Ring.tscn`.
7. Blood and gore can be switched off in the settings.

## Who owns which files (in games/brutal/)
- researcher: `research.md`
- designer: `DESIGN.md`, `moves/*.json` (move data)
- programmer: `*.gd` for simulation, input, computer player, animation; `anim/*.tres`; `check_*.gd`
- artist: `fighters/`, `stage/`, `fx/` (models, materials, shaders, effect scenes)
- interface: `ui/`, `sfx/`, `fonts/`
- lead: `PLAN.md`, `game.json`, `Ring.tscn`, `CREDITS.txt`
