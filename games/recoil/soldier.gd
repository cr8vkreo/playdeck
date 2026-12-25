extends CharacterBody3D
# The one behind the weapon: how they run, slide, climb and look, and everything the trigger does.
signal did(what: String, more)
const Arsenal := preload("arsenal.gd")
const View := preload("viewmodel.gd")
const Pads := preload("pads.gd")
const Roles := preload("roles.gd")
var role := "own"
func better(what: String, plain := 1.0) -> float: return Roles.perk(role, what, plain) * float(gift.get(what, 1.0))
var tuned := {}; var gift := {}; var spare := {}      # one night only: guns that are worth more, cards, and rounds that run out (empty: they do not)
func what_(g: String) -> Dictionary: return tuned.get(g, Arsenal.ALL[g])
const FALL := 18.0; const JUMP := 6.0; const WALK := 4.6; const RUN := 6.7; const DASH := 7.9; const LOW := 2.5; const TALL := 1.80; const SHORT := 1.12
const EYE := 1.66; const EYE_LOW := 1.02; const EYE_SLIDE := 0.76
var yard: Node3D; var fx: Node3D; var sounds: Node; var o: Dictionary = Pads.blank()
var set_ := {fov = 80, stick = 6, mouse = 6, ads = 85, scope = 85, invert = false, assist = true, bob = 10, auto_run = true, stand_up = true, hold_low = false, toggle_aim = false}
var cam := Camera3D.new(); var view := View.new(); var shape := CollisionShape3D.new(); var form := CapsuleShape3D.new()
var yaw := 0.0; var pitch := 0.0; var eye := EYE; var low := false; var slide := 0.0; var slide_dir := Vector3.ZERO; var slide_rest := 0.0; var rise := false; var run := 0.0; var dash := 0.0; var dash_left := 2.4; var running := false; var dashing := false; var no_run := 0.0
var coyote := 0.0; var want_jump := 0.0; var flying := false; var top_fall := 0.0; var stride := 0.0; var bound := 0.0; var climb := {}; var lean := 0.0
var slots: Array = ["rifle", "pistol"]; var hand := 0; var ammo := {}; var next_slot := -1; var ads := 0.0; var aiming := false; var cool := 0.0; var burst := 0; var since := 9.0; var heat := 0.0; var held_fire := 0.0; var was_empty := false; var enough := false; var cycle_in := -1.0; var idle_empty := 0.0
var punch := Vector2.ZERO; var bank := Vector2.ZERO; var scoped := 0.0; var breath := 4.0; var gasp := 0.0; var clock := 0.0; var turn_time := 0.0; var trace_n := 0; var last_look := Vector2.ZERO; var helped: Node3D; var helped_dir := Vector3.ZERO; var frozen := false; var alone := false
var shots := 0; var hits := 0; var heads := 0; var downs := 0
var luck := RandomNumberGenerator.new()
func id() -> String: return slots[hand]
func gun() -> Dictionary: return what_(slots[hand])
func build() -> void:
	luck.randomize(); form.radius = 0.32; form.height = TALL; shape.shape = form; shape.position.y = TALL * 0.5; add_child(shape); collision_layer = 0; collision_mask = 16 | 32; floor_snap_length = 0.25; floor_max_angle = deg_to_rad(47); motion_mode = CharacterBody3D.MOTION_MODE_GROUNDED
	cam.top_level = true; cam.near = 0.03; cam.far = 1500.0; add_child(cam); cam.add_child(view); view.build(); view.happened.connect(told); for g: String in Arsenal.ORDER: ammo[g] = int(Arsenal.ALL[g].mag)
	for g: String in slots: view.ready_gun(g)
	view.take(id()); cam.fov = _fov(0.0)
func put(at: Vector3, turn: float) -> void:
	hold_ = {}; rush_t = 0.0; want_hit = 0.0; position = at; yaw = turn; pitch = 0.0; velocity = Vector3.ZERO; climb = {}; slide = 0.0; low = false; rise = false; eye = EYE; punch = Vector2.ZERO; bank = Vector2.ZERO; run = 0.0; dash = 0.0; ads = 0.0; aiming = false; scoped = 0.0; _size(TALL); reset_physics_interpolation()
func arm(a: String, b: String) -> void: slots = [a, b]; hand = 0; fill(); view.take(a); view.empty = false; view.play("draw", _draw()); cool = 0.0; cycle_in = -1.0; next_slot = -1
func fill() -> void: for g: String in ammo: ammo[g] = int(what_(g).mag)
func give(g: String) -> void:             # into the hand; what was there goes
	if g == slots[hand]: return
	if g == slots[1 - hand]: slots[1 - hand] = slots[hand]
	slots[hand] = g; ammo[g] = int(what_(g).mag); view.take(g); view.empty = false; view.play("draw", _draw()); cycle_in = -1.0; next_slot = -1; ads = 0.0; scoped = 0.0; cool = 0.0
func _draw() -> float: return 0.62 / float(gun().draw) * better("draw")
func _size(h: float) -> void: form.height = h; shape.position.y = h * 0.5
func roof() -> bool: return low and test_move(global_transform, Vector3(0, TALL - SHORT + 0.02, 0))
func flat() -> Vector3: return Vector3(velocity.x, 0, velocity.z)
func ahead() -> Vector3: return Vector3(-sin(yaw), 0, -cos(yaw))
func aside() -> Vector3: return Vector3(cos(yaw), 0, -sin(yaw))

# ---- one moment
func step(dt: float, wish: Dictionary) -> void:
	o = wish; clock += dt; since += dt; no_run = maxf(0.0, no_run - dt); slide_rest = maxf(0.0, slide_rest - dt); cool = maxf(-0.05, cool - dt)
	look(dt); move(dt); _see(); hands(dt); show_(dt)
func look(dt: float) -> void:
	var zoom := tan(deg_to_rad(_fov(0.0)) * 0.5) / tan(deg_to_rad(cam.fov) * 0.5) if ads > 0.02 else 1.0; var slow := lerpf(1.0, float(set_.scope if gun().get("scope", false) else set_.ads) * 0.01, ads) / maxf(1.0, zoom); var d := Vector2.ZERO
	if not hold_.is_empty(): return
	if o.mouse != Vector2.ZERO: d += Vector2(o.mouse.x, -o.mouse.y) * 0.0145 * float(set_.mouse) * slow
	var l: Vector2 = o.look; var n := l.length(); var help := Vector2.ZERO
	if set_.assist and o.pad: help = assist(dt, l)
	if n > 0.0:
		turn_time = turn_time + dt if n > 0.94 else 0.0; var curve := 0.28 * n + 0.72 * n * n * n; var top := 62.0 + 26.0 * float(set_.stick); if ads < 0.5: top *= 1.0 + 0.45 * smoothstep(0.10, 0.45, turn_time)
		d += l / n * curve * Vector2(top, top * 0.66) * dt * slow * assist_slow
	else: turn_time = 0.0
	if set_.invert: d.y = -d.y
	# what the hand pulls back does not come back twice
	if bank.y > 0.0 and d.y < 0.0: bank.y = maxf(0.0, bank.y + d.y)
	if bank.x * d.x < 0.0: bank.x = move_toward(bank.x, 0.0, absf(d.x))
	d += help; last_look = d
	var k := 1.0 - exp(-30.0 * dt); var up := punch * k; punch -= up; bank += up; d += up
	if since > 0.10: var back := bank * (1.0 - exp(-6.5 * dt)); bank -= back; d -= back * 0.72
	yaw = wrapf(yaw - deg_to_rad(d.x), -PI, PI); pitch = clampf(pitch + deg_to_rad(d.y), deg_to_rad(-85), deg_to_rad(85)); view.looked(clampf(d.x - up.x, -6, 6), clampf(d.y - up.y, -6, 6))
var assist_slow := 1.0
func assist(dt: float, l: Vector2) -> Vector2:      # the crosshair is a little heavier near a target and goes along with it
	var from := cam.global_position; var f := -cam.global_basis.z; var best: Node3D = null; var score := 1.0; assist_slow = 1.0
	for t: Node3D in yard.targets:
		if not t.live or t.kind in ["friend", "paper", "gong"] or t.a < -0.6: continue
		var to: Vector3 = t.middle() - from; var far := to.length(); if far > 85.0 or far < 0.5: continue
		var a := rad_to_deg(f.angle_to(to)); var reach := rad_to_deg(atan((t.size_() * 1.25 + 0.10) / far)) + 0.7; if a / (reach * 2.2) < score: score = a / (reach * 2.2); best = t
	if best == null: helped = null; return Vector2.ZERO
	trace_n += 1; var dir = (best.middle() - from).normalized(); if trace_n % 6 == 0 and yard.trace(from, dir, from.distance_to(best.middle()) - 0.15, true).kind != "": helped = null; return Vector2.ZERO
	assist_slow = lerpf(0.52, 1.0, smoothstep(0.35, 1.0, score)); var out := Vector2.ZERO
	if helped == best and (o.move.length() > 0.1 or l.length() > 0.02): var a0 := atan2(-helped_dir.x, -helped_dir.z); var a1 := atan2(-dir.x, -dir.z); out = Vector2(-rad_to_deg(wrapf(a1 - a0, -PI, PI)), rad_to_deg(asin(clampf(dir.y, -1, 1)) - asin(clampf(helped_dir.y, -1, 1)))) * (0.50 if ads > 0.5 else 0.38) * (1.0 - score * 0.6); out = out.limit_length(120.0 * dt)
	helped = best; helped_dir = dir; return out

func move(dt: float) -> void:
	if not hold_.is_empty(): _grip(dt); return
	if not climb.is_empty(): _climb(dt); return
	var ground := is_on_floor(); var m: Vector2 = o.move; var wishd := ahead() * m.y + aside() * m.x; var it := gun(); var busy: bool = view.clip in ["reload", "empty", "shell", "finish", "finish_empty", "cycle"]
	coyote = 0.10 if ground else maxf(0.0, coyote - dt); want_jump = 0.13 if o.jumped else maxf(0.0, want_jump - dt)
	# running: a stick pushed all the way does it by itself
	var push := m.y > 0.82 and absf(m.x) < 0.62; var may: bool = push and not aiming and no_run <= 0.0 and slide <= 0.0 and not view.clip in BLADE; var asked: bool = o.run or o.dashed or (set_.auto_run and (o.pad or running or dashing))
	if o.dashed and push and not aiming and dash_left > 0.3 and not busy: dashing = true
	if low and may and (o.dashed or o.run) and not roof(): low = false
	running = may and asked and not low and (ground or running); dashing = dashing and running and dash_left > 0.0 and not busy
	dash_left = maxf(0.0, dash_left - dt / better("wind")) if dashing else minf(2.4, dash_left + dt * 0.40)
	run = move_toward(run, 1.0 if running and not busy else 0.0, dt / (0.22 if running else maxf(0.05, float(it.ready)))); dash = move_toward(dash, 1.0 if dashing else 0.0, dt / 0.20)
	# down
	if o.crouched:
		rise = false
		if ground and slide <= 0.0 and flat().length() > 5.4 and slide_rest <= 0.0 and m.y > 0.3: slide = 0.85; slide_dir = flat().normalized(); rise = true; var v := slide_dir * maxf(flat().length() + 1.4, 8.7); velocity.x = v.x; velocity.z = v.z; low = true; dashing = false; running = false; view.landed(0.12); sounds.play("slide", -5.0); did.emit("slide", null)
		elif slide > 0.0:
			slide = 0.0
			if not roof(): low = false
		elif not low: low = true
		elif not roof(): low = false
	elif set_.hold_low and low and not o.crouch and slide <= 0.0 and not roof(): low = false
	# out of a slide they come up by themselves, as soon as nothing is overhead and they still want to go somewhere
	if rise and slide <= 0.0:
		if not low: rise = false
		elif set_.stand_up and m.length() > 0.3 and not (set_.hold_low and o.crouch) and not aiming and not roof(): low = false; rise = false
	# up
	if want_jump > 0.0:
		if _ledge(): return
		if coyote > 0.0 and not (low and roof()): velocity.y = JUMP; want_jump = 0.0; coyote = 0.0; flying = true; low = false; if slide > 0.0: slide = 0.0; slide_rest = 0.25
		if velocity.y == JUMP: sounds.play("step", -9.0, 0.9); view.landed(-0.25); did.emit("jump", null)
	elif not ground and (o.jump and velocity.y < 2.5 or flying and velocity.y < 0.6) and m.y > 0.5 and _ledge(): return
	var fast := WALK
	if m.y < -0.1: fast = 3.9
	elif absf(m.x) > 0.6 and absf(m.y) < 0.6: fast = 4.2
	if dashing: fast = DASH
	elif running: fast = RUN
	if running: fast *= better("run")
	if low: fast = LOW
	fast *= float(it.walk) * lerpf(1.0, float(it.aim_walk), ads); var go := wishd * fast; var v := flat()
	if slide > 0.0:
		slide -= dt; var left := clampf(slide / 0.85, 0, 1); var speed := maxf(v.length() - (3.0 + 9.5 * (1.0 - left)) * dt, 0.0); slide_dir = slide_dir.lerp((slide_dir + wishd * 0.6).normalized(), 1.0 - exp(-2.0 * dt)).normalized(); v = slide_dir * speed
		if luck.randf() < dt * 30.0: fx.puff(position + slide_dir * 0.4, Vector3(0, 0.4, 0) - slide_dir + fx.r3(0.3), 0.6, 0.06, 0.32, 0.0, Color(0.72, 0.64, 0.52, 0.28), 0.0, 2.0)
		if slide <= 0.0 or speed < 2.4: slide = 0.0; slide_rest = 0.30
	elif rush_t > 0.0:
		if lean_to and lean_to.live: var to_: Vector3 = lean_to.position - position; yaw = lerp_angle(yaw, atan2(-to_.x, -to_.z), 1.0 - exp(-16.0 * dt))      # the eyes go along with the blade
		rush_t -= dt; v = rush_v if rush_t > 0.0 else rush_v * 0.12
	else: v = v.lerp(go, 1.0 - exp(-(13.0 if go.length() > 0.1 else 15.0) * dt)) if ground else v.lerp(go, 1.0 - exp(-1.7 * dt)) if go.length() > 0.1 else v
	velocity.x = v.x; velocity.z = v.z; velocity.y -= FALL * dt * 0.5; top_fall = minf(top_fall, velocity.y)
	_size(move_toward(form.height, SHORT if low else TALL, dt * 9.0) if ground or not low else form.height)
	var was := position; var fall := velocity.y; _go(dt); velocity.y -= FALL * dt * 0.5 if not is_on_floor() else 0.0
	if is_on_floor():
		if flying or top_fall < -3.0: var hard := clampf(-minf(fall, top_fall) / 9.0, 0.15, 1.4); view.landed(hard); sounds.play("land", -14.0 + hard * 9.0); did.emit("land", hard); if hard > 1.0: no_run = 0.25
		flying = false; top_fall = 0.0; velocity.y = 0.0
	elif velocity.y < -1.0: flying = true
	var gone := Vector2(position.x - was.x, position.z - was.z).length(); var now := gone / maxf(dt, 0.0001)
	if is_on_floor() and slide <= 0.0 and now > 0.4:
		var before := floorf(stride); stride += gone / lerpf(lerpf(1.35, 0.95, float(low)), lerpf(1.95, 2.25, dash), run); if floorf(stride) != before: sounds.play("step", (-29.0 if better("hush", 0.0) > 0.0 else -21.0) + 6.0 * run + 3.0 * dash - 5.0 * float(low), 0.92 if yard.floor_kind(position) == "dirt" else 1.08, 0.08); did.emit("step", null)
	bound = move_toward(bound, clampf(now / WALK, 0, 1) if is_on_floor() and slide <= 0.0 else 0.0, dt * 5.0)
	if position.y < -4.0: put(yard.home(), 0.0)
func _go(dt: float) -> void:                # the engine moves by its own clock; ours may be capped or slowed
	var f := dt / maxf(get_process_delta_time(), 0.0001); velocity *= f; move_and_slide(); velocity /= maxf(f, 0.0001)
func _ledge() -> bool:                     # something to get over, not too high and with room on top
	if o.move.y < 0.3 or slide > 0.0: return false
	if not spare.is_empty(): var r := PhysicsRayQueryParameters3D.create(position + Vector3(0, 1.3, 0), position + Vector3(0, 1.3, 0) + ahead() * 1.7, 32); if not get_world_3d().direct_space_state.intersect_ray(r).is_empty(): return false      # the night keeps everybody on the pier
	var f := ahead(); var feet := position; var hit := {}
	var up_ := not is_on_floor()
	for y: float in ([-0.30, 0.0, 0.35, 0.75, 1.15] if up_ else [0.35, 0.75, 1.15]): var r: Dictionary = yard.trace(feet + Vector3(0, y, 0), f, (0.95 if up_ else 1.20) + 0.06 * flat().length(), true); if r.kind != "" and r.kind != "none" and absf(r.normal.y) < 0.4: hit = r; break
	if hit.is_empty(): return false
	var deep_ := 0.0; var into := Vector3.ZERO; var down := {kind = "", normal = Vector3.ZERO}
	for deep: float in [0.20, 0.06]:         # a plank wall is thinner than a hand
		into = hit.at + f * deep; down = yard.trace(Vector3(into.x, feet.y + 2.05, into.z), Vector3.DOWN, 1.95, true)
		deep_ = deep; if down.kind != "" and down.normal.y > 0.7 and down.at.y > feet.y + (-0.42 if up_ else 0.2): break
	if down.kind == "" or down.normal.y < 0.7: return false
	var h: float = down.at.y - feet.y; if h < (-0.38 if up_ else 0.25) or h > 1.75: return false
	var over: bool = yard.trace(Vector3(feet.x, down.at.y + 0.35, feet.z), f, Vector2(into.x - feet.x, into.z - feet.z).length() + 0.35, true).kind != ""; if over: return false
	# is it a thin wall? then go down the other side
	var past: Vector3 = hit.at + f * 0.75; var beyond: Dictionary = yard.trace(Vector3(past.x, down.at.y + 0.3, past.z), Vector3.DOWN, 4.0, true); var thin: bool = beyond.kind != "" and beyond.at.y < down.at.y - 0.4 and yard.trace(Vector3(feet.x, down.at.y + 0.35, feet.z), f, 1.7, true).kind == ""
	climb = {t = 0.0, long = 0.38 + 0.20 * maxf(h, 0.0), a = feet, b = Vector3(into.x, down.at.y + 0.02, into.z), out = f * (4.2 if thin else 2.0), high = h, thin = thin, spent = Vector3(past.x, down.at.y + 0.02, past.z)}; velocity = Vector3.ZERO; want_jump = 0.0; low = false; slide = 0.0; aiming = false; dashing = false; running = false; sounds.play("cloth", -7.0); sounds.play("step", -10.0, 0.8); did.emit("climb", h)
	climb.edge = into - f * (deep_ - 0.05) + aside() * -0.36; climb.edge.y = down.at.y; if view.clip in ["", "inspect", "cycle", "draw"]: view.play("vault", 0.62 / climb.long)
	return true
func in_view(w: Vector3) -> Vector3:      # a place in the world as the hands see it, who are drawn through a lens of their own
	var p: Vector3 = cam.global_transform.affine_inverse() * w; var k: float = tan(deg_to_rad(view.fov) * 0.5) / tan(deg_to_rad(cam.fov) * 0.5); return Vector3(p.x * k, p.y * k, p.z)
func _climb(dt: float) -> void:
	climb.t += dt; var u := clampf(climb.t / climb.long, 0, 1); var a: Vector3 = climb.a; var b: Vector3 = climb.spent if climb.thin else climb.b; var y := smoothstep(0.10, 0.70, u); var x := smoothstep(0.34, 1.0, u); var near_ := smoothstep(0.0, 0.26, u) * maxf(0.0, 1.0 - 0.74 / maxf(0.46, Vector2(climb.edge.x - a.x, climb.edge.z - a.z).length())); x = maxf(x, near_ * 0.62); position = Vector3(lerpf(a.x, b.x, x), lerpf(a.y, b.y, y) + (0.10 * sin(u * PI)), lerpf(a.z, b.z, x)); _size(SHORT); run = move_toward(run, 1.0, dt * 6.0); dash = move_toward(dash, 0.0, dt * 6.0); bound = move_toward(bound, 0.0, dt * 6.0)
	if u >= 1.0: velocity = climb.out; climb = {}; flying = false; top_fall = 0.0; view.landed(0.35); low = test_move(global_transform, Vector3(0, 0.6, 0)); if not low: _size(TALL)

# ---- the hands
func loading() -> bool: return view.clip in ["reload", "empty", "shell", "finish", "finish_empty"]
func free_to_fire() -> bool:
	match view.clip:
		"", "inspect": return true
		"slash": return view.at >= 0.50
		"stab": return view.at >= 0.66
		"vault": return view.at >= 0.55
		"draw": return view.at >= 0.60
		"finish": return view.at > 0.24
		"reload", "empty": return view.script_.has("add") and view.at > float(view.script_.add) + 0.38
	return false
func hands(dt: float) -> void:
	var it := gun(); var g := id()
	if o.slot >= 0 and o.slot != hand or o.swapped: swap(1 - hand)
	if o.hit: want_hit = 0.20
	want_hit -= dt; if want_hit > 0.0 and climb.is_empty() and hold_.is_empty() and view.clip in ["", "inspect", "reload", "empty", "shell", "draw", "cycle", "finish", "finish_empty"]: blade()
	if o.reloaded: did.emit("use", null)
	if o.show and view.clip == "" and not aiming: view.play("inspect")
	# aim
	var may: bool = climb.is_empty() and view.clip not in ["away", "melee", "takedown", "plant"] and not (view.clip in ["slash", "stab"] and view.at < 0.42) and hold_.is_empty() and not (view.clip == "draw" and view.at < 0.35) and not (it.get("scope", false) and (loading() or view.clip == "cycle" and view.at > 0.10)); if set_.toggle_aim and not o.pad: if o.aim and not _aim_was: _aim_on = not _aim_on
	_aim_was = o.aim; aiming = may and (_aim_on if set_.toggle_aim and not o.pad else bool(o.aim)); if aiming: running = false; dashing = false; if view.clip == "inspect": view.stop()
	ads = move_toward(ads, 1.0 if aiming and run < 0.6 else 0.0, dt / (float(it.ads) * (1.0 if aiming else 0.8)))
	# trigger
	held_fire = held_fire - dt if held_fire > 0.0 else 0.0; if o.fired: held_fire = 0.16
	var wants: bool = o.fire if it.auto else held_fire > 0.0; if wants or o.fire: no_run = maxf(no_run, 0.28)
	if g == "shotgun" and view.clip in ["reload", "shell"] and o.fired and ammo[g] > 0: enough = true
	if cycle_in > 0.0: cycle_in -= dt; if cycle_in <= 0.0: cycle_in = -1.0; if view.clip in ["", "inspect"]: view.play("cycle")
	var fired := false
	while wants and cool <= 0.0 and climb.is_empty() and run < 0.15 and cycle_in < 0.0 and free_to_fire():
		if ammo[g] <= 0:
			if o.fired or held_fire > 0.0: sounds.play("dry", -4.0); held_fire = 0.0; cool = 0.12; reload()
			break
		fire(); fired = true; cool += 60.0 / float(it.rate); held_fire = 0.0; if not it.auto: break
	if not fired and since > 0.16: burst = 0
	if not wants: cool = maxf(cool, 0.0)
	if o.reloaded and not alone: reload()
	idle_empty = idle_empty + dt if ammo[g] <= 0 and view.clip == "" else 0.0; if idle_empty > 0.28: reload()
	heat = maxf(0.0, heat - dt * 4.2); view.trigger = move_toward(view.trigger, 1.0 if o.fire and free_to_fire() else 0.0, dt / 0.04)
	# breath
	if it.get("scope", false) and ads > 0.95 and o.run and gasp <= 0.0 and breath > 0.0:
		breath -= dt / better("breath")
		if breath <= 0.0: gasp = 2.0
	elif gasp > 0.0: gasp -= dt; breath = minf(4.0, breath + dt * 1.2)
	else: breath = minf(4.0, breath + dt * 1.2)
var _aim_was := false; var _aim_on := false
func reload() -> void:
	var g := id(); if spare.get(g, 1) <= 0: return
	if ammo[g] >= int(gun().mag) or loading() or view.clip in ["away", "melee", "cycle", "slash", "stab", "takedown", "plant"] or cycle_in > 0.0: return
	was_empty = ammo[g] <= 0; enough = false; view.play("empty" if was_empty and Arsenal.CLIPS[g].has("empty") else "reload", better("load")); did.emit("reload", was_empty)
func swap(to: int) -> void:
	if to == hand and view.clip != "away" or slots[0] == slots[1]: return
	next_slot = to; cycle_in = -1.0; if view.clip != "away": view.play("away")
func told(what: String, more: Variant) -> void:      # the hands say how far they are
	var g := id()
	match what:
		"play": sounds.hand(more)
		"add":
			var want := int(gun().mag) - int(ammo[g]) if g != "shotgun" else mini(1, int(gun().mag) - int(ammo[g])); if spare.has(g): want = mini(want, spare[g]); spare[g] -= want
			ammo[g] += want; if g != "shotgun" and not was_empty: view.empty = false
		"close": view.empty = false; if g == "smg" or g == "rifle" or g == "pistol": pass
		"eject": fx.case_out(gun().case, velocity * 0.9)
		"drop": var m: Node3D = view.gun.parts.mag; fx.mag_out(m.mesh, view.gun.transform * m.transform, view.gun.paint, velocity * 0.6)
		"hit": bash()
		"next": if more == "shell" and (ammo[g] >= int(gun().mag) or enough or spare.get(g, 1) <= 0): view.play("finish_empty" if was_empty else "finish")
		"done":
			if more == "away" and next_slot >= 0: hand = next_slot; next_slot = -1; view.take(id()); view.empty = ammo[id()] <= 0 and id() in ["rifle", "pistol"]; view.play("draw", _draw()); ads = 0.0; heat = 0.0; did.emit("swap", null)
			elif more in ["finish_empty", "reload", "empty"]: view.empty = false
func spread() -> float:                   # degrees, from the middle to the edge
	var it := gun(); var s: float = it.spread; var v := flat().length(); s *= 1.0 + 0.55 * clampf(v / WALK, 0, 1.6) + (0.9 if not is_on_floor() else 0.0) - (0.28 if low and slide <= 0.0 else 0.0); s += heat * float(it.spread) * 0.55; return s * (1.0 - smoothstep(0.55, 1.0, ads)) + 0.02
func fire() -> void:
	var it := gun(); var g := id(); if view.clip != "": view.stop()
	ammo[g] -= 1; shots += 1; since = 0.0; var i := burst; burst += 1; view.shot(1.0); view.empty = ammo[g] <= 0 and g in ["rifle", "pistol"]; sounds.shot(g, ammo[g] if it.auto else 99); fx.fired(it.flash, scoped > 0.5)
	if g in ["shotgun", "sniper"]: cycle_in = 0.13 if ammo[g] > 0 else -1.0
	else: fx.case_out(it.case, velocity * 0.9)
	var from := cam.global_position; var aim := -cam.global_basis.z; var wide := spread(); var pellets: int = it.get("pellets", 1); var best := {}; var any := false; var kills := 0
	for k in pellets:
		var a := luck.randf() * TAU; var r := deg_to_rad(wide * sqrt(luck.randf())) if pellets == 1 else 0.0
		if pellets > 1: r = deg_to_rad(lerpf(2.1, 1.35, ads) * (0.25 if k == 0 else 0.75 + 0.35 * luck.randf())); a = TAU * k / (pellets - 1) + luck.randf() * 0.4
		var dir := (aim + (cam.global_basis.x * cos(a) + cam.global_basis.y * sin(a)) * tan(r)).normalized(); var h: Dictionary = yard.trace(from, dir)
		if h.kind != "" and h.kind != "none": fx.struck(h, dir)
		if k == 0 and (not it.auto or i % 3 == 0) and scoped < 0.5: fx.tracer(h.at)
		if h.target:
			any = true; var res := land(h, dir, it, pellets)
			if res.killed: kills += 1; best = res
		elif k < 3 and h.kind != "": sounds.at({stone = "dirt", dirt = "dirt", bag = "dirt", wood = "wood", steel = "steel"}.get(h.kind, "dirt"), h.at, from, -9.0 if h.kind != "steel" else -8.0, 1.2 if h.kind == "stone" else 1.0)
	if any: hits += 1
	var c: Array = it.climb; var d: Array = it.drift; var steady := lerpf(1.0, 0.86, ads) * (0.85 if low else 1.0); punch += Vector2(d[i % d.size()] * float(it.side) * 1.7 + luck.randf_range(-0.12, 0.12) * float(it.side), c[mini(i, c.size() - 1)] * float(it.view)) * steady; heat = minf(1.6, heat + (0.34 if it.auto else 0.8)); did.emit("shot", g)
func land(h: Dictionary, dir: Vector3, it: Dictionary, pellets := 1) -> Dictionary:
	var far: float = h.d; var r: Array = it.range; var dam: Array = it.damage; var x: float = dam[0] if far <= r[0] else lerpf(dam[0], dam[1], clampf((far - r[0]) / maxf(1.0, (r[1] - r[0]) * 0.35), 0, 1)) if far <= r[1] else dam[2]; if h.head: x *= float(it.head)
	var t: Node3D = h.target; var res: Dictionary = t.hit(x, h, dir); res.merge({head = h.head, far = far, kind = t.kind, target = t, at = h.at, damage = x}, true); if h.head and res.live: heads += 1
	if res.killed and t.kind in ["foe", "soldier"]: downs += 1
	sounds.at({steel = "steel", wood = "wood", paper = "wood", flesh = "flesh"}[h.kind], h.at, cam.global_position, -3.0 if h.kind == "steel" else -10.0, 1.0 if t.kind != "plate" else 1.35); did.emit("hit", res); return res
func bash() -> void:
	var from := cam.global_position; var dir := -cam.global_basis.z; var h: Dictionary = yard.trace(from, dir, 2.3)
	if lean_to and view.clip == "stab" and lean_to.live and h.get("target") != lean_to: var to_: Vector3 = lean_to.middle() - from; if to_.length() < 2.0: var q: Dictionary = yard.trace(from, to_.normalized(), 2.2); if q.get("target") == lean_to: h = q; dir = to_.normalized()      # whoever the step went towards
	if h.target == null: for a: float in [-0.25, 0.25]: var q: Dictionary = yard.trace(from, dir.rotated(Vector3.UP, a), 2.2); if q.target: h = q; break
	if h.target: var soft: bool = h.kind == "flesh"; sounds.play("stab" if soft else "butt", 0.0 if soft else -3.0); fx.struck(h, dir); punch += Vector2(0.6, -0.8); h["with"] = "knife"; var res: Dictionary = h.target.hit(135.0, h, dir); if res.killed and h.target.kind in ["foe", "soldier"]: downs += 1
	if h.target: did.emit("hit", {killed = not h.target.up, live = true, points = 0, head = false, far = h.d, kind = h.target.kind, target = h.target, at = h.at, damage = 135.0, bash = true})
	elif h.kind != "" and h.kind != "none" and h.d < 1.5: sounds.play({steel = "steel", wood = "wood"}.get(h.kind, "butt"), -7.0, 1.3); fx.struck(h, dir)
# ---- the knife. Nobody near: a cut through the air. Somebody in front: a step in and a stab. Somebody who has not seen him,
# from behind: the left hand takes hold, and it is over without a sound.
const BLADE := ["melee", "slash", "stab", "takedown", "plant"]
var want_hit := 0.0; var rush_t := 0.0; var rush_v := Vector3.ZERO; var hold_ := {}; var quiet := 0
func in_front(far: float, wide: float) -> Node3D:
	var best: Node3D = null; var score := INF; var f := ahead()
	for t: Node3D in yard.targets:
		if not t.live or not t.up or t.kind != "soldier" or t.war.friends(t.war.me, t) or not t.held.is_empty(): continue
		var d: Vector3 = t.position - position; var up_ := absf(d.y); d.y = 0.0; var n := d.length(); if n > far or up_ > 1.1 or n > 0.3 and f.angle_to(d) > wide or n + f.angle_to(d) > score: continue
		if yard.trace(cam.global_position, (t.middle() - cam.global_position).normalized(), n - 0.2, true).kind != "" and n > 0.6: continue
		score = n + f.angle_to(d); best = t
	return best
func from_behind() -> Node3D:            # the one who could be taken without a sound right now
	if not is_on_floor() or slide > 0.0: return null
	var t := in_front(2.1, 0.75); if t == null or not t.unaware(t.war.me): return null
	var to: Vector3 = t.position - position; to.y = 0.0; return t if t.aim().slide(Vector3.UP).normalized().dot(to.normalized()) > 0.35 else null
func blade() -> void:
	want_hit = 0.0; no_run = 0.4; heat = 0.0; cycle_in = -1.0; burst = 0; var t := from_behind()
	if t: hold_ = {who = t, t = 0.0, from = position, yaw = yaw, pitch = pitch, turn = t.yaw, killed = false}; t.grab(t.war.me); t.war.me.safe = 1.1; velocity = Vector3.ZERO; low = false; aiming = false; ads = 0.0; running = false; dashing = false; view.play("takedown"); did.emit("grab", t); return
	t = in_front(3.1, 0.6)
	if t: view.play("stab"); var d: Vector3 = t.position - position; d.y = 0.0; rush_t = 0.13; rush_v = d.normalized() * clampf((d.length() - 0.95) / 0.13, 0.0, 14.0); lean_to = t
	else: lean_to = null; view.play("slash"); velocity += ahead() * 1.4 if is_on_floor() else Vector3.ZERO
var lean_to: Node3D
func _grip(dt: float) -> void:            # both of them go down together, he is never let go before the ground
	var who: Node3D = hold_.who; hold_.t += dt; var t: float = hold_.t; var f := Vector3(-sin(hold_.turn), 0, -cos(hold_.turn)); if t < 1.05: hold_.at = who.position - f * 0.60
	var goal: Vector3 = hold_.at; goal.y = position.y; var u := smoothstep(0.0, 0.30, t); var to: Vector3 = (hold_.from as Vector3).lerp(goal, u); velocity = (to - position) / maxf(dt, 0.001); velocity = velocity.limit_length(7.0); velocity.y = -2.0; _go(dt); velocity = Vector3.ZERO
	yaw = lerp_angle(hold_.yaw, hold_.turn, u); pitch = lerpf(hold_.pitch, deg_to_rad(-7.0), u); eye = lerpf(eye, EYE - 0.42 * smoothstep(0.7, 1.25, t) * (1.0 - smoothstep(1.6, 2.2, t)), 1.0 - exp(-dt * 14.0)); bound = move_toward(bound, 0.0, dt * 6.0); run = move_toward(run, 0.0, dt * 6.0); dash = 0.0
	if t >= 0.46 and not hold_.killed: hold_.killed = true; quiet += 1; downs += 1; sounds.play("stab", -5.0, 0.95); fx.struck({at = who.eyes() - Vector3(0, 0.22, 0) - f * 0.02 + aside() * 0.10, normal = aside(), kind = "flesh", target = null, d = 0.6}, -aside()); did.emit("hit", {killed = true, live = true, points = 0, head = false, far = 0.6, kind = "soldier", target = who, at = who.chest(), damage = 200.0, bash = true, quiet = true})
	if t >= 1.75 or view.clip != "takedown": hold_ = {}; no_run = 0.0; pitch = pitch

# ---- what the eye gets
func _fov(a: float) -> float:            # the setting is the width of a 16:9 picture
	var v := tan(deg_to_rad(float(set_.fov)) * 0.5) * 9.0 / 16.0; var it := gun(); var z: float = it.zoom; if it.get("scope", false): z = float(it.zoom) if scoped > 0.5 else 1.0 + 0.25 * a
	elif a <= 0.0: z = 1.0
	return rad_to_deg(2.0 * atan(v / (lerpf(1.0, z, a) if not it.get("scope", false) else z)))
var _nod := Vector3.ZERO; var jolt := Vector3.ZERO      # jolt: what the ground does to the picture, degrees
func _see() -> void:                     # before the trigger too: a shot goes where the picture of this very moment points
	cam.global_transform = Transform3D(Basis.from_euler(Vector3(pitch + deg_to_rad(_nod.x + jolt.x), yaw + deg_to_rad(_nod.y + jolt.y), deg_to_rad(_nod.z + jolt.z))), position + Vector3(0, eye - absf(sin(stride * PI)) * 0.028 * bound * float(set_.bob) * 0.1 * lerpf(1.0, 0.3, ads), 0))
func show_(dt: float) -> void:
	var it := gun(); var goal := EYE_SLIDE if slide > 0.0 else clampf(climb.edge.y + 0.40 - position.y, 0.86, EYE) if not climb.is_empty() else EYE_LOW if low else EYE; eye = lerpf(eye, goal, 1.0 - exp(-(16.0 if slide > 0.0 or not climb.is_empty() else 12.0) * dt)); var v := flat(); var side := v.dot(aside()) / WALK; lean = lerpf(lean, clampf(side, -1, 1), 1.0 - exp(-8.0 * dt)); if it.get("scope", false): scoped = 1.0 if ads > 0.93 else 0.0
	else: scoped = 0.0
	view.ads = ads; var hold: bool = loading() or view.clip in ["melee", "draw", "cycle", "inspect", "slash", "stab", "takedown", "plant", "vault"]; view.run = move_toward(view.run, 0.0 if hold and climb.is_empty() else run, dt * 7.0); view.dash = move_toward(view.dash, 0.0 if hold else dash, dt * 7.0); view.low = move_toward(view.low, 1.0 if low else 0.0, dt * 6.0); view.glide = move_toward(view.glide, 1.0 if slide > 0.0 else 0.0, dt * 7.0); view.stride = stride; view.pace = bound; view.strafe = lean; view.fall = velocity.y if not is_on_floor() else 0.0; view.hidden_scope = scoped; view.lean_on = in_view(climb.edge) if not climb.is_empty() else view.lean_on; view.step(dt)
	if view.clip == "inspect" and (run > 0.3 or o.fire): view.stop()
	var c: Vector3 = view.cam * float(set_.bob) * 0.1; var sway := Vector2.ZERO
	if scoped > 0.5: var calm := 0.05 if o.run and gasp <= 0.0 and breath > 0.0 else 1.5 if gasp > 0.0 else 0.40; _calm = lerpf(_calm, calm, 1.0 - exp(-7.0 * dt)); sway = Vector2(sin(clock * 1.13) * 0.55 + sin(clock * 2.31) * 0.22, sin(clock * 1.71 + 1.0) * 0.45 + sin(clock * 0.77) * 0.3) * _calm * (0.6 if low else 1.0)
	var over := 0.0; if not climb.is_empty(): var u := clampf(climb.t / climb.long, 0, 1); over = smoothstep(0.0, 0.25, u) * (1.0 - smoothstep(0.45, 1.0, u))
	_nod = Vector3(c.x + sway.y - over * 15.0, c.y + sway.x, c.z + over * 3.5); _see(); cam.fov = lerpf(cam.fov, _fov(smoothstep(0, 1, ads)) * (1.0 + 0.035 * run + 0.03 * dash + 0.05 * view.glide), 1.0 - exp(-24.0 * dt)) if scoped < 0.5 else _fov(1.0)
var _calm := 1.0
