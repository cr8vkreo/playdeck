extends SceneTree
# With a relay, two launchers meet without either learning where the other is.
# Needs a TURN server on this machine: see tests/relay.sh.
const Relay = preload("res://relay.gd")
var failures := 0
var sent := []
var mine := []
var vault = load("res://vault.gd").new()
var key: CryptoKey

func expect(ok: bool, story: String):
	if not ok: failures += 1
	print("PASS " if ok else "FAIL ", story)

func till(story: String, check: Callable, seconds := 25.0):
	var end := Time.get_ticks_msec() + int(seconds * 1000)
	while Time.get_ticks_msec() < end and not check.call(): await process_frame
	expect(check.call(), story)

func _initialize(): run.call_deferred()

func entry(more := {}) -> Dictionary:
	var d := {format = 1, kind = "relay", until = int(Time.get_unix_time_from_system()) + 3600, servers = [{urls = ["turn:127.0.0.1:34780?transport=udp", "turn:127.0.0.1:34780?transport=tcp", "stun:127.0.0.1:34780"], username = "u", credential = "p"}]}
	d.merge(more, true)
	return JSON.parse_string(JSON.stringify(d))

# Signed by a key made for this run.
func signed(d) -> String:
	var data := JSON.stringify(d).to_utf8_buffer()
	return Marshalls.raw_to_base64(data) + "." + Marshalls.raw_to_base64(vault.crypto.sign(HashingContext.HASH_SHA256, vault.sha(data), key))

func made(d) -> Relay:
	var r := Relay.new()
	r.setup(ConfigFile.new(), vault)
	r.accept(signed(d))
	return r

func run():
	key = vault.crypto.generate_rsa(2048)
	vault.key = CryptoKey.new()
	vault.key.load_from_string(key.save_to_string(true), true)
	for a in IP.get_local_addresses():
		if not a.begins_with("127.") and not ":" in a: mine.append(a)
	# The words themselves.
	var r = made(entry())
	expect(r.fresh() and r.hides() and r.servers[0].urls == ["turn:127.0.0.1:34780?transport=udp"], "the relay in the feed is taken, UDP only")
	var line: String = r.line
	var changed := Marshalls.raw_to_base64(Marshalls.base64_to_raw(line.get_slice(".", 0)).get_string_from_utf8().replace("127.0.0.1", "127.6.6.6").to_utf8_buffer()) + "." + line.get_slice(".", 1)
	for bad in [changed, "x.y", "", signed(entry({kind = "access"}))]:
		r.accept(line)
		r.accept(bad)
		expect(not r.exists() and not r.hold(), "an entry that is not a signed relay is not")
	r.accept(line)
	var again := Relay.new()
	again.setup(r.settings, vault)
	expect(again.fresh(), "it is there before the first look at the feed")
	# The very line the workflow writes.
	if OS.get_environment("RELAY_LINE") != "":
		var ours = vault.key
		vault.key = CryptoKey.new()
		vault.key.load(OS.get_environment("RELAY_PUB"), true)
		again.accept(OS.get_environment("RELAY_LINE"))
		expect(again.fresh() and again.servers[0].username == "x", "the launcher reads what the workflow writes")
		vault.key = ours
	r = made(entry({until = 5}))
	expect(r.hold(), "a password that ran out stops connections instead of opening them")
	r.settings.set_value("relay", "hide", false)
	expect(not r.hold() and not r.hides(), "unless hiding is switched off")
	var dirty := "v=0\r\no=rtc 1 0 IN IP4 203.0.113.9\r\ns=-\r\nc=IN IP4 203.0.113.9\r\na=candidate:1 1 UDP 2122317823 192.168.1.7 5000 typ host\r\na=candidate:2 1 UDP 1686109951 203.0.113.9 5000 typ srflx raddr 192.168.1.7 rport 5000\r\na=candidate:3 1 UDP 8331263 198.51.100.4 6000 typ relay raddr 203.0.113.9 rport 5000\r\n"
	var tidy := Relay.clean(dirty)
	expect(not "203.0.113" in tidy and not "192.168" in tidy and "198.51.100.4 6000 typ relay" in tidy, "only the relay's address leaves the device")
	# Two launchers.
	var two := []
	for n in 2:
		var f = load("res://friends.gd").new()
		f.settings = ConfigFile.new()
		f.store = "user://relay_test%d.cfg" % n
		f.nickname = ["Dre", "Marcus"][n]
		f.identity()
		root.add_child(f)
		f.set_process(false)
		f.wires.stun = []
		f.wires.relay = made(entry())
		f.online = true
		two.append(f)
	var a = two[0]
	var b = two[1]
	for f in two:
		f.wires.signaler = func (kind, to, payload):
			sent.append(payload.sdp.sdp)
			for other in two:
				if other.me == to: other.hub({type = kind, src = f.me, dst = to, payload = payload}, Time.get_ticks_msec())
	a.request(b.code)
	var o = a.outgoing.keys()[0]
	a.post(a.outgoing[o].peer, "new", a.outgoing[o].secret, {type = "ask", id = o, key = a.outgoing[o].key})
	await till("a friend request arrives through the relay", func (): return b.incoming.size() == 1)
	b.answer(o, true)
	await till("both see each other", func (): return a.seen.has(o) and b.seen.has(o))
	expect(sent.size() >= 2 and sent.all(func (s): return not " typ host" in s and not " typ srflx" in s and " typ relay" in s), "nothing but relay routes was sent")
	expect(sent.all(func (s): return not mine.any(func (ip): return s.contains("raddr " + ip) or s.contains("c=IN IP4 " + ip))), "and no word of our own address")
	# One side opens up, the other still hides.
	b.wires.relay.settings.set_value("relay", "hide", false)
	for f in two:
		f.wires.shut(f.peers[o].peer)
		f.wires.rest.clear()
	sent.clear()
	b.say(o, "still there?")
	await till("a hidden player still meets one who does not hide", func (): return a.unread.get(o) == 1)
	# The match connection.
	var links := []
	for n in 2:
		var l = load("res://duel_link.gd").new()
		l.stun = []
		l.relay = made(entry())
		root.add_child(l)
		links.append(l)
	var said := []
	for n in 2: links[n].introduce.connect(func (note):
		said.append(note.s)
		links[1 - n].introduced(JSON.parse_string(JSON.stringify(note))))
	links[0].begin(true)
	links[1].begin(false)
	await till("a match runs through the relay", func (): return links[0].open and links[1].open)
	expect(said.all(func (s): return not " typ host" in s and " typ relay" in s), "and hides both players")
	print("Relay failures ", failures)
	for l in links: l.stop()
	quit(failures)
