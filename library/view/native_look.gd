extends SceneTree
# Pictures of a full character, the old way (22 bones) beside the new one.
#   godot --path library -s view/native_look.gd -- hero.glb OUT-FOLDER movement second [movement second ...]
const Native := preload("../play/native.gd")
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
