extends Node








signal changed
const REPO = "cr8vkreo/playdeck"
const RAW = "https://raw.githubusercontent.com/" + REPO + "/updates/"
const DOWNLOADS = "https://github.com/" + REPO + "/releases/download/"
const FILES = {"Android": "Playdeck-Android.apk", "Linux": "Playdeck-Linux.x86_64", "Windows": "Playdeck-Windows.zip", "macOS": "Playdeck-macOS.zip"}
const EVERY := 30 * 60 * 1000
const FEED_LIMIT := 262144
const APP_LIMIT := 256 * 1024 * 1024
var installed: String = ProjectSettings.get_setting("application/config/version")
var info := "Updates are checked automatically when this device is online."
var checked := ""
var latest := ""
var launcher := {}
var offers := {}
var busy := false
var stage := ""
var current := ""
var restart_ready := false
var restart_path := ""
var auto := true
var next_check := 0
var client := HTTPRequest.new()
var vault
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

	var proxy = OS.get_environment("https_proxy")
	if proxy == "": proxy = OS.get_environment("HTTPS_PROXY")
	if proxy.begins_with("http://") and not "@" in proxy:
		var endpoint = proxy.trim_prefix("http://").trim_suffix("/")
		var port = int(endpoint.get_slice(":", 1)) if ":" in endpoint else 80
		if port > 0 and port <= 65535:
			client.set_https_proxy(endpoint.get_slice(":", 0), port)
	client.max_redirects = 4
	add_child(client)
	client.request_completed.connect(done)
	DirAccess.make_dir_recursive_absolute("user://download")
	next_check = Time.get_ticks_msec() + 3000

func set_auto(value: bool):
	auto = value
	settings.set_value("online", "auto", auto)
	settings.save("user://wifi.cfg")
	if auto: install_next()
	changed.emit()

func _process(_dt):
	if not online or busy or get_parent().duel.phase != "idle" or get_parent().playing or restart_ready: return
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
	client.body_size_limit = limit
	client.download_file = file
	if client.request(url, ["User-Agent: Playdeck/" + installed]) != OK:
		busy = false
		stage = ""
		info = "No connection. CR8V Games will try again later."

func done(result: int, status: int, _headers, body: PackedByteArray):
	busy = false
	var kind = stage
	stage = ""
	if kind == "feed" and status == 404:
		info = "No updates have been published yet."
		changed.emit()
		return
	if result != HTTPRequest.RESULT_SUCCESS or status != 200:
		info = "No connection. CR8V Games will try again later." if kind == "feed" else "Download interrupted. It will retry on the next check."
		changed.emit()
		return
	match kind:
		"feed":
			if read_feed(body.get_string_from_utf8()):
				checked = preload("home.gd").clock_text()
				install_next()
		"game": got_game(body)
		"launcher": got_launcher()
	changed.emit()


func read_feed(text: String) -> bool:
	var feed = JSON.parse_string(text)
	if not feed is Dictionary or feed.get("format") != 1 or not feed.get("games") is Array:
		info = "The update feed could not be read."
		return false
	var found = {}
	for line in feed.games:
		var d = vault.metadata(line) if line is String else {}
		if d.is_empty():
			info = "The update feed has a different publisher. Nothing was installed."
			return false
		if vault.newer(d): found[d.id] = d
	var entry = verify_launcher(str(feed.get("launcher", "")))
	if feed.get("launcher", "") != "" and entry.is_empty():
		info = "The launcher signature could not be verified. Try checking again."
		return false
	offers = found
	latest = ""
	launcher = {}
	if not entry.is_empty() and newer(entry.version, installed) and entry.files.has(platform):
		launcher = entry
		latest = entry.version
	var parts = []
	for id in offers: parts.append(offers[id].title + " " + offers[id].version)
	if latest != "": parts.append("Launcher " + latest)
	info = "Everything is up to date." if parts.is_empty() else "Available:   " + "   •   ".join(parts)
	return true

func verify_launcher(line: String) -> Dictionary:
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

func install_next():
	if busy or not auto or get_parent().duel.phase != "idle" or get_parent().playing or get_parent().wifi.peer != null: return
	for id in offers:
		get_game(id)
		return

func get_game(id: String):
	if busy or not offers.has(id) or get_parent().playing or get_parent().wifi.peer != null: return
	var d = offers[id]
	current = id
	info = "Downloading " + d.title + " " + d.version + "…"
	fetch("game", base + "decks/" + id + "-" + str(d.build) + ".deck", vault.LIMIT)
	changed.emit()

func got_game(body: PackedByteArray):
	var d = offers.get(current, {})
	if d.is_empty(): return
	var had = vault.installed.has(current)
	if vault.install(body, d.header):
		# Marks just this game as new on the home screen until it is played.
		var fresh = settings.get_value("display", "fresh", [])
		if had and not current in fresh: fresh.append(current)
		settings.set_value("display", "fresh", fresh)
		settings.save("user://wifi.cfg")
		offers.erase(current)
		get_parent().wifi.pending.erase(current)
		info = d.title + " " + d.version + " is installed and ready to play."
		install_next()
	else: info = vault.error

func download_launcher():
	if busy or launcher.is_empty() or get_parent().playing or restart_ready: return
	var name = FILES[platform]
	info = "Downloading CR8V Games " + launcher.version + "…"
	fetch("launcher", downloads + "v" + launcher.version + "/" + name, int(launcher.files[platform].size) + 1, "user://download/" + name)
	changed.emit()

func got_launcher():
	var name = FILES[platform]
	var path = "user://download/" + name
	var expected = launcher.files[platform]
	var f = FileAccess.open(path, FileAccess.READ)
	var ok = f and f.get_length() == int(expected.size)
	if f: f.close()
	if not ok or FileAccess.get_sha256(path) != expected.sha256:
		DirAccess.remove_absolute(path)
		info = "The CR8V Games download did not match its signature and was discarded."
		return
	match platform:
		"Android":
			if OS.shell_open(ProjectSettings.globalize_path(path)) != OK: browse()
			info = "Tap Install on the Android screen. Your games and saves stay."
		"Linux":
			if replace_linux(path):
				restart_ready = true
				info = "CR8V Games " + launcher.version + " is installed. Restart to use it."
			else: info = "Could not replace the CR8V Games file. Download it from the update page instead."
		_:
			browse()
			info = "Install the downloaded CR8V Games over this one."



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
	if OS.create_process(restart_path, []) > 0:
		get_tree().quit()
	else:
		info = "Close CR8V Games and open the updated executable to finish."
		changed.emit()

func browse():
	var target = "https://github.com/" + REPO + "/releases/latest"
	if not launcher.is_empty(): target = DOWNLOADS + "v" + launcher.version + "/" + FILES[platform]
	OS.shell_open(target)
