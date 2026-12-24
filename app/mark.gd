extends Control
# The launcher's small line icons. As a node, or painted on anything else.

var symbol: String
var ink: Color
func _init(id: String, col: Color):
	symbol = id
	ink = col
	mouse_filter = MOUSE_FILTER_IGNORE

func _draw(): paint(self, symbol, Rect2(Vector2.ZERO, size), ink)

static func line(on: CanvasItem, points, ink: Color, w := 1.9):
	on.draw_polyline(PackedVector2Array(points), ink, w, true)

static func paint(on: CanvasItem, symbol: String, where: Rect2, ink: Color):
	on.draw_set_transform(where.position, 0, where.size / 24.0)
	match symbol:
		"play": on.draw_colored_polygon(PackedVector2Array([Vector2(5, 2), Vector2(22, 12), Vector2(5, 22)]), ink)
		"games":
			for x in [3, 9, 15]:
				on.draw_rect(Rect2(x, 4 if x != 9 else 2, 3, 17), ink)
		"store":
			line(on, [Vector2(3.5, 7.5), Vector2(20.5, 7.5), Vector2(21.5, 21.5), Vector2(2.5, 21.5), Vector2(3.5, 7.5)], ink, 2.0)
			on.draw_arc(Vector2(12, 8), 4.2, PI, TAU, 18, ink, 2.0, true)
			on.draw_arc(Vector2(12, 11.5), 4.2, 0, PI, 18, ink, 2.0, true)
		"download":
			line(on, [Vector2(12, 2), Vector2(12, 16)], ink)
			line(on, [Vector2(5, 10), Vector2(12, 17), Vector2(19, 10)], ink)
			line(on, [Vector2(3, 16), Vector2(3, 21), Vector2(21, 21), Vector2(21, 16)], ink)
		"friends":
			on.draw_circle(Vector2(9, 7), 4, ink, false, 1.9, true)
			on.draw_arc(Vector2(9, 21), 7.5, PI, TAU, 20, ink, 1.9, true)
			on.draw_arc(Vector2(16, 7), 4, -1.5, 1.5, 16, ink, 1.9, true)
			on.draw_arc(Vector2(15, 21), 7.5, -1.4, 0, 16, ink, 1.9, true)
		"party":
			on.draw_arc(Vector2(12, 12), 8.5, PI, TAU, 24, ink, 2.1, true)
			line(on, [Vector2(20.5, 12), Vector2(20.5, 18), Vector2(14, 21)], ink)
			for x in [1.5, 18.0]: on.draw_rect(Rect2(x, 12, 4.5, 7), ink)
		"clips":
			line(on, [Vector2(3, 6), Vector2(15, 6), Vector2(15, 18), Vector2(3, 18), Vector2(3, 6)], ink)
			on.draw_colored_polygon(PackedVector2Array([Vector2(16.5, 12), Vector2(22, 7.5), Vector2(22, 16.5)]), ink)
			on.draw_circle(Vector2(9, 12), 2.4, ink)
		"wifi":
			for rad in [7, 12, 17]: on.draw_arc(Vector2(12, 21), rad, -2.32, -0.82, 20, ink, 2, true)
			on.draw_circle(Vector2(12, 21), 1.8, ink)
		"star", "filled":
			var pts = PackedVector2Array()
			for i in 11: pts.append(Vector2(12, 12) + Vector2.UP.rotated(i * PI / 5) * (10 if i % 2 == 0 else 5))
			if symbol == "filled": on.draw_colored_polygon(pts, ink)
			else: line(on, pts, ink)
		"clock":
			on.draw_circle(Vector2(12, 12), 9, ink, false, 2, true)
			line(on, [Vector2(12, 6), Vector2(12, 12), Vector2(17, 15)], ink)
		"power":
			on.draw_arc(Vector2(12, 13), 8.5, -PI/2 + 0.65, PI*1.5 - 0.65, 32, ink, 2.4, true)
			on.draw_line(Vector2(12, 2), Vector2(12, 12), ink, 2.4, true)
		"settings":
			for i in 3:
				var x = 8 if i == 1 else 16
				var y = 5 + i * 7
				line(on, [Vector2(2, y), Vector2(22, y)], ink)
				on.draw_circle(Vector2(x, y), 3, ink)
		"mic", "mic_off":
			line(on, [Vector2(9, 11), Vector2(9, 6)], ink, 1.0)
			on.draw_arc(Vector2(12, 6), 3.2, PI, TAU, 16, ink, 2.0, true)
			on.draw_arc(Vector2(12, 11), 3.2, 0, PI, 16, ink, 2.0, true)
			line(on, [Vector2(8.8, 6), Vector2(8.8, 11)], ink, 2.0)
			line(on, [Vector2(15.2, 6), Vector2(15.2, 11)], ink, 2.0)
			on.draw_arc(Vector2(12, 11), 6.6, 0, PI, 24, ink, 2.0, true)
			line(on, [Vector2(12, 17.6), Vector2(12, 21.5)], ink, 2.0)
			line(on, [Vector2(8, 21.5), Vector2(16, 21.5)], ink, 2.0)
			if symbol == "mic_off": line(on, [Vector2(4, 3), Vector2(20, 21)], ink, 2.4)
		"chat":
			line(on, [Vector2(3, 4), Vector2(21, 4), Vector2(21, 16), Vector2(11, 16), Vector2(6, 21), Vector2(6, 16), Vector2(3, 16), Vector2(3, 4)], ink, 2.0)
			for x in [8, 12, 16]: on.draw_circle(Vector2(x, 10), 1.3, ink)
		"leave":
			line(on, [Vector2(13, 3), Vector2(4, 3), Vector2(4, 21), Vector2(13, 21)], ink, 2.0)
			line(on, [Vector2(9, 12), Vector2(21, 12)], ink, 2.0)
			line(on, [Vector2(16.5, 7), Vector2(21.5, 12), Vector2(16.5, 17)], ink, 2.0)
		"trophy":
			on.draw_colored_polygon(PackedVector2Array([Vector2(6, 2.5), Vector2(18, 2.5), Vector2(17.4, 8.5), Vector2(15.6, 12), Vector2(13.4, 13.8), Vector2(13.4, 17.5), Vector2(17, 21.5), Vector2(7, 21.5), Vector2(10.6, 17.5), Vector2(10.6, 13.8), Vector2(8.4, 12), Vector2(6.6, 8.5)]), ink)
			on.draw_arc(Vector2(5.6, 7), 3.1, PI/2, PI*1.5, 12, ink, 1.7, true)
			on.draw_arc(Vector2(18.4, 7), 3.1, -PI/2, PI/2, 12, ink, 1.7, true)
		"crown": on.draw_colored_polygon(PackedVector2Array([Vector2(3, 19), Vector2(2, 7), Vector2(7.5, 12), Vector2(12, 4), Vector2(16.5, 12), Vector2(22, 7), Vector2(21, 19)]), ink)
		"eye":
			var pts := PackedVector2Array()
			for i in 13: pts.append(Vector2(2 + i * 20 / 12.0, 12 - 7 * sin(i * PI / 12)))
			for i in 13: pts.append(Vector2(22 - i * 20 / 12.0, 12 + 7 * sin(i * PI / 12)))
			line(on, pts, ink, 1.9)
			on.draw_circle(Vector2(12, 12), 3.2, ink)
		"volume":
			on.draw_colored_polygon(PackedVector2Array([Vector2(2, 9), Vector2(6, 9), Vector2(12, 4), Vector2(12, 20), Vector2(6, 15), Vector2(2, 15)]), ink)
			for rad in [4.5, 8.5]: on.draw_arc(Vector2(12.5, 12), rad, -0.9, 0.9, 14, ink, 2.0, true)
		"add":
			line(on, [Vector2(12, 4), Vector2(12, 20)], ink, 2.4)
			line(on, [Vector2(4, 12), Vector2(20, 12)], ink, 2.4)
		"flag":
			line(on, [Vector2(6, 3), Vector2(6, 22)], ink, 2.4)
			on.draw_colored_polygon(PackedVector2Array([Vector2(7, 4), Vector2(20, 4), Vector2(16, 9), Vector2(20, 14), Vector2(7, 14)]), ink)
		"back": line(on, [Vector2(15, 4), Vector2(7, 12), Vector2(15, 20)], ink, 2.4)
		"next": line(on, [Vector2(9, 5), Vector2(16, 12), Vector2(9, 19)], ink, 2.2)
	on.draw_set_transform(Vector2.ZERO)
