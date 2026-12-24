extends Node3D
# Somebody in Vigil: a skeleton, what they wear, and what is in their hands.
const Rig := preload("res://rig.gd")
const SHADE := preload("res://figure.gdshader")
const ARMING := preload("res://arming.gdshader")
const Kit := preload("res://kit.gd")
const UPPER := [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13]
const GRIP := Transform3D(Basis(Vector3(0, 1, 0), Vector3(0, 0, 1), Vector3(1, 0, 0)), Vector3(0.0, 0.085, 0.02))
static var grain: ImageTexture
var bones: Skeleton3D
var skin: MeshInstance3D
var mat: ShaderMaterial
var hands := {}                 # "r", "l" -> [Node3D, MeshInstance3D]
var q: Array[Quaternion] = []   # the pose now
var hips := Vector3.ZERO
var from: Array[Quaternion] = []
var from_hips := Vector3.ZERO
var ease_t := 1.0
var ease_len := 0.12
var clip := "Idle_Loop"
var time := 0.0
var rate := 1.0
var over := ""                  # a second clip, on the upper body only
var over_time := 0.0
var over_by := 0.0
var over_goal := 0.0
var lean := Vector2.ZERO        # forward, sideways
var twist := 0.0                # of the trunk
var look := 0.0                 # of the head
var sink := 0.0                 # hips lower
var aim := 0.0                  # the right hand's weapon points straight ahead
var world: Array[Transform3D] = []
var spare: Array[Quaternion] = []
static func noise() -> ImageTexture:
	if grain: return grain
	var im := Image.create_empty(256, 256, false, Image.FORMAT_RGB8)
	var n := [FastNoiseLite.new(), FastNoiseLite.new(), FastNoiseLite.new()]
	for i in 3:
		n[i].seed = i * 7 + 3
		n[i].frequency = [0.022, 0.035, 0.06][i]
		n[i].fractal_octaves = 4
	var p := []
	for i in 3: p.append(n[i].get_seamless_image(256, 256))
	for y in 256: for x in 256: im.set_pixel(x, y, Color(p[0].get_pixel(x, y).r, p[1].get_pixel(x, y).r, p[2].get_pixel(x, y).r))
	im.generate_mipmaps()
	grain = ImageTexture.create_from_image(im)
	return grain
static func paint(thing := "") -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = SHADE
	if thing == "sword":
		m.shader = ARMING
		for q: Array in [["colour", "arming"], ["relief", "arming_n"], ["made_of", "arming_m"]]: m.set_shader_parameter(q[0], Kit.picture(q[1]))
	m.set_shader_parameter("grain", noise())
	return m
func setup(who: String, size := 1.0) -> void:
	Rig.load_all()
	for i in 22:
		q.append(Quaternion())
		from.append(Quaternion())
		spare.append(Quaternion())
		world.append(Transform3D())
	bones = Skeleton3D.new()
	add_child(bones)
	for i in 22: bones.add_bone(Rig.bones[i])
	var sk := Skin.new()
	for i in 22:
		if Rig.parent[i] >= 0: bones.set_bone_parent(i, Rig.parent[i])
		var r := Rig.rest[i] if Rig.parent[i] < 0 else Rig.rest[Rig.parent[i]].affine_inverse() * Rig.rest[i]
		bones.set_bone_rest(i, r)
		bones.set_bone_pose_position(i, r.origin)
		sk.add_bind(i, Rig.rest[i].affine_inverse())
	skin = MeshInstance3D.new()
	mat = paint()
	skin.mesh = Rig.made(who, false)
	skin.material_override = mat
	skin.skin = sk
	bones.add_child(skin)
	skin.skeleton = NodePath("..")
	skin.extra_cull_margin = 1.0
	bones.scale = Vector3.ONE * size
	hips = Rig.sample(clip, 0.0, q)
	apply()
func hold(side: String, thing: String) -> void:
	if hands.has(side):
		hands[side][0].queue_free()
		hands.erase(side)
	if thing == "": return
	var h := Node3D.new()
	bones.add_child(h)
	var m := MeshInstance3D.new()
	m.mesh = Rig.made(thing, true)
	var p := paint(thing)
	m.material_override = p
	h.add_child(m)
	hands[side] = [h, m, p, thing]
	place()
func play(c: String, at := 0.0, fade := 0.12, speed := 1.0) -> void:
	for i in 22: from[i] = q[i]
	from_hips = hips
	ease_t = 0.0 if fade > 0.0 else 1.0
	ease_len = maxf(fade, 0.001)
	clip = c
	time = at
	rate = speed
func layer(c: String, on: bool) -> void:
	if on and c != over:
		over = c
		over_time = 0.0
	over_goal = 1.0 if on else 0.0
func step(dt: float) -> void:
	time += dt * rate
	over_time += dt
	ease_t = minf(1.0, ease_t + dt / ease_len)
	over_by = move_toward(over_by, over_goal, dt * 9.0)
	hips = Rig.sample(clip, time, q)
	if over_by > 0.0 and over != "":
		Rig.sample(over, over_time, spare)
		var g := smoothstep(0.0, 1.0, over_by)
		for i: int in UPPER: q[i] = q[i].slerp(spare[i], g * (0.5 if i <= 2 else 1.0))
	if ease_t < 1.0:
		var g := smoothstep(0.0, 1.0, ease_t)
		for i in 22: q[i] = from[i].slerp(q[i], g)
		hips = from_hips.lerp(hips, g)
	apply()
func apply() -> void:
	bones.set_bone_pose_position(0, hips - Vector3(0, sink, 0))
	for i in 22: bones.set_bone_pose_rotation(i, q[i])
	if twist != 0.0 or lean != Vector2.ZERO:
		var t := Quaternion(Vector3.UP, twist / 3.0) * Quaternion(Vector3.RIGHT, -lean.x / 3.0) * Quaternion(Vector3.BACK, -lean.y / 3.0)
		var w := Quaternion()
		for i in 4:
			var before := w
			w = w * q[i]
			if i > 0: bones.set_bone_pose_rotation(i, (before.inverse() * t * before * q[i]).normalized())
	if look != 0.0: bones.set_bone_pose_rotation(5, (q[5] * Quaternion(Vector3.UP, look)).normalized())
	place()
func place() -> void:
	for side: String in hands:
		var i := 13 if side == "r" else 9
		var h: Node3D = hands[side][0]
		var thing: String = hands[side][3]
		if side == "l" and thing in ["shield", "plank"]:
			h.transform = bones.get_bone_global_pose(8) * SHIELD
		elif side == "l": h.transform = bones.get_bone_global_pose(i) * Transform3D(Basis(Vector3(0, 1, 0), Vector3(0, 0, -1), Vector3(-1, 0, 0)), Vector3(0, 0.085, 0.0)) if thing != "lamp" else Transform3D(Basis(), bones.get_bone_global_pose(i) * Vector3(0, 0.10, 0) - Vector3(0, 0.17, 0))
		else:
			h.transform = bones.get_bone_global_pose(i) * GRIP
			if aim > 0.0:
				var t := h.transform.basis.orthonormalized().get_rotation_quaternion().slerp(Quaternion(Vector3.RIGHT, -PI * 0.5 + 0.06), smoothstep(0.0, 1.0, aim))
				h.transform = Transform3D(Basis(t), h.transform.origin)
static var SHIELD := Transform3D(Basis(Vector3(-0.168, -0.967, -0.190), Vector3(-0.007, -0.191, 0.982), Vector3(-0.986, 0.166, 0.025)).orthonormalized(), Vector3(-0.075, 0.17, 0.0))
# Where something in the hand is, in the world: from the hilt to the point.
func blade(side := "r", low := 0.15, high := 1.0) -> Array[Vector3]:
	var g: Transform3D = bones.global_transform * (hands[side][0] as Node3D).transform
	return [g * Vector3(0, low, 0), g * Vector3(0, high, 0)]
func spot(name: String) -> Vector3: return bones.global_transform * bones.get_bone_global_pose(Rig.bone(name)).origin
func shine(name: String, v: Variant) -> void:
	mat.set_shader_parameter(name, v)
	for s: String in hands: (hands[s][2] as ShaderMaterial).set_shader_parameter(name, v)
