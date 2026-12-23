extends RefCounted


const WINDOW = 10
const EMPTY = [0, 0, -1, 0, false]
const RING = ["axis", "frame", "pace_credit", "rate", "freeze", "impact_tail", "slow_tail", "count_ticks", "rest_ticks", "round_no", "cards", "points", "round_scores", "show_ticks", "keen"]
const SCORE = ["stats", "thrown", "result", "completed", "elapsed", "knockout"]
# The last two: which punch is being drawn (3 bits) and taunts (2 bits).
const MASK = 255 | 16384 | 131072 | 262144 | 524288 | 1048576 | 7 * 2097152 | 3 * 16777216
const LARGEST = 67108863
var r
var side = 0
var tick = 0
var received = -1
var dirty = -1
var corrections = 0
var inputs = {}
var remote = {}
var guesses = {}
var history = {}
var buffer = [[-1, 0], [-1, 0]]
var fighters = []
var moves = []
var hashes = {}
var ended = false
var final_tick = -1

func fields(obj):
	var keys = []
	for prop in obj.get_property_list():
		if prop.usage & PROPERTY_USAGE_SCRIPT_VARIABLE and prop.name != "guard_roll" and prop.type != TYPE_OBJECT:
			keys.append(prop.name)
	return keys

func setup(game, slot):
	r = game
	side = slot
	fighters = fields(r.a)
	moves = fields(r.motions[0])
	r.a.guard_roll.seed = 424242
	r.b.guard_roll.seed = 812813
	r.active = true
	r.set_physics_process(false)
	r.set_process_input(false)
	r.card.shown = false
	r.card.hide()
	r.scenes.clear()
	r.curtain.hide()
	r.pads = Input.get_connected_joypads()
	r.mode = 2

# Hands the game back to its own clock and controls.
func release():
	if not is_instance_valid(r): return
	r.fx.silenced = false
	r.set_physics_process(true)
	r.set_process_input(true)

func snapshot(obj, keys):
	var a = []
	for key in keys:
		var value = obj[key]
		a.append(value.duplicate(true) if value is Array else value)
	return a

func apply(obj, keys, values):
	for i in keys.size(): obj[keys[i]] = values[i]

func save():
	return [snapshot(r, RING), snapshot(r.circuit, SCORE), snapshot(r.a, fighters), snapshot(r.b, fighters),
		r.a.transform, r.b.transform, r.a.guard_roll.state, r.b.guard_roll.state,
		snapshot(r.motions[0], moves), snapshot(r.motions[1], moves), buffer.duplicate(true)]

func restore(state):
	apply(r, RING, state[0])
	apply(r.circuit, SCORE, state[1])
	apply(r.a, fighters, state[2])
	apply(r.b, fighters, state[3])
	r.a.transform = state[4]
	r.b.transform = state[5]
	r.a.guard_roll.state = state[6]
	r.b.guard_roll.state = state[7]
	for i in 2: apply(r.motions[i], moves, state[8 + i])
	buffer = state[10]

static func valid(cmd):
	if not cmd is Array or cmd.size() != 5 or not cmd[4] is bool: return false
	for i in 4:
		if typeof(cmd[i]) not in [TYPE_FLOAT, TYPE_INT] or not is_finite(cmd[i]) or absf(cmd[i]) > LARGEST or int(cmd[i]) != cmd[i]: return false
	return abs(cmd[0]) <= 127 and abs(cmd[1]) <= 127 and cmd[2] >= -1 and cmd[2] <= 11 and (int(cmd[3]) & ~MASK) == 0

func receive(n, cmd):
	if n != received + 1 or n > tick + 60 or not valid(cmd): return false
	received = n
	remote[n] = [int(cmd[0]), int(cmd[1]), int(cmd[2]), int(cmd[3]), cmd[4]]
	if guesses.has(n) and guesses[n] != remote[n]:
		if dirty < 0: dirty = n
	return true

func capture():

	r.mode = 0
	r.pads = Input.get_connected_joypads()
	var axis = r.axis
	r.axis = Vector3.RIGHT
	var cmd = r.read_controls(0)
	if side == 1 and not r.pads.is_empty() and cmd[1] >= 0 and Input.is_joy_button_pressed(r.pads[0], JOY_BUTTON_LEFT_SHOULDER):
		var v = Vector2(Input.get_joy_axis(r.pads[0], JOY_AXIS_LEFT_X), Input.get_joy_axis(r.pads[0], JOY_AXIS_LEFT_Y))
		if v.length() <= 0.36 or v.x <= -0.25: cmd[2] |= r.Fighter.LEAN
		else: cmd[2] &= ~r.Fighter.LEAN
	if r.count_ticks and r.has_method("steer_input"):
		var push = r.steer_input(0)
		cmd[0] = Vector3(push.x, 0, push.y)
	r.axis = axis
	r.mode = 2
	r.punches.fill(-1)
	r.held_mods.fill(0)
	return [roundi(cmd[0].x * 127), roundi(cmd[0].z * 127), cmd[1], cmd[2] & MASK, not r.pads.is_empty()]

func guess(n):
	var v = remote.get(n - 1, guesses.get(n - 1, EMPTY)).duplicate()
	v[2] = -1
	guesses[n] = v
	return v

func command(i, raw):
	var vec = Vector3(raw[0], 0, raw[1]) / 127.0
	var dir = (r.axis * vec.x + r.axis.cross(Vector3.UP) * vec.z).limit_length()
	var cmd = [dir, buffer[i][0], raw[3] | buffer[i][1]]
	var forward = r.axis if i == 0 else - r.axis
	var v = Vector2(dir.dot(forward), dir.dot(forward.cross(Vector3.UP)))
	var outside = cmd[1] >= 0 and r.a.position.distance_to(r.b.position) > [r.a, r.b][i].reach(cmd[1]) + 0.26
	var action = r.motions[i].sample(v, cmd[2], cmd[1], raw[4], outside)
	cmd[2] = (cmd[2] & ~r.Fighter.PUSH) | action
	if action & (r.Fighter.CLINCH | r.Fighter.PUSH): cmd[1] = -1
	return cmd

func step(n):
	if n > received: history[n] = save()
	var other = remote[n] if remote.has(n) else guess(n)
	var pair = [inputs[n], other] if side == 0 else [other, inputs[n]]
	# Entrances and touching gloves. A punch button from both sides skips.
	if r.show_ticks:
		buffer = [[-1, 0], [-1, 0]]
		r.show_step([pair[0][2] >= 0, pair[1][2] >= 0])
		return
	if r.count_ticks:
		buffer = [[-1, 0], [-1, 0]]
		# Both corners steer their own balance. Builds before 0.9.4 take no input.
		if r.get_method_argument_count("count_step") > 0:
			var steers = []
			for cmd in pair: steers.append((Vector2(cmd[0], cmd[1]) / 127.0).limit_length())
			r.count_step(steers)
		else: r.count_step()
		return
	if r.rest_ticks:
		r.rest_step()
		r.present()
		return
	for i in 2:
		if pair[i][2] >= 0: buffer[i] = [pair[i][2], pair[i][3] & 5]
	if r.freeze > 0:
		r.freeze -= 1
		if r.has_method("hold_step") and not r.fx.silenced: r.hold_step()
		return
	if not r.pace_step(): return
	var x = command(0, pair[0])
	var y = command(1, pair[1])
	buffer = [[-1, 0], [-1, 0]]
	r.simulate(x, y)
	r.present()

# Health that can still come back, in Ringside 0.9.5 and later.
func lasting(f):
	return roundi(f.vital * 100) if "vital" in f else 0

func checksum():

	return hash([r.frame, r.show_ticks, r.round_no, r.cards, r.points, r.count_ticks, r.rest_ticks, r.circuit.stats,
		r.a.position.snapped(Vector3.ONE * 0.001), r.b.position.snapped(Vector3.ONE * 0.001),
		roundi(r.a.hp * 100), roundi(r.b.hp * 100), lasting(r.a), lasting(r.b), r.a.tick, r.b.tick, r.a.sequence, r.b.sequence,
		r.a.guard_roll.state, r.b.guard_roll.state, r.circuit.result])

func run_tick():
	var n = tick
	step(n)
	if n % 60 == 59 or r.finished(): hashes[n] = checksum()
	if r.finished(): final_tick = n
	tick += 1
	inputs.erase(n - WINDOW - 2)
	remote.erase(n - WINDOW - 2)
	guesses.erase(n - WINDOW - 2)
	history.erase(n - WINDOW - 2)

func reconcile():
	if dirty >= 0:
		var end = tick
		tick = dirty
		restore(history[dirty])
		dirty = -1
		corrections += 1
		final_tick = -1
		r.fx.silenced = true
		var pads = r.pads
		r.pads = []
		while tick < end and not r.finished():
			hashes.erase(tick)
			run_tick()
		r.pads = pads
		r.fx.silenced = false
	if final_tick >= 0 and received >= final_tick: ended = true

func can_step():
	return not r.finished() and tick <= received + WINDOW

func advance(local):
	inputs[tick] = local
	run_tick()
