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

# Presses the list at a steady beat. Gives the ticks each punch was started
# and the ticks each one was out.
func burst(list:Array,beat:int,flags:=0,gap:=0.45) -> Array:
	fresh()
	var a=ring.a
	var b=ring.b
	var began:=[]
	var out:=[]
	power=[]
	for t in 200:
		var press:int=list[t/beat] if t%beat==0 and t/beat<list.size() else -1
		b.hp=100; b.vital=100; b.shock=0
		a.position=Vector3(-gap,0,0); b.position=Vector3(gap,0,0)
		var before:int=a.sequence
		a.step(b,Vector3.ZERO,press,flags)
		b.step(a,Vector3.ZERO,-1,0)
		if a.sequence!=before: began.append(t)
		a.position=Vector3(-gap,0,0); b.position=Vector3(gap,0,0)
		a.track(b); b.track(a)
		if a.tick>=0 and a.contact(b):
			b.take_hit(a)
			power.append(b.impact)
			out.append(t)
	return [began,out]
var power:=[]

func burst_suite():
	var three:=burst([0,0,0],9)
	var jabs:Array=three[1]
	check(jabs.size()==3,"Three jabs landed %s"%[jabs])
	if jabs.size()==3:
		check(jabs[0]<=8,"The first jab is quick: %d"%jabs[0])
		check(absi((jabs[2]-jabs[1])-(jabs[1]-jabs[0]))<=3,"Three jabs keep one rhythm: %s"%[jabs])
		check(jabs[2]<=32,"Three jabs are over quickly: %s"%[jabs])
		check(three[0][2]-18<=6,"The last jab starts when it is pressed, not %d ticks later"%(three[0][2]-18))
		check(power[2]<power[1] and power[1]<power[0],"What a burst costs is behind the punch: %s"%[power])
	# However hard somebody mashes, the hands stop when the thumb does.
	for list in [[0,0,0,0,0,0],[2,2,2,2],[0,1,2,3,4,5],[4,5,4,5,4]]:
		for beat in [5,7,9,12]:
			for gap in [0.45,1.6]:
				var got:Array=burst(list,beat,0,gap)[0]
				var last:int=(list.size()-1)*beat
				check(got.filter(func(t): return t>last).size()<=1,"%s every %d: more than one punch after the last press: %s"%[list,beat,got])
				check(got[-1]-last<=20,"%s every %d: a punch %d ticks after the last press"%[list,beat,got[-1]-last])
	var mix:Array=burst([0,1,2],10)[1]
	check(mix.size()==3 and mix[1]-mix[0]<=16 and mix[2]-mix[1]<=20,"Jab, cross, hook flows: %s"%[mix])
	# After a long burst the hands are late coming home.
	burst([0],9)
	var single:=home_after([0])
	var many:=home_after([0,0,0,0])
	check(many>=single+4,"A burst leaves you open: %d against %d ticks"%[many,single])

func home_after(list:Array) -> int:
	fresh()
	var a=ring.a
	var b=ring.b
	var out:=0
	for t in 120:
		a.step(b,Vector3.ZERO,list[t/10] if t%10==0 and t/10<list.size() else -1,0)
		if a.sequence==list.size() or t>=list.size()*10:
			if a.tick>=0 and a.requests.is_empty(): out+=1
	return out

# Every fighter punches out of a held guard, with every punch, and the guard
# is up again behind it without letting go.
func guard_suite():
	for who in R.line():
		ring.start_match(0,false)
		ring.reset()
		ring.active=true
		var a=ring.a
		var b=ring.b
		a.style_id=who
		R.apply(a,who)
		for punch in 6:
			a.gas=100
			for t in 24: a.step(b,Vector3.ZERO,-1,Fighter.BLOCK)
			check(a.guard,"Fighter %d holds the guard"%who)
			var seq:int=a.sequence
			a.step(b,Vector3.ZERO,punch,Fighter.BLOCK)
			check(a.sequence==seq+1 and a.shot()==punch and a.tick==0,"Fighter %d throws punch %d from the guard"%[who,punch])
			for t in 48: a.step(b,Vector3.ZERO,-1,Fighter.BLOCK)
			check(a.guard and a.tick<0,"Fighter %d is covered again after punch %d"%[who,punch])

# A punch pressed as the other one lands, or on the way out of a roll.
func pressed_early_suite():
	fresh()
	var a=ring.a
	a.stun=8
	a.step(ring.b,Vector3.ZERO,1,0)
	for t in 10: a.step(ring.b,Vector3.ZERO,-1,0)
	check(a.sequence==1 and a.shot()==1,"A punch pressed near the end of a stun comes out")
	fresh()
	a.step(ring.b,Vector3.ZERO,-1,Fighter.ROLL_LEFT)
	for t in 6: a.step(ring.b,Vector3.ZERO,-1,0)
	a.step(ring.b,Vector3.ZERO,3,0)
	for t in 26: a.step(ring.b,Vector3.ZERO,-1,0)
	check(a.sequence==1 and a.shot()==3,"A hook pressed during a roll comes out of it")

func rest_suite():
	burst([0,0,0],9)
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
	var told:=[0]
	ring.launcher={messages=func():pass,home=func(): gone[0]+=1,feedback=func(): told[0]+=1}
	fresh()
	m.open(true)
	var ids:Array=m.rows().map(func(x): return x[0])
	check("pace" in ids and ids[-1]=="leave","Pause has the speed and the way out: %s"%[ids])
	check("feedback" in ids,"Pause has a feedback button")
	m.choice=ids.find("feedback")
	m.choose()
	check(told[0]==1 and ring.paused,"and it asks the launcher for the sheet")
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
	rest_suite()
	guard_suite()
	pressed_early_suite()
	stamina_suite()
	menu_suite()
	random_suite()
	print("Rhythm failures: ",failures)
	quit(1 if failures else 0)
