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
	s.layout=Stick.CLASSIC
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

# Thumbs travel in a bow and do not always come back to the middle.
func thumb_suite():
	var rng:=RandomNumberGenerator.new()
	for layout in [Stick.CLASSIC,Stick.FACING]:
		var s=Stick.new()
		s.layout=layout
		rng.seed=11
		var good:=0
		var more:=0
		for n in 1500:
			var kind:int=rng.randi()%6
			var side:int=1 if kind%2 else -1
			var aim:float=[24.0,90.0,156.0][kind>>1]+rng.randfn(0,11)
			var bow:=rng.randfn(0,30)
			var ticks:=rng.randi_range(2,5)
			var top:=rng.randf_range(0.8,1.0)
			var rest:=rng.randf_range(0.0,0.5)
			var got:=[]
			for i in ticks+5:
				var out:float=minf(1.0,float(i+1)/ticks)
				var r:float=out if i<ticks+2 else lerpf(1.0,rest,(i-ticks-1)/3.0)
				var deg:=clampf(aim+bow*(1.0-out),2,178)*side
				var p:=Vector2.UP.rotated(deg_to_rad(deg))*r*top
				if layout==Stick.FACING: p=Vector2(-p.y,p.x)
				s.observe(p,false)
				var a:int=s.sample(p)
				if a>=0: got.append(a)
			good+=int(got.size()>0 and got[0]==kind)
			more+=maxi(0,got.size()-1)
		check(good>=1455,"%s: only %d of 1500 sloppy flicks gave the punch that was meant"%[Stick.LAYOUTS[layout],good])
		check(more<=6,"%s: %d punches nobody asked for"%[Stick.LAYOUTS[layout],more])

func facing_suite():
	var s=Stick.new()
	s.layout=Stick.FACING
	# On the left of the screen, looking right.
	s.reset()
	check(flick(s,90)==[0],"Towards them is a straight")
	check(flick(s,0)==[2] and flick(s,180)==[3],"Across is a hook with the hand on that side")
	check(flick(s,-110)==[5] or flick(s,-70)==[4],"Away is an uppercut")
	# From the other corner everything is the other way round.
	s.face=-1
	s.reset()
	check(flick(s,-90)==[0],"Towards them from the right corner")
	check(flick(s,0)==[3] and flick(s,180)==[2],"Hooks from the right corner")

# One stroke of a thumb: out to an angle, round to another, and back. The pad
# reports every few milliseconds, the game looks once per tick.
func stroke(s,rng,from:float,to:float,ticks:int,home:=true,drift:=0.06,cut:=0.0) -> Array:
	var got:=[]
	var line:=[]
	var a0:=deg_to_rad(from)
	var a1:=deg_to_rad(to)
	for k in 6: line.append(Vector2.UP.rotated(a0+rng.randf_range(-drift,drift))*(k+1)/6.0*0.95)
	var n:=ticks*3
	for k in n:
		var t:=(k+1.0)/n
		line.append(Vector2.UP.rotated(lerpf(a0,a1,t))*(0.95-cut*sin(PI*t)+rng.randf_range(-drift,drift)*0.5))
	if home:
		var end:Vector2=line.back()
		for k in 5: line.append(end*(1.0-(k+1)/5.0))
	line.append(line.back())
	for k in line.size():
		s.observe(line[k],false)
		if k%3==2 or k==line.size()-1:
			var a:int=s.sample(line[k])
			if a>=0: got.append(a)
	return got

func shapes_suite():
	var rng:=RandomNumberGenerator.new()
	rng.seed=11
	var s=Stick.new()
	check(s.layout==Stick.TPC,"Drawn punches are the default")
	for deg in [-50,-35,-20,-5,0,5,20,35,50]:
		check(flick(s,deg)==[1 if deg>=8 else 0],"Drawn: straight at %d gave %s"%[deg,flick(s,deg)])
	check(flick(s,-12,0.66)==[0],"Drawn: light jab")
	var right:=0
	var all:=0
	var wrong:={}
	for n in 600:
		var side:int=1 if n%2 else -1
		var ticks:=rng.randi_range(2,16)
		var hook:bool=n%4<2
		var from:=(rng.randf_range(78,112) if hook else rng.randf_range(150,182))*side
		var to:=(rng.randf_range(0,42) if hook else rng.randf_range(20,95))*side
		var want:=(2 if hook else 4)+int(side>0)
		var got:=stroke(s,rng,from,to,ticks,true,0.09,rng.randf_range(0,0.28))
		all+=1
		if got==[want]: right+=1
		else: wrong["%d->%s"%[want,got]]=wrong.get("%d->%s"%[want,got],0)+1
	print("Shapes: ",right," of ",all," ",wrong)
	check(right>=all*0.98,"Shapes come out as drawn: %d of %d"%[right,all])
	# Held half way, the boxer loads. Let go and nothing is thrown.
	for deg in [90,-90,170,-170]:
		s.reset()
		var dir:=Vector2.UP.rotated(deg_to_rad(deg))
		for k in 12:
			s.observe(dir*minf(1,k*0.4),false)
			check(s.sample(dir*minf(1,k*0.4))<0,"Loading throws nothing")
		check(s.loading()==(2 if absi(deg)==90 else 4)+int(deg>0),"Loaded %d at %d"%[s.loading(),deg])
		for k in 4:
			s.observe(dir*(0.6-k*0.2),false)
			check(s.sample(dir*(0.6-k*0.2))<0,"Let go is a feint")
		check(s.loading()==-1,"Nothing loaded after letting go")
	# Jab, then slide to the side and draw the hook, all along the rim.
	s.reset()
	var got:=[]
	for deg in [-20,-20,-40,-70,-92,-92,-70,-48,-20,10,40,72,95,95,70,45,20]:
		var p:=Vector2.UP.rotated(deg_to_rad(deg))
		s.observe(p,false)
		var a:int=s.sample(p)
		if a>=0: got.append(a)
	check(got==[0,2,3],"Jab, left hook, right hook in one line: %s"%[got])

func layouts_suite():
	var game=load("circuit.gd").new()
	check(game.layouts==[Stick.TPC,Stick.TPC],"The game starts on drawn punches: %s"%[game.layouts])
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
	shapes_suite()
	thumb_suite()
	facing_suite()
	layouts_suite()
	latency_suite()
	print("Controls failures: ",failures)
	quit(1 if failures else 0)
