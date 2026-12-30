extends RefCounted
# What two people press, as the bits of Sim. Which button does what: ui/settings.gd. Who holds what: ui/menu.gd seats(), taken over when a fight begins or
# goes on, so nobody suddenly plays the other fighter.
const Sim := preload("sim.gd")
const Settings := preload("ui/settings.gd")
const DEAD := 0.45           # of the stick: on or off, eight directions
const PULL := 0.4            # of a trigger
const BITS := {left = Sim.LEFT, right = Sim.RIGHT, up = Sim.UP, down = Sim.DOWN, L = Sim.L, M = Sim.M, H = Sim.H, S = Sim.S, T = Sim.T, D = Sim.D}
const CROSS := {JOY_BUTTON_DPAD_LEFT: Sim.LEFT, JOY_BUTTON_DPAD_RIGHT: Sim.RIGHT, JOY_BUTTON_DPAD_UP: Sim.UP, JOY_BUTTON_DPAD_DOWN: Sim.DOWN}
var seats: Array = [{pad = -1, keys = [0, 1]}, {pad = -1, keys = []}]
var alone := true            # one person: every controller is his
var caught: Array[int] = [0, 0]          # pressed since the last read: a quick tap is not lost on a slow computer
var mute: Array[int] = [0, 0]            # still held from a menu: counts only after it was let go

func sit(seats_: Array, alone_: bool) -> void: seats = seats_; alone = alone_; caught = [0, 0]; mute = [-1, -1]
func plays(d: int) -> bool: return seats.any(func(s: Dictionary) -> bool: return s.pad == d)
func pads(seat: int) -> Array:
	if alone: return Input.get_connected_joypads() if seat == 0 else []
	return [seats[seat].pad] if seats[seat].pad >= 0 else []
static func way(x: float, y: float) -> int:          # y down, as sticks have it
	if Vector2(x, y).length() < DEAD: return 0
	return [Sim.RIGHT, Sim.RIGHT | Sim.UP, Sim.UP, Sim.LEFT | Sim.UP, Sim.LEFT, Sim.LEFT | Sim.DOWN, Sim.DOWN, Sim.RIGHT | Sim.DOWN][posmod(roundi(atan2(-y, x) / (PI / 4)), 8)]
func halves(seat: int) -> Array: return seats[seat].keys.map(func(k: int) -> Dictionary: return Settings.of("keys1" if k == 0 else "keys2"))
func hear(e: InputEvent) -> void:
	for seat in 2:
		if e is InputEventKey and e.pressed and not e.echo:
			for half: Dictionary in halves(seat): for k: String in half: if half[k] == e.physical_keycode: caught[seat] |= BITS[k]
		elif e is InputEventJoypadButton and e.pressed and e.device in pads(seat):
			caught[seat] |= CROSS.get(e.button_index, 0); var pad: Dictionary = Settings.of("pad")
			for k: String in pad: if Settings.JOY.get(pad[k], -1) == e.button_index: caught[seat] |= BITS[k]
func held(seat: int) -> int:
	var b := 0; var pad: Dictionary = Settings.of("pad")
	for d: int in pads(seat):
		b |= way(Input.get_joy_axis(d, JOY_AXIS_LEFT_X), Input.get_joy_axis(d, JOY_AXIS_LEFT_Y))
		for k: int in CROSS: if Input.is_joy_button_pressed(d, k as JoyButton): b |= CROSS[k]
		for k: String in pad:
			var on := false
			match pad[k]:
				"L2": on = Input.get_joy_axis(d, JOY_AXIS_TRIGGER_LEFT) > PULL
				"R2": on = Input.get_joy_axis(d, JOY_AXIS_TRIGGER_RIGHT) > PULL
				_: on = Settings.JOY.has(pad[k]) and Input.is_joy_button_pressed(d, Settings.JOY[pad[k]])
			if on: b |= BITS[k]
	for half: Dictionary in halves(seat): for k: String in half: if Input.is_physical_key_pressed(half[k] as Key): b |= BITS[k]
	return b
func read(seat: int) -> int:
	var b := held(seat); mute[seat] &= b; b = (b | caught[seat]) & ~mute[seat]; caught[seat] = 0; return b
func rumble(seat: int, weak: float, strong: float, time: float) -> void:
	if Settings.of("rumble"): for d: int in pads(seat): Input.start_joy_vibration(d, weak, strong, time)
