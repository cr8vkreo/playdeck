extends Node3D
# Vigil Reborn. Puts an arena, the player, whoever waits in it and the listeners together. Which arena: ARENA, or --arena=res://... on the command line.
const Moves := preload("moves.gd")
const Events := preload("events.gd")
const Fighter := preload("fighter.gd")
const Foe := preload("foe.gd")
const Ithrane := preload("foes/ithrane.gd")
const Straw := preload("straw.gd")
const Arrows := preload("arrows.gd")
const Stone := preload("stone.gd")
const Waves := preload("waves.gd")
const Wave := preload("wave.gd")
const Hands := preload("hands.gd")
const Eye := preload("eye.gd")
const Impact := preload("impact.gd")
const Plain := preload("plain/bars.gd")
const ARENA := "res://world/arena.tscn"; const YARD := "res://play/yard/Yard.tscn"          # the plain yard: for the checks, and when there is no arena
const BOSS := Vector3(0, 0, -6)          # where Ithrane comes down when the arena has no Foe_ithrane_1
const LISTENERS := {hud = "res://ui/hud.gd", sounds = "res://sfx/sounds.gd", fx = "res://fx/fx.gd"}          # each has listen(ring)
const BAG := ["great", "axe", "bow"]          # what the player carries, until there are things to find (step 2)
var from := ARENA; var begin_with := Stone.FIRST; var start := Vector3.ZERO          # the checks set the first two before they add the ring
var launcher := {}          # filled by CR8V Station: {home = Callable, ...}
var events := Events.new(); var hands := Hands.new(); var eye := Eye.new(); var impact := Impact.new(); var arena: Node3D; var player: Fighter; var stone: Stone; var waves := Waves.new(); var arrows := Arrows.new(); var circles := Wave.new(); var foes: Array = []; var listeners := {}; var smooth_before := 0

func _ready() -> void:
	smooth_before = get_viewport().msaa_3d; get_viewport().msaa_3d = Viewport.MSAA_4X; events.name = "Events"; add_child(events); add_child(hands)
	for a: String in OS.get_cmdline_user_args(): if a.begins_with("--arena="): from = a.trim_prefix("--arena=")
	if not ResourceLoader.exists(from): from = YARD
	arena = (load(from) as PackedScene).instantiate(); add_child(arena); fill()
	add_child(eye); eye.begin(player, foes, hands, events); add_child(impact); impact.begin(events, eye, hands, player); hands.orders = player.orders; hands.pause.connect(pause)
	for k: String in LISTENERS: if ResourceLoader.exists(LISTENERS[k]): listeners[k] = load(LISTENERS[k]).new(); add_child(listeners[k]); listeners[k].listen(self)
	if not listeners.has("hud"): var b := Plain.new(); add_child(b); b.listen(self)
	catch_mouse(true)
func _exit_tree() -> void: get_viewport().msaa_3d = smooth_before; catch_mouse(false); get_tree().paused = false
func fill() -> void:
	var mark := arena.find_child("Start", true, false) as Node3D; start = mark.global_position; player = Fighter.new(); add_child(player); player.build(events, start, mark.global_rotation.y, "keeper", "great"); player.bag = BAG.duplicate()
	for m in arena.find_children("Foe_*", "Node3D", true, false):
		var sort: String = m.name.split("_")[1]; if not Moves.foes.has(sort): continue
		enter(sort, m.global_position, m.global_rotation.y)
	if not arena.find_children("Stone_*", "Node3D", true, false).is_empty():          # as many bodies as the endless foes need at once
		for sort: String in Moves.waves.bodies: while foes.filter(func(f: Foe) -> bool: return f.sort == sort).size() < int(Moves.waves.bodies[sort]): enter(sort, start, 0.0).spare = true
		if not foes.any(func(f: Foe) -> bool: return f.sort == "ithrane"): enter("ithrane", BOSS, 0.0)
	var all := [player] + foes
	arrows.events = events; arrows.player = player; add_child(arrows); circles.events = events; circles.ring = self; add_child(circles)
	for f: Fighter in all: f.mates = all; f.flights = arrows; f.circles = circles
	waves.begin(self); add_child(waves); stone = Stone.new(); add_child(stone); stone.begin(self); ground()
func enter(sort: String, at: Vector3, yaw: float) -> Foe:
	var f: Foe = (Straw if sort == "straw" else Ithrane if sort == "ithrane" else Foe).new(); add_child(f); f.setup(events, at, yaw, sort); foes.append(f); if f.mind: f.mind.target = player; f.mind.eye = eye
	return f
# Godot's navigation over everything solid in the arena, unless the arena brings its own.
func ground() -> void:
	if not arena.find_children("*", "NavigationRegion3D", true, false).is_empty(): return
	var m := NavigationMesh.new(); m.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS; m.geometry_collision_mask = 1; m.agent_radius = 0.5; m.agent_height = 2.0; m.agent_max_climb = 0.25; m.agent_max_slope = 42.0
	var d := NavigationMeshSourceGeometryData3D.new(); NavigationServer3D.parse_source_geometry_data(m, d, arena); NavigationServer3D.bake_from_source_geometry_data(m, d); var r := NavigationRegion3D.new(); r.navigation_mesh = m; add_child(r)
func again() -> void:          # everybody back to the beginning, the same foes again
	arrows.forget(); circles.forget(); player.fresh(start, (arena.find_child("Start", true, false) as Node3D).global_rotation.y); player.collision_layer = player.BODIES; stone.call_up(stone.called, true); hands.let_go(); eye.loose()
func catch_mouse(on: bool) -> void: if DisplayServer.get_name() != "headless": Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if on else Input.MOUSE_MODE_VISIBLE
func pause() -> void: var on := not get_tree().paused; get_tree().paused = on; hands.let_go(); catch_mouse(not on)
func leave() -> void:
	if launcher.has("home"): launcher.home.call()
	else: get_tree().quit()
func _notification(what: int) -> void: if what == NOTIFICATION_APPLICATION_FOCUS_OUT and is_inside_tree() and not get_tree().paused and not OS.has_feature("headless") and not "--film" in OS.get_cmdline_user_args(): pause()
func _physics_process(_dt: float) -> void:
	player.foes_awake = foes.any(func(f: Foe) -> bool: return f.mind != null and f.alive() and f.mind.awake and f.position.distance_to(player.position) < Moves.feel.breath.awake)
	if not player.alive() and player.t > Moves.feel.react.again or player.position.y < -20.0: again()
