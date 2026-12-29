extends Node3D
# Somebody in Vigil: a skeleton, what they wear, and what is in their hands.
const Rig := preload("res://rig.gd")
const Body := preload("res://motion/body.gd")
const Tread := preload("res://tread.gd")
const Clips := preload("res://motion/moves.gd")
const SHADE := preload("res://figure.gdshader")
const ARMING := preload("res://arming.gdshader")
const Kit := preload("res://kit.gd")
# Where the left hand goes on what is held with both.
const BOTH := {great = -0.13, bell = -0.24, ember = -0.16}
const GRIP := Transform3D(Basis(Vector3(0, 1, 0), Vector3(0, 0, 1), Vector3(1, 0, 0)), Vector3(0.0, 0.085, 0.02))
static var grain: ImageTexture
var bones: Skeleton3D
var skin: MeshInstance3D
var mat: ShaderMaterial
var hands := {}                 # "r", "l" -> [Node3D, MeshInstance3D]
var body := Body.new()          # motion/: the skeleton moves as the library's player says
var actor: RefCounted = body.actor
var tread := Tread.new()        # and its feet go where the game takes it
var big := 1.0
var floor_ := Callable()        # x, z, y -> the ground there
var clip: String:
	get: return actor.clip
var time: float:
	get: return actor.time
	set(v):
		actor.time = v
		actor.ended = false
var rate: float:
	get: return actor.rate
	set(v): actor.rate = v
var over_time: float:
	get: return actor.top_time
	set(v): actor.top_time = v
var look := Vector2.ZERO        # where the head wants to look: to the left, up
var bend := Vector3.ZERO        # what a blow did to the trunk: back, sideways, round
var bend_v := Vector3.ZERO
var sway := Vector2.ZERO        # the trunk leans into a start, a turn, a stop: ahead, to the left
var sway_goal := Vector2.ZERO
var aim := 0.0                  # the right hand's weapon points straight ahead
var both := 0.0                 # how firmly the left hand holds on as well
var both_goal := 1.0
var stuck_ := false             # somebody is in the way
var low := 0.0                  # nearer to the ground than the movement says
var dip := 0.0                  # the hips go down before and after a hop
var trod := false               # a foot came down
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
	big = size
	bones = Skeleton3D.new()
	body.add_child(bones)
	body.scale = Vector3.ONE * size
	add_child(body)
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
	body.setup(bones)
	actor.play("idle")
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
# From this moment of a movement, joined to whatever it was doing. No fade: at once.
func play(c: String, at := 0.0, fade := 0.12, speed := 1.0) -> void:
	actor.play(c, {from = at, rate = speed, again = true, join = 0.0001 if fade <= 0.0 else fade * 1.7})
# The same movement at another moment: joined if that is a jump.
func seek(at: float, speed: float, dt: float) -> void:
	if absf(at - speed * dt - actor.time) > 0.07: play(actor.clip, at - speed * dt, 0.08, speed)
	else: time = at - speed * dt
	rate = speed
func layer(c: String, on: bool, still := -1.0) -> void:
	actor.over(c if on else "", {from = maxf(still, 0.0), rate = 0.0 if still >= 0.0 else 1.0})
# Pushes the trunk: from where (seen from the body), how hard.
func jolt(way: Vector3, much: float) -> void:
	bend_v += Vector3(way.z, way.x, -way.x * 0.6) * much
# Where the feet stand in a movement, in the world, if the body stands as it does now.
func ideal(c: String, t: float) -> Array[Vector3]:
	var n := int(Clips.info(c).n) - 1
	var i := int(roundf(t * 30.0))
	var f := Clips.feet(c, posmod(i, maxi(1, n)) if Clips.info(c).loop else clampi(i, 0, n), false)
	var p := global_transform * Transform3D(Basis(Body.ROUND).scaled(Vector3.ONE * big), Vector3.ZERO)
	return [p * ((f[0] as Vector3) * actor.leg / 0.9), p * ((f[1] as Vector3) * actor.leg / 0.9)]
func on_ground(p: Vector3, up: float) -> Vector3:
	var y := global_position.y
	if floor_.is_valid():
		var g: float = floor_.call(p.x, p.z, y)
		if g > y - 0.6 and g < y + 0.6: y = g
	return Vector3(p.x, y + (0.077 + actor.raise) * actor.leg / 0.9 * big + up, p.z)
func step(dt: float) -> void:
	if dt <= 0.0: return
	slung = move_toward(slung, 1.0 if drinking else 0.0, dt * 6.0)
	bend_v += (-bend * 210.0 - bend_v * 17.0) * dt
	bend = (bend + bend_v * dt).clamp(Vector3(-0.55, -0.45, -0.6), Vector3(0.6, 0.45, 0.6))
	sway = sway.lerp(sway_goal, 1.0 - exp(-9.0 * dt))
	actor.lean = Vector2(bend.x + sway.x, bend.y + sway.y)
	actor.twist = bend.z
	actor.look = actor.look.lerp(look, minf(1.0, dt * 8.0))
	body.position.y = dip + low
	actor.place = body.global_transform * Transform3D(Basis(Body.ROUND), Vector3.ZERO)
	actor.step(dt)
	two_hands(dt)
	body.show_pose()
	place()
# The left hand on the hilt too, as far as the arm reaches.
func two_hands(dt: float) -> void:
	if not hands.has("r") or not BOTH.has(hands.r[3]): return
	both = move_toward(both, both_goal, dt * 7.0)
	if both <= 0.0: return
	var way: Vector3 = actor.turn[13] * Vector3(-sin(actor.tilt), 0, cos(actor.tilt))
	var hilt: Vector3 = actor.at[13] + actor.turn[13] * Vector3(-0.085, -0.022, 0.0) + way * float(BOTH[hands.r[3]])
	var t: Quaternion = (Quaternion((actor.turn[9] * Vector3.BACK).normalized(), way.normalized()) * actor.turn[9]).normalized()
	var goal: Vector3 = hilt - t * Vector3(0.085, -0.022, 0.0)
	var far: float = (goal - actor.at[7]).length()
	var w := both * smoothstep(0.66, 0.54, far)
	if w <= 0.0: return
	actor.reach = {l = [actor.place * goal, w]}
	var r: Array = actor.reach.l
	actor.reach = {}
	actor._hand("l", r)
	actor.q[9] = (actor.turn[8].inverse() * actor.turn[9].slerp(t, w)).normalized()
	actor.turn[9] = (actor.turn[8] * actor.q[9]).normalized()
# The flask, and the shield on the back while the hand is busy with it.
var slung := 0.0
var drinking := false
var flask: Node3D
func bottle() -> void:
	flask = Node3D.new()
	bones.add_child(flask)
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.55, 0.26, 0.06)
	glass.emission_enabled = true
	glass.emission = Color(1.0, 0.55, 0.16)
	glass.emission_energy_multiplier = 1.6
	glass.roughness = 0.15
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color(0.10, 0.08, 0.06)
	for q: Array in [[0.034, 0.044, 0.10, 0.0, glass], [0.012, 0.032, 0.035, 0.067, glass], [0.015, 0.015, 0.03, 0.098, dark]]:
		var m := MeshInstance3D.new()
		var c := CylinderMesh.new()
		c.top_radius = q[0]
		c.bottom_radius = q[1]
		c.height = q[2]
		c.radial_segments = 10
		c.rings = 1
		m.mesh = c
		m.position.y = q[3]
		m.material_override = q[4]
		flask.add_child(m)
func place() -> void:
	if drinking and not flask: bottle()
	if flask:
		flask.visible = drinking and slung > 0.5
		if flask.visible: flask.transform = bones.get_bone_global_pose(9) * Transform3D(Basis(Vector3(0, 0, 1), Vector3(0, 1, 0), Vector3(-1, 0, 0)) * FLASK, Vector3(0.0, 0.09, 0.03))
	for side: String in hands:
		var i := 13 if side == "r" else 9
		var h: Node3D = hands[side][0]
		var thing: String = hands[side][3]
		if side == "l" and thing in ["shield", "plank"]:
			h.transform = bones.get_bone_global_pose(8) * SHIELD
			if slung > 0.0: h.transform = h.transform.interpolate_with(bones.get_bone_global_pose(3) * BACK, smoothstep(0.0, 1.0, slung))
		elif side == "l": h.transform = bones.get_bone_global_pose(i) * Transform3D(Basis(Vector3(0, 1, 0), Vector3(0, 0, -1), Vector3(-1, 0, 0)), Vector3(0, 0.085, 0.0)) if thing != "lamp" else Transform3D(Basis(), bones.get_bone_global_pose(i) * Vector3(0, 0.10, 0) - Vector3(0, 0.17, 0))
		else:
			h.transform = bones.get_bone_global_pose(i) * GRIP
			if actor.tilt > 0.001: h.transform = Transform3D(Basis(h.transform.basis.x.cross(h.transform.basis.y).normalized(), -actor.tilt) * h.transform.basis, h.transform.origin)
			if aim > 0.0:
				var t := h.transform.basis.orthonormalized().get_rotation_quaternion().slerp(Quaternion(Vector3.RIGHT, -PI * 0.5 + 0.06), smoothstep(0.0, 1.0, aim))
				h.transform = Transform3D(Basis(t), h.transform.origin)
static var FLASK := Basis(Vector3.RIGHT, -PI * 0.5)
static var BACK := Transform3D(Basis(Vector3.UP, PI), Vector3(0.0, 0.0, -0.20))
static var SHIELD := Transform3D(Basis(Vector3(-0.168, -0.967, -0.190), Vector3(-0.007, -0.191, 0.982), Vector3(-0.986, 0.166, 0.025)).orthonormalized(), Vector3(-0.075, 0.17, 0.0))
# Where something in the hand is, in the world: from the hilt to the point.
func blade(side := "r", low := 0.15, high := 1.0) -> Array[Vector3]:
	var g: Transform3D = bones.global_transform * (hands[side][0] as Node3D).transform
	return [g * Vector3(0, low, 0), g * Vector3(0, high, 0)]
func spot(name: String) -> Vector3: return bones.global_transform * bones.get_bone_global_pose(Rig.bone(name)).origin
func shine(name: String, v: Variant) -> void:
	mat.set_shader_parameter(name, v)
	for s: String in hands: (hands[s][2] as ShaderMaterial).set_shader_parameter(name, v)
