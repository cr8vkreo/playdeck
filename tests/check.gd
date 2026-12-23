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
	check(belt.tiles.all(func(x): return x.cat=="games"),"only games in cases")
	belt.row=0
	belt.handle(act("ui_up"))
	check(belt.row==-1,"up reaches the menu bar")
	for i in 4: belt.handle(act("ui_right"))
	belt.handle(act("ui_accept"))
	check(belt.menu.size()>=2 and belt.menu_cat=="settings","settings open from the menu bar")
	belt.close_menu()
	for i in 4: belt.move(-1)
	belt.activate()
	check(lib.tab==4,"netplay opens from the menu bar")
	lib.change(0)
	belt.row=0
	var all_tiles=belt.tiles.duplicate()
	belt.set_tiles(all_tiles.slice(0,2))
	for i in 5: belt.move(1)
	check(belt.target==belt.index and belt.index==1,"two games stop at the end")
	belt.set_tiles(all_tiles)
	belt.select_key("games","ringside")
	invites()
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

func act(name):
	var e=InputEventAction.new()
	e.action=name
	e.pressed=true
	return e

# Short codes, and two friends lists talking without a network.
func invites():
	var Link=load("res://duel_link.gd")
	var code=Link.generate()
	check(code.length()==6 and Link.valid(code) and Link.valid(Link.generate(12)) and not Link.valid("ABCDE"),"six character codes")
	check(Link.stretch(code)==Link.stretch(code) and Link.stretch(code)!=Link.stretch("AAAAAA"),"code stretching")
	var F=load("res://friends.gd")
	var a=F.new()
	var id="0123456789abcdef0123456789abcdef"
	a.settings=ConfigFile.new()
	a.peers={id:{ip="192.168.1.9",name="Marcus"}}
	var got=[]
	a.fight_asked.connect(func(v): got.append(["asked",v]))
	a.fight_agreed.connect(func(v,c): got.append(["agreed",c]))
	a.fight_ended.connect(func(r): got.append(["ended",r]))
	var msg={type="fight",id=id,name="Marcus",ticket="00000000000000aa",game="ringside",build="a".repeat(64),code="ABCDEFGHJKLM"}
	a.receive("192.168.1.8",msg,1000)
	check(got.is_empty(),"invite from a stranger address ignored")
	a.receive("192.168.1.9",msg,1000)
	a.receive("192.168.1.9",msg,2000)
	check(got.size()==1 and got[0][0]=="asked","invite asked once")
	a.answer_fight(false)
	check(a.invited.is_empty() and got.size()==1,"invite declined")
	a.receive("192.168.1.9",msg.merged({ticket="00000000000000bb",code="short"},true),1000)
	check(a.invited.is_empty(),"broken invite ignored")
	a.fight={id=id,ip="192.168.1.9",name="Marcus",ticket="00000000000000cc",until=9000,next=0}
	a.receive("192.168.1.9",{type="fight_yes",id=id,name="Marcus",ticket="00000000000000dd"},1000)
	check(not a.fight.is_empty(),"old reply ignored")
	a.receive("192.168.1.9",{type="fight_yes",id=id,name="Marcus",ticket="00000000000000cc"},1000)
	check(got[-1]==["agreed",true] and a.fight.is_empty(),"invite accepted")
	a.free()
