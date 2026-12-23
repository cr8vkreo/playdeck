extends SceneTree
# Bursts of punches slow down, blocking and small steps are cheap, and the
# pause and pick pages: speed, the way out, random picks.
# Run: bash tests/ringside.sh check_rhythm
const Fighter = preload("fighter.gd")
const R = preload("roster.gd")
var failures := 0
var ring

func _initialize():
	call_deferred("run")

func check(ok:bool,what:String):
	if not ok:
		push_error(what)
		failures+=1

func fresh():
	ring.start_match(0,false)
	ring.reset()
	ring.active=true
	ring.a.position=Vector3(-0.45,0,0)
	ring.b.position=Vector3(0.45,0,0)

# Throws the list as fast as the buttons go. Gives the tick each one is out.
func burst(list:Array) -> Array:
	fresh()
	var a=ring.a
	var b=ring.b
	var q:=list.duplicate()
	var out:=[]
	for t in 200:
		var press:int=q.pop_front() if not q.is_empty() and a.requests.is_empty() else -1
		b.hp=100; b.vital=100; b.shock=0
		a.step(b,Vector3.ZERO,press,0)
		b.step(a,Vector3.ZERO,-1,0)
		a.position=Vector3(-0.45,0,0); b.position=Vector3(0.45,0,0)
		a.track(b); b.track(a)
		if a.tick>=0 and a.contact(b):
			b.take_hit(a)
			out.append(t)
	return out

func burst_suite():
	var jabs:=burst([0,0,0,0])
	check(jabs.size()==4,"Four jabs landed %s"%[jabs])
	if jabs.size()==4:
		check(jabs[0]<=8,"The first jab is still quick: %d"%jabs[0])
		check(jabs[2]-jabs[1]>=(jabs[1]-jabs[0])*1.4 and jabs[3]-jabs[2]>jabs[2]-jabs[1],"Each jab is slower than the last: %s"%[jabs])
		check(jabs[2]>=38,"Three jabs take a moment: %s"%[jabs])
	var mix:=burst([0,1,2])
	check(mix.size()==3 and jabs.size()==4 and mix[1]-mix[0]<24 and mix[2]-mix[1]>mix[1]-mix[0],"Changing hands flows, slowing a little: %s"%[mix])
	# A breath brings the snap back.
	for i in 60: ring.a.step(ring.b,Vector3.ZERO,-1,0)
	check(ring.a.rush==0.0,"Rest clears the burst")

func stamina_suite():
	# Every punch, blocked by a held guard.
	var held:=0
	for cover in [0,Fighter.HIGH_COVER,Fighter.LOW_COVER]:
		for punch in 6:
			fresh()
			var a=ring.a
			var b=ring.b
			b.gas=70.0
			for t in 50:
				a.step(b,Vector3.ZERO,punch if t==14 else -1,0)
				b.step(a,Vector3.ZERO,-1,Fighter.BLOCK|cover)
				a.track(b); b.track(a)
				if a.tick>=0 and a.contact(b):
					var before:float=b.gas
					b.take_hit(a)
					if b.defended():
						held+=1
						check(b.gas>=before,"Blocking punch %d cost %.1f stamina"%[punch,before-b.gas])
	check(held>=6,"The guard held %d times"%held)
	for way in [Fighter.ADVANCE,Fighter.RETREAT]:
		fresh()
		ring.a.gas=80.0
		ring.a.begin_step(way,-1)
		check(ring.a.hop>=0 and 80.0-ring.a.gas<=1.01,"A step costs %.1f"%(80.0-ring.a.gas))

func menu_suite():
	var m=ring.menu
	var gone:=[0]
	ring.launcher={messages=func():pass,home=func(): gone[0]+=1}
	fresh()
	m.open(true)
	var ids:Array=m.rows().map(func(x): return x[0])
	check("pace" in ids and ids[-1]=="leave","Pause has the speed and the way out: %s"%[ids])
	m.choice=ids.find("pace")
	ring.circuit.speed=100
	m.adjust(-1)
	check(ring.circuit.speed==90,"Speed goes down in tens")
	m.adjust(1)
	check(ring.circuit.speed==100,"And back up")
	m.go_home()
	check(gone[0]==0 and m.sure,"One press only asks")
	m.navigate(1)
	check(not m.sure,"Moving away takes it back")
	m.go_home(); m.go_home()
	check(gone[0]==1,"Two presses leave")
	ring.main_menu()
	m.go_home()
	check(gone[0]==2,"The main menu leaves at once")

func random_suite():
	var m=ring.menu
	ring.main_menu()
	m.roster(0)
	m.roster_confirm()
	var mine:int=m.cursor[0]
	var seen:={}
	for n in 40:
		var before:int=m.cursor[1]
		m.random_pick()
		while m.spin>0.0: m.whirl(0.05)
		check(m.spin==0.0 and m.cursor[1]!=before and m.cursor[1]!=mine,"Random gave %d after %d"%[m.cursor[1],before])
		check(not R.locked(m.cursor[1],ring.circuit),"Random never lands on a locked fighter")
		seen[m.cursor[1]]=true
	check(seen.size()>=9,"Random spreads over the roster: %d"%seen.size())
	check(m.cursor[0]==mine,"Your own fighter stays")
	m.roster_confirm()
	check(m.page=="arena","On to the arena")
	seen={}
	for n in 30:
		var before:int=ring.circuit.arena
		m.random_pick()
		while m.spin>0.0: m.whirl(0.05)
		check(ring.circuit.arena!=before,"Random arena changes")
		seen[ring.circuit.arena]=true
	check(seen.size()>=6,"Random spreads over the arenas: %d"%seen.size())

func run():
	ring=load("res://Ring.tscn").instantiate()
	ring.circuit.path=""
	root.add_child(ring)
	ring.set_physics_process(false)
	burst_suite()
	stamina_suite()
	menu_suite()
	random_suite()
	print("Rhythm failures: ",failures)
	quit(1 if failures else 0)
