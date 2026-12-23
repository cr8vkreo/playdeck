extends SceneTree
# Three launchers in one party over real direct connections. The first and the
# last are not friends with each other, only with the one in the middle.
var failures := 0
var all := []

func expect(ok: bool, story: String):
	if not ok: failures += 1
	print("PASS " if ok else "FAIL ", story)

func _initialize(): call_deferred("run")

func till(story: String, check: Callable, seconds := 25.0):
	var end := Time.get_ticks_msec() + int(seconds * 1000)
	while Time.get_ticks_msec() < end and not check.call(): await process_frame
	expect(check.call(), story)

func pause(seconds: float):
	var end := Time.get_ticks_msec() + int(seconds * 1000)
	while Time.get_ticks_msec() < end: await process_frame

func person(n: int):
	var f = load("res://friends.gd").new()
	f.settings = ConfigFile.new()
	f.store = "user://party_test%d.cfg" % n
	f.nickname = ["Dre", "Marcus", "Tay"][n]
	f.identity()
	root.add_child(f)
	f.set_process(false)
	f.wires.stun = []
	f.online = true
	f.wires.signaler = func (kind, to, payload):
		for other in all:
			if other.me == to and other.online: other.hub({type = kind, src = f.me, dst = to, payload = payload}, Time.get_ticks_msec())
	var p = load("res://party.gd").new()
	root.add_child(p)
	p.setup(f)
	all.append(f)
	return p

func befriend(x, y):
	var id: String = x.random(16)
	var key: String = x.random(32)
	x.befriend(id, y.me, key, y.nickname)
	y.befriend(id, x.me, key, x.nickname)
	return id

# A second of a voice, straight into the part that listens.
func speak(p):
	var frames := PackedVector2Array()
	for i in 16000:
		var v := 0.2 * sin(TAU * 220.0 * i / 16000.0) * (0.6 + 0.4 * sin(TAU * 4.0 * i / 16000.0))
		frames.append(Vector2(v, v))
	for i in range(0, 16000, 640):
		p.voice.hear(frames.slice(i, i + 640), 16000.0)
		await pause(0.03)

func run():
	var a = person(0)
	var b = person(1)
	var c = person(2)
	var ab: String = befriend(a.friends, b.friends)
	var bc: String = befriend(b.friends, c.friends)
	await till("friends see each other", func (): return a.friends.seen.has(ab) and b.friends.seen.has(bc) and b.friends.seen.has(ab) and c.friends.seen.has(bc))
	expect(a.invite(ab) and a.live() and a.size() == 1, "inviting somebody starts a party")
	await till("the invite arrives", func (): return not b.pending.is_empty())
	expect(b.pending.name == "Dre" and not b.live(), "nobody is in before they say yes")
	b.answer(true)
	await till("two in the party", func (): return a.size() == 2 and b.size() == 2 and a.members.values()[0].heard and b.members.values()[0].heard)
	b.invite(bc)
	await till("the second invite arrives", func (): return not c.pending.is_empty())
	expect(c.pending.count == 2, "the invite says how many are in")
	c.answer(true)
	await till("three in the party, two of them strangers", func ():
		return [a, b, c].all(func (p): return p.size() == 3 and p.members.values().all(func (m): return m.heard)))
	expect(a.members[c.friends.me].name == "Tay" and c.members[a.friends.me].name == "Dre", "names are right")
	a.say("run it up")
	await till("text reaches everybody", func (): return b.lines.size() == 1 and c.lines.size() == 1 and c.lines[0].who == "Dre" and c.lines[0].text == "run it up")
	await speak(c)
	await pause(0.3)
	var loud: Array = [a, b].map(func (p): return p.voice.people[c.friends.me].last)
	expect(loud.min() >= 24, "everybody hears the one who talks: %s packets" % [loud])
	a.hush(c.friends.me)
	expect(a.hushed(c.friends.me) and not b.hushed(c.friends.me), "silencing somebody is only for yourself")
	c.set_muted(true)
	await till("others see a muted microphone", func (): return a.members[c.friends.me].muted)
	# Somebody outside with a guess at the key gets nowhere.
	var before: int = b.lines.size()
	b.receive(a.friends.me, load("res://friends.gd").seal("wrong", a.friends.me, b.friends.me, b.id, {type = "say", text = "let me in", n = 9e15, name = "X"}), Time.get_ticks_msec())
	expect(b.lines.size() == before, "a wrong key is ignored")
	# The connection breaks and heals by itself.
	a.friends.wires.shut(b.friends.me)
	await till("a broken connection comes back by itself", func (): return a.friends.wires.ready_for(b.friends.me) and b.friends.wires.ready_for(a.friends.me))
	b.say("still here")
	await till("and carries on", func (): return a.lines.any(func (l): return l.text == "still here") and a.size() == 3)
	# The one who started it leaves, and the party goes on.
	a.leave()
	await till("the party goes on without the one who started it", func (): return b.size() == 2 and c.size() == 2)
	await pause(5.0)
	expect(not a.live() and b.size() == 2 and c.size() == 2 and not b.members.has(a.friends.me), "who left stays gone")
	# Two people ask each other in the same moment.
	b.leave()
	c.leave()
	a.invite(ab)
	b.invite(ab)
	await till("asking each other at once makes one party", func (): return a.live() and a.id == b.id and a.size() == 2 and b.size() == 2)
	a.leave()
	b.leave()
	await pause(0.3)
	print("Party failures ", failures)
	quit(failures)
