extends "body.gd"
# One of the four, or whoever plays it. Everything about how it moves is here.
const WALK := 5.2; const RUN := 8.4; const JUMP := 16.4; const UP := 37.0; const DOWN := 54.0; const FALL := 17.5
const COYOTE := 0.10; const EARLY := 0.13
var stage: Variant
var seat := 0
var state := "free"              # free, pound, bubble, gone, won, held
var face := 1.0
var pace := WALK
var early := 0.0                 # jump pressed a moment too soon
var late := 0.0                  # just left the edge
var rising := false              # the jump button is still down
var hover := 0.0
var hovers := 1
var slide := 0                   # hangs on this wall
var by_wall := 0.0; var last_wall := 0
var lock := 0.0
var stun := 0.0
var safe := 0.0
var power := 0                   # 1 a patch, 2 a patch and yarn
var low := false
var wait := 0.0
var since := 0.0                 # in this state
var row := 0                     # hits without touching the ground
var carry: Variant = null        # somebody on my hands
var by: Variant = null           # who carries me
var thrown := 0.0
var keys := 0
var buttons := 0
var cool := 0.0
var squash := 0.0                # for the picture: just landed or was jumped on
var was_down := false
var turned := 0.0
var score := 0.0
var brain: Variant = null
static func blank() -> Dictionary: return {x = 0.0, y = 0.0, jump = false, jumped = false, act = false, acted = false}
func alive() -> bool: return state in ["free", "pound", "held"]
func be(s: String) -> void: state = s; since = 0.0
func set_low(on: bool) -> void:
	if on == low: return
	if not on and stage.blocked(Rect2(p.x - half + 0.02, p.y + 0.55, half * 2.0 - 0.04, 0.38)): return
	low = on; tall = 0.55 if on else 0.95

func step(dt: float, w: Dictionary) -> void:
	since += dt; safe = maxf(0.0, safe - dt); cool = maxf(0.0, cool - dt); squash = maxf(0.0, squash - dt * 4.0); thrown = maxf(0.0, thrown - dt); drop = maxf(0.0, drop - dt)
	match state:
		"gone": wait -= dt; p += v * dt; v.y -= 30.0 * dt; if wait <= 0.0: be("bubble"); v = Vector2.ZERO; p = stage.eye + Vector2(-4.0 + seat * 2.0, stage.tall_view() * 0.5 - 1.0)
		"bubble": float_(dt, w)
		"held": held(dt, w)
		"won": v.x = move_toward(v.x, 0.0, 30.0 * dt); fall(dt, true); stage.shift(self, dt); if ground and since > 0.4 and fmod(since, 0.9) < dt: v.y = 9.0
		_: walk(dt, w)
	was_down = w.y < -0.55

func walk(dt: float, w: Dictionary) -> void:
	stun = maxf(0.0, stun - dt); lock = maxf(0.0, lock - dt); by_wall = maxf(0.0, by_wall - dt); early = maxf(0.0, early - dt)
	if stun > 0.0: w = blank()
	if w.jumped: early = EARLY
	if not w.jump: rising = false
	var x: float = w.x if absf(w.x) > 0.18 else 0.0
	if ground: late = COYOTE; hovers = 1; row = 0; hover = 0.0
	else: late = maxf(0.0, late - dt)
	if state == "pound":
		v.x = 0.0
		if since < 0.16: v.y = 1.5
		else: v.y = -24.0
		if since > 0.16 and (w.y > 0.5 or w.jumped): be("free"); v.y = -4.0
		stage.shift(self, dt); if ground: be("free"); squash = 1.0; stage.slam(self)
		elif since > 0.2: stage.smash_under(self)
		return
	set_low(ground and w.y < -0.55 and carry == null or low and stage.blocked(Rect2(p.x - half + 0.02, p.y + 0.55, half * 2.0 - 0.04, 0.38)))
	# Along the ground: a walk grows into a run by itself.
	var want := 0.0
	if x != 0.0 and lock <= 0.0:
		if absf(x) > 0.75 and signf(v.x) == signf(x) and absf(v.x) > WALK * 0.8: pace = move_toward(pace, RUN, dt * (4.2 if ground else 1.0))
		elif absf(v.x) < WALK * 0.7: pace = WALK
		want = x * pace; face = signf(x)
	if low and ground: want *= 0.0 if absf(v.x) > 3.0 else 0.35
	if carry: want *= 0.86
	var turning := ground and x != 0.0 and signf(v.x) == -signf(x) and absf(v.x) > 3.0
	if turning and turned <= 0.0: stage.cue("turn", p)
	turned = 0.14 if turning else maxf(0.0, turned - dt)
	var grip := (26.0 if low else 46.0 if x == 0.0 else 78.0 if turning else 44.0) if ground else (14.0 if x == 0.0 else 36.0)
	if lock <= 0.0: v.x = move_toward(v.x, want, grip * dt)
	if ground and under == 60: p.x += stage.push(self, -2.6 * dt)
	if ground and under == 62: p.x += stage.push(self, 2.6 * dt)
	# Down in the air is a pound.
	if not ground and w.y < -0.55 and not was_down and lock <= 0.0 and v.y < 12.0 and carry == null and by_wall <= 0.0:
		be("pound"); v = Vector2(0, 1.5); stage.cue("spin", p); return
	# On a wall.
	slide = 0
	if not ground and wall != 0 and signf(x) == float(wall) and carry == null and stage.grippy(self, wall):
		by_wall = 0.12; last_wall = wall
		if v.y < 0.0: slide = wall; hovers = 1
	if early > 0.0:
		if ground and w.y < -0.55 and under == 45: drop = 0.22; early = 0.0; ground = false; p.y -= 0.03; ride = null
		elif late > 0.0: leap()
		elif by_wall > 0.0: v = Vector2(-last_wall * 7.4, 14.6); face = -last_wall; lock = 0.15; by_wall = 0.0; rising = true; early = 0.0; pace = WALK; stage.cue("wall", p + Vector2(last_wall * 0.3, 0.4))
		elif w.jumped and hovers > 0: hovers -= 1; hover = 0.30; v.y = maxf(v.y, 5.6); early = 0.0; stage.cue("hover", p)
	fall(dt, w.jump); hover = maxf(0.0, hover - dt)
	var air := not ground; var speed := v.y
	stage.shift(self, dt)
	if air and ground:
		squash = clampf(-speed / 16.0, 0.0, 1.0)
		if speed < -3.0: stage.cue("land", p, -speed)
	if head.x >= 0: stage.bump(head, self); rising = false
	hands(dt, w)
func leap() -> void:
	v.y = JUMP * (1.0 + 0.05 * clampf((absf(v.x) - WALK) / (RUN - WALK), 0.0, 1.0)); rising = true; early = 0.0; late = 0.0; ground = false
	if ride: v.x += clampf(ride.d.x * 60.0, -4.0, 4.0) * 0.5; ride = null
	stage.cue("jump", p)
func fall(dt: float, held_: bool) -> void:
	var g := DOWN if v.y <= 0.0 else (UP if held_ and rising else UP * 2.7)
	if hover > 0.0: g = 9.0
	elif absf(v.y) < 2.2 and held_: g *= 0.62           # hangs a moment at the top
	v.y = maxf(v.y - g * dt, -3.0 if slide != 0 else -FALL)
	v.y += stage.wind(p + Vector2(0, 0.4)) * dt
	v.y = minf(v.y, 26.0)
func bounce(strong: bool) -> void: v.y = 17.4 if strong else 11.0; rising = strong; ground = false; hovers = 1; if state == "pound": be("free")

# ---- hands: throw yarn, lift a friend, throw a friend
func hands(_dt: float, w: Dictionary) -> void:
	if carry:
		if not carry.state == "held": carry = null
		elif w.acted: toss(w)
		return
	if not w.acted or stun > 0.0: return
	if stage.grabs:
		for o: Variant in stage.pals:
			if o != self and o.state == "free" and o.carry == null and absf(o.p.x - p.x) < 1.05 and absf(o.p.y - p.y) < 0.8 and (o.p.x - p.x) * face > -0.35:
				carry = o; o.by = self; o.be("held"); stage.cue("lift", p); return
	if power == 2 and cool <= 0.0: cool = 0.28; stage.yarn(self)
	elif cool <= 0.0: cool = 0.35; stage.poke(self)
func toss(w: Dictionary) -> void:
	var o: Variant = carry; carry = null; o.by = null; o.be("free"); o.thrown = 0.7; o.hovers = 1; o.lock = 0.18; o.face = face
	o.v = Vector2(0, 19.0) if w.y > 0.5 else Vector2(face * 11.5 + v.x * 0.5, 9.5); stage.cue("throw", p)
func held(_dt: float, w: Dictionary) -> void:
	if by == null or not by.alive() or by.carry != self: by = null; be("free"); return
	p = by.p + Vector2(0, by.tall + 0.02); v = by.v; face = by.face
	if stage.blocked(Rect2(p.x - half + 0.03, p.y + 0.05, half * 2.0 - 0.06, tall - 0.1)): by.carry = null; by = null; be("free"); return
	if w.jumped: by.carry = null; by = null; be("free"); v.y = 15.5; rising = true; hovers = 1; stage.cue("jump", p)
func let_go() -> void:
	if carry: carry.by = null; carry.be("free"); carry = null
	if by: by.carry = null; by = null

# ---- getting hurt
func hurt(from := Vector2.ZERO) -> void:
	if safe > 0.0 or not alive(): return
	if power > 0: power -= 1; safe = 1.7; stun = 0.18; v = Vector2(signf(p.x - from.x) * 5.0, 8.0); stage.cue("ouch", mid()); if state != "free": be("free"); return
	pop()
	if power == 0: pass
func pop() -> void:
	if not alive(): return
	let_go(); be("gone"); wait = 0.9; power = 0; set_low(false); v = Vector2(0, 11); stage.cue("pop", mid()); stage.popped(self)
func float_(dt: float, w: Dictionary) -> void:
	var to: Vector2 = stage.eye + Vector2(sin(stage.time * 0.9 + seat * 2.0) * 3.0, 1.5 + cos(stage.time * 0.7 + seat))
	var near: Variant = stage.nearest(p, self)
	if near: to = to.lerp(near.mid() + Vector2(0, 0.6), 0.9 if w.jump or w.act else clampf(since / 9.0, 0.0, 0.85))
	v = v.lerp((to - p).limit_length(1.0) * (5.0 if w.jump or w.act else 2.8) + Vector2(w.x, w.y) * 2.2, 1.0 - exp(-2.5 * dt)); p += v * dt
	if near and near.mid().distance_to(p + Vector2(0, 0.45)) < 1.25 and since > 0.4: free_()
func free_() -> void: be("free"); safe = 1.6; v = Vector2(0, 9.0); set_low(false); hovers = 1; stage.cue("free", mid())
func put(where: Vector2) -> void: let_go(); p = where; v = Vector2.ZERO; be("free"); safe = 1.0; set_low(false); ground = false; ride = null; pace = WALK
