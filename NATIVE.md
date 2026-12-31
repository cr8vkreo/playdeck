# Games as Godot projects

New games are ordinary Godot 4.8 projects, packed by Godot's own export. Open the game's folder in Godot, press play, use whatever the editor offers. Older games keep their old package until somebody moves them over; both kinds work side by side.

## What a game folder has

- `project.godot`, so that it opens in Godot. Renderer: Compatibility, which runs on everything. A game that needs more sets Forward+ (or Mobile) here, and the launcher starts itself anew with it for that game.
- `Ring.tscn` (or the scene named as `entry` in game.json), its root with a script.
- `game.json` as before, with `"native": true`. Optional: `"exclude": ["folder/tool.gd"]` for things that stay out, `"include": ["*.xyz"]` for files the game reads itself (json, txt, cfg, csv, dat and bin always come along).
- The `.import` and `.uid` files Godot makes. They hold the choices for every picture, model and sound, so commit them. In .gitignore, `!games/NAME/**/*.import` lets them through.
- `case/`, what the launcher shows: `cover.jpg` (688 x 868), and if there is one `preview.ogv` (528 x 336, Theora, 25 pictures a second, about 7 seconds, no sound), `shot1.jpg` to `shot3.jpg` (960 x 600) and `about.json` (`sub`, `tint`, `pitch`, `told`, `past`). A new game needs no launcher update for its cover. An empty `.gdignore` keeps Godot out of the folder.

Use `res://` and `user://` as in any project and load things with `load` and `preload`. Pictures for 3D: set them to VRAM Compressed with mipmaps in the Import tab.

The launcher lends the game its input actions, physics ticks, `class_name` list, global shader parameters and uid:// numbers, and takes them back when the game is left. What does not work, because the launcher owns the running program: autoloads (use `preload` with static variables), `@tool` scripts, editor plugins, native extensions, and scenes changed with `change_scene_to_file`. The packer says so when it finds one of the first four.

Try it: `python3 tools/native.py export games/NAME NAME 1 out.zip`, or `tools/pack.py` for a signed package, as always. Both need Godot 4.8 on the PATH.

## How it is published

A push runs the pushed branch's own copy of .github/workflows/publish.yml, with the scripts from main. After changing it on main, bring it over to beta/next too.

The workflow lets Godot export before the signing key is on the machine, then signs. A game is packed once for each build: `source` in its signed line is the checksum of the folder, and as long as that stays the same nothing is packed or sent again. Native builds of full releases are in the list `native` of feed.json, because launchers before 0.40 refuse a list with lines they do not know.

A game over 4 MB goes out in two packs: the base with everything, once, and beside it the files that changed since. An update is only the second. When a third of the base has changed, a new base is made. `bases/` on the updates branch says what is in each. A file that was removed from the game stays in the base until then, so do not test for one that is gone.

## How large a game may be

As large as it needs to be. The launcher, the packer and the publisher have no maximum: a download is as long as its signed line says and needs that much free storage. Content goes to Releases in pieces of 16 MiB, 900 to a release (`content-<sha>`, then `content-<sha>-1` and so on), because GitHub takes 1000 files in one. The frame rate is the project's own choice (Application > Run > Max FPS); without one the screen decides.

What does have a limit is GitHub itself: 100 MiB for a single source file in the repository, and the free disk of the machine that packs the games, which needs about three times the size of the game. Split a larger model or video before it gets there.

Launchers before 0.41 do not list a game with a part over 512 MiB, so people update the launcher first.

## Going back

- On one device: Updates, previous version.
- For everybody: take the change back in Git (`git revert`) and push. A beta gets its new build by itself; a full release needs a higher `build` in game.json. The source of every version ever published stays in Git.
- The `updates` branch holds the build people have and the two before it, for every game, and is always one single commit. Those are for a quick look or a quick comparison; `kept.json` says what they are. Large content on Releases follows the same rule (tools/keep.py).
