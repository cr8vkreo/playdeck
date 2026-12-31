extends Node3D
# All arrows of the arena: those that fly (rules, sixty times a second, a straight line between two ticks, so nothing is too thin for them) and those that stick.
const Moves := preload("moves.gd")
const Plain := preload("plain/arms.gd")
const SCENE := "res://arms/arrow.glb"
const LONG := 0.812; const DEEP := 0.10; const THICK := 0.02; const PARTS := 6; const KEPT := 40; const BROKEN := 6.0          # length, how deep it sticks; most that lie about; seconds a broken one is seen
const MEET := 0.12          # seconds in which the picture goes over from the arrow on the bow to the real path
var b: Dictionary = Moves.feel.bow; var flying: Array = []; var stuck: Array = []; var struck := 0; var events: Node; var player: Node3D

static func model() -> Node3D: return (load(SCENE) as PackedScene).instantiate() if ResourceLoader.exists(SCENE) else Plain.arrow()
static func along(n: Node3D, tip: Vector3, way: Vector3) -> void: var d := way.normalized(); n.global_transform = Transform3D(across(d), tip - d * LONG)
static func across(d: Vector3) -> Basis: var x := d.cross(Vector3.UP if absf(d.y) < 0.99 else Vector3.RIGHT).normalized(); return Basis(x, d, x.cross(d))          # an arrow lies along its +Y, nock at the origin
func launch(by: Node3D, from: Vector3, tip: Vector3, v: Vector3, info: Dictionary) -> void:
	var a := {by = by, was = tip, at = tip, v = v, way = 0.0, info = info, through = [], age = 0.0, node = model(), off = Vector3.ZERO}; add_child(a.node); along(a.node, tip, v)
	if by.figure.tip != Vector3.INF: a.off = (by.figure.tip - tip).limit_length(0.6)
	if not test(a, from, tip): flying.append(a)          # somebody or a wall may already stand between him and the point
func clean() -> void: for a: Dictionary in flying + stuck: if is_instance_valid(a.node): a.node.queue_free()
func forget() -> void: clean(); flying.clear(); stuck.clear()

func _physics_process(dt: float) -> void:
	for a: Dictionary in flying.duplicate():
		a.was = a.at; a.at += a.v * dt + Vector3.DOWN * float(b.fall) * dt * dt / 2; a.v.y -= float(b.fall) * dt; a.age += dt; a.way += a.was.distance_to(a.at)
		if test(a, a.was, a.at): flying.erase(a)
		elif a.way > b.gone: flying.erase(a); a.node.queue_free()
	for a: Dictionary in stuck.duplicate():
		a.age += dt; if not is_instance_valid(a.node): stuck.erase(a); continue
		if not a.whole:
			if a.age > BROKEN: a.node.queue_free(); stuck.erase(a)
		elif player.alive() and a.age > 0.4 and (a.whom == null or not a.whom.alive()) and player.bow.arrows < b.most:
			var to: Vector3 = a.node.global_position - player.global_position; if Vector2(to.x, to.z).length() < b.near and to.y > -1.0 and to.y < 2.2: a.node.queue_free(); stuck.erase(a); player.bow.arrows += 1; events.took.emit("arrow")
# One stretch of the way. True when it ends there.
func test(a: Dictionary, from: Vector3, to: Vector3) -> bool:
	var wall := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, 1)); var end: Vector3 = wall.position if not wall.is_empty() else to
	for i in PARTS:
		var p := from.lerp(end, i / float(PARTS)); var q := from.lerp(end, (i + 1) / float(PARTS)); var found := {}; var least := THICK
		for m: Node3D in a.by.mates:
			if m == a.by or not m.alive() or m in a.through: continue
			if m.get("mind") and not m.mind.awake and m.mind.target == a.by and Geometry3D.get_closest_point_to_segment(m.global_position + Vector3.UP * 1.4, p, q).distance_to(m.global_position + Vector3.UP * 1.4) < b.alarm: m.mind.alarm()
			for c: Array in m.figure.capsules():
				var n := Geometry3D.get_closest_points_between_segments(p, q, c[0], c[1]); var gap: float = n[0].distance_to(n[1]) - c[2]
				if gap < least: least = gap; found = {whom = m, part = c[3], place = n[0]}
		if not found.is_empty() and land(a, found): return true
	if wall.is_empty(): return false
	events.hit.emit(wall.collider.get_meta("kind", "stone"), "small", wall.position, a.v.normalized()); stay(a, wall.position, null, ""); return true
func land(a: Dictionary, f: Dictionary) -> bool:
	var h: Dictionary = a.info.duplicate(); if f.part == "head": h.damage *= float(b.head)
	h.place = f.place; h.direction = a.v.normalized(); var m: Node3D = f.whom; var guards: bool = m.guard_t >= m.feel.guard.up; var before: float = m.health; var seconds: float = m.receive(h)
	if seconds < 0.0: a.through.append(m); return false          # rolled through
	events.struck.emit(a.by, m, h.damage, seconds)
	if guards and before - m.health < h.damage * 0.9: a.node.queue_free()          # it breaks on the weapon
	else: stay(a, f.place, m, f.part)
	return true
func stay(a: Dictionary, place: Vector3, whom: Node3D, part: String) -> void:
	struck += 1; a.whole = struck % 2 == 1; a.whom = whom; a.age = 0.0; a.off = Vector3.ZERO; along(a.node, place + a.v.normalized() * DEEP, a.v); stuck.append(a)          # every second one breaks
	if whom: whom.figure.pin(a.node, part)
	if stuck.size() > KEPT: var old: Dictionary = stuck.pop_front(); if is_instance_valid(old.node): old.node.queue_free()
func _process(_dt: float) -> void:
	var f := clampf(Engine.get_physics_interpolation_fraction(), 0.0, 1.0)
	for a: Dictionary in flying: var x: float = 1.0 - smoothstep(0.0, MEET, a.age - (1.0 - f) / 60.0); along(a.node, (a.was as Vector3).lerp(a.at, f) + a.off * x, a.v)
