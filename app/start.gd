extends Control
# The first thing that runs. It brings CR8V Station up to date and then opens
# the library, so nobody has to download and reinstall the program.
#
# The launcher's scripts, scenes and pictures are published as one signed
# pack. This scene asks GitHub for the newest one, checks its signature and
# size, keeps it in user://launcher/ and loads it over the files built into
# the program. With no connection it simply uses the newest pack it has.
# releases.gd does the same in the background while the launcher is open.
#
# This file is always the copy inside the program, never the one in a pack.
# It must not preload other launcher scripts (they would stay at the old
# version), and it needs raising BASE only when a pack needs something new
# from the program itself, such as another engine version or add-on.
const BASE := 1
const MAX_PACK := 512 * 1024 * 1024
const DIR := "user://launcher/"
const PACK := "CR8V-Launcher.pck"
const FEED := "https://raw.githubusercontent.com/cr8vkreo/playdeck/updates/feed.json"
const DOWNLOADS := "https://github.com/cr8vkreo/playdeck/releases/download/"
const PATIENCE := 3.0      # seconds to wait for GitHub before opening anyway
const STALL := 8.0         # seconds without progress before giving up
const STRIKES := 3         # starts that never settled before a pack is dropped
var key := CryptoKey.new()
var crypto := Crypto.new()
var client := HTTPRequest.new()
var built: String = ProjectSettings.get_setting("application/config/version")
var feed := FEED
var downloads := DOWNLOADS
var offer := {}
var stage := ""
var waited := 0.0
var got := 0
var t := 0.0
var left := false
var have := ""              # the version about to open
var font := FontVariation.new()
var logo: Texture2D = load("res://logo_white.png")

func _ready():
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	DisplayServer.window_set_title("CR8V Launcher")
	font.base_font = load("res://Display.ttf")
	font.spacing_glyph = 6
	key.load_from_string(FileAccess.get_file_as_string("res://catalog.pub"), true)
	DirAccess.make_dir_recursive_absolute(DIR)
	# releases.gd reads these: once a pack is loaded, this file and the
	# version setting would show the pack's values.
	ProjectSettings.set_setting("application/config/built", built)
	ProjectSettings.set_setting("application/config/base", BASE)
	have = best()
	var quiet := DisplayServer.get_name() == "headless"
	for arg in OS.get_cmdline_user_args():
		if arg in ["--check-matches", "--straight"]: quiet = true      # the second is over.gd
		# A feed on this machine, for tests. It has to be signed all the same.
		if arg.begins_with("--updates="):
			feed = arg.trim_prefix("--updates=") + "feed.json"
			downloads = arg.trim_prefix("--updates=") + "releases/"
			quiet = false
	var cfg := ConfigFile.new()
	cfg.load("user://wifi.cfg")
	if quiet or not cfg.get_value("online", "auto", true):
		enter.call_deferred()
		return
	var proxy := OS.get_environment("https_proxy")
	if proxy == "": proxy = OS.get_environment("HTTPS_PROXY")
	if proxy.begins_with("http://") and not "@" in proxy:
		var at := proxy.trim_prefix("http://").trim_suffix("/")
		var port := int(at.get_slice(":", 1)) if ":" in at else 80
		if port > 0 and port <= 65535: client.set_https_proxy(at.get_slice(":", 0), port)
	client.max_redirects = 4
	client.request_completed.connect(done)
	add_child(client)
	fetch("feed", feed, 262144)

func fetch(what: String, url: String, limit: int, file := ""):
	stage = what
	waited = 0.0
	got = 0
	client.body_size_limit = limit
	client.download_file = file
	if client.request(url, ["User-Agent: Playdeck/" + built]) != OK: enter.call_deferred()

func done(result: int, status: int, _headers, body: PackedByteArray):
	if left: return
	if result != HTTPRequest.RESULT_SUCCESS or status != 200:
		enter()
	elif stage == "feed":
		var d = JSON.parse_string(body.get_string_from_utf8())
		if d is Dictionary: offer = read(str(d.get("launcher", "")))
		if not offer.is_empty() and newer(offer.version, best()) and offer.version != dropped():
			var disk := DirAccess.open("user://")
			var free := disk.get_space_left() if disk else 0
			if free > 0 and free < int(offer.pack.size) + 16777216:
				enter()
				return
			fetch("pack", downloads + "v" + offer.version + "/" + PACK, int(offer.pack.size) + 1, DIR + "part")
		else: enter()
	else:
		keep(offer)
		enter()

func _process(delta: float):
	t += delta
	queue_redraw()
	if left or stage == "": return
	waited += delta
	if stage == "pack" and client.get_downloaded_bytes() != got:
		got = client.get_downloaded_bytes()
		waited = 0.0
	if waited > (PATIENCE if stage == "feed" else STALL): enter()

# Anyone in a hurry can press something: the update carries on inside.
func _input(e):
	if stage == "pack" and t > 1.0 and e.is_pressed() and not e.is_echo() and not e is InputEventMouseMotion: enter()

func enter():
	if left: return
	left = true
	client.cancel_request()
	var note := load_best()
	if note != "": print(note)
	# An update with a script this engine cannot read is put aside at once, and
	# the program starts again with what it had before.
	if note != "" and not whole():
		write("dropped", str(ProjectSettings.get_setting("application/config/version")))
		DirAccess.remove_absolute(DIR + "trial")
		OS.set_restart_on_exit(true, OS.get_cmdline_args())
		get_tree().quit()
		return
	get_tree().change_scene_to_file("res://Library.tscn")

# Whether every script of the update can be used.
func whole() -> bool:
	for file in DirAccess.get_files_at("res://"):
		var plain := file.trim_suffix(".remap")
		if not plain.get_extension() in ["gd", "gdc"]: continue
		var one = load("res://" + plain.get_basename() + ".gd")
		if one == null or not one.can_instantiate(): return false
	return true

# ---- Packs on this device -------------------------------------------------

static func newer(a: String, b: String) -> bool:
	for i in 3:
		if int(a.get_slice(".", i)) != int(b.get_slice(".", i)): return int(a.get_slice(".", i)) > int(b.get_slice(".", i))
	return false

# The signed description of a launcher release, or {} when it is not ours,
# has no pack, or its pack needs a newer program than this one.
func read(line: String) -> Dictionary:
	if line == "" or line.length() > 8192 or line.count(".") != 1: return {}
	var data := Marshalls.base64_to_raw(line.get_slice(".", 0))
	var signature := Marshalls.base64_to_raw(line.get_slice(".", 1))
	if data.is_empty() or signature.is_empty(): return {}
	var h := HashingContext.new()
	h.start(HashingContext.HASH_SHA256)
	h.update(data)
	if not crypto.verify(HashingContext.HASH_SHA256, h.finish(), signature, key): return {}
	var d = JSON.parse_string(data.get_string_from_utf8())
	if not d is Dictionary or d.get("kind") != "launcher" or not d.get("pack") is Dictionary: return {}
	var rule := RegEx.create_from_string("^[0-9]{1,6}[.][0-9]{1,6}[.][0-9]{1,6}$")
	if not rule.search(str(d.get("version", ""))): return {}
	var engine := Engine.get_version_info()
	if str(d.pack.get("engine", "")) != "%d.%d" % [engine.major, engine.minor] or int(d.pack.get("base", 0)) > BASE: return {}
	if str(d.pack.get("sha256", "")).length() != 64 or int(d.pack.get("size", 0)) <= 0 or int(d.pack.size) > MAX_PACK: return {}
	d.line = line
	return d

func text(name: String) -> String:
	return FileAccess.get_file_as_string(DIR + name).strip_edges() if FileAccess.file_exists(DIR + name) else ""

func write(name: String, value: String):
	var f := FileAccess.open(DIR + name, FileAccess.WRITE)
	if f: f.store_string(value)

func dropped() -> String:
	return text("dropped")

# Newest first: every pack kept here that is ours, whole, and newer than the
# files built into the program.
func kept() -> Array:
	var list := []
	for file in DirAccess.get_files_at(DIR):
		if not file.ends_with(".sig"): continue
		var d := read(text(file))
		if not d.is_empty() and newer(d.version, built) and d.version != dropped() and FileAccess.file_exists(DIR + d.version + ".pck"): list.append(d)
	list.sort_custom(func (a, b): return newer(a.version, b.version))
	return list

func best() -> String:
	var list := kept()
	return built if list.is_empty() else str(list[0].version)

func keep(d: Dictionary) -> bool:
	var part := DIR + "part"
	var f := FileAccess.open(part, FileAccess.READ)
	var whole := f != null and f.get_length() == int(d.pack.size)
	if f: f.close()
	if not whole or FileAccess.get_sha256(part) != d.pack.sha256:
		DirAccess.remove_absolute(part)
		return false
	if DirAccess.rename_absolute(part, DIR + d.version + ".pck") != OK: return false
	write(d.version + ".sig", d.line)
	return true

func load_best() -> String:
	# A pack is on trial until the library has run for a few seconds and
	# releases.gd removes this file. One that keeps failing is dropped.
	var trial := text("trial")
	if trial != "" and int(trial.get_slice(" ", 1)) >= STRIKES:
		write("dropped", trial.get_slice(" ", 0))
		DirAccess.remove_absolute(DIR + "trial")
		trial = ""
	var list := kept()
	for file in DirAccess.get_files_at(DIR):
		if file.get_extension() in ["pck", "sig"] and not list.slice(0, 2).any(func (d): return d.version == file.get_basename()): DirAccess.remove_absolute(DIR + file)
	for d in list:
		var path: String = DIR + d.version + ".pck"
		if FileAccess.get_sha256(path) != d.pack.sha256: continue
		var tries := int(trial.get_slice(" ", 1)) if trial.get_slice(" ", 0) == d.version else 0
		write("trial", d.version + " " + str(tries + 1))
		if not ProjectSettings.load_resource_pack(path, true): continue
		ProjectSettings.set_setting("application/config/version", d.version)
		return "CR8V Station " + d.version + " (program " + built + ")"
	return ""

# ---- Picture --------------------------------------------------------------

func _draw():
	draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(size.x, 0), size, Vector2(0, size.y)]), PackedColorArray([Color("0b56c4"), Color("0a4ab4"), Color("001a5e"), Color("002a7e")]))
	var a := clampf(t*2.5 - 0.6, 0.0, 1.0)
	var c := size/2.0 - Vector2(0, 40)
	if stage != "pack":
		# One quiet line, so that a slow connection does not look like a hang.
		var said := "CHECKING FOR UPDATES" if stage == "feed" and not left else "OPENING"
		draw_string(font, Vector2(0, size.y - 74), said, HORIZONTAL_ALIGNMENT_CENTER, size.x, 17, Color(1, 1, 1, 0.85*a))
		draw_string(font, Vector2(0, size.y - 46), "VERSION " + have, HORIZONTAL_ALIGNMENT_CENTER, size.x, 14, Color(0.75, 0.88, 1.0, 0.7*a))
		return
	var turn := maxf(0.03, absf(cos(t*1.6)))
	var w := 190.0
	draw_set_transform(c, 0.0, Vector2(turn, 1.0))
	draw_texture_rect(logo, Rect2(-w/2.0, -w*0.31, w, w*logo.get_height()/logo.get_width()), false, Color(1, 1, 1, a))
	draw_set_transform(Vector2.ZERO)
	var part := clampf(float(got)/maxf(1.0, float(offer.pack.size)), 0.0, 1.0)
	draw_string(font, Vector2(0, c.y + 150), "UPDATING TO " + str(offer.version), HORIZONTAL_ALIGNMENT_CENTER, size.x, 26, Color(1, 1, 1, a))
	draw_rect(Rect2(c.x - 210, c.y + 178, 420, 6), Color(1, 1, 1, 0.2*a))
	draw_rect(Rect2(c.x - 210, c.y + 178, 420*part, 6), Color(1, 1, 1, a))
	draw_string(font, Vector2(0, c.y + 226), "PRESS ANYTHING TO SKIP", HORIZONTAL_ALIGNMENT_CENTER, size.x, 15, Color(0.75, 0.88, 1.0, 0.8*a))
