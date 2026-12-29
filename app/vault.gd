extends RefCounted
const MAX_BODY := 512 * 1024 * 1024
const LIMIT := MAX_BODY + 8192
const BLOCK := 256 * 1024
const RESERVE := 16 * 1024 * 1024
var media_mounted := {}
const ROOT="user://modules/"
# Games that were withdrawn. Copies already on a device are left alone but
# never listed, offered or installed again.
const RETIRED=["corner","ringside_i"]
var key:=CryptoKey.new()
var crypto:=Crypto.new()
var installed:={}
var mounted:={}
var error:=""
var local:={}      # a changed copy from the Developer page: not signed, never shared
func _init():
	key.load_from_string(FileAccess.get_file_as_string("res://catalog.pub"),true)
	DirAccess.make_dir_recursive_absolute(ROOT)
	hand_over()
	scan()

func scan():
	installed.clear()
	if FileAccess.file_exists("res://ringside.deck"): register("res://ringside.deck")
	for file in DirAccess.get_files_at(ROOT):
		if file.ends_with(".deck"): register(ROOT+file)
	installed.merge(local)

# Ringside I became part of Ringside II, which takes the record, the badges and
# the fighters somebody made over once. The old file stays where it is.
static func hand_over():
	var from:="user://saves/ringside_i/last_bell_v1.cfg"
	var to:="user://saves/ringside/city_gloves.cfg"
	if FileAccess.file_exists(to): return
	for file in [from,from+".bak"]:
		if not FileAccess.file_exists(file) or ConfigFile.new().load(file)!=OK: continue
		DirAccess.make_dir_recursive_absolute(to.get_base_dir())
		if DirAccess.copy_absolute(file,to+".new")==OK: DirAccess.rename_absolute(to+".new",to)
		return

func metadata(line:String)->Dictionary:
	if line.length()>8192 or line.count(".")!=1: return {}
	var data=Marshalls.base64_to_raw(line.get_slice(".",0))
	var signature=Marshalls.base64_to_raw(line.get_slice(".",1))
	if not crypto.verify(HashingContext.HASH_SHA256,sha(data),signature,key): return {}
	var d=JSON.parse_string(data.get_string_from_utf8())
	if not d is Dictionary or d.get("format")!=1: return {}
	if not valid_content(d) or (d.has("extra") and not valid_content(d.extra)): return {}
	if not RegEx.create_from_string("^[a-z][a-z0-9_]{0,31}$").search(str(d.get("id",""))): return {}
	if not d.has("build") or int(d.build) < 1 or int(d.build) >= 2147483648: return {}
	if d.get("delivery", "") not in ["", "parts-v1"]: return {}
	d.build=int(d.build)
	d.size=int(d.size)
	d.erase("media_ready")
	d.header=line
	d.title=plain(str(d.get("title","")))
	return d

# A game is called what it is called: no maker's name in front, and early
# versions have a badge instead of a word behind the name.
static func plain(title:String)->String: return title.trim_prefix("CR8V ").trim_suffix(" · BETA")

func sha(bytes:PackedByteArray):
	var h=HashingContext.new()
	h.start(HashingContext.HASH_SHA256)
	h.update(bytes)
	return h.finish()

func parse(bytes:PackedByteArray)->Dictionary:
	if bytes.size()>LIMIT: return {}
	var i=bytes.find(10)
	if i<1 or i>=8192: return {}
	var d=metadata(bytes.slice(0,i).get_string_from_ascii())
	if d.is_empty() or d.size!=bytes.size()-i-1: return {}
	if sha(bytes.slice(i+1)).hex_encode()!=d.sha256: return {}
	return d

func read(path:String)->PackedByteArray:
	var f=FileAccess.open(path,FileAccess.READ)
	if not f or f.get_length()>LIMIT: return PackedByteArray()
	return f.get_buffer(f.get_length())

static func valid_content(d: Variant) -> bool:
	if not d is Dictionary or int(d.get("size", 0)) <= 0 or int(d.size) > MAX_BODY: return false
	return RegEx.create_from_string("^[a-f0-9]{64}$").search(str(d.get("sha256", ""))) != null

static func room(amount: int) -> bool:
	var dir := DirAccess.open("user://")
	if not dir: return false
	var left := dir.get_space_left()
	# Zero is also returned when the platform cannot report free space.
	return left <= 0 or left >= amount + RESERVE

# Parse at most the header. A candidate is never installed or mounted on this alone.
func inspect(path: String) -> Dictionary:
	var f := FileAccess.open(path, FileAccess.READ)
	if not f or f.get_length() > LIMIT: return {}
	var buf := f.get_buffer(mini(8192, f.get_length()))
	var i := buf.find(10)
	if i <= 0: return {}
	var d := metadata(buf.slice(0, i).get_string_from_ascii())
	if d.is_empty() or d.size + i + 1 != f.get_length(): return {}
	return d

static func transfer(src: FileAccess, dst: FileAccess, count: int, digest := "") -> bool:
	var hash_ctx := HashingContext.new()
	if digest != "": hash_ctx.start(HashingContext.HASH_SHA256)
	while count > 0:
		var n := mini(BLOCK, count)
		var part := src.get_buffer(n)
		if part.size() != n or (dst and not dst.store_buffer(part)): return false
		if digest != "": hash_ctx.update(part)
		count -= n
	return digest == "" or hash_ctx.finish().hex_encode() == digest

func verify_file(path: String, expected := "", extract := "") -> Dictionary:
	var d := inspect(path)
	if d.is_empty() or (expected != "" and d.header != expected): return {}
	var src := FileAccess.open(path, FileAccess.READ)
	if not src or src.get_length() != d.header.length() + 1 + d.size: return {}
	src.seek(d.header.length() + 1)
	var out: FileAccess
	if extract != "":
		out = FileAccess.open(extract, FileAccess.WRITE)
		if not out: return {}
	var ok := transfer(src, out, d.size, d.sha256)
	if out:
		out.close()
		if not ok: DirAccess.remove_absolute(extract)
	return d if ok else {}

func register(path: String):
	var d := verify_file(path)
	if not d.is_empty() and newer(d):
		d.path = path
		installed[d.id] = d

func newer(d:Dictionary):
	return d.id not in RETIRED and (not installed.has(d.id) or installed[d.id].build<d.build)

# Keep byte-array callers working. Downloads and user folders use file paths.
func install(bytes: PackedByteArray, expected := "") -> bool:
	error = "Update rejected. Check the file or retry the transfer."
	if bytes.size() > LIMIT or not room(bytes.size() * 2): return false
	var tmp := ROOT + "memory.part"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if not f or not f.store_buffer(bytes): return false
	f.close()
	return install_staged(tmp, expected)

func install_path(path: String) -> bool:
	var d := inspect(path)
	error = "Update rejected. Check the file or retry the transfer."
	if d.is_empty(): return false
	if not newer(d):
		error = d.title + " is unavailable or already installed."
		return false
	error = "Not enough storage to install this game."
	if not room(d.size * 2 + 8192): return false
	var tmp := ROOT + "local.part"
	if DirAccess.copy_absolute(path, tmp) != OK: return false
	return install_staged(tmp, d.header)

func install_staged(tmp: String, expected: String) -> bool:
	return commit_staged(tmp, verify_file(tmp, expected))

# The downloader verifies the staged body incrementally before calling this.
func commit_staged(tmp: String, d: Dictionary) -> bool:
	if d.is_empty() or not newer(d):
		error = "Update rejected. Check the file or retry the transfer." if d.is_empty() else d.title + " is unavailable or already installed."
		DirAccess.remove_absolute(tmp)
		return false
	var file: String = ROOT + d.id + "-" + str(d.build) + ".deck"
	error = "Could not save the update. Check free storage."
	if not room(d.size) or DirAccess.rename_absolute(tmp, file) != OK: return false
	d.path = file
	installed[d.id] = d
	error = ""
	return true

static func media_path(d: Dictionary) -> String:
	return ROOT + d.id + "-" + str(d.build) + ".pck"

func has_media(d: Dictionary) -> bool:
	return d.has("extra") and FileAccess.file_exists(media_path(d))

func install_media(tmp: String, d: Dictionary) -> bool:
	error = "Update rejected. Optional content did not match this game."
	if not installed.has(d.id) or installed[d.id].header != d.header or not d.has("extra"): return false
	var file := FileAccess.open(tmp, FileAccess.READ)
	if not file or file.get_length() != int(d.extra.size): return false
	file.close()
	if FileAccess.get_sha256(tmp) != d.extra.sha256: return false
	return commit_media(tmp, d)

func commit_media(tmp: String, d: Dictionary) -> bool:
	if not installed.has(d.id) or installed[d.id].header != d.header: return false
	if DirAccess.rename_absolute(tmp, media_path(d)) != OK:
		error = "Could not save the optional content. Check free storage."
		return false
	error = ""
	return true

func rollback(id:String):
	if installed.has(id) and installed[id].path.begins_with(ROOT):
		var d: Dictionary = installed[id]
		if has_media(d): DirAccess.remove_absolute(media_path(d))
		if not mounted.has(tag_of(id)) and FileAccess.file_exists(zip_of(id)): DirAccess.remove_absolute(zip_of(id))
		DirAccess.remove_absolute(installed[id].path)
		scan()

# Opening a game takes three steps, so the loading screen can keep moving:
# unpack on a thread, mount, then load the scene (on a thread too).
func zip_of(id:String)->String: return "user://"+id+"-"+str(installed[id].build)+".zip"
func tag_of(id:String)->String: return id+"/"+str(installed[id].build)

func add_local(d:Dictionary):
	local[d.id]=d
	installed[d.id]=d

func drop_local(id:String):
	if not local.has(id): return
	local.erase(id)
	installed.erase(id)

# Games other devices may ask for.
func shared()->Array:
	return installed.values().filter(func (d): return not d.has("beta"))

func unpack(id:String)->bool:
	if local.has(id):
		# Read the folder afresh, so an edit shows the next time it starts.
		local[id].build=maxi(int(Time.get_unix_time_from_system()),local[id].build+1)
		return preload("studio.gd").pack_folder(local[id],zip_of(id))
	var d: Dictionary = installed[id]
	d.erase("media_ready")
	if has_media(d) and not media_mounted.has(tag_of(id)):
		if FileAccess.get_sha256(media_path(d)) != d.extra.sha256:
			DirAccess.remove_absolute(media_path(d))
		else:
			d.media_ready = true
	if mounted.has(tag_of(id)): return true
	var target := zip_of(id)
	DirAccess.remove_absolute(target)
	if not room(d.size):
		error = "Not enough storage to open the game."
		return false
	return not verify_file(d.path, d.header, target).is_empty()

# The path of the game's scene, or nothing.
func mount(id:String)->String:
	error="Unable to open this build. Restore the previous version under Updates."
	var tag=tag_of(id)
	if not mounted.has(tag):
		if not ProjectSettings.load_resource_pack(zip_of(id),false): return ""
		mounted[tag]=true
	var d: Dictionary = installed[id]
	if d.get("media_ready", false) and has_media(d) and not media_mounted.has(tag):
		if ProjectSettings.load_resource_pack(media_path(d), false): media_mounted[tag] = true
		else: DirAccess.remove_absolute(media_path(d))
	var saves="user://saves/"+id
	if not DirAccess.dir_exists_absolute(saves): begin_saves("user://saves/"+(str(installed[id].base) if installed[id].has("beta") else id+"__next"),saves)
	DirAccess.make_dir_recursive_absolute(saves)
	return "res://games/"+tag+"/Ring.tscn"

# A beta starts with a copy of the real game's progress and never writes to it.
# A game that has left beta starts with a copy of what was reached in the beta.
func begin_saves(from:String,to:String):
	DirAccess.make_dir_recursive_absolute(to)
	if not DirAccess.dir_exists_absolute(from): return          # nothing was reached there
	for file in DirAccess.get_files_at(from): DirAccess.copy_absolute(from+"/"+file,to+"/"+file)

func bring(scene):
	if not scene: return null
	var game=scene.instantiate()
	if not game or not game.get_script():
		if game: game.free()
		return null
	error=""
	return game

func open_game(id:String):
	error="Unable to open this build. Restore the previous version under Updates."
	if not unpack(id): return null
	var path=mount(id)
	return bring(load(path)) if path!="" else null
