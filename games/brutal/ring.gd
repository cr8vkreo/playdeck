extends Node3D
# Multiverse Brutal. Sixty times a second: hands to rules (pads.gd, brain.gd, sim.gd), rules to pictures and sound (figure.gd, ui/, sfx/, stage/, fx/).
const Sim := preload("sim.gd")
const Pads := preload("pads.gd")
const Brain := preload("brain.gd")
const Combo := preload("combo.gd")
const Figure := preload("figure.gd")
const Boxes := preload("boxes.gd")
const Hud := preload("ui/hud.gd")
const Menu := preload("ui/menu.gd")
const Settings := preload("ui/settings.gd")
const Sounds := preload("sfx/sounds.gd")
const Fx := preload("fx/fx.gd")
const STAGE := preload("stage/Stage.tscn")
const TICK := 1.0 / 60.0
const MOST := 5              # ticks in one picture; a slower computer plays slower instead of jumping
const DEMO_REST := 50        # ticks after a shown combo
const DEMO_MOST := 900       # it never holds the buttons longer than this
# the camera, metres
const FOV := 38.0; const ROOM := 1.7; const NARROW := 3.1; const WIDE := 4.35; const FLOOR := 0.42; const HEAD := 0.8; const FOLLOW := 0.12; const WALL := 8.9
const SHAKE := [0.0, 0.015, 0.04, 0.06, 0.10]; const SHAKE_TICKS := [1, 6, 10, 12, 18]
# where an effect belongs (fx/README.txt); all others: where it happened
const ON_FLOOR := ["bolt", "bolt_pillar", "floor_crack", "floor_ring", "floor_wave", "ember_floor", "fire_column", "fire_trail", "dust", "storm_dome"]
const ON_BODY := ["ash_double", "cut_dark", "cut_lines", "grab", "tech"]
const ON_SCREEN := ["black_sky", "lights_out", "sky_split", "super_flash"]
const SMALL := 0.6           # sparks of a hit: the limb that hits must stay visible
const DARK := 0.35           # the stage while a super stops everything
var launcher := {}           # filled by CR8V Station: {home = Callable, ...}
var sim: Sim; var mode := ""; var choice := {}; var minds: Array = [null, null]; var figures: Array = []
var pads := Pads.new(); var hud := Hud.new(); var menu := Menu.new(); var ears := Sounds.new(); var eye := Camera3D.new(); var boxes := Boxes.new(); var stage: Node3D
var acc := 0.0; var demo: Combo; var demo_for := 0; var demo_from := 0; var hit_at := -999; var ready_ := false
var at := Vector3(0, 1.4, 14); var goal := at; var shake := 0.0; var shake_left := 0; var shake_long := 1
var effects: Array = []; var flying := {}; var smooth_before := 0

func _ready() -> void:
	smooth_before = get_viewport().msaa_3d; get_viewport().msaa_3d = Viewport.MSAA_4X; Input.joy_connection_changed.connect(unplugged)
	add_child(ears); add_child(eye); eye.fov = FOV; eye.position = at; eye.make_current(); add_child(boxes); boxes.visible = false
	stage = STAGE.instantiate(); add_child(stage); stage.running = false
	var low := CanvasLayer.new(); add_child(low); low.add_child(hud); hud.visible = false; var high := CanvasLayer.new(); high.layer = 2; add_child(high); high.add_child(menu); menu.stage_name = stage.NAME; menu.set_up(ears, hud)
	menu.start.connect(begin); menu.resume.connect(go_on); menu.again.connect(func() -> void: begin(choice)); menu.home.connect(to_title); menu.leave.connect(leave); menu.changed.connect(changed); menu.show_me.connect(show_me)
	menu.open("title")
func _exit_tree() -> void: get_viewport().msaa_3d = smooth_before
func leave() -> void:
	if launcher.has("home"): launcher.home.call()
	else: get_tree().quit()

# ---- Beginning, stopping
func begin(choice_: Dictionary) -> void:
	choice = choice_; mode = choice.mode; ready_ = false; hud.visible = false; clear()
	await get_tree().process_frame; await get_tree().process_frame          # first show the card, then load behind it
	sim = Sim.new(); var free: bool = mode == "training"
	sim.setup(choice.left, choice.right, randi() % 1000000 + 1, {auto = [choice.auto[0], choice.auto[1] and mode == "versus"], endless = free, refill = free, full = Settings.of("meter") == 1})
	minds = [null, null]
	if mode == "computer": minds[1] = mind(choice.level)
	for i in 2:
		var g := Figure.new(); add_child(g); g.build(sim.p[i].id, 1 if i == 1 and sim.p[0].id == sim.p[1].id else 0); figures.append(g)
	ears.set_up(sim); hud.set_up(sim, mode, ears); hud.visible = true; pads.sit(menu.seats(), mode != "versus")
	if free: while sim.phase != "fight": sim.step(0, 0)
	acc = 0.0; hit_at = -999; shake_left = 0; show_all(); frame_camera(true); ready_ = true
	if menu.page() == "results" or menu.page() == "pause" or menu.page() == "training": menu.shut()
func mind(level: int) -> Brain: var b := Brain.new(); b.setup(level, randi() % 1000000 + 1); return b
func clear() -> void:
	for g: Node in figures: g.queue_free()
	for q: Variant in effects: if is_instance_valid(q): q.queue_free()
	figures = []; effects = []; flying = {}; stage.dim(1.0); sim = null; demo = null; boxes.visible = false
func to_title() -> void: clear(); ears.hush(); mode = ""; hud.visible = false
func go_on() -> void: menu.shut(); pads.sit(menu.seats(), mode != "versus"); acc = 0.0
func playing() -> bool: return sim != null and ready_ and not menu.up
func pause() -> void: if playing(): menu.open("training" if mode == "training" else "pause")
func unplugged(device: int, here: bool) -> void: if not here and (pads.alone or pads.plays(device)): pause()          # an empty battery loses nobody a round
func _notification(what: int) -> void: if what == NOTIFICATION_APPLICATION_FOCUS_OUT and DisplayServer.get_name() != "headless": pause()
func changed(key: String) -> void:
	if sim == null: return
	match key:
		"auto_1": sim.p[0].auto = Settings.of("auto_1")
		"auto_2": if mode == "versus": sim.p[1].auto = Settings.of("auto_2")
		"meter": sim.rules.full = Settings.of("meter") == 1
		"level", "dummy": minds[1] = mind(Settings.of("level")) if mode == "computer" else null
func _input(e: InputEvent) -> void:
	if not playing(): return
	if e is InputEventKey and e.pressed and not e.echo and e.physical_keycode == KEY_ESCAPE or e is InputEventJoypadButton and e.pressed and e.button_index == JOY_BUTTON_START: pause(); get_viewport().set_input_as_handled(); return
	if e is InputEventKey and e.pressed and not e.echo and e.physical_keycode == KEY_F1: Settings.put("boxes", not Settings.of("boxes"))
	if mode == "training" and (e is InputEventKey and e.pressed and not e.echo and e.physical_keycode == KEY_BACKSPACE or e is InputEventJoypadButton and e.pressed and e.button_index == JOY_BUTTON_BACK): reset()
	pads.hear(e)

# ---- The training room
func reset(gap := 0) -> void:          # both back to the middle, or into the corner that is held
	var b := pads.held(0); var side := 1 if b & Sim.RIGHT else -1 if b & Sim.LEFT else 0; var wall: int = sim.sys.stage.wall_right; demo = null; sim.p[0].auto = Settings.of("auto_1")
	sim.new_round(); while sim.phase != "fight": sim.step(0, 0)
	var l := sim.p[0]; var r := sim.p[1]
	if gap > 0: l.x = -gap / 2; r.x = l.x + gap
	elif side > 0: r.x = wall; l.x = wall - 1500
	elif side < 0: r.x = -wall; l.x = 1500 - wall
	for f in sim.p: f.px = f.x; f.face = sim.turned(f)
	show_all(); frame_camera(true)
func show_me(index: int) -> void:
	var c: Dictionary = sim.p[0].d.combos[index]; reset(c.distance); for f in sim.p: f.meter = sim.sys.meter.max
	demo = Combo.new(); demo.start(c.steps); demo_for = 0; demo_from = sim.tick; sim.p[0].auto = c.auto == 1
	if menu.up: go_on()
func dummy() -> int:
	var me := sim.p[1]; var foe := sim.p[0]; var away := Sim.RIGHT if me.x > foe.x else Sim.LEFT
	if demo: return 0
	var low: bool = foe.state == "move" and not foe.m().hits.is_empty() and foe.m().hits[0].level == "low"; var guard := away | (Sim.DOWN if low else 0)
	match int(Settings.of("dummy")):
		1: return Sim.DOWN
		2: return Sim.UP if sim.tick % 60 < 3 else 0
		3: return guard if foe.state == "move" or me.state == "block" or not sim.shots.is_empty() else 0
		4: return guard if sim.tick - hit_at < 100 else 0
		5:
			if minds[1] == null: minds[1] = mind(Settings.of("level"))
			return minds[1].read(sim, 1)
	return 0

# ---- One tick
func one() -> void:
	var l := pads.read(0); var r := 0
	if demo:
		l = demo.read(sim, 0); demo_for = demo_for + 1 if demo.done and not sim.p[1].reeling() else 0
		if demo_for > DEMO_REST or sim.tick - demo_from > DEMO_MOST: demo = null; sim.p[0].auto = Settings.of("auto_1")
	if mode == "versus": r = pads.read(1)
	elif mode == "training": r = dummy()
	elif minds[1]: r = minds[1].read(sim, 1)
	sim.step(l, r); var ended := {}
	for e: Dictionary in sim.events:
		if e.who >= 0: figures[e.who].event(e)
		show_effects(e)
		if e.kind in ["hit", "block", "armor"]:
			hit_at = sim.tick; var level: int = clampi(e.get("level", 1), 0, 4)
			if e.kind == "hit": jolt(level)
			pads.rumble(e.who, 0.25 + level * 0.12, level * 0.2, 0.08 + level * 0.03)
			if mode == "versus" or e.by == 0: pads.rumble(e.by, 0.15 + level * 0.08, level * 0.1, 0.06)
		elif e.kind in ["ko", "wall", "ground"]: jolt(4 if e.kind == "ko" else 2)
		elif e.kind == "match_end": ended = e
	for i in 2: figures[i].tick(sim, sim.p[i])
	hud.tick(sim.events); ears.play(sim.events);
	for q: Variant in effects: if is_instance_valid(q): q.step(1.0)
	effects = effects.filter(func(q: Variant) -> bool: return is_instance_valid(q) and not q.is_queued_for_deletion())
	for shot: Dictionary in sim.shots: if flying.has(shot.id) and is_instance_valid(flying[shot.id]): flying[shot.id].position = Vector3(shot.x, shot.y, 200) / 1000.0
	stage.step(TICK); stage.dim(DARK if sim.stop > 0 else 1.0)
	if shake_left > 0: shake_left -= 1
	boxes.visible = Settings.of("boxes")
	if boxes.visible: boxes.tick(sim)
	frame_camera(false)
	if not ended.is_empty(): menu.results(ended.winner, [sim.p[0].wins, sim.p[1].wins])
func show_all() -> void:
	for i in 2: figures[i].last = -1; figures[i].tick(sim, sim.p[i]); figures[i].place(sim.p[i], 1.0)
func _process(dt: float) -> void:
	if playing():
		acc += dt; var n := 0
		while acc >= TICK and n < MOST and playing(): acc -= TICK; n += 1; one()
		if n == MOST: acc = fmod(acc, TICK)
	if sim == null or figures.is_empty(): return
	for i in 2: figures[i].place(sim.p[i], clampf(acc / TICK, 0.0, 1.0))
	at = at.lerp(goal, 1.0 - pow(1.0 - FOLLOW, dt * 60.0)); var force: float = shake * shake_left / float(shake_long) * [0.0, 0.5, 1.0][clampi(Settings.of("shake"), 0, 2)]
	eye.position = at + Vector3(sin(sim.tick * 2.3) * force, cos(sim.tick * 3.1) * force, 0)

# ---- The picture around it
func jolt(level: int) -> void:
	if SHAKE[level] >= shake * shake_left / float(shake_long): shake = SHAKE[level]; shake_left = SHAKE_TICKS[level]; shake_long = shake_left
func frame_camera(now: bool) -> void:          # both fighters, the floor under them, and never past the wall
	var a := figures[0].now as Vector3; var b := figures[1].now as Vector3; var view := get_viewport().get_visible_rect().size; var ratio := view.x / maxf(1.0, view.y); var tan_ := tan(deg_to_rad(FOV) / 2)
	var top: float = maxf(a.y + sim.p[0].d.height / 1000.0, b.y + sim.p[1].d.height / 1000.0) + HEAD; var low := minf(a.y, b.y) - FLOOR
	var half := clampf(absf(a.x - b.x) / 2 + ROOM, NARROW, WIDE); half = maxf(half, (top - maxf(low, -FLOOR)) / 2 * ratio)
	var tall := half / ratio; goal = Vector3(clampf((a.x + b.x) / 2, -maxf(0, WALL - half), maxf(0, WALL - half)), maxf(low, -FLOOR) + tall, tall / tan_)
	if now: at = goal; eye.position = at
func effect(name_: String, p: Vector3, side: int, who: int) -> Node3D:
	if name_ in ON_SCREEN: p = Vector3(eye.position.x, 0.5, 0)
	elif name_ in ON_FLOOR: p.y = 0.0
	var f := Fx.make(name_, 1 if who == 1 and sim.p[0].id == sim.p[1].id else 0, Settings.of("blood")); f.auto = false; add_child(f); f.position = p; f.scale.x = side; effects.append(f); return f
func show_effects(e: Dictionary) -> void:
	if e.kind in ["ko", "finisher"] or e.kind == "super" and sim.p[e.who].id == "thunder": stage.lightning(1.0)
	if e.kind == "shot_end":
		if flying.has(e.id) and is_instance_valid(flying[e.id]): flying[e.id].end()
		flying.erase(e.id); return
	if e.kind == "shot": if Fx.has(e.fx): flying[e.id] = effect(e.fx, Vector3(e.x, e.y, 200) / 1000.0, e.face, e.who)
	if e.kind == "shot" or not e.has("x"): return
	for name_: String in Fx.names_for(e):
		var up: float = 0.0 if e.kind in ["hit", "block", "clash", "armor"] or e.who < 0 else sim.p[e.who].d.height * 0.55; var ahead: float = 600.0 * e.face if e.kind == "active" else 0.0
		if name_ in ON_BODY and e.who >= 0: effect(name_, Vector3(sim.p[e.who].x, sim.p[e.who].y + sim.p[e.who].d.height * 0.55, 300) / 1000.0, e.get("face", 1), e.who)
		elif e.kind in ["hit", "block", "armor"]: effect(name_, Vector3(e.x, e.y, 300) / 1000.0, e.face if e.has("face") else 1, e.by).scale *= SMALL
		else: effect(name_, Vector3(e.x + ahead, e.y + up, 300) / 1000.0, e.get("face", 1), e.get("by", e.who))
