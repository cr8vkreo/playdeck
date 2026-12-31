extends CanvasLayer
# Everything on the screen that is not the world: the display of the fight (face.gd) and the pause menu (menu.gd). It listens and shows; what the player sets it hands on.
const Kit := preload("kit.gd")
const Settings := preload("settings.gd")
const Face := preload("face.gd")
const Menu := preload("menu.gd")
const Graphics := preload("graphics.gd")
var ring: Node; var face := Face.new(); var menu := Menu.new(); var graphics := Graphics.new(); var speed := {}
func listen(r: Node) -> void:
	ring = r; process_mode = Node.PROCESS_MODE_ALWAYS; Kit.pads = not Input.get_connected_joypads().is_empty(); var e: Dictionary = ring.player.feel.eye; speed = {mouse = e.mouse, stick = e.stick}
	graphics.begin(ring); add_child(face); add_child(menu); face.begin(ring); menu.begin(ring); menu.changed.connect(apply); apply()
	ring.hands.look.disconnect(ring.eye.look_by); ring.hands.look.connect(look); Input.joy_connection_changed.connect(unplugged)
func _exit_tree() -> void: graphics.back(); var e: Dictionary = ring.player.feel.eye; for k: String in speed: e[k] = speed[k]          # the tables stay as they were
func apply() -> void:
	var e: Dictionary = ring.player.feel.eye
	for k: String in speed: e[k] = speed[k] * Settings.of(k) / 100.0
	graphics.apply(Settings.of("graphics"))
func look(d: Vector2) -> void: ring.eye.look_by(Vector2(d.x, -d.y if Settings.of("invert") else d.y))
func unplugged(_device: int, here: bool) -> void: if not here and Kit.pads and not get_tree().paused: ring.pause()          # an empty battery costs nobody his life
func _process(_dt: float) -> void:
	var on := get_tree().paused; face.visible = not on; if on != menu.visible: menu.show_it(on)
	if not Settings.of("shake"): ring.eye.push_left = 0.0          # before the camera moves: it comes later in each picture
func _input(e: InputEvent) -> void:
	Kit.Signs.meet(e)
	if e is InputEventJoypadButton or e is InputEventJoypadMotion and absf(e.axis_value) > 0.5: Kit.pads = true
	elif e is InputEventKey or e is InputEventMouseButton or e is InputEventMouseMotion and menu.visible and e.relative.length() > 2.0: Kit.pads = false
