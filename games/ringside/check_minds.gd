extends SceneTree
# Loading and feints, taunts, sore spots, how the punches flow, and fighters
# set by hand. Run: bash tests/ringside.sh check_minds
const F=preload("fighter.gd")
const REST=[Vector3.ZERO,-1,0]
var failures:=0
var r

func _initialize():
	call_deferred("run")

func check(ok:bool,what:String):
	if not ok:
		push_error(what)
		failures+=1

func bout(gap:=0.9,feel:=0):
	r.circuit.feel=feel
	r.start_match(2,false)
	r.active=true
	r.a.position=Vector3(-gap,0,0)
	r.b.position=Vector3.ZERO

func step(x=REST,y=REST):
	r.simulate(x,y)
	r.present()

func flag(kind:int) -> int:
	return (kind-1)*F.LOAD

# Ticks from the command to the glove landing, and the damage done.
func throw(kind:int,held:int) -> Array:
	bout()
	for t in held: step([Vector3.ZERO,-1,flag(kind)])
	for t in 40:
		step([Vector3.ZERO,kind if t==0 else -1,0])
		if r.b.notice==26: return [t,r.b.last_damage,r.b.impact]
	return [99,0,0.0]

func loading():
	for kind in [2,3,4,5]:
		var plain:=throw(kind,0)
		var quick:=throw(kind,8)
		var full:=throw(kind,50)
		check(plain[0]<40 and quick[0]<plain[0]-2,"Loaded %d leaves sooner: %s %s"%[kind,plain,quick])
		check(full[2]>quick[2]*1.05,"Held longer it lands harder: %s %s"%[quick,full])
	bout()
	var home:Vector3=r.a.glove(1)
	for t in 12: step([Vector3.ZERO,-1,flag(3)])
	check(r.a.glove(1).distance_to(home)>0.12,"The other corner can see it: %.3f"%r.a.glove(1).distance_to(home))
	check(r.a.tick<0,"Loading is not a punch")
	step()
	check(r.a.fake>0,"Letting go is a feint")
	var last:Vector3=r.a.glove(1)
	var jump:=0.0
	for t in 30:
		step()
		jump=maxf(jump,last.distance_to(r.a.glove(1)))
		last=r.a.glove(1)
	check(jump<0.09 and last.distance_to(home)<0.05,"The hand drifts back: %.3f"%jump)
	# From the load into the punch without a jump.
	for kind in [2,3,4,5]:
		bout(1.4)
		for t in 20: step([Vector3.ZERO,-1,flag(kind)])
		last=r.a.glove(kind%2)
		jump=0.0
		for t in 4:
			step([Vector3.ZERO,kind if t==0 else -1,0])
			jump=maxf(jump,last.distance_to(r.a.glove(kind%2)))
			last=r.a.glove(kind%2)
		check(r.a.tick>0 and jump<0.24,"Load runs on into punch %d: %.3f"%[kind,jump])
	bout()
	var gas:float=r.a.gas
	for t in 140: step([Vector3.ZERO,-1,flag(2)])
	check(r.a.gas<gas-4,"Standing there loaded costs breath")
	bout()
	for t in 10: step([Vector3.ZERO,-1,flag(2)|F.BLOCK])
	check(r.a.cock_kind<0 and r.a.guard,"The guard comes first")

func taunts():
	bout(1.5)
	r.a.gas=60
	step([Vector3.ZERO,-1,F.TAUNT])
	check(r.a.taunt>0,"A taunt starts")
	for t in 24: step([Vector3.ZERO,-1,F.TAUNT])
	check(r.a.taunt_pose>0.95 and r.a.glove(0).y<1.0 and r.a.glove(1).y<1.0,"Hands down")
	for t in 40: step([Vector3.ZERO,-1,F.TAUNT])
	check(r.a.taunt==0,"One press, one taunt")
	bout(1.5)
	step([Vector3.ZERO,-1,2*F.TAUNT])
	for t in 10: step()
	step([Vector3.ZERO,-1,F.BLOCK])
	check(r.a.taunt==0,"The guard ends it at once")
	# Somebody bites and misses.
	var opened:=false
	bout(1.42)
	step(REST,REST)
	step([Vector3.ZERO,-1,F.TAUNT])
	for t in 60:
		step(REST,[Vector3.ZERO,1 if t==2 else -1,F.POWER if t==2 else 0])
		opened=opened or r.a.opening>0
		if r.a.notice==26: break
	check(opened or r.a.notice>0,"A swing at a taunt either lands or opens them up")

func sore_spots():
	bout()
	r.b.soft=1
	r.b.sore[F.HEAD_RIGHT]=0.0
	var first:=0
	var late:=0
	for n in 12:
		r.b.hp=100
		r.b.vital=100
		r.b.rocked=0
		r.b.shock=0
		r.a.gas=100
		r.a.work=0
		r.a.position=Vector3(-0.9,0,0)
		r.b.position=Vector3.ZERO
		r.a.rush=0
		r.a.arm_effort.fill(0.0)
		for t in 60:
			step([Vector3.ZERO,2 if t==0 else -1,0])
			if r.count_ticks: break
		if n==0: first=r.b.last_damage
		late=r.b.last_damage
		if r.b.sore[F.HEAD_RIGHT]>1.0 and n>0: break
	check(r.b.sore[F.HEAD_RIGHT]>=1.0,"The same spot gets sore: %.2f"%r.b.sore[F.HEAD_RIGHT])
	check(r.b.sore[F.RIBS_LEFT]==0.0 and r.b.sore[F.HEAD_LEFT]==0.0,"Nothing else does")
	bout()
	r.b.sore[F.HEAD_RIGHT]=1.2
	for t in 40:
		step([Vector3.ZERO,2 if t==0 else -1,0])
		if r.b.notice==26: break
	check(r.b.last_damage>first and r.b.tender>0,"A sore spot hurts more: %d then %d"%[first,r.b.last_damage])
	for i in 2: check(r.overlay.corner_talk(i).length()>10,"The corner has something to say")

func flow():
	# Mash one jab every nine ticks for ten seconds.
	var count:=[0,0,0]
	for feel in 3:
		bout(1.0,feel)
		var least:=100.0
		for t in 600:
			r.a.position=Vector3(-1.0,0,0)
			r.b.position=Vector3.ZERO
			for v in ["hp","vital"]: r.b.set(v,100.0)
			for v in ["rocked","shock"]: r.b.set(v,0)
			step([Vector3.ZERO,[0,1,2,3][(t/9)%4] if t%9==0 else -1,0])
			if r.a.tick==0: count[feel]+=1
			least=minf(least,r.a.gas)
		if feel==1: check(least>88,"Endless never tires")
		if feel==0: check(least<95,"Boxing does: %.1f"%least)
	print("Punches thrown in ten seconds of mashing: ",count)
	check(count[0]<=30 and count[1]<=32 and count[2]>count[0]*1.2,"Boxing has a limit and a brawl does not: %s"%[count])

func by_hand():
	var W=r.Roster.W
	var look:Array=W.STARTERS[0].duplicate()
	for i in 4: look[W.POWER+i]=5
	look[W.BEST]=2
	look[W.SOFT]=2
	r.Roster.made[18]=W.fighter("TEST",look)
	r.Roster.apply(r.a,18)
	check(r.a.hand_speed==2 and r.a.power_rating>1.1 and r.a.gift==1 and r.a.soft==2,"Values set by hand reach the ring")
	check(r.Roster.card(18).pips==[5,5,5,5] and r.Roster.card(0).pips==[3,3,3,3] and W.PLANS[0][0]==[3,3,3,3],"And the card, nobody else's")
	var old:Array=W.STARTERS[0].slice(0,W.POWER)
	check(W.accept({name="OLD",look=old}).look.size()==W.OPTIONS.size(),"Fighters from before still load")
	var ticks:=[]
	for speed in [1,5]:
		look[W.HANDS]=speed
		look[W.BEST]=0
		r.Roster.made[18]=W.fighter("TEST",look)
		r.Roster.apply(r.a,18)
		r.a.reset_state()
		ticks.append(r.a.wind())
	check(ticks[0]>ticks[1]+2,"Fast hands are fast: %s"%[ticks])

func run():
	r=load("res://Ring.tscn").instantiate()
	r.circuit.path=""
	root.add_child(r)
	loading()
	taunts()
	sore_spots()
	flow()
	by_hand()
	print("Mind games failures: ",failures)
	quit(1 if failures else 0)
