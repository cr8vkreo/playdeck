extends SceneTree
# Getting up: nothing stretches, nothing snaps, nothing goes through the
# canvas, whichever way they fell. And the record of Ringside I moves in once.
# Run: bash tests/ringside.sh check_rise
const F=preload("fighter.gd")
const Fall=preload("fall.gd")
const Rising=preload("rising.gd")
const Circuit=preload("circuit.gd")
const Roster=preload("roster.gd")
const W=preload("wardrobe.gd")
const REST=[Vector3.ZERO,-1,0]
var ring
var failures:=0

func _initialize(): run.call_deferred()
func check(ok:bool,what:String):
	if not ok:
		push_error(what)
		failures+=1

func rise(style:int,who:int):
	Fall.only=style
	ring.start_match(1,false)
	Roster.apply(ring.b,who)
	ring.active=true
	ring.a.position=Vector3(-0.9,0,0)
	ring.b.position=Vector3.ZERO
	ring.b.hp=0.1
	for f in [ring.a,ring.b]: f.get_child(0).plant(f)
	for i in 40:
		ring.simulate([Vector3.ZERO,3 if i==0 else -1,4],REST)
		ring.present()
		if ring.count_ticks: break
	var model=ring.b.get_child(0)
	var was=null
	var fast:=0.0
	var longest:=0.0
	var low:=1.0
	var n:=0
	var front=null
	while ring.count_ticks and n<900:
		ring.count_step(null)
		n+=1
		if model.way_up==null or model.raised<=0.0: continue
		front=model.way_up.front
		var now:PackedVector3Array=model.joints.duplicate()
		for j in 15: low=minf(low,now[j].y)
		for q in Rising.PAIRS: longest=maxf(longest,now[q[0]].distance_to(now[q[1]]))
		if was and model.raised<0.98:
			for j in 15: fast=maxf(fast,now[j].distance_to(was[j])*60.0)
		was=now
	print("style %d who %d front %s ticks %d fastest %.1f longest %.2f lowest %.2f"%[style,who,front,n,fast,longest,low])
	check(n<900 and model.fall==null,"Up again from style %d"%style)
	check(fast<7.5,"Style %d: a joint went %.1f a second"%[style,fast])
	check(longest<0.62,"Style %d: a limb was %.2f long"%[style,longest])
	check(low>0.0,"Style %d: through the canvas %.2f"%[style,low])

func moving():
	var c=Circuit.new()
	c.path=Circuit.SAVE
	for file in [Circuit.SAVE,Circuit.SAVE+".bak",Circuit.CITY]:
		if FileAccess.file_exists(file): DirAccess.remove_absolute(file)
	var old:=ConfigFile.new()
	var look=W.fighter("OLD PAL",W.shuffle(W.STARTERS[0]))
	for pair in [["wins",7],["losses",2],["kos",4],["lifetime_hits",900],["cleared",3],["badges",5],["fastest",800],["fighters",{"BRASS":[3,1,0,2]}]]: old.set_value("career",pair[0],pair[1])
	old.set_value("locker","fighter0",look)
	old.save(Circuit.CITY)
	c.wins=2
	c.cleared=1
	c.fastest=1200
	Roster.career["BRASS"]=[1,0,0,1]
	c.store_record()
	Roster.career.clear()
	var before:int=Roster.own().filter(func(n): return Roster.made.has(n)).size()
	for turn in 2:
		c=Circuit.new()
		c.path=Circuit.SAVE
		c.restore()
		check([c.wins,c.losses,c.kos,c.lifetime_hits,c.cleared,c.badges,c.fastest]==[9,2,4,900,3,5,800],"The record moved in %d: %s"%[turn,[c.wins,c.losses,c.kos,c.lifetime_hits,c.cleared,c.badges,c.fastest]])
		check(Roster.career.get("BRASS")==[4,1,0,3],"And the fighters' own: %s"%[Roster.career.get("BRASS")])
		check(Roster.own().filter(func(n): return Roster.made.has(n)).size()==before+1 and Roster.made.values().any(func(m): return m!=null and str(m).contains("OLD PAL")),"The made fighter moved in once")

func run():
	ring=load("res://Ring.tscn").instantiate()
	ring.circuit.path=""
	root.add_child(ring)
	ring.set_physics_process(false)
	for style in 7: rise(style,style%4)
	rise(1,7)
	moving()
	print("Rise failures: ",failures)
	quit(1 if failures else 0)
