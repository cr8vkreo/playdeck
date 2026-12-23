extends SceneTree
# Two launchers befriend each other and talk over a direct connection.
# A stand-in for the introduction service passes on only what the real one
# does: genuine WebRTC offers and answers.
var failures := 0
var crossed := 0
var odd := 0

func expect(ok: bool, story: String):
	if not ok: failures += 1
	print("PASS " if ok else "FAIL ", story)

func _initialize(): call_deferred("run")

func till(story: String, check: Callable, seconds := 25.0):
	var end := Time.get_ticks_msec() + int(seconds * 1000)
	while Time.get_ticks_msec() < end and not check.call(): await process_frame
	expect(check.call(), story)

func run():
	var F = load("res://friends.gd")
	var two := []
	for n in 2:
		var f = F.new()
		f.settings = ConfigFile.new()
		f.store = "user://friends_test%d.cfg" % n
		f.nickname = ["Dre", "Marcus"][n]
		f.identity()
		root.add_child(f)
		f.set_process(false)
		f.wires.stun = []
		two.append(f)
	var a = two[0]
	var b = two[1]
	for f in two:
		f.wires.signaler = func (kind, to, payload):
			crossed += 1
			if not kind in ["OFFER", "ANSWER"] or payload.sdp.type != kind.to_lower() or not payload.sdp.sdp.begins_with("v=0") or not "a=candidate" in payload.sdp.sdp:
				odd += 1
				return
			for other in two:
				if other.me == to and other.online: other.hub({type = kind, src = f.me, dst = to, payload = payload}, Time.get_ticks_msec())
	a.online = true
	b.online = true
	a.request(b.code)
	var o = a.outgoing.keys()[0]
	a.post(a.outgoing[o].peer, "new", a.outgoing[o].secret, {type = "ask", id = o, key = a.outgoing[o].key})
	await till("friend request arrives", func (): return b.incoming.size() == 1)
	if failures:
		quit(failures)
		return
	b.answer(o, true)
	await till("both are friends and see each other", func (): return a.seen.has(o) and b.seen.has(o))
	a.say(o, "you ready?")
	await till("message arrives and is confirmed", func (): return b.unread.get(o) == 1 and a.chats[o][0].ok)
	# Both sides lose the connection and call each other at the same moment.
	for f in two:
		f.wires.shut(f.peers[o].peer)
		f.wires.rest.clear()
	a.say(o, "still there?")
	b.say(o, "yes")
	await till("both calling at once settles on one connection", func (): return a.chats[o].size() == 3 and b.chats[o].size() == 3)
	expect(crossed > 0 and odd == 0, "only real connection setup goes through the service")
	a.trophies = func (): return {ringside = ["first_win", "city"]}
	a.share_trophies()
	await till("a friend sees what we won", func (): return b.trophies_of(o) == {ringside = ["first_win", "city"]})
	a.card = func (): return {line = "up for one", bio = "southpaw", when = 3, colour = 4, fav = "Ringside II", hide = false, games = [{id = "ringside", title = "Ringside II", secs = 60, last = 5}]}
	a.share_card()
	await till("a friend reads our profile", func (): return b.peers[o].get("card", {}).get("bio") == "southpaw" and b.peers[o].card.games.size() == 1)
	b.disable()
	await till("going offline is noticed", func (): return not a.seen.has(o))
	expect(absi(a.last_of(o) - int(Time.get_unix_time_from_system())) < 5, "and we know when they were last here")
	print("Friends failures ", failures)
	quit(failures)
