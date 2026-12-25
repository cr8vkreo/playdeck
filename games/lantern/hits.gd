extends RefCounted
# Blows that land where they are seen to land. The body is a dozen rounded
# boxes that move with its bones; a blow is the line of the blade, the fist or
# the shin, followed on its whole way from one frame to the next, so nothing
# fast passes through anybody between two frames.
#
#   var blow := Hits.new()
#   blow.start(me, {hold = "r", low = .15, high = .95, r = .03})      a blade
#   blow.start(me, {limb = "calf_r", r = .06})                        a kick
#   every frame, after me.step(): for h in blow.test([foe, other]): ...
#       h = {who, part, place, way, speed}
const Actor := preload("actor.gd")
# part, bone, from, to (seen from the bone, on a body of 1.80 m), how thick
const BODY := [
	["head", 5, Vector3(0, .03, .01), Vector3(0, .13, .02), .105],
	["chest", 2, Vector3(0, .05, 0), Vector3(0, .25, 0), .155],
	["belly", 0, Vector3(0, .0, 0), Vector3(0, .17, 0), .145],
	["arm_l", 7, Vector3(.02, 0, 0), Vector3(.27, 0, 0), .055], ["fore_l", 8, Vector3(.02, 0, 0), Vector3(.33, 0, 0), .045],
	["arm_r", 11, Vector3(-.02, 0, 0), Vector3(-.27, 0, 0), .055], ["fore_r", 12, Vector3(-.02, 0, 0), Vector3(-.33, 0, 0), .045],
	["thigh_l", 14, Vector3(0, -.05, 0), Vector3(0, -.44, 0), .085], ["shin_l", 15, Vector3(0, 0, 0), Vector3(0, -.43, 0), .058], ["foot_l", 16, Vector3(0, -.04, -.03), Vector3(0, -.055, .17), .045],
	["thigh_r", 18, Vector3(0, -.05, 0), Vector3(0, -.44, 0), .085], ["shin_r", 19, Vector3(0, 0, 0), Vector3(0, -.43, 0), .058], ["foot_r", 20, Vector3(0, -.04, -.03), Vector3(0, -.055, .17), .045]]
# What strikes, when it is not held in a hand
const LIMBS := {hand_l = [9, Vector3(.0, 0, 0), Vector3(.09, 0, 0)], hand_r = [13, Vector3(.0, 0, 0), Vector3(-.09, 0, 0)],
	lowerarm_l = [7, Vector3(.24, 0, 0), Vector3(.30, 0, 0)], lowerarm_r = [11, Vector3(-.24, 0, 0), Vector3(-.30, 0, 0)],
	calf_l = [14, Vector3(0, -.38, .02), Vector3(0, -.46, .05)], calf_r = [18, Vector3(0, -.38, .02), Vector3(0, -.46, .05)],
	foot_l = [15, Vector3(0, -.25, .0), Vector3(0, -.50, .05)], foot_r = [19, Vector3(0, -.25, .0), Vector3(0, -.50, .05)],
	ball_l = [16, Vector3(0, -.03, .02), Vector3(0, -.06, .19)], ball_r = [20, Vector3(0, -.03, .02), Vector3(0, -.06, .19)], Head = [5, Vector3(0, .08, .06), Vector3(0, .12, .08)]}
var who: Actor
var how := {}
var last: Array[Vector3] = []
var struck := []               # everybody is hit once a blow
var going := false
func start(actor: Actor, what: Dictionary) -> void:
	who = actor
	how = what
	struck = []
	last = edge()
	going = true
func stop() -> void: going = false
# The striking line now, in the world.
func edge() -> Array[Vector3]:
	if how.has("hold"): return who.held(how.hold, how.get("low", 0.12), how.get("high", 0.9))
	var l: Array = LIMBS[how.get("limb", "hand_r")]
	var k: float = who.leg / 0.9
	return [who.spot(l[0], l[1] * k), who.spot(l[0], l[2] * k)]
# Everybody the blow met since the last call. `always` also counts it outside
# the frames in which the movement's own blow lives.
func test(foes: Array, always := false) -> Array:
	if not going: return []
	var now := edge()
	var was := last
	last = now
	if not always and not who.live(): return []
	var out := []
	var far := maxf(was[0].distance_to(now[0]), was[1].distance_to(now[1]))
	var thick: float = how.get("r", 0.05)
	var parts := clampi(ceili(far / 0.06), 1, 24)
	var dir0 := was[1] - was[0]
	var dir1 := now[1] - now[0]
	var long0 := dir0.length()
	var long1 := dir1.length()
	var turned := dir0
	var straight := long0 < 0.01 or long1 < 0.01 or absf(dir0.normalized().dot(dir1.normalized())) > 0.9995
	if not straight:
		dir0 /= long0
		dir1 /= long1
	for foe: Actor in foes:
		if foe == who or foe in struck: continue
		var boxes := body(foe)
		var found := {}
		for i in parts + 1:
			var g := float(i) / parts
			var a := was[0].lerp(now[0], g)
			var b := a + turned.lerp(dir1, g) if straight else a + dir0.slerp(dir1, g) * lerpf(long0, long1, g)     # an edge swings, it does not take the short cut
			var deep := 0.0
			for box: Array in boxes:
				var n := between(a, b, box[1], box[2])
				var d := n[0].distance_to(n[1])
				if d < thick + box[3] and thick + box[3] - d > deep:
					deep = thick + box[3] - d
					var way := (now[1] - was[1]) if far > 0.001 else n[1] - n[0]
					found = {who = foe, part = box[0], place = n[1] + (n[0] - n[1]).normalized() * minf(d, box[3]), way = way.normalized(), speed = far}
			if not found.is_empty(): break     # the first place it touches is where it lands
		if not found.is_empty():
			struck.append(foe)
			out.append(found)
	return out
# The rounded boxes of a body, in the world: [part, one end, other end, thick]
static func body(a: Actor) -> Array:
	var k := a.leg / 0.9
	var out := []
	for b: Array in BODY: out.append([b[0], a.spot(b[1], b[2] * k), a.spot(b[1], b[3] * k), b[4] * k])
	return out
# The two nearest points of two lines.
static func between(a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> Array[Vector3]:
	var u := b - a
	var v := d - c
	var w := a - c
	var uu := u.dot(u)
	var vv := v.dot(v)
	var uv := u.dot(v)
	var uw := u.dot(w)
	var vw := v.dot(w)
	var s := 0.0
	var t := 0.0
	if uu < 1e-9 and vv < 1e-9: return [a, c]
	if uu < 1e-9: t = clampf(vw / vv, 0.0, 1.0)
	elif vv < 1e-9: s = clampf(-uw / uu, 0.0, 1.0)
	else:
		var n := uu * vv - uv * uv
		s = clampf((uv * vw - uw * vv) / n, 0.0, 1.0) if n > 1e-9 else 0.0
		t = (uv * s + vw) / vv
		if t < 0.0:
			t = 0.0
			s = clampf(-uw / uu, 0.0, 1.0)
		elif t > 1.0:
			t = 1.0
			s = clampf((uv - uw) / uu, 0.0, 1.0)
	return [a + u * s, c + v * t]
