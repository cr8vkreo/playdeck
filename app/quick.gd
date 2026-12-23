extends Node
# Quick play (beta): somebody, anywhere, who wants the same game right now.
#
# There is no list of players and no server of ours. Whoever searches sits down
# at a meeting point: a name at the introduction service made from the game and
# its version. If the name is free, we wait under it. If it is taken, somebody
# is waiting there, and we ask to be introduced, as with a friend. From then on
# it is an ordinary party of two. Only while searching is there a connection to
# the service for this, one at a time, and it ends by itself.
#
# Strangers get a name, a drawn picture and a way to reach us in this party.
# They do not become friends, and the microphone starts off.
#
# An open lobby is the same thing with a sign on the door: somebody waiting at a
# meeting point until a player comes. A search asks at all of them at once who
# is there and shows the answers; joining is what quick play does by itself.
signal changed
signal met(peer, who, first)  # first: we were waiting, so we host
const SPOTS := 6              # meeting points per game
const LONG := 600000          # ms until a search gives up
const AGAIN := 20000          # ms between two rounds of asking who is there
const Wires = preload("wires.gd")
var friends
var party
var wires := Wires.new()
var socket: WebSocketPeer
var on := false
var game := ""
var build := ""
var title := ""
var how := ""                 # "quick", "host": an open lobby, "look": a search
var sign_text := ""           # what our lobby says about itself
var lobbies := {}             # meeting point -> {name, line, at}
var phase := ""               # "rest", "claim", "hold", "ask", "look"
var spot := 0
var me := ""
var token := ""
var until := 0                # of this phase
var ends := 0                 # of the search
var beat := 0
var open := false
var word := ""
var closing := 0
var avoid := {}               # peers we do not want to meet again

func setup(f, p):
	friends = f
	party = p
	add_child(wires)
	wires.stun = friends.wires.stun
	wires.signaler = func (kind, to, payload):
		if socket and socket.get_ready_state() == WebSocketPeer.STATE_OPEN:
			socket.send_text(JSON.stringify({type = kind, dst = to, payload = payload}))
	wires.arrived.connect(hear)

static func meeting(id: String, hash_of: String, n: int) -> String:
	return "cr8vq-%s-%d" % [("quick:" + id + ":" + hash_of).sha256_text().left(24), n]

# Empty when a search can start.
func obstacle() -> String:
	if party.live() and party.size() > 1: return "You already have company. Leave the party first."
	return ""

func begin(id: String, hash_of: String, called: String, what := "quick", words := ""):
	if on or obstacle() != "": return
	how = what
	sign_text = plain(words)
	lobbies = {}
	friends.enable()
	on = true
	game = id
	build = hash_of
	title = called
	token = friends.random(8)
	ends = Time.get_ticks_msec() + LONG * (3 if how == "host" else 1)
	spot = 0
	say({"host": "Opening your lobby…", "look": "Searching for lobbies…"}.get(how, "Looking for somebody to play…"))
	rest(0)

func stop(why := ""):
	if not on: return
	on = false
	phase = ""
	lobbies = {}
	hang_up()
	# The last word may still be on its way.
	closing = Time.get_ticks_msec() + 1500
	say(why)

func say(text: String):
	word = text
	changed.emit()

func hang_up():
	open = false
	if socket:
		socket.poll()
		socket.close()
	socket = null

func rest(ms: int):
	hang_up()
	phase = "rest"
	until = Time.get_ticks_msec() + ms

func call_service(as_what: String, id: String):
	hang_up()
	phase = as_what
	me = id
	wires.me = id
	until = Time.get_ticks_msec() + 15000
	socket = WebSocketPeer.new()
	if socket.connect_to_url(friends.broker + "&id=" + id + "&token=" + token) != OK: rest(20000)

# Short words from a stranger, made harmless.
static func plain(s) -> String:
	if not s is String: return ""
	var out := ""
	for c in s.left(60):
		if c in " -/.,&:" or c.is_valid_int() or c.to_upper() != c.to_lower(): out += c
	return out.strip_edges().left(40)

# Asks at every meeting point who is waiting there.
func survey():
	var now := Time.get_ticks_msec()
	phase = "look"
	until = now + AGAIN
	wires.rest.clear()
	for n in SPOTS: wires.send(meeting(game, build, n), {type = "look", v = 1})

# Into one of the lobbies found.
func join(n: int):
	if not on or how != "look" or phase != "look" or not lobbies.has(n): return
	spot = n
	phase = "ask"
	until = Time.get_ticks_msec() + 16000
	say("Joining %s…" % lobbies[n].name)
	knock_at_spot()

func knock_at_spot():
	wires.send(meeting(game, build, spot), {type = "play", v = 1, peer = friends.me, name = friends.nickname, pic = drawn()})

func next_spot():
	if how == "look":
		lobbies.erase(spot)
		phase = "look"
		return say("That lobby is gone. Pick another one.")
	wires.stop()
	spot += 1
	if spot >= SPOTS and how == "host": return stop("Every lobby spot for this game is taken. Search for one and join it.")
	if spot >= SPOTS:
		spot = 0
		rest(15000 + randi() % 8000)
	else: rest(600)

func _process(_dt):
	var now := Time.get_ticks_msec()
	if closing and now > closing:
		closing = 0
		if not on: wires.stop()
	if not on: return
	if now > ends: return stop("Your lobby was open for half an hour. Open it again when you like." if how == "host" else "Nobody is looking right now. Try again later, or invite a friend.")
	if party.live() and party.size() > 1: return stop()
	if socket:
		socket.poll()
		var state := socket.get_ready_state()
		if state == WebSocketPeer.STATE_OPEN:
			for i in mini(socket.get_available_packet_count(), 16):
				var data := socket.get_packet()
				if data.size() <= 24576: service(JSON.parse_string(data.get_string_from_utf8()), now)
				if not socket: return
			if open and now >= beat:
				beat = now + 20000
				socket.send_text("{\"type\":\"HEARTBEAT\"}")
		elif state == WebSocketPeer.STATE_CLOSED:
			return rest(20000)
	match phase:
		"rest":
			if now >= until and friends.online:
				if how == "look": call_service("look", "cr8vq-" + friends.random(12))
				else: call_service("claim", meeting(game, build, spot))
		"look":
			for n in lobbies.keys():
				if now - lobbies[n].at > AGAIN * 2.2:
					lobbies.erase(n)
					changed.emit()
			if open and now > until: survey()
			elif open and until - now < AGAIN - 9000 and lobbies.is_empty() and not word.begins_with("No"): say("No open lobbies right now. Open one yourself and others will find it.")
		"claim":
			if now > until: rest(20000)
		"hold":
			# Everybody starts at the first point, so do not wait long at another.
			if until and now > until and wires.wires.is_empty():
				spot = 0
				rest(400)
		"ask":
			if now > until or open and not wires.wires.has(meeting(game, build, spot)): next_spot()

func service(m, now: int):
	if not m is Dictionary: return
	match m.get("type"):
		"OPEN":
			open = true
			beat = now + 20000
			if phase == "claim":
				phase = "hold"
				until = 0 if spot == 0 or how == "host" else now + 25000 + randi() % 10000
				say("Your lobby is open. You can play until somebody joins." if how == "host" else "Waiting for somebody else who wants to play…")
			elif phase == "ask":
				until = now + 16000
				knock_at_spot()
			elif phase == "look": survey()
		"ID-TAKEN":
			if phase == "claim" and how == "host": next_spot()
			elif phase == "claim": call_service("ask", "cr8vq-" + friends.random(12))
			else: rest(20000)
		"ERROR": rest(30000)
		"EXPIRE", "LEAVE":
			if m.get("src") is String: wires.absent(m.src)
		"OFFER", "ANSWER":
			if not m.get("src") is String or not m.get("payload") is Dictionary: return
			if m.type == "ANSWER": wires.answer(m.src, m.payload)
			elif phase == "hold": wires.offer(m.src, m.payload)

# A photo is for friends. Strangers see a drawn one, or the first letter.
func drawn() -> String:
	return friends.pic if friends.pic.length() <= 8 else ""

func hear(src: String, p: Dictionary):
	if not on: return
	match p.get("type"):
		"play":
			if phase != "hold": return
			var who: String = friends.person(p.get("name"))
			if not party.good_peer(p.get("peer")) or p.peer == friends.me or who == "" or avoid.has(p.peer): return wires.send(src, {type = "full"})
			wires.trust(src)
			var seat: Dictionary = party.open_to(p.peer, who)
			if seat.is_empty(): return wires.send(src, {type = "full"})
			wires.send(src, seat.merged({type = "seat", peer = friends.me, name = friends.nickname, pic = drawn()}))
			say("Found %s. Connecting…" % who)
			met.emit(p.peer, who, true)
			stop(word)
		"seat":
			if phase != "ask" or src != meeting(game, build, spot): return
			var who: String = friends.person(p.get("name"))
			if who == "" or avoid.has(p.get("peer")) or not party.come_in(p): return next_spot()
			say("Found %s. Connecting…" % who)
			met.emit(p.peer, who, false)
			stop(word)
		"look":
			if phase == "hold": wires.send(src, {type = "lobby", name = friends.nickname, line = sign_text})
		"lobby":
			if how != "look": return
			var who: String = friends.person(p.get("name"))
			for n in SPOTS:
				if who == "" or src != meeting(game, build, n): continue
				lobbies[n] = {name = who, line = plain(p.get("line")), at = Time.get_ticks_msec()}
				if phase == "look": say("%d open %s" % [lobbies.size(), "lobby" if lobbies.size() == 1 else "lobbies"])
		"full":
			if phase == "ask": next_spot()
