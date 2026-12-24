extends SceneTree
# Takes the pictures of everything in the closet (app/wardrobe.gd), each piece
# by itself: app/closet.png. Needs a screen:
#   godot --path app --script ../tools/art/closet.gd
func _initialize(): go.call_deferred()

func go():
	var P = load("res://persona.gd")
	var W = load("res://wardrobe.gd")
	var B = load("res://booth.gd")
	root.content_scale_mode = 0
	root.size = Vector2i(W.PIC * 2, W.PIC * 2)
	root.transparent_bg = true
	root.msaa_3d = Viewport.MSAA_4X
	var cam := Camera3D.new()
	B.stage(root, cam)
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	var count := 0
	for rack in W.ORDER: count += W.pieces(rack).size()
	var sheet := Image.create(W.WIDE * W.PIC, ceili(count / float(W.WIDE)) * W.PIC, false, Image.FORMAT_RGBA8)
	for rack in W.ORDER:
		for i in W.pieces(rack).size():
			if W.pieces(rack)[i][0] == "Nothing": continue
			var d = P.new()
			root.add_child(d)
			d.look = P.FIRST.duplicate()
			d.look[P.HAIR] = 0
			W.put_on(d.look, rack, i)
			d.wide = Vector3(0.44, 0.42, 0.42)
			var flesh: Color = d.ink(P.SKIN)
			var top: Color = d.ink(P.TOP_INK)
			var trim: Color = d.ink(P.TRIM)
			var kind: int = d.look[P.TOP]
			var puff := 0.05 if kind == 6 else 0.02 if kind in [1, 2, 5, 9, 10, 11, 12] else 0.0
			match rack:
				"tops":
					d.trunk(kind, 1.0, 1.0, puff, flesh, top, trim)
					d.arms(1.0, flesh, top, trim, kind)
				"legs": d.legs(1.0)
				"shoes":
					d.shoe(Vector3(-0.115, 0.09, 0.0), -1.0)
					d.shoe(Vector3(0.115, 0.09, 0.0), 1.0)
				"hats": d.hat()
				"eyewear": d.glasses()
				"extra":
					if d.look[P.EXTRA] in [2, 6]:
						for s in [-1.0, 1.0]: d.fist(Vector3(0.13 * s, 0, 0), Vector3.UP, s, flesh, 0)
					elif d.look[P.EXTRA] == 3: d.pad()
					else: d.extra(1.0, puff, top, trim)
			var skins: Array = d.stuff.keys().filter(func (q): return q.begins_with("skin")).map(func (q): return d.stuff[q])
			if rack == "legs":
				# Without the shoes, which legs() puts on as well.
				var with: int = d.get_child_count()
				d.shoe(Vector3.ZERO, 1.0)
				var each: int = d.get_child_count() - with
				for c in d.get_children().slice(with): c.free()
				var half := int((with - 1) / 2.0)
				for q in [half - each, with - 1 - each]:
					for c in d.get_children().slice(q, q + each): c.hide()
			var all := AABB()
			for c in d.get_children():
				if c.material_override in skins: c.hide()
				if not c.visible: continue
				var box: AABB = c.transform * c.mesh.get_aabb()
				all = box if all.size == Vector3.ZERO else all.merge(box)
			var mid := all.get_center()
			cam.size = maxf(all.size.x, all.size.y + all.size.z * 0.25) * 1.08
			cam.look_at_from_position(mid + {"shoes": Vector3(1.6, 1.5, 3.4), "hats": Vector3(-0.8, 0.5, 4.0), "extra": Vector3(0, 0.9, 4.0)}.get(rack, Vector3(0, 0.45, 4.0)), mid)
			if rack == "shoes": cam.size *= 1.08
			if d.look[P.EXTRA] == 4: cam.look_at_from_position(mid + Vector3(1.4, 0.6, -4.0), mid)
			for q in 3: await process_frame
			var shot := root.get_texture().get_image()
			shot.convert(Image.FORMAT_RGBA8)
			shot.resize(W.PIC, W.PIC, Image.INTERPOLATE_LANCZOS)
			sheet.blit_rect(shot, Rect2i(0, 0, W.PIC, W.PIC), Vector2i(W.picture(rack, i).position))
			d.free()
	sheet.save_png("res://closet.png")
	quit()
