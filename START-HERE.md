# Playdeck • Local playtest library

Ringside 0.3.0 and Corner 0.1.0 are included, and newer builds arrive through online updates. Select a game, then Play. Internet access, an account and a Godot installation are unnecessary. The game version appears next to Play.

## Install

- **Android** — Open Playdeck-Android.apk on your ARM device. This is a self-signed test build. Android may ask for permission to install apps from the source you used. Only install builds you trust. Android 7 or newer and OpenGL ES 3 support are the baseline. Screen size, memory and GPU drivers affect gameplay. Test only while parked on a head unit.
- **Windows** — Extract the ZIP first. Keep Playdeck.exe and Playdeck.pck together. Windows may warn about the unsigned executable.
- **macOS** — Unzip and move Playdeck.app to Applications. The universal app targets Intel Macs on macOS 11+ and Apple silicon Macs on macOS 13+. It is ad hoc signed and has not been notarized.
- **Ubuntu** — Extract the archive and run `./Playdeck.x86_64` from the Ubuntu folder.

Use touch or a mouse, keyboard or controller. On a pad use the D-pad to select a game, Cross or A to confirm and shoulder buttons to switch tabs. Hold Options / Start for 1.2 seconds, press F10 or tap Library to leave a game. Android Back returns to the library. Game progress is stored locally and separately from the standalone Ringside app. Exiting a bout loses that unfinished bout.

On Android, touch buttons appear during fights when no controller is connected. Use a controller for full analog controls. Low graphics is the default on mobile. It reduces 3D resolution, spectators and effects in Ringside. Use Graphics on the library screen to change it. Corner is a 2D game.

## Online updates

Playdeck 0.3.0 and newer update themselves. Whenever the device is online, Playdeck checks this public repository (the updates branch of github.com/cr8vkreo/playdeck) at startup and every 30 minutes while you are in the library. Nothing needs to be typed in.

- **Games** download and install in the background, never during a fight. A message appears when an update is ready. Turn this off with **Updates → Playdeck online → Automatic game updates**. Undo an update under **Game updates**.
- **Playdeck itself**: when a new version is out, **Updates** shows **Playdeck • v…**. On Android, tap **Download and install**, then **Install** on the Android screen. The first time, Android asks you to allow Playdeck to install apps. On Ubuntu, tap **Update and restart**. On Windows and macOS the download opens in your browser.

Every file is checked against your publisher signature before it is used. A file from anyone else is refused. Games and saves stay when Playdeck updates.

Install 0.3.0 over 0.2.0 once by hand. Updates after that arrive on their own. On Android keep the app installed and accept **Update**. Uninstalling or clearing app data can erase local games and saves.

### How updates get published

Pushing to the main branch of the playdeck repository runs **.github/workflows/publish.yml** on GitHub. It packs and signs every game whose build number went up. When `config/version` in app/project.godot goes up, it also builds and signs the launcher for every platform. It publishes the signed game packages to the **updates** branch and launcher builds to a GitHub release. Keys never leave GitHub's encrypted secrets.

One-time setup, done in the playdeck repository under **Settings → Secrets and variables → Actions → New repository secret**:

| Secret | What to paste |
| --- | --- |
| `PLAYDECK_KEY` | the whole text of DeckPrivate/catalog.pem (the private key; app/catalog.pub is its public half) |
| `ANDROID_KEYSTORE_BASE64` | DeckPrivate/playdeck.p12 as base64 (`base64 -w0 playdeck.p12`) |
| `ANDROID_KEYSTORE_PASSWORD` | the text in DeckPrivate/password |

Only `PLAYDECK_KEY` is required. The workflow checks it matches app/catalog.pub, then re-signs the games built into the launcher with it (tools/sign_bundled.sh), so the copies of app/*.deck in the repository don't need to be signed by hand. Without the two Android secrets, games still publish but no Android launcher is built. To publish again without a code change, open **Actions → Publish updates → Run workflow**.

## Try an individual update

1. Choose a desktop host. In its **Updates** tab select **Import .deck file** and open the included **Corner-0.2.0.deck**. You can also drop the file onto the launcher. The new Corner tracks clean punches and accuracy. Ringside stays at 0.3.0.
2. Open **Wi-Fi** on the host. Pick the local address for the same network as your Android device, then select **Start sharing**. Keep the launcher open and the host awake. If asked by your firewall, allow local connections on your trusted private network only.
3. On Android, open **Wi-Fi** and enter the host address and six-digit code under **Join a library**. Select **Connect**. The app remembers the host after a successful check.
4. On **Updates**, tap **Update** beside Corner. Launch it from the library. To go back, choose **Undo update** and confirm. A game installed separately can be removed one build at a time. Bundled games remain available.
5. Stop sharing when finished. You can play on the client without the host.

## Your next builds

Use **Updates → Watch folder** on a desktop and choose a dedicated folder for signed .deck files. Newer builds in this folder install automatically while the launcher is at the library. It scans every five seconds. A synced folder also works once files have finished downloading locally. The host shares the installed versions with paired devices while sharing is on. Clients check at startup and about once a minute in the library. Select Check for updates to refresh now. You choose which games to update. Stop watching before rolling a build back, or remove it from the folder first.

The cloud workspace cannot write to your home network. A new package must reach the host folder once. You can copy it there, use your own file sync or build locally. You only need to replace the launcher for launcher or engine changes.

## Network and safety

Use a trusted private network only. Sharing is off by default. The host uses TCP port 46940. The pairing code is a basic access check. LAN traffic, including the code, is unencrypted. Do not forward the port to the internet. No internet matchmaking, online bouts, save sync or remote account management are included. A host shares all installed games, never your save files. Tap Forget host to disconnect a client. If pairing fails, check whether the host address changed, whether a firewall blocks the app, or whether guest Wi-Fi isolates devices.

The app checks a publisher signature and content hash before installing. Packages contain executable Godot scripts, run with the same permissions as the launcher and are intended for trusted playtests. Only publisher-signed packages are accepted. Keep the signing keys private.

Powered by Godot Engine. See [Godot licensing](https://godotengine.org/license/) and the included license notices.
