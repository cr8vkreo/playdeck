extends RefCounted
# Two computers, one chase. Everybody drives their own car on their own computer, so it answers at once; the other one is drawn where it has to be by now.
# The police car's computer says who hit whom and sends the blow over. The first computer of the room says where the traffic goes and when something at the
# roadside begins to move. The computer of the one who runs says when it is over. Whatever comes in is checked: numbers in their bounds, or it is dropped.
const NONE := {x = 0.0, gas = 0.0, stop = 0.0, brake = false, boost = 0}
const CARS := 0.034; const VANS := 0.16; const WAIT := 0.7          # seconds between two words about my car, about the traffic; and how long a blow may stay unanswered
const FIELDS := [["s", 0.0, 1e5], ["d", -60.0, 1100.0], ["u", -60.0, 130.0], ["w", -90.0, 90.0], ["r", -8.0, 8.0], ["turned", -4.0, 4.0], ["h", -2.0, 60.0], ["vy", -60.0, 40.0], ["delta", -1.5, 1.5], ["gas", 0.0, 1.0], ["stop", 0.0, 1.0], ["burn", 0.0, 2.0], ["gear", -1.0, 6.0], ["rpm", 0.0, 1.3], ["skid", 0.0, 2.0], ["sing", 0.0, 2.0], ["hurt", 0.0, 1.0], ["nitro", 0.0, 1.0], ["ay", -60.0, 60.0], ["how", 0.0, 63.0]]
var race: Node3D; var road: RefCounted; var duo: RefCounted; var mine: RefCounted; var other: RefCounted; var keeper := false; var police := false; var latency := 0.0          # seconds there and back
var slow_ := Callable(); var fast_ := Callable()          # how a word gets over: surely, or quickly
var n := 0; var seen := -1; var to := {}; var silent := 0.0; var car_in := 0.0; var van_in := 0.0; var blows := 0; var got := 0; var blow_t := 9.0; var backs := 0; var their_backs := 0; var applying := false; var pull := 0.0
func set_up(r: Node3D, me_police: bool, first: bool, slow: Callable, fast: Callable) -> void:
	race = r; road = r.road; duo = r.duo; police = me_police; keeper = first; slow_ = slow; fast_ = fast; mine = race.me if police else race.them; other = race.them if police else race.me; race.wire = self; race.ear = mine; duo.referee = not police; if not keeper: race.events.odds = 0.0
func let_go() -> void: race = null; duo = null; mine = null; other = null; slow_ = Callable(); fast_ = Callable()
static func num(v: Variant, lo: float, hi: float) -> bool: return (v is float or v is int) and is_finite(v) and v >= lo and v <= hi
static func nums(a: Variant, n_: int, most: float) -> bool: return a is Array and a.size() == n_ and a.all(func(v: Variant) -> bool: return num(v, -most, most))
static func neat(a: Array) -> Array: return a.map(func(v: float) -> float: return snappedf(v, 0.001))
static func v3(a: Array, i := 0) -> Vector3: return Vector3(a[i], a[i + 1], a[i + 2])
# ---- out
func tell(kind: String, d := {}) -> void: d.k = kind; slow_.call(d)
func step(dt: float) -> void:
	silent += dt; blow_t += dt; car_in -= dt; van_in -= dt
	if car_in <= 0.0: car_in = CARS; fast_.call(word())
	if keeper and van_in <= 0.0: van_in = VANS; fast_.call({k = "v", l = race.others.all.map(func(t: Dictionary) -> Array: return neat([t.get("gen", 0), t.s, t.d, t.v, t.to, t.gone, t.dir]))})
func word() -> Dictionary:
	n += 1; var c := mine; var how := int(c.wrecked > 0.0) + 2 * int(c.air) + 4 * int(c.ghost > 0.0) + 8 * int(c.flat > 0.0) + 16 * int(c.frozen) + 32 * int(c.spent)
	var o := {k = "c", n = n, a = got, b = backs, t = snappedf(duo.t, 0.01), v = neat([road.lap(c.s), c.d, c.u, c.w, c.r, c.turned, clampf(c.y - road.at(c.s, c.d).y, -2.0, 60.0), c.vy, c.delta, c.gas, c.stop, c.burn, c.gear, c.rpm, minf(c.skid, 2.0), minf(c.sing, 2.0), c.hurt, c.nitro, clampf(c.ay, -60.0, 60.0), how])}
	if c.wrecked > 0.0 and c.shell: var q: Quaternion = c.shell.b.get_rotation_quaternion(); var p: Vector3 = c.shell.p; var v: Vector3 = c.shell.v; o.w = neat([p.x, p.y, p.z, q.x, q.y, q.z, q.w, v.x, v.y, v.z]); o.y = String(c.crash.get("why", "")).left(40)
	return o
# ---- in
func hear(d: Dictionary) -> void:
	if race == null: return
	match d.get("k"):
		"c": their_car(d)
		"v": if not keeper: vans(d.get("l"))
		"h": if not police: blow(d)
		"l": loose(d)
		"b": if num(d.get("i"), 0, 99) and num(d.get("z"), 0, 1e9) and int(d.i) < race.law_.posts.size() and not police: duo.stand_there(int(d.i), int(d.z))
		"e": if not keeper and num(d.get("i"), 0, 99) and num(d.get("z"), 0, 1e9) and int(d.i) < race.events.spots.size(): race.events.set_off(int(d.i), int(d.z))
		"o": if police and d.get("away") is bool and d.get("why") is String and num(d.get("secs"), 0, 1e4) and num(d.get("hurt"), 0, 1): duo.t = d.secs; race.them.hurt = d.hurt; duo.end(d.away, d.why.left(40))
func their_car(d: Dictionary) -> void:
	if not num(d.get("n"), 0, 1e9) or d.n <= seen or not d.get("v") is Array or d.v.size() != FIELDS.size() or not num(d.get("a"), 0, 1e9) or not num(d.get("b"), 0, 1e9) or not num(d.get("t"), 0, 1e4): return
	for i in FIELDS.size(): if not num(d.v[i], FIELDS[i][1], FIELDS[i][2]): return
	seen = int(d.n); silent = 0.0; if int(d.a) < blows and blow_t < WAIT: return          # it does not know yet that I have hit it
	to = {}; for i in FIELDS.size(): to[FIELDS[i][0]] = float(d.v[i])
	to.how = int(to.how); if nums(d.get("w"), 10, 1e5): to.shell = d.w; to.why = d.get("y") if d.get("y") is String else ""
	if to.how & 1 and not to.has("shell"): to.how = 0
	if int(d.b) != their_backs: their_backs = int(d.b); to.fresh = true
	if police and not duo.over: duo.t = lerpf(duo.t, d.t + latency * 0.5, 0.2)
	if to.how & 1 == 0: glide(to, minf(0.35, latency * 0.5 + 0.02))
# How a car rolls on when nobody says anything new.
func glide(o: Variant, dt: float) -> void:
	var q: Vector2 = road.flow(o.s, o.d); var along: float = (o.u * cos(o.turned) - o.w * sin(o.turned)) / maxf(0.35, q.y); o.s = road.lap(o.s + along * dt); o.d += (o.u * sin(o.turned) + o.w * cos(o.turned)) * dt; o.turned = wrapf(o.turned + (o.r - q.x * along) * dt, -PI, PI); var free: Vector2 = road.room(o.s, o.d); o.d = clampf(o.d, free.x - 1.0, free.y + 1.0)
func ride(c: RefCounted, dt: float) -> void:
	var was: float = c.s; if to.is_empty(): return
	if blow_t < WAIT and to.get("old", false):          # until it answers, it moves as I have hit it
		if c.wrecked > 0.0: c.step(dt, NONE)
		else: glide(c, dt); c.y = c.floor_(); c.tell_(); c.pose(dt)
	elif to.how & 1: tumble(c, dt)
	else: roll(c, dt)
	c.total += road.gap(was, c.s); c.was_s = c.s; c.hurt = to.hurt; c.nitro = to.nitro; c.spent = to.how & 32 != 0; c.time += dt
func tumble(c: RefCounted, dt: float) -> void:
	if not to.has("shell"): return
	if c.wrecked <= 0.0: c.ghost = 0.0; c.wreck(Vector3.ZERO, to.why, c.shover if c.shoved > 0.0 else null)
	var w: Array = to.shell; var v := v3(w, 7); var p := v3(w) + v * minf(0.3, silent + latency * 0.5); var q := Quaternion(w[3], w[4], w[5], w[6]); var k := 1.0 - exp(-dt * 11.0); var z: RefCounted = c.shell; z.p = z.p.lerp(p, k) if z.p.distance_to(p) < 14.0 else p
	if q.length_squared() > 0.5: z.b = Basis(z.b.get_rotation_quaternion().slerp(q.normalized(), k))
	z.v = v; c.s = to.s; c.d = to.d; z.s = c.s; z.d = c.d; c.v = v.length(); c.u = v.dot(z.b.z); c.w = -v.dot(z.b.x); c.y = z.p.y - 0.5; c.said_v = c.v; c.crash.t += dt
func roll(c: RefCounted, dt: float) -> void:
	glide(to, dt); var jump: bool = to.get("fresh", false) or c.wrecked > 0.0; to.fresh = false
	if c.wrecked > 0.0: c.wrecked = 0.0; c.shell = null; c.crash = {}
	if jump: race.looks[c].car.heal(1.0); c.info = race.looks[c].car.info
	glide(c, dt); var g: float = road.gap(c.s, to.s); if absf(g) > 25.0 or absf(to.d - c.d) > 9.0: jump = true
	var k := 1.0 if jump else 1.0 - exp(-dt * 7.0); c.s = road.lap(c.s + g * k); c.d = lerpf(c.d, to.d, k); c.turned = lerp_angle(c.turned, to.turned, 1.0 if jump else 1.0 - exp(-dt * 11.0)); var e := 1.0 if jump else 1.0 - exp(-dt * 18.0); c.u = lerpf(c.u, to.u, e); c.w = lerpf(c.w, to.w, e); c.r = lerpf(c.r, to.r, e)
	c.air = to.how & 2 != 0; c.ghost = 0.2 if to.how & 4 else 0.0; c.flat = 0.2 if to.how & 8 else 0.0; c.frozen = to.how & 16 != 0; if c.air: to.vy -= 9.8 * dt; to.h = maxf(0.0, to.h + to.vy * dt)
	else: to.h = 0.0
	c.gy = c.floor_(); c.y = c.gy + maxf(0.0, to.h); c.shoved = maxf(0.0, c.shoved - dt); c.delta = lerpf(c.delta, to.delta, e); c.gas = to.gas; c.stop = to.stop; c.burn = int(to.burn); c.gear = int(to.gear); c.rpm = lerpf(c.rpm, to.rpm, e); c.skid = to.skid; c.sing = to.sing; c.ay = to.ay; c.brake = c.stop > 0.04; c.tell_(); c.pose(dt)
# ---- blows. The police car's computer works them out for both.
func touch(a: RefCounted, b: RefCounted) -> void:
	var with: RefCounted = b if a == other else a
	if with != mine: return
	if not police:          # here it is only kept out of my car; what it did to me comes over
		if other.wrecked > 0.0 or mine.wrecked > 0.0 or absf(a.y - b.y) > 1.3 or absf(road.gap(mine.s, other.s)) > 5.0: return
		var o: Array = race.contact.between(race.contact.thing(0, mine), race.contact.thing(0, other)); if o.is_empty(): return
		other.s = road.lap(other.s + o[0].x * o[1]); other.d += o[0].y * o[1]; return
	var t := other; var had: bool = t.wrecked > 0.0; var before: Array = [t.shell.v, t.shell.w] if had else [Vector3(t.u, t.w, t.r), Vector3.ZERO]; var hurt: float = t.hurt; var marks: int = t.marks.size(); race.touch(a, b)
	var now: bool = t.wrecked > 0.0; var after: Array = [t.shell.v, t.shell.w] if now else [Vector3(t.u, t.w, t.r), Vector3.ZERO]; var dv: Vector3 = after[0] - before[0] if now == had else Vector3.ZERO; if now == had and dv.length() < 0.25 and t.hurt <= hurt: return
	blows += 1; blow_t = 0.0; to.old = true; var m: Array = []; for q: Array in t.marks.slice(marks, marks + 4): m.append(neat([q[0].x, q[0].y, q[0].z, q[1].x, q[1].y, q[1].z, q[2]]))
	var d := {i = blows, hurt = snappedf(t.hurt - hurt, 0.0001), m = m, was = had}
	if now and not had: var v: Vector3 = after[0]; var w: Vector3 = after[1]; d.w = neat([v.x, v.y, v.z, w.x, w.y, w.z]); d.y = String(t.crash.why)
	else: var e: Vector3 = after[1] - before[1]; d.v = neat([dv.x, dv.y, dv.z, e.x, e.y, e.z])
	tell("h", d); t.hurt = hurt
func blow(d: Dictionary) -> void:
	if not num(d.get("i"), 0, 1e9) or d.i <= got or not num(d.get("hurt"), 0, 1) or not d.get("m") is Array or d.m.size() > 4: return
	got = int(d.i); var c := mine; if duo.over: return
	c.shoved = 1.4; c.shover = other; duo.touched = duo.t; race.told.emit("thump", [other, c, 6.0, c.where().origin]); if c.ghost <= 0.0: duo.wound(d.hurt)
	for q: Variant in d.m: if nums(q, 7, 60.0): c.marks.append([v3(q), v3(q, 3), clampf(q[6], 0.0, 40.0)])
	if nums(d.get("w"), 6, 120.0):
		if c.wrecked <= 0.0 and c.ghost <= 0.0: c.tell_(); c.wreck(Vector3.ZERO, String(d.y).left(40) if d.get("y") is String else "Hit from behind", other); c.shell.v = v3(d.w); c.shell.w = v3(d.w, 3).limit_length(12.0)
	elif nums(d.get("v"), 6, 80.0):
		if c.wrecked > 0.0 and d.get("was") == true: c.shell.v += v3(d.v); c.shell.w = (c.shell.w + v3(d.v, 3)).limit_length(14.0)
		elif c.wrecked <= 0.0 and d.get("was") != true and c.ghost <= 0.0: c.hear_(); c.u += d.v[0]; c.w += d.v[1]; c.r = clampf(c.r + d.v[2], -5.0, 5.0); c.tell_(); c.bodyv.z += clampf(d.v[1], -8.0, 8.0) * 0.12
# ---- the traffic
func loosened(t: Dictionary, v: Vector3, w: Vector3) -> void: if not applying: tell("l", {i = race.others.all.find(t), g = t.get("gen", 0), s = snappedf(t.s, 0.01), d = snappedf(t.d, 0.01), v = neat([v.x, v.y, v.z, w.x, w.y, w.z])})
func loose(d: Dictionary) -> void:
	if not num(d.get("i"), 0, 60) or int(d.i) >= race.others.all.size() or not num(d.get("g"), 0, 1e9) or not num(d.get("s"), 0, 1e5) or not num(d.get("d"), -60, 1100) or not nums(d.get("v"), 6, 150.0): return
	var t: Dictionary = race.others.all[int(d.i)]; if t.gone > 0.0 or int(d.g) != int(t.get("gen", 0)): return
	applying = true; t.s = road.lap(d.s); t.d = d.d; race.others.loosen(t, v3(d.v), v3(d.v, 3)); applying = false
func vans(l: Variant) -> void:
	if not l is Array or l.size() != race.others.all.size(): return
	for i in l.size():
		var q: Variant = l[i]; if not nums(q, 7, 1e6) or absf(q[1]) > 1e5 or absf(q[2]) > 60.0 or absf(q[4]) > 60.0 or q[3] < 0.0 or q[3] > 60.0: continue
		var t: Dictionary = race.others.all[i]; var g := int(q[0]); if g > int(t.get("gen", 0)): race.others.stand(t, road.lap(q[1]), q[2], q[3], 1.0 if q[6] > 0.0 else -1.0); t.gen = g
		if g == int(t.get("gen", 0)) and t.gone <= 0.0 and q[5] <= 0.0: t.net = road.lap(q[1] + q[6] * q[3] * latency * 0.5); t.v = q[3]; t.want = q[3]; t.to = q[4]
# Said by the game when something happens here that the other computer has to know.
func back_(c: RefCounted) -> void: if c == mine: backs += 1
