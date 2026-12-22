extends Node
# Online updates from the public Playdeck update repository.
#
# The repository holds feed.json, the signed game packages under decks/ and
# launcher builds as release assets. Nothing in it is trusted on its own:
# every game header and the launcher entry are signed with the publisher key
# in catalog.pub, game packages are checked again by the vault, and launcher
# downloads must match the signed size and SHA-256. Download addresses are
# built here from the fixed repository name, never read from the feed.
signal changed
const REPO="cr8vkreo/playdeck-updates"
const RAW="https://raw.githubusercontent.com/"+REPO+"/main/"
const DOWNLOADS="https://github.com/"+REPO+"/releases/download/"
const FILES={"Android":"Playdeck-Android.apk","Linux":"Playdeck-Linux.x86_64","Windows":"Playdeck-Windows.zip","macOS":"Playdeck-macOS.zip"}
const EVERY:=30*60*1000
const FEED_LIMIT:=262144
const APP_LIMIT:=256*1024*1024
var installed:String=ProjectSettings.get_setting("application/config/version")
var info:="Updates are checked automatically when this device is online."
var latest:=""
var launcher:={}
var offers:={}
var busy:=false
var stage:=""
var current:=""
var restart_ready:=false
var auto:=true
var next_check:=0
var client:=HTTPRequest.new()
var vault
var settings:ConfigFile
var platform:=OS.get_name()
var online:=DisplayServer.get_name()!="headless"
# Overridden only by the tests, which serve a feed from this machine.
var base:=RAW
var downloads:=DOWNLOADS

static func newer(a:String,b:String)->bool:
	var rule=RegEx.new()
	rule.compile("^[0-9]{1,8}[.][0-9]{1,8}[.][0-9]{1,8}$")
	if not rule.search(a) or not rule.search(b): return false
	for i in 3:
		var x=int(a.get_slice(".",i))
		var y=int(b.get_slice(".",i))
		if x!=y: return x>y
	return false

func setup(cfg:ConfigFile,v):
	settings=cfg
	vault=v
	auto=settings.get_value("online","auto",true)
	client.timeout=30
	client.max_redirects=4
	add_child(client)
	client.request_completed.connect(done)
	DirAccess.make_dir_recursive_absolute("user://download")
	next_check=Time.get_ticks_msec()+3000

func set_auto(value:bool):
	auto=value
	settings.set_value("online","auto",auto)
	settings.save("user://wifi.cfg")
	if auto: install_next()
	changed.emit()

func _process(_dt):
	if not online or busy or get_parent().playing: return
	if Time.get_ticks_msec()>=next_check: check()

func check():
	if busy: return
	next_check=Time.get_ticks_msec()+EVERY
	fetch("feed",base+"feed.json",FEED_LIMIT)
	info="Checking for updates…"
	changed.emit()

func fetch(kind:String,url:String,limit:int,file:=""):
	stage=kind
	busy=true
	client.body_size_limit=limit
	client.download_file=file
	if client.request(url,["User-Agent: Playdeck/"+installed])!=OK:
		busy=false
		stage=""
		info="No connection. Playdeck will try again later."

func done(result:int,status:int,_headers,body:PackedByteArray):
	busy=false
	var kind=stage
	stage=""
	if kind=="feed" and status==404:
		info="No updates have been published yet."
		changed.emit()
		return
	if result!=HTTPRequest.RESULT_SUCCESS or status!=200:
		info="No connection. Playdeck will try again later." if kind=="feed" else "Download interrupted. It will retry on the next check."
		changed.emit()
		return
	match kind:
		"feed":
			read_feed(body.get_string_from_utf8())
			install_next()
		"game": got_game(body)
		"launcher": got_launcher()
	changed.emit()

# Returns false if the feed is malformed or not signed by this publisher.
func read_feed(text:String)->bool:
	var feed=JSON.parse_string(text)
	if not feed is Dictionary or feed.get("format")!=1 or not feed.get("games") is Array:
		info="The update feed could not be read."
		return false
	var found={}
	for line in feed.games:
		var d=vault.metadata(line) if line is String else {}
		if d.is_empty():
			info="The update feed has a different publisher. Nothing was installed."
			return false
		if vault.newer(d): found[d.id]=d
	offers=found
	latest=""
	launcher={}
	var entry=verify_launcher(str(feed.get("launcher","")))
	if not entry.is_empty() and newer(entry.version,installed) and entry.files.has(platform):
		launcher=entry
		latest=entry.version
	var parts=[]
	if offers.size(): parts.append(str(offers.size())+(" game update" if offers.size()==1 else " game updates"))
	if latest!="": parts.append("Playdeck "+latest)
	info="Everything is up to date." if parts.is_empty() else "Available:   "+"   •   ".join(parts)
	return true

func verify_launcher(line:String)->Dictionary:
	if line=="" or line.length()>8192 or line.count(".")!=1: return {}
	var data=Marshalls.base64_to_raw(line.get_slice(".",0))
	var signature=Marshalls.base64_to_raw(line.get_slice(".",1))
	if not vault.crypto.verify(HashingContext.HASH_SHA256,vault.sha(data),signature,vault.key): return {}
	var d=JSON.parse_string(data.get_string_from_utf8())
	if not d is Dictionary or d.get("format")!=2 or d.get("kind")!="launcher": return {}
	if not d.get("files") is Dictionary or not newer(str(d.get("version","")),"0.0.0"): return {}
	for name in d.files:
		var f=d.files[name]
		if not f is Dictionary or not FILES.has(name) or str(f.get("sha256","")).length()!=64 or int(f.get("size",0))<=0 or int(f.size)>APP_LIMIT: return {}
	return d

func install_next():
	if busy or not auto or get_parent().playing: return
	for id in offers:
		get_game(id)
		return

func get_game(id:String):
	if busy or not offers.has(id): return
	var d=offers[id]
	current=id
	fetch("game",base+"decks/"+id+"-"+str(d.build)+".deck",vault.LIMIT)
	info="Downloading "+d.title+" "+d.version+"…"
	changed.emit()

func got_game(body:PackedByteArray):
	var d=offers.get(current,{})
	if d.is_empty(): return
	if vault.install(body,d.header):
		offers.erase(current)
		get_parent().wifi.pending.erase(current)
		info=d.title+" "+d.version+" is installed and ready to play."
		install_next()
	else: info=vault.error

func download_launcher():
	if busy or launcher.is_empty(): return
	var name=FILES[platform]
	fetch("launcher",downloads+"v"+launcher.version+"/"+name,int(launcher.files[platform].size)+1,"user://download/"+name)
	info="Downloading Playdeck "+launcher.version+"…"
	changed.emit()

func got_launcher():
	var name=FILES[platform]
	var path="user://download/"+name
	var expected=launcher.files[platform]
	var f=FileAccess.open(path,FileAccess.READ)
	var ok=f and f.get_length()==int(expected.size)
	if f: f.close()
	if not ok or FileAccess.get_sha256(path)!=expected.sha256:
		DirAccess.remove_absolute(path)
		info="The Playdeck download did not match its signature and was discarded."
		return
	match platform:
		"Android":
			if OS.shell_open(ProjectSettings.globalize_path(path))!=OK: browse()
			info="Tap Install on the Android screen. Your games and saves stay."
		"Linux":
			if replace_linux(path):
				restart_ready=true
				info="Playdeck "+launcher.version+" is installed. Restart to use it."
			else: info="Could not replace the Playdeck file. Download it from the update page instead."
		_:
			browse()
			info="Install the downloaded Playdeck over this one."

# The Linux build is one executable with the game data embedded. Renaming
# the new file over the running one is safe on Linux; the old copy is kept.
func replace_linux(path:String)->bool:
	if not OS.has_feature("template"): return false
	var exe=OS.get_executable_path()
	var fresh=exe+".new"
	if DirAccess.copy_absolute(ProjectSettings.globalize_path(path),fresh)!=OK: return false
	OS.execute("chmod",["+x",fresh])
	DirAccess.remove_absolute(exe+".old")
	DirAccess.copy_absolute(exe,exe+".old")
	return DirAccess.rename_absolute(fresh,exe)==OK

func restart():
	OS.create_process(OS.get_executable_path(),[])
	get_tree().quit()

func browse():
	var target="https://github.com/"+REPO+"/releases/latest"
	if not launcher.is_empty(): target=DOWNLOADS+"v"+launcher.version+"/"+FILES[platform]
	OS.shell_open(target)
