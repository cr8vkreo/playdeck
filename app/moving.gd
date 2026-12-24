extends Node
# The same account on another device, without a server that keeps anything:
# the old device shows a code, the new one types it, the old one says yes, and
# a backup (backup.gd) goes straight across.
#
# The introduction service sees two ids that exist for this once. The code is
# never sent: it makes the id and the key, and both are stretched, so nobody
# can guess it back. It works one time, for one device and a quarter of an hour.
signal changed
const Friends = preload("friends.gd")
const Link = preload("duel_link.gd")
const Wires = preload("wires.gd")
const Backup = preload("backup.gd")
const LONG := 12
const PART := 12000           # bytes in a note; sealed it still fits friends.gd's limit
const AHEAD := 8              # parts asked for at once
const LIFE := 15 * 60000
const LARGEST := 32 * 1024 * 1024
const OUT := "user://moving_out.cr8vbackup"
const IN := "user://moving_in.cr8vbackup"
var broker: String = Friends.BROKER
var socket: WebSocketPeer
var wires := Wires.new()
var relay
var version := ""
var prepare := func (): pass  # writes down what is only in memory
var stage := ""               # give, asked, sending, given / take, waiting, getting, got / failed
var word := ""
var code := ""
var other := ""               # what the other device calls itself
var key := ""
var me := ""
var peer := ""
var until := 0
var next := 0
var try_at := 0
var beat := 0
var open_ := false
var data := PackedByteArray()
var sum := ""
var parts := []               # what came in, by number
var asked := {}               # number -> when we last asked
var count := 0
var had := 0

func _ready():
	add_child(wires)
	wires.stun = Friends.STUN.duplicate()
	wires.signaler = func (kind, to, payload):
		if socket and socket.get_ready_state() == WebSocketPeer.STATE_OPEN:
			socket.send_text(JSON.stringify({type = kind, dst = to, payload = payload}))
	wires.known = func (p): return p == peer
	wires.arrived.connect(receive)

func busy() -> bool: return stage in ["give", "asked", "sending", "take", "waiting", "getting"]
func share() -> float: return clampf(float(had) / maxi(count, 1), 0.0, 1.0)
func shown() -> String: return " ".join([code.left(4), code.substr(4, 4), code.substr(8)])

static func device() -> String:
	return {"macOS": "Mac", "Windows": "Windows PC", "Linux": "Linux computer", "Android": "Android device"}.get(OS.get_name(), "device")

func turn(to: String, text := ""):
	stage = to
	word = text
	changed.emit()

func begin(with: String):
	stop()
	code = with
	key = Link.stretch("move-key:" + code)
	wires.relay = relay
	until = Time.get_ticks_msec() + LIFE

func give():
	begin(Link.generate(LONG))
	me = Friends.address(Link.stretch("move:" + code))
	turn("give")

func take(with: String):
	begin(Link.clean(with))
	me = "cr8v-" + Friends.random(16)
	peer = Friends.address(Link.stretch("move:" + code))
	turn("take", "Looking for the other device…")

func stop():
	if peer != "" and busy(): tell({type = "bye"})
	if socket: socket.close()
	socket = null
	wires.stop()
	open_ = false
	peer = ""
	other = ""
	data = PackedByteArray()
	parts = []
	asked = {}
	count = 0
	had = 0
	try_at = 0
	next = 0
	for file in [OUT, IN]:
		if FileAccess.file_exists(file): DirAccess.remove_absolute(file)
	stage = ""
	word = ""

func fail(text: String):
	stop()
	turn("failed", text)

func tell(note: Dictionary):
	wires.me = me
	wires.send(peer, Friends.seal(key, me, peer, "move", note))

# ---- The old device --------------------------------------------------------

func yes():
	if stage != "asked": return
	prepare.call()
	var why: String = Backup.make(OUT, version)
	if why != "": return fail(why)
	data = FileAccess.get_file_as_bytes(OUT)
	DirAccess.remove_absolute(OUT)
	if data.is_empty() or data.size() > LARGEST: return fail("There is too much to send. Use a backup file instead.")
	sum = data_sum(data)
	count = ceili(data.size() / float(PART))
	turn("sending", "Sending…")
	offer()

func no():
	if stage != "asked": return
	tell({type = "no"})
	fail("Nothing was sent.")

func offer(): tell({type = "offer", size = data.size(), sum = sum})

static func data_sum(bytes: PackedByteArray) -> String:
	var h := HashingContext.new()
	h.start(HashingContext.HASH_SHA256)
	h.update(bytes)
	return h.finish().hex_encode()

# ---- What arrives ----------------------------------------------------------

func receive(src: String, p: Dictionary):
	if src != peer and not (stage == "give" and peer == ""): return
	if p.get("k") != "move": return
	var note := Friends.unseal(key, src, me, p)
	if note.is_empty(): return
	wires.trust(src)
	match note.get("type"):
		"hello":
			if stage == "give":
				peer = src
				other = Friends.clean(note.get("device"), 24)
				if other == "": other = "device"
				turn("asked")
			if stage == "asked": tell({type = "wait", device = device()})
			elif stage == "sending": offer()
		"want":
			if stage != "sending" or not note.get("i") is float: return
			var i := int(note.i)
			if i < 0 or i >= count: return
			had = maxi(had, i + 1)
			tell({type = "part", i = i, d = Marshalls.raw_to_base64(data.slice(i * PART, (i + 1) * PART))})
			changed.emit()
		"done":
			if stage != "sending": return
			var to := other
			over()
			other = to
			turn("given", "It is on the other device now.")
		"wait":
			if stage == "take":
				other = Friends.clean(note.get("device"), 24)
				turn("waiting", "Found it. Now say yes on the other device.")
		"no":
			if stage in ["take", "waiting"]: fail("The other device said no.")
		"bye":
			if busy(): fail("The other device stopped.")
		"offer":
			if not stage in ["take", "waiting"] or not note.get("size") is float or not note.get("sum") is String: return
			if note.size < 1 or note.size > LARGEST: return fail("What came is not a CR8V Station backup.")
			count = ceili(int(note.size) / float(PART))
			sum = note.sum
			parts.resize(count)
			turn("getting", "Bringing it over…")
			ask_on()
		"part":
			if stage != "getting" or not note.get("i") is float or not note.get("d") is String: return
			var i := int(note.i)
			if i < 0 or i >= count or parts[i] != null: return
			var bytes := Marshalls.base64_to_raw(note.d)
			if bytes.is_empty() or bytes.size() > PART: return
			parts[i] = bytes
			asked.erase(i)
			had += 1
			if had == count: finish()
			else: ask_on()
			changed.emit()

func ask_on():
	var now := Time.get_ticks_msec()
	for i in asked:
		if now - asked[i] > 3000:
			asked[i] = now
			tell({type = "want", i = i})
	var i := 0
	while asked.size() < AHEAD and i < count:
		if parts[i] == null and not asked.has(i):
			asked[i] = now
			tell({type = "want", i = i})
		i += 1

func finish():
	var all := PackedByteArray()
	for part in parts: all.append_array(part)
	if data_sum(all) != sum: return fail("It arrived damaged. Try again.")
	tell({type = "done"})
	over()
	var f := FileAccess.open(IN, FileAccess.WRITE)
	if not f or not f.store_buffer(all): return fail("The disk may be full.")
	f.close()
	if OS.get_name() in ["Linux", "macOS"]: FileAccess.set_unix_permissions(IN, 384)
	var b := Backup.look(IN)
	if b.error != "": return fail(b.error)
	turn("got", "%d game save%s, your friends, trophies and settings." % [b.games, "" if b.games == 1 else "s"])

# The connection has done its work; the last note still goes out.
func over():
	if socket: socket.close()
	socket = null
	wires.stop()
	peer = ""
	data = PackedByteArray()
	parts = []
	asked = {}

# Puts it in place. Afterwards the launcher has to start afresh.
func put_in() -> String:
	if stage != "got": return "There is nothing to put in place."
	var why := Backup.put_back(IN, true)
	if why == "":
		# Both devices are the same person, and each needs a ticket of its own at
		# the introduction service. An online account signs in by itself.
		var cfg := ConfigFile.new()
		if cfg.load("user://wifi.cfg") == OK and cfg.has_section_key("friends", "token"):
			cfg.erase_section_key("friends", "token")
			cfg.save("user://wifi.cfg")
			if OS.get_name() in ["Linux", "macOS"]: FileAccess.set_unix_permissions("user://wifi.cfg", 384)
	DirAccess.remove_absolute(IN)
	stage = ""
	return why

# ---- Connection ------------------------------------------------------------

func _process(_dt):
	if not busy(): return
	var now := Time.get_ticks_msec()
	if now > until: return fail("The code ran out. Make a new one." if stage in ["give", "asked", "sending"] else "Nobody answered. Is the code still on the screen of the other device?")
	if not socket:
		if now < try_at: return
		try_at = now + 4000
		open_ = false
		socket = WebSocketPeer.new()
		if socket.connect_to_url(broker + "&id=" + me + "&token=" + Friends.random(16)) != OK: socket = null
		return
	socket.poll()
	var state := socket.get_ready_state()
	if state == WebSocketPeer.STATE_OPEN:
		for i in mini(socket.get_available_packet_count(), 24):
			var bytes := socket.get_packet()
			if bytes.size() <= 24576: hub(JSON.parse_string(bytes.get_string_from_utf8()))
			if not socket: return
		if now > beat:
			beat = now + 20000
			socket.send_text("{\"type\":\"HEARTBEAT\"}")
	elif state == WebSocketPeer.STATE_CLOSED:
		socket = null
		if not open_ and stage in ["give", "take"]:
			word = "No connection. Trying again…"
			changed.emit()
		return
	if open_ and now > next:
		next = now + 2000
		if stage in ["take", "waiting"]: tell({type = "hello", device = device()})
		elif stage == "getting": ask_on()

func hub(m):
	if not m is Dictionary: return
	match m.get("type"):
		"OPEN":
			open_ = true
			next = 0
			if word.begins_with("No connection"): turn(stage, "Looking for the other device…" if stage == "take" else "")
		"EXPIRE", "LEAVE":
			if m.get("src") is String and not wires.ready_for(m.src):
				wires.absent(m.src)
				wires.wake(m.src)
				if stage == "take" and word != "No device shows this code. Check it, and keep the other one open.": turn("take", "No device shows this code. Check it, and keep the other one open.")
		"OFFER", "ANSWER":
			if not m.get("src") is String or not m.get("payload") is Dictionary: return
			wires.me = me
			if m.type == "OFFER": wires.offer(m.src, m.payload)
			else: wires.answer(m.src, m.payload)
