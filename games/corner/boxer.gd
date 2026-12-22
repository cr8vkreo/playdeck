extends RefCounted

# Original trial settings in ticks at 60 Hz.
const WIND = [7, 14]
const END = [22, 36]
const COST = [12, 23]
const DAMAGE = [7, 15]
const LOW = Vector2(137, 187)
const HIGH = Vector2(1143, 647)
var pos: Vector2
var velocity := Vector2.ZERO
var facing: Vector2
var health := 100
var energy := 100.0
var guarding := false
var punch := 0
var tick := -1
var spent := false
var stun := 0
var flash := 0
var result := ""
var message_time := 0

func _init(x: float):
	pos = Vector2(x,417)
	facing = Vector2.RIGHT if x < 640 else Vector2.LEFT

func step(other, motion: Vector2, attack: int, block: bool):
	flash = maxi(0,flash-1)
	message_time -= 1
	if tick >= 0:
		tick += 1
		if tick >= END[punch]:
			tick = -1
	guarding = false
	if stun > 0:
		stun -= 1
	elif tick < 0:
		facing = pos.direction_to(other.pos)
		guarding = block and energy >= 5
		if attack >= 0 and not guarding and energy >= COST[attack]:
			punch = attack
			energy -= COST[punch]
			tick = 0
			spent = false
		else:
			energy = minf(100,energy + (0.13 if guarding else 0.38))
	if stun == 0:
		var speed := 88 if guarding or tick >= 0 else 240
		velocity = velocity.move_toward(motion.limit_length()*speed, 32)
	else:
		velocity *= 0.84
	pos = (pos + velocity/60).clamp(LOW,HIGH)

func glove(hand: int) -> Vector2:
	var offset := Vector2(29, 14 if guarding else 27)
	if hand == punch and tick >= 0:
		var extension := clampf(minf(float(tick)/WIND[punch],float(END[punch]-tick)/(END[punch]-WIND[punch]-4)),0,1)
		offset = offset.lerp(Vector2(94+hand*12,4),extension)
	offset.y *= 1 if hand else -1
	return pos + offset.rotated(facing.angle())

func connects(other) -> bool:
	return not spent and tick >= WIND[punch] and tick < WIND[punch]+5 and glove(punch).distance_to(other.pos) <= 44

func receive(attacker):
	attacker.spent = true
	var heavy: int = attacker.punch
	var blocked: bool = guarding and energy >= 10+heavy*7
	if blocked:
		energy -= 10+heavy*7
	else:
		health = maxi(0,health-DAMAGE[heavy])
		tick = -1
		stun = 7+heavy*5
		guarding = false
	velocity = attacker.pos.direction_to(pos)*(130 if blocked else 340+heavy*180)
	flash = 6
	result = "BLOCK" if blocked else "-%d" % DAMAGE[heavy]
	message_time = 24
