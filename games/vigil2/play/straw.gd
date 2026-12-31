extends "foe.gd"
# The target to practise on: stands, takes everything, goes back to its place. It shows how a body gives way to each blow.
const HOME_AFTER := 1.2; const NEAR_HOME := 0.25
var peace := 0.0
func kind() -> String: return "cloth"
func _physics_process(dt: float) -> void:
	peace = peace + dt if state == "ground" and stop == 0 else 0.0; var to := home - position; to.y = 0; orders.way = Vector3.ZERO
	if peace > HOME_AFTER and to.length() > NEAR_HOME: orders.way = to.normalized() * 0.5
	elif peace > HOME_AFTER: yaw = rotate_toward(yaw, home_yaw, 4.0 * dt)
	super(dt)
