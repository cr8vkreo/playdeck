extends "yard.gd"
# Halcyon Lane: a model street put up in the desert for a test nobody ever called off. Two houses that look at each
# other across a corner, a filling station with a roof to stand on, a trailer court, and a lorry stuck in the middle.
# x runs along the street, west team at -x. Everything that matters for a fight is the same from either end.
const EDGE := Vector2(33.0, 24.0)
const SEA := Color(0.36, 0.60, 0.58); const CORAL := Color(0.86, 0.52, 0.40); const CREAM := Color(0.93, 0.89, 0.78); const WHITE := Color(1.05, 1.03, 0.98); const SUNNY := Color(0.90, 0.72, 0.36); const MINT := Color(0.62, 0.74, 0.62)
const START := [[Vector3(-30.4, 0, -13), Vector3(-30.6, 0, -6.5), Vector3(-30.0, 0, -1.6), Vector3(-30.0, 0, 2.6), Vector3(-30.6, 0, 8.0), Vector3(-29.8, 0, 13.5)], [Vector3(30.4, 0, 13), Vector3(30.6, 0, 6.5), Vector3(30.0, 0, 1.6), Vector3(30.0, 0, -2.6), Vector3(30.6, 0, -8.0), Vector3(29.8, 0, -13.5)]]
# more places to come back in, for when the ends are not safe
const ELSE := [Vector3(-26, 0, -21), Vector3(26, 0, 21), Vector3(-26.5, 0, 20.5), Vector3(26.5, 0, -21.2), Vector3(-4, 0, -21.5), Vector3(4, 0, 21.5), Vector3(-1.5, 0, 14), Vector3(1.5, 0, -14), Vector3(-18, 0, 20.4), Vector3(18, 0, -22.6)]
var things := {}                # prop -> [[where, tint, rust]...]
var plan: Array = []            # what the little map draws: [corners, tone]
var posts: Array = []           # good places to look out from: [where, looking]
var map: RID; var region: RID
var under := Transform3D.IDENTITY

func home() -> Vector3: return START[0][2]
func build() -> void:
	luck.seed = 41; light(); lay(); edge(); house(Transform3D(Basis(), Vector3(-22, 0, -8.2)), SEA, 0); house(Transform3D(Basis(Vector3.UP, PI), Vector3(22, 0, 8.2)), CORAL, 1)
	station(Transform3D(Basis(), Vector3(8, 0, -10.4))); court(Transform3D(Basis(Vector3.UP, PI), Vector3(-8, 0, 10.4))); street(); stand(); outside(); finish(); find_ways()
func light() -> void:
	super(); sun.light_color = Color("ffe9c8"); sun.light_energy = 2.05; env.ambient_light_color = Color("b6c2d6"); env.ambient_light_energy = 0.80
func at(u: float, v: float, y := 0.0) -> Vector3: return under * Vector3(u, y, -v)
func yaw_() -> float: return under.basis.get_euler().y
func bx(skin: String, u: float, y: float, v: float, w: float, h: float, d: float, tint := Color.WHITE, how := {}) -> void:      # a box in the plan of whatever is being built
	how = how.duplicate(); how.yaw = how.get("yaw", 0.0) + yaw_(); how.skirt = how.get("skirt", false); if not how.has("low"): how.low = false
	box(skin, at(u, v, y), Vector3(w, h, d), tint, how)
func put(what: String, where: Vector3, yaw := 0.0, tint := Color.WHITE, rust := 0.5) -> void:
	if not things.has(what): things[what] = []
	things[what].append([Transform3D(Basis(Vector3.UP, yaw), where), tint, rust])
func set_(what: String, u: float, v: float, yaw := 0.0, tint := Color.WHITE, y := 0.0, rust := 0.12) -> void: put(what, at(u, v, y), yaw + yaw_(), tint, rust)
func rect(a: Vector3, b: Vector3, tone: int) -> void: plan.append([Rect2(minf(a.x, b.x), minf(a.z, b.z), absf(b.x - a.x), absf(b.z - a.z)), tone])

# A wall from one point of the plan to another, seen clockwise from above, its outside on the left hand.
# holes: [from, to, low, high] in metres along it.
func side(u0: float, v0: float, u1: float, v1: float, y: float, h: float, holes: Array, outer: Array, inner: Array, frame := WHITE, thick := 0.20) -> void:
	var a := at(u0, v0); var b := at(u1, v1); var long := a.distance_to(b); var d := (b - a) / long; var n := Vector3(d.z, 0, -d.x); var yaw := -atan2(d.z, d.x)
	var slab := func (s0: float, s1: float, y0: float, y1: float) -> void:
		if s1 - s0 < 0.01 or y1 - y0 < 0.01: return
		var mid := a + d * (s0 + s1) * 0.5 + Vector3(0, y + (y0 + y1) * 0.5, 0); var size := Vector3(s1 - s0, y1 - y0, thick * 0.5); var foot: bool = y < 0.2 and y0 < 0.1
		box(outer[0], mid + n * thick * 0.25, size, outer[1], {yaw = yaw, solid = false, world = true, skirt = false, low = foot, shade = outer[2] if outer.size() > 2 else 1.0}); box(inner[0], mid - n * thick * 0.25, size, inner[1], {yaw = yaw, solid = false, world = true, skirt = false, low = foot, shade = inner[2] if inner.size() > 2 else 0.62})
		var s := BoxShape3D.new(); s.size = Vector3(size.x, size.y, thick); solid(SKIN[outer[0]][5], s, Transform3D(Basis(Vector3.UP, yaw), mid))
	var at_s := -thick * 0.5; var end := long + thick * 0.5; var w := 0.09
	for q: Array in holes:
		slab.call(at_s, q[0], 0.0, h); slab.call(q[0], q[1], 0.0, q[2]); slab.call(q[0], q[1], q[3], h); at_s = q[1]
		if frame.a <= 0.0: continue
		var m: Vector3 = a + d * (q[0] + q[1]) * 0.5 + Vector3(0, y, 0); var wide: float = q[1] - q[0]; var tall: float = q[3] - q[2]
		for s: float in [-1.0, 1.0]: box("paint", m + d * s * (wide * 0.5 + w * 0.5 - 0.02) + Vector3(0, q[2] + tall * 0.5, 0), Vector3(w, tall + w * 1.4, thick + 0.07), frame, {yaw = yaw, solid = false, skirt = false, low = false})
		box("paint", m + Vector3(0, q[3] + w * 0.5 - 0.02, 0), Vector3(wide + w * 2.0, w, thick + 0.08), frame, {yaw = yaw, solid = false, skirt = false, low = false})
		if q[2] > 0.0: box("paint", m + Vector3(0, q[2] - w * 0.5 + 0.02, 0), Vector3(wide + w * 2.6, w * 0.8, thick + 0.16), frame, {yaw = yaw, solid = false, skirt = false, low = false})
	slab.call(at_s, end, 0.0, h)
# Steps that are a ramp underfoot. from the bottom to the top along u or v.
func steps(u0: float, v0: float, u1: float, v1: float, y0: float, y1: float, wide: float, skin: String, tint: Color, open_ := false) -> void:
	var a := at(u0, v0, y0); var b := at(u1, v1, y1); var d := b - a; var flat := Vector3(d.x, 0, d.z); var run := flat.length(); var f := flat / run; var n := int(round((y1 - y0) / 0.19)); var yaw := atan2(-f.x, -f.z)
	for i in n:
		var top := y0 + (y1 - y0) * (i + 1.0) / n; var p := a + f * run * (i + 0.5) / n; var h := 0.05 if open_ else minf(top - y0 + 0.05, 0.42)
		box(skin, Vector3(p.x, top - h * 0.5, p.z), Vector3(wide, h, run / n + 0.03), tint * (0.94 + 0.06 * (i % 2)), {yaw = yaw, solid = false, skirt = false, low = false, shade = 0.8, turn = skin == "ply"})
	var s := BoxShape3D.new(); s.size = Vector3(wide, 0.12, d.length() + 0.10); var tilt := atan2(y1 - y0, run); var bs := Basis.from_euler(Vector3(tilt, yaw, 0)); solid(SKIN[skin][5], s, Transform3D(bs, (a + b) * 0.5 - bs.y * 0.06))
	if open_: for q: float in [-1.0, 1.0]: box(skin, (a + b) * 0.5 + bs.x * q * (wide * 0.5 - 0.03) - bs.y * 0.10, Vector3(0.06, 0.24, d.length() + 0.1), tint * 0.8, {yaw = yaw, pitch = tilt, solid = false, skirt = false, low = false})
func rail(u0: float, v0: float, u1: float, v1: float, y0: float, y1: float, tint := WHITE, high := 1.0) -> void:
	var a := at(u0, v0, y0); var b := at(u1, v1, y1); var d := b - a; var flat := Vector3(d.x, 0, d.z); var run := flat.length(); var f := flat / run; var yaw := atan2(-f.x, -f.z); var tilt := atan2(y1 - y0, run); var n := maxi(1, int(round(run / 0.9)))
	for q: Array in [[high, 0.07, 0.09], [high * 0.52, 0.04, 0.05], [0.12, 0.04, 0.05]]: box("paint", (a + b) * 0.5 + Vector3(0, q[0], 0), Vector3(q[2], q[1], d.length()), tint, {yaw = yaw, pitch = tilt, solid = false, skirt = false, low = false})
	for i in n + 1: var p := a.lerp(b, i / float(n)); box("paint", p + Vector3(0, high * 0.5, 0), Vector3(0.06, high, 0.06), tint, {yaw = yaw, solid = false, skirt = false, low = false})
	var s := BoxShape3D.new(); s.size = Vector3(0.10, high, d.length()); solid("wood", s, Transform3D(Basis.from_euler(Vector3(tilt, yaw, 0)), (a + b) * 0.5 + Vector3(0, high * 0.5, 0)))
func gable(u: float, v0: float, v1: float, y: float, high: float, outer: Array, out_: float) -> void:      # the triangle under a roof
	var q := pile(outer[0]); var a := at(u, v0, y); var b := at(u, v1, y); var c := at(u, (v0 + v1) * 0.5, y + high); var su: float = SKIN[outer[0]][0]; var n := under.basis.x * out_; var t := Color(outer[1], 1.0)
	if out_ < 0.0: var k := a; a = b; b = k
	q.quad(a, b, c, c, n, Vector2(0, -a.y / su), Vector2(a.distance_to(b) / su, -a.y / su), Vector2(a.distance_to(b) * 0.5 / su, -c.y / su), Vector2(a.distance_to(b) * 0.5 / su, -c.y / su), t, t)

func lay() -> void:      # what is underfoot
	var q := Pile.new(); var w := Color(1, 1, 1, 1); var r := 420.0; q.quad(Vector3(-r, -0.03, r), Vector3(r, -0.03, r), Vector3(r, -0.03, -r), Vector3(-r, -0.03, -r), Vector3.UP, Vector2(0, 0), Vector2(r / 2.0, 0), Vector2(r / 2.0, -r / 2.0), Vector2(0, -r / 2.0), w, w)
	var m := MeshInstance3D.new(); m.mesh = bake(q); m.material_override = skin_of("dirt", 1.0); m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(m)
	var s := BoxShape3D.new(); s.size = Vector3(EDGE.x * 2 + 2, 2, EDGE.y * 2 + 2); solid("dirt", s, Transform3D(Basis(), Vector3(0, -1, 0)))
	var flat := {solid = false, low = false, skirt = false, world = true}
	box("asphalt", Vector3(0, -0.02, 0), Vector3(EDGE.x * 2, 0.05, 8.0), Color(1.25, 1.22, 1.18), flat)
	for z: float in [-1.0, 1.0]:
		box("lawn", Vector3(0, -0.02, z * 14.6), Vector3(EDGE.x * 2, 0.045, 18.8), Color(1.0, 0.98, 0.90), flat); box("concrete", Vector3(0, 0.0, z * 4.70), Vector3(EDGE.x * 2, 0.15, 1.40), Color(1.12, 1.09, 1.02), {low = false, skirt = false, world = true}); box("concrete", Vector3(0, 0.0, z * 3.93), Vector3(EDGE.x * 2, 0.158, 0.16), Color(0.92, 0.90, 0.86), {low = false, skirt = false, solid = false, world = true})
	for i in 14: box("paint", Vector3(-30.0 + i * 4.6, 0.008, 0), Vector3(2.0, 0.005, 0.14), Color(1.05, 0.80, 0.22), flat)
	for x: float in [-6.2, 6.2]: for i in 6: box("paint", Vector3(x, 0.008, -3.1 + i * 1.24), Vector3(1.9, 0.005, 0.58), Color(1.0, 0.98, 0.92) * 0.9, flat)
	box("concrete", Vector3(16, 0.012, -8.0), Vector3(17, 0.03, 5.4), Color(1.02, 0.99, 0.93), flat); box("dirt", Vector3(-16, 0.012, 14.5), Vector3(15, 0.03, 15), Color(0.98, 0.95, 0.88), flat)
	for x: float in [-1.0, 1.0]: box("dirt", Vector3(x * 29.6, 0.010, 0), Vector3(6.4, 0.028, 47), Color(1.0, 0.97, 0.90), flat); box("concrete", Vector3(x * -16.0 if x > 0 else 16.0, 0.014, x * -6.5), Vector3(1.7, 0.03, 2.9), Color(1.0, 0.97, 0.92), flat); box("dirt", Vector3(x * -1.0, 0.010, x * -14.6), Vector3(9.0, 0.028, 14.0), Color(1.02, 0.98, 0.9), flat)
func edge() -> void:      # a wall of panels all round
	var e := EDGE; var grey := Color(0.98, 0.95, 0.90)
	for z: float in [-1.0, 1.0]:
		for i in 11: box("concrete", Vector3(-30.0 + i * 6.0, 1.6, z * (e.y + 0.15)), Vector3(5.94, 3.2, 0.30), grey * luck.randf_range(0.90, 1.04), {}); box("concrete", Vector3(-33.0 + i * 6.0, 1.7, z * (e.y + 0.12)), Vector3(0.44, 3.4, 0.44), grey * 0.84, {solid = false})
		box("paint", Vector3(0, 2.86, z * (e.y - 0.004)), Vector3(e.x * 2, 0.22, 0.02), Color(0.92, 0.68, 0.12), {solid = false, skirt = false, low = false})
	for x: float in [-1.0, 1.0]:
		for i in 8: box("concrete", Vector3(x * (e.x + 0.15), 1.6, -21.0 + i * 6.0), Vector3(0.30, 3.2, 5.94), grey * luck.randf_range(0.90, 1.04), {}); box("concrete", Vector3(x * (e.x + 0.12), 1.7, -24.0 + i * 6.0), Vector3(0.44, 3.4, 0.44), grey * 0.84, {solid = false})
		box("paint", Vector3(x * (e.x - 0.004), 2.86, 0), Vector3(0.02, 0.22, e.y * 2), Color(0.92, 0.68, 0.12), {solid = false, skirt = false, low = false})
	for q: Array in [[Vector3(0, 9, e.y + 0.6), Vector3(e.x * 2 + 4, 14, 1)], [Vector3(0, 9, -e.y - 0.6), Vector3(e.x * 2 + 4, 14, 1)], [Vector3(e.x + 0.6, 9, 0), Vector3(1, 14, e.y * 2 + 4)], [Vector3(-e.x - 0.6, 9, 0), Vector3(1, 14, e.y * 2 + 4)]]: var s := BoxShape3D.new(); s.size = q[1]; solid("none", s, Transform3D(Basis(), q[0]))
	bodies.none.collision_layer = LAYER * 2
	for q: Array in [[Vector3(-e.x + 0.03, 2.0, -9.6), PI / 2], [Vector3(e.x - 0.03, 2.0, 9.6), -PI / 2]]: sign_("HALCYON LANE", q[0], q[1], 0.62, Color("17181c"), Color("e9e2cf")); sign_("MODEL STREET 4   ·   NOBODY LIVES HERE", q[0] + Vector3(0, -0.72, 0), q[1], 0.20, Color("17181c"))
	for x: float in [-20.0, 20.0]: for z: float in [-1.0, 1.0]: sign_("STAND CLEAR OF THE BLAST LINE", Vector3(x, 2.1, z * (e.y - 0.02)), PI if z > 0 else 0.0, 0.26, Color("17181c"))

func house(where: Transform3D, tone: Color, who: int) -> void:      # twelve by eleven, two floors, front towards the street
	under = where; var out := ["siding", tone]; var low := ["plaster", Color(0.93, 0.87, 0.74) if who == 0 else Color(0.74, 0.84, 0.80), 0.78]; var up := ["plaster", Color(0.80, 0.84, 0.90) if who == 0 else Color(0.95, 0.84, 0.72), 0.86]; var f := 0.08; var u2 := 2.95; var top := 5.62; var trim := WHITE
	rect(at(0, 0), at(12, 11), 0)
	# the ground floor
	side(12, 0, 0, 0, 0, u2, [[1.2, 3.4, 0.98, 2.2], [5.7, 7.0, 0.0, 2.2], [8.4, 10.8, 0.98, 2.2]], out, low); side(0, 0, 0, 11, 0, u2, [[1.8, 3.9, 0.98, 2.2], [8.2, 9.5, 0.0, 2.2]], out, low); side(0, 11, 12, 11, 0, u2, [[2.1, 3.5, 0.0, 2.2], [5.0, 7.2, 1.10, 2.2]], out, low); side(12, 11, 12, 0, 0, u2, [[1.3, 2.7, 0.0, 2.2], [9.0, 10.2, 1.2, 2.2]], out, low)
	bx("boards", 6, f - 0.05, 3.0, 11.8, 0.10, 6.0, Color(1.35, 1.3, 1.25), {world = true, shade = 0.78}); bx("tiles", 6, f - 0.05, 8.45, 11.8, 0.10, 4.9, Color(1.1, 1.08, 1.0), {world = true, shade = 0.78})
	side(0, 6, 6.4, 6, 0, u2 - 0.2, [[2.4, 3.9, 0.0, 2.2]], low, low, trim, 0.14)
	bx("plaster", 9.86, 1.38, 5.75, 0.12, 2.76, 2.5, low[1], {shade = low[2], world = true}); bx("plaster", 10.9, 1.38, 7.0, 2.0, 2.76, 0.12, low[1], {shade = low[2], world = true})
	steps(10.88, 2.4, 10.88, 7.0, f, u2, 1.86, "boards", Color(1.3, 1.2, 1.1)); rail(9.90, 2.5, 9.90, 4.5, f + 0.05, f + 1.32, trim, 0.92)
	# the floor above, with a hole for the stairs
	for q: Array in [[4.93, 5.5, 9.86, 10.8], [10.88, 1.75, 2.04, 3.3], [10.88, 8.98, 2.04, 3.84]]: bx("boards", q[0], u2 - 0.05, q[1], q[2], 0.10, q[3], Color(1.4, 1.35, 1.3), {world = true, shade = 0.70}); bx("plaster", q[0], u2 - 0.15, q[1], q[2], 0.10, q[3], Color(0.92, 0.90, 0.85), {shade = 0.5, solid = false})
	rail(9.86, 3.4, 9.86, 7.0, u2, u2, trim); rail(9.9, 3.42, 11.86, 3.42, u2, u2, trim)
	side(12, 0, 0, 0, u2, top - u2, [[2.4, 4.6, 0.92, 2.15], [7.8, 10.2, 0.92, 2.15]], out, up); side(0, 0, 0, 11, u2, top - u2, [[1.9, 3.7, 0.92, 2.15]], out, up); side(0, 11, 12, 11, u2, top - u2, [[3.0, 4.3, 0.0, 2.2], [9.0, 11.0, 0.92, 2.15]], out, up); side(12, 11, 12, 0, u2, top - u2, [[1.0, 2.8, 0.92, 2.15], [8.6, 10.2, 0.92, 2.15]], out, up)
	side(0, 6.2, 7.4, 6.2, u2, top - u2, [[1.2, 2.5, 0.0, 2.2]], up, up, trim, 0.14); side(7.4, 11, 7.4, 6.2, u2, top - u2, [[1.6, 3.0, 0.0, 2.2]], up, up, trim, 0.14)
	bx("plaster", 6, top + 0.05, 5.5, 12.1, 0.10, 11.1, Color(0.92, 0.90, 0.86), {shade = 0.72}); 
	for s: float in [-1.0, 1.0]:
		var half := 6.25; var rise := 2.35; var tilt := atan2(rise, half); var mid := at(6, 5.5 + s * half * 0.5, top + 0.15 + rise * 0.5); box("shingle", mid, Vector3(13.2, 0.14, Vector2(half, rise).length() + 0.10), Color(0.78, 0.66, 0.60) if who == 0 else Color(0.66, 0.70, 0.74), {yaw = yaw_(), pitch = tilt * -s, skirt = false, low = false})
		gable(6 + s * 6.09, 0.0, 11.0, top, 2.24, out, s); bx("paint", 6, top + 0.02, 5.5 + s * 6.16, 13.1, 0.20, 0.07, trim, {solid = false}); bx("siding", 6 + s * 6.12, top - 0.04, 5.5, 0.05, 0.16, 11.3, trim, {solid = false})
	bx("brick", 12.32, 3.9, 6.9, 0.62, 7.8, 1.1, Color.WHITE, {low = true, world = true}); bx("concrete", 12.32, 7.84, 6.9, 0.76, 0.12, 1.24, Color(0.9, 0.88, 0.84), {solid = false})
	for q: Array in [[0.04, 0.04], [11.96, 0.04], [0.04, 10.96], [11.96, 10.96]]: bx("paint", q[0], top * 0.5, q[1], 0.30, top, 0.30, trim, {solid = false})
	for s: float in [-1.0, 1.0]: bx("paint", 6, u2 - 0.02, 5.5 + s * 5.61, 12.27, 0.16, 0.05, trim, {solid = false}); bx("paint", 6 + s * 6.11, u2 - 0.02, 5.5, 0.05, 0.16, 11.17, trim, {solid = false})
	# front step and its roof
	bx("concrete", 5.65, 0.04, -1.1, 3.6, 0.08, 2.2, Color(0.96, 0.93, 0.88), {world = true}); bx("shingle", 5.65, 2.72, -1.15, 4.0, 0.12, 2.5, Color(0.8, 0.7, 0.64), {pitch = 0.10}); for s: float in [-1.0, 1.0]: bx("paint", 5.65 + s * 1.7, 1.35, -2.1, 0.13, 2.62, 0.13, trim, {})
	# the balcony at the back, and the way down from it
	bx("ply", 4.2, u2 - 0.06, 12.05, 6.4, 0.12, 2.1, Color(0.86, 0.80, 0.72), {turn = true}); for q: Array in [[1.1, 13.0], [4.2, 13.0], [7.3, 13.0]]: bx("ply", q[0], 1.42, q[1], 0.14, 2.84, 0.14, Color(0.76, 0.70, 0.62), {turn = true, low = true})
	rail(1.04, 11.1, 1.04, 13.04, u2, u2, trim); rail(1.04, 13.04, 7.36, 13.04, u2, u2, trim); steps(12.1, 12.2, 7.36, 12.2, 0.0, u2, 1.5, "ply", Color(0.86, 0.80, 0.72), true); rail(12.0, 12.98, 7.4, 12.98, 0.10, u2, trim, 0.95)
	# somebody was meant to have lived here
	var a := Color(0.72, 0.30, 0.22) if who == 0 else Color(0.24, 0.42, 0.46); var b := Color(0.84, 0.64, 0.28) if who == 0 else Color(0.78, 0.74, 0.62)
	set_("sofa", 2.6, 5.35, PI, a, f); set_("lowtable", 2.6, 3.8, 0.0, Color.WHITE, f); set_("telly", 0.62, 0.75, PI / 2 + 0.75 + PI / 2, Color.WHITE, f); set_("armchair", 7.6, 4.5, -PI / 2 - 0.3, b, f); set_("shelf", 5.6, 5.76, 0.0 + PI, Color.WHITE, f)
	set_("counter", 8.8, 10.6, 0.0, MINT if who == 0 else SUNNY, f); set_("stove", 7.45, 10.6, 0.0, WHITE, f); set_("fridge", 10.2, 10.5, 0.0, CREAM if who == 0 else SEA, f); set_("table", 4.3, 8.4, 0.0, b, f); set_("chair", 3.4, 7.7, 2.7, a, f); set_("chair", 5.2, 9.1, -0.4, a, f)
	set_("bed", 1.05, 5.0, PI / 2, a * 1.05, u2); set_("shelf", 5.6, 0.32, 0.0 + PI, Color.WHITE, u2); set_("armchair", 7.0, 5.4, PI + 0.5, b, u2); set_("bed", 6.0, 9.8, 0.0 + PI * 0.5 + PI, b, u2); set_("telly", 0.62, 7.0, PI * 0.5 + 0.6, Color.WHITE, u2)
	for q: Array in [[2.2, 1.0, 0.0], [9.6, 1.1, 0.0]]: posts.append([at(q[0], q[1], f), -under.basis.z * -1.0])
	for q: Array in [[2.9, 1.0], [8.6, 1.0]]: posts.append([at(q[0], q[1], u2), under.basis.z])
	posts.append([at(4.0, 12.2, u2), -under.basis.z]); posts.append([at(10.0, 9.9, u2), -under.basis.z]); posts.append([at(1.0, 2.8, u2), -under.basis.x])
	# the yard behind and beside it
	set_("washing", 3.0, 14.9, 0.15); set_("grill", 9.6, 14.2, 0.0, a, 0.0, 0.5); set_("bin", 12.7, 10.4, 0.3); set_("letterbox", 3.3, -2.3, 0.0, tone * 1.1, 0.0, 0.4); set_("tree", -2.4, 5.0, 1.2 + who); set_("hedge", 1.6, -0.55, 0.0, Color(0.26, 0.33, 0.13)); set_("hedge", 10.0, -0.55, 0.0, Color(0.26, 0.33, 0.13))
	fence(-4.0, -1.6, -4.0, 5.6, 1.15); fence(-4.0, 9.0, -4.0, 15.6, 1.75); fence(13.6, 1.6, 13.6, 8.4, 1.75, 0.0); crate(at(-1.6, 12.8), Vector3(1.2, 1.0, 1.0), 0.2); crate(at(-1.2, 9.6), Vector3(0.9, 0.8, 0.9), 0.5)
func fence(u0: float, v0: float, u1: float, v1: float, h: float, _gap := 0.0) -> void:
	var a := at(u0, v0); var b := at(u1, v1); var d := b - a; var long := d.length(); d /= long; var yaw := -atan2(d.z, d.x); var n := int(long / 0.155)
	for i in n: var p := a + d * (i + 0.5) * long / n; var t := h * luck.randf_range(0.97, 1.02); box("ply", p + Vector3(0, t * 0.5, 0), Vector3(0.135, t, 0.03), Color(1.18, 1.14, 1.06) * luck.randf_range(0.80, 1.0), {yaw = yaw, solid = false, skirt = false, low = true})
	for y: float in [h * 0.25, h * 0.78]: box("ply", (a + b) * 0.5 + Vector3(0, y, 0) - Vector3(d.z, 0, -d.x) * 0.04, Vector3(long, 0.08, 0.04), Color(1.0, 0.96, 0.9), {yaw = yaw, solid = false, skirt = false, low = false, turn = true})
	var s := BoxShape3D.new(); s.size = Vector3(long, h, 0.12); solid("wood", s, Transform3D(Basis(Vector3.UP, yaw), (a + b) * 0.5 + Vector3(0, h * 0.5, 0))); shade(Vector2((a + b).x, (a + b).z) * 0.5, Vector2(long * 0.5, 0.05), yaw, 0.3)

func station(where: Transform3D) -> void:      # a filling station: an office, two bays, a roof with a rim to hide behind
	under = where; var out := ["plaster", Color(0.96, 0.92, 0.82)]; var in_ := ["brick", Color(1.05, 1.0, 0.95), 0.80]; var off := ["plaster", Color(0.70, 0.82, 0.78), 0.80]; var red := Color(0.72, 0.20, 0.13); var h := 3.62; var roof := 3.78
	rect(at(0, 0), at(16, 10), 1)
	side(16, 0, 0, 0, 0, h, [[0.6, 4.3, 0.0, 2.9], [5.4, 9.1, 0.0, 2.9], [10.6, 11.9, 0.0, 2.25], [12.6, 15.2, 0.80, 2.25]], out, in_, red); side(0, 0, 0, 10, 0, h, [[2.0, 4.2, 1.0, 2.25], [6.4, 7.7, 0.0, 2.25]], out, off, red); side(0, 10, 16, 10, 0, h, [[2.6, 3.9, 0.0, 2.25], [12.4, 13.8, 0.0, 2.25]], out, in_, red); side(16, 10, 16, 0, 0, h, [[1.2, 3.4, 1.0, 2.25], [5.6, 6.9, 0.0, 2.25]], out, in_, red)
	side(6.3, 10, 6.3, 0, 0, h, [[1.2, 2.5, 0.0, 2.25], [5.2, 6.6, 0.0, 2.25]], in_, off, red, 0.16); bx("concrete", 11.1, 0.03, 5, 9.4, 0.10, 9.8, Color(0.80, 0.78, 0.75), {world = true, shade = 0.78}); bx("tiles", 3.1, 0.03, 5, 6.2, 0.10, 9.8, Color(1.1, 1.05, 0.98), {world = true, shade = 0.78})
	bx("concrete", 8, h + 0.08, 5, 16.2, 0.16, 10.2, Color(0.88, 0.85, 0.80), {world = true}); bx("plaster", 8, h - 0.02, 5, 15.8, 0.04, 9.8, Color(0.9, 0.88, 0.84), {solid = false, shade = 0.72})
	# the rim, open where the steps arrive
	for q: Array in [[8, 0.0, 16.36, 0.24], [0.0, 5, 0.24, 10.2], [16.0, 5, 0.24, 10.2], [7.1, 10.0, 14.2, 0.24]]: bx("plaster", q[0], roof + 0.45, q[1], q[2], 0.90, q[3], out[1], {world = true}); bx("paint", q[0], roof + 0.93, q[1], q[2] + 0.06, 0.07, q[3] + 0.06, red, {solid = false})
	bx("paint", 8, h + 0.10, -0.02, 16.5, 0.34, 0.34, red, {solid = false}); steps(8.6, 10.95, 14.5, 10.95, 0.0, roof, 1.5, "ply", Color(0.80, 0.76, 0.70), true); rail(8.6, 11.72, 14.5, 11.72, 0.1, roof, red, 0.95); bx("ply", 15.4, roof - 0.06, 11.0, 1.9, 0.12, 1.8, Color(0.80, 0.76, 0.70), {turn = true}); rail(14.5, 11.86, 16.3, 11.86, roof, roof, red); rail(16.3, 11.86, 16.3, 10.1, roof, roof, red); for u: float in [14.6, 16.2]: bx("ply", u, roof * 0.5, 11.8, 0.14, roof, 0.14, Color(0.72, 0.68, 0.62), {turn = true, low = true})
	bx("ribs", 4.6, roof + 0.55, 4.0, 1.8, 1.1, 1.3, Color(0.86, 0.86, 0.84), {}); bx("ribs", 11.6, roof + 0.50, 6.4, 2.4, 1.0, 1.2, Color(0.80, 0.82, 0.82), {}); bx("ply", 8.4, roof + 0.40, 2.6, 1.0, 0.8, 0.9, Color(0.9, 0.86, 0.8), {})
	# the roof over the pumps
	for u: float in [4.2, 11.8]: bx("paint", u, 1.75, -2.9, 0.26, 3.5, 0.26, WHITE, {low = true})
	bx("paint", 8, 3.62, -2.7, 10.6, 0.26, 4.4, WHITE, {}); bx("paint", 8, 3.62, -4.92, 10.7, 0.40, 0.08, red, {solid = false}); for s: float in [-1.0, 1.0]: bx("paint", 8 + s * 5.32, 3.62, -2.7, 0.08, 0.40, 4.5, red, {solid = false})
	bx("concrete", 8, 0.07, -2.9, 5.0, 0.14, 1.0, Color(0.95, 0.92, 0.86), {}); set_("pump", 6.9, -2.9, 0.0, red, 0.13, 0.5); set_("pump", 9.1, -2.9, PI, red, 0.13, 0.5)
	sign_("SUNDOWN SERVICE", at(8, 4.97, 3.63), yaw_(), 0.30, Color("f7f2e4")); sign_("GAS   ·   TIRES   ·   PIE", at(3.0, 0.13, 2.86), yaw_(), 0.26, Color("b5301f")); sign_("1", at(13.5, 0.13, 3.18), yaw_(), 0.40, Color("b5301f")); sign_("2", at(8.75, 0.13, 3.18), yaw_(), 0.40, Color("b5301f"))
	set_("wagon", 13.3, 4.4, 0.05, Color(0.62, 0.24, 0.18), 0.03, 0.55); for q: Array in [[7.0, 9.4, 1], [7.0, 8.7, 0], [15.4, 9.3, 2], [9.9, 0.7, 0]]: barrel(at(q[0], q[1], 0.05), [Color(0.24, 0.30, 0.20), Color(0.62, 0.22, 0.12), Color(0.70, 0.55, 0.16)][q[2]])
	for q: Array in [[8.2, 7.2], [8.9, 7.5]]: for i in 4: tire(at(q[0], q[1], 0.08 + 0.2 * i))
	var ts := BoxShape3D.new(); ts.size = Vector3(1.35, 0.85, 0.75); solid("bag", ts, Transform3D(under.basis, at(8.55, 7.35, 0.46)))
	set_("counter", 3.0, 7.9, PI * 0.0, CREAM, 0.08); set_("counter", 4.55, 7.55, -PI / 2, CREAM, 0.08); set_("shelf", 0.35, 5.2, PI / 2, Color.WHITE, 0.08); set_("fridge", 0.55, 9.3, PI / 2, red, 0.08); set_("table", 2.0, 1.3, 0.2, Color(0.66, 0.24, 0.18), 0.08); set_("chair", 3.2, 1.6, -1.2, red, 0.08)
	crate(at(11.4, 9.0, 0.05), Vector3(1.4, 0.9, 0.9), 0.0); crate(at(11.2, 9.0, 0.96), Vector3(0.8, 0.6, 0.7), 0.25); set_("bin", -0.6, 8.7); set_("hedge", 1.8, -0.7, 0.0, Color(0.30, 0.34, 0.14)); fence(-3.4, 3.2, -3.4, 10.4, 1.75)
	posts.append([at(2.4, 1.2, roof), under.basis.z]); posts.append([at(13.0, 1.2, roof), under.basis.z]); posts.append([at(1.1, 5.0, roof), -under.basis.x]); posts.append([at(3.0, 1.2, 0.08), under.basis.z]); posts.append([at(14.6, 7.7, 0.08), under.basis.x])
	rect(at(2.7, -0.5), at(13.3, -4.9), 2)

func court(where: Transform3D) -> void:      # the trailer court: two trailers, a wash house, a lookout made of planks
	under = where; var wood := Color(0.86, 0.80, 0.72); var w := ["siding", CREAM]; var i_ := ["tiles", Color(1.15, 1.15, 1.10), 0.64]; var red := Color(0.72, 0.20, 0.13)
	set_("camper", 3.6, 2.2, PI / 2 + 0.10, Color.WHITE, 0.0, 0.42); set_("camper", 13.6, 3.4, 0.25, Color.WHITE, 0.0, 0.5); set_("picnic", 7.6, 4.2, 0.5, Color.WHITE, 0.0); set_("washing", 9.9, 1.6, PI / 2 + 0.2); set_("grill", 5.9, 4.7, 0.0, red, 0.0, 0.5)
	for q: Array in [[at(3.6, 2.2), PI / 2 + 0.10], [at(13.6, 3.4), 0.25]]: _spot(q[0], Vector2(2.2, 5.0), q[1] + yaw_(), 2)
	# the wash house
	rect(at(1.0, 6.6), at(6.6, 11.4), 0); side(6.6, 6.6, 1.0, 6.6, 0, 2.7, [[0.8, 2.1, 0.0, 2.15], [3.3, 4.7, 1.15, 2.05]], w, i_, SEA); side(1.0, 6.6, 1.0, 11.4, 0, 2.7, [[1.7, 3.0, 0.0, 2.15]], w, i_, SEA); side(1.0, 11.4, 6.6, 11.4, 0, 2.7, [[3.4, 4.7, 0.0, 2.15]], w, i_, SEA); side(6.6, 11.4, 6.6, 6.6, 0, 2.7, [[1.6, 3.2, 1.15, 2.05]], w, i_, SEA)
	bx("tiles", 3.8, 0.02, 9.0, 5.4, 0.08, 4.6, Color.WHITE, {world = true, shade = 0.78}); bx("shingle", 3.8, 2.82, 9.0, 6.5, 0.16, 5.7, Color(0.66, 0.70, 0.74), {pitch = 0.05}); bx("siding", 3.7, 1.06, 9.9, 2.6, 2.0, 0.10, CREAM, {shade = 0.64, world = true}); set_("counter", 2.6, 10.2, 0.0, WHITE, 0.05); sign_("WASH HOUSE", at(2.4, 6.48, 2.42), yaw_(), 0.22, Color("17181c"))
	# the lookout
	rect(at(10.6, 8.2), at(14.6, 11.6), 2); bx("ply", 12.6, 2.34, 9.9, 4.0, 0.12, 3.4, wood, {turn = true}); for u: float in [10.75, 14.45]: for v: float in [8.35, 11.45]: bx("ply", u, 1.75, v, 0.18, 3.5 if v > 9 else 3.5, 0.18, wood * 0.88, {turn = true, low = true})
	for q: Array in [[12.6, 8.25, 4.0, 0.06], [13.36, 11.55, 2.5, 0.06], [14.55, 9.9, 0.06, 3.4]]: bx("ply", q[0], 2.86, q[1], q[2], 0.92, q[3], wood * 0.95, {turn = true})
	bx("ply", 10.65, 2.86, 8.75, 0.06, 0.92, 1.1, wood * 0.95, {turn = true}); bx("ribs", 12.6, 4.6, 9.9, 4.6, 0.07, 4.0, Color(0.62, 0.36, 0.26), {pitch = 0.05}); steps(10.6 - 4.0, 12.4, 10.6, 12.4, 0.0, 2.40, 1.3, "ply", wood, true); bx("ply", 11.3, 2.34, 12.35, 1.5, 0.12, 1.4, wood, {turn = true}); rail(6.6, 13.02, 10.6, 13.02, 0.1, 2.40, wood * 1.1, 0.95); rail(10.6, 13.02, 12.04, 13.02, 2.40, 2.40, wood * 1.1); rail(12.04, 13.02, 12.04, 11.6, 2.40, 2.40, wood * 1.1)
	crate(at(12.0, 9.2), Vector3(1.3, 1.0, 1.0), 0.1); crate(at(13.4, 10.6), Vector3(1.0, 0.9, 1.2), -0.3); barrel(at(11.3, 10.9), Color(0.24, 0.30, 0.20)); set_("tree", 9.2, 9.0, 2.0); set_("bin", 0.55, 8.0); set_("hedge", 7.8, -0.4, 0.0, Color(0.30, 0.34, 0.14)); set_("hedge", 11.4, -0.4, 0.0, Color(0.27, 0.33, 0.14)); set_("hedge", 9.6, -0.4, 0.0, Color(0.33, 0.35, 0.16)); fence(-3.4, 3.2, -3.4, 10.4, 1.75); set_("armchair", 6.7, 6.0 - 0.6, PI + 0.5, Color(0.42, 0.44, 0.24), 0.0)
	posts.append([at(12.6, 9.0, 2.40), under.basis.z]); posts.append([at(13.8, 9.6, 2.40), under.basis.x]); posts.append([at(2.6, 7.4, 0.06), under.basis.z]); posts.append([at(6.4, 1.0), under.basis.z])
func _spot(at_: Vector3, size: Vector2, yaw: float, tone: int) -> void: plan.append([Rect2(at_.x - size.x * 0.5, at_.z - size.y * 0.5, size.x, size.y), tone, yaw])
func car(what: String, at_: Vector3, yaw: float, tint: Color, size: Vector2) -> void: put(what, at_, yaw, tint, 0.62); _spot(at_, size, yaw, 2)
func street() -> void:
	under = Transform3D.IDENTITY; car("lorry", Vector3(0.6, 0.01, -0.5), 0.42, Color(0.34, 0.50, 0.50), Vector2(2.4, 7.8)); car("pickup", Vector3(-10.6, 0.01, 2.2), PI / 2 + 0.16, Color(0.78, 0.60, 0.28), Vector2(1.9, 4.9)); car("wagon", Vector3(10.6, 0.01, -2.1), -PI / 2 + 0.2, Color(0.30, 0.48, 0.56), Vector2(1.9, 5.1))
	sign_("EASTWARD MOVING & STORAGE", Vector3(0.6, 0, -0.5) + Basis(Vector3.UP, 0.42) * Vector3(1.24, 2.35, -1.05), 0.42 + PI / 2, 0.30, Color("7b2418")); sign_("EASTWARD MOVING & STORAGE", Vector3(0.6, 0, -0.5) + Basis(Vector3.UP, 0.42) * Vector3(-1.24, 2.35, -1.05), 0.42 - PI / 2, 0.30, Color("7b2418"))
	for s: float in [-1.0, 1.0]:
		var r := func (x: float, z: float, y := 0.0) -> Vector3: return Vector3(x * -s, y, z * -s)
		barrier(r.call(20.4, 1.6), PI / 2 + 0.12); barrier(r.call(20.2, -0.7), PI / 2 - 0.08); barrier(r.call(5.8, 2.6), 0.35); container(r.call(26.6, -8.8), PI / 2 + 0.06, [Color(0.30, 0.45, 0.46), Color(0.58, 0.27, 0.18)][int(s > 0)]); container(r.call(26.4, 11.6), 0.08 + PI / 2, Color(0.70, 0.55, 0.24)); _spot(r.call(26.6, -8.8), Vector2(2.44, 6.06), 0.06, 2); _spot(r.call(26.4, 11.6), Vector2(2.44, 6.06), 0.08, 2)
		crate(r.call(24.4, 3.4), Vector3(1.3, 1.1, 1.2), 0.2); crate(r.call(24.9, 4.8), Vector3(1.0, 0.9, 1.0), -0.3); crate(r.call(24.4, 3.5, 1.11), Vector3(0.8, 0.6, 0.7), 0.5); bags(Vector2(r.call(25.0, -2.0).x, r.call(25.0, -2.0).z), Vector2(r.call(25.0, -4.6).x, r.call(25.0, -4.6).z), 6)
		# what stands between the houses
		bags(Vector2(r.call(-3.4, 9.0).x, r.call(-3.4, 9.0).z), Vector2(r.call(0.6, 9.4).x, r.call(0.6, 9.4).z), 6); crate(r.call(3.6, 12.6), Vector3(1.6, 1.2, 1.2), 0.3); crate(r.call(3.4, 12.6, 1.21), Vector3(0.9, 0.7, 0.8), 0.1); crate(r.call(-4.2, 16.4), Vector3(1.3, 1.1, 1.3), -0.2); barrel(r.call(-5.3, 15.8), Color(0.62, 0.22, 0.12)); barrel(r.call(4.9, 12.0), Color(0.24, 0.30, 0.20)); bags(Vector2(r.call(1.2, 18.2).x, r.call(1.2, 18.2).z), Vector2(r.call(4.0, 18.8).x, r.call(4.0, 18.8).z), 5)
		put("lamp", r.call(12.0, 4.7, 0.07), PI if s > 0 else 0.0, Color.WHITE); put("lamp", r.call(-13.4, 4.75, 0.07), PI if s > 0 else 0.0, Color.WHITE); put("hydrant", r.call(8.6, 4.9, 0.07), 0.0, Color(0.72, 0.20, 0.13)); put("swing", r.call(-0.6, 14.6), PI / 2 + 0.2, Color(0.34, 0.52, 0.56), 0.6); put("bin", r.call(6.7, 5.0, 0.07), 0.4); put("tree", r.call(6.6, 19.6), 0.7 * s)
		posts.append([r.call(25.6, 1.2), Vector3(s, 0, 0)]); posts.append([r.call(-1.4, 9.9), Vector3(0, 0, s)])
	put("telly", Vector3(-3.6, 0.0, -5.9), 0.6, Color.WHITE); put("sofa", Vector3(-4.6, 0.0, 6.6), 2.7, Color(0.42, 0.30, 0.42), 0.1)
func outside() -> void:      # what looks over the wall
	hills(); var g := {solid = false, skirt = false, low = false}
	for x: float in [-2.2, 2.2]: for z: float in [-2.2, 2.2]: box("paint", Vector3(41 + x, 7.0, -33 + z), Vector3(0.30, 14.0, 0.30), Color(0.52, 0.53, 0.52), g)
	box("concrete", Vector3(41, 14.2, -33), Vector3(7.4, 0.5, 7.4), Color(0.9, 0.88, 0.84), g); box("ribs", Vector3(41, 16.0, -33), Vector3(6.2, 3.2, 6.2), Color(0.86, 0.85, 0.80), g); box("paint", Vector3(41, 16.5, -33), Vector3(6.3, 1.1, 6.3), Color(0.06, 0.08, 0.09), g); box("ribs", Vector3(41, 17.9, -33), Vector3(7.6, 0.3, 7.6), Color(0.72, 0.30, 0.20), g); sign_("T - 00:00:03", Vector3(41, 13.4, -28.9), 0.0, 1.3, Color("ffb52a"), Color("15171b"))
	lathe("paint", Transform3D(Basis(), Vector3(-44, 12, -36)), [[0.2, 0, 0.6], [4.0, 1.3, 0.8], [4.3, 2.2, 1], [4.3, 6.6, 1], [4.1, 7.0, 1.1], [0.0, 9.0, 1.1]], 24, Color(0.80, 0.78, 0.70), false); for x: float in [-2.6, 2.6]: for z: float in [-2.6, 2.6]: box("paint", Vector3(-44 + x, 6.4, -36 + z), Vector3(0.32, 13, 0.32), Color(0.55, 0.56, 0.56), g)
	for i in 12: var a := TAU * i / 12.0 + 0.2; var p := Vector3(cos(a) * luck.randf_range(48, 66), 0, sin(a) * luck.randf_range(40, 56)); if i % 3: container(p, luck.randf() * PI, [Color(0.30, 0.45, 0.46), Color(0.58, 0.27, 0.18), Color(0.6, 0.6, 0.58)][i % 3], 12.2)
	for i in 7: box("ply", Vector3(-70 + i * 24.0, 4.0, 46), Vector3(0.28, 8.0, 0.28), Color(0.5, 0.44, 0.38), g); box("ply", Vector3(-70 + i * 24.0, 7.4, 46), Vector3(2.2, 0.16, 0.16), Color(0.5, 0.44, 0.38), g)

# All the things, joined into a few pieces.
func stand() -> void:
	var file: Dictionary = Gun.read(props_); var head: Dictionary = JSON.parse_string(FileAccess.open(props_, FileAccess.READ).get_line()); var tools := {}
	for what: String in things:
		var mesh: ArrayMesh = file.parts[what].mesh; var arr := mesh.surface_get_arrays(0); var c0: PackedColorArray = arr[Mesh.ARRAY_COLOR]; var tinted := {}
		for q: Array in things[what]:
			var tint: Color = q[1]; var key := str(tint)
			if not tinted.has(key):
				var c := c0.duplicate(); var t := Color(sqrt(tint.r), sqrt(tint.g), sqrt(tint.b))
				if tint != Color.WHITE: for i in c.size():
					var p := c[i]; if p.a > 0.7 and maxf(p.r, maxf(p.g, p.b)) - minf(p.r, minf(p.g, p.b)) < 0.012: c[i] = Color(minf(p.r * t.r, 1.0), minf(p.g * t.g, 1.0), minf(p.b * t.b, 1.0), p.a)
				var a2 := arr.duplicate(); a2[Mesh.ARRAY_COLOR] = c; a2[Mesh.ARRAY_TEX_UV] = null; var m2 := ArrayMesh.new(); m2.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a2); tinted[key] = m2
			var where: Transform3D = q[0]; var part := "%d_%d%s" % [floori(where.origin.x / grid) if grid > 0.0 else int(where.origin.x > 0), floori(where.origin.z / grid) if grid > 0.0 else int(where.origin.z > 0), "r" if q[2] > 0.3 else ""]
			if not tools.has(part): var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); tools[part] = st
			(tools[part] as SurfaceTool).append_from(tinted[key], 0, where)
			for s: Array in head.info.solids[what]:
				var b := BoxShape3D.new(); b.size = Vector3(s[3], s[4], s[5]); solid({sofa = "bag", armchair = "bag", bed = "bag", hedge = "bag", picnic = "wood", shelf = "wood", table = "wood", lowtable = "wood", tree = "wood", telly = "wood", counter = "wood", letterbox = "wood"}.get(what, "steel"), b, where * Transform3D(Basis(), Vector3(s[0], s[1], s[2])))
				if where.origin.y < 0.2 and s[1] - s[4] * 0.5 < 0.3: var o: Vector3 = where * Vector3(s[0], 0, s[2]); shade(Vector2(o.x, o.z), Vector2(s[3], s[5]) * 0.46, where.basis.get_euler().y, 0.32)
	things.clear()
	for part: String in tools: var m := MeshInstance3D.new(); m.mesh = (tools[part] as SurfaceTool).commit(); var k := ShaderMaterial.new(); k.shader = preload("shaders/prop.gdshader"); k.set_shader_parameter("grain", Kit.picture("grain")); k.set_shader_parameter("rust", 0.6 if part.ends_with("r") else 0.15); m.material_override = k; add_child(m)
# Where feet can go. Worked out once by check_town.gd and kept in ways.json.
var ways_ := "res://town/ways.json"; var props_ := "res://town/props.txt"
func spare() -> Array: return ELSE
func find_ways() -> void:
	if not FileAccess.file_exists(ways_): return
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(ways_)); var n := NavigationMesh.new(); var v := PackedVector3Array(); for i in range(0, d.v.size(), 3): v.append(Vector3(d.v[i], d.v[i + 1], d.v[i + 2]))
	settings(n); n.vertices = v; for p: Array in d.p: n.add_polygon(PackedInt32Array(p))
	map = NavigationServer3D.map_create(); NavigationServer3D.map_set_cell_size(map, 0.10); NavigationServer3D.map_set_cell_height(map, 0.05); NavigationServer3D.map_set_active(map, true); region = NavigationServer3D.region_create(); NavigationServer3D.region_set_map(region, map); NavigationServer3D.region_set_navigation_mesh(region, n)
func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and map.is_valid(): NavigationServer3D.free_rid(region); NavigationServer3D.free_rid(map)
func way(from: Vector3, to: Vector3) -> PackedVector3Array: return PackedVector3Array() if NavigationServer3D.map_get_iteration_id(map) == 0 else NavigationServer3D.map_get_path(map, from, to, true)
func near(p: Vector3) -> Vector3: return p if NavigationServer3D.map_get_iteration_id(map) == 0 else NavigationServer3D.map_get_closest_point(map, p)
static func settings(n: NavigationMesh) -> void:
	n.cell_size = 0.10; n.cell_height = 0.05; n.agent_radius = 0.40; n.agent_height = 1.75; n.agent_max_climb = 0.20; n.agent_max_slope = 44.0; n.region_min_size = 40.0; n.edge_max_length = 6.0; n.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS; n.geometry_collision_mask = LAYER; n.geometry_source_geometry_mode = NavigationMesh.SOURCE_GEOMETRY_ROOT_NODE_CHILDREN
func floor_kind(p: Vector3) -> String: return "stone" if absf(p.z) < 5.4 or p.y > 0.05 or (p.x > 8 and p.z < -5) else "dirt"
func step(_dt: float) -> void: pass      # the fight moves its own people
