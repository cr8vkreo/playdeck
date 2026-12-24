extends RefCounted
# Measures, in metres. The hoop is where the world begins; play goes up +z.
const RIM := Vector3(0, 3.05, 0)
const RIM_R := 0.2286
const BALL_R := 0.121
const BOARD_Z := -0.381
const BOARD := Vector2(0.914, 0.535)          # half its width, half its height
const BOARD_Y := 3.435
const BASE_Z := -1.575
const TOP_Z := 12.4
const SIDE := 7.5
const ARC := 7.24
const CORNER := 6.70
const CORNER_Z := 2.75                         # up to here the three-point line runs straight
const G := 9.81
static func flat(p: Vector3) -> Vector2: return Vector2(p.x, p.z)
static func outside(p: Vector2) -> bool: return absf(p.x) >= CORNER if p.y < CORNER_Z else p.length() >= ARC
static func inside_lines(p: Vector2) -> bool: return absf(p.x) <= SIDE and p.y >= BASE_Z and p.y <= TOP_Z
# The throw that starts at a and comes down at b, leaving at this angle.
static func throw_(a: Vector3, b: Vector3, angle: float) -> Vector3:
	var d := Vector2(b.x - a.x, b.z - a.z); var n := maxf(0.05, d.length()); var up := b.y - a.y; var t := tan(angle)
	while n * t - up <= 0.02 and t < 40.0: t += 0.3
	var c := cos(atan(t)); var v := sqrt(G * n * n / (2.0 * c * c * (n * t - up))); var h := d / n * v * c
	return Vector3(h.x, v * sin(atan(t)), h.y)
static func reach_in(a: Vector3, b: Vector3, time: float) -> Vector3:
	return Vector3((b.x - a.x) / time, (b.y - a.y) / time + 0.5 * G * time, (b.z - a.z) / time)

# ---- What is solid up there: [middle, half its size]. The board, the plate that holds the ring, the plate behind the board, the boom, the post and its pad.
const IRON := [[Vector3(0, 3.435, -0.405), Vector3(0.94, 0.56, 0.024)], [Vector3(0, 3.036, -0.302), Vector3(0.07, 0.025, 0.080)], [Vector3(0, 3.40, -0.46), Vector3(0.5, 0.35, 0.03)], [Vector3(0, 3.28, -1.32), Vector3(0.065, 0.12, 0.88)], [Vector3(0, 2.60, -2.15), Vector3(0.085, 0.70, 0.085)], [Vector3(0, 0.98, -2.12), Vector3(0.17, 0.95, 0.17)]]
const DROP := 0.43                             # how far the net hangs down
static func net_r(y: float) -> float: return lerpf(RIM_R, 0.135, pow(clampf((RIM.y - y) / DROP, 0.0, 1.0), 0.80))
# How something round comes out of a box: the way, and how deep it is in. Nothing when they do not touch.
static func box_out(p: Vector3, r: float, q: Array) -> Vector4:
	var d: Vector3 = p - q[0]; var h: Vector3 = q[1]
	if absf(d.x) > h.x + r or absf(d.y) > h.y + r or absf(d.z) > h.z + r: return Vector4.ZERO
	var near := d.clamp(-h, h); var gap := d - near; var g := gap.length()
	if g > 0.0001: return Vector4(gap.x / g, gap.y / g, gap.z / g, r - g) if g < r else Vector4.ZERO
	var room := h - d.abs()                    # the middle itself is inside: out by the nearest side
	if room.z <= room.x and room.z <= room.y: return Vector4(0, 0, 1.0 if d.z >= 0.0 else -1.0, room.z + r)
	return Vector4(1.0 if d.x >= 0.0 else -1.0, 0, 0, room.x + r) if room.x < room.y else Vector4(0, 1.0 if d.y >= 0.0 else -1.0, 0, room.y + r)
static func ring_out(p: Vector3, r: float) -> Vector4:
	var h := Vector2(p.x, p.z); var n := h.length(); if n < 0.001 or absf(p.y - RIM.y) > r + 0.02: return Vector4.ZERO
	var c := h / n * RIM_R; var d := p - Vector3(c.x, RIM.y, c.y); var g := d.length(); if g >= r + 0.009 or g < 0.0001: return Vector4.ZERO
	return Vector4(d.x / g, d.y / g, d.z / g, r + 0.009 - g)
static func in_iron(p: Vector3, r: float) -> float:
	var deep := ring_out(p, r).w; for q: Array in IRON: deep = maxf(deep, box_out(p, r, q).w)
	return deep
# The net, for whatever comes from outside or below.
static func in_net(p: Vector3, r: float) -> float:
	if p.y > RIM.y or p.y < RIM.y - DROP - r: return 0.0
	var n := Vector2(p.x, p.z).length(); var side := net_r(p.y) + r - n; return maxf(0.0, minf(side, p.y - (RIM.y - DROP - r)))
# Where a held ball or a hand may be: never in the iron, and on this side of the board when he is on this side of it. on = where he stands.
static func clear_of(p: Vector3, r: float, on: Vector2, ring := true) -> Vector3:
	if p.y < RIM.y - DROP - r - 0.1 and p.z > -1.9 or absf(p.x) > 1.4: return p
	for k in 4:
		var was := p; var b: Array = IRON[0]; var h: Vector3 = b[1]; var c: Vector3 = b[0]; var front := on.y >= c.z
		var in_z := (c.z + h.z + r) - p.z if front else p.z - (IRON[2][0].z - IRON[2][1].z - r)
		if absf(p.x) < h.x + r and absf(p.y - c.y) < h.y + r and in_z > 0.0:
			var in_x := h.x + r - absf(p.x); var in_y := p.y - (c.y - h.y - r)      # around the side, or under it, when that is nearer
			if in_z <= in_x and in_z <= in_y: p.z += in_z if front else -in_z
			elif in_x <= in_y: p.x += in_x * (1.0 if p.x >= 0.0 else -1.0)
			else: p.y -= in_y
		for i in [1, 3, 4, 5]:
			if i < IRON.size(): var o := box_out(p, r, IRON[i]); p += Vector3(o.x, o.y, o.z) * o.w
		if ring:
			var q := ring_out(p, r); p += Vector3(q.x, q.y, q.z) * q.w
			# under the net and beside it: the nearer the middle, the lower it has to stay
			var a := Vector2(p.x, p.z).length() - r; if p.y < RIM.y and a < RIM_R + 0.05: p.y = minf(p.y, lerpf(RIM.y - DROP - r, RIM.y, clampf((a - 0.135) / (RIM_R + 0.05 - 0.135), 0.0, 1.0)))
		if was == p: break
	return p
