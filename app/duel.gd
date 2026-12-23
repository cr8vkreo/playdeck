extends Node
signal changed
signal launch_match
signal closed(reason)
signal said(text)
signal friend_note(note)
const Link = preload("duel_link.gd")
const Simulation = preload("rollback.gd")
const PICKS = ["BRASS", "FUSE", "KITE", "OX", "VESPER", "SWITCH", "CROWN", "BANKS", "ZIP", "SLATE", "GHOST", "RELAY", "JINX", "ANVIL", "ACE", "DYNAMO", "DARIUS", "DUCHESS", "MY FIGHTER 1", "MY FIGHTER 2"]
const CUSTOM = 18            # these two were made in the game's own editor
const RULES = ["Boxing", "Bare  /  Flash KO", "Bare  /  Grit"]
var link = Link.new()
var lan = false
var pick = 0
var fighters = PICKS.size()  # older Ringside builds have fewer
var own = [null, null]       # what we made there: {name, look}
var guest = null             # the made fighter the other side brings
var arena = 0                # the room creator's last arena
var rules = 0
var game_id = ""
var build = ""
var nickname = ""
var peer_name = ""
var opponent = -1
var confirmed = false
var other_ready = false
var phase = "idle"
var info = "Create a private room or join with a friend’s code."
var side = 0
var host = false
var score = -1
var peer_score = -1
var latency = 0
var last_frame = 0
var stalls = 0
var go_at = 0
var other_loaded = false
var sim
var ribbon: Label
var result: Label
var sent = -1
var checks = {}
var checked = {}
var waiting_since = 0
var final_peer = -1
var final_sent = false

var last_progress = 0
var live = false
var clock_label: Label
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

func begin(creator, code, id, hash_value, alias):
	phase = "pairing"
	if pick >= fighters: pick = 0
	side = 0 if creator else 1
	peer_name = ""
	game_id = id
	build = hash_value
	nickname = alias
	opponent = -1
	guest = null
	confirmed = false
	other_ready = false
	host = false
	score = -1
	peer_score = -1
	latency = 0
	last_frame = 0
	stalls = 0
	go_at = 0
	other_loaded = false
	sent = -1
	outbox.clear()
	confirmed_to = -1
	lead = 0.0
	peer_lead = 0.0
	ease_at = 0
	peer_fps = 60
	peer_card = ""
	talking = false
	checks.clear()
	checked.clear()
	final_peer = -1
	final_sent = false
	waiting_since = 0
	last_progress = 0
	link.begin(creator, lan, code)

func close(reason = "Left the room."):
	if phase == "idle": return
	if link.open: link.send({t = "exit"})
	link.stop()
	phase = "idle"
	info = reason
	sim = null
	ribbon = null
	clock_label = null
	result = null
	live = false
	closed.emit(reason)
	changed.emit()

func on_connect():
	phase = "testing"
	info = "Testing the connection…"
	link.send({t = "hello", v = 5, card = card, id = game_id, build = build, alias = nickname, pick = pick, made = mine(), arena = arena, rules = rules})
	changed.emit()

# The made fighter we are bringing, if we picked one.
func mine():
	return own[pick - CUSTOM] if pick >= CUSTOM else null

func called(n: int, made) -> String:
	if n >= CUSTOM and made is Dictionary and made.get("name") is String:
		var clean = ""
		for c in made.name.to_upper().left(10):
			if c in "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789 -.'": clean += c
		if clean.strip_edges() != "": return clean.strip_edges()
	return PICKS[n]

func my_name() -> String: return called(pick, mine())
func their_name() -> String: return called(opponent, guest)

# Only the shape is checked here. The game checks every value before it
# builds anything from it, and does so the same way on both sides.
func valid_made(v, n := 0) -> bool:
	return (v == null and n < CUSTOM) or (v is Dictionary and v.get("name") is String and v.name.length() <= 40 and v.get("look") is Array and v.look.size() <= 64)

func choose(delta):
	if confirmed or phase not in ["idle", "lobby"]: return
	pick = posmod(pick + delta, fighters)
	# Not the champion, and not an empty slot of our own.
	while pick == 6 or (pick >= CUSTOM and mine() == null): pick = posmod(pick + signi(delta), fighters)
	if link.open: link.send({t = "pick", value = pick, made = mine()})
	changed.emit()

func confirm():
	if phase != "lobby" or confirmed: return
	confirmed = true
	link.send({t = "confirmed"})
	start_if_ready()
	changed.emit()

func start_if_ready():
	if not confirmed or not other_ready or phase != "lobby": return
	phase = "loading"
	info = "Loading both corners…"
	launch_match.emit()

func loaded(game, layer):
	sim = Simulation.new()
	var corners = [pick, opponent] if side == 0 else [opponent, pick]
	var brought = [mine(), guest] if side == 0 else [guest, mine()]
	if "SEAT" in game.Roster:
		for i in 2:
			if corners[i] < CUSTOM: continue
			# Both consoles stand the same two fighters in the same seats.
			game.Roster.made[game.Roster.SEAT - CUSTOM + i] = null
			game.Roster.seat(i, JSON.parse_string(JSON.stringify(brought[i])))
			corners[i] = game.Roster.SEAT + i
		game.circuit.arena = arena
	game.circuit.picks = corners
	game.circuit.speed = 100
	game.menu.rules = rules
	game.start_match(2, rules != 0)
	sim.setup(game, side)
	ribbon = Label.new()
	ribbon.position = Vector2(0, 763)
	ribbon.size = Vector2(1280, 37)
	ribbon.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ribbon.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	ribbon.add_theme_font_size_override("font_size", 16)
	ribbon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var box = StyleBoxFlat.new()
	box.bg_color = Color("0c1525")
	ribbon.add_theme_stylebox_override("normal", box)
	layer.add_child(ribbon)
	clock_label = Label.new()
	clock_label.position = Vector2(524, 690) if not "close" in game else Vector2(538, 84)
	clock_label.size = Vector2(232, 28) if not "close" in game else Vector2(204, 26)
	clock_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	clock_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	clock_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	clock_label.add_theme_font_size_override("font_size", 14)
	clock_label.add_theme_color_override("font_color", Color("ffca64"))
	clock_label.add_theme_stylebox_override("normal", box)
	layer.add_child(clock_label)
	result = Label.new()
	result.position = Vector2(210, 291)
	result.size = Vector2(860, 180)
	result.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	result.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	result.add_theme_font_size_override("font_size", 34)
	result.mouse_filter = Control.MOUSE_FILTER_IGNORE
	result.add_theme_stylebox_override("normal", box)
	layer.add_child(result)
	result.text = "WAITING FOR BOTH CORNERS"
	link.send({t = "loaded"})
	begin_clock()

func begin_clock():
	if phase == "loading" and host and sim and other_loaded and not go_at:
		link.send({t = "start"})
		go_at = Time.get_ticks_msec() + 3200 + mini(latency / 2, 300)

func valid_pick(v):
	return typeof(v) in [TYPE_INT, TYPE_FLOAT] and v >= 0 and v < fighters and v == int(v) and v != 6

func on_packet(m):
	var now = Time.get_ticks_msec()
	match m.get("t"):
		"exit": close("Your opponent left the room.")
		"keep": pass
		"hello":
			if phase != "testing" or opponent >= 0: return
			if m.get("id") != game_id or m.get("build") != build or m.get("v") != 5:
				return close("Your versions don’t match. Update CR8V Games and Ringside on both devices.")
			if not valid_pick(m.get("pick")) or not valid_made(m.get("made"), m.pick) or m.get("rules") not in [0.0, 1.0, 2.0] or not m.get("alias") is String:
				return close("Invalid room settings.")
			opponent = int(m.pick)
			guest = m.get("made")
			if not link.creator and m.get("arena") is float: arena = clampi(int(m.arena), 0, 7)
			peer_name = m.alias.strip_edges().replace("\n", " ").replace("\r", " ").left(18)
			if not link.creator: rules = int(m.rules)
			if m.get("card") is String and m.card.length() == 37: peer_card = m.card
			changed.emit()
		"say":
			if m.get("text") is String: said.emit(m.text)
		"friend": friend_note.emit(m)
		"score":
			if phase != "testing" or not m.get("value") is float: return
			peer_score = clampi(int(m.value), 0, 9999)
			elect()
		"pick":
			if phase in ["testing", "lobby"] and not other_ready and valid_pick(m.get("value")) and valid_made(m.get("made"), m.value):
				opponent = int(m.value)
				guest = m.get("made")
				changed.emit()
		"confirmed":
			if phase != "lobby": return
			other_ready = true
			start_if_ready()
			changed.emit()
		"loaded":
			if phase != "loading": return
			other_loaded = true
			begin_clock()
		"start":
			if phase == "loading" and not host and sim and not go_at: go_at = now + 3200
		"i":
			if not sim or phase not in ["loading", "fight"]: return
			if not take_inputs(m): return close("Input stream interrupted. Start a new room.")
			last_progress = now
		"check":
			if not sim or not m.get("n") is float or not m.get("value") is float: return
			var n = int(m.n)
			if n < sim.tick - 180 or n > sim.tick + 60 or (n % 60 != 59 and m.get("end") != true): return
			checks[n] = int(m.value)
			if m.get("end") == true: final_peer = n
			if checks.size() > 6: close("Too many unconfirmed results.")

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
	link.send_fast({t = "i", n = sent, a = sim.received, l = sim.tick - sim.received, f = int(Engine.get_frames_per_second()), c = cmds})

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
	if score < 0 or peer_score < 0 or opponent < 0 or phase != "testing": return
	host = score < peer_score or (score == peer_score and link.creator)
	phase = "lobby"
	info = "Both players must ready up. The connection check picked the match coordinator."
	changed.emit()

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
		clock_label.text = "NETPLAY" if sim.r.bare else "NETPLAY   /   RD " + str(sim.r.round_no) + " OF 3"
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
	if now - last_progress > 8500 and not final_sent: return close("Opponent stopped sending inputs. Match cancelled.")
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
		if sim.tick - n > 180: return close("Opponent did not confirm the match state.")
		if not checked.has(n):
			checked[n] = true
			link.send({t = "check", n = n, value = sim.hashes[n], end = n == sim.final_tick})
		if checks.has(n):
			if checks[n] != sim.hashes[n]: return close("The two fights fell out of sync. No result was awarded.")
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
		var winner = sim.r.circuit.result
		result.text = ("DRAW" if winner == 0 else ("YOU WIN" if winner == (1 if side == 0 else -1) else "YOU LOSE")) + "\n" + ("KNOCKOUT" if sim.r.circuit.knockout else "DECISION") + "    /    F10 TO RETURN"
		result.show()
