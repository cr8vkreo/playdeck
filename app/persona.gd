extends Node3D
# Your avatar: a little vinyl figure put together from simple shapes in code, so
# it has no files and travels to friends as one short word ("me:" and a letter
# per row of ROWS). New rows and new choices go at the end: a word that is
# shorter than ROWS counts as the first choice for what is missing.
#
# It stands on y = 0, looks along +Z and is about two units tall.
const Keepsakes = preload("keepsakes.gd")
const SKINS := ["ffdcc2", "f4c39f", "e2a579", "cd8a5c", "b57549", "9a5d37", "7d4729", "5f341d", "482615", "351b10", "8fd0ff", "9be59a", "c9a2ff"]
const HAIRS := ["15121a", "2b1a14", "4b2c1a", "7d4a28", "b47a3c", "e2bd6d", "f3e6bd", "a33a1d", "e0662b", "9b9ba6", "f4f4f4", "2f6bff", "1fc4a8", "9a4bea", "ff5fa8", "e23636"]
const COLORS := ["f4f3ee", "17181f", "4b5160", "9aa3b2", "d92f36", "ff7a2f", "ffc53a", "9bd93c", "1fa35a", "17bfa8", "35b6ff", "2360e8", "3a2c9c", "8d45e0", "f05aa6", "ffb1cf", "8a5a38", "d9bd8f"]
const EYES := ["17120f", "5b3718", "3f6b3a", "2f72b8", "7f8b99", "b8761f"]
enum {SKIN, HEAD, EYE, EYE_INK, BROW, MOUTH, HAIR, HAIR_INK, BEARD, HAT, HAT_INK, GLASSES, TOP, TOP_INK, TRIM, LEGS, LEGS_INK, SHOES, SHOES_INK, EXTRA, BODY, POSE, BACK, WORN, BESIDE}
# [name, page, choices]. What is worn is on page 9: the closet (wardrobe.gd)
# offers whole pieces instead.
const ROWS := [
	["SKIN", 0, "skin"],
	["HEAD", 0, ["Round", "Square", "Long", "Heart"]],
	["EYES", 0, ["Dots", "Round", "Sleepy", "Happy", "Sharp", "Lashes", "Wink", "Wide"]],
	["EYE COLOUR", 0, "eye"],
	["BROWS", 0, ["Soft", "Thick", "Angry", "Raised", "None"]],
	["MOUTH", 0, ["Smile", "Grin", "Smirk", "Flat", "Open", "Tongue", "Gold teeth"]],
	["HAIR", 1, ["None", "Buzz", "Waves", "Short afro", "Big afro", "Curls", "High top", "Cornrows", "Locs", "Long braids", "Bun", "Ponytail", "Long", "Bob", "Mohawk", "Spikes", "Swept", "Two puffs"]],
	["HAIR COLOUR", 1, "hair"],
	["BEARD", 1, ["None", "Stubble", "Moustache", "Goatee", "Full", "Long"]],
	["HEADWEAR", 9, ["None", "Cap", "Cap backwards", "Beanie", "Bucket hat", "Headphones", "Headband", "Durag", "Crown", "Halo", "Star cap", "Cowboy hat"]],
	["HEADWEAR COLOUR", 9, "color"],
	["EYEWEAR", 9, ["None", "Shades", "Round glasses", "Visor", "Star shades", "Aviators", "Clear frames"]],
	["TOP", 9, ["Tee", "Hoodie", "Varsity jacket", "Tank", "Suit", "Boxing robe", "Puffer", "Striped tee", "Jersey", "Track jacket", "Flannel", "Denim jacket", "Leather jacket", "Turtleneck", "Island shirt"]],
	["TOP COLOUR", 9, "color"],
	["SECOND COLOUR", 9, "color"],
	["BOTTOMS", 9, ["Joggers", "Jeans", "Shorts", "Skirt", "Cargos", "Track pants", "Ball shorts"]],
	["BOTTOMS COLOUR", 9, "color"],
	["SHOES", 9, ["Low tops", "High tops", "Boots", "Slides", "Runners", "Dress shoes"]],
	["SHOES COLOUR", 9, "color"],
	["EXTRA", 9, ["None", "Gold chain", "Boxing gloves", "Controller", "Backpack", "Diamond chain", "Gold gloves"]],
	["BUILD", 5, ["Regular", "Slim", "Broad", "Big"]],
	["POSE", 5, ["Easy", "Wave", "Guard up", "Arms crossed", "Peace", "Flex", "Hands on hips", "Champion"]],
	["BACKGROUND", 5, "back"],
	["TO WEAR", 6, ["None", "Title belt", "Champion’s cape", "Cut-down net", "Range vest", "Patchwork scarf", "Winner’s wreath", "Button string", "Keeper’s plates"]],
	["TO STAND BESIDE YOU", 6, ["None", "Ring bell", "Battle flag", "Street ball", "Target", "Little Pom", "Little racer", "Yarn ball", "Night lantern"]]]
const PAGES := ["Face", "Hair", "Tops", "Bottoms", "Extras", "Style", "Keepsakes"]
# The trophy that opens a keepsake: which game, which one, how to win it.
const KEEPS := {
	WORN: {
		1: ["ringside", "city", "Win all six fights of Last Bell"],
		2: ["clash", "top_level", "Beat a level 9 opponent"],
		3: ["hoops", "legend", "Beat the hardest crew"],
		4: ["recoil", "elite", "Run the course in under 31 seconds"],
		5: ["scraps", "every_world", "Finish every level of the story"],
		6: ["redline", "every_track", "Win on three different tracks"],
		7: ["wheelies", "all_won", "Win on all four tracks"],
		8: ["vigil", "dawn", "Bring the lamp back"]},
	BESIDE: {
		1: ["ringside", "first_win", "Win a fight"],
		2: ["clash", "first_win", "Win a match"],
		3: ["hoops", "first_win", "Win a game"],
		4: ["recoil", "course", "Finish the course"],
		5: ["scraps", "first_level", "Finish a level"],
		6: ["redline", "first_win", "Win a race"],
		7: ["wheelies", "first_win", "Win a race"],
		8: ["vigil", "bellward", "Beat the Bellward"]}}
# The trophy level that opens a choice.
const LEVELS := {HAT: {8: 4, 9: 6}, GLASSES: {4: 2}, EXTRA: {5: 5, 6: 3}, POSE: {7: 3}}
const FIRST := [4, 0, 1, 1, 0, 0, 3, 0, 0, 0, 4, 0, 1, 11, 0, 0, 1, 1, 0, 0, 0, 0, 0, 0, 0]
const SIGNS := "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ"

static func many(row: int) -> int:
	var c = ROWS[row][2]
	if c is Array: return c.size()
	return {skin = SKINS.size(), hair = HAIRS.size(), color = COLORS.size(), eye = EYES.size(), back = preload("look.gd").COLOURS.size()}[c]

static func swatch(row: int, v: int):
	match ROWS[row][2]:
		"skin": return Color(SKINS[v])
		"hair": return Color(HAIRS[v])
		"color": return Color(COLORS[v])
		"eye": return Color(EYES[v])
		"back": return preload("look.gd").swatch(v)[0]
	return null

static func word(look: Array) -> String:
	var s := "me:"
	# Without keepsakes it stays the short word that older copies know too.
	var end := look.size()
	while end > WORN and look[end - 1] == 0: end -= 1
	for i in end: s += SIGNS[look[i]]
	return s

# The rows of a word, or nothing when anything about it is off.
static func read(from) -> Array:
	if not from is String or not from.begins_with("me:") or from.length() > 3 + ROWS.size(): return []
	var out := []
	for i in ROWS.size():
		var v := SIGNS.find(from[3 + i]) if 3 + i < from.length() else 0
		if v < 0 or v >= many(i): return []
		out.append(v)
	return out

static func opens(row: int, v: int) -> int: return LEVELS.get(row, {}).get(v, 0)
static func keep(row: int, v: int) -> Array: return KEEPS.get(row, {}).get(v, [])

# What a trophy opens for the avatar, by name.
static func gift(game: String, id: String) -> String:
	for row in KEEPS:
		for v in KEEPS[row]:
			if KEEPS[row][v][0] == game and KEEPS[row][v][1] == id: return ROWS[row][2][v]
	return ""

# `has` says whether a keepsake is ours: it gets the game and the trophy.
static func shuffled(level: int, has := func (_game, _id): return false) -> Array:
	var out := []
	for i in ROWS.size():
		var v := randi() % many(i)
		while opens(i, v) > level or not keep(i, v).is_empty() and not has.call(keep(i, v)[0], keep(i, v)[1]): v = randi() % many(i)
		out.append(v)
	if randf() < 0.85: out[SKIN] = randi() % 10
	if randf() < 0.7: out[HAIR_INK] = randi() % 6
	if randf() < 0.6: out[BEARD] = 0
	load("res://wardrobe.gd").any(out, level)
	return out

# ---- Shapes ----------------------------------------------------------------
var look := []
var stuff := {}
var wide := Vector3(0.44, 0.42, 0.42)   # of the head
const MID := Vector3(0, 1.52, 0)        # its middle
static var ball_mesh: SphereMesh

func skin_of(ink: Color, kind := "cloth") -> StandardMaterial3D:
	var key := kind + ink.to_html()
	if not stuff.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = ink
		m.roughness = {skin = 0.55, cloth = 0.85, gloss = 0.22, metal = 0.25, hair = 0.7}.get(kind, 0.6)
		m.metallic_specular = {skin = 0.35, cloth = 0.15, gloss = 0.7, metal = 0.9, hair = 0.3}.get(kind, 0.3)
		m.rim_enabled = kind in ["skin", "cloth", "hair"]
		m.rim = 0.35
		m.rim_tint = 0.6
		if kind == "metal":
			m.emission_enabled = true
			m.emission = ink * 0.22
		if kind == "glow": m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		stuff[key] = m
	return stuff[key]

func put(mesh: Mesh, ink: Color, kind: String, at := Transform3D.IDENTITY) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = mesh
	n.material_override = skin_of(ink, kind)
	n.transform = at
	add_child(n)
	return n

func ball(c: Vector3, size: Vector3, ink: Color, kind := "cloth", turn := Basis.IDENTITY):
	if not ball_mesh:
		ball_mesh = SphereMesh.new()
		ball_mesh.radius = 1.0
		ball_mesh.height = 2.0
		ball_mesh.radial_segments = 28
		ball_mesh.rings = 14
	return put(ball_mesh, ink, kind, Transform3D(turn * Basis.from_scale(size), c))

func surface(p: PackedVector3Array, n: PackedVector3Array, idx: PackedInt32Array) -> ArrayMesh:
	# Every triangle faces the way its corners do, or the light comes from behind.
	for t in range(0, idx.size(), 3):
		var out := n[idx[t]] + n[idx[t + 1]] + n[idx[t + 2]]
		if (p[idx[t + 2]] - p[idx[t]]).cross(p[idx[t + 1]] - p[idx[t]]).dot(out) < 0.0:
			var k := idx[t + 1]
			idx[t + 1] = idx[t + 2]
			idx[t + 2] = k
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = p
	a[Mesh.ARRAY_NORMAL] = n
	a[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return m

static func grid(rows: int, across: int, idx: PackedInt32Array):
	for i in rows - 1:
		for k in across - 1:
			var a := i * across + k
			idx.append_array(PackedInt32Array([a, a + 1, a + across, a + 1, a + across + 1, a + across]))

# A soft tube through some points, with round ends.
func tube(points: Array, thick, ink: Color, kind := "cloth", flat := 1.0, smooth := true):
	var line := []
	if smooth and points.size() > 2:
		var curve := Curve3D.new()
		for i in points.size():
			var way: Vector3 = (points[mini(i + 1, points.size() - 1)] - points[maxi(i - 1, 0)]) / 5.0
			curve.add_point(points[i], -way, way)
		curve.bake_interval = maxf(0.004, curve.get_baked_length() / 22.0)
		line = Array(curve.get_baked_points())
	else: line = points
	var p := PackedVector3Array()
	var n := PackedVector3Array()
	var idx := PackedInt32Array()
	var last := line.size() - 1
	var x := Vector3.ZERO
	# A few more rings close each end like half a ball.
	var rings := []
	var wide_at := func (t: float) -> float: return thick.call(t) if thick is Callable else float(thick)
	for q in 4: rings.append([line[0] - (line[1] - line[0]).normalized() * wide_at.call(0.0) * cos(q * PI / 8.0), 0.0, sin(q * PI / 8.0)])
	for i in line.size(): rings.append([line[i], float(i) / last, 1.0])
	for q in 4: rings.append([line[last] + (line[last] - line[last - 1]).normalized() * wide_at.call(1.0) * sin((q + 1) * PI / 8.0), 1.0, cos((q + 1) * PI / 8.0)])
	for i in rings.size():
		var way: Vector3 = (rings[mini(i + 1, rings.size() - 1)][0] - rings[maxi(i - 1, 0)][0]).normalized()
		if x == Vector3.ZERO: x = way.cross(Vector3.FORWARD if absf(way.z) < 0.9 else Vector3.UP).normalized()
		x = (x - way * x.dot(way)).normalized()
		var y := way.cross(x)
		var r: float = wide_at.call(rings[i][1]) * maxf(rings[i][2], 0.001)
		var tip := (0.0 if i > 3 and i < rings.size() - 4 else (-1.0 if i < 4 else 1.0) * sqrt(maxf(0.0, 1.0 - rings[i][2] * rings[i][2])))
		for k in 15:
			var out: Vector3 = x * cos(k * TAU / 14) + y * sin(k * TAU / 14) * flat
			p.append(rings[i][0] + out * r)
			n.append((out * rings[i][2] + way * tip).normalized())
	grid(rings.size(), 15, idx)
	return put(surface(p, n, idx), ink, kind)

# A shape turned round an axis: profile of [radius, height], squashed from
# front to back, open at the front by `gap` on either side.
func turned(profile: Array, ink: Color, kind := "cloth", deep := 0.8, gap := 0.0, move := Vector3.ZERO, tilt := Basis.IDENTITY):
	var line := []
	for i in profile.size() - 1:
		var a = profile[maxi(i - 1, 0)]
		var b = profile[i]
		var c = profile[i + 1]
		var d = profile[mini(i + 2, profile.size() - 1)]
		for q in 5:
			var t := q / 5.0
			line.append(Vector2(cubic_interpolate(b[0], c[0], a[0], d[0], t), cubic_interpolate(b[1], c[1], a[1], d[1], t)))
	line.append(Vector2(profile[-1][0], profile[-1][1]))
	var p := PackedVector3Array()
	var n := PackedVector3Array()
	var idx := PackedInt32Array()
	for i in line.size():
		var slope: Vector2 = line[mini(i + 1, line.size() - 1)] - line[maxi(i - 1, 0)]
		var out := Vector2(slope.y, -slope.x).normalized()
		for k in 41:
			var w := PI/2 + gap + (TAU - gap * 2.0) * k / 40.0
			p.append(move + tilt * Vector3(cos(w) * maxf(line[i].x, 0.0), line[i].y, sin(w) * maxf(line[i].x, 0.0) * deep))
			n.append((tilt * Vector3(cos(w) * out.x, out.y, sin(w) * out.x / deep)).normalized())
	grid(line.size(), 41, idx)
	return put(surface(p, n, idx), ink, kind)

# A spot on the head: 0, 0 is between the eyes, turns to the side and up.
func spot(side: float, up: float, lift := 0.0) -> Vector3:
	var d := Vector3(sin(side) * cos(up), sin(up), cos(side) * cos(up))
	return MID + round_off(d) * (1.0 + lift)

# How far the head reaches that way. Square ones are fuller at the corners.
func round_off(d: Vector3) -> Vector3:
	var e: float = 3.0 if look[HEAD] == 1 else 2.25
	var q := Vector3(absf(d.x) / wide.x, absf(d.y) / wide.y, absf(d.z) / wide.z)
	var r := pow(pow(q.x, e) + pow(q.y, e) + pow(q.z, e), -1.0 / e)
	var p := d * r
	if look[HEAD] == 3 and p.y < 0.0: p.x *= 1.0 + p.y * 0.75
	if look[HEAD] == 1 and p.y < 0.0: p.x *= 1.0 - p.y * 0.12
	return p

func facing(side: float, up: float) -> Basis:
	var out := (spot(side, up) - MID)
	out = Vector3(out.x / (wide.x * wide.x), out.y / (wide.y * wide.y), out.z / (wide.z * wide.z)).normalized()
	return Basis.looking_at(-out, Vector3.UP)

# A cap of hair or cloth over the head. `edge` says how low it comes for every
# direction, `thick` how far it stands off.
func shell(edge: Callable, thick: Callable, ink: Color, kind := "hair"):
	var p := PackedVector3Array()
	var idx := PackedInt32Array()
	const DOWN := 26
	const ROUND := 57
	for i in DOWN:
		for k in ROUND:
			var side := -PI + TAU * k / (ROUND - 1.0)
			var low: float = edge.call(side)
			var t := i / (DOWN - 1.0)
			var up := lerpf(PI/2 - 0.001, low, t)
			var stand: float = thick.call(side, up) * smoothstep(0.0, 0.16, 1.0 - t) + 0.004
			p.append(spot(side, up, stand / 0.42))
	grid(DOWN, ROUND, idx)
	var n := PackedVector3Array()
	n.resize(p.size())
	for t in range(0, idx.size(), 3):
		var f := (p[idx[t + 1]] - p[idx[t]]).cross(p[idx[t + 2]] - p[idx[t]])
		for q in 3: n[idx[t + q]] += f
	for i in DOWN:
		var both := n[i * ROUND] + n[i * ROUND + ROUND - 1]
		n[i * ROUND] = both
		n[i * ROUND + ROUND - 1] = both
	for i in n.size():
		n[i] = n[i].normalized() if n[i].length() > 0.0 else Vector3.UP
		if n[i].dot(p[i] - MID) < 0.0: n[i] = -n[i]
	return put(surface(p, n, idx), ink, kind)

# ---- The figure ------------------------------------------------------------
func build(from: Array):
	look = from
	for c in get_children(): c.free()
	stuff.clear()
	wide = [Vector3(0.44, 0.42, 0.42), Vector3(0.42, 0.41, 0.40), Vector3(0.40, 0.46, 0.40), Vector3(0.45, 0.42, 0.41)][look[HEAD]]
	body()
	head()

func ink(row: int) -> Color: return swatch(row, look[row])

func body():
	var flesh := ink(SKIN)
	var top := ink(TOP_INK)
	var trim := ink(TRIM)
	var kind: int = look[TOP]
	var k: float = [1.0, 0.88, 1.12, 1.16][look[BODY]]        # shoulders
	var belly: float = [1.0, 0.88, 1.02, 1.36][look[BODY]]
	var puff := 0.05 if kind == 6 else 0.02 if kind in [1, 2, 5, 9, 10, 11, 12] else 0.0
	# Neck.
	tube([Vector3(0, 0.98, -0.01), Vector3(0, 1.20, 0)], 0.085, flesh, "skin", 1.0, false)
	legs(belly)
	trunk(kind, k, belly, puff, flesh, top, trim)
	arms(k, flesh, top, trim, kind)
	extra(k, puff, top, trim)
	Keepsakes.worn(self, look[WORN], k, belly, puff)
	Keepsakes.beside(self, look[BESIDE])

func legs(belly: float):
	var flesh := ink(SKIN)
	var low := ink(LEGS_INK)
	# Legs: hip, knee, foot.
	for side in [-1.0, 1.0]:
		var hip := Vector3(0.105 * side * minf(belly, 1.12), 0.52, 0)
		var foot := Vector3((0.15 if look[POSE] != 2 else 0.19) * side, 0.09, 0.02 if look[POSE] != 2 else 0.10 * -side)
		var knee := hip.lerp(foot, 0.5) + Vector3(0.012 * side, 0, 0.025)
		var fat := 0.108 * (1.0 if belly < 1.2 else 1.12)
		match look[LEGS]:
			0:
				tube([hip, knee, foot + Vector3(0, 0.06, 0)], func (t): return fat * lerpf(1.08, 0.80, t), low)
				tube([foot + Vector3(0, 0.075, 0), foot + Vector3(0, 0.05, 0)], fat * 0.72, low.darkened(0.15), "cloth", 1.0, false)
			1:
				tube([hip, knee, foot + Vector3(0, 0.05, 0)], func (t): return fat * lerpf(1.04, 0.94, t), low)
				tube([foot + Vector3(0, 0.075, 0), foot + Vector3(0, 0.045, 0)], fat * 1.0, low.lightened(0.22), "cloth", 1.0, false)
			2:
				tube([hip, knee, foot], func (t): return fat * lerpf(0.82, 0.60, t), flesh, "skin")
				tube([hip, hip.lerp(knee, 0.95)], func (t): return fat * lerpf(1.10, 1.28, t), low, "cloth", 1.0, false)
				tube([foot + Vector3(0, 0.12, 0), foot], fat * 0.68, Color("f4f3ee"), "cloth", 1.0, false)
			3: tube([hip, knee, foot], func (t): return fat * lerpf(0.82, 0.58, t), flesh, "skin")
			4:
				tube([hip, knee, foot + Vector3(0, 0.05, 0)], func (t): return fat * lerpf(1.10, 1.00, t), low)
				tube([foot + Vector3(0, 0.085, 0), foot + Vector3(0, 0.05, 0)], fat * 0.82, low.darkened(0.2), "cloth", 1.0, false)
				ball(knee + Vector3(fat * 1.02 * side, 0.03, 0), Vector3(0.026, 0.062, 0.058), low.darkened(0.10))
				ball(knee + Vector3(fat * 1.08 * side, 0.066, 0), Vector3(0.026, 0.016, 0.062), low.darkened(0.22))
			5:
				tube([hip, knee, foot + Vector3(0, 0.06, 0)], func (t): return fat * lerpf(1.06, 0.80, t), low, "gloss")
				tube([hip + Vector3(fat * 1.02 * side, 0, 0), knee + Vector3(fat * 0.92 * side, 0, 0), foot + Vector3(fat * 0.78 * side, 0.06, 0)], 0.017, Color("f4f3ee"), "gloss", 1.0)
			6:
				tube([hip, knee, foot], func (t): return fat * lerpf(0.82, 0.60, t), flesh, "skin")
				tube([hip, hip.lerp(foot, 0.60)], func (t): return fat * lerpf(1.10, 1.36, t), low, "gloss", 1.0, false)
				tube([hip.lerp(foot, 0.585), hip.lerp(foot, 0.62)], fat * 1.37, Color("f4f3ee"), "gloss", 1.0, false)
				tube([hip + Vector3(fat * 1.06 * side, 0, 0), hip.lerp(foot, 0.60) + Vector3(fat * 1.32 * side, 0, 0)], 0.018, Color("f4f3ee"), "gloss", 1.0, false)
				tube([foot + Vector3(0, 0.15, 0), foot], fat * 0.68, Color("f4f3ee"), "cloth", 1.0, false)
		shoe(foot, side)
	if look[LEGS] == 3: turned([[0.17 * belly, 0.62], [0.21 * belly, 0.55], [0.27 * belly, 0.43], [0.33 * belly, 0.33], [0.32 * belly, 0.325]], low, "cloth", 0.85)
	else: turned([[0.02, 0.43], [0.16 * belly, 0.44], [0.215 * belly, 0.53], [0.21 * belly, 0.62]], low, "cloth", 0.84)

func trunk(kind: int, k: float, belly: float, puff: float, flesh: Color, top: Color, trim: Color):
	var w := puff
	var side := [[0.20 * belly + w, 0.545], [0.225 * belly + w, 0.60], [0.222 * lerpf(1.0, belly, 0.8) + w, 0.74], [0.245 * k + w, 0.90], [0.235 * k + w, 0.99], [0.15 * k + w * 0.5, 1.06], [0.085, 1.10]]
	match kind:
		0:
			turned(side, top)
			turned([[0.112, 1.062], [0.122, 1.082], [0.108, 1.10], [0.09, 1.095]], trim, "cloth", 0.9)
		1:
			turned(side, top)
			turned([[0.205 * belly + w, 0.535], [0.232 * belly + w, 0.56], [0.225 * belly + w, 0.60]], top.darkened(0.14))
			# The hood lies round the neck, strings hang in front.
			tube([Vector3(0.10, 1.05, 0.13), Vector3(0.20, 1.09, 0.02), Vector3(0.13, 1.10, -0.16), Vector3(0, 1.09, -0.22), Vector3(-0.13, 1.10, -0.16), Vector3(-0.20, 1.09, 0.02), Vector3(-0.10, 1.05, 0.13)], 0.062, top.darkened(0.06))
			for s in [-1.0, 1.0]: tube([Vector3(0.05 * s, 1.03, 0.20), Vector3(0.055 * s, 0.93, 0.232 * k), Vector3(0.05 * s, 0.86, 0.226 * k)], 0.011, trim)
			tube([Vector3(-0.09, 0.67, 0.185 * belly + 0.03), Vector3(0, 0.69, 0.20 * belly + 0.03), Vector3(0.09, 0.67, 0.185 * belly + 0.03)], 0.045, top.darkened(0.10), "cloth", 0.5)
		2, 5:
			turned([[0.19 * belly, 0.56], [0.212 * belly, 0.62], [0.21, 0.76], [0.225 * k, 0.92], [0.15, 1.05], [0.085, 1.09]], Color("f4f3ee") if kind == 2 else flesh, "cloth" if kind == 2 else "skin")
			var low_end := 0.54 if kind == 2 else 0.30
			var coat := [[(0.235 if kind == 2 else 0.30) * belly + w, low_end], [0.235 * belly + w, 0.64], [0.225 * lerpf(1.0, belly, 0.8) + w, 0.76], [0.25 * k + w, 0.91], [0.235 * k + w, 1.0], [0.14, 1.075]]
			turned(coat, top, "cloth", 0.82, 0.34 if kind == 2 else 0.26)
			if kind == 2:
				turned([[0.24 * belly + w, 0.525], [0.25 * belly + w, 0.55], [0.24 * belly + w, 0.59]], trim, "cloth", 0.82, 0.32)
				turned([[0.135, 1.05], [0.145, 1.09], [0.12, 1.12]], trim, "cloth", 0.95, 0.5)
			else:
				turned([[0.24 * belly + w, 0.645], [0.255 * belly + w, 0.68], [0.24 * belly + w, 0.715]], trim, "gloss", 0.84)
				for s in [-1.0, 1.0]: tube([Vector3(0.03 * s, 0.68, 0.22 * belly), Vector3(0.06 * s, 0.58, 0.24 * belly), Vector3(0.075 * s, 0.48, 0.24 * belly)], 0.026, trim, "gloss", 0.5)
				for s in [-1.0, 1.0]: tube([Vector3(0.10 * s, 1.09, -0.02), Vector3(0.115 * s, 1.0, 0.155 * k), Vector3(0.085 * s, 0.86, 0.20 * k), Vector3(0.05 * s, 0.70, 0.205 * belly)], 0.034, trim, "gloss", 0.6)
		3:
			turned([[0.0, 0.55]] + side, flesh, "skin")
			turned([[0.205 * belly, 0.54], [0.232 * belly, 0.60], [0.23 * lerpf(1.0, belly, 0.8), 0.74], [0.252 * k, 0.88], [0.246 * k, 0.93]], top)
			for s in [-1.0, 1.0]: tube([Vector3(0.12 * s * k, 0.90, 0.19 * k), Vector3(0.125 * s * k, 1.03, 0.09), Vector3(0.125 * s * k, 1.055, -0.02), Vector3(0.12 * s * k, 0.95, -0.17 * k)], 0.030, top, "cloth", 0.7)
			tube([Vector3(-0.15 * k, 0.76, 0.165 * lerpf(1.0, belly, 0.8)), Vector3(0, 0.76, 0.195 * lerpf(1.0, belly, 0.8)), Vector3(0.15 * k, 0.76, 0.165 * lerpf(1.0, belly, 0.8))], 0.022, trim, "cloth", 0.6)
		4:
			turned([[0.19 * belly, 0.56], [0.212 * belly, 0.62], [0.21, 0.76], [0.225 * k, 0.92], [0.15, 1.05], [0.095, 1.11]], Color("f4f3ee"))
			tube([Vector3(0, 1.055, 0.13), Vector3(0, 0.95, 0.192 * k), Vector3(0, 0.80, 0.182 * belly)], func (t): return lerpf(0.024, 0.036, t), trim, "gloss", 0.45)
			turned([[0.24 * belly, 0.50], [0.235 * belly, 0.62], [0.222 * lerpf(1.0, belly, 0.8), 0.76], [0.25 * k, 0.91], [0.235 * k, 1.0], [0.14, 1.075]], top, "cloth", 0.82, 0.27)
			for s in [-1.0, 1.0]: tube([Vector3(0.09 * s, 1.09, 0.0), Vector3(0.125 * s, 1.0, 0.145 * k), Vector3(0.09 * s, 0.88, 0.198 * k), Vector3(0.05 * s, 0.76, 0.195 * lerpf(1.0, belly, 0.8))], func (t): return 0.036 * sin(PI * clampf(t * 0.75 + 0.18, 0, 1)) + 0.008, top.darkened(0.2), "gloss", 0.5)
			ball(Vector3(0.0, 0.70, 0.205 * belly), Vector3.ONE * 0.014, trim, "gloss")
		6:
			for i in 5:
				var y := 0.585 + i * 0.098
				var r: float = [0.25 * belly, 0.252 * lerpf(1.0, belly, 0.8), 0.255 * k, 0.262 * k, 0.225 * k][i]
				turned([[r - 0.03, y - 0.055], [r + 0.018, y - 0.03], [r + 0.03, y], [r + 0.018, y + 0.03], [r - 0.03, y + 0.055]], top, "gloss")
			turned([[0.13, 1.03], [0.155, 1.07], [0.15, 1.13], [0.12, 1.14]], top.darkened(0.1), "gloss", 0.95)
			tube([Vector3(0, 1.12, 0.145), Vector3(0, 0.98, 0.225 * k), Vector3(0, 0.78, 0.232 * k), Vector3(0, 0.57, 0.228 * belly)], 0.013, trim, "gloss")
	more_tops(kind, k, belly, w, side, flesh, top, trim)

func extra(k: float, puff: float, top: Color, trim: Color):
	match look[EXTRA]:
		1, 5:
			var ring := []
			for i in 15:
				var t := i / 14.0 * 2.0 - 1.0
				ring.append(Vector3(sin(t * 1.5) * 0.115, 1.075 - 0.155 * (1.0 - t * t), 0.0 + (0.235 * k + puff) * (1.0 - t * t * 0.95)))
			var gold := Color("ffc93f") if look[EXTRA] == 1 else Color("dff4ff")
			for i in ring.size() - 1:
				for q in 2: ball(ring[i].lerp(ring[i + 1], q * 0.5), Vector3.ONE * 0.0155, gold, "metal")
			ball(ring[7] + Vector3(0, -0.035, 0.005), Vector3(0.036, 0.036, 0.014), gold, "metal")
		4:
			ball(Vector3(0, 0.82, -0.27 - puff), Vector3(0.20, 0.24, 0.13), Color("d9601a"))
			ball(Vector3(0, 0.74, -0.37 - puff), Vector3(0.13, 0.10, 0.06), Color("a84312"))
			for s in [-1.0, 1.0]: tube([Vector3(0.14 * s * k, 0.66, -0.16), Vector3(0.185 * s * k, 0.72, 0.17), Vector3(0.155 * s * k, 0.94, 0.185 * k + puff), Vector3(0.145 * s * k, 1.055, 0.02), Vector3(0.13 * s * k, 0.98, -0.2)], 0.024, (Color("d9601a")).darkened(0.1), "cloth", 0.6)

# The later tops. side is the outline of the trunk.
func more_tops(kind: int, k: float, belly: float, w: float, side: Array, flesh: Color, top: Color, trim: Color):
	var white := Color("f4f3ee")
	var mid := lerpf(1.0, belly, 0.8)
	var band := func (y: float, tall: float, tone: Color, out := 0.004, stuff_ := "cloth"):
		var r := func (h: float) -> float:
			for i in side.size() - 1:
				if h <= side[i + 1][1]: return lerpf(side[i][0], side[i + 1][0], clampf((h - side[i][1]) / (side[i + 1][1] - side[i][1]), 0, 1)) + out
			return side[-1][0]
		turned([[r.call(y) - 0.004, y], [r.call(y + tall * 0.5), y + tall * 0.5], [r.call(y + tall) - 0.004, y + tall]], tone, stuff_)
	match kind:
		7:
			turned(side, top)
			for i in 5: band.call(0.60 + i * 0.082, 0.038, trim)
			turned([[0.112, 1.062], [0.122, 1.082], [0.108, 1.10], [0.09, 1.095]], trim, "cloth", 0.9)
		8:
			turned([[0.0, 0.55]] + side, flesh, "skin")
			turned([[0.215 * belly, 0.50], [0.240 * belly, 0.58], [0.236 * mid, 0.74], [0.256 * k, 0.88], [0.250 * k, 0.935]], top, "gloss")
			turned([[0.222 * belly, 0.495], [0.246 * belly, 0.515], [0.246 * belly, 0.535]], trim, "gloss")
			for s in [-1.0, 1.0]:
				tube([Vector3(0.12 * s * k, 0.90, 0.195 * k), Vector3(0.13 * s * k, 1.03, 0.09), Vector3(0.13 * s * k, 1.055, -0.02), Vector3(0.12 * s * k, 0.95, -0.17 * k)], 0.036, top, "gloss", 0.7)
				tube([Vector3(0.242 * s * belly, 0.52, 0), Vector3(0.240 * s * mid, 0.74, 0), Vector3(0.256 * s * k, 0.92, 0)], 0.026, trim, "gloss", 1.0)
			tube([Vector3(-0.10 * k, 0.955, 0.195 * k), Vector3(0, 0.912, 0.215 * k), Vector3(0.10 * k, 0.955, 0.195 * k)], 0.015, trim, "gloss", 0.7)
			# The number: an eight.
			var z := 0.236 * mid * 0.8 + 0.008
			for q in [[0.785, 0.040], [0.700, 0.048]]: tube(circle(Vector3(0, q[0], z + (0.004 if q[1] < 0.045 else 0.0)), q[1], Vector3.BACK), 0.0135, trim, "gloss", 1.0)
		9:
			turned(side, top, "gloss")
			band.call(0.545, 0.055, top.darkened(0.25))
			band.call(0.845, 0.034, trim, 0.006, "gloss")
			turned([[0.135, 1.05], [0.142, 1.09], [0.118, 1.135], [0.105, 1.13]], top, "gloss", 0.95, 0.30)
			tube([Vector3(0, 1.06, 0.165 * k + w), Vector3(0, 0.95, 0.222 * k), Vector3(0, 0.76, 0.212 * mid), Vector3(0, 0.57, 0.206 * belly)], 0.010, white, "metal")
		10:
			turned(side, top)
			for i in 5: band.call(0.585 + i * 0.090, 0.030, trim)
			for i in 12:
				var a := i * TAU / 12.0 + 0.26
				var line := []
				for q in side.slice(0, 5): line.append(Vector3(sin(a) * (q[0] + 0.001), q[1], cos(a) * (q[0] + 0.001) * 0.8))
				tube(line, 0.011, trim.lerp(top, 0.25), "cloth", 1.0)
			tube([Vector3(0, 1.04, 0.180 * k), Vector3(0, 0.92, 0.212 * k), Vector3(0, 0.76, 0.204 * mid), Vector3(0, 0.57, 0.200 * belly)], 0.020, top.darkened(0.25), "cloth", 0.5)
			for i in 4: ball(Vector3(0, 0.62 + i * 0.10, 0.222 * lerpf(belly, k, i / 3.0)), Vector3.ONE * 0.011, white, "gloss")
			for s in [-1.0, 1.0]: tube([Vector3(0.115 * s, 1.09, -0.02), Vector3(0.105 * s, 1.075, 0.10), Vector3(0.045 * s, 1.03, 0.175 * k)], 0.030, top.darkened(0.12), "cloth", 0.6)
		11, 12:
			var hide := kind == 12
			turned([[0.19 * belly, 0.56], [0.212 * belly, 0.62], [0.21, 0.76], [0.225 * k, 0.92], [0.15, 1.05], [0.10, 1.10]], white if not hide else Color("22242c"))
			turned([[0.236 * belly + w, 0.545], [0.238 * belly + w, 0.64], [0.225 * mid + w, 0.76], [0.25 * k + w, 0.91], [0.235 * k + w, 1.0], [0.14, 1.075]], top, "gloss" if hide else "cloth", 0.82, 0.36 if not hide else 0.44)
			turned([[0.236 * belly + w, 0.535], [0.250 * belly + w, 0.555], [0.244 * belly + w, 0.595]], top.darkened(0.16), "gloss" if hide else "cloth", 0.82, 0.36 if not hide else 0.44)
			for s in [-1.0, 1.0]:
				if hide:
					tube([Vector3(0.115 * s, 1.095, -0.03), Vector3(0.140 * s, 1.03, 0.135 * k), Vector3(0.125 * s, 0.93, 0.205 * k), Vector3(0.100 * s, 0.82, 0.205 * mid)], func (t): return 0.046 * sin(PI * clampf(t * 0.8 + 0.18, 0, 1)) + 0.008, top.lightened(0.10), "gloss", 0.45)
					tube([Vector3(0.095 * s, 0.80, 0.212 * mid), Vector3(0.095 * s, 0.57, 0.218 * belly)], 0.0075, Color("cfd9e4"), "metal", 1.0, false)
					tube([Vector3(0.175 * s * k, 0.90, 0.175 * k + w), Vector3(0.130 * s * k, 0.86, 0.205 * k + w)], 0.007, Color("cfd9e4"), "metal", 1.0, false)
				else:
					tube([Vector3(0.105 * s, 1.10, -0.06), Vector3(0.130 * s, 1.075, 0.08), Vector3(0.075 * s, 1.005, 0.185 * k)], 0.036, top.darkened(0.08), "cloth", 0.5)
					var at := Vector3(0.148 * s * k, 0.885, 0.178 * k + w * 0.8)
					ball(at, Vector3(0.046, 0.040, 0.016), top.lightened(0.10), "cloth", Basis(Vector3.UP, 0.62 * s))
					ball(at + Vector3(0, 0.022, 0.006), Vector3(0.048, 0.014, 0.018), top.darkened(0.14), "cloth", Basis(Vector3.UP, 0.62 * s))
					for i in 4: ball(Vector3(0.078 * s, 0.60 + i * 0.10, 0.225 * lerpf(belly, k, i / 3.0)), Vector3.ONE * 0.010, Color("d9a944"), "metal")
		13:
			turned(side, top)
			for i in 2: tube(circle(Vector3(0, 1.090 + i * 0.040, 0.0), 0.098 - i * 0.004), 0.030, top.lightened(0.04))
			band.call(0.545, 0.045, top.darkened(0.12))
		14:
			turned(side, top)
			tube([Vector3(0, 1.03, 0.18 * k), Vector3(0, 0.90, 0.205 * k), Vector3(0, 0.74, 0.186 * mid), Vector3(0, 0.56, 0.185 * belly)], 0.010, top.darkened(0.2), "cloth", 0.6)
			for s in [-1.0, 1.0]: tube([Vector3(0.115 * s, 1.09, -0.02), Vector3(0.110 * s, 1.07, 0.10), Vector3(0.050 * s, 1.01, 0.185 * k)], 0.032, top.darkened(0.08), "cloth", 0.5)
			for i in 16:
				var a := i * 2.4 + 0.4
				var y := 0.60 + 0.026 * i
				var r := 0.0
				for q in side.size() - 1:
					if y <= side[q + 1][1]:
						r = lerpf(side[q][0], side[q + 1][0], clampf((y - side[q][1]) / (side[q + 1][1] - side[q][1]), 0, 1))
						break
				var c := Vector3(sin(a) * r, y, cos(a) * r * 0.8)
				var turn := Basis(Vector3.UP, a)
				for q in 5: ball(c + turn * Vector3(cos(q * TAU / 5) * 0.020, sin(q * TAU / 5) * 0.020, 0.002), Vector3(0.014, 0.014, 0.006), trim if i % 2 else white, "cloth", turn)
				ball(c + turn * Vector3(0, 0, 0.006), Vector3(0.009, 0.009, 0.006), Color("ffc53a"), "cloth", turn)

func shoe(f: Vector3, side: float):
	var c := ink(SHOES_INK)
	var sole := Color("f4f3ee") if c.get_luminance() < 0.75 else Color("2a2c35")
	var out := Vector3(0.018 * side, 0, 0)
	match look[SHOES]:
		0, 1:
			tube([f + Vector3(0, -0.058, -0.075), f + out + Vector3(0, -0.058, 0.03), f + out * 2.0 + Vector3(0, -0.058, 0.115)], func (t): return 0.078 + 0.018 * t, sole, "gloss", 0.38)
			tube([f + Vector3(0, -0.012, -0.055), f + out + Vector3(0, -0.012, 0.03), f + out * 2.0 + Vector3(0, -0.024, 0.11)], func (t): return 0.074 + 0.012 * t, c, "gloss", 0.75)
			ball(f + out * 2.0 + Vector3(0, -0.012, 0.145), Vector3(0.072, 0.042, 0.055), sole, "gloss")
			for i in 3: tube([f + out + Vector3(-0.035, 0.050 - i * 0.006, 0.035 + i * 0.032), f + out + Vector3(0.035, 0.050 - i * 0.006, 0.035 + i * 0.032)], 0.0085, sole, "cloth", 1.0, false)
			if look[SHOES] == 1:
				tube([f + Vector3(0, 0.0, -0.03), f + Vector3(0, 0.095, -0.022)], 0.086, c, "gloss", 1.0, false)
				ball(f + Vector3(0.078 * side, 0.06, -0.02), Vector3(0.016, 0.026, 0.026), sole, "gloss")
		2:
			tube([f + Vector3(0, -0.055, -0.07), f + out * 2.0 + Vector3(0, -0.055, 0.11)], 0.088, Color("241a16"), "gloss", 0.4, false)
			tube([f + Vector3(0, -0.005, -0.05), f + out * 2.0 + Vector3(0, -0.012, 0.105)], 0.080, c, "gloss", 0.8, false)
			tube([f + Vector3(0, 0.0, -0.025), f + Vector3(0, 0.13, -0.02)], func (t): return 0.084 + 0.012 * t, c, "gloss", 1.0, false)
			tube([f + Vector3(0, 0.145, -0.02), f + Vector3(0, 0.155, -0.02)], 0.094, c.darkened(0.25), "gloss", 1.0, false)
		3:
			tube([f + Vector3(0, -0.055, -0.08), f + out * 2.0 + Vector3(0, -0.055, 0.12)], 0.080, c, "gloss", 0.35, false)
			tube([f + Vector3(0, -0.018, -0.06), f + out * 2.0 + Vector3(0, -0.026, 0.10)], 0.062, Color("f4f3ee"), "cloth", 0.7, false)
			tube([f + out + Vector3(-0.078, -0.035, 0.055), f + out + Vector3(0, 0.038, 0.055), f + out + Vector3(0.078, -0.035, 0.055)], 0.024, c, "gloss", 1.6)
		4:
			tube([f + Vector3(0, -0.052, -0.095), f + out + Vector3(0, -0.056, 0.03), f + out * 2.0 + Vector3(0, -0.050, 0.125)], func (t): return 0.092 - 0.008 * t, Color("f4f3ee"), "gloss", 0.46)
			tube([f + Vector3(0, -0.076, -0.085), f + out * 2.0 + Vector3(0, -0.078, 0.105)], 0.084, c.lightened(0.15), "gloss", 0.18, false)
			tube([f + Vector3(0, -0.006, -0.055), f + out + Vector3(0, -0.008, 0.03), f + out * 2.0 + Vector3(0, -0.020, 0.115)], func (t): return 0.074 + 0.006 * t, c, "cloth", 0.72)
			for i in 3: tube([f + out + Vector3(-0.034, 0.046 - i * 0.006, 0.030 + i * 0.030), f + out + Vector3(0.034, 0.046 - i * 0.006, 0.030 + i * 0.030)], 0.0085, Color("f4f3ee"), "cloth", 1.0, false)
			tube([f + Vector3(0.080 * side, -0.030, -0.045), f + Vector3(0.084 * side, 0.012, 0.0), f + Vector3(0.090 * side, -0.028, 0.055)], 0.0095, Color("f4f3ee"), "gloss")
		5:
			tube([f + Vector3(0, -0.062, -0.07), f + out * 2.0 + Vector3(0, -0.062, 0.12)], 0.078, Color("17120f"), "gloss", 0.28, false)
			tube([f + Vector3(0, -0.018, -0.055), f + out + Vector3(0, -0.020, 0.03), f + out * 2.0 + Vector3(0, -0.034, 0.135)], func (t): return 0.072 - 0.004 * t, c, "gloss", 0.62)
			for i in 2: tube([f + out + Vector3(-0.024, 0.026 - i * 0.006, 0.040 + i * 0.026), f + out + Vector3(0.024, 0.026 - i * 0.006, 0.040 + i * 0.026)], 0.006, Color("17120f"), "cloth", 1.0, false)

# Elbow and hand of each arm, for the left one as we see it and the right one.
func arms(k: float, flesh: Color, top: Color, trim: Color, kind: int):
	var a := [[Vector3(0.31, 0.80, 0.0), Vector3(0.33, 0.58, 0.07)], [Vector3(0.31, 0.80, 0.0), Vector3(0.33, 0.58, 0.07)]]
	match look[POSE]:
		1: a[1] = [Vector3(0.44, 0.98, 0.04), Vector3(0.52, 1.24, 0.10)]
		2: a = [[Vector3(0.33, 0.80, 0.10), Vector3(0.17, 0.99, 0.33)], [Vector3(0.33, 0.80, 0.08), Vector3(0.20, 1.02, 0.42)]]
		3: a = [[Vector3(0.33, 0.79, 0.12), Vector3(-0.10, 0.86, 0.30)], [Vector3(0.33, 0.77, 0.12), Vector3(-0.08, 0.79, 0.34)]]
		4: a[1] = [Vector3(0.38, 0.84, 0.13), Vector3(0.34, 1.10, 0.27)]
		5: a = [[Vector3(0.50, 0.98, 0.04), Vector3(0.53, 1.24, 0.12)], [Vector3(0.50, 0.98, 0.04), Vector3(0.53, 1.24, 0.12)]]
		6: a = [[Vector3(0.44, 0.80, -0.03), Vector3(0.25, 0.62, 0.09)], [Vector3(0.44, 0.80, -0.03), Vector3(0.25, 0.62, 0.09)]]
		7: a[1] = [Vector3(0.38, 1.20, 0.02), Vector3(0.40, 1.52, 0.04)]
	if look[EXTRA] == 3: a = [[Vector3(0.32, 0.78, 0.06), Vector3(0.115, 0.80, 0.34)], [Vector3(0.32, 0.78, 0.06), Vector3(0.115, 0.80, 0.34)]]
	for i in 2:
		var s := -1.0 if i == 0 else 1.0
		var from := Vector3(0.195 * k * s, 0.985, 0)
		var elbow: Vector3 = a[i][0] * Vector3(s * (0.55 + 0.45 * k), 1, 1)
		var hand: Vector3 = a[i][1] * Vector3(s * (0.55 + 0.45 * k), 1, 1)
		var bare := kind in [0, 3, 7, 8, 14]
		var sleeve := top if kind != 2 else trim
		var fat := 0.066 * (1.0 if look[BODY] != 2 else 1.14)
		if bare:
			tube([from, elbow, hand], func (t): return fat * lerpf(1.05, 0.74, t), flesh, "skin")
			if kind in [0, 7, 14]:
				tube([from, from.lerp(elbow, 0.85)], func (t): return fat * lerpf(1.36, 1.44, t), top, "cloth", 1.0, false)
				if kind == 7: tube([from.lerp(elbow, 0.55), from.lerp(elbow, 0.72)], fat * 1.455, trim, "cloth", 1.0, false)
		else:
			var full := 1.62 if kind == 6 else 1.30 if kind in [1, 2] else 1.42 if kind == 5 else 1.18
			tube([from, elbow, elbow.lerp(hand, 0.86)], func (t): return fat * (full + (0.10 * sin(t * 30.0) if kind == 6 else 0.0)) * lerpf(1.0, 0.86 if kind != 5 else 1.12, t), sleeve, "cloth" if not kind in [6, 9, 12] else "gloss")
			tube([elbow.lerp(hand, 0.84), elbow.lerp(hand, 0.92)], fat * (full * 0.86 if kind != 5 else full * 1.14), trim if kind in [2, 5] else Color("f4f3ee") if kind == 4 else sleeve.darkened(0.14), "cloth", 1.0, false)
			if kind == 9:
				var out := Vector3(s, 0, 0).slide((elbow - from).normalized()).normalized()
				var out2 := Vector3(s, 0, 0).slide((hand - elbow).normalized()).normalized()
				for q in [-0.022, 0.022]: tube([from + out * fat * 1.20 + Vector3(0, 0, q), elbow + (out + out2).normalized() * fat * 1.12 + Vector3(0, 0, q), elbow.lerp(hand, 0.84) + out2 * fat * 1.02 + Vector3(0, 0, q)], 0.011, trim, "gloss")
			if kind == 10:
				for q in 2: tube(circle(from.lerp(elbow, 0.45 + q * 0.38), fat * 1.13, (elbow - from).normalized()), 0.012, trim, "cloth", 1.0, false)
				for q in 2: tube(circle(elbow.lerp(hand, 0.22 + q * 0.36), fat * 1.06, (hand - elbow).normalized()), 0.012, trim, "cloth", 1.0, false)
		fist(hand, (hand - elbow).normalized(), s, flesh, i)
	if look[EXTRA] == 3: pad()

# Held with both hands.
func pad():
	var shell_ := Color("20222b")
	ball(Vector3(0, 0.815, 0.40), Vector3(0.105, 0.052, 0.034), shell_, "gloss", Basis(Vector3.RIGHT, -0.5))
	for s in [-1.0, 1.0]:
		tube([Vector3(0.075 * s, 0.82, 0.40), Vector3(0.108 * s, 0.77, 0.385)], 0.036, shell_, "gloss", 1.0, false)
		ball(Vector3(0.036 * s, 0.846, 0.436), Vector3(0.015, 0.010, 0.015), Color("4a4e5e"), "gloss")
	for q in 4: ball(Vector3(0.076, 0.850, 0.424) + Vector3(0, 0.013, 0.007).rotated(Vector3.BACK, q * PI/2), Vector3.ONE * 0.0075, [Color("35b6ff"), Color("ff5fa8"), Color("ffc53a"), Color("5fe08a")][q], "glow")

func fist(h: Vector3, way: Vector3, s: float, flesh: Color, i: int):
	if look[EXTRA] in [2, 6]:
		var red := Color("d92f36") if look[EXTRA] == 2 else Color("ffc93f")
		var stuff_ := "gloss" if look[EXTRA] == 2 else "metal"
		var turn := Basis(Quaternion(Vector3.UP, way))
		ball(h + way * 0.075, Vector3(0.105, 0.118, 0.112), red, stuff_, turn)
		ball(h + way * 0.05 + Vector3(-0.075 * s, 0.01, 0.05), Vector3(0.042, 0.062, 0.045), red, stuff_, turn)
		tube([h - way * 0.045, h - way * 0.005], 0.076, Color("f4f3ee"), "cloth", 1.0, false)
		return
	ball(h + way * 0.030, Vector3(0.064, 0.070, 0.058), flesh, "skin", Basis(Quaternion(Vector3.UP, way)))
	ball(h + way * 0.028 + Vector3(-0.052 * s, 0.012, 0.022), Vector3(0.024, 0.036, 0.024), flesh, "skin", Basis(Quaternion(Vector3.UP, way)))
	if i == 1 and look[POSE] in [1, 4]:
		for f in ([-0.034, -0.012, 0.012, 0.034] if look[POSE] == 1 else [-0.020, 0.022]):
			tube([h + way * 0.055 + Vector3(f, 0, 0), h + way * (0.135 if look[POSE] == 1 else 0.155) + Vector3(f * 1.9, 0, 0)], 0.0165, flesh, "skin", 1.0, false)

func head():
	var flesh := ink(SKIN)
	var shade := flesh.darkened(0.16)
	shell(func (_s): return -PI/2 + 0.001, func (_s, _u): return -0.004, flesh, "skin")
	for s in [-1.0, 1.0]:
		ball(spot(1.55 * s, -0.10, 0.02), Vector3(0.050, 0.075, 0.055), flesh, "skin")
		ball(spot(1.46 * s, -0.10, 0.085), Vector3(0.022, 0.042, 0.030), shade, "skin")
	ball(spot(0, -0.20, 0.035), Vector3(0.044, 0.034, 0.036), flesh.lerp(Color("c8543c"), 0.10), "skin")
	eyes(flesh)
	mouth(flesh)
	beard()
	hair()
	hat()
	glasses()

func arc(points: Array, thick, tone: Color, kind := "gloss", flat := 1.0):
	return tube(points.map(func (q): return spot(q[0], q[1], q[2] if q.size() > 2 else 0.006)), thick, tone, kind, flat)

func eyes(flesh: Color):
	var iris := ink(EYE_INK)
	var dark := Color("120d10")
	var kind: int = look[EYE]
	for s in [-1.0, 1.0]:
		var c := Vector2(0.42 * s, 0.02)
		var turn := facing(c.x, c.y)
		var shut: bool = kind == 3 or kind == 6 and s > 0
		if shut:
			arc([[c.x - 0.15, c.y - 0.05], [c.x - 0.07, c.y + 0.055], [c.x, c.y + 0.085], [c.x + 0.07, c.y + 0.055], [c.x + 0.15, c.y - 0.05]], 0.0135, dark)
		elif kind == 0:
			ball(spot(c.x, c.y), Vector3(0.040, 0.060, 0.016), dark, "gloss", turn)
			ball(spot(c.x + 0.03, c.y + 0.07, 0.042), Vector3(0.012, 0.015, 0.006), Color.WHITE, "glow", turn)
		else:
			var tall: float = {1: 0.076, 2: 0.070, 4: 0.062, 5: 0.076, 6: 0.076, 7: 0.092}[kind]
			var broad: float = 0.066 if kind != 7 else 0.080
			ball(spot(c.x, c.y), Vector3(broad, tall, 0.020), Color("fbfaf7"), "gloss", turn)
			ball(spot(c.x * 0.97, c.y - 0.01, 0.022), Vector3(0.040, 0.046, 0.016), iris, "gloss", turn)
			ball(spot(c.x * 0.97, c.y - 0.01, 0.040), Vector3(0.022, 0.027, 0.012), dark, "gloss", turn)
			ball(spot(c.x * 0.97 + 0.035, c.y + 0.045, 0.062), Vector3(0.010, 0.012, 0.006), Color.WHITE, "glow", turn)
			# The lid: how much of the eye is shown makes the mood.
			var lid: Array = {1: [0.20, 0.20], 2: [0.05, 0.05], 4: [0.02, 0.21], 5: [0.19, 0.19], 6: [0.20, 0.20], 7: [0.27, 0.27]}[kind]
			var inner: float = c.y + lid[0]
			var outer: float = c.y + lid[1]
			var line := []
			for i in 7:
				var t := i / 6.0
				var x = c.x + (t - 0.5) * 0.36 * s * (1.0 if kind != 7 else 1.15)
				line.append([x, lerpf(inner, outer, t) - 0.13 * pow(absf(t - 0.5) * 2.0, 2.2) * (1.0 if kind != 2 else 0.6), 0.040])
			if kind in [2, 4]:
				# Skin over the top half.
				for q in 3: arc(line.map(func (w): return [w[0], w[1] + 0.035 + q * 0.05, 0.034 - q * 0.008]), 0.017, flesh, "skin")
			arc(line, 0.012, dark)
			if kind == 5:
				for q in 3: arc([[c.x + (0.10 + q * 0.045) * s, c.y + 0.15 - q * 0.05, 0.05], [c.x + (0.17 + q * 0.055) * s, c.y + 0.23 - q * 0.075, 0.085]], func (t): return lerpf(0.009, 0.003, t), dark)
		if look[BROW] == 4: continue
		var tone := ink(HAIR_INK).darkened(0.1) if look[HAIR] or look[BEARD] else Color("241712")
		var up := 0.30 if kind != 7 else 0.36
		var lift: Array = [[0.0, 0.035, -0.03], [0.0, 0.03, -0.02], [-0.085, 0.0, 0.055], [0.02, 0.075, 0.03]][look[BROW]]
		if look[BROW] == 3 and s < 0: lift = [0.0, 0.02, -0.03]
		arc([[0.24 * s, up + lift[0], 0.016], [0.42 * s, up + lift[1], 0.016], [0.62 * s, up + lift[2], 0.016]], func (t): return (0.024 if look[BROW] == 1 else 0.015) * (1.0 - 0.45 * t), tone, "hair", 0.8)

func mouth(flesh: Color):
	var line := Color("4a1a1a") if flesh.get_luminance() > 0.20 else Color("b8685a")
	var y := -0.46
	match look[MOUTH]:
		0: arc([[-0.20, y + 0.055], [-0.10, y - 0.015], [0, y - 0.04], [0.10, y - 0.015], [0.20, y + 0.055]], 0.0115, line)
		2: arc([[-0.15, y - 0.01], [0, y - 0.02], [0.12, y + 0.02], [0.21, y + 0.085]], 0.0115, line)
		3: arc([[-0.15, y], [0, y - 0.004], [0.15, y]], 0.0115, line)
		1, 4, 5, 6:
			# An open mouth: dark, with teeth or a tongue in it.
			var big := 0.24 if look[MOUTH] != 4 else 0.13
			var deep := 0.15 if look[MOUTH] != 4 else 0.17
			var rows := []
			for i in 9:
				var t := i / 8.0
				rows.append(t)
			for i in 9:
				var t: float = rows[i]
				var half := big * sqrt(maxf(0.0, 1.0 - t * t * 0.96)) if look[MOUTH] != 4 else big * sin(PI * clampf(t * 0.94 + 0.06, 0, 1))
				var yy := y + 0.06 - deep * t
				var teeth: bool = look[MOUTH] in [1, 6] and t < 0.52
				var tone := (Color("fbfaf7") if look[MOUTH] == 1 else Color("ffc93f")) if teeth else Color("3b0f14")
				if look[MOUTH] == 5 and t > 0.45: tone = Color("f0707c")
				arc([[-half, yy + 0.02 * (1.0 - t)], [0, yy, 0.008], [half, yy + 0.02 * (1.0 - t)]], 0.0105, tone, "gloss" if not teeth or look[MOUTH] == 1 else "metal")
			if look[MOUTH] == 5: ball(spot(0.02, y - 0.10, 0.03), Vector3(0.040, 0.052, 0.018), Color("f0707c"), "gloss", facing(0, y - 0.12))
			if look[MOUTH] == 6:
				for i in 5: arc([[-0.15 + i * 0.075, y + 0.055, 0.03], [-0.15 + i * 0.075, y - 0.012, 0.03]], 0.0035, Color("9a6a12"))

func beard():
	if not look[BEARD]: return
	var tone := ink(HAIR_INK)
	match look[BEARD]:
		1: shell_low(0.010, tone.lerp(ink(SKIN), 0.45), -0.30)
		2: arc([[-0.23, -0.395, 0.03], [-0.10, -0.315, 0.04], [0, -0.335, 0.035], [0.10, -0.315, 0.04], [0.23, -0.395, 0.03]], func (t): return 0.010 + 0.017 * sin(PI * t), tone, "hair")
		3:
			ball(spot(0, -0.80, 0.02), Vector3(0.082, 0.070, 0.058), tone, "hair")
			arc([[-0.22, -0.62, 0.01], [-0.24, -0.45, 0.02], [-0.13, -0.33, 0.025], [0, -0.335, 0.025], [0.13, -0.33, 0.025], [0.24, -0.45, 0.02], [0.22, -0.62, 0.01]], 0.0145, tone, "hair")
		4, 5:
			shell_low(0.050, tone, -0.26)
			arc([[-0.26, -0.44, 0.03], [-0.12, -0.32, 0.045], [0, -0.335, 0.04], [0.12, -0.32, 0.045], [0.26, -0.44, 0.03]], 0.019, tone, "hair")
			if look[BEARD] == 5:
				for i in 5:
					var x := (i - 2) * 0.062
					tube([MID + Vector3(x, -0.33, 0.25), MID + Vector3(x * 0.8, -0.47, 0.30), MID + Vector3(x * 0.4, -0.62 + absf(x) * 0.7, 0.285)], func (t): return lerpf(0.060, 0.016, t), tone, "hair")

# Beard along the jaw, thinning out towards the ears and clear of the mouth.
func shell_low(thick: float, tone: Color, high: float):
	var p := PackedVector3Array()
	var n := PackedVector3Array()
	var idx := PackedInt32Array()
	for i in 16:
		for k in 41:
			var side := lerpf(-1.42, 1.42, k / 40.0)
			var up_edge := high + 0.22 * smoothstep(0.7, 1.4, absf(side)) - 0.30 * smoothstep(0.42, 0.16, absf(side))
			var t := i / 15.0
			var up := lerpf(-1.25, up_edge, t)
			var stand := thick * smoothstep(0.0, 0.25, 1.0 - t) * smoothstep(1.42, 1.15, absf(side)) + 0.003
			p.append(spot(side, up, stand / 0.42))
			n.append((p[-1] - MID).normalized())
	grid(16, 41, idx)
	put(surface(p, n, idx), tone, "hair")

# The hairline: high in front, down to the neck behind.
static func line_at(side: float, front := 0.62, back := -0.45) -> float:
	var a := absf(side)
	if a < 1.25: return front - 0.10 * smoothstep(0.55, 1.25, a)
	return lerpf(front - 0.10, back, smoothstep(1.25, 1.85, a))

func hair():
	var kind: int = look[HAIR]
	var under: bool = look[HAT] in [1, 2, 3, 4, 7, 10, 11]
	var tone := ink(HAIR_INK)
	if not kind: return
	# Under a hat the big styles lie flat; what hangs stays.
	if under and kind in [3, 4, 5, 6, 10, 14, 15, 16, 17]: kind = 1
	var base := func (thick): shell(func (s): return line_at(s), func (_s, _u): return thick, tone)
	match kind:
		1: shell(func (s): return line_at(s), func (_s, _u): return 0.010, tone.lerp(ink(SKIN), 0.18))
		2: shell(func (s): return line_at(s), func (s, u): return 0.016 + 0.009 * sin((PI/2 - u) * 26.0 + sin(s * 3.0) * 0.8), tone)
		3: puffy(0.085, 0.020, 0, tone)
		4: puffy(0.22, 0.034, 130, tone)
		5:
			base.call(0.03)
			seeded(func (q): ball(spot(q.x, q.y, 0.13), Vector3.ONE * 0.066, tone, "hair"), 58, 0.52)
		6:
			base.call(0.014)
			turned([[0.02, 0.60], [0.22, 0.597], [0.315, 0.57], [0.328, 0.50], [0.34, 0.42], [0.365, 0.20], [0.37, 0.12]], tone, "hair", 0.98, 0.0, MID + Vector3(0, 0, -0.02))
		7:
			shell(func (s): return line_at(s), func (_s, _u): return 0.004, tone.lerp(ink(SKIN), 0.45))
			for i in 9:
				var x := (i - 4) * 0.088
				var line := []
				for q in 13:
					var w := lerpf(0.72, 3.45, q / 12.0)
					var d := Vector3(x * 1.9 * (1.0 - 0.25 * absf(cos(w))), sin(w), cos(w)).normalized()
					line.append(MID + round_off(d) * 1.035)
				tube(line, func (t): return 0.026 + 0.004 * sin(t * 90.0), tone, "hair")
		8, 9:
			base.call(0.030)
			var far := 0.44 if kind == 8 else 0.92
			var thin := 0.034 if kind == 8 else 0.021
			var count := 19 if kind == 8 else 31
			for i in count:
				var side := lerpf(-PI + 0.75, PI - 0.75, i / (count - 1.0)) + PI
				var top_at := spot(side, 0.75, 0.05)
				var out := spot(side, 0.05, 0.15 + 0.03 * (i % 2))
				var end := out + Vector3(0, -far - 0.05 * (i % 3), 0)
				if kind == 9: end = Vector3(end.x * 0.80, end.y, minf(end.z, -0.05) * 0.95)
				tube([top_at, out, out.lerp(end, 0.55), end], func (t): return thin * (1.0 + 0.10 * sin(t * 60.0)) * (1.0 - 0.3 * t), tone, "hair")
		10:
			base.call(0.026)
			ball(MID + Vector3(0, wide.y + 0.085, -0.08), Vector3(0.145, 0.125, 0.145), tone, "hair")
			tube(circle(MID + Vector3(0, wide.y + 0.005, -0.075), 0.088), 0.018, Color("d92f36"))
		11:
			base.call(0.030)
			var from := spot(PI, 0.42, 0.06)
			tube(circle(from + Vector3(0, 0.015, -0.015), 0.050, Vector3(0, 0.45, -1).normalized()), 0.018, Color("d92f36"))
			tube([from, from + Vector3(0, 0.05, -0.15), from + Vector3(0.02, -0.16, -0.22), from + Vector3(0.05, -0.44, -0.16)], func (t): return 0.052 + 0.055 * sin(PI * minf(1.0, t * 1.15)) * (1.0 - 0.5 * t), tone, "hair")
		12, 13:
			shell(func (s): return lerpf(line_at(s, 0.50), -0.30, smoothstep(0.95, 1.35, absf(s))), func (s, u): return 0.045 + 0.02 * smoothstep(0.8, 1.6, absf(s)), tone)
			var long := 0.80 if kind == 12 else 0.34
			for i in 21:
				var side := lerpf(-1.95, 1.95, i / 20.0) + PI
				var a := spot(side, 0.25, 0.09)
				var b := spot(side, -0.15, 0.13)
				var c := b + Vector3(0, -long + 0.02 * (i % 2), 0)
				if kind == 13: c = MID + (c - MID) * Vector3(0.92, 1, 0.92)
				else: c = Vector3(c.x * 0.88, c.y, c.z * 0.80)
				tube([a, b, c], func (t): return 0.062 * (1.0 - 0.45 * t * t), tone, "hair")
		14:
			shell(func (s): return line_at(s), func (_s, _u): return 0.006, tone.lerp(ink(SKIN), 0.35))
			for i in 9:
				var w := lerpf(0.85, 3.0, i / 8.0)
				var d := Vector3(0, sin(w), cos(w))
				var foot := MID + round_off(d)
				tube([foot, foot + d * (0.19 + 0.06 * sin(i / 8.0 * PI)) + Vector3(0, 0.02, -0.05)], func (t): return lerpf(0.078, 0.012, t * t), tone, "hair", 1.0, false)
		15:
			base.call(0.032)
			seeded(func (q):
				var a := spot(q.x, q.y, 0.03)
				var d := (a - MID).normalized()
				tube([a, a + (d + Vector3(0, 0.35, 0.12)).normalized() * 0.20], func (t): return lerpf(0.070, 0.004, t), tone, "hair", 1.0, false), 34, 0.55)
		16:
			shell(func (s): return line_at(s, 0.56), func (_s, _u): return 0.034, tone)
			for i in 6:
				var x := -0.55 + i * 0.16
				tube([spot(x - 0.15, 1.15, 0.05), spot(x + 0.05, 0.86, 0.15), spot(x + 0.34, 0.66 + i * 0.02, 0.13), spot(x + 0.55, 0.60 + i * 0.03, 0.05)], func (t): return 0.052 + 0.030 * sin(PI * t) - 0.03 * t, tone, "hair")
		17:
			base.call(0.022)
			for s in [-1.0, 1.0]:
				var c := MID + Vector3(0.30 * s, 0.36, -0.04)
				ball(c, Vector3.ONE * 0.155, tone, "hair")
				lumps(c, 0.155, 0.030, 44, tone)
				tube(circle(c - Vector3(0.085 * s, 0.115, 0), 0.060, Vector3(0.6 * s, 0.8, 0).normalized()), 0.017, Color("d92f36"))

static func circle(c: Vector3, r: float, axis := Vector3.UP) -> Array:
	var x := axis.cross(Vector3.RIGHT if absf(axis.x) < 0.9 else Vector3.UP).normalized()
	var y := axis.cross(x)
	var out := []
	for i in 21: out.append(c + (x * cos(i * TAU / 20) + y * sin(i * TAU / 20)) * r)
	return out

# Evenly strewn spots above the hairline, always the same ones.
func seeded(act: Callable, count: int, low: float):
	if count == 0: return
	for i in count * 2:
		var up := asin(1.0 - (i + 0.5) / count)
		var side := fposmod(i * 2.39996, TAU) - PI
		if up > maxf(line_at(side, low, -0.25), -0.25): act.call(Vector2(side, up))

func lumps(c: Vector3, r: float, small: float, count: int, tone: Color):
	for i in count:
		var y := 1.0 - 2.0 * (i + 0.5) / count
		var w := i * 2.39996
		var d := Vector3(cos(w) * sqrt(1.0 - y * y), y, sin(w) * sqrt(1.0 - y * y))
		ball(c + d * r * 0.93, Vector3.ONE * small, tone.lightened(0.02 * (i % 3)), "hair")

func puffy(thick: float, small: float, count: int, tone: Color):
	var full := func (s, u): return thick * (0.72 + 0.28 * smoothstep(-0.4, 0.7, u))
	shell(func (s): return line_at(s, 0.56, -0.38), full, tone)
	seeded(func (q): ball(spot(q.x, q.y, full.call(q.x, q.y) * smoothstep(-0.02, 0.35, q.y - line_at(q.x, 0.56, -0.38)) / 0.42 - 0.01), Vector3.ONE * small, tone, "hair"), count, 0.60)

func hat():
	var c := ink(HAT_INK)
	match look[HAT]:
		1, 2, 10:
			var way := 1.0 if look[HAT] != 2 else -1.0
			shell(func (s): return 0.40 - 0.05 * cos(s) * way, func (_s, _u): return 0.052, c, "cloth")
			# The brim.
			var p := PackedVector3Array()
			var n := PackedVector3Array()
			var idx := PackedInt32Array()
			for i in 9:
				for k in 25:
					var side := lerpf(-1.15, 1.15, k / 24.0)
					var t := i / 8.0
					var reach := 0.28 * t * pow(cos(side * 1.25), 0.55)
					var q := spot(side, 0.36, 0.10) - MID
					p.append(MID + (q + Vector3(sin(side) * 0.35, -0.10 * t * t - 0.055 * pow(absf(side), 2.0) * t, cos(side * 0.6)) * Vector3(reach, 1, reach)) * Vector3(1, 1, way))
					n.append(Vector3(0, 1, 0.12 * way).normalized())
			grid(9, 25, idx)
			put(surface(p, n, idx), c.darkened(0.12) if look[HAT] != 10 else Color("ffc53a"), "cloth")
			if look[HAT] == 10:
				var at := spot(0, 0.72, 0.135)
				var turn := facing(0, 0.72)
				var star := PackedVector3Array([at])
				var up := PackedVector3Array([turn.z])
				var tri := PackedInt32Array()
				for i in 11:
					var q := Vector2.UP.rotated(i * PI / 5) * (0.105 if i % 2 == 0 else 0.046)
					star.append(at + turn * Vector3(q.x, -q.y, 0))
					up.append(turn.z)
					if i: tri.append_array(PackedInt32Array([0, i, i + 1]))
				put(surface(star, up, tri), Color("ffc53a"), "gloss")
			ball(MID + Vector3(0, wide.y * 1.13, 0), Vector3(0.024, 0.014, 0.024), c.darkened(0.2))
		3:
			shell(func (_s): return 0.34, func (s, u): return 0.060 + 0.006 * sin(s * 26.0), c, "cloth")
			for q in 2: arc_round(0.36 + q * 0.085, 0.13, 0.040, c.darkened(0.14))
			ball(MID + Vector3(0, wide.y * 1.22, -0.02), Vector3.ONE * 0.085, c.lightened(0.25))
		4:
			shell(func (_s): return 0.42, func (_s, u): return 0.055, c, "cloth")
			turned([[0.445, 0.20], [0.52, 0.13], [0.60, 0.05], [0.605, 0.045]], c.darkened(0.06), "cloth", 0.96, 0.0, MID)
			arc_round(0.46, 0.135, 0.017, c.darkened(0.25))
		5:
			tube([spot(-PI/2, 0.05, 0.14), spot(-PI/2, 0.75, 0.22 + bulk()), MID + Vector3(0, wide.y * (1.12 + bulk()), 0), spot(PI/2, 0.75, 0.22 + bulk()), spot(PI/2, 0.05, 0.14)], 0.028, Color("20222b"), "gloss")
			for s in [-1.0, 1.0]:
				ball(spot(PI/2 * s, -0.05, 0.12), Vector3(0.062, 0.125, 0.125), c, "gloss")
				ball(spot(PI/2 * s, -0.05, 0.235), Vector3(0.022, 0.082, 0.082), c.darkened(0.35), "gloss")
		6: arc_round(0.50, 0.075 + bulk() * 0.5, 0.042, c)
		7:
			shell(func (s): return lerpf(0.44, -0.25, smoothstep(1.4, 2.1, absf(s))), func (_s, _u): return 0.040, c, "gloss")
			for s in [-1.0, 1.0]: tube([spot(PI, -0.05, 0.11), spot(PI, -0.05, 0.11) + Vector3(0.07 * s, -0.16, -0.05), spot(PI, -0.05, 0.11) + Vector3(0.11 * s, -0.36, -0.03)], func (t): return 0.040 - 0.012 * t, c.darkened(0.08), "gloss", 0.4)
		8:
			var y := wide.y * (0.80 + bulk())
			var p := PackedVector3Array()
			var n := PackedVector3Array()
			var idx := PackedInt32Array()
			for i in 2:
				for k in 61:
					var w := k * TAU / 60.0
					var peak := absf(fposmod(k / 60.0 * 6.0, 1.0) * 2.0 - 1.0)
					var r := 0.285 + 0.045 * i
					p.append(MID + Vector3(cos(w) * r, y + (0.09 + 0.13 * peak) * i, sin(w) * r))
					n.append(Vector3(cos(w), 0.2, sin(w)).normalized())
			grid(2, 61, idx)
			put(surface(p, n, idx), Color("ffc93f"), "metal")
			tube(circle(MID + Vector3(0, y + 0.01, 0), 0.290), 0.024, Color("ffb52a"), "metal")
			for k in 6:
				var w := k * TAU / 6.0
				ball(MID + Vector3(cos(w) * 0.332, y + 0.235, sin(w) * 0.332), Vector3.ONE * 0.026, Color("ffe08a"), "metal")
				ball(MID + Vector3(cos(w + 0.52) * 0.302, y + 0.05, sin(w + 0.52) * 0.302), Vector3.ONE * 0.022, [Color("e23636"), Color("35b6ff")][k % 2], "gloss")
		11:
			shell(func (_s): return 0.46, func (_s, u): return 0.060 + 0.05 * smoothstep(0.7, 1.2, u), c, "cloth")
			var p := PackedVector3Array()
			var n := PackedVector3Array()
			var idx := PackedInt32Array()
			for i in 7:
				for q in 57:
					var a := q * TAU / 56.0
					var t := i / 6.0
					var r := lerpf(0.40, 0.70, t)
					p.append(MID + Vector3(sin(a) * r * 0.94, 0.175 + 0.13 * t * t * pow(absf(sin(a)), 3.0) - 0.035 * t * pow(absf(cos(a)), 2.0), cos(a) * r))
					n.append(Vector3(-sin(a) * 0.3 * t, 1, 0).normalized())
			grid(7, 57, idx)
			put(surface(p, n, idx), c.darkened(0.06), "cloth")
			arc_round(0.49, 0.135, 0.026, c.darkened(0.45))
			ball(spot(0, 0.49, 0.20), Vector3(0.036, 0.028, 0.012), Color("ffc93f"), "metal")
		9: tube(circle(MID + Vector3(0, wide.y + 0.20 + bulk() * 0.4, 0), 0.23, Vector3(0, 1, 0.18).normalized()), 0.026, Color("ffdf72"), "glow")

# How far the hair stands up, for what sits on top of it.
func bulk() -> float: return {3: 0.16, 4: 0.46, 5: 0.24, 6: 0.40, 10: 0.10, 14: 0.12, 15: 0.16, 16: 0.12}.get(look[HAIR], 0.05)

func arc_round(up: float, lift: float, thick: float, tone: Color):
	var line := []
	for i in 33: line.append(spot(i * TAU / 32 - PI, up, lift))
	tube(line, thick, tone, "cloth", 1.0, false)

func glasses():
	var kind: int = look[GLASSES]
	if not kind: return
	var rim: Color = {2: Color("d9a944"), 5: Color("ffc93f"), 6: Color("dbe9f5")}.get(kind, Color("15161d"))
	var stuff_ := "metal" if kind in [2, 5] else "gloss"
	if kind == 3:
		var p := PackedVector3Array()
		var n := PackedVector3Array()
		var idx := PackedInt32Array()
		for i in 7:
			for k in 33:
				var side := lerpf(-1.35, 1.35, k / 32.0)
				p.append(spot(side, lerpf(0.20, -0.15, i / 6.0) * (1.0 - 0.35 * pow(absf(side) / 1.35, 3.0)), 0.13 + 0.03 * sin(i / 6.0 * PI)))
				n.append((p[-1] - MID).normalized())
		grid(7, 33, idx)
		put(surface(p, n, idx), Color("35e0ff"), "gloss")
		return
	for s in [-1.0, 1.0]:
		var c := spot(0.42 * s, 0.02, 0.15)
		var turn := facing(0.36 * s, 0.0)
		if kind == 4:
			var p := PackedVector3Array([c + turn.z * -0.01])
			var n := PackedVector3Array([turn.z])
			var idx := PackedInt32Array()
			for i in 11:
				var q := Vector2.UP.rotated(i * PI / 5) * (0.135 if i % 2 == 0 else 0.066)
				p.append(c + turn * Vector3(q.x, -q.y, 0))
				n.append(turn.z)
				if i: idx.append_array(PackedInt32Array([0, i, i + 1]))
			put(surface(p, n, idx), Color("ff5fa8"), "gloss")
			var edge := []
			for i in 11: edge.append(p[i + 1])
			tube(edge, 0.013, Color("ffd6ea"), "gloss", 1.0, false)
		else:
			var r := Vector2(0.112, 0.082) if kind in [1, 6] else Vector2(0.112, 0.100) if kind == 5 else Vector2(0.098, 0.098)
			var ring := []
			for i in 25:
				var w := i * TAU / 24
				var e := 0.65 if kind in [1, 6] else 1.0
				ring.append(c + turn * Vector3(signf(cos(w)) * pow(absf(cos(w)), e) * r.x, signf(sin(w)) * pow(absf(sin(w)), e) * r.y, 0))
			if kind in [1, 5]: ball(c, Vector3(r.x, r.y, 0.012), Color("0b0c12") if kind == 1 else Color("3b2a12"), "gloss", turn)
			tube(ring, 0.0135 if kind in [1, 6] else 0.010, rim, stuff_, 1.0, false)
		tube([c + turn * Vector3(0.10 * s, 0.03, 0), spot(1.15 * s, 0.10, 0.13), spot(1.62 * s, 0.05, 0.06)], 0.011, rim if kind != 4 else Color("ffd6ea"), stuff_)
	tube([spot(-0.16, 0.05, 0.155), spot(0, 0.08, 0.165), spot(0.16, 0.05, 0.155)], 0.011, rim if kind != 4 else Color("ffd6ea"), stuff_)
