extends RefCounted
const LIMIT=32*1024*1024+8192
const ROOT="user://modules/"
var key:=CryptoKey.new()
var crypto:=Crypto.new()
var installed:={}
var mounted:={}
var error:=""
func _init():
	key.load_from_string(FileAccess.get_file_as_string("res://catalog.pub"),true)
	DirAccess.make_dir_recursive_absolute(ROOT)
	scan()

func scan():
	installed.clear()
	for path in ["res://ringside.deck","res://corner.deck","res://ringside_i.deck"]:
		if FileAccess.file_exists(path): register(path)
	for file in DirAccess.get_files_at(ROOT):
		if file.ends_with(".deck"): register(ROOT+file)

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
	return d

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
	return not installed.has(d.id) or installed[d.id].build<d.build

func install(bytes:PackedByteArray,expected:="")->bool:
	var d=parse(bytes)
	if d.is_empty() or (expected!="" and d.header!=expected):
		error="Update rejected. Check the file or retry the transfer."
		return false
	if not newer(d):
		error=d.title+" is already at this version or newer."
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

func open_game(id:String):
	var d=installed[id]
	var tag=id+"/"+str(d.build)
	var folder="res://games/"+tag+"/"
	var zip="user://"+id+"-"+str(d.build)+".zip"
	error="Unable to open this build. Restore the previous version under Updates."
	if not mounted.has(tag):
		var bytes=read(d.path)
		var info=parse(bytes)
		if info.is_empty() or info.header!=d.header: return null
		var f=FileAccess.open(zip,FileAccess.WRITE)
		if not f or not f.store_buffer(bytes.slice(bytes.find(10)+1)): return null
		f.close()
		if not ProjectSettings.load_resource_pack(zip,false): return null
		mounted[tag]=true
	DirAccess.make_dir_recursive_absolute("user://saves/"+id)
	var scene=load(folder+"Ring.tscn")
	if not scene: return null
	var game=scene.instantiate()
	if not game or not game.get_script():
		if game: game.free()
		return null
	error=""
	return game
