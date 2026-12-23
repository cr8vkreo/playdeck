extends SceneTree
# Two-part health, stuns, over-extended punches, and a computer that tires.
# Run: bash tests/ringside.sh check_health
const F = preload("fighter.gd")
const C = preload("circuit.gd")
const REST = [Vector3.ZERO,-1,0]
var ring
var failures := 0

func _initialize():
	call_deferred("run")

func check(ok:bool,what:String):
	if not ok:
		push_error(what)
		failures+=1

func bout(gap:=0.9):
	ring.circuit.picks=[0,1]
	ring.start_match(2,false)
	ring.active=true
	ring.a.position=Vector3(-gap,0,0)
	ring.b.position=Vector3.ZERO
	for f in [ring.a,ring.b]: f.get_child(0).plant(f)

func throw(kind:int,flags:int,red:Array=REST,ticks:=40):
	for i in ticks:
		ring.simulate([Vector3.ZERO,kind if i==0 else -1,flags],red)
		ring.present()

func health_suite():
	bout()
	throw(1,0)
	var b=ring.b
	check(b.hp<100 and b.vital<100 and b.vital>b.hp,"A hit takes health and a smaller part for good %.2f %.2f"%[b.hp,b.vital])
	check((100-b.vital)<(100-b.hp)*0.4,"Most of a hit can come back")
	var lasting:float=b.vital
	for i in 900: ring.simulate(REST,REST)
	check(is_equal_approx(b.hp,lasting) and b.vital==lasting,"It comes back as far as it can and no further %.2f %.2f"%[b.hp,lasting])
	# A stun takes the part that was still coming back.
	bout()
	b.hp=60
	b.vital=90
	b.shock=5
	throw(1,0,REST,20)
	check(b.rocked>0,"Stunned")
	check(b.hp<55 and b.vital<74,"The stun took a chunk %.1f %.1f"%[b.hp,b.vital])
	var held:float=b.hp
	for i in 150: ring.simulate([Vector3.LEFT,-1,0],REST)
	check(b.rocked>60 and b.hp==held,"Still stunned after two and a half seconds, and nothing heals")
	ring.next_round()
	check(b.hp>held and b.hp<=b.vital and b.vital<80,"The stool brings back only what can come back")
	ring.start_match(2,true)
	check(b.vital==100,"Bare knuckle has no bar")

# Share of hooks that get through a held guard.
func leaks(stunned:bool) -> Array:
	var through:=0
	var chip:=0.0
	for n in 60:
		bout()
		ring.b.guard_roll.seed=n
		if stunned:
			ring.b.rocked=200
			ring.b.guard_pose=1.0
			ring.b.cover=1.0
		for i in 24: ring.simulate(REST,[Vector3.ZERO,-1,F.BLOCK])
		throw(1,0,[Vector3.ZERO,-1,F.BLOCK],24)
		through+=int(ring.b.event=="THROUGH GUARD")
		chip+=100-ring.b.hp
	return [through,chip/60]

func guard_suite():
	var steady:=leaks(false)
	var shaky:=leaks(true)
	print("computer or player, through guard steady ",steady," stunned ",shaky," of 60")
	check(steady[0]<6 and shaky[0]>12 and shaky[0]<50,"A stunned guard still works, badly")
	check(shaky[1]>steady[1]*2.0,"and costs more health")

func reach_suite():
	var seen:={"miss":0,"GRAZE":0,"WILD SHOT":0}
	var names:=[]
	for n in 120:
		bout(1.22+0.003*n)
		ring.a.guard_roll.seed=n
		var event:=""
		var wild:=false
		for i in 50:
			ring.simulate([Vector3.ZERO,3 if i==0 else -1,0],REST)
			ring.present()
			wild=wild or ring.a.wild
			if ring.b.notice==26: event=ring.b.event
			if ring.a.wild and not names.has(ring.a.kind): names.append(ring.a.kind)
		if not wild: continue
		if event=="": event="miss"
		seen[event]=seen.get(event,0)+1
	print("skill of a hook thrown from too far: ",seen)
	check(names==[9],"A missing hook opens up into the overhand %s"%[names])
	check(seen.miss>15 and seen["GRAZE"]>3 and seen["WILD SHOT"]>3,"Misses, grazes and lucky ones")
	# Missing costs time.
	var free:=[0,0]
	for far in 2:
		bout(1.34 if far else 0.9)
		ring.a.guard_roll.seed=8
		for i in 90:
			ring.simulate([Vector3.ZERO,3 if i==0 else -1,0],REST)
			if ring.a.tick>=0: free[far]=i
	check(free[1]>free[0]+6,"A wild miss takes longer to recover %s"%[free])
	# A jab from the outside is just a jab.
	bout(1.8)
	throw(0,0,REST,8)
	check(not ring.a.wild and ring.a.kind==0,"Measuring jab stays a jab")
	bout(0.9)
	throw(1,0,REST,9)
	check(not ring.a.wild,"A punch in range is never wild")

func computer_suite():
	ring.circuit.cleared=6
	var low:=[]
	for chapter in 6:
		ring.start_match(0,false,chapter)
		ring.active=true
		check(ring.b.engine<1 and ring.a.engine>1,"Story handicap")
		ring.b.gas=10
		var hands_down:=0
		var thrown:int=ring.circuit.thrown[1]
		ring.a.position=ring.b.position+Vector3(-0.95,0,0)
		for i in 80:
			ring.a.position=ring.b.position-ring.axis*0.95
			ring.simulate(REST,ring.cpu())
			hands_down+=int(not ring.b.guard and ring.b.tick<0)
		check(ring.circuit.winded and hands_down>20 and ring.circuit.thrown[1]==thrown,"Chapter %d takes a breather"%(chapter+1))
		low.append(hands_down)
	check(C.LEVEL.size()==6 and ring.circuit.LEVEL[0][0]<ring.circuit.LEVEL[5][0],"It gets harder")
	ring.circuit.cleared=0

func save_suite():
	var c=C.new()
	c.path="user://pace_test.cfg"
	for old in [[90,1,100],[75,1,80],[75,0,100],[60,1,60],[90,2,90]]:
		var cfg:=ConfigFile.new()
		cfg.set_value("career","speed",old[0])
		cfg.set_value("career","pace_v",old[1])
		cfg.save(c.path)
		c.speed=100
		c.restore()
		check(c.speed==old[2],"Saved pace %s became %d"%[old,c.speed])

func run():
	ring=load("res://Ring.tscn").instantiate()
	ring.circuit.path=""
	root.add_child(ring)
	health_suite()
	guard_suite()
	reach_suite()
	computer_suite()
	save_suite()
	print("Health failures: ",failures)
	quit(1 if failures else 0)
