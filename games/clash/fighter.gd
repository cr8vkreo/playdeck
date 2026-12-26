extends RefCounted
# One fighter: a list of states, sixty times a second. No nodes and no clock, so
# the same inputs always give the same fight. What is drawn is in body.gd.
const Moves = preload("moves.gd")
enum {IDLE, WALK, TURN, DASH, RUN, BRAKE, PIVOT, CROUCH, SQUAT, AIR, LAND, ATTACK, SHIELD, BLOCKED, UNSHIELD, ROLL, SPOT, DODGE, HELPLESS, GRAB, HOLD, THROW, HELD, HURT, TUMBLE, DOWN, GETUP, TECH, LEDGE, CLIMB, BROKEN, DIZZY, REBIRTH, DEAD, TAUNT, CLASH, LETGO, WALLED}
const NAMES := ["IDLE", "WALK", "TURN", "DASH", "RUN", "BRAKE", "PIVOT", "CROUCH", "JUMP SQUAT", "AIR", "LANDING", "ATTACK", "SHIELD", "SHIELD STUN", "SHIELD DROP", "ROLL", "SPOT DODGE", "AIR DODGE", "HELPLESS", "GRAB", "HOLDING", "THROW", "HELD", "HITSTUN", "TUMBLE", "DOWN", "GET UP", "TECH", "LEDGE", "LEDGE OPTION", "SHIELD BREAK", "DIZZY", "RESPAWN", "OUT", "TAUNT", "CLANK", "RELEASED", "WALL TECH"]
enum {A = 1, B = 2, JUMP = 4, GUARD = 8, Z = 16, TAUNTS = 32}
const TILT := 0.25
const FAR := 0.7
const SMASH := 0.8

var world
var seat := 0
var kit: Dictionary
var pos := Vector2.ZERO
var was := Vector2.ZERO
var v := Vector2.ZERO        # what the fighter does
var kv := Vector2.ZERO       # what was done to them
var face := 1
var ground := true
var plat := -1               # the thin platform stood on, -1 for solid floor
var state := IDLE
var t := 0
var lag := 0                 # landing lag, stun and other lengths of a state
var percent := 0.0
var stocks := 4
var hitlag := 0
var stun := 0
var kb := 0.0
var launch := {}             # waits for the end of the hitlag, so the stick can bend it
var safe := 0                # frames nothing can touch them
var jumps := 1
var fast := false
var hp := 60.0
var hard := 1.0              # how far the trigger is pressed
var tilt := Vector2.ZERO     # of the shield
var move := {}
var key := ""
var charge := 0
var charging := false
var struck := {}             # seat -> last hit number of this swing
var landed := false          # this swing touched somebody
var aim := 0.0
var stale: Array = []
var edge := -1               # the ledge held
var edge_wait := 0
var holds = null             # the one in this one's hands
var held_by = null
var grip := 0.0
var helpless_lag := 10
var drop := -1               # the platform being fallen through
var stored := 0              # wound up and kept: Haymaker, Orb
var step_no := 0             # of moves with several parts
var dir := Vector2.ZERO
var mines := 0
var air_time := 0
var hit_by := -1
var combo := 0
var armor_hit := false
var used_side := false
var hot := 0                 # frames a chilli still burns
var traps := 0
var note := ""               # the last technique, for training
var guard_at := 99

# Inputs
var stick := Vector2.ZERO
var c := Vector2.ZERO
var held := 0
var before := 0
var since := {}              # button -> frames since it was pressed
var tap_x := 99
var tap_y := 99
var tap_c := 99
var side := 0
var up := 0
var tech_at := 999
var tech_lock := 0
var buffer := 8
# What a press meant is read when it is pressed: a smash or a direction asked for a moment early comes out as that, not as whatever the
# stick does later.
var meant := {}              # button -> [the stick, was it a smash]
var c_meant := Vector2.ZERO
var tap_jump := true

func setup(w, n: int, id: String):
	world = w
	seat = n
	kit = Moves.of(id)
	for b in [A, B, JUMP, GUARD, Z, TAUNTS]: since[b] = 99

func enter(s: int, length := 0):
	state = s
	t = 0
	lag = length
	if s != ATTACK: move = {}; key = ""; charging = false; charge = 0
	if s != DODGE and s != ATTACK: dir = Vector2.ZERO

func say(what: String, power := 1.0, at := Vector2.INF): world.events.append({kind = what, at = pos if at == Vector2.INF else at, power = power, seat = seat})
func call_out(words: String):
	note = words
	world.events.append({kind = "tech", at = pos, power = 1.0, seat = seat, words = words})

func height() -> float: return kit.h * (0.62 if state == CROUCH or key in ["dtilt"] and state == ATTACK else 1.0)
func middle() -> Vector2: return pos + Vector2(0, kit.h * 0.5)

# ---- Inputs ----------------------------------------------------------------
func read(p: Dictionary):
	var old := stick
	stick = p.stick
	if stick.length() > 1.0: stick = stick.normalized()
	if absf(stick.x) < TILT: tap_x = 99; side = 0
	elif side != signi(int(signf(stick.x))) or absf(old.x) < TILT: tap_x = 0; side = int(signf(stick.x))
	else: tap_x = mini(tap_x + 1, 99)
	if absf(stick.y) < TILT: tap_y = 99; up = 0
	elif up != int(signf(stick.y)) or absf(old.y) < TILT: tap_y = 0; up = int(signf(stick.y))
	else: tap_y = mini(tap_y + 1, 99)
	var had := c.length() >= 0.6
	c = p.c
	if c.length() >= 0.6 and not had:
		tap_c = 0
		c_meant = c
	else:
		if tap_c < 3 and c.length() >= 0.6: c_meant = c          # the thumb is still on its way out
		tap_c = mini(maxi(tap_c + int(hitlag == 0), 1), 99)
	before = held
	held = p.held
	hard = clampf(p.get("hard", 1.0), 0.3, 1.0)
	# The freeze of a blow does not eat the press that is waiting behind it.
	var on := int(hitlag == 0)
	for b in since:
		if held & b and not before & b:
			since[b] = 0
			meant[b] = [stick, smashed_x() or absf(stick.y) >= SMASH and tap_y <= 2]
		else: since[b] = mini(maxi(since[b] + on, 1), 99)
	if since[GUARD] == 0 or since[Z] == 0:
		guard_at = 0
	elif hitlag == 0: guard_at = mini(guard_at + 1, 99)
	if since[GUARD] == 0:
		if tech_lock <= 0:
			tech_at = 0
			tech_lock = 40
	elif hitlag == 0: tech_at = mini(tech_at + 1, 999)
	if hitlag == 0: tech_lock -= 1

# Pressed now, or a moment ago while nothing could be done.
func hit(b: int) -> bool:
	if since[b] <= buffer:
		since[b] = 99
		return true
	return false
func flick_c() -> bool:
	if tap_c <= buffer:
		tap_c = 99
		return true
	return false
# Where the stick pointed when the button went down; the stick as it is now once the press is old.
func way_of(b: int) -> Vector2: return meant[b][0] if meant.has(b) and since[b] <= buffer else stick
func smashed_x() -> bool: return absf(stick.x) >= SMASH and tap_x <= 2
func tapped_up() -> bool: return tap_jump and stick.y >= 0.66 and tap_y <= 3
func tapped_down() -> bool: return stick.y <= -0.66 and tap_y <= 3

# ---- A frame ---------------------------------------------------------------
func step(p: Dictionary):
	read(p)
	if state == DEAD: return
	if hitlag > 0:
		if not launch.is_empty() or state == BLOCKED: nudge()
		hitlag -= 1
		if hitlag == 0 and not launch.is_empty(): fly()
		return
	if safe > 0: safe -= 1
	if edge_wait > 0: edge_wait -= 1
	if hot > 0: hot -= 1
	if not state in [SHIELD, BLOCKED]: hp = minf(60.0, hp + 0.07)
	act()
	t += 1
	tick()
	if state in [HELD, LEDGE, REBIRTH, DEAD] or state == CLIMB and edge >= 0: return
	physics()
	travel()

# What the player may do from here.
func act():
	match state:
		IDLE, WALK, CROUCH: grounded()
		TURN:
			if t >= 2 and lag == 0 and stick.x * face >= SMASH: dash()   # a smash turn runs into a dash
			else: grounded()
		DASH: running(t <= 3)
		RUN: running(false)
		BRAKE, PIVOT:
			if jump(): pass
			elif state == BRAKE and stick.y <= -FAR: enter(CROUCH)
			elif t >= (10 if state == BRAKE else 14): running(false)
		SQUAT:
			if hit(Z): attack("grab")
			elif (since[A] <= buffer and (stick.y >= 0.5 or way_of(A).y >= 0.5)) or (tap_c <= buffer and c_meant.y > 0.6):
				since[A] = 99
				tap_c = 99
				attack("usmash")
			elif since[B] <= buffer and (stick.y >= 0.5 or way_of(B).y >= 0.5): special()
		LAND:
			if t >= lag: grounded()
		AIR: airborne()
		TUMBLE:
			if since[B] <= buffer: special()
			elif aerial() or double(): pass
			elif smashed_x(): enter(AIR)          # wiggled out
		SHIELD: shielded()
		BLOCKED: pass
		ATTACK: attacking()
		LEDGE: hanging()
		HOLD: holding()
		DOWN:
			if t > 26: rise()
		REBIRTH:
			if t > 30 and (stick.length() > 0.5 or held or c.length() > 0.5) or t > 300:
				enter(AIR)
				ground = false
				safe = 120
				v = Vector2.ZERO
		TAUNT:
			if jump(): pass

func grounded() -> bool:
	if since[B] <= buffer: return special()
	if hit(Z) or held & GUARD and hit(A): return attack("grab")
	if flick_c(): return attack(smash_of(c_meant))
	if since[A] <= buffer:
		var way := way_of(A)
		since[A] = 99
		if meant.has(A) and meant[A][1]: return attack(smash_of(way))
		if way.y <= -0.5: return attack("dtilt")
		if way.y >= 0.5: return attack("utilt")
		if absf(way.x) >= TILT:
			face = int(signf(way.x))
			return attack("ftilt")
		return attack("jab1")
	if held & GUARD: return guard()
	if jump(): return true
	if hit(TAUNTS):
		enter(TAUNT, 80)
		say("taunt")
		return true
	# Down on a thin platform falls through it, down on solid ground crouches.
	if stick.y <= -FAR:
		if plat >= 0 and tap_y <= 3 and state != CROUCH:
			pass_through()
			return true
		if state != CROUCH: enter(CROUCH)
		return true
	if smashed_x() and state != TURN or smashed_x() and stick.x * face < 0:
		if stick.x * face > 0: return dash()
		enter(TURN, 0)
		face = -face
		return true
	if absf(stick.x) >= TILT:
		if stick.x * face < 0:
			if state != TURN: enter(TURN, 11)
		elif state != WALK and state != TURN: enter(WALK)
		return true
	if state in [WALK, CROUCH, LAND]: enter(IDLE)
	return false

func smash_of(way: Vector2) -> String:
	if absf(way.x) > absf(way.y):
		face = int(signf(way.x))
		return "fsmash"
	return "usmash" if way.y > 0 else "dsmash"

func dash() -> bool:
	face = int(signf(stick.x)) if stick.x != 0 else face
	enter(DASH)
	v.x = clampf(v.x, -kit.dash, kit.dash) if v.x * face > 0 else 0.0
	say("dash")
	return true

func running(early: bool) -> bool:
	if since[B] <= buffer: return special()
	if hit(Z) or held & GUARD and hit(A): return attack("dgrab")
	if tap_c <= buffer or since[A] <= buffer:
		var way := c_meant if tap_c <= buffer else way_of(A)
		tap_c = 99
		since[A] = 99
		return attack("fsmash" if early and absf(way.x) > 0.6 else "dash")
	if held & GUARD: return guard()
	if jump(): return true
	if stick.y <= -FAR and state != DASH: enter(CROUCH); return true
	if state == DASH and absf(stick.x) >= SMASH and stick.x * face < 0 and tap_x <= 2:   # dash dance
		enter(TURN, 0)
		face = -face
		return true
	return false

func jump() -> bool:
	if hit(JUMP) or tapped_up():
		var by_stick: bool = not held & JUMP
		tap_y = 99
		enter(SQUAT, 1 if by_stick else 0)
		return true
	return false

func guard() -> bool:
	enter(SHIELD)
	tilt = Vector2.ZERO
	say("shield")
	return true

func pass_through():
	drop = plat
	ground = false
	plat = -1
	pos.y -= 0.6
	v.y = minf(v.y, -0.5)
	enter(AIR)
	tap_y = 99

func airborne() -> bool:
	if since[B] <= buffer: return special()
	if since[GUARD] <= mini(buffer, 2) and state != TUMBLE:
		since[GUARD] = 99
		return dodge()
	if aerial() or double() or wall_jump(): return true
	if not fast and v.y <= 0.0 and tapped_down():
		fast = true
		tap_y = 99
		v.y = -kit.fast
		say("fastfall")
	return false

func aerial() -> bool:
	var way := Vector2.ZERO
	if flick_c(): way = c_meant
	elif since[A] <= buffer or since[Z] <= buffer:
		way = way_of(A) if since[A] <= since[Z] else way_of(Z)
		since[A] = 99
		since[Z] = 99
	else: return false
	if way.length() < TILT + 0.05: return attack("nair")
	if absf(way.x) >= absf(way.y): return attack("fair" if way.x * face > 0 else "bair")
	return attack("uair" if way.y > 0 else "dair")

func double() -> bool:
	if jumps <= 0: return false
	if not hit(JUMP):
		if not tapped_up(): return false
		tap_y = 99
	jumps -= 1
	v = Vector2(stick.x * kit.air, kit.air_jump)
	fast = false
	enter(AIR)
	say("jump2")
	return true

func wall_jump() -> bool:
	if not kit.wall: return false
	var on: int = world.wall_at(self)
	if on == 0 or not (absf(stick.x) >= FAR and tap_x <= 4 and stick.x * on < 0): return false
	face = -on
	v = Vector2(-on * 1.4, kit.air_jump * 0.85)
	fast = false
	enter(AIR)
	say("jump2")
	call_out("WALL JUMP")
	return true

func dodge() -> bool:
	enter(DODGE)
	dir = stick.normalized() * 3.1 if stick.length() >= TILT else Vector2.ZERO
	v = dir
	kv = Vector2.ZERO
	fast = false
	say("dodge")
	return true

func shielded():
	if t < 1: return
	if hit(Z) or hit(A): attack("grab"); return
	if hit(JUMP) or tapped_up():
		tap_y = 99
		enter(SQUAT, 0)
		return
	if since[B] <= buffer and stick.y >= 0.5: special(); return
	var way := stick
	var quick := tap_x <= 3 or tap_y <= 3
	if flick_c(): way = c; quick = true
	if quick and absf(way.x) >= FAR and absf(way.x) > absf(way.y):
		var back := way.x * face < 0
		enter(ROLL, 32)
		v.x = 0
		dir.x = signf(way.x)
		if not back: face = -face
		say("roll")
		return
	if way.y <= -0.6 and plat >= 0 and (tap_y > 3 or way.y > -0.72): pass_through(); call_out("SHIELD DROP"); return
	if quick and way.y <= -FAR: enter(SPOT, 22); v.x = 0; say("roll"); return
	if not held & GUARD and t >= 8: enter(UNSHIELD, 15)

func rise():
	var hard_way := absf(stick.x) >= FAR
	if hit(A) or hit(B) or flick_c(): enter(GETUP, 49); key = "attack"; struck = {}; landed = false
	elif hard_way: enter(GETUP, 35); key = "roll"; dir.x = signf(stick.x)
	elif stick.y >= 0.6 or since[GUARD] <= 2 or since[JUMP] <= 2 or t > 200: enter(GETUP, 30); key = "stand"
	else: return
	safe = 22

# ---- Attacks ---------------------------------------------------------------
func attack(name: String) -> bool:
	if name in ["grab", "dgrab"]:
		enter(GRAB, kit.moves[name].len)
		key = name
		move = kit.moves[name]
		say("swing", 0.4)
		return true
	var keep := v
	enter(ATTACK)
	v = keep
	key = name
	move = kit.moves[name]
	struck = {}
	landed = false
	charge = 0
	charging = false
	armor_hit = false
	step_no = 0
	aim = clampf(stick.y, -1, 1) * 0.35 if move.get("aim", false) and absf(stick.y) > 0.3 else 0.0
	if name == "dash": v.x = face * kit.run * 1.05
	return true

func special() -> bool:
	var stick := way_of(B)
	since[B] = 99
	var name := "nb"
	if stick.y >= 0.55 and stick.y >= absf(stick.x): name = "ub"
	elif stick.y <= -0.55 and -stick.y >= absf(stick.x): name = "db"
	elif absf(stick.x) >= 0.55: name = "sb"
	if name in ["sb", "nb"] and absf(stick.x) > TILT: face = int(signf(stick.x))
	attack(name)
	fast = false
	return true

func attacking():
	if charging or t < 1: return
	# Out of the first cut of a jab, into the next.
	if move.has("next") and landed_or(move.hits[-1].b) and hit(A): attack(move.next); return
	# A special turned round within its first frames.
	if key in ["nb", "db", "ub"] and t <= 5 and absf(stick.x) >= FAR and stick.x * face < 0 and tap_x <= 2: face = -face
	if move.has("iasa") and t >= move.iasa:
		if ground: grounded()
		else: airborne()

func landed_or(frame: int) -> bool: return t > frame

# The circles that hurt right now: [where, where it was, radius, the hit].
func circles() -> Array:
	var out := []
	if hitlag > 0: return out
	if state == GETUP and key == "attack" or state == CLIMB and key == "attack":
		var from := 16 if state == GETUP else 24
		if t >= from and t <= from + 8:
			for x in [8.0, -8.0]: out.append([pos + Vector2(x * (1 if state == GETUP else face * signf(x)), 3), pos + Vector2(x * (1 if state == GETUP else face * signf(x)), 3), 4.0, Moves.h(0, 0, 7, 361, 50, 50, [], "ff")])
		return out
	if state != ATTACK: return out
	for q in move.hits:
		if t < q.a or t > q.b: continue
		for i in q.at.size():
			var at: Array = q.at[i]
			var p := Vector2(at[0], at[1])
			if aim: p = Vector2(0, kit.h * 0.5) + (p - Vector2(0, kit.h * 0.5)).rotated(aim)
			p.x *= face
			var one: Dictionary = q
			if i == 0 and q.has("tip"):
				one = q.duplicate()
				one.d = q.d * q.tip
				one.sweet = true
			out.append([pos + p, (was + p) if t > q.a else pos + p, at[2], one])
	return out

# Where they can be hit.
func body() -> Array:
	var H: float = kit.h
	var out := []
	match state:
		DOWN: out = [[pos + Vector2(-H * 0.3, 2.2), 2.4], [pos + Vector2(H * 0.05, 2.2), 2.6], [pos + Vector2(H * 0.38, 2.2), 2.4]]
		CROUCH: out = [[pos + Vector2(0, H * 0.18), H * 0.18], [pos + Vector2(face * 0.8, H * 0.42), H * 0.17]]
		ROLL, TECH: out = [[pos + Vector2(0, H * 0.3), H * 0.28]]
		LEDGE: out = [[pos + Vector2(0, H * 0.3), H * 0.2], [pos + Vector2(0, H * 0.72), H * 0.2]]
		_:
			var low := 0.75 if state in [SQUAT, LAND] or key == "dtilt" else 1.0
			out = [[pos + Vector2(0, H * 0.2), H * 0.17], [pos + Vector2(0, H * 0.5 * low), H * 0.19], [pos + Vector2(face * 0.4, H * 0.82 * low), H * 0.16]]
			# The arm or leg that strikes can be struck, a sword cannot.
			if state == ATTACK:
				for q in move.hits:
					if t >= q.a and t <= q.b and q.limb in ["hf", "hb", "ff", "fb"]:
						var at: Array = q.at[0]
						out.append([pos + Vector2(at[0] * face * 0.6, lerpf(H * 0.5, at[1], 0.6)), 1.6])
						break
	return out

func bubble() -> Array:
	var size: float = kit.shield * (0.35 + 0.65 * hp / 60.0) * (1.0 + 0.22 * (1.0 - hard))
	return [middle() + tilt * kit.h * 0.2, size]

func armored(d: float) -> bool:
	return state == ATTACK and move.has("armor") and t >= move.armor[0] and t <= move.armor[1] and d < 14.0

# ---- Taking it -------------------------------------------------------------
# The strength of a hit, by the old formula: percent, weight, base and growth.
static func strength(p: float, d: float, weight: float, base: float, grow: float, set_ := 0.0) -> float:
	var body_ := p / 10.0 + p * d / 20.0
	if set_ > 0.0: body_ = 1.0 + set_ * 10.0 / 20.0
	return (body_ * 200.0 / (weight + 100.0) * 1.4 + 18.0) * grow / 100.0 + base

func take(d: float, q: Dictionary, way: int, lag_ := -1):
	if held_by or holds: let_go(false)
	var crouched := state == CROUCH
	var wound := state == ATTACK and charging
	var down := state == DOWN
	percent = minf(999.0, percent + d)
	kb = strength(percent, d, kit.weight, q.base, q.grow, q.get("set", 0.0))
	if crouched: kb *= 0.667; call_out("CROUCH CANCEL")
	if wound: kb *= 1.2
	if not ground and guard_at <= 3 and since[GUARD] <= 3 and state != DODGE: kb *= 0.95; call_out("V-CANCEL")
	hitlag = lag_ if lag_ >= 0 else pause_of(d, q)
	if crouched: hitlag = int(hitlag * 0.667)
	var ang: float = q.ang
	if ang == 361: ang = 45.0 if not ground else (0.0 if kb < 32.0 else 44.0)
	launch = {ang = ang, way = way, spike = ang > 230 and ang < 310, meteor = ang >= 260 and ang <= 280}
	combo = combo + 1 if state in [HURT, HELD] and stun > 0 else 1
	if down and kb < 45.0:            # a weak hit on somebody lying down stands them up
		launch = {}
		enter(GETUP, 30)
		key = "stand"
		safe = 0
		call_out("JAB RESET")
		return
	enter(HURT)
	fast = false
	v = Vector2.ZERO
	stun = int(kb * 0.4)
	stored = stored if kb < 80 else 0

static func pause_of(d: float, q: Dictionary) -> int: return mini(20, int(floorf(d / 3.0 + 3.0) * (1.5 if q.get("fx", "") == "zap" else 1.0)))

# Smash DI: every new push of a stick during the freeze moves the body.
func nudge():
	var push := Vector2.ZERO
	if tap_x == 0 and absf(stick.x) >= FAR or tap_y == 0 and absf(stick.y) >= FAR: push = stick * (6.0 if not launch.is_empty() else 2.0)
	if push == Vector2.ZERO: return
	if state == BLOCKED or ground: push.y = 0.0 if ground and push.y < 0 else push.y
	if state == BLOCKED: push.y = 0
	if absf(push.x) + absf(push.y) > 0.1:
		slide(push)
		if state == HURT: note = "SDI"

func slide(by: Vector2):
	var from := pos
	pos += by
	world.keep_out(self, from)
	if ground and not world.stands(self): pos = from

func fly():
	var q := launch
	launch = {}
	# The last push counts for free, the right stick before the left.
	var auto := c if c.length() >= FAR else stick if stick.length() >= FAR else Vector2.ZERO
	var angle := deg_to_rad(q.ang)
	var way := Vector2(cos(angle) * q.way, sin(angle))
	# DI: the stick bends the flight by up to 18 degrees, most when held across it.
	if kb >= 1.0 and stick.length() >= TILT and not (ground and q.ang == 0.0):
		var across := way.cross(stick)
		way = way.rotated(deg_to_rad(18.0) * across * absf(across))
	kv = way * kb * 0.03
	var tumble := kb >= 80.0
	var floor_hit := ground and kv.y <= 0.0
	if q.get("spike", false) and ground:
		kv.y = absf(kv.y) * 0.8
		floor_hit = not tumble
		if not tumble: kv.y = 0.0
	if ground and auto.y <= -FAR and kv.y > 0.0:      # held down through it: onto the floor at once
		if not tumble:
			kv.y = 0.0
			ground = true
			enter(LAND, 4 if stun < 14 else 8)
			return
		ground = false
		pos.y += 0.01
		enter(TUMBLE)
		touch_down()
		if state in [TECH, DOWN]: return
	if auto != Vector2.ZERO: slide(Vector2(auto.x * 3.0, 0.0 if ground else auto.y * 3.0))
	if not floor_hit:
		ground = false
		plat = -1
		air_time = 0
	state = HURT
	t = 0
	launch = {}
	lag = 1 if tumble else 0
	step_no = 2 if q.get("meteor", false) else 0
	if tumble: say("launch", kb)

func let_go(shoved := true):
	var other = holds if holds else held_by
	if not other: return
	for f in [self, other]:
		f.holds = null
		f.held_by = null
		if f.state in [HELD, HOLD, THROW]:
			f.enter(LETGO, 30)
			f.ground = true
			if not world.stands(f):
				f.ground = false
				f.enter(AIR)
			if shoved: f.v.x = -f.face * 1.2

func shatter():
	hp = 30.0
	enter(BROKEN)
	ground = false
	plat = -1
	v = Vector2(0, 2.6 + (1.2 if kit.id == "juno" else 0.4))
	kv = Vector2.ZERO
	safe = 40
	say("break")

func blocked(d: float, more: float, way: int, shot := false) -> bool:
	var perfect: bool = state == SHIELD and t <= (2 if shot else 4) and hard > 0.9
	if perfect:
		call_out("POWER SHIELD")
		say("power")
	var soft := 1.0 - hard
	if not perfect: hp -= (d * 0.7 + more) * (1.0 - 0.55 * soft)
	if hp <= 0.0:
		shatter()
		return perfect
	var length := int(200.0 / 201.0 * (d * (soft + 0.3) * 1.5 + 2.0))
	enter(BLOCKED, 1 if perfect else length)
	key = "perfect" if perfect else ""
	if not perfect: kv = Vector2(way * minf(2.0, d * 0.10 + 0.12 + soft * 0.4), 0)
	hitlag = pause_of(d, {})
	say("block", d)
	return perfect

# ---- States ----------------------------------------------------------------
func tick():
	match state:
		IDLE, CROUCH, LAND, UNSHIELD, SPOT, TAUNT, CLASH, LETGO: 
			if state == CROUCH and stick.y > -0.55: enter(IDLE)
			if state == SPOT and t == 2: safe = 14
			if state in [LAND, UNSHIELD, SPOT, TAUNT, CLASH, LETGO] and t >= lag and lag > 0 and state != LAND: enter(IDLE)
			if state == LAND and t > lag: enter(IDLE)
			slow(kit.stop * (1.0 if state != LAND else 0.95))
		WALK:
			var want: float = stick.x * kit.walk
			v.x = move_toward(v.x, want, 0.12)
			if absf(stick.x) < TILT: enter(IDLE)
		TURN:
			slow(kit.stop)
			if lag == 11 and t == 5: face = -face
			if t >= maxi(lag, 3) and lag == 11 or lag == 0 and t >= 11: enter(IDLE)
		DASH:
			if t == 1: v.x = face * kit.dash
			# Pulled slowly backwards the feet run one way and the body goes the other.
			elif absf(stick.x) >= TILT: v.x = move_toward(v.x, stick.x * kit.dash * 1.05, 0.10 if stick.x * face > 0 else 0.28)
			else: slow(kit.stop)
			if t >= kit.dash_len: enter(RUN if stick.x * face >= 0.62 else IDLE)
		RUN:
			v.x = move_toward(v.x, face * kit.run, 0.12)
			if stick.x * face <= -0.5: enter(PIVOT, 22)
			elif stick.x * face < 0.62: enter(BRAKE, 18)
			elif t % 14 == 1: say("step")
		BRAKE:
			slow(kit.stop * 1.1)
			if t >= lag: enter(IDLE)
		PIVOT:
			if t == 10: face = -face
			v.x = move_toward(v.x, face * kit.run * 0.6 if t > 12 else 0.0, 0.11)
			if t >= lag: enter(RUN if stick.x * face > 0.6 else IDLE)
		SQUAT:
			slow(kit.stop * 0.5)
			if t >= kit.squat:
				var full: bool = stick.y >= 0.55 if lag == 1 else held & JUMP != 0
				enter(AIR)
				v.x = clampf(v.x * kit.hop_x + stick.x * 0.55, -kit.run * 0.85, kit.run * 0.85)
				v.y = kit.jump if full else kit.short
				ground = false
				plat = -1
				jumps = kit.jumps
				say("jump" if full else "hop")
		AIR, TUMBLE, HELPLESS: pass
		DODGE:
			if t == 4: safe = 26
			if t < 30: v *= 0.9
			if t >= 49: enter(HELPLESS); helpless_lag = 10
		ROLL:
			if t == 4: safe = 16
			v.x = dir.x * (2.1 if t > 3 and t < 20 else 0.4 if t < 26 else 0.0)
			if t >= lag: v.x = 0; enter(IDLE)
		SHIELD:
			slow(kit.stop)
			hp -= 0.28 * lerpf(0.25, 1.0, hard)
			tilt = tilt.lerp(stick, 0.3)
			if hp <= 0.0: shatter()
		BLOCKED:
			slow(kit.stop)
			tilt = tilt.lerp(stick, 0.15)
			if t >= lag:
				var perfect := key == "perfect"
				if perfect: enter(IDLE)
				else:
					enter(SHIELD)
					t = 5
		ATTACK: swing()
		GRAB:
			slow(kit.stop * (1.0 if key == "grab" else 0.8))
			if t == (7 if key == "grab" else 10) or t == (8 if key == "grab" else 11): world.try_grab(self, move.reach)
			if state == GRAB and t >= lag: enter(IDLE)
		HOLD:
			slow(kit.stop)
			grip -= 1.0
			if grip <= 0.0: let_go()
		THROW:
			slow(kit.stop)
			if holds and t < move.rel: carry(t / float(move.rel))
			if holds and t == move.rel:
				var o = holds
				holds = null
				o.held_by = null
				o.ground = ground
				var way := face
				o.enter(HURT)
				say("throw", move.d)
				var d: float = move.d * staled(key)
				learn(key)
				o.hit_by = seat
				o.percent = minf(999.0, o.percent + d)
				o.kb = strength(o.percent, d, o.kit.weight, move.base, move.grow)
				o.stun = int(o.kb * 0.4)
				o.launch = {ang = move.ang, way = way}
				o.pos.y = maxf(o.pos.y, pos.y)
				o.fly()
			if t >= move.len: enter(IDLE if ground else AIR)
		HURT:
			if t >= stun:
				stun = 0
				combo = 0
				if ground: enter(IDLE)
				else: enter(TUMBLE if lag == 1 else AIR)
			elif step_no == 2 and t > 8 and (hit(JUMP) and jumps > 0 or since[B] <= buffer and stick.y > 0.5):
				call_out("METEOR CANCEL")
				kv = Vector2.ZERO
				if since[B] <= buffer: special()
				else:
					jumps -= 1
					v = Vector2(stick.x * kit.air, kit.air_jump)
					enter(AIR)
					say("jump2")
		DOWN: slow(kit.stop)
		GETUP:
			if key == "roll": v.x = dir.x * (1.7 if t < 24 else 0.0)
			else: v.x = 0
			if t == 16 and key == "attack": say("swing", 1.0)
			if t >= lag: v.x = 0; enter(IDLE)
		TECH:
			v.x = dir.x * (2.0 if t < 26 else 0.2)
			if t >= lag: v.x = 0; enter(IDLE)
		WALLED:
			v = Vector2.ZERO
			if t < 14 and (tapped_up() or since[JUMP] <= 2 or stick.y > 0.7) and kit.wall:
				v = Vector2(face * 1.4, kit.air_jump * 0.85)
				enter(AIR)
				say("jump2")
			elif t >= 20: enter(AIR)
		CLIMB:
			var top: Vector2 = world.ledges()[edge].at if edge >= 0 else pos
			var slow_one: bool = percent >= 100.0
			var up_at: int = int(lag * 0.55)
			if key == "jump":
				if t >= 12:
					pos = top + Vector2(-face * 1.0, 0.5)
					v = Vector2(face * 0.8, kit.jump * 0.95)
					edge = -1
					ground = false
					enter(AIR)
					say("jump")
			else:
				if t <= up_at: pos = top + Vector2(-face * kit.w, -kit.h * 0.9) + Vector2(face * (kit.w + 2.5) * smoothstep(0.6, 1.0, t / float(up_at)), kit.h * 0.9 * smoothstep(0.0, 0.8, t / float(up_at)))
				if t == up_at:
					ground = true
					plat = -1
					pos = top + Vector2(face * 3.0, 0)
					edge = -1
				if t > up_at and key == "roll": v.x = face * 1.5
				if t >= lag: v.x = 0; enter(IDLE)
				if slow_one and state == CLIMB and t == 1: safe = maxi(safe, lag - 8)
		BROKEN, DEAD: pass
		HELD:
			# Every push and press loosens the grip.
			if held_by and (tap_x == 0 or tap_y == 0 or tap_c == 0 or [A, B, JUMP, GUARD, Z].any(func (b): return since[b] == 0)): held_by.grip -= 6.0
		DIZZY:
			slow(kit.stop)
			lag -= 5 if tap_x == 0 or tap_y == 0 or since[A] == 0 or since[B] == 0 else 0
			if t >= lag: enter(IDLE)
		LEDGE:
			if t > 480: leave_edge()

func slow(by: float): v.x = move_toward(v.x, 0.0, by * (1.0 if absf(v.x) < kit.walk * 1.4 else 1.4))

func holding():
	var o = holds
	if not o: enter(IDLE); return
	carry(0.0)
	if hit(A) and lag <= 0:
		lag = 24
		o.percent += 3.0 * staled("pummel")
		learn("pummel")
		world.events.append({kind = "hit", at = o.middle(), power = 3.0, seat = seat, on = o.seat, fx = "hit", kb = 0.0, ang = 0.0, way = face, sweet = false})
	lag -= 1
	if t < 6 or lag > 8: return
	var way := c if c.length() > 0.6 else stick
	if way.length() < 0.6: return
	var name := ""
	if absf(way.x) > absf(way.y): name = "fthrow" if way.x * face > 0 else "bthrow"
	else: name = "uthrow" if way.y > 0 else "dthrow"
	enter(THROW)
	key = name
	move = kit.moves[name]

func carry(k: float):
	var o = holds
	var at := Vector2(face * (kit.w + o.kit.w + 1.0), 1.0)
	if state == THROW:
		match key:
			"bthrow", "suplex": at = Vector2(cos(k * PI) * at.x, 1.0 + sin(k * PI) * kit.h * 0.9)
			"uthrow": at = Vector2(at.x * (1.0 - k), 1.0 + k * kit.h)
			"dthrow": at = Vector2(at.x, 0.0)
			_: at.x -= face * 3.0 * sin(k * PI)
	o.pos = pos + at
	o.face = -face
	o.v = Vector2.ZERO

func hanging():
	if t < 8: return
	var in_ := stick.x * face
	if hit(A) or hit(B) or flick_c() and c.x * face >= 0: climb("attack", 55, 69)
	elif hit(GUARD): climb("roll", 49, 79)
	elif hit(JUMP) or stick.y >= FAR: climb("jump", 14, 14)
	elif in_ >= FAR and absf(stick.y) < 0.6: climb("stand", 34, 59)
	elif in_ <= -0.5 or stick.y <= -0.5: leave_edge()

func climb(how: String, quick: int, late: int):
	var at := edge
	enter(CLIMB, quick if percent < 100.0 else late)
	edge = at
	key = how
	struck = {}
	landed = false
	safe = maxi(safe, int(lag * 0.6)) if how != "jump" else maxi(safe, 10)

func leave_edge():
	var far := stick.y <= -0.5
	edge = -1
	edge_wait = 30
	v = Vector2.ZERO
	enter(AIR)
	if far and tap_y <= 4: tap_y = 0

# One frame of a move.
func swing():
	var name: String = move.get("script", "")
	if move.has("chg") and t == move.chg and charge < 60 and name == "":
		if held & A or c.length() > 0.6 and key.ends_with("smash"):
			charging = true
			charge += 1
			t -= 1
			slow(kit.stop)
			return
	if charging:
		charging = false
	if move.has("safe") and t == move.safe[0]: safe = move.safe[1]
	for q in move.hits:
		if t == q.a and (name == "" or not name in ["haymaker"]): say("swing", q.d / 10.0)
	if ground:
		if move.has("lunge") and move.has("chg") and t == move.chg + 1: v.x = face * move.lunge
		slow(kit.stop * (0.55 if move.get("slide", false) else 1.0))
	if name != "": call("do_" + name)
	if state != ATTACK: return
	if t >= move.len: over()

func over():
	var falls: bool = move.get("helpless", false)
	helpless_lag = move.get("land", 10)
	if ground: enter(IDLE)
	elif falls: enter(HELPLESS)
	else: enter(AIR)

func staled(name: String) -> float:
	var out := 1.0
	for i in stale.size():
		if stale[i] == name: out -= 0.09 - 0.01 * i
	return maxf(0.55, out)
func learn(name: String):
	stale.push_front(name)
	if stale.size() > 9: stale.pop_back()

func power(q: Dictionary) -> float:
	return q.d * (1.0 + 0.3671 * charge / 60.0 if move.has("chg") and not move.has("script") else 1.0) * staled(key) * (1.25 if hot > 0 else 1.0)

# ---- Specials --------------------------------------------------------------
func do_dart():
	if t == move.fire: world.shoot(self, {kind = "dart", at = Vector2(8, kit.h * 0.55), v = Vector2(5.5, 0), r = 1.3, d = 3.0, base = 0, grow = 0, ang = 0, life = 34, soft = true})

func do_streak():
	if t < 18: v = Vector2(v.x * 0.8, maxf(v.y * 0.8, -0.3)); return
	if t <= 21:
		if t == 18: say("streak")
		v = Vector2(face * 17.0, 0)
		if hit(B): v.x = 0; t = 22
	elif t == 22: v = Vector2(face * 1.2, 0)
	if ground and t > 40: over()

func do_comet():
	if t < 42:
		v = Vector2(v.x * 0.9, 0.0 if t > 2 else v.y)
		if t == 2: say("charge")
		return
	if t == 42:
		dir = stick.normalized() if stick.length() > 0.3 else Vector2(0, 1)
		if absf(dir.x) > 0.1: face = int(signf(dir.x))
		if ground and dir.y > 0.05 or not ground: ground = false; plat = -1
		say("streak")
	if t <= 72: v = dir * 3.8 * (1.0 if t < 60 else 1.0 - (t - 60) * 0.05)

func do_burst():
	if t == 1: safe = 1; say("burst"); v.x *= 0.5 if ground else 1.0
	if t == 1 and not ground: v.y = 0.0
	if not ground and t < 8: v.y = maxf(v.y, -0.25)
	if t >= 4:
		if jumps > 0 and not ground and double(): return
		if ground and jump(): return
		if stick.x * face < -0.6 and tap_x <= 2: face = -face
		if held & B and t >= 8 and t < 12: t = 8

func do_haymaker():
	# Winding up until B is pressed again. A guard keeps it.
	if step_no == 0:
		if stored >= 60 or stored > 0 and t == 1: step_no = 1; t = 9; return
		stored = mini(60, stored + 1)
		if stored == 60: say("charge")
		if t > 200: t = 20
		if t >= 9: t = 6
		if since[B] <= 0: step_no = 1; t = 9; return
		if held & GUARD or tapped_up() or since[JUMP] == 0: enter(IDLE if ground else AIR); return
		if stored >= 60: enter(IDLE if ground else AIR); call_out("FULLY WOUND")
	else:
		if t == 18:
			var q: Dictionary = move.hits[0].duplicate()
			q.d = 9.0 + stored * 0.35
			q.base = 30.0 + stored * 0.4
			move = move.duplicate()
			move.hits = [q]
			stored = 0
			v.x = face * 1.4
			say("swing", 2.4)

func do_ram():
	if t < 10: v.x *= 0.7; return
	if t <= 36:
		v.x = face * 2.5
		if not ground: v.y = maxf(v.y, -0.35)
	elif t == 37: v.x = face * 0.8
	if landed and t < 36: t = 37; v = Vector2(-face * 0.6, 0.0 if ground else 0.8)

func do_cyclone():
	if t < 6: return
	if ground: v.x = move_toward(v.x, stick.x * 1.7, 0.2)
	if t == 6 and not ground:
		ground = false
		plat = -1
		v.y = 3.5
		say("streak")
	if not ground and t <= 46:
		v.y = maxf(v.y, -0.2)
		v.x = move_toward(v.x, stick.x * 1.4, 0.1)

func do_quake():
	if ground:
		if step_no == 1: return
		if t == 20: say("quake")
		return
	# In the air: straight down, and the floor feels it.
	if t < 12: v = Vector2(v.x * 0.8, 0.6 if t < 6 else 0.0)
	else:
		step_no = 1
		t = mini(t, 14)
		v = Vector2(0, -4.0)
		if pos.y < -30: enter(HELPLESS)
		for o in world.fighters:
			if o != self and not struck.has(o.seat) and o.safe == 0 and not o.state in [DEAD, REBIRTH] and o.middle().distance_to(pos) < 7.5:
				world.connect_hit(self, o, Moves.h(0, 0, 15, 275, 30, 80, [], "ff", {fx = "heavy"}), pos)

func do_breaker():
	if t == move.chg and charge < 60 and held & B:
		charging = true
		charge += 1
		t -= 1
		if ground: slow(kit.stop)
		return
	if t == move.chg:
		move = move.duplicate(true)
		for q in move.hits:
			q.d = 9.0 + charge * 0.22
			q.shield = 12.0 + charge * 0.7
	if t == 17: v.x = face * (0.8 + charge * 0.02)

func do_cuts():
	if t == 1 and step_no == 0:
		if not ground and not used_side: v.y = maxf(v.y, 0.9)
		used_side = true
		v.x = clampf(v.x, -0.9, 0.9)
	if t > 9 and t < 24 and step_no < 3 and since[B] <= 6:
		since[B] = 99
		var way := stick.y
		step_no += 1
		var n := step_no
		var y := 10.0 if absf(way) < 0.4 else 17.0 if way > 0 else 2.0
		var q: Dictionary = move.hits[0].duplicate(true)
		q.a = 5
		q.b = 8 if n < 3 else 10
		q.n = n
		q.at = [[14.0, y, 2.6], [10.0, lerpf(8.0, y, 0.7), 2.4], [6.0, 8.0, 2.2]]
		q.d = [5.0, 5.0, 6.0, 10.0][n]
		q.base = [20.0, 20.0, 25.0, 50.0][n]
		q.grow = [35.0, 35.0, 40.0, 80.0][n]
		q.ang = 361.0 if n < 3 or absf(way) < 0.4 else 85.0 if way > 0 else 30.0
		move = move.duplicate()
		move.hits = [q]
		move.len = 32 if n < 3 else 46
		t = 0
		landed = false

func do_rising():
	if t < 5: v *= 0.6
	elif t == 5:
		ground = false
		plat = -1
		if stick.x * face < -0.5: face = -face
		v = Vector2(face * (0.9 + 0.5 * absf(stick.x)), 3.9)
		say("streak")
	elif t < 22: v.y = maxf(v.y - 0.10, 0.0)

func do_answer():
	if not ground and t < 6: v.y = maxf(v.y, -0.3)
	if step_no == 2 and t >= 14 and not landed: pass

func answering() -> bool: return state == ATTACK and key == "db" and kit.id == "sable" and step_no == 0 and t >= 5 and t <= 29

func answer(d: float, o):
	step_no = 1
	face = 1 if o.pos.x > pos.x else -1
	move = move.duplicate()
	move.hits = [Moves.h(5, 8, maxf(7.0, d * 1.15), 361, 45, 80, [[15, 9, 4], [9, 9, 4], [4, 9, 4]], "sword", {fx = "slash"})]
	move.len = 36
	t = 0
	struck = {}
	hitlag = 8
	safe = 16
	call_out("COUNTER")
	say("power")

func do_orb():
	if step_no == 0:
		if t == 1 and stored >= 60: step_no = 1; t = 5; return
		if t > 8:
			stored = mini(60, stored + 1)
			if stored == 60: say("charge"); enter(IDLE if ground else AIR); return
			if held & GUARD and ground: guard(); return
			if since[B] == 0 or since[A] == 0 or not ground: step_no = 1; t = 5; return
			t = 9
	elif t == 14:
		var k := stored / 60.0
		stored = 0
		world.shoot(self, {kind = "orb", at = Vector2(9, kit.h * 0.6), v = Vector2(1.6 + k * 0.9, 0), r = 1.6 + k * 3.0, d = 4.0 + k * 21.0, base = 20.0 + k * 20.0, grow = 40.0 + k * 20.0, ang = 361, life = 110})
		v.x -= face * k * 0.9
		say("shot", k)

func do_ring():
	if t == move.fire: world.shoot(self, {kind = "ring", at = Vector2(8, kit.h * 0.55), v = Vector2(3.0, clampf(stick.y, -1, 1) * 0.7), r = 2.6, d = 6.0, base = 20, grow = 50, ang = 70, life = 100, home = true}); say("shot", 0.2)

func do_mine():
	if t == move.fire and mines < 2:
		mines += 1
		world.shoot(self, {kind = "mine", at = Vector2(3, 2), v = Vector2(0, 0.4), r = 2.2, d = 7.0, base = 45, grow = 45, ang = 80, life = 70, weight = 0.07, blast = 7.5})
		say("drop")

func do_blink():
	if t < 14: v *= 0.7
	elif t == 14:
		safe = 17
		dir = stick.normalized() if stick.length() > 0.3 else Vector2(0, 1)
		if ground and dir.y < 0.05: dir.y = 0.0
		else: ground = false; plat = -1
		say("vanish")
	elif t < 30: v = dir * 4.1
	elif t == 30: v = dir * 0.6; say("appear")

func do_toss():
	if t == move.fire:
		world.shoot(self, {kind = "potato", at = Vector2(7, kit.h * 0.6), v = Vector2(2.1, 0.5), r = 1.9, d = 6.0, base = 22, grow = 40, ang = 65, life = 100, weight = 0.09, bounce = 1.25})
		say("shot", 0.2)

func do_sizzle():
	if t < 9: slow(kit.stop); return
	if t == 9:
		# In the air it only carries once.
		step_no = 1 if ground or not used_side else 2
		if not ground: used_side = true
		say("streak")
	if t <= 31:
		# Whoever it has got, it stays with.
		v.x = face * (1.05 if landed else 2.3 if step_no == 1 else 0.8)
		if not ground and step_no == 1: v.y = maxf(v.y, -0.15)
	elif t == 32: v.x = face * 0.9

func do_geyser():
	if t < 6: v *= 0.6
	elif t == 6:
		ground = false
		plat = -1
		if absf(stick.x) > 0.5: face = int(signf(stick.x))
		v = Vector2(stick.x * 1.2, 3.5)
		say("streak")
	elif t < 26: v.y = minf(v.y + 0.06, 2.55 if landed else 3.6)       # the steam pushes on
	elif t == 26: v.y *= 0.8

func do_chilli():
	if t == move.fire:
		hot = 600
		call_out("HOT!")
		say("power")

func do_chomp():
	if ground and t == 7: v.x = face * 1.5

func do_suplex():
	if t < 10:
		slow(kit.stop)
		if not ground: v.y = maxf(v.y, -0.6)
		return
	if t == 10:
		if not ground and used_side: v.x = face * 1.2
		else: v = Vector2(face * 2.5, 1.5); ground = false; plat = -1
		used_side = true
		say("swing", 1.4)
	if t > 28: v.x = move_toward(v.x, face * 0.6, 0.12)
	if t <= 28:
		world.try_grab(self, 9.0)
		if state != HOLD: return
		var o = holds
		enter(THROW)
		holds = o
		key = "suplex"
		move = kit.moves.suplex
		v = Vector2(face * 0.4, 1.9)
		ground = false
		plat = -1
		o.ground = false

func do_breach():
	if t < 9: v *= 0.7
	elif t == 9:
		ground = false
		plat = -1
		v = Vector2(stick.x * 1.3, 4.6)
		say("streak")
	elif t > 22 and step_no == 0 and stick.y <= -0.55:
		step_no = 1
		move = move.duplicate()
		move.hits = [Moves.h(t + 6, 300, 15, 290, 30, 85, [[2, 2, 5.4], [0, 7, 4.6]], "body", {fx = "heavy", n = 1})]
		move.len = 300
		v = Vector2(v.x * 0.4, 0.8)
		say("charge")
	elif step_no == 1:
		v.y = -4.0 if t >= move.hits[0].a else maxf(v.y, 0.0)
		if pos.y < -40: enter(HELPLESS)
	elif t > 46 and step_no == 0 and v.y < 0.0: over()

func do_undertow():
	if t == 6: say("charge")
	if not ground: v.y = maxf(v.y, -0.5)
	if t < 6 or t > 34: return
	for o in world.fighters:
		if o == self or o.safe > 0 or o.held_by or o.state in [DEAD, REBIRTH, LEDGE, CLIMB]: continue
		var way: Vector2 = pos - o.pos
		if absf(way.x) < 46.0 and absf(way.x) > 8.0 and absf(way.y) < 22.0: o.slide(Vector2(signf(way.x) * 0.95, 0))

func do_longshot():
	if not ground: v.y = maxf(v.y, -0.7)
	if t == move.chg and charge < 54 and held & B:
		charging = true
		charge += 1
		if charge == 54: say("charge")
		t -= 1
		if ground: slow(kit.stop)
		return
	if t == move.chg: aim = clampf(stick.y, -1, 1) * 0.7 if absf(stick.y) > 0.2 else 0.0
	if t == move.fire:
		var k := charge / 54.0
		var way := Vector2.RIGHT.rotated(aim)
		world.shoot(self, {kind = "arrow", at = Vector2(3, kit.h * 0.62) + way * 5.0, v = way * (3.0 + 3.4 * k), r = 1.2, d = 4.0 + 12.0 * k, base = 12.0 + 24.0 * k, grow = 45.0 + 40.0 * k, ang = 361, life = 62})
		v.x -= face * k * 0.6
		say("shot", k)

func do_swoop():
	if t < 9: v *= 0.75
	elif t == 9:
		step_no = 1 if ground or not used_side else 2
		if not ground: used_side = true
		say("streak")
	if t >= 9 and t <= 28:
		var k := (t - 9) / 19.0
		v.x = face * (2.9 if step_no == 1 else 1.4)
		if not ground: v.y = lerpf(-1.5, 1.9 if step_no == 1 else 0.0, k)
	elif t == 29: v *= 0.6

func do_updraft():
	if t < 8: v *= 0.7
	elif t == 8 or t == 26:
		ground = false
		plat = -1
		v = Vector2(stick.x * kit.air, 3.0 if t == 8 else 2.7)
		say("jump2")

func do_snare():
	if t == move.fire and traps == 0:
		traps = 1
		world.shoot(self, {kind = "snare", at = Vector2(4, 2), v = Vector2(0.3, 0.3), r = 2.6, d = 6.0, base = 58, grow = 12, ang = 90, life = 720, weight = 0.09})
		say("drop")

func do_spark():
	if t == move.fire: world.shoot(self, {kind = "spark", at = Vector2(6, kit.h * 0.4), v = Vector2(2.3, -0.4), r = 1.9, d = 6.0, base = 18, grow = 45, ang = 72, life = 84, weight = 0.10, bounce = 0.0}); say("shot", 0.1)

func do_fist():
	if t == move.fire: world.shoot(self, {kind = "fist", at = Vector2(8, kit.h * 0.5), v = Vector2(1.0, 0), r = 2.3, d = 11.0, base = 30, grow = 78, ang = 361, life = 48, steer = true}); say("shot", 0.6)

func do_booster():
	if t == 2: say("charge")
	if t < 8: v *= 0.7
	elif t == 8:
		ground = false
		plat = -1
		v = Vector2(stick.x * 1.4, 2.8)
		say("boom_small")
	elif t <= 38:
		var way := stick.normalized() if stick.length() > 0.3 else Vector2(0, 1)
		way.y = maxf(way.y, 0.1)
		v = v.move_toward(way.normalized() * 2.7, 0.22)

func magnetic() -> bool: return state == ATTACK and move.get("script", "") == "magnet" and t >= 4 and t <= 22

func do_magnet():
	if t == 1: say("burst"); v.x *= 0.5
	if not ground: v.y = maxf(v.y, -0.55)
	if t == 20 and held & B: t = 12

# ---- Moving ----------------------------------------------------------------
func physics():
	if kv != Vector2.ZERO:
		if ground: kv = Vector2(move_toward(kv.x, 0, kit.stop * 1.4), 0)
		else: kv = kv.normalized() * maxf(0.0, kv.length() - 0.051)
	if ground: return
	air_time += 1
	var name: String = move.get("script", "") if state == ATTACK else ""
	var steer := state in [AIR, TUMBLE, ATTACK, HELPLESS] and not (name in ["streak", "comet", "blink", "ram", "quake", "sizzle", "swoop", "booster", "suplex"])
	if steer:
		var top: float = kit.air * (0.75 if state == HELPLESS else 1.0)
		if absf(stick.x) >= TILT:
			var want := stick.x * top
			if absf(v.x) <= top or v.x * want < 0: v.x = move_toward(v.x, want, kit.drift * (1.0 + absf(stick.x)) * 0.6)
			else: v.x = move_toward(v.x, want, kit.air_stop)
		else: v.x = move_toward(v.x, 0.0, kit.air_stop)
	if state == DODGE and t < 30 or state == WALLED: return
	if name == "comet" and t <= 72 or name == "blink" and t >= 14 and t < 31 or name == "streak" and t >= 18 and t <= 22 or name == "quake" or name == "swoop" and t >= 9 and t <= 28 or name == "booster" and t >= 8 and t <= 38: return
	if state in [AIR, ATTACK, HELPLESS] and not fast and v.y <= 0.0 and tapped_down() and name == "":
		fast = true
		v.y = -kit.fast
	if fast: v.y = -kit.fast
	else: v.y = maxf(v.y - kit.grav, -kit.fall)

# Moves in small steps, so nothing fast goes through a floor.
func travel():
	was = pos
	var go := v + kv
	var parts := maxi(1, int(ceilf(go.length() / 2.0)))
	for i in parts:
		var from := pos
		pos += go / parts
		world.keep_out(self, from)
		if state in [LEDGE, DEAD, WALLED]: return
		if ground:
			if not world.stands(self):
				# These stop at the end of the floor, everything else goes over it.
				if state in [ROLL, ATTACK, GRAB, GETUP, TECH, SPOT, THROW, HOLD, CLIMB, DIZZY, TAUNT, DOWN] and not (state == ATTACK and move.get("script", "") in ["streak", "ram", "sizzle", "swoop", "suplex"]):
					pos = from
					v.x = 0
					kv.x = 0
				else:
					ground = false
					plat = -1
					air_time = 0
					jumps = kit.jumps
					if state == LAND and lag > 5 and t < lag: call_out("EDGE CANCEL")
					if state == ATTACK: pass
					elif state == HURT: pass
					else: enter(AIR)
				return
		elif (v + kv).y <= 0.0:
			var on: int = world.floor_under(self, from)
			if on != -2:
				plat = on
				touch_down()
				return
		if not ground and world.catch_edge(self): return
	if drop >= 0 and not world.over(drop, self): drop = -1

# The floor comes up.
func touch_down():
	var speed := v.y + kv.y
	ground = true
	drop = -1
	fast = false
	jumps = kit.jumps
	used_side = false
	v.y = 0
	air_time = 0
	match state:
		HURT, TUMBLE:
			if state == HURT and lag == 0 and stun > t:
				kv.y = 0
				enter(LAND, 4)
			elif state == TUMBLE or lag == 1:
				kv = Vector2(kv.x * 0.6, 0)
				if tech_at <= 20:
					tech_at = 999
					stun = 0
					if absf(stick.x) >= FAR: enter(TECH, 40); dir.x = signf(stick.x)
					else: enter(TECH, 26)
					safe = 20
					v.x = 0
					kv = Vector2.ZERO
					call_out("TECH ROLL" if dir.x else "TECH")
					say("tech_hit")
				else:
					stun = 0
					enter(DOWN)
					say("slam", absf(speed))
			else: enter(LAND, kit.land)
		DODGE:
			if t <= 8 and absf(v.x) > 0.5: call_out("WAVEDASH" if t <= 3 else "WAVELAND")
			enter(LAND, 10)
			say("skid")
		HELPLESS: enter(LAND, helpless_lag); say("land")
		HOLD, THROW: say("land")
		BROKEN:
			enter(DIZZY, int(490 - minf(percent, 400.0)))
			say("land")
		ATTACK:
			var name: String = move.get("script", "")
			if name == "quake":
				step_no = 0
				t = 19
				say("quake")
			elif name == "comet" and t <= 72 or name == "streak" and t <= 22 or name in ["ram", "cyclone", "haymaker", "orb", "cuts", "breaker", "dart", "burst", "ring", "mine", "answer", "blink", "toss", "sizzle", "chilli", "chomp", "undertow", "longshot", "snare", "spark", "fist", "magnet"] or name == "swoop" and t <= 28:
				if name == "comet": enter(LAND, move.land); say("land")
				elif name in ["dart"]: enter(LAND, 4)
			elif move.has("land"):
				var n: int = move.land
				if move.has("auto") and (t < move.auto[0] or t > move.auto[1]): n = kit.land
				# Every aerial lands in half its time, with nothing to press.
				elif move.has("auto"): n = int(n / 2.0)
				if name == "suplex": v.x *= 0.4
				enter(LAND, n)
				say("land")
			else: enter(LAND, kit.land)
		_:
			# Barely falling costs nothing at all.
			if speed > -1.0: enter(IDLE)
			else:
				enter(LAND, kit.land)
				say("land")
