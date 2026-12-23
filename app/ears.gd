extends Node
# Hears a button before the open game does. The last node in the tree is asked
# first, so this is moved behind the game: Share opens the party and does not
# also restart a bout. Holding Share saves a clip, so while clips are running a
# short press is passed on when the button comes up.
signal long_press
const LONG := 500             # milliseconds
var wants: Callable          # event -> true when it was for the launcher
var clipping: Callable       # -> true while a long press means something
var passing := false
var down_at := -1
var pad_id := 0

func _ready():
	process_mode = PROCESS_MODE_ALWAYS

func _input(e):
	if passing: return
	if e is InputEventJoypadButton and e.button_index == JOY_BUTTON_BACK:
		if e.pressed and clipping.call():
			down_at = Time.get_ticks_msec()
			pad_id = e.device
			get_viewport().set_input_as_handled()
			return
		if not e.pressed and down_at != -1:
			if down_at >= 0: short_press.call_deferred()
			down_at = -1
			get_viewport().set_input_as_handled()
			return
	if wants.call(e): get_viewport().set_input_as_handled()

func _process(_dt):
	if down_at >= 0 and Time.get_ticks_msec() - down_at >= LONG:
		down_at = -2         # done; the release belongs to it
		long_press.emit()

func short_press():
	for on in [true, false]:
		var e := InputEventJoypadButton.new()
		e.button_index = JOY_BUTTON_BACK
		e.device = pad_id
		e.pressed = on
		if wants.call(e): return
		passing = true
		get_viewport().push_input(e)
		passing = false
