extends Node
# Keys, mouse and controller to orders. The actions are added when the game starts and taken away when it is left, so the launcher stays clean.
# A tap that begins and ends within one picture still counts, so nothing is lost on a slow computer.
const Moves := preload("moves.gd")
const Orders := preload("orders.gd")
const DEAD := 0.18; const PULL := 0.4
const KEYS := {
	keep_left = [KEY_A], keep_right = [KEY_D], keep_up = [KEY_W], keep_down = [KEY_S], keep_light = [-MOUSE_BUTTON_LEFT, "b10"], keep_heavy = [KEY_F, "t5"], keep_guard = [-MOUSE_BUTTON_RIGHT, "b9"],
	keep_jump = [KEY_SPACE, "b0"], keep_roll = [KEY_SHIFT, "b1"], keep_lock = [KEY_Q, "b8"], keep_drink = [KEY_R, "b2"], keep_use = [KEY_E, "b3"], keep_pause = [KEY_ESCAPE, "b6"], keep_next = ["b14"], keep_great = [KEY_1], keep_axe = [KEY_2], keep_bow = [KEY_3], keep_bag = [KEY_TAB, "b4"]}
signal look(turn: Vector2)          # degrees: the camera
signal lock
signal flick(side: float)
signal pause
signal use
var orders: Orders; var yaw := 0.0          # of the camera
var roll_down := false; var roll_t := 0.0; var pads := true; var flicked := false; var last_pad := 0; var slow := 1.0; var fine := 1.0          # looking while aiming (eye.gd): on the stick, with the mouse

func _enter_tree() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS; process_physics_priority = -10
	for a: String in KEYS:
		if InputMap.has_action(a): InputMap.erase_action(a)
		InputMap.add_action(a, 0.5)
		for k: Variant in KEYS[a]:
			var e: InputEvent
			if k is String and k[0] == "b": e = InputEventJoypadButton.new(); e.button_index = int(k.substr(1)); e.device = -1
			elif k is String: e = InputEventJoypadMotion.new(); e.axis = int(k.substr(1)); e.axis_value = 1.0; e.device = -1
			elif k < 0: e = InputEventMouseButton.new(); e.button_index = -k
			else: e = InputEventKey.new(); e.physical_keycode = k
			InputMap.action_add_event(a, e)
func _exit_tree() -> void: for a: String in KEYS: if InputMap.has_action(a): InputMap.erase_action(a)
func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventJoypadButton or e is InputEventJoypadMotion and absf(e.axis_value) > 0.5: last_pad = e.device; pads = true
	elif e is InputEventKey or e is InputEventMouseButton: pads = false
	if e.is_action_pressed("keep_pause") and not e.is_echo(): pause.emit(); return
	if get_tree().paused or orders == null: return
	if e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED: look.emit(-e.screen_relative * float(Moves.feel.eye.mouse) * fine)
	if e is InputEventMouseButton and e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]: flick.emit(1.0 if e.button_index == MOUSE_BUTTON_WHEEL_DOWN else -1.0)
	if e.is_echo(): return
	if e.is_action_pressed("keep_use"): use.emit()
	for a: String in ["light", "heavy", "jump", "drink", "next", "great", "axe", "bow"]: if e.is_action_pressed("keep_" + a): orders.press(a)
	if e.is_action_pressed("keep_lock"): lock.emit()
	if e.is_action_pressed("keep_roll"): roll_down = true; roll_t = 0.0
	if e.is_action_released("keep_roll") and roll_down: roll_down = false; if roll_t < Moves.feel.press.tap: orders.press("roll")
func stick(x: JoyAxis, y: JoyAxis) -> Vector2:          # round dead zone
	var v := Vector2(Input.get_joy_axis(last_pad, x), Input.get_joy_axis(last_pad, y)); var l := v.length(); return Vector2.ZERO if l < DEAD else v / l * minf(1.0, (l - DEAD) / (0.95 - DEAD))
func _physics_process(dt: float) -> void:
	if get_tree().paused or orders == null: return
	var v := stick(JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y); var k := Input.get_vector("keep_left", "keep_right", "keep_up", "keep_down"); if k != Vector2.ZERO: v = k.limit_length(1.0)
	orders.way = Vector3(v.x, 0, v.y).rotated(Vector3.UP, yaw); orders.guard = Input.is_action_pressed("keep_guard"); orders.heavy = Input.is_action_pressed("keep_heavy"); orders.light = Input.is_action_pressed("keep_light")
	if roll_down: roll_t += dt
	orders.sprint = roll_down and roll_t >= Moves.feel.press.tap - 0.001
func _process(dt: float) -> void:
	if get_tree().paused: return
	var v := stick(JOY_AXIS_RIGHT_X, JOY_AXIS_RIGHT_Y)
	if v != Vector2.ZERO: look.emit(-v * v.length() * float(Moves.feel.eye.stick) * dt * slow)
	if absf(v.x) < 0.3: flicked = false
	elif absf(v.x) > Moves.feel.eye.flick and not flicked: flicked = true; flick.emit(signf(v.x))
func rumble(weak: float, strong: float, time: float) -> void: if pads: Input.start_joy_vibration(last_pad, weak, strong, time)
func let_go() -> void: roll_down = false; if orders: orders.way = Vector3.ZERO; orders.guard = false; orders.heavy = false; orders.light = false; orders.sprint = false; orders.forget()
