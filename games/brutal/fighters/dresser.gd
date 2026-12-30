extends RefCounted
# What both fighters share: comic material, ink line, second colours, glow, faces, swinging parts.
const COMIC := preload("comic.gdshader")
const INK := preload("ink.gdshader")

static func picture(path: String) -> Texture2D:
	var i := Image.new()
	if i.load_jpg_from_buffer(FileAccess.get_file_as_bytes(path)) != OK: push_error("no picture " + path); return null
	i.generate_mipmaps()
	return ImageTexture.create_from_image(i)

static func meshes(body: Node) -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	for m: MeshInstance3D in body.find_children("*", "MeshInstance3D", true, false): out.append(m)
	return out

static func paint(body: Node3D, folder: String, look: Dictionary, second: Dictionary) -> void:
	var m := ShaderMaterial.new(); m.shader = COMIC
	var ink := ShaderMaterial.new(); ink.shader = INK
	m.next_pass = ink
	m.set_shader_parameter("mask_map", picture(folder + "/mask.jpg"))
	body.set_meta("material", m); body.set_meta("folder", folder); body.set_meta("looks", [look, second])
	for q in meshes(body):
		for s in q.mesh.get_surface_count(): q.set_surface_override_material(s, m)
		q.extra_cull_margin = 1.0
	coat(body, 0)

static func coat(body: Node3D, number: int) -> void:
	var m: ShaderMaterial = body.get_meta("material")
	var n := clampi(number, 0, 1)
	m.set_shader_parameter("color_map", picture("%s/color%d.jpg" % [body.get_meta("folder"), n]))
	var look: Dictionary = (body.get_meta("looks") as Array)[n]
	for k: String in look: m.set_shader_parameter(k, look[k])
	body.set_meta("coat", n)

# A number of the comic shader: power, flash, dark, clock, rim ...
static func put(body: Node3D, key: String, value: Variant) -> void: (body.get_meta("material") as ShaderMaterial).set_shader_parameter(key, value)

# Faces: shout, hurt, blink and one or two of their own. "" is calm. amount 0..1
static func face(body: Node3D, name: String, amount := 1.0) -> void:
	for q in meshes(body):
		for i in q.get_blend_shape_count():
			var k := str((q.mesh as ArrayMesh).get_blend_shape_name(i))
			if k == "slide": continue
			q.set_blend_shape_value(i, amount if k == name else 0.0)

static func shape(body: Node3D, name: String, amount: float) -> void:
	for q in meshes(body):
		var i := q.find_blend_shape_by_name(name)
		if i >= 0: q.set_blend_shape_value(i, amount)

# Chains that swing by themselves: [first bone, last bone, stiffness, drag, gravity, radius]
static func swing(skeleton: Skeleton3D, chains: Array, balls: Array) -> SpringBoneSimulator3D:
	var s := SpringBoneSimulator3D.new(); s.name = "Swing"
	skeleton.add_child(s)
	s.setting_count = chains.size()
	for i in chains.size():
		var c: Array = chains[i]
		s.set_root_bone_name(i, c[0]); s.set_end_bone_name(i, c[1])
		s.set_extend_end_bone(i, true); s.set_end_bone_length(i, 0.12)
		s.set_stiffness(i, c[2]); s.set_drag(i, c[3]); s.set_gravity(i, c[4]); s.set_radius(i, c[5])
		s.set_enable_all_child_collisions(i, true)
	for b: Array in balls:     # [bone, radius, height, place]
		var k := SpringBoneCollisionCapsule3D.new(); k.radius = b[1]; k.height = b[2]
		s.add_child(k); k.bone_name = b[0]; k.position_offset = b[3]
	return s

# A looping effect on a bone (the burning end of the braid). It stays upright because fire rises.
static func flame(body: Node3D, skeleton: Skeleton3D, bone: String, place: Vector3) -> void:
	var a := BoneAttachment3D.new(); skeleton.add_child(a); a.bone_name = bone
	var f: Node3D = preload("../fx/fx.gd").make("wick"); a.add_child(f); f.position = place
	f.set_meta("upright", true); body.set_meta("flame", f)

# Hitstop: glow, flame and swinging parts stand still. Call with false to go on.
static func freeze(body: Node3D, still: bool) -> void:
	if body.has_meta("flame"): (body.get_meta("flame") as Node3D).set("speed", 0.0 if still else 1.0)
	for s: SpringBoneSimulator3D in body.find_children("*", "SpringBoneSimulator3D", true, false): s.active = not still
