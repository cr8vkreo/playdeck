extends SceneTree
# Quick play between strangers over real direct connections, with a stand-in
# for the introduction service; name tags, the PIN and backups.
class Broker extends Node:
	var tcp := TCPServer.new()
	var socks := []           # [WebSocketPeer, id, handshake done]
	var names := {}
	var offers := 0
	var port := 0
	func _init():
		for p in range(19300, 19400):
			if tcp.listen(p, "127.0.0.1") == OK:
				port = p
				break
	func _process(_d):
		while tcp.is_connection_available():
			var ws := WebSocketPeer.new()
			ws.accept_stream(tcp.take_connection())
			socks.append([ws, "", false])
		for s in socks.duplicate():
			s[0].poll()
			if s[0].get_ready_state() == WebSocketPeer.STATE_CLOSED:
				if names.get(s[1]) == s: names.erase(s[1])
				socks.erase(s)
				continue
			if s[0].get_ready_state() != WebSocketPeer.STATE_OPEN: continue
			if not s[2]:
				s[2] = true
				var id: String = s[0].get_requested_url().get_slice("&id=", 1).get_slice("&", 0)
				if names.has(id): s[0].send_text('{"type":"ID-TAKEN"}')
				else:
					s[1] = id
					names[id] = s
					s[0].send_text('{"type":"OPEN"}')
			while s[0].get_available_packet_count():
				var m = JSON.parse_string(s[0].get_packet().get_string_from_utf8())
				if m.type == "HEARTBEAT" or s[1] == "": continue
				if m.type == "OFFER": offers += 1
				if names.has(m.dst): names[m.dst][0].send_text(JSON.stringify({type = m.type, src = s[1], dst = m.dst, payload = m.payload}))
				else: s[0].send_text(JSON.stringify({type = "EXPIRE", src = m.dst}))

const Lock = preload("res://lock.gd")
const Backup = preload("res://backup.gd")
const Keep = preload("res://keep.gd")
var failures := 0
var all := []
var broker := Broker.new()

func expect(ok: bool, story: String):
	if not ok: failures += 1
	print("PASS " if ok else "FAIL ", story)

func _initialize(): call_deferred("run")

func till(story: String, check: Callable, seconds := 25.0):
	var end := Time.get_ticks_msec() + int(seconds * 1000)
	while Time.get_ticks_msec() < end and not check.call(): await process_frame
	expect(check.call(), story)

func person(called: String):
	var f = load("res://friends.gd").new()
	f.settings = ConfigFile.new()
	f.store = "user://quick_test%d.cfg" % all.size()
	f.nickname = called
	f.identity()
	f.broker = "ws://127.0.0.1:%d/peerjs?key=peerjs" % broker.port
	root.add_child(f)
	f.set_process(false)
	f.wires.stun = []
	f.online = true
	f.wanted = true
	f.wires.signaler = func (kind, to, payload):
		for other in all:
			if other.me == to: other.hub({type = kind, src = f.me, dst = to, payload = payload}, Time.get_ticks_msec())
	var p = load("res://party.gd").new()
	root.add_child(p)
	p.setup(f)
	var q = load("res://quick.gd").new()
	root.add_child(q)
	q.setup(f, p)
	all.append(f)
	return [f, p, q]

func strangers():
	var a = person("Dre")
	var b = person("dr3")
	var c = person("Tay")
	var build := "ab".repeat(32)
	a[0].pic = "f3"
	b[0].pic = "own:" + "x".repeat(40)
	a[2].begin("ringside", build, "Ringside II")
	await till("the first one waits at the meeting point", func (): return a[2].phase == "hold" and a[2].open)
	expect(broker.names.size() == 1 and not a[1].live(), "nothing else happens while waiting")
	c[2].begin("ringside", "cd".repeat(32), "Ringside II")
	await till("another version waits somewhere else", func (): return c[2].phase == "hold" and c[2].open)
	expect(broker.offers == 0, "and nobody is asked for nothing")
	b[2].begin("ringside", build, "Ringside II")
	await till("the second one finds the first", func (): return not a[2].on and not b[2].on)
	await till("they are a party of two", func (): return a[1].size() == 2 and b[1].size() == 2 and a[1].members.values()[0].heard and b[1].members.values()[0].heard)
	await till("both agree on who leads", func (): return a[1].host() and not b[1].host() and b[1].boss == a[0].me)
	expect(a[1].voice.muted and b[1].voice.muted, "both microphones start off")
	expect(a[0].peers.is_empty() and b[0].peers.is_empty(), "strangers do not become friends by it")
	expect(a[1].members.values()[0].pic == "", "a photo is not shown to strangers")
	expect(b[1].members.values()[0].name == "Dre " + a[0].tag_of(a[0].me), "names that look alike are shown with a tag")
	await till("the meeting point is free again", func (): return broker.names.size() == 1, 5.0)
	c[2].stop()
	await till("stopping leaves nothing behind", func (): return broker.names.is_empty() and c[2].socket == null and c[2].wires.wires.is_empty(), 5.0)
	a[1].leave()
	await till("the other one is alone again", func (): return b[1].size() <= 1)
	b[1].leave()
	# Somebody we do not want to meet again.
	a[2].avoid[b[0].me] = true
	a[2].begin("ringside", build, "Ringside II")
	await till("waiting again", func (): return a[2].phase == "hold" and a[2].open)
	b[2].begin("ringside", build, "Ringside II")
	await till("the unwanted one goes on to the next point", func (): return b[2].spot == 1 and b[2].phase == "hold")
	expect(a[2].on and not a[1].live(), "and the waiting one keeps waiting")
	for who in [a, b, c]:
		who[2].stop()
		who[1].leave()
	expect(a[2].obstacle() == "", "a new search could start")

# An open lobby, somebody searching, and joining from the list.
func open_lobbies():
	var a = person("Ray")
	var b = person("Mia")
	var c = person("Sol")
	var build := "ef".repeat(32)
	a[2].begin("ringside", build, "Ringside II", "host", "BOXING, REAL PACE <script>")
	await till("a lobby is open", func (): return a[2].phase == "hold" and a[2].open)
	c[2].begin("ringside", build, "Ringside II", "host", "BRAWL")
	await till("a second lobby takes the next spot", func (): return c[2].phase == "hold" and c[2].open and c[2].spot == 1)
	b[2].begin("ringside", build, "Ringside II", "look")
	await till("a search finds both", func (): return b[2].lobbies.size() == 2)
	expect(b[2].lobbies.get(0, {}).get("name") == "Ray" and b[2].lobbies[0].line == "BOXING, REAL PACE script", "with a name and harmless words")
	expect(not a[1].live() and not b[1].live() and a[2].on, "looking joins nothing")
	b[2].join(1)
	await till("joining the one picked", func (): return b[1].size() == 2 and c[1].size() == 2 and not b[2].on and not c[2].on)
	expect(c[1].host() and b[1].boss == c[0].me and a[2].on, "its owner leads, the other lobby stays open")
	b[1].leave()
	c[1].leave()
	a[2].stop()
	b[2].begin("ringside", build, "Ringside II", "look")
	await till("an empty search says so", func (): return b[2].lobbies.is_empty() and b[2].word.begins_with("No open"), 14.0)
	b[2].stop()
	for who in [a, b, c]: who[1].leave()
	await till("and nobody is left at the service", func (): return broker.names.is_empty(), 5.0)
	# Typing a code.
	var asked := []
	var pad = load("res://adder.gd").new()
	root.add_child(pad)
	pad.send = func (code):
		asked.append(code)
		return "Request sent."
	pad.open("ABCD 2345")
	pad.add("wxyz-67")
	pad.press(35)
	expect(asked.is_empty() and pad.visible, "half a code is not sent")
	pad.press(0)
	pad.press(35)
	pad.add("B")
	pad.press(35)
	expect(asked == ["WXYZ67AB"] and pad.typed == "" and pad.word == "Request sent.", "a whole one is, and the window says what happened")
	pad.at = 5
	pad.step(Vector2i.UP)
	expect(pad.at == 34, "up from the letters is the row of buttons")
	pad.step(Vector2i.UP)
	expect(pad.at == 28, "and up again the last letters")
	pad.close()
	expect(not pad.visible, "closed")
	pad.queue_free()

func names():
	var F = load("res://friends.gd")
	var one: String = "cr8v-" + "1".repeat(32)
	var two: String = "cr8v-" + "2".repeat(32)
	expect(F.tag_of(one) == F.tag_of(one) and F.tag_of(one) != F.tag_of(two) and F.tag_of(one).length() == 5, "a tag belongs to one id")
	expect(F.apart("Dre", one, [["Tay", two]]) == "Dre", "a name of one's own stays plain")
	expect(F.apart("Darius", one, [["DAR1US", two]]) == "Darius " + F.tag_of(one), "a lookalike gets the tag")
	expect(F.person("Dre #ABCD") == "Dre ABCD", "nobody can type a tag")

func pin():
	expect(not Lock.there(), "no PIN to begin with")
	Lock.store("4821")
	var text := FileAccess.get_file_as_string(Lock.FILE)
	expect(Lock.there() and not "4821" in text, "the PIN itself is not in the file")
	var before := Time.get_ticks_msec()
	expect(Lock.right("4821"), "the right one opens")
	print("one try takes ", Time.get_ticks_msec() - before, " ms")
	for i in 5: expect(not Lock.right("000%d" % i), "a wrong one does not")
	expect(Lock.pause() > 20 and not Lock.right("4821"), "after five there is a wait, even for the right one")
	Lock.store("1234")
	var l = Lock.new()
	root.add_child(l)
	l.ask("open", "Dre", "")
	var pad := InputEventAction.new()
	pad.action = "ui_accept"
	pad.pressed = true
	for key in ["1", "2", "3", "4", "ok"]:
		l.at = Lock.KEYS.find(key)
		l.handle(pad)
	expect(not l.visible, "a controller can type it")
	l.ask("new", "Dre", "")
	for key in ["9", "9", "9", "9", "ok", "9", "9", "9", "8", "ok"]: l.press(key)
	expect(l.mode == "new" and Lock.right("1234"), "two different new ones change nothing")
	l.ask("off", "Dre", "")
	for key in ["1", "2", "3", "4", "ok"]: l.press(key)
	expect(not Lock.there(), "it can be taken off")

func backups():
	DirAccess.make_dir_recursive_absolute("user://saves/ringside")
	var cfg := ConfigFile.new()
	cfg.set_value("friends", "name", 'Dre says "Object(" ; ok')
	cfg.save("user://wifi.cfg")
	var save := ConfigFile.new()
	save.set_value("career", "wins", 7)
	save.save("user://saves/ringside/last_bell_v1.cfg")
	var folder := OS.get_user_data_dir() + "/drive"
	DirAccess.make_dir_recursive_absolute(folder)
	var why: String = Backup.make(folder + "/mine", "0")
	expect(why == "", "a backup is written " + why)
	var path := folder + "/mine.cr8vbackup"
	var seen: Dictionary = Backup.look(path)
	expect(seen.error == "" and seen.games == 1 and seen.files.size() == 2, "and can be read again")
	expect(Backup.make(path, "0") == "" and not FileAccess.file_exists(path + ".part"), "writing over an older one works")
	save.set_value("career", "wins", 1)
	save.save("user://saves/ringside/last_bell_v1.cfg")
	expect(Backup.put_back(path, false) == "", "game saves come back")
	save.load("user://saves/ringside/last_bell_v1.cfg")
	var kept := ConfigFile.new()
	kept.load("user://before_restore/saves/ringside/last_bell_v1.cfg")
	expect(save.get_value("career", "wins") == 7 and kept.get_value("career", "wins") == 1, "with a copy of what was there")
	for bad in [["../../evil.cfg", "a=1"], ["saves/ringside/x.gd", "a=1"], ["modules/x.zip", "a"], ["wifi.cfg", '[a]\nb=Object(Node,"script",null)'], ["wifi.cfg", '[a]\n; "\nb=Object(Node)\n; "'], ["wifi.cfg", '[a]\nb=Resource("res://x.gd")']]:
		var zip := ZIPPacker.new()
		zip.open(folder + "/bad.cr8vbackup")
		for file in [["backup.json", '{"format":1}'], bad]:
			zip.start_file(file[0])
			zip.write_file(file[1].to_utf8_buffer())
			zip.close_file()
		zip.close()
		expect(Backup.put_back(folder + "/bad.cr8vbackup", true) != "", "refused: " + bad[0] + " " + bad[1].left(30).c_escape())
	expect(Backup.look(folder + "/none").error != "", "a missing file is said to be none")
	expect(Backup.put_back(path, true) == "" and Keep.shut and not Keep.save(ConfigFile.new()), "after everything is back, nothing old is written over it")
	cfg.load("user://wifi.cfg")
	expect(cfg.get_value("friends", "name") == 'Dre says "Object(" ; ok', "settings are the ones from the backup")

func run():
	root.add_child(broker)
	names()
	pin()
	if not OS.has_environment("FAST"): await strangers()
	if not OS.has_environment("FAST"): await open_lobbies()
	backups()
	print("FAILURES ", failures)
	quit(failures)
