extends Control
# Sparring and drill read-out: both sticks with a trail, every button as you
# press it, and the punches that came out of it. Watches input, never uses it.
const Stick=preload("punch_stick.gd")
const GOLD:=Color("ffca64")
const PALE:=Color("adbbce")
const PANEL:=Color("090f1dd8")
const SHORT:=["STRAIGHT","HOOK","UPPERCUT","FLARED STRAIGHT","OVERHAND","HOOKERCUT"]
const FACES:=[["✕",JOY_BUTTON_A,KEY_J,"J"],["△",JOY_BUTTON_Y,KEY_K,"K"],["□",JOY_BUTTON_X,KEY_U,"U"],["○",JOY_BUTTON_B,KEY_I,"I"]]
const LINK:=62            # ticks between punches that still count as a combination
var scene
var trails:=[[],[]]
var rows:=[]               # {text, how, combo, age, result}
var combo:=0
var best:=0
var idle:=999
var flicked:=Vector2.ZERO
var flick_age:=999
var pressed:=""
var press_age:=999
var keys:=false
var bold:=FontVariation.new()

func _ready():
	scene=get_parent().get_parent()
	mouse_filter=MOUSE_FILTER_IGNORE
	bold.base_font=ThemeDB.fallback_font
	bold.variation_embolden=0.62
	hide()

func clear():
	rows.clear()
	combo=0
	best=0
	idle=999

func wanted() -> bool:
	return scene.mode in [1,scene.DRILL] and not scene.menu.visible and not scene.finished() and scene.scenes.stage==0

func _input(e):
	if not visible: return
	if e is InputEventKey and e.pressed and not e.echo:
		var name_text:=OS.get_keycode_string(e.keycode)
		if e.keycode in [KEY_J,KEY_K,KEY_U,KEY_I,KEY_N,KEY_M]:
			pressed=name_text
			press_age=0
			keys=true
	elif e is InputEventJoypadButton and e.pressed:
		keys=false
		for face in FACES:
			if face[1]==e.button_index:
				pressed=face[0]
				press_age=0
	elif e is InputEventJoypadMotion and absf(e.axis_value)>0.3: keys=false

func stick(which:int) -> Vector2:
	var p:int=scene.pad_id(0)
	var v:=Vector2.ZERO
	if p>=0: v=Vector2(Input.get_joy_axis(p,JOY_AXIS_RIGHT_X if which else JOY_AXIS_LEFT_X),Input.get_joy_axis(p,JOY_AXIS_RIGHT_Y if which else JOY_AXIS_LEFT_Y))
	if which==0 and v.length()<0.15:
		v=Vector2(int(Input.is_key_pressed(KEY_D))-int(Input.is_key_pressed(KEY_A)),int(Input.is_key_pressed(KEY_S))-int(Input.is_key_pressed(KEY_W)))
	if which==1 and scene.dragging: v=scene.mouse_stick
	return v.limit_length()

func _physics_process(_dt):
	visible=wanted()
	if not visible: return
	idle+=1
	press_age+=1
	flick_age+=1
	for i in 2:
		var v:=stick(i)
		trails[i].append(v)
		if trails[i].size()>22: trails[i].pop_front()
		if i==1 and v.length()>0.58:
			flicked=v
			flick_age=0
		queue_redraw()

# The simulation reports each punch as it starts and what became of it.
func note(f):
	combo=combo+1 if idle<LINK else 1
	idle=0
	best=maxi(best,combo)
	var text:String=("RIGHT " if f.kind%2 else "LEFT ")+("JAB" if f.kind==0 else SHORT[f.kind>>1])
	if f.kind==0: text="JAB"
	elif f.kind==1: text="CROSS"
	if f.body: text+="  BODY"
	if f.power: text="POWER  "+text
	if f.timed_counter: text="COUNTER  "+text
	rows.append({text=text,how=pressed if press_age<=flick_age else "",way=flicked,combo=combo,result=""})
	while rows.size()>9: rows.pop_front()

func outcome(victim):
	if rows.is_empty(): return
	rows[-1].result="BLOCKED" if victim.defended() else ("LANDED  %d"%victim.last_damage)

func label(x,y,s,size_px,color=Color.WHITE,align=HORIZONTAL_ALIGNMENT_LEFT,w=-1):
	draw_string(bold,Vector2(x,y),s,align,w,size_px,color)

func chip(r:Rect2,s:String,on:bool):
	draw_rect(r,GOLD if on else Color("22304a"))
	label(r.position.x,r.position.y+r.size.y*0.5+6,s,16,Color("101622") if on else PALE,HORIZONTAL_ALIGNMENT_CENTER,r.size.x)

func dial(center:Vector2,which:int,title:String):
	draw_circle(center,54,Color("16233a"))
	draw_arc(center,54,0,TAU,56,PALE,1.5,true)
	draw_line(center-Vector2(54,0),center+Vector2(54,0),Color(PALE,0.18))
	draw_line(center-Vector2(0,54),center+Vector2(0,54),Color(PALE,0.18))
	var trail:Array=trails[which]
	for i in range(1,trail.size()):
		draw_line(center+trail[i-1]*50,center+trail[i]*50,Color(GOLD,0.75*i/trail.size()),3,true)
	var v:Vector2=trail[-1] if trail.size() else Vector2.ZERO
	draw_circle(center+v*50,11,GOLD if v.length()>0.3 else Color.WHITE)
	label(center.x-70,center.y+78,title,13,PALE,HORIZONTAL_ALIGNMENT_CENTER,140)

func arrow(at:Vector2,v:Vector2):
	var d:=v.normalized()
	draw_line(at-d*8,at+d*8,GOLD,3,true)
	var side:=d.orthogonal()*5
	draw_colored_polygon(PackedVector2Array([at+d*13,at+d*4+side,at+d*4-side]),GOLD)

func _draw():
	var p:int=scene.pad_id(0)
	draw_rect(Rect2(24,96,276,326),PANEL)
	draw_rect(Rect2(24,96,276,4),GOLD)
	label(40,126,"YOUR INPUT",15,GOLD)
	dial(Vector2(95,196),0,"WASD" if keys else "LEFT STICK")
	dial(Vector2(229,196),1,"RIGHT STICK")
	var flags:=[false,false,false,false]
	if p>=0:
		flags=[Input.is_joy_button_pressed(p,JOY_BUTTON_LEFT_SHOULDER),Input.is_joy_button_pressed(p,JOY_BUTTON_RIGHT_SHOULDER),Input.get_joy_axis(p,JOY_AXIS_TRIGGER_LEFT)>0.35,Input.get_joy_axis(p,JOY_AXIS_TRIGGER_RIGHT)>0.35]
	var held:=[KEY_SHIFT,KEY_SPACE,KEY_H,KEY_CTRL]
	var power_left:bool=scene.left_power
	if power_left: held=[KEY_SHIFT,KEY_SPACE,KEY_CTRL,KEY_H]
	for i in 4: flags[i]=flags[i] or Input.is_key_pressed(held[i])
	var names:=["Shift","Space","Ctrl" if power_left else "H","H" if power_left else "Ctrl"] if keys else ["L1","R1","L2","R2"]
	var jobs:=["LEAN","GUARD","POWER" if power_left else "PUSH","PUSH" if power_left else "POWER"]
	for i in 4:
		var x:=40+i*62
		chip(Rect2(x,292,56,28),names[i],flags[i])
		label(x-4,336,jobs[i],11,GOLD if flags[i] else PALE,HORIZONTAL_ALIGNMENT_CENTER,64)
	for i in 4:
		var x:=40+i*62
		var face:Array=FACES[i]
		var on:=Input.is_key_pressed(face[2]) or (p>=0 and Input.is_joy_button_pressed(p,face[1]))
		chip(Rect2(x,350,56,34),face[3] if keys else face[0],on)
		label(x-4,402,["JAB","CROSS","L HOOK","R HOOK"][i],11,GOLD if on else PALE,HORIZONTAL_ALIGNMENT_CENTER,64)
	# Punches, newest at the bottom, brighter while the combination is alive.
	var touch:=touching()
	var shown:=rows.slice(-3) if touch else rows
	if touch: draw_set_transform(Vector2(-94,0))
	draw_rect(Rect2(966,96,290,190 if touch else 420),PANEL)
	draw_rect(Rect2(966,96,290,4),GOLD)
	var live:=idle<LINK and combo>1
	label(982,126,"%d PUNCH COMBO"%combo if live else "COMBINATION",15,GOLD)
	label(982,126,"BEST  %d"%best,15,PALE,HORIZONTAL_ALIGNMENT_RIGHT,258)
	if rows.is_empty(): label(982,166,"Throw a punch to see it here.",15,PALE)
	for i in shown.size():
		var row:Dictionary=shown[i]
		var y:=164+i*40
		var current:bool=idle<LINK and i>=shown.size()-combo
		if row.combo==1 and i>0: draw_line(Vector2(980,y-26),Vector2(1242,y-26),Color(PALE,0.25))
		if current: draw_rect(Rect2(972,y-22,4,34),GOLD)
		if row.how!="": label(980,y+2,row.how,20,GOLD,HORIZONTAL_ALIGNMENT_CENTER,28)
		else: arrow(Vector2(994,y-5),row.way if row.way!=Vector2.ZERO else Vector2.UP)
		label(1016,y-3,row.text,15 if row.text.length()<20 else 12,Color.WHITE if current else PALE)
		var ended:bool=i<shown.size()-1 or idle>32
		label(1016,y+12,"MISSED" if row.result=="" and ended else row.result,11,Color("7be0a0") if row.result.begins_with("LANDED") else PALE)
	draw_set_transform(Vector2.ZERO)

# The launcher's touch buttons cover the right side of the screen.
func touching() -> bool:
	var host=scene.get_parent()
	return host!=null and "pad" in host and is_instance_valid(host.pad) and host.pad.show_keys
