extends Node
# Everything that is heard. It listens to ring.events (play/EVENTS.md) and changes nothing. A blow is built of layers: the edge, the body, the weight. Files name1, name2 ... are
# takes of one sound: never the same twice running, and pitch and loudness always move a little. Each line below: [sound, decibel, pitch].
const Settings := preload("../ui/settings.gd")
const HERE := "res://sfx/"
const FAMILIES := ["hit", "hit_armour", "block", "clank", "slam", "deep", "swing_big", "swing_small", "step", "roll", "slip", "grunt", "hurt", "break", "stance_broken", "sold_go", "knight_go", "sold_wake", "knight_wake", "fall_foe", "dead", "healed", "lock", "pick", "yes", "no", "draw", "bow_draw", "bow_loose", "arrow_hit"]
const VOICES := 32
const SWING := {
	great = {small = [["swing_big", -3.0, 1.0]], large = [["swing_big", 0.0, 0.84], ["swing_big", -7.0, 0.6]], down = [["swing_big", 2.0, 0.72], ["swing_big", -3.0, 0.5]]},
	axe = {small = [["swing_small", -2.0, 0.92], ["swing_big", -9.0, 1.35]], large = [["swing_big", -2.0, 1.14], ["swing_small", -8.0, 0.75]], down = [["swing_big", 1.0, 0.95], ["swing_big", -6.0, 0.65]]}}
const LIKE := {soldier = "axe", knight = "great"}
const BLADE := {
	cloth = {small = [["hit", -5.0, 1.06]], large = [["hit", -2.0, 0.86], ["slam", -15.0, 1.5]], down = [["hit", -1.0, 0.72], ["slam", -9.0, 1.2]]},
	steel = {small = [["hit_armour", -5.0, 1.05], ["hit", -9.0, 1.1]], large = [["hit_armour", -2.0, 0.88], ["hit", -4.0, 0.82], ["slam", -16.0, 1.5]], down = [["hit_armour", -1.0, 0.74], ["hit", -2.0, 0.7], ["slam", -9.0, 1.2]]},
	stone = {small = [["clank", 0.0, 0.8], ["block", -12.0, 1.3]], large = [["clank", 2.0, 0.62], ["block", -7.0, 0.92], ["step", -4.0, 0.6]], down = [["clank", 2.0, 0.55], ["block", -5.0, 0.8], ["slam", -12.0, 1.2]]}}
const ARROW := {steel = [["arrow_hit", -5.0, 1.15], ["clank", -5.0, 1.35]], cloth = [["arrow_hit", -4.0, 0.95], ["hit", -14.0, 1.4]], stone = [["arrow_hit", -8.0, 1.4], ["clank", -5.0, 1.6]], straw = [["arrow_hit", -5.0, 0.8]]}
const BROKEN := {guard = [["break", 0.0, 0.9], ["block", -3.0, 0.65]], stance = [["stance_broken", -2.0, 1.0], ["break", -8.0, 0.75]]}
const ARMED := {great = [["draw", -9.0, 0.85]], axe = [["draw", -9.0, 1.15]], bow = [["slip", -4.0, 0.7], ["bow_draw", -20.0, 1.3]]}
const DRAWS := [["bow_draw", -5.0, 1.0]]; const FULL := [["bow_draw", -16.0, 1.7], ["pick", -8.0, 0.7]]
var ring: Node; var player: Node3D; var takes := {}; var last := {}; var voices: Array = []; var world := Node.new(); var near := AudioStreamPlayer.new(); var wind := AudioStreamPlayer.new(); var music := AudioStreamPlayer.new(); var fades := 0.0; var gust := 0.0; var waiting: Array = []
var luck := RandomNumberGenerator.new()          # dice of its own: the fight must not feel them

func listen(r: Node) -> void:
	ring = r; player = r.player; process_mode = Node.PROCESS_MODE_ALWAYS; world.process_mode = Node.PROCESS_MODE_PAUSABLE; add_child(world); luck.randomize()
	for f: String in FAMILIES: takes[f] = ["", "1", "2", "3", "4", "5"].map(func(n: String) -> String: return HERE + f + n + ".ogg").filter(func(p: String) -> bool: return ResourceLoader.exists(p)).map(func(p: String) -> AudioStream: return load(p))
	for i in VOICES: var v := AudioStreamPlayer3D.new(); v.unit_size = 5.0; v.max_db = 0.0; v.panning_strength = 0.7; v.attenuation_filter_cutoff_hz = 9000.0; world.add_child(v); voices.append(v)
	add_child(near); for m: Array in [[wind, "wind"], [music, "menu"]]: m[0].stream = load(HERE + m[1] + ".ogg"); m[0].stream.loop = true; m[0].volume_db = -80.0; add_child(m[0])
	wind.play(luck.randf_range(0.0, 15.0)); var e: Node = ring.events
	e.swung.connect(swung); e.hit.connect(hit); e.struck.connect(struck); e.readied.connect(readied); e.stepped.connect(stepped); e.landed.connect(landed)
	e.blocked.connect(func(_who: Node3D, at: Vector3, _way: Vector3) -> void: make("block", at, -2.0, 0.95); make("clank", at, -5.0, 0.7))
	e.broken.connect(func(who: Node3D, what: String) -> void: several(BROKEN[what], up(who)))
	e.armed.connect(func(who: Node3D, weapon: String) -> void: several(ARMED.get(weapon, ARMED.axe), up(who)))
	e.rolled.connect(func(who: Node3D, back: bool) -> void: make("slip" if back else "roll", who.global_position, 0.0 if back else -1.0, 0.8 if back else 1.0))
	e.jumped.connect(func(who: Node3D) -> void: make("slip", who.global_position, -1.0, 0.9); make("step", who.global_position, -6.0, 1.15))
	e.locked.connect(func(whom: Node3D) -> void: page("lock", -16.0 if whom else -20.0, 1.0 if whom else 0.75))
	e.drew.connect(func(who: Node3D, power: float) -> void: several(FULL if power >= 1.0 else DRAWS, up(who)))
	e.loosed.connect(func(who: Node3D, power: float, at: Vector3, _way: Vector3) -> void: make("bow_loose", at, lerpf(-9.0, -3.0, power), lerpf(1.18, 0.95, power)); make("swing_small", at, lerpf(-18.0, -11.0, power), 1.5))
	e.dry.connect(func(_who: Node3D) -> void: page("no", -10.0)); e.took.connect(func(_id: String) -> void: page("yes", -13.0, 1.2))
	e.healed.connect(func(_who: Node3D, _much: float) -> void: page("healed", -9.0))
	e.came.connect(func(who: Node3D) -> void: make("knight_wake" if who.tall > 1.9 else "sold_wake", up(who), 6.0, 1.0))
	e.died.connect(died)
func up(who: Node3D) -> Vector3: return who.global_position + Vector3.UP * who.tall * 0.7

# One sound at a place; at the place of the camera when there is none. stray: how far the pitch may wander.
func make(family: String, at: Vector3, loud := 0.0, pitch := 1.0, stray := 0.06) -> void:
	var list: Array = takes.get(family, []); if list.is_empty() or Settings.of("sound") == 0: return
	var n := pick(family, list.size()); var best: AudioStreamPlayer3D = voices[0]
	for v: AudioStreamPlayer3D in voices:          # a free one, else the quietest
		if not v.playing: best = v; break
		if v.volume_db < best.volume_db: best = v
	best.stream = list[n]; best.volume_db = loud + luck.randf_range(-1.2, 0.4) + Settings.decibel("sound"); best.pitch_scale = pitch * luck.randf_range(1.0 - stray, 1.0 + stray); best.global_position = at; best.play()
func pick(family: String, many: int) -> int:
	var n := luck.randi_range(0, many - 1); if many > 1 and n == last.get(family, -1): n = (n + luck.randi_range(1, many - 1)) % many
	last[family] = n; return n
func several(list: Array, at: Vector3, more := 0.0, pitch := 1.0) -> void: for l: Array in list: make(l[0], at, l[1] + more, l[2] * pitch)
func page(what: String, loud := 0.0, pitch := 1.0) -> void:          # not from a place: menus, and what concerns only the player
	var list: Array = takes.get(what, []); if list.is_empty() or Settings.of("sound") == 0: return
	near.stream = list[pick(what, list.size())]; near.volume_db = loud + Settings.decibel("sound"); near.pitch_scale = pitch; near.play()

func died(who: Node3D) -> void:
	if who == player: page("dead", -4.0)
	else: make("fall_foe", who.global_position, -1.0, 1.0 if who.tall < 1.9 else 0.8); make("roll", who.global_position, -7.0, 0.65)
func swung(who: Node3D, weapon: String, blow: String, strength: String) -> void:
	var own := 1.0 + (blow.hash() % 9 - 4) * 0.015          # each blow of a row has its own height, always the same
	several(SWING.get(LIKE.get(weapon, weapon), SWING.axe).get(strength, SWING.axe.small), up(who), 0.0, own * (0.9 if weapon == "knight" else 1.0))
func readied(who: Node3D, weapon: String, _blow: String, strength: String) -> void:          # a breath and moving steel: look out
	var small := strength == "small"; make("knight_go" if weapon == "knight" else "sold_go", up(who), 1.0 if small else 4.0, 1.08 if small else 0.92); make("clank", up(who), -7.0, 0.75 if weapon == "knight" else 1.0)
func hit(kind: String, strength: String, at: Vector3, _way: Vector3) -> void:
	var blade: bool = ([player] + ring.foes).any(func(f: Node3D) -> bool: return f.cutting and f.global_position.distance_to(at) < 4.0); waiting.append({kind = kind, strength = strength, at = at, arrow = not blade, by = null, whom = null})
func struck(by: Node3D, whom: Node3D, _damage: float, _stop: float) -> void: if not waiting.is_empty() and waiting[-1].by == null: waiting[-1].merge({by = by, whom = whom, arrow = by.bow.has()}, true)          # comes right after its hit
func land(h: Dictionary) -> void:
	if h.arrow: several(ARROW.get("straw" if h.whom and h.whom.mind == null else h.kind, ARROW.straw), h.at)
	else: var kind: Dictionary = BLADE.get(h.kind, BLADE.stone); several(kind.get(h.strength, kind.small), h.at)
	if h.by and h.by.blow_id == "deep": make("deep", h.at, -4.0, 0.95)
	if h.whom == player: make("hurt", h.at, -7.0, 1.0); make("grunt", up(player), -9.0, 1.0)
func stepped(who: Node3D, at: Vector3, speed: float) -> void:
	var s := clampf(speed / 6.4, 0.0, 1.0); var heavy: bool = who.tall > 1.9; make("step", at, lerpf(-22.0, -9.0, s) + (4.0 if heavy else 0.0), lerpf(0.92, 1.06, s) * (0.78 if heavy else 1.0)); if speed > 3.0: make("clank", at + Vector3.UP, (-19.0 if heavy else -25.0) + s * 3.0, 0.8 if heavy else 1.25)          # his gear moves with him
func landed(height: float) -> void:
	if height < 0.3: return
	var s := clampf(height / 4.0, 0.0, 1.0); var at := player.global_position; make("step", at, lerpf(-9.0, 0.0, s), lerpf(0.95, 0.65, s)); make("roll", at, lerpf(-18.0, -6.0, s), 0.8); if height > 2.0: make("slam", at, lerpf(-20.0, -9.0, s), 1.4)
func _process(dt: float) -> void:
	for h: Dictionary in waiting: land(h)
	waiting.clear(); gust += dt; var paused := get_tree().paused; fades = move_toward(fades, 1.0 if paused else 0.0, dt * 1.5)
	wind.volume_db = -19.0 + 3.0 * sin(gust * 0.23) + 2.0 * sin(gust * 0.61) - 9.0 * fades + Settings.decibel("sound")
	music.volume_db = -10.0 + linear_to_db(maxf(0.0001, fades)) + Settings.decibel("music"); if fades > 0.0 and not music.playing: music.play()
	elif fades <= 0.0 and music.playing: music.stop()
