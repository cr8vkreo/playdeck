# CR8V Station

CR8V Station includes Ringside II, and newer builds arrive through online updates. Select a game, then Play. Internet access, an account and a Godot installation are unnecessary. The game version appears next to Play.

## Install

- **Android** — Open Playdeck-Android.apk on your ARM device. This is a self-signed test build. Android may ask for permission to install apps from the source you used. Only install builds you trust. Android 7 or newer and OpenGL ES 3 support are the baseline. Screen size, memory and GPU drivers affect gameplay. Test only while parked on a head unit.
- **Windows** — Extract the ZIP first. Open the CR8V Launcher folder and keep CR8V Launcher.exe and CR8V Launcher.pck together. Windows may warn about the unsigned executable.
- **macOS** — Unzip and move CR8V Launcher.app to Applications. CR8V-Launcher-macOS.zip is for Apple silicon on macOS 13+ and Intel Macs on macOS 11+. An Apple silicon Mac on macOS 11 or 12 takes CR8V-Launcher-macOS-older.zip; it runs through Rosetta, which macOS offers to install. Each is ad hoc signed and has not been notarized.
- **Ubuntu** — Extract the archive and run `./CR8V-Launcher.x86_64` from the CR8V Launcher folder. Keep the WebRTC .so file next to it: online matches need it.

Use touch or a mouse, keyboard or controller. Swipe, or use the stick or D-pad, to scroll through the games. Down reaches the buttons, Cross or A confirms, Triangle or Y shows options and Circle or B goes back. Hold Options / Start for 1.2 seconds, press F10, or pause Ringside II and use the Exit to CR8V Station button in the top right corner. Android Back returns to the library. Game progress is stored locally and separately from the standalone Ringside app. Exiting a bout loses that unfinished bout.

**Saves:** each game keeps its progress (story, record, fighters you made, settings) in its own save folder, apart from the game files. Updates replace the game files only, so progress carries over, and so does everything in the launcher: name, picture, theme, friends, messages and play time. It is saved as you go, again when you exit, and with a spare copy in case the power goes. Uninstalling the app, or clearing its data on Android, is what removes saves.

On Android, touch buttons appear during fights when no controller is connected. Use a controller for full analog controls. Low graphics is the default on mobile. It reduces 3D resolution, spectators and effects in Ringside. Use Graphics on the library screen to change it.

## Playing together

There are no room codes. You play with your party.

1. Add your friends once with their friend code (see Friends below).
2. Press **Play with friends** on a game, or open **Party**, and invite whoever is online. They get a pop-up; when they accept you can talk.
3. Whoever started the party is the **host** (the crown). The host picks the game on the Party page, picks who plays if the game only takes two, and presses **Take everybody in**. The others get ten seconds to say **Stay here**, then the game opens for all of them. Somebody in the middle of another game only gets a notice.
4. In Ringside the two players choose their fighters at the same time and press Ready. Fighters you made are at the end of the list. The player in the blue corner then picks the arena (left and right) and the rules (up and down) and rings the bell.
5. **Everybody else watches live**, from the fighter select to the scorecard, and can come in halfway.
6. After the scorecard you are back at the fighter select. To let others fight, the host opens the menu in the game and presses **Change who plays**. Nobody has to leave the game.

The host can hand the crown to somebody else, remove somebody, or stop the game for everybody. When the host leaves, somebody else becomes the host and the fight that is on goes on. Everybody needs CR8V Station 0.10.0 or newer and the same version of the game; the Party page says who needs an update.

To join a friend who is already playing, press their name and **Ask to join them**. When they let you in, you are in their party and can watch or play. Playing alone against the computer cannot be watched.

Each player uses their own first controller or WASD and J/K, U/I, N/M. Move right to close from blue and left to close from red. Online fights cannot be paused. F10, holding Start or the small Leave button stops the fight and brings everybody back to the fighter select.

For two players on the same device, choose Play → Versus: two controllers, a controller and keyboard, or the main keyboard and number pad. That works offline.

Both devices simulate the fight. The connection check selects the countdown coordinator using round-trip timing, jitter, local frame stalls and connection setup time. Each side predicts up to ten missing frames, replays corrected inputs and compares confirmed states. Unresolved disagreement stops the fight without a result; you stay connected. Whoever watches receives what the two players press and works out the same fight a blink later, so watching takes very little bandwidth. Online exhibitions do not change the solo record.

Connections are encrypted. Without a relay they go directly between you, and everybody in a party may see your IP address (see Hiding IP addresses). The introduction needs the internet, also on the same Wi-Fi (see Friends). Some routers and mobile networks block direct connections.

### Player accounts

Optional: an email, a password that can be set anew, and saves that follow the player. Off until you set it up once, see `ACCOUNTS.md`.

### Hiding IP addresses

A VPN hides somebody from the whole internet and has to be installed by every player. What a game needs is smaller: a **relay** between the players, so each one only ever sees the relay. CR8V Station has that built in and uses it as soon as there is one:

1. Make a free Cloudflare account and open **Realtime > TURN Server** in its dashboard. Create a TURN key. It shows a key ID and a secret, the secret only once.
2. On GitHub: **Settings > Secrets and variables > Actions > New repository secret**. Add `TURN_KEY_ID` and `TURN_KEY_API_TOKEN`. Never put them into a file or a message.
3. The next publish, or the timer twice a day, puts a password that lasts two days into the signed update feed (`tools/relay.py`). Every launcher from 0.17 on picks it up by itself.

From then on friends, parties, voice and matches all go through it, and a launcher refuses a direct connection instead of falling back to one. **Settings > Hide my IP address** turns it off for one player. Cloudflare counts what it sends to players: 1,000 GB a month are free, then $0.05 per GB. It sees addresses, but not what is said, since that stays encrypted between the players. So do the introduction service and GitHub, as before. The two-day password can be read by anybody who looks at the feed, so keep an eye on the usage page. Remove the two secrets to go back to direct connections. Somebody with a launcher from before 0.17 cannot connect until it has updated. `tests/relay.sh` tries all of it with a relay on your own machine.

### Games for more than two

A game says in game.json how many it takes: `"seats": {"least": 2, "most": 10, "watch": false}`. If the whole party fits, everybody plays. Its root script gets the room through `online(room)` and opens its online pages in `lobby()`. app/crowd.gd describes the room for games of more than two, app/duel.gd the one for two.

### The case turns over

Stay on a game and its case turns to the back, with the game being played on it. The films are `app/play_NAME.ogv` (528 x 336, Theora, no sound, a few seconds), the words beside them are in `app/flipside.gd`. A game without a film simply does not turn.

### Avatars

`app/persona.gd` builds a vinyl figure out of simple shapes, so there are no model files. A look is one word, `me:` and a letter per row of `ROWS`, and is used like any other profile picture. New rows and choices go at the end, `LEVELS` says which trophy level opens a choice. `app/booth.gd` takes each picture once and keeps it. Launchers from before 0.16 do not know the word and go on showing the picture they had.

### Trophies

A game with a `trophies.json` has trophies. Each row is `{"id", "name", "how", "tier", "gives"}`, the tier is bronze, silver, gold or crown, `gives` is optional and says what it opens in the game. The game calls `launcher.trophies.call(ids)` with everything it has given out so far, as often as it likes; the launcher works out what is new, shows the banner and keeps the date. Friends get the ids when both are online, never through a server. Betas and copies to edit do not count, since they could hand out anything. `games/ringside/trophies.gd` is the example.

### Quick play and lobbies (beta)

In Ringside II everything is under **ONLINE** in the main menu, without leaving the game:

- **Quick play** takes the first player who is looking right now.
- **Find a lobby** shows who has a lobby open. Pick one to join it.
- **Open a lobby** lets anybody searching join you. Play against the computer until then.
- **Invite a friend** brings whoever says yes straight into the game.
- **Add a friend** opens a window for their friend code. The same window opens over every game, from the quick bar (Tab, or Share / Back) or the menu on your picture.

Leaving the game ends the search; the launcher itself offers none of this. A stranger sees your name, and without a relay may see your IP address, because the two devices connect directly. Your microphone starts off, and nobody gets added to your friends unless you both want it. There are six lobby spots per game version. For more than that a real server would be needed.

### How the connection is used

There is no game server. The public PeerJS service introduces two devices, and after that everything goes directly between them. A fight is only connected while the host has a game open for two players; the rest of the time there is a small sign of life every 20 seconds. The launcher and updates are plain downloads from GitHub.

## Backup and PIN

**Options → Backup and PIN.**

- **Backup** writes one file with your game saves and settings to a folder or drive you pick, and reads it back. It is made only when you ask, never uploaded. Keep it to yourself.
- **My account on another device** (Settings) moves name, friends, messages, trophies, avatar, settings and saves to another computer. The old one shows a code of 12 characters, the new one types it, the old one says yes. It goes directly from one to the other, sealed with a key made from the code; the introduction service sees neither. The code works once and for 15 minutes. With only one computer on at a time, a backup file does the same.
- **PIN** asks for a number when CR8V Station opens on this device. It keeps other people at your computer out of your profile. It is not an online account: nothing recovers it online. Forgot it? Delete lock.cfg in the data folder.
- **Names:** two people can choose the same name, because nobody keeps a list. When that happens each is shown with a tag of four signs made from their own friend code.

## Clips

While a game is open, the last stretch of it is kept ready. Hold **Share / Back** on the pad for half a second, or press **F8**, and it is saved. Open **Clips** on the home screen to watch, copy or delete what you saved, and to choose the length (15 seconds to 5 minutes), 1080p or 720p, and whether friends’ voices are in. Clips are MP4 files (H.264 and AAC) in your Videos folder, under CR8V Clips. Half a minute of 1080p is up to 17 MB.

- The picture is as sharp as your screen, up to 1080p. A computer that cannot keep up gets 720p for that game.
- Copy puts a clip on a flash drive or into any folder, and checks the copy. Google Drive opens in your browser next to your clips folder; CR8V Station never signs in to it.
- Your microphone is never recorded. Friends’ voices are left out unless you turn them on: ask them first.
- Nothing is uploaded. The pieces kept while you play are deleted when the game closes.
- Works on Linux and Windows (64-bit). Turn Recording off on the Clips page to save power.

Clips are made by a small build of FFmpeg (LGPL 2.1) with OpenH264 (BSD), without network code. The licences are in app/clipper, the source links and build script in tools/clipper/build.sh.

## Party chat

Open **Party** and press Invite next to a friend who is online. Up to ten people can talk and write. Anybody in the party can invite. The party belongs to CR8V Station, not to a game: it stays open while you play, change games or do different things, and shows what each of you is playing.

- The microphone is only on while you are in a party. F9 turns it off and on, and so does the microphone button on a PS5 controller. The choice is remembered.
- In a game, Tab or Share / Back opens the **quick bar**, one thin line at the top: your microphone, a face for each friend (press it to silence them, only for you), writing, and friends and party. The game goes on behind it and it goes away by itself.
- Small faces on the left edge show who is talking.
- An invite or a friend who wants to join during a game shows as a notice, and the quick bar answers it.
- Friends’ volume and the microphone are chosen on the Party page.
- Somebody the host removes cannot listen in: the party gets a new key.

Voice and text go directly between the members and are encrypted with a key only they have; at most a relay that cannot read it is in between. Friends of your friends can be in the same party, and without a relay everybody in it may see your IP address.

## Friends on private Wi-Fi

Open **Friends**. Your friend code (8 letters and numbers) is at the top. Send it to someone, or enter theirs and press **Send request**. It works from anywhere, not just the same Wi-Fi. If they aren't online yet, the request keeps trying, and arrives within about a minute of you both having CR8V Station open with Friends online. They get a pop-up with Accept and Decline. You can also press somebody’s name in a party and choose **Add friend**.

Your picture at the top right, or Share / Back on a controller, opens your menu anywhere in CR8V Station: your party, which friends are online and what they play, invites, messages, your profile and settings.

**Messages:** press **Chat** next to a friend, or Tab during a game (the Share/Back button on a controller during an online match, or Messages in Ringside's pause menu). Messages to someone offline are sent once you're both online. During an online match you can chat with your opponent; your fighter stands still while the chat is open.

Friends from before 0.5.6 were tied to Wi-Fi addresses, so add them again with their code.

Friends uses the public PeerJS service. It only introduces the two devices, so it sees your IP address and which friend IDs connect. Names, messages and invites then go straight between you, encrypted. Without a relay that also means anyone you give your friend code to can see your IP address while you are online. It is a free service without guarantees. Opening Friends turns it on; **Go offline** turns it off. Messages are kept unencrypted on your own device. The optional Wi-Fi game host uses TCP 46940 and a separate pairing code. Local traffic is unencrypted. Never forward that port to the internet.

## Online updates

Playdeck 0.3.0 and newer update themselves. Whenever the device is online, Playdeck checks this public repository (the updates branch of github.com/cr8vkreo/playdeck) at startup and every 10 minutes while you are in the library. A new launcher that arrives while it is open shows as **Restart to update** on the home screen; left alone there for 45 seconds, outside a party, it restarts by itself. Settings shows which version is running. Nothing needs to be typed in.

- **Large downloads** require Station 0.38.0 or later. Update the launcher first. Retry an interrupted large game to keep completed 16 MiB parts. Allow space for the download and a second copy for play. For optional media, open the installed game in the store and choose **Details → Get optional extras**. The base game works without them. Extras are specific to each game build.
- **Games** download and install in the background, never during a fight. A message appears when an update is ready. Turn this off with **Updates → Playdeck online → Automatic game updates**. Undo an update under **Game updates**.
- **CR8V Station itself**: from 0.5.8 on it checks when it starts, fetches a small signed pack (about 3 MB) and opens with the new version, on every system and without a browser. While it is open it keeps checking and shows **Restart CR8V Station** when a new version is ready. With no connection it opens the newest version it has. A version that fails to start three times is dropped and the one before it returns. A complete new program is only needed when the engine or an add-on changes, which is rare; then **Updates** offers it.

Every file is checked against your publisher signature before it is used. A file from anyone else is refused. Games and saves stay when Playdeck updates.

Versions before 0.5.8 could not replace themselves on Windows and macOS, so install 0.5.8 once by hand. Updates after that arrive on their own. On Android keep the app installed and accept **Update**. Uninstalling or clearing app data can erase local games and saves.

### How updates get published

Pushing to the main branch of the playdeck repository runs **.github/workflows/publish.yml** on GitHub. It packs and signs every game whose build number went up. When `config/version` in app/project.godot goes up, it also builds and signs the launcher for every platform, plus CR8V-Launcher.pck, the pack installed launchers update themselves with. It publishes the signed feed and small games to **updates**. Larger game downloads and optional packs go to separate GitHub prereleases. Launcher builds use the regular release. Keys never leave GitHub's encrypted secrets.

One-time setup, done in the playdeck repository under **Settings → Secrets and variables → Actions → New repository secret**:

| Secret | What to paste |
| --- | --- |
| `PLAYDECK_KEY` | the whole text of DeckPrivate/catalog.pem (the private key; app/catalog.pub is its public half) |
| `ANDROID_KEYSTORE_BASE64` | DeckPrivate/playdeck.p12 as base64 (`base64 -w0 playdeck.p12`) |
| `ANDROID_KEYSTORE_PASSWORD` | the text in DeckPrivate/password |

Only `PLAYDECK_KEY` is required. The workflow checks it matches app/catalog.pub, then re-signs the games built into the launcher with it (tools/sign_bundled.sh), so the copies of app/*.deck in the repository don't need to be signed by hand. Without the two Android secrets, games still publish but no Android launcher is built. To publish again without a code change, open **Actions → Publish updates → Run workflow**.

## Developer: betas, changes and friends who help

Options, **Developer**. It is for trying games before they are out and for changing them.

- **Beta builds** are listed there and install beside the real game, marked BETA. They start with a copy of your progress and never touch the real saves. They update by themselves, and Remove takes one away.
- **Get an editable copy** writes a game as an ordinary Godot project. Change it, then **Open a changed copy**: it stands on the home screen as MY COPY and is read again at every start. Nobody else gets it.
- **Save as one file** makes a zip to send. A friend opens it with **Open a zip somebody sent**. A game is a program, so open only copies from people you trust.

### Codes

Without a code nobody sees that there are betas: not in the store, not on the home screen. (Launchers before 0.38.1 show them, and open them to everybody while there are no codes at all.)

```
python tools/codes.py add Mike ringside     makes a code for Mike, for that game only (no game named: all of them)
python tools/codes.py remove Mike           takes it away
python tools/codes.py list                  who has one
python tools/codes.py send                  puts the list on GitHub and publishes it
```

The list with the codes is kept in `DeckPrivate/developers.txt` beside this folder. Never put it into the repository. GitHub gets it as the repository secret `DEVELOPERS`, which can also be written by hand (Settings, Secrets and variables, Actions), one line for each person:

```
Darius : a-code-only-you-know : *
Mike : another-long-code : ringside
```

That is a name, a code of at least 12 letters and numbers, and the games they may see (`*` is all). It takes effect with the next publish. The code is never published, only a slow hash of it. Lost a code, or somebody should be out? Write the secret again: old codes stop working at the next update check. The names are readable in the public feed, so use nicknames. The source of the games is public too: a code decides what the launcher shows, it does not hide the files on GitHub.

### Two people changing the same game

1. Both start from **Get an editable copy**. `STARTED-FROM.json` inside remembers the version.
2. Your friend sends the zip. `python3 tools/bring.py THE.zip` lists what they changed and what you changed too.
3. `python3 tools/bring.py THE.zip --beta mike`, then `git push origin beta/mike`, publishes it as a beta, so you can play both.
4. `python3 tools/bring.py THE.zip --take ring.gd,sfx` merges just the parts you like. Where both changed the same lines, both stay in the file, marked, to choose from.
5. Raise version and build in `game.json`, test, push. Delete the branch `beta/mike` and the beta goes away.

### CR8V Clash, the platform fighter

It lives on the branch `beta/next` in `games/clash` and nowhere else, so only people who see betas get it: Options, **Developer**, **Beta builds**. Push to that branch and the beta updates. A game that only `main` has moved on with is never published as a beta by mistake. To check it: `check_clash.gd` in that folder tests every mechanic. To give it to everybody, merge the branch into `main`.

### A developer with one game of their own

Do **not** make developers collaborators of this repository: whoever can push here can change the publishing steps and reach the signing key. Instead each has a repository of their own with just their game, and `developers.json` here lists it:

```
{"developers": [{"name": "Mike", "repository": "mike/his-game", "branch": "main", "game": "ringside"}]}
```

Whatever is in there is published as the beta "MIKE" of that one game. They cannot reach other games, the launcher, the key, or what players have: that changes only when you merge it into `games/`. Publishing runs when something is pushed here, twice a day by itself, or when you press Run workflow. Take the line out of the list to end it. Their game runs on the computers of everybody who installs that beta, so list only people you trust.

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

Powered by Godot Engine. See [Godot licensing](https://godotengine.org/license/) and the included license notices. Ringside uses the Barlow Condensed typeface under the SIL Open Font License; the licence is in each game's fonts folder. The backyard in Ringside II is painted with textures by Yoge; its Old Console and VHS looks are after PSX & Horror 3D Shaders Essentials, © 2026 SK Circuit Lab (MIT).

## Screen

CR8V Station fills the monitor it opens on. Press **F11** or use **Settings → Screen** to switch to a window sized to that monitor. **Exit** in the top right corner closes it: press it, or press Circle or B on the home screen, and answer Yes. Games keep their 16:10 picture, with thin bars at the sides on wider screens.

## Punching in Ringside II

- **Straight:** flick the right stick up, a little left or right for the hand.
- **Hook:** start at the side, half a circle to the top.
- **Uppercut:** start at the bottom, half a circle up and round.
- The side you draw on is the hand. Hold a shape half way to load the punch, let go for a feint. R1 held, you punch out of your guard.
- D-pad left, right and down taunt. Pace (Real, Endless, Brawl) is in the main menu. **Settings → Punch Control** has the dial to practise on and the other layouts.

## Knockdowns and sparring in Ringside 0.9.4

- Down on the canvas: push the left or right stick (WASD on a keyboard) against the lean and keep the dot in the green circle until the ring fills. You have a count of ten. Each knockdown in a fight is harder than the last.
- Sparring in the main menu has two versions, open sparring and the defense drill. Left and right change it. Your sticks, buttons and combinations show on screen.
- Picture quality is in the main menu and the pause menu. Clicking the sticks does nothing.
