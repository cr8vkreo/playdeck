extends Node
# Small pictures of everybody, taken once in a little studio.
const Person = preload("person.gd")
const People = preload("people.gd")
const SIZE := Vector2i(320, 400)
static var made := {}
var line: Array = []
var room: SubViewport
var age := 0
var who := ""
func _ready(): line = People.ORDER.filter(func (q): return not made.has(q)); set_process(DisplayServer.get_name() != "headless")
func _process(_d):
	if room == null:
		if line.is_empty(): set_process(false); return
		who = line.pop_front(); age = 0; var k: Dictionary = People.ALL[who]; room = SubViewport.new(); room.size = SIZE; room.own_world_3d = true; room.transparent_bg = true; room.msaa_3d = Viewport.MSAA_4X; room.render_target_update_mode = SubViewport.UPDATE_ALWAYS; add_child(room)
		var p := Person.new(); room.add_child(p); p.build(who); var q: Dictionary = k.look; p.dress({main = Color("202329"), trim = Color("f0b429"), shorts = Color("202329"), ink = Color("f4f1e8"), crew = 2}, k.number, {shoe = Color(q.shoe), lace = Color(q.lace), sole = Color(q.sole), sleeve = q.sleeve, sleeve_tint = Color(0.05, 0.05, 0.06), sock = Color.WHITE})
		p.skel.set_bone_pose_rotation(p.index.head, Quaternion(Vector3.UP, 0.10) * Quaternion(Vector3.RIGHT, -0.04)); for s in ["L", "R"]: p.skel.set_bone_pose_rotation(p.index["arm" + s], Quaternion(Vector3(0, 0, 1), -0.62 if s == "L" else 0.62))
		var env := WorldEnvironment.new(); var e := Environment.new(); env.environment = e; e.background_mode = Environment.BG_COLOR; e.background_color = Color(0, 0, 0, 0); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(0.62, 0.68, 0.9); e.ambient_light_energy = 0.42; e.tonemap_mode = Environment.TONE_MAPPER_FILMIC; e.tonemap_white = 2.4; room.add_child(env)
		for l in [[Vector3(-0.45, 0.65, 0), Color(1, 0.90, 0.78), 1.7], [Vector3(-0.2, -2.3, 0), Color(0.4, 0.8, 1.0), 1.5], [Vector3(-0.1, 2.5, 0), Color(1.0, 0.45, 0.2), 1.0]]: var d := DirectionalLight3D.new(); d.rotation = l[0]; d.light_color = l[1]; d.light_energy = l[2]; room.add_child(d)
		var head: Vector3 = p.joints[p.index.head]; var cam := Camera3D.new(); cam.fov = 20; room.add_child(cam); cam.look_at_from_position(head + Vector3(0.30, 0.02, 1.85), head + Vector3(0, -0.055, 0)); cam.current = true; return
	age += 1
	if age < 4: return
	var img := room.get_texture().get_image()
	if img and not img.is_empty(): img.generate_mipmaps(); made[who] = ImageTexture.create_from_image(img)
	room.queue_free(); room = null
