# CR8V Station

Read START-HERE.md for installation and local sharing. The Godot 4.8 Standard project is in app/. The Windows, Linux, macOS and Android presets share the same launcher and portable game modules. No browser or external runtime is used.

## Downloads for 0.17.0

[Android / ATOTO](https://github.com/cr8vkreo/playdeck/releases/download/v0.17.0/Playdeck-Android.apk) · [Ubuntu with both games](https://github.com/cr8vkreo/playdeck/releases/download/v0.17.0/CR8V-Station-0.17.0-Ubuntu-x86_64.tar.gz) · [Windows, macOS and all other files](https://github.com/cr8vkreo/playdeck/releases/tag/v0.17.0)

Install the APK over your current Playdeck installation to keep your saves. If Android refuses the update, keep the old app installed and check the signing identity. The APK includes Ringside I 0.9.10 and Ringside II 0.9.17. Online matches on Android require a 64-bit ARM system. Party voice starts muted on Android until you choose to enable it.

For offline play, use the individual Ubuntu builds or extract a Godot project and import its `project.godot` in a compatible Godot 4 editor. The projects have touch controls. They were tested on Linux. iOS editor compatibility is unverified.

## Release the launcher and games

Releases are automatic. On every push to main, .github/workflows/publish.yml signs new game builds and, when the version in app/project.godot is newer than the published one, exports and signs the launcher. It publishes feed.json and small decks to the updates branch, large game data and optional media to content prereleases, and launcher release assets named Playdeck-Android.apk, Playdeck-Linux.x86_64, Playdeck-Ubuntu.tar.gz, Playdeck-Windows.zip and Playdeck-macOS.zip. START-HERE.md lists the repository secrets it needs. Keys live only in those secrets.

The launcher reads them through app/releases.gd. Every game header and the launcher entry in feed.json are signed with the publisher key in app/catalog.pub. Launcher downloads must match the signed size and SHA-256. Download addresses come from the fixed repository name, never from the feed. app/start.gd runs first: it checks the feed, keeps CR8V-Launcher.pck in user://launcher/ and loads it over the built-in files. It is always the copy inside the installed program, so raise BASE in it when a pack needs a newer program (engine or add-on). tools/publish.py builds the feed. It refuses to publish changed game files under an existing build number.

To release a launcher change, increment config/version in app/project.godot and version/code and version/name in app/export_presets.cfg, then push. tools/export.sh and tools/bundle.sh still work for local builds with DeckPrivate beside this checkout. Run `bash tests/store.sh` to test the store, `bash tests/selfupdate.sh` to test the launcher updating itself with real exported builds, `bash tests/online.sh` to test the online path against a local feed signed with a throwaway key, and `godot --headless --path app -s "$(realpath tests/releases.gd)"` for the offline checks.

## Work on a game

The separate sources in games/ are the launcher versions. The original standalone projects remain unchanged. games/ringside incorporates the host’s Android Back handling. Each project has game.json with a stable ID, a version label and a strictly increasing integer build. Keep the format and signing identity stable. Save paths are namespaced by game ID. Nothing migrates standalone saves automatically.

From the Playdeck directory, run `python3 tools/pack.py games/ringside ringside.deck` to package one. Supply a private publisher key with --key or PLAYDECK_KEY. The cloud project keeps signing material in a separate owner-only sibling directory DeckPrivate, excluded from downloads. Back up your keys privately before moving workspaces. If rebuilding independently, create your own private RSA key with OpenSSL, replace app/catalog.pub with its matching PEM public key and repack both app/*.deck files before exporting. A different publisher key requires installing a new launcher build. Keep the same Android key for in-place upgrades.

The packer creates a signed metadata line followed by a ZIP. It signs game ID, build, display data, byte count and SHA-256 using OpenSSL. The client verifies these with Godot Crypto, stages the file and renames it after a successful read-back. It mounts only verified game resources in version-specific paths. No subsequent game overwrites another game's files. The library scans installed versions and selects the newest per ID at startup. Previous releases stay available for rollback. Avoid reusing build numbers.

## Module scope

New games are ordinary Godot projects packed by Godot itself: see [NATIVE.md](NATIVE.md). What follows is the older kind of package.

Use a self-contained 1280 × 800 Godot 4.8 scene called Ring.tscn or specify an entry .tscn in game.json. The root needs a script. Use relative resource references or simple res:// paths and user:// save filenames. The packer supports GDScript, text scenes and resources, shaders, JSON, text, and raw media. Each signed deck supports a 512 MiB ZIP payload and one optional native media pack up to 512 MiB. See [larger games and demo imports](PACKAGES.md) for paths, supported formats and download behavior. New games need their own input handling and use the default cover until integrated. The two bundled games have custom touch controls. The launcher owns the scene tree, back action and frame limit. Return to the library through the overlay rather than quitting.

## Verify and export

Use Godot 4.8 Standard and matching export templates. Run `godot --headless --path app --import`, then `bash tests/run.sh` on Linux. It uses temporary user-data directories, TCP loopback and a test-only PIN. The visual capture harness expects a writable /tmp/playdata directory and a graphical display.

tools/export.sh is the Linux build recipe. Configure the Godot editor with Android SDK and Java paths, set ANDROID_BUILD_TOOLS to the installed build tools directory and provide DeckPrivate/playdeck.p12 with alias playdeck and a private password file at DeckPrivate/password. The Android preset deliberately exports unsigned for zipalign and apksigner. Only distribute the signed result. Ship Godot-LICENSE.txt and Godot-COPYRIGHT.txt alongside desktop builds.

Checks in the cloud included the local host and client update, wrong PIN, altered and incomplete packages, update isolation, reopening the updated scene, rollback, both games, a touch jab, low graphics and returning to the launcher. Physical Android, Windows and macOS operation, actual Wi-Fi and performance on the ATOTO require device testing.
