extends SceneTree
# Somebody who presses everything at once, through every kind of match. Afterwards both fighters are still in the ring, the pause
# opens and the main menu is one step away. Run: bash tests/ringside.sh check_mash     SEED=1
const BUTTONS := [JOY_BUTTON_A,JOY_BUTTON_B,JOY_BUTTON_X,JOY_BUTTON_Y,JOY_BUTTON_LEFT_SHOULDER,JOY_BUTTON_RIGHT_SHOULDER,JOY_BUTTON_RIGHT_SHOULDER,JOY_BUTTON_DPAD_UP,JOY_BUTTON_DPAD_DOWN,JOY_BUTTON_DPAD_LEFT,JOY_BUTTON_DPAD_RIGHT,JOY_BUTTON_LEFT_STICK,JOY_BUTTON_RIGHT_STICK,JOY_BUTTON_BACK]
const KEYS := [KEY_W,KEY_A,KEY_S,KEY_D,KEY_SPACE,KEY_SHIFT,KEY_Q,KEY_E,KEY_X,KEY_J,KEY_K,KEY_U,KEY_I,KEY_N,KEY_M,KEY_1,KEY_2,KEY_3,KEY_C,KEY_R,KEY_F,KEY_T]
var ring:Node
var failures := 0
var told := {}
var dice := RandomNumberGenerator.new()
var held := {}
var keys := {}
func _initialize(): run.call_deferred()
func check(ok:bool,what:String):
	if ok or told.has(what): return
	told[what]=1
	push_error(what)
	failures+=1
func button(b:int,down:bool):
	var e:=InputEventJoypadButton.new()
	e.button_index=b as JoyButton
	e.pressed=down
	Input.parse_input_event(e)
func key(k:int,down:bool):
	var e:=InputEventKey.new()
	e.keycode=k as Key
	e.physical_keycode=k as Key
	e.pressed=down
	Input.parse_input_event(e)
func axis(a:int,v:float):
	var e:=InputEventJoypadMotion.new()
	e.axis=a as JoyAxis
	e.axis_value=v
	Input.parse_input_event(e)
func mash():
	for b in held.keys():
		held[b]-=1
		if held[b]<=0:
			held.erase(b)
			button(b,false)
	for k in keys.keys():
		keys[k]-=1
		if keys[k]<=0:
			keys.erase(k)
			key(k,false)
	for s in 2:
		if dice.randf()<0.07:
			var v:=Vector2.from_angle(dice.randf()*TAU)*(1.0 if dice.randf()<0.75 else 0.0)
			axis(s*2,v.x)
			axis(s*2+1,v.y)
	if dice.randf()<0.05: axis(4+dice.randi()%2,float(dice.randi()%2))
	if dice.randf()<0.16:
		var b:int=BUTTONS[dice.randi()%BUTTONS.size()]
		if not held.has(b):
			button(b,true)
			held[b]=dice.randi_range(2,30)
	if dice.randf()<0.05:
		var k:int=KEYS[dice.randi()%KEYS.size()]
		if not keys.has(k):
			key(k,true)
			keys[k]=dice.randi_range(2,30)
func let_go():
	for b in held: button(b,false)
	for k in keys: key(k,false)
	for a in 6: axis(a,0.0)
	held.clear()
	keys.clear()
	for i in 4: await physics_frame
func run():
	Engine.max_fps=0
	dice.seed=int(OS.get_environment("SEED")) if OS.has_environment("SEED") else 1
	seed(dice.seed)
	ring=load("res://Ring.tscn").instantiate()
	root.add_child(ring)
	for i in 6: await process_frame
	ring.opening.showing=false
	for way in [[0,false,-1,"a fight"],[0,true,-1,"bare knuckle"],[2,false,-1,"two at one screen"],[1,false,-1,"sparring"],[ring.DRILL,false,-1,"the drill"],[0,false,0,"a chapter"]]:
		ring.start_match(way[0],way[1],way[2])
		var over:=0
		for i in 3600:
			mash()
			await physics_frame
			for f in [ring.a,ring.b]:
				check(f.transform.is_finite() and Vector2(f.position.x,f.position.z).length()<6.0,"%s: a fighter left the ring, %s"%[way[3],f.position])
				check(is_finite(f.hp),"%s: health is no number"%way[3])
			if ring.menu.visible:
				over+=1
				if over>200: break
		await let_go()
		for i in 400:
			if ring.menu.visible: break
			if i%40==20: button(JOY_BUTTON_START,true)
			if i%40==24: button(JOY_BUTTON_START,false)
			await physics_frame
		check(ring.menu.visible,"%s: no pause"%way[3])
		print("%s: mode %d, page '%s', round %d, health %.0f and %.0f"%[way[3],ring.mode,ring.menu.page,ring.round_no,ring.a.hp,ring.b.hp])
		ring.main_menu()
		await physics_frame
	print("failures: ",failures)
	quit(1 if failures else 0)
