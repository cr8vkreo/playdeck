extends "works.gd"
# Wagons and an engine. Every one is a piece of its own, so that it can stand on a siding or go along with a train.
# Its middle is at the origin, it is long along z and its front looks to -z.
const LONG := {box = 12.6, flat = 12.6, tank = 12.6, open = 12.6, nine = 12.6, engine = 15.4}
var kind := ""; var wheels: Array = []; var lamp: SpotLight3D;
func g(how := {}) -> Dictionary: how.solid = false; how.skirt = false; how.low = false; return how
func hull(mid: Vector3, size: Vector3, k := "steel") -> void: var s := BoxShape3D.new(); s.size = size; solid(k, s, Transform3D(Basis(), mid))
func frame(long: float, tint: Color) -> void:
	var dark := Color(0.13, 0.13, 0.14); box("paint", Vector3(0, 0.98, 0), Vector3(2.5, 0.26, long - 0.5), tint * 0.6, g()); box("paint", Vector3(0, 0.78, 0), Vector3(0.7, 0.24, long - 2.0), dark, g())
	for z: float in [-1.0, 1.0]:
		var c := z * (long * 0.5 - 2.3); box("paint", Vector3(0, 0.62, c), Vector3(0.5, 0.34, 1.9), dark, g()); box("paint", Vector3(0, 0.94, z * (long * 0.5 + 0.12)), Vector3(0.24, 0.22, 0.75), dark, g())
		for x: float in [-1.0, 1.0]:
			box("paint", Vector3(x * 0.98, 0.50, c), Vector3(0.14, 0.30, 2.3), dark * 1.5, g()); box("paint", Vector3(x * 0.98, 0.52, c), Vector3(0.20, 0.44, 0.5), dark * 1.2, g())
			for a: float in [-0.85, 0.85]: lathe("paint", Transform3D(Basis(Vector3.FORWARD, PI / 2), Vector3(x * 0.72 - 0.07, 0.44, c + a)), [[0.0, 0.0, 0.6], [0.40, 0.0, 0.9], [0.44, 0.03, 1.4], [0.44, 0.12, 1.4], [0.40, 0.14, 0.8], [0.0, 0.14, 0.7]], 14, Color(0.30, 0.27, 0.25), false)
	hull(Vector3(0, 0.62, 0), Vector3(2.3, 0.9, long - 0.4))
func make(what: String, tint: Color, name_ := "") -> void:
	kind = what; wet = true; luck.seed = hash(what + name_); var long: float = LONG[what]
	match what:
		"box", "nine":
			frame(long, tint); var h := 2.75; var y := 1.12 + h * 0.5; var open_ := what == "nine"
			if not open_: box("ribs", Vector3(0, y, 0), Vector3(2.66, h, long - 0.3), tint, g()); hull(Vector3(0, y, 0), Vector3(2.66, h, long - 0.3))
			else:                      # hollow, with the door on the right side of the train pushed back
				var l := long - 0.3; box("boards", Vector3(0, 1.13, 0), Vector3(2.6, 0.10, l), Color(0.5, 0.44, 0.36), g()); hull(Vector3(0, 1.10, 0), Vector3(2.6, 0.16, l), "wood"); box("ribs", Vector3(-1.29, y, 0), Vector3(0.08, h, l), tint, g()); hull(Vector3(-1.29, y, 0), Vector3(0.08, h, l))
				for z: float in [-1.0, 1.0]: box("ribs", Vector3(0, y, z * (l * 0.5 - 0.04)), Vector3(2.66, h, 0.08), tint, g()); hull(Vector3(0, y, z * (l * 0.5 - 0.04)), Vector3(2.66, h, 0.08)); box("ribs", Vector3(1.29, y, z * (l * 0.25 + 0.68)), Vector3(0.08, h, l * 0.5 - 1.36), tint, g()); hull(Vector3(1.29, y, z * (l * 0.25 + 0.68)), Vector3(0.08, h, l * 0.5 - 1.36))
				box("ribs", Vector3(1.29, 1.12 + h - 0.16, 0), Vector3(0.08, 0.32, 2.8), tint, g())
			box("paint", Vector3(0, 1.12 + h + 0.05, 0), Vector3(2.80, 0.12, long - 0.2), tint * 0.55, g()); box("paint", Vector3(0, 1.12 + h + 0.15, 0), Vector3(1.3, 0.10, long - 0.2), tint * 0.6, g()); box("ply", Vector3(0, 1.12 + h + 0.24, 0), Vector3(0.6, 0.05, long - 0.6), Color(0.4, 0.38, 0.36), g())
			for x: float in [-1.0, 1.0]:
				for z: float in [-1.0, 1.0]: box("paint", Vector3(x * 1.33, y, z * (long * 0.5 - 0.22)), Vector3(0.12, h, 0.16), tint * 0.7, g()); for i in 7: box("paint", Vector3(x * 1.41, 1.3 + i * 0.36, z * (long * 0.5 - 0.62)), Vector3(0.04, 0.04, 0.46), Color(0.6, 0.6, 0.58), g())
				for yy: float in [1.18, 1.12 + h - 0.08]: box("paint", Vector3(x * 1.37, yy, 0), Vector3(0.10, 0.09, 6.4), tint * 0.6, g())
				if x < 0 or not open_: box("ribs", Vector3(x * 1.375, y, 0), Vector3(0.09, h - 0.24, 2.7), tint * 1.18, g()); box("paint", Vector3(x * 1.44, 2.1, 1.1), Vector3(0.06, 0.5, 0.07), Color(0.7, 0.7, 0.66), g())
			if open_: box("ribs", Vector3(1.375, y, 2.76), Vector3(0.09, h - 0.24, 2.7), tint * 1.1, g()); box("paint", Vector3(1.44, 2.1, 1.66), Vector3(0.06, 0.5, 0.07), Color(0.7, 0.7, 0.66), g())
			for x: float in [-1.0, 1.0]: sign_(name_, Vector3(x * 1.40, 3.15, -3.9), PI / 2 * x, 0.52, Color("e6e0d0")); sign_("HALCYON  &  WESTERN", Vector3(x * 1.40, 2.62, -4.0), PI / 2 * x, 0.23, Color("e6e0d0"))
		"flat":
			frame(long, tint); box("boards", Vector3(0, 1.13, 0), Vector3(2.7, 0.08, long - 0.3), Color(0.52, 0.45, 0.36), g({turn = true})); hull(Vector3(0, 1.09, 0), Vector3(2.7, 0.16, long - 0.3), "wood")
			for x: float in [-1.0, 1.0]: for i in 7: box("paint", Vector3(x * 1.36, 1.05, -5.4 + i * 1.8), Vector3(0.08, 0.30, 0.12), tint * 0.6, g())
		"tank":
			frame(long, tint); lathe("paint", Transform3D(Basis(Vector3.RIGHT, -PI / 2), Vector3(0, 2.46, 5.7)), [[0.0, 0.0, 1.0], [0.9, 0.10, 1.0], [1.28, 0.42, 1.0], [1.32, 0.7, 1.0], [1.32, 3.7, 1.0], [1.35, 3.72, 0.8], [1.35, 3.86, 0.8], [1.32, 3.88, 1.0], [1.32, 7.5, 1.0], [1.35, 7.52, 0.8], [1.35, 7.66, 0.8], [1.32, 7.68, 1.0], [1.32, 10.7, 1.0], [1.28, 10.98, 1.0], [0.9, 11.3, 1.0], [0.0, 11.4, 1.0]], 26, tint, false)
			lathe("paint", Transform3D(Basis(), Vector3(0, 3.6, 0)), [[0.55, 0.0, 0.9], [0.55, 0.45, 1.0], [0.42, 0.55, 1.1], [0.0, 0.58, 1.1]], 18, tint * 0.9, false); for x: float in [-1.0, 1.0]: box("paint", Vector3(x * 1.30, 1.24, 0), Vector3(0.10, 0.10, 11.4), tint * 0.5, g()); sign_(name_, Vector3(x * 1.335, 2.5, 2.4), PI / 2 * x, 0.5, Color("22201d"))
			for z: float in [-4.6, 4.6]: box("paint", Vector3(0, 1.35, z), Vector3(2.2, 0.55, 0.35), tint * 0.5, g())
			hull(Vector3(0, 2.4, 0), Vector3(2.4, 2.7, 11.4))
		"open":
			frame(long, tint); for x: float in [-1.0, 1.0]: box("ribs", Vector3(x * 1.28, 1.72, 0), Vector3(0.10, 1.2, long - 0.4), tint, g()); hull(Vector3(x * 1.28, 1.72, 0), Vector3(0.10, 1.2, long - 0.4)); box("paint", Vector3(x * 1.30, 2.33, 0), Vector3(0.18, 0.10, long - 0.3), tint * 0.6, g())
			for z: float in [-1.0, 1.0]: box("ribs", Vector3(0, 1.72, z * (long * 0.5 - 0.25)), Vector3(2.6, 1.2, 0.10), tint, g())
			box("dirt", Vector3(0, 1.75, 0), Vector3(2.4, 0.9, long - 0.6), Color(0.35, 0.33, 0.33), g()); for i in 16: box("dirt", Vector3(luck.randf_range(-0.7, 0.7), 2.2 + luck.randf_range(-0.1, 0.25), -5.4 + i * 0.72), Vector3(luck.randf_range(0.5, 1.1), 0.5, luck.randf_range(0.5, 1.1)), Color(0.33, 0.31, 0.31) * luck.randf_range(0.8, 1.2), g({yaw = luck.randf() * TAU, pitch = 0.3, roll = 0.2})); hull(Vector3(0, 1.75, 0), Vector3(2.5, 1.3, long - 0.4))
		"engine":
			frame(long, tint); var c2 := Color(0.86, 0.66, 0.16); box("paint", Vector3(0, 1.20, 0), Vector3(2.9, 0.16, long), Color(0.16, 0.16, 0.17), g()); box("ribs", Vector3(0, 2.35, 1.9), Vector3(2.0, 2.2, 9.6), tint, g()); box("paint", Vector3(0, 3.50, 1.9), Vector3(2.1, 0.12, 9.7), tint * 0.6, g()); for i in 3: lathe("paint", Transform3D(Basis(), Vector3(0, 3.55, -0.6 + i * 2.4)), [[0.62, 0.0, 0.7], [0.62, 0.22, 1.0], [0.0, 0.24, 0.5]], 18, tint * 0.5, false)
			box("paint", Vector3(0, 2.65, -4.3), Vector3(2.8, 2.8, 2.6), tint, g()); box("paint", Vector3(0, 4.10, -4.3), Vector3(2.95, 0.12, 2.9), tint * 0.6, g()); box("paint", Vector3(0, 2.0, -6.4), Vector3(1.9, 1.5, 1.7), tint, g()); box("paint", Vector3(0, 1.0, -7.75), Vector3(2.7, 0.8, 0.16), c2, g())
			for i in 6: box("paint", Vector3(-1.1 + i * 0.44, 1.0, -7.84), Vector3(0.16, 0.8, 0.02), Color(0.10, 0.10, 0.10), g({roll = 0.5}))
			for x: float in [-1.0, 1.0]:
				box("paint", Vector3(x * 0.68, 3.30, -5.62), Vector3(1.05, 0.72, 0.04), Color(0.05, 0.07, 0.09), g()); box("paint", Vector3(x * 1.42, 3.25, -4.3), Vector3(0.04, 0.75, 1.5), Color(0.62, 0.52, 0.30), g()); box("paint", Vector3(x * 1.41, 1.62, 0), Vector3(0.05, 0.36, long - 0.4), c2, g()); sign_(name_, Vector3(x * 1.02, 2.5, 2.2), PI / 2 * x, 0.95, Color("f0ead8"))
				for i in 9: box("paint", Vector3(x * 1.38, 1.75, -2.4 + i * 1.12), Vector3(0.04, 1.0, 0.04), Color(0.7, 0.7, 0.68), g())
				box("paint", Vector3(x * 1.38, 2.26, 2.1), Vector3(0.05, 0.05, 9.2), Color(0.7, 0.7, 0.68), g())
			hull(Vector3(0, 2.35, 0.4), Vector3(2.7, 2.6, long - 1.0))
	finish()
