extends Node3D
# The solid cells as one soft body per stretch of the level. Each cell is four quarters; a quarter is a corner, an edge, a dent or plain.
const FRONT := 0.62; const BACK := -1.55; const ROUND := 0.17; const WIDE := 16
const KINDS := {35: 0, 61: 1, 119: 2}
var mats: Array = []; var parts := {}; var before := {}
var stage: Variant
var vs: PackedVector3Array; var ns: PackedVector3Array; var u: PackedVector2Array; var t: PackedVector2Array; var cs: PackedColorArray; var ix: PackedInt32Array
func dress(look: Dictionary) -> void:
	mats.clear()
	for k in 4:
		var m := ShaderMaterial.new(); m.shader = preload("land.gdshader"); m.set_shader_parameter("noise", preload("make.gd").noise()); m.set_shader_parameter("kind", k); m.set_shader_parameter("main", [look.earth, look.card, look.wood, Color("c98d4a")][k]); m.set_shader_parameter("top", look.grass); m.set_shader_parameter("seam", look.seam); mats.append(m)
func rebuild(s: Variant) -> void:
	stage = s
	for a in ceili(s.w / float(WIDE)):
		# Only stretches where something changed.
		var sum := hash(stretch(a * WIDE - 1, WIDE + 2)); if before.get(a) == sum: continue
		before[a] = sum
		for k in 4:
			var key := a * 4 + k; clear_()
			for y in s.h: for x in range(a * WIDE, mini(s.w, (a + 1) * WIDE)): if KINDS.get(s.at(x, y), -1) == k: cell(x, y, k)
			if not parts.has(key): var n := MeshInstance3D.new(); n.material_override = mats[k]; add_child(n); parts[key] = n
			parts[key].material_override = mats[k]; parts[key].mesh = made()
func stretch(x0: int, n: int) -> PackedByteArray:
	var o := PackedByteArray(); for y in stage.h: for x in range(x0, x0 + n): var c: int = stage.at(x, y); o.append(c if KINDS.has(c) else 0)
	return o
func clear_() -> void: vs = PackedVector3Array(); ns = PackedVector3Array(); u = PackedVector2Array(); t = PackedVector2Array(); cs = PackedColorArray(); ix = PackedInt32Array()
func made() -> ArrayMesh:
	var m := ArrayMesh.new(); if vs.is_empty(): return m
	var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = vs; a[Mesh.ARRAY_NORMAL] = ns; a[Mesh.ARRAY_TEX_UV] = u; a[Mesh.ARRAY_TEX_UV2] = t; a[Mesh.ARRAY_COLOR] = cs; a[Mesh.ARRAY_INDEX] = ix; m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); return m
func same(x: int, y: int, k: int) -> bool: return y < 0 or x < 0 or x >= stage.w or KINDS.get(stage.at(x, y), -1) == k
func cell(x: int, y: int, k: int) -> void:
	var mid := Vector2(x + 0.5, y + 0.5); var up := same(x, y + 1, k); var down := same(x, y - 1, k); var left := same(x - 1, y, k); var right := same(x + 1, y, k)
	if up and down and left and right and same(x - 1, y - 1, k) and same(x + 1, y - 1, k) and same(x - 1, y + 1, k) and same(x + 1, y + 1, k):
		if k == 3: up = false
		var f := vs.size(); for q: Vector2 in [Vector2(-0.5, -0.5), Vector2(0.5, -0.5), Vector2(0.5, 0.5), Vector2(-0.5, 0.5)]: corner(mid + q, FRONT, Vector3(0, 0, 1), 0.5, 1.5 + deep(x, y, k) - q.y, false)
		for i: int in [f, f + 2, f + 1, f, f + 3, f + 2]: ix.append(i)
		return
	for sx: int in [-1, 1]: for sy: int in [-1, 1]:
		var side := right if sx > 0 else left; var end := up if sy > 0 else down; var both := same(x + sx, y + sy, k); quarter(mid, sx, sy, side, end, both, k, x, y)
func deep(x: int, y: int, k: int) -> float:
	for n in 5: if not same(x, y + 1 + n, k): return float(n)
	return 5.0
func corner(q: Vector2, z: float, n: Vector3, d: float, below: float, minus: bool) -> void: vs.append(Vector3(q.x, q.y, z)); ns.append(n); u.append(q); t.append(Vector2(d, below)); cs.append(Color(1.0 if minus else 0.0, 0, 0))
func quarter(mid: Vector2, sx: int, sy: int, side: bool, end: bool, both: bool, k: int, x: int, y: int) -> void:
	# A row of points from the middle out, for each step along the outline.
	var rays: Array = []; var minus := sx * sy > 0; var base := 0.0 if not same(x, y + 1, k) else 1.0 + deep(x, y, k) - 0.0
	if not side and not end: for i in 7: var a := i / 6.0 * PI / 2.0; rays.append([Vector2.ZERO, Vector2(cos(a), sin(a)) * 0.5, Vector2(cos(a), sin(a))])
	elif not side: for i in 2: rays.append([Vector2(0, i * 0.5), Vector2(0.5, i * 0.5), Vector2(1, 0)])
	elif not end: for i in 2: rays.append([Vector2((1 - i) * 0.5, 0), Vector2((1 - i) * 0.5, 0.5), Vector2(0, 1)])
	elif not both:
		# A dent: the outline is only the far point, the distance runs around it.
		for i in 5: var a := i / 4.0 * PI / 2.0; var far := Vector2(0.5, 0.5); var d := -Vector2(sin(a), cos(a)); var reach := 0.5 / maxf(absf(d.x), absf(d.y)); rays.append([far + d * reach, far, -d])
	else: rays = [[Vector2.ZERO, Vector2(0.5, 0), Vector2.ZERO], [Vector2(0, 0.5), Vector2(0.5, 0.5), Vector2.ZERO]]
	var f := vs.size(); var plain := side and end and both; var rows := [1.0, 0.55, ROUND, ROUND * 0.62, ROUND * 0.29, ROUND * 0.08, 0.0] if not plain else [1.0, 0.0]; var s := Vector2(sx, sy)
	for r: Array in rays:
		var total: float = (r[1] - r[0]).length()
		for e: float in rows:
			var d := minf(e, total) if e > ROUND else e; if e == 1.0: d = total
			elif e == 0.55: d = lerpf(ROUND, total, 0.5) if total > ROUND else ROUND
			var q: Vector2 = r[1] + (r[0] - r[1]).normalized() * d if total > 0.001 else r[1]; var c := clampf(1.0 - d / ROUND, 0.0, 1.0); var n := Vector3(r[2].x * sx * c, r[2].y * sy * c, sqrt(maxf(0.0, 1.0 - c * c)))
			if plain: n = Vector3(0, 0, 1); d = 0.5
			corner(mid + q * s, FRONT - ROUND + ROUND * n.z if not plain else FRONT, n, d, base + 0.5 - q.y * sy, minus)
	var many := rows.size()
	for i in rays.size() - 1: for j in many - 1: face(f + i * many + j, f + (i + 1) * many + j, f + i * many + j + 1, f + (i + 1) * many + j + 1, sx * sy < 0)
	if plain or both and side and end: return
	if side and end: return
	# And back into the depth.
	for i in rays.size() - 1:
		var g := vs.size()
		for r: Array in [rays[i], rays[i + 1]]: var n := Vector3(r[2].x * sx, r[2].y * sy, 0); for z: float in [FRONT - ROUND, BACK]: corner(mid + r[1] * s, z, n, 0.0, base + 0.5 - r[1].y * sy, minus)
		face(g, g + 2, g + 1, g + 3, sx * sy < 0)
func face(a: int, b: int, c: int, d: int, flip: bool) -> void: for i: int in ([a, c, b, b, c, d] if flip else [a, b, c, b, d, c]): ix.append(i)
