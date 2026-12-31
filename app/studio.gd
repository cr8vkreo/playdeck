extends Node
# For the people who make the games: beta builds, copies to edit, and trying
# a changed copy next to the real game.
#
# Betas come with the update feed (tools/betas.py). Each is signed like every
# game and installs beside the stable one, with saves of its own. The feed
# also says, signed, which codes open this page. It carries only a slow hash
# of each code, and this device keeps only what is derived from one. Without
# a code on that list betas are not mentioned anywhere, also when the list is
# empty.
#
# The games themselves are open source, so the code decides what the launcher
# shows. It does not hide anything secret.
signal changed
const Keep = preload("keep.gd")
const SALT := "cr8v-station-access-1"
const ROUNDS := 300000
const SHORTEST := 12
const MINE := "__mine"                 # the id of a changed copy
const COPIES := "user://copies/"
const TEXTS := ["gd", "tscn", "gdshader", "gdshaderinc", "tres", "json", "txt"]
const WHOLE := ["ogg", "jpg", "jpeg", "woff2", "png", "webp", "wav", "glb", "ttf", "otf", "bin"]
const EXTRA := ["md", "blend", "py", "sh"]     # sources that travel along, never into a build
const LARGEST := 2147483647                    # Godot's ZIPReader cannot read a larger file out of a ZIP
var settings: ConfigFile
var vault
var betas := {}          # id -> signed description, from the feed
var people := []
var word := ""
var working := false
var copy := ""           # folder of the changed copy
var asking := ""         # folder waiting for a yes
var pick := ""           # the game "Get an editable copy" is about
var page := 0

func setup(cfg: ConfigFile, v):
	settings = cfg
	vault = v
	accept(str(settings.get_value("studio", "access", "")), false)
	for file in DirAccess.get_files_at("user://"):
		if file.contains(MINE + "-") and file.ends_with(".zip"): DirAccess.remove_absolute("user://" + file)
	copy = str(settings.get_value("studio", "copy", ""))
	if copy != "" and look(copy).error == "" and allowed(): offer_copy()
	else: copy = ""

# ---- Who may see betas -----------------------------------------------------

func accept(line: String, store := true) -> bool:
	if line == "" or line.length() > 65536 or line.count(".") != 1: return false
	var data := Marshalls.base64_to_raw(line.get_slice(".", 0))
	var signature := Marshalls.base64_to_raw(line.get_slice(".", 1))
	if data.is_empty() or signature.is_empty() or not vault.crypto.verify(HashingContext.HASH_SHA256, vault.sha(data), signature, vault.key): return false
	var d = JSON.parse_string(data.get_string_from_utf8())
	if not d is Dictionary or d.get("kind") != "access" or d.get("format") != 1 or not d.get("people") is Array: return false
	# An older list, sent again, must not bring back a code that was taken away.
	if store and int(d.get("made", 0)) < int(settings.get_value("studio", "made", 0)): return false
	people = d.people.filter(func (p): return p is Dictionary and p.get("hash") is String and p.get("games") is Array)
	if store and settings.get_value("studio", "access", "") != line:
		settings.set_value("studio", "access", line)
		settings.set_value("studio", "made", int(d.get("made", 0)))
		Keep.save(settings)
	return true

static func plain(code: String) -> String:
	var out := ""
	for c in code.to_upper():
		if (c >= "A" and c <= "Z") or (c >= "0" and c <= "9"): out += c
	return out

# PBKDF2 with SHA-256, one block: 32 bytes.
static func derive(code: String) -> PackedByteArray:
	var secret := plain(code).to_ascii_buffer()
	var hmac := HMACContext.new()
	hmac.start(HashingContext.HASH_SHA256, secret)
	hmac.update(SALT.to_ascii_buffer() + PackedByteArray([0, 0, 0, 1]))
	var u := hmac.finish()
	var a := u.decode_s64(0)
	var b := u.decode_s64(8)
	var c := u.decode_s64(16)
	var d := u.decode_s64(24)
	for i in ROUNDS - 1:
		hmac.start(HashingContext.HASH_SHA256, secret)
		hmac.update(u)
		u = hmac.finish()
		a ^= u.decode_s64(0)
		b ^= u.decode_s64(8)
		c ^= u.decode_s64(16)
		d ^= u.decode_s64(24)
	var out := PackedByteArray()
	out.resize(32)
	out.encode_s64(0, a)
	out.encode_s64(8, b)
	out.encode_s64(16, c)
	out.encode_s64(24, d)
	return out

func person() -> Dictionary:
	var kept := Marshalls.base64_to_raw(str(settings.get_value("studio", "key", "")))
	if kept.size() != 32: return {}
	var mark: String = vault.sha(kept).hex_encode()
	for p in people:
		if p.hash == mark: return p
	return {}

func allowed() -> bool:
	return settings.get_value("studio", "on", false) and not person().is_empty()

# May this person see betas of a game (its everyday id)?
func covers(base: String) -> bool:
	if not allowed(): return false
	return "*" in person().games or base in person().games

# Whether a game belongs on the home screen here.
func shows(d: Dictionary) -> bool:
	return not d.has("beta") or covers(base_of(d))

static func base_of(d: Dictionary) -> String:
	return str(d.base) if d.has("beta") and d.has("base") else str(d.id)

func enter(code: String):
	if working: return
	if plain(code).length() < SHORTEST: return say("A developer code has at least 12 letters and numbers.")
	working = true
	say("Checking…")
	var work := Thread.new()
	work.start(derive.bind(code))
	while work.is_alive(): await get_tree().process_frame
	settings.set_value("studio", "key", Marshalls.raw_to_base64(work.wait_to_finish()))
	working = false
	if person().is_empty():
		settings.set_value("studio", "key", "")
		return say("That code is not on the list. A new one works a few minutes after it is added.")
	turn(true)
	say("Welcome, " + str(person().get("name", "developer")) + ".")

func turn(on: bool):
	settings.set_value("studio", "on", on)
	if not on:
		settings.set_value("studio", "key", "")
		word = ""
	Keep.save(settings)
	changed.emit()

func say(text: String):
	word = text
	tell()

# Zips are read and written on a thread, the page belongs to the main one.
func tell():
	if OS.get_thread_caller_id() == OS.get_main_thread_id(): changed.emit()
	else: changed.emit.call_deferred()

# ---- Betas -----------------------------------------------------------------

func read_betas(lines):
	betas = {}
	if not lines is Array: return
	for line in lines:
		var d: Dictionary = vault.metadata(line) if line is String else {}
		if not d.is_empty() and vault.fits(d) and d.get("beta") == true and d.get("base") is String and str(d.id).begins_with(d.base + "__") and not str(d.id).ends_with(MINE): betas[d.id] = d

# Installed ones keep themselves up to date like every game.
func updates() -> Dictionary:
	var out := {}
	for id in betas:
		if vault.installed.has(id) and vault.newer(betas[id]) and covers(betas[id].base): out[id] = betas[id]
	return out

# Everything for the page: what can be had, then what is only here any more.
func listed() -> Array:
	var out := []
	for id in betas:
		if covers(betas[id].base): out.append(betas[id])
	for id in vault.installed:
		var d = vault.installed[id]
		if d.has("beta") and not d.has("local") and not betas.has(id) and covers(base_of(d)): out.append(d)
	return out

# ---- A copy to edit --------------------------------------------------------

func workable() -> Array:
	var out := []
	for id in vault.installed:
		var d = vault.installed[id]
		if not d.has("local") and d.get("format", 1) == 1 and shows(d) and covers(base_of(d)): out.append(id)
	out.sort()
	return out

static func safe(name: String) -> bool:
	return name != "" and not name.begins_with("/") and not name.contains("\\") and not name.contains(":") and not ".." in name.split("/") and not name.split("/").has("")

static func title_of(d: Dictionary) -> String:
	return str(d.title).get_slice(" · ", 0)

# Writes the game as a normal Godot project. Gives back the folder, or "".
func hand_out(id: String, where: String) -> String:
	# What Godot exported cannot be edited any more: its project has the originals.
	if vault.installed.has(id) and vault.installed[id].get("format", 1) == 2: return fail("This game is already finished by Godot. Its project folder is the one to edit.")
	var d = vault.installed.get(id, {})
	if d.is_empty() or not vault.sound(d.path, d.sha256, d.header.length() + 1): return fail("That game could not be read.")
	var stem: String = (title_of(d) + " " + str(d.version)).validate_filename()
	var out := where.path_join(stem)
	var n := 2
	while DirAccess.dir_exists_absolute(out):
		out = where.path_join(stem + " (" + str(n) + ")")
		n += 1
	if DirAccess.make_dir_recursive_absolute(out) != OK: return fail("That folder cannot be written to.")
	var zip := ZIPReader.new()
	if zip.open(d.path) != OK: return fail("That game could not be read.")
	var inside := "games/" + id + "/" + str(d.build) + "/"
	for name in zip.get_files():
		var file := name.trim_prefix(inside)
		if not name.begins_with(inside) or not safe(file): continue
		var data := zip.read_file(name)
		if file.get_extension() in TEXTS: data = data.get_string_from_utf8().replace("res://" + inside, "res://").replace("user://saves/" + id + "/", "user://").to_utf8_buffer()
		if not put(out.path_join(file), data): return fail("There is not enough room for the copy.")
	zip.close()
	var spec := {id = base_of(d), version = d.version, build = int(d.build), title = title_of(d), genre = d.genre, players = d.players, notes = d.notes, controls = d.controls}
	if d.has("seats"): spec.seats = d.seats
	var start := {id = base_of(d), version = d.version, build = int(d.build)}
	if d.has("branch"): start.beta = d.branch
	put(out.path_join("game.json"), JSON.stringify(spec, "  ", false).to_utf8_buffer())
	put(out.path_join("STARTED-FROM.json"), JSON.stringify(start, "  ", false).to_utf8_buffer())
	put(out.path_join("project.godot"), PROJECT.replace("NAME", title_of(d)).to_utf8_buffer())
	put(out.path_join("READ ME FIRST.txt"), HOW.to_utf8_buffer())
	return out

func put(path: String, data: PackedByteArray) -> bool:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var f := FileAccess.open(path, FileAccess.WRITE)
	return f != null and (data.is_empty() or f.store_buffer(data))

func fail(text: String) -> String:
	say(text)
	return ""

const PROJECT := """config_version=5
[application]
config/name="NAME"
run/main_scene="res://Ring.tscn"
config/features=PackedStringArray("4.8", "GL Compatibility")
[display]
window/size/viewport_width=1280
window/size/viewport_height=800
window/stretch/mode="canvas_items"
[physics]
3d/physics_engine="Jolt Physics"
[rendering]
renderer/rendering_method="gl_compatibility"
renderer/rendering_method.mobile="gl_compatibility"
"""
const HOW := """This is your own copy of the game. Change anything.

1. Get Godot 4.8 from godotengine.org, choose Import and pick project.godot here. F5 plays it.
2. To see it inside CR8V Station: Developer page, Open a changed copy, pick this folder.
   It sits beside the real game, so you can play both and compare.
3. To send it to somebody: Developer page, Save as one file.

Leave STARTED-FROM.json alone. It says which version you began with, and that is
how your changes and somebody else's can be put together later.
"""

# ---- A changed copy --------------------------------------------------------

# What is in a folder: {error, id, title, version, folder}.
static func look(folder: String) -> Dictionary:
	var at := folder
	if not FileAccess.file_exists(at.path_join("game.json")):
		for sub in DirAccess.get_directories_at(folder):
			if FileAccess.file_exists(folder.path_join(sub).path_join("game.json")): at = folder.path_join(sub)
	var d = JSON.parse_string(FileAccess.get_file_as_string(at.path_join("game.json"))) if FileAccess.file_exists(at.path_join("game.json")) else null
	if not d is Dictionary: return {error = "There is no game in that folder. Pick the one with game.json in it."}
	var rule := RegEx.create_from_string("^[a-z][a-z0-9_]{0,25}$")
	for field in ["id", "title", "version"]:
		if not d.get(field) is String: return {error = "The game.json in that folder is not complete."}
	if d.get("native") == true: return {error = "This game is a Godot project. Open the folder in Godot and press F5 to try your changes."}
	var scene := str(d.get("entry", "Ring.tscn"))
	if not rule.search(d.id) or not safe(scene) or not FileAccess.file_exists(at.path_join(scene)): return {error = "The game.json in that folder does not fit its files."}
	return {error = "", id = d.id, title = d.title, version = d.version, folder = at, entry = scene, spec = d}

# A folder or a zip somebody sent. Nothing in it runs before the yes.
func bring_in(path: String):
	var folder := path
	if path.get_extension().to_lower() == "zip":
		folder = open_zip(path)
		if folder == "": return
	var d := look(folder)
	if d.error != "": return say(d.error)
	asking = d.folder
	word = ""
	tell()

# What a ZIP says it holds, unpacked. -1: not a whole ZIP, -2: one file in it is
# too large for Godot. ZIPReader never gives more than is said here, so with
# that much room on the disk nothing can fill it. Large ZIPs say it in 8 bytes.
static func expanded_size(path: String) -> int:
	var src := FileAccess.open(path, FileAccess.READ)
	if not src or src.get_length() < 22: return -1
	var n := mini(65557, src.get_length())
	src.seek_end(-n)
	var tail := src.get_buffer(n)
	for i in range(n - 22, -1, -1):
		if tail.decode_u32(i) != 0x06054b50 or i + 22 + tail.decode_u16(i + 20) != n: continue
		var amount := tail.decode_u16(i + 10)
		var offset := tail.decode_u32(i + 16)
		var length_all := tail.decode_u32(i + 12)
		var end := src.get_length() - n + i
		src.seek(maxi(0, end - 20))
		if end >= 76 and src.get_32() == 0x07064b50:
			src.get_32()
			end = src.get_64()
			if end < 0 or end > src.get_length() - 56: return -1
			src.seek(end)
			var last := src.get_buffer(56)
			if last.decode_u32(0) != 0x06064b50: return -1
			amount = last.decode_s64(32)
			length_all = last.decode_s64(40)
			offset = last.decode_s64(48)
		if amount < 0 or offset < 0 or length_all < 0 or offset + length_all != end: return -1
		src.seek(offset)
		var total := 0
		for j in amount:
			if src.get_position() + 46 > end: return -1
			var row := src.get_buffer(46)
			if row.size() != 46 or row.decode_u32(0) != 0x02014b50: return -1
			var length := row.decode_u32(24)
			if length > LARGEST: return -2
			total += length
			src.seek(src.get_position() + row.decode_u16(28) + row.decode_u16(30) + row.decode_u16(32))
		return total if src.get_position() == end else -1
	return -1

func open_zip(path: String) -> String:
	var needed := expanded_size(path)
	if needed == -2: return fail("One file in that ZIP is larger than 2 GB. Unpack it yourself and pick the folder.")
	if needed < 0: return fail("That ZIP is damaged or not a standard one.")
	if not vault.room(needed): return fail("Not enough storage to unpack this game.")
	var zip := ZIPReader.new()
	if zip.open(path) != OK: return fail("That file is not a zip.")
	var out := COPIES + path.get_file().get_basename().validate_filename() + "-" + str(int(Time.get_unix_time_from_system()))
	for name in zip.get_files():
		if name.ends_with("/") or not safe(name) or not name.get_extension().to_lower() in TEXTS + WHOLE + EXTRA + ["godot"]: continue
		var data := zip.read_file(name)
		if not put(out.path_join(name), data): return fail("There is not enough room to unpack it.")
	return ProjectSettings.globalize_path(out)

func accept_copy():
	copy = asking
	asking = ""
	settings.set_value("studio", "copy", copy)
	Keep.save(settings)
	offer_copy()
	say("Your copy is on the home screen. It is read again every time you start it.")

func offer_copy():
	var d := look(copy)
	if d.error != "": return
	for id in vault.local.keys(): vault.drop_local(id)
	var s: Dictionary = d.spec
	var entry := {id = d.id + MINE, base = d.id, beta = true, local = true, branch = "mine", folder = d.folder, entry = d.entry, version = d.version, build = int(Time.get_unix_time_from_system()), size = 0, sha256 = "", header = "", path = "",
		title = str(d.title).get_slice(" · ", 0) + " · MY COPY"}
	for field in ["genre", "players", "notes", "controls"]: entry[field] = str(s.get(field, ""))
	vault.add_local(entry)

func forget_copy():
	for id in vault.local.keys(): vault.drop_local(id)
	copy = ""
	settings.set_value("studio", "copy", "")
	Keep.save(settings)
	say("Taken off the home screen. The folder is still where it was.")

static func files_of(folder: String, sub := "", depth := 0) -> Array:
	var out := []
	if depth > 12: return out
	var dir := DirAccess.open(folder.path_join(sub))
	if not dir: return out
	for name in dir.get_files():
		if not name.begins_with(".") and not dir.is_link(name): out.append(sub.path_join(name) if sub != "" else name)
	for name in dir.get_directories():
		if not name.begins_with(".") and not dir.is_link(name): out.append_array(files_of(folder, sub.path_join(name) if sub != "" else name, depth + 1))
	return out

# The same rules as tools/pack.py, without a signature. Runs on a thread.
static func pack_folder(d: Dictionary, target: String) -> bool:
	var zip := ZIPPacker.new()
	if zip.open(target) != OK: return false
	var inside: String = "games/" + d.id + "/" + str(d.build) + "/"
	for file in files_of(d.folder):
		var ending: String = file.get_extension()
		if not ending in TEXTS + WHOLE or file in ["game.json", "STARTED-FROM.json", "READ ME FIRST.txt"] or file.get_file().begins_with("check_"): continue
		var src := FileAccess.open(d.folder.path_join(file), FileAccess.READ)
		if not src or zip.start_file(inside + ("Ring.tscn" if file == d.entry else file)) != OK: return false
		if ending in TEXTS:
			var data := src.get_as_text().replace("res://", "res://" + inside).replace("user://", "user://saves/" + d.id + "/").to_utf8_buffer()
			if zip.write_file(data) != OK: return false
		else:
			if not pour(src, zip): return false
		if zip.close_file() != OK: return false
	return zip.close() == OK

static func pour(src: FileAccess, zip: ZIPPacker) -> bool:
	while src.get_position() < src.get_length():
		var n := mini(262144, src.get_length() - src.get_position())
		var buf := src.get_buffer(n)
		if buf.size() != n or zip.write_file(buf) != OK: return false
	return true

# One file to send: the whole folder, sources too, without Godot's caches.
func save_copy(path: String):
	if not path.ends_with(".zip"): path += ".zip"
	var zip := ZIPPacker.new()
	var ok := copy != "" and zip.open(path) == OK
	if ok:
		for file in files_of(copy):
			if not file.get_extension().to_lower() in TEXTS + WHOLE + EXTRA + ["godot"]: continue
			var src := FileAccess.open(copy.path_join(file), FileAccess.READ)
			ok = ok and src != null and zip.start_file(copy.get_file().path_join(file)) == OK and pour(src, zip) and zip.close_file() == OK
		ok = zip.close() == OK and ok
	say("Saved: " + path.get_file() + ". Send it any way you like." if ok else "It could not be saved there.")
