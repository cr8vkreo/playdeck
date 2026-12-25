extends "res://check_base.gd"
# A player who presses everything: never inside a thing, never out of the hall, never stuck. SEED, MINUTES
var most_in := 0.0
var worst := ""
var seen := {}
var quick := 0.0
var before := Vector3.ZERO
var clear_ := 0
var feet_off := 0.0
var trace: Array = []
func watch() -> void:
	if OS.has_environment("TRACE"):
		trace.append("%s feet %s v %s curl %.2f pan %.3f %.3f under %s" % [h.state, h.feet, h.v, h.curl, room.pans[0].lo.y, room.pans[1].lo.y, h.under.get("tag", "-")])
		if trace.size() > 8: trace.pop_front()
		if (h.feet - before).length() > 0.55 and clear_ <= 0: print("\n".join(trace), "\n")
	seen[h.state] = seen.get(h.state, 0) + 1
	if not h.feet.is_finite(): yes(false, "his place is not a number"); quit(1)
	var step_: float = (h.feet - before).length()
	if step_ > quick and clear_ <= 0: quick = step_; far_at = "%s %s -> %s" % [h.state, before, h.feet]
	clear_ -= 1
	before = h.feet
	if h.state in ["climb", "flat", "ladder"]: return
	for b: Dictionary in room.solid(h.load_):
		if h.feet.y + 0.04 >= b.hi.y or h.feet.y + h.high() - 0.06 <= b.lo.y: continue
		var d := minf(minf(h.feet.x + h.R - b.lo.x, b.hi.x - h.feet.x + h.R), minf(h.feet.z + h.R - b.lo.z, b.hi.z - h.feet.z + h.R))
		var c := Vector2(h.feet.x - clampf(h.feet.x, b.lo.x, b.hi.x), h.feet.z - clampf(h.feet.z, b.lo.z, b.hi.z))
		if c.length() > 0.001: d = h.R - c.length()
		if h.feet.y + h.STEP >= b.hi.y: continue
		if d > most_in: most_in = d; worst = "%s at %s in %s (%s .. %s)" % [h.state, h.feet, b.get("tag", "?"), b.lo, b.hi]
var far_at := ""
func go() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = int(OS.get_environment("SEED")) if OS.has_environment("SEED") else 1
	var most := int((float(OS.get_environment("MINUTES")) if OS.has_environment("MINUTES") else 6.0) * 3600)
	const SPOTS := [[-7, 0, 3], [-9, 2.3, -6], [-4, 2.3, -7.2], [2.9, 3, -6.9], [6.3, 3, -6.9], [9, 4.4, 5], [0, 0, 6.8], [-1.6, 1.1, -4.4], [3, 0, 0], [8.5, 0, 0], [-9.6, 2, 0.7], [1, 4, 6.6], [6.6, 0, 3.5]]
	var n := 0
	var stuck := 0
	var way := Vector3.ZERO
	var up := 0.0
	var held := {}
	var spot := Vector3.ZERO
	while n < most:
		if n % 1200 == 0:
			g.stay()
			var s: Array = SPOTS[r.randi() % SPOTS.size()]
			clear_ = 6
			h.put_(Vector3(s[0], s[1], s[2]), r.randf() * TAU)
			room.running = r.randf() < 0.7
			spot = h.feet
		if r.randf() < 0.05: way = Vector3.ZERO if r.randf() < 0.15 else Vector3(r.randf_range(-1, 1), 0, r.randf_range(-1, 1)).normalized(); up = r.randf_range(-1, 1)
		held = {jump = r.randf() < 0.6, hand = held.get("hand", false) if r.randf() < 0.95 else r.randf() < 0.5}
		run(1, {way = way, up = up, jump = r.randf() < 0.05, hand = r.randf() < 0.03, roll = r.randf() < 0.015, held = held})
		n += 1
		# stuck: whatever is pressed for four seconds, he stays within a hand's width
		if n % 1200 == 600: spot = h.feet
		if n % 1200 == 1199 and h.feet.distance_to(spot) < 0.15:
			stuck += 1
			print("  stuck? ", h.state, " ", h.feet)
		var p: Dictionary = room.parcel()
		if p.p.y < -0.05 or absf(p.p.x) > 11.2 or absf(p.p.z) > 8.2: yes(false, "the parcel left the hall %s" % p.p)
	yes(most_in < 0.06, "never inside anything: at most %.3f m, %s" % [most_in, worst])
	yes(absf(h.feet.x) < 11 and absf(h.feet.z) < 8.05 and h.feet.y > -0.01, "still in the hall")
	yes(stuck == 0, "never stuck")
	yes(quick < 0.62, "never jumps from place to place: %.2f m, %s" % [quick, far_at])
	print("  states ", seen)
