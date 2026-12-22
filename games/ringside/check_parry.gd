extends SceneTree
# Guard directions and timed parries.
# Run: bash tests/ringside.sh check_parry
const F = preload("fighter.gd")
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
		var blue:Array=[Vector3.ZERO,-1,F.BLOCK|cover] if i>=start else [Vector3.ZERO,-1,F.BLOCK]
		ring.simulate(blue,[Vector3.ZERO,kind if i==0 else -1,0])
		ring.present()
		if ring.a.notice==26 and ring.a.event!="": return ring.a.event
	return ring.a.event

func run():
	ring=load("res://Ring.tscn").instantiate()
	ring.circuit.path=""
	root.add_child(ring)
	# Stick mapping: R1 + up is the high guard, never a jab.
	ring.start_match(2,false)
	var flags:int=ring.stick_input(0,Vector2(0,-0.95),F.BLOCK|F.AUTO_GUARD)
	check(flags&F.HIGH_COVER!=0 and flags&F.AUTO_GUARD==0,"R1 + up raises the high guard")
	check(ring.punches[0]<0,"R1 + up does not jab")
	ring.punches[0]=-1
	flags=ring.stick_input(0,Vector2(0,0.95),F.BLOCK)
	check(flags&F.CHIN_COVER!=0,"R1 + down covers the chin")
	flags=ring.stick_input(0,Vector2(0.95,0),F.BLOCK)
	check(flags&F.RIGHT_COVER!=0,"R1 + right covers the right side")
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
