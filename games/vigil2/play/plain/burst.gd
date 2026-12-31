extends Node3D
# Sparks on steel and stone, dust from cloth, along the way of the blade. Plain, until fx/ has its own.
var pool: Array = []; var next := 0
func _ready() -> void: for i in 6: pool.append([make(0.012, Color("ffd9a0"), true), make(0.05, Color("b9a77e"), false)])
func make(size: float, c: Color, glow: bool) -> CPUParticles3D:
	var p := CPUParticles3D.new(); var b := BoxMesh.new(); b.size = Vector3(size, size, size * (5.0 if glow else 1.0)); var m := StandardMaterial3D.new(); m.albedo_color = c; if glow: m.emission_enabled = true; m.emission = c; m.emission_energy_multiplier = 3.0
	b.material = m; p.mesh = b; p.emitting = false; p.one_shot = true; p.explosiveness = 0.95; p.amount = 18 if glow else 26; p.lifetime = 0.35 if glow else 0.6; p.spread = 28.0; p.gravity = Vector3(0, -9, 0); p.initial_velocity_min = 2.0; p.initial_velocity_max = 7.0 if glow else 4.0
	p.scale_amount_min = 0.4; p.scale_amount_max = 1.2; if glow: p.particle_flag_align_y = true
	var fade := Curve.new(); fade.add_point(Vector2(0, 1)); fade.add_point(Vector2(1, 0)); p.scale_amount_curve = fade; add_child(p); return p
func hit(kind: String, strength: String, place: Vector3, way: Vector3) -> void:
	var p: CPUParticles3D = pool[next][0 if kind in ["steel", "stone"] else 1]; next = (next + 1) % pool.size(); p.global_position = place; p.direction = (way + Vector3.UP * 0.25).normalized(); p.initial_velocity_max = 5.0 if strength == "small" else 8.0; p.restart()
