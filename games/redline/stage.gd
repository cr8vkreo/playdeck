extends Node3D
# Where the menu plays: your car in the middle of a wet street in the city at night, shot like a music video. The camera cuts on the bar of the song, every
# line of the menu has a shot of its own, other cars go by behind it, and the bass shakes the bodywork a little.
const Car := preload("car.gd"); const Shop := preload("shop.gd")
const HERE := 5.0          # the lane it stands in
const BAR := 60.0 / 92.0 * 4.0          # the song of the menu: 92 beats a minute
# from, to, looks at first, looks at last, how long the lens is, bars. In the measures of the car: x to its left, y up, z ahead.
const SHOTS := {
	nose = [Vector3(1.7, 0.34, 5.0), Vector3(0.7, 0.40, 4.5), Vector3(0, 0.52, 1.2), Vector3(0, 0.55, 1.2), 36.0, 2],
	wheel = [Vector3(2.7, 0.30, 3.3), Vector3(2.5, 0.42, 2.3), Vector3(0.7, 0.42, 1.2), Vector3(0.7, 0.46, 0.7), 38.0, 2],
	side = [Vector3(6.0, 0.62, 2.6), Vector3(6.0, 0.74, -1.8), Vector3(0, 0.62, 0.7), Vector3(0, 0.62, -0.3), 36.0, 2],
	tail = [Vector3(2.3, 0.50, -4.7), Vector3(1.0, 0.62, -4.4), Vector3(0, 0.60, -1.2), Vector3(0, 0.62, -1.2), 38.0, 2],
	crane = [Vector3(5.2, 3.9, 6.4), Vector3(4.6, 1.25, 5.6), Vector3(0, 0.7, 0), Vector3(0, 0.6, 0.2), 36.0, 2],
	far = [Vector3(4.4, 0.50, 17.0), Vector3(3.0, 0.56, 15.2), Vector3(0, 0.62, 0), Vector3(0, 0.62, 0), 13.0, 2],
	low = [Vector3(3.2, 0.24, -3.6), Vector3(3.6, 0.30, -2.2), Vector3(0, 0.60, 0.2), Vector3(0, 0.62, 0.4), 44.0, 2]}
const ROUND := ["crane", "nose", "side", "wheel", "far", "tail", "low"]
const FOR := {run = "nose", hunt = "crane", police = "crane", couch = "tail", net = "far", slide = "tail", drives = "side", garage = "wheel", guide = "far", options = "low", drift = "low", tandem = "tail", race = "nose", clean = "far", time = "wheel", rivals = "crane", school = "side", bends = "far"}
var ring: Node; var road: RefCounted; var car: Node3D; var passing: Array = []; var shot := "crane"; var t := 0.0; var cut := 9.0; var next := 0; var row := ""; var clock := 0.0; var beat := 0.0; var siren := 0.0; var at_s := 0.0
func build(r: Node, stand: Node3D) -> void:
	ring = r; road = r.road; car = stand; at_s = r.stand_at; var y: Basis = road.frame(at_s) * Basis(Vector3.UP, 0.12); car.transform = Transform3D(y, road.at(at_s, HERE)); car.stands(road, at_s, HERE); r.stand_shadow.transform = Transform3D(y * Basis.from_scale(Vector3(1.25, 1, 2.6)), road.at(at_s, HERE, 0.03)); car.steer = 0.16; car.light("gain", float(ring.world.look.gain) * 1.9); car.pose()
	if ring.set_.low or ring.set_.safe > 0: return
	for i in 3: var c := Car.new(); add_child(c); var id: String = Shop.ALL[(i * 3 + 1) % Shop.ALL.size()]; c.dress({car = id, paint = [3, 7, 9][i], livery = 0, mark = 9}, false, ring.world.shade); c.light("solid", 1.0); c.light("gain", ring.world.look.gain); c.light("lamps", 1.0); passing.append({car = c, s = -70.0 - i * 95.0, d = [-1.72, -5.17, -8.6][i], v = [21.0, 27.0, 17.0][i], way = 1.0 if i < 2 else -1.0})
static func smooth(u: float) -> float: return u * u * (3.0 - 2.0 * u)
func look(cam: Camera3D, dt: float, key: String, aside: bool) -> void:
	clock += dt; t += dt; cut += dt; beat = fmod(clock, BAR / 4.0); var o: Array = SHOTS[shot]; var long: float = o[5] * BAR
	if key != row: row = key; if FOR.has(key) and FOR[key] != shot and clock > 0.4: go(FOR[key])
	elif t > long: go(ROUND[next % ROUND.size()]); next += 1; if FOR.get(row, "") == shot and ROUND.size() > 1: go(ROUND[next % ROUND.size()]); next += 1
	o = SHOTS[shot]; long = o[5] * BAR; var u := clampf(t / long, 0.0, 1.0); var rush := exp(-t * 5.5) * 0.55          # it comes in fast and then only glides
	var from: Vector3 = (o[0] as Vector3).lerp(o[1], u) + ((o[0] as Vector3) - (o[1] as Vector3)) * rush; from += Vector3(sin(clock * 1.3) * 0.012, sin(clock * 1.7) * 0.010, 0); var to: Vector3 = (o[2] as Vector3).lerp(o[3], u)
	var f := car.global_transform; cam.global_position = f * from; cam.look_at(f * to); cam.fov = o[4] - 1.2 * exp(-beat * 7.0) * float(o[4] > 20.0); cam.near = 0.1; var wide: float = get_viewport().get_visible_rect().size.aspect(); cam.h_offset = -(0.36 if aside else 0.0) * from.distance_to(to) * tan(deg_to_rad(cam.fov * 0.5)) * wide; cam.v_offset = -0.02 * from.distance_to(to)
	car.heave = -0.012 * exp(-beat * 9.0) * absf(sin(beat * 40.0)); car.light("lamps", 1.0 + 0.5 * exp(-beat * 6.0)); siren = move_toward(siren, float(row in ["hunt", "police", "couch", "net"]), dt * 3.0); var b := fmod(clock * 2.2, 1.0) < 0.5; car.light("near_col", (Vector3(2.3, 2.0, 2.25)).lerp(Vector3(3.4, 0.10, 0.12) if b else Vector3(0.12, 0.34, 4.2), siren)); car.pose()
	for p: Dictionary in passing:
		p.s += p.v * dt; if p.s > 150.0: p.s = -150.0 - randf() * 90.0
		var s: float = road.lap(at_s + p.s * p.way); var c: Node3D = p.car; c.visible = true; c.global_transform = Transform3D(road.frame(s) * (Basis() if p.way > 0.0 else Basis(Vector3.UP, PI)), road.at(s, p.d)); c.spin += p.v * dt / 0.33; c.stands(road, s, p.d); c.pose()
func go(what: String) -> void: shot = what; t = 0.0; cut = 0.0
