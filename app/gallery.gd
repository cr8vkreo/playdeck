extends Node
# Watching a match. Nothing is filmed: the first player passes on what both of
# them press, and whoever watches plays the same match from it, a blink later.
# So it is as sharp as the match itself and costs hardly any bandwidth.
#
# Notes ("see") from the first player to each watcher:
#   c, d          what corner c told the other before the fight (picks and so on)
#   go, setup     a fight starts; with `snap` it is already under way
#   i, p          inputs from tick i on, as [[how often, corner 0, corner 1], ...]
#   h, v          both players agree on this check value
#   over          the fight stopped, and why
# A watcher sends {want: true} until it hears something, and {want: false}.
signal changed
signal seen(corner, data)    # for the game: what a corner told the other
const Simulation = preload("rollback.gd")
const BATCH := 6             # ticks in a note
const BEHIND := 14           # ticks we stay behind, so a late note is no hiccup
const watching := true
const side := -1
var party
var duel
# ---- the first player's half
var guests := {}             # peer -> true once they have the running fight
var words := [{}, {}]        # the latest of each corner
var match_no := 0
var setup = null
var log := []                # confirmed inputs not sent yet, as [corner 0, corner 1]
var logged := 0              # the next tick to go into the log
var out_from := 0            # the tick of log[0]
# ---- the watcher's half
var n := 0
var source := ""             # the first player
var names := ["", ""]
var wins := [0, 0]
var heard_any := false
var next_ask := 0
var here := ""
var game
var layer
var ready_here := false      # the game is on its online pages
var sim
var got := 0                 # ticks we have inputs for
var checks := {}
var stopped = null
var starving := false
var done_at := 0
var news_at := 0             # when inputs last arrived
var ribbon: Label

func setup_with(p, d):
	party = p
	duel = d
	duel.shown.connect(relay_words)
	duel.begun.connect(relay_start)
	duel.stepped.connect(relay_step)
	duel.agreed.connect(func (at, value): post({h = at, v = value}))
	duel.stopped.connect(relay_end)
	duel.closed.connect(func (_why):
		words = [{}, {}]
		guests.clear())

# ---- The first player passes it on -----------------------------------------

func relaying() -> bool:
	return duel.side == 0 and duel.together() and party.live() and not party.table.is_empty() and party.table.watch

func post(note: Dictionary, everybody := false):
	if not relaying(): return
	for peer in guests.keys():
		if not party.members.has(peer): guests.erase(peer)
		elif guests[peer] or everybody: party.tell(peer, note.merged({type = "see", k = party.table.n}))

func relay_words(corner: int, data: Dictionary):
	words[corner] = data
	post({c = corner, d = data, w = duel.wins}, true)

func relay_start(m: int, with):
	match_no = m
	setup = with
	log = []
	logged = 0
	out_from = 0
	for peer in guests: guests[peer] = true
	post({go = m, setup = with})

func relay_step():
	if not duel.sim: return
	var s = duel.sim
	var end := mini(duel.sent, s.received)
	while logged <= end and s.inputs.has(logged) and s.remote.has(logged):
		log.append([s.inputs[logged], s.remote[logged]])
		logged += 1
	if log.size() >= BATCH or s.r.finished(): flush()
	for peer in guests:
		if not guests[peer]: catch_up(peer)

func flush():
	if log.is_empty(): return
	var packed := []
	for pair in log:
		if not packed.is_empty() and packed[-1][1] == pair[0] and packed[-1][2] == pair[1]: packed[-1][0] += 1
		else: packed.append([1, pair[0], pair[1]])
	post({i = out_from, p = packed})
	out_from = logged
	log = []

# Somebody comes in during the fight: the state of it, as both agree on it.
func catch_up(peer: String):
	flush()
	var s = duel.sim
	var at: int = s.received + 1
	var state
	if at >= s.tick:
		at = s.tick
		state = s.save()
	elif s.dirty < 0 and s.history.has(at): state = s.history[at]
	else: return
	# The log may be ahead of this state or behind it by a few ticks.
	if at > logged: return
	var gap := []
	for t in range(at, logged):
		if not s.inputs.has(t) or not s.remote.has(t): return
		gap.append([1, s.inputs[t], s.remote[t]])
	var plain := var_to_bytes(state)
	var note := {go = match_no, setup = setup, at = at, long = plain.size(), snap = Marshalls.raw_to_base64(plain.compress(FileAccess.COMPRESSION_ZSTD)), w = duel.wins}
	party.tell(peer, note.merged({type = "see", k = party.table.n}))
	if not gap.is_empty(): party.tell(peer, {type = "see", k = party.table.n, i = at, p = gap})
	guests[peer] = true

func relay_end(why: String):
	flush()
	post({over = why, w = duel.wins})
	setup = null

func hear(src: String, p: Dictionary):
	if p.has("want"):
		if not relaying(): return
		if p.want == true:
			guests[src] = not duel.in_fight()
			for corner in 2: party.tell(src, {type = "see", k = party.table.n, c = corner, d = words[corner], w = duel.wins})
		else: guests.erase(src)
	elif n and src == source: watch(p)

# ---- Watching --------------------------------------------------------------

func begin(number: int, table: Dictionary):
	n = number
	source = table.seats[0]
	names = table.seats.map(party.name_of)
	words = [{}, {}]
	wins = [0, 0]
	heard_any = false
	next_ask = 0
	changed.emit()

func close():
	if n == 0: return
	if party.members.has(source): party.tell(source, {type = "see", k = n, want = false})
	stop("The match is over.")
	n = 0
	source = ""
	if is_instance_valid(game): game.online(null)
	game = null
	changed.emit()

func look(): pass

func together() -> bool: return n != 0

func in_fight() -> bool: return sim != null

func enter(id: String, opened, where):
	here = id
	layer = where
	if game == opened: return
	game = opened
	game.online(self)
	ask()

func leave_game():
	if is_instance_valid(game):
		stop("")
		game.online(null)
		if n and party.members.has(source): party.tell(source, {type = "see", k = n, want = false})
	game = null
	layer = null
	here = ""
	ready_here = false

# From the game. A watcher has nothing to say but whether it looks.
func tell(data: Dictionary):
	var was := ready_here
	ready_here = data.get("here") == true
	if ready_here and not was: ask()

func ask():
	heard_any = false
	next_ask = 0

func watch(p: Dictionary):
	# Only the answer to our question counts, not what was under way already.
	if p.has("c") and next_ask: heard_any = true
	if p.get("w") is Array and p.w.size() == 2 and p.w.all(func (x): return x is float): wins = [int(p.w[0]), int(p.w[1])]
	if p.has("c"):
		if (p.c != 0.0 and p.c != 1.0) or not p.get("d") is Dictionary: return
		words[int(p.c)] = p.d
		if is_instance_valid(game): seen.emit(int(p.c), p.d)
	elif p.has("go"): start(p)
	elif p.has("p"): take(p)
	elif p.has("h"):
		if sim and p.h is float and p.get("v") is float and checks.size() < 40: checks[int(p.h)] = int(p.v)
	elif p.has("over"): stopped = str(p.over).left(80)

func start(p: Dictionary):
	if not ready_here or not is_instance_valid(game) or not p.get("setup") is Dictionary: return
	stop("", true)
	var with: Dictionary = p.setup.duplicate(true)
	var state = null
	if p.has("snap"):
		if not p.snap is String or not p.get("long") is float or p.long < 8 or p.long > 131072 or not p.get("at") is float or p.at < 0 or p.at > 1e6: return
		state = bytes_to_var(Marshalls.base64_to_raw(p.snap).decompress(int(p.long), FileAccess.COMPRESSION_ZSTD))
		with.show = false
	if not game.play_online(with): return
	sim = Simulation.new()
	sim.setup(game, 0)
	got = 0
	checks = {}
	stopped = null
	starving = true
	done_at = 0
	if state != null:
		if not alike(sim.save(), state):
			stop("This match cannot be joined halfway. Wait for the next one.")
			return
		sim.restore(state)
		sim.tick = int(p.at)
		sim.received = sim.tick - 1
		got = sim.tick
		game.present()
	dress()
	changed.emit()

# The same kinds of values all the way down, or it is not a state of this game.
static func alike(a, b) -> bool:
	if typeof(a) != typeof(b): return typeof(a) in [TYPE_INT, TYPE_FLOAT] and typeof(b) in [TYPE_INT, TYPE_FLOAT]
	if a is float: return is_finite(b)
	if a is Vector3 or a is Transform3D: return b.is_finite()
	if a is Array and a.size() == b.size():
		for i in a.size():
			if a[i] == null or b[i] == null: continue
			if not alike(a[i], b[i]): return false
	return true

func take(p: Dictionary):
	if not sim or not p.get("i") is float or not p.p is Array or p.p.size() > 200: return
	var at := int(p.i)
	if at > got or got - sim.tick > 1000:
		# Something is missing, or we slept: start again from their state.
		stop("", true)
		return ask()
	for item in p.p:
		if not item is Array or item.size() != 3 or not item[0] is float or item[0] < 1 or item[0] > 200 or not Simulation.valid(item[1]) or not Simulation.valid(item[2]): return
		for k in int(item[0]):
			if at == got:
				sim.inputs[at] = whole(item[1])
				sim.remote[at] = whole(item[2])
				sim.received = at
				got += 1
			at += 1
	news_at = Time.get_ticks_msec()

static func whole(cmd) -> Array: return [int(cmd[0]), int(cmd[1]), int(cmd[2]), int(cmd[3]), cmd[4]]

func stop(why: String, quiet := false):
	if is_instance_valid(ribbon): ribbon.queue_free()
	ribbon = null
	if not sim: return
	sim.release()
	sim = null
	if not quiet and is_instance_valid(game): game.online_over(why)
	if not quiet: changed.emit()

func dress():
	ribbon = Label.new()
	ribbon.position = Vector2(0, 763)
	ribbon.size = Vector2(1280, 37)
	ribbon.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ribbon.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	ribbon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ribbon.add_theme_font_size_override("font_size", 16)
	var box := StyleBoxFlat.new()
	box.bg_color = Color("0c1525")
	ribbon.add_theme_stylebox_override("normal", box)
	layer.add_child(ribbon)
	layer.move_child(ribbon, 0)

func _process(_dt):
	if n == 0 or not is_instance_valid(game): return
	var now := Time.get_ticks_msec()
	if not heard_any and now >= next_ask:
		next_ask = now + 2000
		party.tell(source, {type = "see", k = n, want = true})
	if is_instance_valid(ribbon): ribbon.text = "WATCHING      •      %s  (blue)   vs   %s  (red)%s" % [names[0], names[1], "      •      Waiting for the picture…" if starving and sim and sim.tick > 0 else ""]

func _physics_process(_dt):
	if not sim: return
	if sim.r.menu.visible:
		sim.r.menu.hide()
		sim.r.overlay.show()
		sim.r.paused = false
	if sim.r.finished():
		# Let the ending play, as it does for the two of them.
		if sim.r.ending < 112: sim.r._physics_process(1.0 / 60.0)
		else:
			if done_at == 0: done_at = Time.get_ticks_msec() + 600
			elif Time.get_ticks_msec() > done_at: stop("")
		return
	var waiting: int = got - sim.tick
	if stopped != null and waiting <= 0: return stop(stopped if stopped != "" else "The fight was stopped.")
	if starving:
		# Nothing more on its way, as at the very end: go on with what is here.
		var quiet := waiting > 0 and Time.get_ticks_msec() - news_at > 500
		if waiting < BEHIND and stopped == null and not quiet: return
		starving = false
	if waiting <= 0:
		starving = true
		return
	# Far behind, as after a hiccup: catch up without sound.
	var steps := 1
	if waiting > 90: steps = mini(12, waiting - BEHIND)
	elif waiting > BEHIND * 2: steps = 2
	for k in steps:
		sim.r.fx.silenced = k < steps - 1
		sim.run_tick()
		if sim.r.finished(): break
	sim.r.fx.silenced = false
	for at in checks.keys():
		if at >= sim.tick: continue
		var mine = sim.hashes.get(at)
		sim.hashes.erase(at)
		var theirs = checks[at]
		checks.erase(at)
		if mine != null and mine != theirs:
			# Ours went another way: start again from their state.
			stop("", true)
			return ask()
