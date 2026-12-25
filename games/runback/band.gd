extends Node
# The song. Five layers that start together: what always runs, and one for every take. A layer is clear while
# that take is doing something and far away while it stands still. Each has a bus of its own for that.
const Tape := preload("res://tape.gd")
const LAYERS := ["bed", "drums", "bass", "keys", "lead"]
const TAKES := {step = 4}
const REST := ["cloth", "grab", "slam", "grunt", "lever", "hum_off", "hum_on", "wheel", "vault", "vault_shut", "got", "home", "cut", "rewind", "tape_on", "tape_off", "skip", "one", "seen", "play", "woke", "pick", "yes", "no", "page"]
var clips := {}
var parts: Array[AudioStreamPlayer] = []
var muffle: Array[AudioEffectLowPassFilter] = []
var level := [0.0, 0.0, 0.0, 0.0, 0.0]
var pool: Array[AudioStreamPlayer] = []
var places: Array[AudioStreamPlayer3D] = []
var title := AudioStreamPlayer.new()
var turn := 0
var spot := 0
var loud := 1.0
var song := 0.7
var on := false
var speed := 1.0
var goal := 1.0                   # how fast the tape runs
var off := 0.0
var room_ := 0.0
var luck := RandomNumberGenerator.new()
var want_title := false
func _ready() -> void:
	luck.randomize()
	for f: String in REST + LAYERS + ["menu"]: _take(f)
	for q: String in TAKES: for i: int in TAKES[q]: _take(q + str(i + 1))
	for i in 5:
		var b := AudioServer.bus_count
		AudioServer.add_bus(b)
		AudioServer.set_bus_name(b, "runback%d" % i)
		AudioServer.set_bus_send(b, "Master")
		var f := AudioEffectLowPassFilter.new()
		f.cutoff_hz = 20000.0
		AudioServer.add_bus_effect(b, f)
		muffle.append(f)
		var p := AudioStreamPlayer.new()
		p.bus = "runback%d" % i
		p.stream = clips.get(LAYERS[i])
		p.volume_db = -60.0
		add_child(p)
		parts.append(p)
	for i in 14:
		var p := AudioStreamPlayer.new()
		add_child(p)
		pool.append(p)
	for i in 16:
		var p := AudioStreamPlayer3D.new()
		p.unit_size = 5.0
		p.max_db = 3.0
		p.panning_strength = 0.7
		add_child(p)
		places.append(p)
	title.stream = clips.get("menu")
	title.volume_db = -60.0
	add_child(title)
func _exit_tree() -> void:
	for i in 5:
		var b := AudioServer.get_bus_index("runback%d" % i)
		if b > 0: AudioServer.remove_bus(b)
func _take(file: String) -> void:
	var path := "res://sfx/" + file + ".ogg"
	var s: AudioStream = AudioStreamOggVorbis.load_from_file(path) if FileAccess.file_exists(path) else null
	if not s and ResourceLoader.exists(path): s = load(path)
	if not s: return
	if file == "menu" and "loop" in s: s.loop = true
	clips[file] = s
func _one(key: String) -> AudioStream: return clips.get(key + str(luck.randi_range(1, TAKES[key])) if TAKES.has(key) else key)
func play(key: String, db := 0.0, pitch := 1.0) -> void:
	var s := _one(key)
	if loud <= 0.0 or not s: return
	turn = (turn + 1) % pool.size()
	var p := pool[turn]
	p.stream = s
	p.volume_db = db + linear_to_db(loud)
	p.pitch_scale = pitch
	p.play()
func at(key: String, where: Vector3, db := 0.0, pitch := 1.0) -> void:
	var s := _one(key)
	if loud <= 0.0 or not s: return
	spot = (spot + 1) % places.size()
	var p := places[spot]
	p.global_position = where
	p.stream = s
	p.volume_db = db + linear_to_db(loud)
	p.pitch_scale = pitch * luck.randf_range(0.96, 1.04)
	p.play()
# ---- the tape
func start(from := 0.0) -> void:
	on = true
	off = 0.0
	speed = 1.0
	goal = 1.0
	for p in parts:
		p.pitch_scale = 1.0
		p.stream_paused = false
		if DisplayServer.get_name() != "headless": p.play(from)
func stop() -> void:                # like a hand on the reel
	if on: goal = 0.0
func hold(v: bool) -> void: for p in parts: p.stream_paused = v
func silence() -> void:
	on = false
	for p in parts: p.stop()
func step(dt: float, much: Array, tick: int, live := -1) -> void:
	title.volume_db = move_toward(title.volume_db, linear_to_db(maxf(0.0001, song * 0.75)) if want_title else -60.0, dt * (60.0 if want_title else 45.0))
	if want_title and not title.playing and DisplayServer.get_name() != "headless": title.play()
	elif not want_title and title.playing and title.volume_db < -58.0: title.stop()
	if not on: return
	speed = move_toward(speed, goal, dt * (2.6 if goal < speed and goal < 0.5 else 9.0))
	if speed < 0.06:
		silence()
		return
	for i in 5:
		var v: float = 1.0 if i == 0 else much[i - 1]
		level[i] = lerpf(level[i], v, 1.0 - exp(-dt * (14.0 if v > level[i] else 4.0)))
		var p := parts[i]
		p.pitch_scale = maxf(0.05, speed)
		var g: float = level[i]
		p.volume_db = linear_to_db(maxf(0.0001, song * (0.9 if i == 0 else (0.0 if g < 0.01 else lerpf(0.34, 1.0, g)))) * (1.0 if i - 1 != live else 1.08))
		muffle[i].cutoff_hz = 20000.0 if i == 0 or g > 0.97 else lerpf(480.0, 15000.0, g * g)
	# the tape and the job run together; if a slow moment pulls them apart, the tape jumps back in
	if goal == 1.0 and speed > 0.99 and parts[0].playing and tick < Tape.LONG - 20:
		off = lerpf(off, tick / 60.0 - parts[0].get_playback_position(), 0.1)
		if absf(off) > 0.11:
			for p in parts: p.seek(tick / 60.0)
			off = 0.0
