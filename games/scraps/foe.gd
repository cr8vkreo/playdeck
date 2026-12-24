extends "body.gd"
# Everything that is in the way: pegs, hoppers, moths, pincushions, rollers and the Iron. Yarn balls and patches move the same way.
var stage: Variant
var kind := "peg"
var dir := -1.0
var awake := false
var dead := 0.0                  # counts up once it is done for
var clock := 0.0
var home := Vector2.ZERO
var hits := 0
var phase := "wait"
var safe := 0.0
var owner: Variant = null
var gone := false
const SIZE := {peg = [0.36, 0.72], hop = [0.38, 0.70], moth = [0.38, 0.6], cushion = [0.42, 0.74], roller = [0.62, 1.24], iron = [1.35, 1.75], yarn = [0.17, 0.34], patch = [0.3, 0.6], bomb = [0.3, 0.6], button = [0.26, 0.52], cutter = [0.5, 1.0]}
const TOUGH := ["cushion", "roller", "cutter"]
func set_(k: String, at: Vector2) -> void: kind = k; p = at; home = at; half = SIZE[k][0]; tall = SIZE[k][1]; clock = fmod(at.x * 0.37, 1.0)
func dies(how: String) -> void:
	if dead > 0.0: return
	dead = 0.001; phase = how; if how == "flip": v = Vector2(dir * -3.0, 10.0)
	stage.cue("squash" if how == "flat" else "flip", mid(), kind)
func step(dt: float) -> void:
	clock += dt; safe = maxf(0.0, safe - dt)
	if dead > 0.0:
		dead += dt; if phase == "flip": v.y -= 40.0 * dt; p += v * dt
		if dead > (0.45 if phase == "flat" else 1.4): gone = true
		return
	match kind:
		"peg": along(dt, 1.9, true)
		"cushion": along(dt, 1.1, true)
		"roller", "cutter": along(dt, 4.2 if kind == "roller" else 6.0, false)
		"hop":
			if ground: v.x = 0.0; if clock > 1.15: clock = 0.0; v = Vector2(dir * 2.6, 13.0); var n: Variant = stage.nearest(p, null); if n: dir = signf(n.p.x - p.x) if n.p.x != p.x else dir; v.x = dir * 2.6
			drop_(dt); stage.shift(self, dt); if wall != 0: dir = -wall; v.x = dir * 2.6
		"moth": p = home + Vector2(sin(clock * 0.8) * 1.2, sin(clock * 1.9) * 1.5); dir = signf(cos(clock * 0.8))
		"patch":
			if clock < 0.45: p.y += 2.4 * dt
			else: along(dt, 3.0, false)
		"button": drop_(dt); stage.shift(self, dt); if ground: v.x = move_toward(v.x, 0.0, 14.0 * dt); if clock > 7.0: gone = true
		"yarn": yarn(dt)
		"iron": iron(dt)
	if p.y < -3.0: gone = true
func drop_(dt: float) -> void:
	v.y = maxf(v.y - 42.0 * dt, -3.4 if phase == "float" else -16.0); if ground and phase == "float": phase = "wait"
func along(dt: float, speed: float, careful: bool) -> void:
	v.x = dir * speed; drop_(dt)
	if careful and ground and not stage.floor_at(p + Vector2(dir * (half + 0.06), -0.1)): dir = -dir; v.x = dir * speed
	stage.shift(self, dt); if wall != 0 and wall == signf(dir): dir = -dir
func yarn(dt: float) -> void:
	v.y = maxf(v.y - 46.0 * dt, -13.0); var fast := v.x; stage.shift(self, dt); if ground: v.y = 8.6; ground = false
	if wall != 0 or absf(v.x) < 0.5: gone = true; stage.cue("puff", mid()); return
	v.x = fast; if clock > 2.6: gone = true
	for f: Variant in stage.foes:
		if f == self or f.dead > 0.0 or not f.awake or f.kind in ["yarn", "patch", "button"] or not meets(f): continue
		gone = true; stage.cue("puff", mid())
		if f.kind == "iron": f.struck()
		elif not f.kind in ["roller", "cutter"]: f.dies("flip")
		return
# The boss waits above you, drops, and is stuck for a moment.
func struck() -> void:
	if safe > 0.0: return
	hits += 1; safe = 1.4; stage.cue("clang", mid(), hits); if hits >= 3: dies("flip"); stage.beaten()
	else: phase = "rise"; clock = 0.0
func iron(dt: float) -> void:
	var fast := 1.0 + hits * 0.35
	match phase:
		"wait":
			var n: Variant = stage.nearest(p, null); var to := Vector2(n.p.x if n else home.x, home.y + 5.2 + sin(clock * 3.0) * 0.2); v = v.lerp((to - p).limit_length(1.0) * 6.5 * fast, 1.0 - exp(-4.0 * dt)); p += v * dt; p.x = clampf(p.x, home.x - 8.0, home.x + 8.0)
			if clock > 2.1 / fast and absf(p.x - to.x) < 0.9: phase = "aim"; clock = 0.0; stage.cue("hiss", mid())
		"aim": p.x += sin(clock * 60.0) * 0.02; p.y += 1.2 * dt; if clock > 0.42 / fast: phase = "fall"; v = Vector2(0, -6)
		"fall": v.y = maxf(v.y - 95.0 * dt, -27.0); stage.shift(self, dt); if ground: phase = "stuck"; clock = 0.0; stage.cue("slam", p, 2.0); stage.steam(self)
		"stuck": if clock > 1.9 / fast: phase = "rise"; clock = 0.0
		"rise": p.y = move_toward(p.y, home.y + 5.2, 9.0 * dt); if p.y >= home.y + 5.1: phase = "wait"; clock = 0.0; v = Vector2.ZERO
