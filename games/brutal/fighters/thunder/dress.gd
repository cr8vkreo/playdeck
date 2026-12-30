extends RefCounted
# Veldgrom. The game calls dress(body) once, coat(body, 1) for a mirror match.
const Dresser := preload("../dresser.gd")

static func dress(body: Node3D) -> void:
	Dresser.paint(body, (Dresser as Script).resource_path.get_base_dir() + "/thunder",
		{idle_glow = 0.75, glow_color = Color("8fa8ff"), rim_color = Color("a9c4ff"), shadow_tint = Color("6a70a8")},
		{idle_glow = 0.6, glow_color = Color("7dff6a"), rim_color = Color("b9ffb0"), shadow_tint = Color("667a86")})
	var k: Skeleton3D = body.find_children("*", "Skeleton3D", true, false)[0]
	k.add_child(preload("bell.gd").new())
	Dresser.swing(k, [["RopeA1", "RopeA3", 0.6, 0.35, 5.0, 0.02], ["RopeB1", "RopeB3", 0.6, 0.35, 5.0, 0.02],
		["KiltF1", "KiltF2", 1.6, 0.5, 4.0, 0.03], ["KiltB1", "KiltB2", 1.6, 0.5, 4.0, 0.03]],
		[["LeftUpperLeg", 0.13, 0.55, Vector3(0, 0.24, 0)], ["RightUpperLeg", 0.13, 0.55, Vector3(0, 0.24, 0)]])

static func coat(body: Node3D, number: int) -> void: Dresser.coat(body, number)
