extends Node
# Pictures of the fighters, taken by the game itself from fighters/<id>/body.glb in a real pose from anim/. Never drawn.
#   of(id, coat, kind) -> Texture2D or null while it is not ready yet.   kind: "face" (small, for the bars) or "full" (pages).
# A fighters/<id>/face.jpg from the artist is taken instead of "face" when it exists.
const SIZE := {face = Vector2i(320, 300), full = Vector2i(900, 1000)}
# pose, second, how much it is turned, where the camera looks and how much height it sees (parts of the body height; a face is looked for at the head bone)
const POSE := {thunder = {face = ["idle", 0.2, 0.55, -0.045, 0.32], full = ["idle", 0.2, 0.5, 0.47, 1.16]}, ninja = {face = ["idle", 0.2, 0.6, 0.02, 0.32], full = ["idle", 0.2, 0.5, 0.475, 1.12]}}
var made := {}
var queue: Array = []
var room: SubViewport; var age := -1
var body: Node3D; var body_of := ""          # the one that stands in front of the camera: it stays for its other pictures

func of(id: String, coat := 0, kind := "full") -> Texture2D:
	var tag := "%s %d %s" % [id, coat, kind]
	if not made.has(tag):
		made[tag] = null
		var own := "res://fighters/%s/face.jpg" % id
		if kind == "face" and coat == 0 and FileAccess.file_exists(own):
			var i := Image.new()
			if i.load_jpg_from_buffer(FileAccess.get_file_as_bytes(own)) == OK: i.generate_mipmaps(); made[tag] = ImageTexture.create_from_image(i); return made[tag]
		if DisplayServer.get_name() != "headless": queue.append([tag, id, coat, kind])
	return made[tag]
func _process(_dt: float) -> void:
	if queue.is_empty(): return
	if age < 0:
		if build(queue[0][1], queue[0][2], queue[0][3]): age = 0
		else: tidy(); queue.pop_front()
		return
	age += 1
	if age < 4: return
	var im := room.get_texture().get_image()
	if im and not im.is_empty(): im.generate_mipmaps(); made[queue[0][0]] = ImageTexture.create_from_image(im)
	queue.pop_front(); age = -1
	if queue.is_empty() or queue[0][1] != body_of: tidy()
func tidy() -> void:
	if room: room.queue_free()
	room = null; body = null; body_of = ""
# All pictures of these fighters, one after the other, so that no page has to wait later.
func prepare(ids: Array) -> void: for id: String in ids: for coat in 2: for kind: String in ["full", "face"]: of(id, coat, kind)

func build(id: String, coat: int, kind: String) -> bool:
	if body_of != id and not load_body(id): return false
	var dress := "res://fighters/%s/dress.gd" % id
	if ResourceLoader.exists(dress): (load(dress) as Script).coat(body, coat)
	var p: Array = POSE.get(id, POSE.thunder)[kind]; var tall: float = preload("kit.gd").file(id).get("height", 1800) / 1000.0; var bones := body.find_children("*", "Skeleton3D", true, false)
	if not bones.is_empty(): pose(body, bones[0], id, p[0], p[1])
	body.rotation.y = p[2]; var look := Vector3(0, tall * p[3], 0)
	if kind == "face" and not bones.is_empty() and bones[0].find_bone("Head") >= 0:
		bones[0].force_update_all_bone_transforms(); look = body.transform * (above(bones[0], body) * bones[0].get_bone_global_pose(bones[0].find_bone("Head")).origin) + Vector3(0, tall * (p[3] + 0.03), 0)
	room.size = SIZE[kind]; var cam: Camera3D = room.get_camera_3d(); cam.position = look + Vector3(0, 0, tall * p[4] * 0.5 / tan(deg_to_rad(10.0)))
	return true
func load_body(id: String) -> bool:
	tidy(); var path := "res://fighters/%s/body.glb" % id
	if not FileAccess.file_exists(path): return false
	var doc := GLTFDocument.new(); var st := GLTFState.new()
	if doc.append_from_buffer(FileAccess.get_file_as_bytes(path), "", st) != OK: return false
	body = doc.generate_scene(st)
	if body == null: return false
	body_of = id; room = SubViewport.new(); room.own_world_3d = true; room.transparent_bg = true; room.msaa_3d = Viewport.MSAA_4X; room.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(room); room.add_child(body)
	var dress := "res://fighters/%s/dress.gd" % id
	if ResourceLoader.exists(dress): (load(dress) as Script).dress(body)
	var env := WorldEnvironment.new(); env.environment = Environment.new(); env.environment.background_mode = Environment.BG_CLEAR_COLOR; env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.environment.ambient_light_color = Color("8f9ac8"); env.environment.ambient_light_energy = 0.7; room.add_child(env)
	for l: Array in [[Vector3(-35, 40, 0), Color("fff0d8"), 1.7], [Vector3(-10, 200, 0), Color("ffc890"), 1.1]]:
		var sun := DirectionalLight3D.new(); sun.rotation_degrees = l[0]; sun.light_color = l[1]; sun.light_energy = l[2]; room.add_child(sun)
	var cam := Camera3D.new(); cam.fov = 20; room.add_child(cam); cam.make_current(); return true
static func above(n: Node3D, top: Node3D) -> Transform3D:          # where a node stands inside the body, also before it is in the tree
	var t := Transform3D.IDENTITY
	while n and n != top: t = n.transform * t; n = n.get_parent() as Node3D
	return t
static func pose(body: Node3D, bones: Skeleton3D, id: String, clip: String, second: float) -> void:
	var play := body.get_node_or_null("Pose") as AnimationPlayer; var first := play == null
	if first:
		bones.name = "GeneralSkeleton"; bones.owner = body; bones.unique_name_in_owner = true
		play = AnimationPlayer.new(); play.name = "Pose"; body.add_child(play); play.root_node = NodePath("..")
		for lib: String in ["base", id]:
			var path := "res://anim/%s.tres" % lib
			if ResourceLoader.exists(path): play.add_animation_library(lib, load(path))
	var full := id + "/" + clip if play.has_animation(id + "/" + clip) else "base/" + clip
	if play.has_animation(full): play.play(full); play.seek(minf(second, play.get_animation(full).length), true); play.pause(); play.advance(0.0)
