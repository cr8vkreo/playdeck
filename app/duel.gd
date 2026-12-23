extends Node
signal changed
signal launch_match
signal closed(reason)
const Link = preload("duel_link.gd")
const Simulation = preload("rollback.gd")
const PICKS = ["BRASS", "FUSE", "KITE", "OX", "VESPER", "SWITCH", "CROWN", "BANKS", "ZIP", "SLATE", "GHOST", "RELAY", "JINX", "ANVIL", "ACE"]
const RULES = ["Boxing", "Bare  /  Flash KO", "Bare  /  Grit"]
var link = Link.new()
var lan = false
var pick = 0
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
var samples = []
var next_ping = 0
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


func _ready():
	add_child(link)
	link.connected.connect(on_connect)
	link.packet.connect(on_packet)
	link.failed.connect(close)
	link.status_changed.connect(func (): info = link.status; changed.emit())

func begin(creator, code, id, hash_value, alias, friend_ip = ""):
	phase = "pairing"
	side = 0 if creator else 1
	peer_name = ""
	game_id = id
	build = hash_value
	nickname = alias
	opponent = -1
	confirmed = false
	other_ready = false
	host = false
	score = -1
	peer_score = -1
	latency = 0
	samples.clear()
	next_ping = 0
	last_frame = 0
	stalls = 0
	go_at = 0
	other_loaded = false
	sent = -1
	checks.clear()
	checked.clear()
	final_peer = -1
	final_sent = false
	waiting_since = 0
	last_progress = 0
	link.begin(creator, lan, code, friend_ip)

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
	link.send({t = "hello", v = 1, id = game_id, build = build, alias = nickname, pick = pick, rules = rules})
	changed.emit()

func choose(delta):
	if confirmed or phase not in ["idle", "lobby"]: return
	pick = posmod(pick + delta, PICKS.size())
	if pick == 6: pick = posmod(pick + delta, PICKS.size())
	if link.open: link.send({t = "pick", value = pick})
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
	game.circuit.picks = [pick, opponent] if side == 0 else [opponent, pick]
	game.circuit.speed = 90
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
	clock_label.position = Vector2(524, 690)
	clock_label.size = Vector2(232, 28)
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
	return typeof(v) in [TYPE_INT, TYPE_FLOAT] and v >= 0 and v < PICKS.size() and v == int(v) and v != 6

func on_packet(m):
	var now = Time.get_ticks_msec()
	match m.get("t"):
		"exit": close("Your opponent left the room.")
		"keep": pass
		"hello":
			if phase != "testing" or opponent >= 0: return
			if m.get("id") != game_id or m.get("build") != build or m.get("v") != 1:
				return close("Select the same Ringside edition and install matching updates.")
			if not valid_pick(m.get("pick")) or m.get("rules") not in [0.0, 1.0, 2.0] or not m.get("alias") is String:
				return close("Invalid room settings.")
			opponent = int(m.pick)
			peer_name = m.alias.strip_edges().replace("\n", " ").replace("\r", " ").left(18)
			if not link.creator: rules = int(m.rules)
			changed.emit()
		"ping":
			if m.get("ms") is float: link.send({t = "pong", ms = m.ms})
		"pong":
			if not m.get("ms") is float: return
			var ms = clampi(now - int(m.ms), 0, 2000)
			if phase == "testing" and samples.size() < 9:
				samples.append(ms)
				if samples.size() == 9:
					samples.sort()
					latency = samples[4]
					score = latency + 2 * (samples[8] - samples[4]) + mini(stalls, 300) + mini(link.setup_ms / 10, 200)
					link.send({t = "score", value = score})
					elect()
			elif phase == "fight": latency = (latency * 3 + ms) / 4
		"score":
			if phase != "testing" or not m.get("value") is float: return
			peer_score = clampi(int(m.value), 0, 9999)
			elect()
		"pick":
			if phase in ["testing", "lobby"] and not other_ready and valid_pick(m.get("value")):
				opponent = int(m.value)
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
			if not m.get("n") is float or m.n != sim.received + 1 or not sim.receive(int(m.n), m.get("cmd")):
				return close("Input stream interrupted. Start a new room.")
			last_progress = now
		"check":
			if not sim or not m.get("n") is float or not m.get("value") is float: return
			var n = int(m.n)
			if n < sim.tick - 180 or n > sim.tick + 60 or (n % 60 != 59 and m.get("end") != true): return
			checks[n] = int(m.value)
			if m.get("end") == true: final_peer = n
			if checks.size() > 6: close("Too many unconfirmed results.")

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
	if now >= next_ping:
		next_ping = now + (100 if phase == "testing" else 1400)
		link.send({t = "ping", ms = now})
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
		var prefix = "YOU   /   " + ("BLUE" if side == 0 else "RED")
		ribbon.text = prefix + "      •      " + str(latency) + " ms      •      " + ("Waiting for inputs…" if waiting_since and now - waiting_since > 120 else "Direct match") + "      •      F10 or hold Start to leave"

func _input(event):
	if not live or not sim or sim.ended: return


	if event is InputEventKey and event.keycode not in [KEY_J, KEY_K, KEY_U, KEY_I, KEY_N, KEY_M, KEY_P, KEY_C]: return
	if event is InputEventJoypadButton and event.button_index not in [JOY_BUTTON_A, JOY_BUTTON_B, JOY_BUTTON_X, JOY_BUTTON_Y, JOY_BUTTON_RIGHT_STICK]: return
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
	sim.reconcile()
	if now - last_progress > 8500 and not final_sent: return close("Opponent stopped sending inputs. Match cancelled.")
	if not sim.ended:
		if sent < sim.received + sim.WINDOW and sent < sim.tick + sim.WINDOW:
			sent += 1
			var cmd = sim.capture()
			sim.inputs[sent] = cmd
			link.send({t = "i", n = sent, cmd = cmd})
		if sim.can_step() and sim.inputs.has(sim.tick):
			waiting_since = 0
			sim.run_tick()
		elif not waiting_since: waiting_since = now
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
