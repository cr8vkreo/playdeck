extends Node3D
# What a fighter looks like. Reads fighter.gd and never changes it. Joints are
# worked out in the plane of the fight, x forward and y up, as parts of the
# height; hands and feet go where the attack really hits.
const Shape = preload("shape.gd")
const F = preload("fighter.gd")
# A pose: hip x y, lean, twist, roll, front hand, back hand, front foot, back foot, head
enum {HX, HY, LEAN, TWIST, ROLL, AX, AY, BX, BY, CX, CY, DX, DY, HEAD, SIZE}
const STAND := [0.0, 0.43, 0.06, 0.25, 0.0, 0.20, 0.62, 0.10, 0.56, 0.13, 0.0, -0.13, 0.0, 0.0]
const COATS := {
	kite = [["ffc928", "e8472b", "2b2f45", "f3b088"], ["35d0c0", "1b5fb8", "20304c", "8a5636"], ["ff6fa8", "6a2bd0", "2c2347", "f0c4a0"], ["a5e84a", "2f8f3a", "24382c", "c98a5e"]],
	brick = [["f07a2a", "8d95a3", "3a3f4a", "a8693f"], ["3f7be0", "9aa4b5", "2b3350", "e0a77c"], ["c23a3a", "74706c", "2e2a2a", "6b4128"], ["6bbf4a", "8c8f80", "30382c", "d9a075"]],
	sable = [["6b4bd8", "e23a5c", "1f1b33", "d9a27c"], ["20a5a0", "f2c14a", "14282e", "6e4630"], ["e9e6f0", "c4364a", "3a3550", "f2cbb0"], ["2c2c34", "ff7a2a", "15151b", "b87850"]],
	juno = [["ff8fc7", "fff3fa", "7a3bd0", "8c5638"], ["7fd6ff", "f2fbff", "2b62c8", "f0bf98"], ["ffd76a", "fffbe8", "d0662b", "5f3a28"], ["b8f28a", "f6fff0", "2d8f68", "e3aa80"]]}
static var cache := {}
var f
var H := 14.0
var parts := {}
var skin := ShaderMaterial.new()
var ink := ShaderMaterial.new()
var pose: Array = STAND.duplicate()
var spin := 0.0
var flip := 0.0
var last_jumps := 0
var walk := 0.0
var last_x := 0.0
var clock := 0
var joints := {}
var scarf: Array = []
var tip := Vector3.ZERO       # of the sword, or the striking limb
var hilt := Vector3.ZERO
var shake := 0.0
var show_free := false        # on the menu: no world behind it
var luck := RandomNumberGenerator.new()

func setup(fighter, coat := 0):
	f = fighter
	H = f.kit.h
	var id: String = f.kit.id
	skin.shader = preload("toon.gdshader")
	ink.shader = preload("ink.gdshader")
	ink.set_shader_parameter("width", H * 0.012)
	skin.next_pass = ink
	var tag := id + str(coat)
	if not cache.has(tag): cache[tag] = call("make_" + id, COATS[id][coat % 4].map(func (h): return Color(h)))
	for part in cache[tag]:
		var m := MeshInstance3D.new()
		m.mesh = cache[tag][part]
		m.material_override = skin
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(m)
		parts[part] = m
	last_jumps = f.jumps
	for i in 7: scarf.append(Vector3(f.pos.x, f.pos.y + H * 0.7, 0))

# ---- The figures -----------------------------------------------------------
# Lengths of the bones, as parts of the height.
const BONES := {kite = [0.16, 0.16, 0.22, 0.21, 0.085], brick = [0.20, 0.22, 0.17, 0.17, 0.17], sable = [0.17, 0.17, 0.22, 0.22, 0.10], juno = [0.16, 0.16, 0.20, 0.19, 0.08]}

static func eyes(s, r: float, h: float, wide := 1.0, dark := Color("16121f")):
	for side in [-1.0, 1.0]:
		s.ball(Vector3(r * 0.36 * side * wide, h, r * 0.86), Vector3(r * 0.17, r * 0.24, r * 0.12), Color.WHITE, 8)
		s.ball(Vector3(r * 0.34 * side * wide, h, r * 0.96), Vector3(r * 0.09, r * 0.16, r * 0.07), dark, 8)
		s.box(Vector3(r * 0.36 * side * wide, h + r * 0.30, r * 0.90), Vector3(r * 0.34, r * 0.09, r * 0.12), dark, Basis(Vector3.BACK, side * 0.22))

static func common(H: float, b: Array, thick: Dictionary, col: Dictionary) -> Dictionary:
	var out := {}
	for arm in [["uarm", b[0], thick.ua, thick.el, col.sleeve, 0.12], ["farm", b[1], thick.el, thick.wr, col.farm, 0.25], ["thigh", b[2], thick.th, thick.kn, col.leg, 0.08], ["shin", b[3], thick.kn, thick.an, col.shin, 0.22]]:
		var s := Shape.new()
		s.limb(arm[1] * H, arm[2] * H, arm[3] * H, arm[4], null, 2.0, arm[5])
		for end in ["f", "b"]: out[arm[0] + end] = s.mesh()
	return out

static func fists(out: Dictionary, r: float, c: Color, cuff: Color):
	var s := Shape.new()
	s.ball(Vector3(0, r * 0.5, 0), Vector3(r, r * 1.05, r * 0.9), c)
	s.turned([[-r * 0.7, r * 0.8], [-r * 0.6, r * 0.95], [-r * 0.1, r * 0.95], [0.0, r * 0.7]], cuff)
	out.handf = s.mesh()
	out.handb = out.handf

static func shoes(out: Dictionary, long: float, tall: float, c: Color, sole: Color):
	var s := Shape.new()
	s.ball(Vector3(long * 0.22, tall * 0.55, 0), Vector3(long * 0.62, tall * 0.6, long * 0.33), c)
	s.ball(Vector3(-long * 0.12, tall * 0.95, 0), Vector3(long * 0.30, tall * 0.7, long * 0.28), c)
	s.box(Vector3(long * 0.2, tall * 0.12, 0), Vector3(long * 1.16, tall * 0.26, long * 0.62), sole)
	out.footf = s.mesh()
	out.footb = out.footf

static func make_kite(c: Array) -> Dictionary:
	var H := 12.5
	var out := common(H, BONES.kite, {ua = 0.042, el = 0.034, wr = 0.032, th = 0.062, kn = 0.043, an = 0.036}, {sleeve = c[3], farm = c[2], leg = c[2], shin = c[2]})
	fists(out, H * 0.055, c[1], c[0])
	shoes(out, H * 0.17, H * 0.075, c[1], Color.WHITE)
	var s := Shape.new()                      # the chest, from the waist up
	s.turned([[-0.4, H * 0.07], [0.0, H * 0.085], [H * 0.10, H * 0.105], [H * 0.18, H * 0.115], [H * 0.24, H * 0.085], [H * 0.28, H * 0.04]], c[0], Transform3D.IDENTITY, 0.72)
	s.box(Vector3(0, H * 0.10, H * 0.075), Vector3(H * 0.03, H * 0.20, H * 0.02), Color.WHITE)
	out.chest = s.mesh()
	s = Shape.new()
	s.turned([[-H * 0.06, H * 0.05], [-H * 0.04, H * 0.09], [H * 0.02, H * 0.09], [H * 0.05, H * 0.07]], c[2], Transform3D.IDENTITY, 0.8)
	s.turned([[H * 0.005, H * 0.096], [H * 0.035, H * 0.094]], c[1], Transform3D.IDENTITY, 0.8)
	out.pelvis = s.mesh()
	s = Shape.new()
	var r := H * 0.135
	s.ball(Vector3.ZERO, Vector3(r, r * 1.05, r), c[3])
	eyes(s, r, -r * 0.05)
	s.box(Vector3(0, -r * 0.52, r * 0.84), Vector3(r * 0.34, r * 0.07, r * 0.1), Color("7a2b2b"))
	# Hair blown back, and goggles pushed up.
	for i in 7: s.ball(Vector3((i - 3) * r * 0.27, r * (0.62 + 0.18 * cos((i - 3) * 0.6)), -r * (0.30 + 0.12 * (i % 2))), Vector3(r * 0.34, r * 0.5, r * 0.72), Color("2a1a14"), 8, Basis(Vector3.RIGHT, -0.7))
	s.turned([[r * 0.36, r * 1.02], [r * 0.56, r * 0.96]], c[1])
	for side in [-1, 1]: s.ball(Vector3(side * r * 0.42, r * 0.50, r * 0.86), Vector3(r * 0.32, r * 0.25, r * 0.2), Color("bdf3ff"), 10)
	out.head = s.mesh()
	return out

static func make_brick(c: Array) -> Dictionary:
	var H := 16.5
	var out := common(H, BONES.brick, {ua = 0.082, el = 0.062, wr = 0.075, th = 0.082, kn = 0.062, an = 0.062}, {sleeve = c[3], farm = c[3], leg = c[2], shin = c[2]})
	# Fists of concrete, with the rods still in.
	var s := Shape.new()
	var r := H * 0.115
	s.box(Vector3(0, r * 0.55, 0), Vector3(r * 1.7, r * 1.7, r * 1.6), c[1])
	s.box(Vector3(0, r * 1.35, 0), Vector3(r * 1.5, r * 0.4, r * 1.4), c[1].lightened(0.15))
	s.turned([[-r * 0.8, r * 0.72], [-r * 0.3, r * 0.86]], c[0])
	for x in [-0.5, 0.0, 0.5]: s.turned([[r * 1.4, r * 0.1], [r * 1.95, r * 0.1]], Color("6b3a24"), Transform3D(Basis.IDENTITY, Vector3(x * r, 0, x * r * 0.5)), 1.0, 6)
	out.handf = s.mesh()
	out.handb = out.handf
	shoes(out, H * 0.155, H * 0.075, Color("7a4a24"), Color("2a1c12"))
	s = Shape.new()
	s.turned([[-0.6, H * 0.12], [0.0, H * 0.13], [H * 0.10, H * 0.165], [H * 0.20, H * 0.20], [H * 0.27, H * 0.165], [H * 0.33, H * 0.06]], c[0], Transform3D.IDENTITY, 0.72)
	for side in [-1, 1]: s.box(Vector3(side * H * 0.085, H * 0.12, H * 0.115), Vector3(H * 0.035, H * 0.26, H * 0.03), Color("e8f04a"), Basis(Vector3.RIGHT, -0.12))
	s.turned([[H * 0.055, H * 0.155], [H * 0.085, H * 0.163]], Color("e8f04a"), Transform3D.IDENTITY, 0.75)
	out.chest = s.mesh()
	s = Shape.new()
	s.turned([[-H * 0.07, H * 0.08], [-H * 0.04, H * 0.125], [H * 0.03, H * 0.13], [H * 0.06, H * 0.11]], c[2], Transform3D.IDENTITY, 0.8)
	s.turned([[H * 0.012, H * 0.138], [H * 0.045, H * 0.134]], Color("7a4a24"), Transform3D.IDENTITY, 0.8)
	s.box(Vector3(0, H * 0.028, H * 0.108), Vector3(H * 0.05, H * 0.04, H * 0.02), Color("e6c34a"))
	out.pelvis = s.mesh()
	s = Shape.new()
	r = H * 0.105
	s.ball(Vector3.ZERO, Vector3(r, r * 1.08, r), c[3])
	s.ball(Vector3(0, -r * 0.55, r * 0.22), Vector3(r * 0.86, r * 0.55, r * 0.8), c[3])
	s.ball(Vector3(0, -r * 0.62, r * 0.20), Vector3(r * 0.92, r * 0.5, r * 0.84), Color("3a2418"))   # beard
	s.box(Vector3(0, -r * 0.42, r * 1.0), Vector3(r * 0.5, r * 0.1, r * 0.12), Color("8c4a3a"))
	eyes(s, r, r * 0.12)
	s.ball(Vector3(0, -r * 0.08, r * 1.02), Vector3(r * 0.2, r * 0.2, r * 0.2), c[3], 8)
	s.turned([[r * 0.42, r * 1.32], [r * 0.52, r * 1.30], [r * 0.56, r * 1.12], [r * 0.95, r * 1.0], [r * 1.25, r * 0.62], [r * 1.36, r * 0.02]], Color("ffd23a"))
	s.box(Vector3(0, r * 1.05, 0), Vector3(r * 0.3, r * 0.8, r * 2.0), Color("ffd23a").darkened(0.1))
	out.head = s.mesh()
	return out

static func make_sable(c: Array) -> Dictionary:
	var H := 14.5
	var out := common(H, BONES.sable, {ua = 0.045, el = 0.036, wr = 0.030, th = 0.062, kn = 0.044, an = 0.036}, {sleeve = c[0], farm = c[2], leg = c[2], shin = c[2]})
	fists(out, H * 0.046, c[2], c[1])
	shoes(out, H * 0.145, H * 0.075, c[2], c[1])
	var s := Shape.new()
	s.turned([[-0.4, H * 0.068], [0.0, H * 0.075], [H * 0.10, H * 0.105], [H * 0.18, H * 0.118], [H * 0.24, H * 0.09], [H * 0.30, H * 0.036]], c[0], Transform3D.IDENTITY, 0.70)
	s.turned([[H * 0.24, H * 0.095], [H * 0.31, H * 0.085], [H * 0.31, H * 0.06]], c[1], Transform3D.IDENTITY, 0.8)
	s.box(Vector3(H * 0.02, H * 0.10, H * 0.078), Vector3(H * 0.03, H * 0.24, H * 0.02), c[1], Basis(Vector3.BACK, 0.42))
	out.chest = s.mesh()
	s = Shape.new()                           # belt and the tails of the coat
	s.turned([[-H * 0.20, H * 0.165], [-H * 0.10, H * 0.125], [0.0, H * 0.085], [H * 0.05, H * 0.075]], c[0], Transform3D.IDENTITY, 0.75)
	s.turned([[H * 0.0, H * 0.092], [H * 0.032, H * 0.087]], c[1], Transform3D.IDENTITY, 0.78)
	out.pelvis = s.mesh()
	s = Shape.new()
	var r := H * 0.115
	s.ball(Vector3.ZERO, Vector3(r * 0.95, r * 1.08, r), c[3])
	eyes(s, r, -r * 0.02)
	s.box(Vector3(0, -r * 0.55, r * 0.84), Vector3(r * 0.3, r * 0.06, r * 0.1), Color("7a2b3a"))
	var hair := Color("e8e4f5")
	s.ball(Vector3(0, r * 0.28, -r * 0.18), Vector3(r * 1.08, r * 0.95, r * 1.02), hair)
	for side in [-1, 1]: s.ball(Vector3(side * r * 0.72, -r * 0.05, r * 0.45), Vector3(r * 0.22, r * 0.75, r * 0.3), hair, 8)
	s.ball(Vector3(r * 0.25, r * 0.72, r * 0.62), Vector3(r * 0.6, r * 0.28, r * 0.42), hair, 8, Basis(Vector3.BACK, -0.35))
	s.ball(Vector3(0, r * 0.55, -r * 1.05), Vector3(r * 0.3, r * 0.3, r * 0.3), c[1], 8)
	s.ball(Vector3(0, -r * 0.35, -r * 1.35), Vector3(r * 0.32, r * 1.15, r * 0.32), hair, 8, Basis(Vector3.RIGHT, -0.25))
	out.head = s.mesh()
	s = Shape.new()                           # the sword, from the hand up
	s.turned([[-H * 0.06, H * 0.013], [H * 0.06, H * 0.013]], c[1], Transform3D.IDENTITY, 1.0, 8)
	s.box(Vector3(0, H * 0.075, 0), Vector3(H * 0.16, H * 0.028, H * 0.04), Color("e6c34a"))
	s.turned([[H * 0.08, H * 0.034, Color("cfe6ff")], [H * 0.62, H * 0.030, Color("f4fbff")], [H * 0.76, H * 0.004, Color.WHITE]], Color.WHITE, Transform3D.IDENTITY, 0.28, 8)
	out.sword = s.mesh()
	return out

static func make_juno(c: Array) -> Dictionary:
	var H := 13.5
	var out := common(H, BONES.juno, {ua = 0.045, el = 0.040, wr = 0.044, th = 0.062, kn = 0.048, an = 0.054}, {sleeve = c[1], farm = c[1], leg = c[1], shin = c[1]})
	fists(out, H * 0.055, c[0], c[2])
	shoes(out, H * 0.15, H * 0.095, c[0], c[2])
	var s := Shape.new()
	s.turned([[-0.4, H * 0.075], [0.0, H * 0.085], [H * 0.09, H * 0.105], [H * 0.17, H * 0.108], [H * 0.23, H * 0.08], [H * 0.27, H * 0.04]], c[1], Transform3D.IDENTITY, 0.78)
	s.ball(Vector3(0, H * 0.13, H * 0.075), Vector3(H * 0.035, H * 0.035, H * 0.02), c[2], 10)
	s.turned([[H * 0.22, H * 0.10], [H * 0.27, H * 0.10], [H * 0.27, H * 0.07]], c[0], Transform3D.IDENTITY, 0.9)
	out.chest = s.mesh()
	s = Shape.new()
	s.turned([[-H * 0.06, H * 0.05], [-H * 0.03, H * 0.09], [H * 0.05, H * 0.08]], c[1], Transform3D.IDENTITY, 0.85)
	# A ring that keeps the feet off the floor.
	s.turned([[-H * 0.012, H * 0.155], [-H * 0.022, H * 0.19], [0.0, H * 0.205], [H * 0.022, H * 0.19], [H * 0.012, H * 0.155]], c[2])
	out.pelvis = s.mesh()
	s = Shape.new()
	var r := H * 0.135
	s.ball(Vector3.ZERO, Vector3(r, r * 1.0, r), c[3])
	eyes(s, r, -r * 0.08, 1.05)
	s.ball(Vector3(0, -r * 0.52, r * 0.80), Vector3(r * 0.2, r * 0.09, r * 0.1), Color("b03a55"), 8)
	var hair := Color("2b1636")
	s.ball(Vector3(0, r * 0.26, -r * 0.2), Vector3(r * 1.06, r * 0.92, r * 1.0), hair)
	for side in [-1, 1]:
		s.ball(Vector3(side * r * 0.92, r * 0.92, -r * 0.15), Vector3(r * 0.52, r * 0.52, r * 0.5), hair)
		s.turned([[-r * 0.09, r * 0.36], [r * 0.09, r * 0.36]], c[0], Transform3D(Basis(Vector3.BACK, -side * 0.75), Vector3(side * r * 0.66, r * 0.62, -r * 0.15)))
		s.ball(Vector3(side * r * 1.0, -r * 0.1, 0), Vector3(r * 0.16, r * 0.3, r * 0.3), c[0], 8)
	out.head = s.mesh()
	return out

# ---- Poses -----------------------------------------------------------------
static func stand(more := {}) -> Array:
	var p := STAND.duplicate()
	for k in more: p[k] = more[k]
	return p

func want() -> Array:
	var id: String = f.kit.id
	var beat := sin(clock * (0.075 if id == "brick" else 0.11))
	var p := stand({HY: 0.425 + beat * 0.008, AY: 0.62 + beat * 0.012, BY: 0.56 + beat * 0.010})
	match id:
		"brick": p = stand({HY: 0.36 + beat * 0.008, LEAN: 0.16, AX: 0.25, AY: 0.42 + beat * 0.012, BX: 0.02, BY: 0.34, CX: 0.16, DX: -0.16})
		"sable": p = stand({HY: 0.44 + beat * 0.006, LEAN: 0.03, TWIST: -0.35, AX: 0.24, AY: 0.50 + beat * 0.01, BX: -0.16, BY: 0.50, CX: 0.17, DX: -0.17})
		"juno": p = stand({HY: 0.44 + beat * 0.015, LEAN: 0.0, AX: 0.20, AY: 0.52 + beat * 0.02, BX: -0.12, BY: 0.50, CX: 0.06, DX: -0.08})
	var k: float = f.t / float(maxi(1, f.lag))
	match f.state:
		F.WALK, F.DASH, F.RUN: return stride(p, absf(f.v.x))
		F.TURN: p[TWIST] = 1.2 * sin(minf(1.0, k) * PI)
		F.BRAKE, F.PIVOT: p = stand({HX: -0.05, HY: 0.36, LEAN: -0.30, AX: 0.22, AY: 0.70, BX: -0.18, BY: 0.62, CX: 0.24, DX: -0.10})
		F.CROUCH: p = stand({HY: 0.22, LEAN: 0.35, AX: 0.22, AY: 0.40, BX: 0.10, BY: 0.34, CX: 0.16, DX: -0.15})
		F.SQUAT: p = stand({HY: 0.26, LEAN: 0.30, AX: -0.05, AY: 0.30, BX: -0.16, BY: 0.30})
		F.LAND: p = stand({HY: lerpf(0.24, 0.42, clampf(k, 0, 1)), LEAN: 0.32 * (1.0 - clampf(k, 0, 1)), AX: 0.24, AY: 0.42, BX: -0.20, BY: 0.44, CX: 0.18, DX: -0.17})
		F.AIR:
			if f.v.y > 0.2: p = stand({HY: 0.45, LEAN: 0.10, AX: 0.18, AY: 0.86, BX: -0.16, BY: 0.70, CX: 0.10, CY: 0.16, DX: -0.10, DY: 0.02})
			else: p = stand({HY: 0.44, LEAN: 0.05, AX: 0.26, AY: 0.74, BX: -0.24, BY: 0.78, CX: 0.12, CY: 0.08, DX: -0.12, DY: 0.14})
			if f.fast: p[CY] = 0.0; p[DY] = 0.02; p[AY] = 0.95; p[BY] = 0.95
		F.SHIELD, F.BLOCKED, F.UNSHIELD:
			p = stand({HY: 0.33, LEAN: 0.18, AX: 0.18, AY: 0.62, BX: 0.13, BY: 0.54, CX: 0.15, DX: -0.17})
			if f.state == F.BLOCKED: p[HX] = -0.05; p[LEAN] = 0.02
		F.ROLL, F.TECH, F.WALLED:
			p = tucked()
			if f.dir.x: p[ROLL] = -TAU * clampf(k * 1.1, 0, 1) * signf(f.dir.x) * f.face
		F.SPOT: p = stand({HY: 0.36, LEAN: 0.1, TWIST: 1.5, AX: 0.10, AY: 0.58, BX: -0.10, BY: 0.56})
		F.DODGE:
			p = stand({HY: 0.40, LEAN: 0.2, AX: 0.10, AY: 0.60, BX: -0.02, BY: 0.52, CX: 0.10, CY: 0.18, DX: -0.10, DY: 0.10})
			p[ROLL] = -f.v.x * f.face * 0.12
		F.HELPLESS: p = stand({HY: 0.43, LEAN: -0.12, AX: 0.22, AY: 0.98, BX: -0.22, BY: 0.98, CX: 0.10, CY: 0.06, DX: -0.12, DY: 0.10})
		F.GRAB:
			var g := clampf(f.t / 8.0, 0, 1) * (1.0 if f.t < 14 else maxf(0.0, 1.0 - (f.t - 14) / 14.0))
			p = stand({HX: 0.06 * g, HY: 0.40, LEAN: 0.10 + 0.30 * g, AX: lerpf(0.1, 0.55, g), AY: 0.62, BX: lerpf(0.0, 0.50, g), BY: 0.56, CX: 0.20, DX: -0.20})
		F.HOLD: p = stand({LEAN: 0.12, AX: 0.40, AY: 0.66, BX: 0.36, BY: 0.56, CX: 0.16, DX: -0.18})
		F.THROW: p = thrown()
		F.HELD: p = stand({HY: 0.46, LEAN: -0.22, AX: 0.16, AY: 0.40, BX: -0.16, BY: 0.38, CX: 0.06, CY: 0.05, DX: -0.08, DY: 0.02, HEAD: -0.4})
		F.HURT:
			p = stand({HY: 0.42, LEAN: -0.45, TWIST: -0.6, AX: 0.26, AY: 0.70, BX: -0.24, BY: 0.76, CX: 0.18, CY: 0.0 if f.ground else 0.10, DX: -0.14, DY: 0.0 if f.ground else 0.05, HEAD: -0.5})
			if f.kb >= 80.0:
				var fly: Vector2 = f.kv if f.launch.is_empty() else Vector2(-f.face, 0.5)
				p = stand({HY: 0.42, LEAN: 0.35, AX: 0.34, AY: 0.62, BX: 0.30, BY: 0.72, CX: 0.32, CY: 0.18, DX: 0.28, DY: 0.08, HEAD: 0.4})
				p[ROLL] = clampf(-fly.y * 0.25, -0.9, 0.9) + 0.35
		F.TUMBLE:
			p = stand({HY: 0.43, LEAN: 0.1, AX: 0.32, AY: 0.80, BX: -0.30, BY: 0.76, CX: 0.24, CY: 0.10, DX: -0.22, DY: 0.14})
			p[ROLL] = clock * 0.16
		F.DOWN: p = stand({HX: 0.04, HY: 0.10, LEAN: 0.0, ROLL: 1.5, AX: 0.12, AY: 0.30, BX: -0.02, BY: 0.24, CX: 0.10, CY: -0.24, DX: -0.02, DY: -0.32})
		F.GETUP:
			if f.key == "attack" and f.t > 12: p = strike_pose(Vector2(0.55, 0.15), "ff", 1.0)
			else: p = stand({HY: lerpf(0.12, 0.42, clampf(k, 0, 1)), LEAN: 0.6 * (1.0 - k), ROLL: 1.2 * maxf(0.0, 1.0 - k * 2.0), AX: 0.22, AY: 0.30 + 0.3 * k, BX: -0.10, BY: 0.30 + 0.2 * k})
		F.LEDGE: p = stand({HY: 0.34, LEAN: 0.04, TWIST: 0.1, AX: 0.20, AY: 0.92, BX: 0.14, BY: 0.92, CX: 0.02, CY: -0.06 + beat * 0.02, DX: -0.06, DY: -0.02 - beat * 0.02})
		F.CLIMB: p = tucked() if f.key in ["roll", "jump"] else stand({HY: 0.30, LEAN: 0.5, AX: 0.28, AY: 0.30, BX: 0.20, BY: 0.28, CX: 0.12, DX: -0.10})
		F.BROKEN: p = stand({HY: 0.43, LEAN: -0.3, AX: 0.30, AY: 0.92, BX: -0.30, BY: 0.92, CX: 0.2, CY: 0.1, DX: -0.2, DY: 0.1, HEAD: -0.6})
		F.DIZZY:
			var w := sin(clock * 0.07)
			p = stand({HX: 0.04 * w, HY: 0.38, LEAN: 0.22 + 0.10 * w, AX: 0.10, AY: 0.30, BX: 0.02, BY: 0.28, HEAD: 0.4 * cos(clock * 0.07)})
		F.TAUNT: p = taunt(id, k)
		F.CLASH, F.LETGO: p = stand({HX: -0.06, LEAN: -0.25, AX: 0.10, AY: 0.74, BX: -0.20, BY: 0.60, CX: 0.18, DX: -0.20})
		F.REBIRTH: p = taunt(id, 0.5)
		F.ATTACK: p = attack()
	return p

func tucked() -> Array: return stand({HY: 0.30, LEAN: 0.9, AX: 0.20, AY: 0.30, BX: 0.16, BY: 0.24, CX: 0.18, CY: 0.14, DX: 0.10, DY: 0.08})

func stride(p: Array, speed: float) -> Array:
	var run: bool = f.state != F.WALK
	var w := walk * (0.42 if run else 0.55) * 14.0 / H
	var far := 0.30 if run else 0.17
	var q := p.duplicate()
	if f.kit.id == "juno":                    # she glides
		q[LEAN] = 0.30 * minf(1.0, speed)
		q[CX] = -0.02; q[DX] = -0.18; q[CY] = 0.05; q[DY] = 0.10; q[HY] = 0.46
		q[AX] = 0.10; q[BX] = -0.20; q[AY] = 0.5
		return q
	q[LEAN] = (0.42 if run else 0.12)
	q[HY] = (0.40 if run else 0.42) + 0.02 * absf(sin(w)) - (0.05 if f.kit.id == "brick" else 0.0)
	q[CX] = sin(w) * far; q[CY] = maxf(0.0, cos(w)) * (0.17 if run else 0.07)
	q[DX] = -sin(w) * far; q[DY] = maxf(0.0, -cos(w)) * (0.17 if run else 0.07)
	q[AX] = -sin(w) * 0.24 + 0.08; q[AY] = 0.52 + 0.08 * absf(sin(w))
	q[BX] = sin(w) * 0.24 + 0.02; q[BY] = 0.52 + 0.08 * absf(sin(w))
	q[TWIST] = -sin(w) * 0.4
	if f.kit.id == "kite" and run: q[AX] = -0.24; q[BX] = -0.28; q[AY] = 0.52; q[BY] = 0.46; q[LEAN] = 0.6
	if f.kit.id == "sable" and run: q[AX] = -0.22; q[AY] = 0.42
	return q

func taunt(id: String, k: float) -> Array:
	var w := sin(clock * 0.25)
	match id:
		"kite": return stand({LEAN: 0.0, TWIST: 0.2, AX: 0.30, AY: 0.66 + 0.05 * w, BX: -0.13, BY: 0.44, HEAD: 0.1 * w})
		"brick": return stand({HY: 0.37, LEAN: -0.12, AX: 0.08, AY: 0.62 + 0.03 * w, BX: 0.02, BY: 0.66 - 0.03 * w, CX: 0.18, DX: -0.18})
		"sable": return stand({HY: 0.45, LEAN: -0.05, TWIST: -0.2, AX: 0.16, AY: 0.86, BX: -0.12, BY: 0.44})
	return stand({HY: 0.50 + 0.03 * w, LEAN: 0.0, AX: 0.26, AY: 0.86, BX: -0.26, BY: 0.86, CX: 0.02, CY: 0.05, DX: -0.10, DY: 0.18, ROLL: 0.12 * w})

func thrown() -> Array:
	var rel: float = f.move.get("rel", 12)
	var k := clampf(f.t / maxf(1.0, rel), 0, 1)
	var after := clampf((f.t - rel) / 10.0, 0, 1)
	var to := Vector2(0.55, 0.62)
	if f.key == "bthrow": to = Vector2(-0.50, 0.66)
	elif f.key == "uthrow": to = Vector2(0.06, 1.05)
	elif f.key == "dthrow": to = Vector2(0.30, 0.16)
	var hand := Vector2(0.38, 0.6).lerp(to, k * k)
	return stand({HX: (hand.x - 0.3) * 0.15, HY: 0.40 - (0.08 if f.key == "dthrow" else 0.0), LEAN: hand.x * 0.6 * (1.0 - after), AX: hand.x, AY: hand.y, BX: hand.x - 0.04, BY: hand.y - 0.08, CX: 0.18, DX: -0.20})

# Reach for a place with one limb; the rest of the body helps.
func strike_pose(to: Vector2, limb: String, k: float, both = null) -> Array:
	var air: bool = not f.ground
	var out := stand({HY: 0.42 if not air else 0.44})
	var way := signf(to.x) if absf(to.x) > 0.05 else 1.0
	if air:
		out[CX] = 0.10; out[CY] = 0.16; out[DX] = -0.12; out[DY] = 0.08
	else: out[CX] = 0.20; out[DX] = -0.20
	match limb:
		"hf", "hb", "sword":
			out[HX] = clampf(to.x * 0.18, -0.12, 0.14) * k
			out[LEAN] = clampf(to.x * 0.55, -0.6, 0.6) * k
			if to.y < 0.3: out[HY] = 0.30; out[LEAN] += 0.25 * k
			if to.y > 0.95: out[LEAN] *= 0.4
			out[TWIST] = (0.9 if limb != "hb" else -0.9) * k
			if limb == "hb": out[BX] = to.x; out[BY] = to.y; out[AX] = -0.04; out[AY] = 0.60
			else: out[AX] = to.x; out[AY] = to.y; out[BX] = -0.18; out[BY] = 0.56
		"ff", "fb":
			out[HX] = clampf(to.x * 0.22, -0.14, 0.16) * k
			out[LEAN] = -clampf(to.x * 0.5, -0.5, 0.5) * k
			out[TWIST] = 0.5 * k
			if to.y > 0.7: out[HY] = 0.48; out[LEAN] = -0.7 * way * k
			if to.y < 0.25 and not air: out[HY] = 0.26; out[LEAN] = -0.35 * way * k
			if limb == "ff": out[CX] = to.x; out[CY] = to.y; out[DX] = -0.10 * way; if air: out[DY] = 0.18
			else: out[DX] = to.x; out[DY] = to.y; out[CX] = 0.06 * way; if air: out[CY] = 0.18
			out[AX] = -0.10; out[AY] = 0.66; out[BX] = -0.22; out[BY] = 0.60
		"both":
			var second: Vector2 = to + Vector2(-0.03, 0.06) if both == null else both
			out[HX] = clampf((to.x + second.x) * 0.1, -0.1, 0.1) * k
			out[LEAN] = clampf((to.x + second.x) * 0.3, -0.5, 0.6) * k
			out[AX] = to.x; out[AY] = to.y; out[BX] = second.x; out[BY] = second.y
			if to.y < 0.35 and not air: out[HY] = 0.30
		"head":
			out[HX] = to.x * 0.25 * k; out[HY] = 0.42 + (0.05 if to.y > 0.9 else -0.04)
			out[LEAN] = clampf(to.x * 0.9, -1.0, 1.0) * k
			out[AX] = -0.22; out[AY] = 0.44; out[BX] = -0.26; out[BY] = 0.42
		"body":
			out[LEAN] = 0.5 * k; out[AX] = 0.18; out[AY] = 0.60; out[BX] = 0.10; out[BY] = 0.52
	return out

func place(q: Dictionary, n := 0) -> Vector2:
	var at: Array = q.at[mini(n, q.at.size() - 1)]
	var p := Vector2(at[0], at[1])
	if f.aim: p = Vector2(0, H * 0.5) + (p - Vector2(0, H * 0.5)).rotated(f.aim)
	return p / H

func attack() -> Array:
	var special := script_pose()
	if not special.is_empty(): return special
	var hits: Array = f.move.hits
	if hits.is_empty(): return stand()
	var q: Dictionary = hits[0]
	var past = null
	for one in hits:
		if f.t <= one.b: q = one; break
		past = one
		q = one
	var to := place(q)
	var second = null
	if q.limb == "both":
		for i in range(1, q.at.size()):
			if absf(q.at[i][0] - q.at[0][0]) > 6.0: second = place(q, i); break
	if f.t < q.a - 1:
		if past != null: return strike_pose(place(past).lerp(to, 0.5), past.limb, 0.8)
		# Wind up: the other way first, longer for the big ones.
		var from := Vector2(0.0, 0.62) if q.limb in ["hf", "hb", "both", "sword"] else Vector2(0.0, 0.34)
		var back := from - (to - from) * (0.55 if f.move.has("chg") else 0.32)
		if q.limb in ["ff", "fb"]: back.y = maxf(back.y, 0.12)
		var out := strike_pose(back, q.limb, 0.9, null if second == null else from)
		if f.charging: out[HX] += luck.randf_range(-0.008, 0.008)
		return out
	if f.t <= q.b + 3: return strike_pose(to, q.limb, 1.0, second)
	# Follow through, then back to the stance.
	var left := clampf((f.t - q.b) / maxf(6.0, f.move.len - q.b), 0, 1)
	var end := strike_pose(to * Vector2(0.75, 0.85), q.limb, 0.6, second)
	var home := stand() if f.ground else stand({CX: 0.10, CY: 0.12, DX: -0.10, DY: 0.06})
	for i in SIZE: end[i] = lerpf(end[i], home[i], smoothstep(0.25, 1.0, left))
	return end

func script_pose() -> Array:
	match f.move.get("script", ""):
		"dart": return strike_pose(Vector2(0.55, 0.62), "hf", 1.0) if f.t > 6 else strike_pose(Vector2(-0.2, 0.66), "hf", 0.8)
		"streak":
			if f.t < 18: return stand({HY: 0.28, LEAN: 0.6, AX: -0.20, AY: 0.40, BX: -0.24, BY: 0.36, CX: 0.24, DX: -0.26})
			return stand({HY: 0.36, LEAN: 0.8, AX: -0.34, AY: 0.62, BX: -0.36, BY: 0.54, CX: -0.10, CY: 0.10, DX: -0.40, DY: 0.18})
		"comet":
			var p := tucked()
			if f.t > 42 and f.v.length() > 0.5:
				p = stand({HY: 0.42, LEAN: 0.0, AX: 0.05, AY: 1.10, BX: -0.05, BY: 1.06, CX: 0.02, CY: 0.0, DX: -0.06, DY: 0.02})
				p[ROLL] = -Vector2(f.v.x * f.face, f.v.y).angle_to(Vector2.UP) if false else Vector2(f.v.x * f.face, f.v.y).angle() - PI / 2.0
			return p
		"burst": return stand({HY: 0.34, LEAN: 0.0, AX: 0.30, AY: 0.50, BX: -0.30, BY: 0.50, CX: 0.18, DX: -0.18})
		"haymaker":
			if f.t < 20 or f.stored > 0 and f.step_no == 0:
				var p2 := stand({HY: 0.33, LEAN: -0.20, TWIST: -0.8, AX: -0.30, AY: 0.62, BX: 0.22, BY: 0.56, CX: 0.20, DX: -0.22})
				p2[AX] += 0.05 * sin(clock * 0.6)
				return p2
		"ram": return stand({HY: 0.36, LEAN: 1.0, AX: -0.10, AY: 0.40, BX: -0.16, BY: 0.34, CX: 0.22 * sin(clock * 0.9), CY: 0.06, DX: -0.22 * sin(clock * 0.9), DY: 0.06}) if f.t > 8 else stand({HX: -0.08, HY: 0.32, LEAN: 0.2})
		"cyclone": return stand({HY: 0.42, LEAN: 0.0, AX: 0.46, AY: 0.66, BX: -0.46, BY: 0.66, CX: 0.06, CY: 0.08, DX: -0.08, DY: 0.04})
		"quake": return stand({HY: 0.46, LEAN: -0.25, AX: 0.10, AY: 1.10, BX: -0.02, BY: 1.12}) if f.t < 19 else stand({HY: 0.24, LEAN: 0.75, AX: 0.30, AY: 0.05, BX: 0.16, BY: 0.05, CX: 0.10, DX: -0.22})
		"answer":
			if f.step_no == 0: return stand({HY: 0.36, LEAN: -0.10, TWIST: -0.5, AX: 0.10, AY: 0.72, BX: 0.02, BY: 0.62, CX: 0.18, DX: -0.20})
		"orb":
			if f.step_no == 0: return stand({HY: 0.40, LEAN: 0.05, AX: 0.26, AY: 0.62, BX: 0.22, BY: 0.50})
			return strike_pose(Vector2(0.50, 0.58), "both", 1.0) if f.t > 11 else stand({LEAN: -0.2, AX: -0.05, AY: 0.55, BX: -0.10, BY: 0.50})
		"ring": return strike_pose(Vector2(0.52, 0.60), "hf", 1.0) if f.t >= 13 else strike_pose(Vector2(-0.30, 0.70), "hf", 0.8)
		"mine": return strike_pose(Vector2(0.18, 0.12), "both", 1.0) if f.t > 4 else stand()
		"blink": return tucked()
	return []

# ---- Drawing ---------------------------------------------------------------
func whirl() -> float:
	if f.state == F.ATTACK:
		if f.move.get("twirl", false): return f.t * 0.75
		if f.move.get("script", "") == "cyclone" and f.t > 4 and f.t < 60: return f.t * 0.9
	if f.state == F.SPOT: return 0.0
	return 0.0

func show_frame(shifted := Vector3.ZERO):
	clock += 1
	walk += absf(f.pos.x - last_x) if f.ground else 0.0
	last_x = f.pos.x
	var to := want()
	# Hits land at once, everything else flows.
	var rate := 0.42
	match f.state:
		F.ATTACK: rate = 0.72
		F.HURT, F.BLOCKED, F.LAND, F.GRAB, F.DODGE, F.SQUAT: rate = 0.62
		F.IDLE, F.TAUNT, F.DIZZY, F.REBIRTH: rate = 0.22
	if f.hitlag > 0 and f.launch.is_empty(): rate = 0.0 if f.state == F.ATTACK and clock > 2 else rate
	# Turns go the short way, and a finished somersault starts from nothing.
	pose[ROLL] = to[ROLL] + wrapf(pose[ROLL] - to[ROLL], -PI, PI)
	for i in SIZE: pose[i] = lerpf(pose[i], to[i], rate)
	if f.state in [F.ROLL, F.TECH, F.TUMBLE]: pose[ROLL] = to[ROLL]
	if f.jumps < last_jumps and f.state == F.AIR: flip = 1.0
	last_jumps = f.jumps
	flip = maxf(0.0, flip - 0.05) if f.state == F.AIR else 0.0
	spin = whirl()
	var off := shifted
	if f.hitlag > 0 and not f.launch.is_empty(): off.x += (1.0 if clock % 2 else -1.0) * minf(1.2, 0.3 + f.hitlag * 0.08)
	if f.state == F.SPOT: off.z -= 5.0 * sin(PI * clampf(f.t / 22.0, 0, 1))
	draw_body(Vector3(f.pos.x, f.pos.y, 0) + off)
	var flash := Color(1, 1, 1, 0)
	if f.charging or f.move.get("script", "") == "haymaker" and f.stored > 0 and f.state == F.ATTACK: flash = Color(1.0, 0.75, 0.2, 0.30 + 0.25 * sin(clock * 0.9))
	elif f.stored >= 60 and clock % 24 < 4: flash = Color(1.0, 0.8, 0.3, 0.5)
	elif f.safe > 0 and f.state != F.REBIRTH: flash = Color(1, 1, 1, 0.55 if clock % 6 < 3 else 0.15)
	elif f.hitlag > 0 and not f.launch.is_empty(): flash = Color(1, 0.9, 0.8, 0.65 if clock % 4 < 2 else 0.0)
	elif f.state == F.HELPLESS: flash = Color(0.02, 0.02, 0.08, 0.45)
	elif f.armored(1.0): flash = Color(1.0, 0.5, 0.2, 0.35)
	skin.set_shader_parameter("flash", flash)
	visible = f.state != F.DEAD and not (f.move.get("script", "") == "blink" and f.t >= 14 and f.t < 30)

func joint(p: Vector2, z: float, at: Vector3) -> Vector3:
	# Somersaults turn round the hip.
	var hip := Vector2(pose[HX], pose[HY])
	var q := hip + (p - hip).rotated(pose[ROLL] - flip * TAU)
	var w := Vector3(q.x * H, q.y * H, z * H)
	if spin: w = w.rotated(Vector3.UP, spin)
	return at + Vector3(w.x * f.face, w.y, w.z)

# The middle joint of an arm or a leg.
static func bend(a: Vector2, b: Vector2, l1: float, l2: float, way: float) -> Vector2:
	var d := b - a
	var far := clampf(d.length(), absf(l1 - l2) + 0.01, l1 + l2 - 0.001)
	var along := (l1 * l1 - l2 * l2 + far * far) / (2.0 * far)
	var side := sqrt(maxf(0.0, l1 * l1 - along * along))
	var u := d.normalized() if d.length() > 0.001 else Vector2.DOWN
	return a + u * along + Vector2(-u.y, u.x) * side * way

func draw_body(at: Vector3):
	var b: Array = BONES[f.kit.id]
	var hip := Vector2(pose[HX], pose[HY])
	var up := Vector2(0, 1).rotated(-pose[LEAN])
	var twist: float = pose[TWIST]
	var wide: float = b[4]
	var chest := hip + up * 0.05
	var shoulder := hip + up * (0.30 if f.kit.id != "brick" else 0.32)
	var neck := hip + up * (0.35 if f.kit.id != "brick" else 0.40)
	var head := neck + up.rotated(-pose[HEAD] * 0.5) * 0.10
	var sf := shoulder + Vector2(sin(twist) * wide * 0.7, 0)
	var sb := shoulder - Vector2(sin(twist) * wide * 0.7, 0)
	var zs := cos(twist) * wide
	var hf := Vector2(pose[AX], pose[AY])
	var hb := Vector2(pose[BX], pose[BY])
	var ff := Vector2(pose[CX], pose[CY])
	var fb := Vector2(pose[DX], pose[DY])
	# Limbs stretch a little into a blow, not without end.
	hf = sf + (hf - sf).limit_length((b[0] + b[1]) * 1.32)
	hb = sb + (hb - sb).limit_length((b[0] + b[1]) * 1.32)
	ff = hip + (ff - hip).limit_length((b[2] + b[3]) * 1.32)
	fb = hip + (fb - hip).limit_length((b[2] + b[3]) * 1.32)
	var sword := parts.has("sword")
	var blade := Vector2(0.45, 0.9).normalized()
	if sword:
		blade = sword_way()
		if f.state == F.ATTACK and not f.move.hits.is_empty() and f.move.hits[0].limb == "sword":
			# The hand stays near the body, the edge does the reaching.
			var out := hf - sf
			blade = out.normalized() if out.length() > 0.02 else blade
			hf = sf + out.limit_length(0.31)
	# The near arm and leg are the front ones.
	var S1 := joint(sf, zs, at)
	var S2 := joint(sb, -zs, at)
	var E1 := joint(bend(sf, hf, b[0], b[1], -1.0), zs * 1.25, at)
	var E2 := joint(bend(sb, hb, b[0], b[1], -1.0), -zs * 1.25, at)
	var A1 := joint(hf, zs * 0.8, at)
	var A2 := joint(hb, -zs * 0.8, at)
	var hw := 0.045 if f.kit.id != "brick" else 0.075
	var P1 := joint(hip + Vector2(0, -0.02), hw, at)
	var P2 := joint(hip + Vector2(0, -0.02), -hw, at)
	var lift := Vector2(0, 0.045)
	var K1 := joint(bend(hip, ff + lift, b[2], b[3], 1.0), hw * 1.5, at)
	var K2 := joint(bend(hip, fb + lift, b[2], b[3], 1.0), -hw * 1.5, at)
	var F1 := joint(ff + lift, hw * 1.4, at)
	var F2 := joint(fb + lift, -hw * 1.4, at)
	bone("uarmf", S1, E1, b[0]); bone("farmf", E1, A1, b[1])
	bone("uarmb", S2, E2, b[0]); bone("farmb", E2, A2, b[1])
	bone("thighf", P1, K1, b[2]); bone("shinf", K1, F1, b[3])
	bone("thighb", P2, K2, b[2]); bone("shinb", K2, F2, b[3])
	aim_part("handf", A1, (A1 - E1), 1.0)
	aim_part("handb", A2, (A2 - E2), 1.0)
	# Which way the chest and the face look: mostly forward, a little to us.
	var turn := 0.75 - twist * 0.6
	var look: Vector3 = Vector3(sin(turn) * f.face, 0, cos(turn)).rotated(Vector3.UP, spin * f.face)
	var u3 := (joint(neck, 0, at) - joint(hip, 0, at)).normalized()
	upright("chest", joint(chest, 0, at), u3, look)
	upright("pelvis", joint(hip, 0, at), u3.lerp(Vector3.UP, 0.4).normalized() if pose[ROLL] == 0.0 else u3, look)
	var hu := (joint(head, 0, at) - joint(neck, 0, at)).normalized()
	upright("head", joint(head, 0, at), hu, Vector3(sin(0.68) * f.face, 0, cos(0.68)).rotated(Vector3.UP, spin * f.face))
	for foot in [["footf", F1, K1], ["footb", F2, K2]]: step_part(foot[0], foot[1], foot[2])
	joints = {hf = A1, hb = A2, ff = F1, fb = F2, both = A1, head = joint(head, 0, at), body = joint(hip, 0, at), hip = joint(hip, 0, at), neck = joint(neck, 0, at)}
	if sword:
		var way := (joint(hf + blade, zs * 0.8, at) - A1).normalized()
		parts.sword.transform = aimed(A1, way, Vector3.BACK)
		hilt = A1 + way * H * 0.1
		tip = A1 + way * H * 0.76
		joints.sword = tip

func sword_way() -> Vector2:
	match f.state:
		F.IDLE, F.WALK, F.SHIELD, F.BLOCKED, F.UNSHIELD, F.CROUCH: return Vector2(0.75, 0.75)
		F.DASH, F.RUN: return Vector2(-0.95, 0.25)
		F.TAUNT, F.REBIRTH: return Vector2(0.05, 1.0)
		F.ATTACK: return Vector2(0.2, 1.0)
	return Vector2(0.45, 0.85)

func bone(part: String, a: Vector3, b: Vector3, rest: float):
	var d := b - a
	var m: MeshInstance3D = parts[part]
	m.transform = aimed(a, d, Vector3.BACK)
	m.transform.basis.y *= d.length() / (rest * H)

static func aimed(p: Vector3, d: Vector3, hint: Vector3) -> Transform3D:
	var y := d.normalized() if d.length() > 0.001 else Vector3.UP
	var x := y.cross(hint)
	if x.length() < 0.01: x = y.cross(Vector3.RIGHT)
	x = x.normalized()
	return Transform3D(Basis(x, y, x.cross(y)), p)

func aim_part(part: String, p: Vector3, d: Vector3, size: float):
	parts[part].transform = aimed(p, d, Vector3.BACK)
	# A striking hand is a little larger than life.
	var limb := "hf" if part == "handf" else "hb"
	if f.state == F.ATTACK and striking() in [limb, "both"]: size *= 1.5
	parts[part].transform.basis = parts[part].transform.basis.scaled_local(Vector3.ONE * size)

func striking() -> String:
	if f.state != F.ATTACK or f.move.is_empty(): return ""
	for q in f.move.hits:
		if f.t >= q.a - 1 and f.t <= q.b + 1: return q.limb
	return ""

func upright(part: String, p: Vector3, up: Vector3, look: Vector3):
	var z := (look - up * look.dot(up))
	z = z.normalized() if z.length() > 0.01 else Vector3.BACK
	parts[part].transform = Transform3D(Basis(up.cross(z), up, z), p)

func step_part(part: String, p: Vector3, knee: Vector3):
	var shin := (knee - p).normalized()
	# Flat on the floor, or pointing where the shin says.
	var up := Vector3.UP if f.ground and p.y - f.pos.y < H * 0.10 else shin
	var ahead := Vector3(f.face * 0.93, 0, 0.36).normalized()
	var x := (ahead - up * ahead.dot(up)).normalized()
	parts[part].transform = Transform3D(Basis(x, up, x.cross(up)), p - up * H * 0.045)
	var limb := "ff" if part == "footf" else "fb"
	if striking() == limb: parts[part].transform.basis = parts[part].transform.basis.scaled_local(Vector3.ONE * 1.3)
