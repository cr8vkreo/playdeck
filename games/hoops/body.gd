extends Node3D
# Turns one player of the simulation into a moving person. Legs and trunk come
# from captured motion, the hands go where the ball is, the feet stay planted.
const Person = preload("person.gd")
const Clips = preload("clips.gd")
const C = preload("court.gd")
const H = preload("handles.gd")
const Baller = preload("baller.gd")
const UP := Vector3.UP
var b                       # baller.gd
var world
var person := Person.new()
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
var rest := {}                            # directions at rest
var from: Array[Quaternion] = []          # the pose before, while one passes into the next
var from_hip := Vector3.ZERO
var ease := 1.0
var ease_len := 0.13
var state := ""
var hip := Vector3.ZERO
var lean := Vector2.ZERO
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
	b = baller; world = w; Clips.ready(); add_child(person); person.build(b.id); n = person.names.size(); par = person.parent; ix = person.index
	for k in n: off.append(person.joints[k] - (person.joints[par[k]] if par[k] >= 0 else Vector3.ZERO)); G.append(Quaternion.IDENTITY); P.append(person.joints[k])
	for name: String in Clips.bones: map.append(ix[name])
	blank.resize(Clips.bones.size()); blank.fill(Quaternion(0, 0, 0, 0)); from.resize(n); from.fill(Quaternion.IDENTITY)
	leg = (person.joints[ix.shinL] - person.joints[ix.thighL]).length() + (person.joints[ix.footL] - person.joints[ix.shinL]).length(); ground = person.info.ground
	for s: String in ["L", "R"]:
		var up: Vector3 = off[ix["fore" + s]] + off[ix["armt" + s]]; var fo: Vector3 = off[ix["foret" + s]] + off[ix["hand" + s]]; var tip: Array = person.info.tips["hand" + s]; var h: Vector3 = Vector3(tip[0], tip[1], tip[2]) - person.joints[ix["hand" + s]]; var thumb: Vector3 = off[ix["thumb" + s]]
		rest[s] = {up = up, fo = fo, bend = up.cross(fo).normalized(), hand = h.normalized(), palm = h.cross(thumb).normalized() * (1.0 if s == "L" else -1.0), th = off[ix["shin" + s]], sh = off[ix["foot" + s]], la = up.length(), lf = fo.length(), lt = off[ix["shin" + s]].length(), ls = off[ix["foot" + s]].length()}
	var q: Dictionary = b.kit.look; person.dress(look, b.kit.number, {shoe = Color(q.shoe), lace = Color(q.lace), sole = Color(q.sole), sleeve = q.sleeve, sleeve_tint = look.get("sleeve", Color(0.05, 0.05, 0.06)), sock = look.get("sock", Color(0.93, 0.93, 0.94))})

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
	clock += dt; shown = was_.pos.lerp(b.pos, alpha); shown_air = lerpf(was_.air, b.air, alpha); shown_face = lerp_angle(was_.face, b.face, alpha); var t: float = b.t - 1.0 + alpha
	var st: String = b.state; var key: String = st + (b.move if st == "dribble" else str(b.shot.get("kind", "")) if st == "shot" else "")
	if key != state:
		var quick := {"dribble": 0.10, "shot": 0.13, "reach": 0.07, "jump": 0.08, "fall": 0.16}; ease = 0.0 if state != "" else 1.0; ease_len = quick.get(st, 0.17); from = G.duplicate(); from_hip = hip; state = key
	ease = minf(1.0, ease + dt / ease_len)
	var sum := blank.duplicate(); var base := [Vector3.ZERO, 0.0, 0.0]; var sf := sin(shown_face); var cf := cos(shown_face); var v: Vector2 = b.vel; var f := v.x * sf + v.y * cf; var l := v.x * cf - v.y * sf; var sp := v.length(); var own: bool = b.has(); var low := 0.0
	var tw := 0.0; var bow := 0.0; var side := 0.0; var shot_now := false
	# ---- what the body does
	match st:
		"shot":
			var q: Dictionary = b.shot; shot_now = true
			if q.is_empty(): Clips.add(sum, base, "stand", 0, 1.0)
			else:
				var k: String = q.kind; var clip := "layup" if (k in Baller.FINISH or k == "dunk") and not q.get("oop", false) else "leap" if q.get("oop", false) else "shot"; var keys := [[0.0, 12.0], [float(q.lift), 27.0], [float(q.at), 30.0], [float(q.at) + 14.0, 35.0], [float(q.at) + 34.0, 44.0]]
				if clip == "layup": keys = [[0.0, 22.0], [float(q.lift), 40.0], [float(q.at), 48.0], [float(q.at) + 16.0, 57.0], [float(q.at) + 40.0, 63.0]]
				elif clip == "leap": keys = [[0.0, 0.0], [float(q.lift), 15.0], [float(q.at), 25.0], [float(q.at) + 20.0, 36.0], [float(q.at) + 40.0, 46.0]]
				var x := 0.0
				if q.get("fake", false): x = lerpf(12.0, 22.0, sin(clampf(t / float(q.end), 0, 1) * PI))
				else:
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
				if q.get("fake", false): load_ = 0.8 * sin(clampf(t / float(q.end), 0, 1) * PI)
				if clip == "shot": low = 0.150 * load_; bow = 0.20 * load_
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
		"win": Clips.add(sum, base, "stand", 0, 1.0); low = 0.03 + 0.03 * sin(clock * 7.0)
		"sad": Clips.add(sum, base, "stand", 0, 1.0); bow = 0.34; low = 0.05
		_:
			var act := 0.0
			if st == "dribble":
				var k0: Dictionary = H.ALL[b.move]; act = 0.0 if k0.get("held", false) else smoothstep(0.0, 5.0, t) * (1.0 - smoothstep(float(k0.len) - 6.0, float(k0.len), t)) * (1.0 - 0.75 * smoothstep(4.2, 6.6, sp)) * (0.0 if k0.has("turn") else 0.85)
				var both: bool = k0.get("split", false) or k0.get("trick", false); var was_hand: int = b.hand if not b.swapped else -b.hand
				if act > 0.0: Clips.add(sum, base, "split" if both else "lunge", lerpf(2.0, 28.0 if both else 24.0, t / float(k0.len)), act, was_hand < 0)
			stride(sum, base, f, l, sp, 1.0 - act, dt)
			if st == "dribble":
				var k: Dictionary = H.ALL[b.move]; var r: Array = H.smooth(k.body, t); var m: float = (-b.hand if b.swapped else b.hand)
				side = -r[1] * m; tw = -r[2] * m; low = r[3] * lerpf(0.85, 0.45, act) + 0.05; bow = r[4] * lerpf(1.0, 0.6, act) + 0.04
			elif own and b.triple: low = 0.10; bow = 0.17; tw = -0.16 * b.hand
			elif own and not b.picked_up:
				low = lerpf(0.05, 0.11, world.pressure(b)) * (1.0 - clampf(sp / 7.0, 0, 0.7)); bow = 0.08 + 0.05 * sp / 6.0; tw = -0.14 * b.hand; dribbled(t)
				low += pulse * 0.030; bow += pulse * 0.045; side += pulse * 0.035 * -b.hand; tw += (pulse - 0.5) * -0.10 * b.hand
				if b.crossing > 0:
					var c := clampf(b.crossing / 16.0, 0, 1); var over := sin(c * PI); low += 0.07 * over; bow += 0.07 * over; side += lerpf(-0.10, 0.15, smoothstep(0.1, 0.9, c)) * b.hand * -1.0 * over; tw = lerpf(-0.14, 0.14, smoothstep(0.15, 0.85, c)) * b.hand + 0.16 * sin(c * TAU) * b.hand
			elif own: low = 0.05; bow = 0.05
			elif st == "reach": low = 0.12 * sin(clampf(t / 26.0, 0, 1) * PI); bow = 0.32 * sin(clampf(t / 20.0, 0, 1) * PI)
			if b.planted > 0 and st in ["move", "dribble"]: var u: float = sin(clampf(b.planted / 12.0, 0, 1) * PI); low += 0.10 * u; bow -= 0.06 * u
			if st == "land": low = 0.16 * sin(clampf(t / float(maxi(1, b.stagger)), 0, 1) * PI)
	for k in map.size():
		var q: Quaternion = sum[k]; G[map[k]] = q.normalized() if q.length_squared() > 0.0001 else Quaternion.IDENTITY
	drop = lerpf(drop, low, damp(20.0, dt)); hip = Vector3(base[0].x * leg, base[0].y * leg + person.joints[ix.toeL].y - ground, base[0].z * leg - 0.06)
	# leaning into starts, stops and turns
	var acc := (v - last_v) / maxf(dt, 0.001); last_v = v; var want := Vector2(acc.x * cf - acc.y * sf, acc.x * sf + acc.y * cf) * 0.0165; want = want.limit_length(0.30); lean = lean.lerp(want if b.air <= 0.0 else Vector2.ZERO, damp(8.0, dt))
	walk_tree()
	# where the feet are before the trunk is moved about
	var foot := [P[ix.footL], P[ix.footR]]; var touch := [base[1], base[2]]; var split: float = 1.0 if st == "dribble" and H.ALL[b.move].get("split", false) else 0.0
	if split > 0.0:
		var u := smoothstep(2.0, 8.0, t) * (1.0 - smoothstep(16.0, 23.0, t)); foot[0].z += 0.24 * u * (1.0 if b.hand > 0 else -1.0); foot[1].z -= 0.24 * u * (1.0 if b.hand > 0 else -1.0)
	if st == "dribble" or (own and sp < 1.0 and not b.picked_up and st == "move"): foot[0].x += 0.05; foot[1].x -= 0.05
	if st == "dribble" and H.ALL[b.move].get("held", false):
		# the free foot stabs out to the side of the stick and comes back
		var w := signf(b.jab_way) if absf(b.jab_way) > 0.3 else -float(b.hand); var s := 1 if w > 0.0 else 0; var u := smoothstep(1.0, 8.0, t) * (1.0 - smoothstep(14.0, 23.0, t)); foot[s] += Vector3(-w * 0.20, 0.07 * sin(u * PI), 0.34) * u
		if u > 0.02 and u < 0.98: touch[s] = 0.0
	if st == "shot" and shown_air > 0.0 and b.shot.has("at"): in_the_air(foot, touch, t)
	if st == "fall": var u := clampf(drop / (0.62 * leg), 0, 1); foot[0] += Vector3(0.10, 0.02, 0.62) * u; foot[1] += Vector3(-0.10, 0.10, 0.48) * u; hip.z -= 0.22 * u
	var tilt := Quaternion(Vector3(0, 0, 1), -side - lean.x) * Quaternion(Vector3(1, 0, 0), lean.y)
	var body_turn := Quaternion(UP, tw * 0.35) * tilt
	hip += Vector3(side * 0.30 + lean.x * 0.55, -drop, lean.y * 0.4)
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
	for s in 2: leg_to(s, foot[s], touch[s], dt, st)
	arms(st, t, own, dt)
	finish()

# Walking, running, sliding: which clips, how much of each, and one shared step.
func stride(sum: Array[Quaternion], base: Array, f: float, l: float, sp: float, w: float, dt: float):
	var still := 1.0 - smoothstep(0.25, 1.1, sp); var idle := "stand"; var ready := 0.0
	var foe: bool = world.ball.team != b.team; var own: bool = b.has()
	if b.stance: ready = 1.0
	elif own and not b.picked_up: ready = 0.35
	elif world.phase in ["live", "check"]: ready = 0.45 if foe else 0.20
	var alive: float = 0.0 if b.stance or not own or b.picked_up or b.state != "move" else lerpf(0.55, 0.95, world.pressure(b))
	if alive > 0.0: Clips.add(sum, base, "handle", 12.0 - 11.0 * cos(clock * 1.9), w * still * alive, b.hand < 0); still *= 1.0 - alive; 
	Clips.add(sum, base, "guard" if b.stance else "ready", 2.0 + sin(clock * 2.2) * 1.5, w * still * ready); Clips.add(sum, base, "stand", 1.0 + sin(clock * 1.7) * 0.9, w * still * (1.0 - ready))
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
	var k: int = ix["foot" + side]; P[k] = P[ix["shin" + side]] + G[ix["shin" + side]] * off[k]; P[ix["toe" + side]] = P[k] + G[k] * off[ix["toe" + side]]
	# never into the ground
	var tip: float = P[ix["toe" + side]].y; if tip < 0.045 and st != "fall": G[k] = Quaternion((G[k] * Vector3(1, 0, 0)).normalized(), -clampf((0.045 - tip) / 0.17, 0, 0.6)) * G[k]

func bend(side: String, a: String, c: String, root: Vector3, d: Vector3, la: float, lb: float, pole: Vector3, ra: Vector3, rb: Vector3, rr: Vector3):
	var m := clampf(d.length(), absf(la - lb) + 0.01, la + lb - 0.001); var u := d.normalized(); var p := (pole - u * pole.dot(u)).normalized(); var x := (la * la - lb * lb + m * m) / (2.0 * m); var y := sqrt(maxf(0.0, la * la - x * x)); var knee := u * x + p * y; var ia: int = ix[a + side]; var ic: int = ix[c + side]
	G[ia] = between(ra, rr, knee, p if rr.z > 0.5 else knee.cross(u * m - knee)); G[ic] = between(rb, rr, u * m - knee, p if rr.z > 0.5 else knee.cross(u * m - knee)); P[ic] = root + knee

# ---- Arms and hands
func hand_goal(s: int, wrist: Vector3, d: Vector3, palm: Vector3, w: float, dt: float, rate := 22.0, grip := 0.3):
	var k := damp(rate, dt)
	if hand_w[s] < 0.03: hands[s] = P[ix["handL" if s == 0 else "handR"]] + Vector3(0, shown_air, 0)
	hands[s] = hands[s].lerp(wrist, k); hand_d[s] = hand_d[s].lerp(d, k).normalized(); hand_n[s] = hand_n[s].lerp(palm, k).normalized(); hand_w[s] = lerpf(hand_w[s], w, damp(16.0, dt)); curl[s] = lerpf(curl[s], grip, k)

func arms(st: String, t: float, own: bool, dt: float):
	var bp := local(world.ball.p if not own else shown_ball); var lead := 1 if b.hand > 0 else 0; var off_ := 1 - lead; var sx := -1.0 if lead == 1 else 1.0; var set_ := [false, false]; var y0 := shown_air
	var shot: Dictionary = b.shot if st == "shot" else {}; var gone: bool = shot.has("gone") or (shot.get("kind", "") == "dunk" and t > float(shot.get("at", 0)))
	var gripped: bool = b.triple or (st == "dribble" and H.ALL[b.move].get("held", false))
	if own and st in ["move", "dribble"] and not b.picked_up and world.phase != "check" and not gripped:
		var floor_h: float = b.tall * 0.36
		for s in 2:
			var mine := bp.x * (-1.0 if s == 1 else 1.0) > -0.04
			if st == "move" and b.crossing <= 0: mine = s == lead
			elif st == "move": mine = s == (lead if b.crossing < 7 else off_)
			if mine:
				var near: Vector3 = bp; var top: float = maxf(bp.y, floor_h + 0.16 if st == "dribble" else (b.tall * 0.40)); near.y = top; var out := Vector3(0.12 * (-1.0 if s == 1 else 1.0), -0.10, 1.0)
				var palm := Vector3(-0.22 * (-1.0 if s == 1 else 1.0), -1, 0.12)
				if bp.z < -0.05: out = Vector3(0.25 * (-1.0 if s == 1 else 1.0), -0.75, -0.55); palm = Vector3(-0.75 * (-1.0 if s == 1 else 1.0), -0.35, 0.35)
				reach_ball(s, near, out, palm, 1.0, dt, 34.0 if bp.y > top - 0.12 else 15.0); set_[s] = true
			elif st == "dribble" or b.crossing > 0:
				var sg := -1.0 if s == 1 else 1.0; hand_goal(s, Vector3(0.40 * sg, b.tall * 0.50, 0.26), Vector3(0.1 * sg, 0.15, 1), Vector3(-0.5 * sg, -0.8, 0), 0.8, dt, 11.0); set_[s] = true
		if not set_[off_]:
			var near: float = world.pressure(b); var sg := -sx; hand_goal(off_, Vector3(0.36 * sg, b.tall * lerpf(0.52, 0.60, near), lerpf(0.10, 0.34, near)), Vector3(0.25 * sg, 0.45, 0.8), Vector3(-0.1 * sg, -0.35, 0.9), 0.75 * near * (1.0 - clampf(b.vel.length() / 6.0, 0, 0.8)), dt, 10.0); set_[off_] = true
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
		for s in 2: var sg := -1.0 if s == 1 else 1.0; hand_goal(s, Vector3(0.58 * sg, b.tall * 0.50 + 0.03 * sin(clock * 3.0 + s), 0.34), Vector3(0.45 * sg, 0.25, 0.85), Vector3(-0.35 * sg, 0.25, 0.85), 0.80, dt, 9.0, 0.1); set_[s] = true
	elif world.ball.mode == "pass" and world.ball.to == b.seat and not world.ball.oop:
		for s in 2: var sg := -1.0 if s == 1 else 1.0; hand_goal(s, Vector3(0.13 * sg, b.tall * 0.66, 0.42), Vector3(0.1 * sg, 0.6, 0.7), Vector3(-0.5 * sg, 0, 0.8), 1.0, dt, 16.0, 0.1); set_[s] = true
	for s in 2:
		if not set_[s]: hand_w[s] = lerpf(hand_w[s], 0.0, damp(10.0, dt)); curl[s] = lerpf(curl[s], 0.4, damp(8.0, dt))
		arm_to(s)

var shown_ball := Vector3.ZERO
# Puts the palm on the ball: d is where the fingers point, palm the way it faces.
func reach_ball(s: int, ball: Vector3, d: Vector3, palm: Vector3, w: float, dt: float, rate: float):
	var pn := palm.normalized(); var dn := (d - pn * d.dot(pn)).normalized(); hand_goal(s, ball - pn * (C.BALL_R + 0.022) - dn * 0.085, dn, pn, w, dt, rate, 0.28)

func arm_to(s: int):
	var side := "L" if s == 0 else "R"; var sg := 1.0 if s == 0 else -1.0; var r: Dictionary = rest[side]; var ia: int = ix["arm" + side]; var iff: int = ix["fore" + side]; var ih: int = ix["hand" + side]; var w: float = hand_w[s]
	walk_arm(side)
	var target: Vector3 = P[ih].lerp(hands[s] - Vector3(0, shown_air, 0), w); var root := P[ia]
	if target.y + shown_air > 2.3:          # neither the wrist nor the fingers go through what hangs up there
		var up := Vector3(0, shown_air, 0); var free_ring: bool = b.state == "shot" and b.shot.get("kind", "") == "dunk" and b.t > int(b.shot.get("at", 0)) - 8
		var far_: float = (r.la + r.lf) * 0.98; var fingers := globe(hand_d[s].normalized() * 0.15 * w) - globe(Vector3.ZERO); var from := globe(root) + up; var wrist := globe(target) + up
		for k in 6:                               # out of the iron, and still where the arm gets to
			var was := wrist; wrist = from + (wrist - from).limit_length(far_)
			var tip := wrist + fingers; wrist += C.clear_of(tip, 0.045, b.pos, not free_ring) - tip; wrist = C.clear_of(wrist, 0.06, b.pos, not free_ring)
			if wrist.distance_squared_to(was) < 0.0001: break
		target = local(wrist - up)
	# the shoulder follows a long reach
	var d := target - root; var far: float = r.la + r.lf
	if w > 0.02 and d.length() > far * 0.86:
		var c: int = ix["clav" + side]; var u := (root - P[c]).normalized(); var want := (target - P[c]).normalized(); G[c] = Quaternion.IDENTITY.slerp(Quaternion(u, want), clampf((d.length() / far - 0.86) * 1.6, 0, 0.42) * w) * G[c]; walk_arm(side); root = P[ia]; d = target - root
	var up_ := clampf(d.normalized().y, -1, 1)
	var pole := (P[iff] - root).normalized() * (1.0 - w) + (G[ix.chest] * Vector3(0.55 * sg, -0.55, -0.55 + maxf(0.0, up_) * 1.3)) * w
	bend(side, "arm", "fore", root, d, r.la, r.lf, pole, r.up, r.fo, r.bend)
	var free := G[ih]; var goal := between(r.hand, r.palm, hand_d[s], hand_n[s]); G[ih] = free.slerp(goal, w)
	G[ix["armt" + side]] = G[ia]
	# half of the wrist's turn happens along the forearm
	var ax: Vector3 = r.fo.normalized(); var rel := G[iff].inverse() * G[ih]; var along := Vector3(rel.x, rel.y, rel.z).dot(ax); var tw := Quaternion(ax.x * along, ax.y * along, ax.z * along, rel.w); tw = tw.normalized() if tw.length_squared() > 0.0001 else Quaternion.IDENTITY; G[ix["foret" + side]] = G[iff] * Quaternion.IDENTITY.slerp(tw, 0.55)
	var hs: Vector3 = r.hand.cross(r.palm).normalized(); var cu: float = lerpf(0.4, curl[s], w); var f1 := Quaternion(hs, cu * 1.1); G[ix["fing" + side]] = G[ih] * f1; G[ix["fingt" + side]] = G[ih] * f1 * Quaternion(hs, cu * 1.3); G[ix["thumb" + side]] = G[ih] * Quaternion(hs, cu * 0.35); G[ix["thumbt" + side]] = G[ih] * Quaternion(hs, cu * 0.6)
	for k: String in ["armt", "fore", "foret", "hand", "fing", "fingt", "thumb", "thumbt"]: var i: int = ix[k + side]; P[i] = P[par[i]] + G[par[i]] * off[i]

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
