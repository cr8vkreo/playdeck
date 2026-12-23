extends RefCounted

# Angles are measured from twelve o'clock on either half of the stick.
# Facing is Classic turned towards the other boxer: at them is a straight,
# across is a hook with the hand on that side, away is an uppercut.
enum { FSPC, TPC, CLASSIC, FACING }
const LAYOUTS = ["12 PUNCHES","DRAW IT","FLICKS","FACING  (BETA)"]
const NAMES = ["Straight","Hook","Uppercut","Flared straight","Overhand","Hookercut"]
# Classic: three wide lanes per side. Anything in the upper third is a
# straight, the side is a hook and the lower third an uppercut.
const CLASSIC_EDGES = [55,128]
const CLASSIC_START = 0.52
const ROLL_SWITCH = 0.5
const SECTORS = [0,6,8,2,10,4]
const EDGES = [21,37,65,111,145,181]
const NEUTRAL = 0.42
const START = 0.62
# A thumb bends on its way out, so a punch is named by where the stick ends
# up, not by where it crosses the line. A clear flick is called at once, one
# that is still travelling or lands next to an edge gets two ticks at most.
const SURE = 0.84         # this far out the direction is final
const STILL = 0.07        # it stopped growing
const WAIT = 2
const CLEAR = 7.0         # degrees from an edge that are beyond doubt
var layout := TPC
var face := 1             # which way the boxer looks on the screen, for Facing
var last_hand := -1
var locked := false
var peak:=Vector2.ZERO
var sweep := -1
var hand := 0
var was := 0.0            # how far out it was a tick ago
var waited := 0
var valley := 1.0         # how far it has come back since the last punch
var thrown := Vector2.ZERO
var lane := -1
var dwell := 0

func reset(wait_for_center:=false):
	peak=Vector2.ZERO
	locked=wait_for_center
	if not wait_for_center: last_hand=-1
	sweep=-1
	was=0.0
	waited=0
	valley=1.0
	lane=-1
	dwell=0
	shape=0
	least=180.0
	furthest=Vector2.ZERO
	drawn=-1
	before=Vector2.ZERO
	trail.clear()

func select(option:int):
	layout=option
	reset(true)

static func describe(kind:int) -> String:
	return ("Right " if kind%2 else "Left ")+NAMES[kind>>1].to_lower()

func start_radius() -> float:
	return CLASSIC_START if wide() else START

func wide() -> bool:
	return layout>=CLASSIC

func turned(stick:Vector2) -> Vector2:
	return Vector2(stick.y,-stick.x)*face if layout==FACING else stick

static func angle_of(point:Vector2) -> float:
	return rad_to_deg(atan2(absf(point.x),-point.y))

# Give straight up a real lane. A few degrees of stick drift must not change
# a repeated lead jab into the slower rear straight.
static func hand_of(point:Vector2) -> int:
	return int(point.x>0 and angle_of(point)>=8.0)

func edges() -> Array:
	return CLASSIC_EDGES if wide() else EDGES.slice(0,5)

func named(point:Vector2) -> int:
	var angle:=angle_of(point)
	var n:=0
	for edge in edges(): n+=int(angle>=edge)
	return (n*2 if wide() else SECTORS[n])+hand_of(point)

# How far the direction is from being another punch, in degrees.
func margin(point:Vector2) -> float:
	var angle:=angle_of(point)
	var best:=90.0
	for edge in edges(): best=minf(best,absf(angle-edge))
	return best

func fire(point:Vector2) -> int:
	locked=true
	thrown=point
	last_hand=hand_of(point)
	valley=point.length()
	peak=Vector2.ZERO
	waited=0
	lane=-1
	dwell=0
	return named(point)

# Follows every movement of the stick, also those between two ticks: the
# furthest point of this stroke, and whether it came back since the last one.
# The spring does not have to reach the centre: well back and out again is a
# new punch, so repeated shots do not need a full reset of the thumb.
func observe(raw:Vector2, guarding:bool):
	if layout==TPC:
		# Still on its way as far as anybody knows: only a tick can tell.
		var got:=trace(raw,guarding,true)
		if got>=0: drawn=got
		return
	var point:=turned(raw)
	var radius:=point.length()
	if guarding:
		peak=Vector2.ZERO
		locked=radius>=NEUTRAL
		return
	if radius<NEUTRAL: locked=false
	elif locked:
		valley=minf(valley,radius)
		if valley<=thrown.length()*0.68 and radius>=valley+0.2 and radius>=start_radius(): locked=false
	if not locked and radius>=start_radius() and radius>peak.length(): peak=point

func sample(raw:Vector2, guarding:=false) -> int:
	if layout==TPC:
		var far:=raw.length()
		var got:=trace(raw,guarding,far>was+STILL)
		was=far
		if got<0: got=drawn
		drawn=-1
		trail.append(raw)
		if trail.size()>40: trail.remove_at(0)
		return got
	observe(raw,guarding)
	var stick:=turned(raw)
	var radius:=stick.length()
	var grew:=radius-was
	was=radius
	if guarding: return -1
	if peak!=Vector2.ZERO:
		var sure:=peak.length()>=SURE and margin(peak)>=CLEAR
		if sure or grew<STILL or waited>=WAIT: return fire(peak)
		waited+=1
		return -1
	if locked and radius>=0.72: return moved_over(stick)
	lane=-1
	dwell=0
	return -1

# Rolling along the rim from one punch into another: over the top from the
# jab to the cross, or down the side from a hook to an uppercut. It has to
# arrive and stay, passing through is not a punch.
func moved_over(stick:Vector2) -> int:
	var now:=named(stick)
	var over:=hand_of(stick)!=last_hand
	var far:=absf(stick.angle_to(thrown))>=deg_to_rad(34)
	if not wide() or now==named(thrown) or not far or (over and absf(stick.x)<ROLL_SWITCH and stick.y<0) or margin(stick)<(4.0 if over else 12.0):
		lane=-1
		dwell=0
		return -1
	dwell=dwell+1 if now==lane else 1
	lane=now
	return fire(stick) if dwell>=(2 if over else 3) else -1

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
	return shape+hand if layout==TPC and shape else -1
