# Shared asset library

Free assets kept for Ringside and future Playdeck games. Each entry was checked
for a licence that allows use in a game you publish. Games do not load from
this folder: copy what a game needs into its own folder under `games/`, with
the licence file next to it, so its .deck package carries both.

| Folder | What it is | Licence | Source |
|---|---|---|---|
| `shaders/psx/` | PS1-style shaders: vertex snapping, affine textures, fog, colour banding and dither, LCD and blur post effects (Godot 4) | MIT | [MenacingMecha/godot-psx-style-demo](https://github.com/MenacingMecha/godot-psx-style-demo) @ 91bd249 |
| `addons/phantom_camera/` | Phantom Camera: follow, framing, look-at and smooth blends for Camera2D and Camera3D (Godot 4.4+) | MIT | [ramokz/phantom-camera](https://github.com/ramokz/phantom-camera) @ 83f3b1a |
| `sounds/hits37/` | 37 punch and hit sounds | CC0 | [qubodup, OpenGameArt](https://opengameart.org/content/37-hitspunches) |
| `sounds/cc0_100/` | 100 everyday effects: bells, doors, impacts, footsteps and more | CC0 | [rubberduck, OpenGameArt](https://opengameart.org/content/100-cc0-sfx) |
| `sounds/synth50/` | 50 retro synth effects | CC0 | [rubberduck, OpenGameArt](https://opengameart.org/content/50-cc0-retro-synth-sfx) |
| `sounds/retro512/` | 512 retro game effects: menus, coins, jumps, explosions, alarms, loops | CC0 | [Juhani Junkala, OpenGameArt](https://opengameart.org/content/512-sound-effects-8-bit-style) |
| `sounds/ui_library/` | 105 menu and interface sounds | CC-BY 3.0: credit "UI sounds by Little Robot Sound Factory" | [OpenGameArt](https://opengameart.org/content/ui-sound-effects-library) |

Ringside's RETRO graphics setting is built from `shaders/psx/` (see
`games/ringside/retro.gdshader`).

Sounds are OGG Vorbis, converted from the originals where needed, with each pack's licence in its folder.

## Templates

- `templates/multiplayer_3d/` — Godot 3D Multiplayer Template 2.0.0 by Carlos
  Moreira. Code is MIT. Models and textures are CC0, except the hats (CC-BY 3.0,
  credit required): see the ATTRIBUTIONS.md files inside. Hosts up to 10 players
  or runs as a headless server: `./run_headless_server.sh`, UDP port 8080. Not
  used by any game yet.

## Tools, not stored here

- **Godot MCP servers** let an AI assistant open the Godot editor and run
  projects on your own computer: [Coding-Solo/godot-mcp](https://github.com/Coding-Solo/godot-mcp)
  (MIT), [tomyud1/godot-mcp](https://github.com/tomyud1/godot-mcp),
  [hi-godot/godot-ai](https://github.com/hi-godot/godot-ai). They run the
  editor locally, so they add load to that computer. Cloud sessions build and
  test with headless Godot instead.

## Adding to the library

Keep the original licence file with each item, note the source and commit, and
add a row above. Only CC0, MIT, CC-BY (with credit in the game) or similarly
permissive licences. No ripped game audio or art.
