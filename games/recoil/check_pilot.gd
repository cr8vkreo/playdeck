extends RefCounted
# Hands for the checks: goes to the nearest one, aims with a steady but human turn, shoots. SKILL 0..1.
var g: Node3D; var path := PackedVector3Array(); var leg := 1; var again := 0.0; var skill := 0.6; var n := 0; var stuck := 0.0; var was := Vector3.ZERO; var luck := RandomNumberGenerator.new(); var seen := 0.0
func wish(dt: float) -> Dictionary:
	n += 1; var o := {pad = true}; var war: Node3D = g.war; var man: Node3D = g.man; if not war.me.live: o.fired = n % 30 == 0; seen = 0.0; return o
	var foe: Object = null; var far := INF; var sees := false
	for b: Object in war.against(war.me):
		if not b.live: continue
		var d: float = b.feet().distance_to(man.position); var v: bool = d < 60.0 and not war.wall(war.me.eyes(), b.chest()); if v and not sees: far = INF
		if v or not sees: if d < far: far = d; foe = b; sees = v
	if foe == null: return o
	seen = seen + dt if sees else 0.0
	if sees and seen > 0.35 - 0.25 * skill:
		var to: Vector3 = foe.chest() + foe.motion() * 0.02 - war.me.eyes(); var wy := atan2(-to.x, -to.z); var wp := asin(clampf(to.normalized().y, -1, 1)); var k := 1.0 - exp(-dt * (6.0 + 12.0 * skill)); man.yaw = lerp_angle(man.yaw, wy + sin(n * 0.07) * 0.02 * (1.3 - skill), k); man.pitch = lerpf(man.pitch, wp + cos(n * 0.09) * 0.015 * (1.3 - skill), k)
		var off := absf(wrapf(wy - man.yaw, -PI, PI)); o.aim = far > 6.0; if off < 0.05 + 0.3 / far: o.fire = true; o.fired = n % 9 == 0
		o.move = Vector2(sin(n * 0.03), 0.0 if far < 18.0 else 0.6); return o
	again -= dt; if again <= 0.0 or leg >= path.size(): again = 1.2; path = g.lane.way(man.position, g.lane.near(foe.feet())); leg = 1
	if leg < path.size():
		var to := path[leg] - man.position; to.y = 0.0; if to.length() < 0.45: leg += 1
		if to.length() > 0.05: man.yaw = lerp_angle(man.yaw, atan2(-to.x, -to.z), 1.0 - exp(-dt * 12.0)); man.pitch = lerpf(man.pitch, 0.0, 0.1); o.move = Vector2(0, 1); o.run = true
	stuck = stuck + dt if was.distance_to(man.position) < 0.01 else 0.0; was = man.position; if stuck > 0.6: o.jumped = true; o.jump = true; o.move = Vector2(1, 0.4); if stuck > 1.2: stuck = 0.0
	return o
