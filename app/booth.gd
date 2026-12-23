extends SubViewport
# Where avatars have their picture taken: once for each look and size, and kept.
# The editor also shows one alive.
const Persona = preload("persona.gd")
const Look = preload("look.gd")
var doll := Persona.new()
var eye := Camera3D.new()
var line := []               # still to take: [word, full]
var busy := []
var shots := {}              # word, or word + "|full" -> picture
var asked := {}              # -> what to draw again when it is there
var frames := 0

func _init():
	own_world_3d = true
	transparent_bg = true
	msaa_3d = Viewport.MSAA_4X
	size = Vector2i(224, 224)
	render_target_update_mode = SubViewport.UPDATE_DISABLED
	stage(self, eye)
	add_child(doll)

static func stage(on: Node, cam: Camera3D):
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("aebfe0")
	env.ambient_light_energy = 0.55
	cam.environment = env
	on.add_child(cam)
	for q in [[Vector3(-38, -32, 0), Color("fff1de"), 1.15], [Vector3(-12, 62, 0), Color("a9c8ff"), 0.45], [Vector3(-25, 165, 0), Color("cfe4ff"), 0.9]]:
		var lamp := DirectionalLight3D.new()
		lamp.rotation_degrees = q[0]
		lamp.light_color = q[1]
		lamp.light_energy = q[2]
		on.add_child(lamp)

static func aim(cam: Camera3D, full: bool):
	cam.fov = 24
	cam.look_at_from_position(Vector3(0.0, 1.06, 5.6) if full else Vector3(0.10, 1.62, 3.25), Vector3(0, 1.05, 0) if full else Vector3(0, 1.505, 0))

# The picture, or nothing yet; `on` is drawn again as soon as there is one.
func shot(word: String, full: bool, on: CanvasItem) -> Texture2D:
	var key := word + ("|full" if full else "")
	if shots.has(key): return shots[key]
	if DisplayServer.get_name() == "headless" or Persona.read(word).is_empty(): return null
	if not asked.has(key):
		asked[key] = []
		line.append([word, full])
		set_process(true)
	if on and not on in asked[key]: asked[key].append(on)
	return null

func _ready(): set_process(false)

func _process(_delta):
	if not busy.is_empty():
		frames += 1
		if frames < 2: return
		var image := get_texture().get_image()
		var key: String = busy[0] + ("|full" if busy[1] else "")
		if image and not image.is_empty():
			image.generate_mipmaps()
			if shots.size() > 60: shots.clear()
			shots[key] = ImageTexture.create_from_image(image)
		for on in asked.get(key, []):
			if is_instance_valid(on): on.queue_redraw()
		asked.erase(key)
		busy = []
	if line.is_empty():
		for c in doll.get_children(): c.free()
		set_process(false)
		return
	busy = line.pop_front()
	frames = 0
	size = Vector2i(300, 440) if busy[1] else Vector2i(224, 224)
	doll.build(Persona.read(busy[0]))
	doll.rotation.y = 0.0 if busy[1] else 0.30
	aim(eye, busy[1])
	render_target_update_mode = SubViewport.UPDATE_ONCE
