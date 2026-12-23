extends Node
# A party: friends who talk together, whatever each of them is playing.
#
# There is no server and no owner. Whoever starts one makes a random key, and
# having the key is being in the party: it seals every note and every bit of
# sound (friends.gd, voice.gd). Everybody is connected to everybody (wires.gd),
# so the party goes on when the one who started it leaves. Members need not be
# friends with each other, only with somebody inside.
signal changed
signal asked(invite)          # a friend wants us in their party
signal said(who, text)
signal news(who, text)        # somebody came or left
signal ended(reason)
const Picture = preload("picture.gd")
const MOST := 8
const HELLO := 4000           # ms between signs of life
const GONE := 17000           # without one, they left
const WAIT := 30000           # an invite waits this long
var friends
var voice = preload("voice.gd").new()
var id := ""                  # empty: not in a party
var key := ""
var members := {}             # peer -> {name, pic, muted, game, time, heard}
var invites := {}             # friend id -> {ticket, until, next}: people we asked
var pending := {}             # {id, name, ticket, count, until}: the invite we got
var taken := {}               # last one accepted, in case the answer was lost
var lines := []               # what was written, for the messages panel
var left := {}                # peer -> when they said goodbye
var latest := {}              # peer -> newest stamp heard, against replays
var next := 0
var busy := func (): return false

func setup(who):
	friends = who
	add_child(voice)
	friends.party_note.connect(receive_note)
	friends.circle_peers = func (): return members.keys()
	friends.wires.voice.connect(func (peer, data):
		if members.has(peer): voice.arrived(peer, data))
	friends.wires.dropped.connect(func (peer):
		if members.has(peer):
			friends.wires.wake(peer)
			hello(peer, true))
	voice.packed.connect(func (data):
		for peer in members: friends.wires.shout(peer, data))

func live() -> bool: return id != ""

func size() -> int: return members.size() + 1 if live() else 0

func has_friend(friend: String) -> bool:
	return friends.peers.has(friend) and members.has(friends.peers[friend].peer)

func friend_of(peer: String) -> String:
	for f in friends.peers:
		if friends.peers[f].peer == peer: return f
	return ""

func level(peer: String) -> float:
	return voice.people[peer].level if voice.people.has(peer) else 0.0

# Who can be heard right now, for the corner of the screen.
func talkers() -> Array:
	var out := []
	if voice.talking: out.append([friends.nickname, friends.pic, voice.level, true])
	for peer in members:
		if level(peer) > 0.04: out.append([members[peer].name, members[peer].pic, level(peer), false])
	return out

# ---- Coming and going ------------------------------------------------------

func begin(new_id: String, new_key: String):
	id = new_id
	key = new_key
	members = {}
	left = {}
	latest = {}
	lines = []
	next = 0
	friends.circles[id] = receive
	voice.start(key, friends.me)

func create():
	if live(): return
	friends.enable()
	begin(friends.random(16), friends.random(32))
	changed.emit()

func leave(reason := ""):
	if not live(): return
	for f in invites.keys(): cancel(f)
	for peer in members: tell(peer, {type = "bye"})
	friends.circles.erase(id)
	id = ""
	key = ""
	members = {}
	taken = {}
	voice.stop()
	ended.emit(reason)
	changed.emit()

func add(peer: String, who: String) -> bool:
	if members.has(peer): return true
	if peer == friends.me or members.size() >= MOST - 1: return false
	members[peer] = {name = who, pic = friends.picture_by(peer), muted = false, game = "", time = Time.get_ticks_msec(), heard = false}
	voice.join(peer)
	return true

func remove(peer: String, word: String):
	if not members.has(peer): return
	var who: String = members[peer].name
	var was: bool = members[peer].heard
	members.erase(peer)
	voice.forget(peer)
	if was: news.emit(who, word)
	changed.emit()

func tell(peer: String, note: Dictionary):
	friends.post(peer, id, key, note, true)

# A sign of life. It names who else is here, so a newcomer finds everybody.
func hello(peer: String, first := false):
	var others := []
	var now := Time.get_ticks_msec()
	for p in members:
		if p != peer and members[p].heard and now - members[p].time < HELLO * 2: others.append([p, members[p].name])
	tell(peer, {type = "hi", first = first, muted = voice.muted, game = friends.playing_now(), others = others})

func hello_all(first := false):
	for peer in members: hello(peer, first)

func set_muted(on: bool):
	voice.muted = on
	hello_all()
	changed.emit()

func hush(peer: String):
	if voice.people.has(peer): voice.hush(peer, not voice.people[peer].off)
	changed.emit()

func hushed(peer: String) -> bool:
	return voice.people.has(peer) and voice.people[peer].off

func say(text: String):
	var line: String = friends.clean(text, 200)
	if line == "" or not live(): return
	write({me = true, text = line, ok = true, who = friends.nickname})
	for peer in members: tell(peer, {type = "say", text = line})

func write(line: Dictionary):
	lines.append(line)
	if lines.size() > 60: lines.pop_front()

# ---- Notes inside the party ------------------------------------------------

static func good_peer(value) -> bool:
	return value is String and value.length() == 37 and value.begins_with("cr8v-") and value.substr(5).is_valid_hex_number()

func receive(src: String, payload: Dictionary, now: int):
	if not good_peer(src): return
	var p: Dictionary = friends.unseal(key, src, friends.me, payload)
	if p.is_empty() or not p.get("n") is float or p.n <= latest.get(src, 0.0): return
	latest[src] = p.n
	friends.wires.trust(src)
	var kind = p.get("type")
	if kind == "bye":
		left[src] = now
		return remove(src, "left the party.")
	var who: String = friends.clean(p.get("name"))
	if who == "": return
	# Whoever has the key was let in by somebody.
	if not add(src, who): return
	left.erase(src)
	var m = members[src]
	m.time = now
	var redraw: bool = m.name != who
	m.name = who
	var fresh: bool = not m.heard
	if fresh:
		m.heard = true
		redraw = true
		tell(src, {type = "pic", pic = friends.pic})
		news.emit(who, "is in the party.")
	match kind:
		"hi":
			var game: String = friends.clean(p.get("game"), 24)
			var off: bool = p.get("muted") == true
			redraw = redraw or m.game != game or m.muted != off
			m.game = game
			m.muted = off
			if p.get("first") == true: hello(src)
			var others = p.get("others")
			if others is Array:
				for o in others.slice(0, MOST):
					if not o is Array or o.size() != 2 or not good_peer(o[0]) or members.has(o[0]) or now - left.get(o[0], -99999) < GONE: continue
					var called: String = friends.clean(o[1])
					if called != "" and add(o[0], called): hello(o[0], true)
		"pic":
			var pic = p.get("pic")
			if pic is String and (pic == "" or Picture.valid(pic)) and m.pic != pic:
				m.pic = pic
				redraw = true
		"say":
			var text: String = friends.clean(p.get("text"), 200)
			if text != "":
				write({me = false, text = text, ok = true, who = who})
				said.emit(who, text)
	if redraw: changed.emit()

# ---- Invites, over the friend connection -----------------------------------

func invite(friend: String) -> bool:
	if not friends.online or not friends.seen.has(friend) or invites.has(friend) or has_friend(friend): return false
	if not live(): create()
	if size() + invites.size() >= MOST: return false
	invites[friend] = {ticket = friends.random(8), until = Time.get_ticks_msec() + WAIT, next = 0}
	changed.emit()
	return true

func cancel(friend: String):
	if not invites.has(friend): return
	friends.tell(friend, {type = "party_off", ticket = invites[friend].ticket})
	invites.erase(friend)
	changed.emit()

func answer(yes: bool):
	if pending.is_empty(): return
	var v := pending
	pending = {}
	friends.tell(v.id, {type = "party_yes" if yes else "party_no", ticket = v.ticket})
	if yes:
		v.until = Time.get_ticks_msec() + 20000
		v.next = Time.get_ticks_msec() + 2000
		taken = v
	changed.emit()

func receive_note(friend: String, p: Dictionary):
	var ticket = p.get("ticket")
	if not ticket is String or ticket.length() != 16 or not ticket.is_valid_hex_number(): return
	var now := Time.get_ticks_msec()
	var who: String = friends.peers[friend].name
	match p.type:
		"party_ask":
			if taken.get("ticket") == ticket: return friends.tell(friend, {type = "party_yes", ticket = ticket})
			if pending.get("ticket") == ticket: return
			if has_friend(friend): return
			# Both asked each other: the lower ticket is the party.
			if invites.has(friend) and size() == 1:
				if invites[friend].ticket < ticket: return
				invites.erase(friend)
				pending = {id = friend, name = who, ticket = ticket, count = 1, until = now + WAIT}
				return answer(true)
			if not pending.is_empty() or busy.call(): return friends.tell(friend, {type = "party_no", ticket = ticket, why = "busy"})
			var count = p.get("count")
			pending = {id = friend, name = who, ticket = ticket, count = clampi(int(count), 1, MOST) if count is float else 1, until = now + WAIT}
			asked.emit(pending)
			changed.emit()
		"party_off":
			if pending.get("ticket") == ticket:
				pending = {}
				changed.emit()
		"party_no":
			if invites.has(friend) and invites[friend].ticket == ticket:
				invites.erase(friend)
				news.emit(who, "is busy right now." if p.get("why") == "busy" else "can’t join the party.")
				changed.emit()
		"party_yes":
			if not invites.has(friend) or invites[friend].ticket != ticket or not live(): return
			var peer: String = friends.peers[friend].peer
			if members.size() >= MOST - 1 and not members.has(peer): return
			invites.erase(friend)
			var list := [[friends.me, friends.nickname]]
			for m in members: list.append([m, members[m].name])
			friends.tell(friend, {type = "party_key", ticket = ticket, id = id, key = key, members = list})
			left.erase(peer)
			add(peer, who)
			changed.emit()
		"party_key":
			if taken.get("ticket") != ticket or taken.get("id") != friend: return
			taken = {}
			var new_id = p.get("id")
			var new_key = p.get("key")
			var list = p.get("members")
			if not new_id is String or new_id.length() != 32 or not new_id.is_valid_hex_number() or friends.peers.has(new_id) or friends.outgoing.has(new_id): return
			if not new_key is String or new_key.length() != 64 or not new_key.is_valid_hex_number() or not list is Array: return
			if live(): leave()
			begin(new_id, new_key)
			for m in list.slice(0, MOST):
				if m is Array and m.size() == 2 and good_peer(m[0]) and friends.clean(m[1]) != "": add(m[0], friends.clean(m[1]))
			hello_all(true)
			changed.emit()

func _process(_dt):
	var now := Time.get_ticks_msec()
	if not pending.is_empty() and now > pending.until:
		pending = {}
		changed.emit()
	if not taken.is_empty():
		if now > taken.until:
			taken = {}
			ended.emit("Could not reach the party. Ask for another invite.")
		elif now > taken.next:
			taken.next = now + 2000
			friends.tell(taken.id, {type = "party_yes", ticket = taken.ticket})
	for f in invites.keys():
		var v = invites[f]
		if now > v.until or not friends.peers.has(f):
			invites.erase(f)
			if friends.peers.has(f): news.emit(friends.peers[f].name, "didn’t answer. They may need the newest CR8V Station.")
			changed.emit()
		elif now >= v.next:
			v.next = now + 2500
			friends.tell(f, {type = "party_ask", ticket = v.ticket, count = size()})
	if not live(): return
	for peer in members.keys():
		if now - members[peer].time > (GONE if members[peer].heard else GONE * 2): remove(peer, "lost the connection.")
	if now >= next:
		next = now + HELLO
		hello_all()
