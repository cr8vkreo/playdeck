extends SceneTree
# Close attention: the ball never skips, never turns by itself in a hand, never
# sits inside a hand, and nobody stands inside somebody else.
const World = preload("world.gd")
const Body = preload("body.gd")
const H = preload("handles.gd")
const C = preload("court.gd")
var bad := 0
func ok(b: bool, what: String): if not b: bad += 1; print("WRONG  ", what)
func blank() -> Dictionary: return {m = Vector2.ZERO, s = Vector2.ZERO, turbo = false, guard = false, shoot = false, pass_ = false, steal = false, jump = false, pick = false, lights = false}
# Trunk, head, arms and legs as capsules: how deep two people are in each other.
const PARTS := [["hips", "chest", 0.115], ["chest", "neck", 0.105], ["neck", "head", 0.075], ["headtop", "headtop", 0.088], ["thighL", "shinL", 0.062], ["thighR", "shinR", 0.062], ["shinL", "footL", 0.045], ["shinR", "footR", 0.045], ["armL", "foreL", 0.042], ["armR", "foreR", 0.042], ["foreL", "handL", 0.034], ["foreR", "handR", 0.034]]
func where(bo, n: String) -> Vector3: return bo.globe(bo.P[bo.ix[n]] if n != "headtop" else bo.P[bo.ix.head] + bo.G[bo.ix.head] * Vector3(0, 0.10, 0.02)) + Vector3(0, bo.shown_air, 0)
func deep(a, b) -> Array:
	var worst := [0.0, ""]
	for p in PARTS:
		var a0 := where(a, p[0]); var a1 := where(a, p[1])
		for q in PARTS:
			var c := Geometry3D.get_closest_points_between_segments(a0, a1 + Vector3(0.0001, 0, 0), where(b, q[0]), where(b, q[1]) + Vector3(0, 0.0001, 0)); var d: float = p[2] + q[2] - c[0].distance_to(c[1])
			if d > worst[0]: worst = [d, p[1] + "/" + q[1]]
	return worst
func pair(who: Array, at: Vector2, foe: Vector2) -> Array:
	var w := World.new(); w.setup([[who[0]], [who[1]]], 5); w.phase = "live"; w.practice = true; var out := [w]
	for b in w.men: b.pad = blank(); var bo := Body.new(); root.add_child(bo); bo.build(b, w, {main = Color.RED, trim = Color.WHITE, shorts = Color.BLACK, ink = Color.WHITE, crew = 0}, 0); out.append(bo)
	out[1].bodies = [out[1], out[2]]; out[2].bodies = out[1].bodies
	w.men[0].pos = at; w.men[1].pos = foe; w.men[0].face = atan2(-at.x, -at.y); return out
func show_(q: Array):
	for k in [1, 2]: var bo = q[k]; bo.shown_ball = q[0].ball.p; bo.show_(1.0, 1.0 / 60.0, {pos = bo.b.pos, air = bo.b.air, face = bo.b.face})
func _initialize():
	moves(); spins(); bodies()
	print("HOOPS touch ", "ALL GOOD" if bad == 0 else "%d WRONG" % bad); quit(1 if bad else 0)
func moves():
	var deepn := {}; var legs_ := {}; var worst := [0.0, ""]; var into := [0.0, ""]; var held := 0; var good := 0
	for m: String in H.ALL.keys() + ["shoot", "fake"]:
		var q := pair(["vale", "osei"], Vector2(0.4, 6.8), Vector2(9, 9)); var w = q[0]; var a = w.men[0]; if m != "jab": a.triple = false
		var last: Vector3 = Vector3.INF
		for k in 110:
			a.pad = blank(); if m in ["shoot", "fake"]: a.pad.shoot = k > 20 and k < (26 if m == "fake" else 58)
			elif k == 20: a.start_move(m)
			w.step(); show_(q); if w.ball.mode != "held": break
			var p: Vector3 = w.ball.p - Vector3(a.pos.x, 0, a.pos.y); var kind: String = "%s %s@%d" % [m, a.state, a.t]
			if k > 2 and last != Vector3.INF and p.distance_to(last) > worst[0]: worst = [p.distance_to(last), kind]
			if k > 2 and last != Vector3.INF and p.distance_to(last) > 0.21: print("  skip %.2f %s" % [p.distance_to(last), kind])
			last = p
			for c in [["hips", "chest", 0.11], ["thighL", "shinL", 0.062], ["thighR", "shinR", 0.062], ["shinL", "footL", 0.045], ["shinR", "footR", 0.045]]:
				var i0 := where(q[1], c[0]); var i1 := where(q[1], c[1]); var x: float = c[2] + C.BALL_R - Geometry3D.get_closest_point_to_segment(w.ball.p, i0, i1).distance_to(w.ball.p)
				if x > 0.03: var key: String = m + " " + c[1]; legs_[key] = maxf(legs_.get(key, 0.0), snappedf(x, 0.001))
			for s in 2:
				if q[1].on_ball[s]:
					held += 1; var side: String = "LR"[s]
					for f: String in ["fingt", "f2t", "f4t", "f5t", "thumbt"]:
						var t: Array = q[1].person.info.tips[f + side]; var bo = q[1]; var i: int = bo.ix[f + side]; var e: Vector3 = bo.globe(bo.P[i] + bo.G[i] * (Vector3(t[0], t[1], t[2]) - bo.person.joints[i])) + Vector3(0, bo.shown_air, 0); var d: float = e.distance_to(w.ball.p) - C.BALL_R
						if absf(d - 0.009) < 0.012: good += 1
						if -d > into[0]: into = [-d, kind + f]
						if -d > 0.02: deepn[kind] = snappedf(-d, 0.001)
		for bo in [q[1], q[2]]: bo.queue_free()
	print("ball in his own body: ", legs_); print(deepn); print("the ball's biggest step from one tick to the next: %.3f m (%s)" % worst); ok(worst[0] < 0.26, "the ball skips"); print("finger pads on the ball: %d%%, deepest in it %.3f m (%s)" % [100 * good / maxi(1, held * 5), into[0], into[1]]); ok(into[0] < 0.02, "a finger is inside the ball")
func spins():
	var q := pair(["vale", "osei"], Vector2(0.4, 8.0), Vector2(9, 9)); var w = q[0]; var a = w.men[0]; a.triple = false; var turn = preload("spin.gd").new(); var most := 0.0; var sum := 0.0; var n := 0; var shot := Vector3.ZERO
	for k in 420:
		a.pad = blank(); a.pad.m = Vector2(sin(k * 0.02), cos(k * 0.02)); a.pad.turbo = (k / 60) % 2 == 0; if k > 360: a.pad.m = Vector2.ZERO; a.pad.shoot = k < 395
		w.step(); show_(q); var was: Quaternion = turn.q; turn.step(w.ball, w.ball.p, q[1].holding() if w.ball.mode == "held" else [], 1.0 / 60.0, q[1].square() if w.ball.mode == "held" else null)
		if k > 5 and k < 350 and w.ball.mode == "held": var v: float = was.angle_to(turn.q) * 60.0; sum += v; n += 1; most = maxf(most, v)
		if w.ball.mode == "shot" and shot == Vector3.ZERO: shot = w.ball.w; var way := Vector3(w.ball.v.x, 0, w.ball.v.z).normalized(); ok(shot.dot(Vector3.UP.cross(way)) < -10.0, "a jump shot has backspin")
	print("turning while he runs with it: %.1f a second on average (radians), at most %.1f" % [sum / maxi(1, n), most]); ok(sum / maxi(1, n) < 3.0, "the ball turns by itself in his hand")
func bodies():
	var worst := {}
	for c in [["drive", "vale", "osei"], ["drive", "crowe", "mori"], ["round", "vale", "osei"], ["shoot", "vale", "crowe"], ["lay", "monroe", "osei"], ["chase", "mori", "vale"]]:
		var q := pair([c[1], c[2]], Vector2(0.4, 7.2), Vector2(0.4, 4.4)); var w = q[0]; var a = w.men[0]; var d = w.men[1]; a.triple = false; var most := [0.0, "", 0]; var over := 0; var said := {}
		for k in 200:
			a.pad = blank(); d.pad = blank(); var h: Vector2 = a.to_hoop(); var r := Vector2(-h.y, h.x); d.pad.guard = true; var to: Vector2 = a.pos + h * 0.7 - d.pos; if c[0] != "drive": d.pad.m = to.limit_length(1.0)
			a.pad.m = h if c[0] in ["drive", "lay", "chase"] or k % 80 < 40 else (h * 0.5 + r).normalized(); a.pad.turbo = c[0] == "chase" or k > 30
			if c[0] == "shoot" and k > 60: a.pad.m = Vector2.ZERO; a.pad.shoot = k < 95; d.pad.jump = k == 78
			if c[0] == "lay" and a.dist() < 3.2: a.pad.shoot = true
			w.step(); show_(q); var x := deep(q[1], q[2]); if x[0] > 0.05: over += 1
			if x[0] > most[0]: most = [x[0], x[1], k]
			if x[0] > 0.05: said[x[1]] = said.get(x[1], 0) + 1
		print("bodies, %s (%s on %s): deepest %.3f m %s at %d, over 5 cm in %d of 200 %s" % [c[0], c[1], c[2], most[0], most[1], most[2], over, said]); ok(most[0] < 0.08, c[0] + ": bodies go through each other")
