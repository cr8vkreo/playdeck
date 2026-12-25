extends Node3D
# One of the drowned and what it does: out of the sea and over the rail, boards torn off a window, through it, after you,
# and down. It carries the interface the soldier's bullets, knife and aim help ask for. night.gd says when it comes and how strong.
const Corpse := preload("corpse.gd")
const LEDGE := 2.44          # what it pulls itself up to in that movement, for legs of LEG
const LEG := 0.915
const RAIL := 1.10
const GAITS := [["walk_undead", 1.10, 1.0], ["walk_drag_leg", 1.45, 1.0], ["walk_undead_stiff", 1.55, 1.0], ["walk_limp", 0.92, 1.0], ["walk_drunk", 1.5, 1.0], ["walk_limp", 1.45, 2.0], ["run", 0.82, 3.0], ["run_hard", 0.98, 3.0], ["run_hard", 1.20, 4.0], ["sprint", 0.80, 4.0]]      # name, rate, how quick (1 to 4)
var kind := "soldier"; var live := false; var up := false; var a := 0.0; var held := {}; var team := 1; var tag := "THE SEA"; var yaw := 0.0; var pitch := 0.0
var war: Node3D; var night: Node; var town: Node3D; var fig: Node3D; var stop := StaticBody3D.new(); var who := ""; var boss := false; var hp := 100.0; var full := 100.0
var state := "off"; var t := 0.0; var gait: Array = GAITS[0]; var way: Dictionary = {}; var path := PackedVector3Array(); var at_ := 0; var think := 0.0; var glide := Vector3.ZERO; var struck := false; var rest := 0.0; var floor_y := 0.0
var shock := 0.0; var late := 0.0; var n := 0; var moan := 0.0; var stuck := 0.0; var was := Vector3.ZERO; var fresh := 0.0; var glow := 0.0; var burning := 0.0; var gone_ := 0.0; var far_ := 0.0; var clawed := 0.0; var seen_t := 0.0
func build(w: Node3D, nn: Node, tw: Node3D, who_: String, dye := Color.WHITE) -> void:
	war = w; night = nn; town = tw; who = who_; boss = who == "diver"; fig = Corpse.new(); add_child(fig); fig.setup(who, dye); n = randi() % 6; var c := CollisionShape3D.new(); var f := CapsuleShape3D.new(); f.radius = 0.34 if boss else 0.27; f.height = 2.3; c.shape = f; c.position.y = 1.15; stop.add_child(c); stop.collision_layer = 0; stop.collision_mask = 0; add_child(stop); off()
func off() -> void:
	state = "off"; live = false; up = false; visible = false; solid(false); leave(); fig.stand(); position = Vector3(0, -60, 0)
func solid(yes: bool) -> void: stop.collision_layer = 32 if yes else 0
func leave() -> void: if way.has("busy") and way.busy == self: way.busy = null
# ---- what the others ask
func feet() -> Vector3: return position
func chest() -> Vector3: return fig.chest()
func eyes() -> Vector3: return fig.eye()
func middle() -> Vector3: return fig.global_transform * (fig.P[Corpse.CHEST] * 0.7 + fig.P[Corpse.S2] * 0.3)
func size_() -> float: return 0.34
func motion() -> Vector3: return glide
func aim() -> Vector3: return Vector3(-sin(yaw), 0, -cos(yaw))
func unaware(_of: Object) -> bool: return false
func ray(from: Vector3, dir: Vector3, far: float) -> Dictionary:
	if not live or not visible: return {}
	var r: Dictionary = fig.find(from, dir, far); if r.is_empty(): return r
	r.kind = "steel" if boss and r.spot == "head" and not glass(r.normal) else "flesh"; r.head = r.spot == "head"; r.front = true; return r
func glass(normal: Vector3) -> bool: var f: Vector3 = fig.global_basis * (fig.G[Corpse.HEAD] * Vector3(0, 0, 1)); return normal.normalized().dot(f.normalized()) > 0.42
# ---- coming up. where: a window (it has boards) or a place at the rail; quick: 1 to 4
func come(where: Dictionary, health: float, quick: float) -> void:
	way = where; hp = health; full = health; live = true; up = true; visible = true; state = "rise"; t = 0.0; think = 0.0; glide = Vector3.ZERO; shock = 0.0; rest = 0.0; burning = 0.0; stuck = 0.0; fresh = 0.0; clawed = 0.0; seen_t = 0.0; moan = randf_range(0.5, 4.0); path = PackedVector3Array(); fig.stand(); solid(false)
	var l := GAITS.filter(func (g: Array) -> bool: return g[2] == quick); gait = l[randi() % l.size()]; if boss: gait = ["walk_undead", 1.25, 1.0]
	var out: Vector3 = out_of(); var at: Vector3 = where.get("from", where.at); var hatch: bool = where.has("hatch") or where.has("hole"); yaw = atan2(out.x, out.z); if hatch: var g: Vector3 = where.at if not where.has("hole") else war.me.feet(); var d := g - at; yaw = atan2(-d.x, -d.z)
	fig.rotation.y = yaw; var k: float = fig.body.actor.leg / LEG; gone_ = LEDGE * k; var side := out.cross(Vector3.UP) * randf_range(-0.5, 0.5) if not hatch else Vector3.ZERO
	position = at + side - aim() * 0.30 * k + Vector3(0, (0.0 if hatch else RAIL) - gone_, 0); fig.act("ledge_up", {rate = 1.05 + quick * 0.12, join = 0.0, again = true, from = 0.05}); fig.body.actor._new = true; fig.jaw_to = 0.2; way["up"] = hatch; night.splash(at)
func out_of() -> Vector3:       # from the deck towards the open sea
	if way.has("boards") and not way.has("hatch"): return Vector3(signf(way.from.x), 0, 0) if absf(way.from.x) > 16.0 else Vector3(0, 0, 1)
	return way.n if (way.n as Vector3).length() > 0.1 else Vector3(0, 0, 1)
# A movement that ends somewhere else than where it began: the figure's own place goes along, and nobody sees it.
func shift(v: Vector3) -> void: position += v; var l: Vector3 = fig.global_basis.inverse() * v; var h := Vector3(-l.x, l.y, -l.z); fig.body.actor._hip1 -= h; fig.body.actor._hip2 -= h; fig.sk.set_bone_pose_position(0, fig.sk.get_bone_pose_position(0) - h); fig.read()
func hunt() -> void: state = "hunt"; t = 0.0; think = 0.0; path = PackedVector3Array(); fig.act(gait[0], {rate = gait[1], join = 0.24}); solid(true); fig.jaw_to = randf_range(0.12, 0.4)
func near_you() -> float: var d: Vector3 = war.me.feet() - position; d.y = 0; return d.length()
# ---- one picture
func step(dt: float) -> void:
	if state == "off": return
	far_ = position.distance_to(war.lens()); late += dt; n += 1; var skip := 1 if far_ < 20.0 or not live and far_ < 30.0 else 2 if far_ < 36.0 else 3
	if n % skip != 0: return
	dt = minf(late, 0.12); late = 0.0; t += dt; fresh += dt; rest = maxf(0.0, rest - dt); shock = maxf(0.0, shock - dt * 60.0)
	if state == "dead": dead(dt); return
	if burning > 0.0: burning -= dt; hp -= dt * 90.0; if randf() < dt * 14.0: war.fx.puff(middle() + war.fx.r3(0.25), Vector3(0, 1.4, 0), 0.4, 0.10, 0.24, 3.0, Color(1.0, 0.55, 0.16, 0.8), -1.0, 1.0)
	if burning > 0.0 and hp <= 0.0: night.fell_(self, {spot = "body", head = false}, "fire"); die(Vector3.UP * 0.2, "body", 20.0); return
	var me: Object = war.me; moan -= dt; if moan <= 0.0: moan = randf_range(3.5, 9.0); night.say(self, "moan")
	fig.stare(fig.to_local(me.eyes()) if me.live and far_ < 24.0 else Vector3.INF, dt); fig.step(dt)
	match state:
		"rise": rise()
		"over": over_(dt)
		"walk": walk(dt)
		"wait": wait_(dt)
		"tear": tear(dt)
		"in": into(dt)
		"hunt": chase(dt)
		"hit": hitting(dt)
		"reel": reel(dt)
	fig.rotation.y = yaw
func rise() -> void:
	var a_: float = fig.body.actor.time
	if way.up:
		if not fig.body.actor.ended and a_ < 1.92: return
		var k: float = fig.body.actor.leg / LEG; var next := func () -> void: shift(Vector3(0, gone_, 0) + aim() * 0.67 * k); position.y = 0.0
		if way.has("boards"): state = "walk"; fig.act(gait[0], {rate = gait[1], join = 0.3}); next.call()
		else: hunt(); next.call()
	elif a_ > 1.16:      # a knee on the rail already: the rest of the way it falls more than it climbs
		state = "over"; t = 0.0; fig.act("vault_dive", {from = 0.47, rate = 0.80 if gait[2] < 3.0 else 1.05, join = 0.26}); shift(Vector3(0, gone_ - RAIL, 0) + aim() * 0.12); position.y = 0.0
func over_(dt: float) -> void:
	move_by(fig.gone, dt, false)
	if fig.body.actor.ended or fig.body.actor.time > 1.02:
		if way.has("boards"): state = "walk"; fig.act(gait[0], {rate = gait[1], join = 0.24})
		else: hunt()
func turn(to: Vector3, dt: float, fast: float) -> float:
	var d := to - position; d.y = 0.0; if d.length() < 0.05: return 0.0
	var w := wrapf(atan2(-d.x, -d.z) - yaw, -PI, PI); yaw = wrapf(yaw + clampf(w, -fast * dt, fast * dt), -PI, PI); return w
func move_by(v: Vector3, _dt: float, inside: bool) -> void:
	var p := position + Vector3(v.x, 0, v.z)
	if inside: var ok: Vector3 = town.near(p); var side := Vector2(ok.x - p.x, ok.z - p.z); if side.length() > 0.03: p.x = ok.x; p.z = ok.z
	if inside: floor_y = maxf(0.0, town.near(p).y - 0.10); p.y = lerpf(position.y, floor_y if floor_y > 0.06 else 0.0, 0.25)
	position = p
func post() -> Vector3: return way.at + way.n * 0.62      # where it stands at its window
func walk(dt: float) -> void:
	var to := post(); var free: bool = way.busy == null or way.busy == self; if not free: to = way.at + way.n * 1.55 + (way.n as Vector3).cross(Vector3.UP) * (0.8 if n % 2 == 0 else -0.8)
	turn(to, dt, 3.2); var far := Vector2(to.x - position.x, to.z - position.z).length(); var g: Vector3 = fig.gone; if far < 0.5: g = g.limit_length(far * 0.5)
	move_by(g, dt, false); position.x = lerpf(position.x, to.x, minf(1.0, dt * 1.2) if far < 0.6 else 0.0)
	if far > 0.16: return
	if free: way.busy = self; state = "tear"; t = 0.0; struck = false; fig.act("hammer_down", {rate = 1.05 + 0.12 * gait[2], from = 0.2, join = 0.3})
	else: state = "wait"; t = 0.0; fig.act("idle_undead", {join = 0.4})
func wait_(dt: float) -> void: turn(way.at, dt, 2.0); if way.busy == null or not way.busy.live: state = "walk"; fig.act(gait[0], {rate = gait[1], join = 0.3})
func tear(dt: float) -> void:
	turn(way.at, dt, 4.0); var to := post(); position.x = lerpf(position.x, to.x, minf(1.0, dt * 5.0)); position.z = lerpf(position.z, to.z, minf(1.0, dt * 5.0)); var c: float = fig.body.actor.time; var you: Vector3 = war.me.feet() - way.at; var inside := -you.dot(way.n); var beside := absf(you.dot((way.n as Vector3).cross(Vector3.UP))); var there: bool = war.me.live and inside > 0.0 and inside < 1.25 and beside < 0.9
	if fig.doing == "claw":
		if not struck and c > 0.68: struck = true; night.say(self, "claw"); if there: war.wound(night.force(self) * 0.8, self, aim(), "body", "claw", 1.0)
		if c > 1.25: struck = false; t = 0.0; fig.act("hammer_down", {rate = 1.05 + 0.12 * gait[2], from = 0.2, join = 0.2})
		return
	if way.left <= 0 and not struck:
		if there and war.me.live and t > 0.2: struck = false; fig.act("claw", {rate = 1.35, from = 0.1, join = 0.2, again = true}); return
		state = "in"; t = 0.0; fig.act("vault_dive", {from = 0.27, rate = 0.66 if gait[2] < 3.0 else 0.95, join = 0.22}); return
	if not struck and c > 0.94: struck = true; if way.left > 0: town.board_off(way); night.crack(way); if boss and way.left > 0: town.board_off(way)
	if c > 1.42 or struck and c < 0.9:
		struck = false
		if there and randf() < 0.6: fig.act("claw", {rate = 1.35, from = 0.1, join = 0.2, again = true})
		elif c > 1.42: fig.act("hammer_down", {rate = 1.05 + 0.12 * gait[2], from = 0.25, join = 0.12, again = true})
func into(dt: float) -> void:
	yaw = lerp_angle(yaw, atan2(way.n.x, way.n.z), 1.0 - exp(-dt * 10.0)); move_by(fig.gone, dt, false)
	if fig.body.actor.time > 0.62 and way.busy == self: way.busy = null
	if fig.body.actor.time > 1.0 or fig.body.actor.ended: hunt()
func chase(dt: float) -> void:
	var me: Object = war.me; var d := near_you(); var goal: Vector3 = me.feet(); think -= dt
	if not me.live: if fig.doing != "idle_undead": fig.act("idle_undead", {join = 0.4})
	if not me.live: turn(goal, dt, 1.5); return
	if fig.doing != gait[0]: fig.act(gait[0], {rate = gait[1], join = 0.25})
	var clear_: bool = d < 5.0 and absf(goal.y - position.y) < 1.0 and not war.wall(position + Vector3(0, 0.55, 0), goal + Vector3(0, 0.55, 0))
	if not clear_:
		if think <= 0.0: think = randf_range(0.35, 0.65) * (1.0 if far_ < 25.0 else 1.8); path = town.way(position, goal); at_ = 1
		while at_ < path.size() - 1 and Vector2(path[at_].x - position.x, path[at_].z - position.z).length() < 0.40: at_ += 1
		if at_ < path.size(): goal = path[at_]
	var quick: float = gait[2]; var w := absf(turn(goal, dt, 3.0 + quick * 1.2)); var slow := lerpf(1.0, 0.45, smoothstep(0.7, 2.0, w)); fig.body.actor.rate = gait[1] * slow * (1.0 + minf(0.12, fresh * 0.002)); glide = fig.gone / maxf(dt, 0.001)
	if d < 0.92 and clear_: glide = Vector3.ZERO
	else: move_by(fig.gone, dt, true)
	stuck += dt; if stuck > 1.6: if position.distance_to(was) < 0.25 and d > 1.6: var s := aim().cross(Vector3.UP) * (0.5 if randf() < 0.5 else -0.5); move_by(s, dt, true); think = 0.0
	if stuck > 1.6: stuck = 0.0; was = position
	if clear_ and rest <= 0.0 and w < 0.8 and d < (1.35 if quick < 3.0 else 1.95): attack()
func attack() -> void:
	state = "hit"; t = 0.0; struck = false; night.say(self, "claw"); var low := randf() < 0.62 and not boss
	if low: fig.act("claw", {rate = 1.30 + 0.12 * gait[2], from = 0.12, join = 0.16, again = true, flip = randf() < 0.5})
	else: fig.act("hammer_down", {rate = 1.25 + 0.10 * gait[2], from = 0.34, join = 0.16, again = true, flip = randf() < 0.5})
func hitting(dt: float) -> void:
	var c: float = fig.body.actor.time; var low: bool = fig.doing == "claw"; var when := 0.62 if low else 0.93; turn(war.me.feet(), dt, 4.0 if c < when else 1.0); var d := near_you()
	glide = glide * exp(-dt * 4.5); if d > 0.98 and c < when + 0.1: move_by(aim() * glide.length() * dt, dt, true)
	if not struck and c >= when:
		struck = true; var to: Vector3 = war.me.feet() - position; to.y = 0.0
		if d < (1.62 if not boss else 1.95) and absf(war.me.feet().y - position.y) < 1.3 and (d < 0.5 or aim().angle_to(to) < 1.0) and not war.wall(chest(), war.me.chest()): war.wound(night.force(self), self, to.normalized() if to.length() > 0.1 else aim(), "body", "claw", d); if boss and war.me.live: war.man.velocity += to.normalized() * 7.0 + Vector3(0, 2.0, 0)
	if c > (1.18 if low else 1.25) or fig.body.actor.ended: rest = randf_range(0.10, 0.45) / (1.0 if gait[2] < 3.0 else 1.6); hunt()
func reel(dt: float) -> void: glide *= exp(-dt * 6.0); move_by(glide * dt + fig.gone, dt, true); if fig.body.actor.ended or t > 0.75: hunt()
func shove(v: Vector3) -> void:      # thrown back, but still on its feet
	if not live or boss or state in ["rise", "over", "in", "walk", "tear", "wait"]: return
	state = "reel"; t = 0.0; glide = v; fig.act("knock_back", {rate = 1.1, join = 0.08, again = true})
# ---- what is done to it
func hit(much: float, h: Dictionary, dir: Vector3) -> Dictionary:
	if not live: return {killed = false, live = false, points = 0}
	var spot: String = h.get("spot", "body"); var with: String = h.get("with", "gun"); if boss and spot == "head": much *= 1.5 if glass(h.normal) else 0.12
	much = night.worth(self, much, with); hp -= much; shock += much; fig.hurt(dir, clampf(much / 70.0, 0.2, 1.4))
	if hp <= 0.0: var res := {killed = true, live = true, points = 0}; night.fell_(self, {spot = spot, head = spot == "head"}, with); die(dir, spot, much, with); return res
	if shock > maxf(120.0, full * 0.38) or with == "knife": shock = 0.0; shove(dir.slide(Vector3.UP).normalized() * (3.2 if with == "knife" else 2.2))
	night.hurt_(self, with); return {killed = false, live = true, points = 0}
func die(dir: Vector3, spot: String, much: float, with := "gun") -> void:
	live = false; up = false; leave(); solid(false); hp = 0.0; var off_ := spot == "head" and not boss and much > 55.0 and with != "knife"; if off_: fig.behead(); night.burst_(eyes(), dir)
	fig.drop(glide * 0.7, dir, spot, clampf(much / 55.0, 0.5, 2.6)); state = "dead"; t = 0.0
func char_() -> void: fig.mat.set_shader_parameter("charred", 1.0)
func dead(dt: float) -> void:
	fig.fall(dt); var y: float = fig.down[0].y if not fig.down.is_empty() else 0.0
	if y < -4.0 or t > 9.0: off(); return
	if t > 7.4: fig.mat.set_shader_parameter("fade", smoothstep(7.4, 9.0, t))
func hush() -> void: t = maxf(t, 7.4)      # room is needed for the next ones
