extends Node
# What the hall sounds like. Near things from where they are, a slow tune underneath.
const TAKES := {step = 4, land = 3, box = 3, sack = 3, jump = 2}
const REST := ["jump2", "whoosh", "skid", "bonk", "bounce", "slam", "flat", "pop", "grab", "cloth", "hook", "take", "throw", "lever", "ding", "press_warn", "press", "chute", "bell", "won", "letter", "pick", "yes", "no", "page", "tick", "belt", "wheels", "chain", "night"]
const LOOPS := ["night", "belt", "wheels", "chain", "tick"]
const BUS := "Night Post"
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
	for i in 2:
		var p := AudioStreamPlayer.new()
		p.bus = BUS
		p.volume_db = -60.0
		add_child(p)
		band.append(p)
	for h: String in ["belt", "wheels", "chain"]:
		var p := AudioStreamPlayer3D.new()
		p.bus = BUS
		p.unit_size = 4.0
		p.max_db = -3.0
		p.stream = clips.get(h)
		add_child(p)
		hums[h] = p
func take(file: String) -> void:
	var path := "res://sfx/" + file + ".ogg"
	var s: AudioStream = AudioStreamOggVorbis.load_from_file(path) if FileAccess.file_exists(path) else null
	if not s and ResourceLoader.exists(path): s = load(path)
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
	p.volume_db = -30.0
	if p.stream and DisplayServer.get_name() != "headless": p.play()
func hum(n: String, much: float, where: Vector3) -> void:
	var p: AudioStreamPlayer3D = hums[n]
	if much < 0.03 or loud <= 0.0 or DisplayServer.get_name() == "headless":
		if p.playing: p.stop()
		return
	p.global_position = where
	p.volume_db = linear_to_db(loud * minf(1.0, much)) - 6.0
	p.pitch_scale = 0.7 + 0.3 * minf(1.0, much)
	if not p.playing: p.play()
func hush() -> void: for h: String in hums: hums[h].stop()
