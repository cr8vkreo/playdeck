extends RefCounted
# Builds one mesh out of simple solids, with colours in the corners: limbs,
# heads, houses. Everything of a thing is one draw.
var at := PackedVector3Array()
var out := PackedVector3Array()
var paint := PackedColorArray()
var tris := PackedInt32Array()

func corner(p: Vector3, n: Vector3, c: Color) -> int:
	at.append(p)
	out.append(n.normalized())
	paint.append(c)
	return at.size() - 1

# Godot shows the side that runs clockwise; the normals say which that is.
func tri(a: int, b: int, c: int):
	var face := (at[b] - at[a]).cross(at[c] - at[a])
	if face.dot(out[a] + out[b] + out[c]) > 0.0: tris.append_array([a, c, b])
	else: tris.append_array([a, b, c])

# Rings around the Y axis: [height, radius] or [height, radius, colour].
# `flat` squeezes it from front to back.
func turned(rings: Array, c: Color, t := Transform3D.IDENTITY, flat := 1.0, seg := 12):
	var rows := []
	for i in rings.size():
		var r: Array = rings[i]
		var lo: Array = rings[maxi(0, i - 1)]
		var hi: Array = rings[mini(rings.size() - 1, i + 1)]
		var slope := Vector2(hi[0] - lo[0], lo[1] - hi[1])
		var row := []
		for s in seg:
			var w := TAU * s / seg
			var dir := Vector3(cos(w), 0, sin(w))
			row.append(corner(t * Vector3(dir.x * r[1], r[0], dir.z * r[1] * flat), t.basis * Vector3(dir.x * slope.x, slope.y, dir.z * slope.x / flat), r[2] if r.size() > 2 else c))
		rows.append(row)
	for i in rows.size() - 1:
		for s in seg:
			var n := (s + 1) % seg
			tri(rows[i][s], rows[i][n], rows[i + 1][s])
			tri(rows[i][n], rows[i + 1][n], rows[i + 1][s])

# A limb from 0 to `long`, round at both ends.
func limb(long: float, a: float, b: float, c: Color, c2 = null, split := 2.0, bulge := 0.0):
	var second: Color = c if c2 == null else c2
	var rings := []
	for i in 4: rings.append([-a * cos(i * PI / 8.0), maxf(0.01, a * sin(i * PI / 8.0)), c])
	for i in 7:
		var k := i / 6.0
		rings.append([long * k, lerpf(a, b, k) * (1.0 + bulge * sin(PI * minf(1.0, k * 1.6))), second if k > split else c])
	for i in range(3, -1, -1): rings.append([long + b * cos(i * PI / 8.0), maxf(0.01, b * sin(i * PI / 8.0)), second])
	turned(rings, c)

func ball(p: Vector3, r: Vector3, c: Color, seg := 12, turn := Basis.IDENTITY):
	var rings := []
	var n := maxi(5, seg / 2 + 1)
	for i in n + 1: rings.append([-cos(PI * i / n), maxf(0.004, sin(PI * i / n))])
	# Normals of a stretched ball lean the other way.
	var from := at.size()
	turned(rings, c, Transform3D.IDENTITY, 1.0, seg)
	for i in range(from, at.size()):
		out[i] = (turn * (at[i] / r)).normalized()
		at[i] = p + turn * (at[i] * r)

func box(p: Vector3, size: Vector3, c: Color, turn := Basis.IDENTITY, top = null):
	for side in [Vector3.RIGHT, Vector3.LEFT, Vector3.UP, Vector3.DOWN, Vector3.BACK, Vector3.FORWARD]:
		var u: Vector3 = Vector3.UP if side.y == 0 else Vector3.RIGHT
		var w: Vector3 = side.cross(u)
		var ids := []
		for q in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			ids.append(corner(p + turn * ((side + u * q.x + w * q.y) * size * 0.5), turn * side, top if top != null and side == Vector3.UP else c))
		tri(ids[0], ids[1], ids[2])
		tri(ids[0], ids[2], ids[3])

func mesh() -> ArrayMesh:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = at
	a[Mesh.ARRAY_NORMAL] = out
	a[Mesh.ARRAY_COLOR] = paint
	a[Mesh.ARRAY_INDEX] = tris
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return m
