extends Node
# Direct encrypted connections between friends.
#
# The introduction service is only for introducing two devices, and it drops
# anything else. So it carries one ordinary offer and answer per friend, and
# every note after that travels over the direct connection.
signal arrived(src, note)
signal voice(src, data)       # a party's sound, on a channel of its own
signal dropped(peer)
const LIMIT := 32             # connections in total
const STRANGERS := 6          # of those, callers who have not proved who they are
const Relay = preload("relay.gd")
const NOTE := 32768           # bytes in a note
var signaler: Callable        # sends one message to the service
var me := ""
var known := func (_peer): return false   # friends and party members, whom strangers cannot crowd out
var stun = []
var relay                     # relay.gd: hides our address, or null
var wires := {}               # peer -> connection
var rest := {}                # peer -> {until, wait}, so empty seats are not nagged
var closing := []

func ready_for(peer: String) -> bool:
	return wires.has(peer) and wires[peer].open

func send(peer: String, note: Dictionary):
	if ready_for(peer):
		wires[peer].channel.put_packet(JSON.stringify(note).to_utf8_buffer())
		return
	if not wires.has(peer):
		var now := Time.get_ticks_msec()
		if rest.has(peer) and now < rest[peer].until: return
		if wires.size() >= LIMIT: return
		call_peer(peer, 1)
	if wires.has(peer) and wires[peer].queue.size() < 24: wires[peer].queue.append(note)

# Sound goes out now or not at all.
func shout(peer: String, data: PackedByteArray):
	if not ready_for(peer): return
	var air = wires[peer].air
	if air and air.get_ready_state() == WebRTCDataChannel.STATE_OPEN and air.get_buffered_amount() < 8192: air.put_packet(data)

# The other side showed signs of life, or the player asked: try right away.
func wake(peer: String):
	rest.erase(peer)

func trust(peer: String):
	if wires.has(peer): wires[peer].trusted = true

func make(peer: String, conn: String, caller: bool) -> bool:
	if relay and relay.hold(): return false
	var rtc := WebRTCPeerConnection.new()
	var opts := {}
	if relay: opts = relay.options(stun)
	elif not stun.is_empty():
		opts.iceServers = []
		for url in stun: opts.iceServers.append({"urls": [url]})
	if rtc.initialize(opts) != OK: return false
	var channel = rtc.create_data_channel("friends", {"negotiated": true, "id": 1, "ordered": true})
	if not channel: return false
	# Sound that comes late is worthless, so this one never sends twice.
	var air = rtc.create_data_channel("voice", {"negotiated": true, "id": 2, "ordered": false, "maxRetransmits": 0})
	var w := {rtc = rtc, channel = channel, air = air, conn = conn, caller = caller, queue = [], ice = [], sdp = "", kind = "", at = 0, open = false, trusted = caller, answered = false, attempt = 1, since = Time.get_ticks_msec(), hidden = relay != null and relay.hides()}
	wires[peer] = w
	# Bound to names, not to the connection: a callback that held it would keep
	# it alive for good, and the add-on then never lets the launcher close.
	rtc.session_description_created.connect(described.bind(peer, conn))
	rtc.ice_candidate_created.connect(route_found.bind(peer, conn))
	return true

func described(kind: String, sdp: String, peer: String, conn: String):
	if not wires.has(peer) or wires[peer].conn != conn: return
	var w = wires[peer]
	if w.rtc.set_local_description(kind, sdp) != OK: return
	w.kind = kind
	w.sdp = sdp
	w.at = Time.get_ticks_msec() + (150 if stun.is_empty() else 2000)

func route_found(_mid: String, _index: int, line: String, peer: String, conn: String):
	if line == "" or not wires.has(peer) or wires[peer].conn != conn: return
	if wires[peer].hidden and not Relay.through(line): return
	wires[peer].ice.append((line if line.begins_with("a=") else "a=" + line).strip_edges())

func _exit_tree():
	for peer in wires.keys(): shut(peer)
	for c in closing: c.rtc.close()
	closing.clear()

func call_peer(peer: String, attempt: int):
	if not make(peer, "dc_" + Crypto.new().generate_random_bytes(8).hex_encode(), true): return
	wires[peer].attempt = attempt
	if wires[peer].rtc.create_offer() != OK: drop(peer)

func offer(src: String, payload: Dictionary):
	var sdp = payload.get("sdp")
	var conn = payload.get("connectionId")
	if not sdp is Dictionary or sdp.get("type") != "offer" or not sdp.get("sdp") is String or sdp.sdp.length() > 12288: return
	if not conn is String or conn.length() > 64: return
	var queue := []
	if wires.has(src):
		var w = wires[src]
		if w.conn == conn: return
		# Both called at once: the lower id's call is the one that counts.
		if w.caller and not w.open and me < src: return
		queue = w.queue
		shut(src)
	else:
		if wires.size() >= LIMIT: return
		if not known.call(src) and wires.keys().filter(func (w): return not wires[w].trusted and not known.call(w)).size() >= STRANGERS: return
	if not make(src, conn, false): return
	wires[src].queue = queue
	wires[src].answered = true
	if wires[src].rtc.set_remote_description("offer", Relay.clean(sdp.sdp) if wires[src].hidden else sdp.sdp) != OK: shut(src)

func answer(src: String, payload: Dictionary):
	var sdp = payload.get("sdp")
	if not wires.has(src) or not sdp is Dictionary or sdp.get("type") != "answer" or not sdp.get("sdp") is String or sdp.sdp.length() > 12288: return
	var w = wires[src]
	if not w.caller or w.answered or payload.get("connectionId") != w.conn: return
	w.answered = true
	w.since = Time.get_ticks_msec()
	if w.rtc.set_remote_description("answer", Relay.clean(sdp.sdp) if w.hidden else sdp.sdp) != OK: drop(src)

# The service says nobody is there under this id.
func absent(peer: String):
	if wires.has(peer) and not wires[peer].answered: drop(peer)

func shut(peer: String):
	var w = wires[peer]
	wires.erase(peer)
	w.rtc.close()

func drop(peer: String):
	if not wires.has(peer): return
	var was: bool = wires[peer].open
	shut(peer)
	# Wait longer each time nobody answers. They call us when they come online.
	var wait: int = 5000 if was else mini(rest.get(peer, {wait = 7500}).wait * 2, 60000)
	rest[peer] = {until = Time.get_ticks_msec() + wait, wait = wait}
	if was: dropped.emit(peer)

# Lets the last words leave before the connections close.
func stop():
	for peer in wires.keys():
		var w = wires[peer]
		wires.erase(peer)
		if w.open: closing.append({rtc = w.rtc, channel = w.channel, until = Time.get_ticks_msec() + 500})
		else: w.rtc.close()
	rest.clear()

func _process(_dt):
	var now := Time.get_ticks_msec()
	for c in closing.duplicate():
		c.rtc.poll()
		if now > c.until:
			c.rtc.close()
			closing.erase(c)
	for peer in wires.keys():
		if not wires.has(peer): continue
		var w = wires[peer]
		w.rtc.poll()
		if w.sdp != "" and now >= w.at and signaler.is_valid():
			var sdp: String = w.sdp.strip_edges(false, true) + "\r\n"
			for line in w.ice:
				if not line in sdp: sdp += line + "\r\n"
			if w.hidden:
				sdp = Relay.clean(sdp)
				# The relay has not answered yet. Without its address there is nothing to send.
				if Relay.routes(sdp) == 0:
					w.at = now + 250
					if now - w.since > 8000: drop(peer)
					continue
			w.sdp = ""
			signaler.call(w.kind.to_upper(), peer, {type = "data", connectionId = w.conn, sdp = {type = w.kind, sdp = sdp}, label = "friends", serialization = "raw", reliable = true})
		if not w.open and w.channel.get_ready_state() == WebRTCDataChannel.STATE_OPEN:
			w.open = true
			w.since = now
			rest.erase(peer)
			for note in w.queue: w.channel.put_packet(JSON.stringify(note).to_utf8_buffer())
			w.queue = []
		for i in mini(w.channel.get_available_packet_count(), 24) if w.open else 0:
			var data: PackedByteArray = w.channel.get_packet()
			if data.size() > NOTE: continue
			var note = JSON.parse_string(data.get_string_from_utf8())
			if note is Dictionary: arrived.emit(peer, note)
			if wires.get(peer) != w: break
		if wires.get(peer) != w: continue
		if w.open and w.air and w.air.get_ready_state() == WebRTCDataChannel.STATE_OPEN:
			for i in mini(w.air.get_available_packet_count(), 32):
				var data: PackedByteArray = w.air.get_packet()
				if data.size() <= 512: voice.emit(peer, data)
		if wires.get(peer) != w: continue
		var state: int = w.rtc.get_connection_state()
		if state in [WebRTCPeerConnection.STATE_FAILED, WebRTCPeerConnection.STATE_CLOSED] or (w.open and state == WebRTCPeerConnection.STATE_DISCONNECTED):
			drop(peer)
		elif w.open and not w.trusted and now - w.since > 15000: drop(peer)
		elif not w.open and now - w.since > (5000 if stun.is_empty() else 9000):
			# A lost packet can hang the first handshake, so start over.
			if w.caller and w.answered and w.attempt < 3:
				var queue = w.queue
				var attempt: int = w.attempt + 1
				shut(peer)
				call_peer(peer, attempt)
				if wires.has(peer): wires[peer].queue = queue
			else: drop(peer)
