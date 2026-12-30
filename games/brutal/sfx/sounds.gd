extends Node
# Everything that is heard. It listens to the fight and never changes it.
#   var ears := preload("res://sfx/sounds.gd").new(); add_child(ears)
#   ears.play(sim.events)            every tick, after sim.step()      (or ears.event(e) for each one: the same)
#                                    With event(e) alone also call ears.play([]) once a tick: the finisher counts its ticks there.
#   ears.set_up(sim)                 at the start of a match: who is who, and which round is the last
#   ears.volume(sound, music, voice) 0.0 to 1.0 each                    (ui/menu.gd calls it by itself when it is given the ears)
#   ears.page("move")                menus: move yes no page wrong done stamp
#   ears.hush()                      stops everything that still rings (leaving a match)
# A hit is three layers: snap (the skin), body (the meat), low (the weight), and on top the sound tag of the move (moves/*.json).
# Files <name>1.ogg, <name>2.ogg ... are takes of one sound: never the same take twice running, and the pitch always moves a little.
# Music: when there is a file sfx/music.ogg it plays as a loop. There is none yet.
const HERE := "res://sfx/"
const VOICES := 26
# family, dB, pitch                 light, medium, heavy, special, super
const HITS := [[["snap", -5.0, 1.12], ["body_l", -5.0, 1.1]], [["snap", -4.0, 1.0], ["body_l", -2.0, 0.94], ["low1", -9.0, 1.1]],
	[["crack", -4.0, 0.95], ["body_h", 0.0, 0.92], ["low2", -4.0, 1.0]], [["crack", -5.0, 1.05], ["body_h", -1.0, 0.98], ["low2", -5.0, 1.05]],
	[["crack", -4.0, 0.85], ["body_h", 0.0, 0.86], ["low3", -3.0, 1.0]]]
# What the sound tags in the move files add. A tag nobody has written down here is simply not heard.
const TAGS := {swing_l = [["swing_l", -11.0, 1.0]], swing_m = [["swing_m", -9.0, 1.0]], swing_h = [["swing_h", -6.0, 1.0]], whip = [["whip", -6.0, 1.0]],
	blade_l = [["blade", -8.0, 1.35], ["steel", -15.0, 1.2]], blade_h = [["blade", -5.0, 0.95], ["swing_m", -10.0, 0.9]], hit_l = [], hit_m = [], hit_h = [],
	bell_h = [["bell", -6.0, 0.8]], stomp = [["stone", -2.0, 0.8], ["low3", -4.0, 0.9]], slam = [["stone", -2.0, 0.9], ["low3", -3.0, 0.85]], grab = [["grab", -1.0, 0.85], ["cloth", -6.0, 0.9]],
	charge = [["roar", -4.0, 0.95], ["swing_h", -6.0, 0.75]], roar = [["roar", -2.0, 1.1]], rod_plant = [["bell_s", -5.0, 1.15], ["stone", -5.0, 1.1]],
	thunder = [["zap", -5.0, 0.9], ["thunder", -1.0, 0.9]], fire_throw = [["fire", -5.0, 1.25], ["steel", -12.0, 1.4]], fire_hit = [["burst", -5.0, 1.1]],
	fire_burst = [["burst", -2.0, 0.9]], fire_rise = [["fire_long", -4.0, 1.15]], wheel = [["fire", -6.0, 1.0], ["steel", -11.0, 1.1]], vanish = [["smoke", -3.0, 1.1], ["fire", -11.0, 1.5]], super_flash = []}
const PAGE := {move = -14.0, yes = -5.0, no = -9.0, page = -8.0, wrong = -10.0, done = -6.0, stamp = -2.0}
const APART := 34                     # one family is not started again within so many milliseconds
var takes := {}                       # family -> its files
var last := {}                        # family -> [take, when]
var pool: Array[AudioStreamPlayer] = []
var turn := 0
var loud := 0.8; var song := 0.5; var speech := 0.8
var talk := AudioStreamPlayer.new(); var music := AudioStreamPlayer.new()
var sim: RefCounted
var luck := RandomNumberGenerator.new()          # its own numbers: the fight must not feel them
var low_at := [-9999, -9999]; var beat := 0
var ending := -1; var ender := 0          # ticks into a finisher, and who does it

func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	for i in VOICES: pool.append(AudioStreamPlayer.new()); add_child(pool[i])
	add_child(talk); add_child(music)
	for tail in ["", "1", "2", "3", "4", "5"]:
		for f: String in names():
			var s := take(f + tail)
			if s: takes.get_or_add(f, []).append(s)
	var m := take("music")
	if m: m.loop = true; music.stream = m
	volume(loud, song, speech)
static func names() -> Array:
	return ["snap", "crack", "body_l", "body_h", "wet", "low", "low1", "low2", "low3", "guard", "guard_h", "swing_l", "swing_m", "swing_h", "whip", "blade", "steel", "bell", "bell_s", "zap", "thunder",
		"fire", "fire_long", "burst", "smoke", "roar", "glass", "shard", "stone", "fall", "step", "grab", "cloth", "super_flash", "super_hit", "outbreak", "ko", "bar", "heart",
		"move", "yes", "no", "page", "wrong", "done", "stamp", "say_round1", "say_round2", "say_round3", "say_round4", "say_round5", "say_final", "say_fight", "say_time", "say_tie", "say_combo", "say_flawless", "say_winner", "say_choose"]
func take(file: String) -> AudioStreamOggVorbis:
	var path := HERE + file + ".ogg"
	if FileAccess.file_exists(path): return AudioStreamOggVorbis.load_from_file(path)
	return load(path) if ResourceLoader.exists(path) else null

func set_up(fight: RefCounted) -> void: sim = fight; ending = -1; hush()
func volume(sound: float, music_ := song, voice := speech) -> void:
	loud = sound; song = music_; speech = voice
	music.volume_db = linear_to_db(maxf(0.0001, song * 0.5)); talk.volume_db = linear_to_db(maxf(0.0001, speech))
	if not is_inside_tree() or not music.stream: return
	if song > 0.0 and not music.playing: music.play()
	elif song <= 0.0: music.stop()
func hush() -> void:
	for p in pool: p.stop()
	talk.stop()

# One sound. db: louder or quieter, pitch 1 = as recorded, stray: how far the pitch may wander.
func make(family: String, db := 0.0, pitch := 1.0, stray := 0.06) -> void:
	if loud <= 0.0 or not takes.has(family): return
	var now := Time.get_ticks_msec(); var was: Array = last.get(family, [-1, -9999])
	if now - was[1] < APART: return
	var list: Array = takes[family]; var n := luck.randi_range(0, list.size() - 1)
	if n == was[0] and list.size() > 1: n = (n + luck.randi_range(1, list.size() - 1)) % list.size()
	last[family] = [n, now]
	for i in VOICES:                  # a free one, else the oldest
		turn = (turn + 1) % VOICES
		if not pool[turn].playing: break
	var p := pool[turn]; p.stream = list[n]; p.pitch_scale = clampf(pitch * luck.randf_range(1.0 - stray, 1.0 + stray), 0.2, 4.0)
	p.volume_db = db + luck.randf_range(-1.0, 0.5) + linear_to_db(loud); p.play()
func several(list: Array, db := 0.0, pitch := 1.0) -> void: for q: Array in list: make(q[0], q[1] + db, q[2] * pitch)
func say(what: String) -> void:
	if speech <= 0.0 or not takes.has("say_" + what): return
	talk.stream = takes["say_" + what][0]; talk.play()
func page(what: String) -> void: make(what, PAGE.get(what, -8.0), 1.0, 0.04)

func play(events: Array) -> void:
	if ending >= 0:          # the great blow of a finisher: DESIGN.md section 7
		ending += 1
		if ending == (190 if big(ender) else 170):
			make("body_h", 3.0, 0.6); make("low3", 0.0, 0.7); make("ko", 0.0, 0.75)
			if big(ender): make("bell", 0.0, 0.5)
			else: make("fire_long", 0.0, 0.8)
		elif ending > 300: ending = -1
	for e: Dictionary in events: event(e)
func big(who: int) -> bool: return sim != null and who in [0, 1] and sim.p[who].id == "thunder"
func event(e: Dictionary) -> void:
	var weight := 0.82 if big(e.get("who", -1)) else 1.0          # the giant sounds heavier in everything he does
	match e.kind:
		"hit": hit(e)
		"armor": make("guard", -3.0, 0.7); make("body_h", -4.0, 0.8); make("bell_s", -8.0, 0.8)
		"block":
			make("guard", [-6.0, -4.0, -3.0, -3.0, -2.0][clampi(e.level, 0, 4)], [1.2, 1.05, 0.9, 0.9, 0.8][clampi(e.level, 0, 4)])
			if e.level >= 2: make("guard_h", -4.0, 0.9)
		"active": several(TAGS.get(e.get("sound", ""), []))
		"launch": make("swing_h", -2.0, 1.25); make("low3", -4.0, 1.25)
		"wall": make("glass", 0.0, 0.8); make("shard", -3.0, 0.9); make("low3", -3.0, 1.1)
		"ground": make("stone", -1.0, 0.95); make("low3", -3.0, 0.95)
		"otg": make("cloth", -5.0, 1.0); make("stone", -9.0, 1.3)
		"down": make("fall", 0.0 if e.get("hard", false) else -3.0, weight); make("low1", -7.0, weight)
		"clash": make("steel", -2.0, 0.9); make("burst", -6.0, 1.3)
		"shot_end": if not e.get("hit", false): make("smoke", -12.0, 1.5)
		"teleport": make("smoke", -2.0, 1.2); make("swing_m", -7.0, 1.4)
		"jump": make("cloth", -9.0, weight); if e.get("super", false): make("swing_h", -7.0, 1.3)
		"dash": make("step", -7.0, weight); make("swing_m", -13.0, 0.8 * weight)
		"land": make("step", -6.0, weight); if weight < 1.0: make("low1", -13.0, 0.8)
		"tech": make("cloth", -5.0, 1.3); make("swing_l", -9.0, 1.2)
		"throw_tech": make("guard", 0.0, 1.35); make("steel", -5.0, 0.8)
		"push_block": make("guard_h", 0.0, 0.8); make("swing_h", -4.0, 1.4)
		"meter": if e.get("bars", 0) > 0 and e.get("amount", 0) < e.bars * 1000 + 300: make("bar", -12.0, 0.8 + 0.09 * e.bars, 0.0)
		"super": make("super_flash", 0.0, 1.0 if e.level < 2 else 0.8, 0.0); make("super_hit", -3.0, 1.0 if e.level < 2 else 0.8); several(TAGS.thunder if big(e.who) else TAGS.fire_burst, -4.0)
		"outbreak": make("outbreak", 0.0, 1.0 if e.get("type", "") == "burst" else 0.8); make("low3", -2.0, 0.8)
		"round":
			if sim and e.number > 1 and sim.p[0].wins == sim.sys.round.wins_needed - 1 and sim.p[1].wins == sim.p[0].wins: say("final")
			else: say("round%d" % clampi(e.number, 1, 5))
		"fight": say("fight"); make("stamp", 0.0, 0.8)
		"ko": make("ko", 2.0, 0.9, 0.0); make("body_h", 2.0, 0.65); make("glass", -4.0, 0.55); make("wet", -4.0, 0.8)
		"finisher": ending = 0; ender = e.who; make("roar", -3.0, 0.7); make("low3", -4.0, 0.7)
		"time": say("time"); make("bell_s", -2.0, 0.8)
		"round_end":
			if e.winner < 0: say("tie")
			elif e.get("perfect", false): say("flawless")
		"match_end": if e.winner >= 0: say("winner")

func hit(e: Dictionary) -> void:
	var n := clampi(e.level, 0, 4); var now := Time.get_ticks_msec()
	# A long combo climbs a little, so that it is heard to go somewhere. Many quick blows are each quieter.
	var climb := 1.0 + minf(e.combo, 24.0) * 0.009; var crowd := -3.0 if now - low_at[0] < 110 else 0.0
	low_at[0] = now
	for q: Array in HITS[n]:
		var low: bool = q[0].begins_with("low")
		if low and now - low_at[1] < 90: continue          # low notes on top of each other turn to mud
		if low: low_at[1] = now
		make(q[0], q[1] + crowd, q[2] * (1.0 if low else climb))
	if e.get("counter", false): make("glass", -7.0, 1.3); make("crack", 0.0, 0.8)
	several(TAGS.get(e.get("sound", ""), []), crowd)

# The heart of somebody who is nearly beaten: call it every tick from the display (ui/hud.gd does).
func pulse(on: bool) -> void:
	beat = beat + 1 if on else 0
	if beat % 62 == 1: make("heart", -13.0, 1.0, 0.0)
