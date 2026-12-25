extends "res://check_base.gd"
# A player who presses everything: never inside a thing, never out of the room, never stuck, never somewhere else at once. SEED, MINUTES
var most_in := 0.0
var in_t := 0.0
var worst := ""
var seen := {}
var quick := 0.0
var quick_at := ""
var before := Vector3.ZERO
var clear_ := 60
var last: Array = []
var good: Vector3
func watch() -> void:
	seen[h.state] = int(seen.get(h.state, 0)) + 1
	if not h.feet.is_finite():
		yes(false, "his place is not a number")
		quit(1)
	if absf(h.feet.x) > 20.2 or absf(h.feet.z) > 16.2 or h.feet.y < -0.05 or h.feet.y > 27.0:
		if OS.has_environment("TRACE"): print("\n".join(last))
		yes(false, "out of the room %s" % h.feet)
	var d: float = h.feet.distance_to(before)
	if clear_ <= 0 and d > quick and h.t > 0.0:
		quick = d
		quick_at = "%s %s -> %s" % [h.state, before, h.feet]
	if OS.has_environment("TRACE"):
		last.append("%s t %.2f %s v %s under %s" % [h.state, h.t, h.feet, h.v, h.under.tag if h.under else "-"])
		if last.size() > 60: last.pop_front()
		if clear_ <= 0 and d > 0.8: print("\n".join(last), "\n")
	clear_ -= 1
	before = h.feet
	if h.state in ["climb", "hang", "cloth", "pole", "grind"] or clear_ > 0: return

	# longer than a moment inside something
	if r.free_at(h.feet + Vector3(0, h.STEP + 0.02, 0), h.R - 0.10, h.high() - h.STEP - 0.12, r.near(h.feet)): in_t = 0.0
	else:
		in_t += 1.0 / 60.0
		if in_t > most_in:
			most_in = in_t
			worst = "%s at %s" % [h.state, h.feet]
			if OS.has_environment("TRACE") and in_t > 0.35 and in_t < 0.37: print("INSIDE\n", "\n".join(last))
func go() -> void:
	await begin()
	var dice := RandomNumberGenerator.new()
	dice.seed = int(OS.get_environment("SEED")) if OS.has_environment("SEED") else 1
	var most := int((float(OS.get_environment("MINUTES")) if OS.has_environment("MINUTES") else 6.0) * 3600)
	const SPOTS := [[8, 0, 3], [-9, 7.3, -4], [-3, 0, 2], [13.8, 9.5, -2], [17, 10.5, 5], [3, 9, -13], [0, 12.7, 15], [-12, 0, 3], [18.4, 12.7, -8], [18.4, 17, -12], [0, 0, -10], [9, 23.9, -15], [6, 0, 12], [16, 4, -1], [-14, 0, -12], [5, 0, -10]]
	var stuck := 0
	var spot := Vector3.ZERO
	var far := 0.0
	for n in most:
		if n % 1200 == 0:
			var s: Array = SPOTS[dice.randi() % SPOTS.size()]
			clear_ = 40
			await at(s[0], s[1], s[2], dice.randf() * TAU)
		if n % 1200 == 600:
			spot = h.feet
			far = 0.0
		far = maxf(far, h.feet.distance_to(spot))
		if n % 1200 == 1199 and far < 0.3 and not h.state in ["got", "out"]:
			stuck += 1
			print("  stuck? ", h.state, " ", h.feet)
		if h.state == "out" or p.out_t >= 0.0 or p.show_t > 0.0 or p.end_t >= 0.0: clear_ = 10
		if p.end_t >= 0.0: p.stay()
		if h.hearts < 3 and dice.randf() < 0.01: h.hearts = 4
		if dice.randf() < 0.05: want = Vector3.ZERO if dice.randf() < 0.15 else Vector3(dice.randf_range(-1, 1), 0, dice.randf_range(-1, 1)).normalized()
		if dice.randf() < 0.05: look = Vector2(dice.randf_range(-1, 1), dice.randf_range(-1, 1)) if dice.randf() < 0.3 else Vector2.ZERO
		held = {jump = held.get("jump", false) if dice.randf() < 0.94 else dice.randf() < 0.6}
		for k: Array in [["jump", 0.05], ["hand", 0.025], ["roll", 0.02]]: if dice.randf() < float(k[1]): once[k[0]] = true
		await frame()
	yes(most_in < 0.35, "never longer than a moment inside anything: at most %.2f s, %s" % [most_in, worst])
	yes(stuck == 0, "never stuck")
	yes(quick < 0.75, "never jumps from place to place: %.2f m, %s" % [quick, quick_at])
	yes(seen.size() > 9, "and did a bit of everything")
	print("  notes ", p.count, "  records ", p.found, "  states ", seen)
