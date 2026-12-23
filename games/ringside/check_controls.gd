extends SceneTree
# Right-stick recognition and input-to-punch latency.
# Run: bash tests/ringside.sh check_controls
const Stick = preload("punch_stick.gd")
const REST = [Vector3.ZERO,-1,0]
var failures := 0

func _initialize():
	call_deferred("run")

func check(ok:bool,what:String):
	if not ok:
		push_error(what)
		failures+=1

# Push the stick out along an angle (degrees from up, + is right) in a few
# frames, hold, then let it spring back. Returns every punch recognized.
func flick(s, degrees:float, radius:=1.0, back:=true) -> Array:
	var got:=[]
	var dir:=Vector2.UP.rotated(deg_to_rad(degrees))
	for r in [0.3, radius*0.66, radius, radius]:
		var p:Vector2=dir*r
		s.observe(p,false)
		var a:int=s.sample(p)
		if a>=0: got.append(a)
	if back:
		for r in [0.5, 0.2, 0.0]:
			s.observe(dir*r,false)
			var a:int=s.sample(dir*r)
			if a>=0: got.append(a)
	return got

func classic_suite():
	var s=Stick.new()
	check(s.layout==Stick.CLASSIC,"Classic is the default layout")
	# Straights: anywhere in the top third, either hand.
	for deg in [-50,-35,-20,-5,0,5,20,35,50]:
		var got:=flick(s,deg)
		var hand:=1 if deg>=8 else 0
		check(got==[hand],"Straight at %d degrees gave %s"%[deg,got])
	# Hooks: wide band out to the side.
	for deg in [60,75,90,105,120]:
		check(flick(s,deg)==[3],"Right hook at %d gave %s"%[deg,flick(s,deg)])
		check(flick(s,-deg)==[2],"Left hook at %d"%deg)
	# Uppercuts: lower third.
	for deg in [135,150,165,178]:
		check(flick(s,deg)==[5],"Right uppercut at %d"%deg)
		check(flick(s,-deg)==[4],"Left uppercut at %d"%deg)
	# A light flick still counts; a nudge does not.
	check(flick(s,-10,0.62)==[0],"Light flick")
	check(flick(s,-10,0.5)==[],"Nudge ignored")
	# One flick fires exactly once even if held.
	var held:=flick(s,-20,1.0,false)
	for i in 10: held.append(s.sample(Vector2.UP.rotated(deg_to_rad(-20))))
	check(held.count(0)==1 and held.count(-1)==10,"Held flick repeats")
	s.reset()
	# Roll from the jab across the top into the cross without centring.
	var roll:=[]
	for deg in [-30,-30,-15,0,15,35,45]:
		var p:=Vector2.UP.rotated(deg_to_rad(deg))
		s.observe(p,false)
		var a:int=s.sample(p)
		if a>=0: roll.append(a)
	check(roll==[0,1],"Roll-through jab, cross gave %s"%[roll])
	s.reset()
	# Guarding never throws.
	for deg in [-90,90,180]:
		var p:=Vector2.UP.rotated(deg_to_rad(deg))
		s.observe(p,true)
		check(s.sample(p,true)<0,"Guard flick threw a punch")
	s.reset()

func layouts_suite():
	var s=Stick.new()
	s.select(Stick.FSPC)
	s.reset()
	check(flick(s,-10)==[0],"FSPC jab still works")
	check(flick(s,95)==[3],"FSPC hook still works")
	s.select(Stick.TPC)
	check(s.layout==Stick.TPC,"TPC selectable")

func latency_suite():
	var ring=load("res://Ring.tscn").instantiate()
	root.add_child(ring)
	check(ring.circuit.speed==100,"Default pace is 100 percent")
	ring.start_match(2,false)
	ring.active=true
	ring.a.position=Vector3(-0.9,0,0)
	ring.b.position=Vector3.ZERO
	# A flick read through the same path as a pad.
	var started:=-1
	for t in 12:
		var stick:=Vector2.ZERO
		if t in [1,2]: stick=Vector2(-0.2,-0.95)
		var flags:int=ring.stick_input(0,stick,0)
		var cmd:=[Vector3.ZERO,ring.punches[0],flags]
		ring.punches=[-1,-1]
		ring.simulate(cmd,REST)
		ring.present()
		if started<0 and ring.a.tick>=0: started=t
	check(started>=0 and started<=2,"Flick to punch start took %d ticks"%started)
	ring.queue_free()

func run():
	classic_suite()
	layouts_suite()
	latency_suite()
	print("Controls failures: ",failures)
	quit(1 if failures else 0)
