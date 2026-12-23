extends Node
# People on the same private Wi-Fi: who is online, what they are playing, and
# fight invites between them.
signal changed
signal fight_asked(invite)
signal fight_agreed(invite, creator)
signal fight_ended(reason)
const Link = preload("duel_link.gd")
const PORT = 46941
const Net = preload("wifi.gd")
var socket = PacketPeerUDP.new()
var settings: ConfigFile
var nickname := ""
var peers := {}
var seen := {}
var incoming := {}
var outgoing := {}
var pin := ""
var address := ""
var status := "Friends are available on the same private Wi-Fi."
var tick := 0
var port := PORT
var failures := 0
var cooldown := 0
var wanted := false          # stay online, also after the address changes
var next_look := 0
var fight := {}              # invite we sent
var invited := {}            # invite we received
var agreed := {}             # last one we accepted, in case the reply is lost
var can_fight := func (_game, _build): return ""

func setup(cfg: ConfigFile):
	settings = cfg
	nickname = settings.get_value("friends", "name", "Player")
	peers = settings.get_value("friends", "contacts", {})
	wanted = settings.get_value("friends", "enabled", false)
	address = settings.get_value("friends", "address", "")
	if wanted: reconnect()

# Routers hand out new addresses. Follow ours instead of dropping offline.
func reconnect():
	next_look = Time.get_ticks_msec() + 5000
	var mine = IP.get_local_addresses()
	if active() and address in mine: return
	var ip = address
	if not ip in mine:
		ip = ""
		for a in mine:
			if ip == "" and Net.local(a) and a != "127.0.0.1": ip = a
	if ip == "": return
	if active(): socket.close()
	enable(ip)

func save():
	settings.set_value("friends", "name", nickname)
	settings.set_value("friends", "contacts", peers)
	settings.set_value("friends", "enabled", wanted)
	settings.set_value("friends", "address", address)
	settings.save("user://wifi.cfg")

func active(): return socket.is_bound()

func message(s: String):
	status = s
	changed.emit()

func enable(ip: String):
	if not Net.local(ip) or socket.bind(port, ip) != OK:
		var trouble = "Could not open Friends. Check your Wi-Fi address or close other CR8V Games windows."
		if status != trouble: message(trouble)
		return
	address = ip
	wanted = true
	rotate_pin()
	save()
	tick = 0
	message("Share your friend code only with people you know.")

func rotate_pin():
	pin = "%06d" % (Crypto.new().generate_random_bytes(4).decode_u32(0) % 1000000)

func disable():
	for id in peers: send_contact(id, "away")
	cancel_fight()
	invited = {}
	socket.close()
	wanted = false
	outgoing.clear()
	incoming.clear()
	seen.clear()
	address = ""
	pin = ""
	save()
	message("Offline. Your friends are saved on this device.")

func clean(value):
	if not value is String: return ""
	return value.replace("\n", " ").replace("\r", " ").replace("\t", " ").strip_edges().left(18)

func rename_player(value: String):
	var name_text = clean(value)
	if name_text.is_empty(): return message("Enter a display name.")
	nickname = name_text
	save()
	tick = 0
	message("Display name saved.")

func send(ip: String, packet: Dictionary):
	if not active() or not Net.local(ip): return
	if socket.set_dest_address(ip, port) != OK: return
	socket.put_packet(JSON.stringify(packet).to_utf8_buffer())

func request(code: String):
	var ip = code.strip_edges().get_slice("-", 0)
	var digits = code.strip_edges().get_slice("-", 1)
	if not active() or not Net.local(ip) or ip == address or digits.length() != 6 or not digits.is_valid_int():
		return message("Enter the other player’s full code, including the dash.")
	if not outgoing.is_empty(): return message("Wait for your pending request or cancel it.")
	for id in peers:
		if peers[id].ip == ip: return message("Already added. Remove the old contact first to pair again.")
	var id = Crypto.new().generate_random_bytes(16).hex_encode()
	outgoing = {ip = ip, id = id, expires = Time.get_ticks_msec() + 60000}
	send(ip, {type = "ask", id = id, pin = digits, name = nickname})
	message("Request sent. Your friend has one minute to accept.")

func cancel():
	if not outgoing.is_empty():
		send(outgoing.ip, {type = "cancel", id = outgoing.id})
		outgoing.clear()
		message("Request cancelled.")

func answer(yes: bool):
	if incoming.is_empty(): return
	var p = incoming
	incoming = {}
	if yes:
		peers[p.id] = {ip = p.ip, name = p.name}
		save()
		rotate_pin()
	send(p.ip, {type = "accept" if yes else "decline", id = p.id, name = nickname})
	message("Added " + p.name + "." if yes else "Request declined.")

func remove(id: String):
	if not peers.has(id): return
	send_contact(id, "remove")
	peers.erase(id)
	seen.erase(id)
	save()
	message("Friend removed.")

func send_contact(id: String, kind: String):
	var game = ""
	var host = get_parent()
	if "playing" in host and host.playing and host.vault.installed.has(host.selected):
		game = host.vault.installed[host.selected].title
	send(peers[id].ip, {type = kind, id = id, name = nickname, game = game})

func receive(ip: String, p, now: int):
	if not Net.local(ip) or not p is Dictionary: return
	var id = p.get("id")
	if not id is String or id.length() != 32 or not id.is_valid_hex_number(): return
	var kind = p.get("type")
	var alias = clean(p.get("name"))
	if kind == "ask":
		if now < cooldown or not incoming.is_empty() or alias == "" or peers.has(id): return
		if p.get("pin") != pin:
			failures += 1
			if failures >= 5:
				cooldown = now + 30000
				failures = 0
			return
		for other in peers:
			if peers[other].ip == ip: return
		incoming = {ip = ip, id = id, name = alias, expires = now + 60000}
		message(alias + " wants to add you.")
		return
	if kind == "cancel" and incoming.get("id") == id and incoming.ip == ip:
		incoming.clear()
		return message("Request cancelled.")
	if kind in ["accept", "decline"] and outgoing.get("id") == id and outgoing.ip == ip:
		outgoing.clear()
		if kind == "decline" or alias == "": return message("Request declined.")
		peers[id] = {ip = ip, name = alias}
		save()
		send_contact(id, "ping")
		message("Added " + alias + ".")
		return
	if not peers.has(id): return
	if peers[id].ip != ip:
		# Only the friend knows this id, so a ping from elsewhere is them on a
		# new address.
		if kind != "ping": return
		peers[id].ip = ip
		save()
	if kind is String and kind.begins_with("fight"): return receive_fight(id, kind, p, now)
	if kind == "remove":
		peers.erase(id)
		seen.erase(id)
		save()
		return message("A friend disconnected from your list.")
	if kind == "away":
		seen.erase(id)
		changed.emit()
	if kind != "ping" or alias == "": return
	var game = clean(p.get("game"))
	var refresh = not seen.has(id) or seen[id].game != game or peers[id].name != alias
	if peers[id].name != alias:
		peers[id].name = alias
		save()
	seen[id] = {time = now, game = game}
	if refresh: changed.emit()

# ---- Fight invites ---------------------------------------------------------
# The invite is repeated until it is answered, since packets can go missing.
# It carries the room code, so nobody has to type anything.

func challenge(id: String, game: String, build: String) -> bool:
	if not active() or not seen.has(id) or not fight.is_empty() or not invited.is_empty(): return false
	fight = {id = id, ip = peers[id].ip, name = peers[id].name, game = game, build = build, ticket = Crypto.new().generate_random_bytes(8).hex_encode(), code = Link.generate(12), until = Time.get_ticks_msec() + 30000, next = 0}
	return true

func reply(id: String, ticket: String, kind: String, why := ""):
	send(peers[id].ip, {type = kind, id = id, name = nickname, ticket = ticket, why = why})

func cancel_fight():
	if fight.is_empty(): return
	if peers.has(fight.id): reply(fight.id, fight.ticket, "fight_off")
	fight = {}

func answer_fight(yes: bool):
	if invited.is_empty(): return
	var v = invited
	invited = {}
	if not peers.has(v.id): return
	reply(v.id, v.ticket, "fight_yes" if yes else "fight_no", "" if yes else "declined")
	if yes:
		agreed = v
		fight_agreed.emit(v, false)

func receive_fight(id: String, kind: String, p: Dictionary, now: int):
	var ticket = p.get("ticket")
	if not ticket is String or ticket.length() != 16 or not ticket.is_valid_hex_number(): return
	var who = peers[id].name
	match kind:
		"fight":
			if agreed.get("ticket") == ticket: return reply(id, ticket, "fight_yes")
			if invited.get("ticket") == ticket: return
			var game = p.get("game")
			var build = p.get("build")
			var code = p.get("code")
			if not game is String or game.length() > 24 or not build is String or build.length() != 64: return
			if not code is String or code.length() != 12 or not Link.valid(code): return
			var v = {id = id, ip = peers[id].ip, name = who, game = game, build = build, ticket = ticket, code = code, until = now + 30000}
			if fight.get("id") == id:
				# Both pressed Fight at once: the lower ticket is the match.
				if fight.ticket < ticket: return
				fight = {}
				invited = v
				return answer_fight(true)
			var why = "busy" if not fight.is_empty() or not invited.is_empty() else str(can_fight.call(game, build))
			if why != "": return reply(id, ticket, "fight_no", why)
			invited = v
			fight_asked.emit(v)
		"fight_yes":
			if fight.get("ticket") != ticket: return
			var v = fight
			fight = {}
			fight_agreed.emit(v, true)
		"fight_no":
			if fight.get("ticket") != ticket: return
			fight = {}
			fight_ended.emit({"busy": who + " is busy right now.", "version": who + " has a different version of this game. Update it on both devices."}.get(p.get("why"), who + " declined the fight."))
		"fight_off":
			if invited.get("ticket") != ticket: return
			invited = {}
			fight_ended.emit(who + " cancelled the fight.")

func tick_fight(now: int):
	if not fight.is_empty():
		if now > fight.until or not peers.has(fight.id):
			var who = fight.name
			cancel_fight()
			fight_ended.emit(who + " didn’t answer.")
		elif now >= fight.next:
			fight.next = now + 1000
			send(fight.ip, {type = "fight", id = fight.id, name = nickname, ticket = fight.ticket, game = fight.game, build = fight.build, code = fight.code})
	if not invited.is_empty() and now > invited.until:
		invited = {}
		fight_ended.emit("The invite expired.")

func _process(_dt):
	var now = Time.get_ticks_msec()
	if wanted and now >= next_look: reconnect()
	if not active(): return
	tick_fight(now)
	for i in mini(socket.get_available_packet_count(), 8):
		var data = socket.get_packet()
		if data.size() <= 512 and socket.get_packet_port() == port:
			receive(socket.get_packet_ip(), JSON.parse_string(data.get_string_from_utf8()), now)
	if now < tick: return
	tick = now + 3000
	for id in peers:
		send_contact(id, "ping")
		if seen.has(id) and now - seen[id].time > 11000:
			seen.erase(id)
			changed.emit()
	for item in [incoming, outgoing]:
		if item.get("expires", now + 1) <= now:
			item.clear()
			message("Request expired. Check the code and try again.")
