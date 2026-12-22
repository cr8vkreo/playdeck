extends SceneTree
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
	expect(release.installed=="0.2.0","current version")
	expect(R.normalize("https://github.com/example/playdeck.git")=="example/playdeck","URL normalization")
	for bad in ["other.com/evil","../x","user/repo?bad","hello/-/x","https://github.com.evil/foo/bar","user/repo#token"]:
		expect(R.normalize(bad)=="","rejected "+bad)
	expect(R.newer("0.10.0","0.2.0"),"numeric version order")
	expect(not R.newer("0.2.0-beta","0.1.0"),"non-stable tag")
	release.repo="example/playdeck"
	for platform in R.FILES:
		var f=R.FILES[platform]
		var row={"tag_name":"v0.3.0","assets":[{"name":f,"browser_download_url":"https://wrong.invalid"}]}
		release.asset=""
		release.inspect_release(row,platform)
		expect(release.asset=="https://github.com/example/playdeck/releases/download/v0.3.0/"+f,platform+" platform-specific URL")
	for row in [{"tag_name":"v0.2.0"},{"tag_name":"v0.1.0"},{"tag_name":"v0.4.0","prerelease":true},{"tag_name":"v9.0.0","draft":true},{"tag_name":"v0.4.0/../x"}]:
		row.assets=[{"name":R.FILES[OS.get_name()]}]
		release.done(0,200,[],JSON.stringify(row).to_utf8_buffer())
		expect(release.asset=="","old, unsafe or unpublished release filtered")
	release.done(0,404,[],PackedByteArray())
	expect("Private" in release.info and release.asset=="","private fallback")
	release.done(0,200,[],JSON.stringify({"tag_name":"v0.3.0","assets":[{"name":R.FILES[OS.get_name()]}]}).to_utf8_buffer())
	app.change(3)
	await process_frame
	await process_frame
	expect(app.repo_edit.text=="example/playdeck","launcher updates UI")
	if DisplayServer.get_name()!="headless":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_jpg("/tmp/playdata/launcher-v2.jpg",0.95)
	print("Release failures ",failures)
	quit(failures)
