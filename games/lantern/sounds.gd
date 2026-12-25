extends Node
# What the street sounds like. Near things from where they are, the tunes underneath.
const TAKES := {hit = 4, hit_big = 4, body = 4, block = 4, swing = 4, step = 4, step_wet = 4, swing_big = 3, wood = 3, pipe = 3, swing_foe = 3, grunt = 5}
const REST := ["cloth", "pick_up", "slip", "rise", "rain", "gate", "parry", "break", "slam", "warn", "focus", "fallen", "won", "clear", "pick", "yes", "no", "page", "gift", "menu", "walk", "row", "boss"]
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
var band: Array[AudioStreamPlayer] = []      # two, so one tune can fade into the next
var now := 0
var tune_ := ""
var rain := AudioStreamPlayer.new()
var wet := 0.0
func _ready() -> void:
	luck.randomize()
	for f: String in REST: take(f)
	for q: String in TAKES: for i: int in TAKES[q]: take(q + str(i + 1))
	for i in 18:
		var p := AudioStreamPlayer.new()
		add_child(p)
		pool.append(p)
	for i in 20:
		var p := AudioStreamPlayer3D.new()
		p.unit_size = 7.0
		p.max_db = 4.0
		p.attenuation_filter_cutoff_hz = 7000.0
		p.panning_strength = 0.7
		add_child(p)
		places.append(p)
	for i in 2:
		var p := AudioStreamPlayer.new()
		p.volume_db = -60.0
		add_child(p)
		band.append(p)
	rain.volume_db = -60.0
	add_child(rain)
	rain.stream = clips.get("rain")
func take(file: String) -> void:
	var path := "res://sfx/" + file + ".ogg"
	var s: AudioStream = AudioStreamOggVorbis.load_from_file(path) if FileAccess.file_exists(path) else null
	if not s and ResourceLoader.exists(path): s = load(path)
	if s:
		if file in ["rain", "menu", "walk", "row", "boss"] and "loop" in s: s.loop = true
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
func ears(_c: Camera3D, _dt: float) -> void: pass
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
	for i in 2:
		var p := band[i]
		var goal := linear_to_db(maxf(0.0001, song * 0.5)) if i == now and tune_ != "" else -60.0
		p.volume_db = move_toward(p.volume_db, goal, dt * (70.0 if goal > -50.0 else 26.0))
		if p.volume_db <= -59.0 and p.playing and i != now: p.stop()
func tune(t: String) -> void:
	if t == tune_: return
	tune_ = t
	if t == "": return
	now = 1 - now
	var p := band[now]
	p.stream = clips.get(t)
	p.volume_db = -30.0 if t in ["menu", "walk"] else -14.0
	if p.stream and DisplayServer.get_name() != "headless": p.play()
# Rain: loud under the open sky, a murmur on the roof when you are inside.
func airs(outside: bool, dt: float) -> void:
	wet = move_toward(wet, 1.0 if outside else 0.28, dt * 0.8)
	if DisplayServer.get_name() == "headless": return
	rain.volume_db = linear_to_db(maxf(0.0001, loud * 0.30 * wet))
	if not rain.playing and rain.stream and loud > 0.0: rain.play()
