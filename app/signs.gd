extends RefCounted
# What is written on the buttons of the controller in your hands: A B X Y, or cross circle square triangle, or B A Y X with ZL and ZR. The one you touched last
# counts, so it changes at once when somebody picks up another.
const NAMES := {
	xbox = {A = "A", B = "B", X = "X", Y = "Y", L1 = "LB", R1 = "RB", L2 = "LT", R2 = "RT", START = "MENU", BACK = "VIEW"},
	sony = {A = "\u2715", B = "\u25cb", X = "\u25a1", Y = "\u25b3", L1 = "L1", R1 = "R1", L2 = "L2", R2 = "R2", START = "OPTIONS", BACK = "SHARE"},
	nintendo = {A = "B", B = "A", X = "Y", Y = "X", L1 = "L", R1 = "R", L2 = "ZL", R2 = "ZR", START = "+", BACK = "\u2212"}}
const HUES := {
	xbox = {A = Color("6cc04a"), B = Color("e2483d"), X = Color("3f8fe0"), Y = Color("f2c12e")},
	sony = {A = Color("7fa8e8"), B = Color("ef6f6c"), X = Color("d98cc8"), Y = Color("4fc7a4")},
	nintendo = {A = Color("e9e9ec"), B = Color("e9e9ec"), X = Color("e9e9ec"), Y = Color("e9e9ec")}}
const SAME := {LB = "L1", RB = "R1", LT = "L2", RT = "R2", MENU = "START", VIEW = "BACK", SELECT = "BACK"}
static var maker := "xbox"; static var last := -1; static var known := {}; static var find: RegEx
static func of(name: String, vendor := 0) -> String:          # who made a controller with this name
	var n := name.to_lower()
	if vendor == 0x054c: return "sony"
	if vendor == 0x057e: return "nintendo"
	if vendor == 0x045e: return "xbox"
	for w: String in ["dualsense", "dualshock", "playstation", "sony", "ps3", "ps4", "ps5"]: if w in n: return "sony"
	for w: String in ["nintendo", "switch", "joy-con", "joycon"]: if w in n: return "nintendo"
	return "sony" if n == "wireless controller" else "xbox"
static func meet(e: InputEvent) -> bool:          # true when the names have changed
	if not (e is InputEventJoypadButton and e.pressed or e is InputEventJoypadMotion and absf(e.axis_value) > 0.5) or e.device == last: return false
	last = e.device; var name := Input.get_joy_name(e.device); if not known.has(name): known[name] = of(name, int(Input.get_joy_info(e.device).get("vendor_id", 0)))
	var was := maker; maker = known[name]; return maker != was
static func b(what: String) -> String: return NAMES[maker].get(SAME.get(what, what), what)
static func hue(what: String) -> Color: return HUES[maker].get(what, Color("e9e9ec"))
# Before anything was pressed: whatever is plugged in first.
static func look() -> void: if last<0 and not Input.get_connected_joypads().is_empty(): var d:int=Input.get_connected_joypads()[0]; maker=of(Input.get_joy_name(d),int(Input.get_joy_info(d).get("vendor_id",0)))
# A line of help that names the buttons Cross, Circle, Square, Triangle, L1, R1, L2, R2, Options and Share, in the words of the controller in your hands.
const CALLED := {Cross="A",Circle="B",Square="X",Triangle="Y",L1="L1",R1="R1",L2="L2",R2="R2",Options="START",Share="BACK"}
static func word(text:String,drawn:=false) -> String:          # drawn: the shapes themselves
	look()
	if maker=="sony" and not drawn: return text
	if find==null: find=RegEx.create_from_string("\\b(Cross|Circle|Square|Triangle|L1|R1|L2|R2|Options|Share)\\b")
	var out:=""; var at:=0
	for m:RegExMatch in find.search_all(text):
		var s:=b(CALLED[m.get_string()]); out+=text.substr(at,m.get_start()-at)+(s.capitalize() if s.length()>3 else s); at=m.get_end()
	return out+text.substr(at)
