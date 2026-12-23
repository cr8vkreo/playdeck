extends SceneTree
# Online updates against a feed served from this machine.
# Run with tests/online.sh, which builds the feed with a throwaway key.
var failures=0
func expect(ok:bool,story):
	if not ok:
		push_error(story)
		failures+=1
	else: print("PASS ",story)
func _initialize(): call_deferred("run")

func wait(r):
	for i in 600:
		await process_frame
		if not r.busy: return

func run():
	var args=OS.get_cmdline_user_args()
	var url=args[0]
	var pub=args[1]
	var app=load("res://Library.tscn").instantiate()
	root.add_child(app)
	var r=app.releases
	r.online=false
	r.base=url
	r.downloads=url+"releases/"
	var current:String=ProjectSettings.get_setting("application/config/version")
	expect(r.installed==current,"launcher version")
	r.check()
	await wait(r)
	expect(r.offers.is_empty() and "different publisher" in r.info,"feed from another publisher rejected")
	var key=CryptoKey.new()
	expect(key.load(pub,true)==OK,"test key loaded")
	# Bundled games are signed with the real key, so with the test key the
	# library starts empty and both games arrive as new installs.
	app.change(3)
	app.vault.key=key
	app.vault.scan()
	expect(app.vault.installed.is_empty(),"real-key bundles ignored under the test key")
	r.installed="0.2.0"
	r.set_auto(false)
	r.check()
	await wait(r)
	expect(r.shelf.has("ringside") and r.shelf.has("ringside_i") and not r.shelf.has("corner") and r.offers.is_empty(),"new games wait in the store")
	for id in ["ringside","ringside_i"]: app.store.install(app.store.entry(id))
	expect(r.wanted.size()==2 and app.store.getting("ringside") and app.store.waiting("ringside_i"),"the store queues what was asked for")
	expect(r.latest==current,"newer launcher offered for "+r.platform)
	r.set_auto(true)
	for i in 4: await wait(r)
	expect(app.vault.installed.ringside.build==int(JSON.parse_string(FileAccess.get_file_as_string(ProjectSettings.globalize_path("res://").path_join("../games/ringside/game.json"))).build) and app.vault.installed.has("ringside_i"),"games installed from the store")
	expect(r.offers.is_empty(),"nothing left to install")
	var game=app.vault.open_game("ringside")
	expect(game!=null,"downloaded Ringside opens")
	if game:
		root.add_child(game)
		await process_frame
		expect(game.fx.has_clip("jab") and game.fx.has_clip("swing"),"recorded sounds load from the package")
		expect(game.fx.music.stream!=null,"music loads from the package")
		var glove:Mesh=game.a.get_child(0).kit_meshes.glove0
		var mat=glove.surface_get_material(0)
		expect(mat is ShaderMaterial and mat.get_shader_parameter("grain")!=null,"fighter detail texture loads from the package")
		var kit:Dictionary=game.a.get_child(0).kit_meshes
		expect(kit.body.get_surface_count()==2 and kit.head.get_blend_shape_count()==5 and mat.get_shader_parameter("sheet")!=null,"fighter models and sheets load from the package")
		game.free()
	# The launcher fetches its own pack in the background, no button needed.
	await wait(r)
	var kept="user://launcher/"+current
	expect(r.light and r.restart_ready and FileAccess.get_sha256(kept+".pck")==r.launcher.pack.sha256 and FileAccess.get_file_as_string(kept+".sig")==r.launcher.line,"launcher pack stored for the next start")
	r.restart_ready=false
	r.launcher.pack.sha256="0".repeat(64)
	r.download_launcher()
	await wait(r)
	expect("did not match" in r.info and not r.restart_ready,"altered launcher pack discarded")
	# A pack for a newer program is left alone and the whole program offered.
	r.launcher.pack.base=99
	expect(not r.usable(r.launcher),"pack for a newer program is not used")
	r.launcher.pack.engine="4.6"
	r.launcher.pack.base=1
	expect(not r.usable(r.launcher),"pack for another engine is not used")
	r.set_auto(false)
	r.check()
	await wait(r)
	r.light=false
	r.download_launcher()
	await wait(r)
	expect(not "did not match" in r.info,"launcher download matches its signature")
	r.latest=""
	r.restart_ready=false
	r.check()
	await wait(r)
	r.light=false
	r.launcher.files[r.platform].sha256="0".repeat(64)
	r.download_launcher()
	await wait(r)
	expect("did not match" in r.info,"altered launcher download discarded")
	r.check()
	await wait(r)
	expect(r.offers.is_empty() and "Launcher "+current in r.info,"up to date after install")
	var ok=r.read_feed(JSON.stringify({"format":1,"games":["eyJ4IjoxfQ==.AAAA"],"launcher":""}))
	expect(not ok,"forged game entry rejected")
	print("Online failures ",failures)
	quit(failures)
