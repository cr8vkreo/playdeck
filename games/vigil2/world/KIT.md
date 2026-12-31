# The castle kit: decision, measures, how to build with it

**Decision: our own pieces on a 4 m grid, with Poly Haven's stone pictures. Modular Fort 01 is not used.** It steps at 7.41 m and 14.56 m, so nothing of ours (rooms, roofs, 2 m half pieces) could share its grid; it has no insides; and its joints show as thin dark lines because each piece carries its own picture edges. Our stone repeats every 4 m and its age, damp and moss come from the place in the world (`kit/stone.gdshader`), so no joint shows. The fort stays a reserve for a second, foreign-looking castle.

## Measures
- Grid 4 m, half 2 m, turned only by 90 degrees, never stretched. Front of a wall = local **+Z** (the yard side) at z = 0, it runs from x = 0 to 4, thickness 1.0 m towards -Z. Foot at -0.2, head at 4.0, a battlement stands on 4.0 and ends at 5.04, its merlons at 5.95.
- Skin of a wall: sinks at most 0.028 m, the same at both ends of every piece, never bulges out. Dressed stones stand out 0.022-0.03, plinth 0.10 (0.42 high), bands 0.07.
- **Tongue:** each wall reaches 0.12 m into the neighbour at its x = 4 end, hidden inside. It closes the joint. The last wall of a row must therefore end in a `corner` or against another wall; for a free end use `wall_end` (it closes the right-hand end).
- Beside a buttress or plinth the player gains 0.42 m. Highest jump from the floor lands at 1.81 m, so nothing below **2.05 m** may close an area.
- Pictures: 4 m a repeat for masonry and earth (512 pixels a metre), 2 m for dressed stone (1024).

## Pieces (triangles)
| Piece | | Piece | |
|---|---|---|---|
| wall_a plain, wall_b arrow slit, wall_c walled-up door | 1044, 1616, 2064 | corner turret 3 x 3 m, 8.4 high, pivot in its middle | 8058 |
| wall_broken_a falls, _b low, _c rises (to the right) | about 5000 | wall_end 2 m | 1596 |
| battlement_a, _b with a broken merlon | 1104, 1004 | battlement_c comes down, _d goes up: beside broken walls | about 1500 |
| gate 2.4 x 3.35 m, grating down | 4366 | buttress over a joint, stands out 0.72 | 1012 |
| pillar, pillar_broken 1.2 x 1.2 x 5 | 1492, 1380 | stairs_1m, stairs_2m: 3 m wide, 0.20 up, 0.32 in, ramp 32 degrees | 676, 1336 |
| ledge_1m_7 (7 x 8), ledge_2m_10, _11 (x 5), ledge_3m_4 (4 x 5) | 4000-6300 | paving_a, _b, _c 4 x 4 m, **never turn them**: their stones reach into the next tile | 2256-2696 |
| stone_call, target, target_man, heap | 600-1740 | | |

The four ledges have the odd sizes of the first practice yard (`play/yard/yard.gd`); the big castle gets ledges in steps of 2 m.

**Against repetition:** a, b, c by turns, so the same wall comes back after 12 m. Buttresses over some joints, a slate-mended patch wherever the noise says so.

## Openings (the only holes, on purpose)
Gate: bars, solid shape in the grating. Ten arrow slits 0.14 m wide (arrows pass, bodies do not). The broken west wall is open above 2.05 m.

## Solid shapes
Use the **`.tscn`** of a piece, not its `.glb`: the `.glb` is only what one sees, the `.tscn` is that plus one StaticBody3D `Solid` with BoxShape3Ds and, where a box does not fit, convex shapes. `kit.py` writes both; nothing runs on import. Straight things must be boxes: the player hung on general convex shapes. The straw targets carry the metadata `kind = "straw"`. Keep neighbouring hulls flush: a hull that stands out over a box catches his shoulder.

## Marks in arena.tscn
`Stone_<who>` five times at the calling stone (`arena.gd` writes the names over them), `Come_gate_1`, `_2` just inside the gate, `Come_far_1` between the ledges, `_2` at the foot of the stairs, `_3` in the north-west: where endless foes enter.

## Light
`light/evening.tscn` (sun, air) and `light/evening.tres` (sky, haze, SSAO, glow) work in any scene. The sun is live, everything it bounces and the sky's light are baked (`Baked`, LightmapGI). **After moving any piece: select `Baked`, press "Bake Lightmaps"** (about 30 s), save. `*.unwrap_cache` must stay in Git: without it another machine lays the second UV out differently and the baked light lands in the wrong place (tried: Linux without the files differs, with them it is equal).

## Sources
`C:\Dev\CR8V-Assets\Blender_Files\Vigil_Reborn\world\`: `shapes.py`, `kit.py` (pieces), `land.py` (country, keep, Lamp), `build_arena.gd`, `build_grass.gd`, `build_fx.gd`, `clean_sky.py` (paints the jet trails out of the sky). A changed piece: `blender -b --factory-startup -P kit.py -- <...>/world/kit wall_a`.
`land/ground.glb` is the one open mesh: a landscape without an underside.

## Text resources only
A file that points to other files (`res://...`) must be a text resource (`.tres`, `.tscn`): the packer moves the game to another folder and rewrites the paths, which it cannot do inside binary `.res` or `.lmbake` files. After each light bake: load `arena.lmbake`, save it with `ResourceSaver` as `arena_light.tres`, point `arena.tscn` to that one and delete the `.lmbake`. The same goes for `grass/tuft.tres`.
