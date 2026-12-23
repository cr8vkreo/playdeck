extends Node
# What a fight sounds like. Recordings from sfx/, several takes of each.
const TAKES := {light = 4, jab = 3, cross = 3, heavy = 4, body = 2, guard = 3, drop = 3, ko = 2, step = 4, squeak = 2, swing = 5}
const VOICE := {kite = ["c", 1.12], brick = ["b", 0.86], sable = ["a", 1.02], juno = ["f", 1.10], pepper = ["f", 0.94], mako = ["b", 0.98], wren = ["c", 0.98], pip = ["f", 1.75]}
var clips := {}
var pool: Array = []
var music := AudioStreamPlayer.new()
var turn := 0
var last := {}
var luck := RandomNumberGenerator.new()
var loud := 1.0
var quiet_until := {}

func _ready():
	for key in TAKES:
		for i in TAKES[key]: take(key + str(i + 1))
	for s in ["a", "b", "c", "f"]:
		for k in ["e1", "e2", "e3", "h1", "h2", "h3", "d1"]: take(s + "_" + k)
	for one in ["swish", "tap", "pick", "music"]: take(one)
	for i in 18:
		var p := AudioStreamPlayer.new()
		add_child(p)
		pool.append(p)
	add_child(music)
	if clips.has("music"):
		clips.music.loop = true
		music.stream = clips.music

func take(file: String):
	var path := "res://sfx/" + file + ".ogg"
	var s = AudioStreamOggVorbis.load_from_file(path) if FileAccess.file_exists(path) else null
	if not s and ResourceLoader.exists(path): s = load(path)
	if s: clips[file] = s

func volume(sound: float, song: float):
	loud = sound
	music.volume_db = linear_to_db(maxf(0.0001, song * 0.5))
	if song > 0.0 and not music.playing and music.stream: music.play()
	elif song <= 0.0: music.stop()

func play(key: String, db := 0.0, pitch := 1.0, pan_at := 0.0):
	if loud <= 0.0: return
	var file := key
	if TAKES.has(key):
		var n := luck.randi_range(1, TAKES[key])
		if n == last.get(key, 0): n = n % TAKES[key] + 1
		last[key] = n
		file = key + str(n)
	if not clips.has(file): return
	turn = (turn + 1) % pool.size()
	var p: AudioStreamPlayer = pool[turn]
	p.stream = clips[file]
	p.volume_db = db + linear_to_db(loud)
	p.pitch_scale = maxf(0.05, pitch * luck.randf_range(0.95, 1.05))
	p.play()

func voice(f, kind: String, db := -4.0):
	# One breath at a time.
	var now := Time.get_ticks_msec()
	if now < quiet_until.get(f.seat, 0): return
	quiet_until[f.seat] = now + 420
	var who: Array = VOICE[f.kit.id]
	play(who[0] + "_" + kind + ("1" if kind == "d" else str(luck.randi_range(1, 3))), db, who[1])

func take_event(e: Dictionary, w):
	var f = w.fighters[e.seat] if e.has("seat") and e.seat >= 0 and e.seat < w.fighters.size() else null
	match e.kind:
		"hit":
			var d: float = e.power
			match e.fx:
				"slash": play("swish", 0.0, 1.5); play("cross" if d > 9 else "jab", -2.0, 1.15)
				"fire": play("heavy", 0.0, 0.85); play("body", -3.0, 0.7)
				"zap", "soft": play("light", -1.0, 1.4)
				_: play("heavy" if d >= 14 else "cross" if d >= 8 else "jab" if d >= 5 else "light", 1.0 if d >= 14 else -1.0)
			if d >= 14: play("body", -2.0, 0.8)
			if e.has("on") and d >= 8 and luck.randf() < 0.7: voice(w.fighters[e.on], "h")
		"guarded": play("guard", -3.0)
		"power": play("tap", 2.0, 1.6); play("guard", -2.0, 1.5)
		"clank": play("guard", 0.0, 1.8); play("tap", 0.0, 0.8)
		"reflect": play("tap", 2.0, 2.0)
		"armor": play("guard", 0.0, 0.7)
		"swing":
			play("swing", clampf(-13.0 + e.power * 6.0, -13.0, -2.0), clampf(1.35 - e.power * 0.25, 0.7, 1.4))
			if e.power >= 1.3 and f and luck.randf() < 0.6: voice(f, "e", -7.0)
		"jump", "hop": play("swish", -14.0, 1.2); play("step", -12.0)
		"jump2": play("swish", -8.0, 1.5)
		"land": play("step", -8.0, 0.8 if f and f.kit.id in ["brick", "mako"] else 1.0)
		"step": play("step", -12.0)
		"dash": play("squeak", -17.0, 1.2); play("step", -10.0)
		"skid": play("squeak", -13.0)
		"dodge", "roll": play("swish", -9.0, 0.9)
		"grab": play("tap", -6.0, 0.8)
		"throw": play("swing", -3.0, 0.8); play("body", -5.0)
		"slam": play("drop", -3.0)
		"quake": play("drop", 2.0, 0.6); play("heavy", 0.0, 0.6)
		"boom": play("heavy", 0.0, 0.7)
		"break": play("ko", 0.0, 1.5)
		"launch":
			if e.power > 130.0: play("swish", -2.0, 0.6)
		"boom_small": play("heavy", -3.0, 1.0); play("swish", -3.0, 0.7)
		"absorb": play("pick", -2.0, 1.9); play("swish", -8.0, 1.8)
		"snap": play("guard", 1.0, 1.4); play("tap", 2.0, 0.9)
		"charge": play("pick", -4.0, 1.5)
		"streak", "burst": play("swish", -1.0, 1.8); play("light", -4.0, 1.7)
		"fire": play("light" if e.shot == "dart" else "swish", -7.0, 1.9 if e.shot == "dart" else 1.2)
		"vanish", "appear": play("swish", -5.0, 2.0)
		"ledge": play("tap", -6.0)
		"tech_hit": play("step", -3.0, 1.3)
		"ko": play("ko", 3.0, 0.75); play("drop", 2.0, 0.5); if f: voice(f, "d", 0.0)

func pick(high := false): play("pick", -9.0, 1.3 if high else 1.0)
