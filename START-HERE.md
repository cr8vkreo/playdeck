# CR8V Station

CR8V Station includes Ringside I City Gloves and Ringside II After Dark, and newer builds arrive through online updates. Select a game, then Play. Internet access, an account and a Godot installation are unnecessary. The game version appears next to Play.

## Install

- **Android** — Open Playdeck-Android.apk on your ARM device. This is a self-signed test build. Android may ask for permission to install apps from the source you used. Only install builds you trust. Android 7 or newer and OpenGL ES 3 support are the baseline. Screen size, memory and GPU drivers affect gameplay. Test only while parked on a head unit.
- **Windows** — Extract the ZIP first. Keep Playdeck.exe and Playdeck.pck together. Windows may warn about the unsigned executable.
- **macOS** — Unzip and move Playdeck.app to Applications. The universal app targets Intel Macs on macOS 11+ and Apple silicon Macs on macOS 13+. It is ad hoc signed and has not been notarized.
- **Ubuntu** — Extract the archive and run `./Playdeck.x86_64` from the Ubuntu folder. Keep the WebRTC .so file next to it: online matches need it.

Use touch or a mouse, keyboard or controller. Swipe, or use the stick or D-pad, to scroll through the games. Down reaches the buttons, Cross or A confirms, Triangle or Y shows options and Circle or B goes back. Hold Options / Start for 1.2 seconds, press F10, or pause Ringside II and use the Exit to CR8V Station button in the top right corner. Android Back returns to the library. Game progress is stored locally and separately from the standalone Ringside app. Exiting a bout loses that unfinished bout.

**Saves:** each game keeps its progress (story, record, fighters you made, settings) in its own save folder, apart from the game files. Updates replace the game files only, so progress carries over, and so does everything in the launcher: name, picture, theme, friends, messages and play time. It is saved as you go, again when you exit, and with a spare copy in case the power goes. Uninstalling the app, or clearing its data on Android, is what removes saves.

On Android, touch buttons appear during fights when no controller is connected. Use a controller for full analog controls. Low graphics is the default on mobile. It reduces 3D resolution, spectators and effects in Ringside. Use Graphics on the library screen to change it.

## Private matches in Ringside I and II

For two players on the same device, choose Play → Versus. Use two controllers, a controller and keyboard, or the main keyboard and number pad. This works offline. It is head-to-head boxing.

For two devices, both players need CR8V Station 0.7.0 or newer and Ringside 0.9.10 or newer, each on the same version. Install updates on both devices first. The separate standalone boxing executables do not include this feature.

1. Open **Play together** and choose Internet or Same Wi-Fi on both devices. Neither mode needs an account or an IP address.
2. One player presses Create room and shares the 6-character code with one trusted person. Waiting rooms expire after five minutes. The other enters the code and presses Join room. With a controller, up and down change a letter and left and right move along.
3. You are now connected, and stay connected until one of you presses Leave room, closes CR8V Station or loses the connection. Pick a game: it opens on both devices.
4. Inside the game both players choose a fighter at the same time and press Ready. Fighters you made in the game are at the end of the list. The player who created the room then picks the arena (left and right) and the rules (up and down) and rings the bell. The creator fights from the blue corner.
5. After the scorecard you are back at the fighter select. No new code is needed. ONLINE in the main menu takes you back in after a story bout. Tab, or Share on a controller, opens the chat anywhere in the room.

Each player uses their own first controller or WASD and J/K, U/I, N/M. Move right to close from blue and left to close from red. Online fights cannot be paused. F10, holding Start or the small Leave button stops the fight and brings both players back to the fighter select.

Both devices simulate the fight. The connection check selects the countdown coordinator using round-trip timing, jitter, local frame stalls and connection setup time. It cannot read Wi-Fi signal strength. Each side predicts up to ten missing frames, replays corrected inputs and compares confirmed states. Unresolved disagreement stops the fight without a result; the room stays open. Online exhibitions do not change the solo record.

During a match, the bar at the bottom shows the real network ping. It also says when the signal is dropping packets, or when either device runs below 50 frames a second, since both can feel like lag. For the best connection use a cable or 5 GHz Wi-Fi, stop downloads and turn off any VPN.

Internet mode uses the public PeerJS service for introductions plus Google and Cloudflare STUN for discovering possible routes. The service sees connection metadata. The players exchange encrypted WebRTC data directly. Your opponent may see your IP address. Display names are self-selected. Keep codes private and play with people you trust. Same Wi-Fi mode uses local broadcast discovery on UDP 46943 and can run offline.

There is no TURN relay in this build. Some carrier networks, strict routers, firewalls and guest Wi-Fi networks block direct connections. Try a different network or Same Wi-Fi. Do not open inbound internet ports or disable your firewall. A VPN is optional and may interfere with discovery. The separate Friends list remains a LAN feature.

## Clips

While a game is open, the last stretch of it is kept ready. Hold **Share / Back** on the pad for half a second, or press **F8**, and it is saved. Open **Clips** on the home screen to watch, copy or delete what you saved, and to choose the length (15 seconds to 5 minutes), 1080p or 720p, and whether friends’ voices are in. Clips are MP4 files (H.264 and AAC) in your Videos folder, under CR8V Clips. Half a minute of 1080p is up to 17 MB.

- The picture is as sharp as your screen, up to 1080p. A computer that cannot keep up gets 720p for that game.
- Copy puts a clip on a flash drive or into any folder, and checks the copy. Google Drive opens in your browser next to your clips folder; CR8V Station never signs in to it.
- Your microphone is never recorded. Friends’ voices are left out unless you turn them on: ask them first.
- Nothing is uploaded. The pieces kept while you play are deleted when the game closes.
- Works on Linux and Windows (64-bit). Turn Recording off on the Clips page to save power.

Clips are made by a small build of FFmpeg (LGPL 2.1) with OpenH264 (BSD), without network code. The licences are in app/clipper, the source links and build script in tools/clipper/build.sh.

## Party chat

Open **Party** on the home screen and press Invite next to a friend who is online, or start a party and invite people later. Up to eight people can talk and write. Everybody needs CR8V Station 0.8.0 or newer. The party belongs to CR8V Station, not to a game: it stays open while you play, change games or fight each other, and closes for you when you leave it or exit.

- The microphone is only on while you are in a party. F9 turns it off and on, and so does the button on the Party page. The choice is remembered.
- In a game, Tab or Share / Back opens the party: write, mute or leave. An invite that arrives during a game shows as a notice, and the same button answers it. Names in the top left corner show who is talking.
- Silence turns one person off for you only. Friends’ volume and the microphone are chosen on the Party page.
- Use headphones. With speakers your friends may hear themselves.

Voice and text go directly between the members and are encrypted with a key only they have; there is no server in between. Friends of your friends can be in the same party, and everybody in it may see your IP address.

## Friends on private Wi-Fi

Open **Friends**. Your friend code (8 letters and numbers) is at the top. Send it to someone, or enter theirs and press **Send request**. It works from anywhere, not just the same Wi-Fi. If they aren't online yet, the request keeps trying, and arrives within about a minute of you both having CR8V Station open with Friends online. They get a pop-up with Accept and Decline. You can also press **Add friend** on the match screen or in the match chat to add your opponent.

To fight a friend, press **Fight** next to their name in Friends or Play together. A pop-up appears on their screen for 30 seconds. When they accept, both devices connect and go straight to the fighter select inside the game with no code to type. Both need the same CR8V Station and Ringside versions and must be in the launcher, not in a game.

**Messages:** press **Chat** next to a friend, or Tab during a game (the Share/Back button on a controller during an online match, or Messages in Ringside's pause menu). Messages to someone offline are sent once you're both online. During an online match you can chat with your opponent; your fighter stands still while the chat is open.

Friends from before 0.5.6 were tied to Wi-Fi addresses, so add them again with their code.

Friends uses the public PeerJS service that room codes use. The service only introduces the two devices, so it sees your IP address and which friend IDs connect. Names, messages and invites then go straight between you, encrypted. That also means anyone you give your friend code to can see your IP address while you are online. It is a free service without guarantees. Opening Friends turns it on; **Go offline** turns it off. Messages are kept unencrypted on your own device. The optional Wi-Fi game host uses TCP 46940 and a separate pairing code. Local traffic is unencrypted. Never forward that port to the internet.

## Online updates

Playdeck 0.3.0 and newer update themselves. Whenever the device is online, Playdeck checks this public repository (the updates branch of github.com/cr8vkreo/playdeck) at startup and every 30 minutes while you are in the library. Nothing needs to be typed in.

- **Games** download and install in the background, never during a fight. A message appears when an update is ready. Turn this off with **Updates → Playdeck online → Automatic game updates**. Undo an update under **Game updates**.
- **CR8V Station itself**: from 0.5.8 on it checks when it starts, fetches a small signed pack (about 3 MB) and opens with the new version, on every system and without a browser. While it is open it keeps checking and shows **Restart CR8V Station** when a new version is ready. With no connection it opens the newest version it has. A version that fails to start three times is dropped and the one before it returns. A complete new program is only needed when the engine or an add-on changes, which is rare; then **Updates** offers it.

Every file is checked against your publisher signature before it is used. A file from anyone else is refused. Games and saves stay when Playdeck updates.

Versions before 0.5.8 could not replace themselves on Windows and macOS, so install 0.5.8 once by hand. Updates after that arrive on their own. On Android keep the app installed and accept **Update**. Uninstalling or clearing app data can erase local games and saves.

### How updates get published

Pushing to the main branch of the playdeck repository runs **.github/workflows/publish.yml** on GitHub. It packs and signs every game whose build number went up. When `config/version` in app/project.godot goes up, it also builds and signs the launcher for every platform, plus CR8V-Launcher.pck, the pack installed launchers update themselves with. It publishes the signed game packages to the **updates** branch and launcher builds to a GitHub release. Keys never leave GitHub's encrypted secrets.

One-time setup, done in the playdeck repository under **Settings → Secrets and variables → Actions → New repository secret**:

| Secret | What to paste |
| --- | --- |
| `PLAYDECK_KEY` | the whole text of DeckPrivate/catalog.pem (the private key; app/catalog.pub is its public half) |
| `ANDROID_KEYSTORE_BASE64` | DeckPrivate/playdeck.p12 as base64 (`base64 -w0 playdeck.p12`) |
| `ANDROID_KEYSTORE_PASSWORD` | the text in DeckPrivate/password |

Only `PLAYDECK_KEY` is required. The workflow checks it matches app/catalog.pub, then re-signs the games built into the launcher with it (tools/sign_bundled.sh), so the copies of app/*.deck in the repository don't need to be signed by hand. Without the two Android secrets, games still publish but no Android launcher is built. To publish again without a code change, open **Actions → Publish updates → Run workflow**.

## Try an individual update

1. Choose a desktop host. In its **Updates** tab select **Import .deck file** and open a signed .deck file. You can also drop the file onto the launcher.
2. Open **Wi-Fi** on the host. Pick the local address for the same network as your Android device, then select **Start sharing**. Keep the launcher open and the host awake. If asked by your firewall, allow local connections on your trusted private network only.
3. On Android, open **Wi-Fi** and enter the host address and six-digit code under **Join a library**. Select **Connect**. The app remembers the host after a successful check.
4. On **Updates**, tap **Update** beside the game. Launch it from the library. To go back, choose **Undo update** and confirm. A game installed separately can be removed one build at a time. Bundled games remain available.
5. Stop sharing when finished. You can play on the client without the host.

## Your next builds

Use **Updates → Watch folder** on a desktop and choose a dedicated folder for signed .deck files. Newer builds in this folder install automatically while the launcher is at the library. It scans every five seconds. A synced folder also works once files have finished downloading locally. The host shares the installed versions with paired devices while sharing is on. Clients check at startup and about once a minute in the library. Select Check for updates to refresh now. You choose which games to update. Stop watching before rolling a build back, or remove it from the folder first.

The cloud workspace cannot write to your home network. A new package must reach the host folder once. You can copy it there, use your own file sync or build locally. You only need to replace the launcher for launcher or engine changes.

## Network and safety

Use a trusted private network only. Sharing is off by default. The host uses TCP port 46940. The pairing code is a basic access check. LAN traffic, including the code, is unencrypted. Do not forward the port to the internet. No internet matchmaking, online bouts, save sync or remote account management are included. A host shares all installed games, never your save files. Tap Forget host to disconnect a client. If pairing fails, check whether the host address changed, whether a firewall blocks the app, or whether guest Wi-Fi isolates devices.

The app checks a publisher signature and content hash before installing. Packages contain executable Godot scripts, run with the same permissions as the launcher and are intended for trusted playtests. Only publisher-signed packages are accepted. Keep the signing keys private.

Powered by Godot Engine. See [Godot licensing](https://godotengine.org/license/) and the included license notices. Ringside uses the Barlow Condensed typeface under the SIL Open Font License; the licence is in each game's fonts folder.

## Screen

CR8V Station fills the monitor it opens on. Press **F11** or use **Settings → Screen** to switch to a window sized to that monitor. **Exit** in the top right corner closes it: press it, or press Circle or B on the home screen, and choose Save and exit. Games keep their 16:10 picture, with thin bars at the sides on wider screens.

## Knockdowns and sparring in Ringside 0.9.4

- Down on the canvas: push the left or right stick (WASD on a keyboard) against the lean and keep the dot in the green circle until the ring fills. You have a count of ten. Each knockdown in a fight is harder than the last.
- Sparring in the main menu has two versions, open sparring and the defense drill. Left and right change it. Your sticks, buttons and combinations show on screen.
- Picture quality is in the main menu and the pause menu. Clicking the sticks does nothing.
