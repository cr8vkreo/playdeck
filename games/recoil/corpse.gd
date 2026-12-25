extends Node3D
# One of the drowned, as you see it: a light mesh on the library's own bones with a jaw, moved by recorded movements while
# it is up and left to the ground when it is not (tools/recoil/drowned.py; people from MakeHuman's CC0 parts).
# Looks along -Z. P, G: where every bone is and how it is turned, in this node's space.
const Body := preload("acts/body.gd")
const Moves := preload("acts/moves.gd")
const SHADE := preload("shaders/drowned.gdshader")
enum {PELVIS, S1, S2, CHEST, NECK, HEAD, CL, UL, LL, HL, TL, KL, FL, BL, CR, UR, LR, HR, TR, KR, FR, BR, JAW}      # as in the files of the people
const UP := [-1, 0, 1, 2, 3, 4, 3, 6, 7, 8, 0, 10, 11, 12, 3, 14, 15, 16, 0, 18, 19, 20, 5]
const PARTS := [[PELVIS, S2, 0.150, "body"], [S2, NECK, 0.165, "body"], [UL, LL, 0.066, "limb"], [LL, HL, 0.055, "limb"], [UR, LR, 0.066, "limb"], [LR, HR, 0.055, "limb"], [TL, KL, 0.090, "limb"], [KL, FL, 0.068, "limb"], [TR, KR, 0.090, "limb"], [KR, FR, 0.068, "limb"]]
static var made := {}
var sk := Skeleton3D.new(); var skin := MeshInstance3D.new(); var mat := ShaderMaterial.new(); var body: Node3D
var who := ""; var P: Array[Vector3] = []; var G: Array[Basis] = []; var rest: Array[Vector3] = []
var gone := Vector3.ZERO; var spin := 0.0; var doing := ""
var jaw := 0.0; var jaw_to := 0.0; var bone := {}; var headless := false; var tall := 1.8
var flinch := Vector2.ZERO; var flinch_v := Vector2.ZERO; var red := 0.0
var down: Array[Vector3] = []; var was: Array[Vector3] = []; var links: Array = []; var rest_t := 0.0; var limp := false; var asleep := false
static func open(who_: String) -> Dictionary:
	if made.has(who_): return made[who_]
	var f := FileAccess.open("res://pier/" + who_ + ".txt", FileAccess.READ); var h: Dictionary = JSON.parse_string(f.get_line()); var size := int(f.get_line()); var b := Marshalls.base64_to_raw(f.get_line()).decompress(size, FileAccess.COMPRESSION_DEFLATE); var d: Dictionary = h.parts[0]
	var n := int(d.n); var lo := Vector3(d.lo[0], d.lo[1], d.lo[2]); var span := Vector3(d.hi[0], d.hi[1], d.hi[2]) - lo; var a := []; a.resize(Mesh.ARRAY_MAX)
	var v := PackedVector3Array(); v.resize(n); var nn := PackedVector3Array(); nn.resize(n); var uv := PackedVector2Array(); uv.resize(n); var c := PackedColorArray(); c.resize(n); var bo := PackedInt32Array(); bo.resize(n * 4); var w := PackedFloat32Array(); w.resize(n * 4)
	var pa := int(d.p[0]); var na := int(d.nn[0]); var ua := int(d.uv[0]); var ca := int(d.c[0]); var ba := int(d.b[0]); var wa := int(d.w[0])
	for i in n:
		v[i] = lo + span * Vector3(b.decode_u16(pa + i * 6), b.decode_u16(pa + i * 6 + 2), b.decode_u16(pa + i * 6 + 4)) / 65535.0; nn[i] = Vector3(b.decode_s8(na + i * 3), b.decode_s8(na + i * 3 + 1), b.decode_s8(na + i * 3 + 2)).normalized()
		uv[i] = Vector2(b.decode_s16(ua + i * 4), b.decode_s16(ua + i * 4 + 2)) / 16384.0; c[i] = Color8(b[ca + i * 4], b[ca + i * 4 + 1], b[ca + i * 4 + 2], b[ca + i * 4 + 3])
		for j in 4: bo[i * 4 + j] = b[ba + i * 4 + j]; w[i * 4 + j] = b.decode_u16(wa + (i * 4 + j) * 2) / 65535.0
	var ints := func (at: int, many: int) -> PackedInt32Array:
		var o := PackedInt32Array(); o.resize(many)
		for i in many: o[i] = b.decode_u16(at + i * 2)
		return o
	var lods := {}; for l: Array in d.get("lod", []): lods[float(l[2])] = ints.call(int(l[0]), int(l[1]))
	a[Mesh.ARRAY_VERTEX] = v; a[Mesh.ARRAY_NORMAL] = nn; a[Mesh.ARRAY_TEX_UV] = uv; a[Mesh.ARRAY_COLOR] = c; a[Mesh.ARRAY_BONES] = bo; a[Mesh.ARRAY_WEIGHTS] = w; a[Mesh.ARRAY_INDEX] = ints.call(int(d.f[0]), int(d.f[1]))
	var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], lods); var pic: Texture2D = null
	if DisplayServer.get_name() != "headless":
		var im := Image.new(); if im.load_jpg_from_buffer(FileAccess.get_file_as_bytes("res://pier/" + who_ + ".jpg")) == OK: im.generate_mipmaps(); pic = ImageTexture.create_from_image(im)
	made[who_] = {head = h, mesh = m, pic = pic}; return made[who_]
func setup(who_: String, dye := Color.WHITE) -> void:
	who = who_; var it := open(who); var h: Dictionary = it.head; tall = h.tall; if not Moves.has("walk_undead"): Moves.open("res://pier/moves.txt")
	add_child(sk); sk.rotation.y = PI; var bind := Skin.new(); rest.clear()
	for k: int in h.bones.size():
		var j: Array = h.joints[k]; rest.append(Vector3(j[0], j[1], j[2])); var up := int(h.bones[k][1]); sk.add_bone(h.bones[k][0]); if up >= 0: sk.set_bone_parent(k, up)
		var r := Transform3D(Basis(), rest[k] - (rest[up] if up >= 0 else Vector3.ZERO)); sk.set_bone_rest(k, r); sk.set_bone_pose_position(k, r.origin); bind.add_bind(k, Transform3D(Basis(), -rest[k])); bone[h.bones[k][0]] = k
	mat.shader = SHADE; mat.set_shader_parameter("photo", it.pic); mat.set_shader_parameter("dye", dye); skin.mesh = it.mesh; skin.skin = bind; skin.material_override = mat; sk.add_child(skin); skin.skeleton = NodePath(".."); skin.extra_cull_margin = 0.7
	body = Body.new(); add_child(body); body.setup(sk, {}, {}, Vector3.BACK); P.resize(23); G.resize(23); read()
const ROUND := Basis(Vector3(-1, 0, 0), Vector3(0, 1, 0), Vector3(0, 0, -1))      # the mesh looks along +Z
func read() -> void:
	for i in 23: var t := sk.get_bone_global_pose(i); P[i] = ROUND * t.origin; G[i] = ROUND * t.basis.orthonormalized()
func act(what: String, how := {}) -> void: doing = what; body.actor.play(what, how)
func over(what: String) -> void: body.actor.over(what)
# One picture. gone: how far the movement took it, in the world.
func step(dt: float) -> void:
	red = maxf(0.0, red - dt * 0.12); jaw = lerpf(jaw, jaw_to, 1.0 - exp(-dt * 9.0)); body.step(dt); gone = body.motion; spin = body.spin
	flinch_v += (-flinch * 160.0 - flinch_v * 15.0) * minf(dt, 0.04); flinch += flinch_v * minf(dt, 0.04); flinch = flinch.limit_length(0.7)
	if flinch.length() > 0.004:
		for i: int in [S2, CHEST]: sk.set_bone_pose_rotation(i, Quaternion.from_euler(Vector3(flinch.x * 0.55, flinch.y * 0.9, 0)) * sk.get_bone_pose_rotation(i))
	sk.set_bone_pose_rotation(JAW, Quaternion(Vector3.RIGHT, jaw)); read()
# The head comes up and finds you, however the body hangs. to: in this node's space; Vector3.INF: nobody.
var stare_ := Vector2.ZERO
func stare(to: Vector3, dt: float) -> void:
	var want := Vector2.ZERO
	if to != Vector3.INF:
		var f := G[HEAD] * Vector3(0, 0, 1); var d := (to - P[HEAD]).normalized(); want = Vector2(clampf(wrapf(atan2(-d.x, -d.z) - atan2(-f.x, -f.z), -PI, PI) + stare_.x, -0.9, 0.9), clampf(asin(clampf(d.y, -1, 1)) - asin(clampf(f.y, -1, 1)) + stare_.y, -0.5, 0.95))
	stare_ = stare_.lerp(want, 1.0 - exp(-dt * 6.0)); body.actor.look = stare_
func hurt(dir: Vector3, much: float) -> void: var d := global_basis.inverse() * dir; flinch_v += Vector2(d.z, -d.x) * clampf(much, 0.25, 1.4) * 5.0; red = minf(1.0, red + 0.22); mat.set_shader_parameter("hurt", red)
func behead() -> void: if not headless: headless = true; sk.set_bone_pose_scale(HEAD, Vector3.ONE * 0.001)
func eye() -> Vector3: return global_transform * (P[HEAD] + G[HEAD] * Vector3(0, 0.07, 0.09))
func chest() -> Vector3: return global_transform * P[CHEST]
# ---- what a bullet can find
func find(from: Vector3, dir: Vector3, far: float) -> Dictionary:
	var c := global_position + Vector3(0, 0.9, 0) - from; var k := clampf(c.dot(dir), 0.0, far); if (c - dir * k).length() > 1.5: return {}
	var t := global_transform.affine_inverse(); var o := t * from; var d := (t.basis * dir).normalized(); var best := {}; var big := 0.215 if who == "diver" else 0.128
	if not headless: var hc := P[HEAD] + G[HEAD] * Vector3(0, 0.080, 0.025); var h := ball(o, d, hc, big); if h >= 0.0 and h < far: best = {d = h, spot = "head", n = (o + d * h - hc) / big}
	for q: Array in PARTS:
		var r := pill(o, d, P[q[0]], P[q[1]], q[2]); if r.x >= 0.0 and r.x < best.get("d", far): var at := o + d * r.x; best = {d = r.x, spot = q[3], n = (at - P[q[0]].lerp(P[q[1]], r.y)) / float(q[2])}
	if best.is_empty(): return best
	best.at = from + dir * best.d; best.normal = (global_basis * (best.n as Vector3)).normalized(); return best
static func ball(o: Vector3, d: Vector3, c: Vector3, r: float) -> float: var m := o - c; var b := m.dot(d); var e := m.dot(m) - r * r; var s := b * b - e; return -1.0 if e > 0.0 and b > 0.0 else -1.0 if s < 0.0 else maxf(0.0, -b - sqrt(s))
static func pill(o: Vector3, d: Vector3, a: Vector3, b: Vector3, r: float) -> Vector2:
	var ab := b - a; var L := ab.length(); if L < 0.001: return Vector2(-1, 0)
	var u := ab / L; var w := o - a; var dn := d - u * d.dot(u); var wn := w - u * w.dot(u); var A := dn.dot(dn); var B := wn.dot(dn); var C := wn.dot(wn) - r * r
	if A > 1e-6 and B * B - A * C < 0.0: return Vector2(-1, 0)
	var t := -1.0; if A > 1e-6: t = (-B - sqrt(maxf(0.0, B * B - A * C))) / A
	var k := (w + d * t).dot(u) if t >= 0.0 else -1.0; if t >= 0.0 and k >= 0.0 and k <= L: return Vector2(t, k / L)
	var t0 := ball(o, d, a, r); var t1 := ball(o, d, b, r); if t0 >= 0.0 and (t1 < 0.0 or t0 < t1): return Vector2(t0, 0.0)
	return Vector2(t1, 1.0) if t1 >= 0.0 else Vector2(-1, 0)

# ---- nobody home: points joined by sticks, dropped into the world (as figure.gd does it)
const PEG := [PELVIS, CHEST, HEAD, UL, LL, HL, UR, LR, HR, TL, KL, FL, TR, KR, FR]
const FAT := [0.13, 0.15, 0.115, 0.09, 0.055, 0.05, 0.09, 0.055, 0.05, 0.10, 0.075, 0.06, 0.10, 0.075, 0.06]
const TORSO := [0, 1, 3, 6, 9, 12]
func drop(vel: Vector3, dir: Vector3, spot: String, force: float) -> void:
	limp = true; asleep = false; rest_t = 0.0; down.clear(); was.clear(); links.clear(); var t := global_transform; jaw_to = 0.35
	for i in 15: var b: int = PEG[i]; down.append(t * (P[b] + (G[HEAD] * Vector3(0, 0.10, 0) if b == HEAD else Vector3.ZERO)))
	for i in 15:
		var push := vel; var up := clampf((down[i].y - global_position.y) / 1.6, 0.0, 1.0); push += dir * force * ((2.6 if i == 2 else 1.3 * up) if spot == "head" else 2.1 * up if spot == "body" else 1.0 * up) + Vector3(randf_range(-0.3, 0.3), randf_range(-0.1, 0.4), randf_range(-0.3, 0.3)); was.append(down[i] - push / 90.0)
	for a in TORSO.size(): for b in range(a + 1, TORSO.size()): link(TORSO[a], TORSO[b], 1.0, 0)
	for b: int in [1, 3, 6]: link(2, b, 0.8, 0)
	for l: Array in [[3, 4], [4, 5], [6, 7], [7, 8], [9, 10], [10, 11], [12, 13], [13, 14]]: link(l[0], l[1], 1.0, 0)
	for l: Array in [[3, 5, 0.24], [6, 8, 0.24], [9, 11, 0.42], [12, 14, 0.42], [10, 13, 0.16], [11, 14, 0.14], [2, 0, 0.52], [4, 0, 0.20], [7, 0, 0.20], [10, 1, 0.34], [13, 1, 0.34], [5, 8, 0.10]]: links.append([l[0], l[1], l[2], 0.6, 1])
func link(a: int, b: int, stiff: float, kind: int) -> void: links.append([a, b, down[a].distance_to(down[b]), stiff, kind])
func fall(dt: float) -> void:
	if asleep: return
	dt = minf(dt, 1.0 / 30.0); rest_t += dt; var space := get_world_3d().direct_space_state; var steps := 2 if dt > 1.0 / 75.0 else 1; var h := dt / steps; var keep := exp(-h * 0.55); var moved := 0.0
	for s in steps:
		for i in 15: var p := down[i]; var v := (p - was[i]) * keep; v = v.limit_length(11.0 * h); was[i] = p; down[i] = p + v + Vector3(0, -9.8 * h * h, 0)
		for it in 6:
			for l: Array in links:
				var a: int = l[0]; var b: int = l[1]; var d := down[b] - down[a]; var n := d.length(); if n < 0.0001 or (l[4] == 1 and n >= l[2]): continue
				var c: Vector3 = d * ((n - l[2]) / n * 0.5 * l[3]); var wa := 0.45 if a in TORSO and not b in TORSO else 1.0; down[a] += c * wa; down[b] -= c * (2.0 - wa)
		for i in 15:
			var a := was[i]; var b := down[i]; var r: float = FAT[i]; var d := b - a; var n := d.length()
			var ray := PhysicsRayQueryParameters3D.create(a + Vector3(0, 0.06, 0), b + (d / n * r if n > 0.0001 else Vector3.ZERO) + Vector3(0, -r * (1.0 if d.y <= 0.0 else 0.0), 0), 16); ray.hit_from_inside = false; var x := space.intersect_ray(ray)
			if x: var nn: Vector3 = x.normal; var deep := r - (b - (x.position as Vector3)).dot(nn); if deep > 0.0: down[i] = b + nn * minf(deep, 0.12); var v := down[i] - was[i]; var along := v - nn * v.dot(nn); was[i] = down[i] - along * 0.55
	for i in 15: moved = maxf(moved, down[i].distance_to(was[i]))
	if rest_t > 1.2 and moved < 0.004 or rest_t > 4.5: asleep = true
	jaw = lerpf(jaw, jaw_to, 1.0 - exp(-dt * 9.0)); lay()
static func frame(y: Vector3, right: Vector3) -> Basis: var z := right.cross(y).normalized(); return Basis(y.cross(z).normalized(), y.normalized(), z)
static func turn_to(a: Vector3, b: Vector3) -> Basis: a = a.normalized(); b = b.normalized(); return Basis(a.cross(Vector3.UP if absf(a.y) < 0.9 else Vector3.RIGHT).normalized(), PI) if a.dot(b) < -0.999 else Basis(Quaternion(a, b))
func lay() -> void:
	var t := global_transform.affine_inverse(); var d: Array[Vector3] = []; for p in down: d.append(t * p)
	var hip := func (o: Callable) -> Basis: return frame(o.call(1) - (o.call(9) + o.call(12)) * 0.5, o.call(12) - o.call(9))
	var top := func (o: Callable) -> Basis: return frame((o.call(3) + o.call(6)) * 0.5 - o.call(0), o.call(6) - o.call(3))
	var now := func (i: int) -> Vector3: return d[i]
	var then := func (i: int) -> Vector3: return rest[PEG[i]]
	G[0] = hip.call(now) * (hip.call(then) as Basis).inverse(); P[0] = d[0]; G[CHEST] = top.call(now) * (top.call(then) as Basis).inverse(); var q0 := G[0].get_rotation_quaternion(); var q1 := G[CHEST].get_rotation_quaternion(); G[S1] = Basis(q0.slerp(q1, 0.34)); G[S2] = Basis(q0.slerp(q1, 0.67))
	for i: int in [S1, S2, CHEST, NECK, CL, CR, TL, TR]: P[i] = P[UP[i]] + G[UP[i]] * (rest[i] - rest[UP[i]])
	var hd := d[2] - P[NECK]; var h0 := rest[HEAD] + Vector3(0, 0.10, 0) - rest[NECK]; G[NECK] = Basis(Quaternion.IDENTITY.slerp(turn_to(G[CHEST] * h0, hd).get_rotation_quaternion(), 0.6)) * G[CHEST]; P[HEAD] = P[NECK] + G[NECK] * (rest[HEAD] - rest[NECK]); G[HEAD] = turn_to(G[NECK].y, d[2] - P[HEAD]) * G[NECK]
	G[CL] = G[CHEST]; G[CR] = G[CHEST]
	for l: Array in [[UL, LL, HL, 4, 5], [UR, LR, HR, 7, 8], [TL, KL, FL, 10, 11], [TR, KR, FR, 13, 14]]:
		var a: int = l[0]; var b: int = l[1]; var c: int = l[2]; var up: int = UP[a]; P[a] = P[up] + G[up] * (rest[a] - rest[up]); G[a] = turn_to(G[up] * (rest[b] - rest[a]), d[l[3]] - P[a]) * G[up]; P[b] = P[a] + G[a] * (rest[b] - rest[a]); G[b] = turn_to(G[a] * (rest[c] - rest[b]), d[l[4]] - P[b]) * G[a]; P[c] = P[b] + G[b] * (rest[c] - rest[b]); G[c] = G[b]
	for i: int in [BL, BR]: P[i] = P[i - 1] + G[i - 1] * (rest[i] - rest[i - 1]); G[i] = G[i - 1]
	G[JAW] = G[HEAD] * Basis(Vector3.RIGHT, jaw); P[JAW] = P[HEAD] + G[HEAD] * (rest[JAW] - rest[HEAD]); sk.set_bone_pose_position(0, ROUND * P[0]); sk.set_bone_pose_rotation(0, (ROUND * G[0]).get_rotation_quaternion())
	for i in range(1, 23): sk.set_bone_pose_rotation(i, (G[UP[i]].inverse() * G[i]).get_rotation_quaternion())
func stand() -> void:
	limp = false; asleep = false; headless = false; sk.set_bone_pose_scale(HEAD, Vector3.ONE); red = 0.0; jaw = 0.0; jaw_to = 0.0; flinch = Vector2.ZERO; flinch_v = Vector2.ZERO
	for i in range(1, 23): sk.set_bone_pose_position(i, rest[i] - rest[UP[i]])
	for k: String in ["hurt", "fade", "charred"]: mat.set_shader_parameter(k, 0.0)
	mat.set_shader_parameter("light", 1.0)
