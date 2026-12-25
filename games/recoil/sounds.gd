extends Node
# What it sounds like. Far things are heard later than they are seen.
const TAKES := {rifle = 4, smg = 4, pistol = 3, shotgun = 3, sniper = 3, step = 4, steel = 3, wood = 3, dirt = 3, case = 3, hull = 2, whip = 3, flesh = 3, hurt = 2, stab = 2, thunder = 3, moan = 4, claw = 3, drown = 2, splash = 2, crack = 2, zap = 2}
var clips := {}; var pool: Array = []; var places: Array = []; var turn := 0; var spot := 0; var last := {}; var luck := RandomNumberGenerator.new(); var loud := 1.0; var song := 0.5; var later: Array = []; var music := AudioStreamPlayer.new(); var wind := AudioStreamPlayer.new()
func _ready() -> void:
	luck.randomize()
	for f in ["mag_out", "mag_in", "mag_touch", "bolt_back", "bolt_home", "slide_back", "slide_home", "pump_back", "pump_home", "shell_in", "shell_touch", "bolt_up", "bolt_down", "dry", "switch", "cloth", "draw", "grab", "swing", "slide", "butt", "land", "magfall", "hit", "head", "down", "beep", "go", "bad", "done", "pick", "yes", "motor", "wind", "menu", "heart", "sea", "tide", "organ", "lost", "candle", "pulp", "bell_deep", "round", "round_end", "pop", "prize", "prize_take", "prize_end", "coins", "gate", "nail", "lever", "power", "card", "claw_song", "bell", "knife_out", "knife_pull", "gasp", "radio", "tick", "boom", "groan", "crash", "hiss", "horn", "riser", "rain", "train", "siren", "quiet", "loud"]: take(f)
	for k: String in TAKES: for i: int in TAKES[k]: take(k + str(i + 1))
	for i in 26: var p := AudioStreamPlayer.new(); add_child(p); pool.append(p)
	for i in 22: var p := AudioStreamPlayer3D.new(); p.unit_size = 9.0; p.max_db = 3.0; p.attenuation_filter_cutoff_hz = 9000.0; add_child(p); places.append(p)
	add_child(music); add_child(wind); for p: AudioStreamPlayer in [music, wind]: p.finished.connect(func () -> void: if loud > 0.0: p.play())
	music.stream = clips.get("menu"); wind.stream = clips.get("wind")
func take(file: String) -> void:
	var path := "res://sfx/" + file + ".ogg"; var s: AudioStream = AudioStreamOggVorbis.load_from_file(path) if FileAccess.file_exists(path) else null
	if not s and ResourceLoader.exists(path): s = load(path)
	if s: clips[file] = s
func volume(sound: float, song_: float) -> void: loud = sound; song = song_; wind.volume_db = linear_to_db(maxf(0.0001, loud * 0.16)); music.volume_db = linear_to_db(maxf(0.0001, song * 0.34))
func mood(menu: bool) -> void:
	if not is_inside_tree(): return
	if menu and song > 0.0 and music.stream: if not music.playing: music.play()
	if (not menu or song <= 0.0) and music.playing: music.stop()
	if not wind.playing and wind.stream and loud > 0.0: wind.play()
func one(key: String) -> AudioStream:
	var file := key
	if TAKES.has(key):
		var n := luck.randi_range(1, TAKES[key]); if n == last.get(key, 0): n = n % int(TAKES[key]) + 1
		last[key] = n; file = key + str(n)
	return clips.get(file)
func play(key: String, db := 0.0, pitch := 1.0, spread := 0.04) -> void:
	if loud <= 0.0: return
	var s := one(key); if s == null: return
	turn = (turn + 1) % pool.size(); var p: AudioStreamPlayer = pool[turn]; p.stream = s; p.volume_db = db + linear_to_db(loud); p.pitch_scale = pitch * luck.randf_range(1.0 - spread, 1.0 + spread); p.play()
func soon(wait: float, key: String, db := 0.0, pitch := 1.0) -> void: later.append([wait, key, db, pitch, null])
func at(key: String, where: Vector3, from: Vector3, db := 0.0, pitch := 1.0) -> void: later.append([where.distance_to(from) / 340.0, key, db, pitch, where])
func step(dt: float) -> void:
	_keep(dt)
	for q: Array in later:
		q[0] -= dt
		if q[0] <= 0.0:
			if q[4] == null: play(q[1], q[2], q[3])
			elif loud > 0.0: var s := one(q[1]); if s: spot = (spot + 1) % places.size(); var p: AudioStreamPlayer3D = places[spot]; p.global_position = q[4]; p.stream = s; p.volume_db = q[2] + linear_to_db(loud); p.pitch_scale = q[3] * luck.randf_range(0.95, 1.05); p.play()
	later = later.filter(func (q: Array) -> bool: return q[0] > 0.0)
# things that go on: rain, the train, a siren, the music of a story. keep() says how loud each should be from now on.
var kept := {}; var held := false
func keep(key: String, db: float) -> void:
	var p: AudioStreamPlayer = kept.get(key)
	if p == null:
		if db < -60.0 or not clips.has(key): return
		var s: AudioStreamOggVorbis = clips[key]; s.loop = true; p = AudioStreamPlayer.new(); add_child(p); p.stream = s; p.volume_db = -50.0; kept[key] = p
	p.set_meta("to", db)
func tune(key: String) -> void: for k: String in ["quiet", "loud"]: keep(k, -8.0 if k == key else -80.0)
func _keep(dt: float) -> void:
	for k: String in kept:
		var p: AudioStreamPlayer = kept[k]; var part: float = song if k in ["quiet", "loud"] else loud; var to: float = p.get_meta("to"); to = -80.0 if part <= 0.0 else to + linear_to_db(part); p.volume_db = move_toward(p.volume_db, maxf(to, -60.0), dt * (22.0 if k in ["quiet", "loud"] else 60.0)); p.stream_paused = held
		if p.volume_db <= -59.0: if p.playing: p.stop()
		elif not p.playing and not held: p.play()
func pick(yes := false) -> void: play("yes" if yes else "pick", -8.0, 1.0, 0.0)
const HANDS := {knife_out = -7.0, knife_pull = -5.0, mag_out = -5.0, mag_in = -2.0, mag_touch = -8.0, bolt_back = -4.0, bolt_home = -2.0, slide_back = -5.0, slide_home = -2.0, pump_back = -2.0, pump_home = -1.0, shell_in = -4.0, shell_touch = -11.0, bolt_up = -4.0, bolt_down = -3.0, cloth = -15.0, draw = -10.0, grab = -10.0, swing = -4.0}
func hand(key: String) -> void: play(key, HANDS.get(key, -6.0), 1.0, 0.03)
func shot(id: String, left: int) -> void:
	play(id, {rifle = -3.0, smg = -5.0, pistol = -4.0, shotgun = -1.0, sniper = 0.0}[id], 1.0, 0.025); soon(0.19, id, -23.0, 0.80); soon(0.43, id, -29.0, 0.66)
	if left < 6 and id in ["rifle", "smg"]: play("dry", -10.0 + (5 - left) * 1.2, 1.4)      # the magazine rattles when it is nearly empty
