extends Node3D
# A circle on the floor that hurts whoever it passes: the ring of fire of a blow into the ground, a beat of wings, the shock of a landing. All the same thing with other numbers:
#   kind; place; from, to: radius in metres; speed: metres a second (0: the whole circle at once); height: whose feet are higher is missed; damage, stance, strength, push, unguardable; delay: seconds before it starts.
# It goes through receive() like a blade, so rolling, guarding and standing still after a hit are the same. Walls do not stop it.
const THICK := 0.45; const ONCE := 0.10          # metres of the running ring that hurt; seconds a whole circle does
var events: Node; var ring: Node; var running: Array = []

# As a blow begins to cut. spared: whom the blade itself has hit.
func send(by: Node3D, w: Dictionary, spared := {}) -> void: start(by, by.position + by.forward() * float(w.ahead), w, spared)
func start(by: Node3D, place: Vector3, w: Dictionary, spared := {}) -> void:
	running.append({by = by, place = place, w = w, t = -float(w.get("delay", 0.0)), done = spared, sent = false, seen = null})
func forget() -> void:
	for c: Dictionary in running: if c.seen: c.seen.queue_free()
	running.clear()
func radius(c: Dictionary) -> float: return minf(c.w.to, float(c.w.from) + float(c.w.speed) * maxf(0.0, c.t)) if c.w.speed > 0.0 else float(c.w.to)
func _physics_process(dt: float) -> void:
	for c: Dictionary in running.duplicate():
		if c.by.stop > 0 and c.w.speed == 0.0: continue
		var w: Dictionary = c.w; var was := radius(c) if c.sent else float(w.from); c.t += dt; if c.t < 0.0: continue
		if not c.sent: c.sent = true; events.waved.emit(w.kind, c.place, float(w.from), float(w.to), float(w.speed)); show_it(c)
		var now := radius(c)
		for m: Node3D in c.by.mates:
			if m == c.by or c.done.has(m) or not m.alive() or "sort" in m: continue          # foes do not hurt each other with it
			var off: Vector3 = m.position - c.place; var high := off.y; off.y = 0; var far := off.length()
			if high >= float(w.height) or high < -1.0: continue
			if far - m.half > now or w.speed > 0.0 and far + m.half < was - THICK: continue
			var way := off.normalized() if far > 0.1 else c.by.forward() as Vector3
			var seconds: float = m.receive({by = c.by, damage = float(w.damage), stance = float(w.stance), strength = w.strength, place = m.position + Vector3.UP * minf(1.1, w.height), direction = way, seconds = 0.06, unguardable = w.get("unguardable", false)}.merged({push = w.push} if w.has("push") else {}))
			if seconds < 0.0: continue
			c.done[m] = true; events.struck.emit(c.by, m, float(w.damage), seconds)
		if now >= float(w.to) and (w.speed > 0.0 or c.t >= ONCE - 0.001): running.erase(c); if c.seen: c.seen.fade()
# A plain ring of light until fx/fx.gd has a function "waved".
func show_it(c: Dictionary) -> void:
	if c.w.speed == 0.0 or ring.listeners.has("fx") and ring.listeners.fx.has_method("waved"): return
	c.seen = Plain.new(); add_child(c.seen); c.seen.begin(self, c)
class Plain extends MeshInstance3D:
	var wave: Node3D; var c: Dictionary; var left := 1.0; var ending := false; var paint := StandardMaterial3D.new()
	func begin(w: Node3D, c_: Dictionary) -> void:
		wave = w; c = c_; var t := CylinderMesh.new(); t.top_radius = 1.0; t.bottom_radius = 1.0; t.height = 1.0; t.cap_top = false; t.cap_bottom = false; t.radial_segments = 64; t.rings = 1; mesh = t
		paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; paint.cull_mode = BaseMaterial3D.CULL_DISABLED; paint.albedo_color = Color("ff7a2a"); material_override = paint; cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; _process(0.0)
	func fade() -> void: ending = true
	func _process(dt: float) -> void:
		if ending: left -= dt / 0.25
		if left <= 0.0: queue_free(); return
		var f := Engine.get_physics_interpolation_fraction() / 60.0; var r: float = minf(c.w.to, maxf(0.05, float(c.w.from) + float(c.w.speed) * maxf(0.0, c.t + f - 1.0 / 60))); global_position = c.place + Vector3.UP * float(c.w.height) / 2; scale = Vector3(r, c.w.height, r); paint.albedo_color.a = 0.75 * left
