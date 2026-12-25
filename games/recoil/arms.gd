extends Node3D
# Two arms in front of the eye. You say where the hands are; elbows, forearms and skin follow.
static var kept := {}
var skel := Skeleton3D.new()
var names: Array = []
var index := {}
var parent: PackedInt32Array = []
var info := {}
var looks := {}
var wrist := {}; var elbow_at := {}          # how the wrists are bent, in degrees, and where the elbows are
var shoulders := {R = Vector3(0.20, 0.0, 0.15), L = Vector3(-0.20, 0.0, 0.06)}

static func read() -> Dictionary:
	if not kept.is_empty(): return kept
	var f := FileAccess.open("res://hands/arms.txt", FileAccess.READ); var head: Dictionary = JSON.parse_string(f.get_line()); var size := int(f.get_line()); var b := Marshalls.base64_to_raw(f.get_line()).decompress(size, FileAccess.COMPRESSION_DEFLATE)
	var out := {bones = head.bones, hands = head.hands, mesh = {}}
	for part: String in head.parts:
		var d: Dictionary = head.parts[part]; var n := int(d.n); var lo := Vector3(d.lo[0], d.lo[1], d.lo[2]); var span := Vector3(d.hi[0], d.hi[1], d.hi[2]) - lo; var ulo := Vector2(d.ulo[0], d.ulo[1]); var us := Vector2(d.uhi[0], d.uhi[1]) - ulo
		var p := PackedVector3Array(); p.resize(n); var nn := PackedVector3Array(); nn.resize(n); var c := PackedColorArray(); c.resize(n); var uv := PackedVector2Array(); uv.resize(n); var bo := PackedInt32Array(); bo.resize(n * 4); var w := PackedFloat32Array(); w.resize(n * 4)
		var a := int(d.p[0]); var q := int(d.nn[0]); var s := int(d.c[0]); var t := int(d.uv[0]); var x := int(d.b[0]); var y := int(d.w[0])
		for k in n:
			p[k] = lo + span * Vector3(b.decode_u16(a + k * 6), b.decode_u16(a + k * 6 + 2), b.decode_u16(a + k * 6 + 4)) / 65535.0
			nn[k] = Vector3(b.decode_s8(q + k * 3), b.decode_s8(q + k * 3 + 1), b.decode_s8(q + k * 3 + 2)).normalized(); c[k] = Color8(b[s + k * 4], b[s + k * 4 + 1], b[s + k * 4 + 2], b[s + k * 4 + 3])
			var z := Vector2(b.decode_u16(t + k * 4), b.decode_u16(t + k * 4 + 2)) / 65535.0; uv[k] = Vector2(z.x, 1.0 - z.y) if part == "skin" else ulo + us * z
			for j in 4: bo[k * 4 + j] = b[x + k * 4 + j]; w[k * 4 + j] = b.decode_u16(y + (k * 4 + j) * 2) / 65535.0
		var idx := PackedInt32Array(); idx.resize(int(d.f[1])); a = int(d.f[0])
		for k in idx.size(): idx[k] = b.decode_u16(a + k * 2)
		var arr := []; arr.resize(Mesh.ARRAY_MAX); arr[Mesh.ARRAY_VERTEX] = p; arr[Mesh.ARRAY_NORMAL] = nn; arr[Mesh.ARRAY_COLOR] = c; arr[Mesh.ARRAY_TEX_UV] = uv; arr[Mesh.ARRAY_BONES] = bo; arr[Mesh.ARRAY_WEIGHTS] = w; arr[Mesh.ARRAY_INDEX] = idx
		var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr); out.mesh[part] = m
	kept = out
	return out
static func vec(a: Array) -> Vector3: return Vector3(a[0], a[1], a[2])

func build() -> void:
	var it := read(); add_child(skel); var bind := Skin.new()
	for s: String in ["R", "L"]:
		var h: Dictionary = it.hands[s]; var one := {at = {}, flex = {}, fwd = vec(h.fwd), palm = vec(h.palm)}
		for k: String in h.joints: one.at[k] = vec(h.joints[k])
		for k: String in h.flex: one.flex[k] = vec(h.flex[k])
		var t: Vector3 = one.at.f21 - one.at.f51; t -= one.fwd * t.dot(one.fwd); one.thumb = (t - one.palm * t.dot(one.palm)).normalized(); one.upper = one.at.arm.distance_to(one.at.fore); one.lower = one.at.fore.distance_to(one.at.hand)
		var u: Vector3 = (one.at.fore - one.at.arm).normalized(); var l: Vector3 = (one.at.hand - one.at.fore).normalized(); var n := u.cross(l).normalized()
		one.ru = Basis(u, n, u.cross(n)); one.rl = Basis(l, n, l.cross(n)); one.axis = l; info[s] = one
	for k in it.bones.size():
		var n: String = it.bones[k][0]; names.append(n); index[n] = k; parent.append(int(it.bones[k][1])); skel.add_bone(n)
		if parent[k] >= 0: skel.set_bone_parent(k, parent[k])
		var j: Vector3 = info[n[-1]].at[n.left(-1)]; bind.add_bind(k, Transform3D(Basis(), -j))
	for part: String in it.mesh:
		var m := MeshInstance3D.new(); var mat := ShaderMaterial.new(); mat.shader = load("res://shaders/%s.gdshader" % {skin = "arm", glove = "glove", sleeve = "sleeve"}[part]); looks[part] = mat; mat.set_shader_parameter("grain", preload("kit.gd").picture("grain"))
		m.mesh = it.mesh[part]; m.material_override = mat; m.skin = bind; skel.add_child(m); m.skeleton = NodePath(".."); m.extra_cull_margin = 4.0; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var im := Image.new(); im.load_jpg_from_buffer(FileAccess.get_file_as_bytes("res://hands/skin.jpg")); im.generate_mipmaps(); looks.skin.set_shader_parameter("photo", ImageTexture.create_from_image(im))
func set_lens(deg: float) -> void:
	for k: String in looks: looks[k].set_shader_parameter("lens", deg)

# at: where the wrist is and how the hand is turned; fingers: five of [spread, three bends]; all in front of the eye.
# The gun says where the hand is; a person would then put the elbow where the wrist stays straight, and so does this. The shoulder, which nobody sees, may give a little.
const EASY := {flex = 0.38, back = 0.36, thumb = 0.17, little = 0.40, over = 1.05, under = 1.15}          # what a wrist does without being asked twice (radians)
var wish := {}          # where an elbow would rather be: s -> [place, how much]
var lies := {}; var near_ := {}; var quick := 1.0
func hold(s: String, at: Transform3D, fingers: Array) -> void:
	var h: Dictionary = info[s]; var W := at.origin; var a: float = h.upper; var b: float = h.lower; var fwd: Vector3 = at.basis * h.fwd
	var low := Vector3(shoulders[s].x * 0.95, -0.24, 0.04); near_[s] = shoulders[s].lerp(low, smoothstep(0.40, 0.58, W.distance_to(low)))          # the longer the reach, the more it is the real shoulder
	var l: Vector3 = lies.get(s, fwd); var best := l; var least := strain(s, at, l) * (0.92 if lies.has(s) else 1.0)
	var over: Vector3 = at.basis * h.palm; var side: Vector3 = at.basis * h.thumb
	for k: Vector2 in TRY:
		var q := (fwd + over * k.x + side * k.y).normalized(); var c := strain(s, at, q)
		if c < least: least = c; best = q
	var step := 0.16
	for turn in 4:
		var x := best.cross(Vector3.UP if absf(best.y) < 0.9 else Vector3.RIGHT).normalized(); var y := best.cross(x); var from := best
		for k: Vector2 in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]:
			var q := (from + (x * k.x + y * k.y) * step).normalized(); var c := strain(s, at, q)
			if c < least: least = c; best = q
		step *= 0.5
	if lies.has(s) and quick < 1.0 and l.angle_to(best) > 0.002: best = l.slerp(best, quick).normalized() if l.dot(best) > -0.99 else best
	lies[s] = best; l = best; var E := W - l * b; var S := shoulder(s, E, a); var u := (E - S).normalized(); var n := u.cross(l).normalized()
	var U: Basis = Basis(u, n, u.cross(n)) * h.ru.transposed(); var F: Basis = Basis(l, n, l.cross(n)) * h.rl.transposed()
	var now := bent(s, at.basis, u, l); wrist[s] = {flex = rad_to_deg(now.x), side = rad_to_deg(now.y), turn = rad_to_deg(now.z), off = S.distance_to(near_[s])}; elbow_at[s] = E
	# the turn of the hand runs up the forearm
	var rel := Quaternion((F.transposed() * at.basis).orthonormalized()); var ax: Vector3 = h.axis; var turn := 2.0 * atan2(Vector3(rel.x, rel.y, rel.z).dot(ax), rel.w); turn = wrapf(turn, -PI, PI)
	var F1 := F * Basis(ax, turn * 0.35); var F2 := F * Basis(ax, turn * 0.80)
	_put("arm" + s, U, S); _put("fore" + s, F1, E); _put("twist" + s, F2, E + F2 * (h.at.twist - h.at.fore)); _put("hand" + s, at.basis, W)
	for k in 5:
		var f: Array = fingers[k]; var R: Basis = at.basis * Basis(h.palm if k > 0 else h.fwd, f[0]); var p: Vector3 = at * (h.at["f%d1" % (k + 1)] - h.at.hand)
		for j in 3:
			var name_ := "f%d%d" % [k + 1, j + 1]; R = R * Basis(h.flex[name_], f[j + 1]); _put(name_ + s, R, p)
			if j < 2: p = p + R * (h.at["f%d%d" % [k + 1, j + 2]] - h.at[name_])
const TRY := [Vector2(0, 0), Vector2(0.4, 0), Vector2(-0.4, 0), Vector2(0, 0.3), Vector2(0, -0.3), Vector2(0.7, 0.2), Vector2(-0.7, 0.2), Vector2(0.7, -0.4), Vector2(-0.7, -0.4), Vector2(0.3, 0.5), Vector2(-0.3, 0.5)]
func shoulder(s: String, E: Vector3, a: float) -> Vector3: var d: Vector3 = near_[s] - E; return E + (d.normalized() if d.length() > 0.02 else Vector3.UP) * a
# How uncomfortable it would be if the forearm came from there.
func strain(s: String, at: Transform3D, l: Vector3) -> float:
	var h: Dictionary = info[s]; var E := at.origin - l * float(h.lower); var S := shoulder(s, E, h.upper); var u := (E - S).normalized(); var q := bent(s, at.basis, u, l); var c := 0.0
	c += _over(q.x, EASY.flex, EASY.back) + _over(q.y, EASY.thumb, EASY.little) + _over(q.z, EASY.over, EASY.under) * 1.3
	var off: float = S.distance_to(near_[s]) / 0.10; c += off * off * 0.8
	if wish.has(s): c += E.distance_squared_to(wish[s][0]) * float(wish[s][1])
	var out: float = E.x * (1.0 if s == "R" else -1.0); c += maxf(0.0, 0.04 - out) * 9.0 + maxf(0.0, E.y - minf(-0.22, lerpf(S.y, at.origin.y, 0.5) - 0.05)) * 50.0 + maxf(0.0, out - 0.40) * 6.0          # beside the ribs, not in them, and never up in the picture
	return c + maxf(0.0, -u.dot(l) - 0.55) * 12.0          # an elbow does not fold flat
static func _over(x: float, plus: float, minus: float) -> float: var q := x / plus if x > 0.0 else -x / minus; return q * q * 0.35 + maxf(0.0, q - 1.0) * maxf(0.0, q - 1.0) * 5.0
# What the wrist has to do for it: bent towards the palm (+) or back (-), towards the thumb (+) or the little finger (-), and the forearm turned
# from thumb-up: palm down (+), palm up (-).
func bent(s: String, hand: Basis, u: Vector3, l: Vector3) -> Vector3:
	var h: Dictionary = info[s]; var q: Vector3 = hand.transposed() * l; var side: Vector3 = h.thumb; var out := Vector3(asin(clampf(-q.dot(h.palm), -1, 1)), 0, 0); out.y = atan2(-q.dot(side), q.dot(h.fwd))
	var hinge := u.cross(l).normalized() * (-1.0 if s == "R" else 1.0); var p: Vector3 = hand * h.palm; p = (p - l * p.dot(l)).normalized(); out.z = atan2(hinge.cross(p).dot(l), hinge.dot(p)) * (-1.0 if s == "R" else 1.0)
	out.z *= smoothstep(0.10, 0.75, u.cross(l).length())          # a straight arm turns from the shoulder, not from the wrist
	return out
func _put(n: String, b: Basis, o: Vector3) -> void: skel.set_bone_global_pose(index[n], Transform3D(b, o))
