extends Node3D
# Somebody in the town: legs from recorded movement, everything above the belt worked out for the weapon in hand.
# The node looks along -Z; turning the node is aiming. Bones are kept as places in the node's own space.
const Folk := preload("folk.gd")
const Kit := preload("kit.gd")
const SHADE := preload("shaders/folk.gdshader")
const METAL := preload("shaders/gun.gdshader")
const LOW: PackedInt32Array = [0, 1, 2, 3, 4, 5, 6, 10, 14, 15, 16, 17, 18, 19, 20, 21]
const PACE := [["Pistol_Idle_Loop", 0.0, 1.0], ["Walk_Loop", 1.5, 1.45], ["Jog_Fwd_Loop", 4.1, 4.3], ["Sprint_Loop", 9.0, 6.6]]      # clip, speed where it is all there is, speed it was made for
enum {PELVIS, S1, S2, CHEST, NECK, HEAD, CL, UL, LL, HL, CR, UR, LR, HR, TL, KL, FL, BL, TR, KR, FR, BR}
# what a bullet can find: from bone, to bone, radius, name
const PARTS := [[PELVIS, S2, 0.155, "body"], [S2, NECK, 0.17, "body"], [UL, LL, 0.068, "limb"], [LL, HL, 0.055, "limb"], [UR, LR, 0.068, "limb"], [LR, HR, 0.055, "limb"], [TL, KL, 0.092, "limb"], [KL, FL, 0.070, "limb"], [TR, KR, 0.092, "limb"], [KR, FR, 0.070, "limb"]]
var sk := Skeleton3D.new()
var skin := MeshInstance3D.new()
var mat := ShaderMaterial.new()
var arm := MeshInstance3D.new()
var steel := ShaderMaterial.new()
var gun := ""
var pts := {}
var G: Array[Basis] = []        # where every bone points, in this node's space
var P: PackedVector3Array = []  # and where it is
var q: Array[Quaternion] = []
var q2: Array[Quaternion] = []
var phase := 0.0
var gv := Vector2.ZERO          # how it goes over the ground against which way it looks: x to the right, y ahead
var way := 0.0                  # the same as an angle
var lean := Vector2.ZERO
var feet := [0.0, 0.0]; var foot_t := [1.0, 1.0]; var foot_from := [0.0, 0.0]; var stood := false      # which way each foot points in the world while it stands
var q3: Array[Quaternion] = []
var pace := 0.0
var duck := 0.0
var raised := 0.0                # 1: weapon up and aimed
var rush := 0.0                 # 1: running with it held across
var pitch := 0.0
var kick := 0.0
var tight := 0.0                # 1: something is right in front of the barrel, so it points up and comes in to the chest
var tip := Vector3.ZERO           # where the muzzle would be if nothing were in the way, in this node's space
var steps_ := false; var lift := [0.0, 0.0]          # on stairs every foot looks for its own step
var flinch := Vector2.ZERO; var flinch_v := Vector2.ZERO
var reload := -1.0              # 0..1 while it lasts
var idle := randf() * 5.0
var down: Array[Vector3] = []   # the body when nobody holds it up any more
var was: Array[Vector3] = []
var rest_t := 0.0
var limp := false
var asleep := false
var links: Array = []
var gun_v := Vector3.ZERO; var gun_w := Vector3.ZERO; var gun_floor := INF

func setup(who: String, team: Color, field := Color(0.60, 0.53, 0.38)) -> void:
	Folk.load_all(); for i in 22: G.append(Basis()); P.append(Vector3.ZERO); q.append(Quaternion()); q2.append(Quaternion()); q3.append(Quaternion())
	add_child(sk); var sn := Skin.new()
	for i in 22: sk.add_bone(Folk.head.bones[i])
	for i in 22:
		if Folk.parent[i] >= 0: sk.set_bone_parent(i, Folk.parent[i])
		sk.set_bone_rest(i, Folk.local[i]); sk.set_bone_pose_position(i, Folk.local[i].origin); sn.add_bind(i, Folk.rest[i].affine_inverse())
	mat.shader = SHADE; mat.set_shader_parameter("grain", Kit.picture("grain")); skin.mesh = Folk.folk[who]; skin.material_override = mat; skin.skin = sn; sk.add_child(skin); skin.skeleton = NodePath(".."); skin.extra_cull_margin = 0.6; skin.lod_bias = 0.8; dress(team, field)
	steel.shader = METAL; steel.set_shader_parameter("grain", Kit.picture("grain")); arm.material_override = steel; add_child(arm)
func dress(team: Color, field: Color) -> void: mat.set_shader_parameter("team", team); mat.set_shader_parameter("field", field)
func hold(g: String) -> void: gun = g; pts = Folk.points[g]; arm.mesh = Folk.afar[g]
func muzzle() -> Vector3: return arm.global_transform * (pts.muzzle as Vector3)
func eye() -> Vector3: return global_transform * (P[HEAD] + G[HEAD] * Vector3(0, 0.10, 0)) if P[HEAD] != Vector3.ZERO else global_position + Vector3(0, 1.66, 0)

# One picture. go: how it moves over the ground, in the world.
func pose(dt: float, go: Vector3, fine := true) -> void:
	if limp: fall(dt); return
	if acting != "": act("")
	fade = maxf(0.0, fade - dt / 0.16); idle += dt; kick = move_toward(kick * exp(-dt * 11.0), 0.0, dt * 0.05); spring(dt); legs(dt, go)
	# trunk: what the legs did to it, then most of the way to where it aims
	var n1 := G[0] * Basis(q[S1]); var n2 := n1 * Basis(q[S2]); var n3 := n2 * Basis(q[CHEST]); var long: bool = gun != "pistol"
	var yaw := lerpf(-0.10, -0.42 if long else -0.12, raised) + rush * 0.10; var bend := 0.16 + 0.10 * duck + rush * 0.14 - pitch * 0.62 * raised
	var want := Basis.from_euler(Vector3(-bend - flinch.x, yaw + flinch.y, 0.0)) * Folk.rest[CHEST].basis; var D := Quaternion.IDENTITY.slerp((want * n3.inverse()).get_rotation_quaternion(), 0.86)
	G[S1] = Basis(Quaternion.IDENTITY.slerp(D, 0.34)) * n1; P[S1] = P[0] + G[0] * Folk.local[S1].origin; G[S2] = Basis(Quaternion.IDENTITY.slerp(D, 0.68)) * n2; P[S2] = P[S1] + G[S1] * Folk.local[S2].origin; G[CHEST] = Basis(D) * n3; P[CHEST] = P[S2] + G[S2] * Folk.local[CHEST].origin
	var face := Basis.from_euler(Vector3(pitch * 0.9 - 0.06 - rush * 0.05 - flinch.x * 0.6, 0.0, (-0.20 if long else -0.05) * raised)) * Folk.rest[HEAD].basis; P[NECK] = P[CHEST] + G[CHEST] * Folk.local[NECK].origin; G[NECK] = Basis(G[CHEST].get_rotation_quaternion() * Folk.local[NECK].basis.get_rotation_quaternion()).slerp(face, 0.5); P[HEAD] = P[NECK] + G[NECK] * Folk.local[HEAD].origin; G[HEAD] = face
	for i: int in [CL, CR]: P[i] = P[CHEST] + G[CHEST] * Folk.local[i].origin; G[i] = G[CHEST] * Folk.local[i].basis; P[i + 1] = P[i] + G[i] * Folk.local[i + 1].origin
	# the weapon: at the shoulder, held low, or across the chest
	var mid := (P[UL] + P[UR]) * 0.5; var bob := Vector3(sin(phase * TAU) * 0.012, absf(sin(phase * TAU)) * 0.014, 0) * smoothstep(1.0, 5.0, pace); var aim := Basis.from_euler(Vector3(pitch, 0, 0))
	var up_ := Transform3D(aim, mid + aim * (Vector3(0.080, 0.215 - (pts.sight as Vector3).y, -0.345) if long else Vector3(0.035, 0.17, -0.52)))
	var low_ := Transform3D(Basis.from_euler(Vector3(-0.62, 0.42, 0.10)), mid + Vector3(0.12, -0.16, -0.27) if long else mid + Vector3(0.06, -0.24, -0.34)); var run_ := Transform3D(Basis.from_euler(Vector3(0.55, 0.98, -0.25)), mid + Vector3(0.13, -0.20, -0.25) + Vector3(sin(phase * TAU) * 0.05, 0, cos(phase * TAU) * 0.03) if long else mid + Vector3(0.16, -0.26, -0.22))
	var t := low_.interpolate_with(run_, smoothstep(0.0, 1.0, rush)).interpolate_with(up_, smoothstep(0.0, 1.0, raised)); t.origin += bob
	if reload >= 0.0: var r := sin(clampf(reload, 0, 1) * PI); r = smoothstep(0.0, 0.55, r); t = t.interpolate_with(Transform3D(Basis.from_euler(Vector3(0.20, 0.30, -0.35)), mid + Vector3(0.10, -0.06, -0.30)), r)
	tip = t * (pts.muzzle as Vector3)
	if tight > 0.0: t = t.interpolate_with(Transform3D(Basis.from_euler(Vector3(1.12, 0.10, 0.12)), mid + (Vector3(0.10, -0.20, -0.20) if long else Vector3(0.07, -0.12, -0.24))), smoothstep(0.0, 1.0, tight))
	t = t * Transform3D(Basis.from_euler(Vector3(kick * 0.9, 0, 0)), Vector3(0, 0, kick * 0.55)); arm.transform = t
	if not fine: finish(false); return
	# hands: the right one on the grip, the left one on the fore-end or busy with a magazine
	var hy := t.basis * Vector3(0.10, -0.38, -0.92).normalized(); var hz := t.basis * Vector3(0, 0.95, -0.31); limb(UR, LR, HR, frame(hy, hz), t * ((pts.grip as Vector3) + Vector3(0, 0.022, -0.002)), Vector3(0.55, -0.80, 0.30))
	var fore: Vector3 = pts.fore; var where := t * (fore + Vector3(0, -0.012, 0)); var ly := t.basis * Vector3(0.62, 0.52, -0.52); var lz := t.basis * Vector3(0.45, 0.0, 0.90)
	if not long: where = t * ((pts.grip as Vector3) + Vector3(-0.012, 0.0, -0.022)); ly = t.basis * Vector3(0.55, -0.20, -0.80); lz = t.basis * Vector3(0.10, -0.95, 0.10)
	if reload >= 0.0:
		var m: Vector3 = t * (pts.mag as Vector3); var pouch := P[S1] + G[S1] * Vector3(-0.10, 0.02, -0.20); var k := reload; var to_mag := smoothstep(0.05, 0.22, k) * (1.0 - smoothstep(0.80, 0.98, k)); var to_belt := smoothstep(0.28, 0.44, k) * (1.0 - smoothstep(0.50, 0.68, k))
		where = where.lerp(m.lerp(pouch, to_belt), to_mag); ly = ly.lerp(t.basis * Vector3(0.35, 0.75, -0.45), to_mag); lz = lz.lerp(t.basis * Vector3(0.2, -0.45, 0.85), to_mag)
	limb(UL, LL, HL, frame(ly, lz), where, Vector3(-0.50, -0.85, 0.15)); finish(true)
# ---- whole movements from the library (acts/): over a wall, from behind, at a table. The weapon goes in the right hand,
# or on the back, or stays where it is.
const Body := preload("acts/body.gd")
const Moves := preload("acts/moves.gd")
var body: Node3D; var acting := ""; var fade := 0.0; var fade_q: Array[Quaternion] = []; var fade_at := Vector3.ZERO; var carry_ := "hand"; var gone := Vector3.ZERO
func act(what: String, how := {}) -> void:
	if body == null and what != "":
		if not Moves.has("stab_back_b"): Moves.open("res://acts/moves.txt")
		body = Body.new(); add_child(body); body.setup(sk); for i in 22: fade_q.append(Quaternion())
	if body: fade = 1.0; fade_at = sk.get_bone_pose_position(0); for i in 22: fade_q[i] = sk.get_bone_pose_rotation(i)
	acting = what; if what != "": body.actor.play(what, how)
func acts(dt: float) -> void:            # one picture of it; gone: how far it took the body, in the world
	var was_ := arm.transform; body.step(dt); gone = body.motion; fade = maxf(0.0, fade - dt / 0.16); var k := smoothstep(0.0, 1.0, fade)
	if fade > 0.0:
		sk.set_bone_pose_position(0, sk.get_bone_pose_position(0).lerp(fade_at, k)); for i in 22: sk.set_bone_pose_rotation(i, sk.get_bone_pose_rotation(i).slerp(fade_q[i], k))
	for i in 22: var t := sk.get_bone_global_pose(i); P[i] = t.origin; G[i] = t.basis.orthonormalized()
	var to := was_
	match carry_:
		"hand": var hy := Vector3(0.10, -0.38, -0.92).normalized(); var held_ := frame(hy, Vector3(0, 0.95, -0.31)); var b := G[HR] * held_.inverse(); to = Transform3D(b, P[HR] + G[HR] * Vector3(0, 0.085, 0.012) - b * ((pts.grip as Vector3) + Vector3(0, 0.022, -0.002)))
		"back": to = Transform3D(G[CHEST] * Folk.rest[CHEST].basis.inverse() * Basis.from_euler(Vector3(-1.15, PI, 0.0)) * Basis(Vector3.FORWARD, 0.0), P[CHEST] + G[CHEST] * Folk.rest[CHEST].basis.inverse() * Vector3(0.05, 0.10, 0.17))
	arm.transform = was_.interpolate_with(to, clampf(dt * 14.0, 0.0, 1.0)) if fade > 0.0 else to
# What a hit does to the trunk. In small steps: a slow picture must not throw it out of balance.
func spring(dt: float) -> void:
	var n := clampi(ceili(dt / 0.012), 1, 24); var h := minf(dt, 0.28) / n
	for i in n: flinch_v += (-flinch * 190.0 - flinch_v * 17.0) * h; flinch += flinch_v * h
	flinch = flinch.limit_length(0.5); flinch_v = flinch_v.limit_length(9.0)
# The legs. The recorded step goes straight ahead; for any other way the hips turn part of it and the feet are put down
# along the way it really goes, as somebody does who walks sideways or backwards and keeps looking ahead.
func legs(dt: float, go: Vector3) -> void:
	var v := global_basis.inverse() * Vector3(go.x, 0, go.z); var was_v := gv; gv = gv.lerp(Vector2(v.x, -v.z), 1.0 - exp(-dt * 12.0)); pace = gv.length(); var push := ((gv - was_v) / maxf(dt, 0.001)).limit_length(12.0); lean = lean.lerp(push * 0.012, 1.0 - exp(-dt * 7.0))
	if pace > 0.12: way = atan2(-gv.x, gv.y)
	var hi := 1; while hi < 3 and pace > PACE[hi][1]: hi += 1
	var A: Array = PACE[hi - 1]; var B: Array = PACE[hi]; var g := clampf((pace - A[1]) / (B[1] - A[1]), 0.0, 1.0); var la := Folk.length(A[0]); var lb := Folk.length(B[0]); var made: float = lerpf(A[2], B[2], g)
	var short := lerpf(1.0, 0.76, absf(sin(way)))      # nobody steps as far to the side
	var rate := pace / short / maxf(made, 0.8) / lerpf(la if hi > 1 else lb, lb, g); if duck > 0.5: rate = pace / short / 1.15 / Folk.length("Crouch_Fwd_Loop") * 1.5
	phase = fposmod(phase + dt * rate, 1.0); var hips := Folk.some(A[0], idle if hi == 1 else phase * la, LOW, q)
	if g > 0.01:
		hips = hips.lerp(Folk.some(B[0], phase * lb, LOW, q2), g)
		for i in LOW: q[i] = q[i].slerp(q2[i], g)
	if duck > 0.01:
		var m := smoothstep(0.1, 1.0, pace); var d := smoothstep(0.0, 1.0, duck); var h2 := Folk.some("Crouch_Idle_Loop", idle, LOW, q2)
		if m > 0.01:
			h2 = h2.lerp(Folk.some("Crouch_Fwd_Loop", phase * 2.0, LOW, q3), m)
			for i in LOW: q2[i] = q2[i].slerp(q3[i], m)
		for i in LOW: q[i] = q[i].slerp(q2[i], d)
		hips = hips.lerp(h2, d)
	var moving := smoothstep(0.15, 0.9, pace); var hy := sin(way) * 0.85 * moving; var off := feet_stand(dt, moving); var mid := (float(off[0]) + float(off[1])) * 0.5; var on_way := Basis(Vector3.UP, way)
	var b0 := Basis(q[0]); var tilt := Basis.from_euler(Vector3(-lean.y * 0.6, 0, -lean.x * 0.6)); var level := Vector3(hips.x, hips.y, hips.z * 0.4)
	G[0] = tilt * Basis(Vector3.UP, hy * 0.7 + mid * 0.6) * b0; P[0] = Basis(Vector3.UP, hy) * Vector3(level.x, 0, level.z) + Vector3(0, level.y - 0.012 * absf(sin(way)) * moving, 0)
	for s in 2:
		var t: int = TL if s == 0 else TR; var yaw := hy + float(off[s]); var turned := Basis(Vector3.UP, yaw); var warp := (1.0 - cos(way - hy)) * 0.5 * moving
		# where the recording has hip, knee and ankle
		var h0 := level + b0 * Folk.local[t].origin; var g0 := b0 * Basis(q[t]); var k0 := h0 + g0 * Folk.local[t + 1].origin; var g1 := g0 * Basis(q[t + 1]); var f0 := k0 + g1 * Folk.local[t + 2].origin; var g2 := g1 * Basis(q[t + 2])
		var up := f0.y; if warp > 0.01 and up > 0.10: up = 0.10 + (up - 0.10) * lerpf(1.0, 0.55, warp)
		var to := turned * Vector3(f0.x, 0, f0.z * (1.0 - moving)) + on_way * Vector3(0, 0, f0.z * moving * short) + Vector3(0, up + sin(foot_t[s] * PI) * 0.055 * (1.0 - moving), 0)
		if steps_ or lift[s] != 0.0: lift[s] = move_toward(lift[s], _step(to) if steps_ else 0.0, dt * 2.6); to.y += lift[s]
		P[t] = P[0] + G[0] * Folk.local[t].origin; var pole := turned * ((k0 - h0.lerp(f0, 0.5)).normalized() + Vector3(0, 0, -0.25)); leg(t, turned, g0, g1, to, pole)
		var flat := turned * Folk.rest[t + 2].basis; G[t + 2] = Basis((turned * g2).get_rotation_quaternion().slerp(flat.get_rotation_quaternion(), warp * 0.7)); P[t + 3] = P[t + 2] + G[t + 2] * Folk.local[t + 3].origin; G[t + 3] = G[t + 2] * Basis(q[t + 3])
func _step(to: Vector3) -> float:          # how much higher or lower the floor is under this foot than under the body
	var w := global_transform * Vector3(to.x, 0, to.z - 0.06); var h := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(w + Vector3(0, 0.55, 0), w - Vector3(0, 0.40, 0), 16)); return clampf(h.position.y - w.y, -0.30, 0.42) if h else 0.0
# Hip, knee, ankle: the ankle goes where the step wants it, the knee where knees go.
func leg(t: int, turned: Basis, g0: Basis, g1: Basis, to: Vector3, pole: Vector3) -> void:
	var a: float = Folk.local[t + 1].origin.length(); var b: float = Folk.local[t + 2].origin.length(); var d := to - P[t]; var far := clampf(d.length(), 0.25, a + b - 0.003); d = d.normalized(); var x := (a * a - b * b + far * far) / (2.0 * far); var y := sqrt(maxf(0.0, a * a - x * x)); var side := (pole - d * pole.dot(d)).normalized(); var k := P[t] + d * x + side * y; var w := P[t] + d * far
	var ru := turned * g0; G[t] = Basis(turn_to(ru * Folk.local[t + 1].origin, k - P[t])) * ru; P[t + 1] = k; var rl := G[t] * (g0.inverse() * g1); G[t + 1] = Basis(turn_to(rl * Folk.local[t + 2].origin, w - k)) * rl; P[t + 2] = w
# Somebody who stands and turns: the feet stay where they are until it gets uncomfortable, then one after the other steps round.
func feet_stand(dt: float, moving: float) -> Array:
	var yaw := global_basis.get_euler().y; if not stood or moving > 0.6: stood = true; feet = [yaw, yaw]; foot_t = [1.0, 1.0]
	for s in 2:
		var o := 1 - s; var gap := wrapf(yaw - float(feet[s]), -PI, PI)
		if foot_t[s] >= 1.0 and foot_t[o] >= 1.0 and absf(gap) > (0.55 if absf(wrapf(yaw - float(feet[o]), -PI, PI)) <= absf(gap) else 9.0): foot_t[s] = 0.0; foot_from[s] = feet[s]
		if absf(gap) > 1.25: feet[s] = yaw - signf(gap) * 1.25; foot_from[s] = feet[s]
		if foot_t[s] < 1.0: foot_t[s] = minf(1.0, foot_t[s] + dt / 0.26); feet[s] = lerp_angle(foot_from[s], yaw + clampf(gap, -0.12, 0.12), smoothstep(0.1, 0.9, foot_t[s]))
	return [wrapf(float(feet[0]) - yaw, -PI, PI), wrapf(float(feet[1]) - yaw, -PI, PI)]
static func frame(y: Vector3, z: Vector3) -> Basis: y = y.normalized(); var x := y.cross(z).normalized(); return Basis(x, y, x.cross(y))
# Shoulder, elbow, wrist: the wrist goes where the fist closes round what it holds.
func limb(u: int, l: int, h: int, hand: Basis, fist: Vector3, pole: Vector3) -> void:
	var s := P[u]; var w := fist - hand * Vector3(0, 0.085, 0.012 if u == UR else -0.006); var a: float = Folk.local[l].origin.length(); var b: float = Folk.local[h].origin.length(); var d := w - s; var far := clampf(d.length(), 0.12, a + b - 0.004); d = d.normalized(); w = s + d * far
	var x := (a * a - b * b + far * far) / (2.0 * far); var y := sqrt(maxf(0.0, a * a - x * x)); var side := (pole - d * pole.dot(d)).normalized(); var e := s + d * x + side * y
	P[l] = e; P[h] = w; var du := (e - s).normalized(); var dl := (w - e).normalized(); var hinge := du.cross(dl); hinge = hinge.normalized() if hinge.length() > 0.02 else d.cross(side).normalized()
	var ru := G[u - 1] * Folk.local[u].basis; G[u] = Basis(turn_to(ru.y, du)) * ru; var rl := G[u] * Folk.local[l].basis; rl = Basis(turn_to(rl.y, dl)) * rl
	var tw := rl.x.signed_angle_to((hand.x - dl * hand.x.dot(dl)).normalized(), dl); G[l] = Basis(dl, clampf(tw, -1.9, 1.9) * 0.55) * rl; G[h] = hand
static func turn_to(a: Vector3, b: Vector3) -> Quaternion:
	a = a.normalized(); b = b.normalized(); if a.dot(b) < -0.9999: return Quaternion(Vector3.UP if absf(a.y) < 0.9 else Vector3.RIGHT, PI)
	return Quaternion(a, b)
func finish(arms: bool) -> void:
	var at0 := P[0]; if fade > 0.0: at0 = at0.lerp(fade_at, smoothstep(0.0, 1.0, fade))
	sk.set_bone_pose_position(0, at0)
	for i in 22:
		if not arms and i in [UL, LL, HL, UR, LR, HR]: G[i] = G[i - 1] * Folk.local[i].basis; P[i] = P[i - 1] + G[i - 1] * Folk.local[i].origin
		var p := Folk.parent[i]; var turn_ := (G[i] if p < 0 else G[p].inverse() * G[i]).orthonormalized().get_rotation_quaternion(); sk.set_bone_pose_rotation(i, turn_.slerp(fade_q[i], smoothstep(0.0, 1.0, fade)) if fade > 0.0 else turn_)
func shot() -> void: kick = minf(kick + 0.055, 0.11)
func hurt(dir: Vector3, much: float) -> void: var d := global_basis.inverse() * dir; flinch_v += Vector2(-d.z, -d.x) * -clampf(much, 0.2, 1.0) * 5.5
# The first thing a line finds on this body: {at, normal, d, spot} or nothing.
func find(from: Vector3, dir: Vector3, far: float) -> Dictionary:
	var c := global_position + Vector3(0, 0.9, 0) - from; var k := clampf(c.dot(dir), 0.0, far); if (c - dir * k).length() > 1.35: return {}
	var t := global_transform.affine_inverse(); var o := t * from; var d := (t.basis * dir).normalized(); var best := {}; var hc := P[HEAD] + G[HEAD] * Vector3(0, 0.115, -0.012); var h := ball(o, d, hc, 0.128); if h >= 0.0 and h < far: best = {d = h, spot = "head", n = (o + d * h - hc) / 0.128}
	for q_: Array in PARTS:
		var r := pill(o, d, P[q_[0]], P[q_[1]], q_[2]); if r.x >= 0.0 and r.x < best.get("d", far): var at := o + d * r.x; best = {d = r.x, spot = q_[3], n = (at - P[q_[0]].lerp(P[q_[1]], r.y)) / float(q_[2])}
	if best.is_empty(): return best
	best.at = from + dir * best.d; best.normal = (global_basis * (best.n as Vector3)).normalized(); return best
static func ball(o: Vector3, d: Vector3, c: Vector3, r: float) -> float: var m := o - c; var b := m.dot(d); var e := m.dot(m) - r * r; var s := b * b - e; return -1.0 if e > 0.0 and b > 0.0 else -1.0 if s < 0.0 else maxf(0.0, -b - sqrt(s))
static func pill(o: Vector3, d: Vector3, a: Vector3, b: Vector3, r: float) -> Vector2:      # how far along the line, and where between a and b
	var ab := b - a; var L := ab.length(); if L < 0.001: return Vector2(-1, 0)
	var u := ab / L; var w := o - a; var dn := d - u * d.dot(u); var wn := w - u * w.dot(u); var A := dn.dot(dn); var B := wn.dot(dn); var C := wn.dot(wn) - r * r
	if A > 1e-6 and B * B - A * C < 0.0: return Vector2(-1, 0)
	var t := -1.0; if A > 1e-6: t = (-B - sqrt(maxf(0.0, B * B - A * C))) / A
	var k := (w + d * t).dot(u) if t >= 0.0 else -1.0; if t >= 0.0 and k >= 0.0 and k <= L: return Vector2(t, k / L)
	var t0 := ball(o, d, a, r); var t1 := ball(o, d, b, r); if t0 >= 0.0 and (t1 < 0.0 or t0 < t1): return Vector2(t0, 0.0)
	return Vector2(t1, 1.0) if t1 >= 0.0 else Vector2(-1, 0)

# ---- nobody home: points joined by sticks, dropped into the world
const PEG := [PELVIS, CHEST, HEAD, UL, LL, HL, UR, LR, HR, TL, KL, FL, TR, KR, FR]
const FAT := [0.13, 0.15, 0.115, 0.09, 0.055, 0.05, 0.09, 0.055, 0.05, 0.10, 0.075, 0.06, 0.10, 0.075, 0.06]
const BODY := [0, 1, 3, 6, 9, 12]
func drop(vel: Vector3, dir: Vector3, spot: String, force: float) -> void:
	limp = true; asleep = false; rest_t = 0.0; down.clear(); was.clear(); links.clear(); var t := global_transform
	for i in 15: var b: int = PEG[i]; var p := t * (P[b] + (G[HEAD] * Vector3(0, 0.12, 0) if b == HEAD else Vector3.ZERO)); down.append(p)
	for i in 15:
		var push := vel; var up := clampf((down[i].y - global_position.y) / 1.6, 0.0, 1.0); push += dir * force * ((2.6 if i == 2 else 1.3 * up) if spot == "head" else 2.1 * up if spot == "body" else 1.0 * up) + Vector3(randf_range(-0.3, 0.3), randf_range(-0.1, 0.4), randf_range(-0.3, 0.3)); was.append(down[i] - push / 90.0)
	for a in BODY.size(): for b in range(a + 1, BODY.size()): link(BODY[a], BODY[b], 1.0, 0)
	for b: int in [1, 3, 6]: link(2, b, 0.8, 0)
	for l: Array in [[3, 4], [4, 5], [6, 7], [7, 8], [9, 10], [10, 11], [12, 13], [13, 14]]: link(l[0], l[1], 1.0, 0)
	for l: Array in [[3, 5, 0.24], [6, 8, 0.24], [9, 11, 0.42], [12, 14, 0.42], [10, 13, 0.16], [11, 14, 0.14], [2, 0, 0.52], [4, 0, 0.20], [7, 0, 0.20], [10, 1, 0.34], [13, 1, 0.34], [5, 8, 0.10]]: links.append([l[0], l[1], l[2], 0.6, 1])      # never closer than this
	gun_v = vel * 0.6 + dir * 0.8 + Vector3(0, 1.2, 0); gun_w = Vector3(randf_range(-3, 3), randf_range(-2, 2), randf_range(-3, 3)); var at := arm.global_transform; arm.top_level = true; arm.global_transform = at; gun_floor = INF
func link(a: int, b: int, stiff: float, kind: int) -> void: links.append([a, b, down[a].distance_to(down[b]), stiff, kind])
func fall(dt: float) -> void:
	if asleep: return
	dt = minf(dt, 1.0 / 30.0); rest_t += dt; var space := get_world_3d().direct_space_state; var steps := 2 if dt > 1.0 / 75.0 else 1; var h := dt / steps; var keep := exp(-h * 0.55); var moved := 0.0; var touch := []; touch.resize(15)
	for s in steps:
		for i in 15: var p := down[i]; var v := (p - was[i]) * keep; v = v.limit_length(11.0 * h); was[i] = p; down[i] = p + v + Vector3(0, -9.8 * h * h, 0)
		for it in 7:
			for l: Array in links:
				var a: int = l[0]; var b: int = l[1]; var d := down[b] - down[a]; var n := d.length(); if n < 0.0001 or (l[4] == 1 and n >= l[2]): continue
				var c: Vector3 = d * ((n - l[2]) / n * 0.5 * l[3]); var wa := 0.45 if a in BODY and not b in BODY else 1.0; var wb := 2.0 - wa; down[a] += c * wa; down[b] -= c * wb
		for i in 15:
			var a := was[i]; var b := down[i]; var r: float = FAT[i]; var d := b - a; var n := d.length()
			var ray := PhysicsRayQueryParameters3D.create(a + Vector3(0, 0.06, 0), b + (d / n * r if n > 0.0001 else Vector3.ZERO) + Vector3(0, -r * (1.0 if d.y <= 0.0 else 0.0), 0), 16); ray.hit_from_inside = false; var x := space.intersect_ray(ray)
			if x: var nn: Vector3 = x.normal; var deep := r - (b - (x.position as Vector3)).dot(nn); if deep > 0.0: down[i] = b + nn * minf(deep, 0.12); var v := down[i] - was[i]; var along := v - nn * v.dot(nn); was[i] = down[i] - along * 0.55; touch[i] = true
	for i in 15: moved = maxf(moved, down[i].distance_to(was[i]))
	if rest_t > 1.2 and moved < 0.004 or rest_t > 5.0: asleep = true
	lay(); drop_gun(dt, space)
func drop_gun(dt: float, space: PhysicsDirectSpaceState3D) -> void:
	if gun_floor != INF and gun_v.length() < 0.05: return
	var g := arm.global_transform; gun_v.y -= 9.8 * dt; var to := g.origin + gun_v * dt; var x := space.intersect_ray(PhysicsRayQueryParameters3D.create(g.origin + Vector3(0, 0.05, 0), to + Vector3(0, -0.03, 0), 16))
	if x and x.normal.y > 0.5: gun_floor = x.position.y; to.y = gun_floor + 0.03; gun_v = Vector3(gun_v.x * 0.5, maxf(-gun_v.y * 0.25, 0.0) if gun_v.y < -1.0 else 0.0, gun_v.z * 0.5); gun_w *= 0.4
	elif x: gun_v = Vector3(0, gun_v.y, 0); to = g.origin
	var b := g.basis; if gun_floor == INF: b = Basis.from_euler(gun_w * dt) * b
	else: var flat := frame(-b.z.slide(Vector3.UP).normalized() if b.z.slide(Vector3.UP).length() > 0.05 else Vector3.FORWARD, b.x); var z := b.z.slide(Vector3.UP).normalized() if b.z.slide(Vector3.UP).length() > 0.05 else Vector3.BACK; flat = Basis(Vector3.UP, z.cross(Vector3.UP), z); b = b.orthonormalized().slerp(flat.orthonormalized(), 1.0 - exp(-dt * 14.0))
	arm.global_transform = Transform3D(b.orthonormalized(), to)
# Bones from the points.
func lay() -> void:
	var t := global_transform.affine_inverse(); var d: Array[Vector3] = []; for p in down: d.append(t * p)
	var up := (d[1] - (d[9] + d[12]) * 0.5).normalized(); var right := (d[12] - d[9]).normalized(); var hipb := frame(up, right.cross(up)); var up2 := ((d[3] + d[6]) * 0.5 - d[0]).normalized(); var right2 := (d[6] - d[3]).normalized(); var chb := frame(up2, right2.cross(up2))
	# frame() gives x = y cross z; at rest x is the right hand side for both
	var r0 := frame(Vector3.UP, Vector3.RIGHT.cross(Vector3.UP)); G[0] = hipb * r0.inverse() * Folk.rest[0].basis; P[0] = d[0]; G[CHEST] = chb * r0.inverse() * Folk.rest[CHEST].basis
	var n1 := G[0] * Folk.local[S1].basis; var D := (G[CHEST] * (n1 * Folk.local[S2].basis * Folk.local[CHEST].basis).inverse()).get_rotation_quaternion(); G[S1] = Basis(Quaternion.IDENTITY.slerp(D, 0.34)) * n1; P[S1] = P[0] + G[0] * Folk.local[S1].origin; G[S2] = Basis(Quaternion.IDENTITY.slerp(D, 0.67)) * n1 * Folk.local[S2].basis; P[S2] = P[S1] + G[S1] * Folk.local[S2].origin; P[CHEST] = P[S2] + G[S2] * Folk.local[CHEST].origin
	P[NECK] = P[CHEST] + G[CHEST] * Folk.local[NECK].origin; var hd := (d[2] - P[NECK]).normalized(); var nb := G[CHEST] * Folk.local[NECK].basis; G[NECK] = Basis(Quaternion.IDENTITY.slerp(turn_to(nb.y, hd), 0.6)) * nb; P[HEAD] = P[NECK] + G[NECK] * Folk.local[HEAD].origin; var hb := G[NECK] * Folk.local[HEAD].basis; G[HEAD] = Basis(turn_to(hb.y, (d[2] - P[HEAD]).normalized())) * hb
	for i: int in [CL, CR]: P[i] = P[CHEST] + G[CHEST] * Folk.local[i].origin; G[i] = G[CHEST] * Folk.local[i].basis
	for l: Array in [[UL, LL, HL, 4, 5], [UR, LR, HR, 7, 8], [TL, KL, FL, 10, 11], [TR, KR, FR, 13, 14]]:
		var par := Folk.parent[l[0]]; P[l[0]] = P[par] + G[par] * Folk.local[l[0]].origin; var b := G[par] * Folk.local[l[0]].basis; G[l[0]] = Basis(turn_to(b.y, (d[l[3]] - P[l[0]]).normalized())) * b; P[l[1]] = P[l[0]] + G[l[0]] * Folk.local[l[1]].origin
		b = G[l[0]] * Folk.local[l[1]].basis; G[l[1]] = Basis(turn_to(b.y, (d[l[4]] - P[l[1]]).normalized())) * b; P[l[2]] = P[l[1]] + G[l[1]] * Folk.local[l[2]].origin; G[l[2]] = G[l[1]] * Folk.local[l[2]].basis
	for i: int in [BL, BR]: P[i] = P[i - 1] + G[i - 1] * Folk.local[i].origin; G[i] = G[i - 1] * Folk.local[i].basis
	finish(true)
func stand() -> void: limp = false; stood = false; gv = Vector2.ZERO; lean = Vector2.ZERO; asleep = false; tight = 0.0; steps_ = false; lift = [0.0, 0.0]; arm.top_level = false; reload = -1.0; kick = 0.0; flinch = Vector2.ZERO; flinch_v = Vector2.ZERO; mat.set_shader_parameter("fade", 0.0); mat.set_shader_parameter("hurt", 0.0)
