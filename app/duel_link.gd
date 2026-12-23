extends Node


signal status_changed
signal connected
signal packet(data)
signal failed(reason)
const ALPHABET = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"
const PORT = 46943
const BROKER = "wss://0.peerjs.com/peerjs?key=peerjs"
var broker = BROKER
var stun = ["stun:stun.l.google.com:19302", "stun:stun.cloudflare.com:3478"]
var creator = false
var lan = false
var code = ""
var secret = ""
# A lost packet can leave the first handshake hanging for good, so the
# joining side starts over with a fresh one.
const TRIES = 6
var attempt = 0
var retry_at = 0
var status = ""
var self_id = ""
var target = ""
var peer_ip = ""
var peer_port = 0
var socket: WebSocketPeer
var udp: PacketPeerUDP
var rtc: WebRTCPeerConnection
var channel: WebRTCDataChannel
# Second lane for inputs: never waits for a lost packet. duel.gd repeats
# whatever the other side has not confirmed.
var fast: WebRTCDataChannel
# Packets are read on their own thread, so the ping is the network's and not
# the time a slow device needs to draw a frame.
var pump: Thread
var gate = Mutex.new()
var pumping = false
var inbox = []
var samples = []             # latest round trips in ms
var rtt = 0.0
var pings = {}
var answered = 0
var lost = 0
var started = 0
var deadline = 0
var heartbeat = 0
var open = false
var has_sdp = false
var cached = []
var pending_sdp = ""
var ice_lines = []
var release_at = 0
var next_retry = 0
var nonce = ""
var active = false
var signaled = false
var setup_ms = 0
var last_packet = 0
const BROADCAST = "255.255.255.255"
var discovery = BROADCAST

# The room service sees an id made from the code. Hashing it many times over
# keeps a short code from being guessed back before the room expires.
static func stretch(value: String) -> String:
	var h = "ringside:" + value
	for i in 40000: h = h.sha256_text()
	return h

# Codes people type are 6 characters. Friend invites travel by themselves,
# so they use the full 12.
static func generate(length := 6):
	var s = ""
	for b in Crypto.new().generate_random_bytes(length): s += ALPHABET[b % 32]
	return s

static func clean(s):
	return s.strip_edges().to_upper().replace("-", "").replace(" ", "")

static func valid(s):
	if s.length() not in [6, 12]: return false
	for c in s:
		if not c in ALPHABET: return false
	return true

func announce(s):
	status = s
	status_changed.emit()

func begin(host: bool, local: bool, key: String = ""):
	stop()
	creator = host
	lan = local
	code = generate() if host and key == "" else clean(key)
	if not valid(code): return abort_room("Enter the 6 letters and numbers from the room.")
	secret = stretch(code)
	active = true
	started = Time.get_ticks_msec()
	deadline = started + 15000
	nonce = Crypto.new().generate_random_bytes(16).hex_encode()
	var id = "pd5-" + ("room:" + secret).sha256_text().left(32)
	self_id = id if host else "pd5-" + nonce
	target = "" if host else id
	announce("Opening a private room…" if host else "Finding your opponent…")
	if lan:
		udp = PacketPeerUDP.new()
		if udp.bind(PORT if host else 0, "0.0.0.0") != OK: return abort_room("Close the other room on this device and try again.")
		udp.set_broadcast_enabled(true)
		registered()
	else:
		socket = WebSocketPeer.new()
		var url = broker + "&id=" + self_id + "&token=" + Crypto.new().generate_random_bytes(16).hex_encode()
		if socket.connect_to_url(url) != OK: abort_room("Could not reach the room service. Try Wi-Fi mode.")

func registered():
	signaled = true
	setup_ms = Time.get_ticks_msec() - started
	heartbeat = Time.get_ticks_msec() + 10000
	if creator:
		deadline = Time.get_ticks_msec() + 300000
		announce("Waiting for your opponent. Share the code privately.")
	else:
		start_rtc()

func stop():
	active = false
	open = false
	signaled = false
	has_sdp = false
	attempt = 0
	retry_at = 0
	cached.clear()
	pending_sdp = ""
	ice_lines.clear()
	release_at = 0
	next_retry = 0
	peer_ip = ""
	peer_port = 0
	stop_pump()
	if fast: fast.close()
	if channel: channel.close()
	if rtc: rtc.close()
	if udp: udp.close()
	if socket: socket.close()
	udp = null
	socket = null
	channel = null
	fast = null
	rtc = null
	code = ""
	secret = ""

func abort_room(why):
	stop()
	status = why
	failed.emit(why)

func _exit_tree(): stop()

func mac(src, dst, kind, body):
	var message = (src + "|" + dst + "|" + kind + "|" + body).to_utf8_buffer()
	return Crypto.new().hmac_digest(HashingContext.HASH_SHA256, secret.to_utf8_buffer(), message).hex_encode()

func transmit(kind, body):
	if not active or open: return
	var payload = {type = "data", connectionId = "dc_" + ("channel:" + secret).sha256_text().left(16), kind = kind, body = body, tag = mac(self_id, target, kind, body)}
	payload.sdp = {type = "answer" if creator else "offer", sdp = body}
	payload.label = "ringside-v1"
	payload.serialization = "raw"
	payload.reliable = true
	var msg_obj = {type = "ANSWER" if creator else "OFFER", dst = target, payload = payload}
	if lan: msg_obj.src = self_id
	var msg = JSON.stringify(msg_obj)
	if lan:
		cached.append(msg)
		send_lan(msg)
	elif socket and socket.get_ready_state() == WebSocketPeer.STATE_OPEN:
		socket.send_text(msg)

func send_lan(msg):
	udp.set_dest_address(discovery if peer_ip == "" else peer_ip, PORT if peer_ip == "" else peer_port)
	udp.put_packet(msg.to_utf8_buffer())

func start_rtc():
	attempt += 1
	retry_at = Time.get_ticks_msec() + (3500 if lan or stun.is_empty() else 9000)
	rtc = WebRTCPeerConnection.new()
	var opts = {}
	if not lan and not stun.is_empty():
		opts.iceServers = []
		for url in stun: opts.iceServers.append({"urls": [url]})
	if rtc.initialize(opts) != OK: return abort_room("WebRTC is unavailable. Re-extract the full Playdeck folder.")
	rtc.session_description_created.connect(description)
	rtc.ice_candidate_created.connect(candidate)
	channel = rtc.create_data_channel("ringside-v1", {"negotiated": true, "id": 1, "ordered": true})
	fast = rtc.create_data_channel("ringside-fast", {"negotiated": true, "id": 2, "ordered": false, "maxRetransmits": 0})
	if not channel or not fast: return abort_room("Cannot open the encrypted match channel.")
	if attempt == 1: deadline = Time.get_ticks_msec() + 40000
	announce("Connecting directly…")
	if not creator and rtc.create_offer() != OK: abort_room("Could not start a direct connection.")

func start_over():
	if rtc: rtc.close()
	rtc = null
	channel = null
	fast = null
	has_sdp = false
	pending_sdp = ""
	ice_lines.clear()
	cached.clear()
	start_rtc()

# The first exchange is "offer" and "answer", later ones carry their number.
func numbered(kind: String, n: int) -> String:
	return kind if n < 2 else kind + str(n)

func description(kind, sdp):
	if not active or not rtc: return
	if rtc.set_local_description(kind, sdp) != OK: return abort_room("Could not configure the match connection.")
	pending_sdp = sdp
	release_at = Time.get_ticks_msec() + (150 if lan or stun.is_empty() else 2300)

func candidate(mid, index, line):
	if active and line != "":
		if not line.begins_with("a="): line = "a=" + line
		ice_lines.append(line.strip_edges())

func signal_message(msg, ip = "", port = 0):
	if not msg is Dictionary: return
	if not lan and msg.get("type") == "OPEN" and not signaled:
		registered()
		return
	if not lan and msg.get("type") in ["ID-TAKEN", "ID_TAKEN", "ERROR"]:
		return abort_room("Room service busy. Create a new code.")
	if msg.get("dst") != self_id: return
	var src = msg.get("src")
	if not src is String or src.length() != 36 or not src.begins_with("pd5-"): return
	if target != "" and src != target: return
	var payload = msg.get("payload")
	if not payload is Dictionary: return
	var body = payload.get("body")
	var kind = payload.get("kind")
	if not body is String or not kind is String or body.length() > 12288: return
	if payload.get("tag") != mac(src, self_id, kind, body): return
	if lan and peer_ip != "" and (ip != peer_ip or port != peer_port): return
	if creator:
		# Only the next attempt counts; repeats of earlier ones are old news.
		var next = 0
		for n in range(attempt + 1, TRIES + 1):
			if kind == numbered("offer", n): next = n
		if next == 0: return
		attempt = next - 1
	elif has_sdp or kind != numbered("answer", attempt): return
	if lan and peer_ip == "":
		peer_ip = ip
		peer_port = port
	if creator and target == "": target = src
	if creator and rtc: start_over()
	elif creator: start_rtc()
	if not rtc: return
	if rtc.set_remote_description("offer" if creator else "answer", body) != OK: return abort_room("Failed to verify the match connection.")
	retry_at = maxi(retry_at, Time.get_ticks_msec() + 3500) if creator else Time.get_ticks_msec() + 3500
	has_sdp = true

func send(data):
	if open and channel and channel.get_ready_state() == WebRTCDataChannel.STATE_OPEN:
		gate.lock()
		channel.put_packet(JSON.stringify(data).to_utf8_buffer())
		gate.unlock()

func send_fast(data):
	if not open or not fast or fast.get_ready_state() != WebRTCDataChannel.STATE_OPEN: return send(data)
	gate.lock()
	fast.put_packet(JSON.stringify(data).to_utf8_buffer())
	gate.unlock()

# How many of the last pings never came back, in percent.
func loss() -> int:
	return 0 if answered + lost < 20 else int(100.0 * lost / (answered + lost))

func start_pump():
	samples.clear()
	pings.clear()
	inbox.clear()
	answered = 0
	lost = 0
	rtt = 0.0
	pumping = true
	pump = Thread.new()
	pump.start(run_pump)

func stop_pump():
	pumping = false
	if pump and pump.is_started(): pump.wait_to_finish()
	pump = null

func run_pump():
	var next := 0
	var number := 0
	while pumping:
		gate.lock()
		var now := Time.get_ticks_usec()
		for lane in [fast, channel]:
			for i in mini(lane.get_available_packet_count(), 100):
				var data: PackedByteArray = lane.get_packet()
				last_packet = now / 1000
				if lane == fast and data.size() == 5 and data[0] == 1:
					data[0] = 2
					fast.put_packet(data)
				elif lane == fast and data.size() == 5 and data[0] == 2:
					var id := data.decode_u32(1)
					if pings.has(id):
						var ms: float = (now - pings[id]) / 1000.0
						pings.erase(id)
						answered += 1
						samples.append(ms)
						if samples.size() > 9: samples.pop_front()
						rtt = ms if rtt == 0.0 else lerpf(rtt, ms, 0.2)
				elif inbox.size() < 600: inbox.append(data)
		if now >= next and fast.get_ready_state() == WebRTCDataChannel.STATE_OPEN:
			next = now + 150000
			number += 1
			for id in pings.keys():
				if now - pings[id] > 1500000:
					pings.erase(id)
					lost += 1
			if answered + lost > 200:
				answered /= 2
				lost /= 2
			pings[number] = now
			var data := PackedByteArray([1, 0, 0, 0, 0])
			data.encode_u32(1, number)
			fast.put_packet(data)
		gate.unlock()
		OS.delay_usec(2000)

# Hands over what the thread read. Also called right before each fight tick.
func drain():
	if not open: return
	gate.lock()
	var got = inbox
	inbox = []
	gate.unlock()
	for data in got:
		if data.size() > 1600: return abort_room("Peer sent an invalid packet.")
		var obj = JSON.parse_string(data.get_string_from_utf8())
		if not obj is Dictionary: return abort_room("Peer sent an invalid message.")
		packet.emit(obj)
		if not active: return

func _process(_dt):
	if not active: return
	var now = Time.get_ticks_msec()
	if not open and now > deadline:
		return abort_room("Couldn’t connect. Check the code and network. Some routers block direct play." if not creator or rtc else "Room expired. Create another to play.")
	if udp:
		for i in mini(udp.get_available_packet_count(), 24):
			var bytes = udp.get_packet()
			if bytes.size() < 16384: signal_message(JSON.parse_string(bytes.get_string_from_utf8()), udp.get_packet_ip(), udp.get_packet_port())
			if not active: return
		if now >= next_retry:
			next_retry = now + 900
			for msg in cached: send_lan(msg)
	if socket:
		socket.poll()
		if socket.get_ready_state() == WebSocketPeer.STATE_OPEN:
			if now > heartbeat and signaled:
				socket.send_text("{\"type\":\"HEARTBEAT\"}")
				heartbeat = now + 10000
			for i in mini(socket.get_available_packet_count(), 24):
				var bytes = socket.get_packet()
				if bytes.size() < 16384: signal_message(JSON.parse_string(bytes.get_string_from_utf8()))
				if not active: return
		elif socket.get_ready_state() == WebSocketPeer.STATE_CLOSED and not rtc:
			return abort_room("Room service unreachable. Check internet access or try Wi-Fi mode.")
	if not rtc: return
	rtc.poll()
	if not active: return
	var down = rtc.get_connection_state() in [WebRTCPeerConnection.STATE_FAILED, WebRTCPeerConnection.STATE_CLOSED]
	if down and open: return abort_room("Opponent disconnected.")
	if not open and not creator and (down or now > retry_at) and attempt < TRIES and (lan or (socket and socket.get_ready_state() == WebSocketPeer.STATE_OPEN)):
		announce("Still connecting. Trying again…")
		return start_over()
	if down and not creator: return abort_room("Direct connection failed. Try a different network.")
	if pending_sdp != "" and (now >= release_at or rtc.get_gathering_state() == WebRTCPeerConnection.GATHERING_STATE_COMPLETE):
		var sdp = pending_sdp.strip_edges() + "\r\n"
		for line in ice_lines:
			if not line in sdp: sdp += line + "\r\n"
		transmit(numbered("answer" if creator else "offer", attempt), sdp)
		pending_sdp = ""
	if channel.get_ready_state() == WebRTCDataChannel.STATE_OPEN:
		if not open:
			open = true
			last_packet = now
			if socket: socket.close()
			if udp: udp.close()
			socket = null
			udp = null
			start_pump()
			connected.emit()
		drain()
		if not active: return
	if open and now - last_packet > 10000: abort_room("Connection lost. Both players can rejoin with a fresh code.")
