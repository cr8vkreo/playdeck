extends SceneTree
# Every fighter's edge does what the select page says, and so does the answer.
# Run: bash tests/ringside.sh check_edges
const G = preload("edges.gd")
const R = preload("roster.gd")
var failures := 0
var ring
var a
var b

func _initialize():
	call_deferred("run")

func check(ok:bool,what:String):
	if not ok:
		push_error(what)
		failures+=1

func fresh(mine:=-1,theirs:=-1):
	ring.start_match(0,false)
	ring.reset()
	ring.active=true
	a=ring.a
	b=ring.b
	for f in [a,b]:
		R.neutral(f)
		f.guard_roll.seed=5
	a.edge=mine
	b.edge=theirs
	place(0.45)

func place(gap:float):
	a.position=Vector3(-gap,0,0)
	b.position=Vector3(gap,0,0)

func still(n:int,mine:=0,theirs:=0,hold:=true):
	for t in n:
		if hold: place(0.45)
		a.step(b,Vector3.ZERO,-1,mine)
		b.step(a,Vector3.ZERO,-1,theirs)
		both()

func both():
	a.track(b)
	b.track(a)
	G.step(a,b)
	G.step(b,a)

# One punch from a. Gives damage, ticks until it lands and the impact.
func throw(kind:int,flags:=0,guard:=0,gap:=0.45) -> Dictionary:
	var was:int=a.sequence
	for t in 70:
		place(gap)
		a.step(b,Vector3.ZERO,kind if t==0 else -1,flags)
		b.step(a,Vector3.ZERO,-1,guard)
		place(gap)
		both()
		if a.sequence!=was and a.contact(b):
			b.take_hit(a)
			var out:={damage=b.last_damage,at=t,impact=b.impact,event=b.event,push=b.impulse.length()}
			while a.tick>=0 or b.stun>0: still(1,0,guard)
			return out
	while a.tick>=0: still(1)
	return {damage=0,at=99,impact=0.0,event="",push=0.0}

func gain(edge:int,kind:=1,before:=Callable(),flags:=0) -> Array:
	fresh(-1)
	if before: before.call()
	var plain:=throw(kind,flags)
	fresh(edge)
	if before: before.call()
	return [plain,throw(kind,flags)]

func run():
	ring=load("res://Ring.tscn").instantiate()
	ring.circuit.path=""
	root.add_child(ring)
	ring.set_physics_process(false)
	ring.fx.silenced=true
	var seen:={}
	for index in R.line():
		var c:Dictionary=R.card(index)
		check(c.edge>=0 and c.edge<G.LIST.size(),"%s has an edge"%c.name)
		if not R.mine(index):
			check(not seen.has(c.edge),"%s has one of their own"%c.name)
			seen[c.edge]=true
	check(seen.size()==G.LIST.size(),"every edge belongs to somebody")
	for row in G.LIST: check(row.size()==3 and row[1].length()<75 and row[2].length()<75,"%s is told in one line"%row[0])
	# Second wind: once, and only when badly hurt.
	fresh(G.WIND)
	a.gas=5; a.hp=30; a.vital=30
	still(1)
	check(a.gas>95 and a.lit,"second wind comes")
	still(500)
	a.gas=5
	still(2)
	check(a.gas<20 and not a.lit,"and only once")
	ring.next_round()
	a.gas=5; a.hp=30; a.vital=30
	still(2)
	check(a.gas<20,"in the whole fight")
	# Short fuse.
	fresh(-1,G.FUSE)
	throw(1); throw(1)
	check(b.heat>0.3,"clean shots heat him up")
	still(480)
	check(b.heat==0.0,"and he cools down")
	var two:=gain(G.FUSE,1,func(): a.heat=1.0)
	check(two[1].damage>two[0].damage,"hot is harder")
	# Wet dock: off a step, not with sore ribs.
	var hop:=func(): still(12,a.SIDE_UP)
	two=gain(G.DOCK,1,hop)
	check(two[1].at<two[0].at and two[1].damage>two[0].damage,"a step loads the punch %s"%[two])
	two=gain(G.DOCK,1,func():
		a.sore[3]=1.0
		still(12,a.SIDE_UP))
	check(two[1].at==two[0].at,"sore ribs take it away")
	# Rib work.
	fresh(G.RIBS)
	throw(1,a.LEAN)
	var gas:float=b.gas
	fresh(-1)
	throw(1,a.LEAN)
	check(gas<b.gas-1.0,"body shots take the breath")
	# Patience.
	two=gain(G.WAIT,1,func(): still(130))
	check(two[1].damage>two[0].damage,"waiting pays")
	fresh(-1,G.WAIT)
	still(130)
	check(b.lit,"ready")
	throw(0,0,b.BLOCK)
	check(not b.lit,"a jab on the gloves starts it again")
	# Last word.
	fresh(G.WORD)
	for k in [0,1,2]: throw(k)
	check(a.lit,"three different ones %s"%a.heat)
	throw(0,0,b.BLOCK)
	fresh(G.WORD)
	for k in [0,1]: throw(k)
	throw(2,0,b.BLOCK)
	check(a.heat<0.5,"a block ends the count")
	fresh(G.WORD)
	for k in 3: throw(0)
	check(a.heat<0.5,"the same one does not count")
	# Champion's heart.
	var gone:=[]
	for e in [-1,G.HEART]:
		fresh(e)
		a.rock_total=300; a.rocked=300
		var t:=0
		while a.rocked>0:
			still(1)
			t+=1
		gone.append(t)
	check(gone[1]<gone[0]*0.75,"back on the feet sooner %s"%[gone])
	# Shoulder roll.
	fresh(-1,G.ROLL)
	still(20,0,b.BLOCK)
	throw(1,0,b.BLOCK)
	check(b.event in ["BLOCK","PUMP"],"it was blocked")
	fresh(G.ROLL)
	a.edge_age=30
	var quick:=throw(1)
	fresh(-1)
	check(quick.at<throw(1).at,"a blocked one is answered sooner")
	# Storm.
	two=gain(G.STORM,1,func(): still(2))
	check(two[1].at<two[0].at and two[1].damage>=two[0].damage,"quick at the bell")
	two=gain(G.STORM,1,func(): still(1000))
	check(two[1].at>two[0].at,"slow when it clears")
	# Step inside: a jab does not stop the punch, a hook does.
	for pair in [[0,true],[2,false]]:
		fresh(-1,G.STONE)
		b.tick=1
		b.kind=1
		b.spent=false
		a.kind=pair[0]
		a.root=-1
		a.wild=false
		b.take_hit(a)
		check((b.tick>=0)==pair[1],"punch %d through his own"%pair[0])
	# Blind side.
	fresh(-1,G.BLIND)
	for e in [G.BLIND,-1]:
		b.edge=e
		a.kind=1; a.near_miss=true; a.spent=false; a.wild=false
		a.tick=a.wind()+3
		b.tick=-1; b.stun=0; b.guard=false
		check(a.escaped(b) and b.opening==b.OPENING+(12 if e==G.BLIND else 0),"open for longer")
	# Deep lungs: landing is cheap, air is dear.
	var left:=[]
	for e in [-1,G.LUNGS]:
		for gap in [0.45,1.4]:
			fresh(e)
			a.engine=0.0
			a.gas=50.0
			throw(2,0,0,gap)
			left.append(a.gas)
	check(left[2]>left[0]+1.2 and left[3]<left[1]-2.0,"landing is cheap and air is dear %s"%[left])
	# The bait.
	fresh(-1,G.BAIT)
	a.kind=8; a.root=2; a.wild=true; a.spent=false
	a.tick=a.wind()+3
	G.step(b,a)
	check(b.opening>0,"a wild miss is a counter")
	# Timber.
	var arms:=[]
	for e in [-1,G.TIMBER]:
		fresh(e)
		still(20,0,b.BLOCK)
		b.hp=60.0; b.vital=60.0
		throw(1,a.POWER,b.BLOCK)
		arms.append(b.strength)
	check(arms[1]<arms[0],"through the gloves %s"%[arms])
	# Ring general.
	fresh(G.RING)
	still(80)
	check(a.heat==0.0,"nobody holds the middle at the same distance")
	for t in 80:
		a.position=Vector3(0.1,0,0); b.position=Vector3(1.2,0,0)
		both()
	check(a.lit,"the middle is his")
	for t in 80:
		a.position=Vector3(1.6,0,0); b.position=Vector3(0.6,0,0)
		both()
	check(not a.lit,"until he is pushed off")
	# Warm up.
	fresh(G.WARM)
	var cold:=throw(1)
	fresh(G.WARM)
	a.edge_long=1.0
	still(1)
	var warm:=throw(1)
	check(warm.damage>cold.damage and warm.at<cold.at,"better with time")
	a.go_down()
	check(a.edge_long<0.4,"a knockdown cools it")
	# Showtime.
	fresh(G.SHOW)
	still(a.TAUNT_TIME+4,a.TAUNT)
	check(a.lit,"a finished taunt")
	var big:=throw(1)
	still(80)
	check(big.damage>throw(1).damage and not a.lit,"is one big punch")
	fresh(-1,G.SHOW)
	still(20,0,b.TAUNT)
	throw(1,0,b.TAUNT)
	still(30)
	check(not b.lit,"unless she gets hit")
	# Long memory.
	fresh(-1,G.MEMORY)
	var first:=throw(1)
	still(80)
	var again:=throw(1)
	still(80)
	throw(2)
	still(80)
	check(again.damage<first.damage*0.9 and throw(1).damage>again.damage,"the same one twice")
	# Off beat.
	two=gain(G.BEAT,1,func(): still(12,a.FEINT))
	check(two[1].at<two[0].at,"early after a feint")
	# Heavy cargo.
	var moved:=[]
	for pair in [[-1,-1],[G.CARGO,-1],[-1,G.CARGO]]:
		fresh(pair[0],pair[1])
		moved.append(throw(3).push)
	check(moved[1]>moved[0] and moved[2]<moved[0]*0.6,"weight %s"%[moved])
	# No way out.
	fresh(G.WALL)
	for t in 40:
		a.position=Vector3(1.4,0,0); b.position=Vector3(2.3,0,0)
		both()
	check(a.lit,"with their back to the ropes")
	for t in 40:
		place(0.45)
		both()
	check(not a.lit,"and not in the middle")
	print("Edges failures: ",failures)
	quit(failures)
