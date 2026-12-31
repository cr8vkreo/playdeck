extends RefCounted
# The tables of play/data, and what one line of moves.json means at a moment t (seconds since the press).
const NEAR := 0.0001
static var feel: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://play/data/feel.json"))
static var foes: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://play/data/foes.json"))
static var waves: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://play/data/waves.json"))
static var weapons: Dictionary = all_weapons()
static func all_weapons() -> Dictionary:          # what a foe carries has its own table of blows, under the name of the foe
	var w: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://play/data/moves.json"))
	for k: String in foes: if foes[k] is Dictionary and foes[k].has("weapon"): w[k] = foes[k].weapon
	return w

static func blow(weapon: String, id: String) -> Dictionary: return weapons[weapon].blows[id]
static func all(m: Dictionary) -> float: return m.windup + m.active + m.recovery
static func active(m: Dictionary, t: float) -> bool: return t >= m.windup - NEAR and t < m.windup + m.active - NEAR

# Second of the clip. The three parts meet without a jolt: the wind-up speeds up into the cut, and the cut runs out into the recovery.
static func clip_at(m: Dictionary, t: float) -> float:
	var c: Array = m.clip; var lag: float = m.get("lag", 0.0); t -= lag; var w: float = m.windup - lag; var a: float = m.active; var r: float = m.recovery; var cut: float = (c[2] - c[1]) / a
	if t <= 0.0: return c[0]
	if t < w and m.has("poise"): return poise(m, t, cut)
	if t < w: return bend(c[0], c[1], minf(0.7 * (c[1] - c[0]) / w, cut) * w, cut * w, t / w)
	if t < w + a: return lerpf(c[1], c[2], (t - w) / a)
	if t < w + a + r: return bend(c[2], c[3], minf(cut * r, 1.2 * (c[3] - c[2])), 0.6 * (c[3] - c[2]), (t - w - a) / r)
	return c[3]
# A blow that can be read: up into its own pose, there almost still, then into the cut. poise: [second of the clip, reached at, left at]
static func poise(m: Dictionary, t: float, cut: float) -> float:
	var p: Array = m.poise; var c: Array = m.clip; var creep: float = minf(0.12 * (p[2] - p[1]), (c[1] - p[0]) * 0.4); var w: float = m.windup
	if t < p[1]: return bend(c[0], p[0], 0.0, 0.12 * p[1], t / p[1])
	if t < p[2]: return p[0] + creep * (t - p[1]) / (p[2] - p[1])
	return bend(p[0] + creep, c[1], 0.12 * (w - p[2]), cut * (w - p[2]), (t - p[2]) / (w - p[2]))
# From a to b with the given slopes at both ends, never backwards (the slopes are kept below three times the middle one).
static func bend(a: float, b: float, from: float, to: float, x: float) -> float:
	var d := b - a; from = clampf(from, 0.0, 3.0 * d); to = clampf(to, 0.0, 3.0 * d)
	return a + from * (x - 2 * x * x + x * x * x) + d * (3 * x * x - 2 * x * x * x) + to * (x * x * x - x * x)
# How much of the way is done, 0 to 1: as the clip itself walks (line: metadata "way"), or between the two moments of "step".
static func way_at(m: Dictionary, t: float, line: PackedFloat32Array) -> float:
	if m.has("step"): return smoothstep(m.step[0], m.step[1], t)
	if line.is_empty(): return 0.0
	return along(line, m.clip[0], m.clip[3], clip_at(m, t))
static func along(line: PackedFloat32Array, from: float, to: float, at: float) -> float:
	var a := read(line, from); var b := read(line, to)
	return 0.0 if absf(b - a) < 0.01 else (read(line, at) - a) / (b - a)
static func read(line: PackedFloat32Array, at: float) -> float:
	var x := clampf(at * 30.0, 0.0, line.size() - 1.0); var i := int(x)
	return lerpf(line[i], line[mini(i + 1, line.size() - 1)], x - i)
