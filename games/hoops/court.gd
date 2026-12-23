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
