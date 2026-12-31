extends Node
const Keep = preload("keep.gd")








signal changed
signal read                  # a feed came in and was good
signal arrived(d)            # a game that was asked for is here
const REPO = "cr8vkreo/playdeck"
const RAW = "https://raw.githubusercontent.com/" + REPO + "/updates/"
const DOWNLOADS = "https://github.com/" + REPO + "/releases/download/"
# The launcher itself, as a pack start.gd loads. It works on every system and
# needs no installer. The FILES below are whole programs, which are needed
# only when the pack asks for a newer engine or add-on than this one has.
const PACK := "CR8V-Launcher.pck"
const PACKS := "user://launcher/"
const FILES = {"Android": "Playdeck-Android.apk", "Linux": "Playdeck-Linux.x86_64", "Windows": "CR8V-Launcher-Windows.zip", "macOS": "CR8V-Launcher-macOS.zip"}
const OLDER_MAC = "CR8V-Launcher-macOS-older.zip"       # Intel only: any Mac from macOS 11, Apple chips through Rosetta
const EVERY := 10 * 60 * 1000
const FEED_LIMIT := 262144
const APP_LIMIT := 512 * 1024 * 1024
var installed: String = ProjectSettings.get_setting("application/config/version")
var info := "Updates are checked automatically when this device is online."
var checked := ""
var latest := ""
var launcher := {}
var broken := {}              # games whose big part was asked for again
var offers := {}              # newer versions of what is installed, and what was asked for
var shelf := {}               # every game in the feed, for the store
var wanted := {}              # asked for in the store, in this order
var busy := false
var stage := ""
var current := ""
var restart_ready := false
var restart_path := ""
var light := false          # the offered launcher is a pack we can use
var auto := true
var next_check := 0
var before := 0            # bytes of a game that came with its other part, and
var after := 0             # those that come once this part is here
var client := HTTPRequest.new()
var parts := preload("parts.gd").new()
var checking := false         # the whole file is read through, on a thread
var shown := -1              # what the bar says while a piece is added
var vault
var studio
var relay                    # relay.gd
var account                  # account.gd
var settings: ConfigFile
var platform := OS.get_name()
var online := DisplayServer.get_name() != "headless"

var base := RAW
var downloads := DOWNLOADS

static func newer(a: String, b: String) -> bool:
	var rule = RegEx.new()
	rule.compile("^[0-9]{1,8}[.][0-9]{1,8}[.][0-9]{1,8}$")
	if not rule.search(a) or not rule.search(b): return false
	for i in 3:
		var x = int(a.get_slice(".", i))
		var y = int(b.get_slice(".", i))
		if x != y: return x > y
	return false

func setup(cfg: ConfigFile, v):
	settings = cfg
	vault = v
	auto = settings.get_value("online", "auto", true)
	client.timeout = 60
	client.download_chunk_size = 4 * 1024 * 1024
	client.use_threads = true      # else it reads once a frame, a quarter as fast
	through_proxy(client)
	client.max_redirects = 4
	add_child(client)
	client.request_completed.connect(done)
	DirAccess.make_dir_recursive_absolute("user://download")
	DirAccess.make_dir_recursive_absolute(PACKS)
	restart_path = OS.get_executable_path()
	# Tells start.gd that this version runs, see its trial file. Running is not
	# enough: the games have to be there to see.
	get_tree().create_timer(5.0).timeout.connect(func ():
		var home = get_parent().get("home")
		if home and home.get("tiles"): DirAccess.remove_absolute(PACKS + "trial"))
	next_check = Time.get_ticks_msec() + 3000

static func through_proxy(client: HTTPRequest):
	var proxy = OS.get_environment("https_proxy")
	if proxy == "": proxy = OS.get_environment("HTTPS_PROXY")
	if proxy.begins_with("http://") and not "@" in proxy:
		var endpoint = proxy.trim_prefix("http://").trim_suffix("/")
		var port = int(endpoint.get_slice(":", 1)) if ":" in endpoint else 80
		if port > 0 and port <= 65535:
			client.set_https_proxy(endpoint.get_slice(":", 0), port)

func set_auto(value: bool):
	auto = value
	settings.set_value("online", "auto", auto)
	Keep.save(settings)
	if auto: install_next()
	changed.emit()

func _process(_dt):
	if not online or busy or get_parent().table.on() or get_parent().playing or (restart_ready and offers.is_empty()): return
	if Time.get_ticks_msec() >= next_check: check()

func check():
	if busy or get_parent().playing: return
	next_check = Time.get_ticks_msec() + EVERY
	info = "Checking GitHub for updates…"
	fetch("feed", base + "feed.json", FEED_LIMIT)
	changed.emit()

func fetch(kind: String, url: String, limit: int, file := ""):
	stage = kind
	busy = true
	client.timeout = 60 if kind == "feed" else 600
	client.body_size_limit = limit
	client.download_file = file
	if client.request(url, ["User-Agent: Playdeck/" + installed]) != OK:
		busy = false
		stage = ""
		info = "No connection. CR8V Station will try again later."
		if kind == "game": interrupted()

func done(result: int, status: int, _headers, body: PackedByteArray):
	busy = false
	var kind = stage
	stage = ""
	if kind == "feed" and status == 404:
		info = "No updates have been published yet."
		changed.emit()
		return
	if result != HTTPRequest.RESULT_SUCCESS or status != 200:
		info = "No connection. CR8V Station will try again later." if kind == "feed" else "Download interrupted. It will retry on the next check."
		if kind == "game":
			interrupted()
			return
		if not wanted.is_empty(): install_next()
		changed.emit()
		return
	match kind:
		"feed":
			if read_feed(body.get_string_from_utf8()):
				checked = preload("home.gd").clock_text()
				read.emit()
				install_next()
		"game":
			busy = true
			stage = kind
			shown = get_downloaded_bytes()
			var ok = await vault.apart(parts.accept)
			shown = -1
			if ok == null: return      # stopped meanwhile
			if not ok:
				interrupted()
				return
			if parts.done < parts.total:
				request_part()
				return
			got_game()
		"launcher":
			got_launcher()
			if not wanted.is_empty(): install_next()
	changed.emit()


func read_feed(text: String) -> bool:
	var feed = JSON.parse_string(text)
	if not feed is Dictionary or feed.get("format") != 1 or not feed.get("games") is Array:
		info = "The update feed could not be read."
		return false
	var found = {}
	var all = {}
	var away = settings.get_value("display", "removed", [])
	var ahead = []
	# "native" is apart because launchers before 0.40 refuse a whole feed over one line they cannot read.
	for line in feed.games + (feed.native if feed.get("native") is Array else []):
		var d = vault.metadata(line) if line is String else {}
		if d.is_empty():
			if line is String and not vault.signed(line).is_empty(): continue      # for a newer launcher
			info = "The update feed has a different publisher. Nothing was installed."
			return false
		if d.has("beta") or d.id in vault.RETIRED: continue
		if not vault.fits(d):
			ahead.append(vault.refusal(d))
			continue
		all[d.id] = d
		# New games wait in the store until somebody wants them.
		if vault.newer(d) and vault.installed.has(d.id) and not d.id in away: found[d.id] = d
	var entry = verify_launcher(str(feed.get("launcher", "")))
	if feed.get("launcher", "") != "" and entry.is_empty():
		info = "The launcher signature could not be verified. Try checking again."
		return false
	studio.accept(str(feed.get("access", "")))
	if relay: relay.accept(str(feed.get("relay", "")))
	if account: account.accept(str(feed.get("accounts", "")))
	studio.read_betas(feed.get("beta"))
	found.merge(studio.updates())
	found.merge(wanted)
	offers = found
	shelf = all
	latest = ""
	launcher = {}
	light = usable(entry)
	if not entry.is_empty() and newer(entry.version, installed) and (light or entry.files.has(platform)):
		launcher = entry
		latest = entry.version
	var parts = []
	for id in offers: parts.append(offers[id].title + " " + offers[id].version)
	if latest != "": parts.append("Launcher " + latest)
	info = ("Everything is up to date." if ahead.is_empty() else ahead[0]) if parts.is_empty() else "Available:   " + "   •   ".join(parts)
	return true

func verify_launcher(line: String) -> Dictionary:
	var d = check_launcher(line)
	if not d.is_empty(): d.line = line
	return d

func check_launcher(line: String) -> Dictionary:
	if line == "" or line.length() > 8192 or line.count(".") != 1: return {}
	for part in line.split("."):
		if part.is_empty() or part.length() % 4 != 0: return {}
	var data = Marshalls.base64_to_raw(line.get_slice(".", 0))
	var signature = Marshalls.base64_to_raw(line.get_slice(".", 1))
	if data.is_empty() or signature.is_empty() or not vault.crypto.verify(HashingContext.HASH_SHA256, vault.sha(data), signature, vault.key): return {}
	var d = JSON.parse_string(data.get_string_from_utf8())
	if not d is Dictionary or d.get("format") != 2 or d.get("kind") != "launcher": return {}
	if not d.get("files") is Dictionary or not newer(str(d.get("version", "")), "0.0.0"): return {}
	for name in d.files:
		var f = d.files[name]
		if not f is Dictionary or not FILES.has(name) or str(f.get("sha256", "")).length() != 64 or int(f.get("size", 0)) <= 0 or int(f.size) > APP_LIMIT: return {}
	return d

# Whether this program can run the launcher pack of a release.
func usable(d: Dictionary) -> bool:
	if not d.get("pack") is Dictionary: return false
	var engine = Engine.get_version_info()
	return str(d.pack.get("engine", "")) == "%d.%d" % [engine.major, engine.minor] and int(d.pack.get("base", 0)) <= base_level() and str(d.pack.get("sha256", "")).length() == 64 and int(d.pack.get("size", 0)) > 0 and int(d.pack.size) <= APP_LIMIT

# What this program offers a pack: BASE in the start.gd inside it.
func base_level() -> int:
	return int(ProjectSettings.get_setting("application/config/base", 1))

func install_next():
	if busy or get_parent().table.on() or get_parent().playing or get_parent().wifi.peer != null: return
	for id in wanted.keys():
		if vault.newer(wanted[id]):
			offers[id] = wanted[id]
			get_game(id)
			return
		wanted.erase(id)
	if not auto: return
	for id in offers:
		get_game(id)
		return
	for id in vault.installed:
		if vault.needs_base(vault.installed[id]) and not broken.has(id):
			broken[id] = true      # once by itself, after that when somebody plays it
			mend(id)
			return
	if light and latest != "" and not restart_ready and FileAccess.get_file_as_string(PACKS + "dropped").strip_edges() != latest: download_launcher()

# The store asks for a game; it comes as soon as nothing else is on its way.
func want(d: Dictionary):
	wanted[d.id] = d
	offers[d.id] = d
	install_next()
	changed.emit()

func unwant(id: String):
	if stage == "game" and current == id:
		client.cancel_request()
		vault.stop()
		checking = false
		shown = -1
		parts.interrupt()
		busy = false
		stage = ""
		info = "Download stopped."
	give_up(id)
	changed.emit()

func give_up(id: String):
	wanted.erase(id)
	if not vault.installed.has(id): offers.erase(id)

func get_game(id: String):
	if busy or not offers.has(id) or get_parent().playing or get_parent().wifi.peer != null: return
	come(offers[id])

# A game in two parts gets the big one first, so what is installed can be opened.
func come(d: Dictionary):
	var base_too: bool = vault.needs_base(d)
	before = 0
	after = int(d.size) if base_too and vault.newer(d) else 0
	begin(d, base_too)

# A big part that got lost or was damaged. The game itself is still here.
func mend(id: String) -> bool:
	if busy or not vault.installed.has(id) or not vault.needs_base(vault.installed[id]): return false
	come(vault.installed[id])
	return busy

func get_media(id: String):
	if busy or get_parent().playing or get_parent().wifi.peer != null: return
	var d: Dictionary = vault.installed.get(id, {})
	if not d.has("extra") or vault.two_part(d) or vault.has_media(d): return
	before = 0
	after = 0
	begin(d, true)

func get_body_size() -> int:
	if checking: return vault.whole
	return before + parts.total + after if stage == "game" else client.get_body_size()

func get_downloaded_bytes() -> int:
	if stage != "game": return client.get_downloaded_bytes()
	if checking: return vault.seen
	if shown >= 0: return shown
	return before + mini(parts.total, parts.done + maxi(0, client.get_downloaded_bytes()))

func begin(d: Dictionary, optional: bool):
	current = d.id
	info = "Downloading " + d.title + (" extras…" if optional and not vault.two_part(d) else " " + d.version + "…")
	if not parts.start(d, optional, base, downloads):
		interrupted("Cannot create a download. Check storage.")
		return
	var storage := parts.total - parts.done
	if not optional: storage += int(d.size)
	elif after: storage += after * 2
	if parts.split: storage += parts.next_size()
	if not vault.room(storage):
		interrupted("Not enough storage. Free space and try again.")
		return
	if parts.done == parts.total: got_game()
	else: request_part()
	changed.emit()

func request_part():
	fetch("game", parts.next_url(), parts.next_size(), parts.next_file())

func interrupted(message := "Download interrupted. Retry to resume completed parts."):
	busy = false
	stage = ""
	parts.interrupt()
	info = message
	if not parts.extra or vault.two_part(parts.spec): give_up(current)
	if not wanted.is_empty(): install_next()
	changed.emit()

func got_game():
	var d: Dictionary = parts.spec
	var off := 0
	if not parts.extra:
		var verified: Dictionary = vault.inspect(parts.file)
		if verified.is_empty() or verified.header != d.header:
			reject_file()
			return
		# Only use the freshly verified, signed fields for the commit.
		parts.spec = verified
		off = verified.header.length() + 1
	var content: Dictionary = d.extra if parts.extra else d
	var file := FileAccess.open(parts.file, FileAccess.READ)
	if not file or file.get_length() != int(content.size) + off:
		reject_file()
		return
	file = null
	stage = "game"
	busy = true
	checking = true
	info = "Checking " + d.title + "…"
	changed.emit()
	var good = await vault.apart(vault.matches.bind(parts.file, content.sha256, off))
	if good == null: return      # stopped meanwhile
	checking = false
	if not good:
		reject_file()
		return
	stage = ""
	busy = false
	finish_install(parts.spec)
	changed.emit()

func reject_file():
	DirAccess.remove_absolute(parts.file)
	interrupted("Update rejected. The file did not match its signature.")

func finish_install(d: Dictionary):
	if parts.extra and vault.two_part(d):
		if not vault.commit_base(parts.file, d):
			interrupted(vault.error)
		elif vault.newer(d):
			before = parts.total
			after = 0
			begin(d, false)
		else:
			info = d.title + " is whole again and ready to play."
			install_next()
		return
	if parts.extra:
		if vault.commit_media(parts.file, d):
			info = d.title + " extras are ready for the next launch."
			install_next()
		else:
			DirAccess.remove_absolute(parts.file)
			interrupted(vault.error)
		return
	var had = vault.installed.has(current)
	if vault.commit_staged(parts.file, d):
		# Marks just this game as new on the home screen until it is played.
		var fresh = settings.get_value("display", "fresh", [])
		if had and not current in fresh: fresh.append(current)
		settings.set_value("display", "fresh", fresh)
		Keep.save(settings)
		offers.erase(current)
		if wanted.erase(current): arrived.emit(d)
		get_parent().wifi.pending.erase(current)
		info = d.title + " " + d.version + " is installed and ready to play."
		install_next()
	else:
		info = vault.error
		give_up(current)
		if not wanted.is_empty(): install_next()

func download_launcher():
	if busy or launcher.is_empty() or get_parent().playing or restart_ready: return
	var required := int(launcher.pack.size) if light else int(launcher.files[platform].size)
	if not vault.room(required * (2 if not light and platform == "Linux" else 1)):
		info = "Not enough storage for the launcher update."
		changed.emit()
		return
	info = "Downloading CR8V Station " + launcher.version + "…"
	if light:
		fetch("launcher", downloads + "v" + launcher.version + "/" + PACK, int(launcher.pack.size) + 1, PACKS + "part")
		changed.emit()
		return
	var name = FILES[platform]
	fetch("launcher", downloads + "v" + launcher.version + "/" + name, int(launcher.files[platform].size) + 1, "user://download/" + name)
	changed.emit()

func got_launcher():
	var path = PACKS + "part" if light else "user://download/" + FILES[platform]
	var expected = launcher.pack if light else launcher.files[platform]
	var f = FileAccess.open(path, FileAccess.READ)
	var ok = f and f.get_length() == int(expected.size)
	if f: f.close()
	if not ok or FileAccess.get_sha256(path) != expected.sha256:
		DirAccess.remove_absolute(path)
		info = "The CR8V Station download did not match its signature and was discarded."
		return
	if light:
		var f2 = FileAccess.open(PACKS + launcher.version + ".sig", FileAccess.WRITE)
		if f2 and DirAccess.rename_absolute(path, PACKS + launcher.version + ".pck") == OK:
			f2.store_string(launcher.line)
			f2.close()
			restart_ready = true
			info = "CR8V Station " + launcher.version + " is ready. It opens with the new version from now on."
		else: info = "Could not save the CR8V Station update. Check free storage."
		return
	match platform:
		"Android":
			if OS.shell_open(ProjectSettings.globalize_path(path)) != OK: browse()
			info = "Tap Install on the Android screen. Your games and saves stay."
		"Linux":
			if replace_linux(path):
				restart_ready = true
				info = "CR8V Station " + launcher.version + " is installed. Restart to use it."
			else: info = "Could not replace the CR8V Station file. Download it from the update page instead."
		_:
			browse()
			info = "This update changes the program itself. Put the downloaded CR8V Station over this one."



func replace_linux(path: String) -> bool:
	if not OS.has_feature("template"): return false
	var exe = OS.get_executable_path()
	restart_path = exe
	var fresh = exe + ".new"
	if DirAccess.copy_absolute(ProjectSettings.globalize_path(path), fresh) != OK: return false
	if FileAccess.get_sha256(fresh) != launcher.files[platform].sha256 or OS.execute("chmod", ["+x", fresh]) != 0:
		DirAccess.remove_absolute(fresh)
		return false
	if DirAccess.copy_absolute(exe, exe + ".old") != OK:
		DirAccess.remove_absolute(fresh)
		return false
	return DirAccess.rename_absolute(fresh, exe) == OK

func restart():
	if not restart_ready: return
	if platform != "Android" and OS.create_process(restart_path, []) > 0:
		get_tree().quit()
	else:
		info = "Close CR8V Station and open it again to finish."
		changed.emit()

func browse():
	var target = "https://github.com/" + REPO + "/releases/latest"
	if not launcher.is_empty(): target = DOWNLOADS + "v" + launcher.version + "/" + (OLDER_MAC if platform == "macOS" and Engine.get_architecture_name() == "x86_64" else FILES[platform])
	OS.shell_open(target)
