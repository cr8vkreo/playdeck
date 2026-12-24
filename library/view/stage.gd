extends SceneTree
# Films a scene, frame by frame: OUT=folder/ PLAY=name godot --path library
# -s res://view/stage.gd   (see film.sh)
const Moves := preload("../play/moves.gd")
const Scenes := preload("scenes.gd")
var cam := Camera3D.new()
func _init() -> void:
	for f in DirAccess.get_files_at("res://moves"): Moves.open("res://moves/" + f)
	_go.call_deferred()
func _go() -> void:
	var world := Node3D.new()
	root.add_child(world)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color("#8b97a8")
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("#a9b4c8")
	e.ambient_light_energy = 0.5
	e.fog_enabled = true
	e.fog_light_color = Color("#8b97a8")
	e.fog_density = 0.016
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.environment = e
	world.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.85, float(OS.get_environment("SUN")) if OS.has_environment("SUN") else 0.7, 0)
	sun.light_energy = 1.15
	sun.light_color = Color("#ffe9cc")
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 30.0
	world.add_child(sun)
	var floor := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(120, 120)
	floor.mesh = pm
	var fm := StandardMaterial3D.new()
	var im := Image.create_empty(128, 128, false, Image.FORMAT_RGB8)
	for y in 128: for x in 128: im.set_pixel(x, y, Color("#5b5f58") * (0.93 if (x / 64 + y / 64) % 2 else 1.0) if x % 64 > 0 and y % 64 > 0 else Color("#454a45"))
	im.generate_mipmaps()
	fm.albedo_texture = ImageTexture.create_from_image(im)
	fm.uv1_scale = Vector3(60, 60, 60)
	fm.roughness = 0.95
	floor.material_override = fm
	world.add_child(floor)
	cam.fov = 42
	world.add_child(cam)
	var s := Scenes.new()
	s.world = world
	s.cam = cam
	var name := OS.get_environment("PLAY")
	s.call(name)
	var out := OS.get_environment("OUT")
	var every := maxi(1, int(OS.get_environment("EVERY")))
	var n := 0
	while n < s.frames:
		s.each(1.0 / 30.0, n)
		await process_frame
		if n % every == 0:
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_jpg("%s%04d.jpg" % [out, n / every], 0.92)
		n += 1
	quit()
