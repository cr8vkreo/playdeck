# Larger games and demo imports

Target CR8V Station 0.38.0 and Godot 4.7.2 Standard. Update the launcher before distributing the first large game. The new limits apply to games installed through Station. Opening a standalone project in the Godot editor is independent of those limits.

| Item | Budget |
| --- | --- |
| Signed game | 512 MiB ZIP payload plus a header under 8 KiB |
| Optional media | One native PCK per build, up to 512 MiB |
| Developer ZIP | 1 GiB expanded, 128 MiB per file, up to 32,768 entries in a standard single-volume ZIP |
| Launcher | 512 MiB per downloadable file |

## Adapt a demo

1. Open the original in a separate Godot project and check redistribution rights. Keep the required notices in a packaged text file. Copy only the parts the game needs into its own folder under games/.
2. Provide game.json and a scripted Ring.tscn or name another entry scene in game.json. Follow the existing game input, quit and save conventions. Replace dependencies on autoloads, native add-ons, C# and independent project settings. The launcher owns the scene tree. Developer copies need game.json too.
3. Use relative references for game scripts. Simple res:// and user:// paths in text resources are rewritten for this build and its saves. Keep the original .godot import cache outside the package.
4. For raw media, copy tools/demo_media.gd alongside your scripts. Use its texture, sound and model functions with project paths. Images support PNG, JPEG and WebP. Audio supports WAV and Ogg Vorbis. Models should be self-contained GLB files with embedded buffers and textures. Raw TTF, OTF, WOFF2 and BIN files are accessible through FileAccess. Load only what the current scene needs. Standard editor imports and arbitrary external PCKs are not mounted automatically.
5. Put optional media under optional/ inside the game. The publisher builds that folder into a separate, versioned PCK. Keep a small fallback in the base game and check for the optional file before use. A local developer copy includes its optional files directly. A copy extracted from an installed deck contains the base game only.

```gdscript
const Media = preload("demo_media.gd")

func court_texture() -> Texture2D:
    var detail := "res://optional/court.webp"
    if FileAccess.file_exists(detail):
        var image := Media.texture(detail)
        if image != null:
            return image
    return Media.texture("res://court.jpg")
```

## From Blender into a game

1. Select the model in Blender and run `tools/blend.py` there: `import sys; sys.path.insert(0, r'C:/Dev/playdeck/tools'); import blend; blend.send('redline', 'crate')`. It writes `games/redline/models/crate.glb` with its textures and animations inside, applies modifiers, leaves the scene as it was, and says how heavy the model is. Without opening Blender: `python tools/blend.py scene.blend redline crate Crate`, with a Python that has `bpy` 5.3.1.
2. Copy `tools/demo_media.gd` into the game once and load the model with `Media.model("res://models/crate.glb")`. Keep the node and `duplicate()` it when there are many.
3. Look at it with `python tools/play.py redline`, or `--shot look.png` for a picture. Nothing is packed or signed, and the saves of the launcher are not touched.

Makers and licences noted on imported assets are collected in `models/CREDITS.txt`, which travels with the game. Check them before a release. Models with shape keys keep their modifiers unapplied. Redline's cars and Ringside's fighters keep their own formats and tools.

## Release and recovery

The normal pack command produces a signed .deck and, when applicable, a sibling .pck. The optional pack size and SHA-256 are part of the signed deck header. Increment the game build for changes to either artifact. Keep source files within the host's individual Git file limits. Publishing large output files to Releases does not increase the source file limit.

The workflow runs tools/publish_media.py after signing and before pushing the feed. ZIP bodies from 32 MiB upward and all optional packs use 16 MiB pieces under content-<sha256> prereleases. Keep those releases available for existing installations. The feed supplies signed metadata and the client derives download paths from its fixed repository. Small games continue to use whole signed .deck downloads. In a manual release, run the media step on the prepared updates checkout before committing it, with the GitHub CLI authenticated and GITHUB_REPOSITORY set to the target owner/repo.

The store shows total progress. Retry a segmented download to resume at a completed part. The launcher verifies the entire staged file before installation. A failed hash discards the partial file. A new build uses its own path and the previous build remains available for rollback. Wi-Fi sharing and local deck installs transfer the base game. The optional media button is in Store → installed game → Details. Each new build has its own optional pack.

Budget for a signed deck, another copy of its ZIP for mounting, a temporary part, optional media and previous versions. Free-space checks reserve 16 MiB when the platform reports a positive amount. A platform that cannot report capacity relies on write checks. Keep enough space for the old build until the new one opens.

## Tests

Run `python3 tests/large_packages.py` with Godot, Python 3.11+ and OpenSSL on PATH. It uses a throwaway signing key, temporary game, mock release storage, loopback HTTP and local TCP. Run `DECK_TEST_MIB=511 python3 tests/large_packages.py` to approach the cap with several GiB of free space. Run `bash tests/betas.sh` for beta publishing. Test the first production candidate on Android for memory, real network behavior and loading time.
