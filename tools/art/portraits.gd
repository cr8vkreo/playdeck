extends SceneTree
# Studio shots of the fighters on a clear background, for the game covers and
# the launcher's profile pictures (tools/art/covers.py puts them together).
#   godot --path games/ringside -s ../../tools/art/portraits.gd    (OUT=folder, ONLY=names)
const REST=[Vector3.ZERO,-1,0]
# name: picks, button for the blue corner, body/power, frames in, which corner,
# camera from (forward, up, across), look at, lens, lights [key, rim, fill]
const SHOTS := {
	brass=[[0,2],1,0,7,0,Vector3(2.5,1.15,0.75),Vector3(0.12,1.28,0.05),30,["fff0d8","ffb45a","7c5a9c"]],
	kite=[[2,0],0,0,0,0,Vector3(2.6,1.35,-0.9),Vector3(0,1.36,0),25,["ffe2bc","ff9a4a","6a5fae"]],
	darius=[[16,6],-1,0,0,0,Vector3(2.5,1.1,0.55),Vector3(0,1.42,0),31,["dfe6ff","19e0ff","ff3fae"]],
	crown=[[6,16],-1,0,0,0,Vector3(2.4,1.5,-0.8),Vector3(0,1.55,0),17,["c9b8ff","ff3fae","19c8ff"]],
	shark=[[17,16],-1,0,0,0,Vector3(2.5,1.25,-0.75),Vector3(0,1.4,0),24,["e6dcff","ff5ac0","19c8ff"]],
	anvil=[[13,0],3,0,7,0,Vector3(2.4,1.0,0.75),Vector3(0.05,1.3,-0.1),40,["ffe2bc","ff8a3a","5a4a8e"]]}
var room := SubViewport.new()
var cam := Camera3D.new()
var lamps := []
func _initialize(): run.call_deferred()
func run():
	room.size = Vector2i(1100, 1400)
	room.own_world_3d = true
	room.transparent_bg = true
	room.msaa_3d = Viewport.MSAA_4X
	room.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(room)
	room.add_child(cam)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0, 0, 0, 0)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("8f9ac8")
	env.ambient_light_energy = 0.32
	cam.environment = env
	for i in 3:
		var l := DirectionalLight3D.new()
		room.add_child(l)
		lamps.append(l)
	for id in SHOTS:
		if OS.get_environment("ONLY") != "" and not id in OS.get_environment("ONLY").split(","): continue
		await take(id, SHOTS[id])
	quit()

func take(id, s):
	var r = load("res://Ring.tscn").instantiate()
	r.circuit.path = ""
	root.add_child(r)
	r.set_physics_process(false)
	await process_frame
	r.circuit.picks = s[0]
	r.start_match(2, false)
	r.scenes.clear()
	r.show_ticks = 0
	r.card.shown = false
	r.active = true
	r.a.position = Vector3(-0.95, 0, 0)
	r.b.position = Vector3(0.95, 0, 0)
	for f in [r.a, r.b]: f.get_child(0).plant(f)
	for i in 24:
		r.simulate(REST, REST)
		r.present()
	for i in s[3]:
		r.simulate([Vector3.ZERO, s[1] if i == 0 else -1, s[2]], REST)
		r.present()
	var f = [r.a, r.b][s[4]]
	f.reparent(room, false)
	f.position = Vector3.ZERO
	f.rotation = Vector3.ZERO
	var m = f.get_child(0)
	m.smear.visible = false
	for q in m.shadow_nodes: q.visible = false
	for i in 3:
		lamps[i].light_color = Color(s[8][i])
		lamps[i].light_energy = [1.7, 2.4, 0.9][i]
		var from: Vector3 = [Vector3(1.6, 1.5, signf(s[5].z)*1.4), Vector3(-1.5, 0.9, -signf(s[5].z)*1.0), Vector3(-0.6, 0.2, signf(s[5].z)*1.6)][i]
		lamps[i].look_at_from_position(from, Vector3.ZERO)
	cam.fov = s[7]
	cam.position = s[5]
	cam.look_at(s[6])
	r.visible = false
	for i in 4: await process_frame
	await RenderingServer.frame_post_draw
	room.get_texture().get_image().save_png(OS.get_environment("OUT") + "/cover_" + id + ".png")
	f.queue_free()
	r.queue_free()
	await process_frame
