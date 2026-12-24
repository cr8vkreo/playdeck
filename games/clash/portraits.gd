extends Node
# Pictures of the fighters for cards and panels, taken once by the game itself.
const World = preload("world.gd")
const Body = preload("body.gd")
const SIZE := Vector2i(360, 440)
var made := {}

# k: how many times larger, for the pages where they fill the screen.
func of(id: String, coat := 0, k := 1) -> Texture2D:
	var tag := "%s%d_%d" % [id, coat, k]
	if made.has(tag): return made[tag]
	made[tag] = null
	if DisplayServer.get_name() == "headless": return null
	var room := SubViewport.new()
	room.size = SIZE * k
	room.own_world_3d = true
	room.transparent_bg = true
	room.msaa_3d = Viewport.MSAA_4X
	room.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(room)
	var w := World.new()
	w.setup("apex", [id])
	var f = w.fighters[0]
	f.pos = Vector2.ZERO
	f.face = 1
	var b := Body.new()
	room.add_child(b)
	b.setup(f, coat)
	b.skin.set_shader_parameter("sun", Vector3(-0.5, 0.7, 0.6))
	b.mood.mad = 0.6
	for i in 50: b.show_frame()
	var h: float = f.kit.h
	var cam := Camera3D.new()
	cam.fov = 18
	room.add_child(cam)
	var at := Vector3({kite = 0.6, brick = 0.9, sable = 1.0, juno = 0.5, pepper = 0.8, mako = 1.3, wren = 0.8, pip = 0.3}[id], h * {kite = 0.77, brick = 0.72, sable = 0.76, juno = 0.80, pepper = 0.78, mako = 0.72, wren = 0.75, pip = 0.68}[id], 0)
	cam.position = at + Vector3(h * 0.35, h * 0.02, h * {kite = 1.95, brick = 2.3, sable = 1.95, juno = 2.05, pepper = 2.1, mako = 2.3, wren = 2.1, pip = 2.75}[id])
	cam.look_at(at)
	cam.make_current()
	waiting.append([tag, room, 0])
	return null

# A finished picture is kept as a plain one; the little studio is taken down.
var waiting: Array = []
func _process(_dt):
	if waiting.is_empty(): return
	var q: Array = waiting[0]
	q[2] += 1
	if q[2] < 4: return
	waiting.pop_front()
	var img: Image = q[1].get_texture().get_image()
	if img and not img.is_empty():
		# Smaller ones too, so small faces stay smooth.
		img.generate_mipmaps()
		made[q[0]] = ImageTexture.create_from_image(img)
	q[1].queue_free()
