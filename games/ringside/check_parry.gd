extends SceneTree
# Guard directions and timed parries.
# Run: bash tests/ringside.sh check_parry
const F = preload("fighter.gd")
const E=preload("edition.gd")
const REST = [Vector3.ZERO,-1,0]
var ring
var failures := 0

func _initialize():
	call_deferred("run")

func check(ok:bool,what:String):
	if not ok:
		push_error(what)
		failures+=1

func bout():
	ring.circuit.picks=[0,1]
	ring.start_match(2,false)
	ring.active=true
	ring.a.position=Vector3(-0.86,0,0)
	ring.b.position=Vector3.ZERO
	for f in [ring.a,ring.b]: f.get_child(0).plant(f)

# Red throws kind; blue raises the guard `early` ticks before red's punch
# would land and holds it with cover flags. Returns blue's event.
func defend(kind:int,cover:int,early:int) -> String:
	bout()
	var land:int=F.START[kind]
	var start:=maxi(0,land-early)
	# Pre-hold when early exceeds the punch's wind-up.
	for i in maxi(0,early-land): ring.simulate([Vector3.ZERO,-1,F.BLOCK|cover],REST)
	for i in 40:
		var blue:Array=[Vector3.ZERO,-1,F.BLOCK|cover] if i>=start else REST
		ring.simulate(blue,[Vector3.ZERO,kind if i==0 else -1,0])
		ring.present()
		if ring.a.notice==26 and ring.a.event!="": return ring.a.event
	return ring.a.event

func run():
	ring=load("res://Ring.tscn").instantiate()
	ring.circuit.path=""
	root.add_child(ring)
	check_footwork()
	for gap in [0.9,1.68]:
		bout()
		ring.a.position.x=-gap
		for t in 17:
			ring.simulate([Vector3.ZERO,-1,F.RETREAT if t==1 else 0],[Vector3.ZERO,1 if t==0 else -1,0])
		check((ring.a.opening>0)==(gap<1.0),"a step must evade a real threat "+str(gap))
	for timing in [-30,3]:
		bout()
		for t in range(-31,16):
			var move:=[Vector3.BACK,-1,F.LEAN] if t>=timing else REST
			ring.simulate(move,[Vector3.ZERO,1 if t==0 else -1,0])
		check((ring.a.opening>0)==(timing==3),"only a timed slip earns a counter")
	if not E.FIRST:
		reactive()
		print("Reactive failures: ",failures)
		quit(1 if failures else 0)
		return
	# Stick mapping: R1 + up is the high guard, never a jab.
	ring.start_match(2,false)
	var flags:int=ring.stick_input(0,Vector2(0,-0.95),F.BLOCK)
	check(flags&F.HIGH_COVER!=0,"R1 + up raises the high guard")
	check(ring.punches[0]<0,"R1 + up does not jab")
	ring.punches[0]=-1
	flags=ring.stick_input(0,Vector2(0,0.95),F.BLOCK)
	check(flags&F.LOW_COVER!=0,"R1 + down protects ribs")
	flags=ring.stick_input(0,Vector2(0.95,0),F.BLOCK)
	check(flags&F.RIGHT_COVER!=0,"R1 + right covers the right side")
	flags=ring.stick_input(0,Vector2(0.71,0.71),F.BLOCK)
	check(flags&F.LOW_COVER and flags&F.RIGHT_COVER,"down-right protects right ribs")
	for sign_dir in [-1,1]:
		bout()
		for t in 24:
			ring.simulate([Vector3.ZERO,-1,F.BLOCK|F.LOW_COVER|(F.LEFT_COVER if sign_dir<0 else F.RIGHT_COVER)],[Vector3.ZERO,2 if t==1 else -1,F.LEAN])
			if ring.a.notice==26: break
		check(ring.a.defended()==(sign_dir>0),"manual side of low guard")
	# Uppercuts: a timed high guard or chin cover parries.
	check(defend(4,F.HIGH_COVER,8)=="PARRY","timed high guard parries the uppercut, got "+ring.a.event)
	check(ring.a.caught_upper,"uppercut caught")
	check(defend(5,F.CHIN_COVER,8)=="PARRY","timed chin cover parries the uppercut, got "+ring.a.event)
	# Held far too long it is only a block.
	check(defend(4,F.HIGH_COVER,40)=="BLOCK","held high guard only blocks, got "+ring.a.event)
	# High guard blocks a straight but does not parry it.
	check(defend(1,F.HIGH_COVER,8)=="BLOCK","high guard blocks the cross, got "+ring.a.event)
	# Hooks: the side the hook lands on parries; the wrong side does not.
	var left_hook_side:int=F.RIGHT_COVER
	check(defend(2,left_hook_side,8)=="PARRY","timed side guard parries the hook, got "+ring.a.event)
	check(defend(2,F.LEFT_COVER,8)!="PARRY","wrong side does not parry, got "+ring.a.event)
	print("Parry failures: ",failures)
	quit(1 if failures else 0)

func check_footwork():
	bout()
	var at:Vector3=ring.a.position
	for t in 18: ring.simulate([Vector3.LEFT*0.25,-1,0],REST)
	check(ring.a.position.distance_to(at)<0.001 and ring.a.on_toes>0.9,"bounce stays grounded")
	var speeds:=[]
	for power in [0.48,0.7,1.0]:
		for t in 17: ring.simulate([Vector3.LEFT*power,-1,0],REST)
		speeds.append(ring.a.velocity.length())
	check(speeds[0]>0 and speeds[2]>speeds[1] and speeds[1]>speeds[0],"distinct gaits")

func reactive():
	check(defend(2,F.LEFT_COVER,7)=="PUMP","fresh catch against a hook")
	check(ring.a.opening==0 and not ring.a.parry_armed,"no free counter")
	var saved:float=ring.a.strength
	check(defend(2,0,35)=="BLOCK" and ring.a.strength<saved,"holding costs more")
	check(defend(1,0,0)=="HIT","late guard gets hit")
	bout()
	for t in 8: ring.simulate([Vector3.ZERO,-1,F.BLOCK],REST)
	ring.stick_input(0,Vector2.ZERO,F.BLOCK)
	var flags:int=ring.stick_input(0,Vector2.RIGHT,F.BLOCK)
	check(ring.punches[0]<0 and (flags&F.LOADS)/F.LOAD==2,"a hook loads from cover")
	flags=ring.stick_input(0,Vector2(0.5,-0.85),F.BLOCK)
	check(ring.punches[0]==3 and not flags&F.READ_MASK,"right stick from cover")
	ring.simulate([Vector3.ZERO,ring.punches[0],flags],REST)
	check(ring.a.tick==0 and ring.a.kind==3,"hook starts without releasing block")
	bout()
	for t in 24: ring.simulate([Vector3.ZERO,-1,F.BLOCK],REST)
	check(not ring.a.pump_ready(),"no endless pump")
	for t in 3: ring.simulate(REST,REST)
	for t in 4: ring.simulate([Vector3.ZERO,-1,F.BLOCK],REST)
	check(ring.a.pump_ready(),"release rearms pump")
	for slot in 2:
		bout()
		var target=ring.a if slot==0 else ring.b
		for t in 21:
			var shot:=[Vector3.ZERO,2 if t==0 else -1,F.LEAN]
			var block:=[Vector3.ZERO,-1,F.BLOCK|F.GUARDED_LEAN]
			ring.simulate(block if slot==0 else shot,shot if slot==0 else block)
			if target.notice==26: break
		check(target.defended() and target.low and target.glove(1).y<target.glove(0).y-0.1,"reactive rib coverage either corner")
	bout()
	var poses:=[]
	for index in [0,3,7]:
		ring.Roster.apply(ring.a,index)
		for t in 12: ring.simulate([Vector3.ZERO,-1,F.BLOCK],REST)
		poses.append(ring.a.glove(0))
	check(poses[0].z<0 and poses[1].z>0 and poses[2].y<poses[0].y-0.16,"distinct defensive stances")
