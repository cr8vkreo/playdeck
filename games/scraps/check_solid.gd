extends SceneTree
# Nobody gets into a wall, and friends do not stay inside each other: four of them with random hands through every level. PARTS=solid
const Stage := preload("stage.gd")
const Tiles := preload("tiles.gd")
var bad := 0
func expect(v: bool, what: String) -> void:
	if not v: bad += 1; print("WRONG  ", what)
func _initialize() -> void:
	var all: Array = JSON.parse_string(FileAccess.get_file_as_string("res://levels.json")); var dice := RandomNumberGenerator.new()
	for i in all.size():
		for turn in 2:
			dice.seed = i * 10 + turn; seed(dice.seed); var s := Stage.new(); s.load_(Tiles.check(all[i]), 4); var w := [{}, {}, {}, {}]; var in_wall := {}; var most := 0; var where := ""; var near := {}; var close := 0; var foe_most := 0; var foe_at := ""
			for n in 3000:
				if s.state != "on": break
				for k in 4:
					var o: Dictionary = w[k]; if o.is_empty() or dice.randf() < 0.05: o.x = [1.0, 1.0, 1.0, -1.0, 0.0][dice.randi() % 5]; o.y = [0.0, 0.0, 0.0, -1.0, 1.0][dice.randi() % 5]
					var j: bool = o.get("jump", false); o.jump = dice.randf() < 0.75 if j else dice.randf() < 0.06; o.jumped = o.jump and not j; var g: bool = o.get("act", false); o.act = dice.randf() < 0.9 if g else dice.randf() < 0.03; o.acted = o.act and not g
				s.wishes = w
				s.step(1.0 / 60.0)
				for k in 4:
					var a: Variant = s.pals[k]; var stuck: bool = a.state in ["free", "pound"] and s.blocked(Rect2(a.p.x - a.half + 0.08, a.p.y + 0.08, a.half * 2.0 - 0.16, a.tall - 0.16)); in_wall[k] = in_wall.get(k, 0) + 1 if stuck else 0
					if in_wall[k] > most: most = in_wall[k]; where = "%s %s low %s" % [a.p, a.state, a.low]
					for m in range(k + 1, 4):
						var b: Variant = s.pals[m]; var key := k * 10 + m; var into: bool = a.state == "free" and b.state == "free" and a.carry != b and b.carry != a and absf(a.p.x - b.p.x) < (a.half + b.half) * 0.5 and absf(a.p.y - b.p.y) < 0.35; near[key] = near.get(key, 0) + 1 if into else 0; close = maxi(close, near[key])
				for f: Variant in s.foes:
					if f.dead <= 0.0 and not (f.kind == "patch" and f.clock < 0.6) and s.blocked(Rect2(f.p.x - f.half + 0.1, f.p.y + 0.1, f.half * 2.0 - 0.2, f.tall - 0.2)): foe_most += 1; foe_at = "%s %s" % [f.kind, f.p]
			expect(most <= 3, "level %d: in a wall for %d frames at %s" % [i, most, where]); expect(close <= 45, "level %d: two inside each other for %d frames" % [i, close]); expect(foe_most <= 6, "level %d: a foe in a wall for %d frames, %s" % [i, foe_most, foe_at])
			print("level %d turn %d: %.0f s, wall %d, friends %d, foes %d, pops %d" % [i, turn, s.time, most, close, foe_most, s.pops]); s.let_go.call_deferred()
	print("SCRAPS solid ", "ALL GOOD" if bad == 0 else "%d WRONG" % bad); quit(1 if bad else 0)
