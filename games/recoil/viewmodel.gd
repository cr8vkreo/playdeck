extends Node3D
# The weapon and the two arms in front of the eye. It is told what the body does and
# which move to play; everything else here is how that looks.
signal happened(what: String, more)          # sounds to play, a round into the chamber, a case thrown
const Arsenal := preload("arsenal.gd")
const Gun := preload("gun.gd")
const Arms := preload("arms.gd")
static var grips := {}
class Spring:
	var x := Vector3.ZERO; var v := Vector3.ZERO; var k := 200.0; var c := 20.0
	func _init(stiff := 200.0, calm := 20.0) -> void: k = stiff; c = calm
	func step(dt: float, goal := Vector3.ZERO) -> void:
		var n := ceili(dt / 0.006)
		for i in n: v += ((goal - x) * k - v * c) * dt / n; x += v * dt / n
var id := ""
var it := {}
var guns := {}
var gun: Node3D
var arms := Arms.new()
var follows := {}
var fov := 47.0
# told from outside, every frame
var ads := 0.0; var run := 0.0; var dash := 0.0; var low := 0.0; var glide := 0.0; var air := 0.0; var stride := 0.0; var pace := 0.0; var strafe := 0.0; var fall := 0.0
var trigger := 0.0; var empty := false; var hidden_scope := 0.0
# what comes back out
var cam := Vector3.ZERO                       # degrees to add to the eye
var clip := ""; var at := 0.0; var script_ := {}; var rate := 1.0
var _told := 0
var _back := Spring.new(310, 23); var _turn := Spring.new(240, 19); var _lag := Spring.new(120, 15); var _lagp := Spring.new(130, 17); var _bump := Spring.new(330, 21); var _camk := Spring.new(230, 20); var _land := Spring.new(150, 14)
var _bolt := 0.0; var _open := 0.0            # the bolt after a shot; held open on an empty magazine
var _time := 0.0; var _mix := 0.0; var _from := []; var _lastl := []; var _lastg := PackedFloat32Array([0, 0, 0, 0, 0, 0]); var _fromg := PackedFloat32Array([0, 0, 0, 0, 0, 0]); var _lastc := Vector3.ZERO; var _fromc := Vector3.ZERO
var shell: Node3D
var muzzle_at := Vector3.ZERO; var eject_at := Vector3.ZERO

func build() -> void:
	if grips.is_empty():
		var all: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://hands/grips.json"))
		for g: String in all:
			grips[g] = {}
			for k: String in all[g]:
				var q: Dictionary = all[g][k]; var t: Array = q.turn; var f := []
				for one: Array in q.fingers: f.append(PackedFloat32Array(one))
				grips[g][k] = [Transform3D(Basis(Vector3(t[0], t[3], t[6]), Vector3(t[1], t[4], t[7]), Vector3(t[2], t[5], t[8])).orthonormalized(), Vector3(q.at[0], q.at[1], q.at[2])), f]
	add_child(arms); arms.build(); arms.set_lens(fov)
	var kit := Gun.read("res://guns/gear.txt"); wear = ShaderMaterial.new(); wear.shader = Gun.PAINT; wear.set_shader_parameter("grain", Gun.Kit.picture("grain")); wear.set_shader_parameter("lens", fov); wear.set_shader_parameter("muzzle", -9.0)
	for k: String in kit.parts: var m := MeshInstance3D.new(); m.mesh = kit.parts[k].mesh; m.material_override = wear; m.visible = false; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(m); gear[k] = m
	shell = MeshInstance3D.new(); shell.mesh = Gun.read("res://guns/bits.txt").parts.shell.mesh; add_child(shell); shell.visible = false; shell.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
func ready_gun(which: String, look: Dictionary = {}) -> Node3D:
	if not guns.has(which):
		var g := Gun.new(); add_child(g); g.build(which, look); g.visible = false; guns[which] = g; g.paint.set_shader_parameter("lens", fov); g.lens.set_shader_parameter("lens", fov)
	return guns[which]
# ---- things that are not guns: the knife, a charge, its clicker, and a hand that leans on something
var gear := {}; var wear: ShaderMaterial; var lean_on := Vector3.INF        # lean_on: the edge under the left hand, in front of the eye
func _fist(side: String, item: Transform3D) -> Transform3D:      # where the wrist is when the fist is closed round something that points to its thumb
	var h: Dictionary = arms.info[side]; var mid: Vector3 = (h.at.f21 + h.at.f31 + h.at.f41 + h.at.f51) * 0.25 + h.palm * 0.025 - h.fwd * 0.016 + h.thumb * 0.010; var t: Vector3 = h.thumb; var f: Vector3 = h.fwd
	var b := Basis(Vector3(0, 0, -1), Vector3(0, -1, 0), Vector3(0, 0, -1).cross(Vector3(0, -1, 0))) * Basis(t, f, t.cross(f)).transposed(); var B := item.basis * b; return Transform3D(B, item.origin - B * (mid - h.at.hand))
func _flat(side: String, where: Vector3, ahead: Vector3, down: Vector3) -> Transform3D:      # the flat of the hand on something
	var h: Dictionary = arms.info[side]; ahead = ahead.normalized(); down = (down - ahead * down.dot(ahead)).normalized(); var f: Vector3 = h.fwd; var p: Vector3 = (h.palm - f * h.palm.dot(f)).normalized()
	var B := Basis(ahead, down, ahead.cross(down)) * Basis(f, p, f.cross(p)).transposed(); return Transform3D(B, where - B * ((h.at.f21 + h.at.f51) * 0.5 - h.at.hand + h.palm * 0.020))
const ROUND_IT := [[-0.70, -1.25, 0.90, 1.0], [0.0, 1.36, 0.85, 1.15], [0.0, 1.28, 1.10, 1.15], [0.0, 1.18, 1.12, 1.15], [0.0, 1.05, 1.15, 1.05]]
const ON_IT := [[0.55, 0.05, 0.10, 0.10], [-0.10, 0.10, 0.45, 0.30], [0.0, 0.10, 0.50, 0.32], [0.06, 0.12, 0.52, 0.34], [0.14, 0.16, 0.52, 0.34]]
const CLAW := [[0.45, 0.30, 0.35, 0.30], [-0.08, 0.55, 0.70, 0.45], [0.0, 0.58, 0.74, 0.46], [0.05, 0.62, 0.74, 0.46], [0.10, 0.66, 0.72, 0.46]]
static func _of(side: String, f: Array) -> Array: return f if side == "R" else f.map(func (q: Array) -> Array: return [-q[0], q[1], q[2], q[3]])      # spread goes the other way on the other hand
func take(which: String) -> void:
	ready_gun(which)
	for k: String in guns: guns[k].visible = k == which
	gun = guns[which]; id = which; arms.lies.clear(); gun.paint.set_shader_parameter("lens", fov); gun.lens.set_shader_parameter("lens", fov); it = Arsenal.ALL[which]; follows = Arsenal.FOLLOWS[which]; shell.material_override = gun.paint; shell.visible = false; _bolt = 0.0; _open = 0.0; clip = ""; _mix = 0.0; _lastg.fill(0.0)
	for p: String in gun.parts: gun.parts[p].visible = true

func play(what: String, speed := 1.0) -> void:
	var c := Arsenal.clip(id, what)
	if c.is_empty(): return
	if clip != "" and not (script_.get("then", "") == what or what.begins_with("finish")): _keep()
	elif clip == "" and what not in ["draw"]: _mix = 0.0
	clip = what; script_ = c; at = 0.0; rate = speed; _told = 0
func stop() -> void:
	if clip == "" or script_.get("whole", false): return
	_keep(); clip = ""; script_ = {}; shell.visible = false
	if gun.parts.has("mag"): gun.parts.mag.visible = true
func _keep() -> void: _from = _lastl.duplicate(); _fromg = _lastg.duplicate(); _fromc = _lastc; _mix = 1.0
func busy() -> bool: return clip != ""
func kick(back: float, up: float, roll: float) -> void: _bump.v += Vector3(up * 22.0, 0, roll * 26.0); _back.v += Vector3(0, up * 0.05, back * 0.10); _camk.v += Vector3(up * 6.0, 0, roll * 7.0)

func shot(strength := 1.0) -> void:
	var k: Array = it.kick; var hold := lerpf(1.0, 0.62, ads); var side := randf_range(-1.0, 1.0)
	_back.v += Vector3(side * 0.012 * k[0], 0.020 * k[0], 0.62 * k[0]) * hold * strength
	_turn.v += Vector3(k[1] * 52.0 * lerpf(1.0, 0.42, ads), side * 13.0 * k[2] * lerpf(1.0, 0.35, ads), -side * 34.0 * k[2] * lerpf(1.0, 0.7, ads)) * strength
	_camk.v += Vector3(0, 0, side * 9.0 * k[2]) * strength; _camk.v.x += 4.0 * k[0]
	_bolt = 1.0
func landed(hard: float) -> void: _land.v += Vector3(-26.0 * hard, 0, randf_range(-8, 8) * hard); _lagp.v += Vector3(0, -0.30 * hard, 0)
func looked(yaw: float, pitch: float) -> void:            # degrees this frame
	_lag.v += Vector3(-pitch, -yaw, yaw * 0.7) * 7.5 * lerpf(1.0, 0.28, ads); _lagp.v += Vector3(yaw, -pitch, 0) * 0.0095 * lerpf(1.0, 0.25, ads)

func _noise(t: float, k: float) -> float: return sin(t * 1.0 + k) * 0.55 + sin(t * 2.17 + k * 2.3) * 0.28 + sin(t * 3.73 + k * 4.1) * 0.17
func _pose(a: PackedFloat32Array) -> Transform3D: return Transform3D(Basis.from_euler(Vector3(deg_to_rad(a[3]), deg_to_rad(a[4]), deg_to_rad(a[5]))), Vector3(a[0], a[1], a[2]) * 0.01)
func _part(name_: String) -> Transform3D:                 # how far a part has moved from where it belongs, in the gun's space
	var m: Node3D = gun.parts.get(name_); var h: Vector3 = gun.home.get(name_, Vector3.ZERO)
	if name_ == "shell": return shell_rel
	return m.transform * Transform3D(Basis(), -h) if m else Transform3D.IDENTITY
var shell_rel := Transform3D.IDENTITY
func _hold(side: String, what: String, G: Transform3D) -> Array:
	var sw := sin(stride * PI) * pace
	match what:
		"knife": return [_fist(side, _pose(Arsenal.along(script_.knife, at))), _of(side, ROUND_IT)]
		"seize": var p := _pose(Arsenal.along(script_.seize, at)); return [_flat(side, p.origin, p.basis * Vector3.FORWARD, p.basis * Vector3.DOWN), _of(side, CLAW)]
		"item": var p := _pose(Arsenal.along(script_.item, at)); var x := -0.068 if side == "L" else 0.068; return [_flat(side, p * Vector3(x, 0.020, 0.03), p.basis * Vector3(0, 0.25, -1), p.basis * Vector3(-signf(x), 0, 0)), _of(side, CLAW)]
		"press": var p := _pose(Arsenal.along(script_.press, at)); return [_fist(side, p), _of(side, ROUND_IT)]
		"lean": return [_flat(side, lean_on, Vector3(0.25, -0.10, -1.0), Vector3(0.1, -1, 0.05)), _of(side, ON_IT)]
		"pouch": var g: Array = grips.shotgun.shell; return [Transform3D(Basis.from_euler(Vector3(-0.5, 0.2, 0.3)) * G.basis * g[0].basis, Vector3(-0.15, -0.34, -0.16)), g[1]]
		"low": var g: Array = grips.any.loose; return [Transform3D(Basis.from_euler(Vector3(0.1, 0.0, 0.2)) * g[0].basis, Vector3(-0.21, -0.36, -0.22)), g[1]]
		"swing": var g: Array = grips.any.fist; return [Transform3D(Basis.from_euler(Vector3(0.55 + sw * 0.55, -0.25, 0.25)) * g[0].basis, Vector3(-0.185 + absf(sw) * 0.03, -0.215 + sw * 0.055, -0.27 - sw * 0.10)), g[1]]
	var q: Array = grips[id][what]; var base := G
	if follows.has(what): base = G * _part(follows[what])
	return [base * q[0], q[1]]
func _blend(a: Array, b: Array, u: float, arc := 0.0) -> Array:
	var f := []; var open: Array = grips.any.loose[1]; var o := sin(u * PI) * arc
	for k in 5:
		var one := PackedFloat32Array(); one.resize(4)
		for j in 4: one[j] = lerpf(lerpf(a[1][k][j], b[1][k][j], clampf(u * 1.25 - 0.1, 0, 1)), open[k][j] * 0.6, o)
		f.append(one)
	var x: Transform3D = a[0]; var y: Transform3D = b[0]; var t := Transform3D(Basis(_turned(x.basis.get_rotation_quaternion(), y.basis.get_rotation_quaternion(), u)), x.origin.lerp(y.origin, u)); return [t, f]
# From one hold to a very different one the hand passes through how it hangs loose, not over the back of the wrist.
func _turned(a: Quaternion, b: Quaternion, u: float) -> Quaternion:
	var straight := a.slerp(b, u); var far := smoothstep(1.0, 2.0, a.angle_to(b)); if far <= 0.0: return straight
	var m: Quaternion = (Basis.from_euler(Vector3(0.1, 0.0, 0.2)) * (grips.any.loose[0] as Transform3D).basis).get_rotation_quaternion(); return straight.slerp(a.slerp(m, u).slerp(m.slerp(b, u), u), far)
func _track(list: Array, side: String, G: Transform3D, t: float) -> Array:
	var i := 0
	while i + 1 < list.size() and list[i + 1][0] <= t: i += 1
	var now := _hold(side, list[i][2], G)
	if i > 0 and t < list[i][1]:
		var u: float = (t - list[i][0]) / maxf(0.001, list[i][1] - list[i][0]); u = u * u * u * (u * (u * 6.0 - 15.0) + 10.0) if u < 0.0 else smoothstep(0.0, 1.0, pow(u, 0.86)); var was := _hold(side, list[i - 1][2], G); var out := _blend(was, now, u, 0.85)
		out[0].origin += Vector3(-0.015, -0.028, 0.012) * sin(u * PI); return out
	return now

func step(dt: float) -> void:
	if gun == null: return
	_time += dt; arms.quick = 1.0 - exp(-dt * 24.0); _mix = maxf(0.0, _mix - dt / 0.17)
	for s: Spring in [_back, _turn, _lag, _lagp, _bump, _camk, _land]: s.step(dt)
	# ---- the written move
	var g := PackedFloat32Array([0, 0, 0, 0, 0, 0]); var c := Vector3.ZERO; var left: Array = [[0.0, 0.0, "fore"]]; var right: Array = []; var moved := {}
	if clip != "":
		at += dt * rate
		var on: Array = script_.get("on", [])
		while _told < on.size() and at >= on[_told][0]:
			var e: Array = on[_told]; _told += 1
			if e[1] == "kick": kick(e[2], e[3], e[4])
			else: happened.emit(e[1], e[2])
		for k: String in ["add", "close", "eject", "hit"]:
			if script_.has(k) and at >= script_[k] and at - dt * rate < script_[k]: happened.emit(k, null)
		if script_.has("drop") and at >= script_.drop[0] and at - dt * rate < script_.drop[0]: happened.emit("drop", null)
		var over := at >= float(script_.len)
		if over and script_.has("then"):
			var was := clip; happened.emit("next", was)
			if clip == was and at >= float(script_.len): play(script_.then)
		elif over: var was := clip; clip = ""; script_ = {}; shell.visible = false; happened.emit("done", was)
	if clip != "":
		g = Arsenal.along(script_.gun, at); left = script_.get("left", left); right = script_.get("right", [])
		if script_.has("cam"): var q := Arsenal.along(script_.cam, at); c = Vector3(q[0], q[1], q[2])
		for p: String in ["mag", "bolt", "slide", "pump", "charge"]:
			if script_.has(p) and gun.parts.has(p): moved[p] = _pose(Arsenal.along(script_[p], at))
	if _mix > 0.0:
		var m := smoothstep(0.0, 1.0, _mix)
		for k in 6: g[k] = lerpf(g[k], _fromg[k], m)
		c = c.lerp(_fromc, m)
	_lastg = g; _lastc = c
	# ---- the parts
	_bolt = maxf(0.0, _bolt - dt / (0.075 if id != "pistol" else 0.085)); var want := 1.0 if empty and not (clip != "" and script_.has("close") and at >= script_.close) else 0.0
	if clip != "" and script_.has("close") and at >= script_.close: want = 0.0
	_open = want if want > _open else move_toward(_open, want, dt / 0.04); var back := maxf(sin(clampf(_bolt, 0, 1) * PI), _open)
	for p: String in gun.parts:
		var off := Transform3D.IDENTITY
		match p:
			"bolt": off.origin.z = 0.0 if id == "sniper" else back * (0.066 if id == "rifle" else 0.052) if id != "shotgun" else moved.get("pump", Transform3D.IDENTITY).origin.z * 0.8
			"slide": off.origin.z = back * 0.034
			"barrel": off = Transform3D(Basis(Vector3.RIGHT, back * 0.045), Vector3(0, 0, back * 0.004))
			"trigger": off.basis = Basis(Vector3.RIGHT, -trigger * 0.30)
			"lift": off.basis = Basis(Vector3.RIGHT, 0.10 if clip == "shell" else 0.0)
		if moved.has(p): off = moved[p]
		gun.parts[p].transform = Transform3D(Basis(), gun.home[p]) * off
	if gun.parts.has("mag"): gun.parts.mag.visible = not (clip != "" and script_.has("drop") and at >= script_.drop[0] and at < script_.drop[1])
	# ---- where the weapon is
	var aim := smoothstep(0.0, 1.0, ads); var free := 1.0 - aim; var hip := Vector3(it.hip[0], it.hip[1], it.hip[2]) * 0.01; var sight: Vector3 = gun.points.sight
	var pos := hip.lerp(Vector3(0, 0, -float(it.eye) * 0.01) - sight, aim); var rot := Vector3(0.6, 1.2, -1.5) * free
	pos += Vector3(-0.015, 0.012, 0.0) * sin(aim * PI) ; rot += Vector3(1.5, 0, -7.0) * sin(aim * PI) * 0.7      # it comes up in an arc
	pos += Vector3(0.006, -0.010, 0.012) * low * free; rot += Vector3(0, 0, -5.0) * low * free
	# standing still is not still
	var calm := lerpf(1.0, 0.16, aim); pos += Vector3(_noise(_time * 0.9, 0.0) * 0.0016, _noise(_time * 1.25, 2.0) * 0.0024, 0) * calm; rot += Vector3(_noise(_time * 1.1, 4.0) * 0.45, _noise(_time * 0.8, 1.0) * 0.35, _noise(_time * 0.7, 3.0) * 0.5) * calm
	# steps
	var s := sin(stride * PI); var s2 := cos(stride * TAU); var w := pace * (1.0 - run) * (1.0 - glide) * lerpf(1.0, 0.13, aim); pos += Vector3(s * 0.0062, -absf(s) * 0.0052 + 0.002, 0) * w; rot += Vector3(s2 * 0.35, s * 0.7, s * 1.1) * w
	pos.x -= strafe * 0.006 * free; rot.z -= strafe * 2.6 * lerpf(1.0, 0.35, aim); pos.z += 0.008 * pace * free
	# running: across the chest; flat out: up beside the head
	var r := smoothstep(0.0, 1.0, run) * (1.0 - smoothstep(0.0, 1.0, dash)); var d := smoothstep(0.0, 1.0, dash); var small := id == "pistol"
	if r > 0.0: pos += Vector3((-0.030 if not small else -0.01) + s * 0.016, -0.030 + absf(s) * 0.012, 0.035) * r; rot += Vector3(-9.0 + s2 * 1.6 if not small else -16.0, 34.0 + s * 3.5 if not small else 12.0, 15.0 + s * 4.0) * r
	if d > 0.0: pos += Vector3(0.045 + s * 0.008, -0.075 + absf(s) * 0.012 if not small else -0.03, -0.015 if not small else 0.03) * d; rot += Vector3(52.0 + s2 * 3.0 if not small else 40.0, 5.0 + s * 3.0, -13.0 + s * 4.0) * d
	pos += Vector3(-0.012, 0.004, 0.016) * glide * free; rot += Vector3(3.0, 4.0, -20.0 * free - 5.0) * glide
	pos += Vector3(0, clampf(-fall * 0.0016, -0.012, 0.020), 0) * lerpf(1.0, 0.2, aim); rot.x += clampf(fall * 0.45, -5.0, 4.0) * lerpf(1.0, 0.25, aim)
	# everything that swings
	pos += _back.x * 0.1 + _lagp.x; rot += _turn.x + _lag.x + _bump.x * 0.5 + Vector3(_land.x.x * 0.5, 0, _land.x.z * 0.5)
	var part := lerpf(1.0, 0.55, aim) * (1.0 - 0.0 * r); var G := Transform3D(Basis.from_euler(rot * PI / 180.0), pos); G = G * _pose(PackedFloat32Array([g[0] * part, g[1] * part, g[2] * part, g[3] * part, g[4] * part, g[5] * part]))
	gun.transform = G; var hid := 1.0 if hidden_scope > 0.98 else 0.0; gun.visible = hid < 0.5; arms.visible = gun.visible
	# ---- the shell in the fingers
	if id == "shotgun": var home := Vector3(0, -0.046, -0.058); var now: bool = clip == "shell"; shell_rel = Transform3D(Basis(), home) * _pose(Arsenal.along(Arsenal.CLIPS.shotgun.shell.shell, at if now else 0.0)) * Transform3D(Basis(), -home); shell.transform = G * shell_rel * Transform3D(Basis(), home); shell.visible = (now and at < script_.gone or clip == "reload" and at > 0.36) and gun.visible
	# ---- the hands: aiming, the head comes over to the gun, so the shoulders are further to the left of it
	arms.shoulders.R.x = lerpf(0.20, 0.13 if id != "pistol" else 0.17, aim); arms.shoulders.L.x = lerpf(-0.20, -0.25 if id != "pistol" else -0.17, aim)
	var L := _track(left, "L", G, at)
	# a pistol in both hands: the arms are a triangle, one from below on each side, elbows down and out
	var near := lerpf(47.0, 34.0, aim) if small else 47.0          # the eye settles on the small sights
	if near != fov: fov = near; wear.set_shader_parameter("lens", fov); arms.set_lens(fov); gun.paint.set_shader_parameter("lens", fov); gun.lens.set_shader_parameter("lens", fov)
	arms.wish = {R = [Vector3(0.27, -0.27, -0.16), 260.0 * aim], L = [Vector3(-0.23, -0.31, -0.10), 90.0 * aim]} if small and clip == "" else {}
	if clip == "" and d > 0.0 and not small: L = _blend(L, _hold("L", "swing", G), d, 0.3)
	if _mix > 0.0 and _from.size() == 2: L = _blend(L, _from, smoothstep(0.0, 1.0, _mix))
	if clip != "" and script_.has("low"): arms.wish.L = [(L[0] as Transform3D).origin + Vector3(-0.15, -0.17, 0.13), 500.0]      # elbows under and behind the hand, never in the picture
	_lastl = L; arms.hold("L", L[0], L[1])
	var off_trigger := clampf(maxf(run, 1.0 if clip != "" and clip != "cycle" else 0.0) * 1.0 - trigger, 0.0, 1.0); _safe = move_toward(_safe, off_trigger, dt / 0.10); var R: Array
	if right.is_empty():
		R = _blend(_hold("R", "grip", G), _hold("R", "safe", G), smoothstep(0.0, 1.0, _safe)); R[1][1][2] += trigger * 0.16; R[1][1][3] += trigger * 0.12
	else: R = _track(right, "R", G, at)
	if clip != "" and script_.has("low") and not right.is_empty(): arms.wish.R = [(R[0] as Transform3D).origin + Vector3(0.15, -0.17, 0.13), 500.0]
	arms.hold("R", R[0], R[1])
	for k: String in gear: gear[k].visible = false
	if clip != "":
		for q: Array in script_.get("show", []):
			if at >= q[1] and at < q[2]: var m: Node3D = gear[q[0]]; m.visible = true; m.transform = _pose(Arsenal.along(script_[q[3]], at)) if q[0] != "knife" else (R[0] as Transform3D) * _fist("R", Transform3D()).affine_inverse() if not right.is_empty() else (L[0] as Transform3D) * _fist("L", Transform3D()).affine_inverse()      # a knife is where the hand is
	muzzle_at = G * gun.points.muzzle; eject_at = G * gun.points.eject
	cam = c * lerpf(1.0, 0.7, aim) + _camk.x * Vector3(0.10, 0.1, 0.16) + Vector3(_land.x.x * 0.55, 0, _land.x.z * 0.3) + Vector3(s2 * 0.10, s * 0.10, -s * 0.22) * pace * lerpf(1.0, 0.25, aim) + Vector3(absf(s) * 0.35, s * 0.35, -s * 0.75) * maxf(run, dash) + Vector3(0, 0, -strafe * 0.7) + Vector3(0, 0, 3.2) * glide
var _safe := 0.0
