extends Control
# Touch controls during a game, and the way out for games without their own.
# Ringside leaves from its pause menu; in an online match, which cannot pause,
# two small buttons sit in the status bar under the ring.
signal leave
signal talk
var game
var ring:=false
var touches:={}
var stick:=-1
var move:=Vector2.ZERO
var actions=[]
var held:=0.0
var mobile:=false
var with_touch:=false
var duel                     # who sits where, see table.gd
var online:=false            # a fight against the other side is on
var quiet:=false             # chat has the input
var enabled:=true
var show_keys:=false
var counting:=false
const MINT=Color("71f9c3")
const HOME:=Rect2(1172,766,100,31)
const TALK:=Rect2(8,766,100,31)

func _ready():
	mouse_filter=MOUSE_FILTER_IGNORE
	z_index=1
	mobile=OS.has_feature("mobile") or "--touch" in OS.get_cmdline_user_args()
	actions=[[Vector2(1030,573),"JAB",KEY_J],[Vector2(1130,573),"CROSS",KEY_K],[Vector2(919,573),"GUARD",KEY_SPACE]]
	if ring:
		actions.append_array([[Vector2(1030,475),"L HOOK",KEY_U],[Vector2(1130,475),"R HOOK",KEY_I],[Vector2(1030,377),"L UP",KEY_N],[Vector2(1130,377),"R UP",KEY_M],[Vector2(919,475),"POWER",KEY_CTRL],[Vector2(919,377),"BODY",KEY_SHIFT],[Vector2(1208,126),"PAUSE",KEY_ESCAPE]])
	else:
		actions.append_array([[Vector2(1030,470),"DRILL",KEY_T],[Vector2(1130,470),"RESET",KEY_R]])

# Whether the exit button is on screen.
func chip() -> bool:
	return online or not "launcher" in game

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
	if online: queue_redraw()
	if online!=(duel!=null and duel.in_fight()):
		online=not online
		queue_redraw()
	# Scenes are skipped with a tap anywhere, and the count only needs the stick.
	var scene:bool=ring and "scenes" in game and game.scenes.visible
	if counting!=(ring and "count_ticks" in game and game.count_ticks>0):
		counting=not counting
		queue_redraw()
	var active=with_touch and mobile and Input.get_connected_joypads().is_empty() and (not ring or not game.menu.visible) and not scene and not quiet
	if show_keys!=active:
		show_keys=active
		release_all()
	var pads=Input.get_connected_joypads()
	if pads.size()>0 and Input.is_joy_button_pressed(pads[0],JOY_BUTTON_START):
		held+=dt
		if held>=1.2:
			held=0
			leave.emit()
	else: held=0

func _input(e):
	if not enabled: return
	if quiet: return
	var press:bool=(e is InputEventScreenTouch or (e is InputEventMouseButton and e.button_index==1)) and e.pressed
	if online and press and TALK.has_point(e.position):
		get_viewport().set_input_as_handled()
		talk.emit()
		return
	if (e is InputEventKey and e.keycode==KEY_F10 and e.pressed) or (chip() and press and HOME.has_point(e.position)):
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

# A pane of dark glass with a small sign and a word.
func button(r:Rect2,word:String,sign:String):
	var on:=r.has_point(get_local_mouse_position())
	var pane:=StyleBoxFlat.new()
	pane.bg_color=Color(1,1,1,0.94) if on else Color(0.03,0.05,0.10,0.62)
	pane.set_corner_radius_all(int(r.size.y/2.0))
	pane.set_border_width_all(1)
	pane.border_color=Color(1,1,1,0.28)
	pane.anti_aliasing_size=0.8
	draw_style_box(pane,r)
	var ink:=Color("0b1424") if on else Color(1,1,1,0.92)
	var c:=r.position+Vector2(20,r.size.y/2.0)
	if sign=="back":
		draw_polyline(PackedVector2Array([c+Vector2(3,-5),c+Vector2(-3,0),c+Vector2(3,5)]),ink,2.2,true)
	else:
		draw_arc(c+Vector2(0,-1),6,0,TAU,20,ink,1.8,true)
		draw_line(c+Vector2(-3,4),c+Vector2(-6,8),ink,1.8,true)
	draw_string(ThemeDB.fallback_font,r.position+Vector2(32,r.size.y/2.0+5),word,HORIZONTAL_ALIGNMENT_LEFT,r.size.x-36,14,ink)

func _draw():
	if chip(): button(HOME,"Leave" if online else "Station","back")
	if online: button(TALK,"Party","talk")
	if not show_keys: return
	draw_circle(Vector2(165,540),95,Color("06121d90"))
	draw_circle(Vector2(165,540),95,Color("ffffff80"),false,2,true)
	draw_circle(Vector2(165,540)+move,37,Color("d3fffdb0"),true,-1,true)
	if counting: return
	for a in actions:
		var on=touches.values().has(a[2])
		draw_circle(a[0],44, MINT if on else Color("081827ad"),true,-1,true)
		draw_circle(a[0],44,Color("d1f5ffab"),false,1.8,true)
		draw_string(ThemeDB.fallback_font,a[0]+Vector2(-45,6),a[1],HORIZONTAL_ALIGNMENT_CENTER,90,17,Color.BLACK if on else Color.WHITE)
