extends Node
# A party: friends who talk together, whatever each of them is playing.
#
# There is no server. Whoever starts one makes a random key, and having the key
# is being in the party: it seals every note and every bit of sound (friends.gd,
# voice.gd). Everybody is connected to everybody (wires.gd), so the party goes
# on when somebody leaves. Members need not be friends with each other, only
# with somebody inside.
#
# One member is the host. The host picks the game for everybody (`table`, run by
# table.gd) and may remove people: the others then move to a new key, which the
# removed one never gets. When the host leaves, the next member takes over.
signal changed
signal asked(invite)          # a friend wants us in their party
signal said(who, text)
signal news(who, text)        # somebody came or left
signal ended(reason)
signal moved                  # the host picked something, or changed it
signal note(peer, data)       # for table.gd: introductions, watching, shared play
signal knocked(friend)        # a friend asks to be let in
const Picture = preload("picture.gd")
const MOST := 10
const SPEAKS := 2             # members who say so know hosts and tables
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
var boss := ""                # the host's peer id
var term := 0                 # goes up with every new host, so all agree who it is
var adrift := 0               # when we noticed there is no host
var table := {}               # {n, game, build, title, seats, least, most, watch}
var games := func (): return {}   # id -> build, for the others to see
var doing := func (): return ""   # "", "play", "watch", "stay"
var former := {}              # the key before somebody was removed: {id, key, until, note}
var knocks := {}              # friend id -> {name, ticket, until}: who asks to come in
var asking := {}              # friend id -> {ticket, until, next}: whom we asked
var bonds := {}               # peer -> friend offers, see befriend

func setup(who):
	friends = who
	add_child(voice)
	friends.party_note.connect(receive_note)
	friends.circle_peers = func (): return members.keys()
	friends.party_size = size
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
	boss = ""
	term = 0
	adrift = 0
	table = {}
	bonds = {}
	friends.circles[id] = receive
	voice.start(key, friends.me)

# A party for us and somebody quick play found (quick.gd). What they need to
# come in; empty when we are busy.
func open_to(peer: String, who: String) -> Dictionary:
	if live() and size() > 1: return {}
	if live(): leave()
	create()
	set_muted(true)
	add(peer, who)
	members[peer].stranger = true
	return {id = id, key = key}

# The other side of it.
func come_in(p: Dictionary) -> bool:
	if live() and size() > 1 or not hex(p.get("id"), 32) or not hex(p.get("key"), 64) or not good_peer(p.get("peer")) or p.peer == friends.me: return false
	if friends.peers.has(p.id) or friends.outgoing.has(p.id): return false
	if live(): leave()
	begin(p.id, p.key)
	add(p.peer, friends.person(p.get("name")))
	members[p.peer].stranger = true
	boss = p.peer
	term = 1
	set_muted(true)
	changed.emit()
	return true

func create():
	if live(): return
	friends.enable()
	begin(friends.random(16), friends.random(32))
	boss = friends.me
	term = 1
	changed.emit()

func leave(reason := ""):
	if not live(): return
	for f in invites.keys(): cancel(f)
	for peer in members: tell(peer, {type = "bye"})
	drop_former()
	friends.circles.erase(id)
	id = ""
	key = ""
	members = {}
	taken = {}
	boss = ""
	voice.stop()
	if not table.is_empty():
		table = {}
		moved.emit()
	ended.emit(reason)
	changed.emit()

# ---- The host --------------------------------------------------------------

func host() -> bool: return live() and boss == friends.me

func name_of(peer: String) -> String:
	return friends.nickname if peer == friends.me else members[peer].name if members.has(peer) else "Somebody"

func hand_over(peer: String):
	if not host() or not members.has(peer) or members[peer].speaks < SPEAKS: return
	boss = peer
	term += 1
	hello_all()
	news.emit(members[peer].name, "is the host now.")
	changed.emit()

# The host left: the first of those who are here takes over.
func succeed(now: int):
	if boss == friends.me or members.has(boss):
		adrift = 0
		return
	if adrift == 0: adrift = now
	if now - adrift < 1500: return
	for peer in members:
		if members[peer].heard and members[peer].speaks >= SPEAKS and peer < friends.me: return
	boss = friends.me
	term += 1
	adrift = 0
	hello_all()
	if not members.is_empty(): news.emit("Party", "You are the host now.")
	changed.emit()

func hear_boss(src: String, p: Dictionary):
	var who = p.get("boss")
	var at = p.get("term")
	if not good_peer(who) or not at is float or at < 1 or at > 1e9 or (who != friends.me and not members.has(who)): return
	if int(at) < term or (int(at) == term and who >= boss and boss != ""): return
	var was := boss
	boss = who
	term = int(at)
	adrift = 0
	if was != "" and was != boss:
		news.emit("Party" if boss == friends.me else members[boss].name, "You are the host now." if boss == friends.me else "is the host now.")
	if was != boss: changed.emit()

# What everybody plays. Only the host sets it, and every sign of life from the
# host carries it, so nobody can miss it.
func set_table(t: Dictionary):
	if not host(): return
	if not t.is_empty(): t.n = maxi(int(table.get("n", 0)), int(Time.get_unix_time_from_system())) + 1
	table = t
	hello_all()
	moved.emit()
	changed.emit()

func hear_table(v):
	if v == null: v = {}
	if not v is Dictionary: return
	var t := {}
	if not v.is_empty():
		var seats = v.get("seats")
		for k in ["n", "least", "most"]:
			if not v.get(k) is float: return
		if not v.get("game") is String or v.game.length() > 40 or not v.get("build") is String or v.build.length() > 64 or not seats is Array or seats.size() > MOST or not v.get("watch") is bool: return
		for s in seats:
			if not good_peer(s): return
		t = {n = int(v.n), game = v.game, build = v.build, title = friends.clean(v.get("title"), 30), seats = seats, least = clampi(int(v.least), 1, MOST), most = clampi(int(v.most), 1, MOST), watch = v.watch}
	if t.get("n", 0) == table.get("n", 0): return
	table = t
	moved.emit()
	changed.emit()

# Out, and the rest carry on under a new key.
func remove_member(peer: String):
	if not host() or not members.has(peer): return
	tell(peer, {type = "out"})
	remove(peer, "was removed from the party.")
	left[peer] = Time.get_ticks_msec()
	var list := []
	for p in members: list.append([p, members[p].name])
	var fresh := {type = "move", id = friends.random(16), key = friends.random(32), out = peer}
	drop_former()
	former = {id = id, key = key, until = Time.get_ticks_msec() + 60000, note = fresh, out = peer}
	for p in members: friends.post(p, id, key, fresh.duplicate(), true)
	rekey(fresh.id, fresh.key)
	# Somebody whose connection hiccups right now still knocks with the old key.
	friends.circles[former.id] = receive_former
	if table.get("seats", []).has(peer): set_table({})

func rekey(new_id: String, new_key: String):
	friends.circles.erase(id)
	id = new_id
	key = new_key
	friends.circles[id] = receive
	var off := []
	for p in members:
		if hushed(p): off.append(p)
	voice.start(key, friends.me)
	for p in members:
		voice.join(p)
		if p in off: voice.hush(p, true)
		members[p].time = Time.get_ticks_msec()
	hello_all(true)
	changed.emit()

func receive_former(src: String, payload: Dictionary, _now: int):
	if former.is_empty() or src == former.out or not members.has(src): return
	var p: Dictionary = friends.unseal(former.key, src, friends.me, payload)
	if p.get("type") in ["hi", "say"]: friends.post(src, former.id, former.key, former.note.duplicate(), true)

func drop_former():
	if not former.is_empty(): friends.circles.erase(former.id)
	former = {}

# ---- Members ---------------------------------------------------------------

func add(peer: String, who: String) -> bool:
	if members.has(peer): return true
	if peer == friends.me or members.size() >= MOST - 1: return false
	members[peer] = {name = who, plain = who, pic = friends.picture_by(peer), muted = false, game = "", doing = "", games = {}, speaks = 0, time = Time.get_ticks_msec(), heard = false}
	voice.join(peer)
	relabel()
	return true

# Two of a name in here, or somebody named like a friend: the tag tells them
# apart, see friends.gd.
func relabel():
	var all: Array = friends.everybody()
	for p in members: all.append([members[p].plain, p])
	for p in members: members[p].name = friends.apart(members[p].plain, p, all)

func remove(peer: String, word: String):
	if not members.has(peer): return
	var who: String = members[peer].name
	var was: bool = members[peer].heard
	members.erase(peer)
	voice.forget(peer)
	bonds.erase(peer)
	if was: news.emit(who, word)
	changed.emit()

func tell(peer: String, note: Dictionary):
	friends.post(peer, id, key, note, true)

# A sign of life. It names who else is here, so a newcomer finds everybody.
func hello(peer: String, first := false):
	var others := []
	var now := Time.get_ticks_msec()
	for p in members:
		if p != peer and members[p].heard and now - members[p].time < HELLO * 2: others.append([p, members[p].plain])
	var hi := {type = "hi", first = first, muted = voice.muted, game = friends.playing_now(), others = others, speaks = SPEAKS, boss = boss, term = term, doing = doing.call(), games = games.call()}
	if host(): hi.table = table if not table.is_empty() else null
	tell(peer, hi)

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

static func hex(value, length: int) -> bool:
	return value is String and value.length() == length and value.is_valid_hex_number()

static func good_peer(value) -> bool:
	return value is String and value.length() == 37 and value.begins_with("cr8v-") and value.substr(5).is_valid_hex_number()

func receive(src: String, payload: Dictionary, now: int):
	if not good_peer(src): return
	var p: Dictionary = friends.unseal(key, src, friends.me, payload)
	if p.is_empty() or not p.get("n") is float or p.n <= latest.get(src, 0.0): return
	# Out is out, until somebody invites them again.
	if src == former.get("out", ""): return
	latest[src] = p.n
	friends.wires.trust(src)
	var kind = p.get("type")
	if kind == "out": return leave("The host took you out of the party.") if src == boss else null
	if kind == "move":
		if src == boss and hex(p.get("id"), 32) and hex(p.get("key"), 64) and not friends.peers.has(p.id) and p.id != id:
			if good_peer(p.get("out")): remove(p.out, "was removed from the party.")
			rekey(p.id, p.key)
		return
	if kind == "bye":
		left[src] = now
		return remove(src, "left the party.")
	var who: String = friends.person(p.get("name"))
	if who == "": return
	# Whoever has the key was let in by somebody.
	if not add(src, who): return
	left.erase(src)
	var m = members[src]
	m.time = now
	var redraw: bool = m.plain != who
	if redraw:
		m.plain = who
		relabel()
	who = m.name
	var fresh: bool = not m.heard
	if fresh:
		m.heard = true
		redraw = true
		tell(src, {type = "pic", pic = friends.pic if not m.get("stranger", false) or friends.pic.length() <= 8 else ""})
		news.emit(who, "is in the party.")
	match kind:
		"hi":
			var game: String = friends.clean(p.get("game"), 24)
			var off: bool = p.get("muted") == true
			redraw = redraw or m.game != game or m.muted != off
			m.game = game
			m.muted = off
			var now_doing: String = p.doing if p.get("doing") in ["play", "watch", "stay"] else ""
			redraw = redraw or now_doing != m.doing
			m.doing = now_doing
			m.speaks = int(p.speaks) if p.get("speaks") is float else 1
			if p.get("games") is Dictionary and p.games.size() <= 24 and p.games != m.games:
				m.games = {}
				for g in p.games:
					if g.length() <= 40 and p.games[g] is String and p.games[g].length() <= 64: m.games[g] = p.games[g]
				redraw = true
			if p.get("first") == true: hello(src)
			var others = p.get("others")
			if others is Array:
				for o in others.slice(0, MOST):
					if not o is Array or o.size() != 2 or not good_peer(o[0]) or members.has(o[0]) or now - left.get(o[0], -99999) < GONE: continue
					var called: String = friends.person(o[1])
					if called != "" and add(o[0], called): hello(o[0], true)
			if m.speaks >= SPEAKS:
				hear_boss(src, p)
				if src == boss and p.has("table"): hear_table(p.table)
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
		"pal": hear_pal(src, p)
		"rtc", "see", "crowd": note.emit(src, p)
	if redraw: changed.emit()

# ---- Members who become friends --------------------------------------------

# What the button says; empty for somebody who is a friend already.
func bond(peer: String) -> String:
	if peer == friends.me or not members.has(peer) or friends.knows(peer): return ""
	var b: Dictionary = bonds.get(peer, {})
	return "Accept friend request" if b.has("theirs") else "Friend request sent" if b.has("mine") else "Add friend"

func befriend(peer: String):
	if bond(peer) == "": return
	var b: Dictionary = bonds.get_or_add(peer, {})
	if b.has("theirs"):
		tell(peer, {type = "pal", yes = true, id = b.theirs.id})
		friends.befriend(b.theirs.id, peer, b.theirs.key, members[peer].plain)
	elif not b.has("mine"):
		b.mine = {id = friends.random(16), key = friends.random(32)}
		tell(peer, {type = "pal", id = b.mine.id, key = b.mine.key})
	changed.emit()

func hear_pal(src: String, p: Dictionary):
	if friends.knows(src) or not hex(p.get("id"), 32): return
	var b: Dictionary = bonds.get_or_add(src, {})
	var made := {}
	if p.get("yes") == true:
		if b.has("mine") and b.mine.id == p.id: made = b.mine
	elif hex(p.get("key"), 64) and not friends.peers.has(p.id):
		b.theirs = {id = p.id, key = p.key}
		# Both asked at once: the lower id counts on both sides.
		if b.has("mine"): made = b.mine if b.mine.id < p.id else b.theirs
		else: news.emit(members[src].name, "wants to be friends.")
	if not made.is_empty():
		friends.befriend(made.id, src, made.key, members[src].plain)
		news.emit(members[src].name, "You’re friends now.")
	changed.emit()

# ---- Asking to be let in ---------------------------------------------------

func knock(friend: String):
	if not friends.online or not friends.seen.has(friend) or has_friend(friend): return
	asking[friend] = {ticket = friends.random(8), until = Time.get_ticks_msec() + 45000, next = 0}
	changed.emit()

func let_in(friend: String, yes: bool):
	if not knocks.has(friend): return
	var ticket: String = knocks[friend].ticket
	knocks.erase(friend)
	if yes:
		invites.erase(friend)
		invite(friend)
	else: friends.tell(friend, {type = "party_shut", ticket = ticket})
	changed.emit()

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
		"party_join":
			if has_friend(friend) or invites.has(friend) or not live() and busy.call(): return
			if not knocks.has(friend):
				if knocks.size() >= 4: return
				knocks[friend] = {name = who, ticket = ticket, until = now + 45000}
				knocked.emit(friend)
				changed.emit()
		"party_shut":
			if asking.has(friend) and asking[friend].ticket == ticket:
				asking.erase(friend)
				news.emit(who, "can’t let you in right now.")
				changed.emit()
		"party_ask":
			if taken.get("ticket") == ticket: return friends.tell(friend, {type = "party_yes", ticket = ticket})
			if pending.get("ticket") == ticket: return
			if has_friend(friend): return
			if asking.has(friend):
				# We asked for this one.
				asking.erase(friend)
				pending = {id = friend, name = who, ticket = ticket, count = 1, until = now + WAIT}
				return answer(true)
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
			for m in members: list.append([m, members[m].plain])
			friends.tell(friend, {type = "party_key", ticket = ticket, id = id, key = key, members = list, boss = boss, term = term})
			left.erase(peer)
			if former.get("out", "") == peer: drop_former()
			add(peer, friends.peers[friend].get("plain", who))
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
				if m is Array and m.size() == 2 and good_peer(m[0]) and friends.person(m[1]) != "": add(m[0], friends.person(m[1]))
			if good_peer(p.get("boss")) and members.has(p.boss) and p.get("term") is float and p.term >= 1 and p.term <= 1e9:
				boss = p.boss
				term = int(p.term)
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
	for f in knocks.keys():
		if now > knocks[f].until or not friends.peers.has(f):
			knocks.erase(f)
			changed.emit()
	for f in asking.keys():
		var v = asking[f]
		if now > v.until or not friends.peers.has(f) or has_friend(f):
			asking.erase(f)
			if friends.peers.has(f) and not has_friend(f): news.emit(friends.peers[f].name, "didn’t answer.")
			changed.emit()
		elif now >= v.next:
			v.next = now + 2500
			friends.tell(f, {type = "party_join", ticket = v.ticket})
	if not live(): return
	if not former.is_empty() and now > former.until: drop_former()
	succeed(now)
	for peer in members.keys():
		if now - members[peer].time > (GONE if members[peer].heard else GONE * 2): remove(peer, "lost the connection.")
	if now >= next:
		next = now + HELLO
		hello_all()
