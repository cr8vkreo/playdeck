extends Node
# The direct connection between two players, for one match after another. The
# two are already in a party, so its sealed connection introduces them: no
# codes, no room service, and nobody outside the party can reach this.
signal status_changed
signal connected
signal packet(data)
signal failed(reason)
const Relay = preload("relay.gd")
signal introduce(note)       # to be carried to the other side by the party
const ALPHABET = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"
var stun = ["stun:stun.l.google.com:19302", "stun:stun.cloudflare.com:3478"]
var creator = false
# A lost packet can leave the first handshake hanging for good, so the
# joining side starts over with a fresh one.
const TRIES = 6
var attempt = 0
var retry_at = 0
var status = ""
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
var open = false
var has_sdp = false
var pending_sdp = ""
var ice_lines = []
var relay                     # relay.gd, or null
var hidden := false          # this try goes through it
var release_at = 0
var active = false
var setup_ms = 0
var last_packet = 0

# Friend codes. The introduction service sees an id made from the code;
# hashing it many times over keeps the code from being guessed back.
static func stretch(value: String) -> String:
	var h = "ringside:" + value
	for i in 40000: h = h.sha256_text()
	return h

static func generate(length: int):
	var s = ""
	for b in Crypto.new().generate_random_bytes(length): s += ALPHABET[b % 32]
	return s

static func clean(s):
	return s.strip_edges().to_upper().replace("-", "").replace(" ", "")

func announce(s):
	status = s
	status_changed.emit()

func begin(host: bool):
	stop()
	creator = host
	active = true
	started = Time.get_ticks_msec()
	deadline = started + 45000
	announce("Connecting…")
	if not creator: start_rtc()

func stop():
	active = false
	open = false
	has_sdp = false
	attempt = 0
	retry_at = 0
	pending_sdp = ""
	ice_lines.clear()
	release_at = 0
	stop_pump()
	if fast: fast.close()
	if channel: channel.close()
	if rtc: rtc.close()
	channel = null
	fast = null
	rtc = null

func abort_room(why):
	stop()
	status = why
	failed.emit(why)

func _exit_tree(): stop()

func start_rtc():
	attempt += 1
	retry_at = Time.get_ticks_msec() + (3500 if stun.is_empty() else 9000)
	if relay and relay.hold(): return abort_room("Waiting for the relay that hides your IP address. Try again in a moment.")
	hidden = relay != null and relay.hides()
	rtc = WebRTCPeerConnection.new()
	var opts = {}
	if relay: opts = relay.options(stun)
	elif not stun.is_empty():
		opts.iceServers = []
		for url in stun: opts.iceServers.append({"urls": [url]})
	if rtc.initialize(opts) != OK: return abort_room("WebRTC is unavailable. Re-extract the full CR8V Station folder.")
	rtc.session_description_created.connect(description)
	rtc.ice_candidate_created.connect(candidate)
	channel = rtc.create_data_channel("ringside-v1", {"negotiated": true, "id": 1, "ordered": true})
	fast = rtc.create_data_channel("ringside-fast", {"negotiated": true, "id": 2, "ordered": false, "maxRetransmits": 0})
	if not channel or not fast: return abort_room("Cannot open the encrypted match channel.")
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
	start_rtc()

func description(kind, sdp):
	if not active or not rtc: return
	if rtc.set_local_description(kind, sdp) != OK: return abort_room("Could not configure the match connection.")
	pending_sdp = sdp
	release_at = Time.get_ticks_msec() + (150 if stun.is_empty() else 2300)

func candidate(_mid, _index, line):
	if active and line != "" and not (hidden and not Relay.through(line)):
		if not line.begins_with("a="): line = "a=" + line
		ice_lines.append(line.strip_edges())

# What the party brought from the other side: {a = which attempt, s = sdp}.
# The joining side offers, the creator answers.
func introduced(note: Dictionary):
	var body = note.get("s")
	var n = note.get("a")
	if not active or open or not body is String or body.length() > 12288 or not n is float: return
	if creator:
		# Only a new attempt counts; repeats of earlier ones are old news.
		if n <= attempt or n > TRIES: return
		attempt = int(n) - 1
		if rtc: start_over()
		else: start_rtc()
	elif has_sdp or int(n) != attempt: return
	if not rtc: return
	if rtc.set_remote_description("offer" if creator else "answer", Relay.clean(body) if hidden else body) != OK: return abort_room("Failed to verify the match connection.")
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
	if not open and now > deadline: return abort_room("Couldn’t connect. Some routers and mobile networks block it.")
	if not rtc: return
	rtc.poll()
	if not active: return
	var down = rtc.get_connection_state() in [WebRTCPeerConnection.STATE_FAILED, WebRTCPeerConnection.STATE_CLOSED]
	if down and open: return abort_room("The connection dropped.")
	if not open and not creator and (down or now > retry_at) and attempt < TRIES:
		announce("Still connecting. Trying again…")
		return start_over()
	if down and not creator: return abort_room("Couldn’t connect directly. Try a different network.")
	if pending_sdp != "" and (now >= release_at or rtc.get_gathering_state() == WebRTCPeerConnection.GATHERING_STATE_COMPLETE):
		var sdp = pending_sdp.strip_edges() + "\r\n"
		for line in ice_lines:
			if not line in sdp: sdp += line + "\r\n"
		if hidden:
			sdp = Relay.clean(sdp)
			if Relay.routes(sdp) == 0:
				release_at = now + 250
				return
		introduce.emit({a = attempt, s = sdp})
		pending_sdp = ""
	if channel.get_ready_state() == WebRTCDataChannel.STATE_OPEN:
		if not open:
			open = true
			setup_ms = mini(now - started, 2000)
			last_packet = now
			start_pump()
			connected.emit()
		drain()
		if not active: return
	if open and now - last_packet > 10000: abort_room("Connection lost.")
