extends Node3D
# What one sees when steel meets something: sparks, water and dust of the drowned, straw, chips of stone, dust under feet, the pale trail of a blade.
# Only listens to ring.events (play/EVENTS.md) and changes nothing. Each effect is a small scene beside this file, to be changed in the editor.
const Trail := preload("trail.gd")
const SCENES := {sparks = [preload("sparks.tscn"), 5], spray = [preload("spray.tscn"), 4], mist = [preload("mist.tscn"), 4], dust = [preload("dust.tscn"), 5], straw = [preload("straw.tscn"), 3], chips = [preload("chips.tscn"), 3], step = [preload("step.tscn"), 10], landing = [preload("landing.tscn"), 2]}
const FLASH := 0.07          # seconds the light of a spark lasts
var ring: Node; var pool := {}; var next := {}; var trails := {}; var flash := OmniLight3D.new(); var flash_left := 0.0; var waiting: Array = []
func listen(r: Node) -> void:
	ring = r; var e: Node = ring.events
	for k: String in SCENES:
		pool[k] = []; next[k] = 0
		for i: int in SCENES[k][1]: var p: GPUParticles3D = SCENES[k][0].instantiate(); add_child(p); pool[k].append(p)
	flash.light_color = Color(1.0, 0.76, 0.46); flash.omni_range = 3.2; flash.light_energy = 0.0; flash.visible = false; flash.light_bake_mode = Light3D.BAKE_DISABLED; add_child(flash)
	e.hit.connect(hit); e.struck.connect(struck); e.blocked.connect(func(_who: Node3D, place: Vector3, way: Vector3) -> void: steel(place, way, false))
	e.cut.connect(func(who: Node3D, _blow: String, on: bool) -> void: trail(who).draw(on))
	e.broken.connect(func(who: Node3D, _what: String) -> void: puff("mist", who.global_position + Vector3.UP * who.tall * 0.65, Vector3.UP, 1.0))
	e.landed.connect(func(height: float) -> void: if height > 0.45: puff("landing", ring.player.global_position + Vector3.UP * 0.05, Vector3.UP, clampf(height / 2.5, 0.3, 1.0)))
	e.stepped.connect(func(who: Node3D, place: Vector3, speed: float) -> void: if speed > 2.4 and near(place): puff("step", place + Vector3.UP * 0.04, (Vector3.UP - forward(who) * 0.7), clampf(speed / 6.4, 0.4, 1.0)))
	e.rolled.connect(func(who: Node3D, back: bool) -> void: if near(who.global_position): puff("dust", who.global_position + Vector3.UP * 0.12, Vector3.UP * 0.5 + forward(who) * (0.8 if back else -0.8), 0.6))
func near(place: Vector3) -> bool: var c := get_viewport().get_camera_3d(); return c == null or c.global_position.distance_squared_to(place) < 400.0
func forward(who: Node3D) -> Vector3: return Vector3(sin(who.yaw), 0, cos(who.yaw)) if "yaw" in who else Vector3.ZERO
# one of the pool, looking along `way`; much = how many of its particles, 0 to 1
func puff(kind: String, place: Vector3, way: Vector3, much := 1.0) -> void:
	var p: GPUParticles3D = pool[kind][next[kind]]; next[kind] = (next[kind] + 1) % pool[kind].size(); if way.length_squared() < 0.0001: way = Vector3.UP
	way = way.normalized(); p.global_transform = Transform3D(Basis.looking_at(way, Vector3.RIGHT if absf(way.y) > 0.9 else Vector3.UP), place); p.amount_ratio = clampf(much, 0.1, 1.0); p.restart()
func hit(kind: String, strength: String, place: Vector3, way: Vector3) -> void:
	var hard := strength != "small"
	if kind == "cloth": waiting.append({place = place, way = way, hard = hard, straw = false}); return          # who it was comes with `struck`, in the same tick
	if kind == "straw": puff("straw", place, -way + Vector3.UP * 0.3, 0.4); puff("dust", place, -way * 0.4, 0.25); return          # an arrow in a target
	if kind == "stone" and arrow(place): puff("sparks", place, -way + Vector3.UP * 0.35, 0.12); puff("chips", place, -way + Vector3.UP * 0.4, 0.3); puff("dust", place, -way * 0.4 + Vector3.UP * 0.2, 0.35); return
	steel(place, way, hard)
	if kind == "stone": puff("chips", place, -way + Vector3.UP * 0.6, 1.0 if hard else 0.6); puff("dust", place, -way * 0.4 + Vector3.UP * 0.3, 0.6)
	elif hard: puff("mist", place, way, 0.5)
func arrow(place: Vector3) -> bool:          # was it an arrow? One that flies has its last stretch through this place
	return ring.arrows.flying.any(func(a: Dictionary) -> bool: return Geometry3D.get_closest_point_to_segment(place, a.was, a.at).distance_to(place) < 0.02)
func struck(_by: Node3D, whom: Node3D, _damage: float, _stop: float) -> void: if not waiting.is_empty() and "sort" in whom: waiting[-1].straw = whom.sort == "straw"
func steel(place: Vector3, way: Vector3, hard: bool) -> void:
	puff("sparks", place, way + Vector3.UP * 0.35, 1.0 if hard else 0.6); flash.global_position = place - way.normalized() * 0.15 + Vector3.UP * 0.1; flash_left = FLASH * (1.5 if hard else 1.0); flash.visible = true
func body(h: Dictionary) -> void:
	var way: Vector3 = h.way + Vector3.UP * 0.25
	if h.straw: puff("straw", h.place, way, 1.0 if h.hard else 0.65); puff("dust", h.place, h.way * 0.5, 0.45); return
	puff("spray", h.place, way, 1.0 if h.hard else 0.6); puff("mist", h.place, h.way * 0.6 + Vector3.UP * 0.1, 1.0 if h.hard else 0.6)
func trail(who: Node3D) -> Trail:
	if not trails.has(who): trails[who] = Trail.new(); add_child(trails[who]); trails[who].build(who)
	return trails[who]
func _process(dt: float) -> void:
	for h: Dictionary in waiting: body(h)
	waiting.clear()
	if flash_left > 0.0: flash_left -= dt; flash.light_energy = maxf(0.0, flash_left / FLASH) * 2.6; flash.visible = flash_left > 0.0
