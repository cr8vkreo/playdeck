extends SceneTree
# Online updater basics without network access. tests/online.sh covers the
# full download and install path against a local feed.
const R=preload("res://releases.gd")
var failures=0
func expect(ok:bool,story):
	if not ok:
		push_error(story)
		failures+=1
	else: print("PASS ",story)
func _initialize(): call_deferred("run")
func run():
	var app=load("res://Library.tscn").instantiate()
	root.add_child(app)
	var release=app.releases
	expect(release.installed==ProjectSettings.get_setting("application/config/version"),"current version")
	expect(R.newer("0.10.0","0.2.0"),"numeric version order")
	expect(not R.newer("0.2.0-beta","0.1.0"),"non-stable version")
	expect(R.RAW.begins_with("https://raw.githubusercontent.com/") and R.DOWNLOADS.begins_with("https://github.com/"),"fixed GitHub addresses")
	expect(release.online==(DisplayServer.get_name()!="headless"),"no network checks in headless tests")
	for bad in ["","x","a.b","eyJ4IjoxfQ==.AAAA"]:
		expect(release.verify_launcher(bad).is_empty(),"unsigned launcher entry rejected")
	expect(not release.read_feed("[]") and not release.read_feed("{\"format\":2,\"games\":[]}"),"malformed feed rejected")
	expect(release.read_feed("{\"format\":1,\"games\":[],\"launcher\":\"\"}") and release.info=="Everything is up to date.","empty feed")
	release.set_auto(false)
	expect(app.wifi.config.get_value("online","auto")==false,"automatic setting saved")
	release.set_auto(true)
	app.change(3)
	await process_frame
	expect(app.focus_target!=null,"online updates page")
	if DisplayServer.get_name()!="headless":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_jpg("/tmp/playdata/launcher-online.jpg",0.95)
	print("Release failures ",failures)
	quit(failures)
