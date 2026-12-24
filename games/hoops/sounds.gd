extends Node
# What the court sounds like. Several takes of everything.
const TAKES := {bounce = 5, rim = 4, glass = 3, net = 4, fence = 2, slam = 3, catch = 3, step = 4, squeak = 2}
const VOICE := {vale = ["c", 1.05], mori = ["c", 1.10], monroe = ["f", 1.0], cruz = ["a", 1.04], crowe = ["a", 0.98], osei = ["b", 0.98], reyes = ["c", 0.96], duarte = ["a", 0.94], booker = ["b", 0.86], stahl = ["b", 0.82]}
var clips := {}; var pool: Array = []; var music := AudioStreamPlayer.new(); var turn := 0; var last := {}; var luck := RandomNumberGenerator.new(); var loud := 1.0; var song := 0.5; var on := ""; var quiet := {}
func _ready():
	for key in TAKES: for i in TAKES[key]: take(key + str(i + 1))
	for s in ["a", "b", "c", "f"]: for k in ["e1", "e2", "e3", "h1", "h2"]: take(s + "_" + k)
	for one in ["green", "dark", "bright", "buzz", "tick", "snap", "swish", "tap", "pick", "menu", "street1", "street2"]: take(one)
	for i in 22: var p := AudioStreamPlayer.new(); add_child(p); pool.append(p)
	add_child(music); music.finished.connect(func (): if on.begins_with("street"): tune("street2" if on == "street1" else "street1"))
func take(file: String):
	var path := "res://sfx/" + file + ".ogg"; var s = AudioStreamOggVorbis.load_from_file(path) if FileAccess.file_exists(path) else null
	if not s and ResourceLoader.exists(path): s = load(path)
	if s: clips[file] = s
func volume(sound: float, song_: float):
	loud = sound; song = song_; music.volume_db = linear_to_db(maxf(0.0001, song * 0.42))
	if song <= 0.0: music.stop()
	elif not music.playing and on != "" and music.stream: music.play()
func tune(which: String):
	if on == which and music.playing: return
	on = which; music.stream = clips.get(which)
	if music.stream == null: return
	music.stream.loop = which == "menu"
	if song > 0.0: music.play()
func play(key: String, db := 0.0, pitch := 1.0, spread := 0.05):
	if loud <= 0.0: return
	var file := key
	if TAKES.has(key):
		var n := luck.randi_range(1, TAKES[key])
		if n == last.get(key, 0): n = n % TAKES[key] + 1
		last[key] = n; file = key + str(n)
	if not clips.has(file): return
	turn = (turn + 1) % pool.size(); var p: AudioStreamPlayer = pool[turn]; p.stream = clips[file]; p.volume_db = db + linear_to_db(loud); p.pitch_scale = maxf(0.05, pitch * luck.randf_range(1.0 - spread, 1.0 + spread)); p.play()
func voice(b, kind: String, db := -9.0):
	var now := Time.get_ticks_msec(); if now < quiet.get(b.seat, 0): return
	quiet[b.seat] = now + 700; var w: Array = VOICE[b.id]; play(w[0] + "_" + kind + str(luck.randi_range(1, 3 if kind == "e" else 2)), db, w[1])
func note(e: Dictionary, w):
	var b = w.men[e.seat] if e.has("seat") and e.seat >= 0 else null
	match e.kind:
		"thud": play("bounce", clampf(-13.0 + e.power * 1.6, -14.0, -1.0), 1.0)
		"clank": play("rim", clampf(-11.0 + e.power * 1.9, -12.0, 1.0))
		"glass": play("glass", clampf(-9.0 + e.power * 1.2, -10.0, 0.0))
		"net": play("net", 1.0, 1.0)
		"fence": play("fence", -4.0)
		"slam": play("slam", 3.0); voice(b, "e", -3.0)
		"release":
			play("tap", -14.0, 1.4); if e.green: play("green", -3.0, 1.0, 0.0)
		"catch", "pickup", "board": play("catch", -5.0)
		"strip": play("catch", 0.0, 1.2); play("swish", -12.0, 1.4)
		"block": play("catch", 3.0, 0.75); play("glass", -5.0, 1.3); voice(w.men[e.seat], "e", -5.0)
		"pass", "lob": play("catch", -11.0, 1.35)
		"switch": play("catch", -15.0, 1.25); play("step", -15.0, 1.1)
		"handle": play("squeak", -17.0, 1.1) if luck.randf() < 0.5 else play("step", -13.0)
		"leap": play("step", -8.0, 0.9); if b and b.state == "shot" and b.shot.get("kind", "") == "dunk": voice(b, "e", -7.0)
		"land": play("step", -5.0, 0.8)
		"bump": play("step", -9.0, 0.6); if e.power > 4.5: voice(w.men[e.on], "h", -12.0)
		"ankles": play("squeak", -5.0, 0.9); if e.big: play("snap", 0.0); voice(w.men[e.on], "h", -5.0)
		"lights": play("dark", 3.0, 1.0, 0.0)
		"lights_on", "snuffed": play("bright", -5.0, 1.0, 0.0)
		"over", "dead", "clock": play("buzz", -11.0, 1.0, 0.0)
func pick(high := false): play("pick", -9.0, 1.3 if high else 1.0)
