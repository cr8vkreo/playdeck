extends RefCounted

# Drawing the punch: a flick up is a straight, a half circle from the side is
# a hook, a half circle from below is an uppercut. The side of the stick is the
# hand. This is the one way to punch with the stick, there is nothing to choose.
# Angles are measured from twelve o'clock on either half of the stick.
const NAMES = ["Straight","Hook","Uppercut","Flared straight","Overhand","Hookercut"]
const NEUTRAL = 0.42
const STILL = 0.07        # it stopped growing
var face := 1             # which way the boxer looks on the screen
var last_hand := -1
var locked := false
var sweep := -1
var hand := 0
var was := 0.0            # how far out it was a tick ago

func reset(wait_for_center:=false):
	locked=wait_for_center
	if not wait_for_center: last_hand=-1
	sweep=-1
	was=0.0
	shape=0
	least=180.0
	furthest=Vector2.ZERO
	drawn=-1
	before=Vector2.ZERO
	trail.clear()

static func describe(kind:int) -> String:
	return ("Right " if kind%2 else "Left ")+NAMES[kind>>1].to_lower()

static func angle_of(point:Vector2) -> float:
	return rad_to_deg(atan2(absf(point.x),-point.y))

# Give straight up a real lane. A few degrees of stick drift must not change
# a repeated lead jab into the slower rear straight.
static func hand_of(point:Vector2) -> int:
	return int(point.x>0 and angle_of(point)>=8.0)

# Also sees what the stick did between two ticks.
func observe(raw:Vector2, guarding:bool):
	var got:=trace(raw,guarding,true)
	if got>=0: drawn=got

func sample(raw:Vector2, guarding:=false) -> int:
	var far:=raw.length()
	var got:=trace(raw,guarding,far>was+STILL)
	was=far
	if got<0: got=drawn
	drawn=-1
	trail.append(raw)
	if trail.size()>40: trail.remove_at(0)
	return got

# ---- Drawn punches ---------------------------------------------------------
# Total Control. A flick up is a straight. A hook starts out to the side and
# comes round to the top, an uppercut starts low and sweeps up the side of the
# hand that throws it. While the shape is being drawn the boxer loads that
# punch, see loading(). Letting go half way throws nothing: that is a feint.
const FLICK := 56.0       # a flick inside this is a straight
const UNSURE := [44.0,68.0]
const BOTTOM := 134.0     # below this a shape is an uppercut
var shape := 0            # 0, 2 for a hook, 4 for an uppercut
var lowest := 0.0
var least := 0.0          # highest it has been since the last punch
var furthest := Vector2.ZERO
var drawn := -1           # seen between two ticks
var before := Vector2.ZERO
var trail := PackedVector2Array()

func trace(stick:Vector2,guarding:bool,growing:bool) -> int:
	var out:=-1
	if guarding:
		shape=0
		sweep=-1
		before=stick
		locked=stick.length()>=NEUTRAL
		return -1
	# Between two ticks a fast thumb covers a long way, so follow the line.
	var steps:=clampi(ceili(before.distance_to(stick)/0.16),1,14)
	for i in steps:
		var got:=draw(before.lerp(stick,(i+1.0)/steps),growing)
		if got>=0: out=got
	before=stick
	sweep=shape if shape else -1
	return out

func draw(point:Vector2,growing:bool) -> int:
	var radius:=point.length()
	# A shape may cut the corner a little. Without one this is the middle.
	if radius<(0.3 if shape else NEUTRAL):
		# A quick light flick is over before it was ever called.
		var flicked:=not locked and shape==0 and furthest.length()>=0.6 and angle_of(furthest)<=FLICK
		var tip:=furthest
		shape=0
		locked=false
		furthest=Vector2.ZERO
		if flicked:
			last_hand=hand_of(tip)
			return last_hand
		return -1
	var angle:=angle_of(point)
	if locked:
		# Over the top and down again starts the next shape, no need to centre.
		if radius<0.7: return -1
		least=minf(least,angle)
		if angle<UNSURE[1] or angle-least<23: return -1
		locked=false
	if shape==0:
		if radius>furthest.length(): furthest=point
		# A thumb bends on its way out: decide late, or when it stops.
		if radius<(0.72 if growing else 0.6): return -1
		if growing and radius<0.92 and angle>UNSURE[0] and angle<UNSURE[1]: return -1
		if angle<=FLICK: return done(hand_of(point))
		shape=2 if angle<BOTTOM else 4
		hand=int(point.x>0)
		lowest=angle
		return -1
	lowest=maxf(lowest,angle)
	if lowest>=BOTTOM+6: shape=4
	# Low down the hand is still open, it is the side the stick comes up on.
	if absf(point.x)>0.14 and (angle>BOTTOM-10 or shape==4): hand=int(point.x>0)
	if radius<0.5: return -1
	if shape==2 and (angle<=FLICK-2 or (lowest-angle>=40 and angle<=70)): return done(2+hand)
	if shape==4 and lowest-angle>=46 and angle<=118: return done(4+hand)
	return -1

func done(punch:int) -> int:
	shape=0
	locked=true
	least=180.0
	furthest=Vector2.ZERO
	last_hand=punch%2
	return punch

# The punch that is being drawn right now, or -1.
func loading() -> int:
	return shape+hand if shape else -1
