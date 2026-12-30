extends RefCounted
# Plays a stored combo (combos in moves/*.json) by pressing the buttons for it: for trials, the computer player and the checks.
# steps = [[move or action, ticks to wait after it is first possible], ...]
const Sim := preload("sim.gd")
const FAR := 500; const FAR_AIR := 450          # closer than this, jumps go straight up
var steps: Array = []; var at := 0; var waited := 0; var done := false

func start(steps_: Array) -> void: steps = steps_; at = 0; waited = 0; done = steps.is_empty()
static func keys(f: RefCounted, id: String) -> int:          # the buttons and the direction of a move
	var q: Dictionary = f.moves[id].input; var b := 0
	for k: String in q.press: b |= Sim.L << int(Sim.BIT[k])
	match q.dir:
		"down": b |= Sim.DOWN
		"up": b |= Sim.UP
		"forward": b |= Sim.RIGHT if f.face > 0 else Sim.LEFT
		"back": b |= Sim.LEFT if f.face > 0 else Sim.RIGHT
	return b
func read(sim: Sim, side: int) -> int:
	var f := sim.p[side]; var o := sim.p[1 - side]; var toward := Sim.RIGHT if o.x > f.x else Sim.LEFT
	if f.state == "squat": return toward if absi(o.x - f.x) > FAR else 0
	if done or f.stop > 0 or sim.stop > 0: return 0
	var act: String = steps[at][0]
	if not sim.may(f, act): return 0
	if f.state == "move" and f.m().hits.size() > 1 and f.struck + 1 < 1 << f.m().hits.size(): return 0          # all of its blows first
	if waited < steps[at][1]: waited += 1; return 0
	at += 1; waited = 0; done = at >= steps.size()
	match act:
		"super_jump", "jump":
			if act == "super_jump" and f.state != "move": f.dirs.append(2)
			return Sim.UP | (toward if f.air and absi(o.x - f.x) > FAR_AIR else 0)
		"dash", "air_dash": return Sim.D
	return keys(f, act) if sim.turned(f) == f.face else mirrored(keys(f, act))
static func mirrored(b: int) -> int: return b & ~(Sim.LEFT | Sim.RIGHT) | (Sim.RIGHT if b & Sim.LEFT else 0) | (Sim.LEFT if b & Sim.RIGHT else 0)
