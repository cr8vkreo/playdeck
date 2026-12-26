extends Camera3D
# The eye behind the car. It looks where you travel, not where the nose points, so a slide shows the side of the car.
var yaw := 0.0; var high := 0.0; var wide := 64.0; var push := 0.0; var shake := 0.0; var time := 0.0; var tilt := 0.0; var fresh := true; var around := 0.0; var pick := 1.0; var side_ := 0.0; var pull_ := 0.0
var mix_ := 0.0; var from_ := Vector3.ZERO; var look_ := Quaternion.IDENTITY; var off_ := Vector3.ZERO; var way_ := Vector3.FORWARD; var seen_ := Vector3.ZERO; var fell := false
func reset() -> void: fresh = true; mix_ = 0.0; fell = false
# From where it is now to wherever the next view wants it, without a jump.
func soft(p: Vector3) -> void: mix_ = 1.0; from_ = global_position - p; look_ = global_basis.get_rotation_quaternion()
func ease_in(p: Vector3, dt: float, time_: float) -> void:
	if mix_ <= 0.0: return
	var e := mix_ * mix_ * (3.0 - 2.0 * mix_); global_position = global_position.lerp(p + from_, e); global_basis = Basis(global_basis.get_rotation_quaternion().slerp(look_, e)); mix_ = maxf(0.0, mix_ - dt / time_)
func kick(a: float) -> void: shake = minf(1.6, shake + a)
func behind(road: RefCounted, c: RefCounted, dt: float, view: int, back_: bool, low := false) -> void:
	time += dt; var t: Transform3D = c.where(); if fell: fell = false; soft(t.origin); fresh = true
	var f: Basis = road.frame(c.s, c.d); var on: Vector3 = road.along(c.s + 5.0 + c.v * 0.16, c.d); var trav: Vector3 = f * Basis(Vector3.UP, -c.psi if c.v > 5.0 and (absf(c.psi) < 1.5 or road.wide and c.u > 0.0) else -c.turned) * Vector3(0, 0, 1); var nose: Vector3 = f * Basis(Vector3.UP, -c.turned) * Vector3(0, 0, 1); var lost := smoothstep(0.7, 1.5, absf(c.turned)) if not road.wide else smoothstep(1.0, 1.7, absf(c.slip)); if road.wide: on = trav
	var dir := (on * 0.34 * (1.0 - lost) + trav * 0.40 * (1.0 - lost * 0.8) + nose * (0.26 + lost)).normalized(); var want := atan2(dir.x, dir.z); var fast := clampf(c.v / 72.0, 0.0, 1.15); pull_ = lerpf(pull_, clampf(c.ax / 11.0, -1.0, 1.0) if c.wrecked <= 0.0 else 0.0, 1.0 - exp(-dt * 4.5))
	if fresh: yaw = want; high = t.origin.y; push = 0.0; tilt = 0.0; side_ = 0.0
	yaw += wrapf(want - yaw, -PI, PI) * (1.0 - exp(-dt * 7.0)); high = lerpf(high, t.origin.y, 1.0 - exp(-dt * (22.0 if t.origin.y > high else 12.0))); high = clampf(high, t.origin.y - 1.2, t.origin.y + 1.6); var burn := 1.0 if c.burn == 2 else 0.55 if c.burn == 1 else 0.0; push = lerpf(push, burn, 1.0 - exp(-dt * 5.0)); shake = maxf(0.0, shake - dt * 2.2); side_ = lerpf(side_, c.slip * 0.9 + clampf(c.ay / 13.0, -1.0, 1.0) * 0.22, 1.0 - exp(-dt * 4.0))
	var h := Vector3(sin(yaw), 0, cos(yaw)); var slope := clampf(dir.y, -0.25, 0.25); var amp: float = (maxf(0.0, fast - 0.62) * 0.022 + push * 0.028 + c.gutter * 0.05 * clampf(c.v / 25.0, 0.0, 1.0)) * (0.4 if low else 1.0) + shake * shake * 0.16; var j := Vector3(sin(time * 71.0) + sin(time * 43.7), sin(time * 83.0) + sin(time * 57.3), 0) * 0.5 * amp
	if view == 2:
		var b := t.basis; var look := b.z if not back_ else -b.z; global_position = t * Vector3(0, 1.05 + c.body.y, 0.35 if not back_ else -0.6) + b * j * 0.5; look_at(global_position + look, b.y.lerp(Vector3.UP, 0.4).normalized()); fov = lerpf(fov, 74.0 + 10.0 * fast + 9.0 * push, 1.0 - exp(-dt * 7.0)); near = 0.3; fresh = false; ease_in(t.origin, dt, 0.35); return
	near = 0.1; var gap: float = [5.9, 4.7][view]; var up_: float = [1.95, 1.55][view]; gap += push * 0.6 + pull_ * 0.42 - fast * 0.25 + (0.8 if c.air else 0.0); if back_: h = -h; slope = -slope
	var p := Vector3(t.origin.x, high, t.origin.z); var r := Vector3(h.z, 0, -h.x); global_position = p - h * gap + Vector3.UP * (up_ - slope * gap * 0.9 + push * -0.12) + r * side_ * 0.5 * (1.0 if not back_ else -1.0); var free: Vector2 = road.room(c.s, c.d); var floor_: float = road.at(c.s - gap * (1.0 if not back_ else -1.0), clampf(c.d, free.x, free.y)).y + 0.7 if not road.wide else maxf(road.ground(global_position.x, global_position.z), -0.4) + 0.75; global_position.y = maxf(global_position.y, floor_); global_position += r * j.x + Vector3.UP * j.y
	tilt = lerpf(tilt, clampf((road.lean(c.s, c.d) if not road.wide else c.tip.x * sin(c.turned) - c.tip.y * cos(c.turned)) * 0.45 - clampf(c.ay / 13.0, -1.0, 1.0) * 0.030, -0.13, 0.13), 1.0 - exp(-dt * 5.0)); look_at(p + h * 7.0 + Vector3.UP * (0.95 + slope * 5.0), Vector3.UP.rotated(h, tilt * (1.0 if not back_ else -1.0))); var w := 58.0 + 15.0 * fast + 13.0 * push; wide = w if fresh else lerpf(wide, w, 1.0 - exp(-dt * 6.0)); fov = wide; fresh = false; ease_in(t.origin, dt, 0.6)
# A crash: no cut. It stays behind, drops low, swings out to the side and keeps its distance while the car goes over in front of it.
func wreck(road: RefCounted, c: RefCounted, dt: float, first: bool, jump := false) -> void:
	time += dt; var p: Vector3 = c.where().origin if c.shell == null else c.shell.p; var v: Vector3 = c.shell.v if c.shell else road.along(c.s, c.d) * c.v; var flat := Vector3(v.x, 0, v.z)
	if first:
		way_ = flat.normalized() if flat.length() > 3.0 else road.along(c.s, c.d); around = signf(road.off(c.d) + 0.01) * -1.0; seen_ = p; fell = true; fresh = true
		if jump: off_ = -way_ * 7.0 + Vector3(way_.z, 0, -way_.x) * around * -2.5 + Vector3.UP * 1.6; mix_ = 0.0
		else: off_ = global_position - p; soft(p)
	if flat.length() > 5.0: way_ = way_.slerp(flat.normalized(), 1.0 - exp(-dt * 1.6)).normalized()
	var r := Vector3(-way_.z, 0, way_.x); var want := -way_ * 6.4 + r * around * 2.6 + Vector3.UP * 1.25; off_ = off_.lerp(want, 1.0 - exp(-dt * 1.9)); seen_ = seen_.lerp(p, 1.0 - exp(-dt * 14.0)); var q := p + off_; var at: Vector2 = c.shell.near(q) if c.shell else Vector2(c.s, c.d); var free: Vector2 = road.room(at.x, at.y); var over := at.y - clampf(at.y, free.x - 0.6, free.y + 0.6)
	if absf(over) > 0.0 and absf(over) < 30.0: q -= road.across(at.x, at.y) * over
	q.y = maxf(q.y, road.at(at.x, clampf(at.y, free.x, free.y)).y + 0.65); shake = maxf(0.0, shake - dt * 1.7); global_position = q + Vector3(sin(time * 71.0) + sin(time * 43.0), sin(time * 83.0) + sin(time * 57.0), 0) * 0.07 * shake * shake; near = 0.1; fov = lerpf(fov, 56.0, 1.0 - exp(-dt * 5.0)); look_at(seen_ + Vector3.UP * 0.25); ease_in(p, dt, 0.35)
# The first time on the mountain: three slow pictures of it before the car. t runs from 0; each picture has SHOT seconds.
const SHOT := 3.2
func film(road: RefCounted, t: float) -> void:
	var n := clampi(int(t / SHOT), 0, 2); var u := clampf(t / SHOT - n, 0.0, 1.0); var e := u * u * (3.0 - 2.0 * u) * 0.6 + u * 0.4; near = 0.2; fresh = true; h_offset = 0.0; v_offset = 0.0; var i: Dictionary = road.info
	match n:
		0: var p := Vector3(i.pagoda[0], i.pagoda[1], i.pagoda[2]); fov = lerpf(40.0, 37.0, e); global_position = p + Vector3(-58.0, lerpf(9.0, 17.0, e), lerpf(-13.0, -4.0, e)); look_at(p + Vector3(0, lerpf(15.0, 17.5, e), -2.0))
		1: var s: float = i.gates[0]; var a := lerpf(s - 74.0, s - 34.0, e); fov = 50.0; global_position = road.at(a, lerpf(-2.6, -0.8, e), lerpf(0.55, 1.5, e)); look_at(road.at(s, 0.0, lerpf(5.5, 7.0, e)))
		_: var f: Array = i.falls[1]; var b := Basis(Vector3.UP, f[3]); var p := Vector3(f[0], f[1], f[2]); fov = 48.0; global_position = p + b * Vector3(lerpf(-23.0, -19.0, e), lerpf(5.0, 6.5, e), lerpf(-14.0, -9.0, e)); look_at(p + b * Vector3(0, lerpf(4.0, 10.5, e), 0))
# Before the start: from beside the front wheel round to behind.
func intro(road: RefCounted, c: RefCounted, u: float) -> void: var e := smoothstep(0.0, 1.0, u); var a := lerpf(0.55, PI, e); var t: Transform3D = c.where(); var b := road.frame(c.s) as Basis; var o := b * Vector3(-sin(a) * lerpf(3.6, 5.9, e), lerpf(0.55, 1.95, e), cos(a) * lerpf(4.4, 5.9, e)); global_position = t.origin + o; near = 0.1; look_at(t.origin + b * Vector3(0, 0.6 + 0.35 * e, 7.0 * smoothstep(0.55, 1.0, e))); fov = lerpf(42.0, 58.0, e); fresh = true
