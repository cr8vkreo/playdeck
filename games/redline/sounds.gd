extends Node
# What it sounds like: engines that turn with the speed, tyres, wind, sirens, crashes and the music. Everything in sfx/ was made for this game.
const ONE := ["thump", "knock", "crunch", "smash", "metal", "boom", "whoosh", "light", "shift", "pop", "beep", "go", "pick", "yes", "no", "gain", "felled", "warn", "radio", "yelp", "glass", "crush", "roll", "rumble", "rock", "prop", "skid", "horn", "bell", "creak", "splash", "gust", "gate", "link", "bank"]; const LOOPS := ["low", "high", "vee", "squeal", "wind", "scrape", "burn", "siren", "rain"]; const SONGS := ["song_race", "song_chase", "song_menu"]
const DB := {prop = 0.0, skid = -8.0, thump = -6.0, knock = -8.0, crunch = -5.0, smash = -2.0, metal = -2.0, boom = 0.0, whoosh = -11.0, light = -8.0, shift = -15.0, pop = -14.0, beep = -8.0, go = -6.0, gain = -10.0, felled = -3.0, warn = -11.0, radio = -16.0, yelp = -14.0, glass = -9.0, crush = -2.0, roll = -4.0, rumble = -5.0, rock = -4.0, horn = -8.0, bell = -11.0, creak = -11.0, splash = -7.0, gust = -9.0, gate = -9.0, link = -13.0, bank = -7.0}
var clips := {}; var pool: Array = []; var turn := 0; var luck := RandomNumberGenerator.new(); var loud := 0.9; var song := 0.5; var music := AudioStreamPlayer.new(); var now := ""; var duck := 0.0; var run := {}; var gear := 1; var rpm := 0.3; var cut := 0.0
func _ready() -> void:
	luck.randomize(); for f: String in ONE + LOOPS + SONGS: take(f)
	for i in 14: var p := AudioStreamPlayer.new(); add_child(p); pool.append(p)
	for n: Array in [["low", "low"], ["high", "high"], ["squeal", "squeal"], ["wind", "wind"], ["scrape", "scrape"], ["kerb", "scrape"], ["burn", "burn"], ["siren", "siren"], ["siren2", "siren"], ["rain", "rain"], ["o0", "high"], ["o1", "high"], ["o2", "vee"]]: var p := AudioStreamPlayer.new(); p.stream = clips.get(n[1]); p.volume_db = -80.0; add_child(p); run[n[0]] = {p = p, v = 0.0}
	add_child(music)
func take(file: String) -> void:
	var path := "res://sfx/" + file + ".ogg"; var s: AudioStream = AudioStreamOggVorbis.load_from_file(path) if FileAccess.file_exists(path) else null
	if s == null and ResourceLoader.exists(path): s = load(path)
	if s: clips[file] = s; if s is AudioStreamOggVorbis: s.loop = file in LOOPS or file in SONGS
func volume(a: float, b: float) -> void:
	loud = a; song = b; if song <= 0.0: music.stop()
	elif now != "" and is_inside_tree() and not music.playing: music.play()
func tune(f: String) -> void:
	if f == now: return
	now = f; music.stop(); music.stream = clips.get(f); if f != "" and song > 0.0 and music.stream and is_inside_tree(): music.play()
func play(key: String, db := 0.0, pitch := 1.0, spread := 0.05) -> void:
	var s: AudioStream = clips.get(key); if s == null or loud <= 0.0: return
	turn = (turn + 1) % pool.size(); var p: AudioStreamPlayer = pool[turn]; p.stream = s; p.volume_db = db + float(DB.get(key, -9.0)) + linear_to_db(loud); p.pitch_scale = maxf(0.1, pitch * luck.randf_range(1.0 - spread, 1.0 + spread)); if p.is_inside_tree(): p.play()
func pick(yes := false) -> void: play("yes" if yes else "pick", -4.0, 1.0, 0.0)
func keep(n: String, v: float, pitch := 1.0, dt := 0.016) -> void:
	if not is_finite(v) or not is_finite(pitch): v = 0.0; pitch = 1.0
	var r: Dictionary = run[n]; r.v = lerpf(r.v, clampf(v, 0.0, 1.2) * loud, 1.0 - exp(-dt * 16.0)); var p: AudioStreamPlayer = r.p
	if r.v < 0.004:
		if p.playing: p.stop()
		return
	p.volume_db = linear_to_db(r.v); p.pitch_scale = clampf(pitch, 0.1, 4.0); if not p.playing and p.is_inside_tree(): p.play(luck.randf() * 0.8)
func quiet(dt: float) -> void: for n: String in run: keep(n, 0.0, run[n].p.pitch_scale, dt)
func beat(dt: float, soft: bool) -> void: duck = maxf(0.0, duck - dt); music.volume_db = linear_to_db(maxf(0.0001, song * 0.40 * (0.35 if duck > 0.0 else 0.5 if soft else 1.0)))
func voice(id: String) -> void: var s: AudioStream = clips.get("vee" if id in ["halo", "wasp"] else "high"); var p: AudioStreamPlayer = run.high.p; if p.stream != s: p.stream = s
func drive(race: Node3D, dt: float, slow: float) -> void:
	var c: RefCounted = race.ear if race.ear else race.me; var road: RefCounted = race.road
	if c.gear != gear:
		if c.wrecked <= 0.0 and race.go > 0.0: play("shift", 0.0, 1.0); if c.gear < gear and c.rpm > 0.6: play("pop", -5.0)
		if c.gear > gear: cut = 0.11
		gear = c.gear
	cut = maxf(0.0, cut - dt); rpm = lerpf(rpm, c.rpm + (0.10 if c.air else 0.0), 1.0 - exp(-dt * 20.0)); var on: float = 0.50 + 0.50 * c.gas; if cut > 0.0: on *= 0.45
	if c.tcs_on > 0.0 and not c.slide and fmod(race.show_t, 0.09) < 0.045: on *= 0.6
	var alive := 1.0 if c.wrecked <= 0.0 else 0.0; var hollow := 1.18 if road.inside(c.s) else 1.0; keep("low", alive * on * 0.42 * clampf(1.35 - rpm, 0.15, 1.0) * hollow, (0.55 + rpm * 1.25) * slow, dt); keep("high", alive * on * 0.40 * clampf(rpm * 1.5 - 0.35, 0.05, 1.0) * hollow, (0.42 + rpm * 0.88) * slow, dt)
	var slide: float = clampf(c.sing * 0.62 + c.skid * 0.75, 0.0, 1.15) if not c.air else 0.0; keep("kerb", alive * c.gutter * clampf(c.v / 30.0, 0.0, 1.0) * 0.30, 0.55 + c.v / 110.0, dt)
	if race.guest and race.guest.wrecked <= 0.0: slide = maxf(slide, clampf(race.guest.skid, 0.0, 1.0) * 1.0 / (1.0 + absf(race.road.gap(c.s, race.guest.s)) * 0.07))          # the other one squeals too
	if race.them and race.wire == null and race.them.wrecked <= 0.0: slide = maxf(slide, clampf(race.them.sing * 0.62 + race.them.skid * 0.75, 0.0, 1.0))
	keep("squeal", alive * slide * 0.30 * (0.55 if race.world.look.wet > 0.5 else 1.0), (0.80 + 0.16 * clampf(c.v / 70.0, 0.0, 1.0) + c.skid * 0.12) * slow, dt); keep("wind", clampf(c.v / 90.0, 0.0, 1.2) * 0.26, (0.7 + c.v / 150.0) * slow, dt); keep("scrape", 0.45 if c.scrape > 0.3 and c.v > 6.0 and alive > 0.0 else 0.0, (0.8 + c.v / 200.0) * slow, dt); keep("burn", alive * [0.0, 0.34, 0.55][c.burn], ([1.0, 1.0, 1.25][c.burn]) * slow, dt); keep("rain", 0.05 if race.world.look.wet > 0.5 and not road.inside(c.s) else 0.0, 1.0, dt)
	var all: Array = []; for o: RefCounted in race.racers + race.cops: if o != c and o.wrecked <= 0.0: var q: float = absf(road.gap(c.s, o.s)) if race.them == null or race.wire else 9.0; if q < 60.0: all.append([q, o])          # with two at the wheel you hear both
	all.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0]); for i in 3:
		if i < all.size(): var o: RefCounted = all[i][1]; keep("o%d" % i, 0.20 / (1.0 + all[i][0] * 0.10), (0.42 + clampf(o.rpm, 0.2, 1.05) * 0.84) * (1.0 + clampf((o.v - c.v) * signf(-road.gap(c.s, o.s)) / 340.0, -0.2, 0.2)) * slow * [0.96, 1.05, 0.9][i], dt)
		else: keep("o%d" % i, 0.0, 1.0, dt)
	var n := 0; if (race.hunt and race.hunt.siren or race.duo and race.duo.siren) and c.wrecked <= 0.0: keep("siren", 0.15 if race.duo == null else 0.17 / (1.0 + absf(race.duo.gap()) * (0.02 if race.wire and c != race.me else 0.0)), 0.97 * slow, dt); n = 1
	for o: RefCounted in race.cops:
		if o.frozen or o.wrecked > 0.0 or n > 1: continue
		var q: float = absf(road.gap(c.s, o.s)); if q < 260.0: keep(["siren", "siren2"][n], 0.26 / (1.0 + q * 0.022), ([1.0, 1.13][n] + clampf((o.v - c.v) * signf(-road.gap(c.s, o.s)) / 300.0, -0.15, 0.15)) * slow, dt); n += 1
	for i in range(n, 2): keep(["siren", "siren2"][i], 0.0, 1.0, dt)
