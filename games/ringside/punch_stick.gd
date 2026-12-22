extends RefCounted

# Angles are measured from twelve o'clock on either half of the stick.
enum { FSPC, TPC }
const NAMES = ["Straight","Hook","Uppercut","Flared straight","Overhand","Hookercut"]
const SECTORS = [0,6,8,2,10,4]
const EDGES = [21,37,65,111,145,181]
const NEUTRAL = 0.42
const START = 0.70
var layout := FSPC
var locked := false
var peak:=Vector2.ZERO
var sweep := -1
var hand := 0
var last_angle := 0.0
var passed_side := false
var age := 0

func reset(wait_for_center:=false):
	peak=Vector2.ZERO
	locked=wait_for_center
	sweep=-1
	passed_side=false
	age=0

func select(option:int):
	layout=option
	reset(true)

static func describe(kind:int) -> String:
	return ("Right " if kind%2 else "Left ")+NAMES[kind>>1].to_lower()

func fire(kind:int) -> int:
	locked=true
	return kind+hand

# SDL can deliver both the outward stroke and its return between physics
# ticks. Store the peak and neutral crossing. Evaluate the angle only once
# both axes have been updated. TPC sweep time stays in simulation ticks.
func observe(point:Vector2, guarding:bool):
	if layout!=FSPC: return
	var radius:=point.length()
	if guarding:
		peak=Vector2.ZERO
		locked=radius>=NEUTRAL
	elif radius<NEUTRAL:
		locked=false
	elif not locked and radius>=START and radius>peak.length():
		peak=point

func sample(stick:Vector2, guarding:=false) -> int:
	var saved:=peak
	peak=Vector2.ZERO
	if not guarding and saved!=Vector2.ZERO and stick.length()<START:
		var attack:=classify(saved,false)
		if stick.length()<NEUTRAL: reset()
		return attack
	return classify(stick,guarding)

func classify(stick:Vector2,guarding:bool) -> int:
	var radius:=stick.length()
	if radius<NEUTRAL:
		reset()
		return -1
	# A held parry must never turn into a punch when RB is released.
	if guarding: locked=true
	if locked: return -1
	var angle:=rad_to_deg(atan2(absf(stick.x),-stick.y))
	if sweep<0:
		if radius<START: return -1
		# Give straight up a real lane. A few degrees of stick drift must
		# not change a repeated lead jab into the slower rear straight.
		hand=int(stick.x>0 and angle>=8.0)
		if layout==FSPC:
			for i in SECTORS.size():
				if angle<EDGES[i]: return fire(SECTORS[i])
		if angle<=59: return fire(0)
		sweep=2 if angle<119 else 4
		last_angle=angle
		passed_side=sweep==2
		if angle>166: hand=-1
		return -1
	age+=1
	if hand<0 and absf(stick.x)>0.22: hand=int(stick.x>0)
	var wrong_side:=hand>=0 and absf(stick.x)>0.30 and hand!=int(stick.x>0)
	if age>20 or wrong_side or angle>last_angle+24 or radius<0.48:
		locked=true
		return -1
	if angle>=60 and angle<=113: passed_side=true
	last_angle=angle
	if angle<=39 and passed_side and hand>=0 and radius>=0.60:
		return fire(sweep)
	return -1
