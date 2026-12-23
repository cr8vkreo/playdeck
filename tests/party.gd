extends SceneTree
# Three launchers in one party over real direct connections. The first and the
# last are not friends with each other, only with the one in the middle.
# A stand-in for a game of more than two.
class Many extends Node:
	var room
	var got := []
	func online(r):
		room = r
		if r: r.heard.connect(func (from, d): got.append([from, d.say]))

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
	# The host decides; the others hear about it and cannot.
	var me_a: String = a.friends.me
	var me_b: String = b.friends.me
	var me_c: String = c.friends.me
	expect([a, b, c].all(func (p): return p.boss == me_a), "everybody knows the host")
	var game := {game = "g", build = "x", title = "Game", seats = [me_a, me_c], least = 2, most = 2, watch = true}
	b.set_table(game.duplicate())
	expect(b.table.is_empty(), "only the host picks the game")
	a.set_table(game.duplicate())
	await till("the choice reaches everybody", func (): return [b, c].all(func (p): return p.table.get("seats") == [me_a, me_c]))
	a.hand_over(me_b)
	await till("the host hands over", func (): return [a, b, c].all(func (p): return p.boss == me_b))
	expect(not a.host() and b.host(), "one host at a time")
	# Two who met in the party become friends.
	c.befriend(me_a)
	await till("a friend request inside the party", func (): return a.bond(me_c) == "Accept friend request")
	a.befriend(me_c)
	await till("both are friends now", func (): return a.friends.knows(me_c) and c.friends.knows(me_a))
	# Out means out: the rest go on with a key the removed one never sees.
	var old_id: String = b.id
	var old_key: String = b.key
	b.remove_member(me_c)
	await till("somebody is removed", func (): return not c.live() and a.size() == 2 and b.size() == 2)
	await till("the others have a new key", func (): return a.key == b.key and a.key != old_key and a.id != old_id)
	before = a.lines.size()
	c.friends.post(me_a, old_id, old_key, {type = "say", text = "still here?", n = 9e15, name = "Tay"}, true)
	await pause(1.0)
	expect(a.lines.size() == before and not a.members.has(me_c), "the old key opens nothing")
	b.say("just us")
	await till("and they still hear each other", func (): return a.lines.any(func (l): return l.text == "just us"))
	# Asking to be let in again.
	var ac: String = a.friend_of(me_c)
	expect(ac != "", "the new friend is in the list")
	c.knock(bc)
	await till("somebody knocks", func (): return b.knocks.has(bc))
	b.let_in(bc, true)
	await till("and is let in", func (): return not c.pending.is_empty() or c.live())
	if not c.live(): c.answer(true)
	await till("three again", func (): return [a, b, c].all(func (p): return p.size() == 3 and p.members.values().all(func (m): return m.heard)))
	b.hand_over(me_a)
	await till("back to the first host", func (): return [a, b, c].all(func (p): return p.boss == me_a))
	# A game for up to ten: everybody is in, over the same connections.
	var tables := []
	var games := []
	for p in [a, b, c]:
		var t = load("res://table.gd").new()
		var d = load("res://duel.gd").new()
		var g = load("res://gallery.gd").new()
		var w = load("res://crowd.gd").new()
		for x in [d, g, w, t]: root.add_child(x)
		g.setup_with(p, d)
		w.party = p
		t.catalog = func (): return {race = {build = "one", title = "Race", least = 2, most = 10, watch = false}}
		t.setup(p, d, g, w)
		p.hello_all()
		tables.append(t)
		games.append(Many.new())
		root.add_child(games[-1])
	await till("everybody knows who has the game", func (): return tables[0].able("race").size() == 3)
	expect(tables[1].start("race", [me_a, me_b]) != "" and tables[0].start("race", tables[0].able("race")) == "", "the host takes all three in")
	await till("all of them have a seat", func (): return tables.all(func (t): return t.part == "play" and t.many() and t.crowd.players.size() == 3))
	for i in 3: tables[i].enter("race", games[i], root)
	expect(games.all(func (g): return g.room != null and g.room.players[0].id == me_a), "and see the same list")
	games[1].room.tell({say = "go"})
	games[2].room.tell({say = "psst"}, me_a)
	await till("words reach everybody, or just one", func (): return games[0].got.size() == 2 and games[2].got == [[me_b, "go"]] and games[1].got.is_empty())
	tables[0].end()
	await till("and the host ends it", func (): return tables.all(func (t): return not t.on()) and games.all(func (g): return g.room == null))
	# The one who started it leaves, and the party goes on.
	a.leave()
	await till("the party goes on without the one who started it", func (): return b.size() == 2 and c.size() == 2)
	await till("somebody else is the host now", func (): return b.boss == c.boss and b.boss in [me_b, me_c])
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
