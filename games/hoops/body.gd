extends Node3D
# Turns one player of the simulation into a moving person. Legs and trunk come
# from captured motion, the hands go where the ball is, the feet stay planted.
const Person = preload("person.gd")
const Clips = preload("clips.gd")
const C = preload("court.gd")
const H = preload("handles.gd")
const Baller = preload("baller.gd")
const Form = preload("form.gd")
const Idle = preload("idle.gd")
const UP := Vector3.UP
var b                       # baller.gd
var world
var person := Person.new()
var idle := Idle.new()                    # how he stands while nothing happens
var calm := 0.0                           # how much of him that is now
var calm_to := 0.0
var n := 0
var par: PackedInt32Array
var off: PackedVector3Array = []
var ix := {}
var map: PackedInt32Array = []            # clip bone to our bone
var G: Array[Quaternion] = []             # how every bone is turned, he faces +z
var P: PackedVector3Array = []
var blank: Array[Quaternion] = []
var leg := 0.95
var ground := 0.0
var cyc := 0.0
const WORKING := Vector2(0.25, 0.90)       # standing with a live ball: how much he works with it when nobody is near, and when somebody is on him
const BACK_FOOT := Vector3(-0.10, 0.0, -0.20)   # and the foot on the ball's side: in and back, so the ball comes down past his knee
const SOFT := 0.985                             # no leg is quite straight
var ball_side := 0.0
var rest := {}                            # directions at rest
var from: Array[Quaternion] = []          # the pose before, while one passes into the next
var from_hip := Vector3.ZERO
var ease := 1.0
var ease_len := 0.13
var state := ""
var hip := Vector3.ZERO
var lean := Vector2.ZERO
var tell := Vector2.ZERO          # the weight goes where the right stick goes, before the move itself comes
var last_v := Vector2.ZERO
var feet := [{on = false, at = Vector3.ZERO, off = Vector3.ZERO}, {on = false, at = Vector3.ZERO, off = Vector3.ZERO}]
var hands := [Vector3.ZERO, Vector3.ZERO] # smoothed, relative to him
var hand_w := [0.0, 0.0]
var hand_d := [Vector3(0, 0, 1), Vector3(0, 0, 1)]
var hand_n := [Vector3(0, -1, 0), Vector3(0, -1, 0)]
var curl := [0.35, 0.35]
var clock := 0.0
var glance := Vector2.ZERO
var drop := 0.0
var shown := Vector2.ZERO
var shown_air := 0.0
var shown_face := 0.0
var seen_foot := 0
var steps: Array = []                     # where a shoe came down, for sounds
var amble := 0.0
var gaze = null                           # look here instead of at the game
var aura_ := Color(0, 0, 0, 0)

func build(baller, w, look: Dictionary, crew_side: int):
	b = baller; world = w; Clips.ready(); add_child(person); person.build(b.id); idle.build(person, b.seat); n = person.names.size(); par = person.parent; ix = person.index
	for k in n: off.append(person.joints[k] - (person.joints[par[k]] if par[k] >= 0 else Vector3.ZERO)); G.append(Quaternion.IDENTITY); P.append(person.joints[k])
	for name: String in Clips.bones: map.append(ix[name])
	blank.resize(Clips.bones.size()); blank.fill(Quaternion(0, 0, 0, 0)); from.resize(n); from.fill(Quaternion.IDENTITY)
	leg = (person.joints[ix.shinL] - person.joints[ix.thighL]).length() + (person.joints[ix.footL] - person.joints[ix.shinL]).length(); ground = person.info.ground
	for s: String in ["L", "R"]:
		var up: Vector3 = off[ix["fore" + s]] + off[ix["armt" + s]]; var fo: Vector3 = off[ix["foret" + s]] + off[ix["hand" + s]]; var tip: Array = person.info.tips["hand" + s]; var h: Vector3 = Vector3(tip[0], tip[1], tip[2]) - person.joints[ix["hand" + s]]; var thumb: Vector3 = off[ix["thumb" + s]]
		rest[s] = {up = up, fo = fo, bend = up.cross(fo).normalized(), hand = h.normalized(), palm = h.cross(thumb).normalized() * (1.0 if s == "L" else -1.0), th = off[ix["shin" + s]], sh = off[ix["foot" + s]], la = up.length(), lf = fo.length(), lt = off[ix["shin" + s]].length(), ls = off[ix["foot" + s]].length()}
		rest[s].fingers = know_fingers(s)
	var q: Dictionary = b.kit.look; person.dress(look, b.kit.number, {shoe = Color(q.shoe), lace = Color(q.lace), sole = Color(q.sole), sleeve = q.sleeve, sleeve_tint = look.get("sleeve", Color(0.05, 0.05, 0.06)), sock = look.get("sock", Color(0.93, 0.93, 0.94))})

# Every finger: its joints, how long its parts are, and which way it goes when the hand opens wide.
func know_fingers(s: String) -> Array:
	var out := []; var r: Dictionary = rest[s]; var mid: Vector3 = off[ix["fing" + s]]; var across: Vector3 = r.hand.cross(r.palm).normalized()
	for k: Array in [["f2", 0.26, 0.85], ["fing", 0.05, 1.0], ["f4", 0.13, 1.12], ["f5", 0.36, 1.25], ["thumb", 0.30, 0.45]]:
		var a: int = ix[k[0] + s]; var c: int = ix[k[0] + "t" + s]; var tip: Array = person.info.tips[k[0] + "t" + s]; var end := Vector3(tip[0], tip[1], tip[2]) - person.joints[c]; var way := signf((off[a] - mid).dot(across)) if k[0] != "fing" else 0.0
		var q := Quaternion(r.palm, 0.1) * (r.hand as Vector3); var turns := signf(q.dot(across)); out.append({a = a, c = c, base = off[a], one = off[c], two = end, open = k[1] * way * turns, more = k[2], thumb = k[0] == "thumb"})
	return out
# The hand closes: each finger on its own until its pad lies on the ball.
var hold := [0.0, 0.0]
func fingers(s: int, r: Dictionary, ih: int, w: float, dt: float) -> void:
	var g: Quaternion = G[ih]; var c := g.inverse() * (shown_ball_here() - Vector3(0, shown_air, 0) - P[ih]); var gap: float = absf((c - r.hand * 0.085).length() - C.BALL_R)
	hold[s] = lerpf(hold[s], 1.0 if on_ball[s] and w > 0.5 and gap < 0.06 else 0.0, damp(26.0, dt)); var hs: Vector3 = r.hand.cross(r.palm).normalized(); var cu: float = lerpf(0.4, curl[s], w); var h: float = hold[s]; var near_: bool = c.length() < 0.42
	for f: Dictionary in r.fingers:
		var b0: float = cu * (1.1 * f.more if not f.thumb else 0.35); var q1 := Quaternion(hs, b0) * Quaternion(r.palm, f.open * 0.25); var q2 := q1 * Quaternion(hs, cu * (1.2 * f.more if not f.thumb else 0.25)); var free: float = calm * (1.0 - w)
		if free > 0.01: var i1: Quaternion = idle.fingers[f.a]; q1 = q1.slerp(i1, free); q2 = q2.slerp(i1 * (idle.fingers[f.c] as Quaternion), free)
		h = hold[s]
		if h > 0.02 or near_:
			var open := Quaternion(r.palm, f.open); var one: Vector3 = open * (f.one as Vector3); var two: Vector3 = open * (f.two as Vector3); var to: Vector3 = c - f.base; var ax := one.cross(to); ax = ax.normalized() if ax.length() > 0.0001 else hs
			var lo := -0.75; var hi := 1.7; var skin_ := C.BALL_R + (0.011 if f.thumb else 0.009)
			for k in 8:
				var a := (lo + hi) * 0.5; var j: Vector3 = f.base + Quaternion(ax, a) * one; var e := j + Quaternion(ax, a + bent(a)) * two
				if minf((j - c).length() - 0.002, minf((e - c).length(), (j.lerp(e, 0.5) - c).length())) > skin_: lo = a
				else: hi = a
			if h < 0.98:                               # a hand that is not there yet, or is leaving: no finger through it all the same
				var e0: Vector3 = f.base + q1 * (f.one as Vector3); var e1: Vector3 = e0 + q2 * (f.two as Vector3)
				if minf((e1 - c).length(), (e0.lerp(e1, 0.5) - c).length()) < skin_: h = 1.0
			q1 = q1.slerp(Quaternion(ax, lo) * open, h); q2 = q2.slerp(Quaternion(ax, lo + bent(lo)) * open, h)
		G[f.a] = (g * q1).normalized(); G[f.c] = (g * q2).normalized(); P[f.a] = P[ih] + g * f.base; P[f.c] = P[f.a] + G[f.a] * f.one
static func bent(a: float) -> float: return 0.42 + 0.35 * clampf(a, 0.0, 1.2)
func aura(c: Color):
	if c.is_equal_approx(aura_): return
	aura_ = c
	for m in [person.skin, person.kit, person.shoes]: m.set_shader_parameter("aura", Vector3(c.r, c.g, c.b))
static func frame(d: Vector3, r: Vector3) -> Basis:
	var x := d.normalized(); var z := x.cross(r).normalized(); return Basis(x, z.cross(x), z)
static func between(d0: Vector3, r0: Vector3, d1: Vector3, r1: Vector3) -> Quaternion: return Quaternion((frame(d1, r1) * frame(d0, r0).transposed()).orthonormalized())
static func damp(rate: float, dt: float) -> float: return 1.0 - exp(-rate * dt)
func local(p: Vector3) -> Vector3: return (p - Vector3(shown.x, 0, shown.y)).rotated(UP, -shown_face)
func globe(p: Vector3) -> Vector3: return p.rotated(UP, shown_face) + Vector3(shown.x, 0, shown.y)

func walk_tree():
	for k in n: P[k] = (P[par[k]] + G[par[k]] * off[k]) if par[k] >= 0 else hip

# alpha: between the last step of the rules and the next; dt in seconds
func show_(alpha: float, dt: float, was_: Dictionary):
	now_dt = dt; clock += dt; shown = was_.pos.lerp(b.pos, alpha); shown_air = lerpf(was_.air, b.air, alpha); shown_face = lerp_angle(was_.face, b.face, alpha); var t: float = b.t - 1.0 + alpha
	var st: String = b.state; var key: String = st + (b.move if st == "dribble" else str(b.shot.get("kind", "")) if st == "shot" else "")
	if key != state:
		var quick := {"dribble": 0.10, "shot": 0.13, "reach": 0.07, "jump": 0.08, "fall": 0.16}; ease = 0.0 if state != "" else 1.0; ease_len = quick.get(st, 0.17); from = G.duplicate(); from_hip = hip; state = key
	ease = minf(1.0, ease + dt / ease_len); calm_to = 0.0
	var sum := blank.duplicate(); var base := [Vector3.ZERO, 0.0, 0.0]; var sf := sin(shown_face); var cf := cos(shown_face); var v: Vector2 = b.vel; var f := v.x * sf + v.y * cf; var l := v.x * cf - v.y * sf; var sp := v.length(); var own: bool = b.has(); var low := 0.0
	var tw := 0.0; var bow := 0.0; var side := 0.0; var shot_now := false; var wide_to := 0.0
	# ---- what the body does
	match st:
		"shot":
			var q: Dictionary = b.shot; shot_now = true
			if q.is_empty(): Clips.add(sum, base, "stand", 0, 1.0)
			else:
				var k: String = q.kind; var clip := "layup" if (k in Baller.FINISH or k == "dunk") and not q.get("oop", false) else "leap" if q.get("oop", false) else "shot"; var keys := [[0.0, 12.0], [float(q.lift) * 0.5, 17.0], [float(q.lift), 27.0], [float(q.at), 30.0], [float(q.at) + 14.0, 35.0], [float(q.at) + 34.0, 44.0]]
				if clip == "layup": keys = [[0.0, 22.0], [float(q.lift), 40.0], [float(q.at), 48.0], [float(q.at) + 16.0, 57.0], [float(q.at) + 40.0, 63.0]]
				elif clip == "leap": keys = [[0.0, 0.0], [float(q.lift), 15.0], [float(q.at), 25.0], [float(q.at) + 20.0, 36.0], [float(q.at) + 40.0, 46.0]]
				var x := 0.0
				if q.get("fake", false): t = b.fake_t()
				if true:
					x = keys[-1][1]
					for i in range(1, keys.size()):
						if t <= keys[i][0]: x = remap(t, keys[i - 1][0], keys[i][0], keys[i - 1][1], keys[i][1]); break
				var run := 0.0
				if clip == "layup" and t < q.lift - 8: run = clampf((q.lift - 8 - t) / 6.0, 0, 1)
				if k in ["stepback", "hop"] and t < q.gather + 3: run = clampf((q.gather + 3 - t) / 6.0, 0, 1)
				if k == "prohop": run = clampf((8.0 - t) / 6.0, 0, 1)
				# which side the body does it on goes over with the ball
				var left: float = 0.0 if clip != "layup" else float(q.get("leg", b.hand) < 0) if t > float(q.lift) else clampf(0.5 - float(q.get("fs", b.hand)) * 0.5, 0, 1)
				Clips.add(sum, base, clip, x, (1.0 - run) * (1.0 - left), false); Clips.add(sum, base, clip, x, (1.0 - run) * left, true)
				if run > 0.0: stride(sum, base, f, l, sp, run, dt)
				# he loads his legs over the ball, then goes up through it
				var load_: float = smoothstep(0.0, float(q.lift) * 0.62, t) * (1.0 - smoothstep(float(q.lift) - 3.0, float(q.lift) + 3.0, t))
				if clip == "shot":
					var lg: Array = Form.legs(q, t); low = 0.205 * lg[0] * leg; bow = 0.22 * lg[1] - 0.03 * smoothstep(float(q.lift), float(q.at), t); tw = 0.20 * b.hand * lg[2]
				elif clip == "shot": low = 0.150 * load_; bow = 0.20 * load_
				elif clip == "layup": low = 0.110 * load_; bow = 0.34 * smoothstep(0.0, 8.0, t) * (1.0 - smoothstep(float(q.lift) - 2.0, float(q.lift) + 8.0, t)); side = 0.10 * b.hand * load_
				if k == "euro": side += 0.30 * float(q.side) * sin(clampf(t / 22.0, 0, 1) * PI) - 0.26 * float(q.side) * sin(clampf((t - 22.0) / 20.0, 0, 1) * PI)
				if k == "prohop": low += 0.17 * sin(clampf((t - 16.0) / 20.0, 0, 1) * PI); bow += 0.16 * sin(clampf((t - 12.0) / 24.0, 0, 1) * PI)
				if q.has("clutch"): var cu := sin(clampf((t - float(q.clutch)) / 16.0, 0, 1) * PI); bow += 0.22 * cu; tw += 0.30 * float(q.fs) * cu
				if k == "reverse": bow += -0.20 * smoothstep(float(q.lift), float(q.at), t); tw += 0.35 * float(q.fs) * smoothstep(float(q.lift), float(q.at), t)
				if k == "fade": bow = -0.22 * smoothstep(float(q.lift) - 4, float(q.at), t)
				elif k == "dunk": bow += -0.24 * smoothstep(float(q.lift), float(q.at) - 6, t) + 0.55 * smoothstep(float(q.at) - 5, float(q.at) + 1, t); tw = (0.35 if not q.two else 0.0) * b.hand * smoothstep(float(q.lift), float(q.at) - 6, t) * (1.0 - smoothstep(float(q.at) - 5, float(q.at) + 1, t))
		"jump":
			Clips.add(sum, base, "leap", clampf(10.0 + t * 0.55, 10, 40), 1.0)
		"fall":
			var u: float = t; var down := smoothstep(0.0, 20.0, u) * (1.0 - smoothstep(float(b.stagger) - 34.0, float(b.stagger) - 4.0, u)); Clips.add(sum, base, "ready", 0, down); Clips.add(sum, base, "stand", 0, 1.0 - down); low = 0.62 * leg * down; bow = -0.95 * down; feet[0].on = false; feet[1].on = false
		"stumble":
			stride(sum, base, f, l, sp, 1.0, dt); var u := sin(clampf(t / float(b.stagger), 0, 1) * PI); low = 0.12 * u; bow = -0.38 * u; side = 0.25 * u * sin(t * 0.35)
		"win": stand(sum, base, "stand", 1.0, dt); low = 0.03 + 0.03 * sin(clock * 7.0)
		"sad": stand(sum, base, "stand", 1.0, dt); bow = 0.34; low = 0.05
		_:
			var act := 0.0
			if st == "dribble":
				var k0: Dictionary = H.ALL[b.move]; act = 0.0 if k0.get("held", false) else smoothstep(0.0, 5.0, t) * (1.0 - smoothstep(float(k0.len) - 6.0, float(k0.len), t)) * (1.0 - 0.75 * smoothstep(4.2, 6.6, sp)) * (0.0 if k0.has("turn") else 0.85)
				var both: bool = k0.get("split", false) or k0.get("trick", false); var was_hand: int = b.hand if not b.swapped else -b.hand
				if act > 0.0: Clips.add(sum, base, "split" if both else "lunge", lerpf(2.0, 28.0 if both else 24.0, t / float(k0.len)), act, was_hand < 0)
			stride(sum, base, f, l, sp, 1.0 - act, dt)
			if st == "dribble":
				var k: Dictionary = H.ALL[b.move]; var r: Array = H.smooth(k.body, t); var m: float = (-b.hand if b.swapped else b.hand)
				side = -r[1] * m; tw = -r[2] * m; low = r[3] * lerpf(1.0, 0.78, act) + 0.05; bow = r[4] * lerpf(1.0, 0.85, act) + 0.04; wide_to = clampf(r[3] / 0.25, 0.0, 1.0) * (0.0 if k.has("turn") or k.get("split", false) else 1.0)
			elif own and b.triple: low = 0.10; bow = 0.17; tw = -0.16 * b.hand
			elif own and not b.picked_up:
				low = lerpf(0.05, 0.11, world.pressure(b)) * (1.0 - clampf(sp / 7.0, 0, 0.7)); bow = 0.08 + 0.05 * sp / 6.0; tw = -0.14 * b.hand; dribbled(t)
				low += pulse * 0.030; bow += pulse * 0.045; side += pulse * 0.035 * -b.hand; tw += (pulse - 0.5) * -0.10 * b.hand
				if b.crossing > 0:
					var c := clampf(b.crossing / 20.0, 0, 1); var over := sin(c * PI); low += 0.07 * over; bow += 0.07 * over; side += lerpf(-0.10, 0.15, smoothstep(0.1, 0.9, c)) * b.hand * -1.0 * over; tw = lerpf(-0.14, 0.14, smoothstep(0.15, 0.85, c)) * b.hand + 0.16 * sin(c * TAU) * b.hand
			elif own: low = 0.05; bow = 0.05
			elif st == "reach": low = 0.12 * sin(clampf(t / 26.0, 0, 1) * PI); bow = 0.32 * sin(clampf(t / 20.0, 0, 1) * PI)
			if b.planted > 0 and st in ["move", "dribble"]: var u: float = sin(clampf(b.planted / 12.0, 0, 1) * PI); low += lerpf(0.15, 0.06, near.w) * u; bow += lerpf(0.05, -0.08, near.w) * u; wide_to = maxf(wide_to, u)
			if st == "land": low = 0.16 * sin(clampf(t / float(maxi(1, b.stagger)), 0, 1) * PI)
	for k in map.size():
		var q: Quaternion = sum[k]; G[map[k]] = q.normalized() if q.length_squared() > 0.0001 else Quaternion.IDENTITY
	calm = lerpf(calm, calm_to, damp(12.0, dt)); drop = lerpf(drop, low, damp(20.0, dt)); hip = Vector3(base[0].x * leg, base[0].y * leg + person.joints[ix.toeL].y - ground, base[0].z * leg - 0.06)
	# leaning into starts, stops and turns
	var acc := (v - last_v) / maxf(dt, 0.001); last_v = v; var want := Vector2(acc.x * cf - acc.y * sf, acc.x * sf + acc.y * cf) * 0.0300; want = want.limit_length(0.36); if near.w > 0.05 and near.at.z > 0.0: want.y = minf(want.y, lerpf(0.36, 0.05, near.w))
	lean = lean.lerp(want if b.air <= 0.0 else Vector2.ZERO, damp(8.0, dt))
	var ask: Vector2 = b.gest.last.limit_length(1.0) if own and b.gest.on and not b.gest.used and st in ["move", "dribble"] else Vector2.ZERO
	tell = tell.lerp(Vector2(ask.x * cf - ask.y * sf, ask.x * sf + ask.y * cf) * 0.15, damp(30.0 if ask != Vector2.ZERO else 12.0, dt)); drop += 0.0 if ask == Vector2.ZERO else 0.004
	walk_tree()
	# where the feet are before the trunk is moved about
	var foot := [P[ix.footL], P[ix.footR]]; var touch := [base[1], base[2]]; var split: float = 1.0 if st == "dribble" and H.ALL[b.move].get("split", false) else 0.0
	if split > 0.0:
		var u := smoothstep(2.0, 8.0, t) * (1.0 - smoothstep(16.0, 23.0, t)); foot[0].z += 0.24 * u * (1.0 if b.hand > 0 else -1.0); foot[1].z -= 0.24 * u * (1.0 if b.hand > 0 else -1.0)
	if calm_to > 0.0:
		ball_side = lerpf(ball_side, float(b.hand) if own and not b.picked_up and not b.triple else 0.0, damp(9.0, dt)); var settle := 0.0
		for s in 2:
			var sg := 1.0 if s == 0 else -1.0; var side_: String = "LR"[s]; foot[s] += Vector3(BACK_FOOT.x * sg, 0.0, BACK_FOOT.z) * maxf(0.0, -ball_side * sg) * calm_to
			foot[s].y = lerpf(foot[s].y, person.joints[ix["foot" + side_]].y - ground, calm_to)      # long or short legs, his soles are on the floor
			var d: Vector3 = P[ix["thigh" + side_]] - foot[s]; settle = maxf(settle, d.y - sqrt(maxf(0.0, pow((rest[side_].lt + rest[side_].ls) * SOFT, 2.0) - d.x * d.x - d.z * d.z)))
		hip.y -= settle * calm_to
	if st == "dribble" or (own and sp < 1.0 and not b.picked_up and st == "move"): foot[0].x += 0.05; foot[1].x -= 0.05
	wide = lerpf(wide, wide_to, damp(14.0, dt)); foot[0].x += 0.11 * wide; foot[1].x -= 0.11 * wide
	if st == "dribble" and H.ALL[b.move].get("held", false):
		# the free foot stabs out to the side of the stick and comes back
		var w := signf(b.jab_way) if absf(b.jab_way) > 0.3 else -float(b.hand); var s := 1 if w > 0.0 else 0; var u := smoothstep(1.0, 8.0, t) * (1.0 - smoothstep(14.0, 23.0, t)); foot[s] += Vector3(-w * 0.20, 0.07 * sin(u * PI), 0.34) * u
		if u > 0.02 and u < 0.98: touch[s] = 0.0
	if st == "shot" and shown_air > 0.0 and b.shot.has("at"): in_the_air(foot, touch, t)
	if st == "fall": var u := clampf(drop / (0.62 * leg), 0, 1); foot[0] += Vector3(0.10, 0.02, 0.62) * u; foot[1] += Vector3(-0.10, 0.10, 0.48) * u; hip.z -= 0.22 * u
	var give := meet(dt, sp, own); side += give.x; bow += give.y; tw += give.z
	var tilt := Quaternion(Vector3(0, 0, 1), -side - lean.x - tell.x) * Quaternion(Vector3(1, 0, 0), lean.y + tell.y)
	var body_turn := Quaternion(UP, tw * 0.35) * tilt
	hip += Vector3(side * 0.30 + lean.x * 0.55 + tell.x * 0.30, -drop, lean.y * 0.4 + tell.y * 0.25)
	G[ix.hips] = body_turn.slerp(Quaternion.IDENTITY, 0.35) * Quaternion(Vector3(1, 0, 0), bow * 0.35) * G[ix.hips]
	var chest := Quaternion(UP, tw) * tilt * Quaternion(Vector3(1, 0, 0), bow); G[ix.spine] = body_turn.slerp(chest, 0.5) * G[ix.spine]; G[ix.chest] = chest * G[ix.chest]
	for s: String in ["L", "R"]:
		for k: String in ["clav", "arm", "fore", "hand"]: G[ix[k + s]] = chest * G[ix[k + s]]
	G[ix.neck] = chest.slerp(Quaternion.IDENTITY, 0.6) * G[ix.neck]
	look_at_(st, dt)
	if ease < 1.0:
		var e := ease * ease * (3.0 - 2.0 * ease)
		for k in n: G[k] = from[k].slerp(G[k], e)
		hip = from_hip.lerp(hip, e)
	walk_tree()
	see_others(); trunk_clear(dt)
	for s in 2: leg_to(s, foot[s], touch[s], dt, st)
	arms(st, t, own, dt)
	finish()

# Adds the calm pose of the engine's own animation to a sum, the way Clips.add does it for a captured clip.
func stand(sum: Array[Quaternion], base: Array, kind: String, w: float, dt: float) -> void:
	if w <= 0.001: return
	idle.play(kind, dt); calm_to = w
	for k in map.size():
		var g: Quaternion = idle.turned[Clips.bones[k]]; var a := sum[k]; sum[k] = a + g * (-w if a.dot(g) < 0.0 else w)
	base[0] += Vector3(idle.hip.x, idle.hip.y - person.joints[ix.toeL].y, idle.hip.z + 0.06) / leg * w; base[1] += w; base[2] += w

# Walking, running, sliding: which clips, how much of each, and one shared step.
func stride(sum: Array[Quaternion], base: Array, f: float, l: float, sp: float, w: float, dt: float):
	var still := 1.0 - smoothstep(0.25, 1.1, sp); var foe: bool = world.ball.team != b.team; var own: bool = b.has()
	var alive: float = 0.0 if b.stance or not own or b.picked_up or b.state != "move" else lerpf(WORKING.x, WORKING.y, world.pressure(b))
	if alive > 0.0: Clips.add(sum, base, "handle", 12.0 - 11.0 * cos(clock * 1.9), w * still * alive, b.hand < 0); still *= 1.0 - alive
	stand(sum, base, "guard" if b.stance else "alert" if (own and not b.picked_up) or (foe and world.phase in ["live", "check"]) else "stand", w * still, dt)
	var go := w * smoothstep(0.25, 1.1, sp)
	if go <= 0.001: return
	var a := atan2(l, f); var fw := maxf(0.0, cos(a)); var bk := maxf(0.0, -cos(a)); var sd := absf(sin(a)); fw *= fw; bk *= bk; sd *= sd
	if b.stance and sp > 0.6: sd = maxf(sd, 0.35); 
	var tot := fw + bk + sd; fw /= tot; bk /= tot; sd /= tot
	var ladder := [["walk" if not own else "carry", 1.2], ["jog", 3.15], ["run", 4.47], ["sprint", 5.6]]; var parts: Array = []; var k := leg / 0.93
	for i in ladder.size():
		var x: float = ladder[i][1] * k; var lo: float = ladder[i - 1][1] * k if i > 0 else -1.0; var hi: float = ladder[i + 1][1] * k if i < 3 else 99.0; var u := 0.0
		if sp <= x: u = clampf((sp - lo) / (x - lo), 0, 1) if i > 0 else 1.0
		else: u = clampf((hi - sp) / (hi - x), 0, 1) if i < 3 else 1.0
		if u > 0: parts.append([ladder[i][0], u * fw, false])
	if bk > 0: parts.append(["back", bk, false])
	if sd > 0:
		var fast := smoothstep(1.4, 2.9, sp) if not b.stance else 1.0; parts.append(["slide", sd * fast, l > 0]); parts.append(["strafe", sd * (1.0 - fast), l < 0])
	var rate := 0.0; var all := 0.0
	for q in parts: var c: Dictionary = Clips.all[q[0]]; rate += q[1] / maxf(0.2, c.speed * k * c.len); all += q[1]
	cyc = fposmod(cyc + dt * sp * rate / maxf(all, 0.001) * w, 1.0)
	for q in parts: Clips.add(sum, base, q[0], cyc, go * q[1] / all, q[2])

# ---- Man against man
# near: the nearest opponent as this one sees him; jar: how far a knock has put
# the trunk out, which swings back like a spring with some weight on it.
var wide := 0.0
var near := {on = false, at = Vector3.ZERO, gap = 9.0, w = 0.0, man = null}
var jar := Vector2.ZERO
var jar_v := Vector2.ZERO
func knock(push: Vector2, how: float) -> void:
	var r := local(Vector3(push.x + shown.x, 0, push.y + shown.y)); jar_v += Vector2(r.x, r.z).limit_length(1.0) * how
func meet(dt: float, _sp: float, own: bool) -> Vector3:
	var best := 9.0; var man = null
	for d in world.foes(b):
		var g: float = d.pos.distance_to(b.pos); if g < best and d.state != "fall" and absf(d.air - b.air) < 0.7: best = g; man = d
	var w := 1.0 - smoothstep(0.80, 1.12, best) if man and b.state in ["move", "dribble", "shot", "jump", "land"] else 0.0
	if man:
		near.at = local(Vector3(man.pos.x, 0, man.pos.y)); near.gap = best; near.man = man; var u: Vector2 = (man.pos - b.pos).normalized(); var closing: float = (b.vel - man.vel).dot(u)
		if best < 0.86 and not near.on and closing > 0.8:
			near.on = true; var share := lerpf(1.25, 0.7, b.r("strength")) * (0.65 if own else 1.0) * (0.75 if b.stance else 1.0); knock(-u, clampf(closing, 0.0, 6.0) * 0.62 * share)
		elif best > 1.0: near.on = false
	near.w = lerpf(near.w, w, damp(12.0, dt))
	jar_v += (-jar * 120.0 - jar_v * 13.0) * dt; jar += jar_v * dt; jar = jar.limit_length(0.40)
	# leaning on each other: the one with the ball gets a shoulder in, the other sits down against it
	var to := Vector3(near.at.x, 0, near.at.z).normalized(); var press: float = near.w * (0.05 if own else -0.34 if b.stance else -0.20)
	var turn := 0.0
	if own and b.state != "shot": turn = lerpf(0.55, 0.15, clampf(absf(to.x), 0, 1)) * b.hand * near.w * clampf(to.z + 0.3, 0.0, 1.0)      # shoulder first, the ball behind it
	return Vector3(jar.x + to.x * press + away.x, jar.y + to.z * press + away.y, turn)
# ---- Solid bodies
# Everybody is made of capsules. Arms, hands, shins and heads are put outside
# those of whoever is near, after the pose is made and before it is shown.
const SOLID := [["hips", "chest", 0.118], ["chest", "neck", 0.108], ["neck", "head", 0.078], ["head", "top", 0.090], ["armL", "foreL", 0.045], ["armR", "foreR", 0.045], ["foreL", "handL", 0.038], ["foreR", "handR", 0.038], ["thighL", "shinL", 0.066], ["thighR", "shinR", 0.066], ["shinL", "footL", 0.050], ["shinR", "footR", 0.050]]
var others: Array = []                    # theirs, as this one sees them: [from, to, how thick]
var bodies: Array = []                    # everybody on the court, set by whoever made them
var away := Vector2.ZERO                  # how the trunk keeps clear: to the side, ahead
func at_(n: String) -> Vector3: return P[ix[n]] if n != "top" else P[ix.head] + G[ix.head] * Vector3(0, 0.10, 0.02)
func solid() -> Array:
	var out := []; var up := Vector3(0, shown_air, 0)
	for k: Array in SOLID: out.append([globe(at_(k[0])) + up, globe(at_(k[1])) + up, k[2]])
	return out
func see_others() -> void:
	others.clear(); mids.clear(); var up := Vector3(0, shown_air, 0)
	var by := []
	for o in bodies:
		if o != self and o.visible and o.b != null and o.shown.distance_to(shown) < 1.45: by.append([o.shown.distance_to(shown), o])
	if by.size() > 3: by.sort_custom(func(x, y): return x[0] < y[0]); by.resize(3)
	for q in by:
		var o = q[1]
		mids.append(local(o.globe(Vector3.ZERO)))
		for k: Array in o.solid(): var p0 := local(k[0]) - up; var p1 := local(k[1]) - up; others.append([p0, p1, k[2], k[2] + p0.distance_to(p1) * 0.5])
# Only those parts of them that this limb can reach at all: from p, as far as r.
var pool: Array = []
func reach_of(p: Vector3, r: float, from: int, to: int) -> bool:
	pool.clear()
	for m in mids.size():
		for k in range(m * 12 + from, m * 12 + to):
			var o: Array = others[k]; if ((o[0] + o[1]) * 0.5).distance_to(p) < r + o[3]: pool.append(o)
	return not pool.is_empty()
# How far a limb from a to b has to move to be out of them, and which way.
func out_of(a: Vector3, c: Vector3, r: float) -> Vector3:
	var sum := Vector3.ZERO
	for o: Array in pool:
		var pts := Geometry3D.get_closest_points_between_segments(a, c, o[0], o[1]); var d := pts[0] - pts[1]; var n := d.length(); var need: float = r + o[2] - n
		if need > 0.0: sum += (d / n if n > 0.0005 else Vector3(0, 0, -1)) * need
	return sum.limit_length(0.30)
func cut(a: Vector3, e: Vector3, c: Vector3) -> float: return out_of(a, e, 0.045).length() + out_of(e, c, 0.038).length() + own_trunk(e, c)
# How deep his own elbow and forearm are in his own trunk.
func from_trunk(p: Vector3) -> Vector3:
	var low_ := p - Geometry3D.get_closest_point_to_segment(p, P[ix.hips], P[ix.chest]); var high_ := p - Geometry3D.get_closest_point_to_segment(p, P[ix.chest], P[ix.neck])
	return low_ if low_.length_squared() < high_.length_squared() else high_
func own_trunk(e: Vector3, c: Vector3) -> float: return maxf(0.0, 0.190 - from_trunk(e).length()) + maxf(0.0, 0.150 - from_trunk((e + c) * 0.5).length())
var swivel := [0.0, 0.0]                  # how far each elbow is turned out of the way
# The trunk leans out of the other's trunk and head; it takes a moment, and lets go slowly.
func trunk_clear(dt: float) -> void:
	var go_ := Vector2.ZERO
	for m in mids.size():
		var k := m * 12; var need := maxf(maxf(into(P[ix.chest], P[ix.neck], 0.115, k, 6), into(P[ix.armL], P[ix.armR], 0.060, k, 6)), maxf(into(P[ix.neck], P[ix.head], 0.080, k, 6), into(P[ix.head], at_("top"), 0.098, k, 8)))
		if need > 0.0: go_ -= Vector2(mids[m].x, mids[m].z).normalized() * need
	# it is made good at once, and let go of slowly
	away = (away * exp(-2.0 * dt) + go_.limit_length(0.10) * 0.55).limit_length(0.55)
var mids: Array = []
# How deep this part of him is in parts k.. of the one who starts at k.
func into(a: Vector3, c: Vector3, r: float, k: int, count: int) -> float:
	var most := 0.0
	for i in range(k, k + count):
		var o: Array = others[i]; var pts := Geometry3D.get_closest_points_between_segments(a, c, o[0], o[1]); most = maxf(most, r + o[2] - pts[0].distance_to(pts[1]))
	return most
# The arm between them: a bar against the other's chest, a hand on his hip.
func arm_bar(s: int, dt: float, high: float) -> void:
	var sg := -1.0 if s == 1 else 1.0; var u := Vector3(near.at.x, 0, near.at.z).normalized(); var across := Vector3(-u.z, 0, u.x) * sg * -1.0
	var p: Vector3 = u * maxf(0.24, near.gap - 0.30) + across * -0.10
	p.x = sg * maxf(sg * p.x, -0.08); p.z = maxf(p.z, P[ix.chest].z + 0.20)      # in front of his own chest, not through it
	hand_goal(s, Vector3(p.x, b.tall * high, p.z), (across * 0.55 + u * 0.35 + Vector3(0, 0.45, 0)).normalized(), (u + Vector3(0, -0.15, 0)).normalized(), near.w * 0.95, dt, 15.0, 0.2)
	elbow[s] = Vector3(0.75 * sg, -0.35, 0.15); elbow_w[s] = move_toward(elbow_w[s], near.w, dt * 8.0)

# He works with the ball: down with the push, up as it comes back.
var pulse := 0.0
func dribbled(_t: float): pulse = lerpf(pulse, sin(clampf((b.bounce - 0.22) / 0.62, 0, 1) * PI) if b.crossing <= 0 else 0.6, 0.25)

# What the legs do off the floor: a knee drives up for a layup, both are
# gathered for a dunk, and on the way down they reach for the floor again.
func in_the_air(foot: Array, touch: Array, t: float):
	var q: Dictionary = b.shot; var k: String = q.kind; var up := smoothstep(float(q.lift) - 2.0, float(q.lift) + 8.0, t); var lead := 0 if int(q.get("leg", b.hand)) < 0 else 1; var down := 1.0 - smoothstep(0.10, 0.45, shown_air) if b.vy < 0.0 else 0.0; up *= 1.0 - down
	if k == "dunk" and b.hang <= 0 and t > float(q.at) + 4.0: up *= 1.0 - smoothstep(float(q.at) + 4.0, float(q.at) + 14.0, t) * 0.8
	touch[0] = 0.0; touch[1] = 0.0
	if up <= 0.0: return
	var h := hip - Vector3(0, drop, 0); var goal := [Vector3.ZERO, Vector3.ZERO]
	for s in 2:
		var x := 0.10 if s == 0 else -0.10
		match k:
			"layup", "euro", "floater", "prohop", "reverse": goal[s] = h + (Vector3(x, -0.50 * leg, 0.26) if s == lead else Vector3(x * 0.8, -0.95 * leg, -0.20))
			"dunk":
				var hung := 1.0 if b.hang > 0 else 0.0
				if q.get("two", false): goal[s] = h + Vector3(x * 1.5, -0.60 * leg, -0.20 + 0.34 * hung)
				elif q.get("flashy", false): goal[s] = h + (Vector3(x * 2.4, -0.62 * leg, 0.34) if s == lead else Vector3(x * 2.2, -0.70 * leg, -0.42))
				else: goal[s] = h + (Vector3(x * 1.2, -0.48 * leg, 0.30) if s == lead else Vector3(x, -0.74 * leg, -0.38))
				if hung > 0.0: goal[s] = h + Vector3(x * 1.3, -0.80 * leg, 0.24 + 0.10 * sin(clock * 6.0 + s))
			"fade": goal[s] = h + (Vector3(x, -0.80 * leg, 0.30) if s == lead else Vector3(x, -0.93 * leg, 0.05))
			_: goal[s] = h + Vector3(x * 0.95, -0.93 * leg, -0.10 - (0.05 if s == lead else 0.0))
		foot[s] = foot[s].lerp(goal[s], up)

func look_at_(st: String, dt: float):
	var to: Vector3 = world.ball.p
	if b.has(): 
		var d = world.guard_of(b); to = Vector3(0, 3.0, 0) if st == "shot" or d == null else Vector3(d.pos.x, d.tall * 0.85, d.pos.y).lerp(Vector3(0, 2.6, 0), 0.45)
	if gaze != null: to = gaze
	var r := local(to) - Vector3(0, b.tall * 0.9 + shown_air, 0); var yaw := clampf(atan2(r.x, maxf(r.z, 0.01) if r.z > -0.5 else r.z), -1.15, 1.15); var pitch := clampf(-atan2(r.y, Vector2(r.x, r.z).length()), -0.7, 0.5); glance = glance.lerp(Vector2(yaw, pitch), damp(9.0, dt))
	var q := Quaternion(UP, glance.x) * Quaternion(Vector3(1, 0, 0), glance.y); G[ix.head] = G[ix.head].slerp(q, 0.75); G[ix.neck] = G[ix.neck].slerp(Quaternion.IDENTITY.slerp(q, 0.45) * G[ix.neck], 0.7)

# ---- Legs
var leg_out := [Vector3.ZERO, Vector3.ZERO]
var knee_out := [Vector3.ZERO, Vector3.ZERO]
func leg_to(s: int, at: Vector3, touch: float, dt: float, st: String):
	var side := "L" if s == 0 else "R"; var f: Dictionary = feet[s]; var r: Dictionary = rest[side]; var sole := at; var here := globe(at)
	# a shoe that is down stays where it is
	if touch > 0.6 and shown_air <= 0.01 and st != "fall":
		if not f.on:
			f.on = true; f.at = here
			if world.ball != null and b.vel.length() > 1.6 : steps.append([f.at, b.vel.length()])
		var gap: Vector3 = f.at - here; gap.y = 0.0; var most := 0.16
		if gap.length() > most: gap = gap.normalized() * most; f.at = here + gap
		f.off = gap
	else: f.on = false; f.off = f.off * exp(-14.0 * dt)
	sole = at + f.off.rotated(UP, -shown_face)
	var h := P[ix["thigh" + side]]; var d := sole - h; var far: float = r.lt + r.ls - 0.004; var n1 := d.length()
	if n1 > far: d = d / n1 * far; n1 = far
	var knee_way: Vector3 = (G[ix["thigh" + side]] * r.th).normalized(); var fwd: Vector3 = (P[ix["shin" + side]] - h) - d * ((P[ix["shin" + side]] - h).dot(d) / maxf(d.length_squared(), 0.0001)); fwd = fwd.normalized() * 0.5 + (G[ix.hips] * Vector3(0.10 if s == 0 else -0.10, 0, 1)) * 0.8
	bend(side, "thigh", "shin", h, d, r.lt, r.ls, fwd, r.th, r.sh, Vector3(0, 0, 1))
	if not others.is_empty() and reach_of(h + d * 0.7, 0.34, 8, 12):
		for _k in 2:
			var push := out_of(P[ix["shin" + side]], h + d, 0.050); push.y = 0.0
			if push.length() < 0.004: break
			d += push * (0.6 if f.on else 1.0); d = d.limit_length(far); bend(side, "thigh", "shin", h, d, r.lt, r.ls, fwd + push * 6.0, r.th, r.sh, Vector3(0, 0, 1))
			if f.on: f.at = globe(h + d) - Vector3(0, globe(h + d).y - f.at.y, 0)
	# his own legs make room for the ball as it comes past
	var room := Vector3.ZERO; var kn := Vector3.ZERO; var mine: bool = b.has() and st != "shot"
	if mine:
		var ball_ := shown_ball_here() - Vector3(0, shown_air, 0); var knee: Vector3 = P[ix["shin" + side]]
		var a1 := Geometry3D.get_closest_point_to_segment(ball_, knee, h + d) - ball_; var a2 := Geometry3D.get_closest_point_to_segment(ball_, h, knee) - ball_
		var n_ := C.BALL_R + 0.068 - a1.length(); if n_ > 0.0: a1.y = 0.0; room = a1.normalized() * n_
		n_ = C.BALL_R + 0.080 - a2.length(); if n_ > 0.0: a2.y = 0.0; kn = a2.normalized() * n_
	leg_out[s] = (leg_out[s] * exp(-7.0 * dt) + room * 0.85).limit_length(0.34); knee_out[s] = (knee_out[s] * exp(-7.0 * dt) + kn * 0.85).limit_length(0.30)
	if leg_out[s].length() > 0.004 or knee_out[s].length() > 0.004:
		d = (d + leg_out[s]).limit_length(far); bend(side, "thigh", "shin", h, d, r.lt, r.ls, fwd + (knee_out[s] + leg_out[s] * 0.5) * 5.0, r.th, r.sh, Vector3(0, 0, 1))
	var k: int = ix["foot" + side]; P[k] = P[ix["shin" + side]] + G[ix["shin" + side]] * off[k]; P[ix["toe" + side]] = P[k] + G[k] * off[ix["toe" + side]]
	# never into the ground
	var tip: float = P[ix["toe" + side]].y; if tip < 0.045 and st != "fall": G[k] = Quaternion((G[k] * Vector3(1, 0, 0)).normalized(), -clampf((0.045 - tip) / 0.17, 0, 0.6)) * G[k]

func bend(side: String, a: String, c: String, root: Vector3, d: Vector3, la: float, lb: float, pole: Vector3, ra: Vector3, rb: Vector3, rr: Vector3):
	var m := clampf(d.length(), absf(la - lb) + 0.01, la + lb - 0.001); var u := d.normalized(); var p := (pole - u * pole.dot(u)).normalized(); var x := (la * la - lb * lb + m * m) / (2.0 * m); var y := sqrt(maxf(0.0, la * la - x * x)); var knee := u * x + p * y; var ia: int = ix[a + side]; var ic: int = ix[c + side]
	G[ia] = between(ra, rr, knee, p if rr.z > 0.5 else knee.cross(u * m - knee)); G[ic] = between(rb, rr, u * m - knee, p if rr.z > 0.5 else knee.cross(u * m - knee)); P[ic] = root + knee

# ---- Arms and hands
# Standing still in the stance, the arms are the clip's own: how much of the reach goes, of the hand that mirrors the ball and of the other. Body to body the game has the arms again.
const HAND_ON_IT := 0.45
const HAND_OFF := 0.85
# Where the elbow has to point, when it matters (else ZERO), and what is left of a shot in the arms after it.
var elbow := [Vector3.ZERO, Vector3.ZERO]
var elbow_w := [0.0, 0.0]
var tuck := [false, false]       # in the plane of the shot: behind the ribs, then under the ball, then in front
var after := {}
var on_ball := [false, false]
func hand_goal(s: int, wrist: Vector3, d: Vector3, palm: Vector3, w: float, dt: float, rate := 22.0, grip := 0.3):
	var k := damp(rate, dt)
	if hand_w[s] < 0.03: hands[s] = P[ix["handL" if s == 0 else "handR"]] + Vector3(0, shown_air, 0)
	hands[s] = hands[s].lerp(wrist, k); hand_d[s] = hand_d[s].lerp(d, k).normalized(); hand_n[s] = hand_n[s].lerp(palm, k).normalized(); hand_w[s] = lerpf(hand_w[s], w, damp(16.0, dt)); curl[s] = lerpf(curl[s], grip, k)

func arms(st: String, t: float, own: bool, dt: float):
	var bp := local(world.ball.p if not own else shown_ball); var lead := 1 if b.hand > 0 else 0; var off_ := 1 - lead; var sx := -1.0 if lead == 1 else 1.0; var set_ := [false, false]; var y0 := shown_air
	var shot: Dictionary = b.shot if st == "shot" else {}; var gone: bool = shot.has("gone") or (shot.get("kind", "") == "dunk" and t > float(shot.get("at", 0)))
	elbow_w[0] = move_toward(elbow_w[0], 0.0, dt * 6.0); elbow_w[1] = move_toward(elbow_w[1], 0.0, dt * 6.0); on_ball = [false, false]; tuck = [false, false]
	var jumper: bool = st == "shot" and shot.has("at") and not shot.kind in Baller.FINISH and shot.kind != "dunk"
	if jumper and shot.get("fake", false): t = b.fake_t()
	if jumper and gone and after.is_empty(): after = {t = 0.0, lead = lead}
	if not after.is_empty():
		after.t += dt * 60.0
		if own or not st in ["shot", "land", "move"] or after.t > 48.0: after = {}
	var gripped: bool = b.triple or (st == "dribble" and H.ALL[b.move].get("held", false))
	if own and st in ["move", "dribble"] and not b.picked_up and world.phase != "check" and not gripped:
		var wait_at := 0.0; var carried := false
		if st == "dribble":
			# the hand waits as high as the ball will come, or takes it along
			var rows: Array = H.ALL[b.move].path; var i := 1
			while i < rows.size() - 1 and t > rows[i][0]: i += 1
			var a: float = rows[i - 1][2]; var c: float = rows[i][2]; wait_at = maxf(a, c) * b.tall / 1.95 - (0.07 if a > c else 0.0); carried = minf(a, c) > 0.3
		for s in 2:
			var mine := bp.x * (-1.0 if s == 1 else 1.0) > -0.04
			if st == "move" and b.crossing <= 0: mine = s == lead
			elif st == "move": mine = s == (lead if b.crossing < 7 else off_)
			if mine:
				var meet_: Vector3 = bp; var top: float = maxf(bp.y, wait_at if st == "dribble" else (b.tall * 0.40)); meet_.y = top; var out := Vector3(0.12 * (-1.0 if s == 1 else 1.0), -0.10, 1.0)
				var palm := Vector3(-0.22 * (-1.0 if s == 1 else 1.0), -1, 0.12)
				if bp.z < -0.05: out = Vector3(0.25 * (-1.0 if s == 1 else 1.0), -0.75, -0.55); palm = Vector3(-0.75 * (-1.0 if s == 1 else 1.0), -0.35, 0.35)
				if carried: out = Vector3(0.05 * (-1.0 if s == 1 else 1.0), -0.40, 1.0); palm = Vector3(-0.80 * (-1.0 if s == 1 else 1.0), -0.70, 0.10)
				reach_ball(s, meet_, out, palm, 1.0, dt, 60.0 if carried else 34.0 if bp.y > top - 0.12 else 15.0); set_[s] = true
			elif st == "dribble" or b.crossing > 0:
				var sg := -1.0 if s == 1 else 1.0; hand_goal(s, Vector3(0.52 * sg, b.tall * 0.46 - drop * 0.8, 0.34), Vector3(0.05 * sg, -0.35, 1), Vector3(-0.95 * sg, -0.25, 0.1), 0.9, dt, 13.0, 0.15); set_[s] = true
		if not set_[off_] and near.w > 0.15 and near.at.z > -0.35: arm_bar(off_, dt, 0.63); set_[off_] = true
		if not set_[off_]:
			var tight: float = world.pressure(b); var sg := -sx; hand_goal(off_, Vector3(0.36 * sg, b.tall * lerpf(0.52, 0.60, tight), lerpf(0.10, 0.34, tight)), Vector3(0.25 * sg, 0.45, 0.8), Vector3(-0.1 * sg, -0.35, 0.9), 0.75 * tight * (1.0 - clampf(b.vel.length() / 6.0, 0, 0.8)), dt, 10.0); set_[off_] = true
	elif own and jumper and not gone:
		var f: Dictionary = Form.at(shot, t); var h: Array = f.shoot; var g: Array = f.guide; var e: Array = f.elbow; var sg := sx      # x: to the other side is -sx
		reach_ball(lead, bp, Vector3(h[0] * -sg, h[1], h[2]), Vector3(h[3] * -sg, h[4], h[5]), 1.0, dt, 60.0); set_[lead] = true; elbow[lead] = Vector3(e[0] * sg, 0, 0); tuck[lead] = true; elbow_w[lead] = move_toward(elbow_w[lead], 1.0, dt * 14.0)
		elbow[off_] = Vector3(-0.75 * sg, -0.60, 0.25); elbow_w[off_] = move_toward(elbow_w[off_], 1.0, dt * 14.0); set_[off_] = true
		if f.go < 0.25: reach_ball(off_, bp, Vector3(g[0] * -sg, g[1], g[2]), Vector3(g[3] * -sg, g[4], g[5]), 1.0, dt, 60.0)
		else: hand_goal(off_, Vector3(-0.17 * sg, b.tall * 1.02 + y0, 0.24), Vector3(0, 1, 0.12), Vector3(sg, 0, 0.1), 1.0, dt, 16.0, 0.15)      # the other hand stays where it was, open
	elif not after.is_empty():
		# the arm stays up and the wrist is through until he is down again
		var u: float = after.t; var sg := -1.0 if after.lead == 1 else 1.0; var s: int = after.lead; var h: Array = Form.HOLD; var w: float = 1.0 - smoothstep(30.0, 47.0, u); var down := smoothstep(24.0, 46.0, u)
		hand_goal(s, Vector3(0.10 * sg, lerpf(b.reach - 0.165, b.tall * 0.72, down) + y0, lerpf(0.42, 0.34, down)), Vector3(0, h[1], h[2]), Vector3(0, h[4], h[5]), w, dt, 26.0, 0.22); set_[s] = true; elbow[s] = Vector3(0.10 * sg, 0, 0); tuck[s] = true; elbow_w[s] = w
		var o := 1 - s; hand_goal(o, Vector3(-0.19 * sg, lerpf(b.tall * 1.00, b.tall * 0.66, down) + y0, 0.26), Vector3(0, 1, 0.2), Vector3(sg, 0, 0.1), w * 0.95, dt, 14.0, 0.15); set_[o] = true
	elif own and st == "shot" and not gone or (own and (b.picked_up or gripped or world.phase == "check" or st == "pass")):
		var k: String = shot.get("kind", ""); var u := 0.0
		if st == "shot" and shot.has("at") and not shot.get("fake", false): u = clampf((t - float(shot.gather)) / maxf(1.0, float(shot.at) - float(shot.gather)), 0, 1)
		var lay := k in Baller.FINISH; var dunk := k == "dunk"
		var d := Vector3(0.05 * sx, lerpf(0.35, 0.80, u), lerpf(0.85, -0.30, u)); var palm := Vector3(-0.35 * sx * (1.0 - u), lerpf(0.25, 0.75, u), lerpf(0.35, 0.65, u))
		if lay: d = Vector3(0, 0.55, 0.85); palm = Vector3(-0.2 * sx * (1.0 - u), lerpf(0.4, 0.9, u), lerpf(0.3, -0.35, u))
		if dunk: d = Vector3(0, 0.9, 0.35 * u + 0.1); palm = Vector3(0, lerpf(0.2, -0.45, u), 0.8)
		reach_ball(lead, bp, d, palm, 1.0, dt, 60.0); set_[lead] = true
		if not lay or u < 0.45:
			if not dunk or shot.get("two", false) or u < 0.3:
				reach_ball(off_, bp, Vector3(-0.1 * -sx, lerpf(0.4, 0.9, u), 0.5), Vector3(sx * 0.95, 0.10, 0.18), 1.0 if u < 0.92 or dunk else 0.4, dt, 45.0); set_[off_] = true
			else: hand_goal(off_, Vector3(-sx * 0.62, b.tall * 0.53 + y0, 0.02), Vector3(-sx * 0.8, -0.45, 0.3), Vector3(0, -1, 0.2), 0.9, dt, 17.0); set_[off_] = true
	elif st == "shot" and gone and shot.get("kind", "") != "dunk":
		# the hand stays up there and waves the ball goodbye
		var since: float = t - float(shot.get("at", 0)); var lay: bool = shot.kind in Baller.FINISH
		if lay and b.air > 0.02:
			# fingers follow the ball up, then the arm comes down with him
			var u := smoothstep(5.0, 17.0, since); hand_goal(lead, Vector3(lerpf(0.17, 0.34, u) * sx, lerpf(b.reach - 0.24, b.tall * 0.74, u) + y0, lerpf(0.36, 0.40, u)), Vector3(0, lerpf(0.9, 0.35, u), lerpf(0.45, 0.9, u)), Vector3(0.1 * -sx, lerpf(0.45, -0.7, u), lerpf(-0.8, 0.4, u)), 0.85 * (1.0 - 0.7 * smoothstep(16.0, 26.0, since)), dt, 20.0, 0.2); set_[lead] = true
			hand_goal(off_, Vector3(-sx * 0.46, b.tall * 0.60 + y0, 0.24), Vector3(-sx * 0.4, 0.1, 0.9), Vector3(0, -1, 0.2), 0.55, dt, 9.0); set_[off_] = true
		elif not lay and since < 22 and b.air > 0.02: hand_goal(lead, Vector3(0.13 * sx, b.reach + y0 - 0.23, 0.30), Vector3(0, 0.15, 1), Vector3(0, -1, 0.1), 0.9, dt, 24.0, 0.15); set_[lead] = true
	elif st == "shot" and shot.get("kind", "") == "dunk":
		if t < float(shot.at): 
			for s in 2: hand_goal(s, Vector3(0.16 * (-1.0 if s == 1 else 1.0), b.reach + y0 - 0.3, 0.28), Vector3(0, 1, 0.1), Vector3(0, 0.1, 1), smoothstep(float(shot.lift) - 6, float(shot.lift) + 10, t), dt, 14.0); set_[s] = true
		elif b.hang > 0 or t < float(shot.at) + 6:
			var rim := local(Vector3(0, C.RIM.y, 0)); var edge := rim - Vector3(rim.x, 0, rim.z).normalized() * C.RIM_R
			for s in 2:
				if s == lead or shot.get("two", false): hand_goal(s, edge + Vector3(0.10 * (-1.0 if s == 1 else 1.0), 0.03, -0.09), Vector3(0, 0.1, 1), Vector3(0, -1, 0), 1.0, dt, 40.0, 0.9); set_[s] = true
	elif st == "jump" or b.hands_up:
		var high: float = b.reach + y0 - 0.28; var to_ball := clampf(bp.x, -0.45, 0.45)
		for s in 2: var sg := -1.0 if s == 1 else 1.0; hand_goal(s, Vector3(0.20 * sg + to_ball * 0.6, high if st == "jump" else high - 0.12, 0.26), Vector3(0.05 * sg, 1, 0.12), Vector3(0, 0.1, 1), 1.0, dt, 18.0, 0.12); set_[s] = true
	elif st == "reach":
		var s := 0 if bp.x > 0 else 1; var u := sin(clampf(t / 20.0, 0, 1) * PI); var p := bp.limit_length(1.35); hand_goal(s, Vector3(p.x, clampf(p.y + 0.05, 0.55, 1.4), maxf(p.z - 0.12, 0.2)), Vector3(0, 0.1, 1), Vector3(0.4 * (1.0 if s == 1 else -1.0), -0.6, 0.4), u, dt, 26.0); set_[s] = true
	elif st == "fall":
		var u := clampf(drop / (0.62 * leg), 0, 1); for s in 2: var sg := -1.0 if s == 1 else 1.0; hand_goal(s, Vector3(0.40 * sg, 0.09, -0.62), Vector3(0.5 * sg, -0.2, -0.6), Vector3(0, -1, 0), u, dt, 14.0, 0.0); set_[s] = true
	elif st == "stumble":
		for s in 2: var sg := -1.0 if s == 1 else 1.0; hand_goal(s, Vector3(0.62 * sg, b.tall * (0.62 + 0.09 * sin(t * 0.5 + s * 2.0)), 0.18), Vector3(0.8 * sg, 0.3, 0.3), Vector3(0, -1, 0), 0.85, dt, 12.0, 0.1); set_[s] = true
	elif st == "win": hand_goal(1, Vector3(-0.26, b.tall * (0.98 + 0.05 * sin(clock * 7.0)), 0.20), Vector3(0, 1, 0), Vector3(0.6, 0, 0.6), 1.0, dt, 9.0, 0.95); set_[1] = true
	elif st == "sad": 
		for s in 2: var sg := -1.0 if s == 1 else 1.0; hand_goal(s, Vector3(0.21 * sg, b.tall * 0.52, 0.02), Vector3(-0.5 * sg, -0.8, 0.1), Vector3(-0.7 * sg, 0, -0.5), 0.9, dt, 7.0, 0.3); set_[s] = true
	elif b.stance:
		var low_ := clampf(b.vel.length() / 3.0, 0, 1)
		# one hand mirrors the ball, the other is out in the lane, or on the hip of a man who leans in
		var hb := local(shown_ball); var on_it := 0 if hb.x > 0.0 else 1; var close_: bool = b == world.guard_of(world.holder()) and hb.length() < 3.0 if world.holder() else false
		for s in 2:
			var sg := -1.0 if s == 1 else 1.0; var q := Vector3(0.58 * sg, b.tall * 0.50 + 0.03 * sin(clock * 3.0 + s), 0.34); var fd := Vector3(0.45 * sg, 0.25, 0.85); var pd := Vector3(-0.35 * sg, 0.25, 0.85)
			if close_ and s == on_it: q = Vector3(clampf(hb.x * 0.8, -0.62, 0.62), clampf(hb.y + 0.02, b.tall * 0.34, b.tall * 0.60), 0.46); fd = Vector3(0.15 * sg, 0.10, 1.0); pd = Vector3(-0.15 * sg, 0.75, 0.55)
			elif close_: q = Vector3(0.62 * sg, b.tall * 0.60, 0.22); fd = Vector3(0.75 * sg, 0.45, 0.4); pd = Vector3(0.0, 0.1, 1.0)
			if near.w > 0.3 and s != on_it: arm_bar(s, dt, 0.52)
			else: hand_goal(s, q, fd, pd, 0.85 * (1.0 - calm * (1.0 - near.w) * (HAND_ON_IT if close_ and s == on_it else HAND_OFF)), dt, 10.0, 0.1)
			set_[s] = true
	elif world.ball.mode == "pass" and world.ball.to == b.seat and not world.ball.oop:
		for s in 2: var sg := -1.0 if s == 1 else 1.0; hand_goal(s, Vector3(0.13 * sg, b.tall * 0.66, 0.42), Vector3(0.1 * sg, 0.6, 0.7), Vector3(-0.5 * sg, 0, 0.8), 1.0, dt, 16.0, 0.1); set_[s] = true
	for s in 2:
		if not set_[s]: hand_w[s] = lerpf(hand_w[s], 0.0, damp(10.0, dt)); curl[s] = lerpf(curl[s], 0.4, damp(8.0, dt))
		arm_to(s)

var shown_ball := Vector3.ZERO
var now_dt := 0.016
# Puts the palm on the ball: d is where the fingers point, palm the way it faces.
func reach_ball(s: int, ball: Vector3, d: Vector3, palm: Vector3, w: float, dt: float, rate: float):
	var pn := palm.normalized(); var dn := (d - pn * d.dot(pn)).normalized(); hand_goal(s, ball - pn * (C.BALL_R + 0.022) - dn * 0.085, dn, pn, w, dt, rate, 0.28)
	on_ball[s] = ball.distance_to(shown_ball_here()) < 0.02
func shown_ball_here() -> Vector3: return local(shown_ball)
# Before a jump shot the seams go across.
func square() -> Variant: return Quaternion(UP, shown_face) if b.state == "shot" and not b.shot.is_empty() and not b.shot.kind in Baller.FINISH and b.shot.kind != "dunk" else null
# The hands that have the ball now, and how they are turned in the world.
func holding() -> Array:
	var out := []
	for s in 2:
		if not on_ball[s] or hand_w[s] < 0.5: continue
		var side := "L" if s == 0 else "R"; var h: int = ix["hand" + side]; var palm: Vector3 = P[h] + Vector3(0, shown_air, 0) + (hand_d[s] as Vector3) * 0.085 + (hand_n[s] as Vector3) * (C.BALL_R + 0.022)
		if palm.distance_to(shown_ball_here()) < 0.075: out.append([s, (Quaternion(UP, shown_face) * G[h]).normalized()])
	return out

func arm_to(s: int):
	var side := "L" if s == 0 else "R"; var sg := 1.0 if s == 0 else -1.0; var r: Dictionary = rest[side]; var ia: int = ix["arm" + side]; var iff: int = ix["fore" + side]; var ih: int = ix["hand" + side]; var w: float = hand_w[s]
	walk_arm(side)
	var target: Vector3 = P[ih].lerp(hands[s] - Vector3(0, shown_air, 0), w); var root := P[ia]
	if target.y + shown_air > 2.3:          # neither the wrist nor the fingers go through what hangs up there
		var up := Vector3(0, shown_air, 0); var free_ring: bool = b.state == "shot" and b.shot.get("kind", "") == "dunk" and b.t > int(b.shot.get("at", 0)) - 8
		var far_: float = (r.la + r.lf) * 0.98; var fingers := globe(hand_d[s].normalized() * 0.15 * w) - globe(Vector3.ZERO); var from := globe(root) + up; var wrist := globe(target) + up
		for k in 6:                               # out of the iron, and still where the arm gets to
			var was := wrist; wrist = from + (wrist - from).limit_length(far_)
			var tip := wrist + fingers; wrist += C.clear_of(tip, 0.058, b.pos, not free_ring) - tip; wrist = C.clear_of(wrist, 0.06, b.pos, not free_ring)
			if wrist.distance_squared_to(was) < 0.0001: break
		target = local(wrist - up)
	# the shoulder follows a long reach
	var d := target - root; var far: float = r.la + r.lf
	if w > 0.02 and d.length() > far * 0.86:
		var c: int = ix["clav" + side]; var u := (root - P[c]).normalized(); var want := (target - P[c]).normalized(); G[c] = Quaternion.IDENTITY.slerp(Quaternion(u, want), clampf((d.length() / far - 0.86) * 1.6, 0, 0.42) * w) * G[c]; walk_arm(side); root = P[ia]; d = target - root
	var up_ := clampf(d.normalized().y, -1, 1)
	var pole := (P[iff] - root).normalized() * (1.0 - w) + (G[ix.chest] * Vector3(0.55 * sg, -0.55, -0.55 + maxf(0.0, up_) * 1.3)) * w
	if elbow_w[s] > 0.0: pole = pole.lerp(G[ix.chest] * (elbow[s] as Vector3) if not tuck[s] else Vector3(1, 0, 0).cross(d.normalized()) + Vector3(elbow[s].x, 0, 0), elbow_w[s])
	bend(side, "arm", "fore", root, d, r.la, r.lf, pole, r.up, r.fo, r.bend)
	# no palm in the ball, whoever's it is
	if w > 0.02 and target.y + shown_air < 2.3:
		var ball_ := shown_ball_here() - Vector3(0, shown_air, 0); var palm_: Vector3 = root + d + (hand_d[s] as Vector3) * 0.085; var gap := palm_ - ball_; var need := C.BALL_R + 0.020 - gap.length()
		if need > 0.0 and gap.length() > 0.001: d = (d + gap.normalized() * need).limit_length(far * 0.995); bend(side, "arm", "fore", root, d, r.la, r.lf, pole, r.up, r.fo, r.bend)
	var crowd: bool = not others.is_empty() and reach_of(root + d * 0.55, 0.42, 0, 12)
	if not crowd: pool.clear()
	if w > 0.02 and not on_ball[s]:            # the wrist stays out of his own body
		var off_me := from_trunk(root + d); var in_ := 0.19 - off_me.length()
		if in_ > 0.0 and off_me.length() > 0.001: d = (d + off_me.normalized() * in_ * w).limit_length(far * 0.995); bend(side, "arm", "fore", root, d, r.la, r.lf, pole, r.up, r.fo, r.bend)
	if crowd or absf(swivel[s]) > 0.02 or own_trunk(P[iff], root + d) > 0.0:
		var axis := d.normalized(); var best := 0.0; var cost := cut(root, P[iff], root + d) * 40.0
		if cost > 0.1 or absf(swivel[s]) > 0.02:
			var flat := (pole - axis * pole.dot(axis)).normalized(); var x: float = clampf((r.la * r.la - r.lf * r.lf + d.length_squared()) / (2.0 * d.length()), 0.0, r.la); var y := sqrt(maxf(0.0, r.la * r.la - x * x))
			for a: float in [0.25, -0.25, 0.5, -0.5, 0.8, -0.8, 1.1, -1.1, 1.5, -1.5, 2.0, -2.0]:
				var e := root + axis * x + flat.rotated(axis, a) * y; var c := cut(root, e, root + d) * 40.0 + absf(a) * 0.25 + absf(a - swivel[s]) * 0.15
				if c < cost: cost = c; best = a
			swivel[s] = lerpf(swivel[s], best, damp(28.0, now_dt)); pole = flat.rotated(axis, swivel[s]); bend(side, "arm", "fore", root, d, r.la, r.lf, pole, r.up, r.fo, r.bend)
		for _k in 4 if crowd else 0:
			var tip: Vector3 = root + d + (hand_d[s] as Vector3) * 0.15 * w; var push := out_of(P[iff], root + d, 0.038) + out_of(root + d, tip, 0.030); var elbow_ := out_of(root, P[iff], 0.045); var own_ := from_trunk(P[iff]); elbow_ += own_.normalized() * maxf(0.0, 0.190 - own_.length())
			if push.length() < 0.004 and elbow_.length() < 0.004: break
			d = (d + push * (0.9 if not on_ball[s] else 0.25)).limit_length(far * 0.995); bend(side, "arm", "fore", root, d, r.la, r.lf, pole.normalized() + (elbow_ + push * 0.5) * 7.0, r.up, r.fo, r.bend)
	var free := G[ih]; var goal := between(r.hand, r.palm, hand_d[s], hand_n[s]); G[ih] = free.slerp(goal, w)
	G[ix["armt" + side]] = G[ia]
	# half of the wrist's turn happens along the forearm
	var ax: Vector3 = r.fo.normalized(); var rel := G[iff].inverse() * G[ih]; var along := Vector3(rel.x, rel.y, rel.z).dot(ax); var tw := Quaternion(ax.x * along, ax.y * along, ax.z * along, rel.w); tw = tw.normalized() if tw.length_squared() > 0.0001 else Quaternion.IDENTITY; G[ix["foret" + side]] = G[iff] * Quaternion.IDENTITY.slerp(tw, 0.55)
	for k: String in ["armt", "fore", "foret", "hand"]: var i: int = ix[k + side]; P[i] = P[par[i]] + G[par[i]] * off[i]
	fingers(s, r, ih, w, now_dt)

func walk_arm(side: String):
	for k: String in ["clav", "arm", "armt", "fore", "foret", "hand"]:
		var i: int = ix[k + side]
		if k == "armt": G[i] = G[ix["arm" + side]]
		elif k == "foret": G[i] = G[ix["fore" + side]]
		P[i] = P[par[i]] + G[par[i]] * off[i]

func finish():
	position = Vector3(shown.x, 0, shown.y); rotation = Vector3(0, shown_face, 0); person.skel.position = Vector3(0, shown_air - ground * 0.0, 0)
	person.skel.set_bone_pose_position(0, hip)
	for k in n: person.skel.set_bone_pose_rotation(k, (G[par[k]].inverse() * G[k]).normalized() if par[k] >= 0 else G[k])
	var sw := Vector2(b.vel.x * cos(shown_face) - b.vel.y * sin(shown_face), b.vel.x * sin(shown_face) + b.vel.y * cos(shown_face)); amble = lerpf(amble, sw.length(), 0.1)
	person.kit.set_shader_parameter("sway", Vector3(-sw.x * 0.011 + 0.012 * sin(clock * 9.0) * minf(1.0, amble * 0.3), 0.008 * sin(clock * 11.0) * minf(1.0, amble * 0.3) + clampf(b.vy, -3, 3) * -0.02, -sw.y * 0.011))
