extends Node
# The sound of a party: microphone in, small sealed packets out, and one
# player per person coming back.
#
# Speech is kept at 16 kHz and squeezed to four bits a sample (IMA ADPCM), so
# it needs no add-on. Every packet can be decoded on its own, so a lost one
# is a tiny gap and nothing more. Only speech is sent, never silence.
signal packed(data)           # one packet, ready to go to everybody
const RATE := 16000
const FRAME := 640            # samples in a packet: 40 ms
const PLAIN := 336            # its size before it is sealed
const SEALED := 16 + PLAIN + 8
const HOLD := 9               # packets still sent after the voice stops
const START := 2              # packets waiting before somebody is heard
const LATE := 7               # more than this waiting and the oldest go
const STEPS := [7, 8, 9, 10, 11, 12, 13, 14, 16, 17, 19, 21, 23, 25, 28, 31, 34, 37, 41, 45, 50, 55, 60, 66, 73, 80, 88, 97, 107, 118, 130, 143, 157, 173, 190, 209, 230, 253, 279, 307, 337, 371, 408, 449, 494, 544, 598, 658, 724, 796, 876, 963, 1060, 1166, 1282, 1411, 1552, 1707, 1878, 2066, 2272, 2499, 2749, 3024, 3327, 3660, 4026, 4428, 4871, 5358, 5894, 6484, 7132, 7845, 8630, 9493, 10442, 11487, 12635, 13899, 15289, 16818, 18500, 20350, 22385, 24623, 27086, 29794, 32767]
const SHIFT := [-1, -1, -1, -1, 2, 4, 6, 8]
var key := ""                 # the party's; nothing leaves without it
var me := ""
var muted := false: set = mute
var volume := 1.0
var open := false             # the microphone is really running
var trouble := ""             # why it is not
var level := 0.0              # our own loudness, 0 to 1
var talking := false
var people := {}              # peer -> how they sound here
var enc := PackedByteArray()
var mac := PackedByteArray()
var number := 0
var pred := 0
var step_at := 0
var acc := 0.0                # turning the microphone's rate into ours
var acc_n := 0.0
var phase := 0.0
var low := 0.0                # what is taken off: hum and rumble
var chunk := PackedFloat32Array()
var filled := 0
var before := PackedFloat32Array()   # the packet before, so words keep their start
var floor_now := 0.01
var gain := 1.6
var hold := 0

func _ready():
	process_mode = PROCESS_MODE_ALWAYS
	chunk.resize(FRAME)

func start(party_key: String, own: String):
	stop()
	key = party_key
	me = own
	enc = ("voice:" + key).sha256_buffer()
	mac = ("voice-mac:" + key).sha256_buffer()
	number = 0
	listen()

func stop():
	key = ""
	quiet()
	for peer in people.keys(): forget(peer)

func mute(on: bool):
	muted = on
	if on: quiet()
	elif key != "": listen()

# Muted means the microphone is off, not just unheard.
func quiet():
	if open: AudioServer.set_input_device_active(false)
	open = false
	talking = false
	level = 0.0
	hold = 0
	filled = 0
	before = PackedFloat32Array()

func listen():
	if key == "" or muted or open: return
	trouble = ""
	# In code, so a launcher that updated itself can listen as well.
	ProjectSettings.set_setting("audio/driver/enable_input", true)
	if OS.get_name() == "Android": OS.request_permission("android.permission.RECORD_AUDIO")
	if DisplayServer.get_name() == "headless": trouble = "No microphone here."
	elif AudioServer.set_input_device_active(true) != OK: trouble = "The microphone could not be opened."
	open = trouble == ""

func devices() -> PackedStringArray:
	return AudioServer.get_input_device_list()

func choose(device: String):
	if not device in devices(): return
	AudioServer.input_device = device
	if open:
		quiet()
		listen()

func _process(_dt):
	if open:
		var ready := AudioServer.get_input_frames_available()
		if ready > 0: hear(AudioServer.get_input_frames(ready), AudioServer.get_input_mix_rate())
	for peer in people: play(people[peer])

# ---- Out -------------------------------------------------------------------

func hear(frames: PackedVector2Array, rate: float):
	var part := RATE / maxf(rate, RATE)
	for f in frames:
		acc += f.x + f.y
		acc_n += 2.0
		phase += part
		if phase < 1.0: continue
		phase -= 1.0
		var v := acc / acc_n
		acc = 0.0
		acc_n = 0.0
		low += (v - low) * 0.035
		chunk[filled] = v - low
		filled += 1
		if filled == FRAME:
			filled = 0
			judge(chunk)

# Speech or background? Others being audible raises the bar, so somebody
# without headphones does not send everybody's own voice back.
var usual := 0.03
func judge(samples: PackedFloat32Array):
	var sum := 0.0
	var peak := 0.0
	for v in samples:
		sum += v * v
		peak = maxf(peak, absf(v))
	var loud := sqrt(sum / FRAME)
	floor_now = minf(loud, floor_now * (1.003 if hold > 0 else 1.012) + 0.00001) if loud > floor_now else lerpf(floor_now, loud, 0.2)
	floor_now = clampf(floor_now, 0.0004, 0.03)
	var bar := maxf(0.0045, floor_now * 3.2)
	var over := somebody()
	if over: bar = maxf(bar, clampf(usual * 0.45, 0.005, 0.06))
	if loud > bar:
		# How loud this person normally is on this microphone.
		if not over: usual = lerpf(usual, loud, 0.02)
		if hold == 0 and before.size() == FRAME: send(before)
		hold = HOLD
	level = lerpf(level, clampf(loud * gain * 4.0, 0, 1), 0.6)
	talking = hold > 0
	if hold > 0:
		# Quiet microphones are brought up, loud ones down, slowly.
		if loud > bar: gain = lerpf(gain, clampf(0.55 / maxf(peak, 0.01), 0.7, 7.0), 0.06)
		send(samples)
		hold -= 1
	before = samples.duplicate()

func somebody() -> bool:
	for peer in people:
		if people[peer].level > 0.05 and not people[peer].off: return true
	return false

func send(samples: PackedFloat32Array):
	if key == "": return
	packed.emit(seal(squeeze(samples)))

# number (4), where the sound was (2), step (1), the samples (320).
func squeeze(samples: PackedFloat32Array) -> PackedByteArray:
	var out := PackedByteArray()
	out.resize(PLAIN)
	number += 1
	out.encode_u32(0, number)
	out.encode_s16(4, pred)
	out[6] = step_at
	var p := pred
	var at := step_at
	var boost := gain * 32767.0
	for i in FRAME:
		var want := clampi(int(samples[i] * boost), -32000, 32000)
		var st: int = STEPS[at]
		var d := want - p
		var code := 0
		if d < 0:
			code = 8
			d = -d
		var move := st >> 3
		if d >= st:
			code |= 4
			d -= st
			move += st
		st >>= 1
		if d >= st:
			code |= 2
			d -= st
			move += st
		st >>= 1
		if d >= st:
			code |= 1
			move += st
		p = clampi(p - move if code & 8 else p + move, -32768, 32767)
		at = clampi(at + SHIFT[code & 7], 0, 88)
		if i & 1: out[7 + (i >> 1)] |= code << 4
		else: out[7 + (i >> 1)] = code
	pred = p
	step_at = at
	return out

static func loosen(data: PackedByteArray) -> PackedVector2Array:
	var out := PackedVector2Array()
	out.resize(FRAME)
	var p := data.decode_s16(4)
	var at := mini(data[6], 88)
	for i in FRAME:
		var code: int = (data[7 + (i >> 1)] >> 4) if i & 1 else (data[7 + (i >> 1)] & 15)
		var st: int = STEPS[at]
		var move := st >> 3
		if code & 4: move += st
		if code & 2: move += st >> 1
		if code & 1: move += st >> 2
		p = clampi(p - move if code & 8 else p + move, -32768, 32767)
		at = clampi(at + SHIFT[code & 7], 0, 88)
		var v := p / 32768.0
		out[i] = Vector2(v, v)
	return out

# The sender's name is part of the seal, so one person's packets cannot be
# passed off as another's by whoever carries them.
func seal(plain: PackedByteArray) -> PackedByteArray:
	var iv := Crypto.new().generate_random_bytes(16)
	var aes := AESContext.new()
	aes.start(AESContext.MODE_CBC_ENCRYPT, enc, iv)
	var body := iv + aes.update(plain)
	aes.finish()
	return body + stamp(me, body)

func stamp(who: String, body: PackedByteArray) -> PackedByteArray:
	return Crypto.new().hmac_digest(HashingContext.HASH_SHA256, mac, who.to_utf8_buffer() + body).slice(0, 8)

func unseal(who: String, data: PackedByteArray) -> PackedByteArray:
	if data.size() != SEALED: return PackedByteArray()
	var body := data.slice(0, 16 + PLAIN)
	if stamp(who, body) != data.slice(16 + PLAIN): return PackedByteArray()
	var aes := AESContext.new()
	aes.start(AESContext.MODE_CBC_DECRYPT, enc, body.slice(0, 16))
	var plain := aes.update(body.slice(16))
	aes.finish()
	return plain

# ---- In --------------------------------------------------------------------

func join(peer: String):
	if people.has(peer): return
	var speaker := AudioStreamPlayer.new()
	var stream := AudioStreamGenerator.new()
	stream.mix_rate = RATE
	stream.buffer_length = 0.5
	speaker.stream = stream
	speaker.bus = AudioServer.get_bus_name(preload("clips.gd").voice_bus())
	add_child(speaker)
	people[peer] = {speaker = speaker, out = null, room = 0, waiting = [], last = 0, going = false, since = 0, level = 0.0, off = false, heard = 0}

func forget(peer: String):
	if not people.has(peer): return
	people[peer].speaker.queue_free()
	people.erase(peer)

func arrived(peer: String, data: PackedByteArray):
	if key == "" or not people.has(peer): return
	var p = people[peer]
	var plain := unseal(peer, data)
	if plain.is_empty(): return
	var n := plain.decode_u32(0)
	# Late or repeated.
	if n <= p.last: return
	var missed: int = n - p.last - 1
	p.last = n
	if p.off: return
	var sound := loosen(plain)
	# One lost packet is covered by the one after it, at half strength.
	if missed == 1 and not p.waiting.is_empty(): p.waiting.append(scaled(sound, 0.35))
	if p.waiting.is_empty(): p.since = Time.get_ticks_msec()
	p.waiting.append(sound)
	p.heard = Time.get_ticks_msec()
	var peak := 0.0
	for i in range(0, FRAME, 8): peak = maxf(peak, absf(sound[i].x))
	p.level = maxf(p.level, minf(1.0, peak * 1.6))

func scaled(sound: PackedVector2Array, by: float) -> PackedVector2Array:
	var out := sound.duplicate()
	for i in out.size(): out[i] *= by
	return out

func play(p: Dictionary):
	p.level = maxf(0.0, p.level - 0.03)
	if not p.out:
		p.speaker.play()
		p.out = p.speaker.get_stream_playback()
		if not p.out: return
		p.room = p.out.get_frames_available()
	p.speaker.volume_db = linear_to_db(maxf(volume, 0.001))
	var left: int = p.room - p.out.get_frames_available()
	# Wait for a little to gather, so an uneven connection is not heard.
	if left <= 0: p.going = false
	if not p.going:
		if p.waiting.is_empty() or (p.waiting.size() < START and Time.get_ticks_msec() - p.since < 90): return
		p.going = true
	while left / FRAME + p.waiting.size() > LATE: p.waiting.pop_front()
	while not p.waiting.is_empty() and p.out.can_push_buffer(FRAME): p.out.push_buffer(p.waiting.pop_front())

# Silence one person here only.
func hush(peer: String, on: bool):
	if people.has(peer):
		people[peer].off = on
		people[peer].waiting.clear()
