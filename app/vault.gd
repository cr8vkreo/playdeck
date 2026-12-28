extends RefCounted
const LIMIT=32*1024*1024+8192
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
	d.build=int(d.build)
	d.size=int(d.size)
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

func register(path:String):
	var d=parse(read(path))
	if not d.is_empty() and newer(d):
		d.path=path
		installed[d.id]=d

func newer(d:Dictionary):
	return d.id not in RETIRED and (not installed.has(d.id) or installed[d.id].build<d.build)

func install(bytes:PackedByteArray,expected:="")->bool:
	var d=parse(bytes)
	if d.is_empty() or (expected!="" and d.header!=expected):
		error="Update rejected. Check the file or retry the transfer."
		return false
	if not newer(d):
		error=d.title+(" is no longer part of CR8V Station." if d.id in RETIRED else " is already at this version or newer.")
		return false
	var file=ROOT+d.id+"-"+str(d.build)+".deck"
	var tmp=file+".part"
	var f=FileAccess.open(tmp,FileAccess.WRITE)
	error="Could not save the update. Check free storage."
	if not f or not f.store_buffer(bytes): return false
	f.close()
	if parse(read(tmp)).is_empty() or DirAccess.rename_absolute(tmp,file)!=OK: return false
	d.path=file
	installed[d.id]=d
	error=""
	return true

func rollback(id:String):
	if installed.has(id) and installed[id].path.begins_with(ROOT):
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
	if mounted.has(tag_of(id)): return true
	var d=installed[id]
	var bytes=read(d.path)
	var info=parse(bytes)
	if info.is_empty() or info.header!=d.header: return false
	var f=FileAccess.open(zip_of(id),FileAccess.WRITE)
	if not f or not f.store_buffer(bytes.slice(bytes.find(10)+1)): return false
	f.close()
	return true

# The path of the game's scene, or nothing.
func mount(id:String)->String:
	error="Unable to open this build. Restore the previous version under Updates."
	var tag=tag_of(id)
	if not mounted.has(tag):
		if not ProjectSettings.load_resource_pack(zip_of(id),false): return ""
		mounted[tag]=true
	var saves="user://saves/"+id
	if not DirAccess.dir_exists_absolute(saves): begin_saves("user://saves/"+(str(installed[id].base) if installed[id].has("beta") else id+"__next"),saves)
	DirAccess.make_dir_recursive_absolute(saves)
	return "res://games/"+tag+"/Ring.tscn"

# A beta starts with a copy of the real game's progress and never writes to it.
# A game that has left beta starts with a copy of what was reached in the beta.
func begin_saves(from:String,to:String):
	DirAccess.make_dir_recursive_absolute(to)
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
