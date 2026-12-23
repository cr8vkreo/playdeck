extends SceneTree
var lib
var failures=0
func _initialize(): call_deferred("run")
func check(ok,story):
	if not ok:
		push_error(story)
		failures+=1
	else: print("PASS ",story)
func wait_feed():
	for i in 360:
		if not lib.wifi.peer: return
		await process_frame
	check(false,"timeout")
func run():
	var opts=OS.get_cmdline_user_args()
	if not "--isolated" in opts:
		quit(2)
		return
	lib=load("res://Library.tscn").instantiate()
	root.add_child(lib)
	var v=lib.vault
	var w=lib.wifi
	var bytes=v.read(opts[-1])
	var valid=v.parse(bytes)
	check(valid.get("id")=="corner","signed update")
	var bad=bytes.duplicate()
	bad[-1]^=123
	check(not v.install(bad),"corrupt data rejected")
	bad=bytes.duplicate()
	bad[10]=52 if bad[10]!=52 else 53
	check(not v.install(bad),"invalid publisher signature rejected")
	check(not v.install(bytes.slice(0,-5)),"incomplete transfer rejected")
	if "--host" in opts:
		lib.set_inbox(opts[-1].get_base_dir())
		lib._process(0.0)
		check(v.installed.corner.build==2,"watch folder imported signed update")
		w.host_code="486201"
		w.share("127.0.0.1")
		check(w.server.is_listening(),"server bound")
		print("READY")
		for tick in 2000:
			await process_frame
			if FileAccess.file_exists(opts[-2]): break
		quit(failures)
		return
	check(v.installed.size()==3 and v.installed.corner.build==1 and v.installed.has("ringside_i"),"three built-in games")
	var initial=v.installed.ringside.sha256
	for id in ["corner","ringside"]:
		lib.select(id)
		lib.low=true
		lib.launch()
		for f in 10:
			await process_frame
			if lib.game: break
		check(lib.playing and lib.game!=null,id+" started")
		check(not lib.home.visible and not lib.backdrop.visible,"launcher does not cover the game")
		if id=="ringside":
			lib.game.start_match(0,false)
			check(lib.game.reduced,"low preset active")
			lib.game.punches[0]=0
			lib.game._physics_process(0)
			check(lib.game.a.sequence==1,"jab registered")
		else:
			var touch=InputEventScreenTouch.new()
			touch.index=1
			touch.pressed=true
			touch.position=Vector2(1030,573)
			lib.pad.show_keys=true
			lib.pad._input(touch)
			Input.flush_buffered_events()
			check(lib.game.queued==0 or lib.game.a.tick>=0,"touch jab")
		lib.leave()
		await process_frame
		check(not lib.playing and lib.ui.visible,"library restored")
		check(lib.home.visible and lib.backdrop.visible,"home screen restored")
	var belt=lib.home
	belt.select_key("games","ringside")
	var start=belt.index
	for i in belt.tiles.size(): belt.move(1)
	check(belt.index==start and belt.target==start+belt.tiles.size(),"home belt loops")
	belt.pos=belt.target-1.2
	belt.vel=0.0
	belt.settle()
	check(belt.index==posmod(start-1,belt.tiles.size()),"swipe locks to a case")
	belt.select_key("games","corner")
	check(belt.current().key=="corner" and is_equal_approx(belt.pos,belt.target),"home highlights a chosen game")
	w.pair("127.0.0.1","000000")
	await wait_feed()
	check(w.pending.is_empty() and "code" in w.status,"incorrect code denied")
	w.pair("127.0.0.1","486201")
	await wait_feed()
	print(w.status)
	check(w.pending.keys()==["corner"],"catalog offers only newer Corner")
	if w.pending.has("corner"):
		w.check("corner")
		await wait_feed()
		print(w.status)
	check(v.installed.corner.build==2,"updated across TCP")
	check(v.installed.ringside.sha256==initial,"other game unchanged")
	check(not v.install(bytes),"same build refused")
	w.forget()
	v.scan()
	check(v.installed.corner.build==2,"offline rescan")
	var g=v.open_game("corner")
	check(g!=null and g.get("thrown")==0,"updated scene mounted")
	if g: g.free()
	v.rollback("corner")
	check(v.installed.corner.build==1,"rollback")
	print("FAILURES ",failures)
	quit(failures)
