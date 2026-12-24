extends SceneTree
# Takes the small pictures of the avatar's keepsakes: app/keeps.png, seven to a
# row. Needs a screen: godot --path app --script ../tools/art/keeps.gd
func _initialize(): go.call_deferred()

func go():
	var P = load("res://persona.gd")
	var K = load("res://keepsakes.gd")
	var B = load("res://booth.gd")
	const SIZE := 144
	root.content_scale_mode = 0
	root.size = Vector2i(SIZE * 2, SIZE * 2)
	root.transparent_bg = true
	root.msaa_3d = Viewport.MSAA_4X
	var cam := Camera3D.new()
	B.stage(root, cam)
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	var sheet := Image.create(SIZE * 7, SIZE * 2, false, Image.FORMAT_RGBA8)
	for row in 2:
		for i in 7:
			var doll = P.new()
			root.add_child(doll)
			doll.look = P.FIRST.duplicate()
			if row == 0: K.worn(doll, i + 1, 1.0, 1.0, 0.0)
			else: K.beside(doll, i + 1)
			var all := AABB()
			for c in doll.get_children():
				var box: AABB = c.transform * c.mesh.get_aabb()
				all = box if all.size == Vector3.ZERO else all.merge(box)
			var mid := all.get_center()
			cam.size = maxf(all.size.x * 0.97 + all.size.z * 0.2, all.size.y + all.size.z * 0.12) * 1.06
			cam.look_at_from_position(mid + Vector3(-0.6, 0.45, 4.0) if row else mid + Vector3(0.0, 0.5, 4.0), mid)
			for q in 4: await process_frame
			var shot := root.get_texture().get_image()
			shot.convert(Image.FORMAT_RGBA8)
			shot.resize(SIZE, SIZE, Image.INTERPOLATE_LANCZOS)
			sheet.blit_rect(shot, Rect2i(0, 0, SIZE, SIZE), Vector2i(i * SIZE, row * SIZE))
			doll.free()
	sheet.save_png("res://keeps.png")
	quit()
