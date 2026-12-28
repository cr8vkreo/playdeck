extends RefCounted
# Something solid that has let go of the road: a wrecked car, a van, a door, a wheel. A box with weight that lands on its corners. Every corner that touches
# pushes back where it touches, rubs, and tells how hard it was, so what you see dented is what was hit.
const GRAV := 14.0
var road: RefCounted; var s := 0.0; var d := 0.0          # near which place of the road it is
var p := Vector3.ZERO; var v := Vector3.ZERO; var b := Basis(); var w := Vector3.ZERO; var heart := Vector3.ZERO          # middle of its weight; heart = where that is on the thing itself
var pts := PackedVector3Array(); var wheels := 0; var inv := Vector3.ONE; var kg := 1300.0; var rub := 0.62; var bounce := 0.22; var trip := 1.0; var lost := 0          # the first few corners are wheels: they roll, and hold sideways
var news: Array = []; var still := 0.0; var upright := 0.0; var ground := 0.0; var grounded := 0; var rolling := 0; var rubs: Array = []; var age := 0.0; var drag := 0.0; var up_ := Vector3.UP; var here := Vector2.ZERO; var fine := 1.0 / 120.0; var over := 0.0; var fence := true
func box(half: Vector3, mass: float) -> RefCounted:
	kg = mass; heart = Vector3.ZERO; pts.clear(); for x: float in [-1.0, 1.0]: for y: float in [-1.0, 1.0]: for z: float in [-1.0, 1.0]: pts.append(half * Vector3(x, y, z))
	inv = turning(half); return self
static func turning(h: Vector3) -> Vector3: return Vector3(3.0 / (h.y * h.y + h.z * h.z), 3.0 / (h.x * h.x + h.z * h.z), 3.0 / (h.x * h.x + h.y * h.y))
# A car, by the size of its body: four wheels, the corners of both ends, the sills and the roof.
func car(info: Dictionary, mass: float) -> RefCounted:
	kg = mass; heart = Vector3(0, 0.50, 0.0); var z: Array = info.size; var top: float = z[4]; var wide: float = z[3] - 0.13; pts.clear(); wheels = 4
	for q: Vector3 in [Vector3(info.track[0], 0, info.axles[0]), Vector3(-info.track[0], 0, info.axles[0]), Vector3(info.track[1], 0, info.axles[1]), Vector3(-info.track[1], 0, info.axles[1]),
		Vector3(wide * 0.86, 0.36, z[5] - 0.10), Vector3(-wide * 0.86, 0.36, z[5] - 0.10), Vector3(wide * 0.90, 0.40, z[2] + 0.06), Vector3(-wide * 0.90, 0.40, z[2] + 0.06), Vector3(wide * 0.80, 0.66, z[5] - 0.75), Vector3(-wide * 0.80, 0.66, z[5] - 0.75), Vector3(wide * 0.80, 0.80, z[2] + 0.35), Vector3(-wide * 0.80, 0.80, z[2] + 0.35),
		Vector3(0.60, top, 0.15), Vector3(-0.60, top, 0.15), Vector3(0.60, top - 0.02, -0.55), Vector3(-0.60, top - 0.02, -0.55), Vector3(wide, 0.52, 0.0), Vector3(-wide, 0.52, 0.0)]: pts.append(q - heart)
	inv = turning(Vector3(0.90, 0.56, 1.95)); return self
func place(r: RefCounted, s_: float, d_: float, t: Transform3D) -> void: road = r; s = s_; d = d_; b = t.basis.orthonormalized(); p = t * heart; still = 0.0; age = 0.0; over = 0.0; news.clear()
func where() -> Transform3D: return Transform3D(b, p - b * heart)
func turned(j: Vector3) -> Vector3: var l := b.transposed() * j; return b * (l * inv)          # what a twist does to how it spins, for a kilogram
func speed_at(x: Vector3) -> Vector3: return v + w.cross(x - p)
func push(x: Vector3, j: Vector3) -> void: v += j; w += turned((x - p).cross(j)); still = 0.0          # j = change of speed
func stiff(r: Vector3, n: Vector3) -> float: return 1.0 + turned(r.cross(n)).cross(r).dot(n)
# Which place of the road this is.
func near(x: Vector3) -> Vector2:
	var a := s
	if d > 500.0:
		for i in 3: a += clampf((x - road.at(a, 1000.0)).dot(road.along(a, 1000.0)), -12.0, 12.0)
		return Vector2(a, 1000.0 + (x - road.at(a, 1000.0)).dot(road.across(a, 1000.0)))
	for i in 3: a += clampf((x - road.mid(a)).dot(road.vec(road.T, a)), -12.0, 12.0)
	return Vector2(a, (x - road.mid(a)).dot(road.vec(road.R, a)))
func step(dt: float) -> void:
	age += dt; here = near(p); s = here.x; var free: Vector2 = road.room(road.lap(s), d); var f: Basis = road.frame(s, d); var o: Vector3 = road.at(s, here.y if here.y > free.x - 1.5 and here.y < free.y + 1.5 else clampf(here.y, free.x - 1.5, free.y + 1.5)); var side: Vector3 = road.across(s, d); up_ = f.y
	d = here.y if (d > 500.0) == (here.y > 500.0) else d; ground = o.y; if still > 0.6: return
	rubs.clear(); over += dt; var n := 0; while over >= fine and n < 6: over -= fine; n += 1; part(fine, o, f.y, side, free.x - 1.45 - here.y, free.y + 1.45 - here.y)
	if n == 6: over = 0.0
	upright = b.y.dot(f.y); still = still + dt if v.length() < 0.7 and w.length() < 0.8 and grounded > 0 else 0.0; if still > 0.6: v = Vector3.ZERO; w = Vector3.ZERO
func part(dt: float, o: Vector3, up: Vector3, side: Vector3, lo: float, hi: float) -> void:
	v.y -= GRAV * dt; v *= exp(-dt * (0.04 + drag)); w *= exp(-dt * 0.35); if w.length() > 16.0: w = w.normalized() * 16.0
	var was := p; p += v * dt; var l := w.length(); if l > 0.001: b = Basis(w / l, l * dt) * b
	var hits: Array = []; var deep := 0.0; var out := 0.0; var way := Vector3.ZERO; grounded = 0; rolling = 0
	for i in pts.size():
		var r := b * pts[i]; var x := p + r; var h := (x - o).dot(up); if h < 0.0:
				hits.append([i, r, up, 0]); deep = maxf(deep, -h); grounded += 1; rolling += int(i < wheels); if i >= wheels and rubs.size() < 3 and v.length() > 5.0: rubs.append(x)
		if fence and h < 5.0:
			var q := (x - was).dot(side)
			if q > hi:
				hits.append([i, r, -side, 1]); if q - hi > out: out = q - hi; way = -side
			elif q < lo:
				hits.append([i, r, side, 1]); if lo - q > out: out = lo - q; way = side
	if hits.is_empty(): return
	p += up * minf(deep, 0.4) * 0.6 + way * minf(out, 1.5) * 0.9
	for t in 4:
		for c: Array in hits:
			var r: Vector3 = c[1]; var n: Vector3 = c[2]; var u := v + w.cross(r); var vn := u.dot(n); if vn >= 0.0: continue
			var wheel: bool = c[0] < wheels and lost & (1 << c[0]) == 0; if t == 0 and vn < -2.2 and not (wheel and c[3] == 0): news.append([pts[c[0]] + heart, b.transposed() * n, -vn, p + r, c[3]])
			elif t == 0 and wheel and vn < -7.0: news.append([pts[c[0]] + heart, b.transposed() * n, -vn * 0.5, p + r, 2])
			if c[3] == 1 and vn < -9.0 and t == 0: n = (n + up * 0.22).normalized()          # a bumper climbs a wall a little
			var e := bounce if vn < -1.5 and not (wheel and c[3] == 0) else 0.0; var j := -(1.0 + e) * vn / stiff(r, n); v += n * j; w += turned(r.cross(n * j))
			u = v + w.cross(r); var ut := u - n * u.dot(n)
			if wheel and c[3] == 0 and b.y.dot(up) > 0.4:
				var ax := (b.x - n * b.x.dot(n)).normalized(); var az := (b.z - n * b.z.dot(n)).normalized(); var vx := ut.dot(ax); var vz := ut.dot(az); var g := trip if absf(vx) > 7.0 else 0.95
				var jx := clampf(-vx / stiff(r, ax), -g * j, g * j); var jz := clampf(-vz / stiff(r, az), -0.55 * j, 0.55 * j); var q := ax * jx + az * jz; v += q; w += turned(r.cross(q))
			else:
				var q := ut.length(); if q > 0.01: var a := ut / q; var k := -minf(rub * (0.7 if c[3] == 1 else 1.0) * j, q / stiff(r, a)); v += a * k; w += turned(r.cross(a * k))
