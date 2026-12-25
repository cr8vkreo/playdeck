extends RefCounted
# Real steps. The game moves a body forward in a blow, back when it is shoved,
# or turns it on the spot; this sees to it that the feet go there one after the
# other and stand still in between. It only places feet: the way of the body
# itself stays with the game, wall or no wall.
var on := false
var turning := false
var time := 0.0
var long := 0.3
var way := Vector3.ZERO                      # what is meant to be gone, in the world
var hard := false                            # a shove starts at once, a step swells
var at: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]      # where the feet are, in the world
var from: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var first := 0
var lift := 0.06
var hop := [1.0, 1.0]                        # a step on the spot, 0 to 1
var air := false                             # a hop: both feet leave the ground, one just after the other
var held := false                            # standing: the feet are ours
func leap(f: Node3D, by: Vector3, seconds: float) -> void:
	go(f, by, seconds, true)
	air = true
	lift = 0.13 * f.big
func go(f: Node3D, by: Vector3, seconds: float, shoved := false) -> void:
	air = false
	way = by
	long = maxf(seconds, 0.12)
	time = 0.0
	hard = shoved
	lift = 0.06 * f.big
	from = f.actor.ankles()
	at = from.duplicate()
	first = 0 if (from[0] - from[1]).dot(by) > 0.0 else 1
	on = true
	turning = false
	held = false
func stop(f: Node3D) -> void:
	f.dip = 0.0
	if not on and not held: return
	on = false
	held = false
	f.actor.foot = {}
	var want: Array[Vector3] = f.ideal(f.clip, f.time)
	for s in 2:                              # what is left goes softly
		var d := at[s] - want[s]
		d.y = 0.0
		f.actor._slack[s] = d.limit_length(0.5 * f.big)
		f.actor._pin[s] = null
func ease_(g: float) -> float: return 1.0 - (1.0 - g) * (1.0 - g) if hard else smoothstep(0.0, 1.0, g)
# Once a step, before the body's own. `left` < 0: go by the clock; else the metres of the way still to come.
func step(f: Node3D, dt: float, clip: String, when: float) -> void:
	if not on: return
	time += dt
	var g := clampf(time / long, 0.0, 1.0)
	var rest := way * (1.0 - ease_(g)) if not f.stuck_ else Vector3.ZERO
	var want: Array[Vector3] = f.ideal(clip, when)
	for s in 2:
		var x := clampf((g / 0.64) if s == first else (g - 0.32) / 0.68, 0.0, 1.0)
		if air: x = clampf(g / 0.78 if s == first else (g - 0.10) / 0.90, 0.0, 1.0)
		var goal := want[s] + rest
		at[s] = from[s].lerp(goal, smoothstep(0.0, 1.0, x))
		if x >= 1.0: from[s] = at[s]
		f.actor.foot["lr"[s]] = f.on_ground(at[s], lift * sin(PI * x))
	f.dip = (sin(PI * g) * 0.03 - 0.10 * sin(PI * clampf(g * 2.2, 0.0, 1.0)) * 0.5 - 0.13 * sin(PI * clampf((g - 0.55) / 0.45, 0.0, 1.0))) * f.big if air else 0.0
	if g >= 1.0: stop(f)
# Standing: the feet stay where they are, and one after the other steps round when the body has turned away over them.
func stand(f: Node3D, dt: float) -> void:
	if on: return
	var want: Array[Vector3] = f.ideal(f.clip, f.time)
	if not held:
		held = true
		at = f.actor.ankles()
		hop = [1.0, 1.0]
		from = at.duplicate()
	var far := [0.0, 0.0]
	for s in 2: far[s] = Vector2(want[s].x - at[s].x, want[s].z - at[s].z).length() / f.big
	for s in 2:
		if hop[s] < 1.0:
			hop[s] = minf(1.0, hop[s] + dt / 0.20)
			at[s] = from[s].lerp(want[s], smoothstep(0.0, 1.0, hop[s]))
		elif hop[1 - s] >= 0.75 and far[s] >= far[1 - s] and far[s] > 0.13:
			from[s] = at[s]
			hop[s] = 0.0
			f.trod = true
		f.actor.foot["lr"[s]] = f.on_ground(at[s], 0.05 * f.big * sin(PI * hop[s]))
