extends Node
# Friends anywhere: requests, who is online, what they play and messages.
#
# Each launcher sits at a public introduction service (PeerJS) under an id made
# from its friend code, so nobody needs an address or the same Wi-Fi. The service introduces two launchers and nothing more;
# requests, messages and invites go over a direct connection (wires.gd).
# Friends share a random key that seals every note and proves who sent it.
const Keep = preload("keep.gd")
signal changed
signal message_in(id, text)
signal other(id, note)        # what feedback.gd listens for
signal party_note(id, note)   # an invite to a party, or the answer to one
const Picture = preload("picture.gd")
const Profile = preload("profile.gd")
const Trophies = preload("trophies.gd")
const Link = preload("duel_link.gd")
const Wires = preload("wires.gd")
const BROKER := "wss://0.peerjs.com/peerjs?key=peerjs"
const CODE_LENGTH := 8
const STUN = ["stun:stun.l.google.com:19302", "stun:stun.cloudflare.com:3478"]
const KEEP := 60              # messages kept per friend
const STALE := 55000          # ms without a word before a friend shows offline
var broker: String = BROKER
var socket: WebSocketPeer
var wires := Wires.new()
var settings: ConfigFile
var nickname := "Player"
var pic := ""                 # profile picture, see picture.gd
var code := ""                # what people type to add us
var secret := ""
var me := ""                  # our id at the introduction service
var token := ""
var wanted := false           # stay online
var online := false
var peers := {}               # id -> {name, peer, key}
var seen := {}                # id -> {time, game, party: how many they are with}
var incoming := {}            # id -> {name, peer, key}
var outgoing := {}            # id -> {peer, secret, key, code}
var refused := {}
var chats := {}               # id -> [{me, text, mid, ok}]
var unread := {}
var latest := {}              # id -> newest stamp heard, against replays
var stamp := 0
var status := "Share your friend code, or add a friend with theirs."
var next_try := 0
var wait := 2000
var beat := 0
var silent := 0
var tick := 0
var retry := 0
var party_size := func (): return 0
var trophies := func (): return {}   # what friends may see of ours
var card := func () -> Dictionary: return {}   # what our profile says
var store := "user://messages.cfg"
var circles := {}             # party id -> who reads notes sealed with its key
var circle_peers := func (): return []   # people we only know from a party

func _ready():
	add_child(wires)
	wires.stun = STUN.duplicate()
	wires.signaler = func (kind, to, payload):
		if socket and socket.get_ready_state() == WebSocketPeer.STATE_OPEN:
			socket.send_text(JSON.stringify({type = kind, dst = to, payload = payload}))
	wires.known = func (peer): return knows(peer) or peer in circle_peers.call()
	wires.arrived.connect(func (src, note): receive(src, note, Time.get_ticks_msec()))
	wires.dropped.connect(func (peer):
		# Probably a hiccup: look for them again at once.
		for id in peers:
			if peers[id].peer == peer and seen.has(id):
				wires.wake(peer)
				ping(id, true))

func setup(cfg: ConfigFile):
	settings = cfg
	nickname = settings.get_value("friends", "name", "Player")
	pic = settings.get_value("friends", "picture", "")
	if not Picture.valid(pic): pic = ""
	code = settings.get_value("friends", "code", "")
	secret = settings.get_value("friends", "secret", "")
	token = settings.get_value("friends", "token", "")
	outgoing = settings.get_value("friends", "asked", {})
	var saved = settings.get_value("friends", "contacts", {})
	# Read again while we are online: friends removed elsewhere go.
	peers = {}
	for id in seen.keys() + unread.keys():
		if not saved.has(id):
			seen.erase(id)
			unread.erase(id)
	# Contacts from before 0.5.6 were Wi-Fi addresses and cannot be reached.
	for id in saved:
		if saved[id].has("peer"): peers[id] = saved[id]
	if secret != "": me = address(secret)
	relabel()
	var file = ConfigFile.new()
	if Keep.open(file, store):
		for id in peers: chats[id] = file.get_value("chats", id, [])
	wanted = settings.get_value("friends", "online", false)

func save():
	settings.set_value("friends", "name", nickname)
	settings.set_value("friends", "picture", pic)
	settings.set_value("friends", "contacts", peers)
	settings.set_value("friends", "asked", outgoing)
	settings.set_value("friends", "online", wanted)
	settings.set_value("friends", "code", code)
	settings.set_value("friends", "secret", secret)
	settings.set_value("friends", "token", token)
	Keep.save(settings)

func save_chats():
	var file = ConfigFile.new()
	for id in chats: file.set_value("chats", id, chats[id])
	Keep.save(file, store)

func active() -> bool: return online

func message(s: String):
	status = s
	changed.emit()

# Names and messages from others: no line breaks, and none of the invisible
# characters that turn text round or make two names look the same.
static func clean(value, limit := 18) -> String:
	if not value is String: return ""
	var s := ""
	for c in value.left(limit * 2):
		var u: int = c.unicode_at(0)
		if u < 32 or u in [0x2028, 0x2029]: s += " "
		elif (u >= 0x7F and u < 0xA0) or u in [0xAD, 0x61C, 0x115F, 0x1160, 0x180E, 0x3164, 0xFEFF] or (u >= 0x200B and u <= 0x200F and u != 0x200D) or (u >= 0x202A and u <= 0x202E) or (u >= 0x2060 and u <= 0x206F): continue
		else: s += c
	return s.strip_edges().left(limit)

static func address(from: String) -> String:
	return "cr8v-" + ("id:" + from).sha256_text().left(32)

static func secret_of(value: String) -> String:
	return Link.stretch("friend:" + value)

static func random(bytes: int) -> String:
	return Crypto.new().generate_random_bytes(bytes).hex_encode()

# ---- Names -----------------------------------------------------------------
# Nobody keeps a list of names, so two people can pick the same one. What
# cannot be the same is the id behind it, so a short tag is made from that, and
# whoever shares a name with somebody else here is shown with it.

static func tag_of(peer: String) -> String:
	const SIGNS := "ABCDEFGHJKMNPQRSTUVWXYZ23456789"
	var out := "#"
	var raw := ("tag:" + peer).sha256_buffer()
	for i in 4: out += SIGNS[(raw[i * 2] * 256 + raw[i * 2 + 1]) % SIGNS.length()]
	return out

# A name somebody gave. The # belongs to the tag.
static func person(value) -> String:
	return clean(value).replace("#", "").strip_edges()

# Names that look alike count as the same.
static func fold(who: String) -> String:
	var out := ""
	for c in who.to_lower():
		if c in " .,_-'!*|~": continue
		out += {"0": "o", "1": "l", "i": "l", "5": "s", "3": "e", "4": "a", "$": "s", "@": "a"}.get(c, c)
	return out

# others: [[name, peer]]
static func apart(who: String, peer: String, others: Array) -> String:
	for o in others:
		if o[1] != peer and fold(o[0]) == fold(who): return who + " " + tag_of(peer)
	return who

func everybody() -> Array:
	var out := [[nickname, me]]
	for id in peers: out.append([peers[id].get("plain", peers[id].name), peers[id].peer])
	return out

func relabel():
	var all := everybody()
	for id in peers:
		var p = peers[id]
		p.plain = p.get("plain", p.name)
		p.name = apart(p.plain, p.peer, all)

func shown_code() -> String:
	return code.left(4) + " " + code.substr(4)

# Makes our code the first time it is needed.
func identity():
	# An account brings the code along, never the ticket for the service.
	if token == "": token = random(16)
	if secret != "": return
	code = Link.generate(CODE_LENGTH)
	secret = secret_of(code)
	me = address(secret)
	save()

func enable():
	identity()
	if wanted: return
	wanted = true
	next_try = 0
	save()
	message("Connecting…")

func disable():
	for id in seen.keys(): tell(id, {type = "away"})
	wanted = false
	save()
	if socket:
		socket.poll()
		socket.close()
	online = false
	wires.stop()
	seen.clear()
	message("You’re offline. Friends can’t reach you until you go online.")

func rename_player(value: String):
	var name_text := person(value)
	if name_text.is_empty(): return message("Enter a display name.")
	nickname = name_text
	relabel()
	save()
	tick = 0
	var twin := apart(nickname, me, everybody()) != nickname
	message("Saved. A friend has that name too, so you show up as %s %s next to them." % [nickname, tag_of(me)] if twin else "Display name saved.")

# Friends get the picture when they come online and when it changes.
func change_picture(value: String):
	if value != "" and not Picture.valid(value): return
	pic = value
	save()
	for id in seen: tell(id, {type = "pic", pic = pic})

func share_trophies():
	for id in seen: tell(id, {type = "trophies", won = trophies.call()})

func share_card():
	for id in seen: tell(id, {type = "card", card = card.call()})

# When a friend was last here, as far as this device saw it. 0 when nobody
# knows or they would rather not say.
func last_of(id: String) -> int:
	if not peers.has(id) or Profile.clean(peers[id].get("card")).hide: return 0
	return Profile.whole(peers[id].get("last"), 0, int(Time.get_unix_time_from_system()), 0)

func trophies_of(id: String) -> Dictionary:
	return peers[id].get("trophies", {}) if peers.has(id) else {}

func picture_of(id: String) -> String:
	return peers[id].get("pic", "") if peers.has(id) else ""

func picture_by(peer: String) -> String:
	for id in peers:
		if peers[id].peer == peer: return picture_of(id)
	return ""

# ---- Sealed notes ----------------------------------------------------------

static func tag(key: String, src: String, dst: String, k: String, iv: String, d: String) -> String:
	return Crypto.new().hmac_digest(HashingContext.HASH_SHA256, ("mac:" + key).to_utf8_buffer(), "|".join([src, dst, k, iv, d]).to_utf8_buffer()).hex_encode()

static func seal(key: String, src: String, dst: String, k: String, note: Dictionary) -> Dictionary:
	var plain := JSON.stringify(note).to_utf8_buffer()
	while plain.size() % 16: plain.append(32)
	var iv := Crypto.new().generate_random_bytes(16)
	var aes := AESContext.new()
	aes.start(AESContext.MODE_CBC_ENCRYPT, ("enc:" + key).sha256_buffer(), iv)
	var d := Marshalls.raw_to_base64(aes.update(plain))
	aes.finish()
	var i := iv.hex_encode()
	return {k = k, iv = i, d = d, t = tag(key, src, dst, k, i, d)}

static func unseal(key: String, src: String, dst: String, p: Dictionary) -> Dictionary:
	for name in ["k", "iv", "d", "t"]:
		if not p.get(name) is String: return {}
	if p.d.length() > 24576 or p.iv.length() != 32 or not p.iv.is_valid_hex_number(): return {}
	if tag(key, src, dst, p.k, p.iv, p.d) != p.t: return {}
	var data := Marshalls.base64_to_raw(p.d)
	if data.is_empty() or data.size() % 16: return {}
	var aes := AESContext.new()
	aes.start(AESContext.MODE_CBC_DECRYPT, ("enc:" + key).sha256_buffer(), p.iv.hex_decode())
	var plain := aes.update(data)
	aes.finish()
	var note = JSON.parse_string(plain.get_string_from_utf8())
	return note if note is Dictionary else {}

# A party goes on while the introduction service is away for a moment.
func post(to: String, k: String, key: String, note: Dictionary, always := false):
	if not online and not always: return
	wires.me = me
	stamp = maxi(stamp + 1, int(Time.get_unix_time_from_system() * 1000))
	note.n = stamp
	note.name = nickname
	wires.send(to, seal(key, me, to, k, note))

func tell(id: String, note: Dictionary):
	if peers.has(id): post(peers[id].peer, id, peers[id].key, note)

func playing_now() -> String:
	var host = get_parent()
	if host and "playing" in host and host.playing and host.vault.installed.has(host.selected):
		return host.vault.installed[host.selected].title
	return ""

var extra: Callable = func (): return {}    # goes along with every sign of life
func ping(id: String, hello := false):
	tell(id, {type = "ping", game = playing_now(), party = party_size.call(), hello = hello}.merged(extra.call()))

# ---- Adding people ---------------------------------------------------------

func request(value: String):
	var typed: String = Link.clean(value)
	if typed.length() != CODE_LENGTH or not Array(typed.split("")).all(func (c): return c in Link.ALPHABET):
		return message("A friend code is 8 letters and numbers, like ABCD 2345.")
	identity()
	if typed == code: return message("That’s your own code. Enter your friend’s.")
	var their := secret_of(typed)
	var to := address(their)
	for id in peers:
		if peers[id].peer == to: return message("You’re already friends with " + peers[id].name + ".")
	for id in outgoing:
		if outgoing[id].peer == to: return message("You already sent that request. It keeps trying until they answer.")
	for id in incoming:
		if incoming[id].peer == to: return answer(id, true)
	outgoing[random(16)] = {peer = to, secret = their, key = random(32), code = typed}
	wanted = true
	wires.wake(to)
	retry = 0
	save()
	message("Request sent. It keeps trying while you both have CR8V Station open.")

func cancel(id: String):
	outgoing.erase(id)
	save()
	message("Request cancelled.")

func answer(id: String, yes: bool):
	if not incoming.has(id): return
	var p = incoming[id]
	incoming.erase(id)
	if yes: befriend(id, p.peer, p.key, p.name.get_slice(" #", 0))
	else: refused[id] = true
	post(p.peer, id, p.key, {type = "accept" if yes else "decline"})
	message("You and " + p.name + " are friends now." if yes else "Request declined.")

func befriend(id: String, peer: String, key: String, who: String):
	for other in peers.keys():
		if peers[other].peer == peer: peers.erase(other)
	for other in outgoing.keys():
		if outgoing[other].peer == peer: outgoing.erase(other)
	peers[id] = {name = who, plain = who, peer = peer, key = key, since = int(Time.get_unix_time_from_system())}
	relabel()
	if not chats.has(id): chats[id] = []
	wanted = true
	save()
	ping(id, true)

func knows(peer: String) -> bool:
	for id in peers:
		if peers[id].peer == peer: return true
	return false

func remove(id: String):
	if not peers.has(id): return
	tell(id, {type = "remove"})
	forget(id)
	message("Friend removed.")

func forget(id: String):
	peers.erase(id)
	seen.erase(id)
	chats.erase(id)
	unread.erase(id)
	save()
	save_chats()

# ---- Messages --------------------------------------------------------------

func say(id: String, text: String):
	var line := clean(text, 200)
	if line == "" or not peers.has(id): return
	var m := {me = true, text = line, mid = random(6), ok = false}
	add_line(id, m)
	tell(id, {type = "msg", mid = m.mid, text = line})

func add_line(id: String, m: Dictionary):
	if not chats.has(id): chats[id] = []
	chats[id].append(m)
	while chats[id].size() > KEEP: chats[id].pop_front()
	save_chats()

# Anything not confirmed yet goes out again, oldest first.
func resend(id: String):
	var left := 5
	for m in chats.get(id, []):
		if m.me and not m.ok and left > 0:
			left -= 1
			tell(id, {type = "msg", mid = m.mid, text = m.text})

# ---- What arrives ----------------------------------------------------------

func receive(src, payload, now: int):
	if not src is String or not payload is Dictionary: return
	var id = payload.get("k")
	if not id is String: return
	if id == "new":
		var ask := unseal(secret, src, me, payload)
		if ask.get("type") == "ask":
			wires.trust(src)
			receive_ask(src, ask)
		return
	if circles.has(id): return circles[id].call(src, payload, now)
	if outgoing.has(id) and outgoing[id].peer == src:
		var o = outgoing[id]
		var reply_note := unseal(o.key, src, me, payload)
		if reply_note.get("type") == "accept":
			var who := person(reply_note.get("name"))
			outgoing.erase(id)
			befriend(id, src, o.key, who if who != "" else "Player")
			message(peers[id].name + " accepted. You’re friends now.")
		elif reply_note.get("type") == "decline":
			outgoing.erase(id)
			save()
			message("Your request was declined.")
		return
	if not peers.has(id) or peers[id].peer != src: return
	var p := unseal(peers[id].key, src, me, payload)
	if p.is_empty() or not p.get("n") is float or p.n <= latest.get(id, 0.0): return
	latest[id] = p.n
	wires.trust(src)
	heard(id, p, now)

func receive_ask(src: String, p: Dictionary):
	var id = p.get("id")
	var key = p.get("key")
	var who := person(p.get("name"))
	if not id is String or id.length() != 32 or not id.is_valid_hex_number() or not key is String or key.length() != 64 or who == "": return
	if peers.has(id):
		# They missed our answer.
		if peers[id].peer == src: post(src, id, peers[id].key, {type = "accept"})
		return
	if refused.has(id): return post(src, id, key, {type = "decline"})
	if incoming.has(id) or incoming.size() >= 5: return
	for other in outgoing:
		if outgoing[other].peer == src:
			# We asked each other, so nobody needs to press Accept.
			incoming[id] = {name = who, peer = src, key = key}
			return answer(id, true)
	for other in incoming:
		if incoming[other].peer == src: return
	incoming[id] = {name = apart(who, src, everybody()), peer = src, key = key}
	message(incoming[id].name + " wants to be friends.")

var noted := 0

func heard(id: String, p: Dictionary, now: int):
	var kind = p.get("type")
	if not kind is String: return
	if kind == "remove":
		var gone: String = peers[id].name
		forget(id)
		return message(gone + " removed you from their friends.")
	peers[id].last = int(Time.get_unix_time_from_system())
	# Not written to disk with every sign of life, only now and then.
	if kind == "away" or not seen.has(id) or now - noted > 300000:
		noted = now
		save()
	if kind == "away":
		seen.erase(id)
		changed.emit()
		return
	var who := person(p.get("name"))
	var fresh := not seen.has(id)
	var redraw := fresh
	if who != "" and peers[id].get("plain", peers[id].name) != who:
		peers[id].plain = who
		relabel()
		save()
		redraw = true
	if fresh: seen[id] = {time = now, game = "", party = 0}
	seen[id].time = now
	if kind.begins_with("party"): party_note.emit(id, p)
	if kind == "ping" or kind.begins_with("note"): other.emit(id, p)
	match kind:
		"ping":
			var game := clean(p.get("game"), 24)
			if seen.has(id) and seen[id].game != game:
				seen[id].game = game
				if game != "": peers[id].did = game
				redraw = true
			var with := clampi(int(p.party), 0, 99) if p.get("party") is float else 0
			if seen.has(id) and seen[id].party != with:
				seen[id].party = with
				redraw = true
			if p.get("hello") is bool and p.hello:
				ping(id)
				tell(id, {type = "pic", pic = pic})
				tell(id, {type = "trophies", won = trophies.call()})
				tell(id, {type = "card", card = card.call()})
		"pic":
			var shown = p.get("pic")
			if shown is String and (shown == "" or Picture.valid(shown)) and picture_of(id) != shown:
				peers[id].pic = shown
				save()
				redraw = true
		"trophies":
			var theirs := Trophies.clean(p.get("won"))
			if theirs != trophies_of(id):
				peers[id].trophies = theirs
				save()
				redraw = true
		"card":
			var theirs := Profile.clean(p.get("card"))
			if theirs != Profile.clean(peers[id].get("card")):
				peers[id].card = theirs
				save()
				redraw = true
		"msg":
			var mid = p.get("mid")
			var text := clean(p.get("text"), 200)
			if mid is String and mid.length() == 12 and text != "":
				tell(id, {type = "got", mid = mid})
				if not chats.get(id, []).any(func (m): return m.mid == mid):
					add_line(id, {me = false, text = text, mid = mid, ok = true})
					unread[id] = unread.get(id, 0) + 1
					message_in.emit(id, text)
					redraw = true
		"got":
			for m in chats.get(id, []):
				if m.me and m.mid == p.get("mid") and not m.ok:
					m.ok = true
					save_chats()
					redraw = true
	if fresh:
		resend(id)
		tell(id, {type = "pic", pic = pic})
		tell(id, {type = "trophies", won = trophies.call()})
		tell(id, {type = "card", card = card.call()})
	if redraw: changed.emit()

# ---- Connection ------------------------------------------------------------

func opened(now: int):
	online = true
	silent = 0
	wait = 2000
	beat = now + 20000
	tick = now + 20000
	retry = now
	for id in peers:
		wires.wake(peers[id].peer)
		ping(id, true)
	message("You’re online." if outgoing.is_empty() else "You’re online. Your request keeps trying until they answer.")

func hub(m, now: int):
	if not m is Dictionary: return
	match m.get("type"):
		"OPEN": opened(now)
		"ID-TAKEN", "ERROR":
			silent = now + 60000
			wait = 30000
			socket.close()
			if m.type == "ID-TAKEN": message("You’re online on another device. This one takes over when that one closes.")
		"EXPIRE", "LEAVE":
			# Nobody is there under that id. A working connection outlives it.
			if not m.get("src") is String or wires.ready_for(m.src): return
			wires.absent(m.src)
			for id in peers:
				if peers[id].peer == m.src and seen.has(id):
					seen.erase(id)
					changed.emit()
		"OFFER", "ANSWER":
			if not m.get("src") is String or not m.get("payload") is Dictionary: return
			wires.me = me
			if m.type == "OFFER": wires.offer(m.src, m.payload)
			else: wires.answer(m.src, m.payload)

func _process(_dt):
	if not wanted: return
	var now := Time.get_ticks_msec()
	if not socket:
		if now < next_try: return
		identity()
		silent = 0
		socket = WebSocketPeer.new()
		if socket.connect_to_url(broker + "&id=" + me + "&token=" + token) != OK: socket = null
		next_try = now + wait
		return
	socket.poll()
	var state := socket.get_ready_state()
	if state == WebSocketPeer.STATE_OPEN:
		for i in mini(socket.get_available_packet_count(), 24):
			var data := socket.get_packet()
			if data.size() <= 24576: hub(JSON.parse_string(data.get_string_from_utf8()), now)
			if not socket: return
	elif state == WebSocketPeer.STATE_CLOSED:
		socket = null
		wait = mini(wait * 2, 60000)
		next_try = now + wait
		if online:
			online = false
			seen.clear()
			message("Lost the connection. Trying again…")
		elif status == "Connecting…": message("No connection. Trying again…")
		return
	if not online:
		# Back before the service noticed we left, it lets us in without a word.
		if state == WebSocketPeer.STATE_OPEN:
			if silent == 0: silent = now + 3000
			elif now > silent: opened(now)
		return
	if now >= beat:
		beat = now + 20000
		socket.send_text("{\"type\":\"HEARTBEAT\"}")
	if now >= tick:
		tick = now + 20000
		for id in peers: ping(id)
		# Let go of people who are neither friends nor waiting for an answer.
		var known: Array = circle_peers.call()
		for list in [peers, outgoing, incoming]:
			for id in list: known.append(list[id].peer)
		for peer in wires.wires.keys():
			if not peer in known and now - wires.wires[peer].since > 15000: wires.shut(peer)
	for id in seen.keys():
		if now - seen[id].time > STALE:
			seen.erase(id)
			save()
			changed.emit()
	if now >= retry:
		retry = now + 6000
		for id in outgoing:
			var o = outgoing[id]
			post(o.peer, "new", o.secret, {type = "ask", id = id, key = o.key})
		for id in seen: resend(id)
