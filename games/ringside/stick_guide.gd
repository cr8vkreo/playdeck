extends Control
const Stick = preload("punch_stick.gd")
const U = preload("ui.gd")
const GOLD = U.GOLD
const INK = U.NIGHT
const LIGHT = U.PALE
const CENTER = Vector2(330,418)
const RADIUS = 136.0
var menu
var player:=0
var test=Stick.new()
var pos:=Vector2.ZERO
var drag:=false
var result:="Try a punch"
var device:=-1

func _ready():
	menu=get_parent()
	hide()

func open():
	show()
	pick(0)

func pick(i:int):
	player=i
	test.layout=menu.scene.sticks[player].layout
	test.face=1-2*player
	test.reset()
	drag=false
	pos=Vector2.ZERO
	result="Try a punch"
	queue_redraw()

func switch():
	menu.scene.sticks[player].select((test.layout+1)%Stick.LAYOUTS.size())
	menu.scene.circuit.layouts[player]=menu.scene.sticks[player].layout
	menu.scene.circuit.store_record()
	pick(player)

func close():
	hide()
	menu.scene.reset_sticks()
	menu.queue_redraw()

func handle(e):
	if e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT:
		drag=false
		pos=Vector2.ZERO
		if not e.pressed: return
		if Rect2(1030,30,205,72).has_point(e.position): close()
		elif e.position.y>=121 and e.position.y<194:
			pick(0 if e.position.x<640 else 1)
			switch()
		elif e.position.distance_to(CENTER)<RADIUS:
			drag=true
			pos=((e.position-CENTER)/RADIUS).limit_length()
		return
	if e is InputEventMouseMotion and drag:
		pos=((e.position-CENTER)/RADIUS).limit_length()
		return
	if e is InputEventJoypadMotion and e.axis in [JOY_AXIS_RIGHT_X,JOY_AXIS_RIGHT_Y]:
		device=e.device
		return
	if not e.is_pressed() or (e is InputEventKey and e.echo): return
	var k:int=e.keycode if e is InputEventKey else -1
	var b:int=e.button_index if e is InputEventJoypadButton else -1
	if k in [KEY_ESCAPE,KEY_ENTER,KEY_KP_ENTER] or b in [JOY_BUTTON_B,JOY_BUTTON_A,JOY_BUTTON_START]: close()
	elif k in [KEY_UP,KEY_DOWN,KEY_W,KEY_S] or b in [JOY_BUTTON_DPAD_UP,JOY_BUTTON_DPAD_DOWN]: pick(1-player)
	elif k in [KEY_LEFT,KEY_RIGHT,KEY_A,KEY_D] or b in [JOY_BUTTON_DPAD_LEFT,JOY_BUTTON_DPAD_RIGHT]: switch()

func _physics_process(_dt):
	if not is_visible_in_tree(): return
	if not drag and device>=0:
		pos=Vector2(Input.get_joy_axis(device,JOY_AXIS_RIGHT_X),Input.get_joy_axis(device,JOY_AXIS_RIGHT_Y)).limit_length()
	var attack:int=test.sample(pos)
	if test.sweep>=0 and attack<0: result="Loaded: "+Stick.describe(test.sweep+test.hand)
	elif pos.length()<Stick.NEUTRAL and result.begins_with("Loaded"): result="Feint"
	if attack>=0:
		result=Stick.describe(attack)
		menu.scene.fx.play_clip("air",-15,1.1)
	queue_redraw()

# The three shapes, a comet running along each, and the thumb's own line.
var turn_at:=0.0
func shapes():
	turn_at+=1.0
	label(620,255,"DRAW THE PUNCH",32,Color.WHITE,true)
	label(620,290,"The side you draw on is the hand that throws.",20,LIGHT)
	var says:=[["STRAIGHT","Flick up. A little left for the jab, a little right for the cross.",Color("5aa2f0"),0.0,0.0],
		["HOOK","Start at the side, half circle round to the top.",Color("f0a04a"),94.0,46.0],
		["UPPERCUT","Start at the bottom, half circle up and round.",Color("ee5a78"),168.0,84.0],
		["LOAD AND FEINT","Hold it half way to load up. Let go and it was a feint.",GOLD,-1.0,0.0]]
	for i in 4:
		label(620,334+i*66,says[i][0],17,says[i][2],true)
		label(620,362+i*66,says[i][1],20)
	for side in [-1,1]:
		for i in [1,2]:
			var r:float=[0,118.0,92.0][i]
			var c:Color=says[i][2]
			var a0:float=deg_to_rad(says[i][3])*side-PI/2
			var a1:float=deg_to_rad(says[i][4]-(34 if i==1 else 30))*side-PI/2
			draw_arc(CENTER,r,a0,a1,40,Color(c,0.45),9,true)
			var head:=CENTER+Vector2.from_angle(a1)*r
			var way:=Vector2.from_angle(a1-PI/2*side)
			draw_colored_polygon(PackedVector2Array([head+way*17,head+way.orthogonal()*12,head-way.orthogonal()*12]),c)
			var run:=fposmod(turn_at/70.0+(0.0 if side<0 else 0.5),1.0)
			draw_circle(CENTER+Vector2.from_angle(lerpf(a0,a1,run))*r,7,Color(1,1,1,1.0-run*0.6))
		var tip:=CENTER+Vector2.UP.rotated(side*0.36)*62
		draw_line(CENTER+Vector2.UP.rotated(side*0.5)*36,tip,Color(says[0][2],0.8),7,true)
		draw_circle(tip,7,says[0][2])
	for i in range(1,test.trail.size()):
		draw_line(CENTER+test.trail[i-1]*RADIUS,CENTER+test.trail[i]*RADIUS,Color(1,1,1,float(i)/test.trail.size()),5,true)

func label(x,y,t,sz,c=Color.WHITE,strong=false):
	draw_string(U.bold() if strong else U.medium(),Vector2(x,y),t,HORIZONTAL_ALIGNMENT_LEFT,-1,sz,c)

func _draw():
	draw_rect(Rect2(0,0,1280,800),INK)
	draw_string(U.display(),Vector2(58,88),"PUNCH CONTROL",HORIZONTAL_ALIGNMENT_LEFT,-1,55,Color.WHITE)
	label(1055,74,"Circle / Esc  Back",18,GOLD,true)
	for i in 2:
		var x:=56+i*592
		var color:=Color("62bbff") if i==0 else Color("ff716a")
		draw_rect(Rect2(x,122,570,70),U.PANEL)
		draw_rect(Rect2(x,122,6,70),color)
		if i==player: draw_rect(Rect2(x,122,570,70),GOLD,false,2)
		label(x+25,166,"BLUE" if i==0 else "RED",21,color,true)
		draw_string(U.bold(),Vector2(x+290,166),"<   "+Stick.LAYOUTS[menu.scene.sticks[i].layout]+"   >",HORIZONTAL_ALIGNMENT_CENTER,260,21,GOLD if i==player else LIGHT)
	draw_circle(CENTER,RADIUS,U.PANEL)
	draw_arc(CENTER,RADIUS,0,TAU,96,LIGHT,2,true)
	if test.wide():
		var at:float=0.0 if test.layout==Stick.CLASSIC else PI/2*test.face
		var lanes:=[[0.0,Stick.CLASSIC_EDGES[0],"STRAIGHT",Color("3a6fb0")],[Stick.CLASSIC_EDGES[0],Stick.CLASSIC_EDGES[1],"HOOK",Color("b0703a")],[Stick.CLASSIC_EDGES[1],180.0,"UPPER",Color("9c3a52")]]
		for side in [-1,1]:
			for lane in lanes:
				var a0:float=deg_to_rad(lane[0])
				var a1:float=deg_to_rad(lane[1])
				var pts:=PackedVector2Array([CENTER])
				for k in 13:
					var a:=lerpf(a0,a1,k/12.0)
					pts.append(CENTER+Vector2.UP.rotated(a*side+at)*(RADIUS-4))
				var c:Color=lane[3]
				c.a=0.38
				draw_colored_polygon(pts,c)
				var mid:=Vector2.UP.rotated((a0+a1)*0.5*side+at)
				draw_string(U.bold(),CENTER+mid*(RADIUS*0.62)+Vector2(-40,6),lane[2],HORIZONTAL_ALIGNMENT_CENTER,80,14,Color.WHITE)
		draw_line(CENTER+Vector2.UP.rotated(at)*(RADIUS-4),CENTER+Vector2.DOWN.rotated(at)*(RADIUS-4),LIGHT,1)
		var turned:bool=test.layout==Stick.FACING
		label(620,269,"FACING  (BETA)" if turned else "FLICKS",32,Color.WHITE,true)
		label(620,312,"The stick follows where the other boxer stands." if turned else "Three wide lanes. The side of the stick picks the hand.",20,LIGHT)
		label(620,367,"STRAIGHT",17,GOLD,true)
		label(620,398,"Push at them." if turned else "Flick anywhere in the top third.",21)
		label(620,446,"HOOK",17,GOLD,true)
		label(620,477,"Push across, on the side of the hand." if turned else "Flick out to the side.",21)
		label(620,525,"UPPERCUT",17,GOLD,true)
		label(620,556,"Pull away from them." if turned else "Flick down. Roll across the top to switch hands.",21)
	elif test.layout==Stick.FSPC:
		for side in [-1,1]:
			for i in 6:
				var dir:=Vector2.UP.rotated(deg_to_rad([12,29,48,90,131,157][i])*side)
				var tip:=CENTER+dir*(RADIUS-6)
				draw_line(CENTER+dir*52,tip,LIGHT,2,true)
				draw_circle(tip,5,GOLD)
				draw_string(U.bold(),tip+dir*33+Vector2(-20,6),str(i+1),HORIZONTAL_ALIGNMENT_CENTER,40,17,GOLD)
		label(620,269,"TWELVE PUNCHES",32,Color.WHITE,true)
		label(620,312,"Flick once. The side chooses the hand.",21,LIGHT)
		for i in 6:
			label(620,362+i*40,str(i+1),20,GOLD,true)
			label(660,362+i*40,Stick.NAMES[Stick.SECTORS[i]>>1],21,Color.WHITE)
	else: shapes()
	if test.layout!=Stick.TPC:
		draw_arc(CENTER,RADIUS*test.start_radius(),0,TAU,80,Color("bc923a"),2,true)
	draw_circle(CENTER,32,Color("263b55"))
	draw_circle(CENTER+pos*RADIUS,16,Color.WHITE)
	draw_string(U.bold(),Vector2(60,642),result.to_upper(),HORIZONTAL_ALIGNMENT_CENTER,540,24,GOLD)
	label(620,606,"FROM GUARD",17,GOLD,true)
	label(620,638,"Hold R1 and fire any punch with the stick." if not menu.E.FIRST else "R1 + up guards high. Use face buttons to punch." if menu.scene.circuit.high_up else "Hold R1. Flick up for a jab or use the face buttons.",20,LIGHT)
	draw_line(Vector2(58,681),Vector2(1220,681),U.LINE,1)
	label(59,730,"Up / Down   Player         Left / Right   Layout         Cross / Enter   Done",19,Color.WHITE,true)
	label(59,766,"Roll straight from one shape into the next for combinations. Face buttons always work too." if test.layout==Stick.TPC else "Let the stick come back between punches. Face buttons work with every layout.",17,LIGHT)
