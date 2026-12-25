extends Node3D
# A fight in the town: who is in it, who may shoot whom, what a bullet does, who comes back where, and the count.
const Bot := preload("bot.gd")
const Figure := preload("figure.gd")
const Folk := preload("folk.gd")
const Arsenal := preload("arsenal.gd")
const Roles := preload("roles.gd")
const BLUE := Color(0.13, 0.42, 0.95); const ORANGE := Color(1.0, 0.36, 0.05)
const LEVELS := ["EASY", "NORMAL", "HARD", "BRUTAL"]
const NAMES := ["MOSS", "FLINT", "JUNO", "ROOK", "SABLE", "WREN", "DUNE", "KITE", "MARLOW", "ONYX", "PIKE", "TALLY", "BRAM", "ZEPH", "CINDER", "HOLT"]
const KIT := ["rifle", "rifle", "rifle", "rifle", "smg", "smg", "smg", "shotgun", "sniper"]
class Me:                       # the one behind the screen, seen by the others
	var war: Node3D; var man: Node3D; var live := false; var team := 0; var tag := "YOU"; var hp := 100.0; var full := 100.0; var healed := 9.0; var safe := 0.0; var kills := 0; var deaths := 0; var points := 0; var streak := 0; var last_shot := -9.0; var back_in := 0.0; var gun := "rifle"
	func feet() -> Vector3: return man.position
	func eyes() -> Vector3: return man.position + Vector3(0, man.eye, 0)
	func chest() -> Vector3: return man.position + Vector3(0, man.eye - 0.36, 0)
	func motion() -> Vector3: return man.velocity
	func take(much: float, by: Object, dir: Vector3, spot: String, with: String, far: float) -> Dictionary: return war.wound(much, by, dir, spot, with, far)
var ring: Node; var town: Node3D; var man: Node3D; var fx: Node3D; var sounds: Node; var me := Me.new(); var bots: Array = []; var all: Array = []; var pool: Array = []
var on := false; var show_ := false; var teams := true; var level := 1; var limit := 30; var clock := 0.0; var left := 360.0; var score := [0, 0]; var count_in := 0.0; var over := 0.0; var first := false
var feed: Array = []; var marks: Array = []; var pops: Array = []; var flash := 0.0; var chain := 0; var chain_t := 0.0; var killer: Object = null; var killer_gun := ""; var doll: Node3D; var dead_t := 0.0; var dead_yaw := 0.0; var medals := {}; var warned := 0; var whip := 0.0; var beat := 0.0; var worst := 100.0; var nemesis: Object = null; var luck := RandomNumberGenerator.new()
var stats := {}
var tale: Node               # a story is on: nobody comes back, nobody counts, and the story says who is there
func build(r: Node, t: Node3D) -> void:
	ring = r; town = t; man = r.man; fx = r.fx; sounds = r.sounds; me.war = self; me.man = man; luck.randomize(); Folk.load_all()
func friends(x: Object, y: Object) -> bool: return x == y or (teams and x != null and y != null and x.team == y.team) if not show_ or x != me else false
func against(x: Object) -> Array: return all.filter(func (y: Object) -> bool: return not friends(x, y))
func lens() -> Vector3: return get_viewport().get_camera_3d().global_position if get_viewport().get_camera_3d() else Vector3.ZERO
func wall(from: Vector3, to: Vector3) -> bool: var q := PhysicsRayQueryParameters3D.create(from, to, 16); return not get_world_3d().direct_space_state.intersect_ray(q).is_empty()
func tone(x: Object) -> Color: return BLUE if teams and x.team == me.team else ORANGE

# ---- putting one together. how: {teams, bots, level, limit, minutes}
func open(how: Dictionary, just_show := false) -> void:
	close(); on = true; show_ = just_show; teams = how.teams or just_show; level = clampi(how.level, 0, 3); limit = how.limit; left = how.minutes * 60.0; clock = 0.0; score = [0, 0]; feed.clear(); marks.clear(); pops.clear(); flash = 0.0; first = false; over = 0.0; warned = 0; medals = {}; nemesis = null; worst = 100.0; count_in = 3.0 if not just_show else 0.0; me.team = 0; me.kills = 0; me.deaths = 0; me.points = 0; me.streak = 0; me.live = false; stats = {shots = 0, hits = 0, heads = 0, best = 0, far = 0.0, streak = 0}; chain = 0
	var many: int = how.bots * 2 + (1 if not just_show else 0) if teams else how.bots; all = [] if just_show else [me]; var names := NAMES.duplicate(); names.shuffle(); var side := [0 if just_show else 1, 0]
	for i in many:
		var tm := (0 if side[0] < (how.bots + (0 if just_show else 1)) and side[0] <= side[1] or side[1] >= how.bots + (0 if just_show else 1) else 1) if teams else 1; if teams: side[tm] += 1
		var b := somebody(i); b.team = tm; b.tag = names[i % names.size()]; b.level = clampi(level + ([0, 0, -1, 0, 1, 0, 0, -1][i % 8] if level in [1, 2] else 0), 0, 3); b.L = Bot.LEVELS[b.level]; b.gun = pick(b); b.town = town; b.kills = 0; b.deaths = 0; b.points = 0; b.fig.dress(ORANGE if not teams or tm == 1 else BLUE, field_of(i)); bots.append(b); all.append(b)
	town.targets.clear(); town.targets.append_array(bots); place_all()
func raid(story: Node) -> void:
	close(); tale = story; on = true; show_ = false; teams = true; limit = 9999; left = 9999.0; clock = 0.0; score = [0, 0]; feed.clear(); marks.clear(); pops.clear(); flash = 0.0; first = true; over = 0.0; warned = 9; medals = {}; nemesis = null; count_in = 0.0; me.team = 0; me.live = false; stats = {shots = 0, hits = 0, heads = 0, best = 0, far = 0.0, streak = 0}; chain = 0; killer = null; turns.clear(); level = ring.set_.level; all = [me]; somebody(13)
func night(who: Node) -> void:      # nobody but you, and what night.gd sends
	close(); tale = who; on = true; show_ = false; teams = true; limit = 9999; left = 9999.0; clock = 0.0; score = [0, 0]; feed.clear(); marks.clear(); pops.clear(); flash = 0.0; first = true; over = 0.0; warned = 9; medals = {}; nemesis = null; count_in = 0.0; me.team = 0; me.live = false; me.kills = 0; me.deaths = 0; stats = {shots = 0, hits = 0, heads = 0, best = 0, far = 0.0, streak = 0}; chain = 0; killer = null; turns.clear(); level = 1; all = [me]
# In a story not everybody shoots at once. Two at a time (three when it is hard), and the turn goes round.
var turns := {}; var mild := 1.0      # mild: how much of it gets through, for a stretch where nobody can stop to shoot back
func may(b: Object) -> bool:
	if tale == null or b.team == me.team or b.foe != me: return true
	if turns.has(b) and clock < turns[b]: return true
	var n := 0
	for o: Object in turns: if o != b and o.live and clock < turns[o] + 0.35: n += 1
	if n >= (2 if level < 2 else 3) or turns.has(b) and clock < turns[b] + 1.1: return false
	turns[b] = clock + luck.randf_range(0.9, 1.7); return true
func join(i: int, team: int, how_good: int, gun: String) -> Node3D:
	var b := somebody(i); b.gone(); b.fig.stand(); b.team = team; b.level = clampi(how_good, 0, 3); b.L = Bot.LEVELS[b.level]; b.gun = gun; b.town = town; b.tag = NAMES[i % NAMES.size()]; b.last_shot = -9.0; b.tagged = -9.0
	if not bots.has(b): bots.append(b); all.append(b); town.targets.append(b)
	return b
func pick(b: Object) -> String:         # one with a long rifle on a side is enough
	var g: String = KIT[luck.randi() % KIT.size()]; return "rifle" if g == "sniper" and bots.any(func (o: Object) -> bool: return o != b and o.team == b.team and o.gun == "sniper") else g
func field_of(i: int) -> Color: return [Color(0.60, 0.53, 0.38), Color(0.40, 0.44, 0.30), Color(0.44, 0.45, 0.47), Color(0.55, 0.45, 0.33)][i % 4]
func somebody(i: int) -> Node3D:
	while pool.size() <= i: var b := Bot.new(); add_child(b); b.build(self, "trooper" if pool.size() % 2 == 0 else "scout", ORANGE, field_of(pool.size())); pool.append(b)
	return pool[i]
func close() -> void:
	on = false; tale = null; for b: Node3D in pool: b.gone(); b.fig.stand()
	bots.clear(); all.clear(); if town: town.targets.clear()
	if doll: doll.visible = false
func place_all() -> void:
	var n := [0, 0]; var free_: Array = town.START[0] + town.START[1] + town.ELSE; free_.shuffle(); var i := 0
	for x: Object in all:
		var p: Vector3; if teams: p = town.START[x.team][(n[x.team]) % 6]; n[x.team] += 1
		else: p = free_[i % free_.size()]; i += 1
		enter(x, p)
func facing(p: Vector3) -> float: var w: PackedVector3Array = town.way(p, town.near(Vector3(0, 0, clampf(p.z, -6, 6)))); var d := (w[1] - p) if w.size() > 1 and w[1].distance_to(p) > 0.5 else -p; return atan2(-d.x, -d.z)
func enter(x: Object, p: Vector3) -> void:
	if x == me:
		me.live = true; me.full = man.better("hp", 100.0); me.hp = me.full; me.healed = 9.0; me.safe = 1.5; me.streak = 0; man.put(p, facing(p)); if man.role != "own": man.slots = [Roles.ALL[man.role].one, Roles.ALL[man.role].two]
		man.arm(man.slots[0], man.slots[1]); marks.clear(); flash = 0.0; chain = 0; dead_t = 0.0; ring.alive(true); if doll: doll.visible = false
	else: x.put(p, facing(p))
func place_for(x: Object) -> Vector3:      # far from those who would shoot, out of their sight, near one's own if there are any
	var best := Vector3.ZERO; var score_ := -INF; var foes := against(x).filter(func (y: Object) -> bool: return y.live)
	for p: Vector3 in town.START[0] + town.START[1] + town.ELSE:
		var s := luck.randf() * 5.0; var close_ := 99.0
		for y: Object in foes: close_ = minf(close_, p.distance_to(y.feet()))
		s += minf(close_, 30.0); if close_ < 9.0: s -= 40.0
		for y: Object in foes: if p.distance_to(y.feet()) < 45.0 and not wall(y.eyes(), p + Vector3(0, 1.3, 0)): s -= 16.0
		for y: Object in all: if y != x and y.live and p.distance_to(y.feet()) < 1.3: s -= 60.0
		if teams: for y: Object in all: if y != x and y.live and y.team == x.team: s -= p.distance_to(y.feet()) * 0.10
		if s > score_: score_ = s; best = p
	return best

# ---- things the bots ask
func heat(b: Object) -> Vector3:       # roughly where the others are; what everybody can guess
	var sum := Vector3.ZERO; var n := 0
	for y: Object in against(b): if y.live: sum += y.feet(); n += 1
	return (sum / n).lerp(Vector3.ZERO, 0.45 if tale == null else 0.0) if n > 0 else Vector3.ZERO
func taken(b: Object, i: int) -> bool: return bots.any(func (o: Object) -> bool: return o != b and o.live and o.post == i)
# Two bodies never share a place: whoever overlaps is moved apart, as far as there is floor to stand on.
func part(dt: float) -> void:
	for i in bots.size():
		var a: Node3D = bots[i]; if not a.live: continue
		for j in range(i + 1, bots.size() + (1 if me.live else 0)):
			var you: bool = j == bots.size(); if not you and not bots[j].live: continue
			var to: Vector3 = me.feet() if you else bots[j].position; var d := a.position - to; if absf(d.y) > 1.2: continue
			d.y = 0.0; var gap := 0.76 - d.length(); if gap <= 0.0: continue
			var out := d.normalized() if d.length() > 0.01 else Vector3(cos(i * 2.4), 0, sin(i * 2.4)); var most := 5.0 * dt; push(a, out, minf(gap * (1.0 if you else 0.5) + 0.004, most)); if not you: push(bots[j], -out, minf(gap * 0.5 + 0.004, most))
func push(b: Node3D, out: Vector3, far: float) -> void:
	for turn: float in [0.0, 0.9, -0.9]:          # against a wall it goes along the wall
		var p: Vector3 = b.position + out.rotated(Vector3.UP, turn) * far; var ok: Vector3 = town.near(p); if absf(ok.y - p.y) < 0.7 and Vector2(ok.x - p.x, ok.z - p.z).length() < 0.05: b.position = p; return
func room(b: Node3D) -> Vector3:
	var out := Vector3.ZERO; var p := b.position
	for y: Object in all: if y != b and y.live: var d: Vector3 = p - y.feet(); d.y *= 0.5; var n := d.length(); if n < 0.94 and n > 0.001: d.y = 0.0; out += d.normalized() * (0.94 - n) * 3.2
	return out
func steps(b: Node3D, fast: float) -> void: if not show_: var d := b.position.distance_to(lens()); if d < 20.0: sounds.at("step", b.position, lens(), -9.0 if fast > 4.0 else -15.0, 0.9)
func click(b: Node3D) -> void: if not show_ and b.position.distance_to(lens()) < 14.0: sounds.at("mag_out", b.eyes(), lens(), -9.0)

# ---- bullets
static func worth(gun: String, far: float, spot: String) -> float:
	var it: Dictionary = Arsenal.ALL[gun]; var r: Array = it.range; var d: Array = it.damage; var x: float = d[0] if far <= r[0] else lerpf(d[0], d[1], clampf((far - r[0]) / maxf(1.0, (r[1] - r[0]) * 0.35), 0, 1)) if far <= r[1] else d[2]
	return x * (float(it.head) if spot == "head" else 0.85 if spot == "limb" else 1.0)
func shoot(b: Object, from: Vector3, dir: Vector3, gun: String, wide: float) -> void:
	b.last_shot = clock; var it: Dictionary = Arsenal.ALL[gun]; var many: int = it.get("pellets", 1); var tip: Vector3 = b.fig.muzzle(); var cam := lens(); var x := dir.cross(Vector3.UP).normalized(); var y := x.cross(dir); if many > 1: wide = 2.6
	for k in many:
		var a := luck.randf() * TAU; var r := tan(deg_to_rad(wide * sqrt(luck.randf()))); var d := (dir + (x * cos(a) + y * sin(a)) * r).normalized(); var h: Dictionary = town.trace(from, d, 140.0, true); var got: Object = null; var spot := "body"; var far: float = h.d
		for e: Object in against(b):
			if not e.live: continue
			var f := mine(from, d, far) if e == me else (e as Bot).fig.find(from, d, far); if not f.is_empty(): got = e; far = f.d; spot = f.spot; h.at = from + d * far; h.normal = f.normal
		if got:
			var hurts: float = worth(gun, far, spot) * (float(b.L.hurts) * ([0.6, 0.72, 0.85, 1.0][level] * mild if tale else 1.0) if got == me else float(b.force)); got.take(hurts, b, d, spot, gun, far); if got != me: h.kind = "flesh"; fx.struck(h, d)
		elif h.kind != "" and h.kind != "none" and cam.distance_to(h.at) < 32.0 and k < 3: fx.struck(h, d); if not show_ and cam.distance_to(h.at) < 12.0 and k == 0: sounds.at({wood = "wood", steel = "steel"}.get(h.kind, "dirt"), h.at, cam, -9.0)
		if k == 0 and (b.burst % 2 == 0 or not it.auto): fx.streak(tip, h.at if got != me else h.at + d * 6.0)
		if not show_ and me.live and got != me and k == 0 and whip <= 0.0 and not friends(b, me): var c := me.eyes() - from; var on_ := clampf(c.dot(d), 0.0, far); if on_ > 4.0 and (c - d * on_).length() < 1.3: whip = 0.09; sounds.at("whip", from + d * on_, cam, -1.0)
	fx.flare(tip, dir, float(it.flash)); if not show_: sounds.at(gun, tip, cam, {rifle = 3.0, smg = 1.0, pistol = 1.5, shotgun = 5.0, sniper = 6.0}[gun]); noise(b, tip, 34.0)
func noise(who: Object, where: Vector3, loud: float) -> void:
	if tale: tale.heard(where, loud)
	for o: Object in bots: if not friends(who, o): o.hear(who, where, loud)
func mine(from: Vector3, d: Vector3, far: float) -> Dictionary:      # the body behind the screen
	var p: Vector3 = man.position; var h := Figure.ball(from, d, me.eyes() + Vector3(0, 0.02, 0), 0.125); if h >= 0.0 and h < far: return {d = h, spot = "head", normal = -d}
	var r := Figure.pill(from, d, p + Vector3(0, 0.28, 0), p + Vector3(0, man.eye - 0.32, 0), 0.23); return {d = r.x, spot = "body" if r.y > 0.45 else "limb", normal = -d} if r.x >= 0.0 and r.x < far else {}
func wound(much: float, by: Object, dir: Vector3, spot: String, with: String, far: float) -> Dictionary:
	if not me.live or me.safe > 0.0 or over > 0.0: return {killed = false}
	me.hp -= much; me.healed = 0.0; worst = minf(worst, me.hp); flash = minf(1.0, flash + much / 45.0); marks.append({from = by.feet(), age = 0.0, much = much}); if marks.size() > 6: marks.pop_front()
	man.punch += Vector2(luck.randf_range(-1.0, 1.0), luck.randf_range(0.2, 1.0)) * clampf(much / 30.0, 0.3, 1.4) * 0.9; sounds.play("hurt", -3.0); ring.buzz(0.4, 0.7, 0.12)
	if me.hp > 0.0 or tale and tale.has_method("saved") and tale.saved(): return {killed = false}
	me.live = false; me.back_in = 4.0; dead_t = 0.0; killer = by; killer_gun = with; nemesis = by; lay_down(dir, spot, much); downed(me, by, with, spot == "head", far); return {killed = true}
func lay_down(dir: Vector3, spot: String, much: float) -> void:
	if doll == null: doll = Figure.new(); add_child(doll); doll.setup("trooper", BLUE)
	doll.dress(BLUE, field_of(0)); doll.visible = true; doll.stand(); doll.hold(man.id()); doll.global_transform = Transform3D(Basis(Vector3.UP, man.yaw), man.position); doll.raised = 1.0; doll.duck = 1.0 if man.low else 0.0; doll.pitch = man.pitch; doll.pose(0.016, man.velocity); doll.drop(man.velocity, dir, spot, clampf(much / 40.0, 0.8, 2.4)); dead_yaw = man.yaw; ring.alive(false)

# ---- somebody is down
func downed(who: Object, by: Object, gun: String, head: bool, far: float) -> void:
	who.deaths += 1; who.streak = 0; if by != who and "kills" in by: by.kills += 1; by.points += 100; by.streak += 1; score[by.team if teams else 0] += 1
	if show_: return
	if tale:
		if who == me: tale.fell()
		return
	feed.push_front({by = by.tag, by_c = tone(by) if by != me else Color.WHITE, who = who.tag, who_c = tone(who) if who != me else Color.WHITE, gun = gun, head = head, age = 0.0, mine = by == me or who == me}); if feed.size() > 5: feed.pop_back()
	if by == me:
		var got := 100; var words: Array = []; stats.streak = maxi(stats.streak, me.streak); stats.far = maxf(stats.far, far); chain = chain + 1 if chain_t > 0.0 else 1; chain_t = 4.0
		if head: got += 25; words.append("HEADSHOT"); stats.heads += 1
		if not first: words.append("FIRST ONE DOWN"); got += 50
		if far > 34.0: words.append("LONG WAY OFF"); got += 25
		if who == nemesis: words.append("PAID BACK"); got += 25; nemesis = null
		if me.hp < 25.0: words.append("CLOSE CALL"); got += 25
		if chain == 2: words.append("TWO IN A ROW"); got += 25
		elif chain == 3: words.append("THREE IN A ROW"); got += 50; ring.cups.win("triple")
		elif chain > 3: words.append("%d IN A ROW" % chain); got += 75
		if me.streak in [5, 10, 15]: words.append("%d WITHOUT FALLING" % me.streak); got += 50; if me.streak == 5: ring.cups.win("five_alive")
		for w: String in words: medals[w] = medals.get(w, 0) + 1
		me.points += got - 100; pops.append({text = "+%d" % got, sub = who.tag, words = words, age = 0.0}); if pops.size() > 2: pops.pop_front()
	else:
		var share: float = who.hurt_by.get(me, 0.0) if who is Bot else 0.0; if share > 20.0 and friends(by, me): me.points += 40; pops.append({text = "+40", sub = "HELPED WITH " + who.tag, words = [], age = 0.0})
	first = true; var top: int = maxi(score[0], score[1]) if teams else all.reduce(func (m: int, x: Object) -> int: return maxi(m, x.kills), 0)
	if top >= limit: finish()
	elif top == limit - 5 and warned < 1: warned = 1; ring.hud.shout("FIVE TO GO", ""); sounds.play("go", -6.0)
func finish() -> void:
	if over > 0.0: return
	over = 0.001; var r := result(); sounds.play("done" if r > 0 else "bad", -2.0, 1.0, 0.0); if r > 0: ring.cups.win("first_fight"); if level >= 3: ring.cups.win("brutal")
	ring.cups.keep()
func order() -> Array: var l := all.duplicate(); l.sort_custom(func (x: Object, y: Object) -> bool: return x.kills > y.kills if x.kills != y.kills else x.points > y.points if x.points != y.points else x.deaths < y.deaths); return l
func result() -> int:                  # 1 won, 0 even, -1 lost
	if teams: return signi(score[0] - score[1])
	var l := order(); return 1 if l[0] == me else 0 if l[0].kills == me.kills else -1
func place_() -> int: return order().find(me) + 1

# ---- one picture
func step(dt: float) -> void:
	if not on: return
	whip -= dt; chain_t -= dt; flash = maxf(0.0, flash - dt * 1.6); for q: Array in [[marks, 1.6], [feed, 5.5], [pops, 2.1]]: for e: Dictionary in q[0]: e.age += dt
	marks = marks.filter(func (e: Dictionary) -> bool: return e.age < 1.6); feed = feed.filter(func (e: Dictionary) -> bool: return e.age < 5.5); pops = pops.filter(func (e: Dictionary) -> bool: return e.age < 2.1)
	if over > 0.0: over += dt
	if count_in > 0.0: var b := ceili(count_in); count_in -= dt; if ceili(count_in) != b and not show_: sounds.play("beep" if count_in > 0.0 else "go", -6.0, 1.0, 0.0); if count_in <= 0.0: ring.hud.shout("GO", "First to %d" % limit)
	if count_in > 0.0: for b: Node3D in bots: b.fig.pose(dt, Vector3.ZERO)
	if count_in > 0.0: return
	clock += dt; if not show_ and over <= 0.0: var was := left; left -= dt; if was > 30.0 and left <= 30.0: ring.hud.shout("THIRTY SECONDS", "")
	if not show_ and over <= 0.0 and left <= 0.0: left = 0.0; finish()
	for b: Node3D in bots:
		b.step(dt); if tale: continue
		if not b.live: b.back_in -= dt; if b.back_in <= 0.0 and over <= 0.0: if luck.randf() < 0.3: b.gun = pick(b)
		if not b.live and b.back_in <= 0.0 and over <= 0.0: enter(b, place_for(b))
	part(dt)
	if show_: return
	if me.live:
		me.safe = maxf(0.0, me.safe - dt); me.healed += dt; if me.healed > 4.5 and me.hp < me.full: me.hp = minf(me.full, me.hp + dt * 45.0)
		beat -= dt; if me.hp < 34.0 and beat <= 0.0: beat = 0.86; sounds.play("heart", -5.0, 1.0, 0.0)
	else:
		dead_t += dt; if doll: doll.fall(dt)
		if tale: return
		me.back_in -= dt; if me.back_in <= 0.0 and over <= 0.0: enter(me, place_for(me))
func hurry() -> void: if not me.live and dead_t > 1.1: me.back_in = minf(me.back_in, 0.0)
func watch(cam: Camera3D, dt: float) -> void:      # what you see while you lie there: yourself, then whoever it was
	if doll == null or doll.down.is_empty(): return
	var at: Vector3 = doll.down[1]; var t := smoothstep(0.0, 1.0, dead_t / 0.9); var back := Basis(Vector3.UP, dead_yaw + dead_t * 0.10) * Vector3(0.35, 0.95, 1.0) * lerpf(0.5, 2.7, t); var h: Dictionary = town.trace(at + Vector3(0, 0.15, 0), back.normalized(), back.length() + 0.25, true); var p := at + Vector3(0, 0.15, 0) + back.normalized() * maxf(0.35, minf(back.length(), h.d - 0.25)); var goal := at
	if killer and killer.live and dead_t > 1.5: goal = at.lerp(killer.chest(), smoothstep(1.5, 2.3, dead_t) * 0.85)
	var to := Transform3D(Basis(), p).looking_at(goal, Vector3.UP) if p.distance_to(goal) > 0.1 else cam.global_transform; cam.global_transform = Transform3D(cam.global_basis.orthonormalized().slerp(to.basis, 1.0 - exp(-dt * 9.0)) if dead_t > 0.05 else to.basis, cam.global_position.lerp(p, 1.0 - exp(-dt * 10.0))); cam.fov = 58.0
