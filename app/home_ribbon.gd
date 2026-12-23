extends "home_columns.gd"
# The "Ribbon" theme: a row of icons across the screen, the chosen one's list
# running down from it and rolling up behind the row, over a band of light.
const GAP := 148.0
const LINE := 72.0

func _draw():
	hits.clear()
	var a := entrance*(1.0 - zoom)
	var n := 0
	draw_brand(Vector2(52, 46), a)
	draw_status(draw_power(size.x - 40.0, 46.0, a), 46.0, a, WHITE, true)
	n = icon("power", Rect2(size.x - 40.0 - 98.0 + 15.0, 36.0, 20, 20), Color(1, 1, 1, a), n)
	var come := 1.0 - pow(1.0 - entrance, 3.0)
	var ax := maxf(250.0, size.x*0.235)
	var iy := size.y*0.31
	if on_games() or launching: draw_chosen(Vector2(size.x*0.76, size.y*0.47), 0.98, come)
	if not columns.is_empty():
		draw_list(ax, iy, a, clampf(1.0 - absf(col - slide)*1.6, 0.0, 1.0))
		for i in columns.size():
			var d := i - slide
			var near := 1.0 - clampf(absf(d), 0.0, 1.0)
			var x := ax + d*GAP + signf(d)*minf(absf(d), 1.0)*22.0 + (1.0 - come)*(400.0 + i*160.0)
			var fade := a*clampf((x + 60.0)/160.0, 0.0, 1.0)*lerpf(0.55, 1.0, near)
			if x < -90 or x > size.x + 90 or fade <= 0.0: continue
			var px := lerpf(42.0, 70.0, near)
			if near > 0.02:
				var g := 190.0 + 14.0*sin(t*2.4)
				draw_texture_rect(halo, Rect2(x - g/2, iy - g/2, g, g), false, Color(1, 1, 1, 0.8*near*a))
			n = icon(columns[i].icon, Rect2(x - px/2, iy - px/2, px, px), Color(1, 1, 1, fade), n)
			text(Vector2(x - 100, iy + 66), columns[i].label, 19, Color(1, 1, 1, a*near), HORIZONTAL_ALIGNMENT_CENTER, 200, bold)
			bubble(Vector2(x + px*0.55, iy - px*0.5), count_of(columns[i].key), fade)
			hits.append([Rect2(x - GAP/2, iy - 60, GAP, 136), "column", i])
	for i in range(n, marks.size()): marks[i].visible = false
	draw_ticker()

func draw_list(ax: float, iy: float, a: float, calm: float):
	var c := here()
	var at: float = roll.get(c.key, 0.0)
	var low := iy + 118.0
	for i in c.items.size():
		var item: Dictionary = c.items[i]
		var d: float = i - at
		# Rows above the chosen one jump over the icons.
		var y: float = low + d*LINE if d >= 0.0 else lerpf(low, iy - 96.0, minf(1.0, -d)) + minf(0.0, d + 1.0)*LINE*0.8
		if y > size.y - 110.0 or y < 92.0: continue
		var near := 1.0 - clampf(absf(d), 0.0, 1.0)
		var fade := a*calm*lerpf(0.62, 1.0, near)*clampf((size.y - 100.0 - y)/70.0, 0.0, 1.0)*(1.0 if d >= 0.0 else clampf(1.25 + d*0.55, 0.0, 1.0))
		if d < 0.0 and d > -1.0: fade *= 1.0 - sin(-d*PI)*0.85
		var x := ax - 26.0
		if item.has("tile"):
			var s := lerpf(0.125, 0.16, near)
			draw_case(tiles[item.tile], Vector2(x + 24, y + 22), s, 0.0, Color(1, 1, 1, fade), 0.0)
		elif item.has("pic"): Picture.paint(self, Vector2(x + 24, y + 22), lerpf(18.0, 24.0, near), item.pic, item.title, fade)
		else: draw_circle(Vector2(x + 24, y + 22), lerpf(4.0, 7.0, near), Color(1, 1, 1, fade), true, -1.0, true)
		if near > 0.3:
			var glow := 0.10 + 0.05*sin(t*3.2)
			draw_polygon(PackedVector2Array([Vector2(x + 62, y - 8), Vector2(x + 520, y - 8), Vector2(x + 520, y + 52), Vector2(x + 62, y + 52)]), PackedColorArray([Color(1, 1, 1, glow*near*fade), Color(1, 1, 1, 0), Color(1, 1, 1, 0), Color(1, 1, 1, glow*near*fade)]))
		text(Vector2(x + 72, y + 20), item.title, int(lerpf(20.0, 26.0, near)), Color(1, 1, 1, fade), HORIZONTAL_ALIGNMENT_LEFT, 440, bold if near > 0.5 else font)
		if item.get("sub", "") != "": text(Vector2(x + 72, y + 43), item.sub, 16, Color(Look.accent.lerp(WHITE, 0.5), fade*0.95), HORIZONTAL_ALIGNMENT_LEFT, 440)
		hits.append([Rect2(x, y - 12, 520, LINE - 4), "row", i])
