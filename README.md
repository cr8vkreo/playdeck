# Playdeck 0.3.0

Read START-HERE.md for installation and local sharing. The Godot 4.7.2 Standard project is in app/. The Windows, Linux, macOS and Android presets share the same launcher and portable game modules. No browser or external runtime is used.

## Release the launcher and games

Releases are automatic. On every push to main, .github/workflows/publish.yml signs new game builds and, when the version in app/project.godot is newer than the published one, exports and signs the launcher. It publishes feed.json and decks/<id>-<build>.deck to the updates branch of this repository, and launcher release assets named Playdeck-Android.apk, Playdeck-Linux.x86_64, Playdeck-Ubuntu.tar.gz, Playdeck-Windows.zip and Playdeck-macOS.zip. START-HERE.md lists the repository secrets it needs. Keys live only in those secrets.

The launcher reads them through app/releases.gd. Every game header and the launcher entry in feed.json are signed with the publisher key in app/catalog.pub. Launcher downloads must match the signed size and SHA-256. Download addresses come from the fixed repository name, never from the feed. app/start.gd runs first: it checks the feed, keeps CR8V-Launcher.pck in user://launcher/ and loads it over the built-in files. It is always the copy inside the installed program, so raise BASE in it when a pack needs a newer program (engine or add-on). tools/publish.py builds the feed. It refuses to publish changed game files under an existing build number.

To release a launcher change, increment config/version in app/project.godot and version/code and version/name in app/export_presets.cfg, then push. tools/export.sh and tools/bundle.sh still work for local builds with DeckPrivate beside this checkout. Run `bash tests/selfupdate.sh` to test the launcher updating itself with real exported builds, `bash tests/online.sh` to test the online path against a local feed signed with a throwaway key, and `godot --headless --path app -s "$(realpath tests/releases.gd)"` for the offline checks.

## Work on a game

The separate sources in games/ are the launcher versions. The original standalone projects remain unchanged. Use games/corner_plus for the next Corner build. games/corner is the bundled baseline. games/ringside incorporates the host’s Android Back handling. Each project has game.json with a stable ID, a version label and a strictly increasing integer build. Keep the format and signing identity stable. Save paths are namespaced by game ID. Nothing migrates standalone saves automatically.

From the Playdeck directory, run `python3 tools/pack.py games/corner_plus feed/Corner-0.2.0.deck` to package an example. Supply a private publisher key with --key or PLAYDECK_KEY. The cloud project keeps signing material in a separate owner-only sibling directory DeckPrivate, excluded from downloads. Back up your keys privately before moving workspaces. If rebuilding independently, create your own private RSA key with OpenSSL, replace app/catalog.pub with its matching PEM public key and repack both app/*.deck files and the example before exporting. A different publisher key requires installing a new launcher build. Keep the same Android key for in-place upgrades.

The packer creates a signed metadata line followed by a ZIP. It signs game ID, build, display data, byte count and SHA-256 using OpenSSL. The client verifies these with Godot Crypto, stages the file and renames it after a successful read-back. It mounts only verified game resources in version-specific paths. No subsequent game overwrites another game's files. The library scans installed versions and selects the newest per ID at startup. Previous releases stay available for rollback. Avoid reusing build numbers.

## Module scope

Use a self-contained 1280 × 800 Godot 4.7.2 scene called Ring.tscn or specify an entry .tscn in game.json. The root needs a script. Use relative resource references or simple res:// paths and user:// save filenames. The packer supports GDScript, text scenes and resources, shaders, JSON and text. Keep each module under 32 MiB compressed. Binary imported art, independent project settings, native extensions, C#, autoloads and arbitrary third-party APKs or PCKs are outside this first packer. New games need their own input handling and use the default cover until integrated. The two bundled games have custom touch controls. The launcher owns the scene tree, back action and frame limit. Return to the library through the overlay rather than quitting.

## Verify and export

Use Godot 4.7.2 Standard and matching export templates. Run `godot --headless --path app --import`, then `bash tests/run.sh` on Linux. It uses temporary user-data directories, TCP loopback and a test-only PIN. The visual capture harness expects a writable /tmp/playdata directory and a graphical display.

tools/export.sh is the Linux build recipe. Configure the Godot editor with Android SDK and Java paths, set ANDROID_BUILD_TOOLS to the installed build tools directory and provide DeckPrivate/playdeck.p12 with alias playdeck and a private password file at DeckPrivate/password. The Android preset deliberately exports unsigned for zipalign and apksigner. Only distribute the signed result. Ship Godot-LICENSE.txt and Godot-COPYRIGHT.txt alongside desktop builds.

Checks in the cloud included the local host and client update, wrong PIN, altered and incomplete packages, update isolation, reopening the updated scene, rollback, both games, a touch jab, low graphics and returning to the launcher. Physical Android, Windows and macOS operation, actual Wi-Fi and performance on the ATOTO require device testing.
