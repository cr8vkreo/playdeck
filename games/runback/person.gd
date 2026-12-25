extends Node3D
# Somebody, as you see them: skeleton, skin, clothes, hair. people/ holds what
# tools/people/tailor.py made. body.gd moves the bones; nothing here knows the
# rules of the game. The figure looks along -z.
const SH := {skin = preload("shaders/skin.gdshader"), cloth = preload("shaders/cloth.gdshader"), hair = preload("shaders/hair.gdshader"), eyes = preload("shaders/eyes.gdshader"), brows = preload("shaders/brows.gdshader"), curls = preload("shaders/curls.gdshader")}
static var made := {}
static var pics := {}
var info := {}
var skel := Skeleton3D.new()
var index := {}
var mats := {}
var meshes := {}
var twist := {}                 # forearms that turn with the hand
var fingers := {l = [], r = []}
var fist := {l = 1.0, r = 1.0}   # 0 open, 1 closed
var _fist := {l = -1.0, r = -1.0}
static func picture(name: String) -> Texture2D:
	if DisplayServer.get_name() == "headless": return null
	if not pics.has(name):
		var im := Image.new()
		pics[name] = null
		if im.load_jpg_from_buffer(FileAccess.get_file_as_bytes("res://people/" + name + ".jpg")) == OK:
			im.generate_mipmaps()
			pics[name] = ImageTexture.create_from_image(im)
	return pics[name]
static func load_(who: String) -> Dictionary:
	if made.has(who): return made[who]
	var f := FileAccess.open("res://people/" + who + ".txt", FileAccess.READ)
	var head: Dictionary = JSON.parse_string(f.get_line())
	var size := int(f.get_line())
	var b := Marshalls.base64_to_raw(f.get_line()).decompress(size, FileAccess.COMPRESSION_DEFLATE)
	var out := {info = head, mesh = []}
	for d: Dictionary in head.parts:
		var n := int(d.n)
		var lo := Vector3(d.lo[0], d.lo[1], d.lo[2])
		var span := Vector3(d.hi[0], d.hi[1], d.hi[2]) - lo
		var p := PackedVector3Array(); p.resize(n)
		var nn := PackedVector3Array(); nn.resize(n)
		var uv := PackedVector2Array(); uv.resize(n)
		var c := PackedColorArray(); c.resize(n)
		var bo := PackedInt32Array(); bo.resize(n * 4)
		var w := PackedFloat32Array(); w.resize(n * 4)
		var a := int(d.p[0])
		var q := int(d.nn[0])
		var u := int(d.uv[0])
		var k := int(d.c[0])
		var g := int(d.b[0])
		var h := int(d.w[0])
		for i in n:
			p[i] = lo + span * Vector3(b.decode_u16(a + i * 6), b.decode_u16(a + i * 6 + 2), b.decode_u16(a + i * 6 + 4)) / 65535.0
			nn[i] = Vector3(b.decode_s8(q + i * 3), b.decode_s8(q + i * 3 + 1), b.decode_s8(q + i * 3 + 2)).normalized()
			uv[i] = Vector2(b.decode_s16(u + i * 4), b.decode_s16(u + i * 4 + 2)) / 16384.0
			c[i] = Color8(b[k + i * 4], b[k + i * 4 + 1], b[k + i * 4 + 2], b[k + i * 4 + 3])
			for j in 4:
				bo[i * 4 + j] = b[g + i * 4 + j]
				w[i * 4 + j] = b.decode_u16(h + (i * 4 + j) * 2) / 65535.0
		if d.kind == "skin":                  # what a shirt that rides up lets you see is an undershirt
			for i in n:
				var in_ := 0.0
				for j in 4: if head.bones[bo[i * 4 + j]][0] in ["pelvis", "spine_01", "spine_02", "thigh_l", "thigh_r"]: in_ += w[i * 4 + j]
				c[i].a = 1.0 if in_ > 0.5 else 0.0
		var idx := PackedInt32Array(); idx.resize(int(d.f[1]))
		var z := int(d.f[0])
		for i in idx.size(): idx[i] = b.decode_u16(z + i * 2)
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = p
		arr[Mesh.ARRAY_NORMAL] = nn
		arr[Mesh.ARRAY_TEX_UV] = uv
		arr[Mesh.ARRAY_COLOR] = c
		arr[Mesh.ARRAY_BONES] = bo
		arr[Mesh.ARRAY_WEIGHTS] = w
		arr[Mesh.ARRAY_INDEX] = idx
		var m := ArrayMesh.new()
		var far := {}                         # lighter versions, for further away and for the mirror in the wet
		for l: Array in d.get("lod", []):
			var li := PackedInt32Array(); li.resize(int(l[1]))
			for i in li.size(): li[i] = b.decode_u16(int(l[0]) + i * 2)
			far[float(l[2])] = li
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], far)
		out.mesh.append([d.kind, d.get("tex", ""), m])
	made[who] = out
	return out
# paint: colours for this one, over those in the file: {coat, legs, trim, sash, tint (clothes), tone}
func build(who: String, paint := {}) -> void:
	var it := load_(who)
	info = it.info
	add_child(skel)
	var bind := Skin.new()
	var at: Array[Vector3] = []
	for k: int in info.bones.size():
		var j: Array = info.joints[k]
		var up := int(info.bones[k][1])
		at.append(Vector3(j[0], j[1], j[2]))
		skel.add_bone(info.bones[k][0])
		index[info.bones[k][0]] = k
		if up >= 0: skel.set_bone_parent(k, up)
		var rest := Transform3D(Basis(), at[k] - (at[up] if up >= 0 else Vector3.ZERO))
		skel.set_bone_rest(k, rest)
		skel.set_bone_pose_position(k, rest.origin)
		bind.add_bind(k, Transform3D(Basis(), -at[k]))
	var look: Dictionary = info.look.duplicate()
	look.merge(paint, true)
	for m: Array in it.mesh:
		var kind: String = m[0]
		var mat := ShaderMaterial.new()
		mat.shader = SH[{shoes = "cloth", hat = "cloth", vest = "cloth", curls = "curls"}.get(kind, kind)]
		var dark := Color(0.022, 0.017, 0.015).lerp(Color(0.40, 0.26, 0.13), float(look.get("dye", 0.0))).lerp(Color(0.55, 0.55, 0.56), float(look.get("grey", 0.0)))
		match kind:
			"skin":
				mat.set_shader_parameter("photo", picture("skin_" + m[1]))
				mat.set_shader_parameter("tone", float(look.get("tone", 1.0)))
				mat.set_shader_parameter("beard", float(look.get("beard", 0.0)))
				mat.set_shader_parameter("stubble", float(look.get("stubble", 0.0)))
				mat.set_shader_parameter("scalp", float(look.get("scalp", 0.0)))
				mat.set_shader_parameter("hair_tint", dark)
				mat.set_shader_parameter("under", 1.0)
				mat.set_shader_parameter("vest", Color(0.05, 0.05, 0.06) if who == "cass" else Color(0.55, 0.54, 0.52))
			"cloth", "shoes", "hat":
				mat.set_shader_parameter("photo", picture(m[1]))
				mat.set_shader_parameter("tint", look.get("tint" if kind == "cloth" else kind, Color.WHITE))
				mat.set_shader_parameter("rough", 0.86 if kind == "cloth" else 0.45)
			"vest":
				mat.set_shader_parameter("plain", true)
				mat.set_shader_parameter("tint", look.get("vest", Color("ef6a1f")))
				mat.set_shader_parameter("rough", 0.42)
			"curls": mat.set_shader_parameter("tint", Color(0.030, 0.022, 0.018))
			"hair", "brows":
				mat.set_shader_parameter("strands", picture(m[1] if kind == "hair" else "brows"))
				mat.set_shader_parameter("tint", dark)
			"eyes": mat.set_shader_parameter("photo", picture("eyes_" + str(look.get("eyes", "brown"))))
		var o := MeshInstance3D.new()
		o.mesh = m[2]
		o.material_override = mat
		o.skin = bind
		skel.add_child(o)
		o.skeleton = NodePath("..")
		o.extra_cull_margin = 0.6
		if kind in ["eyes", "brows"]: o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mats[kind] = mat
		meshes[kind] = o
	for s: String in ["l", "r"]:
		var row := (at[index["f21_" + s]] - at[index["f51_" + s]]).normalized()
		for f in 5:                 # every finger bends about its own hinge
			var j: Array = info.tips["f%d3_%s" % [f + 1, s]]
			var a := at[index["f%d1_%s" % [f + 1, s]]]
			var tip := Vector3(j[0], j[1], j[2])
			var along := (tip - a).normalized()
			var hinge := along.cross(row).cross(along).normalized() * (1.0 if s == "r" else -1.0)
			if f == 0:              # the thumb goes to where the bent first two fingers will be
				var out := (at[index["f31_" + s]] - at[index["hand_" + s]]).normalized()
				var inside := out.cross(row).normalized() * (1.0 if s == "l" else -1.0)
				if inside.dot(tip - at[index["f31_" + s]]) < 0.0: inside = -inside
				hinge = along.cross((at[index["f21_" + s]] + at[index["f31_" + s]]) * 0.5 + inside * 0.046 + out * 0.012 - a).normalized()
			for k in 3: fingers[s].append([index["f%d%d_%s" % [f + 1, k + 1, s]], hinge, along, f, k])
		twist[s] = [index["lowtwist_" + s], index["hand_" + s], (at[index["hand_" + s]] - at[index["lowerarm_" + s]]).normalized()]
# After the body has its pose: forearms follow the hands, fingers close.
func finish() -> void:
	for s: String in ["l", "r"]:
		var t: Array = twist[s]
		var q := skel.get_bone_pose_rotation(t[1])
		var along: Vector3 = t[2]
		var part := Vector3(q.x, q.y, q.z).dot(along)
		var roll := 2.0 * atan2(part, q.w)
		skel.set_bone_pose_rotation(t[0], Quaternion(along, wrapf(roll, -PI, PI) * 0.55))
		if absf(_fist[s] - fist[s]) < 0.01: continue
		_fist[s] = fist[s]
		for f: Array in fingers[s]:
			var a: float = fist[s]
			var way: Vector3 = f[1]
			if f[3] == 0:         # the thumb comes round in front of the closed fingers
				skel.set_bone_pose_rotation(f[0], Quaternion(way, [0.42, 0.35, 0.45][f[4]] * a))
			else: skel.set_bone_pose_rotation(f[0], Quaternion(way, lerpf([0.12, 0.18, 0.12][f[4]], [1.38, 1.62, 0.9][f[4]], a)))
# A take that plays back wears the colour of its track, like light on the edge of a tape.
func echo(tone: Color, much: float) -> void: for k: String in mats: if k != "eyes" and k != "brows": mats[k].set_shader_parameter("echo", Vector4(tone.r, tone.g, tone.b, much))
func thin(much: float) -> void: for k: String in mats: mats[k].set_shader_parameter("fade", much)
func light(six: PackedVector3Array) -> void: for k: String in mats: mats[k].set_shader_parameter("cube", six)
