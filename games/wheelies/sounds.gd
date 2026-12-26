extends Node
# What it sounds like. Everything in sfx/ was made for this game.
const SONGS := {park = "sundown", canyon = "boomtown", kitchen = "allnight", lantern = "night", menu = "garage"}
const DB := {hop = -14.0, land = -14.0, knock = -8.0, wall = -7.0, coin = -9.0, wheel = -14.0, passed = -10.0, puff = -13.0, burst = -3.0, finish = -3.0, win = -3.0, boost = -8.0, tier1 = -10.0, tier2 = -9.0, tier3 = -8.0, trick = -10.0, jump = -12.0, pick = -9.0}
var clips := {}
var pool: Array = []
var turn := 0
var luck := RandomNumberGenerator.new()
var loud := 0.9
var song := 0.5
var music := AudioStreamPlayer.new()
var now := ""
var duck := 0.0
var quick := 1.0
var motors: Array = []          # [engine, skid] for each person
func _ready() -> void:
	luck.randomize()
	for i in 16:
		var p := AudioStreamPlayer.new()
		add_child(p)
		pool.append(p)
	for i in 4:
		var a := AudioStreamPlayer.new()
		var b := AudioStreamPlayer.new()
		add_child(a)
		add_child(b)
		motors.append([a, b])
	add_child(music)
	music.finished.connect(func () -> void: if song > 0.0 and now != "": music.play())
func clip(file: String) -> AudioStream:
	if not clips.has(file):
		var path := "res://sfx/" + file + ".ogg"
		var s: AudioStream = AudioStreamOggVorbis.load_from_file(path) if FileAccess.file_exists(path) else null
		if not s and ResourceLoader.exists(path): s = load(path)
		if s is AudioStreamOggVorbis: s.loop = file in ["sundown", "boomtown", "allnight", "night", "garage", "skid", "grass", "wind"] or file.begins_with("engine")
		clips[file] = s
	return clips[file]
func volume(sound: float, song_: float) -> void:
	loud = sound
	song = song_
	if song <= 0.0: music.stop()
	elif now != "" and is_inside_tree() and not music.playing: music.play()
func tune(theme: String) -> void:
	var f: String = SONGS.get(theme, "")
	quick = 1.0
	if f == now: return
	now = f
	music.stop()
	music.stream = clip(f) if f != "" else null
	if f != "" and song > 0.0 and music.stream and is_inside_tree(): music.play()
func step(dt: float, soft := false) -> void:
	duck = maxf(0.0, duck - dt)
	music.pitch_scale = lerpf(music.pitch_scale, quick, 1.0 - exp(-3.0 * dt))
	music.volume_db = linear_to_db(maxf(0.0001, song * 0.42 * (0.3 if duck > 0.0 else 0.5 if soft else 1.0)))
func play(key: String, db := 0.0, pitch := 1.0, spread := 0.04) -> void:
	if loud <= 0.0 or db < -30.0: return
	var s := clip(key)
	if s == null: return
	turn = (turn + 1) % pool.size()
	var p: AudioStreamPlayer = pool[turn]
	p.stream = s
	p.volume_db = db + float(DB.get(key, -7.0)) + linear_to_db(loud)
	p.pitch_scale = maxf(0.1, pitch * luck.randf_range(1.0 - spread, 1.0 + spread))
	if p.is_inside_tree(): p.play()
func pick(yes := false) -> void: play("yes" if yes else "pick", -2.0, 1.0, 0.0)
func hush() -> void: for q: Array in motors: for p: AudioStreamPlayer in q: p.stop()
# The motor and the wheels of one person's kart. many: how many share the speakers.
func drive(i: int, c: RefCounted, dt: float, many: int) -> void:
	var a: AudioStreamPlayer = motors[i][0]
	var b: AudioStreamPlayer = motors[i][1]
	if loud <= 0.0 or not is_inside_tree():
		a.stop()
		b.stop()
		return
	var e := clip("engine%d" % (c.kart + 1))
	if a.stream != e: a.stream = e
	if not a.playing: a.play()
	var u: float = clampf(absf(c.v) / 24.0, 0.0, 1.4)
	a.pitch_scale = lerpf(a.pitch_scale, 0.62 + u * 0.95 + (0.18 if c.boost > 0.0 else 0.0) + (0.12 if c.air else 0.0) + (0.10 if c.gas > 0.0 else 0.0), 1.0 - exp(-9.0 * dt))
	a.volume_db = linear_to_db(loud) - 21.0 + 4.0 * minf(1.0, u) + (2.0 if c.gas > 0.0 else 0.0) - 3.0 * (many - 1)
	var slid: float = c.slides()
	var kind := "skid" if slid > 0.15 else "grass" if c.off and c.v > 4.0 else ""
	if kind == "":
		b.volume_db = maxf(-60.0, b.volume_db - dt * 160.0)
		if b.volume_db < -50.0: b.stop()
	else:
		if b.stream != clip(kind): b.stream = clip(kind)
		if not b.playing: b.play()
		b.pitch_scale = 0.9 + 0.12 * c.tier() + 0.1 * u
		b.volume_db = linear_to_db(loud) - 19.0 - 3.0 * (many - 1) + (linear_to_db(slid) if kind == "skid" else 0.0)
