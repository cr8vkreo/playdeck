extends Node
# A room for two. It connects the players once and stays open until somebody
# leaves it: games open and close inside it, and so do matches.
#
# A game that can be played online has two calls of its own:
#   online(room)        the room is open (or null: it closed). The game shows
#                       its own fighter select and talks to the other side with
#                       room.tell(); what the other side tells arrives in
#                       room.heard. When both are ready the room's creator
#                       calls room.go(setup).
#   play_online(setup)  set up that match, the same way on both sides. Returns
#                       false if the setup makes no sense.
#   online_over(why)    the match is over. An empty `why` means it was fought to
#                       the end.
# The fight itself runs in lockstep with corrections, see rollback.gd.
signal changed
signal launch_match(id)      # the other side opened a game: open it here too
signal closed(reason)
signal said(text)
signal friend_note(note)
signal heard(data)           # for the game, from the game on the other side
signal arrived               # the other side opened the game we are in
const Link = preload("duel_link.gd")
const Simulation = preload("rollback.gd")
const VERSION = 7
var link = Link.new()
var lan = false
var nickname = ""
var peer_name = ""
var phase = "idle"           # idle, pairing, testing, room, loading, fight, result
var info = "Create a private room or join with a friend’s code."
var side = 0                 # the creator takes the blue corner
var host = false             # keeps the start clock
var games = {}               # games we can play online: id -> build hash
var peer_games = {}
var here = ""                # the game open on this side, and on the other
var there = ""
var wanted = ""              # open this one as soon as the room is ready
var wins = [0, 0]            # ours, theirs, for as long as the room is open
var met = false
var score = -1
var peer_score = -1
var latency = 0
var last_frame = 0
var stalls = 0
# One match.
var game                     # the open game, when it can play online
var layer
var number = 0
var go_at = 0
var other_loaded = false
var sim
var ribbon: Label
var result: Label
var clock_label: Label
var sent = -1
var checks = {}
var checked = {}
var waiting_since = 0
var final_peer = -1
var final_sent = false
var last_progress = 0
var over_at = 0
var live = false
var card = ""                # our id at the friends service, sent in hello
var peer_card = ""
var talking = false          # chat is open: our fighter stands still
var outbox = {}              # inputs the opponent has not confirmed
var confirmed_to = -1
var lead = 0.0               # how far each side runs ahead, in ticks
var peer_lead = 0.0
var ease_at = 0
var peer_fps = 60


func _ready():
	add_child(link)
	link.connected.connect(on_connect)
	link.packet.connect(on_packet)
	link.failed.connect(close)
	link.status_changed.connect(func (): info = link.status; changed.emit())

func begin(creator, code, alias):
	phase = "pairing"
	side = 0 if creator else 1
	nickname = alias
	peer_name = ""
	peer_card = ""
	peer_games = {}
	there = ""
	wins = [0, 0]
	met = false
	host = false
	score = -1
	peer_score = -1
	latency = 0
	last_frame = 0
	stalls = 0
	number = 0
	wanted = ""
	talking = false
	clear_match()
	link.begin(creator, lan, code)

func clear_match():
	sim = null
	live = false
	go_at = 0
	other_loaded = false
	sent = -1
	outbox.clear()
	confirmed_to = -1
	lead = 0.0
	peer_lead = 0.0
	ease_at = 0
	peer_fps = 60
	checks.clear()
	checked.clear()
	final_peer = -1
	final_sent = false
	waiting_since = 0
	last_progress = 0
	for piece in [ribbon, clock_label, result]:
		if is_instance_valid(piece): piece.queue_free()
	ribbon = null
	clock_label = null
	result = null

# The two sides know each other and the room is usable.
func together() -> bool:
	return phase in ["room", "loading", "fight", "result"]

func in_fight() -> bool:
	return phase in ["loading", "fight", "result"]

func close(reason = "Left the room."):
	if phase == "idle": return
	if link.open: link.send({t = "exit"})
	link.stop()
	if in_fight(): end_match(reason)
	phase = "idle"
	info = reason
	wanted = ""
	if is_instance_valid(game): game.online(null)
	closed.emit(reason)
	changed.emit()

func on_connect():
	phase = "testing"
	info = "Testing the connection…"
	link.send({t = "hello", v = VERSION, card = card, alias = nickname, games = games, at = here})
	changed.emit()

# ---- Games -----------------------------------------------------------------

# Which games both sides can play together right now.
func shared(id) -> bool:
	return games.has(id) and peer_games.get(id) == games[id]

func offer(list):
	if list == games: return
	games = list
	if link.open and met: link.send({t = "games", games = games})

func read_games(v) -> Dictionary:
	var out = {}
	if v is Dictionary and v.size() <= 24:
		for id in v:
			if id is String and id.length() <= 40 and v[id] is String and v[id].length() <= 64: out[id] = v[id]
	return out

# A game opened on this side. `opened` is null when it cannot be played online.
func enter(id, opened, where):
	here = id
	game = opened
	layer = where
	if together(): meet()

func meet():
	link.send({t = "at", id = here})
	if is_instance_valid(game): game.online(self)

func leave_game():
	if in_fight(): stop_match("You left the fight.")
	if is_instance_valid(game): game.online(null)
	game = null
	layer = null
	here = ""
	if together(): link.send({t = "at", id = ""})

func same_game() -> bool:
	return here != "" and here == there

# For the game: a word to its other half.
func tell(data: Dictionary):
	if together(): link.send({t = "game", id = here, d = data})

# ---- Matches ---------------------------------------------------------------

# The creator starts a match when the game says both are ready.
func go(setup: Dictionary) -> bool:
	if phase != "room" or side != 0 or not same_game() or not shared(here): return false
	number += 1
	link.send({t = "go", m = number, setup = setup})
	# Read it back from text, so both sides work from the same values.
	return start(JSON.parse_string(JSON.stringify(setup)))

func start(setup) -> bool:
	clear_match()
	phase = "loading"
	if not is_instance_valid(game) or not setup is Dictionary or not game.play_online(setup):
		stop_match("The fight could not start. Try again.")
		return false
	sim = Simulation.new()
	sim.setup(game, side)
	last_progress = Time.get_ticks_msec()
	dress_stage()
	link.send({t = "loaded", m = number})
	begin_clock()
	changed.emit()
	return true

func sign_box(at: Vector2, wide: Vector2, px: int) -> Label:
	var l = Label.new()
	l.position = at
	l.size = wide
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("font_size", px)
	var box = StyleBoxFlat.new()
	box.bg_color = Color("0c1525")
	l.add_theme_stylebox_override("normal", box)
	layer.add_child(l)
	return l

func dress_stage():
	ribbon = sign_box(Vector2(0, 763), Vector2(1280, 37), 16)
	layer.move_child(ribbon, 0)
	clock_label = sign_box(Vector2(538, 84), Vector2(204, 26), 14)
	clock_label.add_theme_color_override("font_color", Color("ffca64"))
	result = sign_box(Vector2(210, 291), Vector2(860, 180), 34)
	result.text = "WAITING FOR BOTH CORNERS"

func begin_clock():
	if phase == "loading" and host and sim and other_loaded and not go_at:
		link.send({t = "start", m = number})
		go_at = Time.get_ticks_msec() + 3200 + mini(latency / 2, 300)

# Stops the match on both sides. The room stays open.
func stop_match(why, theirs = ""):
	if not in_fight(): return
	link.send({t = "quit", m = number, why = theirs if theirs != "" else why})
	end_match(why)

func end_match(why = ""):
	var was = sim
	clear_match()
	phase = "room"
	info = "You’re connected."
	if was: was.release()
	if is_instance_valid(game): game.online_over(why)
	changed.emit()

func on_packet(m):
	var now = Time.get_ticks_msec()
	# Late news from a match that is over.
	if m.has("m") and m.get("t") != "go" and (not m.m is float or int(m.m) != number or not in_fight()): return
	match m.get("t"):
		"exit": close((peer_name if peer_name != "" else "Your opponent") + " left the room.")
		"keep": pass
		"hello":
			if phase != "testing" or met: return
			if m.get("v") != float(VERSION): return close("Your versions don’t match. Update CR8V Station on both devices.")
			if not m.get("alias") is String or m.alias.length() > 200: return close("Invalid room settings.")
			met = true
			peer_games = read_games(m.get("games"))
			peer_name = m.alias.strip_edges().replace("\n", " ").replace("\r", " ").left(18)
			if peer_name == "": peer_name = "Player"
			if m.get("at") is String: there = m.at.left(40)
			if m.get("card") is String and m.card.length() == 37: peer_card = m.card
			elect()
			changed.emit()
		"say":
			if m.get("text") is String: said.emit(m.text)
		"friend": friend_note.emit(m)
		"score":
			if phase != "testing" or not m.get("value") is float: return
			peer_score = clampi(int(m.value), 0, 9999)
			elect()
		"games":
			peer_games = read_games(m.get("games"))
			changed.emit()
		"at":
			if not m.get("id") is String: return
			there = m.id.left(40)
			if in_fight() and there != here: end_match(peer_name + " left the game.")
			if same_game(): arrived.emit()
			elif there != "" and together(): launch_match.emit(there)
			if there != here and is_instance_valid(game): heard.emit({})
			changed.emit()
		"game":
			if together() and is_instance_valid(game) and m.get("id") == here and m.get("d") is Dictionary: heard.emit(m.d)
		"go":
			if phase != "room" or side != 1 or not m.get("m") is float or m.m <= number: return
			number = int(m.m)
			start(m.get("setup"))
		"loaded":
			if phase != "loading": return
			other_loaded = true
			begin_clock()
		"start":
			if phase == "loading" and not host and sim and not go_at: go_at = now + 3200
		"quit":
			end_match(str(m.get("why")).left(80) if m.get("why") is String else "The fight was stopped.")
		"i":
			if not sim or phase not in ["loading", "fight"]: return
			if not take_inputs(m): return stop_match("The connection skipped. Fight stopped, no result.")
			last_progress = now
		"check":
			if not sim or not m.get("n") is float or not m.get("value") is float: return
			var n = int(m.n)
			if n < sim.tick - 180 or n > sim.tick + 60 or (n % 60 != 59 and m.get("end") != true): return
			checks[n] = int(m.value)
			if m.get("end") == true: final_peer = n
			if checks.size() > 6: stop_match("The two fights fell out of step. No result.")

# Each packet carries every input we have not confirmed, so a lost one is
# made up for by the next, a sixtieth of a second later.
func take_inputs(m) -> bool:
	var cmds = m.get("c")
	if not m.get("n") is float or not cmds is Array or cmds.size() > 40 or not m.get("a") is float: return false
	var first = int(m.n) - cmds.size() + 1
	if first > sim.received + 1: return true
	for i in cmds.size():
		if first + i > sim.received and not sim.receive(first + i, cmds[i]): return false
	if m.a <= sent and m.a > confirmed_to:
		for n in range(confirmed_to + 1, int(m.a) + 1): outbox.erase(n)
		confirmed_to = int(m.a)
	if m.get("l") is float: peer_lead = lerpf(peer_lead, clampf(m.l, -30, 30), 0.1)
	if m.get("f") is float: peer_fps = clampi(int(m.f), 1, 240)
	return true

func send_inputs():
	var cmds = []
	for n in range(confirmed_to + 1, sent + 1): cmds.append(outbox[n])
	link.send_fast({t = "i", m = number, n = sent, a = sim.received, l = sim.tick - sim.received, f = int(Engine.get_frames_per_second()), c = cmds})

# The side that started a moment earlier would guess more and wait more for
# the whole fight. It gives up single ticks until both are level.
func too_far_ahead() -> bool:
	lead = lerpf(lead, sim.tick - sim.received, 0.1)
	var gap = (lead - peer_lead) / 2.0
	if gap < 1.0 or sim.tick < ease_at or sim.tick < 30: return false
	ease_at = sim.tick + (8 if gap > 3.0 else 20)
	return true

func say(text):
	link.send({t = "say", text = text})

func elect():
	if score < 0 or peer_score < 0 or not met or phase != "testing": return
	host = score < peer_score or (score == peer_score and link.creator)
	phase = "room"
	info = "You’re connected."
	changed.emit()
	if here != "": meet()
	elif there != "": launch_match.emit(there)
	elif wanted != "" and side == 0 and shared(wanted): launch_match.emit(wanted)
	wanted = ""

func _process(_dt):
	if not link.open: return
	var now = Time.get_ticks_msec()
	if phase == "testing" and last_frame: stalls += maxi(0, now - last_frame - 45)
	last_frame = now
	latency = roundi(link.rtt)
	if phase == "testing" and score < 0 and link.samples.size() >= 9:
		var ordered = link.samples.duplicate()
		ordered.sort()
		score = int(ordered[4] + 2 * (ordered[8] - ordered[4])) + mini(stalls, 300) + mini(link.setup_ms / 10, 200)
		link.send({t = "score", value = score})
		elect()
	if phase == "result":
		if now >= over_at: return end_match()
		send_inputs()
	if phase == "loading" and not go_at and now - last_progress > 15000: return stop_match(peer_name + "’s game did not load.")
	if phase == "loading" and go_at:
		if now >= go_at:
			phase = "fight"
			live = true
			last_progress = now
			sim.r.fx.bell(1)
			result.hide()
		else:
			result.text = "BLUE   " + sim.r.names[0] + "     /     " + sim.r.names[1] + "   RED\n" + str(ceili((go_at - now) / 1000.0))
	if is_instance_valid(ribbon):
		clock_label.visible = live and not sim.r.rest_ticks and not sim.r.count_ticks and not sim.ended
		clock_label.text = "ONLINE" if sim.r.bare else "ONLINE   /   RD " + str(sim.r.round_no) + " OF 3"
		var parts = [("BLUE" if side == 0 else "RED"), "NETWORK  " + str(latency) + " ms"]
		if waiting_since and now - waiting_since > 120: parts.append("Waiting for " + peer_name + "…")
		else:
			if link.loss() >= 4: parts.append("Weak signal, losing " + str(link.loss()) + "%")
			if Engine.get_frames_per_second() < 50: parts.append("This device  " + str(int(Engine.get_frames_per_second())) + " fps")
			if peer_fps < 50: parts.append(peer_name + "  " + str(peer_fps) + " fps")
		ribbon.text = "      •      ".join(parts)

func _input(event):
	if not live or not sim or sim.ended or talking: return


	if event is InputEventKey and event.keycode not in [KEY_J, KEY_K, KEY_U, KEY_I, KEY_N, KEY_M, KEY_P, KEY_C]: return
	if event is InputEventJoypadButton and event.button_index not in [JOY_BUTTON_A, JOY_BUTTON_B, JOY_BUTTON_X, JOY_BUTTON_Y]: return
	if event is InputEventJoypadMotion or event is InputEventKey or event is InputEventJoypadButton or event is InputEventMouse:
		sim.r.mode = 0
		sim.r._input(event)
		sim.r.mode = 2

func _physics_process(_dt):
	if not live or not sim: return
	if sim.r.menu.visible:
		sim.r.menu.hide()
		sim.r.overlay.show()
		sim.r.paused = false
	var now = Time.get_ticks_msec()
	link.drain()
	if not live or not sim: return
	sim.reconcile()
	if now - last_progress > 8500 and not final_sent: return stop_match(peer_name + " stopped responding. Fight stopped.", "The connection dropped out. Fight stopped.")
	if not sim.ended:
		if not too_far_ahead():
			if sent < sim.received + sim.WINDOW and sent < sim.tick + sim.WINDOW:
				sent += 1
				var cmd = sim.capture()
				if talking: cmd = [0, 0, -1, 0, cmd[4]]
				sim.inputs[sent] = cmd
				outbox[sent] = cmd
			if sim.can_step() and sim.inputs.has(sim.tick):
				waiting_since = 0
				sim.run_tick()
			elif not waiting_since: waiting_since = now
	send_inputs()
	for n in sim.hashes.keys():
		if n > sim.received or n >= sim.tick: continue
		if sim.tick - n > 180: return stop_match("The two fights fell out of step. No result.")
		if not checked.has(n):
			checked[n] = true
			link.send({t = "check", m = number, n = n, value = sim.hashes[n], end = n == sim.final_tick})
		if checks.has(n):
			if checks[n] != sim.hashes[n]: return stop_match("The two fights fell out of step. No result.")
			sim.hashes.erase(n)
			checks.erase(n)
			checked.erase(n)
			if n == sim.final_tick and final_peer == n: final_sent = true
	if sim.ended and final_sent:

		if sim.r.ending < 112:
			sim.r._physics_process(1.0 / 60.0)
			return
		live = false
		phase = "result"
		var winner = sim.r.circuit.result * (1 if side == 0 else -1)
		if winner: wins[0 if winner > 0 else 1] += 1
		# The other side may still need our last inputs and check.
		send_inputs()
		over_at = now + 700
