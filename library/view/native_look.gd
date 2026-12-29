extends SceneTree
# Pictures of a full character, the old way (22 bones) beside the new one.
#   godot --path library -s view/native_look.gd -- hero.glb OUT-FOLDER movement second [movement second ...]
#   ... -- hero.glb OUT-FOLDER beside movement=ITS-FILE.fbx [...]
# draws the skeleton of the file, as Godot alone plays it, beside the character at eight moments; left is blue, right red.
const Native := preload("../play/native.gd")
const Check := preload("native.gd")
const LINES := [["pelvis", "spine_01"], ["spine_01", "spine_03"], ["spine_03", "neck_01"], ["neck_01", "Head"], ["neck_01", "upperarm"], ["upperarm", "lowerarm"], ["lowerarm", "hand"], ["hand", "middle_01"], ["pelvis", "thigh"], ["thigh", "calf"], ["calf", "foot"], ["foot", "ball"]]
func _initialize() -> void: go.call_deferred()
func go() -> void:
	var a := OS.get_cmdline_user_args()
	root.size = Vector2i(1200, 640)
	var top := Node3D.new()
	root.add_child(top)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.9, PI + 0.5, 0)
	sun.shadow_enabled = true
	top.add_child(sun)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.32, 0.35, 0.40)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.6, 0.65, 0.75)
	env.environment.ambient_light_energy = 0.3
	top.add_child(env)
	var cam := Camera3D.new()
	top.add_child(cam)
	cam.fov = 32
	if a[2] == "beside":
		await beside(a, top, cam)
		return
	var two: Array[Native] = []
	for i in 2:
		var b := Native.new()
		top.add_child(b)
		b.open(a[0])
		b.position.x = 0.45 - 0.9 * i
		for m: MeshInstance3D in b.find_children("*", "MeshInstance3D", true, false):
			var skin := StandardMaterial3D.new()
			skin.albedo_color = [Color(0.75, 0.42, 0.36), Color(0.40, 0.66, 0.46)][i]      # red as it was, green in full
			skin.roughness = 0.7
			m.material_override = skin
		two.append(b)
	two[0].acts = {}                      # knows nothing in full: hands as they were until now
	for i in two[0]._ex.size(): two[0]._ex_ease[i] = two[0].bones.get_bone_rest(two[0]._ex[i]).basis.get_rotation_quaternion()
	for n in range(2, a.size() - 1, 2):
		for b in two:
			b.actor.play(a[n], {from = float(a[n + 1]), rate = 0.0, again = true, join = 0.0001})
			for i in 30: b.step(1.0 / 60.0)
		for close in [false, true]:       # one after the other from the same side, then put together
			var both := Image.create_empty(1200, 640, false, Image.FORMAT_RGB8)
			for i in 2:
				for j in 2: two[j].visible = i == j
				var b := two[i]
				var h := b.actor.spot(13, Vector3(-0.09, 0, 0)) if close else b.global_position + Vector3(0, 0.95, 0)
				cam.position = h + (Vector3(0.62, 0.12, -0.42) if close else Vector3(0, 0.1, -4.2))
				cam.look_at(h)
				for f in 4: await process_frame
				var im := root.get_texture().get_image()
				im.convert(Image.FORMAT_RGB8)
				both.blit_rect(im, Rect2i(im.get_width() / 2 - 300, 0, 600, 640), Vector2i(600 * i, 0))
			both.save_png("%s/%s%s.png" % [a[1], a[n], "_hand" if close else ""])
	quit()
func beside(a: PackedStringArray, top: Node3D, cam: Camera3D) -> void:
	root.size = Vector2i(1200, 640)
	var b := Native.new()
	top.add_child(b)
	b.open(a[0])
	b.actor.firm = false
	var floor_ := MeshInstance3D.new()
	floor_.mesh = PlaneMesh.new()
	floor_.mesh.size = Vector2(6, 6)
	var grey := StandardMaterial3D.new()
	grey.albedo_color = Color(0.45, 0.47, 0.50)
	floor_.material_override = grey
	top.add_child(floor_)
	var paint: Array[StandardMaterial3D] = []
	for c: Color in [Color(0.9, 0.85, 0.5), Color(0.2, 0.45, 1.0), Color(1.0, 0.25, 0.2), Color(0.80, 0.78, 0.74)]:
		var m := StandardMaterial3D.new()
		m.albedo_color = c
		paint.append(m)
	for m: MeshInstance3D in b.find_children("*", "MeshInstance3D", true, false): m.material_override = paint[3]
	var sticks := Node3D.new()
	top.add_child(sticks)
	var dots: Array[MeshInstance3D] = []      # on the character's own wrists: blue left, red right
	for i in 2:
		var d := MeshInstance3D.new()
		d.mesh = SphereMesh.new()
		d.mesh.radius = 0.055
		d.mesh.height = 0.11
		d.material_override = paint[1 + i]
		top.add_child(d)
		dots.append(d)
	for s in a.slice(3):
		var k := s.get_slice("=", 0)
		var src := Check.load_source(s.get_slice("=", 1), self)
		src.top.visible = false
		var long := Native.Moves.length(k)
		b.actor.play(k, {again = true, from = 0.0, join = 0.0001})
		var theirs := []
		var ours := []
		for i in 8:
			theirs.append(src.at(src.long - long + long * i / 8.0))
			ours.append(Check.hers(b, k, long * i / 8.0))
		var q := Check.quarter(theirs, ours) + PI
		var all := Image.create_empty(1200, 1280, false, Image.FORMAT_RGB8)
		for i in 8:
			b.rotation = Vector3.ZERO
			Check.hers(b, k, long * i / 8.0)
			var yaw := Native.Moves.path_at(k, long * i / 8.0, false).z
			b.rotation.y = yaw
			var mid: Vector3 = b.bones.global_transform * b.bones.get_bone_global_pose(b.bones.find_bone(b.known.pelvis)).origin - b.position
			b.position = Vector3(0.62 - mid.x, 0, -mid.z)
			for j in 2: dots[j].position = b.bones.global_transform * b.bones.get_bone_global_pose(b.bones.find_bone(b.known[["hand_l", "hand_r"][j]])).origin
			var p: Dictionary = theirs[i]
			var from: Vector3 = p.pelvis.rotated(Vector3.UP, q)
			for n in sticks.get_children(): n.free()
			for l: Array in LINES: for w in ["", "_l", "_r"]:
				var x: String = l[0] if p.has(l[0]) else l[0] + w
				var y: String = l[1] if p.has(l[1]) else l[1] + w
				if not p.has(x) or not p.has(y) or (w != "" and p.has(l[1])) : continue
				var u: Vector3 = p[x].rotated(Vector3.UP, q) - from * Vector3(1, 0, 1) - Vector3(0.62, 0, 0)
				var v: Vector3 = p[y].rotated(Vector3.UP, q) - from * Vector3(1, 0, 1) - Vector3(0.62, 0, 0)
				if u.distance_to(v) < 0.005: continue
				var m := MeshInstance3D.new()
				m.mesh = CylinderMesh.new()
				m.mesh.top_radius = 0.018
				m.mesh.bottom_radius = 0.03
				m.mesh.height = u.distance_to(v)
				m.material_override = paint[{"": 0, "_l": 1, "_r": 2}[w]]
				m.transform = Transform3D(Basis(Quaternion(Vector3.UP, (v - u).normalized())), (u + v) * 0.5)
				sticks.add_child(m)
			cam.position = Vector3(-1.3, 1.25, -4.9)
			cam.look_at(Vector3(0, 0.92, 0))
			for f in 4: await process_frame
			var im := root.get_texture().get_image()
			im.convert(Image.FORMAT_RGB8)
			im = im.get_region(Rect2i(im.get_width() / 2 - 300, 0, 600, 640))
			im.resize(300, 320, Image.INTERPOLATE_LANCZOS)
			all.blit_rect(im, Rect2i(0, 0, 300, 320), Vector2i(300 * (i % 4), 320 * (i / 4)))
		all.crop(1200, 640)
		all.save_png("%s/%s.png" % [a[1], k])
		src.top.free()
	quit()
