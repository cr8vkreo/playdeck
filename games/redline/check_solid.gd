extends SceneTree
# Close attention: does any car, van, lorry or wreck stand inside another? Measured on what is drawn, not on what the rules think.
# PART=race:TRACK | run:TRACK
const NONE := {x = 0.0, gas = 0.0, stop = 0.0, brake = false, boost = 0}
const FREE := 0.25          # metres of bodywork that may give way
var bad := 0; var r: Node
func _initialize() -> void: go.call_deferred()
func ok(v: bool, what: String) -> void: if not v: bad += 1; print("WRONG: ", what)
static func deep(a: Transform3D, ha: Vector3, b: Transform3D, hb: Vector3) -> float:          # how far two boxes are in each other
	var d := b.origin - a.origin; var axes: Array = [a.basis.x, a.basis.y, a.basis.z, b.basis.x, b.basis.y, b.basis.z]; var best := 99.0
	for i in 3: for j in 3: axes.append(axes[i].cross(axes[3 + j]))
	for n: Vector3 in axes:
		if n.length_squared() < 0.01: continue
		n = n.normalized(); var far := absf(a.basis.x.dot(n)) * ha.x + absf(a.basis.y.dot(n)) * ha.y + absf(a.basis.z.dot(n)) * ha.z + absf(b.basis.x.dot(n)) * hb.x + absf(b.basis.y.dot(n)) * hb.y + absf(b.basis.z.dot(n)) * hb.z
		best = minf(best, far - absf(d.dot(n))); if best <= 0.0: return 0.0
	return best
func boxes(g: Node3D) -> Array:
	var out := []
	for c: RefCounted in g.racers + g.cops:
		var n: Node3D = g.looks[c].car; if c.d > 500.0: continue
		var b: AABB = n.body.mesh.get_aabb(); var t: Transform3D = n.body.global_transform; var kind_: String = "wreck" if c.wrecked > 0.0 else "ghost" if c.ghost > 0.0 else c.who if c.who != "rival" else "car"
		out.append([kind_, Transform3D(t.basis.orthonormalized(), t * b.get_center()), b.size * 0.5 - Vector3(0.08, 0.1, 0.10), c])
	for t: Dictionary in g.traffic:
		var b: AABB = t.node.mesh.get_aabb(); var x: Transform3D = t.node.global_transform; out.append([("loose " if t.gone > 0.0 else "") + ("lorry" if g.others.big(t.kind) else "car"), Transform3D(x.basis.orthonormalized(), x * b.get_center()), b.size * 0.5 - Vector3(0.08, 0.1, 0.10), t])
	if g.law_: for o: Dictionary in g.law_.posts: for u: Dictionary in o.units: if u.car.visible and not g.looks.values().any(func(l: Dictionary) -> bool: return l.car == u.car): var b: AABB = u.car.body.mesh.get_aabb(); var x: Transform3D = u.car.body.global_transform; out.append([u.state + " patrol", Transform3D(x.basis.orthonormalized(), x * b.get_center()), b.size * 0.5 - Vector3(0.08, 0.1, 0.10), u])
	return out
func go() -> void:
	var p := OS.get_environment("PART").split(":"); seed(11); r = load("res://Ring.tscn").instantiate(); root.add_child(r); r.set_process(false); r.track = p[1]; var frames := 0; var said := {}; var worst := {}; var long_ := OS.get_environment("LONG").to_float() if OS.has_environment("LONG") else 150.0
	var first := true
	while frames < long_ * 60.0:
		if first or r.mode != "race" or not is_instance_valid(r.race): r.begin(p[0]); first = false
		var g: Node3D = r.race; if not g.minds.has(g.me): g.brain(g.me, 0.75)
		g.auto = true; g.step(1.0 / 60.0, NONE); g.me.frozen = false; frames += 1; if p[0] == "run": g.stage = maxi(g.stage, 4); g.me.hurt = 0.0
		if p[0] == "run" and g.me.total - g.run_from > r.road.len * 0.955 and g.me.wrecked <= 0.0 and g.me.d < 500.0: r.cross_over(); continue
		if g.racers.all(func(c: RefCounted) -> bool: return c.done): r.back_now(); continue
		if frames % 2: continue
		var all := boxes(g)
		for h: Dictionary in g.hazards: if h.get("mover", false) and not h.get("soft", false) and absf(r.road.gap(g.me.s, h.s)) < 500.0:
			for a: Array in all:
				if not a[3] is RefCounted and (not a[3].has("kind") or a[3].has("ride")): continue          # those on the deck of the carrier are meant to be there
				var t: Array = g.contact.thing(0 if a[3] is RefCounted else 2, a[3]); var o: Array = g.contact.between(t, g.contact.thing(5, h)); if o.is_empty() or o[1] < FREE: continue
				var k: String = a[0] + " in " + h.why; said[k] = said.get(k, 0) + 1; if o[1] > worst.get(k, [0.0])[0]: worst[k] = [snappedf(o[1], 0.01), snappedf(frames / 60.0, 0.1), "s %.0f" % h.s]
		for i in all.size(): for j in range(i + 1, all.size()):
			var a: Array = all[i]; var b: Array = all[j]; if a[1].origin.distance_squared_to(b[1].origin) > 60.0: continue
			if absf(r.road.gap(g.me.s, a[3].s)) > 600.0: continue          # not even drawn
			var q := deep(a[1], a[2], b[1], b[2]); if q < FREE: continue
			var l := [a[0], b[0]]; l.sort(); var key: String = l[0] + " in " + l[1]; said[key] = said.get(key, 0) + 1
			if OS.has_environment("WHY") and said[key] % 12 == 1 and is_instance_valid(g.contact): var k: RefCounted = g.contact; print("why ", key, " ", snappedf(q, 0.01), " me ", snappedf(r.road.gap(g.me.s, a[3].s), 1), "  ", k.thing(0 if a[3] is RefCounted else 2, a[3]).slice(2), " / ", k.thing(0 if b[3] is RefCounted else 2, b[3]).slice(2))
			if q > worst.get(key, [0.0])[0]: worst[key] = [snappedf(q, 0.01), snappedf(frames / 60.0, 0.1), "s %.0f d %.1f/%.1f" % [a[3].s, a[3].d, b[3].d]]
	var total := 0; for k: String in said: total += said[k]; print("solid ", k, ": ", said[k], " times, worst ", worst[k])
	ok(total <= int(long_ * 0.08), "%d looks at one car inside another in %d s" % [total, int(long_)])
	r.free(); print("REDLINE solid:", ":".join(p), " ", "ALL GOOD" if bad == 0 else "%d WRONG" % bad); quit(bad)
