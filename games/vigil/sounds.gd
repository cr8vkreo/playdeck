extends Node
# What the night sounds like. Near things from where they are, the score underneath.
# play(name, db) sounds at the ear, at(name, where, db, pitch, wait) in the world. A name nobody knows makes no sound and does no harm.
#
# Sound name       When to play it                                              How loud
# bw_side          the first moment of Bellward's move of the same name:        at chest(), 0 dB
# bw_two           at(move_name, chest()) in attack() does all eight.
# bw_three         side, two, three, rush: a rattle of the chain first, so a
# bw_rush          shield can throw them back; one knock for every blow.
# bw_slam          slam, leap, toll, drag: a deep hum first that swells until
# bw_leap          they are due, so a shield cannot. They take the place of
# bw_toll          boss_go for him.
# bw_drag
# bw_glint         0.40 before the third blow of bw_three, with the glint       at chest(), 0 dB
# bw_rouse         phase two, when he strikes the bell in bw_rouse              at chest(), 3 dB
# counter_ready    a blocked blow has opened the guard counter; quiet           play, -10 dB
# counter          the guard counter starts (instead of swing_small)            at you, -5 dB
# counter_hit      the guard counter lands (as well as hit_armour)              at the hit, -2 dB
# stance_low       the stance is nearly gone. hud.gd plays it: do not hook up
# stance_broken    a boss's stance breaks (stagger stays for small foes)        at chest(), 1 dB
const TAKES := {step = 5, step_wet = 4, clank = 4, swing_small = 3, swing_big = 3, hit = 3, hit_armour = 3, block = 3, grunt = 3, husk_go = 3, sold_go = 2, knight_go = 2, boss_go = 2, fall_foe = 2}
const REST := ["husk_wake", "sold_wake", "knight_wake", "boss_bellward", "boss_maren", "boss_king", "fall_boss", "deep", "hurt", "parry", "break", "stagger", "roll", "slip", "drink", "healed", "slam", "splash_big", "fire", "toll", "toll_low", "ember", "cut_water", "vanish", "gate", "lit", "rest", "raise", "got", "got_light", "draw", "lock", "dead", "won", "great", "pick", "yes", "no", "wind", "sea", "fire_loop", "menu", "boss", "boss2", "dawn",
	"bw_side", "bw_two", "bw_three", "bw_rush", "bw_slam", "bw_leap", "bw_toll", "bw_drag", "bw_glint", "bw_rouse", "counter_ready", "counter", "counter_hit", "stance_low", "stance_broken"]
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
var wind := AudioStreamPlayer.new()
var sea := AudioStreamPlayer.new()
var gone := 0.0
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
	for p: AudioStreamPlayer in [wind, sea]:
		p.volume_db = -60.0
		add_child(p)
	wind.stream = clips.get("wind")
	sea.stream = clips.get("sea")
func take(file: String) -> void:
	var path := "res://sfx/" + file + ".ogg"
	var s: AudioStream = AudioStreamOggVorbis.load_from_file(path) if FileAccess.file_exists(path) else null
	if not s and ResourceLoader.exists(path): s = load(path)
	if s:
		if file in ["wind", "sea", "menu", "boss", "boss2", "dawn", "fire_loop"] and "loop" in s: s.loop = true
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
	p.volume_db = -30.0 if t in ["menu", "dawn"] else -14.0
	if p.stream and DisplayServer.get_name() != "headless": p.play()
# Wind in the open, the sea at both ends of the town.
func airs(eye: Vector3, _mode: String) -> void:
	if DisplayServer.get_name() == "headless": return
	var near := clampf(1.0 - minf(absf(eye.z - 14.0) / 40.0, maxf(0.0, -248.0 - eye.z) * 0.0 + maxf(0.0, eye.z + 252.0) / 30.0), 0.0, 1.0)
	wind.volume_db = linear_to_db(maxf(0.0001, loud * 0.30))
	sea.volume_db = linear_to_db(maxf(0.0001, loud * (0.06 + 0.34 * near)))
	for p: AudioStreamPlayer in [wind, sea]: if not p.playing and p.stream and loud > 0.0: p.play()
