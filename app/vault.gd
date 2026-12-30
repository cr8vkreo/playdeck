extends RefCounted
const MAX_BODY := 512 * 1024 * 1024
const LIMIT := MAX_BODY + 8192
const BLOCK := 256 * 1024
const RESERVE := 16 * 1024 * 1024
const RENDERERS := ["forward_plus", "mobile"]      # besides the launcher's own
const WEEK := 7 * 24 * 3600
const MAX_CASE := 32 * 1024 * 1024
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
var held:={}       # folder in res:// -> [the build whose files are in it, the packs they came from]
var native:=preload("native.gd").new()   # what a game made with Godot's export borrows
var local:={}      # a changed copy from the Developer page: not signed, never shared
func _init():
	key.load_from_string(FileAccess.get_file_as_string("res://catalog.pub"),true)
	DirAccess.make_dir_recursive_absolute(ROOT)
	hand_over()
	scan()
	sweep()

# What earlier starts left behind: unpacked games that are not current any
# more, and big parts whose game never came.
func sweep():
	for file in surplus(DirAccess.get_files_at(ROOT)):
		DirAccess.remove_absolute(ROOT+file)
		if FileAccess.file_exists(ROOT+file.get_basename()+".pck"): DirAccess.remove_absolute(ROOT+file.get_basename()+".pck")
	var used:=bases_in_use()
	for file in DirAccess.get_files_at(ROOT):
		if file.begins_with("base-") and not used.has(file) and Time.get_unix_time_from_system()-FileAccess.get_modified_time(ROOT+file)>WEEK: DirAccess.remove_absolute(ROOT+file)
	for file in DirAccess.get_files_at("user://"):
		var name:=file.get_basename()
		var id:=name.left(name.rfind("-"))
		if RegEx.create_from_string("^[a-z][a-z0-9_]{0,31}-[0-9]+[.]zip$").search(file) and not (installed.has(id) and zip_of(id)=="user://"+file): DirAccess.remove_absolute("user://"+file)

# Of every game the newest three builds stay: the one played and two to go back to.
static func surplus(files: PackedStringArray) -> Array:
	var builds:={}
	var rule:=RegEx.create_from_string("^([a-z][a-z0-9_]{0,31})-([0-9]+)[.]deck$")
	for file in files:
		var m:=rule.search(file)
		if m: builds.get_or_add(m.get_string(1),[]).append([int(m.get_string(2)),file])
	var out:=[]
	for id in builds:
		builds[id].sort_custom(func (a,b): return a[0]>b[0])
		for old in builds[id].slice(3): out.append(old[1])
	return out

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

# What a line says when it is signed by us, whether or not this launcher can use it.
func signed(line:String)->Dictionary:
	if line.length()>8192 or line.count(".")!=1: return {}
	var data=Marshalls.base64_to_raw(line.get_slice(".",0))
	var signature=Marshalls.base64_to_raw(line.get_slice(".",1))
	if not crypto.verify(HashingContext.HASH_SHA256,sha(data),signature,key): return {}
	var d=JSON.parse_string(data.get_string_from_utf8())
	return d if d is Dictionary else {}

# Format 1 is a ZIP of plain files, format 2 one made by Godot's own export.
func metadata(line:String)->Dictionary:
	var d:=signed(line)
	if d.is_empty() or not d.get("format") is float or not int(d.format) in [1,2]: return {}
	if d.format==2 and not RegEx.create_from_string("^[0-9]{1,3}[.][0-9]{1,3}$").search(str(d.get("engine",""))): return {}
	if d.has("at") and not RegEx.create_from_string("^[a-z0-9_]{1,32}$").search(str(d.at)): return {}
	if not valid_content(d) or (d.has("extra") and not valid_content(d.extra)): return {}
	if not RegEx.create_from_string("^[a-z][a-z0-9_]{0,31}$").search(str(d.get("id",""))): return {}
	if not d.has("build") or int(d.build) < 1 or int(d.build) >= 2147483648: return {}
	if d.get("delivery", "") not in ["", "parts-v1"]: return {}
	d.build=int(d.build)
	d.size=int(d.size)
	d.erase("media_ready")
	if d.has("renderer") and (d.format!=2 or not d.renderer in RENDERERS): d.erase("renderer")
	if d.has("case") and (not valid_content(d.case) or int(d.case.size)>MAX_CASE): d.erase("case")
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

# Files a newer Godot exported cannot be read by an older one.
static func fits(d:Dictionary)->bool:
	if d.get("format",1)!=2: return true
	var engine:=Engine.get_version_info()
	return int(d.engine.get_slice(".",0))==engine.major and int(d.engine.get_slice(".",1))<=engine.minor

func refusal(d:Dictionary)->String:
	return d.title+(" is unavailable or already installed." if fits(d) else " needs a newer CR8V Station. Update the launcher first.")

func newer(d:Dictionary):
	return fits(d) and d.id not in RETIRED and (not installed.has(d.id) or installed[d.id].build<d.build)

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
		error = refusal(d)
		return false
	var part:=beside(d,path)
	if needs_base(d) and part=="":
		error = d.title + " comes in two parts and the big one is missing. Put " + base_path(d).get_file() + " beside this file, or get the game in the store."
		return false
	error = "Not enough storage to install this game."
	if part!="":
		if not room(int(d.extra.size)): return false
		var big:=ROOT+"base.part"
		if DirAccess.copy_absolute(part,big)!=OK or not install_base(big,d): return false
	if not room(d.size * 2 + 8192): return false
	var tmp := ROOT + "local.part"
	if DirAccess.copy_absolute(path, tmp) != OK: return false
	return install_staged(tmp, d.header)

func install_staged(tmp: String, expected: String) -> bool:
	return commit_staged(tmp, verify_file(tmp, expected))

# The downloader verifies the staged body incrementally before calling this.
func commit_staged(tmp: String, d: Dictionary) -> bool:
	if d.is_empty() or not newer(d):
		error = "Update rejected. Check the file or retry the transfer." if d.is_empty() else refusal(d)
		DirAccess.remove_absolute(tmp)
		return false
	var file: String = ROOT + d.id + "-" + str(d.build) + ".deck"
	error = "Could not save the update. Check free storage."
	if not room(d.size) or DirAccess.rename_absolute(tmp, file) != OK: return false
	d.path = file
	installed[d.id] = d
	error = ""
	return true

# ---- Games in two parts ----------------------------------------------------
# The big one, the base, holds what rarely changes. It is kept once, by its
# hash, for every build that names it. The deck has the rest and goes first.
static func two_part(d: Dictionary) -> bool: return d.get("format",1)==2 and d.has("extra")
static func base_path(d: Dictionary) -> String: return ROOT+"base-"+str(d.extra.sha256)+".zip"

func needs_base(d: Dictionary) -> bool:
	if not two_part(d): return false
	var f:=FileAccess.open(base_path(d),FileAccess.READ)
	return f==null or f.get_length()!=int(d.extra.size)

# What still has to come over the network.
func cost(d: Dictionary) -> int: return int(d.size)+(int(d.extra.size) if needs_base(d) else 0)

# The base in the folder a deck was opened from, as we name it or as tools/pack.py does.
func beside(d: Dictionary, path: String) -> String:
	if not needs_base(d): return ""
	for file in [path.get_base_dir().path_join(base_path(d).get_file()),path.get_basename()+".zip",path.get_basename()+".pck"]:
		var f:=FileAccess.open(file,FileAccess.READ)
		if f and f.get_length()==int(d.extra.size): return file
	return ""

func install_base(tmp: String, d: Dictionary) -> bool:
	error="Update rejected. The big part did not match this game."
	if FileAccess.get_sha256(tmp)!=d.extra.sha256:
		DirAccess.remove_absolute(tmp)
		return false
	return commit_base(tmp,d)

# The hash was checked by who calls this.
func commit_base(tmp: String, d: Dictionary) -> bool:
	if FileAccess.file_exists(base_path(d)): DirAccess.remove_absolute(base_path(d))
	error="Could not save the game. Check free storage."
	if DirAccess.rename_absolute(tmp,base_path(d))!=OK: return false
	error=""
	return true

# File names of the bases any build kept here can still ask for.
func bases_in_use() -> Dictionary:
	var out:={}
	for file in DirAccess.get_files_at(ROOT):
		if not file.ends_with(".deck"): continue
		var d:=inspect(ROOT+file)
		if two_part(d): out[base_path(d).get_file()]=true
	return out

func is_held(pack: String) -> bool: return held.values().any(func (h): return pack in h[1])

# Another build was in this folder since the start. Godot keeps every script it
# has read; one without a path is forgotten, and the next one is read anew.
func let_go(folder: String):
	for pack in held[folder][1]:
		var zip:=ZIPReader.new()
		if zip.open(pack)!=OK: continue
		for name in zip.get_files():
			if not name.begins_with(folder): continue
			var path: String="res://"+name.trim_suffix(".remap").trim_suffix(".import")
			var old:=ResourceLoader.get_cached_ref(path.trim_suffix("c") if path.ends_with(".gdc") else path)
			if old: old.resource_path=""

static func media_path(d: Dictionary) -> String:
	return ROOT + d.id + "-" + str(d.build) + ".pck"

func has_media(d: Dictionary) -> bool:
	return d.has("extra") and not two_part(d) and FileAccess.file_exists(media_path(d))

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
		if two_part(d) and not is_held(base_path(d)) and not bases_in_use().has(base_path(d).get_file()): DirAccess.remove_absolute(base_path(d))
		scan()

# Opening a game takes three steps, so the loading screen can keep moving:
# unpack on a thread, mount, then load the scene (on a thread too).
func zip_of(id:String)->String: return "user://"+id+"-"+str(installed[id].build)+".zip"
func tag_of(id:String)->String: return id+"/"+str(installed[id].build)
# Where its files are, in the ZIP and in res://.
func folder_of(id:String)->String: return "games/"+id+"/"+str(installed[id].get("at",installed[id].build))+"/"

func add_local(d:Dictionary):
	local[d.id]=d
	installed[d.id]=d

func drop_local(id:String):
	if not local.has(id): return
	local.erase(id)
	installed.erase(id)

# Games other devices may ask for.
func shared()->Array:
	return installed.values().filter(func (d): return not d.has("beta") and not needs_base(d))

func unpack(id:String)->bool:
	var d: Dictionary = installed[id]
	if not unpack_deck(id): return false
	if not two_part(d) or is_held(base_path(d)): return true
	if needs_base(d) or FileAccess.get_sha256(base_path(d))!=d.extra.sha256:
		if FileAccess.file_exists(base_path(d)): DirAccess.remove_absolute(base_path(d))
		return false
	return native.tidy(base_path(d),folder_of(id))

func unpack_deck(id:String)->bool:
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
	if verify_file(d.path, d.header, target).is_empty(): return false
	return d.get("format",1)!=2 or native.tidy(target,folder_of(id))

# The path of the game's scene, or nothing.
func mount(id:String)->String:
	error="Unable to open this build. Restore the previous version under Updates."
	var tag=tag_of(id)
	var d: Dictionary = installed[id]
	var folder:=folder_of(id)
	if not mounted.has(tag) or held[folder][0]!=tag:
		var packs:=[zip_of(id)]
		if two_part(d): packs.append(base_path(d))
		# The first file with a name stays, so the deck goes before its base. After
		# another build it is the last one that stays, and the other way round.
		var again:=held.has(folder)
		if again: let_go(folder)
		held[folder]=[tag,packs.duplicate()]
		if again: packs.reverse()
		for pack in packs:
			if not ProjectSettings.load_resource_pack(pack,again): return ""
		mounted[tag]=true
	if d.get("media_ready", false) and has_media(d) and not media_mounted.has(tag):
		if ProjectSettings.load_resource_pack(media_path(d), false): media_mounted[tag] = true
		else: DirAccess.remove_absolute(media_path(d))
	var saves="user://saves/"+id
	if not DirAccess.dir_exists_absolute(saves): begin_saves("user://saves/"+(str(installed[id].base) if installed[id].has("beta") else id+"__next"),saves)
	DirAccess.make_dir_recursive_absolute(saves)
	native.put_back()
	if d.get("format",1)==2: native.lend("res://"+folder)
	return "res://"+folder+"Ring.tscn"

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
	var game=bring(load(path)) if path!="" else null
	if not game: native.put_back()
	return game
