extends Node
# What it sounds like. Everything in sfx/ was made for this game.
const ONE := ["jump", "hover", "land", "wall", "spin", "slam", "button", "gold", "present", "knock", "crack", "crumble", "flip", "head", "bonk", "pop", "ouch", "patch", "free", "spring", "switch", "key", "open", "half", "lift", "throw", "yarn", "puff", "poke", "clang", "steam", "again", "boom", "tick", "dice", "hop", "plus", "minus", "spool", "beep", "go", "pick", "yes", "no", "put", "wipe", "finish", "win", "lose"]
const TAKES := {"step": 3, "break": 2, "squash": 2}
const SONGS := {meadow = "day", snow = "day", canyon = "dusk", night = "dusk", party = "party", menu = "day"}
const DB := {jump = -13.0, hover = -13.0, land = -13.0, button = -11.0, wall = -12.0, spin = -12.0, slam = -5.0, squash = -6.0, pop = -5.0, gold = -5.0, finish = -3.0, win = -3.0, puff = -13.0, yarn = -9.0, crack = -12.0, step = -24.0, put = -12.0, wipe = -14.0, tick = -9.0, poke = -13.0}
var clips := {}; var pool: Array = []; var turn := 0; var last := {}; var luck := RandomNumberGenerator.new(); var loud := 0.9; var song := 0.5; var music := AudioStreamPlayer.new(); var now := ""; var streak := 0; var since := 9.0; var duck := 0.0
func _ready() -> void:
	luck.randomize(); for f: String in ONE + ["day", "dusk", "party"]: take(f)
	for q: String in TAKES: for i: int in TAKES[q]: take(q + str(i + 1))
	for i in 18: var p := AudioStreamPlayer.new(); add_child(p); pool.append(p)
	add_child(music); music.finished.connect(func () -> void: if song > 0.0 and now != "": music.play())
func take(file: String) -> void:
	var path := "res://sfx/" + file + ".ogg"; var s: AudioStream = AudioStreamOggVorbis.load_from_file(path) if FileAccess.file_exists(path) else null
	if not s and ResourceLoader.exists(path): s = load(path)
	if s: clips[file] = s; if file in ["day", "dusk", "party"] and s is AudioStreamOggVorbis: s.loop = true
func volume(sound: float, song_: float) -> void:
	loud = sound; song = song_
	if song <= 0.0: music.stop()
	elif now != "" and is_inside_tree() and not music.playing: music.play()
func tune(theme: String) -> void:
	var f: String = SONGS.get(theme, ""); if f == now: return
	now = f; music.stop(); music.stream = clips.get(f); if f != "" and song > 0.0 and music.stream and is_inside_tree(): music.play()
func step(dt: float, soft := false) -> void: since += dt; duck = maxf(0.0, duck - dt); music.volume_db = linear_to_db(maxf(0.0001, song * 0.42 * (0.35 if duck > 0.0 else 0.5 if soft else 1.0)))
func play(key: String, db := 0.0, pitch := 1.0, spread := 0.04) -> void:
	if loud <= 0.0: return
	var file := key
	if TAKES.has(key):
		var n := luck.randi_range(1, TAKES[key]); if n == last.get(key, 0): n = n % int(TAKES[key]) + 1
		last[key] = n; file = key + str(n)
	var s: AudioStream = clips.get(file); if s == null: return
	turn = (turn + 1) % pool.size(); var p: AudioStreamPlayer = pool[turn]; p.stream = s; p.volume_db = db + float(DB.get(key, -7.0)) + linear_to_db(loud); p.pitch_scale = maxf(0.1, pitch * luck.randf_range(1.0 - spread, 1.0 + spread)); if p.is_inside_tree(): p.play()
func pick(yes := false) -> void: play("yes" if yes else "pick", -2.0, 1.0, 0.0)
# What the level calls out.
func cue(k: String, more: Variant) -> void:
	match k:
		"button": streak = streak + 1 if since < 0.6 else 0; since = 0.0; play("button", 0.0, pow(2.0, [0, 2, 4, 5, 7, 9, 11, 12][mini(streak, 7)] / 12.0), 0.0)
		"land": if more > 7.0: play("land", clampf((more - 16.0) * 0.5, -6.0, 3.0))
		"squash": play("squash", 0.0, 0.8 if more is String and more == "cushion" else 1.0)
		"finish": duck = 2.6; play("finish", 0.0, 1.0, 0.0)
		"turn": play("puff", -5.0, 1.4)
		_: play(k)
