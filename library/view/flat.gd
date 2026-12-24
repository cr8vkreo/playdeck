extends SceneTree
# Side view: godot --path . -s view/flat.gd      OUT=picture.png
const Flat := preload("res://play/flat.gd")
const M := preload("res://play/moves.gd")
func _initialize() -> void: go.call_deferred()
func go() -> void:
	for f in DirAccess.get_files_at("res://moves"): M.open("res://moves/" + f)
	root.size = Vector2i(1800, 720)
	var back := ColorRect.new(); back.color = Color("7f93a8"); back.size = root.size; root.add_child(back)
	var list := [["run", .15], ["sprint", .3], ["box_cross", .3], ["box_upper_rear", .45], ["karate_round", .45], ["kick_jump_run", .7], ["sword_heavy_combo", .55], ["jump_air", .2], ["backflip", .7], ["dribble_walk", .4], ["up_back_fast", .7], ["crouch_walk", .3], ["hurt_chest", .2], ["ladder_up", .4], ["dance_break", .9], ["guard_slide", .3]]
	for i in list.size():
		var b := Flat.new(); b.position = Vector2(130 + (i % 8) * 220, 320 + (i / 8) * 350); b.size = 130; b.left = i % 8 > 5; root.add_child(b)
		if i == 6: b.thing = [[-.1, .06, .02, Color("4a2e1c")], [.08, .95, .022, Color("c9d2da")]]
		b.actor.play(list[i][0]); for k in int(float(list[i][1]) * 60): b.step(1.0 / 60)
	for k in 3: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OS.get_environment("OUT")); quit()
