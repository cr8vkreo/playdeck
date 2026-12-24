extends "home_columns.gd"
# The "Edge" theme: tall panels standing side by side, only their curved edges
# showing. Moving across slides the next one open. Light panels, dark writing.
const SPINE := 58.0
const TOP := 92.0
const FOOT := 88.0

func edge(i: float) -> float:
	var room := size.x - 70.0 - SPINE*columns.size()
	return 22.0 + i*SPINE + room*smoothstep(0.0, 1.0, clampf(i - slide, 0.0, 1.0))

# The left border bends in at the top and out at the foot.
func border(x: float, shift := 0.0) -> PackedVector2Array:
	var pts := PackedVector2Array()
	var h := size.y - TOP - FOOT
	for k in 25:
		var u := k/24.0
		var bend := 20.0*smoothstep(0.0, 0.32, u) - 9.0*smoothstep(0.62, 1.0, u)
		pts.append(Vector2(x + bend + shift, TOP + h*u))
	return pts

func _draw():
	hits.clear()
	var a := entrance*(1.0 - zoom)
	var come := 1.0 - pow(1.0 - entrance, 3.0)
	var n := 0
	draw_brand(Vector2(52, 46), a)
	draw_status(draw_power(size.x - 40.0, 46.0, a), 46.0, a, WHITE, true)
	n = icon("power", Rect2(size.x - 40.0 - 98.0 + 15.0, 36.0, 20, 20), Color(1, 1, 1, a), n)
	for i in columns.size():
		var x := edge(i) + (1.0 - come)*(size.x*0.6 + i*130.0)
		var right := (edge(i + 1) if i + 1 < columns.size() else size.x - 22.0) + (1.0 - come)*(size.x*0.6 + i*130.0 + 130.0)
		var open := 1.0 - clampf(absf(i - slide), 0.0, 1.0)
		var left := border(x)
		# A shadow on the panel behind.
		var dark := left.duplicate()
		for p in border(x, -16.0).size(): dark.append(border(x, -16.0)[24 - p])
		draw_colored_polygon(dark, Color(Look.dark, 0.20*a))
		var end := border(right + 24.0)
		var pts := PackedVector2Array()
		var cols := PackedColorArray()
		var lit := Color.WHITE.lerp(Look.accent, 0.10)
		var dim := Look.accent.lerp(Look.muted, 0.35).lerp(Color.WHITE, 0.25)
		var shut := Look.top.lerp(Look.accent, 0.35 + 0.08*(i % 2))
		for k in 25:
			var u := k/24.0
			pts.append(left[k])
			cols.append(Color(shut.lerp(lit.lerp(dim, u*u), open), 0.96*a))
		for k in range(24, -1, -1):
			var u := k/24.0
			pts.append(Vector2(maxf(minf(end[k].x, size.x - 10.0), left[k].x + 2.0), end[k].y))
			cols.append(Color(shut.darkened(0.16).lerp(lit.lerp(dim, u), open), 0.96*a))
		draw_polygon(pts, cols)
		draw_polyline(left, Color(1, 1, 1, 0.9*a), 2.0, true)
		# The name stands along the edge.
		var my := TOP + (size.y - TOP - FOOT)*0.5
		var tone := WHITE.lerp(Look.ink, open)
		draw_set_transform(Vector2(x + 46, my + 150), -PI/2, Vector2.ONE)
		text(Vector2.ZERO, columns[i].label.to_upper(), 22, Color(tone, a), HORIZONTAL_ALIGNMENT_CENTER, 300, display, open < 0.5)
		draw_set_transform(Vector2.ZERO)
		n = icon(columns[i].icon, Rect2(x + 25, TOP + 22, 24, 24), Color(tone, a), n)
		bubble(Vector2(x + 50, TOP + 22), count_of(columns[i].key), a)
		hits.append([Rect2(x, TOP, SPINE, size.y - TOP - FOOT), "column", i])
	if not columns.is_empty(): inside(edge(col) + SPINE + 26.0, a*clampf(1.0 - absf(col - slide)*2.4, 0.0, 1.0)*come)
	if launching: draw_chosen(Vector2(size.x*0.68, size.y*0.48), 0.98, 1.0)
	for i in range(n, marks.size()): marks[i].visible = false
	draw_ticker()

func inside(x: float, a: float):
	if a <= 0.02: return
	var c := here()
	var h := size.y - TOP - FOOT
	text(Vector2(x, TOP + 66), c.label.to_upper(), 44, Color(Look.ink, a), HORIZONTAL_ALIGNMENT_LEFT, -1, display, false)
	draw_rect(Rect2(x, TOP + 80, 90, 5), Color(Look.glow.lerp(Look.ink, 0.3), a))
	var wide := 430.0
	var at: float = roll.get(c.key, 0.0)
	var fit := int((h - 130.0)/68.0)
	var first := clampf(at - (fit - 1)*0.5, 0.0, maxf(0.0, c.items.size() - fit))
	for i in c.items.size():
		var item: Dictionary = c.items[i]
		var y: float = TOP + 106.0 + (i - first)*68.0
		if y < TOP + 74.0 or y > size.y - FOOT - 60.0: continue
		var near := 1.0 - clampf(absf(i - at), 0.0, 1.0)
		var r := Rect2(x - 4, y, wide, 60)
		draw_colored_polygon(rounded(r, 8), Color(1, 1, 1, 0.55*a))
		if near > 0.01:
			var hot := Look.ink.lerp(Look.accent, 0.12 + 0.06*sin(t*3.0))
			draw_polygon(PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]), PackedColorArray([Color(hot.lightened(0.22), near*a), Color(hot.lightened(0.22), near*a), Color(hot, near*a), Color(hot, near*a)]))
		var tone := Look.ink.lerp(WHITE, near)
		var tx := x + 18.0
		if item.has("pic"):
			Picture.paint(self, Vector2(x + 32, y + 30), 21, item.pic, item.title, a)
			tx = x + 66.0
		var sub: String = item.get("sub", "")
		text(Vector2(tx, y + (27 if sub != "" else 37)), item.title, 21, Color(tone, a), HORIZONTAL_ALIGNMENT_LEFT, wide - (tx - x) - 14, bold, false)
		if sub != "": text(Vector2(tx, y + 48), sub, 15, Color(tone, 0.8*a), HORIZONTAL_ALIGNMENT_LEFT, wide - (tx - x) - 14, font, false)
		hits.append([r, "row", i])
	var mid := Vector2((x + wide + edge(col + 1))/2.0 + 4.0 if col + 1 < columns.size() else (x + wide + size.x - 30.0)/2.0, size.y*0.48)
	if on_games():
		if not launching: draw_chosen(mid, 0.98, a)
	elif c.key == "station": Picture.paint(self, mid, 118, picture, profile, a)
	else:
		draw_circle(mid, 150, Color(Look.ink, 0.9*a), true, -1.0, true)
		draw_circle(mid, 158, Color(1, 1, 1, 0.9*a), false, 3.0, true)
		preload("mark.gd").paint(self, c.icon, Rect2(mid - Vector2(78, 78), Vector2(156, 156)), Color(1, 1, 1, a))
		draw_set_transform(Vector2.ZERO)
