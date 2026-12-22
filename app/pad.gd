extends Control
signal leave
var game
var ring:=false
var touches:={}
var stick:=-1
var move:=Vector2.ZERO
var actions=[]
var held:=0.0
var mobile:=false
var with_touch:=false
var in_menu:=false
var enabled:=true
var show_keys:=false
const MINT=Color("71f9c3")
var home=Rect2(14,101,119,50)

func _ready():
	mouse_filter=MOUSE_FILTER_IGNORE
	mobile=OS.has_feature("mobile") or "--touch" in OS.get_cmdline_user_args()
	actions=[[Vector2(1030,573),"JAB",KEY_J],[Vector2(1130,573),"CROSS",KEY_K],[Vector2(919,573),"GUARD",KEY_SPACE]]
	if ring:
		actions.append_array([[Vector2(1030,475),"L HOOK",KEY_U],[Vector2(1130,475),"R HOOK",KEY_I],[Vector2(1030,377),"L UP",KEY_N],[Vector2(1130,377),"R UP",KEY_M],[Vector2(919,475),"POWER",KEY_CTRL],[Vector2(919,377),"BODY",KEY_SHIFT],[Vector2(1208,126),"PAUSE",KEY_ESCAPE]])
	else:
		actions.append_array([[Vector2(1030,470),"DRILL",KEY_T],[Vector2(1130,470),"RESET",KEY_R]])

func send_key(k:int,down:bool):
	var e=InputEventKey.new()
	e.keycode=k
	e.physical_keycode=k
	e.pressed=down
	Input.parse_input_event(e)

func steer(p:Vector2):
	var v=p.limit_length(83)
	for item in [[KEY_W,v.y< -23,move.y< -23],[KEY_S,v.y>23,move.y>23],[KEY_A,v.x< -23,move.x< -23],[KEY_D,v.x>23,move.x>23]]:
		if item[1]!=item[2]: send_key(item[0],item[1])
	move=v
	queue_redraw()

func release_all():
	stick=-1
	steer(Vector2.ZERO)
	for k in touches.values(): send_key(k,false)
	touches.clear()
	queue_redraw()

func _process(dt):
	if ring and game.menu.visible and not in_menu: queue_redraw()
	if ring and in_menu!=(game.menu.visible and game.menu.page=="" and not game.menu.help and not game.menu.guide.visible):
		in_menu=not in_menu
		home.position=Vector2(1117,26) if in_menu else Vector2(14,101)
		queue_redraw()
	var active=with_touch and mobile and Input.get_connected_joypads().is_empty() and (not ring or not game.menu.visible)
	if show_keys!=active:
		show_keys=active
		release_all()
	var pads=Input.get_connected_joypads()
	if pads.size()>0 and Input.is_joy_button_pressed(pads[0],JOY_BUTTON_START):
		held+=dt
		if held>=1.2: leave.emit()
	else: held=0

func _input(e):
	if not enabled: return
	if ring and game.menu.visible and not in_menu and not (e is InputEventKey): return
	if (e is InputEventKey and e.keycode==KEY_F10 and e.pressed) or ((e is InputEventScreenTouch or (e is InputEventMouseButton and e.button_index==1)) and e.pressed and home.has_point(e.position)):
		get_viewport().set_input_as_handled()
		leave.emit()
		return
	if not show_keys: return
	if e is InputEventScreenTouch:
		if e.pressed:
			if e.position.distance_to(Vector2(165,540))<139 and stick<0:
				stick=e.index
				steer(e.position-Vector2(165,540))
			else:
				for a in actions:
					if e.position.distance_to(a[0])<48:
						touches[e.index]=a[2]
						send_key(a[2],true)
						break
		elif e.index==stick:
			stick=-1
			steer(Vector2.ZERO)
		elif touches.has(e.index):
			var k=touches[e.index]
			touches.erase(e.index)
			if not touches.values().has(k): send_key(k,false)
		get_viewport().set_input_as_handled()
		queue_redraw()
	if e is InputEventScreenDrag:
		if e.index==stick: steer(e.position-Vector2(165,540))
		get_viewport().set_input_as_handled()
	if e is InputEventMouse and e.device==InputEvent.DEVICE_ID_EMULATION: get_viewport().set_input_as_handled()

func _draw():
	if ring and game.menu.visible and not in_menu: return
	draw_rect(home,Color("0b1321d8"))
	draw_string(ThemeDB.fallback_font,home.position+Vector2(0,32),"LIBRARY",HORIZONTAL_ALIGNMENT_CENTER,home.size.x,17,MINT)
	if not show_keys: return
	draw_circle(Vector2(165,540),95,Color("06121d90"))
	draw_circle(Vector2(165,540),95,Color("ffffff80"),false,2,true)
	draw_circle(Vector2(165,540)+move,37,Color("d3fffdb0"),true,-1,true)
	for a in actions:
		var on=touches.values().has(a[2])
		draw_circle(a[0],44, MINT if on else Color("081827ad"),true,-1,true)
		draw_circle(a[0],44,Color("d1f5ffab"),false,1.8,true)
		draw_string(ThemeDB.fallback_font,a[0]+Vector2(-45,6),a[1],HORIZONTAL_ALIGNMENT_CENTER,90,17,Color.BLACK if on else Color.WHITE)
