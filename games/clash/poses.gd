extends RefCounted
# How a fighter holds themselves, moment by moment. Parts of the height, x
# forward and y up from the feet. body.gd turns a pose into bones.
const F = preload("fighter.gd")
const Motion = preload("motion.gd")
# Hip, lean of the back, chest and whole-body turns; near hand A, far hand B,
# near foot C, far foot D, head; then the third direction and the small things.
enum {HX, HY, LEAN, TWIST, ROLL, AX, AY, BX, BY, CX, CY, DX, DY, HEAD, AZ, BZ, CZ, DZ, HIPT, TILT, SIDE, BOW, YAW, LOOK, EA, EB, FA, FB, PA, PB, TA, TB, KNEE, SIZE}
const STAND := [0.0, 0.43, 0.08, 0.15, 0.0, 0.20, 0.62, 0.12, 0.60, 0.13, 0.0, -0.13, 0.0, 0.0,
	0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.15, 0.15, 0.85, 0.85, 0.0, 0.0, 0.0, 0.0, 0.0]
var f
var body                      # turns a pose into limbs, and knows how long they are
var fig := {}
var id := ""
var H := 14.0
var clock := 0
var walk := 0.0
var tracks := {}
var out_mode := ""
var blade := Vector3(0.45, 0.9, 0.0)
var cutting := false
var luck := RandomNumberGenerator.new()

func setup(fighter, figure: Dictionary):
	f = fighter
	fig = figure
	id = f.kit.id
	H = f.kit.h

static func stand(more := {}, from := STAND) -> Array:
	var p := from.duplicate()
	for k in more: p[k] = more[k]
	return p

# Hands and feet go round a joint, not straight through the body.
static func blend(a: Array, b: Array, k: float):
	if k <= 0.0: return
	if k >= 1.0:
		for i in SIZE: a[i] = b[i]
		return
	var top := Vector2(lerpf(a[HX], b[HX], k) + lerpf(a[LEAN], b[LEAN], k) * 0.24, lerpf(a[HY], b[HY], k) + 0.27)
	var low := Vector2(lerpf(a[HX], b[HX], k), lerpf(a[HY], b[HY], k))
	for q in [[AX, AY, top], [BX, BY, top], [CX, CY, low], [DX, DY, low]]:
		var p: Vector2 = Vector2(a[q[0]], a[q[1]]) - q[2]
		var r: Vector2 = Vector2(b[q[0]], b[q[1]]) - q[2]
		var out: Vector2
		if p.length() > 0.05 and r.length() > 0.05 and p.distance_to(r) > 0.12: out = Vector2.RIGHT.rotated(lerp_angle(p.angle(), r.angle(), k)) * lerpf(p.length(), r.length(), k)
		else: out = p.lerp(r, k)
		a[q[0]] = q[2].x + out.x
		a[q[1]] = q[2].y + out.y
	for i in SIZE:
		if i < AX or i > DY: a[i] = lerpf(a[i], b[i], k)

static func mixed(a: Array, b: Array, k: float) -> Array:
	var out := a.duplicate()
	blend(out, b, k)
	return out

# ---- Which one now ---------------------------------------------------------
func idle() -> Array:
	var p := ease_in()
	if id == "sable": return p
	# Longer arms than these were set down for: elbows bent, fists up.
	var up: float = {brick = 0.0, juno = 0.04, mako = 0.09, pip = 0.05}.get(id, 0.075)
	p[AX] *= {brick = 0.52, pip = 0.62, mako = 0.70}.get(id, 0.80); p[BX] *= 0.85
	p[AY] += up; p[BY] += up
	return p

func ease_in() -> Array:
	var slow: float = {kite = 0.13, brick = 0.055, sable = 0.075, juno = 0.06, pepper = 0.10, mako = 0.065, wren = 0.08, pip = 0.12}[id]
	var w := sin(clock * slow)
	var w2 := sin(clock * slow - 0.9)
	match id:
		"kite":        # on the toes, never still
			var hop := absf(sin(clock * 0.095))
			return stand({HY: 0.405 + hop * 0.022, HX: 0.012 * sin(clock * 0.095), LEAN: 0.20, TWIST: -0.10 + 0.05 * w, AX: 0.215, AY: 0.60 + 0.016 * w2, BX: 0.165, BY: 0.64 - 0.014 * w2, CX: 0.155, DX: -0.155, TA: 0.15 + hop * 0.35, TB: 0.45 + hop * 0.35, HEAD: 0.05 * w, HIPT: -0.1})
		"brick":       # a wall that breathes
			return stand({HY: 0.365 + w * 0.007, LEAN: 0.22, BOW: 0.10 + 0.03 * w, TWIST: 0.05, AX: 0.27, AY: 0.42 + 0.016 * w2, BX: 0.06, BY: 0.40 + 0.016 * w2, CX: 0.17, DX: -0.17, AZ: 0.07, BZ: -0.05, EA: 0.55, EB: 0.55, FA: 0.55, FB: 0.55, HEAD: -0.12, CZ: 0.03, DZ: -0.03})
		"sable":       # side on, blade forward, the other hand behind
			return stand({HY: 0.452 + w * 0.006, LEAN: 0.02, TWIST: 0.55, HIPT: 0.45, AX: 0.25, AY: 0.60 + 0.012 * w2, BX: -0.13, BY: 0.50, BZ: -0.02, CX: 0.18, DX: -0.17, EA: 0.0, EB: 0.55, FB: 0.35, HEAD: -0.04, LOOK: 0.1})
		"pepper":      # bouncing a little, mitts up, ready to serve
			var beat := absf(sin(clock * 0.075))
			return stand({HY: 0.408 + beat * 0.014, LEAN: 0.12, TWIST: 0.10 + 0.05 * w, AX: 0.23, AY: 0.60 + 0.014 * w2, BX: 0.10, BY: 0.62 - 0.012 * w2, CX: 0.15, DX: -0.14, AZ: 0.03, BZ: -0.02, EA: 0.35, EB: 0.35, FA: 0.35, FB: 0.35, TB: 0.2 + beat * 0.2, HEAD: 0.05 * w})
		"mako":        # low and wide, hands open, looking for a grip
			return stand({HX: 0.02 * sin(clock * 0.04), HY: 0.362 + w * 0.006, LEAN: 0.36, BOW: 0.06, TWIST: 0.10 * sin(clock * 0.04), AX: 0.30, AY: 0.50 + 0.022 * w2, BX: 0.20, BY: 0.54 - 0.022 * w2, AZ: 0.10, BZ: -0.10, CX: 0.18, DX: -0.17, EA: 0.75, EB: 0.75, FA: 0.35, FB: 0.35, PA: 0.3, PB: 0.3, HEAD: -0.30, CZ: 0.04, DZ: -0.04})
		"wren":        # upright, one arm drawn back along the bow
			return stand({HY: 0.438 + w * 0.006, LEAN: 0.03, TWIST: 0.45, HIPT: 0.3, AX: 0.25, AY: 0.57 + 0.012 * w2, BX: -0.02, BY: 0.60, CX: 0.15, DX: -0.13, EA: 0.25, EB: 0.85, FA: 0.7, FB: 0.8, TB: 0.25, HEAD: -0.03 + 0.04 * sin(clock * 0.03), LOOK: 0.1})
		"pip":         # cannot stand still at all
			var spring := absf(sin(clock * 0.10))
			return stand({HY: 0.405 + spring * 0.030, LEAN: 0.05, TWIST: 0.12 * w, SIDE: 0.05 * sin(clock * 0.10), AX: 0.23, AY: 0.58 + 0.03 * spring, BX: -0.06, BY: 0.58 + 0.03 * (1.0 - spring), AZ: 0.08, BZ: -0.08, CX: 0.10, DX: -0.10, EA: 0.7, EB: 0.7, FA: 0.4, FB: 0.4, HEAD: 0.06 * w})
	return stand({HY: 0.475 + w * 0.020, LEAN: 0.02, TWIST: -0.15, AX: 0.19, AY: 0.55 + 0.03 * w2, BX: -0.10, BY: 0.55 + 0.03 * w, AZ: 0.05, BZ: -0.10, CX: 0.03, CY: 0.055 + w * 0.014, DX: -0.09, DY: 0.10 + w2 * 0.014, EA: 0.35, EB: 0.35, FA: 0.25, FB: 0.25, PA: 0.4, PB: 0.4, SIDE: 0.03 * w2, HEAD: 0.04 * w})

func want(clock_: int, walk_: float) -> Array:
	clock = clock_
	walk = walk_
	cutting = false
	if id == "sable": blade = steel()
	if out_mode != "": return ending()
	var p := idle()
	var w := sin(clock * 0.09)
	var k: float = clampf(f.t / float(maxi(1, f.lag)), 0.0, 1.0)
	match f.state:
		F.WALK, F.DASH, F.RUN: return stride(p, absf(f.v.x))
		F.TURN: p[TWIST] -= 0.9 * sin(k * PI); p[HY] -= 0.03 * sin(k * PI); p[TA] = 0.5
		F.BRAKE, F.PIVOT: p = stand({HX: -0.10, HY: 0.345, LEAN: -0.22, BOW: 0.25, TWIST: 0.5, AX: 0.20, AY: 0.74, BX: -0.26, BY: 0.70, CX: 0.24, DX: -0.12, FA: 0.2, FB: 0.2, EA: 0.7, EB: 0.7, TA: -0.35, TB: 0.2})
		F.CROUCH: p = stand({HY: 0.215 + 0.004 * w, LEAN: 0.42, BOW: 0.15, AX: 0.24, AY: 0.38, BX: 0.16, BY: 0.40, CX: 0.16, DX: -0.17, TB: 0.8, HEAD: -0.45, CZ: 0.03, DZ: -0.03})
		F.SQUAT: p = stand({HY: 0.255, LEAN: 0.40, BOW: 0.15, AX: -0.18, AY: 0.42, BX: -0.22, BY: 0.40, HEAD: -0.35, FA: 0.6, FB: 0.6, TA: 0.2, TB: 0.3})
		F.LAND:
			var e := smoothstep(0.0, 1.0, k)
			p = mixed(stand({HY: 0.235, LEAN: 0.42, BOW: 0.12, AX: 0.26, AY: 0.36, BX: -0.24, BY: 0.44, CX: 0.18, DX: -0.17, AZ: 0.06, BZ: -0.06, FA: 0.25, FB: 0.25, HEAD: -0.4, TB: 0.5}), p, e * 0.6)
		F.AIR: p = airborne()
		F.SHIELD, F.BLOCKED, F.UNSHIELD:
			p = stand({HY: 0.32, LEAN: 0.22, BOW: 0.12, TWIST: 0.1, AX: 0.21, AY: 0.68, BX: 0.19, BY: 0.60, CX: 0.16, DX: -0.18, EA: 0.35, EB: 0.35, HEAD: 0.18, AZ: -0.04, BZ: 0.05})
			if f.state == F.BLOCKED: p[HX] = -0.06; p[LEAN] = 0.0; p[DX] = -0.22
		F.ROLL, F.TECH, F.WALLED:
			p = tucked()
			if f.dir.x: p[ROLL] = -TAU * smoothstep(0.0, 1.0, clampf(k * 1.15, 0, 1)) * signf(f.dir.x) * f.face
		F.SPOT: p = stand({HY: 0.36, LEAN: 0.1, TWIST: 1.0 * sin(k * PI), YAW: -TAU * smoothstep(0.0, 1.0, k), AX: 0.12, AY: 0.62, BX: 0.02, BY: 0.60, TA: 0.6, TB: 0.6})
		F.DODGE:
			p = stand({HY: 0.40, LEAN: 0.30, AX: 0.12, AY: 0.66, BX: 0.02, BY: 0.58, CX: 0.12, CY: 0.22, DX: -0.06, DY: 0.13, HEAD: 0.2})
			p[ROLL] = -f.v.x * f.face * 0.14
		F.HELPLESS:
			p = stand({HY: 0.43, LEAN: -0.10, BOW: -0.15, AX: 0.20, AY: 1.00, BX: -0.18, BY: 1.02, CX: 0.07 + 0.05 * sin(clock * 0.3), CY: 0.06, DX: -0.10 - 0.05 * sin(clock * 0.3), DY: 0.11, EA: 0.8, EB: 0.8, FA: 0.1, FB: 0.1, AZ: 0.08, BZ: -0.08, HEAD: -0.2})
		F.GRAB:
			var g := smoothstep(0.0, 1.0, clampf(f.t / 7.0, 0, 1)) * (1.0 if f.t < 14 else maxf(0.0, 1.0 - (f.t - 14) / 14.0))
			p = mixed(stand({LEAN: 0.0, TWIST: -0.5, AX: 0.02, AY: 0.60, BX: 0.02, BY: 0.60, FA: 0.0, FB: 0.0, CX: 0.18, DX: -0.18}), stand({HX: 0.10, HY: 0.39, LEAN: 0.45, TWIST: 0.45, AX: 0.60, AY: 0.62, BX: 0.52, BY: 0.60, FA: 0.35, FB: 0.35, CX: 0.24, DX: -0.22, TB: 0.8}), g)
		F.HOLD: p = stand({LEAN: 0.18, TWIST: 0.2, AX: 0.40, AY: 0.66, BX: 0.36, BY: 0.62, CX: 0.17, DX: -0.19, FA: 0.9, FB: 0.9, HY: 0.40 + 0.006 * w}) if f.lag <= 14 else stand({LEAN: 0.30, TWIST: -0.3, AX: 0.38, AY: 0.66, BX: 0.42, BY: 0.70, CX: 0.20, DX: -0.19})
		F.THROW: p = thrown()
		F.HELD: p = stand({HY: 0.46, LEAN: -0.20, AX: 0.12 + 0.03 * sin(clock * 0.5), AY: 0.72, BX: 0.10, BY: 0.70, CX: 0.10 + 0.06 * sin(clock * 0.45), CY: 0.06, DX: -0.08 - 0.06 * sin(clock * 0.45), DY: 0.05, HEAD: -0.45, FA: 0.7, FB: 0.7})
		F.HURT: p = hurt()
		F.TUMBLE:
			p = stand({HY: 0.43, LEAN: 0.1, BOW: -0.25, AX: 0.34, AY: 0.86, BX: -0.32, BY: 0.80, CX: 0.24, CY: 0.12, DX: -0.22, DY: 0.16, FA: 0.1, FB: 0.1, EA: 0.8, EB: 0.8, HEAD: -0.3, AZ: 0.10, BZ: -0.10})
			p[ROLL] = clock * 0.17
		F.DOWN: p = stand({HX: 0.04, HY: 0.09, LEAN: 0.0, ROLL: 1.52, AX: 0.10, AY: 0.42, BX: -0.03, BY: 0.36, AZ: 0.10, BZ: -0.12, CX: 0.10, CY: -0.24, DX: 0.02, DY: -0.32, FA: 0.2, FB: 0.2, HEAD: 0.2})
		F.GETUP:
			if f.key == "attack" and f.t > 12: p = struck(Vector2(0.55, 0.15), "ff", null)
			else: p = mixed(stand({HY: 0.13, LEAN: 0.9, BOW: 0.2, AX: 0.26, AY: 0.06, BX: 0.10, BY: 0.05, CX: 0.10, DX: -0.20, TB: 0.9, FA: 0.1, FB: 0.1, HEAD: -0.5, ROLL: 1.0 * maxf(0.0, 1.0 - k * 2.4)}), p, smoothstep(0.2, 1.0, k))
		F.LEDGE: p = stand({HY: 0.36, LEAN: 0.06, TWIST: 0.1, AX: 0.20, AY: 0.885, BX: 0.16, BY: 0.885, CX: 0.03 + 0.03 * w, CY: -0.06, DX: -0.05 + 0.04 * w, DY: -0.01, FA: 0.75, FB: 0.75, EA: 0.3, EB: 0.3, HEAD: -0.5, AZ: 0.04, BZ: -0.04})
		F.CLIMB: p = tucked() if f.key in ["roll", "jump"] else mixed(stand({HY: 0.26, LEAN: 0.75, AX: 0.30, AY: 0.12, BX: 0.22, BY: 0.12, CX: 0.16, CY: 0.05, DX: -0.10, DY: -0.05, FA: 0.1, FB: 0.1, HEAD: -0.5}), p, smoothstep(0.5, 1.0, k))
		F.BROKEN: p = stand({HY: 0.43, LEAN: -0.35, BOW: -0.35, AX: 0.32, AY: 0.96, BX: -0.32, BY: 0.94, CX: 0.18, CY: 0.12, DX: -0.20, DY: 0.10, HEAD: -0.7, FA: 0.0, FB: 0.0, EA: 0.8, EB: 0.8})
		F.DIZZY:
			var s := sin(clock * 0.07)
			var c := cos(clock * 0.07)
			p = stand({HX: 0.05 * s, HY: 0.375 + 0.01 * c, LEAN: 0.24 + 0.12 * s, SIDE: 0.14 * c, AX: 0.13 + 0.05 * s, AY: 0.33, BX: 0.03 + 0.05 * s, BY: 0.33, HEAD: 0.5 * c, FA: 0.2, FB: 0.2, CZ: 0.03, DZ: -0.03})
		F.TAUNT: p = taunt(k)
		F.CLASH, F.LETGO: p = stand({HX: -0.10, HY: 0.39, LEAN: -0.28, BOW: -0.1, AX: 0.02, AY: 0.82, BX: -0.24, BY: 0.70, CX: 0.18, DX: -0.24, FA: 0.3, FB: 0.3, EA: 0.7, EB: 0.7, HEAD: 0.2})
		F.REBIRTH: p = taunt(0.5)
		F.ATTACK: p = attack()
	return p

# The rocket fist is away.
func handless() -> bool: return f.state == F.ATTACK and f.move.get("script", "") == "fist" and f.t > 14 and f.t < 42

func airborne() -> Array:
	var rise := clampf(f.v.y / 1.6, -1.0, 1.0)
	var go: float = clampf(f.v.x * f.face * 0.16, -0.28, 0.28)
	var up := stand({HY: 0.45, LEAN: 0.10, BOW: -0.08, TWIST: 0.45, AX: 0.18, AY: 0.98, BX: -0.20, BY: 0.60, CX: 0.13, CY: 0.23, DX: -0.09, DY: 0.0, EA: 0.35, EB: 0.6, TB: 0.4, HEAD: -0.25, FA: 0.6})
	var top := stand({HY: 0.44, LEAN: 0.16, TWIST: 0.1, AX: 0.27, AY: 0.74, BX: -0.20, BY: 0.72, CX: 0.13, CY: 0.20, DX: -0.05, DY: 0.13, EA: 0.7, EB: 0.7, AZ: 0.08, BZ: -0.08, FA: 0.35, FB: 0.35})
	var down := stand({HY: 0.44, LEAN: 0.10, BOW: 0.08, TWIST: -0.1, AX: 0.28, AY: 0.90, BX: -0.26, BY: 0.92, CX: 0.13, CY: 0.07, DX: -0.12, DY: 0.15, EA: 0.85, EB: 0.85, AZ: 0.10, BZ: -0.10, FA: 0.15, FB: 0.15, HEAD: 0.2})
	match id:
		"brick":
			up = stand({HY: 0.40, LEAN: 0.15, AX: 0.26, AY: 0.86, BX: -0.20, BY: 0.80, CX: 0.14, CY: 0.15, DX: -0.12, DY: 0.06, EA: 0.6, EB: 0.6, FA: 0.8, FB: 0.8})
			down = stand({HY: 0.40, LEAN: 0.15, AX: 0.34, AY: 0.74, BX: -0.28, BY: 0.76, CX: 0.17, CY: 0.07, DX: -0.15, DY: 0.10, EA: 0.9, EB: 0.9, AZ: 0.08, BZ: -0.08, FA: 0.4, FB: 0.4})
		"juno":
			up = stand({HY: 0.46, LEAN: 0.05, BOW: -0.12, AX: 0.16, AY: 0.90, BX: -0.22, BY: 0.50, CX: 0.02, CY: 0.05, DX: -0.10, DY: 0.13, EA: 0.4, EB: 0.7, FA: 0.1, FB: 0.1, TA: 0.4, TB: 0.6, HEAD: -0.3})
			down = stand({HY: 0.46, LEAN: 0.05, AX: 0.27, AY: 0.74 + 0.03 * sin(clock * 0.12), BX: -0.27, BY: 0.74 - 0.03 * sin(clock * 0.12), CX: 0.04, CY: 0.05, DX: -0.09, DY: 0.15, EA: 0.8, EB: 0.8, AZ: 0.10, BZ: -0.10, FA: 0.1, FB: 0.1, TA: 0.4, TB: 0.6})
			top = down
		"mako":
			up = stand({HY: 0.41, LEAN: 0.12, BOW: -0.10, AX: 0.24, AY: 0.92, BX: -0.20, BY: 0.88, CX: 0.14, CY: 0.16, DX: -0.12, DY: 0.05, EA: 0.7, EB: 0.7, FA: 0.2, FB: 0.2, HEAD: -0.25})
			down = stand({HY: 0.41, LEAN: 0.30, AX: 0.36, AY: 0.72, BX: -0.26, BY: 0.74, CX: 0.15, CY: 0.09, DX: -0.16, DY: 0.12, EA: 0.9, EB: 0.9, AZ: 0.12, BZ: -0.12, FA: 0.2, FB: 0.2, HEAD: -0.15})
		"wren":        # arms out: the cape does the rest
			down = stand({HY: 0.45, LEAN: 0.22, BOW: -0.10, AX: 0.36, AY: 0.80 + 0.012 * sin(clock * 0.2), BX: -0.36, BY: 0.80 + 0.012 * sin(clock * 0.2), CX: 0.02, CY: 0.07, DX: -0.14, DY: 0.15, EA: 0.9, EB: 0.9, AZ: 0.12, BZ: -0.12, FA: 0.1, FB: 0.1, TA: 0.6, TB: 0.6, HEAD: -0.10})
		"pip":
			var kick := sin(clock * 0.45) * 0.05
			up = stand({HY: 0.46, LEAN: 0.0, AX: 0.20, AY: 1.05, BX: -0.20, BY: 1.05, CX: 0.08, CY: 0.05 + kick, DX: -0.08, DY: 0.05 - kick, EA: 0.8, EB: 0.8, FA: 0.2, FB: 0.2, AZ: 0.08, BZ: -0.08, HEAD: -0.15})
			down = stand({HY: 0.46, LEAN: 0.05, AX: 0.30, AY: 0.82 + kick, BX: -0.30, BY: 0.82 - kick, CX: 0.10, CY: 0.06 + kick, DX: -0.10, DY: 0.06 - kick, EA: 0.9, EB: 0.9, FA: 0.1, FB: 0.1, AZ: 0.08, BZ: -0.08})
			top = down
		"sable":
			up[AY] = 0.70; up[AX] = 0.24; up[BY] = 0.52
			down[AY] = 0.74; down[AX] = 0.27
	var p := mixed(top, up, smoothstep(0.0, 0.8, rise)) if rise > 0.0 else mixed(top, down, smoothstep(0.0, 0.9, -rise))
	p[LEAN] += go
	if f.fast: p[CY] = 0.0; p[DY] = 0.03; p[AY] = maxf(p[AY], 0.98); p[BY] = 1.0; p[TA] = 0.7; p[TB] = 0.7
	return p

func hurt() -> Array:
	# Where it struck decides how it hurts.
	var low: bool = f.launch.is_empty() == false and f.launch.get("ang", 0) == 270
	var p := stand({HX: -0.06, HY: 0.40, LEAN: -0.48, BOW: -0.25, TWIST: -0.7, AX: 0.26, AY: 0.82, BX: -0.22, BY: 0.86, CX: 0.18, CY: 0.0 if f.ground else 0.12, DX: -0.17, DY: 0.0 if f.ground else 0.05, HEAD: -0.7, FA: 0.1, FB: 0.1, EA: 0.6, EB: 0.6})
	if f.t % 1000 < 0 or low or f.percent > 0 and int(f.percent) % 3 == 0 and f.kb < 80.0:     # folded over
		p = stand({HX: -0.10, HY: 0.38, LEAN: 0.55, BOW: 0.35, TWIST: 0.3, AX: 0.24, AY: 0.46, BX: 0.20, BY: 0.42, CX: 0.16, CY: 0.0 if f.ground else 0.10, DX: -0.10, DY: 0.0 if f.ground else 0.06, HEAD: 0.5, FA: 0.2, FB: 0.2})
	if f.kb >= 80.0:
		var fly: Vector2 = f.kv if f.launch.is_empty() else Vector2(-f.face, 0.5)
		# Flying: doubled up, arms and legs trailing.
		p = stand({HY: 0.42, LEAN: 0.30, BOW: 0.30, AX: 0.40, AY: 0.66, BX: 0.36, BY: 0.74, CX: 0.36, CY: 0.20, DX: 0.30, DY: 0.08, HEAD: 0.45, FA: 0.1, FB: 0.1, AZ: 0.08, BZ: -0.08, TA: 0.3, TB: 0.3})
		p[ROLL] = clampf(-fly.y * 0.25, -0.9, 0.9) + 0.35
	return p

func tucked() -> Array: return stand({HY: 0.27, LEAN: 1.05, BOW: 0.45, AX: 0.22, AY: 0.28, BX: 0.20, BY: 0.24, CX: 0.18, CY: 0.15, DX: 0.10, DY: 0.10, HEAD: 0.6, FA: 0.6, FB: 0.6, TA: 0.5, TB: 0.5})

func stride(p: Array, speed: float) -> Array:
	var run: bool = f.state != F.WALK
	var far := 0.32 if run else 0.185
	# The feet cover the ground they stand on.
	var w := walk / H * PI / (far * (2.5 if run else 2.05))
	var s := sin(w)
	var c := cos(w)
	var q := p.duplicate()
	if id == "juno":                    # she glides
		var lean := clampf(speed * 0.30, 0.0, 0.62)
		return stand({HX: 0.02, HY: 0.47 + 0.012 * sin(clock * 0.12), LEAN: lean, BOW: -0.10, TWIST: 0.35, AX: 0.10 if run else 0.16, AY: 0.50, BX: -0.24, BY: 0.52, CX: -0.05 - lean * 0.12, CY: 0.05, DX: -0.17 - lean * 0.18, DY: 0.12 + lean * 0.05, EA: 0.4, EB: 0.6, AZ: 0.10, BZ: -0.12, FA: 0.1, FB: 0.1, TA: 0.6, TB: 0.8, HEAD: -lean * 0.8, SIDE: 0.03 * sin(clock * 0.09)})
	q[HX] = 0.02
	q[HY] = (0.395 if run else 0.425) + (0.026 if run else 0.012) * cos(w * 2.0 + 0.5)
	q[LEAN] = 0.36 if run else 0.10
	q[BOW] = 0.05
	q[CX] = s * far + 0.02; q[DX] = -s * far + 0.02
	# Up as they come forward, with the heel first and the toes last.
	q[CY] = maxf(0.0, c) * (0.19 if run else 0.075); q[DY] = maxf(0.0, -c) * (0.19 if run else 0.075)
	if run:
		q[CY] += maxf(0.0, -s) * maxf(0.0, c + 0.35) * 0.13; q[DY] += maxf(0.0, s) * maxf(0.0, -c + 0.35) * 0.13
	q[TA] = clampf(-s * 1.1 - 0.1, -0.3, 0.9); q[TB] = clampf(s * 1.1 - 0.1, -0.3, 0.9)
	q[TWIST] = -s * (0.62 if run else 0.32); q[HIPT] = s * 0.38
	q[SIDE] = c * 0.04
	q[AX] = -s * (0.30 if run else 0.17) + 0.07; q[BX] = s * (0.30 if run else 0.17) + 0.07
	q[AY] = 0.52 + (0.13 if run else 0.03) * maxf(0.0, -s) + 0.02; q[BY] = 0.52 + (0.13 if run else 0.03) * maxf(0.0, s) + 0.02
	q[EA] = 0.15; q[EB] = 0.15
	q[HEAD] = -0.25 if run else -0.05
	match id:
		"kite":
			if run:              # low, arms swept back, like the wind itself
				q[LEAN] = 0.66; q[HEAD] = -0.62; q[HY] -= 0.02
				q[AX] = -0.25 - 0.03 * s; q[AY] = 0.60 + 0.03 * c; q[BX] = -0.30 + 0.03 * s; q[BY] = 0.56 - 0.03 * c
				q[EA] = 0.5; q[EB] = 0.5; q[FA] = 0.25; q[FB] = 0.25; q[TWIST] *= 0.5
		"brick":
			q[HY] -= 0.045; q[LEAN] = 0.34 if run else 0.18
			q[AY] -= 0.08; q[BY] -= 0.08; q[EA] = 0.6; q[EB] = 0.6; q[AZ] = 0.06; q[BZ] = -0.06
			q[SIDE] = c * 0.10
		"mako":              # head down, fin up
			q[HY] -= 0.035; q[AY] -= 0.05; q[BY] -= 0.05; q[EA] = 0.7; q[EB] = 0.7; q[AZ] = 0.08; q[BZ] = -0.08; q[SIDE] = c * 0.07
			if run: q[LEAN] = 0.62; q[HEAD] = -0.55; q[AX] = 0.22 - 0.12 * s; q[BX] = 0.16 + 0.12 * s; q[FA] = 0.2; q[FB] = 0.2
		"wren":
			if run: q[LEAN] = 0.48; q[HEAD] = -0.42; q[AX] = -0.20 - 0.05 * s; q[AY] = 0.64 + 0.03 * c; q[BX] = -0.26 + 0.05 * s; q[BY] = 0.62 - 0.03 * c; q[EA] = 0.8; q[EB] = 0.8; q[AZ] = 0.14; q[BZ] = -0.14; q[FA] = 0.1; q[FB] = 0.1
		"pip":
			q[SIDE] = c * 0.12; q[HY] += 0.02 * absf(c); q[EA] = 0.7; q[EB] = 0.7; q[AZ] = 0.08; q[BZ] = -0.08
			if run: q[LEAN] = 0.30; q[AX] = -0.24; q[AY] = 0.72 + 0.03 * s; q[BX] = -0.26; q[BY] = 0.72 - 0.03 * s; q[FA] = 0.1; q[FB] = 0.1
		"sable":
			q[AZ] = 0.0
			if run: q[AX] = -0.20 - 0.04 * s; q[AY] = 0.47 + 0.02 * c; q[EA] = 0.5; q[LEAN] = 0.42; q[HEAD] = -0.4; q[TWIST] = -0.35 - 0.25 * s
			else: q[AX] = 0.18 - 0.05 * s; q[AY] = 0.47
	if f.state == F.DASH and f.t < 6:       # the push-off
		var k: float = 1.0 - f.t / 6.0
		q[LEAN] += 0.28 * k; q[HY] -= 0.05 * k; q[TB] = 1.0
	return q

func taunt(k: float) -> Array:
	var w := sin(clock * 0.25)
	var in_ := smoothstep(0.0, 0.18, k) * (1.0 - smoothstep(0.86, 1.0, k)) if f.state == F.TAUNT else 1.0
	var p: Array
	match id:
		"kite":      # come on then
			p = stand({HY: 0.42 + 0.012 * absf(w), LEAN: 0.12, TWIST: 0.5, AX: 0.42, AY: 0.74, BX: -0.12, BY: 0.47, BZ: 0.02, EB: 1.0, FA: 0.5 + 0.5 * signf(w), PA: 0.9, HEAD: 0.12 * w, CX: 0.12, DX: -0.17, LOOK: 0.0})
		"brick":     # stone against stone
			var hit := pow(absf(sin(clock * 0.13)), 6.0)
			p = stand({HY: 0.355, LEAN: 0.02, BOW: -0.10, TWIST: -0.6, AX: 0.22 - hit * 0.06, AY: 0.62, AZ: 0.10 - hit * 0.12, BX: 0.20 - hit * 0.02, BY: 0.62, BZ: -0.02 + hit * 0.06, EA: 0.9, EB: 0.9, CX: 0.18, DX: -0.18, HEAD: 0.0, FA: 1.0, FB: 1.0})
		"sable":     # a salute
			p = stand({HY: 0.46, LEAN: -0.05, BOW: -0.08, TWIST: 0.15, HIPT: 0.3, AX: 0.13, AY: 0.76, AZ: -0.02, BX: -0.11, BY: 0.50, BZ: 0.0, EA: 0.2, EB: 0.8, CX: 0.10, DX: -0.10, HEAD: 0.10})
		"pepper":    # a kiss for the cook
			var out := smoothstep(0.35, 0.60, k)
			p = stand({HY: 0.415, LEAN: -0.02, BOW: -0.06, TWIST: 0.2 + 0.3 * out, AX: lerpf(0.10, 0.40, out), AY: lerpf(0.80, 0.86, out), AZ: -0.02, BX: -0.10, BY: 0.47, EA: 0.7, EB: 1.0, FA: 1.0 - out, FB: 0.6, PA: 0.6, CX: 0.10, DX: -0.12, HEAD: -0.10 * out})
		"mako":      # jaws, with both arms
			var snap := pow(absf(sin(clock * 0.16)), 4.0)
			p = stand({HY: 0.36, LEAN: 0.18, TWIST: 0.0, AX: 0.42, AY: 0.92 - 0.24 * snap, AZ: -0.02, BX: 0.42, BY: 0.44 + 0.18 * snap, BZ: 0.04, EA: 0.5, EB: 0.5, FA: 0.35, FB: 0.35, CX: 0.18, DX: -0.18, HEAD: -0.15})
		"wren":      # a bow, wings out
			var low := sin(smoothstep(0.1, 0.9, k) * PI)
			p = stand({HY: 0.425, LEAN: 0.55 * low, BOW: 0.15 * low, TWIST: 0.2, AX: 0.30, AY: 0.62 - 0.10 * low, AZ: 0.06, BX: -0.34, BY: 0.66 + 0.14 * low, BZ: -0.08, EA: 0.5, EB: 0.9, FA: 0.1, FB: 0.1, CX: 0.14, DX: -0.16, HEAD: 0.2 * low, TB: 0.3})
		"pip":       # short circuits for joy
			p = stand({HY: 0.44 + 0.05 * absf(w), LEAN: 0.0, AX: 0.22, AY: 1.02 + 0.05 * w, BX: -0.22, BY: 1.02 - 0.05 * w, EA: 0.9, EB: 0.9, FA: 0.0, FB: 0.0, AZ: 0.06, BZ: -0.06, CX: 0.08, CY: 0.05 * maxf(0.0, w), DX: -0.08, DY: 0.05 * maxf(0.0, -w), HEAD: 0.15 * w, YAW: TAU * smoothstep(0.1, 0.9, k) if f.state == F.TAUNT else 0.0})
		_:           # a twirl in the air
			p = stand({HY: 0.52 + 0.03 * w, LEAN: 0.0, BOW: -0.15, AX: 0.20, AY: 0.98, BX: -0.24, BY: 0.70, CX: 0.02, CY: 0.05, DX: -0.10, DY: 0.22, EA: 0.7, EB: 0.8, FA: 0.1, FB: 0.0, PA: 0.8, TA: 0.6, TB: 0.6, HEAD: -0.2, YAW: TAU * smoothstep(0.1, 0.6, k) if f.state == F.TAUNT else 0.0})
	return mixed(idle(), p, in_) if in_ < 1.0 else p

# After the last blow: the winner shows it, the others clap or sulk.
func ending() -> Array:
	var w := sin(clock * 0.10)
	if out_mode == "lose": return stand({HY: 0.40, LEAN: 0.28, BOW: 0.20, AX: 0.10, AY: 0.33, BX: 0.02, BY: 0.33, HEAD: 0.55, FA: 0.3, FB: 0.3, CX: 0.09, DX: -0.09})
	match id:
		"kite":
			var j := absf(sin(clock * 0.09))
			return stand({HY: 0.43 + 0.07 * j, LEAN: 0.0, BOW: -0.14, TWIST: -0.3, AX: 0.13, AY: 1.06 + 0.05 * j, BX: 0.10, BY: 0.60, CX: 0.10, CY: 0.09 * j, DX: -0.10, DY: 0.05 * j, FA: 1.0, HEAD: -0.2, EA: 0.3, EB: 0.7, TA: 0.7, TB: 0.7})
		"brick": return stand({HY: 0.36 + 0.006 * w, LEAN: -0.04, BOW: -0.14 + 0.03 * w, TWIST: -1.1, HIPT: -0.8, AX: 0.13, AY: 0.98 + 0.015 * w, AZ: 0.17, BX: 0.10, BY: 0.98 + 0.015 * w, BZ: -0.17, CX: 0.15, DX: -0.15, EA: 1.0, EB: 1.0, FA: 1.0, FB: 1.0, CZ: 0.06, DZ: -0.06, HEAD: -0.1})
		"sable": return stand({HY: 0.455 + 0.005 * w, LEAN: -0.04, BOW: -0.06, TWIST: 0.2, HIPT: 0.3, AX: 0.33, AY: 0.60, BX: -0.10, BY: 0.51, BZ: 0.02, EB: 0.9, CX: 0.12, DX: -0.12, HEAD: 0.05 + 0.03 * w})
		"pepper": return stand({HY: 0.415 + 0.012 * absf(w), LEAN: -0.04, BOW: -0.08, TWIST: -0.7, HIPT: -0.5, AX: 0.20, AY: 0.99 + 0.02 * w, AZ: 0.10, BX: -0.10, BY: 0.48, BZ: -0.06, EA: 0.7, EB: 1.0, FA: 0.6, FB: 0.6, CX: 0.10, DX: -0.12, HEAD: 0.06 * w})
		"mako": return stand({HY: 0.355 + 0.006 * w, LEAN: 0.06, BOW: -0.10, TWIST: -0.9, HIPT: -0.7, AX: 0.20, AY: 0.58 + 0.01 * w, AZ: 0.20, BX: 0.16, BY: 0.58 + 0.01 * w, BZ: -0.20, EA: 1.0, EB: 1.0, FA: 1.0, FB: 1.0, CX: 0.15, DX: -0.15, CZ: 0.06, DZ: -0.06, HEAD: -0.12})
		"wren": return stand({HY: 0.445 + 0.005 * w, LEAN: -0.05, BOW: -0.08, TWIST: -0.5, HIPT: -0.4, AX: 0.34, AY: 0.84 + 0.02 * w, AZ: 0.10, BX: -0.34, BY: 0.84 + 0.02 * w, BZ: -0.10, EA: 0.9, EB: 0.9, FA: 0.1, FB: 0.1, CX: 0.08, DX: -0.10, HEAD: -0.08})
		"pip":
			var hop := absf(sin(clock * 0.11))
			return stand({HY: 0.43 + 0.09 * hop, LEAN: 0.0, TWIST: -0.6, AX: 0.20, AY: 1.04 + 0.05 * hop, BX: -0.20, BY: 1.04 + 0.05 * hop, AZ: 0.08, BZ: -0.08, CX: 0.10, CY: 0.10 * hop, DX: -0.10, DY: 0.07 * hop, EA: 0.9, EB: 0.9, FA: 0.0, FB: 0.0, HEAD: 0.08 * w})
	return stand({HY: 0.53 + 0.03 * w, LEAN: 0.0, BOW: -0.12, SIDE: 0.12, TWIST: -0.8, AX: 0.14, AY: 0.86, AZ: 0.10, BX: -0.20, BY: 0.62, CX: 0.02, CY: 0.07, DX: -0.06, DY: 0.24, FA: 0.1, FB: 0.2, EA: 0.9, EB: 0.9, PA: -0.8, TA: 0.6, TB: 0.7, HEAD: 0.05 * w})

func thrown() -> Array:
	var rel: float = f.move.get("rel", 12)
	var k := clampf(f.t / maxf(1.0, rel), 0, 1)
	var after := clampf((f.t - rel) / 14.0, 0, 1)
	var a := stand({LEAN: 0.15, TWIST: -0.5, HX: -0.04, AX: 0.34, AY: 0.62, BX: 0.32, BY: 0.60, CX: 0.18, DX: -0.20})
	var b := stand({HX: 0.10, LEAN: 0.42, TWIST: 1.1, HIPT: 0.6, AX: 0.60, AY: 0.70, BX: 0.44, BY: 0.62, CX: 0.24, DX: -0.24, TB: 1.0, FA: 0.1, FB: 0.1})
	match f.key:
		"bthrow", "suplex":
			a = stand({LEAN: 0.10, BOW: -0.1, TWIST: 0.0, HY: 0.37, AX: 0.34, AY: 0.74, BX: 0.32, BY: 0.70, CX: 0.18, DX: -0.20})
			b = stand({HX: -0.08, HY: 0.36, LEAN: -0.75, BOW: -0.35, AX: -0.46, AY: 0.80, BX: -0.46, BY: 0.76, CX: 0.22, DX: -0.20, HEAD: -0.6, FA: 0.1, FB: 0.1})
		"uthrow":
			a = stand({HY: 0.30, LEAN: 0.35, AX: 0.30, AY: 0.46, BX: 0.28, BY: 0.44, CX: 0.18, DX: -0.18})
			b = stand({HY: 0.47, LEAN: -0.05, BOW: -0.15, AX: 0.10, AY: 1.14, BX: 0.02, BY: 1.14, HEAD: -0.7, FA: 0.0, FB: 0.0, TA: 0.8, TB: 0.8})
		"dthrow":
			a = stand({HY: 0.45, LEAN: -0.15, AX: 0.20, AY: 1.00, BX: 0.14, BY: 1.00, TA: 0.6, TB: 0.6})
			b = stand({HX: 0.05, HY: 0.27, LEAN: 0.80, BOW: 0.2, AX: 0.40, AY: 0.12, BX: 0.32, BY: 0.12, CX: 0.18, DX: -0.22, TB: 0.8, HEAD: -0.2})
	var p := mixed(a, b, pow(clampf(k * 1.35 - 0.35, 0, 1), 1.6)) if after == 0.0 else b
	return mixed(p, idle(), smoothstep(0.25, 1.0, after))

# ---- Attacks ---------------------------------------------------------------
# Three moments make a blow: the coil, the strike, and what is left over.
func coil(to: Vector2, limb: String, big: float) -> Array:
	var air: bool = not f.ground
	var way := signf(to.x) if absf(to.x) > 0.08 else 1.0
	var high := clampf((to.y - 0.55) * 1.6, -1.0, 1.0)
	var p := stand({HX: -0.05 * way * big, HY: 0.405 - 0.05 * big - 0.04 * maxf(0.0, high), LEAN: -0.22 * way * big, CX: 0.19, DX: -0.20, HEAD: 0.1})
	match limb:
		"hf": p = stand({TWIST: -1.10 * big, HIPT: -0.55 * big, AX: -0.24 * way, AY: 0.62 - high * 0.20, AZ: 0.05, BX: 0.22, BY: 0.64, EA: 0.55, TB: 0.1, TA: 0.2}, p)
		"hb": p = stand({TWIST: 0.95 * big, HIPT: 0.4 * big, BX: -0.24 * way, BY: 0.62 - high * 0.20, BZ: -0.04, AX: 0.22, AY: 0.66, EB: 0.55}, p)
		"both": p = stand({LEAN: -0.32 * way * big, BOW: -0.22 * big, AX: -0.12 * way, AY: 0.86 if to.y < 0.75 else 0.44, BX: -0.16 * way, BY: 0.84 if to.y < 0.75 else 0.42, EA: 0.6, EB: 0.6, FA: 1.0, FB: 1.0, HEAD: -0.2}, p)
		"ff": p = stand({HY: 0.41, LEAN: 0.12 * way, TWIST: 0.45 * big, HIPT: -0.4 * big, CX: 0.06 * way, CY: 0.22, DX: -0.05 * way, AX: 0.20, AY: 0.70, BX: -0.12, BY: 0.62, TB: 0.3, HEAD: 0.0}, p)
		"fb": p = stand({HY: 0.41, LEAN: 0.12 * way, TWIST: -0.45 * big, HIPT: 0.5 * big, DX: 0.05 * way, DY: 0.22, CX: -0.04 * way, AX: 0.20, AY: 0.64, BX: 0.02, BY: 0.70, TA: 0.3, HEAD: 0.0}, p)
		"head": p = stand({HX: -0.10 * way, HY: 0.36, LEAN: -0.35 * way, BOW: -0.35, AX: 0.10, AY: 0.60, BX: 0.02, BY: 0.60, HEAD: -0.4}, p)
		"body": p = stand({HY: 0.34, LEAN: -0.10, TWIST: -0.6, AX: 0.04, AY: 0.62, BX: 0.12, BY: 0.66}, p)
	if air:
		if limb != "ff": p[CY] = 0.18; p[CX] = 0.12
		if limb != "fb": p[DY] = 0.12; p[DX] = -0.10
		p[HY] = 0.44
		p[TA] = 0.4; p[TB] = 0.5
	return p

func struck(to: Vector2, limb: String, second) -> Array:
	var air: bool = not f.ground
	var way := signf(to.x) if absf(to.x) > 0.08 else 1.0
	var high := clampf((to.y - 0.62) * 1.8, -1.0, 1.0)
	var flat := 1.0 - absf(high)
	var p := stand({HX: 0.09 * way * flat, CX: 0.23, DX: -0.23, TB: 0.9, HY: 0.39 + 0.05 * maxf(0.0, high)})
	match limb:
		"hf", "sword":
			p = stand({TWIST: 1.15, HIPT: 0.65, LEAN: clampf(to.x * 0.55, -0.6, 0.55) - 0.12 * maxf(0.0, high), AX: to.x, AY: to.y, AZ: -0.06, BX: -0.20, BY: 0.58, BZ: -0.02, EB: 0.5, EA: 0.25, FA: 1.0, HEAD: -0.15 - 0.35 * high}, p)
			if way < 0.0: p[TWIST] = -1.3; p[LOOK] = -1.4
		"hb":
			p = stand({TWIST: -1.05, HIPT: -0.5, LEAN: clampf(to.x * 0.6, -0.6, 0.6) - 0.12 * maxf(0.0, high), BX: to.x, BY: to.y, BZ: 0.08, AX: -0.05, AY: 0.60, EA: 0.5, EB: 0.2, FB: 1.0, HEAD: -0.15 - 0.35 * high}, p)
		"ff":
			p = stand({HX: 0.05 * way, HY: 0.445 + 0.03 * maxf(0.0, high), LEAN: -0.42 * way - 0.30 * way * maxf(0.0, high), BOW: 0.12 * way, TWIST: 0.65, HIPT: 0.9, CX: to.x, CY: to.y, DX: -0.05 * way, DY: 0.0, AX: -0.16 * way, AY: 0.62, BX: 0.16, BY: 0.72, EA: 0.7, EB: 0.3, TB: 0.55, TA: 0.0, HEAD: 0.25}, p)
		"fb":
			p = stand({HX: 0.05 * way, HY: 0.445 + 0.03 * maxf(0.0, high), LEAN: -0.42 * way - 0.30 * way * maxf(0.0, high), BOW: 0.12 * way, TWIST: -0.75, HIPT: -0.8, DX: to.x, DY: to.y, CX: -0.03 * way, CY: 0.0, AX: 0.20, AY: 0.70, BX: -0.20 * way, BY: 0.62, EA: 0.3, EB: 0.7, TA: 0.55, TB: 0.0, HEAD: 0.25}, p)
			if way < 0.0: p[LOOK] = -1.2
		"both":
			var o: Vector2 = second if second != null else to + Vector2(-0.05, 0.02)
			p = stand({LEAN: clampf((to.x + o.x) * 0.36, -0.5, 0.65), BOW: 0.18 if to.y < 0.8 else -0.10, TWIST: 0.10, AX: to.x, AY: to.y, AZ: -0.02, BX: o.x, BY: o.y, BZ: 0.02, EA: 0.45, EB: 0.45, HEAD: -0.2 - 0.4 * high}, p)
		"head":
			p = stand({HX: 0.14 * way * flat, HY: 0.42 + (0.05 if to.y > 0.9 else -0.04), LEAN: clampf(to.x * 1.0, -1.0, 1.0), BOW: 0.35 * flat, AX: -0.22, AY: 0.50, BX: -0.26, BY: 0.48, EA: 0.6, EB: 0.6, HEAD: 0.3}, p)
		"body":
			p = stand({HX: 0.10, HY: 0.36, LEAN: 0.62, TWIST: 1.0, AX: 0.26, AY: 0.62, BX: 0.02, BY: 0.56, EA: 0.8, FA: 1.0, HEAD: -0.2}, p)
	if to.y < 0.30 and not air:              # down there
		p[HY] = 0.255
		if limb in ["ff", "fb"]: p[LEAN] = -0.35 * way; p[AX] = -0.24; p[AY] = 0.16; p[AZ] = 0.05; p[FA] = 0.0
		elif limb != "both" or second == null: p[LEAN] = clampf(p[LEAN] + 0.45, -1.0, 1.0); p[TB] = 1.0
	if air:
		p[HY] = 0.44
		if limb == "ff": p[DX] = -0.14 * way; p[DY] = 0.16; p[TB] = 0.6
		elif limb == "fb": p[CX] = 0.02 * way; p[CY] = 0.19; p[TA] = 0.6
		else: p[CX] = 0.10; p[CY] = 0.17; p[DX] = -0.17; p[DY] = 0.09; p[TA] = 0.5; p[TB] = 0.6
	return p

func place(q: Dictionary, n := 0) -> Vector2:
	var at: Array = q.at[mini(n, q.at.size() - 1)]
	var p := Vector2(at[0], at[1])
	if f.aim: p = Vector2(0, H * 0.5) + (p - Vector2(0, H * 0.5)).rotated(f.aim)
	return p / H

# Moves with a shape of their own: [frame, what is different], over the plain one.
const OWN := {
	kite = {
		usmash = [[4, {HY: 0.28, LEAN: 0.35, ROLL: -0.10}], [7, {HY: 0.46, ROLL: 0.75, LEAN: -0.25}], [10, {HY: 0.55, ROLL: 1.9}], [17, {HY: 0.50, ROLL: 3.9}], [25, {HY: 0.40, ROLL: 6.10}], [27, {ROLL: 6.283}]],
		uair = [[3, {ROLL: -0.3}], [8, {ROLL: 0.8}], [14, {ROLL: 2.6}], [22, {ROLL: 5.2}], [26, {ROLL: 6.283}]],
		fsmash = [[7, {TWIST: 1.2, HIPT: -0.9, HX: -0.05, LEAN: 0.30}], [12, {YAW: 0.0, HX: 0.12, LEAN: -0.62}], [22, {HX: 0.12, LEAN: -0.56}]],
		dsmash = [[4, {HY: 0.34, CY: 0.12, DY: 0.08, AY: 0.9, BY: 0.9}], [6, {HY: 0.205, CX: 0.62, CY: 0.05, DX: -0.62, DY: 0.05, LEAN: 0.15, TWIST: 0.0, AX: 0.12, AY: 0.62, BX: -0.10, BY: 0.62, AZ: 0.1, BZ: -0.1}], [14, {HY: 0.205, CX: 0.60, CY: 0.04, DX: -0.60, DY: 0.04, LEAN: 0.15, TWIST: 0.0}]],
		dair = [[4, {HY: 0.46, CY: 0.16, DY: 0.16, AY: 0.86, BY: 0.86}], [6, {LEAN: 0.05, AX: 0.10, AY: 0.86, BX: -0.10, BY: 0.86, CX: 0.04, CY: -0.05, DX: -0.02, DY: 0.0, TA: 1.0, TB: 1.0}], [24, {LEAN: 0.05, AX: 0.10, AY: 0.86, BX: -0.10, BY: 0.86, CX: 0.04, CY: -0.05, DX: -0.02, DY: 0.0, TA: 1.0, TB: 1.0}]]},
	brick = {
		fsmash = [[13, {HX: -0.10, HY: 0.33, TWIST: -1.5, HIPT: -0.8, AX: -0.40, AY: 0.70, LEAN: -0.30}], [21, {AX: -0.30, AY: 0.86, HX: 0.0}], [23, {HX: 0.17, HY: 0.34, LEAN: 0.55, TWIST: 1.5}], [30, {HX: 0.17, HY: 0.33, LEAN: 0.62, TWIST: 1.7}]],
		fair = [[10, {AX: -0.18, AY: 1.10, LEAN: -0.35, BOW: -0.25, TWIST: -0.8}], [17, {LEAN: 0.2}], [22, {LEAN: 0.70, BOW: 0.2}], [30, {LEAN: 0.80, AX: 0.40, AY: 0.12}]],
		dair = [[10, {HY: 0.50, CX: 0.12, CY: 0.34, DX: 0.02, DY: 0.32, AX: 0.20, AY: 0.98, BX: -0.20, BY: 0.98, LEAN: 0.25}], [18, {HY: 0.40, CX: 0.08, CY: -0.14, DX: -0.02, DY: -0.14, AX: 0.26, AY: 0.90, BX: -0.26, BY: 0.90, LEAN: 0.05, TA: -0.2, TB: -0.2}], [30, {CX: 0.08, CY: -0.12, DX: -0.02, DY: -0.12, AY: 0.86, BY: 0.86, LEAN: 0.05, TA: -0.2, TB: -0.2}]],
		usmash = [[8, {HY: 0.26, AX: 0.34, AY: 0.20, BX: -0.30, BY: 0.20, LEAN: 0.20, AZ: 0.1, BZ: -0.1}], [15, {HY: 0.46, AX: 0.06, AY: 1.20, BX: -0.02, BY: 1.20, BOW: -0.15, TA: 0.9, TB: 0.9}], [24, {HY: 0.44, AX: 0.06, AY: 1.16, BX: -0.02, BY: 1.16, TA: 0.6, TB: 0.6}]],
		dsmash = [[8, {HY: 0.44, AX: 0.10, AY: 1.08, BX: -0.06, BY: 1.08, LEAN: -0.1}], [16, {HY: 0.25, LEAN: 0.25, TWIST: 0.0, AX: 0.58, AY: 0.14, BX: -0.58, BY: 0.14}], [30, {HY: 0.25, LEAN: 0.30, TWIST: 0.0, AX: 0.56, AY: 0.12, BX: -0.56, BY: 0.12}]],
		nair = [[5, {HY: 0.36, CY: 0.18, DY: 0.18, AX: 0.10, AY: 0.60, BX: -0.02, BY: 0.60, BOW: 0.3}], [8, {AX: 0.56, AY: 0.62, BX: -0.56, BY: 0.62, CX: 0.24, CY: 0.04, DX: -0.24, DY: 0.04, BOW: -0.2, LEAN: 0.0, TWIST: 0.0}], [24, {AX: 0.52, AY: 0.60, BX: -0.52, BY: 0.60, CX: 0.22, CY: 0.05, DX: -0.22, DY: 0.05, LEAN: 0.0, TWIST: 0.0}]]},
	juno = {
		fsmash = [[6, {HX: -0.08, TWIST: -1.4, YAW: 0.0, AX: -0.28, AY: 0.70, CY: 0.05, DY: 0.16}], [11, {HX: 0.10, LEAN: 0.30, FA: 0.0, CY: 0.04, DX: -0.30, DY: 0.20}], [20, {HX: 0.10, LEAN: 0.26, FA: 0.0, CY: 0.04, DX: -0.30, DY: 0.18}]],
		usmash = [[6, {HY: 0.36, LEAN: 0.25, AY: 0.30, AX: 0.24}], [11, {FA: 0.0, LEAN: 0.0}], [16, {FA: 0.0, LEAN: -0.05}], [21, {FA: 0.0, LEAN: -0.10, HY: 0.50}], [29, {FA: 0.0, HY: 0.52, BOW: -0.2, BX: -0.24, BY: 0.60}]],
		dair = [[8, {LEAN: -0.2, AX: 0.02, AY: 1.06, TWIST: -0.8}], [16, {HY: 0.48, ROLL: -0.35, FA: 0.0}], [24, {HY: 0.48, ROLL: -0.35, FA: 0.0}]],
		fair = [[6, {FA: 0.0}], [15, {FA: 0.0}], [30, {FA: 0.0}]],
		dsmash = [[5, {HY: 0.42, CY: 0.2, AY: 0.86, BY: 0.80}], [9, {YAW: 0.0, AX: -0.1, AY: 0.76, BX: 0.16, BY: 0.80, HY: 0.33, LEAN: -0.25}], [17, {AX: 0.2, AY: 0.80, BX: 0.1, BY: 0.76, HY: 0.33, LEAN: 0.25}]]},
	sable = {},
	pepper = {
		fsmash = [[8, {HX: -0.08, HY: 0.36, TWIST: -1.4, HIPT: -0.7, AX: -0.34, AY: 0.66, LEAN: -0.22}], [14, {HX: 0.13, HY: 0.37, LEAN: 0.42, TWIST: 1.4, FA: 0.1}], [22, {HX: 0.13, HY: 0.37, LEAN: 0.46, FA: 0.1}]],
		usmash = [[5, {HY: 0.30, AX: 0.26, AY: 0.30, BX: 0.10, BY: 0.30, LEAN: 0.22}], [10, {HY: 0.47, AX: 0.16, AY: 1.16, BX: 0.02, BY: 1.16, BOW: -0.18, FA: 0.1, FB: 0.1, TA: 0.8, TB: 0.8}], [18, {HY: 0.45, AX: 0.08, AY: 1.14, BX: -0.04, BY: 1.14, FA: 0.1, FB: 0.1, TA: 0.5, TB: 0.5}]],
		fair = [[8, {AX: -0.16, AY: 1.08, LEAN: -0.30, BOW: -0.22, TWIST: -0.8}], [14, {LEAN: 0.15}], [19, {LEAN: 0.62, AX: 0.46, AY: 0.22}], [26, {LEAN: 0.70, AX: 0.38, AY: 0.16}]],
		dair = [[5, {HY: 0.50, CY: 0.22, DY: 0.22, AY: 0.80, BY: 0.80}], [9, {LEAN: 0.0, AX: 0.42, AY: 0.60, BX: -0.42, BY: 0.60, CX: 0.03, CY: 0.0, DX: -0.03, DY: 0.05, TA: 0.9, TB: 0.9}], [28, {LEAN: 0.0, AX: 0.42, AY: 0.60, BX: -0.42, BY: 0.60, CX: 0.03, CY: 0.0, DX: -0.03, DY: 0.05, TA: 0.9, TB: 0.9}]]},
	mako = {
		fsmash = [[10, {HX: -0.08, HY: 0.33, LEAN: -0.25, AX: 0.02, AY: 0.98, BX: 0.02, BY: 0.40, FA: 0.2, FB: 0.2}], [18, {HX: 0.16, HY: 0.35, LEAN: 0.45, AX: 0.62, AY: 0.74, BX: 0.62, BY: 0.62, FA: 0.8, FB: 0.8}], [28, {HX: 0.16, HY: 0.35, LEAN: 0.48, AX: 0.58, AY: 0.70, BX: 0.58, BY: 0.60, FA: 0.8, FB: 0.8}]],
		dash = [[6, {HY: 0.32, LEAN: 0.40}], [9, {HY: 0.20, LEAN: 1.35, BOW: -0.15, AX: 0.62, AY: 0.30, BX: 0.58, BY: 0.26, CX: -0.38, CY: 0.06, DX: -0.46, DY: 0.12, HEAD: -0.9, FA: 0.0, FB: 0.0}], [26, {HY: 0.16, LEAN: 1.42, BOW: -0.15, AX: 0.60, AY: 0.22, BX: 0.56, BY: 0.18, CX: -0.38, CY: 0.04, DX: -0.46, DY: 0.08, HEAD: -0.9, FA: 0.0, FB: 0.0}]],
		fair = [[7, {AX: 0.02, AY: 1.10, BX: -0.04, BY: 1.08, LEAN: -0.30, BOW: -0.22}], [13, {LEAN: 0.40, AX: 0.50, AY: 0.70, BX: 0.48, BY: 0.58, FA: 0.6, FB: 0.6}], [22, {LEAN: 0.50, AX: 0.44, AY: 0.40, BX: 0.42, BY: 0.36}]],
		nair = [[4, {AX: 0.10, AY: 0.62, BX: 0.02, BY: 0.60, CY: 0.18, DY: 0.18}], [7, {HY: 0.42, LEAN: 1.25, BOW: -0.25, AX: 0.46, AY: 0.62, BX: 0.40, BY: 0.56, CX: -0.34, CY: 0.36, DX: -0.40, DY: 0.32, HEAD: -0.7, FA: 0.1, FB: 0.1}], [28, {HY: 0.42, LEAN: 1.30, BOW: -0.25, AX: 0.46, AY: 0.58, BX: 0.40, BY: 0.52, CX: -0.34, CY: 0.34, DX: -0.40, DY: 0.30, HEAD: -0.7, FA: 0.1, FB: 0.1}]],
		dair = [[8, {HY: 0.50, CX: 0.12, CY: 0.30, DX: 0.02, DY: 0.28, AX: 0.20, AY: 0.98, BX: -0.20, BY: 0.98, LEAN: -0.10}], [15, {HY: 0.32, LEAN: 1.45, BOW: -0.10, AX: 0.50, AY: 0.42, BX: 0.10, BY: 0.38, AZ: 0.25, BZ: -0.25, CX: -0.40, CY: 0.28, DX: -0.44, DY: 0.32, HEAD: -0.8, FA: 0.0, FB: 0.0}], [30, {HY: 0.32, LEAN: 1.45, BOW: -0.10, AX: 0.50, AY: 0.42, BX: 0.10, BY: 0.38, AZ: 0.25, BZ: -0.25, CX: -0.40, CY: 0.28, DX: -0.44, DY: 0.32, HEAD: -0.8, FA: 0.0, FB: 0.0}]]},
	wren = {
		fsmash = [[8, {HX: -0.05, TWIST: 0.9, AX: 0.34, AY: 0.66, BX: 0.16, BY: 0.66, LEAN: -0.10}], [14, {TWIST: 1.0, AX: 0.40, AY: 0.66, BX: -0.24, BY: 0.70, LEAN: -0.12, EB: 1.0}], [16, {HX: 0.06, TWIST: 0.8, AX: 0.54, AY: 0.64, BX: -0.34, BY: 0.72, LEAN: 0.10, EB: 1.0, FB: 0.0}], [26, {HX: 0.05, TWIST: 0.8, AX: 0.52, AY: 0.66, BX: -0.34, BY: 0.70, LEAN: 0.05, EB: 1.0, FB: 0.0}]],
		usmash = [[6, {HY: 0.31, LEAN: 0.15, AX: 0.30, AY: 0.40, BX: -0.30, BY: 0.40, EA: 0.9, EB: 0.9}], [12, {HY: 0.46, BOW: -0.15, AX: 0.18, AY: 1.10, BX: -0.18, BY: 1.10, FA: 0.0, FB: 0.0, TA: 0.6, TB: 0.6}], [20, {HY: 0.48, BOW: -0.15, AX: 0.10, AY: 1.16, BX: -0.10, BY: 1.16, FA: 0.0, FB: 0.0, TA: 0.8, TB: 0.8}]],
		dsmash = [[4, {HY: 0.34, CY: 0.10, DY: 0.08}], [8, {HY: 0.205, CX: 0.60, CY: 0.04, DX: -0.60, DY: 0.04, LEAN: 0.05, TWIST: 0.0, AX: 0.34, AY: 0.74, BX: -0.34, BY: 0.74, EA: 0.9, EB: 0.9}], [16, {HY: 0.205, CX: 0.58, CY: 0.04, DX: -0.58, DY: 0.04, LEAN: 0.05, TWIST: 0.0, AX: 0.34, AY: 0.74, BX: -0.34, BY: 0.74, EA: 0.9, EB: 0.9}]],
		dair = [[6, {HY: 0.48, CY: 0.20, DY: 0.18, AX: 0.10, AY: 0.70, BX: 0.04, BY: 0.70}], [11, {ROLL: 0.0, LEAN: 0.70, AX: 0.20, AY: 0.06, BX: 0.10, BY: 0.06, CX: -0.14, CY: 0.34, DX: -0.22, DY: 0.38, FA: 0.7, FB: 0.7, HEAD: -0.2}], [24, {ROLL: 0.0, LEAN: 0.70, AX: 0.20, AY: 0.06, BX: 0.10, BY: 0.06, CX: -0.14, CY: 0.34, DX: -0.22, DY: 0.38, FA: 0.7, FB: 0.7, HEAD: -0.2}]]},
	pip = {
		nair = [[3, {HY: 0.40, CY: 0.18, DY: 0.18, AX: 0.10, AY: 0.60, BX: -0.02, BY: 0.60, BOW: 0.2}], [6, {AX: 0.50, AY: 0.86, BX: -0.50, BY: 0.86, CX: 0.26, CY: 0.04, DX: -0.26, DY: 0.04, LEAN: 0.0, TWIST: 0.0, FA: 0.0, FB: 0.0, EA: 0.9, EB: 0.9}], [24, {AX: 0.50, AY: 0.82, BX: -0.50, BY: 0.82, CX: 0.24, CY: 0.05, DX: -0.24, DY: 0.05, LEAN: 0.0, TWIST: 0.0, FA: 0.0, FB: 0.0, EA: 0.9, EB: 0.9}]],
		dash = [[5, {HY: 0.36, LEAN: 0.95, BOW: 0.1, AX: -0.30, AY: 0.70, BX: -0.34, BY: 0.64, CX: -0.10, CY: 0.05, DX: -0.34, DY: 0.10, HEAD: -0.2}], [20, {HY: 0.34, LEAN: 1.05, BOW: 0.1, AX: -0.30, AY: 0.66, BX: -0.34, BY: 0.60, CX: -0.10, CY: 0.04, DX: -0.34, DY: 0.08, HEAD: -0.2}]],
		dsmash = [[4, {HY: 0.36, AX: 0.10, AY: 0.60, BX: -0.02, BY: 0.60}], [8, {HY: 0.36, AX: 0.54, AY: 0.60, BX: -0.54, BY: 0.60, LEAN: 0.0, TWIST: 0.0, EA: 0.9, EB: 0.9}], [28, {HY: 0.36, AX: 0.54, AY: 0.60, BX: -0.54, BY: 0.60, LEAN: 0.0, TWIST: 0.0, EA: 0.9, EB: 0.9}]]}}

# The frames of a move as a list of [frame, pose, how it gets there].
func track() -> Array:
	var tag := "%s %s %.2f" % [f.key, f.ground, f.aim]
	if tracks.has(tag): return tracks[tag]
	var out: Array = []
	var hits: Array = f.move.hits
	var big: float = 1.0 if f.move.has("chg") else 0.72 if hits[0].a > 6 else 0.5
	var first: Dictionary = hits[0]
	var limb: String = first.limb
	var to := place(first)
	if limb == "sword":
		out = sword_track(big)
	else:
		var hold: int = int(f.move.get("chg", maxi(1, int(first.a * 0.5))))
		out.append([hold, coil(to, limb, big), 0.7])
		var last_hit = null
		for q in hits:
			var at := place(q)
			var second = null
			if q.limb == "both":
				for i in range(1, q.at.size()):
					if absf(q.at[i][0] - q.at[0][0]) > 6.0: second = place(q, i); break
			var pose := struck(at, q.limb, second)
			if last_hit != null and q.a - last_hit.b > 2:
				# Pull back in between, or the next one has nothing to say.
				out.append([(q.a + last_hit.b) / 2, mixed(coil(at, q.limb, big * 0.7), pose, 0.2), 1.0])
			out.append([q.a, pose, 2.2])
			if q.b - q.a > 3: out.append([q.b, mixed(pose, idle_shape(), 0.10), 1.0])
			last_hit = q
		# It goes on a little further than it had to.
		var over := struck(place(last_hit) * Vector2(1.0, 1.0), last_hit.limb, null if last_hit.limb != "both" else place(last_hit, 1))
		over[TWIST] *= 1.35
		over[LEAN] *= 1.2
		out.append([last_hit.b + 2, mixed(out[-1][1], over, 0.7), 1.0])
		out.append([last_hit.b + 5 + int(big * 4), mixed(over, idle_shape(), 0.30), 0.8])
	var own: Array = OWN[id].get(f.key, [])
	if not own.is_empty(): out = personal(out, own)
	var rest := idle_shape()
	if not own.is_empty() and own[-1][1].has(ROLL): rest[ROLL] = own[-1][1][ROLL]
	out.append([maxi(out[-1][0] + 6, int(f.move.get("iasa", f.move.len)) - 2), rest, 0.0])
	tracks[tag] = out
	return out

func idle_shape() -> Array: return idle() if f.ground else stand({CX: 0.11, CY: 0.13, DX: -0.10, DY: 0.07, AX: 0.24, AY: 0.70, BX: -0.18, BY: 0.70, EA: 0.6, EB: 0.6, TA: 0.4, TB: 0.5, FA: 0.4, FB: 0.4})

func personal(plain: Array, own: Array) -> Array:
	var out: Array = []
	var frames := {}
	for q in plain: frames[int(q[0])] = q[2]
	for q in own: frames[int(q[0])] = frames.get(int(q[0]), 1.4)
	var order := frames.keys()
	order.sort()
	for t in order:
		var p := along(plain, t)
		# What the move changes, eased from one of its frames to the next.
		var a: Array = own[0]
		var b: Array = own[0]
		for q in own:
			if q[0] <= t: a = q; b = q
			else: b = q; break
		var k: float = 0.0 if a == b else (t - a[0]) / float(b[0] - a[0])
		if t < own[0][0]: a = own[0]; b = own[0]; k = 0.0
		var late: float = clampf(1.0 - (t - own[-1][0]) / 8.0, 0.0, 1.0)
		for key in a[1]:
			var v: float = lerpf(a[1][key], b[1].get(key, p[key]), k)
			p[key] = v if key == ROLL else lerpf(p[key], v, late)
		for key in b[1]:
			if not a[1].has(key): p[key] = lerpf(p[key], b[1][key], k)
		out.append([t, p, frames[t]])
	return out

static func along(keys: Array, t: float) -> Array:
	if t <= keys[0][0]: return keys[0][1].duplicate()
	for i in keys.size() - 1:
		var a: Array = keys[i]
		var b: Array = keys[i + 1]
		if t <= b[0]:
			var k: float = (t - a[0]) / maxf(1.0, b[0] - a[0])
			return mixed(a[1], b[1], pow(k, b[2]) if b[2] > 0.0 else smoothstep(0.0, 1.0, k))
	return keys[-1][1].duplicate()

# Blades swing in circles: the coil lies where the arc starts.
func sword_track(big: float) -> Array:
	var out: Array = []
	var hits: Array = f.move.hits
	var last_ = null
	for i in hits.size():
		var q: Dictionary = hits[i]
		var to := place(q)
		var next: Vector2 = place(hits[i + 1]) if i + 1 < hits.size() and hits[i + 1].n == q.n else to
		var mid := Vector2(0.0, 0.70)
		var turn := signf((to - mid).angle_to(next - mid)) if next != to else (-1.0 if to.y < 0.62 or to.x > 0.3 else 1.0)
		if turn == 0.0: turn = -1.0
		if last_ == null or q.n != last_.n:
			var back := mid + (to - mid).rotated(-turn * (1.9 if big > 0.9 else 1.35)) * 0.62
			var c := struck(back, "sword", null)
			c[TWIST] = -1.2 * big * signf(to.x if to.x else 1.0); c[HIPT] = -0.5 * big; c[HX] = -0.05; c[LEAN] = -0.18 * signf(to.x)
			c[EA] = 0.7
			out.append([int(f.move.get("chg", maxi(1, int(q.a * 0.55)))) if last_ == null else (q.a + last_.b) / 2, c, 0.8])
		var p := struck(to, "sword", null)
		out.append([q.a, p, 1.6 if i == 0 else 1.0])
		# The edge keeps moving while it cuts.
		if q.b > q.a: out.append([q.b, struck(mid + (to - mid).rotated(turn * 0.14 * minf(4, q.b - q.a)), "sword", null), 1.0])
		last_ = q
		if i == hits.size() - 1:
			var far := struck(mid + (to - mid).rotated(turn * 0.75) * 0.9, "sword", null)
			far[TWIST] = p[TWIST] * 1.4
			out.append([q.b + 5 + int(big * 4), far, 0.6])
	return out

func attack() -> Array:
	var special := script_pose()
	if not special.is_empty():
		cutting = f.move.get("script", "") in ["breaker", "cuts", "rising"]
		var end: float = f.move.len
		if f.move.script in ["toss", "sizzle", "chilli", "longshot", "swoop", "spark", "fist", "magnet"] and f.t > end - 13.0: return mixed(special, idle_shape(), smoothstep(end - 13.0, end, f.t))
		return special
	if f.move.hits.is_empty(): return idle()
	var keys := track()
	cutting = f.move.hits[0].limb == "sword" and f.t < f.move.hits[-1].b + 12
	var p := along(keys, f.t)
	if f.charging:
		p = keys[0][1].duplicate()
		p[HX] += luck.randf_range(-0.007, 0.007)
		p[LEAN] -= 0.04 * sin(clock * 0.5)
	return p

func script_pose() -> Array:
	var fly := {CX: 0.12, CY: 0.16, DX: -0.12, DY: 0.08} if not f.ground else {}
	match f.move.get("script", ""):
		"dart":
			var a := stand({TWIST: -1.0, HIPT: -0.4, AX: -0.22, AY: 0.76, BX: 0.26, BY: 0.70, LEAN: -0.10, CX: 0.18, DX: -0.18})
			var b := stand({HX: 0.06, TWIST: 1.2, HIPT: 0.5, AX: 0.50, AY: 0.62, BX: -0.20, BY: 0.60, LEAN: 0.26, FA: 0.1, CX: 0.21, DX: -0.21, TB: 0.8})
			return stand(fly, mixed(a, b, smoothstep(5.0, 8.0, f.t)))
		"streak":
			if f.t < 18: return stand({HY: 0.255, LEAN: 0.85, BOW: 0.1, AX: 0.28, AY: 0.07, BX: -0.26, BY: 0.60, CX: 0.24, DX: -0.30, TB: 1.0, HEAD: -0.7, FA: 0.1, EB: 0.8})
			return stand({HY: 0.36, LEAN: 1.05, AX: -0.30, AY: 0.62, BX: -0.34, BY: 0.56, CX: -0.12, CY: 0.12, DX: -0.42, DY: 0.18, HEAD: -0.8, TA: 0.9, TB: 0.9})
		"comet":
			var p := tucked()
			p[ROLL] = -clock * 0.10
			if f.t > 42 and f.v.length() > 0.5:
				p = stand({HY: 0.42, LEAN: 0.0, AX: 0.05, AY: 1.12, BX: -0.10, BY: 0.60, CX: 0.02, CY: 0.0, DX: -0.05, DY: 0.10, HEAD: -0.4, TA: 1.0, TB: 0.8})
				p[ROLL] = Vector2(f.v.x * f.face, f.v.y).angle() - PI / 2.0
			return p
		"burst":
			var k := smoothstep(0.0, 4.0, f.t) * (1.0 - smoothstep(10.0, 19.0, f.t))
			return stand(fly, mixed(tucked(), stand({HY: 0.35, LEAN: 0.0, BOW: -0.2, AX: 0.38, AY: 0.56, BX: -0.38, BY: 0.56, CX: 0.21, DX: -0.21, FA: 0.0, FB: 0.0, EA: 0.8, EB: 0.8, HEAD: -0.3}), 0.35 + 0.65 * k))
		"haymaker":
			if f.t < 20 or f.stored > 0 and f.step_no == 0:
				var p2 := stand({HX: -0.07, HY: 0.32, LEAN: -0.24, TWIST: -1.4, HIPT: -0.7, AX: -0.34, AY: 0.66, BX: 0.28, BY: 0.60, CX: 0.22, DX: -0.22, EA: 0.7})
				var a := clock * 0.55                      # winding the arm like a mill
				if f.stored > 0: p2[AX] = -0.16 + 0.24 * cos(a); p2[AY] = 0.72 + 0.24 * sin(a)
				return stand(fly, p2)
			var keys := [[20, stand({HX: -0.05, TWIST: -1.4, AX: -0.36, AY: 0.74}), 1.0]]
			return along(track(), f.t) if keys.is_empty() else along(track(), f.t)
		"ram":
			var s := sin(clock * 0.75)
			return stand({HX: 0.06, HY: 0.335, LEAN: 1.15, BOW: 0.1, AX: -0.12, AY: 0.44, BX: -0.18, BY: 0.40, CX: 0.26 * s, CY: 0.10 * maxf(0.0, cos(clock * 0.75)), DX: -0.26 * s, DY: 0.10 * maxf(0.0, -cos(clock * 0.75)), HEAD: 0.15, EA: 0.7, EB: 0.7, TA: 0.5, TB: 0.5}) if f.t > 8 else stand({HX: -0.14, HY: 0.30, LEAN: 0.35, AX: 0.1, AY: 0.4, BX: 0.0, BY: 0.4, DX: -0.26, TB: 0.6})
		"cyclone": return stand({HY: 0.42, LEAN: 0.0, AX: 0.54, AY: 0.68, BX: -0.54, BY: 0.68, CX: 0.10, CY: 0.09, DX: -0.10, DY: 0.05, TWIST: 0.0, EA: 0.8, EB: 0.8, HEAD: 0.0})
		"quake":
			var up := stand({HY: 0.46, LEAN: -0.25, BOW: -0.25, AX: 0.10, AY: 1.14, BX: -0.02, BY: 1.16, TA: 0.7, TB: 0.7})
			var down := stand({HX: 0.04, HY: 0.235, LEAN: 0.85, BOW: 0.2, AX: 0.40, AY: 0.08, BX: 0.28, BY: 0.08, CX: 0.12, DX: -0.26, TB: 1.0, HEAD: -0.3})
			return mixed(up, down, smoothstep(17.0, 20.0, f.t)) if f.t < 40 else mixed(down, idle_shape(), smoothstep(40.0, 56.0, f.t))
		"answer":
			if f.step_no == 0: return stand({HY: 0.37, LEAN: -0.08, TWIST: -0.5, HIPT: 0.3, AX: 0.18, AY: 0.70, BX: 0.10, BY: 0.70, BZ: 0.06, CX: 0.18, DX: -0.20, EA: 0.8, EB: 0.6})
		"orb":
			var gather := stand({HY: 0.44, LEAN: 0.08, TWIST: -0.2, AX: 0.26, AY: 0.56 + 0.02 * sin(clock * 0.3), BX: 0.24, BY: 0.60, AZ: 0.06, BZ: -0.02, FA: 0.1, FB: 0.1, PA: 0.6, PB: 0.6, CX: 0.10, CY: 0.05, DX: -0.12, DY: 0.08})
			if f.step_no == 0: return gather
			return mixed(stand({LEAN: -0.24, TWIST: -0.5, AX: -0.10, AY: 0.62, BX: -0.12, BY: 0.60, FA: 0.1, FB: 0.1, CY: 0.05, DY: 0.08}), stand({HX: 0.08, LEAN: 0.32, AX: 0.52, AY: 0.62, BX: 0.48, BY: 0.60, FA: 0.0, FB: 0.0, CX: 0.10, CY: 0.05, DX: -0.26, DY: 0.14}), smoothstep(8.0, 12.0, f.t))
		"ring": return mixed(stand({TWIST: -1.4, HIPT: -0.6, AX: -0.34, AY: 0.76, BX: 0.24, BY: 0.70, LEAN: -0.12, CY: 0.05, DY: 0.08}), stand({TWIST: 1.4, HIPT: 0.6, HX: 0.06, AX: 0.54, AY: 0.64, BX: -0.24, BY: 0.60, LEAN: 0.28, FA: 0.0, CX: 0.12, CY: 0.05, DX: -0.26, DY: 0.14}), smoothstep(10.0, 14.0, f.t))
		"mine": return mixed(stand({CY: 0.05, DY: 0.08, AX: 0.14, AY: 0.70, BX: 0.10, BY: 0.70}), stand({HY: 0.36, LEAN: 0.40, AX: 0.24, AY: 0.26, BX: 0.18, BY: 0.28, FA: 0.0, FB: 0.0, CY: 0.03, DY: 0.06}), smoothstep(2.0, 7.0, f.t) * (1.0 - smoothstep(18.0, 34.0, f.t)))
		"toss":        # under the arm, like at a fair
			var back := stand({TWIST: -0.9, HIPT: -0.4, AX: -0.26, AY: 0.42, BX: 0.24, BY: 0.64, LEAN: -0.06, HY: 0.38})
			var away := stand({HX: 0.05, TWIST: 1.0, HIPT: 0.4, AX: 0.46, AY: 0.72, BX: -0.20, BY: 0.56, LEAN: 0.20, FA: 0.0, TB: 0.7})
			return stand(fly, mixed(back, away, smoothstep(8.0, 14.0, f.t)))
		"sizzle":
			if f.t < 9: return stand(fly, stand({HX: -0.06, HY: 0.35, LEAN: 0.10, TWIST: -1.1, AX: -0.20, AY: 0.60, BX: 0.10, BY: 0.60}))
			if f.t < 33: return stand(fly, stand({HX: 0.04, HY: 0.38, LEAN: 0.14, TWIST: 0.0, AX: 0.50, AY: 0.60, BX: -0.50, BY: 0.60, CX: 0.12, DX: -0.10, CY: 0.03, EA: 0.8, EB: 0.8, FA: 0.1, FB: 0.1, TA: 0.6, TB: 0.6}))
			return stand(fly, stand({HX: 0.08, HY: 0.36, LEAN: 0.34, TWIST: 0.5, AX: 0.46, AY: 0.60, BX: -0.30, BY: 0.70, EA: 0.7, EB: 0.7, CX: 0.24, DX: -0.22, TB: 0.8, FA: 0.1, FB: 0.1}))
		"geyser":
			if f.t < 6: return stand({HY: 0.29, LEAN: 0.32, AX: 0.20, AY: 0.18, BX: -0.10, BY: 0.20, FA: 0.0, FB: 0.0, HEAD: -0.3})
			return stand({HY: 0.46, LEAN: 0.05, BOW: -0.18, TWIST: 0.7, AX: 0.12, AY: 1.14, BX: -0.26, BY: 0.36, CX: 0.10, CY: 0.18, DX: -0.06, DY: 0.0, FA: 0.1, FB: 0.0, HEAD: -0.45, TA: 0.6, TB: 0.9})
		"chilli":      # up, in, and then it arrives
			var hold := stand({HY: 0.41, LEAN: -0.12, BOW: -0.10, TWIST: 0.2, AX: 0.10, AY: 0.98, BX: -0.08, BY: 0.50, EB: 1.0, HEAD: -0.55, FA: 0.8})
			var bite := stand({HY: 0.40, LEAN: 0.06, TWIST: 0.2, AX: 0.13, AY: 0.79, AZ: -0.04, BX: -0.08, BY: 0.50, EA: 0.7, EB: 1.0, HEAD: 0.10, FA: 1.0})
			var fire := stand({HX: 0.02, HY: 0.38, LEAN: -0.10, BOW: -0.22, AX: 0.34, AY: 0.52, BX: -0.34, BY: 0.52, EA: 0.8, EB: 0.8, FA: 1.0, FB: 1.0, HEAD: -0.45, CX: 0.18, DX: -0.18})
			if f.t < 14: return stand(fly, mixed(idle_shape(), hold, smoothstep(0.0, 9.0, f.t)))
			if f.t < 28: return stand(fly, mixed(hold, bite, smoothstep(14.0, 19.0, f.t)))
			return stand(fly, mixed(bite, fire, smoothstep(28.0, 32.0, f.t)))
		"chomp":
			var gape := stand({HX: -0.05, HY: 0.36, LEAN: 0.05, BOW: -0.10, AX: 0.26, AY: 1.02, BX: 0.26, BY: 0.36, EA: 0.6, EB: 0.6, FA: 0.35, FB: 0.35, CX: 0.20, DX: -0.20, HEAD: -0.2})
			var shut := stand({HX: 0.12, HY: 0.36, LEAN: 0.42, BOW: 0.10, AX: 0.50, AY: 0.68, BX: 0.50, BY: 0.60, EA: 0.6, EB: 0.6, FA: 0.8, FB: 0.8, CX: 0.24, DX: -0.22, TB: 0.8, HEAD: -0.1})
			return stand(fly, mixed(mixed(idle_shape(), gape, smoothstep(0.0, 6.0, f.t)), shut, smoothstep(8.0, 11.0, f.t)) if f.t < 28 else mixed(shut, idle_shape(), smoothstep(28.0, 44.0, f.t)))
		"suplex":
			if f.t < 10: return stand(fly, stand({HX: -0.08, HY: 0.30, LEAN: 0.45, AX: 0.10, AY: 0.42, BX: 0.02, BY: 0.40, FA: 0.2, FB: 0.2, HEAD: -0.4, DX: -0.24, TB: 0.8}))
			return stand({HY: 0.42, LEAN: 0.85, BOW: -0.05, AX: 0.56, AY: 0.72, BX: 0.52, BY: 0.64, AZ: 0.10, BZ: -0.10, EA: 0.7, EB: 0.7, FA: 0.1, FB: 0.1, CX: -0.10, CY: 0.14, DX: -0.34, DY: 0.18, HEAD: -0.6, TA: 0.7, TB: 0.7})
		"breach":
			if f.t < 9: return stand({HY: 0.25, LEAN: 0.35, AX: 0.10, AY: 0.30, BX: 0.02, BY: 0.30, HEAD: -0.5})
			if f.step_no == 1: return stand({HY: 0.36, LEAN: 1.45, BOW: -0.18, AX: 0.40, AY: 0.50, BX: 0.10, BY: 0.48, AZ: 0.30, BZ: -0.30, CX: -0.42, CY: 0.34, DX: -0.46, DY: 0.30, HEAD: -0.8, FA: 0.0, FB: 0.0, EA: 0.9, EB: 0.9})
			return stand({HY: 0.47, LEAN: 0.0, BOW: -0.18, AX: 0.05, AY: 1.18, BX: -0.03, BY: 1.18, CX: 0.02, CY: 0.0, DX: -0.05, DY: 0.05, HEAD: -0.5, FA: 0.0, FB: 0.0, TA: 1.0, TB: 1.0, YAW: f.t * 0.22 if f.t < 26 else 0.0})
		"undertow":
			var sweep := sin(clock * 0.30)
			if f.t < 34: return stand(fly, stand({HY: 0.33 + 0.01 * sweep, LEAN: 0.12, BOW: 0.05, TWIST: 0.25 * sweep, AX: 0.42 - 0.14 * absf(sweep), AY: 0.44 + 0.10 * sweep, BX: -0.42 + 0.14 * absf(sweep), BY: 0.44 - 0.10 * sweep, AZ: 0.06, BZ: -0.06, EA: 0.7, EB: 0.7, FA: 0.2, FB: 0.2, CX: 0.20, DX: -0.20, HEAD: -0.1}))
			var slap := stand({HY: 0.27, LEAN: 0.30, BOW: 0.15, AX: 0.44, AY: 0.24, BX: -0.40, BY: 0.24, EA: 0.8, EB: 0.8, FA: 0.0, FB: 0.0, CX: 0.21, DX: -0.21, HEAD: -0.25})
			return stand(fly, mixed(slap, idle_shape(), smoothstep(44.0, 62.0, f.t)))
		"longshot":    # the far hand draws the string along the near arm
			var k2: float = clampf(f.charge / 54.0, 0.0, 1.0) if f.t <= 11 else 0.0
			var up_: float = f.aim if f.t > 9 else clampf(f.stick.y, -1.0, 1.0) * 0.7
			var arm := Vector2(0.44, 0.0).rotated(up_)
			var pull := Vector2(0.10 - 0.22 * smoothstep(3.0, 9.0, f.t) - 0.10 * k2, 0.02).rotated(up_)
			var q := stand({HX: -0.02, HY: 0.415 - 0.02 * k2, LEAN: -0.06 - 0.25 * up_, TWIST: 0.95, HIPT: 0.4, AX: 0.02 + arm.x, AY: 0.68 + arm.y, BX: 0.06 + pull.x, BY: 0.70 + pull.y, EA: 0.2, EB: 1.0, FA: 0.9, FB: 0.9, CX: 0.19, DX: -0.19, HEAD: -0.3 * up_, LOOK: 0.1})
			if f.t >= 12: q[BX] -= 0.10; q[FB] = 0.0; q[HX] = -0.05
			return stand(fly, q)
		"swoop":
			if f.t < 9: return stand({HX: -0.04, HY: 0.36, LEAN: 0.30, AX: 0.20, AY: 1.00, BX: -0.24, BY: 1.00, EA: 0.9, EB: 0.9, FA: 0.1, FB: 0.1, AZ: 0.1, BZ: -0.1, HEAD: -0.3})
			return stand({HY: 0.42, LEAN: 1.20, BOW: -0.12, AX: 0.22, AY: 0.74, AZ: 0.34, BX: 0.10, BY: 0.74, BZ: -0.34, EA: 0.9, EB: 0.9, FA: 0.0, FB: 0.0, CX: -0.36, CY: 0.30, DX: -0.42, DY: 0.26, TA: 0.9, TB: 0.9, HEAD: -0.75})
		"updraft":
			var beat: float = f.t - (8 if f.t < 26 else 26)
			var flap := smoothstep(-6.0, -1.0, beat) if beat < 0 else 1.0 - smoothstep(0.0, 7.0, beat)
			if beat > 9.0 and f.t < 26: flap = smoothstep(9.0, 16.0, beat)
			return stand({HY: 0.45, LEAN: 0.14, BOW: -0.12, AX: 0.40 - 0.08 * flap, AY: lerpf(0.52, 1.06, flap), BX: -0.40 + 0.08 * flap, BY: lerpf(0.52, 1.06, flap), AZ: 0.16, BZ: -0.16, EA: 0.95, EB: 0.95, FA: 0.0, FB: 0.0, CX: 0.02, CY: 0.05 + 0.08 * flap, DX: -0.12, DY: 0.10 + 0.08 * flap, TA: 0.8, TB: 0.8, HEAD: -0.25})
		"snare": return stand(fly, mixed(stand({AX: 0.14, AY: 0.70, BX: 0.10, BY: 0.68}), stand({HY: 0.27, LEAN: 0.62, AX: 0.32, AY: 0.12, BX: 0.10, BY: 0.34, FA: 0.1, HEAD: -0.4, CX: 0.18, DX: -0.20, TB: 0.8}), smoothstep(2.0, 8.0, f.t) * (1.0 - smoothstep(16.0, 32.0, f.t))))
		"spark":
			var hold2 := stand({HY: 0.42, LEAN: -0.10, AX: 0.06, AY: 1.10, BX: -0.04, BY: 1.10, FA: 0.0, FB: 0.0, HEAD: -0.3})
			var drop := stand({HX: 0.05, HY: 0.36, LEAN: 0.42, AX: 0.42, AY: 0.42, BX: 0.36, BY: 0.40, FA: 0.0, FB: 0.0, TB: 0.6})
			return stand(fly, mixed(hold2, drop, smoothstep(8.0, 13.0, f.t)))
		"fist":
			var load_ := stand({HX: -0.05, TWIST: -1.0, HIPT: -0.4, AX: -0.18, AY: 0.66, BX: 0.22, BY: 0.70, LEAN: -0.15})
			var fired := stand({HX: 0.03, TWIST: 1.0, HIPT: 0.4, AX: 0.50, AY: 0.66, BX: -0.20, BY: 0.62, LEAN: 0.12, EB: 0.7, HEAD: -0.05})
			var p3 := mixed(load_, fired, smoothstep(10.0, 14.0, f.t))
			p3[HX] -= 0.10 * exp(-absf(f.t - 16.0) * 0.4)
			return stand(fly, p3)
		"booster":
			if f.t < 8: return stand({HY: 0.31, LEAN: 0.15, AX: 0.14, AY: 0.50, BX: -0.10, BY: 0.50, HEAD: -0.3})
			var fast_ := stand({HY: 0.46, LEAN: 0.0, AX: 0.06, AY: 1.16, BX: -0.18, BY: 0.52, FA: 1.0, FB: 1.0, CX: 0.04, CY: 0.0, DX: -0.06, DY: 0.05, TA: 1.0, TB: 1.0, HEAD: -0.2})
			fast_[ROLL] = clampf(-f.v.x * f.face * 0.32, -1.2, 1.2) if f.t < 40 else 0.0
			return fast_
		"magnet":
			var hum := 0.012 * sin(clock * 0.9)
			return stand(fly, stand({HY: 0.40 + hum, LEAN: 0.0, BOW: -0.12, AX: 0.42, AY: 0.86 + hum, BX: -0.42, BY: 0.86 - hum, EA: 0.9, EB: 0.9, FA: 0.0, FB: 0.0, CX: 0.17, DX: -0.17, HEAD: -0.2}))
		"blink": return tucked() if f.t < 14 else stand({HY: 0.46, BOW: -0.2, AX: 0.40, AY: 0.80, BX: -0.40, BY: 0.80, CX: 0.05, CY: 0.04, DX: -0.10, DY: 0.18, FA: 0.0, FB: 0.0, EA: 0.8, EB: 0.8, TA: 0.6, TB: 0.6})
	return []

# ---- The small things ------------------------------------------------------
func steel() -> Vector3:
	if out_mode == "win": return Vector3(0.10, -1.0, 0.0)
	match f.state:
		F.IDLE, F.TURN: return Vector3(0.80, 0.62, 0.12)
		F.WALK, F.SHIELD, F.BLOCKED, F.UNSHIELD, F.CROUCH: return Vector3(0.88, 0.45, 0.15)
		F.DASH, F.RUN, F.BRAKE, F.PIVOT: return Vector3(-0.95, 0.10, 0.25)
		F.TAUNT, F.REBIRTH: return Vector3(0.04, 1.0, 0.10)
		F.ATTACK: return Vector3(0.80, 0.62, 0.12) if not f.move.is_empty() and not f.move.hits.is_empty() and f.t > f.move.hits[-1].b else Vector3(0.2, 1.0, 0.1)
		F.LEDGE, F.CLIMB: return Vector3(-0.5, -0.7, 0.4)
	return Vector3(0.35, 0.90, 0.25)

func whirl() -> float:
	if f.state == F.ATTACK:
		if f.move.get("script", "") == "sizzle": return clampf(f.t - 8, 0, 25) / 25.0 * TAU * 3.0
		if f.move.get("script", "") == "cyclone" and f.t > 4 and f.t < 60: return f.t * 0.62
		if f.move.get("twirl", false) and f.t < 26: return f.t * 0.72
	return 0.0

func striking() -> String:
	if f.state != F.ATTACK or f.move.is_empty(): return ""
	for q in f.move.hits:
		if f.t >= q.a - 1 and f.t <= q.b + 1: return q.limb
	return ""

func mood() -> Dictionary:
	var out := {blink = 0.0, squint = 0.0, mad = 0.15, lift = 0.0, open = 0.0, smile = 0.15, lookx = 0.25, looky = 0.0}
	if out_mode == "win": out.merge({mad = -0.1, lift = 0.5, open = 0.75, smile = 1.0, squint = 0.25}, true)
	elif out_mode == "lose": out.merge({mad = -0.7, smile = -0.9, squint = 0.4, looky = 0.8}, true)
	else:
		match f.state:
			F.ATTACK:
				var hard: bool = f.move.has("chg") or f.move.get("script", "") != ""
				out.merge({mad = 1.0, squint = 0.15, open = 0.75 if hard and striking() != "" else 0.18, smile = -0.3, lookx = 0.5}, true)
			F.HURT, F.BLOCKED: out.merge({mad = -0.6, squint = 0.9, open = 0.7 if f.state == F.HURT else 0.1, smile = -0.9}, true)
			F.TUMBLE, F.BROKEN: out.merge({mad = -1.0, lift = 0.8, open = 0.8, smile = -0.4}, true)
			F.HELD, F.HELPLESS: out.merge({mad = -0.8, lift = 0.4, open = 0.35, smile = -0.7}, true)
			F.DOWN: out.merge({blink = 1.0, mad = -0.4, smile = -0.6}, true)
			F.DIZZY: out.merge({squint = 0.6, lift = 0.6, mad = -0.6, open = 0.3, smile = -0.4, lookx = cos(clock * 0.15), looky = sin(clock * 0.15)}, true)
			F.TAUNT, F.REBIRTH: out.merge({mad = 0.3, smile = 1.0, lift = 0.4, squint = 0.15}, true)
			F.SHIELD: out.merge({mad = 0.8, squint = 0.4, smile = -0.3}, true)
			F.DASH, F.RUN: out.merge({mad = 0.6, smile = 0.0, lookx = 0.5}, true)
			F.GRAB, F.HOLD, F.THROW: out.merge({mad = 0.9, open = 0.25}, true)
			F.AIR: out.merge({mad = 0.35, looky = -0.4 if f.v.y > 0.0 else 0.5}, true)
	return out

# ---- Captured motion ---------------------------------------------------------
# Which clips a move is made of, one for each time it hits anew. "~" strikes with
# the other side than the limb says, "<" is seen from the back, "palm" keeps the
# hand open, "slow" keeps the clip's own pace on the way out.
const ACT := {
	kite = {jab1 = ["jab"], jab2 = ["cross"], jab3 = ["side"], dash = ["leap"], ftilt = ["side"], utilt = ["high"], dtilt = ["sweep"], fsmash = ["round"], usmash = ["flip"], dsmash = ["sweep"],
		nair = ["fly"], fair = ["fly", "leap", "fly", "leap"], uair = ["flip"], dart = ["cross"]},
	brick = {jab1 = ["cross"], jab2 = ["cross"], ftilt = ["hook"], utilt = ["rise"], dtilt = ["hook"], fsmash = ["swing"], fair = ["hammer"], fthrow = ["lunge"]},
	sable = {jab1 = ["stab"], jab2 = ["backfist"], dash = ["stab"], ftilt = ["rise"], utilt = ["rise"], dtilt = ["stab"], fsmash = ["chop"], dsmash = ["heavy", ""], nair = ["swing", "leapcut"], fair = ["chop"], uair = ["rise"]},
	juno = {jab1 = ["jab"], ftilt = ["side"], utilt = ["high"], dtilt = ["hook"], fsmash = ["lunge"], nair = ["fly"], ring = ["swing"]},
	pepper = {jab1 = ["jab"], jab2 = ["cross"], jab3 = ["front"], ftilt = ["round"], utilt = ["rise"], dtilt = ["low"], fsmash = ["hook"], nair = ["leap"], fair = ["hammer"], uair = ["flip"], fthrow = ["swing"]},
	mako = {jab1 = ["cross"], jab2 = ["cross"], ftilt = ["hook"], dtilt = ["sweep"], fair = ["hammer"], fthrow = ["swing"]},
	wren = {jab1 = ["jab"], jab2 = ["high"], dash = ["leap"], ftilt = ["round"], utilt = ["high"], dtilt = ["sweep"], fair = ["whirl"], uair = ["flip"]},
	pip = {jab1 = ["jab"], jab2 = ["cross"], ftilt = ["step"], dtilt = ["low"], fsmash = ["hook"], fair = ["fly", "leap", "fly"], uair = ["flip"], fthrow = ["lunge"]}}
var act_opts: Array = []
var plans := {}

# The move as a list of [frame, clip, clip frame, far side, how it gets there].
func plan(name: String) -> Array:
	var tag := "%s %s" % [name, f.ground]
	if plans.has(tag): return plans[tag]
	var out: Array = []
	var list: Array = ACT[id][name]
	var hits: Array = f.move.get("hits", [])
	if hits.is_empty(): hits = [{a = int(f.move.get("rel", 10)), b = int(f.move.get("rel", 10)) + 3, n = 0, limb = "hf"}]
	var groups: Array = []
	for q in hits:
		if groups.is_empty() or groups[-1].n != q.n or groups[-1].limb != q.limb and list.size() > groups.size(): groups.append({n = q.n, a = q.a, b = q.b, limb = q.limb})
		else: groups[-1].b = q.b
	for g in groups.size():
		var q: Dictionary = groups[g]
		var clip: String = list[mini(g, list.size() - 1)]
		var far: bool = q.limb in ["hb", "fb"]
		if clip == "": out.append([(q.a + groups[g - 1].b) / 2, "", 0.0, false, 0.0]); continue
		var m: Array = Motion.head[clip].marks
		if g == 0:
			# Coiled early, held there a moment, and then all of it at once.
			var hold: float = f.move.get("chg", maxf(1.0, q.a * 0.55))
			out.append([0.0, clip, maxf(0.0, m[0] - 5.0), far, 1.0])
			out.append([hold, clip, float(m[0]), far, 0.6])
			if q.a - hold > 3: out.append([q.a - 2.0, clip, lerpf(m[0], m[1], 0.22), far, 1.0])
		else: out.append([maxf(groups[g - 1].b + 1.0, q.a - 5.0), clip, lerpf(m[0], m[1], 0.35), far, 0.0])
		out.append([float(q.a), clip, float(m[1]), far, 1.7])
		# Some of the follow-through happens while it still hits.
		var stay: float = clampf((q.b - q.a) / 10.0, 0.0, 0.8)
		out.append([float(q.b), clip, lerpf(m[1], m[2], 0.25 + stay * 0.5), far, 0.8])
		if g == groups.size() - 1:
			var end: float = maxf(q.b + 8.0, f.move.get("iasa", f.move.len))
			var done := Motion.last(clip)
			out.append([minf(q.b + 5.0, end - 2.0), clip, float(m[2]), far, 0.7])
			out.append([end, clip, minf(done, m[2] + (end - q.b - 5.0) * 0.5 * Motion.head[clip].step + 2.0), far, 1.0])
	plans[tag] = out
	return out

func act_rig(name: String) -> Motion.Rig:
	var keys := plan(name)
	var t: float = f.t if not f.charging else keys[1][0] + sin(clock * 0.9) * 0.12
	var i := 0
	while i < keys.size() - 2 and t > keys[i + 1][0]: i += 1
	var a: Array = keys[i]
	var b: Array = keys[i + 1]
	if b[1] == "" and t > a[0] or a[1] == "": return null
	var k := clampf((t - a[0]) / maxf(1.0, b[0] - a[0]), 0.0, 1.0)
	var o: Motion.Rig
	if a[1] == b[1] and a[3] == b[3]: o = body.a_clip(a[1], lerpf(a[2], b[2], pow(k, b[4]) if b[4] > 0.0 else k), a[3], aside(a[1]))
	else:                       # from one blow into the next
		o = body.a_clip(a[1], a[2] + k * 1.5, a[3], aside(a[1]))
		o.toward(body.a_clip(b[1], b[2], b[3], aside(b[1])), smoothstep(0.0, 1.0, k))
	if f.ground: Motion.stand_on(o, body.fig.ankle, 1.0, a[1] in ["flip", "whirl", "fly", "leap"])
	else: afloat(o, 0.8)
	o.hip.x = clampf(o.hip.x, -0.12, 0.16)
	# And back on guard before it is over.
	var end: float = keys[-1][0]
	var from: float = keys[-2][0] + 1.0
	if t > from: o.toward(body.of_pose(idle_shape()), smoothstep(from + (end - from) * 0.25, end, t))
	return o

# How far a clip is turned to the camera, so that faces are seen.
func aside(clip: String) -> float: return {rise = 0.95, stab = 0.75, backfist = 0.9, chop = 0.55, heavy = 0.7, hook = 0.5, side = 0.2, round = 0.25, front = 0.3}.get(clip, 0.38)
# In the air the middle of the body stays where the game has it.
func afloat(o: Motion.Rig, k: float):
	var mid: float = (o.hip + o.b[1] * Vector3(0, 0.10, 0)).y
	var up: float = (body.fig.size.hip * 1.08 - mid) * k
	o.hip.y += up
	for i in 2: o.foot[i].y += up

func name_of() -> String: return f.move.get("script", "") if f.move.get("script", "") != "" else f.key

func rig_now(clock_: int, walk_: float) -> Motion.Rig:
	clock = clock_
	walk = walk_
	var o := caught()
	var p := want(clock_, walk_)
	return o if o != null else body.of_pose(p)

# The states that have captured motion; null for those that do not.
func caught() -> Motion.Rig:
	var S: Dictionary = body.fig.size
	var k: float = clampf(f.t / float(maxi(1, f.lag)), 0.0, 1.0)
	var o: Motion.Rig
	if out_mode == "win":
		if id == "brick": o = body.a_clip("fold", clock * 0.17, false, 0.75)
		elif id == "pip": o = body.a_clip("dance", clock * 0.42, false, 0.8)
		if o != null: Motion.stand_on(o, body.fig.ankle)
		return o
	if out_mode != "": return null
	match f.state:
		F.ATTACK, F.THROW:
			var n := name_of()
			return act_rig(n) if ACT[id].has(n) and f.move.len > 0 else null
		F.WALK, F.DASH, F.RUN:
			if id == "juno": return null
			var run: bool = f.state != F.WALK
			var clip: String = ("sprint" if id in ["kite", "wren", "sable", "pepper"] else "jog") if run else ("strut" if id in ["sable", "brick", "wren"] else "walk")
			var c: Dictionary = Motion.head[clip]
			var long: float = c.stride * (S.thigh + S.shin) * H * (1.25 if run else 1.0)
			o = body.a_clip(clip, walk / long * (c.n - 1.0), false, 0.22)
			var own: Motion.Rig = body.of_pose(stride(idle(), absf(f.v.x)))
			# Arms and back after their own manner, the legs as they were captured.
			var arms: float = {kite = 0.9, wren = 0.9, sable = 0.85, mako = 0.6, brick = 0.35, pip = 0.6}.get(id, 0.15) if run else ({sable = 0.8, mako = 0.6, brick = 0.4, pip = 0.4, kite = 0.4}.get(id, 0.1))
			for i in 2:
				o.hand[i] = Motion.around(o.hand[i], own.hand[i], arms); o.elbow[i] = (o.elbow[i] as Vector3).lerp(own.elbow[i], arms); o.curl[i] = lerpf(0.75, own.curl[i], arms); o.held[i] = 1.0 - arms
			for i in range(1, 5): o.b[i] = Motion.turn(o.b[i], own.b[i], arms * 0.75)
			if run:
				o.hip.y -= {brick = 0.03, mako = 0.045, kite = 0.04}.get(id, 0.0)
				for i in 2: o.foot[i] = (o.foot[i] as Vector3) + Vector3(0.02, 0, 0)
			if f.state == F.DASH and f.t < 6:
				var push: float = 1.0 - f.t / 6.0
				for i in range(0, 4): o.b[i] = Quaternion(Vector3.BACK, -0.30 * push) * o.b[i]
			return o
		F.AIR:
			if id in ["juno", "wren", "pip"] or f.fast: return null
			var rise := clampf(f.v.y / 2.2, -1.0, 1.0)
			if id in ["kite", "sable"]: o = body.a_clip("ninja", lerpf(20.0, 3.0, maxf(0.0, rise)) if rise > -0.1 else 20.0, false, 0.35)
			else: o = body.a_clip("up", lerpf(13.0, 4.0, maxf(0.0, rise)) if rise > -0.1 else 13.0, false, 0.35)
			if rise < -0.1: o.toward(body.of_pose(airborne()), smoothstep(0.1, 0.8, -rise) * 0.8)
			afloat(o, 1.0)
			return o
		F.LAND:
			if id == "juno": return null
			o = body.a_clip("land", lerpf(1.0, 14.0, k), false, 0.38)
			o.toward(body.of_pose(idle()), smoothstep(0.45, 1.0, k) * 0.8)
			Motion.stand_on(o, body.fig.ankle)
			return o
		F.ROLL, F.TECH:
			if f.dir.x == 0.0: return null
			var on: bool = f.dir.x * f.face > 0.0
			o = body.a_clip("roll", lerpf(2.0, 26.0, k) if on else lerpf(24.0, 9.0, k), false, 0.30)
			o.toward(body.of_pose(idle()), smoothstep(0.8, 1.0, k) * 0.8)
			return o
		F.HURT:
			if f.kb < 80.0: return null
			o = body.a_clip("knock", 1.5 + minf(3.0, f.t * 0.12), false, 0.45)
			afloat(o, 1.0)
			return o
		F.DOWN: return body.a_clip("kip", 0.0 + 1.5 * absf(sin(clock * 0.04)), false, 0.45)
		F.GETUP:
			if f.key == "attack" and f.t > 12: return null
			o = body.a_clip("kip", lerpf(8.0, 44.0, k), false, 0.45)
			o.toward(body.of_pose(idle()), smoothstep(0.7, 1.0, k) * 0.9)
			return o
		F.CLIMB:
			if f.key in ["roll", "jump"]: return null
			o = body.a_clip("climb", lerpf(2.0, 20.0, k), false, 0.35)
			return o
	return null

# The limb that strikes is led to where the blow lands: in just before, out after.
func aims() -> Dictionary:
	if f.state != F.ATTACK or f.move.is_empty() or f.charging: return {}
	var out := {}
	for q in f.move.get("hits", []):
		if q.limb in ["head", "body"]: continue
		var k := smoothstep(q.a - 3.0, float(q.a), f.t) * (1.0 - smoothstep(q.b + 1.0, q.b + 7.0, f.t))
		if k <= 0.0 or out.has(q.limb) and out[q.limb].k > k: continue
		var at: Array = [place(q)]
		if q.limb == "both":
			for i in range(1, q.at.size()):
				if absf(q.at[i][0] - q.at[0][0]) > 6.0: at.append(place(q, i)); break
			if at.size() == 1 and at[0].x < 0.2 and at[0].y < 0.2: continue
		out[q.limb] = {k = k, at = at}
	return out
