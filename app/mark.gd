extends Control

var symbol: String
var ink: Color
func _init(id: String, col: Color):
	symbol = id
	ink = col
	mouse_filter = MOUSE_FILTER_IGNORE
func line(points):
	draw_polyline(PackedVector2Array(points), ink, 1.9, true)
func _draw():
	draw_set_transform(Vector2.ZERO, 0, size / 24.0)
	match symbol:
		"play": draw_colored_polygon(PackedVector2Array([Vector2(5, 2), Vector2(22, 12), Vector2(5, 22)]), ink)
		"games":
			for x in [3, 9, 15]:
				draw_rect(Rect2(x, 4 if x != 9 else 2, 3, 17), ink)
		"download":
			line([Vector2(12, 2), Vector2(12, 16)])
			line([Vector2(5, 10), Vector2(12, 17), Vector2(19, 10)])
			line([Vector2(3, 16), Vector2(3, 21), Vector2(21, 21), Vector2(21, 16)])
		"friends":
			draw_circle(Vector2(9, 7), 4, ink, false, 1.9, true)
			draw_arc(Vector2(9, 21), 7.5, PI, TAU, 20, ink, 1.9, true)
			draw_arc(Vector2(16, 7), 4, -1.5, 1.5, 16, ink, 1.9, true)
			draw_arc(Vector2(15, 21), 7.5, -1.4, 0, 16, ink, 1.9, true)
		"party":
			draw_arc(Vector2(12, 12), 8.5, PI, TAU, 24, ink, 2.1, true)
			line([Vector2(20.5, 12), Vector2(20.5, 18), Vector2(14, 21)])
			for x in [1.5, 18.0]: draw_rect(Rect2(x, 12, 4.5, 7), ink)
		"clips":
			line([Vector2(3, 6), Vector2(15, 6), Vector2(15, 18), Vector2(3, 18), Vector2(3, 6)])
			draw_colored_polygon(PackedVector2Array([Vector2(16.5, 12), Vector2(22, 7.5), Vector2(22, 16.5)]), ink)
			draw_circle(Vector2(9, 12), 2.4, ink)
		"wifi":
			for rad in [7, 12, 17]: draw_arc(Vector2(12, 21), rad, -2.32, -0.82, 20, ink, 2, true)
			draw_circle(Vector2(12, 21), 1.8, ink)
		"star", "filled":
			var pts = PackedVector2Array()
			for i in 11: pts.append(Vector2(12, 12) + Vector2.UP.rotated(i * PI / 5) * (10 if i % 2 == 0 else 5))
			if symbol == "filled": draw_colored_polygon(pts, ink)
			else: line(pts)
		"clock":
			draw_circle(Vector2(12, 12), 9, ink, false, 2, true)
			line([Vector2(12, 6), Vector2(12, 12), Vector2(17, 15)])
		"power":
			draw_arc(Vector2(12, 13), 8.5, -PI/2 + 0.65, PI*1.5 - 0.65, 32, ink, 2.4, true)
			draw_line(Vector2(12, 2), Vector2(12, 12), ink, 2.4, true)
		"settings":
			for i in 3:
				var x = 8 if i == 1 else 16
				var y = 5 + i * 7
				line([Vector2(2, y), Vector2(22, y)])
				draw_circle(Vector2(x, y), 3, ink)
