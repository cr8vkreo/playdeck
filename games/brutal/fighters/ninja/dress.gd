extends RefCounted
# Sumiro. The game calls dress(body) once, coat(body, 1) for a mirror match.
const Dresser := preload("../dresser.gd")

static func dress(body: Node3D) -> void:
	Dresser.paint(body, (Dresser as Script).resource_path.get_base_dir() + "/ninja",
		{glow_color = Color("ff7a1f"), rim_color = Color("ffd2a0"), shadow_tint = Color("6d62a0")},
		{glow_color = Color("2fe0c8"), rim_color = Color("b0fff2"), shadow_tint = Color("6a6496")})
	var k: Skeleton3D = body.find_children("*", "Skeleton3D", true, false)[0]
	Dresser.swing(k, [["Braid1", "Braid5", 0.5, 0.25, 3.5, 0.02], ["TailA1", "TailA3", 0.7, 0.4, 3.0, 0.03], ["TailB1", "TailB3", 0.7, 0.4, 3.0, 0.03]],
		[["LeftUpperLeg", 0.085, 0.42, Vector3(0, 0.2, 0)], ["RightUpperLeg", 0.085, 0.42, Vector3(0, 0.2, 0)], ["UpperChest", 0.12, 0.36, Vector3(0, 0.05, 0)], ["Spine", 0.11, 0.3, Vector3(0, 0.0, 0)]])
	Dresser.flame(body, k, "Braid5", Vector3(0, 0.15, 0))

static func coat(body: Node3D, number: int) -> void:
	Dresser.coat(body, number)
	if body.has_meta("flame"): (body.get_meta("flame") as Node3D).call("paint", number)
