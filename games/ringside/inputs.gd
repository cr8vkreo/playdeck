extends Control
# Sparring and drill input history, the way fighting games show it: a column
# down the left with the newest input on top, each line the stick direction,
# the buttons held with it and how many frames it lasted. The punches it
# turned into run along the bottom. Watches input, never uses it.
const U_ := preload("signs.gd")
const U=preload("ui.gd")
const GOLD:=U.GOLD
const PALE:=U.PALE
const BACK:=U.NIGHT
const SHORT:=["STRAIGHT","HOOK","UPPERCUT","FLARED STRAIGHT","OVERHAND","HOOKERCUT"]
# Buttons in the order they are drawn: kind, pad button or axis, key, letter.
enum { L1, R1, L2, R2, CROSS, TRIANGLE, SQUARE, CIRCLE, LOWER_LEFT, LOWER_RIGHT }
const PADS:=[JOY_BUTTON_LEFT_SHOULDER,JOY_BUTTON_RIGHT_SHOULDER,-1,-1,JOY_BUTTON_A,JOY_BUTTON_Y,JOY_BUTTON_X,JOY_BUTTON_B,-1,-1]
const KEYS:=[KEY_SHIFT,KEY_SPACE,KEY_H,KEY_CTRL,KEY_J,KEY_K,KEY_U,KEY_I,KEY_N,KEY_M]
const NAMES:=["L1","R1","L2","R2","","","","","",""]
const KEY_NAMES:=["Shift","Space","H","Ctrl","J","K","U","I","N","M"]
const INKS:=[Color("cfd8e6"),Color("cfd8e6"),Color("cfd8e6"),Color("cfd8e6"),Color("8fb0ff"),Color("4fe0a8"),Color("f08cd6"),Color("ff7468"),Color("cfd8e6"),Color("cfd8e6")]
const LINES:=15
const SETTLE:=4           # frames a line may still change before it stands
const LINK:=62            # ticks between punches that still count as a combination
var scene
var lines:=[]              # newest first: {move, punch, buttons, frames}
var rows:=[]               # {text, move, punch, buttons, combo, result}
var combo:=0
var best:=0
var idle:=999
var keys:=false
var bold:=U.bold()

func _ready():
	scene=get_parent().get_parent()
	mouse_filter=MOUSE_FILTER_IGNORE
	hide()

func clear():
	lines.clear()
	rows.clear()
	combo=0
	best=0
	idle=999

func wanted() -> bool:
	return scene.mode in [1,scene.DRILL] and not scene.menu.visible and not scene.finished() and scene.scenes.stage==0

func _input(e):
	if e is InputEventKey and e.pressed: keys=true
	elif e is InputEventJoypadButton or (e is InputEventJoypadMotion and absf(e.axis_value)>0.4): keys=false

func stick(which:int) -> Vector2:
	var p:int=scene.pad_id(0)
	var v:=Vector2.ZERO
	if p>=0: v=Vector2(Input.get_joy_axis(p,JOY_AXIS_RIGHT_X if which else JOY_AXIS_LEFT_X),Input.get_joy_axis(p,JOY_AXIS_RIGHT_Y if which else JOY_AXIS_LEFT_Y))
	if which==0 and v.length()<0.3:
		v=Vector2(int(Input.is_key_pressed(KEY_D))-int(Input.is_key_pressed(KEY_A)),int(Input.is_key_pressed(KEY_S))-int(Input.is_key_pressed(KEY_W)))
	if which==1 and scene.dragging: v=scene.mouse_stick
	return v.limit_length()

# 1 to 8 clockwise from up, 0 for centred.
static func octant(v:Vector2,least:float) -> int:
	if v.length()<least: return 0
	return posmod(roundi((v.angle()+PI/2)/(PI/4)),8)+1

func buttons() -> int:
	var p:int=scene.pad_id(0)
	var held:=0
	for i in PADS.size():
		var on:=Input.is_key_pressed(KEYS[i])
		if p>=0:
			if PADS[i]>=0: on=on or Input.is_joy_button_pressed(p,PADS[i])
			elif i==L2: on=on or Input.get_joy_axis(p,JOY_AXIS_TRIGGER_LEFT)>0.35
			elif i==R2: on=on or Input.get_joy_axis(p,JOY_AXIS_TRIGGER_RIGHT)>0.35
		if on: held|=1<<i
	return held

func _physics_process(_dt):
	visible=wanted()
	if not visible: return
	idle+=1
	watch(octant(stick(0),0.36),octant(stick(1),0.56),buttons())
	queue_redraw()

# One frame of input. A new line starts when anything changes, except in the
# first few frames, so rolling a stick into place does not leave a trail.
func watch(move:int,punch:int,held:int):
	if lines.is_empty() or lines[0].move!=move or lines[0].punch!=punch or lines[0].buttons!=held:
		var fresh:bool=not lines.is_empty() and lines[0].frames<=SETTLE
		var grew:bool=fresh and (lines[0].move==0 or move!=0) and (lines[0].punch==0 or punch!=0) and lines[0].buttons&held==lines[0].buttons
		var line:={move=move,punch=punch,buttons=held,frames=1}
		if grew:
			line.frames=lines[0].frames+1
			lines[0]=line
		else: lines.push_front(line)
		if lines.size()>LINES+1: lines.pop_back()
	else: lines[0].frames=mini(99,lines[0].frames+1)

# The simulation reports each punch as it starts and what became of it.
func note(f):
	combo=combo+1 if idle<LINK else 1
	idle=0
	best=maxi(best,combo)
	var text:String=("RIGHT " if f.kind%2 else "LEFT ")+SHORT[f.kind>>1]
	if f.kind==0: text="JAB"
	elif f.kind==1: text="CROSS"
	if f.body: text+="  BODY"
	if f.power: text="POWER  "+text
	if f.timed_counter: text="COUNTER  "+text
	if combo==1: rows.clear()
	# The input that threw it: the latest line with a stick flick or a button.
	var how:={move=0,punch=0,buttons=0}
	for line in lines:
		if line.punch or line.buttons>>CROSS:
			how=line
			break
	rows.append({text=text,move=how.move,punch=how.punch,buttons=how.buttons,combo=combo,result=""})
	while rows.size()>8: rows.pop_front()

func outcome(victim):
	if rows.is_empty(): return
	rows[-1].result="BLOCKED" if victim.defended() else (("GRAZED  %d" if victim.event=="GRAZE" else "%d")%victim.last_damage)

func words(at:Vector2,s:String,size_px:int,color:=Color.WHITE,align:=HORIZONTAL_ALIGNMENT_LEFT,w:=-1.0):
	draw_string_outline(bold,at,s,align,w,size_px,5,Color(0,0,0,0.75))
	draw_string(bold,at,s,align,w,size_px,color)

func arrow(at:Vector2,way:int,color:Color,r:=11.0):
	var d:=Vector2.UP.rotated((way-1)*PI/4)
	var side:=d.orthogonal()
	var shape:=PackedVector2Array([at+d*r,at+side*r*0.86-d*r*0.05,at+side*r*0.34-d*r*0.05,at+side*r*0.34-d*r*0.86,at-side*r*0.34-d*r*0.86,at-side*r*0.34-d*r*0.05,at-side*r*0.86-d*r*0.05])
	var edge:=PackedVector2Array()
	for p in shape: edge.append(p)
	edge.append(shape[0])
	draw_polyline(edge,Color(0,0,0,0.8),4,true)
	draw_colored_polygon(shape,color)

# The right stick is a ringed arrow, so it never reads as movement.
func flick(at:Vector2,way:int):
	draw_circle(at,15,Color(0,0,0,0.8))
	draw_circle(at,13,Color("3a2a08"))
	draw_arc(at,13,0,TAU,32,GOLD,2,true)
	arrow(at,way,GOLD,9)

func button(at:Vector2,i:int) -> float:
	var ink:Color=INKS[i]
	if keys or i<CROSS or i>CIRCLE:
		var s:String=KEY_NAMES[i] if keys else U_.word(NAMES[i])
		var w:=maxf(28,bold.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,14).x+14)
		draw_style_box(plate(ink),Rect2(at.x,at.y-13,w,26))
		draw_string(bold,Vector2(at.x,at.y+5),s,HORIZONTAL_ALIGNMENT_CENTER,w,14,Color("0c1322"))
		return w+5
	var c:=at+Vector2(14,0)
	draw_circle(c,15,Color(0,0,0,0.8))
	draw_circle(c,13,Color("131c30"))
	draw_arc(c,13,0,TAU,32,Color(ink,0.55),1.5,true)
	if U_.maker!="sony":
		draw_string(bold,c+Vector2(-13,6),U_.b({CROSS:"A",CIRCLE:"B",SQUARE:"X",TRIANGLE:"Y"}[i]),HORIZONTAL_ALIGNMENT_CENTER,26,17,ink)
		return 33.0
	match i:
		CROSS:
			draw_line(c-Vector2(5,5),c+Vector2(5,5),ink,2.6,true)
			draw_line(c+Vector2(-5,5),c+Vector2(5,-5),ink,2.6,true)
		TRIANGLE: draw_polyline(PackedVector2Array([c+Vector2(0,-7),c+Vector2(6.5,4.5),c+Vector2(-6.5,4.5),c+Vector2(0,-7)]),ink,2.4,true)
		SQUARE: draw_rect(Rect2(c-Vector2(5.5,5.5),Vector2(11,11)),ink,false,2.4)
		CIRCLE: draw_arc(c,6.2,0,TAU,28,ink,2.4,true)
	return 33.0

var plates:={}
func plate(ink:Color) -> StyleBoxFlat:
	if not plates.has(ink):
		var box:=StyleBoxFlat.new()
		box.bg_color=ink
		box.set_corner_radius_all(6)
		box.border_color=Color(0,0,0,0.8)
		box.set_border_width_all(2)
		plates[ink]=box
	return plates[ink]

func icons(line:Dictionary,at:Vector2) -> float:
	var x:=at.x
	if line.move:
		arrow(Vector2(x+12,at.y),line.move,Color.WHITE)
		x+=31
	if line.punch:
		flick(Vector2(x+14,at.y),line.punch)
		x+=35
	for i in PADS.size():
		if line.buttons&(1<<i): x+=button(Vector2(x,at.y),i)
	return x-at.x

func _draw():
	# The history. Older lines fade towards the bottom.
	var y:=124.0
	var shown:=0
	for line in lines:
		if line.move==0 and line.punch==0 and line.buttons==0: continue
		var a:=1.0-0.75*smoothstep(LINES*0.45,LINES,shown)
		draw_rect(Rect2(0,y-16,206,32),Color(BACK,(0.62 if shown%2==0 else 0.46)*a))
		if shown==0 and line==lines[0]: draw_rect(Rect2(0,y-16,4,32),GOLD)
		draw_string(bold,Vector2(8,y+6),str(line.frames),HORIZONTAL_ALIGNMENT_RIGHT,30,15,Color(PALE,a))
		icons(line,Vector2(50,y))
		y+=33
		shown+=1
		if shown>=LINES: break
	if rows.is_empty(): return
	# The combination, left to right above the health bars.
	var alive:=idle<LINK
	var fade:=1.0 if alive else 1.0-smoothstep(150,220,idle)
	if fade<=0: return
	var cell:=132.0
	var wide:=rows.size()*cell
	var left:=maxf(220.0,640.0-wide/2) if not touching() else 220.0
	var top:=586.0
	draw_rect(Rect2(left-10,top-34,wide+20,98),Color(BACK,0.6*fade))
	draw_rect(Rect2(left-10,top-34,wide+20,3),Color(GOLD,fade))
	words(Vector2(left,top-44),"%d PUNCH COMBO"%combo if combo>1 else "",22,Color(GOLD,fade))
	words(Vector2(left+wide-200,top-44),"BEST  %d"%best,15,Color(PALE,fade),HORIZONTAL_ALIGNMENT_RIGHT,200)
	for i in rows.size():
		var row:Dictionary=rows[i]
		var x:=left+i*cell
		var w:=measure(row)
		icons(row,Vector2(x+(cell-w)/2,top-8))
		if i>0: words(Vector2(x-6,top-2),"›",22,PALE)
		var name_text:String=row.text.replace("LEFT ","L ").replace("RIGHT ","R ").replace("  "," ")
		var size_px:=14
		while size_px>9 and bold.get_string_size(name_text,HORIZONTAL_ALIGNMENT_LEFT,-1,size_px).x>cell-14: size_px-=1
		words(Vector2(x,top+26),name_text,size_px,Color(Color.WHITE,fade),HORIZONTAL_ALIGNMENT_CENTER,cell)
		var over:bool=i<rows.size()-1 or idle>34
		var end:String="MISS" if row.result=="" and over else row.result
		var good:bool=row.result!="" and row.result[0].is_valid_int()
		words(Vector2(x,top+48),end,14,Color(Color("7be0a0") if good else (GOLD if end.begins_with("GRAZED") else PALE),fade),HORIZONTAL_ALIGNMENT_CENTER,cell)

func measure(line:Dictionary) -> float:
	var w:=0.0
	if line.move: w+=31
	if line.punch: w+=35
	for i in PADS.size():
		if line.buttons&(1<<i):
			w+=(maxf(28,bold.get_string_size(KEY_NAMES[i] if keys else U_.word(NAMES[i]),HORIZONTAL_ALIGNMENT_LEFT,-1,14).x+14)+5) if keys or i<CROSS or i>CIRCLE else 33.0
	return w

# The launcher's touch buttons cover the right side of the screen.
func touching() -> bool:
	var host=scene.get_parent()
	return host!=null and "pad" in host and is_instance_valid(host.pad) and host.pad.show_keys
