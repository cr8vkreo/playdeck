extends RefCounted
const F=preload("fighter.gd")
# Both axes are relative to the boxer. +X is toward the opponent.
const STEPS=[F.ADVANCE,F.RETREAT,F.SIDE_UP,F.SIDE_DOWN]
var down:=-1
var age:=0
var last:=-1
var gap:=100
var arc:=false
var consumed:=false
var heavy:=0
var push:=0
var chord:=false

func reset():
	down=-1
	last=-1
	gap=100
	heavy=0
	push=0
	chord=false
	consumed=false
	arc=false

func direction(v:Vector2) -> int:
	if absf(v.x)>absf(v.y): return 0 if v.x>0 else 1
	return 3 if v.y>0 else 2

func motion(v:Vector2,analog:bool,attack:int,outside:bool) -> int:
	var radius:=v.length()
	gap+=1
	if radius<0.34:
		var step:=0
		if down>=0 and not consumed and age<=8:
			last=down
			gap=0
			if analog: step=STEPS[down]
		down=-1
		return step
	if down<0:
		if radius<0.74: return 0
		down=direction(v)
		age=0
		arc=false
		consumed=last==down and gap<=14
		last=-1
		if consumed: return STEPS[down]
	age+=1
	# A circular weave must pass through the diagonal without recentering.
	if down>=2 and age<=16 and not consumed:
		var lateral:=v.y*(-1 if down==2 else 1)
		if v.x>0.28 and lateral>0.28: arc=true
		if arc and v.x>0.72 and absf(v.y)<0.33:
			consumed=true
			return F.WEAVE_STEP | (F.ROLL_LEFT if down==2 else F.ROLL_RIGHT)
	if attack>=0 and not consumed:
		if v.x>0.58 and outside:
			consumed=true
			return F.ADVANCE
		if v.x< -0.7 and age<=7:
			consumed=true
			return F.RETREAT
	return 0

func sample(v:Vector2,flags:int,attack:int,analog:bool,outside:bool) -> int:
	var result:=0
	var power:=bool(flags & F.POWER)
	var shoving:=bool(flags & F.PUSH)
	if power and shoving:
		if not chord: result=F.CLINCH
		chord=true
		heavy=0
		push=0
	elif chord:
		if not power and not shoving: chord=false
	else:
		# Give the second trigger three ticks to complete a clinch.
		if shoving: push+=1
		if push==4 or (not shoving and push>0 and push<4): result=F.PUSH
		if not shoving: push=0
		if power:
			heavy+=1
			if attack>=0 or flags & F.BLOCK: heavy=100
		else:
			if heavy>0 and heavy<=9 and attack<0 and not shoving: result=F.FEINT
			heavy=0
	# Keep circular gestures available while covering. Filter out hops,
	# so shifting weight while blocking never becomes a quick step.
	if flags&F.BLOCK and not (result or flags&(F.ROLL_LEFT|F.ROLL_RIGHT|F.PUSH)):
		last=-1
		var turn:=motion(v,false,-1,false)
		return turn&(F.ROLL_LEFT|F.ROLL_RIGHT)
	if flags & (F.PLANTED_PUNCH|F.LEAN|F.ROLL_LEFT|F.ROLL_RIGHT|F.PUSH) or result:
		down=-1
		last=-1
		return result
	return motion(v,analog,attack,outside)
