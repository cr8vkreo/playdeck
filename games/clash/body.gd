extends Node3D
# What a fighter looks like. Reads fighter.gd and never changes it. A pose is a
# row of numbers, in parts of the height, x forward and y up; poses.gd says
# which one belongs to the moment. Here it becomes bones, and what hangs loose
# (scarf, coat, hair) follows with a will of its own.
const Figure = preload("figure.gd")
const Poses = preload("poses.gd")
const Shape = preload("shape.gd")
const F = preload("fighter.gd")
const Motion = preload("motion.gd")
const P = Poses
# Jacket, second colour, trousers, skin.
const COATS := {
	kite = [["ffb01a", "e8322b", "1c2036", "eda878"], ["2fc9bb", "1b5fd0", "20304c", "8a5636"], ["ff5f9e", "6a2bd0", "2c2347", "f0c4a0"], ["9ae03a", "2f8f3a", "24382c", "c98a5e"]],
	brick = [["8c1626", "8d95a3", "20222e", "9a5f38"], ["2f6fe0", "9aa4b5", "3a3f50", "e0a77c"], ["c23a3a", "74706c", "3a3434", "6b4128"], ["57b03a", "8c8f80", "3a4632", "d9a075"]],
	sable = [["4a2fb8", "e8365a", "1b1830", "e6b691"], ["128f8c", "f2b93a", "14282e", "6e4630"], ["d9d4ea", "c4304a", "3a3550", "f2cbb0"], ["2f2f3a", "ff7424", "17171f", "b87850"]],
	juno = [["ff5fae", "f7eefb", "2a1c5a", "7a4a30"], ["5cc4ff", "eef8ff", "2b52c0", "f0bf98"], ["ffc94a", "fff8e2", "d0561f", "5f3a28"], ["9be86a", "f2ffea", "1f8a62", "e3aa80"]],
	pepper = [["c8241e", "ff9a1e", "1f1c28", "8a5232"], ["2f9e5a", "ff8a3a", "4a3a2e", "f0c09a"], ["2f7fe0", "ffd84a", "2a2f45", "c58a5c"], ["f0782a", "7a3fd0", "3a2f3a", "5a3626"]],
	mako = [["2f6f96", "ff5a2a", "152232", "cf9468"], ["6a6f86", "e8c12e", "2b2436", "6b4430"], ["2fb0a0", "e8357a", "173a44", "f0c4a2"], ["8a4a5e", "4ad0d8", "2e1c2c", "a8704a"]],
	wren = [["1f7a58", "ece0c4", "3a3028", "d09a70"], ["b8433a", "f0e4cc", "3a2c34", "7a4e34"], ["3a5fc0", "e4e8f4", "2c3350", "f2cbb0"], ["d89a2a", "f4ead2", "5a3320", "5f3c2a"]],
	pip = [["ffc21e", "f1f4fa", "232a44", "bff4ff"], ["5ad0ff", "ffffff", "2a3a6a", "ffe9b8"], ["ff7ab0", "fff0a8", "4a2a5a", "d8ffe6"], ["b8e84a", "4a5a6a", "20303a", "ffdcec"]]}
# White, hair, metal or glass, leather, lamp.
const REST := {
	kite = ["f4f2f8", "1a1f33", "8fe6ff", "14141e", "ffffff"], brick = ["efe9dd", "17110f", "ffc82a", "17131a", "ff8a2a"],
	sable = ["ffffff", "cdd0ee", "ffcb52", "120f1c", "ffffff"], juno = ["ffffff", "3a1c52", "ffd84a", "2a1a3a", "7dfff0"],
	pepper = ["f4ece0", "ff4a14", "ffc23a", "2a1c1e", "ffd24a"], mako = ["f6f7fa", "12161f", "d8dfea", "141722", "ffffff"],
	wren = ["fbf7ec", "a8401e", "f2b53a", "4a2f1e", "ffffff"], pip = ["ffffff", "ff4a2a", "cfd8e8", "10141f", "5affe8"]}
const FACES := {
	kite = {iris = "ff9a1e", hair = "10131f", lash = 0.4, sharp = 0.62, eye = Vector4(0.225, 0.43, 0.110, 0.112), brow = Vector4(0.225, 0.305, 0.130, 0.026), smile = 0.5, mad = 0.35},
	brick = {iris = "5a3a22", hair = "17110f", lash = 0.0, sharp = 0.5, eye = Vector4(0.215, 0.44, 0.078, 0.078), brow = Vector4(0.215, 0.325, 0.140, 0.046), mouth = Vector3(0.75, 0.11, 0.014), mad = 0.35, smile = 0.0},
	sable = {iris = "d8304e", hair = "7d78a8", lash = 0.8, sharp = 0.55, eye = Vector4(0.225, 0.43, 0.108, 0.104), brow = Vector4(0.230, 0.305, 0.115, 0.016), tilt = 0.06, mad = 0.25, smile = 0.15, mouth = Vector3(0.745, 0.070, 0.012)},
	juno = {iris = "b04be8", hair = "2a1436", lash = 0.9, sharp = 0.34, eye = Vector4(0.230, 0.43, 0.106, 0.120), brow = Vector4(0.230, 0.225, 0.095, 0.020), smile = 0.9, blush = 0.8, mouth = Vector3(0.735, 0.075, 0.014)},
	pepper = {iris = "ffb01e", hair = "8a1a0a", lash = 0.2, sharp = 0.66, eye = Vector4(0.225, 0.43, 0.108, 0.106), brow = Vector4(0.225, 0.300, 0.135, 0.032), smile = 0.8, mad = 0.4, mouth = Vector3(0.740, 0.098, 0.015)},
	mako = {iris = "5ad0ff", hair = "12161f", lash = 0.0, sharp = 0.72, eye = Vector4(0.220, 0.43, 0.104, 0.094), brow = Vector4(0.220, 0.315, 0.135, 0.030), mouth = Vector3(0.745, 0.120, 0.016), mad = 0.3, smile = 0.6},
	wren = {iris = "3fb87a", hair = "5a2414", lash = 0.6, sharp = 0.58, eye = Vector4(0.225, 0.43, 0.106, 0.102), brow = Vector4(0.228, 0.305, 0.112, 0.018), mad = 0.2, smile = 0.4, mouth = Vector3(0.745, 0.070, 0.013)},
	pip = {iris = "19c8c0", hair = "5affe8", lash = 0.0, sharp = 0.25, eye = Vector4(0.215, 0.42, 0.080, 0.150), brow = Vector4(0.215, 0.185, 0.070, 0.020), smile = 1.0, blush = 0.8, mouth = Vector3(0.690, 0.080, 0.016)}}
var f
var id := ""
var H := 14.0
var fig := {}
var skin := ShaderMaterial.new()
var ink := ShaderMaterial.new()
var face := MeshInstance3D.new()
var face_look := ShaderMaterial.new()
var mesh := MeshInstance3D.new()
var sword: MeshInstance3D
var bones: RID
var mats: Array = []          # one matrix per bone, before squash
var poses := Poses.new()
var rig: Motion.Rig
var aims := {}                # limbs drawn to where they strike
var spin := 0.0
var flip := 0.0
var last_jumps := 0
var walk := 0.0
var last := Vector2.ZERO
var last_v := Vector2.ZERO
var clock := 0
var joints := {}
var tip := Vector3.ZERO       # of the sword, or the striking limb
var hilt := Vector3.ZERO
var squash := 1.0
var squash_v := 0.0
var sway := Vector2.ZERO      # what the body keeps of a sudden stop
var sway_v := Vector2.ZERO
var strands: Array = []       # what hangs loose
var blink_at := 90
var mood := {blink = 0.0, squint = 0.0, mad = 0.0, lift = 0.0, open = 0.0, smile = 0.3, lookx = 0.0, looky = 0.0}
var eyes_on := Vector2.ZERO
var was := -1                 # the state a frame ago
var turned := 1.0             # the way the body faces, turning smoothly
var luck := RandomNumberGenerator.new()
var out_mode := ""            # "win" or "lose" once it is over
var sun := Vector3(-0.35, 0.75, 0.62)

func setup(fighter, coat := 0):
	f = fighter
	id = f.kit.id
	H = f.kit.h
	luck.seed = hash(id) + coat
	fig = Figure.of(id)
	Motion.load_all()
	poses.setup(f, fig)
	poses.body = self
	turned = f.face
	skin.shader = preload("skin.gdshader")
	ink.shader = preload("outline.gdshader")
	skin.next_pass = ink
	var c: Array = COATS[id][coat % 4]
	var r: Array = REST[id]
	var pal := PackedVector3Array()
	for h in [c[0], c[1], c[2], c[3], r[0], r[1], r[2], r[3], r[4]]:
		var k := Color(h)
		pal.append(Vector3(k.r, k.g, k.b))
	skin.set_shader_parameter("pal", pal)
	mesh.mesh = fig.mesh
	mesh.material_override = skin
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mesh.custom_aabb = AABB(Vector3(-400, -300, -60), Vector3(800, 700, 120)) if false else AABB(Vector3(-0.6, -0.2, -0.6), Vector3(1.2, 1.4, 1.2))
	add_child(mesh)
	bones = RenderingServer.skeleton_create()
	RenderingServer.skeleton_allocate_data(bones, fig.names.size())
	RenderingServer.instance_attach_skeleton(mesh.get_instance(), bones)
	face.mesh = fig.face
	face_look.shader = preload("face.gdshader")
	var q: Dictionary = FACES[id]
	for k in ["eye", "brow", "mouth", "lash", "tilt", "blush", "sharp"]:
		if q.has(k): face_look.set_shader_parameter(k, q[k])
	face_look.set_shader_parameter("iris", Color(q.iris))
	face_look.set_shader_parameter("hair", Color(q.hair))
	face.material_override = face_look
	face.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(face)
	if id == "sable": sword = make_sword(Color(c[1]))
	last_jumps = f.jumps
	last = f.pos
	rig = poses.rig_now(0, 0.0)
	for n in fig.names.size(): mats.append(Transform3D.IDENTITY)
	for q_ in fig.chains:
		var ch: Dictionary = q_
		var pts: Array = []
		for i in int(ch.n) + 1: pts.append(Vector3.ZERO)
		strands.append({first = int(ch.first), n = int(ch.n), holds = fig.index[ch.holds], at = pts, old = pts.duplicate(), name = String(fig.names[int(ch.first)]), new = true})

func _notification(what):
	if what == NOTIFICATION_PREDELETE and bones.is_valid(): RenderingServer.free_rid(bones)

func make_sword(cloth: Color) -> MeshInstance3D:
	var s := Shape.new()
	var steel := Color("dfeeff")
	s.turned([[-H * 0.070, H * 0.006], [-H * 0.066, H * 0.017], [-H * 0.050, H * 0.017], [-H * 0.044, H * 0.010]], Color("ffcb52"), Transform3D.IDENTITY, 1.0, 10)
	for i in 6: s.turned([[-H * 0.046 + i * H * 0.0165, H * 0.0105], [-H * 0.038 + i * H * 0.0165, H * 0.0130], [-H * 0.0295 + i * H * 0.0165, H * 0.0105]], cloth if i % 2 else cloth.darkened(0.3), Transform3D.IDENTITY, 1.0, 8)
	for side in [-1.0, 1.0]:
		s.box(Vector3(side * H * 0.036, H * 0.068, 0), Vector3(H * 0.072, H * 0.020, H * 0.026), Color("ffcb52"), Basis(Vector3.BACK, side * 0.30))
		s.ball(Vector3(side * H * 0.074, H * 0.080, 0), Vector3.ONE * H * 0.014, Color("ffcb52"), 8)
	s.ball(Vector3(0, H * 0.066, 0), Vector3(H * 0.018, H * 0.018, H * 0.020), Color("e8365a"), 8)
	s.turned([[H * 0.075, H * 0.032, steel.darkened(0.15)], [H * 0.16, H * 0.028, steel], [H * 0.60, H * 0.026, Color("f6fbff")], [H * 0.70, H * 0.021, Color.WHITE], [H * 0.765, H * 0.002, Color.WHITE]], steel, Transform3D.IDENTITY, 0.26, 8)
	s.box(Vector3(0, H * 0.32, 0), Vector3(H * 0.010, H * 0.44, H * 0.0165), Color("9fb8e8"))
	var m := MeshInstance3D.new()
	var look := ShaderMaterial.new()
	look.shader = preload("toon.gdshader")
	var line := ShaderMaterial.new()
	line.shader = preload("ink.gdshader")
	line.set_shader_parameter("width", H * 0.008)
	look.next_pass = line
	m.mesh = s.mesh()
	m.material_override = look
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	return m

# ---- A frame ---------------------------------------------------------------
func show_frame(shifted := Vector3.ZERO):
	clock += 1
	var frozen: bool = f.hitlag > 0
	var step: float = f.pos.x - last.x
	if absf(step) > 20.0 or f.pos.distance_to(last) > 30.0:
		for s in strands: s.new = true
	if f.ground and not frozen: walk += absf(step)
	last = f.pos
	poses.out_mode = out_mode
	var to: Motion.Rig = poses.rig_now(clock, walk)
	# Attacks follow their own frames exactly; the rest flows from one into the other.
	var rate := 0.34
	match f.state:
		F.ATTACK: rate = 1.0 if f.t > 3 else [0.45, 0.6, 0.75, 0.9][clampi(f.t, 0, 3)]
		F.HURT, F.BLOCKED, F.GRAB, F.SQUAT: rate = 0.62
		F.LAND, F.DODGE, F.THROW: rate = 0.50
		F.DASH, F.RUN, F.WALK: rate = 0.40
		F.IDLE, F.TAUNT, F.DIZZY, F.REBIRTH: rate = 0.20
	if out_mode != "": rate = 0.10
	if frozen and f.launch.is_empty(): rate = 0.0 if f.state == F.ATTACK and clock > 2 else rate
	rig.toward(to, rate)
	if f.state in [F.ROLL, F.TECH, F.TUMBLE]: rig.roll = to.roll
	aims = poses.aims()
	if f.jumps < last_jumps and f.state == F.AIR: flip = 1.0
	last_jumps = f.jumps
	flip = maxf(0.0, flip - 0.042) if f.state == F.AIR else 0.0
	spring(frozen)
	spin = poses.whirl()
	turned = move_toward(turned, f.face, 2.0 if f.state in [F.ATTACK, F.LEDGE, F.HURT] or frozen else 0.34)
	var off := shifted
	if frozen and not f.launch.is_empty(): off.x += (1.0 if clock % 2 else -1.0) * minf(1.3, 0.3 + f.hitlag * 0.09)
	if f.state == F.SPOT: off.z -= 6.0 * sin(PI * clampf(f.t / 22.0, 0, 1))
	draw_body(Vector3(f.pos.x, f.pos.y, 0) + off, frozen)
	feel(frozen)
	var flash := Color(1, 1, 1, 0)
	if f.charging or f.move.get("script", "") == "haymaker" and f.stored > 0 and f.state == F.ATTACK: flash = Color(1.0, 0.75, 0.2, 0.22 + 0.22 * sin(clock * 0.9))
	elif f.stored >= 60 and clock % 24 < 4: flash = Color(1.0, 0.8, 0.3, 0.5)
	elif f.safe > 0 and f.state != F.REBIRTH: flash = Color(1, 1, 1, 0.45 if clock % 6 < 3 else 0.10)
	elif frozen and not f.launch.is_empty(): flash = Color(1, 0.92, 0.82, 0.70 if clock % 4 < 2 else 0.0)
	elif f.state == F.HELPLESS: flash = Color(0.02, 0.02, 0.08, 0.40)
	elif f.armored(1.0): flash = Color(1.0, 0.5, 0.2, 0.35)
	skin.set_shader_parameter("flash", flash)
	face_look.set_shader_parameter("flash", flash)
	if sword: sword.material_override.set_shader_parameter("flash", flash)
	visible = f.state != F.DEAD and not (f.move.get("script", "") == "blink" and f.t >= 14 and f.t < 30)

# Squash and stretch, and the weight that keeps going when the feet stop.
func spring(frozen: bool):
	if f.state != was:
		match f.state:
			F.AIR:
				if was == F.SQUAT or f.v.y > 1.2: squash_v += 0.085
			F.LAND: squash_v -= 0.060 + clampf(-last_v.y, 0.0, 3.0) * 0.022
			F.HURT: squash_v -= 0.05
			F.DASH: squash_v += 0.02
		was = f.state
	if flip == 1.0: squash_v += 0.07
	if not frozen:
		var want := 1.0
		if f.state == F.SQUAT: want = 0.90
		elif not f.ground: want = 1.0 + clampf(absf(f.v.y) * 0.012, 0.0, 0.045)
		squash_v += (want - squash) * 0.20
		squash_v *= 0.74
		squash = clampf(squash + squash_v, 0.74, 1.24)
		var jolt: Vector2 = (last_v - f.v).limit_length(1.6)
		sway_v += Vector2(jolt.x * f.face, jolt.y) * 0.055 - sway * 0.16
		sway_v *= 0.80
		sway = (sway + sway_v).limit_length(0.30)
		last_v = f.v

func feel(frozen: bool):
	var to: Dictionary = poses.mood()
	blink_at -= 1
	if blink_at < 0: blink_at = luck.randi_range(70, 210)
	if blink_at < 5 and f.state != F.HURT: to.blink = 1.0
	for k in mood:
		if to.has(k): mood[k] = lerpf(mood[k], to[k], 0.55 if k != "lookx" and k != "looky" else 0.2)
	var q: Dictionary = FACES[id]
	face_look.set_shader_parameter("blink", mood.blink)
	face_look.set_shader_parameter("squint", mood.squint)
	face_look.set_shader_parameter("mad", mood.mad + q.get("mad", 0.0) * 0.5)
	face_look.set_shader_parameter("lift", mood.lift)
	face_look.set_shader_parameter("open", mood.open)
	face_look.set_shader_parameter("smile", mood.smile + q.get("smile", 0.0) * 0.4)
	face_look.set_shader_parameter("look", Vector2(mood.lookx * f.face, mood.looky))

# ---- From a pose to bones --------------------------------------------------
var base := Vector3.ZERO
var roll := 0.0
var centre := Vector2.ZERO
var yaw := 0.0

# Out of the plane of the pose into the world.
func to_world(p: Vector3) -> Vector3:
	var q := centre + (Vector2(p.x, p.y) - centre).rotated(roll)
	var w := Vector3(q.x, q.y, p.z)
	if yaw: w = w.rotated(Vector3.UP, yaw)
	return base + Vector3(w.x * f.face, w.y, w.z) * H

func to_way(d: Vector3) -> Vector3:
	var q := Vector2(d.x, d.y).rotated(roll)
	var w := Vector3(q.x, q.y, d.z)
	if yaw: w = w.rotated(Vector3.UP, yaw)
	return Vector3(w.x * f.face, w.y, w.z)

static func bend(a: Vector3, b: Vector3, l1: float, l2: float, pole: Vector3) -> Vector3:
	var d := b - a
	var far := clampf(d.length(), absf(l1 - l2) + 0.01, l1 + l2 - 0.0005)
	var along := (l1 * l1 - l2 * l2 + far * far) / (2.0 * far)
	var side := sqrt(maxf(0.0, l1 * l1 - along * along))
	var u := d.normalized() if d.length() > 0.001 else Vector3.DOWN
	var p := pole - u * pole.dot(u)
	return a + u * along + (p.normalized() if p.length() > 0.001 else Vector3.RIGHT) * side

func put(bone: int, at: Vector3, b: Basis): mats[bone] = Transform3D(b.scaled_local(Vector3.ONE * H), at) * Transform3D(Basis.IDENTITY, -fig.at[bone])

# A bone from one place to the next; it stretches rather than comes loose.
func span(bone: int, a: Vector3, b: Vector3, hint: Vector3, long: float, fat := 1.0):
	var d := b - a
	var far := d.length()
	var y := d / far if far > 0.001 else Vector3.UP
	var k := far / (long * H)
	var thin := H * fat / sqrt(maxf(0.5, k)) if k > 1.0 else H * fat
	mats[bone] = Transform3D(Figure.frame(y, hint).scaled_local(Vector3(thin, H * k, thin)), a) * fig.rest[bone]

# The trunk: turned about the upright, then leaned forward.
static func trunk(yaw_: float, lean: float, side: float) -> Basis:
	var ahead := Vector3(sin(yaw_), 0, cos(yaw_))
	var b := Basis(Vector3.UP.cross(ahead), Vector3.UP, ahead)
	return Basis(Vector3.BACK, -lean) * Basis(Vector3.RIGHT, side) * b

func world_basis(b: Basis) -> Basis:
	# Mirrored fighters keep their right hand: rebuild from up and ahead.
	var y := to_way(b.y)
	var z := to_way(b.z)
	return Basis(y.cross(z), y, z)

# A pose of numbers, on this body: heights were set down for shorter legs.
func up_to(y: float) -> float:
	if y < 0.05: return y
	return remap(y, 0.05, 0.72, 0.05, fig.shoulder) if y < 0.72 else fig.shoulder + (y - 0.72) * 0.86

func of_pose(p: Array) -> Motion.Rig:
	var S: Dictionary = fig.size
	var o := Motion.Rig.new()
	var lean: float = p[P.LEAN]
	var ht: float = 1.05 + p[P.HIPT] * 0.8
	var ct: float = 1.00 + p[P.TWIST] * 0.85
	var nod: float = -p[P.HEAD] * 0.8
	var tall: float = S.hip * 0.955 / 0.43
	o.hip = Vector3(p[P.HX] * 1.1, p[P.HY] * tall, 0)
	o.roll = p[P.ROLL]
	o.yaw = p[P.YAW]
	var b: Array = [trunk(ht, lean * 0.35 + p[P.TILT], p[P.SIDE] * 0.5), trunk(lerpf(ht, ct, 0.5), lean * 0.80 + p[P.BOW] * 0.4, p[P.SIDE] * 0.8), trunk(ct, lean + p[P.BOW], p[P.SIDE]),
		trunk(lerpf(ct, 0.95, 0.5), lean * 0.7 + p[P.BOW] * 0.6 - nod * 0.5, 0.0), trunk(0.66 + p[P.LOOK] * 0.9, lean * 0.35 + p[P.BOW] * 0.2 - nod, p[P.SIDE] * 0.3)]
	for i in 5: o.b[i] = (b[i] * AHEAD.inverse()).get_rotation_quaternion()
	# Down in a crouch the hands come along.
	var sunk: float = o.hip.y - S.hip * 0.955
	for i in 2:
		var z := 1.0 if i == 0 else -1.0
		var hx: float = p[P.AX if i == 0 else P.BX]
		var hy: float = p[P.AY if i == 0 else P.BY]
		var at := Vector3(hx * 1.08, up_to(hy) + sunk * 0.12, z * S.wide * 0.85 + p[P.AZ if i == 0 else P.BZ])
		o.hand[i] = at - shoulder(o, i)
		o.elbow[i] = Vector3(-0.55, -0.85, z * 0.55).lerp(Vector3(-0.1, 0.35, z * 1.0), p[P.EA if i == 0 else P.EB]).normalized()
		o.curl[i] = p[P.FA if i == 0 else P.FB]
		o.flat[i] = p[P.PA if i == 0 else P.PB]
		o.toe[i] = p[P.TA if i == 0 else P.TB]
		var fy: float = p[P.CY if i == 0 else P.DY]
		o.foot[i] = Vector3(p[P.CX if i == 0 else P.DX] * 1.18, fy * (1.18 if fy > 0.0 else 1.0) + fig.ankle + maxf(0.0, o.toe[i]) * 0.055, z * S.legw * 1.25 + p[P.CZ if i == 0 else P.DZ])
		o.knee[i] = Vector3(1.0, 0.15, z * (0.28 + absf(p[P.KNEE]))).normalized()
	return o

const AHEAD := Basis(Vector3(0, 0, -1), Vector3.UP, Vector3(1, 0, 0))     # x forward to z forward

func shoulder(o: Motion.Rig, i: int) -> Vector3:
	var S: Dictionary = fig.size
	return o.hip + o.b[0] * Vector3(0, S.belly - S.hip, 0) + o.b[1] * Vector3(0, S.chest - S.belly, 0) + o.b[2] * Vector3(0, fig.shoulder - S.chest, S.wide * (1.0 if i == 0 else -1.0))

func a_clip(name: String, t: float, far := false, us := 0.30, sx := 1.0) -> Motion.Rig: return Motion.rig(name, t, fig.size, fig.shoulder, fig.ankle, far, us, sx)

func draw_body(at: Vector3, frozen: bool):
	var S: Dictionary = fig.size
	var I: Dictionary = fig.index
	var o: Motion.Rig = rig
	base = at
	roll = o.roll - flip_turn()
	centre = Vector2(o.hip.x, o.hip.y + 0.10)
	# A turn on the spot goes round, not through.
	yaw = spin + o.yaw + (1.0 - turned * f.face) * PI * 0.5 * -1.0
	# What a sudden stop leaves behind: the trunk keeps going, more so higher up.
	var hip: Vector3 = o.hip + Vector3(0, sway.y * 0.06, 0)
	var b: Array = []
	for i in 5: b.append(Basis(Vector3.BACK, -sway.x * [0.3, 0.7, 0.9, 0.5, 0.1][i]) * Basis(o.b[i]) * AHEAD)
	var belly: Vector3 = hip + b[0] * Vector3(0, S.belly - S.hip, 0)
	var chest: Vector3 = belly + b[1] * Vector3(0, S.chest - S.belly, 0)
	var neck: Vector3 = chest + b[2] * Vector3(0, S.neck - S.chest, 0)
	var head: Vector3 = neck + b[3] * Vector3(0, S.head - S.neck, 0)
	put(I.hip, to_world(hip), world_basis(b[0])); put(I.belly, to_world(belly), world_basis(b[1])); put(I.chest, to_world(chest), world_basis(b[2]))
	put(I.neck, to_world(neck), world_basis(b[3])); put(I.head, to_world(head), world_basis(b[4]))
	joints = {}
	var hot: String = striking()
	# The near side is the right one when looking right, the left one otherwise.
	for side in 2:
		var near := side == 0
		var s := "r" if near == (f.face > 0) else "l"
		var z := 1.0 if near else -1.0
		var out := -1.0 if near == (f.face > 0) else 1.0     # which way the arm grows in the figure
		var limb := "hf" if near else "hb"
		var foot_limb := "ff" if near else "fb"
		var arm: float = S.uarm + S.farm
		var sh: Vector3 = chest + b[2] * Vector3((-1.0 if near else 1.0) * S.wide, fig.shoulder - S.chest, 0)
		var reach: Vector3 = o.hand[side]
		sh += reach.limit_length(1.0) * 0.05 * clampf(reach.length() / arm, 0.0, 1.3) + Vector3(0, 0.02 * clampf(reach.y / arm, 0.0, 1.0), 0)
		var hand: Vector3 = sh + reach
		var pole: Vector3 = o.elbow[side]
		var pull: Dictionary = aims.get(limb, aims.get("both", {}))
		if not pull.is_empty():              # to where the blow lands
			var to: Vector2 = pull.at[mini(side, pull.at.size() - 1)] if hot != "both" or pull.at.size() > 1 else pull.at[0]
			var goal := Vector3(to.x, to.y, lerpf(hand.z, 0.02 * z, 0.7))
			goal -= (goal - sh).normalized() * S.hand * 1.1
			hand = sh + Motion.around(hand - sh, goal - sh, pull.k)
		if f.ground: hand.y = maxf(hand.y, S.hand + 0.02)
		hand = sh + (hand - sh).limit_length(arm * 1.24)
		var held: float = o.held[side] if pull.is_empty() else o.held[side] * (1.0 - pull.k * 0.6)
		var q_h: Quaternion = o.palm[side]
		var blade := Vector3.ZERO
		if sword and near:
			blade = poses.blade.lerp(q_h * Vector3(0.0, 0.0, 1.0) * -1.0 if false else (q_h * Vector3(1, 0, 0)), held)
			var cut: Dictionary = aims.get("sword", {})
			if not cut.is_empty():
				var way := Vector3(cut.at[0].x, cut.at[0].y, 0) - sh
				way = Motion.around((hand - sh).normalized(), way.normalized(), cut.k)
				blade = Motion.around(blade.normalized(), (way.normalized() + Vector3(0, 0, 0.10)).normalized(), cut.k)
				hand = sh + Motion.around(hand - sh, way * arm * 0.97, cut.k)
			blade = blade.normalized()
		var el := bend(sh, hand, S.uarm, S.farm, pole)
		var w_sh := to_world(sh)
		var w_el := to_world(el)
		var w_ha := to_world(hand)
		var w_pole := to_way(pole)
		span(I["uarm" + s], w_sh, w_el, -w_pole, S.uarm)
		# The thumb: up along the arm, along the blade, or as it was captured.
		var fore := (w_ha - w_el).normalized()
		var ahead := to_way(Vector3(1, 0, 0))
		var thumb := Vector3.UP * (1.1 - absf(fore.y)) - ahead * fore.y * 0.9 + to_way(Vector3(0, 0, -z)) * 0.25
		var palm: float = o.flat[side]
		if palm: thumb = thumb.lerp(to_way(Vector3(0.0, 0.25, -z)), absf(palm))
		var h_y := fore
		if held > 0.01:
			h_y = fore.lerp(to_way(q_h * Vector3(0, 0, z)), held * 0.85)
			h_y = h_y.normalized() if h_y.length() > 0.2 else fore
			thumb = thumb.lerp(to_way(q_h * Vector3(1, 0, 0)), held)
		if blade != Vector3.ZERO:
			thumb = to_way(blade)
			h_y = (fore - thumb * fore.dot(thumb))
			h_y = h_y.normalized() if h_y.length() > 0.3 else (to_way(Vector3(0.3, -1, 0)) - thumb * to_way(Vector3(0.3, -1, 0)).dot(thumb)).normalized()
		var b_hand := Figure.frame(h_y, thumb)
		var twist_hint := (-w_pole).lerp(b_hand.z, 0.5)
		span(I["farm" + s], w_el, w_ha, twist_hint, S.farm)
		var big := 1.0
		if hot in [limb, "both"]: big = 1.22 if id != "brick" else 1.14
		if near and poses.handless(): big = 0.02
		var i_h: int = I["hand" + s]
		mats[i_h] = Transform3D(b_hand.scaled_local(Vector3.ONE * H * big), w_ha) * fig.rest[i_h]
		var curl: float = o.curl[side]
		if hot == limb and not "palm" in poses.act_opts: curl = 1.0
		if blade != Vector3.ZERO: curl = 1.0
		var a1: float = curl * 1.45 * out * -1.0
		var i_f: int = I["fing" + s]
		var i_t: int = I["tips" + s]
		var b_f := b_hand * Basis(Vector3.BACK, a1)
		var j_f: Vector3 = mats[i_h] * fig.at[i_f]
		mats[i_f] = Transform3D(b_f.scaled_local(Vector3.ONE * H * big), j_f) * fig.rest[i_f]
		var b_t := b_f * Basis(Vector3.BACK, a1 * 1.12)
		var j_t: Vector3 = mats[i_f] * fig.at[i_t]
		mats[i_t] = Transform3D(b_t.scaled_local(Vector3.ONE * H * big), j_t) * fig.rest[i_t]
		var fist: Vector3 = w_ha + b_hand.y * H * S.hand * 1.2
		joints[limb] = fist
		if near: joints.both = fist
		if blade != Vector3.ZERO: hold_sword(w_ha + b_hand.y * H * 0.040 + b_hand.x * -out * -0.010 * H, thumb, b_hand.y)
		# Legs.
		var root: Vector3 = hip + b[0] * Vector3((-1.0 if near else 1.0) * S.legw, -0.02, 0)
		var toe: float = o.toe[side]          # up on the toes
		var foot: Vector3 = o.foot[side]
		var leg: float = S.thigh + S.shin
		var kick: Dictionary = aims.get(foot_limb, {})
		if not kick.is_empty(): foot = root + Motion.around(foot - root, Vector3(kick.at[0].x, kick.at[0].y, lerpf(foot.z, 0.0, 0.7)) - root, kick.k)
		foot = root + (foot - root).limit_length(leg * (1.20 if not kick.is_empty() else 1.03))
		var knee_way: Vector3 = o.knee[side]
		var knee := bend(root, foot, S.thigh, S.shin, knee_way)
		var w_r := to_world(root)
		var w_k := to_world(knee)
		var w_f := to_world(foot)
		var w_kw := to_way(knee_way)
		span(I["thigh" + s], w_r, w_k, w_kw, S.thigh)
		span(I["shin" + s], w_k, w_f, w_kw, S.shin)
		# Flat on the floor, or hanging from the shin; or as captured.
		var shin := (w_k - w_f).normalized()
		var flat := 1.0 - smoothstep(0.03, 0.12, foot.y - fig.ankle - maxf(0.0, toe) * 0.055) if f.ground and roll == 0.0 else 0.0
		var ahead_f := to_way(Vector3(0.90, 0.0, 0.42 if near else 0.10)).normalized()
		var up := Vector3.UP.lerp(shin, 1.0 - flat).normalized()
		var go := (ahead_f - up * ahead_f.dot(up)).normalized()
		var pitch := toe * 0.9 if flat > 0.5 else 0.55 + toe * 0.5
		if hot == foot_limb: pitch = 0.25
		var side_ax := up.cross(go).normalized()
		var r_f := Basis(side_ax, pitch) * Basis(side_ax, up, go)
		var k_f: float = o.set_[side] * (1.0 - 0.5 * float(kick.get("k", 0.0)))
		if k_f > 0.01:
			var q_f: Quaternion = o.sole[side]
			var y_f := to_way(q_f * Vector3.UP)
			var z_f := to_way(q_f * Vector3.RIGHT)
			r_f = Basis(Motion.turn(r_f.get_rotation_quaternion(), Basis(y_f.cross(z_f), y_f, z_f).orthonormalized().get_rotation_quaternion(), k_f))
		var big_f := 1.18 if hot == foot_limb else 1.0
		var m_f := Transform3D(r_f.scaled_local(Vector3.ONE * H * big_f), w_f) * Transform3D(Basis.IDENTITY, -fig.at[I["foot" + s]])
		mats[I["foot" + s]] = m_f
		var toe_at: Vector3 = fig.at[I["toe" + s]]
		# The ball of the foot stays down while the heel comes up.
		var bent: float = maxf(0.0, toe) * 0.75 * flat * (1.0 - k_f)
		if k_f > 0.01 and f.ground and foot.y < fig.ankle + 0.09: bent = maxf(bent, clampf(-asin(clampf(r_f.z.y, -1.0, 1.0)), 0.0, 0.9) * k_f)
		var bend_toe := Basis(Vector3.RIGHT, -bent)
		mats[I["toe" + s]] = m_f * Transform3D(bend_toe, toe_at - bend_toe * toe_at)
		joints[foot_limb] = w_f + r_f.z * H * 0.05
	joints.head = to_world(head)
	joints.body = to_world(hip + Vector3(0, 0.08, 0))
	joints.hip = joints.body
	joints.neck = to_world(neck)
	if sword: joints.sword = tip
	hang(frozen)
	push()

func flip_turn() -> float: return smoothstep(0.0, 1.0, flip) * TAU if flip > 0.0 else 0.0

func hold_sword(at: Vector3, way: Vector3, knuckles: Vector3):
	var side := way.cross(Vector3.BACK)          # the flat of it towards us
	side = side.normalized() if side.length() > 0.2 else knuckles
	sword.transform = Transform3D(Basis(side, way, side.cross(way)), at)
	hilt = at + way * H * 0.1
	tip = at + way * H * 0.76

# Scarf, coat, hair and the ring: pulled along, slowed by air, kept near home.
func hang(frozen: bool):
	for s in strands:
		var m: Transform3D = mats[s.holds]
		if s.name.begins_with("halo"):
			ring_round(s, m)
			continue
		var n: int = s.n
		var home: Array = []
		for i in n: home.append(m * fig.at[s.first + i])
		home.append(m * (fig.at[s.first + n - 1] + (fig.at[s.first + n - 1] - fig.at[s.first + n - 2])))
		if s.new:
			s.at = home.duplicate()
			s.old = home.duplicate()
			s.new = false
		s.at[0] = home[0]
		if not frozen:
			var coat: bool = s.name.begins_with("tail") or s.name.begins_with("cape")
			var stiff := 0.10 if coat else 0.03 if s.name.begins_with("scarf") else 0.05
			var weight := 0.030 if coat else 0.010 if s.name.begins_with("scarf") else 0.034
			if s.name.begins_with("aerial"): stiff = 0.30; weight = 0.0
			for i in range(1, n + 1):
				var p: Vector3 = s.at[i]
				var v: Vector3 = (p - s.old[i]) * 0.86
				s.old[i] = p
				var flutter := sin(clock * 0.23 + i * 0.9 + hash(s.name) % 7) * 0.012 * i
				p += v.limit_length(4.0) + Vector3(-f.face * 0.006 * i, -weight * H * 0.13 * i + flutter, flutter * 0.6)
				p = p.lerp(home[i], stiff * (1.4 - float(i) / n))
				if coat:                 # over the legs, not through them
					for leg in ['r', 'l']:
						var a: Vector3 = mats[fig.index['thigh' + leg]] * fig.at[fig.index['thigh' + leg]]
						var b: Vector3 = mats[fig.index['shin' + leg]] * fig.at[fig.index['shin' + leg]]
						var near := Geometry3D.get_closest_point_to_segment(p, a, b)
						var gap := p - near
						if gap.length() < H * 0.068: p = near + (gap.normalized() if gap.length() > 0.01 else Vector3.BACK) * H * 0.068
				s.at[i] = p
		for i in range(1, n + 1):
			var long: float = (fig.at[s.first + 1] - fig.at[s.first]).length() * H if i == 1 else home[i - 1].distance_to(home[i])
			var d: Vector3 = s.at[i] - s.at[i - 1]
			if d.length() > 0.001: s.at[i] = s.at[i - 1] + d.normalized() * long
			if f.ground and s.at[i].y < f.pos.y + 0.3: s.at[i].y = f.pos.y + 0.3
		var hint := m.basis.z.normalized() if s.name.begins_with("tail") or s.name.begins_with("pony") else Vector3.UP
		var rest_hint := Vector3.BACK
		for i in n:
			var b: int = s.first + i
			var y: Vector3 = (s.at[i + 1] - s.at[i]).normalized()
			mats[b] = Transform3D(Figure.frame(y, m.basis.z.normalized() if absf(y.dot(m.basis.z.normalized())) < 0.95 and not s.name.begins_with("rudder") else m.basis.y.normalized()).scaled_local(Vector3.ONE * H), s.at[i]) * fig.rest[b]
			if s.name.begins_with("scarf"):
				# Ribbons lie flat: their rest runs backwards, up is up.
				var rb := frame_flat(y)
				mats[b] = Transform3D(rb.scaled_local(Vector3.ONE * H), s.at[i]) * Transform3D(frame_flat(Vector3(0, 0, -1)), fig.at[b]).affine_inverse()

static func frame_flat(y: Vector3) -> Basis: return Figure.frame(y, Vector3.UP if absf(y.y) < 0.95 else Vector3.RIGHT)

var ring_lean := Vector2.ZERO
func ring_round(s: Dictionary, m: Transform3D):
	var b: int = s.first
	var want := Vector2(clampf(f.v.x * 0.16, -0.5, 0.5), clampf(f.v.y * 0.05, -0.2, 0.2))
	ring_lean = ring_lean.lerp(want, 0.12)
	var at: Vector3 = m * fig.at[b] + Vector3(0, sin(clock * 0.07) * 0.12 - ring_lean.y * 3.0, 0)
	var up := m.basis.y.normalized().lerp(Vector3.UP, 0.55).rotated(Vector3.BACK, -ring_lean.x).normalized()
	var turn := Basis(up, clock * 0.05)
	mats[b] = Transform3D((turn * Figure.frame(up, Vector3.BACK)).scaled_local(Vector3.ONE * H), at) * Transform3D(Basis.IDENTITY, -fig.at[b])

func push():
	# Squash about the feet, or about the middle in the air.
	var pivot := Vector3(f.pos.x, f.pos.y + (0.0 if f.ground else H * 0.5), 0) + (base - Vector3(f.pos.x, f.pos.y, 0))
	var wide := 1.0 / sqrt(squash)
	var sq := Transform3D(Basis.from_scale(Vector3(wide, squash, wide)), pivot - Vector3(pivot.x * wide, pivot.y * squash, pivot.z * wide))
	# The mesh stands at the fighter, so that what is off the screen is not drawn.
	var home := Transform3D(Basis.from_scale(Vector3.ONE * H), base)
	mesh.transform = home
	var back := home.affine_inverse() * sq
	for i in mats.size(): RenderingServer.skeleton_bone_set_transform(bones, i, back * mats[i])
	face.transform = sq * mats[fig.index.head]
	if sword: sword.transform = sq * sword.transform

func striking() -> String: return poses.striking()
