extends SceneTree
# An account goes from one device to another over a direct connection, with a
# stand-in for the introduction service. Run by tests/moving.sh.
var failures := 0

func expect(ok: bool, story: String):
	if not ok: failures += 1
	print("PASS " if ok else "FAIL ", story)

func _initialize(): call_deferred("run")

func till(story: String, check: Callable, seconds := 20.0):
	var end := Time.get_ticks_msec() + int(seconds * 1000)
	while Time.get_ticks_msec() < end and not check.call(): await process_frame
	expect(check.call(), story)

var both := []
var heard := []
func pair():
	for m in both: m.queue_free()
	both = []
	for n in 2:
		var m = load("res://moving.gd").new()
		root.add_child(m)
		m.set_process(false)
		m.wires.stun = []
		both.append(m)
	for m in both:
		m.wires.signaler = func (kind, to, payload):
			heard.append(JSON.stringify(payload))
			for other in both:
				if other.me == to: other.hub({type = kind, src = m.me, dst = to, payload = payload})

func run():
	var cfg := ConfigFile.new()
	cfg.set_value("friends", "name", "Darius")
	cfg.set_value("friends", "secret", "abc")
	cfg.set_value("friends", "token", "ticket")
	cfg.save("user://wifi.cfg")
	DirAccess.make_dir_recursive_absolute("user://saves/ringside")
	var save := ConfigFile.new()
	save.set_value("career", "wins", 12)
	save.set_value("career", "blob", Crypto.new().generate_random_bytes(300000).hex_encode())
	save.save("user://saves/ringside/last_bell_v1.cfg")
	pair()
	var a = both[0]
	var b = both[1]
	a.give()
	expect(a.code.length() == 12 and a.stage == "give", "the old device shows a code")
	b.take(a.shown().to_lower())
	expect(b.code == a.code, "it can be typed with spaces and small letters")
	b.tell({type = "hello", device = "Mac"})
	await till("the old one asks first", func (): return a.stage == "asked" and a.other == "Mac" and b.stage == "waiting")
	expect(a.data.is_empty(), "and nothing has left it yet")
	a.yes()
	await till("everything arrives", func (): return b.stage == "got" and a.stage == "given")
	expect(not heard.any(func (h): return a.code in h or "Darius" in h), "the service never sees the code or what is inside")
	# As if this were the other device.
	cfg.set_value("friends", "name", "Player")
	cfg.set_value("friends", "secret", "xyz")
	cfg.save("user://wifi.cfg")
	save.set_value("career", "wins", 0)
	save.save("user://saves/ringside/last_bell_v1.cfg")
	expect(b.put_in() == "", "it goes in place")
	cfg = ConfigFile.new(); cfg.load("user://wifi.cfg")
	save = ConfigFile.new(); save.load("user://saves/ringside/last_bell_v1.cfg")
	expect(cfg.get_value("friends", "name") == "Darius" and cfg.get_value("friends", "secret") == "abc" and save.get_value("career", "wins") == 12, "same name, same friends, same record")
	expect(not cfg.has_section_key("friends", "token"), "with a ticket of its own")
	expect(not FileAccess.file_exists(b.IN) and not FileAccess.file_exists(b.OUT), "and no copy left lying around")
	# No is no.
	pair()
	both[0].give()
	both[1].take(both[0].code)
	both[1].tell({type = "hello", device = "Mac"})
	await till("asked again", func (): return both[0].stage == "asked")
	both[0].no()
	await till("no is no", func (): return both[1].stage == "failed" and both[0].stage == "failed" and both[1].parts.is_empty())
	# Somebody who knows where, but not the code.
	pair()
	both[0].give()
	both[1].take("AAAABBBBCCCC")
	both[1].peer = both[0].me
	both[1].tell({type = "hello", device = "Mac"})
	for i in 90: await process_frame
	expect(both[0].stage == "give" and both[1].stage == "take", "a wrong code gets no answer")
	both[0].until = 0
	both[0]._process(0.0)
	expect(both[0].stage == "failed", "a code runs out")
	# Ringside I's record waits for Ringside II.
	DirAccess.make_dir_recursive_absolute("user://saves/ringside_i")
	save.save("user://saves/ringside_i/last_bell_v1.cfg")
	var V = load("res://vault.gd")
	V.hand_over()
	expect(FileAccess.file_exists("user://saves/ringside/city_gloves.cfg") and FileAccess.file_exists("user://saves/ringside_i/last_bell_v1.cfg"), "the record of Ringside I is handed over, the old file stays")
	for m in both: m.queue_free()
	await process_frame
	print("Moving failures ", failures)
	quit(failures)
