extends Node3D
# Hoops. Sixty times a second: hands to rules (world.gd, baller.gd), rules
# to pictures (body.gd, place.gd, hud.gd) and to sound.
const Light := preload("res://light.gd")
const Signs := preload("res://signs.gd")
const World = preload("world.gd")
const Brain = preload("brain.gd")
const Body = preload("body.gd")
const Place = preload("place.gd")
const Eye = preload("eye.gd")
const Hud = preload("hud.gd")
const Menu = preload("menu.gd")
const Pads = preload("pads.gd")
const Sounds = preload("sounds.gd")
const Faces = preload("faces.gd")
const People = preload("people.gd")
const Cups = preload("cups.gd")
const C = preload("court.gd")
const SAVE := "user://hoops.cfg"
class Pick:
	var at := 0; var slots: Array = []; var practice := false; var per := 1
	func team() -> int: return 0 if practice or slots.size() < per else 1
var launcher := {}           # filled by CR8V Station: {home = Callable, ...}
var set_ := {per = 1, court = "golden", level = 1, to = 11, winners = false, aim = false, eyes = 0, second = 0, mine = 0, theirs = 1, dummy = 0, meter = true, green = 1, lock = false, words = true, slow = true, rumble = true, sound = 90, music = 50, low = false, touched = 0, last = []}
var mode := "menu"
var world
var minds: Array = []
var bodies: Array = []
var shades: Array = []; var feet: Array = []      # feet: the ring under each person's player
var mine := {}               # which of the men each person has in hand
var before: Array = []
var ball0 := Vector3.ZERO
var place: Node3D
var men_node := Node3D.new()
var eye := Eye.new()
var hud := Hud.new()
var menu := Menu.new()
var pads := Pads.new()
var cups := Cups.new()
var greens := 0
var sounds := Sounds.new()
var faces := Faces.new()
var pick := Pick.new()
var acc := 0.0
var slow := 0.0
var wipe := 1.0
var legend := 0.0
var first := {}                # the first things to learn, in the shootaround
var done := {}
var held := [{}, {}]
var nav := {}
var luck := RandomNumberGenerator.new()
var over_for := 0.0
var dark := 0.0
var crews: Array = []
var stage := ""
var smooth_before := 0
var scale_before := 1.0
var bounce_low := false
var clock := 0.0
var hand_back := 0

# A controller that somebody plays with is gone: flat battery, out of reach. The game waits.
func unplugged(device: int, here: bool) -> void:
	if not here and Pads.met.erase(device) and mode == "game": pause()
func _notification(what: int) -> void: if what == NOTIFICATION_APPLICATION_FOCUS_OUT and mode == "game" and DisplayServer.get_name() != "headless": pause()
var presents: Variant = null         # "CR8V GAMES presents", over the menu
func _ready():
	Input.joy_connection_changed.connect(unplugged)
	luck.randomize(); smooth_before = get_viewport().msaa_3d; scale_before = get_viewport().scaling_3d_scale; keep_load(); add_child(sounds); add_child(faces); add_child(men_node); add_child(eye); eye.near = 0.12; eye.far = 420.0; eye.make_current()
	var layer := CanvasLayer.new(); add_child(layer); hud.ring = self; layer.add_child(hud); menu.ring = self; dress_court(); apply(); cups.wake(self); to_menu()
	if DisplayServer.get_name() != "headless": presents = load("res://presents.gd").play(self, sounds)
func _exit_tree(): get_viewport().msaa_3d = smooth_before; get_viewport().scaling_3d_scale = scale_before; Engine.time_scale = 1.0
func keep_load():
	var f := ConfigFile.new()
	if f.load(SAVE) != OK: return
	for k in set_:
		var v = f.get_value("set", k, set_[k]); if typeof(v) == typeof(set_[k]): set_[k] = v
	for k in eye.o:
		var v = f.get_value("eye", k, eye.o[k]); if typeof(v) == typeof(eye.o[k]): eye.o[k] = v
	set_.per = clampi(set_.per, 1, 3); set_.level = clampi(set_.level, 0, 3); set_.second = clampi(set_.second, 0, 2); set_.mine = clampi(set_.mine, 0, 3); set_.theirs = clampi(set_.theirs, 0, 3); set_.dummy = clampi(set_.dummy, 0, 2); set_.green = clampi(set_.green, 0, 2); set_.sound = clampi(set_.sound, 0, 100); set_.music = clampi(set_.music, 0, 100)
	if set_.mine == set_.theirs: set_.theirs = (set_.mine + 1) % 4
	if not set_.to in [7, 11, 15, 21]: set_.to = 11
	if not set_.court in Place.ORDER: set_.court = "golden"
	if not eye.o.preset in Eye.ORDER: eye.choose("PARK")
	# the camera everybody starts with is a new one; whoever set his own keeps it
	if set_.eyes < 1 and set_.touched == 0 and eye.o.preset == "BEHIND THE BALL": eye.choose("PARK")
	set_.eyes = 1
	for q in [["zoom", 0, 10], ["height", 0, 10], ["swing", 0, 10], ["side", -5, 5], ["view", 30, 70]]: eye.o[q[0]] = clampi(eye.o[q[0]], q[1], q[2])
func keep_save():
	var f := ConfigFile.new()
	for k in set_: f.set_value("set", k, set_[k])
	for k in eye.o: f.set_value("eye", k, eye.o[k])
	f.save(SAVE)
func apply():
	sounds.volume(set_.sound / 100.0, set_.music / 100.0); var v := get_viewport(); Light.picture(v, set_.low, scale_before); pads.people = 1 if set_.second == 0 else 2
	if place: place.sun.directional_shadow_max_distance = 16.0 if set_.low else 24.0
	if world: world.rules.window = [0.7, 1.0, 1.4][set_.green]; world.rules.aim = set_.aim
func leave():
	keep_save()
	if launcher.has("home"): launcher.home.call()
	else: get_tree().quit()
func dress_court():
	if stage == set_.court and place: return
	if place: place.queue_free()
	stage = set_.court; place = Place.new(); add_child(place); place.build(stage); dark = 0.0; wipe = 1.0

# ---- Starting things
func fill(crews_: Array, looks: Array):
	for b in bodies: b.queue_free()
	for s in shades: s.queue_free()
	bodies.clear(); shades.clear(); minds.clear(); world = World.new(); world.setup(crews_, luck.randi()); world.rules.window = [0.7, 1.0, 1.4][set_.green]; world.rules.aim = set_.aim
	for b in world.men:
		var q := Brain.new(); q.setup(world, b, set_.level, luck.randi() % 9999); minds.append(q); var bo := Body.new(); men_node.add_child(bo); bo.build(b, world, Menu.CREWS[looks[b.team]], 0); bodies.append(bo); bo.bodies = bodies
		var s := MeshInstance3D.new(); var m := QuadMesh.new(); m.size = Vector2(1.15, 1.15); s.mesh = m; s.rotation.x = -PI / 2; var k := StandardMaterial3D.new(); k.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; k.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; k.albedo_texture = Place.disc(); k.albedo_color = Color(0, 0, 0, 0.42); s.material_override = k; s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; men_node.add_child(s); shades.append(s)
	before.clear(); snap(); ball0 = world.ball.p; acc = 0.0; slow = 0.0; eye.fresh = true
func to_menu():
	mode = "menu"; place.sun.rotation = Place.ALL[stage].turn; mine = {}; var p: Array = People.ORDER.duplicate(); p.shuffle(); fill([p.slice(0, 2), p.slice(2, 4)], [2, 3] if luck.randf() < 0.5 else [0, 1]); world.rules.to = 999; menu.open("main"); hud.slide = 0.0; wipe = 1.0; sounds.tune("menu"); hud.words.clear(); hud.call_.age = 9.0; legend = 0.0
func to_select(practice: bool):
	mode = "select"; pick = Pick.new(); pick.practice = practice; pick.per = 1 if practice else set_.per; pick.at = maxi(0, People.ORDER.find(set_.last[0])) if set_.last.size() > 0 else 0; sounds.tune("menu"); hud.slide = 0.0; hovered()
func hovered():
	var id: String = People.ORDER[pick.at]; fill([[id], ["vale" if id != "vale" else "mori"]], [set_.mine if pick.team() == 0 else set_.theirs, set_.mine]); mine = {}; world.practice = true; world.phase = "live"; bodies[1].visible = false; shades[1].visible = false; hud.slide = 0.35; showroom(true)
func showroom(first := false):
	var b = world.men[0]; b.pos = Vector2(1.15, 6.3); b.vel = Vector2.ZERO; b.face = 0.10; world.men[1].pos = Vector2(40, 40); world.phase = "live"; world.ball.p = b.ball_at(); bodies[0].gaze = Vector3(-0.4, 1.8, 11)
	if first: snap(); ball0 = world.ball.p
func random_rest():
	var left: Array = People.ORDER.filter(func (q): return not q in pick.slots); left.shuffle(); var want: int = 1 if pick.practice else pick.per * 2
	while pick.slots.size() < want: pick.slots.append(left.pop_back())
	picked()
func choose_one(i: int):
	var id: String = People.ORDER[i]
	if id in pick.slots: return sounds.play("tick", -4.0, 0.6)
	pick.slots.append(id); sounds.pick(true)
	if pick.slots.size() >= (1 if pick.practice else pick.per * 2): picked()
	else:
		while People.ORDER[pick.at] in pick.slots: pick.at = (pick.at + 1) % People.ORDER.size()
		hovered()
func picked():
	set_.last = pick.slots.duplicate(); keep_save()
	if pick.practice: var other: Array = People.ORDER.filter(func (q): return q != pick.slots[0]); crews = [[pick.slots[0]], [other[luck.randi() % other.size()]]]
	else: crews = [pick.slots.slice(0, pick.per), pick.slots.slice(pick.per)]
	begin(pick.practice)
func begin(practice = null):
	var pr: bool = world.practice if practice == null else practice; fill(crews, [set_.mine, set_.theirs]); world.practice = pr; world.rules.merge({to = set_.to, winners = set_.winners, clear = not pr}, true); mode = "game"; greens = 0; place.sun.rotation = Place.ALL[stage].turn; mine = {0: 0}; done.clear(); first.clear(); over_for = 0.0; legend = 11.0; wipe = 1.0; hud.words.clear(); hud.shot.age = 9.0
	if set_.second == 1 and not pr: mine[1] = world.per
	elif set_.second == 2 and world.per > 1 and not pr: mine[1] = 1
	pads.people = mine.size(); held = [pads.read(0), pads.read(1)]; dummy_changed(); sounds.tune("street1"); eye.fresh = true; eye.yaw = 0.0
	if not pr: world.check(luck.randi() % 2); hand_out(); world.events.clear(); hud.shout("CHECK BALL", "%s has it first" % Menu.CREWS[set_.mine if world.ball.team == 0 else set_.theirs].name.capitalize(), hud.tone_of(world.ball.team))
	snap(); ball0 = world.ball.p
func dummy_changed():
	if world and world.practice and bodies.size() > 1 and mode != "select": bodies[1].visible = set_.dummy > 0; shades[1].visible = set_.dummy > 0; if set_.dummy > 0 and world.men[1].pos.length() > 20: world.men[1].pos = Vector2(0, 5)
func pause(): mode = "pause"; menu.open("pause"); hud.slide = 0.0; sounds.pick()
func resume(): mode = "game"; held = [pads.read(0), pads.read(1)]; keep_save(); sounds.pick(true)

# ---- Whose hands
func hand_out():
	for s in mine:
		var t: int = world.men[mine[s]].team; if set_.lock or set_.second == 2: continue
		var h = world.holder()
		if h and h.team == t: mine[s] = h.seat
		elif h: mine[s] = world.match_up(h).seat
func follow_ball():
	var h = world.holder(); if h == null or set_.lock or set_.second == 2: return
	for s in mine: if world.men[mine[s]].team == h.team and mine[s] != h.seat: mine[s] = h.seat
func switch_(s: int):
	var me = world.men[mine[s]]; var b := Vector2(world.ball.p.x, world.ball.p.z); var best := -1; var far := 99.0
	for q in world.mates(me): if not q.seat in mine.values() and q.pos.distance_to(b) < far: far = q.pos.distance_to(b); best = q.seat
	if best >= 0: mine[s] = best; sounds.play("tick", -8.0)
func give_pads():
	for i in world.men.size(): world.men[i].pad = minds[i].play() if not i in mine.values() else world.men[i].pad
	for s in mine:
		var b = world.men[mine[s]]; var r: Dictionary = pads.read(s); var was: Dictionary = held[s]; var fresh: bool = r.pass_ and not was.get("pass_", false); held[s] = r; var hoop: Vector2 = b.to_hoop(); var ours: bool = world.ball.team == b.team and world.ball.mode != "loose"; var h = world.holder(); var can: bool = set_.lock or set_.second == 2
		var p := {m = eye.turned(r.l), across = eye.turned(Vector2(1, 0)), s = hoop * r.r.y + Vector2(-hoop.y, hoop.x) * r.r.x, turbo = r.turbo, guard = r.guard, shoot = r.shoot, pass_ = r.pass_, steal = r.shoot, jump = r.jump, pick = r.pick, lights = r.lights}
		if not ours and fresh and world.per > 1 and not can: p.pass_ = false; switch_(s)
		elif ours and h and h != b and fresh and can: h.pad.pass_ = true; h.pad.m = (b.pos - h.pos).normalized()
		b.pad = p

# ---- A frame
func snap(): before = world.men.map(func (b): return {pos = b.pos, air = b.air, face = b.face})
func _process(dt: float):
	dt = minf(dt, 0.1); clock += dt; steer_menu(); wipe = maxf(0.0, wipe - dt * 2.6); legend = maxf(0.0, legend - dt); ease_off(dt)
	if mode != "pause":
		slow = maxf(0.0, slow - dt); acc += dt * (0.34 if slow > 0.0 else 1.0); var n := 0
		while acc >= 1.0 / 60.0 and n < 5: acc -= 1.0 / 60.0; n += 1; tick()
		if n == 5: acc = 0.0
	show_(dt if mode != "pause" else 0.0, dt); hud.tick(dt)
func tick():
	snap(); ball0 = world.ball.p
	if mode == "select": world.men[0].pad = Brain.new().blank(); world.men[1].pad = world.men[0].pad; world.step(); world.events.clear(); showroom(); return
	give_pads()
	if world.practice:
		world.next_team = 0
		if set_.dummy < 2: world.men[1].pad = minds[1].blank(); if set_.dummy == 1 and world.men[1].state == "move" and world.phase == "live": world.men[1].pad.guard = true
	world.step()
	if world.practice:
		if set_.dummy == 0: world.men[1].pos = Vector2(40, 40); world.men[1].state = "move"
		hand_back = hand_back + 1 if world.ball.mode == "held" and world.ball.team == 1 else 0
		if hand_back > 50: hand_back = 0; world.check(0)
	follow_ball(); var b: Vector3 = world.ball.p
	if world.ball.mode == "held":
		var low: bool = b.y < 0.20; if low and not bounce_low and mode != "menu": sounds.play("bounce", -9.0)
		bounce_low = low
	for e in world.events: note(e)
	world.events.clear()
	if mode == "game" and world.phase == "over": over_for += 1.0 / 60.0; if over_for > 2.6: mode = "over"; menu.open("over"); hud.slide = 0.0

func note(e: Dictionary):
	if mode == "menu":
		if world.phase == "over": world.score = [0, 0]
		return
	sounds.note(e, world); var b = world.men[e.seat] if e.has("seat") and e.seat >= 0 else null; var me: int = mine.values().find(e.get("seat", -1)); var by_me: bool = me >= 0; var seat: int = mine.keys()[me] if by_me else -1; var tone: Color = hud.tone_of(b.team) if b else hud.PAPER
	if by_me: earned(e)
	elif e.kind == "over": honours(e.team)
	match e.kind:
		"style": if set_.words and (by_me or e.points >= 25): hud.tell("%s  +%d" % [e.word, e.points], tone, e.seat, 40 if e.points >= 25 else 28)
		"switch": if by_me: first["ball"] = true
		"handle":
			if by_me: first["move"] = true
			if by_me and world.practice: done[e.move.trim_suffix("_out")] = true; if set_.words: hud.tell(world.H.ALL[e.move].name, hud.PAPER, e.seat, 30)
		"ankles":
			if e.big: hud.shout("ANKLES", "%s put %s on the floor" % [b.kit.nick.capitalize(), world.men[e.on].kit.nick.capitalize()], tone, true); big(0.9)
			buzz(e.on, 0.5, 0.6, 0.25)
		"release":
			if by_me and e.green: first["green"] = true
			if by_me and e.kind_ != "dunk":
				var w: String = "GREEN" if e.green else "VERY EARLY" if e.e < -5 else "SLIGHTLY EARLY" if e.e < -1 else "VERY LATE" if e.e > 5 else "SLIGHTLY LATE" if e.e > 1 else "GOOD RELEASE"
				if e.needle != null and not e.green: w = "PULLED LEFT" if e.needle < 0.0 else "PULLED RIGHT"
				var c: String = "WIDE OPEN" if e.c < 0.12 else "OPEN" if e.c < 0.32 else "CONTESTED" if e.c < 0.62 else "SMOTHERED"
				hud.shot = {age = 0.0, needle = e.needle, seat = e.seat, green = e.green, e = e.e, w = e.w, v = e.v, at = float(e.at), text = w, sub = c, tone = hud.GREEN if e.green else hud.PAPER if absf(e.e) <= 5 else Color("ff6a4a")}
				if e.green: buzz(e.seat, 0.3, 0.0, 0.12)
			if e.green and b.air >= 0.0: hud.bursts.append({at = b.ball_at(), age = 0.0, tone = hud.GREEN})
		"net":
			place.kick = clampf(e.speed * 0.16, 0.5, 1.4)
			if e.green: place.flash = Color(0.05, 0.9, 0.4); hud.bursts.append({at = C.RIM - Vector3(0, 0.2, 0), age = 0.0, tone = hud.GREEN})
		"slam":
			place.bend = 1.0; place.kick = 1.4; eye.jolt = 1.0; hud.shout({true: "ALLEY-OOP"}.get(e.get("oop", false), "POSTER" if e.over >= 0 else "SLAM"), b.kit.name.capitalize(), tone, true); big(0.55 if e.over < 0 else 0.9); buzz(e.seat, 0.8, 1.0, 0.35)
		"body": if e.way == "stopped": sounds.play("thud", -9.0, 0.7); buzz(e.seat, 0.4, 0.3, 0.12); buzz(e.on, 0.4, 0.3, 0.12)
		"clank": place.bend = maxf(place.bend, clampf(e.power * 0.05, 0, 0.4))
		"block": hud.shout("REJECTED", b.kit.name.capitalize(), tone, true); eye.jolt = 0.5; buzz(e.seat, 0.6, 0.6, 0.2)
		"strip": hud.shout("STOLEN", b.kit.name.capitalize(), tone, true); buzz(e.seat, 0.4, 0.3, 0.15)
		"score":
			if e.kind_ != "dunk" or e.dark: hud.shout("+%d" % e.worth if not world.practice else "GOOD", ("and %d taken away" % e.took) if e.took > 0 else b.kit.name.capitalize(), hud.GREEN if e.green else tone, true)
			if world.phase == "over" and set_.slow: slow = 1.2
		"lights": hud.shout("LIGHTS OUT", Menu.CREWS[set_.mine if e.team == 0 else set_.theirs].name.capitalize() + " cannot be blocked", hud.NEON); big(0.6)
		"snuffed": hud.shout("LIGHTS BACK ON", b.kit.nick.capitalize() + " paid for it", hud.PAPER)
		"dead": hud.shout(e.word, Menu.CREWS[set_.mine if e.team == 0 else set_.theirs].name.capitalize() + " ball", hud.PAPER)
		"check": hand_out(); eye.fresh = eye.fresh or set_.low
		"clear_first": if by_me: hud.nudge = 1.0; sounds.play("tick", -2.0, 0.6)
		"over": hud.shout("GAME", "%s take it" % Menu.CREWS[set_.mine if e.team == 0 else set_.theirs].name.capitalize(), hud.tone_of(e.team))
# What somebody by hand just did, and what the game was worth.
func earned(e: Dictionary):
	if e.kind == "handle":
		if cups.one_of("moves", e.move.trim_suffix("_out")) >= 15: cups.win("whole_bag")
		return
	if e.kind == "slam": first["dunk"] = true
	if world.practice: return
	match e.kind:
		"ankles": if e.big: cups.win("ankles")
		"slam":
			cups.win("dunk")
			if e.over >= 0: cups.win("poster")
			if e.get("oop", false): cups.win("oop")
		"block": cups.win("block")
		"strip": cups.win("steal")
		"lights": cups.win("lights")
		"score":
			if e.green:
				greens += 1
				cups.win("green")
				if greens >= 3: cups.win("green_machine")
func honours(team: int):
	greens = 0
	if world.practice: return
	var teams: Array = mine.values().map(func (i): return world.men[i].team)
	if team in teams:
		cups.win("first_win")
		if cups.add("wins") >= 10: cups.win("ten_wins")
		if set_.per == 3: cups.win("full_run")
		# These only against the computer.
		if not (1 - team) in teams:
			if set_.level == 3: cups.win("legend")
			if set_.to >= 11 and world.score[1 - team] <= 3: cups.win("lockdown")
	cups.keep()
func big(t: float): if set_.slow: slow = maxf(slow, t)
func buzz(i: int, a: float, b: float, t: float):
	if not set_.rumble: return
	for s in mine: if mine[s] == i: pads.rumble(s, a, b, t)

func show_(dt: float, real: float):
	var a := clampf(acc * 60.0, 0, 1); var p: Vector3 = ball0.lerp(world.ball.p, a); if ball0.distance_to(world.ball.p) > 2.0: p = world.ball.p
	for i in bodies.size():
		var bo = bodies[i]; if not bo.visible: continue
		bo.shown_ball = p; bo.show_(a, dt * (0.34 if slow > 0.0 else 1.0), before[i] if before[i].pos.distance_to(bo.b.pos) < 1.0 else {pos = bo.b.pos, air = bo.b.air, face = bo.b.face}); shades[i].position = Vector3(bo.shown.x, 0.014, bo.shown.y); shades[i].material_override.albedo_color.a = 0.44 / (1.0 + bo.shown_air * 2.5); var lit: bool = world.lights.team == bo.b.team; bo.aura(hud.tone_of(bo.b.team) * dark * (1.0 if lit else 0.12) if mode != "menu" else Color.BLACK)
		for q in bo.steps: if mode == "game": sounds.play("step", clampf(-26.0 + q[1] * 1.9, -24.0, -13.0)); if q[1] > 3.0 and luck.randf() < 0.10: sounds.play("squeak", -20.0)
		bo.steps.clear()
	var lit_: bool = world.lights.team >= 0; dark = move_toward(dark, 1.0 if lit_ and mode != "menu" else 0.0, real * 2.8); place.dim(dark); var g := Color(0.1, 1.0, 0.45, 0.0)
	if world.ball.mode == "shot" and world.ball.get("green", false) and (world.ball.p.y > 2.5 or world.ball.v.y > 0): g.a = 1.0
	elif lit_: g = Color(hud.tone_of(world.lights.team), 0.9)
	place.show_ball(p, world.ball, bodies[world.ball.by].holding() if world.ball.mode == "held" else [], bodies[world.ball.by].square() if world.ball.mode == "held" else null, dt * (0.34 if slow > 0.0 else 1.0), g, 1.0 if g.a > 0.5 and world.ball.mode in ["shot", "pass"] else 0.0)
	under(real)
	match mode:
		"menu":
			if menu.name() == "settings" and menu.tab.settings == 1: var h = world.holder(); eye.follow(world, h if h else world.men[world.ball.get("by", 0)], real, p)
			else: eye.fresh = true; eye.fov = 40; var t := clock * 0.055; var c := Vector3(-0.6, 1.5, 4.6); eye.look_at_from_position(c + Vector3(sin(t) * 8.6, 1.5 + 0.7 * sin(t * 1.7), cos(t) * 7.6 + 0.5), c + Vector3(cos(t) * -2.0, 0, sin(t) * 2.0))
		"select": place.sun.rotation = Vector3(-0.62, 0.62, 0); eye.fov = 34; eye.look_at_from_position(Vector3(-0.30, 1.42, 10.1), Vector3(0.05, 0.98, 6.2))
		"over": eye.follow(world, world.men[0], real, p)
		_: if not mine.is_empty(): eye.follow(world, world.men[mine[0]], real if mode == "game" or (menu.name() == "settings" and menu.tab.settings == 1) else 0.0, p)

# Whoever you play stands in a ring. It slides over when you change to somebody else.
func under(dt: float):
	for s in 2:
		if feet.size() <= s:
			var q := MeshInstance3D.new(); var m := QuadMesh.new(); m.size = Vector2(2.06, 2.06); m.orientation = PlaneMesh.FACE_Y; q.mesh = m; var k := ShaderMaterial.new(); k.shader = preload("feet.gdshader"); k.render_priority = 1; k.set_shader_parameter("second", float(s)); q.material_override = k; q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; q.visible = false; add_child(q); feet.append(q)
		var f: MeshInstance3D = feet[s]; var on: bool = mine.has(s) and mode in ["game", "pause"] and mine[s] < bodies.size() and bodies[mine[s]].visible
		if not on: f.visible = false; continue
		var bo = bodies[mine[s]]; var at := Vector3(bo.shown.x, 0.022, bo.shown.y); var far: float = f.position.distance_to(at)
		f.position = at if not f.visible or far > 9.0 or f.get_meta("who", -1) == mine[s] and far < 0.5 else f.position.move_toward(at, dt * (14.0 + far * 6.0)); if f.position.is_equal_approx(at): f.set_meta("who", mine[s])
		f.rotation.y = bo.shown_face + PI; f.visible = true; var k: ShaderMaterial = f.material_override; var tone: Color = hud.tone_of(bo.b.team); k.set_shader_parameter("tone", tone); k.set_shader_parameter("ball", 1.0 if bo.b.has() else 0.0); k.set_shader_parameter("alpha", 1.0 - 0.35 * clampf(bo.shown_air, 0.0, 1.0))

# ---- Pressing things outside play
func _input(e):
	Pads.meet(e)
	Signs.meet(e)
	if e is InputEventJoypadMotion or (e.is_pressed() and e.is_echo()): return
	var key: int = e.physical_keycode if e is InputEventKey and e.pressed else -1; var btn: int = e.button_index if e is InputEventJoypadButton and e.pressed else -1
	if mode == "game":
		if key == KEY_ESCAPE or btn == JOY_BUTTON_START: pause()
		elif key in [KEY_MINUS, KEY_KP_SUBTRACT] or btn == JOY_BUTTON_DPAD_UP: near_far(-1)
		elif key in [KEY_EQUAL, KEY_KP_ADD] or btn == JOY_BUTTON_DPAD_DOWN: near_far(1)
		elif key == KEY_BRACKETLEFT or btn == JOY_BUTTON_DPAD_LEFT: next_eye(-1)
		elif key == KEY_BRACKETRIGHT or btn == JOY_BUTTON_DPAD_RIGHT: next_eye(1)
		return
	if e is InputEventMouse: return mouse(e)
	var yes: bool = key in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_J] or btn == JOY_BUTTON_A; var no: bool = key in [KEY_ESCAPE, KEY_BACKSPACE, KEY_K] or btn == JOY_BUTTON_B
	if mode != "select" and (key in [KEY_Q, KEY_PAGEUP] or btn == JOY_BUTTON_LEFT_SHOULDER): return menu.leaf(-1)
	if mode != "select" and (key in [KEY_E, KEY_PAGEDOWN] or btn == JOY_BUTTON_RIGHT_SHOULDER): return menu.leaf(1)
	if mode == "select":
		if yes: choose_one(pick.at)
		elif no: unpick()
		elif key == KEY_X or btn == JOY_BUTTON_X: sounds.pick(true); random_rest()
		elif key == KEY_Y or btn == JOY_BUTTON_Y: pick.at = luck.randi() % People.ORDER.size(); sounds.pick(); hovered()
		return
	if yes: menu.press()
	elif no or (btn == JOY_BUTTON_START and mode == "pause"): 
		if mode != "over": menu.back()
func unpick():
	sounds.pick()
	if pick.slots.is_empty(): to_menu(); menu.go("practice" if pick.practice else "play")
	else: pick.slots.pop_back(); hovered()
func near_far(d: int): eye.o.zoom = clampi(eye.o.zoom + d, 0, 10); set_.touched = 1; hud.tell("CAMERA DISTANCE %d" % eye.o.zoom, hud.PAPER); keep_save()
func next_eye(d: int): eye.choose(Eye.ORDER[posmod(Eye.ORDER.find(eye.o.preset) + d, Eye.ORDER.size())]); set_.touched = 0; hud.tell(eye.o.preset, hud.PAPER, -1, 40); keep_save()
func mouse(e):
	var p: Vector2 = hud.get_local_mouse_position() / hud.k
	if e is InputEventMouseButton and e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN] and mode != "select": return menu.move(-1 if e.button_index == MOUSE_BUTTON_WHEEL_UP else 1)
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_RIGHT: return unpick() if mode == "select" else menu.back()
	for h in hud.hits:
		if not h[0].has_point(p): continue
		var press: bool = e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT
		if mode == "select":
			if pick.at != h[1]: pick.at = h[1]; sounds.pick(); hovered()
			if press: choose_one(h[1])
		else:
			if menu.at != h[1]: menu.at = h[1]; sounds.pick()
			if press:
				if h.size() > 3: menu.leaf(h[3] - int(menu.tab[menu.name()]))
				elif h.size() > 2:
					if h[2].has_point(p): menu.touch(h[1], (p.x - h[2].position.x) / h[2].size.x)
				else: menu.press()
		return
func steer_menu():
	if mode == "game": nav = {}; return
	var d := Vector2i.ZERO
	for j: int in Pads.all():
		var s := Vector2(Input.get_joy_axis(j, JOY_AXIS_LEFT_X), Input.get_joy_axis(j, JOY_AXIS_LEFT_Y))
		if absf(s.y) > 0.6 and absf(s.y) > absf(s.x): d.y = int(signf(s.y))
		elif absf(s.x) > 0.6: d.x = int(signf(s.x))
		for q in [[JOY_BUTTON_DPAD_UP, Vector2i(0, -1)], [JOY_BUTTON_DPAD_DOWN, Vector2i(0, 1)], [JOY_BUTTON_DPAD_LEFT, Vector2i(-1, 0)], [JOY_BUTTON_DPAD_RIGHT, Vector2i(1, 0)]]: if Input.is_joy_button_pressed(j, q[0]): d = q[1]
	for q in [[KEY_UP, Vector2i(0, -1)], [KEY_W, Vector2i(0, -1)], [KEY_DOWN, Vector2i(0, 1)], [KEY_S, Vector2i(0, 1)], [KEY_LEFT, Vector2i(-1, 0)], [KEY_A, Vector2i(-1, 0)], [KEY_RIGHT, Vector2i(1, 0)], [KEY_D, Vector2i(1, 0)]]: if Input.is_physical_key_pressed(q[0]): d = q[1]
	if d == Vector2i.ZERO: nav = {}; return
	var now := Time.get_ticks_msec()
	if nav.get("d") != d: nav = {d = d, next = now + 330}
	elif now < nav.next: return
	else: nav.next = now + 85
	if mode == "select": pick.at = posmod(pick.at + (d.x if d.x != 0 else d.y), People.ORDER.size()); sounds.pick(); hovered()
	else: menu.go_way(d)
# A computer that cannot keep up gets a softer picture, not a slower game.
var laggy := 0.0
func ease_off(dt: float):
	if DisplayServer.get_name() == "headless" or dt > 0.09: return
	laggy = clampf(laggy + (dt if dt > 0.0215 else -dt * 0.6), 0.0, 4.0)
	if laggy < 3.0: return
	laggy = 0.0; var v := get_viewport()
	if v.msaa_3d == Viewport.MSAA_4X: v.msaa_3d = Viewport.MSAA_2X
	elif v.scaling_3d_scale > 0.8: v.scaling_3d_scale = 0.75
	elif v.msaa_3d != Viewport.MSAA_DISABLED: v.msaa_3d = Viewport.MSAA_DISABLED
	elif v.scaling_3d_scale > 0.6: v.scaling_3d_scale = 0.6
