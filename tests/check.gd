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
	check(valid.get("id")=="sample","signed update")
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
		check(v.installed.sample.build==2,"watch folder imported signed update")
		w.host_code="486201"
		w.share("127.0.0.1")
		check(w.server.is_listening(),"server bound")
		print("READY")
		for tick in 2000:
			await process_frame
			if FileAccess.file_exists(opts[-2]): break
		quit(failures)
		return
	check(v.installed.size()==2 and v.installed.sample.build==1,"the built-in game and the older sample")
	check(not v.installed.has("corner") and not v.newer({id="corner",build=99}) and not v.newer({id="ringside_i",build=99}),"withdrawn games stay away")
	var initial=v.installed.ringside.sha256
	for id in ["sample","ringside"]:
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
			lib.game.launcher.trophies.call(["first_win","knockout","made_up",7])
			lib.game.launcher.trophies.call(["first_win","knockout"])
			check(lib.trophies.won.ringside.keys()==["first_win","knockout"] and lib.cheer.waiting.size()==2,"trophies the game hands out are kept, once, and only real ones")
			var kept=lib.Trophies.new()
			kept.setup(v)
			check(kept.won.ringside.size()==2 and kept.points(kept.told())==20,"they are still there next time")
		else:
			var touch=InputEventScreenTouch.new()
			touch.index=1
			touch.pressed=true
			touch.position=Vector2(1030,573)
			lib.pad.show_keys=true
			lib.pad._input(touch)
			Input.flush_buffered_events()
			await process_frame
			check(lib.game.thrown==1,"touch jab")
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
	for i in belt.BAR.size()-2: belt.handle(act("ui_right"))
	belt.handle(act("ui_accept"))
	check(belt.menu.size()>=2 and belt.menu_cat=="settings","settings open from the menu bar")
	belt.close_menu()
	belt.move(1)
	belt.activate()
	check(belt.menu_cat=="exit" and belt.menu[0][0]=="quit","exit is one step further")
	belt.close_menu()
	for i in belt.BAR.size(): belt.move(-1)
	belt.activate()
	check(lib.tab==13,"the store is first in the menu bar")
	lib.change(0)
	belt.row=-1
	belt.move(1)
	belt.activate()
	check(lib.tab==6,"the party opens from the menu bar")
	lib.change(0)
	belt.row=0
	var all_tiles=belt.tiles.duplicate()
	belt.set_tiles(all_tiles.slice(0,2))
	for i in 5: belt.move(1)
	check(belt.target==belt.index and belt.index==1,"two games stop at the end")
	# A third one, as somebody with more than the built-in game has it.
	var third=all_tiles[0].duplicate()
	third.key="another"
	await pad_presses()
	invites()
	belt.set_tiles(all_tiles+[third])
	belt.select_key("games","ringside")
	var start=belt.index
	for i in belt.tiles.size(): belt.move(1)
	check(belt.index==start and belt.target==start+belt.tiles.size(),"home belt loops")
	belt.pos=belt.target-1.2
	belt.vel=0.0
	belt.settle()
	check(belt.index==posmod(start-1,belt.tiles.size()),"swipe locks to a case")
	belt.select_key("games","sample")
	check(belt.current().key=="sample" and is_equal_approx(belt.pos,belt.target),"home highlights a chosen game")
	w.pair("127.0.0.1","000000")
	await wait_feed()
	check(w.pending.is_empty() and "code" in w.status,"incorrect code denied")
	w.pair("127.0.0.1","486201")
	await wait_feed()
	print(w.status)
	check(w.pending.keys()==["sample"],"catalog offers only the newer sample")
	if w.pending.has("sample"):
		w.check("sample")
		await wait_feed()
		print(w.status)
	check(v.installed.sample.build==2,"updated across TCP")
	check(v.installed.ringside.sha256==initial,"other game unchanged")
	check(not v.install(bytes),"same build refused")
	w.forget()
	v.scan()
	check(v.installed.sample.build==2,"offline rescan")
	var g=v.open_game("sample")
	check(g!=null and g.get("thrown")==0,"updated scene mounted")
	if g:
		root.add_child(g)
		check(g.saved==1,"progress survives the update")
		g.free()
	v.rollback("sample")
	check(v.installed.sample.build==1,"rollback")
	await prizes()
	await avatar()
	await strangers()
	await accounts()
	waiting_update()
	await parties()
	await clip_checks()
	saves()
	print("FAILURES ",failures)
	quit(failures)

func keep_pressing(key):
	var e=InputEventKey.new()
	e.keycode=key
	e.pressed=true
	Input.parse_input_event(e)
	Input.flush_buffered_events()
	await process_frame

# Clips: the helper makes, reads and copies files here, and a long press on
# Share is told apart from a short one.
func clip_checks():
	var C=lib.clips
	lib.change(0)
	lib.home_activate("clips","page")
	check(lib.tab==7,"the home bar opens the clips page")
	C.set_option("seconds",30)
	C.change_length(1)
	check(C.seconds==45 and lib.wifi.config.get_value("clips","seconds")==45,"clip length changes and is remembered")
	C.set_option("seconds",30)
	check(C.can() and C.helper()!="","the recorder can be set up")
	var dir=C.folder()
	DirAccess.make_dir_recursive_absolute(dir)
	# A second of moving grey, wrapped by the recorder's own code.
	C.size=Vector2i(320,200)
	var film=C.head()
	for i in 30:
		var px=PackedByteArray()
		px.resize(320*300)
		px.fill(40+i*5)
		film.append_array(C.cluster(1,i*33,px.size())+px)
		var hush=PackedByteArray()
		hush.resize(int(AudioServer.get_mix_rate()/30)*8)
		film.append_array(C.cluster(2,i*33,hush.size())+hush)
	var raw=FileAccess.open("user://test.mkv",FileAccess.WRITE)
	raw.store_buffer(film)
	raw.close()
	var path=dir.path_join("Test -i 2026-12-01 10-00-00.mp4")
	check(C.run(["-i",C.named("user://test.mkv"),"-c:v","libopenh264","-c:a","aac","-movflags","+faststart","-f","mp4",C.named(path)])==0,"a clip is made")
	DirAccess.remove_absolute("user://test.mkv")
	check(path in C.list() and absf(C.duration(path)-1.0)<0.15 and C.shape(path)==Vector2i(320,200),"it is listed with its length and shape")
	check(C.thumb(path) and FileAccess.file_exists(C.thumb_path(path)),"it gets a picture")
	check(C.run(["-i","http://127.0.0.1/x.mp4","-f","null","-"])!=0,"the helper cannot use the network")
	var to=OS.get_user_data_dir().path_join("copied")
	check(C.copy(path,to) and FileAccess.get_sha256(to+".mp4")==FileAccess.get_sha256(path) and not FileAccess.file_exists(to+".part"),"a copy is complete and checked")
	DirAccess.remove_absolute(to+".mp4")
	check(not C.copy(ProjectSettings.globalize_path("user://wifi.cfg"),to) and not FileAccess.file_exists(to+".mp4"),"only clips can be copied out")
	C.remove(ProjectSettings.globalize_path("user://wifi.cfg"))
	check(FileAccess.file_exists("user://wifi.cfg"),"only clips can be deleted")
	lib.refresh()
	lib.delete_clip(path)
	check(path in C.list(),"deleting asks first")
	lib.delete_clip(path)
	check(not path in C.list(),"and then deletes")
	# Share, held and tapped, while clips are running.
	var was=lib.ears.clipping
	var held=[0]
	lib.ears.clipping=func(): return true
	lib.ears.long_press.disconnect(lib.clip_now)
	lib.ears.long_press.connect(func(): held[0]+=1)
	var e=InputEventJoypadButton.new()
	e.button_index=JOY_BUTTON_BACK
	e.pressed=true
	Input.parse_input_event(e)
	Input.flush_buffered_events()
	var t=Time.get_ticks_msec()
	while Time.get_ticks_msec()-t<650: await process_frame
	check(held[0]==1,"holding Share saves a clip once")
	await tap(JOY_BUTTON_BACK)
	await tap(JOY_BUTTON_BACK)
	check(held[0]==1,"tapping it does not")
	lib.ears.clipping=was
	lib.change(0)

# Our own trophies and those of friends, who may send anything.
func prizes():
	var T=lib.Trophies
	check(T.clean("x")=={} and T.clean({"a b":["x"],"ringside":["first_win","first_win",3,"../x","city"],"old":7})=={"ringside":["first_win","city"]},"what friends say they won is checked")
	check(T.read("nonsense")==[] and T.read('[{"id":"a","tier":"bronze"},{"id":"b","tier":"wood"},4]').size()==1,"a broken list of trophies does no harm")
	for l in range(1,40): check(T.level(T.needed(l))==l and T.level(T.needed(l+1)-1)==l,"level %d"%l) if T.level(T.needed(l))!=l or T.level(T.needed(l+1)-1)!=l else null
	var id="%032x"%91
	lib.friends.peers[id]={name="Tay",peer="cr8v-%032x"%92,key="%064x"%1,trophies={"ringside":["city"],"unknown_game":["x"]}}
	for who in ["",id]:
		lib.open_trophies(who)
		await process_frame
		check(lib.tab==10 and lib.focus_target!=null,"trophies page of "+("us" if who=="" else "a friend"))
	check(lib.trophies.points(lib.friends.trophies_of(id))==60 and "Level 2" in lib.trophy_line(id),"theirs are counted")
	check(lib.guide_rows("friend:"+id).any(func(r): return r.title=="Trophies"),"a friend's menu leads there")
	# A game that is only out as a beta hands them out too, a copy to edit does not.
	var v=lib.vault
	var had=lib.trophies.won.duplicate(true)
	var was=v.installed.duplicate()
	v.installed["demo__next"]={"id":"demo__next","base":"demo","beta":true,"title":"Demo · Next","version":"0.1","build":1}
	lib.trophies.lists["demo__next/1"]=T.read('[{"id":"one","name":"One","tier":"gold"}]')
	check(lib.trophies.take("demo__next",["one"]).size()==1 and lib.trophies.has("demo","one") and lib.trophies.games().has("demo"),"a beta's trophies are kept for the game itself")
	v.installed.erase("demo__next")
	check(lib.trophies.list_of("demo").size()==1 and lib.trophies.points({"demo":["one"]})==60,"and still count when it is gone")
	v.installed["demo__mine"]={"id":"demo__mine","base":"demo","beta":true,"local":true,"title":"Demo","version":"0.1","build":1}
	lib.trophies.lists["demo__mine/1"]=T.read('[{"id":"two","tier":"crown"}]')
	check(lib.trophies.take("demo__mine",["two"]).is_empty(),"a copy to edit hands out nothing")
	v.installed=was
	lib.trophies.won=had
	lib.trophies.known.erase("demo")
	lib.friends.peers.erase(id)
	lib.refresh()
	check(lib.trophy_who=="","a friend who is gone leaves our own page")
	lib.change(0)

# Looking for strangers is for inside a game, and a relay hides who is where.
func strangers():
	var words = func ():
		return lib.ui.get_children().filter(func (n): return "text" in n).map(func (n): return n.text)
	lib.change(6)
	await process_frame
	check(not words.call().any(func (w): return "uick play" in w),"the party page has no quick play")
	check(not lib.guide_rows("").any(func (r): return "uick play" in r.get("title","")),"nor has the menu on the picture")
	check(not lib.home_options("games","ringside").any(func (r): return r[0]=="quick"),"nor a case on the home screen")
	check(not lib.settings_buttons().any(func (r): return r[0]=="hide") and not lib.net_state().known,"with no relay the game warns about addresses")
	for one in [lib.friends.wires,lib.quick.wires,lib.duel.link]: check(one.relay==lib.relay,"a connection knows the relay")
	lib.relay.servers=[{urls=["turn:x"],username="u",credential="p"}]
	lib.relay.until=int(Time.get_unix_time_from_system())+900
	check(lib.net_state().known and lib.settings_buttons().any(func (r): return r[0]=="hide"),"with one there is nothing to warn about")
	lib.relay.accept("")
	lib.change(0)

# The account page is there only when there is a place for accounts.
func accounts():
	var a=lib.account
	check(not a.exists() and not lib.settings_buttons().any(func (r): return r[0]=="account") and not lib.guide_rows("").any(func (r): return r.get("title","")=="Account"),"without a service nobody sees accounts")
	a.server={url="http://127.0.0.1:1",key="x"}
	check(lib.settings_buttons().any(func (r): return r[0]=="account") and lib.guide_rows("").any(func (r): return r.get("title","")=="Account"),"with one they do")
	a.choice={device="Mac",at="2026-01-01 10:00",version=2}
	for stage in ["start","new","code","forgot","pass","pick","drop","in"]:
		a.stage=stage
		lib.change(12)
		await process_frame
		check(lib.ui.get_children().any(func (n): return n is Button and not n.disabled),"account page: "+stage)
	a.stage="start"
	lib.change(12)
	await process_frame
	await process_frame
	var mail=lib.ui.get_node("Email")
	mail.grab_focus()
	await press_pad(JOY_BUTTON_A)
	check(lib.typer.visible,"X on a field opens letters for the pad")
	await press_pad(JOY_BUTTON_A)
	await press_pad(JOY_BUTTON_DPAD_RIGHT)
	await press_pad(JOY_BUTTON_A)
	await press_pad(JOY_BUTTON_LEFT_SHOULDER)
	await press_pad(JOY_BUTTON_DPAD_DOWN)
	await press_pad(JOY_BUTTON_A)
	check(mail.text=="qwS","and types: "+mail.text)
	await press_pad(JOY_BUTTON_X)
	check(mail.text=="qw","and rubs out")
	await press_pad(JOY_BUTTON_B)
	check(not lib.typer.visible and lib.tab==12,"B puts them away and stays on the page")
	a.server={}
	a.word=""
	lib.change(0)

func press_pad(button):
	for down in [true,false]:
		var e=InputEventJoypadButton.new()
		e.button_index=button
		e.pressed=down
		Input.parse_input_event(e)
		await process_frame

# A launcher that stays open says that a new version waits, and takes it when
# nobody is there.
func waiting_update():
	var offered := func (): return lib.home.tiles.any(func (x): return x.buttons.any(func (b): return b[0]=="restart"))
	lib.change(0)
	check(not offered.call(),"nothing to restart for")
	lib.releases.launcher={version="99.0.0"}
	lib.releases.restart_ready=true
	lib.watch_update()
	check(offered.call() and lib.home_options("games","ringside").any(func (r): return r[0]=="restart"),"the home screen offers the new version")
	check(lib.chat.toasts.any(func (n): return "99.0.0" in n.who),"and says so once")
	var now := Time.get_ticks_msec()
	check(not lib.resting(now+lib.REST-1000) and lib.resting(now+lib.REST+1000),"left alone for a while it restarts by itself")
	lib.tab=1
	check(not lib.resting(now+lib.REST+1000),"not in the middle of something")
	lib.tab=0
	lib.playing=true
	check(not lib.resting(now+lib.REST+1000),"and never in a game")
	lib.playing=false
	lib.releases.launcher={}
	lib.releases.restart_ready=false
	lib.chat.toasts.clear()
	lib.refresh()

# The avatar: one short word, checked, and only sent when something was changed.
func avatar():
	var P=lib.Persona
	var Picture=load("res://picture.gd")
	for bad in ["me:","me:!!","me:"+"Z".repeat(23),"me:"+"a".repeat(P.ROWS.size()+1),"me",7]:
		check(P.read(bad).is_empty()!=(bad is String and bad=="me:") ,"avatar word %s"%str(bad).left(8))
	var doll=P.new()
	root.add_child(doll)
	for i in 60:
		var look=P.shuffled(99)
		if P.read(P.word(look))!=look or not Picture.valid(P.word(look)): check(false,"a word says what it was made from")
		if i<14:
			doll.build(look)
			if doll.get_child_count()<20: check(false,"the figure is there")
	doll.free()
	for i in 40:
		var look=P.shuffled(1)
		for row in P.LEVELS:
			if P.opens(row,look[row])>1: check(false,"chance hands out nothing that takes a level")
	var was=lib.friends.pic
	lib.change(11)
	await process_frame
	check(lib.tab==11 and is_instance_valid(lib.persona_live),"the avatar page opens")
	lib.change(0)
	check(lib.friends.pic==was,"just looking keeps the old picture")
	for page in P.PAGES.size():
		lib.persona_page=page
		lib.change(11)
		await process_frame
	lib.wear(P.HAIR,4,Vector2.ZERO)
	lib.wear(P.HAT,9,Vector2.ZERO)
	check(lib.persona_look[P.HAIR]==4 and lib.persona_look[P.HAT]!=9,"what takes a higher level stays closed")
	# Clothes are finished pieces; keepsakes wait for a trophy.
	var W=lib.Wardrobe
	var wrong:=0
	var free:=0
	for rack in W.ORDER:
		for i in W.pieces(rack).size():
			var look:Array=P.FIRST.duplicate()
			W.put_on(look,rack,i)
			if P.read(P.word(look))!=look or not W.wearing(look,rack,i): wrong+=1
			free+=int(W.level(rack,i)==0)
			if W.pieces(rack)[i][0]!="Nothing" and not Rect2(Vector2.ZERO,lib.CLOSET.get_size()).encloses(W.picture(rack,i)): wrong+=1
	check(wrong==0 and free>=100,"%d pieces to wear from the start"%free)
	lib.dress("tops",10,Vector2.ZERO)
	lib.dress("hats",W.pieces("hats").size()-1,Vector2.ZERO)
	check(lib.persona_look[P.TOP]==8 and lib.persona_look[P.HAT]!=9,"a shirt goes on, a halo has to be earned")
	var had=lib.trophies.won.duplicate(true)
	lib.trophies.won={}
	lib.wear(P.WORN,1,Vector2.ZERO)
	check(lib.persona_look[P.WORN]==0,"no belt without the title")
	lib.trophies.won={"ringside":{"city":20000}}
	lib.wear(P.WORN,1,Vector2.ZERO)
	check(lib.persona_look[P.WORN]==1 and lib.persona_look[P.BESIDE]==0,"the title brings the belt")
	for i in 40:
		var look=P.shuffled(1,lib.trophies.has)
		if look[P.WORN]>1 or look[P.BESIDE]!=0: check(false,"chance hands out no keepsakes")
	lib.trophies.won=had
	check(P.word(P.FIRST).length()==26 and P.gift("ringside","first_win")=="Ring bell","older copies can still read a plain avatar")
	lib.change(5)
	check(lib.friends.pic.begins_with("me:") and lib.own_avatar()==lib.friends.pic,"the avatar becomes the picture")
	lib.friends.change_picture(was)
	lib.change(0)

# The party page, an invite on the home screen, and one in the middle of a game.
func parties():
	var pt=lib.party
	var id="%032x"%77
	lib.friends.peers[id]={name="Marcus",peer="cr8v-%032x"%78,key="%064x"%1}
	lib.friends.seen[id]={time=Time.get_ticks_msec(),game="",party=0}
	lib.change(0)
	for i in lib.home.BAR.size():
		if lib.home.BAR[i][1]=="party": lib.home_activate("party","page")
	check(lib.tab==6 and not pt.live(),"the home bar opens the party page")
	pt.create()
	await process_frame
	await process_frame
	check(pt.live() and pt.host() and pt.size()==1,"a party can be started alone")
	pt.leave()
	var ask=func(n):
		pt.receive_note(id,{type="party_ask",ticket="%016x"%n,count=2.0})
	ask.call(1)
	check(lib.invite.visible and lib.invite.kind=="party" and lib.invite.line.contains("microphone"),"an invite says the microphone turns on")
	lib.invite_picked(false)
	check(pt.pending.is_empty() and pt.taken.is_empty() and not lib.invite.visible,"declining joins nothing")
	ask.call(2)
	lib.invite_picked(true)
	check(lib.tab==6,"accepting goes to the party page")
	check(pt.taken.get("id")==id and not pt.live(),"accepting asks for the key first")
	pt.receive_note(id,{type="party_key",ticket="%016x"%9,id="%032x"%5,key="%064x"%5,members=[]})
	check(not pt.live(),"a key nobody asked for is ignored")
	pt.receive_note(id,{type="party_key",ticket="%016x"%2,id="%032x"%5,key="%064x"%5,members=[["cr8v-%032x"%78,"Marcus"],["not a peer","X"]]})
	check(pt.live() and pt.size()==2,"the answer lets us in")
	var was=pt.voice.muted
	await keep_pressing(KEY_F9)
	check(pt.voice.muted!=was and lib.wifi.config.get_value("party","muted")==pt.voice.muted,"F9 mutes and is remembered")
	await keep_pressing(KEY_F9)
	pt.leave()
	lib.change(0)
	lib.selected="ringside"
	lib.launch()
	for f in 240:
		await process_frame
		if lib.game: break
	pt.create()
	lib.game.set("frame",500)
	await tap(JOY_BUTTON_BACK)
	check(lib.strip.showing and not lib.chat.showing and lib.game.get("frame")>=500,"Share in a bout opens the quick bar and keeps the bout")
	was=pt.voice.muted
	await tap(JOY_BUTTON_A)
	check(pt.voice.muted!=was and lib.strip.showing,"Cross on it switches the microphone")
	pt.set_muted(was)
	await tap(JOY_BUTTON_DPAD_LEFT)
	await tap(JOY_BUTTON_A)
	check(lib.guide.showing and not lib.strip.showing and lib.guide.rows.any(func (r): return str(r.get("head","")).begins_with("PARTY")),"its last button opens friends and party")
	await tap(JOY_BUTTON_B)
	check(not lib.guide.showing and lib.playing,"Circle closes only that")
	await tap(JOY_BUTTON_BACK)
	await tap(JOY_BUTTON_BACK)
	check(not lib.strip.showing and lib.game.get("frame")>=500,"closing the bar keeps the bout too")
	# Feedback from inside a game, with nothing but a controller.
	lib.feedback.mine.clear()
	check(lib.chat.by_pad,"the controller is what was used last")
	lib.game.launcher.feedback.call()
	for f in 3: await process_frame
	check(lib.chat.showing and lib.chat.current()=="about:ringside" and lib.chat.sources.size()==1 and lib.chat.kinds.visible and not lib.chat.arrows[0].visible,"a game's feedback button opens the sheet over the game")
	check(lib.chat.kinds.is_ancestor_of(lib.get_viewport().gui_get_focus_owner()),"a controller starts on what kind it is")
	await tap(JOY_BUTTON_DPAD_RIGHT)
	await tap(JOY_BUTTON_A)
	check(lib.chat.kind=="idea","and picks another one: "+lib.chat.kind)
	await tap(JOY_BUTTON_DPAD_DOWN)
	await tap(JOY_BUTTON_A)
	check(lib.typer.visible,"the line opens the letters")
	lib.typer.put("more belts")
	lib.typer.press(44)
	check(lib.feedback.mine.size()==1 and lib.feedback.mine[0].text=="more belts" and lib.feedback.mine[0].kind=="idea" and lib.feedback.mine[0].about=="ringside" and lib.feedback.mine[0].ver!="","and it is written down with the game and its version")
	await tap(JOY_BUTTON_B)
	check(not lib.chat.showing and lib.playing and is_instance_valid(lib.game) and lib.game.process_mode!=Node.PROCESS_MODE_DISABLED,"Circle goes back into the game")
	pt.leave()
	ask.call(3)
	check(not lib.invite.visible and not lib.chat.toasts.is_empty(),"in a game an invite is only a notice")
	await tap(JOY_BUTTON_BACK)
	check(lib.strip.showing and lib.strip.items[0].wide=="Join Marcus","Share offers it")
	await tap(JOY_BUTTON_A)
	check(not pt.taken.is_empty(),"and one press joins")
	pt.receive_note(id,{type="party_key",ticket="%016x"%3,id="%032x"%6,key="%064x"%5,members=[["cr8v-%032x"%78,"Marcus"]]})
	await process_frame
	check(lib.strip.items.any(func(it): return it.get("peer","")=="cr8v-%032x"%78),"everybody in the party has a face on the bar")
	lib.strip.close()
	lib.open_messages()
	check(lib.chat.showing and lib.chat.current()=="party","writing opens the party chat")
	lib.chat.send("hello")
	check(pt.lines.size()==1 and pt.lines[0].text=="hello","writing to the party")
	await tap(JOY_BUTTON_BACK)
	check(not lib.chat.showing,"Share closes it")
	# The host picks, and somebody who has nothing of the kind is told why.
	pt.boss=lib.friends.me
	var them="cr8v-%032x"%78
	check(lib.table.start("ringside",[lib.friends.me,them])!="","nobody is seated before they said what they have")
	pt.members[them].merge({heard=true,speaks=2,games={ringside="0"}},true)
	check("same version" in lib.table.refusal("ringside",[lib.friends.me,them]),"another version is refused with a reason")
	pt.members[them].games=pt.games.call()
	check(lib.table.start("ringside",[lib.friends.me])!="" and lib.table.start("ringside",[lib.friends.me,them])=="","two are needed for a match")
	check(lib.table.on() and lib.table.part=="play" and lib.table.other()==them,"and then it is on")
	lib.guide.page=""
	var rows=lib.guide_rows("")
	check(rows.any(func(x): return str(x.get("title",""))=="Stop "+pt.table.title),"the host can stop it from the menu")
	lib.table.end()
	check(not lib.table.on() and lib.table.part=="","stopped")
	lib.leave()
	for f in 5: await process_frame
	check(pt.live() and not lib.playing,"the party stays open after the game")
	pt.leave()
	lib.friends.forget(id)

# Saves are swapped in whole, and a damaged one falls back to its spare.
func saves():
	var K=load("res://keep.gd")
	var path="user://keep-test.cfg"
	for n in 2:
		var c=ConfigFile.new()
		c.set_value("a","n",n)
		check(K.save(c,path),"saved %d"%n)
	if OS.get_name()=="Linux": check(FileAccess.get_unix_permissions(path)==384,"a save is for its owner only")
	var f=FileAccess.open(path,FileAccess.WRITE)
	f.store_string("[a\nn=\"torn")
	f.close()
	var back=ConfigFile.new()
	check(K.open(back,path) and back.get_value("a","n")==0,"spare used when a save is damaged")
	DirAccess.remove_absolute(path)
	check(K.open(back,path) and back.get_value("a","n")==0,"spare used when a save is missing")
	# A game that left beta opens with what was reached in the beta, once: from then on it has its own.
	var v=lib.vault; var id="sample"
	check(v.installed.has(id),"the sample is here for the saves")
	var own="user://saves/"+id; var aside=DirAccess.dir_exists_absolute(own)
	if aside: DirAccess.rename_absolute(own,own+"_aside")
	DirAccess.make_dir_recursive_absolute(own+"__next")
	for word in ["beta","later"]:
		f=FileAccess.open(own+"__next/progress.cfg",FileAccess.WRITE); f.store_string(word); f.close()
		v.mount(id)
		check(FileAccess.get_file_as_string(own+"/progress.cfg")=="beta","beta progress comes along once" if word=="later" else "beta progress comes along")
	check(FileAccess.get_file_as_string(own+"__next/progress.cfg")=="later","the beta keeps its own save")
	for folder in [own,own+"__next"]:
		for file in DirAccess.get_files_at(folder): DirAccess.remove_absolute(folder+"/"+file)
		DirAccess.remove_absolute(folder)
	if aside: DirAccess.rename_absolute(own+"_aside",own)
	lib.friends.nickname="Dre"
	lib.save_all()
	var kept=ConfigFile.new()
	check(kept.load("user://wifi.cfg")==OK and kept.get_value("friends","name")=="Dre" and kept.get_value("stats","ringside").plays>=1,"exit keeps name and play time")

# Cross selects and Circle goes back on every page, with a real pad's events.
func tap(button):
	for down in [true,false]:
		var e=InputEventJoypadButton.new()
		e.button_index=button
		e.pressed=down
		Input.parse_input_event(e)
		Input.flush_buffered_events()
		await process_frame

func pad_presses():
	var belt=lib.home
	lib.change(0)
	belt.row=0
	await tap(JOY_BUTTON_DPAD_UP)
	check(belt.row==-1,"pad reaches the menu bar")
	await tap(JOY_BUTTON_B)
	check(belt.row==0,"Circle goes back to the games")
	await tap(JOY_BUTTON_B)
	check(belt.menu_cat=="exit" and not belt.menu.is_empty(),"Circle on the home screen offers the way out")
	await tap(JOY_BUTTON_B)
	check(belt.menu.is_empty(),"Circle again stays")
	await tap(JOY_BUTTON_Y)
	check(not belt.menu.is_empty(),"Triangle opens options")
	await tap(JOY_BUTTON_B)
	check(belt.menu.is_empty(),"Circle closes options")
	# The menu on the profile picture, all with a pad.
	await tap(JOY_BUTTON_BACK)
	check(lib.guide.showing and lib.guide.rows.size()>4,"Share opens the profile menu")
	var row=lib.guide.at
	await tap(JOY_BUTTON_DPAD_DOWN)
	check(lib.guide.at>row and lib.tab==0,"it takes the pad")
	for i in lib.guide.rows.size():
		if lib.guide.rows[i].get("title")=="Name, picture and theme": lib.guide.at=i
	await tap(JOY_BUTTON_A)
	check(lib.tab==5 and not lib.guide.showing,"and leads to the profile")
	lib.change(0)
	belt.tap(belt.hits.filter(func(h): return "profile" in h).front()[0].get_center()) if belt.get("hits") is Array and belt.hits.any(func(h): return "profile" in h) else lib.home_activate("profile","page")
	check(lib.guide.showing,"pressing the picture opens it")
	lib.guide.close()
	for page in [1,2,3,5,6,7]:
		lib.change(page)
		await process_frame
		await tap(JOY_BUTTON_B)
		check(lib.tab==0,"Circle leaves page %d"%page)
	lib.change(6)
	for i in 3: await process_frame
	var held=root.gui_get_focus_owner()
	check(held!=null,"party page is ready for a pad")
	if held is Button:
		var hits=[0]
		held.pressed.connect(func(): hits[0]+=1)
		await tap(JOY_BUTTON_A)
		check(hits[0]==1,"Cross presses the chosen button once")
	lib.change(0)
	belt.select_key("games","ringside")
	belt.row=0
	await tap(JOY_BUTTON_A)
	for f in 240:
		await process_frame
		if lib.game: break
	check(lib.playing and lib.game!=null,"Cross starts the chosen game")
	lib.leave()
	await process_frame

func act(name):
	var e=InputEventAction.new()
	e.action=name
	e.pressed=true
	return e

# Two friends lists talking without a network.
func invites():
	var F=load("res://friends.gd")
	var a=F.new()
	var b=F.new()
	for f in [a,b]:
		f.settings=ConfigFile.new()
		f.store="user://test-messages.cfg"
		f.identity()
	a.nickname="Dre"
	b.nickname="Marcus"
	check(a.code.length()==8 and a.me!=b.me and F.address(F.secret_of(b.code))==b.me,"friend code leads to its owner")
	var id="0123456789abcdef0123456789abcdef"
	var key="ab".repeat(32)
	var send=func(from,to,k,use,note):
		from.stamp+=1
		note.n=from.stamp
		note.name=from.nickname
		var sealed=F.seal(use,from.me,to.me,k,note)
		to.receive(from.me,JSON.parse_string(JSON.stringify(sealed)),1000)
		return sealed
	send.call(a,b,"new",a.secret,{type="ask",id=id,key=key})
	check(b.incoming.is_empty(),"request sealed for someone else ignored")
	a.outgoing[id]={peer=b.me,secret=b.secret,key=key,code=b.code}
	for i in 2: send.call(a,b,"new",b.secret,{type="ask",id=id,key=key})
	check(b.incoming.size()==1 and b.incoming[id].name=="Dre","friend request arrives once")
	b.answer(id,true)
	send.call(b,a,id,key,{type="accept"})
	check(b.peers.has(id) and a.peers.has(id) and a.outgoing.is_empty() and a.peers[id].name=="Marcus","both become friends")
	a.say(id,"ready?")
	var note=send.call(a,b,id,key,{type="msg",mid=a.chats[id][0].mid,text="ready?"})
	send.call(a,b,id,key,{type="msg",mid=a.chats[id][0].mid,text="ready?"})
	check(b.chats[id].size()==1 and b.unread[id]==1,"message shown once")
	b.latest[id]=0.0
	note.d=note.d.left(-6)+"AAAA=="
	var before=b.latest[id]
	b.receive(a.me,note,1000)
	check(b.latest[id]==before,"altered note ignored")
	send.call(b,a,id,key,{type="got",mid=a.chats[id][0].mid})
	check(a.chats[id][0].ok,"delivery confirmed")
	var now_=int(Time.get_unix_time_from_system())
	send.call(b,a,id,key,{type="card",card={line="hey\u202E\n you",bio="b".repeat(9000),when=99,colour=-7,fav=["x"],hide="yes",games=[{id="../x",title="bad"},{id="ringside",title="Ringside II",secs=1e300,last=now_+99999},5,{id="b",title="four"}]}})
	var c=a.peers[id].card
	check(c.line=="hey  you" and c.bio.length()==160 and c.when==6 and c.colour==0 and c.fav=="" and c.hide==false,"a friend's profile is cut down to size")
	check(c.games.size()==1 and c.games[0].id=="ringside" and c.games[0].last<=now_+1 and c.games[0].secs<=360000000,"games on a profile are checked")
	for junk in [null,5,"x",[],{games=5}]: send.call(b,a,id,key,{type="card",card=junk})
	check(a.peers[id].card.games.is_empty() and a.peers[id].card.line=="","a profile full of rubbish is an empty one")
	check(absi(a.last_of(id)-now_)<3,"last online is remembered")
	var kept=a.Profile.ago
	check(kept.call(1000,1030)=="just now" and kept.call(1000,1000+3600)=="1 hour ago" and kept.call(1000,1000+86400*3)=="3 days ago" and kept.call(1000,1000+86400*400)=="over a year ago","last online in words")
	send.call(b,a,id,key,{type="away"})
	check(not a.seen.has(id) and a.last_of(id)>0,"and stays when they leave")
	send.call(b,a,id,key,{type="card",card={hide=true}})
	check(a.last_of(id)==0,"unless they would rather not say")
	check(F.clean("Mar\u202Ecus\n\u200Bx")=="Marcus x" and F.clean(5)=="" and F.clean("a".repeat(90)).length()==18,"names cannot carry hidden characters")
	b.remove(id)
	send.call(b,a,id,key,{type="remove"})
	check(a.peers.is_empty() and not a.chats.has(id),"removing works both ways")
	a.free()
	b.free()
