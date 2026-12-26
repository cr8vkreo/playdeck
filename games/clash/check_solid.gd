extends SceneTree
# Nobody stands in the ground, nobody stands in anybody: the computer fights itself on every stage, two and four at a time, and every
# frame is looked at. Run: PARTS=solid bash tests/clash.sh
const World = preload("world.gd")
const Brain = preload("brain.gd")
const F = preload("fighter.gd")
const WHO := ["kite", "brick", "sable", "juno"]
var bad := 0
func ok(what: String, fine: bool, more = ""):
	print(("PASS " if fine else "FAIL ") + what + ("" if fine else "   " + str(more)))
	if not fine: bad += 1
func _init():
	for id in World.STAGES:
		for many in [2, 4]:
			var w = World.new(); w.setup(id, WHO.slice(0, many)); var brains := []
			for i in many: var b = Brain.new(); b.setup(5 + i, 90 + i); brains.append(b)
			var sunk := 0; var where := []; var close := {}; var most := 0; var who := []; var looks := 0
			for n in 5400:
				var pads := []; for i in many: pads.append(brains[i].think(w, w.fighters[i]))
				w.step(pads); looks += 1
				if w.done: break
				for f in w.fighters:
					if f.state in [F.DEAD, F.HELD, F.LEDGE, F.CLIMB, F.REBIRTH]: continue
					for s in w.stage.solid:
						if f.pos.x > s[0] + 1.0 and f.pos.x < s[1] - 1.0 and f.pos.y < s[2] - 0.8 and f.pos.y + f.height() * 0.5 > s[3]:
							sunk += 1; if where.size() < 4: where.append([f.kit.name if "name" in f.kit else f.seat, f.pos, f.state, f.key])
				for i in many: for k in range(i + 1, many):
					var a = w.fighters[i]; var b = w.fighters[k]; var key: int = i * 10 + k
					var stand: bool = a.ground and b.ground and absf(a.pos.y - b.pos.y) < 2.0 and not a.hitlag and not b.hitlag and not [a, b].any(func (f): return f.state in [F.ROLL, F.TECH, F.DEAD, F.DASH, F.CLIMB, F.HOLD, F.HELD, F.THROW, F.GRAB] or f.held_by != null or f.holds != null)
					close[key] = close.get(key, 0) + 1 if stand and absf(a.pos.x - b.pos.x) < (a.kit.w + b.kit.w) * 0.35 else 0
					if close[key] > most: most = close[key]; who = [a.pos, a.state, a.key, b.pos, b.state, b.key]
			ok("%s, %d of them: nobody in the ground (%d looks)" % [id, many, looks], sunk == 0, [sunk, where])
			ok("%s, %d of them: nobody stands in anybody, at most %d frames" % [id, many, most], most <= 20, who)
	print("solid ", bad); quit(1 if bad else 0)
