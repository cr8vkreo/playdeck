extends RefCounted
const Body := preload("body.gd")
# One car, and how it drives: two axles of tyres that can each only do so much, weight that moves to the end you ask most of, an engine with gears,
# and bodywork that is solid. It lives in road terms: s along, d to the right. turned = the nose against the road's direction, u and w = speed ahead and to
# the right, r = how fast it turns. v, psi and slip are the same thing told the other way: how fast, which way it travels, how far the nose is off that.
# Everybody uses this: you, the rivals and the police. Forces are per kilogram.
const G := 18.0          # in the air
const GRAV := 9.81
const A := 1.24; const B := 1.36; const L := 2.60; const TALL := 0.50; const INERTIA := 1.62; const LONG := 2.18; const WIDE := 0.93
const PEAK := 0.125      # the slip angle at which a tyre holds best, about seven degrees
const FIRM := 0.088      # the back tyres are stiffer: they hold with less of an angle, so that the tail follows instead of swinging out
const BACK := 0.84      # set up for sliding: harder tyres at the back
const KEEN := 0.085      # and how much faster or slower than the road it wants to turn for its best pull
const GEARS := [0.235, 0.375, 0.525, 0.68, 0.84, 1.03]          # what each gear reaches, as a part of the top speed
const SPECS := {          # kg, horsepower, top speed m/s, grip, what the air presses down, share of the engine on the front wheels, how willing the tail is
	vesper = {kg = 1360.0, hp = 385.0, top = 78.0, grip = 1.30, press = 0.00011, front = 0.0, loose = 0.0, nitro = 1.0, line = "Balanced. Goes where you point it"},
	mako = {kg = 1490.0, hp = 455.0, top = 84.0, grip = 1.27, press = 0.00011, front = 0.0, loose = 0.01, nitro = 0.95, line = "Long legs. Fastest on the straights"},
	bruiser = {kg = 1710.0, hp = 520.0, top = 79.0, grip = 1.24, press = 0.00008, front = 0.0, loose = 0.035, nitro = 1.05, line = "All torque. Watch the back wheels"},
	wasp = {kg = 960.0, hp = 250.0, top = 71.0, grip = 1.39, press = 0.00011, front = 0.0, loose = 0.005, nitro = 1.05, line = "Light. Brakes late, sticks in the bends"},
	halo = {kg = 1280.0, hp = 430.0, top = 85.0, grip = 1.29, press = 0.00019, front = 0.38, loose = -0.01, nitro = 0.85, line = "Four driven wheels and a lot of wing"},
	comet = {kg = 1470.0, hp = 445.0, top = 80.0, grip = 1.27, press = 0.00007, front = 0.0, loose = 0.03, nitro = 1.05, line = "Fifty years old and still in a hurry"},
	baron = {kg = 1290.0, hp = 360.0, top = 78.0, grip = 1.34, press = 0.00012, front = 0.0, loose = 0.012, nitro = 1.0, line = "Four doors, one idea: the next bend"},
	rogue = {kg = 1370.0, hp = 490.0, top = 84.0, grip = 1.33, press = 0.00014, front = 0.30, loose = 0.0, nitro = 1.0, line = "Pulls out of wet corners like dry ones"},
	onyx = {kg = 1190.0, hp = 610.0, top = 89.0, grip = 1.38, press = 0.00020, front = 0.0, loose = 0.01, nitro = 1.0, line = "The last word. Hold on to it"},
	kite = {kg = 960.0, hp = 255.0, top = 72.0, grip = 1.30, press = 0.00008, front = 0.0, loose = 0.045, nitro = 1.05, line = "Light, simple, sideways. The mountain taught it"},
	heron = {kg = 1240.0, hp = 390.0, top = 81.0, grip = 1.34, press = 0.00011, front = 0.0, loose = 0.022, nitro = 1.0, line = "Sings to the red line and turns on a coin"},
	ronin = {kg = 1310.0, hp = 370.0, top = 77.0, grip = 1.36, press = 0.00013, front = 0.42, loose = 0.004, nitro = 1.0, line = "Four driven wheels. Any road, any weather"},
	kaito = {kg = 1480.0, hp = 540.0, top = 86.0, grip = 1.30, press = 0.00013, front = 0.0, loose = 0.025, nitro = 1.05, line = "Waits, breathes in, and then it is gone"},
	regent = {kg = 1980.0, hp = 560.0, top = 81.0, grip = 1.25, press = 0.00008, front = 0.0, loose = 0.012, nitro = 0.95, line = "Two tons of quiet. Nobody sees it coming"},
	cassius = {kg = 1840.0, hp = 610.0, top = 85.0, grip = 1.27, press = 0.00009, front = 0.0, loose = 0.022, nitro = 0.95, line = "Twelve cylinders and all the time in the world"},
	mammoth = {kg = 2180.0, hp = 640.0, top = 77.0, grip = 1.25, press = 0.00007, front = 0.42, loose = 0.0, nitro = 1.1, line = "Heavier than everything it meets"},
	lumen = {kg = 1560.0, hp = 760.0, top = 91.0, grip = 1.36, press = 0.00018, front = 0.30, loose = 0.006, nitro = 0.9, line = "Costs more than the street you drive it on"}}
var road: RefCounted; var spec: Dictionary; var name := ""; var who := "rival"          # me, rival, cop
var s := 0.0; var d := 0.0; var v := 0.0; var psi := 0.0; var slip := 0.0; var y := 0.0; var vy := 0.0; var air := false; var airtime := 0.0
var sharp := 0.0          # 1 = the player's car: answers at once and leans on its tyres in a bend, so that a bend needs no drift
var turned := 0.0; var u := 0.0; var w := 0.0; var r := 0.0; var said_v := 0.0; var said_p := 0.0; var said_s := 0.0; var fresh_ := true
var gear := 1; var rpm := 0.2; var shifting := 0.0; var manual := false; var kf := 0.0; var kr := 0.0; var delta := 0.0; var ax := 0.0; var ay := 0.0; var weigh := 1.0; var stop := 0.0; var hand := false; var back_for := 0.0
var loose := 0.0; var skid := 0.0; var skid_rear := true; var sing := 0.0; var abs_ := true; var abs_on := 0.0; var tcs := 1; var tcs_on := 0.0; var calm_ := 0; var follow := 0.0; var brakes := false; var wet := 1.0; var gutter := 0.0; var want_v := 999.0; var fine := 2; var solid_only := false; var lost_for := 0.0; var wrong := 0.0
var was_s := 0.0; var x := 0.0; var drifting := 0; var drift_t := 0.0; var nitro := 0.35; var burn := 0; var assist := 0.75; var pace := 1.0; var help := 1.0; var fuel := true
var spin := 0.0; var spin_to := 0.0; var roll := 0.0; var roll_to := 0.0; var lap := 0; var total := 0.0; var done := false; var time := 0.0; var laps_t: Array = []; var lap_from := 0.0
var wrecked := 0.0; var ghost := 0.0; var flat := 0.0; var shoved := 0.0; var shover: RefCounted; var crash := {}; var grade := 0.0; var brake := false; var gas := 0.0; var was_hand := false; var frozen := false
var tip := Vector2.ZERO; var dry: Array = []; var dry_t := 0.0; var last_d := 0.0          # out in the open: how the ground leans, and where it last stood on dry land
var up := Vector3.UP; var body := Vector3.ZERO; var bodyv := Vector3.ZERO; var bump := 0.0; var news: Array = []; var scrape := 0.0; var leave := 0.0; var touched := 0.0; var gy := 0.0; var vgy := 0.0; var place := 1; var hang := 1.0; var stunts := 0; var tow := 0.0; var tough := 1.0
var slide := false; var hands := 0.0; var way_ := 0; var rate := 0.0; var push_ := 0.0; var clutch := 0.0; var aim_ := 0.0; var glide := 1.0; var short_ := 1.0; var kicked := false          # set up for sliding: how much the hands do by themselves, which way it slides, how fast its path turns, what the back holds
var shell: RefCounted; var marks: Array = []; var info := {}; var hurt := 0.0; var spent := false          # the wreck it is, what was hit where, its measures, how much of it is broken (1 = finished)
func put(r_: RefCounted, at: float, side: float, speed := 0.0) -> void:
	road = r_; s = at; was_s = road.lap(at); d = side; turned = 0.0; u = speed; w = 0.0; r = 0.0; x = 0.0; drifting = 0; air = false; vy = 0.0; spin = 0.0; roll = 0.0; spin_to = 0.0; roll_to = 0.0; y = floor_(); gy = y; vgy = 0.0; up = road.frame(s, d).y; kf = 0.0; kr = 0.0; delta = 0.0; ax = 0.0; ay = 0.0; weigh = 1.0; skid = 0.0; sing = 0.0; shifting = 0.0; back_for = 0.0; lost_for = 0.0
	gear = 1; while gear < 6 and speed > GEARS[gear - 1] * spec.top * 0.92: gear += 1
	tell_()
func say(what: String, much: Variant = 0.0) -> void: news.append([what, much])
func floor_() -> float: return road.at(s, d).y
# The three numbers everybody else reads. If somebody changes them from outside, the car takes that over.
func tell_() -> void: v = sqrt(u * u + w * w); var b := atan2(w, maxf(u, 0.0) if u > -1.0 else u) if v > 3.0 else 0.0; psi = turned + b; slip = -b; said_v = v; said_p = psi; said_s = slip
func hear_() -> void:
	if psi != said_p or slip != said_s: turned = psi + slip; u = v * cos(slip); w = -v * sin(slip)
	elif v != said_v:
		if said_v > 0.2: var f := v / said_v; u *= f; w *= f; r *= minf(f, 1.0)
		else: u = v; w = 0.0
func most(at_v: float) -> float: return spec.grip * help * wet * (GRAV + spec.press * at_v * at_v * GRAV)          # what the tyres can do sideways at this speed
static func hold(q: float) -> float: return q * (1.5 - 0.5 * q * q) if q < 1.0 else 0.80 + 0.20 * exp(-(q - 1.0) * 0.9)          # a tyre: more and more, then a little less, never nothing
static func unhold(f: float) -> float: return 2.0 * sin(asin(clampf(f, -1.0, 1.0)) / 3.0)
func step(dt: float, wish: Dictionary) -> void:
	if wrecked > 0.0: tumble(dt); return
	hear_(); ghost = maxf(0.0, ghost - dt); flat = maxf(0.0, flat - dt); shoved = maxf(0.0, shoved - dt); scrape = maxf(0.0, scrape - dt * 6.0); touched = maxf(0.0, touched - dt); var before := was_s
	gas = wish.gas; stop = wish.get("stop", 1.0 if wish.brake else 0.0); hand = wish.get("hand", false); brake = stop > 0.04 or hand; var tapped := (hand or stop > 0.5) and not was_hand; was_hand = hand or stop > 0.5
	if frozen: gas = 0.0; stop = 1.0
	if road.wide: tip = road.tilt(s, d)
	var to: float = clampf(wish.x + (follow if not road.wide else 0.0) * (road.bend(s + v * 0.25, d) * v * v / most(v) - psi * 1.6) * (1.0 - absf(wish.x)) if follow > 0.0 and v > 8.0 else wish.x, -1.0, 1.0); x = move_toward(x, to, dt * (lerpf(7.0, 3.6, clampf(v / 60.0, 0.0, 1.0)) if absf(to) > absf(x) and to * x >= 0.0 else 9.0))
	if brakes and v > want_v * 1.02 and v > 12.0: stop = maxf(stop, clampf((v - want_v) * 0.22, 0.0, 1.0)); gas = minf(gas, 0.2)
	if manual: gear = clampi(gear + int(wish.get("shift", 0)), 1, 6) if gear > 0 else gear; if int(wish.get("shift", 0)) != 0: shifting = 0.10
	burn = 0 if nitro <= 0.0 or done or frozen or flat > 0.0 or not fuel else int(wish.boost)
	if burn > 0: nitro = maxf(0.0, nitro - dt * (0.17 if burn == 1 else 0.36) / spec.get("tank", 1.0)); if nitro <= 0.0: say("empty")
	if sharp > 0.0 and (not slide or lent): borrow(dt, wish.x)
	if slide and not lent: kick(dt, int(wish.boost) > 0)
	if slide and hand and whirl <= 0.0 and v > 12.0 and absf(wish.x) > 0.8 and wish.x * slip > 0.0 and absf(slip) > 0.55: round_for += dt; if round_for > (0.35 if lent else 0.60): round_for = 0.0; own = true; whirl_round(signf(wish.x))
	elif not hand or absf(wish.x) < 0.6: round_for = 0.0
	if air:
		fly(dt, tapped, wish.x); var way: Vector2 = road.flow(s, d); var along := (u * cos(turned) - w * sin(turned)) / maxf(0.35, way.y); s += along * dt; d += (u * sin(turned) + w * cos(turned)) * dt; turned += (r * 0.2 - way.x * along) * dt; hop(); walls()
	elif whirl > 0.0: whirling(dt)
	else:
		var h := dt / fine
		if slide: feather(dt)
		for i in fine: roll_on(h)
	height(dt); turned = wrapf(turned, -PI, PI); tell_(); s = road.lap(s); total += road.gap(before, s); was_s = s; sideways(dt); pose(dt)
	wrong = wrong + dt if not road.wide and who == "me" and (absf(turned) > 1.75 and v < (45.0 if not slide else 6.0) or absf(turned) > 1.0 and v < 5.0 and gas > 0.2) and whirl <= 0.0 and gear > 0 and absf(r) < 1.2 and not frozen and not air else 0.0
	if wrong > 1.1 and (sharp <= 0.0 or slide and not lent): wrong = 0.0; back(); return          # turned round: nobody has to turn the car by hand
	lost_for = lost_for + dt if (u * cos(turned) < -2.0 or v < 1.5 and gas > 0.3) and not frozen else 0.0
# Something slippery under all four wheels: once right round, still going where it was going, wheels locked and screaming, and out of it facing the right way.
var whirl := 0.0; var whirl_from := 0.0; var whirl_way := 1.0
func whirl_round(way: float) -> void:
	if whirl > 0.0 or air or wrecked > 0.0: return
	whirl = 0.0001; whirl_from = turned; whirl_way = way if way != 0.0 else 1.0
func let_go() -> void: whirl = 0.0; own = false
func whirling(dt: float) -> void:
	var c := cos(turned); var n := sin(turned); var a := u * c - w * n; var o := u * n + w * c; var long_ := clampf(0.95 + v * 0.013, 1.1, 1.75) if not own else 1.5; whirl += dt / long_
	if own and whirl < 0.22 and not hand: let_go(); return          # changed your mind: it is an ordinary slide again
	a = move_toward(a, 9.0 if a > 9.0 else a, dt * (9.5 if not own else 3.6)); o *= 1.0 - dt * 1.3; if own: o += x * 5.0 * dt
	var q := minf(whirl, 1.0); var e := q * (2.0 - q) * 0.6 + smoothstep(0.0, 1.0, q) * 0.4; var was := turned
	turned = whirl_from + (whirl_way * TAU - whirl_from) * e; r = (turned - was) / dt; r = clampf(r, -6.2, 6.2)
	c = cos(turned); n = sin(turned); u = a * c + o * n; w = -a * n + o * c; skid = 1.0; sing = 1.0; skid_rear = true; delta = lerpf(delta, -whirl_way * 0.4, 1.0 - exp(-dt * 6.0)); kr = 0.0
	s += a / maxf(0.35, road.flow(s, d).y) * dt; d += o * dt; hop(); var spun := turned; walls(); turned = spun if wrecked <= 0.0 else turned
	if whirl >= 1.0: whirl = 0.0; if own: own = false; nitro = minf(1.0, nitro + 0.25); say("round")
	if whirl <= 0.0: turned = wrapf(turned, -PI, PI); r = 0.0; u = maxf(u, 0.0)
# The hand brake with the stick to one side, or a tail that is out already: from here it is the car of the drift mode, until it runs straight again.
var lent := false; var kept := []; var calm_for := 0.0; var firm := 1.0; var round_for := 0.0; var own := false
func borrow(dt: float, to: float) -> void:
	firm = move_toward(firm, 1.0, dt * 2.2)
	if not lent:
		if air or whirl > 0.0 or u < 9.0 or not (hand and absf(to) > 0.15 or absf(slip) > 0.20 and gas > 0.2 and touched <= 0.0 and shoved <= 0.0): return
		kept = [assist, follow, tcs, calm_, brakes, hands]; lent = true; slide = true; calm_for = 0.0; glide = 1.0; short_ = 1.0; assist = 0.90; follow = 0.0; tcs = 0; calm_ = 0; brakes = false; hands = maxf(0.85, hands); return
	calm_for = calm_for + dt if absf(slip) < 0.09 and not hand and whirl <= 0.0 else 0.0
	if calm_for > 0.16 or u < 5.0 and whirl <= 0.0 or air: give_back()
func give_back() -> void:
	if not lent: return
	assist = kept[0]; follow = kept[1]; tcs = kept[2]; calm_ = kept[3]; brakes = kept[4]; hands = kept[5]; lent = false; slide = false; firm = 0.25; glide = 1.0
# ---- on its tyres
func roll_on(dt: float) -> void:
	var fast := maxf(absf(u), 3.5); var heavy := weigh * GRAV; var press: float = spec.press * u * u * GRAV
	# the weight goes to the back when it pulls and to the front when it brakes
	if road.wide: heavy = maxf(3.0, heavy + clampf(-u * r * (tip.y * cos(turned) - tip.x * sin(turned)), -4.0, 14.0))          # a banked wall holds you
	var move := clampf(ax * TALL / L, -4.2, 4.2); var nf := maxf(0.6, heavy * B / L + press * 0.45 - move); var nr := maxf(0.6, heavy * A / L + press * 0.55 + move)
	var keen_ := sharp * firm if not slide and not hand else 0.0; var mu: float = spec.grip * help * wet * (1.0 + 0.40 * keen_ * minf(1.0, absf(x) * 1.6)) * (1.0 - 0.13 * loose) * (0.60 if flat > 0.0 else 1.0) * (1.0 - 0.10 * gutter) * (glide if slide else 1.0); var cf: float = mu * (0.985 + 0.025 * keen_ + spec.loose * 0.4 if not slide else 1.05) * nf * (1.0 - 0.012 * (nf - 5.0)); var cr: float = mu * (1.0 + 0.45 * keen_ * clampf(1.0 - absf(u) / 26.0, 0.0, 1.0) * (1.0 - minf(1.0, absf(x) * 1.6))) * (1.025 - spec.loose if not slide else BACK) * nr * (1.0 - 0.012 * (nr - 5.0))
	# the front wheels want to roll where the car is going; the driver bends them away from that
	var going := atan2(w + A * r, fast) if u > -1.0 else 0.0; var full: float = signf(x) * PEAK * 1.08 * unhold(absf(x)) + x * (1.0 - assist) * clampf(L * mu * GRAV / (fast * fast) - 0.10, 0.0, 0.62); if u < -0.5: full = x * 0.45
	var turn: float = going * assist * clampf((fast - 3.5) / 5.0, 0.0, 1.0) + full; var lock := 0.62
	if slide: lock = 0.96; turn = lerpf(turn, slide_hand(going, cf), hands * smoothstep(0.10, 0.24, absf(slip)) * smoothstep(5.0, 8.0, v)) if u > 2.0 else turn
	delta = move_toward(delta, clampf(turn, -lock, lock), dt * (9.0 + 9.0 * keen_ if not slide else 7.5))
	# engine
	var ask := gas; var back := gear < 0; var wheel := absf(u) * (1.0 + maxf(0.0, kr)) if not back else absf(u); var reach: float = GEARS[clampi(gear - 1, 0, 5)] * spec.top if not back else 9.0; var f := wheel / reach; shifting = maxf(0.0, shifting - dt)
	if tcs > 0 and kr > KEEN * (1.35 if tcs == 1 else 0.95) and ask > 0.0: ask *= clampf(1.0 - (kr - KEEN) * 9.0, 0.12, 1.0); tcs_on = 0.15
	if slide and hands > 0.0 and ask > 0.0 and absf(slip) < 0.12 and absf(x) < 0.45 and kr > KEEN * 1.1: ask *= lerpf(1.0, clampf(1.0 - (kr - KEEN) * 7.0, 0.2, 1.0), hands)          # pulling away straight: no wild wheels unless you steer for them
	if sharp > 0.0 and not slide and not hand and u < 30.0: kr = minf(kr, KEEN * 1.25); kf = minf(kf, KEEN * 1.25)          # the clutch is let in as fast as the tyres can take it, and no faster
	if calm_ > 0 and absf(slip) > 0.14 and v > 8.0 and not hand: ask *= clampf(1.0 - (absf(slip) - 0.14) * 5.0, 0.0, 1.0)
	var pw: float = spec.hp * 735.5 * 0.86 / spec.kg * pace; var pull := 0.0; var turnf := clampf(maxf(f, 0.42 if ask > 0.1 else 0.18), 0.0, 1.2)
	if shifting <= 0.0 and f < 1.03: pull = ask * pw * torque(turnf) / (0.88 * torque(0.88) * reach)
	if ask < 0.05 and not back and u > 2.0: pull = -0.9 - 1.6 * clampf(f, 0.0, 1.1) / gear
	if burn > 0: pull += [0.0, 4.2, 7.0][burn]
	rpm = lerpf(rpm, clampf(maxf(f, 0.30 + 0.45 * gas if u < 9.0 and gear == 1 else 0.16), 0.1, 1.06), 1.0 - exp(-dt * 22.0)); change(f, dt)
	# brakes, front first; the hand brake holds the back wheels only
	var slow: float = stop * 15.5 * spec.get("stop", 1.0); var ahead: float = spec.front if not slide else 0.0; var wantf: float = pull * ahead; var wantr: float = pull * (1.0 - ahead)
	if back: wantf = 0.0; wantr = -stop * (3.4 if sharp <= 0.0 else 7.0) if u > (-9.0 if sharp <= 0.0 else -15.0) else 0.0; slow = gas * 12.0
	var bf := slow * 0.63; var br := slow * 0.37 + (30.0 if hand else 0.0); var way := signf(u) if absf(u) > 0.25 else 0.0
	kf = turn_(kf, wantf - bf * way, cf, dt, bf > 0.0, false); kr = turn_(kr, wantr - br * way, cr, dt, br > 0.0, hand)
	if slide and not hand and not back and stop < 0.3 and gas > 0.12 and u > 3.0:          # a short gear and a lot of engine: once it slides, the foot sets how fast the back wheels turn
		var on := smoothstep(0.13, 0.26, absf(slip)); if on > 0.0: kr = lerpf(kr, move_toward(kr, 0.05 + 0.62 * pow(gas, 1.4), dt * 6.0), on)
	# what each end does
	var lf := delta * (1.0 if u > -0.5 else -1.0) - atan2(w + A * r, fast); var lr := -atan2(w - B * r, fast)
	var F := tyre(kf, lf, cf); var K := tyre(kr, lr, cr, FIRM if not slide else PEAK); push_ = K.y; if slide and K.x > 0.0: K.x /= maxf(glide, 0.55)          # the engine still pushes with all there is
	var cd := cos(delta); var sd := sin(delta); var fy := F.y * cd + F.x * sd; var fx := F.x * cd - F.y * sd
	var air_: float = pw_drag() * u * absf(u) * (1.0 - 0.30 * tow); var bank: float = road.lean(s, d); var g := GRAV * sin(clampf(grade, -0.3, 0.3)) * cos(turned); var side := GRAV * sin(bank) * cos(turned)
	if road.wide: var up_ := tip.x * cos(turned) + tip.y * sin(turned); var lies := tip.y * cos(turned) - tip.x * sin(turned); g = GRAV * up_ / sqrt(1.0 + up_ * up_) + loose * 1.1 * signf(u) * minf(1.0, absf(u)); side = -GRAV * lies / sqrt(1.0 + lies * lies)
	ax = fx + K.x; ay = fy + K.y; var du := ax - air_ - (0.14 if absf(u) > 0.3 else 0.0) * signf(u) - g + r * w; var dw := ay - r * u + side; var dr := (A * fy - B * K.y) / (INERTIA * (1.0 - 0.45 * keen_))
	if not slide and not hand and u > 8.0:          # dampers and wide tyres: from side to side it swings once and stands. Whoever throws the tail out on purpose gets past this
		dr -= (r - clampf(ay / u, -2.0, 2.0)) * (2.2 + 0.075 * minf(u, 70.0)) * (1.0 - smoothstep(0.13, 0.24, absf(slip)))
	if calm_ > 0 and not hand and v > 8.0 and absf(slip) > 0.10: dr -= (r - (road.bend(s, d) * u if not road.wide else ay / maxf(u, 6.0))) * 1.6 * calm_
	if absf(u) < 0.7 and (stop > 0.1 and not back or gas < 0.05 and stop < 0.05): u = move_toward(u, 0.0, dt * 9.0); w = move_toward(w, 0.0, dt * 9.0); r = move_toward(r, 0.0, dt * 6.0)
	else: u += du * dt; w += dw * dt; r += dr * dt
	if sharp > 0.0 and u < -0.3 and not hand: var to_r := clampf(u * tan(delta) / L, -7.0 / absf(u), 7.0 / absf(u)); r = lerpf(r, to_r, 1.0 - exp(-dt * 14.0)); w = lerpf(w, r * B * 0.5, 1.0 - exp(-dt * 9.0))          # backwards it follows its back wheels, like a car that is steered and not one that is pushed
	elif absf(u) < 4.0: w = lerpf(w, r * B * 0.5, 1.0 - exp(-dt * 6.0)); r = lerpf(r, u * tan(delta) / L, 1.0 - exp(-dt * 8.0))
	if not slide and not hand and drifting != 0 and u > 8.0 and x * drifting > 0.15:          # on ordinary tyres: hold the stick in and the slide keeps its angle and tightens instead of running wide or coming round
		var in_ := absf(x) * assist; var need: float = 0.0 if road.wide else absf(road.bend(s + v * 0.2, d) - psi * 0.02) * v * v / maxf(most(v), 6.0); if need > 0.8: var f2 := 1.0 - dt * minf((need - 0.8) * 0.55, 0.26) * in_; u *= f2; w *= f2
		if absf(slip) > 0.42: r -= signf(slip) * (absf(slip) - 0.42) * 14.0 * in_ * dt
	if slide and absf(slip) > 0.72 and u > 1.0:          # nearly round: the hands and the right foot save what they can
		var far := smoothstep(0.72, 1.05, absf(slip)) * hands; r = lerpf(r, rate + signf(slip) * -0.9 * far, 1.0 - exp(-dt * 9.0 * far)); kr = lerpf(kr, minf(kr, 0.15), 1.0 - exp(-dt * 8.0 * far))
	r = clampf(r, -4.5, 4.5); var q := maxf(F.z, K.z); skid_rear = K.z >= F.z; skid = lerpf(skid, clampf((q - 1.25) * 0.9, 0.0, 1.0) * clampf(maxf(v / 7.0, absf(kr) * 1.5), 0.0, 1.0), 1.0 - exp(-dt * 18.0)); sing = lerpf(sing, clampf((q - 0.72) * 1.5, 0.0, 1.0) * clampf(maxf((v - 4.0) / 10.0, kr), 0.0, 1.0), 1.0 - exp(-dt * 14.0))
	if sharp > 0.0 and hand and gas > 0.25 and absf(x) > 0.3 and absf(u) < 10.0 and v < 11.0 and whirl <= 0.0:          # nearly standing, hand brake, gas and the stick to one side: it turns on the spot in its own smoke
		var on_ := 1.0 - exp(-dt * 7.0); r = lerpf(r, x * 2.9, on_); u = lerpf(u, 2.0, on_ * 0.35); w = lerpf(w, -signf(x) * 1.2, on_ * 0.5); skid = maxf(skid, 0.9); sing = maxf(sing, 0.8); skid_rear = true
	abs_on = maxf(0.0, abs_on - dt); tcs_on = maxf(0.0, tcs_on - dt); var way_: Vector2 = road.flow(s, d); var along := (u * cos(turned) - w * sin(turned)) / maxf(0.35, way_.y); s += along * dt; d += (u * sin(turned) + w * cos(turned)) * dt; turned += (r - way_.x * along) * dt; hop()
	if touched > 0.0 and not slide and u > 3.0 and x * leave < -0.1 and absf(turned) < 0.6:          # off the wall again: a steady push away from it, the nose comes round, and what is too fast for the bend is rubbed off
		var side_: Vector2 = road.room(s, d); var ask_ := clampf(-x * leave * 1.9, 0.0, 1.0) * smoothstep(2.6, 1.4, side_.y - d if leave > 0.0 else d - side_.x); var bent: float = road.bend(s + v * 0.1, d); w -= leave * 9.0 * ask_ * dt; r = lerpf(r, bent * u - leave * (0.34 + turned * leave * 1.6) * ask_, 1.0 - exp(-dt * 7.0 * ask_))
		var over := absf(bent) * u * u / maxf(most(u), 6.0) - 0.45; if over > 0.0: u *= 1.0 - dt * minf(over * 1.4, 0.45) * ask_
	loose = road.rough(s, d); var free: Vector2 = road.room(s, d); gutter = maxf(loose * 0.45, clampf((maxf(d - free.y, free.x - d) + 1.1) * 2.0, 0.0, 1.0)); walls()
# The clutch, stamped on: the engine jumps up and throws the back wheels loose, whatever they were doing.
func kick(dt: float, now: bool) -> void:
	if now and not kicked and u > 5.0: clutch = 0.24; say("kick")
	kicked = now; if clutch <= 0.0: return
	clutch -= dt; kr = maxf(kr, 0.75); var way := signf(x) if absf(x) > 0.15 else signf(slip); if absf(slip) < 0.45 and absf(x) > 0.15: r += way * 5.2 * dt * smoothstep(5.0, 11.0, u)
# Sliding: the hands. The front wheels go where the car goes, and a bit more or less, so that the back comes round as far as you ask: the stick asks for
# the angle, the foot for the speed. They can do no more than the front tyres can.
func slide_hand(going: float, cf: float) -> float:
	var b := -slip; if absf(slip) > 0.10: way_ = 1 if slip > 0.0 else -1
	var to := clampf(way_ * (0.14 + 0.28 * gas) * (1.0 if not lent or hand else smoothstep(0.04, 0.34, x * way_)) + x * (0.42 + 0.14 * hands * float(x * way_ > 0.0) * smoothstep(1.0, 1.35, short_) - 0.10 * hands * float(x * way_ > 0.0) * smoothstep(1.0, 0.75, short_)), -0.90, 0.90); aim_ = to; rate = (ay * cos(b) - ax * sin(b)) / maxf(v, 6.0)
	var want := rate + clampf((to - slip) * 3.2, -2.6, 2.6); var need := (B * push_ + INERTIA * (want - r) * 9.0) / A; return going + PEAK * unhold(clampf(need / cf, -1.0, 1.0))
# A slide takes nearly all the grip there is, so on real tyres one speed fits one bend and no other. The hands help here too: they feather the grip so that the
# way of the car bends like the road does, tighter when you hold the stick in, wider when you let it out. They cannot find more grip than there is.
func feather(dt: float) -> void:
	var on := hands * smoothstep(0.14, 0.26, absf(slip)); if on <= 0.01 or u < 4.0 or hand: glide = move_toward(glide, 1.0, dt * 3.0); return
	var bent: float = road.bend(s + v * 0.16, d) - psi * lerpf(0.022, 0.040, clampf((hands - 0.5) * 2.0, 0.0, 1.0)) + x * 0.0125 - signf(d) * smoothstep(road.half * 0.45, road.half * 0.95, absf(d)) * 0.018 * hands; var there := absf(rate) * v / maxf(glide, 0.3); if road.wide: bent = way_ * maxf(there, 4.0) * 0.86 / maxf(v * v, 16.0) + x * 0.0135          # nothing to follow out here: it holds its circle, the stick makes it tighter or wider
	var asked := bent * way_ * v * v / maxf(there, 4.0); short_ = lerpf(short_, asked, 1.0 - exp(-dt * 8.0)); var inward := clampf(x * way_, 0.0, 1.0); var to := clampf(asked, 0.36, 1.07 + 0.22 * inward * hands)
	if asked > 1.0 and inward > 0.15: var f := maxf(0.75, 1.0 - dt * minf((asked - 1.0) * 0.8, 0.30) * inward * hands); u *= f; w *= f          # too fast for this bend and the stick held in: the front wheels scrub it off until it fits
	glide = lerpf(glide, lerpf(1.0, to, on), 1.0 - exp(-dt * 7.0))
func pw_drag() -> float: return spec.hp * 735.5 * 0.86 / spec.kg * 0.93 / (spec.top * spec.top * spec.top)
static func torque(f: float) -> float: return maxf(0.0, 1.0 - 1.15 * (f - 0.66) * (f - 0.66) - 5.0 * maxf(0.0, f - 0.94)) if f > 0.1 else 0.4
func turn_(k: float, want: float, cap: float, dt: float, braking: bool, lock: bool) -> float:          # how much faster or slower than the road a wheel turns
	if lock: return move_toward(k, -1.0, dt * 9.0)
	var q := k / KEEN; var gives := cap * signf(q) * hold(absf(q)); k = clampf(k + clampf((want - gives) * 0.42, -14.0, 14.0) * dt, -1.0, 1.6 if absf(u) > 6.0 else 2.4)
	if braking and abs_ and k < -KEEN * 1.05: k = -KEEN * 1.05; if who == "me" and v > 5.0: abs_on = 0.12
	return k
func tyre(k: float, a: float, cap: float, peak := PEAK) -> Vector3: var qx := k / KEEN; var qy := tan(clampf(a, -1.4, 1.4)) / peak; var q := sqrt(qx * qx + qy * qy) + 0.0001; var f := cap * hold(q) / q; return Vector3(f * qx, f * qy, q)
func change(f: float, dt: float) -> void:
	if gear < 0:
		if stop < 0.05 and (gas > 0.05 or u > -0.3): gear = 1; back_for = 0.0
		return
	back_for = back_for + dt if u < 0.8 and stop > 0.3 and not frozen else 0.0
	if back_for > (0.35 if sharp <= 0.0 else 0.10): gear = -1; shifting = 0.0; back_for = 0.0; return
	if manual or shifting > 0.0: return
	if f > 0.985 and gear < 6 and kr < KEEN * 2.5:
		gear += 1; shifting = 0.11 * spec.get("quick", 1.0); if who == "me": say("shift", 1)
	elif gear > 1 and absf(u) < GEARS[gear - 2] * spec.top * (0.80 if stop < 0.2 else 0.88): gear -= 1; shifting = 0.07; if who == "me": say("shift", -1)
# ---- sliding, and what a slide is worth
func sideways(dt: float) -> void:
	var on := not air and v > (13.0 if not slide else 6.5) and absf(slip) > (0.17 if drifting == 0 else 0.10) and absf(slip) < 1.5
	if on and drifting == 0: drifting = 1 if slip > 0.0 else -1; drift_t = 0.0; say("drift")
	elif not on and drifting != 0: if drift_t > 0.75 and v > 9.0: say("snap", drift_t)
	if not on: drifting = 0; return
	drift_t += dt; var worth := minf(absf(slip), 0.7) * v / 22.0 * dt; nitro = minf(1.0, nitro + worth * 0.24 * spec.nitro)
# ---- off the ground
func height(dt: float) -> void:
	var g := floor_(); if road.wide and out_here(dt, g): return
	var fall := G if not road.wide else 12.0; var vg := clampf((g - gy) / dt, -40.0, 40.0); gy = g; grade = lerpf(grade, clampf(vg / maxf(absf(u), 6.0), -0.35, 0.35) * signf(u + 0.01), 1.0 - exp(-dt * 14.0)); weigh = lerpf(weigh, clampf(1.0 + (vg - vgy) / dt / GRAV, 0.35, 1.7), 1.0 - exp(-dt * 7.0)); vgy = vg
	if not air:
		var free := y + vy * dt - 0.5 * fall * dt * dt
		if v > 20.0 and free > g + 0.05 and vy > -3.0 and (vy - vg > 5.0 or free > g + 0.5): lift_off()
		else: y = g; vy = lerpf(vy, minf(vg, 4.0 if not road.wide else 11.0), 1.0 - exp(-dt * 40.0))
		if not air: return
	vy -= fall * dt; y += vy * dt; airtime += dt
	if y <= g: land(vy - vg, g)
# Out in the open: remember where it was dry, and what happens in the water or in front of a wall of earth.
func out_here(dt: float, g: float) -> bool:
	dry_t += dt; if not air and g > 0.6 and dry_t > 0.4 and wrecked <= 0.0: dry_t = 0.0; dry.append(Vector3(s, d, turned)); if dry.size() > 9: dry.pop_front()
	if minf(y, g) < road.WET and (not air or y < road.WET): say("dive", v); back(); return true
	if air and g > y + 0.7 and g > gy + 0.7:          # not far enough: into the face of it, and down
		var hit := v; s = was_s; d = last_d; u *= -0.18; w *= 0.2; vy = minf(vy, 0.0); say("wall", minf(hit, 14.0)); dent(LONG, 0.0, Vector2(-cos(turned), -sin(turned)), minf(hit * 0.7, 20.0)); return true
	last_d = d; return false
func lift_off() -> void:
	air = true; airtime = 0.0; vy = minf(vy, 13.5); spin = 0.0; roll = 0.0; spin_to = 0.0; roll_to = 0.0; stunts = 0; hang = clampf(2.0 * vy / G + 0.12, 0.35, 2.4); say("air")
	drifting = 0
func fly(dt: float, tapped: bool, x_: float) -> void:
	r = lerpf(r, 0.0, 1.0 - exp(-dt * 1.5)); kr = lerpf(kr, gas * 0.4, 1.0 - exp(-dt * 6.0)); skid = 0.0; sing = 0.0; delta = lerpf(delta, x * 0.3, 1.0 - exp(-dt * 8.0))
	if airtime > 0.35: nitro = minf(1.0, nitro + dt * 0.10 * spec.nitro)
func land(hard: float, g: float) -> void:
	air = false; y = g; vy = maxf((g - gy) / 0.016, -4.0); bodyv.y += clampf(hard * 0.32, -5.0, 0.0); var off := maxf(absf(spin_to - spin), absf(roll_to - roll))
	if off > 1.9 and who != "cop": landed_badly(); return
	if absf(hard) > 9.0: marks.append([Vector3(0.0, 0.2, 2.0), Vector3(0, 0.6, -0.8), absf(hard) * 0.4])
	say("land", absf(hard)); if airtime > 0.9: say("jump", airtime)
	spin = 0.0; roll = 0.0; spin_to = 0.0; roll_to = 0.0
func landed_badly() -> void: var q := roll; var z := spin; var t := where(); roll = 0.0; spin = 0.0; wreck(Vector3(0, 1.5, 0), "Landed on its side", null, Vector3(0, 0, signf(q + 0.01) * 4.0)); shell.place(road, s, d, Transform3D(t.basis, t.origin + Vector3.UP * 0.3)); shell.v.y = 1.0; spin = 0.0 * z
# ---- the sides: four corners that cannot go through a wall, and get thrown round by it
func walls() -> void:
	var free: Vector2 = road.room(s, d); var lo := free.x - 1.45; var hi := free.y + 1.45; if d > lo + 2.45 and d < hi - 2.45: return
	var c := cos(turned); var n := sin(turned)
	for i in 4:
		var lx := LONG if i < 2 else -LONG; var ly := WIDE if i % 2 == 0 else -WIDE; var at := d + lx * n + ly * c; if at >= lo and at <= hi: continue
		var out := 1.0 if at > hi else -1.0; var edge := hi if at > hi else -lo; if air and y > gy + 2.2: d -= at - out * edge; w *= 0.5; continue
		var off_it := clampf(-x * out * 2.5, 0.0, 1.0) if absf(turned) < 0.6 and u > 3.0 else 0.0          # steering away: the wall then moves the whole car over instead of pushing the nose back in
		d -= at - out * edge; var had := Vector3(u, w, r); var hit := knock((lx * c - ly * n) * (1.0 - 0.9 * off_it if i > 1 else 1.0), -lx * n - ly * c, out, 0.12, 0.30); scrape = 1.0; leave = out; touched = 2.0
		if hit < 0.8: continue
		var hard := hit > 15.5 * tough or not solid_only and shoved > 0.0 and shover != null and hit > (6.0 if who != "rival" or shover.who != "rival" else 12.0) * tough
		if hard and ghost <= 0.0:
			u = had.x; w = had.y; r = had.z; var taken := shoved > 0.0 and shover != null and who != "me"; wreck(Vector3(0, 1.2 if not taken else 3.2, 0), "Into the wall", shover if shoved > 0.0 else null, Vector3(0, 0, out * -(0.8 if not taken else 3.4))); return
		dent(lx, ly, Vector2(0.0, -out), hit)
		say("wall", hit); bodyv.z += out * minf(hit, 12.0) * 0.10; bodyv.x += minf(hit, 12.0) * 0.05 * signf(lx)
# A push from the side at a place of the car: arm along the road, off across it. Gives back how hard it was.
func knock(arm: float, off: float, out: float, spring: float, rub: float) -> float:
	var c := cos(turned); var n := sin(turned); var vn := (u * n + w * c + r * arm) * out; if vn <= 0.0: return 0.0
	var j := vn * (1.0 + spring) / (1.0 + arm * arm / INERTIA); var vt := u * c - w * n + r * off; var t := clampf(vt / (1.0 + off * off / INERTIA), -rub * j, rub * j); take(-t, -j * out, arm, off); return vn
func take(js: float, jd: float, arm: float, off: float) -> void: var c := cos(turned); var n := sin(turned); u += js * c + jd * n; w += -js * n + jd * c; r = clampf(r + (arm * jd + off * js) / INERTIA, -5.0, 5.0)
# ---- wrecks: it lets go of the road and is only a heavy thing with corners, until it lies still or stands on its wheels again
func wreck(kick: Vector3, why: String, by: RefCounted, twist := Vector3.ZERO) -> void:
	if wrecked > 0.0 or ghost > 0.0: return
	tell_(); var t := where(); var f: Basis = road.frame(s, d) * Basis(Vector3.UP, -psi); shell = Body.new().car(info, spec.kg); shell.place(road, s, d, t); shell.v = f.z * v + kick + Vector3.UP * (vy if air else 0.0); shell.w = f.y * -r + t.basis * twist; shell.trip = randf_range(1.0, 2.0)
	wrecked = 1.0; crash = {why = why, by = by, t = 0.0, from = v, worst = 0.0, said = -1.0}; drifting = 0; air = false; burn = 0; skid = 0.0; sing = 0.0; spin = 0.0; roll = 0.0; spin_to = 0.0; roll_to = 0.0; say("wreck", why)
func tumble(dt: float) -> void:
	if shell.upright < -0.4: crash.over = true
	shell.step(dt); crash.t += dt; for n: Array in shell.news:
		marks.append([n[0], n[1], n[2]]); crash.worst = maxf(crash.worst, n[2]); if n[2] > 2.6 and crash.t - crash.said > 0.09: crash.said = crash.t; say("crunch", n[2])
	shell.news.clear(); var gone: float = road.gap(was_s, road.lap(shell.s)); if absf(gone) < 60.0: total += gone
	s = road.lap(shell.s); was_s = s; d = shell.d; v = shell.v.length(); u = shell.v.dot(shell.b.z); w = -shell.v.dot(shell.b.x); y = shell.p.y - 0.5; said_v = v
	if who == "cop": return          # stays where it ends up
	if who == "me" and crash.t > 0.5 and shell.rolling >= 3 and shell.upright > 0.93 and absf(shell.w.dot(shell.b.y)) < 2.6 and hurt < 1.0 and not spent and absf(faces()) > 0.85:          # on its wheels, but looking somewhere else: put back the right way round
		if crash.t > 0.9 and v < 12.0: back(); return
	elif who == "me" and crash.t > 0.5 and shell.rolling >= 3 and shell.upright > 0.93 and absf(shell.w.dot(shell.b.y)) < 2.6 and hurt < 1.0 and not spent:
		if v < 9.0: # it stopped against something: from there nobody can simply drive off
			if crash.t > 0.8: back(); return
		else:
			if crash.get("over", false): say("rolled")
			drive_on(); return
	if spent: return
	if shell.still > 0.45 or crash.t > (4.6 if who == "me" else 4.0): back()
func faces() -> float: return atan2(shell.b.z.dot(road.across(s, d)), shell.b.z.dot(road.along(s, d)))
func drive_on() -> void:          # it landed on its wheels: yours again
	var a: Vector3 = road.along(s, d); var c: Vector3 = road.across(s, d); var free: Vector2 = road.room(s, d); d = clampf(d, free.x, free.y); turned = atan2(shell.b.z.dot(c), shell.b.z.dot(a)); r = clampf(-shell.w.dot(shell.b.y), -3.0, 3.0); gy = floor_(); y = gy; vy = 0.0; vgy = 0.0; up = shell.b.y; body = Vector3(0, clampf(shell.p.y - 0.5 - gy, -0.1, 0.2), 0); bodyv = Vector3.ZERO; wrecked = 0.0; ghost = 0.0; shoved = 0.0; gear = 1; while gear < 6 and absf(u) > GEARS[gear - 1] * spec.top * 0.92: gear += 1
	shell = null; kf = 0.0; kr = 0.0; x = 0.0; delta = 0.0; tell_(); walls(); say("saved")
func dent(arm: float, off: float, way: Vector2, hard: float, high := 0.5) -> void:          # hit there (ahead, to the right), pushed that way on the road
	var c := cos(turned); var n := sin(turned); marks.append([Vector3(-off, high, arm), Vector3(-(-way.x * n + way.y * c), 0.0, way.x * c + way.y * n), hard])
func hop() -> void: var q: Array = road.hop(road.lap(s), d); if not q.is_empty(): s += road.gap(road.lap(s), q[0]); d = q[1]; turned -= q[2]; if who == "me" and d > 500.0: say("cut")
func back() -> void:
	if road.wide: var q: Vector3 = dry[0] if not dry.is_empty() else Vector3(s, d, turned); dry.clear(); var full := nitro; put(road, q.x, q.y, 0.0); turned = q.z; tell_(); nitro = full; body = Vector3.ZERO; bodyv = Vector3.ZERO; ghost = 1.0; say("back"); return
	var keep := total; wrecked = 0.0; shell = null; put(road, s, road.num(road.best, s) * 0.5 if d < 500.0 else 1000.0, minf(20.0, road.num(road.plan, s))); total = keep; ghost = 2.0; nitro = maxf(nitro, 0.25); body = Vector3.ZERO; bodyv = Vector3.ZERO; say("back")
# ---- how it sits on its springs; and where it is, for whoever draws it
func pose(dt: float) -> void: var rough := gutter * clampf(v / 20.0, 0.0, 1.0) * 0.5; var want := Vector3(clampf(-ax * 0.0042, -0.045, 0.058), 0.0, clampf(ay * 0.0050, -0.085, 0.085)) if not air else Vector3.ZERO; bodyv += ((want - body) * 105.0 - bodyv * 10.0 + Vector3(randf_range(-9, 9), randf_range(-14, 14), randf_range(-9, 9)) * rough) * dt; bodyv.y += (vgy * 0.0) * dt; body += bodyv * dt; body = body.clamp(Vector3(-0.16, -0.22, -0.2), Vector3(0.16, 0.25, 0.2)); up = up.lerp(road.frame(s, d).y if not air else Vector3.UP, 1.0 - exp(-dt * (16.0 if not air else 2.0))).normalized()
func where() -> Transform3D:
	if wrecked > 0.0: return shell.where()
	var f: Basis = road.frame(s, d); var z := (f.z - up * f.z.dot(up)).normalized(); var b := Basis(up.cross(z).normalized(), up, z); var p: Vector3 = road.at(s, d); p.y = y; var nose := atan(grade) if not air else atan2(vy, maxf(v, 20.0)) * 0.55; var road_nose := asin(clampf(z.y, -1.0, 1.0)); b = b * Basis(Vector3.UP, -psi - slip + spin); b = b * Basis(Vector3.RIGHT, -(nose - road_nose) if air else 0.0)
	if roll != 0.0: p += Vector3.UP * 0.55 * (1.0 - cos(roll)); b = b * Basis(Vector3(0, 0, 1), roll)
	return Transform3D(b, p)
