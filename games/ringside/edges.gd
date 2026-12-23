extends RefCounted
# What makes each fighter worth picking. Everybody has one edge, and every edge
# has an answer the other corner can find. The effects are small numbers on
# purpose: an edge changes how you fight, it does not win the fight.
# Everything here runs inside the match, so both sides of an online one agree.
#   f.heat       0 to 1, how much of it is there right now
#   f.edge_age   ticks, what they mean is up to the edge
#   f.edge_long  is kept from round to round
#   f.hit, f.fast  what the punch on its way got from it
enum {WIND,FUSE,DOCK,RIBS,WAIT,WORD,HEART,ROLL,STORM,STONE,BLIND,LUNGS,BAIT,TIMBER,RING,WARM,CLEAN,SHOW,MEMORY,BEAT,CARGO,WALL}
# Name, what it does, how to beat it.
const LIST:=[
	["SECOND WIND","Once a fight, badly hurt, all the breath comes back.","It comes once. Make it come early, then go again."],
	["SHORT FUSE","Every clean shot taken makes the next ones hit harder.","Land one, step out and let it cool down."],
	["WET DOCK","Punches off a step are faster and harder.","Go to the ribs. Sore ribs take the step away."],
	["RIB WORK","Body shots take the breath and what cannot come back.","Step back when he bends. A miss down there is slow to fix."],
	["PATIENCE","The longer the hands wait, the harder the first one lands.","Touch the gloves with a jab. Any contact starts the wait again."],
	["LAST WORD","Three different punches in a row make the next one a big one.","Block one. The count goes back to nothing."],
	["CHAMPION'S HEART","Gets the legs back sooner than anybody when stunned.","Finish at once. Waiting only helps the champion."],
	["SHOULDER ROLL","A blocked head shot gives breath and a quick answer.","Go downstairs. The shoulder does not cover the body."],
	["STORM","Faster and harder for the first fifteen seconds of a round.","Move and cover early. The hands are slow when it clears."],
	["STEP INSIDE","Walks through jabs without stopping.","Jabs do not hold him. Hooks and uppercuts do."],
	["BLIND SIDE","A slipped punch leaves you open for longer.","Show one to make the head move, then hit the body."],
	["DEEP LUNGS","Punches that land cost much less.","Make them miss. Air costs half as much again."],
	["THE BAIT","Every wild swing that misses hands over a counter.","Stay in range and keep it short. Never reach."],
	["TIMBER","Power shots go through gloves and move you.","Do not block the big ones. Slip them, they are slow."],
	["RING GENERAL","Stronger and fresher while holding the middle.","Push him off the middle and stay on it."],
	["WARM UP","Slow at first, better with every minute.","Start fast. A knockdown sends it back to cold."],
	["UNTOUCHABLE","Never gets tired. Ever.","Ribs are the soft spot. Body shots add up, one by one."],
	["SHOWTIME","Finish a taunt and the next punch is a big one.","Hit her while she is talking and it is gone."],
	["LONG MEMORY","The same punch twice in a row hardly hurts.","Mix it up. Never throw the same one twice."],
	["OFF BEAT","A punch after a feint or a shown one comes early.","Do not bite on the show. Answer it with a jab."],
	["HEAVY CARGO","Hardly moves when hit, and sends you a long way.","Keep the ropes away from your back and work around him."],
	["NO WAY OUT","Hits harder and cheaper with you near the ropes.","Go sideways, not back. The middle takes it away."]]
# The first eighteen in roster order. The ones in fighters.json name theirs,
# and the fighters people make get one from their fight plan.
const OF_PLAN:=[WIND,DOCK,TIMBER,WORD,STONE,WALL,WAIT]

static func of(index:int,plan:=0,word:="") -> int:
	if index<18: return index
	for i in LIST.size():
		if LIST[i][0]==word: return i
	return OF_PLAN[plan]

static func far_out(f) -> float:
	return maxf(absf(f.position.x),absf(f.position.z))

# Once a tick, after both have moved. Only ever changes f.
static func step(f,foe):
	f.lit=false
	match f.edge:
		WIND:
			if f.edge_long==0.0 and f.hp<38.0 and f.rocked==0 and f.stun==0:
				f.edge_long=1.0
				f.heat=1.0
				f.gas=100.0
				f.work=0.0
				f.arm_effort=[0.0,0.0]
			f.heat=maxf(0.0,f.heat-1.0/420.0)
			if f.heat>0.0: f.gas=minf(100.0,f.gas+0.15)
		FUSE: f.heat=maxf(0.0,f.heat-1.0/300.0)
		DOCK:
			f.edge_age=maxi(0,f.edge_age-1)
			if f.hop==1 and f.sore[3]<0.7 and f.sore[4]<0.7: f.edge_age=30
			f.heat=f.edge_age/30.0
		WAIT:
			f.edge_age=f.edge_age+1 if f.tick<0 and f.stun==0 and f.rocked==0 else 0
			f.heat=clampf((f.edge_age-35)/70.0,0.0,1.0)
		WORD:
			f.edge_age=maxi(0,f.edge_age-1)
			if f.edge_age==0 or (f.tick==f.wind()+4 and not f.spent): f.heat=0.0
		HEART:
			f.lit=f.rocked>0
			if f.rocked>2 and f.rocked<f.rock_total and f.clock%2==0: f.rocked-=1
		ROLL:
			f.edge_age=maxi(0,f.edge_age-1)
			f.heat=f.edge_age/34.0
		STORM:
			f.edge_age+=1
			f.heat=1.0-smoothstep(780,960,f.edge_age)
		LUNGS:
			if f.tick==f.wind()+4 and not f.spent: f.gas=maxf(0.0,f.gas-f.effort(f.shot(),f.power)*0.5)
			f.lit=f.tick>=0 and f.spent
		BAIT:
			f.lit=f.opening>0
			if foe.wild and not foe.spent and foe.tick==foe.wind()+3 and f.tick<0 and f.stun==0 and f.opening==0: f.opening=f.OPENING
		RING:
			f.heat=move_toward(f.heat,1.0 if far_out(f)<0.95 and far_out(f)<far_out(foe) else 0.0,1.0/50.0)
			f.gas=minf(100.0,f.gas+0.02*f.heat)
		WARM:
			f.edge_long=minf(1.0,f.edge_long+1.0/7200.0)
			f.heat=f.edge_long
		CLEAN: f.lit=true
		SHOW:
			f.edge_age=maxi(0,f.edge_age-1)
			if f.taunt==1 and f.stun==0: f.edge_age=330
			f.heat=f.edge_age/330.0
		BEAT:
			f.edge_age=maxi(0,f.edge_age-1)
			if f.fake>0:
				f.edge_age=36
				f.edge_last=-1
			elif f.cock_kind>=0 and f.cock_age>6:
				f.edge_age=36
				f.edge_last=f.cock_kind
			f.heat=f.edge_age/36.0
		WALL: f.heat=move_toward(f.heat,1.0 if far_out(foe)>1.95 else 0.0,1.0/18.0)
	if f.heat>0.35 and f.edge not in [HEART,LUNGS,BAIT,CLEAN]: f.lit=f.edge!=WORD or f.heat>=1.0

# A punch leaves. What it takes along is settled now and not changed on the way.
static func swing(f):
	f.hit=1.0
	f.fast=0
	match f.edge:
		WIND:
			if f.heat>0.0: f.hit=1.08
		FUSE: f.hit=1.0+0.13*f.heat
		DOCK:
			if f.edge_age>0:
				f.hit=1.16
				f.fast=2
		WAIT:
			f.hit=1.0+0.26*f.heat
			f.edge_age=0
			f.heat=0.0
		WORD:
			if f.heat>=1.0:
				f.hit=1.30
				f.heat=0.0
		ROLL:
			if f.edge_age>0:
				f.hit=1.06
				f.fast=2
				f.edge_age=0
		STORM:
			f.hit=1.0+0.12*f.heat
			f.fast=1 if f.heat>0.5 else (-1 if f.edge_age<1800 else 0)
		BLIND: f.hit=1.10 if f.timed_counter else 1.0
		BAIT: f.hit=1.12 if f.timed_counter and f.shot() in [2,3] else 1.0
		RING: f.hit=1.0+0.06*f.heat
		WARM:
			f.hit=0.95+0.20*f.heat
			f.fast=1 if f.heat>0.6 else 0
		SHOW:
			if f.edge_age>0:
				f.hit=1.32
				f.edge_age=0
		BEAT:
			if f.edge_age>0 and f.kind!=f.edge_last:
				f.fast=3
				f.hit=1.05
				f.edge_age=0
		WALL:
			f.hit=1.0+0.06*f.heat
			f.gas=minf(100.0,f.gas+f.effort(f.kind,f.power)*0.2*f.heat)

# Somebody who misses downstairs has a long way back up.
static func late(f) -> int:
	return 7 if f.edge==RIBS and f.body and not f.spent and f.tick>f.wind()+3 else 0

# What is left of a punch on its way into f.
static func taken(f,other) -> float:
	if f.edge==CARGO: return 0.94
	return 0.78 if f.edge==MEMORY and f.edge_last==other.shot()+(20 if other.body else 0) else 1.0

# A jab that does not make him stop what he is doing.
static func walks_through(f,other) -> bool:
	return f.edge==STONE and other.shot()==0 and not other.power and not other.timed_counter and f.rocked==0 and f.hp>12.0

# After the punch of other reached f. blocked: it ended on the gloves.
static func landed(f,other,blocked:bool,damage:float):
	match f.edge:
		FUSE:
			if not blocked: f.heat=minf(1.0,f.heat+0.26)
		WAIT,WORD:
			f.edge_age=0
			f.heat=0.0
		ROLL:
			if blocked and not other.body:
				f.edge_age=34
				f.gas=minf(100.0,f.gas+3.0)
		SHOW:
			if not blocked:
				f.edge_age=0
				f.heat=0.0
		MEMORY: f.edge_last=other.shot()+(20 if other.body else 0)
		CARGO: f.impulse*=0.4
	match other.edge:
		RIBS:
			if other.body and not blocked:
				f.gas=maxf(0.0,f.gas-damage*0.55)
				if not f.bare: f.vital=maxf(f.hp,f.vital-damage*0.12)
		WORD:
			if blocked: other.heat=0.0
			elif other.edge_last!=other.shot():
				other.heat=minf(1.0,other.heat+0.34)
				other.edge_age=70
			other.edge_last=other.shot()
		LUNGS:
			if not blocked: other.gas=minf(100.0,other.gas+other.effort(other.shot(),other.power)*0.22)
		TIMBER:
			if blocked and other.power:
				f.strength=maxf(0.0,f.strength-14.0)
				f.impulse*=1.7
				if not f.bare: f.hurt(minf(maxf(0.0,f.hp-1.0),1.5*other.hit),0.0)
		CARGO: f.impulse*=1.2

# On the canvas.
static func fell(f):
	if f.edge==WARM: f.edge_long*=0.3
	elif f.edge!=WIND: f.heat=0.0
	f.edge_age=0 if f.edge!=STORM else f.edge_age
