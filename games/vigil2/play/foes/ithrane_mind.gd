extends "../mind.gd"
# What Ithrane wants: as every foe, but distance and height do not help against it (it comes by air), it sees a flask at somebody's mouth, after every few rows it rests, and it strikes nobody from outside the picture.
var rows := 0; var rest := 0.0; var unseen_t := 0.0; var up_t := 0.0; var stone_t := 0.0
func begin(who_: Node3D, d_: Dictionary) -> void: super(who_, d_); rows = 0; rest = 0.0; unseen_t = 0.0; up_t = 0.0; stone_t = 0.0
func wake(_far: float, _dt: float) -> void: pass          # it gets up by itself (ithrane.gd)
func rested() -> float:
	rows += 1; if rows % int(d.every) == 0: rest = d.breather; return rest
	return super()
func think(dt: float) -> void: rest = rest - dt if who.state == "ground" and rest > 0.001 + dt else 0.0; super(dt)
func special(far: float, high: float, dt: float) -> bool:
	unseen_t = unseen_t + dt if wait <= 0.0 and not in_picture() else 0.0
	if target.state != "air": up_t = up_t + dt if absf(high) > HIGH else 0.0
	stone_t = stone_t + dt if not sees() else 0.0
	if rest > 0.0: return false
	if sees_drink(far) or (up_t > THINK or stone_t > float(d.behind_stone)) and clock - used.get("descent", -99.0) >= float(d.up_again): press("descent"); last = "descent"; again = 1; follow = []; return true
	if stone_t > 0.0 and absf(high) < HIGH: path_t -= dt; who.orders.way = way_to(dt) * WALK; return true          # the blade would only meet the stone: round it, or over it
	return false
func sees_drink(far: float) -> bool: return target.flask.on and target.flask.t >= float(d.sees_drink) and far > float(d.drink_far)
func in_picture() -> bool: return eye == null or not eye.is_inside_tree() or eye.is_position_in_frustum(who.global_position + Vector3.UP * who.tall * 0.6) or eye.is_position_in_frustum(who.global_position + Vector3.UP * who.tall * 0.95)
func allowed(c: Dictionary) -> bool: return super(c) and (c.blow in ["beat", "descent"] or unseen_t <= 0.0 or unseen_t >= float(d.unseen))
func hide(_dt: float) -> void:          # no way leads to him: that is what wings are for
	if rest <= 0.0 and clock - used.get("descent", -99.0) >= float(d.up_again): press("descent")
