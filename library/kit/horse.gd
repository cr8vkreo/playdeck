extends Node3D
# A riding horse that walks, trots and gallops by itself: set `speed`, call
# step(delta). It looks along its own -z and does not move the node; `went` is
# how far it went. Riders: put a body where `seat()` says and play horse_…
#   var h := Horse.new(); add_child(h); h.setup("res://horse.txt", "bay")
# Every hoof stands while it carries weight: the gait gives each its beat, a
# leg is solved down to it, and back and neck follow from that.
const N := 20
const LEGS := [["thigh_l", "shank_l", "hock_l", "heel_l"], ["arm_l", "cannon_l", "hoof_l"], ["thigh_r", "shank_r", "hock_r", "heel_r"], ["arm_r", "cannon_r", "hoof_r"]]
# beat of each leg (left hind, left fore, right hind, right fore), share of the
# time on the ground, seconds for a round, how high the hoof goes, how the body goes up, pitches
const GAITS := [
	{at = 0.0, beat = [0.0, 0.25, 0.5, 0.75], down = 0.64, sec = 1.07, high = 0.10, up = 0.010, twice = 2.0, pitch = 0.010, nod = 0.075, neck = 0.0},
	{at = 1.7, beat = [0.0, 0.25, 0.5, 0.75], down = 0.60, sec = 1.07, high = 0.12, up = 0.012, twice = 2.0, pitch = 0.012, nod = 0.085, neck = 0.02},
	{at = 3.7, beat = [0.0, 0.5, 0.5, 0.0], down = 0.40, sec = 0.73, high = 0.17, up = 0.032, twice = 2.0, pitch = 0.008, nod = 0.020, neck = -0.12},
	{at = 6.5, beat = [0.0, 0.42, 0.18, 0.62], down = 0.32, sec = 0.60, high = 0.21, up = 0.050, twice = 1.0, pitch = 0.070, nod = 0.110, neck = 0.10},
	{at = 12.0, beat = [0.0, 0.40, 0.12, 0.54], down = 0.20, sec = 0.47, high = 0.26, up = 0.055, twice = 1.0, pitch = 0.075, nod = 0.120, neck = 0.30}]
var speed := 0.0                 # metres a second, ahead
var bend := 0.0                  # radians a second it turns; neck and body lean into it
var went := Vector3.ZERO         # of the last step, in the world
var load_ := Vector2.ZERO        # somebody hanging on it: to its left (x), on its back (y); 0 to 1
var look := Vector2.ZERO         # where the head turns: to its left, up
var ground := Callable()         # height of the floor under a place in the world
var bones: Skeleton3D
var skin: MeshInstance3D
var struck: Array = []           # hooves that came down in this step: 0 to 3
var beat := 0.0                  # where in its round it is, 0 to 1
var at: Array[Transform3D] = []
var _i := {}
var _rest: Array[Vector3] = []
var _up := PackedInt32Array()
var _time := 0.0
var _fast := 0.0
var _lean := 0.0
var _load := Vector2.ZERO
var _down := [true, true, true, true]
var _look := Vector2.ZERO
static var store := {}
func setup(file: String, coat := "bay", paint: Material = null) -> void:
	if not store.has(file):
		var f := FileAccess.open(file, FileAccess.READ)
		store[file] = [JSON.parse_string(f.get_line()), f.get_line()]
	var h: Dictionary = store[file][0]
	bones = Skeleton3D.new()
	add_child(bones)
	var sk := Skin.new()
	for i in h.bones.size():
		var p := Vector3(h.at[i][0], h.at[i][1], h.at[i][2])
		var u := int(h.up[i])
		bones.add_bone(h.bones[i])
		_i[h.bones[i]] = i
		_rest.append(p)
		_up.append(u)
		at.append(Transform3D(Basis(), p))
		if u >= 0: bones.set_bone_parent(i, u)
		bones.set_bone_rest(i, Transform3D(Basis(), p - (_rest[u] if u >= 0 else Vector3.ZERO)))
		sk.add_bind(i, Transform3D(Basis(), -p))
	bones.reset_bone_poses()
	var n := int(h.n)
	var m := int(h.m)
	var d := Marshalls.base64_to_raw(store[file][1]).decompress(int(h.size), FileAccess.COMPRESSION_DEFLATE)
	var c := Marshalls.base64_to_raw(h.coats[coat]).decompress(n * 3, FileAccess.COMPRESSION_DEFLATE)
	var v := d.slice(0, n * 12).to_float32_array()
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tri := d.slice(n * 12, n * 12 + m * 12).to_int32_array()
	var b := d.slice(n * 12 + m * 12, n * 28 + m * 12).to_int32_array()
	var w := d.slice(n * 28 + m * 12, n * 44 + m * 12).to_float32_array()
	for i in n:
		tool.set_color(Color8(c[i * 3], c[i * 3 + 1], c[i * 3 + 2]).srgb_to_linear())
		tool.set_bones(b.slice(i * 4, i * 4 + 4))
		tool.set_weights(w.slice(i * 4, i * 4 + 4))
		tool.set_smooth_group(0)
		tool.add_vertex(Vector3(v[i * 3], v[i * 3 + 1], v[i * 3 + 2]))
	for i in tri: tool.add_index(i)
	tool.generate_normals()
	skin = MeshInstance3D.new()
	skin.mesh = tool.commit()
	if paint == null:
		var s := StandardMaterial3D.new()
		s.vertex_color_use_as_albedo = true
		s.roughness = 0.62
		s.cull_mode = BaseMaterial3D.CULL_DISABLED
		s.rim_enabled = true
		s.rim = 0.18
		s.rim_tint = 0.6
		paint = s
	skin.material_override = paint
	skin.skin = sk
	bones.add_child(skin)
	skin.skeleton = NodePath("..")
	skin.extra_cull_margin = 0.6
	_tack()
	step(0.0001)
# How it goes at this speed: between two gaits of the table.
func gait(v: float) -> Dictionary:
	var i := 1
	while i < GAITS.size() - 1 and v > (float(GAITS[i].at) + float(GAITS[i + 1].at)) * 0.5: i += 1
	return GAITS[i]
var _g := {}
var _mix := 1.0
var _old := {}
func step(dt: float) -> void:
	_time += dt
	struck = []
	_fast = speed if dt > 0.1 else move_toward(_fast, speed, dt * 9.0)
	_lean = lerpf(_lean, clampf(bend * _fast * 0.05, -0.32, 0.32), 1.0 - exp(-5.0 * dt))
	_load = _load.lerp(load_, 1.0 - exp(-9.0 * dt))
	_look = _look.lerp(look, 1.0 - exp(-5.0 * dt))
	var g := gait(absf(_fast))
	if g != _g:                       # one gait flows into the other within a round
		_old = _g if not _g.is_empty() else g
		_g = g
		_mix = 0.0
	_mix = minf(1.0, _mix + dt * 2.6)
	var go := smoothstep(0.05, 0.9, absf(_fast))     # 0 standing, 1 moving
	var m := func (k: String) -> float: return lerpf(float(_old[k]), float(_g[k]), smoothstep(0.0, 1.0, _mix))
	var sec: float = m.call("sec") * lerpf(1.35, 1.0, clampf(absf(_fast) / maxf(1.0, float(_g.at)), 0.0, 1.0))
	beat = fposmod(beat + dt / sec * (1.0 if go > 0.0 else 0.0), 1.0)
	went = global_transform.basis * Vector3(0, 0, -_fast * dt)
	var down: float = m.call("down")
	var breath := sin(_time * 1.6) * 0.004
	var tw: float = _g.twice
	var up: float = m.call("up") * go * sin(TAU * (beat * tw + 0.05)) + breath * (1.0 - go) - _load.y * 0.012
	var pitch: float = m.call("pitch") * go * sin(TAU * (beat * tw + 0.30))
	var body := Transform3D(Basis(Vector3.BACK, -_lean - _load.x * 0.035) * Basis(Vector3.RIGHT, pitch), _rest[0] + Vector3(-_load.x * 0.02, up, 0))
	_put(0, body)
	# neck and head: nods against the step, turns before the body does
	var nod: float = m.call("nod") * go * sin(TAU * (beat * tw - 0.10))
	var low: float = m.call("neck") * go + sin(_time * 0.5) * 0.03 * (1.0 - go)
	var turn := clampf(bend * 0.25, -0.35, 0.35) + _look.x * 0.5
	_turn("neck1", Basis(Vector3.UP, turn * 0.5) * Basis(Vector3.RIGHT, -nod - low * 0.6 + _look.y * 0.4))
	_turn("neck2", Basis(Vector3.UP, turn * 0.5) * Basis(Vector3.RIGHT, -nod * 0.4 - low * 0.4 + _look.y * 0.3))
	_turn("head", Basis(Vector3.UP, turn * 0.25) * Basis(Vector3.RIGHT, nod * 1.0 + low * 0.35 + _look.y * 0.2))
	var fly := clampf(_fast / 9.0, 0.0, 1.0)
	var swish := sin(_time * 1.9) * 0.10 * (1.0 - fly) + sin(TAU * beat) * 0.07 * go
	_turn("tail1", Basis(Vector3.BACK, swish) * Basis(Vector3.RIGHT, 0.75 * fly + sin(TAU * beat * tw) * 0.05 * go))
	_turn("tail2", Basis(Vector3.BACK, swish * 1.6) * Basis(Vector3.RIGHT, 0.35 * fly + sin(TAU * (beat * tw - 0.2)) * 0.10 * go))
	for s in 4:
		var way: float = lerpf(float(_old.beat[s]), float(_g.beat[s]), smoothstep(0.0, 1.0, _mix)) if absf(float(_old.beat[s]) - float(_g.beat[s])) < 0.5 else float(_g.beat[s])
		var x := fposmod(beat + way, 1.0)
		var reach_ := _fast * down * sec * 0.5       # as far ahead as it will be left behind
		var on := x < down
		if on and not _down[s] and go > 0.3: struck.append(s)
		_down[s] = on
		var home := _rest[_i[LEGS[s][-1]]]
		var hoof := home + Vector3(0, 0, 0)
		var tip := 0.0                               # how far the hoof is folded back
		if on: hoof.z += lerpf(-reach_, reach_, x / down)
		else:
			var y := (x - down) / (1.0 - down)
			var e := y - sin(TAU * y) / TAU * 0.75       # leaves slowly, passes quickly, comes back a little before it lands
			hoof.z += lerpf(reach_, -reach_, e)
			hoof.y += float(m.call("high")) * go * pow(sin(PI * pow(y, 0.85)), 1.15) * (1.0 if s % 2 else 0.8)
			tip = sin(PI * pow(y, 0.72)) * 1.15 * go
		if on: tip = smoothstep(0.72, 1.0, x / down) * 0.42 * go
		hoof.x = lerpf(hoof.x, signf(hoof.x) * 0.10, 0.55 * fly) + sin(_lean) * 0.25
		if tip > 0.0 and on: hoof.y += tip * 0.05
		if ground.is_valid():
			var w := global_transform * hoof
			hoof.y += float(ground.call(w)) - global_position.y
		_leg(s, hoof, tip)
	for i in at.size():
		var p := _up[i]
		var t := at[i] if p < 0 else at[p].affine_inverse() * at[i]
		bones.set_bone_pose_position(i, t.origin)
		bones.set_bone_pose_rotation(i, t.basis.get_rotation_quaternion())
	_hang(dt)
# Stirrups and reins hang by themselves, or go with who holds them.
var feet := [null, null]         # left, right: where a foot stands in the stirrup (the ball's place in the world), or null
var hands := [null, null]        # left, right: who holds the reins, or null: then they lie on the neck
var _irons: Array[MeshInstance3D] = []
var _iron_at := [Vector3.ZERO, Vector3.ZERO]
var _straps: MeshInstance3D
var _lines := ImmediateMesh.new()
func _tack() -> void:
	var t := TorusMesh.new()
	t.inner_radius = 0.050
	t.outer_radius = 0.062
	t.rings = 14
	t.ring_segments = 6
	var iron := StandardMaterial3D.new()
	iron.albedo_color = Color(0.42, 0.43, 0.46)
	iron.metallic = 0.5
	iron.roughness = 0.35
	for s in 2:
		var m := MeshInstance3D.new()
		m.mesh = t
		m.material_override = iron
		m.top_level = true
		add_child(m)
		_irons.append(m)
	_straps = MeshInstance3D.new()
	_straps.mesh = _lines
	_straps.top_level = true
	var hide_ := StandardMaterial3D.new()
	hide_.albedo_color = Color(0.045, 0.022, 0.012)
	hide_.roughness = 0.7
	hide_.cull_mode = BaseMaterial3D.CULL_DISABLED
	_straps.material_override = hide_
	add_child(_straps)
func _hang(dt: float) -> void:
	_straps.global_transform = Transform3D()
	_lines.clear_surfaces()
	_lines.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	var s := seat()
	for i in 2:
		var g := -1.0 if i == 0 else 1.0
		var top := strap(i == 0)
		var loose := s * Vector3(0.335 * g, 0.70, -0.10)
		var want: Vector3 = loose if feet[i] == null else feet[i] + s.basis.y * 0.045
		_iron_at[i] = want if dt > 0.5 or _iron_at[i] == Vector3.ZERO or feet[i] != null else (_iron_at[i] as Vector3).lerp(want, 1.0 - exp(-9.0 * dt))
		var up: Vector3 = (top - _iron_at[i]).normalized()
		var side := s.basis.x
		if feet[i] != null: side = s.basis.x * 0.35 + s.basis.z * 0.0 + s.basis.x * 0.0 + (s.basis.z.cross(up)).normalized() * 0.65
		var ahead := side.cross(up).normalized()
		side = up.cross(ahead).normalized()
		_irons[i].global_transform = Transform3D(Basis(side, ahead, up) * Basis.from_scale(Vector3(1.05, 1.6, 1.05)), _iron_at[i])
		_strip([top, top.lerp(_iron_at[i], 0.5), _iron_at[i] + up * 0.055], ahead * 0.014)
		# a rein from the bit to the hand, or round the neck
		var a := bit(i == 0)
		var b: Vector3 = hands[i] if hands[i] != null else at_neck(g)
		var sag := clampf(1.05 - a.distance_to(b), 0.02, 0.5) * 0.45
		var line: Array[Vector3] = []
		for k in 9:
			var x := k / 8.0
			line.append(a.lerp(b, x) - Vector3.UP * sag * 4.0 * x * (1.0 - x) + s.basis.x * g * 0.06 * sin(PI * x))
		_strip(line, Vector3.UP * 0.009)
	var l: Vector3 = hands[0] if hands[0] != null else at_neck(-1.0)
	var r: Vector3 = hands[1] if hands[1] != null else at_neck(1.0)
	var over: Array[Vector3] = []
	for k in 9: over.append(l.lerp(r, k / 8.0) + Vector3.DOWN * (0.10 if hands[0] != null else -0.10) * sin(PI * k / 8.0))
	_strip(over, s.basis.z * 0.009)
	_lines.surface_end()
func at_neck(g: float) -> Vector3: return global_transform * at[1] * (Vector3(0.11 * g, 1.50, -0.52) - _rest[1])
func _strip(line: Array, wide: Vector3) -> void:
	for k in line.size() - 1:
		var a: Vector3 = line[k]
		var b: Vector3 = line[k + 1]
		var n := wide.cross(b - a).normalized()
		for p: Vector3 in [a - wide, a + wide, b + wide, a - wide, b + wide, b - wide]:
			_lines.surface_set_normal(n)
			_lines.surface_add_vertex(p)
func _put(i: int, t: Transform3D) -> void: at[i] = t
func _turn(n: String, b: Basis) -> void:
	var i: int = _i[n]
	var p := _up[i]
	at[i] = at[p] * Transform3D(b, _rest[i] - _rest[p])
# Bends a leg down to a fetlock. In a hind leg stifle and hock only bend
# together, as in a real one.
func _leg(s: int, goal: Vector3, tip: float) -> void:
	var names: Array = LEGS[s]
	var hind := names.size() == 4
	var a: int = _i[names[0]]
	var top := at[0] * (_rest[a] - _rest[0])
	var p: Array[Vector3] = []
	for n: String in names: p.append(_rest[_i[n]] - _rest[a])
	var far := minf((goal - top).length(), 5.0)
	# how much the joints fold so that it is just long enough
	var lo := -0.35 if hind else -0.04
	var hi := 1.9
	var parts: Array[Vector3] = []
	for k in 12:
		var mid := (lo + hi) * 0.5
		parts = _fold(p, mid, hind)
		if parts[-1].length() > far: lo = mid
		else: hi = mid
	var way := goal - top
	var from := parts[-1]
	var yaw := Quaternion(from.normalized(), way.normalized())
	at[a] = Transform3D(Basis(Quaternion(p[1].normalized(), (yaw * parts[1]).normalized())), top)
	for j in range(1, names.size()):
		var i: int = _i[names[j]]
		var here := top + yaw * parts[j]
		if j < names.size() - 1:
			at[i] = Transform3D(Basis(Quaternion((p[j + 1] - p[j]).normalized(), (yaw * (parts[j + 1] - parts[j])).normalized())), here)
		else: at[i] = Transform3D(Basis(Vector3.RIGHT, -tip), here)
func _fold(p: Array[Vector3], k: float, hind: bool) -> Array[Vector3]:
	var out: Array[Vector3] = [Vector3.ZERO]
	if hind:
		var a := Basis(Vector3.RIGHT, k * 0.42)
		var b := Basis(Vector3.RIGHT, -k * 0.60)
		var c := Basis(Vector3.RIGHT, k * 0.62)
		out.append(a * p[1])
		out.append(out[1] + b * (p[2] - p[1]))
		out.append(out[2] + c * (p[3] - p[2]))
	else:
		out.append(Basis(Vector3.RIGHT, k * 0.80) * p[1])
		out.append(out[1] + Basis(Vector3.RIGHT, -k * 0.95) * (p[2] - p[1]))
	return out
# Where the rider's frame is: its origin on the ground under the saddle, as the
# horse_… movements were made.
func seat() -> Transform3D:
	return global_transform * at[0] * Transform3D(Basis(), -_rest[0])
# Where the bit is, for the reins.
func bit(left: bool) -> Vector3:
	var i: int = _i.head
	return global_transform * at[i] * (Vector3(-0.06 if left else 0.06, 1.545, -1.325) - _rest[i])
# Where a stirrup's strap hangs from.
func strap(left: bool) -> Vector3: return seat() * Vector3(-0.27 if left else 0.27, 1.30, -0.03)
