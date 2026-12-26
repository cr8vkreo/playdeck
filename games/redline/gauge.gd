extends RefCounted
# The small instruments at the bottom right: an open rev counter made of ticks, and the nitrous bottle, whose glass shows what is left in it.
const LONG := 262.0; const TALL := 46.0
var shell: ArrayMesh; var shown := 0.0; var wave := 0.0; var was := 0.0; var vapour := 0.0
# Half as high as it is, along the bottle: a round foot, the body, the shoulder, the neck.
static func tall(x: float) -> float:
	if x < 14.0: var q := 1.0 - x / 14.0; return TALL * 0.5 * (0.45 + 0.55 * sqrt(maxf(0.0, 1.0 - q * q)))
	if x < 214.0: return TALL * 0.5
	if x < 246.0: return lerpf(TALL * 0.5, 8.0, smoothstep(0.0, 1.0, (x - 214.0) / 32.0))
	return 8.0
func build() -> void:
	var t := SurfaceTool.new(); t.begin(Mesh.PRIMITIVE_TRIANGLES); var rows := [-1.0, -0.72, -0.42, -0.20, 0.35, 0.82, 1.0]; var cols := [Color("0a2c66"), Color("2f7fe0"), Color("9fd0ff"), Color("1f66c8"), Color("0d3f8c"), Color("06204c"), Color("0f3a78")]; var xs: Array = []
	for i in 9: xs.append(i * 1.75)
	for i in 8: xs.append(39.0 + i * 25.0)
	for i in 9: xs.append(218.0 + i * 4.0)
	for i in xs.size() - 1: for j in rows.size() - 1:
		for q: Array in [[0, 0], [1, 0], [1, 1], [0, 0], [1, 1], [0, 1]]: var x: float = xs[i + q[0]]; t.set_color(cols[j + q[1]]); t.add_vertex(Vector3(x, TALL * 0.5 + rows[j + q[1]] * tall(x), 0))
	shell = t.commit()
func nitro(h: Control, at: Vector2, me: RefCounted, dt: float) -> void:
	if shell == null: build(); shown = me.nitro
	shown = lerpf(shown, me.nitro, 0.25); wave = lerpf(wave, 1.0 if me.burn > 0 else clampf(absf(me.nitro - was) * 60.0, 0.0, 0.7), 0.12); was = me.nitro; vapour = move_toward(vapour, float(me.burn > 0), dt * 5.0); var hot: Color = Color("35c3ff") if me.burn != 2 else Color("ff8a2a"); var c: float = h.clock
	if vapour > 0.02: for i in 4: h.slab(Rect2(at - Vector2(4 + i * 4, 4 + i * 4), Vector2(LONG + i * 8 - 4, TALL + 8 + i * 8)), Color(hot, 0.10 * vapour))
	# the braided line to the engine, and the valve
	var a := at + Vector2(276, TALL * 0.5); var line := PackedVector2Array(); for i in 13: var u := i / 12.0; line.append(a + Vector2(u * 62.0, sin(u * PI) * 13.0 - u * 10.0))
	h.draw_polyline(line, Color(0, 0, 0, 0.55), 9.0, true); h.draw_polyline(line, Color("9aa3ae"), 5.0, true); h.draw_polyline(line, Color("d8dee6"), 1.6, true)
	h.draw_mesh(shell, null, Transform2D(0.0, at))
	h.draw_rect(Rect2(at + Vector2(252, 11), Vector2(17, 24)), Color("7d5a16")); h.draw_rect(Rect2(at + Vector2(252, 13), Vector2(17, 6)), Color("f0c766")); h.draw_rect(Rect2(at + Vector2(256, 2), Vector2(8, 10)), Color("8f969f")); h.slab(Rect2(at + Vector2(249, -4), Vector2(22, 8)), Color("d3222c")); h.draw_rect(Rect2(at + Vector2(269, 17), Vector2(9, 12)), Color("b9c0c9"))
	h.draw_rect(Rect2(at + Vector2(228, 5), Vector2(3, 36)), Color(1, 1, 1, 0.0))
	h.lean(true, at.y + 32.0); h.txt("N2O", at + Vector2(16, 32), 25, h.ICE, 0, h.Kit.big()); h.lean(false)
	# the glass
	var g := Rect2(at + Vector2(76, 12), Vector2(138, 21)); h.slab(g.grow(3), Color("0a1626")); h.slab(g, Color(0.01, 0.02, 0.035, 1.0)); var n := clampf(shown, 0.0, 1.0); var end: float = g.position.x + g.size.x * n
	if n > 0.012:
		var top := PackedVector2Array([Vector2(g.position.x + 2, g.end.y - 1), Vector2(g.position.x + 2, g.position.y + 1)]); var slosh := 1.2 + 4.0 * wave
		for i in 7: var v := i / 6.0; top.append(Vector2(clampf(end + sin(v * 5.0 + c * 9.0) * slosh - v * 1.0, g.position.x + 3, g.end.x - 1), g.position.y + 1 + v * (g.size.y - 2)))
		var tone := PackedColorArray(); for p: Vector2 in top: tone.append(Color("0b3f9e").lerp(hot, clampf((p.x - g.position.x) / maxf(20.0, g.size.x * n), 0.0, 1.0)).lerp(Color.WHITE, 0.30 * vapour + 0.25 * vapour * sin(c * 40.0)))
		if n > 0.05: h.draw_polygon(top, tone)
		else: h.draw_rect(Rect2(g.position + Vector2(2, 1), Vector2(maxf(2.0, g.size.x * n), g.size.y - 2)), h.RED if fmod(c * 2.0, 1.0) < 0.5 else hot)
		for i in 7: var u := fmod(i * 0.37 + c * (0.10 + 0.9 * vapour) * (1.0 + i * 0.13), 1.0); var p := Vector2(lerpf(g.position.x + 6, end - 5, 1.0 - u), g.position.y + 6 + 9.0 * fmod(i * 0.61 + sin(c + i) * 0.06, 1.0)); if p.x > g.position.x + 5 and end - g.position.x > 22: h.draw_circle(p, 1.2 + (i % 3) * 0.6, Color(1, 1, 1, 0.55))
	for i in 3: h.draw_rect(Rect2(g.position.x + g.size.x * (i + 1) * 0.25, g.end.y - 7, 1.5, 7), Color(1, 1, 1, 0.45))
	h.draw_rect(Rect2(g.position + Vector2(4, 3), Vector2(g.size.x - 8, 3)), Color(1, 1, 1, 0.30))
	if n > 0.985: h.rim(g.grow(3), Color(hot, 0.55 + 0.35 * sin(c * 5.0)), 2.0)
func revs(h: Control, c: Vector2, me: RefCounted, needle: float, speed: int, unit: String, moving: bool) -> void:
	for i in 5: h.draw_circle(c, 92.0 + i * 9.0, Color(0, 0, 0, 0.085))
	var a0 := PI * 0.75; var a1 := PI * 2.0; var hot := needle > 0.875
	for i in 46:
		var u := i / 45.0; var q := lerpf(a0, a1, u); var d := Vector2(cos(q), sin(q)); var red := u > 0.88; var lit := u <= needle; var big := i % 5 == 0
		h.draw_line(c + d * (96.0 if big else 102.0), c + d * 116.0, (h.RED if red or hot else Color.WHITE.lerp(h.GOLD, smoothstep(0.55, 0.88, u))) if lit else Color(h.RED, 0.42) if red else Color(1, 1, 1, 0.22), 4.0 if lit else 2.5, true)
	h.arc(c, 122.0, a0, a1, Color(1, 1, 1, 0.16), 1.5)
	h.lean(true, c.y + 18.0); h.edge(str(speed), c + Vector2(0, 18), 66, h.ICE, 1, 5); h.lean(false); h.txt(unit, c + Vector2(0, 42), 16, h.DIM, 1)
	var g := "R" if me.gear < 0 else str(me.gear) if moving else "N"; var shift: bool = hot and me.gear < 6 and me.gear > 0 and me.manual; h.edge(g, c + Vector2(66, 100), 50, (h.RED if fmod(h.clock * 12.0, 1.0) < 0.5 else h.GOLD) if shift else h.GOLD if me.gear > 0 else h.RED, 1, 5)
	for q: Array in [["ABS", me.abs_on > 0.0, -34.0], ["TCS", me.tcs_on > 0.0 and not me.slide, 14.0]]: if q[1]: h.txt(q[0], c + Vector2(q[2], 72), 17, h.GOLD, 1)
