extends RefCounted
# Letters, colours and button names that the display and the menu share. The look: bone and old gold on dark, thin lines, nothing that shines without a reason.
const Signs := preload("../signs.gd")
const BONE := Color("efe7d6"); const DIM := Color("b9b09d"); const GOLD := Color("e0bd6c"); const INK := Color("0d0c0b"); const RED := Color("b03a30"); const GREEN := Color("7f9d55")
const PAD := {b0 = "A", b1 = "B", b2 = "X", b3 = "Y", b4 = "BACK", b6 = "START", b7 = "L3", b8 = "R3", b9 = "L1", b10 = "R1", b14 = "D-pad right", t4 = "L2", t5 = "R2"}
const KEYS := {KEY_ESCAPE: "Esc", KEY_SPACE: "Space", KEY_SHIFT: "Shift", KEY_TAB: "Tab"}
static var pads := false          # a controller was touched last: names of its buttons, otherwise keys and mouse
static var fonts := {}
static func font(file: String) -> Font:
	if not fonts.has(file): var f := FontVariation.new(); f.base_font = Signs.into(load("res://fonts/%s.woff2" % file)); f.spacing_space = 3; f.opentype_features = {TextServerManager.get_primary_interface().name_to_tag("lnum"): 1}; fonts[file] = f          # wider gaps between words, and figures all of one height
	return fonts[file]
static func big() -> Font: return font("grenze-600")
static func bold() -> Font: return font("alegreya-800")
static func plain() -> Font: return font("alegreya-500")

# The page is never less than 1280 x 800, whatever the window: letters keep their size. Gives how much larger it is drawn.
static func page(c: Control) -> float: var v := c.get_viewport_rect().size; var k := minf(v.x / 1280.0, v.y / 800.0); c.scale = Vector2(k, k); c.size = v / k; return k

# What to press for an action of play/hands.gd, as it is written on what he holds: [[text, colour], ...]
static func names(keys: Dictionary, action: String, pad: bool) -> Array:
	var out := []
	for k: Variant in keys["keep_" + action]:
		if pad and k is String: out.append([Signs.b(PAD.get(k, k)), Signs.hue(PAD.get(k, k))])
		elif not pad and not k is String: out.append([("Left click" if k == -MOUSE_BUTTON_LEFT else "Right click" if k == -MOUSE_BUTTON_RIGHT else "Mouse %d" % -k) if k < 0 else key(k), BONE])
	return out
static func key(k: Key) -> String:          # what is printed on this keyboard
	if KEYS.has(k): return KEYS[k]
	var shown := DisplayServer.keyboard_get_keycode_from_physical(k) if DisplayServer.get_name() != "headless" else k
	return OS.get_keycode_string(shown if shown != 0 else k)

static func wide(s: String, px: int, f: Font) -> float: return f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
# side -1: begins at x, 0: its middle, 1: ends there. y: the middle of the capitals. Always with a dark edge, it stands on a moving picture.
static func write(c: CanvasItem, s: String, x: float, y: float, px: int, col: Color, f: Font, side := -1) -> void:
	var at := Vector2(x - wide(s, px, f) * (side + 1) * 0.5, y + px * 0.33); c.draw_string_outline(f, at, s, HORIZONTAL_ALIGNMENT_LEFT, -1, px, maxi(6, px / 4), Color(INK, col.a * 0.9)); c.draw_string(f, at, s, HORIZONTAL_ALIGNMENT_LEFT, -1, px, col)
# One button with its name; gives how wide it is.
static func coin_wide(text: String, h: float) -> float: return maxf(h, wide(text, int(h * 0.62), bold()) + h * 0.55)
static func coin(c: CanvasItem, x: float, y: float, h: float, text: String, hue := BONE, alpha := 1.0) -> float:
	var w := coin_wide(text, h); var b := StyleBoxFlat.new(); b.bg_color = Color(INK, 0.9 * alpha); b.border_color = Color(hue, alpha); b.set_border_width_all(2); b.set_corner_radius_all(int(h * (0.5 if w == h else 0.25))); c.draw_style_box(b, Rect2(x, y - h / 2, w, h))
	var px := int(h * 0.62); c.draw_string(bold(), Vector2(x + (w - wide(text, px, bold())) / 2, y + px * 0.34), text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, Color(hue.lerp(Color.WHITE, 0.35), alpha)); return w
# Buttons and words in one line: strings are words, arrays [text, colour] are buttons.
static func line_wide(parts: Array, px: int) -> float:
	var w := 0.0
	for p: Variant in parts: w += (coin_wide(p[0], px * 1.35) if p is Array else wide(p, px, plain())) + px * 0.4
	return w - px * 0.4
static func line(c: CanvasItem, parts: Array, x: float, y: float, px: int, col: Color, side := -1) -> void:
	x -= line_wide(parts, px) * (side + 1) * 0.5
	for p: Variant in parts:
		if p is Array: x += coin(c, x, y, px * 1.35, p[0], p[1], col.a) + px * 0.4
		else: write(c, p, x, y, px, col, plain()); x += wide(p, px, plain()) + px * 0.4
