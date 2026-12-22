extends Node2D

const Boxer = preload("res://boxer.gd")
const BLUE = Color("58ceff")
const RED = Color("ff715c")
const INK = Color("0c1520")
const GOLD = Color("ffcf68")
var a = Boxer.new(520)
var b = Boxer.new(760)
var clock := 0
var thrown:=0
var clean:=0
var dummy := false
var running := false
var queued := -1

func _input(e):
	if e is InputEventKey and e.echo:
		return
	if not e.is_pressed():
		return
	var key = e.keycode if e is InputEventKey else -1
	var button = e.button_index if e is InputEventJoypadButton else -1
	if key == KEY_R or button == JOY_BUTTON_START or key == KEY_T or button == JOY_BUTTON_BACK:
		if key == KEY_T or button == JOY_BUTTON_BACK:
			dummy = not dummy
		a = Boxer.new(520)
		b = Boxer.new(760)
		clock = 0
		clean=0
		thrown=0
		running = false
		queued = -1
	elif key == KEY_J or button == JOY_BUTTON_X:
		queued = 0
	elif key == KEY_K or button == JOY_BUTTON_Y:
		queued = 1

func _physics_process(_delta):
	queue_redraw()
	if min(a.health,b.health) <= 0:
		return
	var move := Vector2(int(Input.is_key_pressed(KEY_D))-int(Input.is_key_pressed(KEY_A)),int(Input.is_key_pressed(KEY_S))-int(Input.is_key_pressed(KEY_W)))
	var guard := Input.is_key_pressed(KEY_SPACE)
	for pad in Input.get_connected_joypads():
		var stick := Vector2(Input.get_joy_axis(pad,JOY_AXIS_LEFT_X),Input.get_joy_axis(pad,JOY_AXIS_LEFT_Y))
		if stick.length() > 0.2:
			move = stick
		guard = guard or Input.is_joy_button_pressed(pad,JOY_BUTTON_LEFT_SHOULDER)
	if not running and move == Vector2.ZERO and queued < 0 and not guard:
		return
	running = true
	clock += 1
	var gap: float = b.pos.distance_to(a.pos)
	var chase: Vector2 = b.pos.direction_to(a.pos)
	var action := -1
	var cover := false
	if dummy:
		chase = Vector2.ZERO
	elif b.energy < 25 or clock%210 > 175:
		chase *= -0.65
	elif gap < 130:
		chase *= 0.0
		cover = clock%110 < 26
		if clock%55 == 30:
			action = (clock/55 as int)%2
	a.step(b,move,queued,guard)
	if a.tick==0: thrown+=1
	queued = -1
	b.step(a,chase,action,cover)
	for i in 3:
		var shift: Vector2 = a.pos.direction_to(b.pos)*maxf(0,80-a.pos.distance_to(b.pos))*0.5
		a.pos = (a.pos-shift).clamp(Boxer.LOW,Boxer.HIGH)
		b.pos = (b.pos+shift).clamp(Boxer.LOW,Boxer.HIGH)
	var first: bool = a.connects(b)
	var second: bool = b.connects(a)
	if first:
		if not b.guarding or b.energy<10+a.punch*7: clean+=1
		b.receive(a)
	if second:
		a.receive(b)

func label_at(x,y,s,size,c=Color.WHITE):
	draw_string(ThemeDB.fallback_font,Vector2(x,y),s,HORIZONTAL_ALIGNMENT_LEFT,-1,size,c)

func fighter(f,color):
	draw_circle(f.pos+Vector2(3,7),40,Color("112131"))
	draw_set_transform(f.pos,f.facing.angle())
	for hand in 2:
		var side := 1 if hand else -1
		var shoulder := Vector2(-5,side*30)
		var glove: Vector2 = (f.glove(hand)-f.pos).rotated(-f.facing.angle())
		draw_circle(shoulder,16,color.darkened(0.35))
		draw_line(shoulder,glove,Color("d09c75"),17,true)
		draw_circle(glove,19,INK)
		draw_circle(glove,16,color)
		draw_circle(glove+Vector2(5,-5),5,color.lightened(0.4))
	draw_circle(Vector2.ZERO,30,INK)
	draw_circle(Vector2.ZERO,26,Color.WHITE if f.flash else Color("efb58a"))
	draw_circle(Vector2(-6,0),21,Color("392832"))
	draw_arc(Vector2.ZERO,31,1.4,4.88,24,color,6,true)
	if f.guarding:
		draw_arc(Vector2.ZERO,54,-1,1,20,GOLD,5,true)
	draw_set_transform(Vector2.ZERO)
	if f.message_time > 0:
		label_at(f.pos.x-23,f.pos.y-57,f.result,20,GOLD)

func hud(f,x,name_text,color):
	label_at(x,48,name_text,23,color)
	label_at(x+350,48,str(f.health),22)
	for i in 2:
		var bar := Rect2(x,63+i*23,400,16-i*8)
		draw_rect(bar,Color("304455"))
		bar.size.x *= (f.energy if i else f.health)/100.0
		draw_rect(bar,GOLD if i else color)

func _draw():
	draw_rect(Rect2(0,0,1280,800),INK)
	hud(a,76,"01    YOU",BLUE)
	hud(b,804,"02    TARGET" if dummy else "02    SPARRING",RED)
	label_at(573,62,"CORNER",30)
	label_at(574,92,"TRAINING   /   01",16,GOLD)
	draw_rect(Rect2(75,125,1130,584),Color("23394a"))
	for i in 3:
		draw_rect(Rect2(78,128,1124,578).grow(-i*8),Color("7895a4"),2)
	for x in [88,1192]:
		for y in [138,696]:
			draw_circle(Vector2(x,y),15,BLUE if x<640 else RED)
	draw_arc(Vector2(640,417),115,0,TAU,96,Color("395362"),4,true)
	draw_line(Vector2(640,148),Vector2(640,686),Color("395362"),2)
	label_at(450,200,"CLEAN  %d / %d      ACCURACY  %d%%"%[clean,thrown,roundi(100.0*clean/maxi(1,thrown))],22,GOLD)
	fighter(a,BLUE)
	fighter(b,RED)
	if not running:
		label_at(497,565,"Move or punch to begin",24)
	if min(a.health,b.health)<=0:
		draw_rect(Rect2(340,365,600,104),INK)
		var winner := "DRAW" if a.health == b.health else ("BLUE WINS" if a.health else "RED WINS")
		label_at(400,428,winner+"     /     R  TO RESTART",28,GOLD)
	label_at(79,759,"WASD   Move       J   Jab       K   Cross       Space   Guard       T   Switch drill       R   Reset",21)
