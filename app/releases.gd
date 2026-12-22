extends Node
# Only HTTPS GitHub metadata is read. Only the user can launch a browser.
signal changed
const FILES={"Android":"Playdeck-Android.apk","Windows":"Playdeck-Windows.zip","macOS":"Playdeck-macOS.zip","Linux":"Playdeck-Ubuntu.tar.gz"}
var installed:String=ProjectSettings.get_setting("application/config/version")
var repo:=""
var info:="Enter the GitHub repository where Playdeck releases are published."
var latest:=""
var asset:=""
var busy:=false
var client=HTTPRequest.new()
var settings:ConfigFile

static func normalize(value:String)->String:
	var s=value.strip_edges().trim_prefix("https://github.com/").trim_suffix("/").trim_suffix(".git")
	var rule=RegEx.new()
	rule.compile("^[A-Za-z0-9][A-Za-z0-9-]{0,38}/[A-Za-z0-9_-][A-Za-z0-9_.-]{0,99}$")
	return s if rule.search(s) else ""

static func newer(a:String,b:String)->bool:
	var rule=RegEx.new()
	rule.compile("^[0-9]{1,8}[.][0-9]{1,8}[.][0-9]{1,8}$")
	if not rule.search(a) or not rule.search(b): return false
	for i in 3:
		var x=int(a.get_slice(".",i))
		var y=int(b.get_slice(".",i))
		if x!=y: return x>y
	return false

func setup(cfg:ConfigFile):
	settings=cfg
	client.timeout=12
	client.max_redirects=0
	client.body_size_limit=1048576
	add_child(client)
	client.request_completed.connect(done)
	repo=normalize(settings.get_value("launcher","github",""))
	if repo!="": check(repo)

func clear():
	client.cancel_request()
	busy=false
	repo=""
	latest=""
	asset=""
	settings.set_value("launcher","github","")
	settings.save("user://wifi.cfg")
	info="Automatic launcher checks are off. Installed games are unchanged."
	changed.emit()

func check(text:String):
	if busy: return
	var chosen=normalize(text)
	if chosen=="":
		info="Use owner/repository or its GitHub URL. No access token is needed."
		changed.emit()
		return
	repo=chosen
	settings.set_value("launcher","github",repo)
	settings.save("user://wifi.cfg")
	latest=""
	asset=""
	info="Checking GitHub for stable releases…"
	busy=true
	var err=client.request("https://api.github.com/repos/"+repo+"/releases/latest",["Accept: application/vnd.github+json","User-Agent: Playdeck/"+installed])
	if err!=OK:
		info="Unable to check GitHub. Try again when online."
		busy=false
	changed.emit()

func done(result:int,status:int,_headers,body:PackedByteArray):
	busy=false
	latest=""
	asset=""
	if status==404:
		info="Private repository or no published release. Open Releases and sign in to GitHub."
	elif result!=HTTPRequest.RESULT_SUCCESS or status!=200:
		info="GitHub check failed. Try again later or open Releases in your browser."
	else:
		info=inspect_release(JSON.parse_string(body.get_string_from_utf8()),OS.get_name())
	changed.emit()

func inspect_release(data,platform:String)->String:
	if not data is Dictionary or data.get("draft",false) or data.get("prerelease",false):
		return "No stable Playdeck release found."
	var tag=str(data.get("tag_name",""))
	var ver=tag.trim_prefix("v")
	if not newer(ver,installed) and not newer(installed,ver) and ver!=installed:
		return "Expected a stable release tag like v0.2.0."
	var filename=FILES.get(platform,"")
	var assets=data.get("assets")
	if assets is Array:
		for item in assets:
			if item is Dictionary and item.get("name","")==filename and filename!="":
				if not newer(ver,installed): return "Playdeck is up to date on this device."
				latest=ver
				asset="https://github.com/"+repo+"/releases/download/"+tag+"/"+filename
				return "Playdeck "+ver+" is ready. Confirm the upgrade on your device."
	return "Release "+ver+" has no Playdeck download for this platform."

func browse(download:bool):
	if repo=="": return
	var target="https://github.com/"+repo+"/releases"
	if download and asset!="": target=asset
	if OS.shell_open(target)!=OK:
		info="Could not open the browser. Visit github.com/"+repo+"/releases"
		changed.emit()
