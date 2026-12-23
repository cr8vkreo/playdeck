extends SceneTree
# Darius, Duchess, fighters made by the player, arenas, the story's fighter
# and the beat after a stun. Run: bash tests/ringside.sh check_studio
const F = preload("fighter.gd")
const R = preload("roster.gd")
const W = preload("wardrobe.gd")
const V = preload("venue.gd")
const Flesh = preload("flesh.gd")
const Looks = preload("looks.gd")
const REST = [Vector3.ZERO,-1,0]
var ring
var failures := 0

func _initialize():
	call_deferred("run")

func check(ok:bool,what:String):
	if not ok:
		push_error(what)
		failures+=1

func bout(blue:int,red:int,mode:=2):
	ring.circuit.picks=[blue,red]
	ring.start_match(mode,false)
	ring.active=true
	ring.a.position=Vector3(-0.9,0,0)
	ring.b.position=Vector3.ZERO
	for f in [ring.a,ring.b]: f.get_child(0).plant(f)

func key(code:int):
	var e:=InputEventKey.new()
	e.keycode=code
	e.pressed=true
	ring.menu.handle(e)

func tireless_suite():
	bout(R.DARIUS,0)
	check(ring.names==["DARIUS","BRASS"] and ring.a.tireless and not ring.b.tireless,"Darius never tires")
	for n in 14:
		for i in 26: ring.simulate([Vector3.ZERO,n%4 if i==0 else -1,F.POWER],[Vector3.ZERO,n%4 if i==0 else -1,F.POWER])
	check(ring.a.gas==100 and ring.a.arm_effort.max()==0 and ring.b.gas<80,"Stamina %.0f against %.0f"%[ring.a.gas,ring.b.gas])
	bout(0,1)
	check(not ring.a.tireless,"It does not rub off")

func made_suite():
	# Every choice of every option has to build.
	var looks:=[W.DARIUS,W.SHARKIESHA]+W.STARTERS
	for look in looks: check(W.valid(look),"House looks are valid")
	var most:=0
	for i in W.OPTIONS.size(): most=maxi(most,W.choices(i))
	for n in most:
		var look:=[]
		for i in W.OPTIONS.size(): look.append((n+i*3)%W.choices(i))
		check(W.valid(look),"Mixed look")
		var kit:Dictionary=Flesh.build(Looks.spec(0,look,false))
		check(kit.has("head") and kit.has("body") and kit.has("glove0"),"Look %d builds"%n)
	check(W.accept(null)==null and W.accept({name="X",look=[1,2]})==null and W.accept({name="X",look=W.DARIUS.map(func(v): return v+99)})==null,"Broken looks are turned away")
	var odd=W.accept({name="  a<b>[x]\n verylongname",look=W.SHARKIESHA})
	check(odd.name.length()<=W.NAME_MAX and not "<" in odd.name and not "\n" in odd.name,"Names are cleaned '%s'"%odd.name)
	# Through the editor, with keys only.
	ring.main_menu()
	var pen=ring.menu.locker
	pen.open()
	check(pen.visible and pen.look==R.custom(R.CUSTOM).look,"Editor opens on the first slot")
	var before:Array=pen.look.duplicate()
	key(KEY_E)
	key(KEY_RIGHT)
	check(pen.tab==1 and pen.look!=before,"A change is made")
	key(KEY_Y)
	check(pen.look==before,"and undone")
	key(KEY_X)
	pen.to_tab(0)
	key(KEY_DOWN)
	key(KEY_ENTER)
	check(pen.typing,"Name entry")
	for i in 12: key(KEY_BACKSPACE)
	for letter in "MAC":
		var e:=InputEventKey.new()
		e.unicode=letter.unicode_at(0)
		e.keycode=e.unicode
		e.pressed=true
		ring.menu.handle(e)
	key(KEY_ENTER)
	check(not pen.typing and R.custom(R.CUSTOM).name=="MAC","Named %s"%R.custom(R.CUSTOM).name)
	var mine:Array=pen.look.duplicate()
	key(KEY_ESCAPE)
	check(not pen.visible and R.made[R.CUSTOM].look==mine,"Saved")
	bout(R.CUSTOM,R.CUSTOM+1)
	check(ring.names==["MAC","CONTENDER"],"Made fighters box %s"%[ring.names])
	for i in 40: ring.simulate([Vector3.ZERO,3 if i==0 else -1,0],REST)
	ring.present()
	check(ring.a.get_child(0).kit_meshes.size()>8,"and have a body")
	check(R.seat(1,JSON.parse_string(JSON.stringify(R.made[R.CUSTOM]))) and R.made[R.SEAT+1].look==mine and R.card(R.SEAT+1).name=="MAC","Arrives whole from another console")
	check(not R.seat(0,{name="X"}),"Nonsense does not")

func save_suite():
	var c=ring.circuit
	c.path="user://studio.cfg"
	c.hero=R.CUSTOM
	c.arena=5
	c.store_record()
	var saved:Dictionary=R.made[R.CUSTOM].duplicate(true)
	R.made.erase(R.CUSTOM)
	c.hero=0
	c.arena=0
	c.restore()
	check(R.made.has(R.CUSTOM) and R.made[R.CUSTOM].look==saved.look and R.made[R.CUSTOM].name=="MAC","Made fighter survives a restart")
	check(c.hero==R.CUSTOM and c.arena==5,"Story fighter and arena survive a restart")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(c.path))
	c.path=""

func story_suite():
	ring.main_menu()
	ring.menu.roster(ring.menu.STORY)
	check(ring.menu.page=="roster","Story asks who fights")
	ring.menu.tap_tile(R.SHARKIESHA)
	ring.menu.roster_confirm()
	check(ring.menu.page=="story" and ring.circuit.hero==R.SHARKIESHA,"Then the chapter")
	ring.menu.back()
	check(ring.menu.page=="roster","Back to the fighters")
	ring.menu.roster_confirm()
	ring.menu.advance_page()
	check(not ring.menu.visible and ring.circuit.chapter==0 and ring.corner_name(0)=="SHARKIESHA" and ring.corner_name(1)=="FUSE","Story fight %s"%[ring.names])
	check(is_equal_approx(ring.a.power_rating,R.POWER[R.SHARKIESHA]),"with their own stats")
	ring.circuit.hero=0

func venue_suite():
	check(V.NAMES.size()>=9 and V.LINES.size()==V.NAMES.size() and V.LOOKS.size()==V.NAMES.size(),"Every arena is whole")
	for i in 8:
		ring.set_venue(i)
		ring.present()
		check(ring.venue.id==i,"Arena %d"%i)
	for i in 6:
		ring.start_match(0,false,i)
		check(ring.venue.id==i,"Chapter %d has its own room"%(i+1))

func stun_suite():
	bout(0,3)
	ring.b.shock=5
	for i in 30:
		ring.simulate([Vector3.ZERO,3 if i==0 else -1,F.POWER],REST)
		if ring.b.rocked>0: break
	check(ring.b.rocked>0 and ring.stun_beat(),"A stun starts the beat")
	var frames:=0
	while ring.stun_beat() and frames<400:
		frames+=1
		if ring.pace_step(): ring.simulate(REST,REST)
	print("stun beat ",frames," frames")
	check(frames>50 and frames<110,"About a second and a bit to get ready (%d)"%frames)
	check(ring.b.rocked>150,"and the stun is still there after it")

func run():
	ring=load("res://Ring.tscn").instantiate()
	ring.circuit.path=""
	root.add_child(ring)
	tireless_suite()
	made_suite()
	save_suite()
	story_suite()
	venue_suite()
	stun_suite()
	print("Studio failures: ",failures)
	quit(1 if failures else 0)
