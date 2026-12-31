extends CanvasLayer
# Health and breath as two plain bars, health and stance of the foe you look at or last struck, and the buttons while paused, until ui/hud.gd is there.
var who: Node3D; var bars := {}; var help := Label.new(); var hint := Label.new(); var ring: Node; var foe: Node3D; var foe_t := 0.0; var cross: Array = []; var count := Label.new(); var beaten := Label.new()
func listen(r: Node) -> void:
	ring = r; who = r.player; process_mode = Node.PROCESS_MODE_ALWAYS
	for b: Array in [["health", "a33b34", 0, 28, 260, 9], ["breath", "7d9a5a", 0, 44, 260, 9], ["foe", "a33b34", 1, -64, 420, 8], ["stance", "c9a94a", 1, -52, 420, 4]]:
		var back := ColorRect.new(); back.color = Color(0, 0, 0, 0.45); add_child(back)
		if b[2] == 1: back.set_anchors_preset(Control.PRESET_CENTER_BOTTOM); back.offset_left = -b[4] / 2.0; back.offset_right = b[4] / 2.0; back.offset_top = b[3]; back.offset_bottom = b[3] + b[5]
		else: back.position = Vector2(32, b[3]); back.size = Vector2(b[4], b[5])
		var f := ColorRect.new(); f.color = Color(b[1]); f.size = Vector2(b[4], b[5]); back.add_child(f); bars[b[0]] = f
	help.text = "Paused\n\nMove: left stick, WASD.  Look: right stick, mouse\nLight: RB, left button.  Heavy (hold: charge): RT, F\nJump: A, Space.  Roll (hold: sprint): B, Shift.  Guard: LB, right button\nLock on: R3, Q.  Next weapon: D-pad right, 1, 2 and 3.\nBow: LB, right button aims; hold RB, left button and let go; RT, F: heavy.    Use: Y, E\nGo on: Menu, Esc.  Leave: F10"
	help.add_theme_font_size_override("font_size", 24); help.set_anchors_preset(Control.PRESET_CENTER); help.grow_horizontal = Control.GROW_DIRECTION_BOTH; help.grow_vertical = Control.GROW_DIRECTION_BOTH; help.visible = false; add_child(help)
	hint.add_theme_font_size_override("font_size", 22); hint.set_anchors_preset(Control.PRESET_CENTER_BOTTOM); hint.offset_top = -120; hint.grow_horizontal = Control.GROW_DIRECTION_BOTH; add_child(hint)
	count.add_theme_font_size_override("font_size", 20); count.position = Vector2(32, 58); add_child(count)
	beaten.add_theme_font_size_override("font_size", 20); beaten.set_anchors_preset(Control.PRESET_TOP_RIGHT); beaten.offset_left = -200; beaten.offset_right = -32; beaten.offset_top = 24; beaten.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT; add_child(beaten); beaten.text = "Beaten 0"
	r.events.beaten.connect(func(n: int) -> void: beaten.text = "Beaten %d" % n)
	for i in 5: var c := ColorRect.new(); c.color = Color(1, 1, 1, 0.95); c.size = Vector2(3, 3) if i == 0 else Vector2(12, 3) if i < 3 else Vector2(3, 12); add_child(c); cross.append(c)
	r.stone.near_mark.connect(func(w: String) -> void: hint.text = "" if w == "" else ("Y / E: call " + w)); r.events.struck.connect(func(by: Node3D, whom: Node3D, _d: float, _s: float) -> void: if by == who: foe = whom; foe_t = 4.0)
func part(b: String, long: float, x: float) -> void: bars[b].size.x = long * clampf(x, 0.0, 1.0)
func _process(dt: float) -> void:
	foe_t -= dt; if ring.eye.foe: foe = ring.eye.foe; foe_t = 1.5
	var b: RefCounted = who.bow; count.text = "Arrows  %d" % b.arrows if b.has() else ""; var mid := get_viewport().get_visible_rect().size / 2; var gap := lerpf(22.0, 7.0, b.power if b.drawing() else 0.0)          # the cross closes as he draws
	for i in 5: cross[i].visible = b.up and not get_tree().paused; cross[i].position = mid + [Vector2.ZERO, Vector2(-gap - 6, 0), Vector2(gap + 6, 0), Vector2(0, -gap - 6), Vector2(0, gap + 6)][i] - cross[i].size / 2
	beaten.visible = ring.waves.on
	part("health", 260, who.health / who.health_all); part("breath", 260, who.breath / who.feel.breath.all); help.visible = get_tree().paused; var see: bool = foe != null and foe_t > 0.0 and foe.mind != null; bars.foe.get_parent().visible = see; bars.stance.get_parent().visible = see
	if see: part("foe", 420, foe.health / foe.health_all); part("stance", 420, foe.stance / foe.stance_all)
func _unhandled_key_input(e: InputEvent) -> void: if e.is_pressed() and e.physical_keycode == KEY_F10: ring.leave()
