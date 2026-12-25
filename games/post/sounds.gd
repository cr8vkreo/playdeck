extends Node
# What the room sounds like, and the song. The song lies in nine parts that always run together; a part is heard once its record is found.
const TAKES := {step = 4, land = 3, jump = 2, pin = 3, cloth = 2}
const REST := ["jump_2", "jump_3", "long", "whoosh", "skid", "bonk", "butt", "ram", "bounce", "slam", "grab", "up", "ouch", "out", "beat", "bass", "mad", "swat", "pop", "toot", "strike", "found", "shows", "ding", "pick", "yes", "no", "page", "wheels", "roll", "wire"]
const LOOPS := ["wheels", "roll", "wire"]
const PARTS := ["home", "shelf", "bass", "spin", "train", "strike", "dark", "wire", "beats"]
const LONG := 64.0 / 94.0 * 60.0
const PACE := 94.0 / 60.0
const BUS := "Off the Block"
var clips := {}
var pool: Array[AudioStreamPlayer] = []
var places: Array[AudioStreamPlayer3D] = []
var turn := 0
var spot := 0
var last := {}
var luck := RandomNumberGenerator.new()
var loud := 1.0
var song := 0.7
var later: Array = []
var song_: AudioStreamPlayer
var mix: AudioStreamSynchronized
var on := {}                         # part -> does it play
var much := {}                       # part -> how loud it is just now
var quiet := 0.0                     # behind a menu
var under := 0.0                     # makes room for a found record
var sung := 0.0                      # seconds of the song, running on and on
var hums := {}                       # what goes on: name -> player
func _ready() -> void:
	luck.randomize()
	if AudioServer.get_bus_index(BUS) < 0:           # its own way out, with a ceiling: many thumps at once never crackle
		var i := AudioServer.bus_count
		AudioServer.add_bus(i)
		AudioServer.set_bus_name(i, BUS)
		AudioServer.set_bus_send(i, "Master")
		var top := AudioEffectHardLimiter.new()
		top.ceiling_db = -1.0
		top.release = 0.12
		AudioServer.add_bus_effect(i, top)
	for f: String in REST: take(f)
	for q: String in TAKES: for i: int in TAKES[q]: take(q + str(i + 1))
	for i in 18:
		var p := AudioStreamPlayer.new()
		p.bus = BUS
		add_child(p)
		pool.append(p)
	for i in 20:
		var p := AudioStreamPlayer3D.new()
		p.bus = BUS
		p.unit_size = 5.0
		p.max_db = 0.0
		p.attenuation_filter_cutoff_hz = 7000.0
		p.panning_strength = 0.7
		add_child(p)
		places.append(p)
	mix = AudioStreamSynchronized.new()
	mix.stream_count = PARTS.size()
	for i in PARTS.size():
		var q := _read("song_" + PARTS[i])
		if q and "loop" in q: q.loop = true
		mix.set_sync_stream(i, q)
		mix.set_sync_stream_volume(i, -60.0)
		on[PARTS[i]] = i == 0
		much[PARTS[i]] = 0.0
	song_ = AudioStreamPlayer.new()
	song_.bus = BUS
	song_.stream = mix
	add_child(song_)
	for h: String in LOOPS:
		var p := AudioStreamPlayer3D.new()
		p.bus = BUS
		p.unit_size = 4.0
		p.max_db = -3.0
		p.stream = clips.get(h)
		add_child(p)
		hums[h] = p
static func _read(file: String) -> AudioStream:
	var path := "res://sfx/" + file + ".ogg"
	if FileAccess.file_exists(path): return AudioStreamOggVorbis.load_from_file(path)
	return load(path) if ResourceLoader.exists(path) else null
func take(file: String) -> void:
	var s := _read(file)
	if s:
		if file in LOOPS and "loop" in s: s.loop = true
		clips[file] = s
func volume(a: float, b: float) -> void:
	loud = a
	song = b
func one(key: String) -> AudioStream:
	var file := key
	if TAKES.has(key):
		var n := luck.randi_range(1, TAKES[key])
		if n == last.get(key, 0): n = n % int(TAKES[key]) + 1
		last[key] = n
		file = key + str(n)
	return clips.get(file)
func play(key: String, db := 0.0, pitch := 1.0, spread := 0.03) -> void:
	if loud <= 0.0: return
	var s := one(key)
	if s == null: return
	turn = (turn + 1) % pool.size()
	var p := pool[turn]
	p.stream = s
	p.volume_db = db + linear_to_db(loud)
	p.pitch_scale = pitch * luck.randf_range(1.0 - spread, 1.0 + spread)
	p.play()
func soon(wait: float, key: String, db := 0.0, pitch := 1.0) -> void: later.append([wait, key, db, pitch, null])
func at(key: String, where: Vector3, db := 0.0, pitch := 1.0, wait := 0.0) -> void: later.append([wait, key, db, pitch, where])
func step(dt: float) -> void:
	for q: Array in later:
		q[0] -= dt
		if q[0] <= 0.0:
			if q[4] == null: play(q[1], q[2], q[3])
			elif loud > 0.0:
				var s := one(q[1])
				if s:
					spot = (spot + 1) % places.size()
					var p := places[spot]
					p.global_position = q[4]
					p.stream = s
					p.volume_db = q[2] + linear_to_db(loud)
					p.pitch_scale = maxf(0.2, q[3] * luck.randf_range(0.95, 1.05))
					p.play()
	later = later.filter(func (q: Array) -> bool: return q[0] > 0.0)
	sung += dt
	under = maxf(0.0, under - dt)
	if song_.playing:
		var is_ := song_.get_playback_position() + AudioServer.get_time_since_last_mix()
		sung += wrapf(is_ - fposmod(sung, LONG), -LONG * 0.5, LONG * 0.5) * minf(1.0, dt * 6.0)
	for i in PARTS.size():
		var k: String = PARTS[i]
		much[k] = move_toward(much[k], 1.0 if on[k] else 0.0, dt * 0.8)
		mix.set_sync_stream_volume(i, linear_to_db(maxf(0.001, much[k])))
	var goal := song * lerpf(1.0, 0.5, quiet) * (0.35 if under > 0.0 else 1.0)
	song_.volume_db = move_toward(song_.volume_db, linear_to_db(maxf(0.0005, goal)), dt * (60.0 if under > 0.0 else 24.0))
func sing() -> void:
	song_.volume_db = -30.0
	if DisplayServer.get_name() != "headless": song_.play()
func parts(l: Dictionary) -> void: for k: String in PARTS: on[k] = k == "home" or l.get(k, false)
func heard(k: String) -> bool: return on.get(k, false)
func beat() -> float: return sung * PACE
func hum(n: String, how_much: float, where: Vector3) -> void:
	var p: AudioStreamPlayer3D = hums[n]
	if how_much < 0.03 or loud <= 0.0 or DisplayServer.get_name() == "headless":
		if p.playing: p.stop()
		return
	p.global_position = where
	p.volume_db = linear_to_db(loud * minf(1.0, how_much)) - 7.0
	p.pitch_scale = 0.7 + 0.3 * minf(1.0, how_much)
	if not p.playing: p.play()
func hush() -> void: for h: String in hums: hums[h].stop()
