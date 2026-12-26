extends SceneTree
# A button hit by accident never costs the fight: beside the taunts lies d-pad up, beside the sticks lies Back.
# In practice the same buttons change the lesson and start over. Run: bash tests/ringside.sh check_slips
var ring:Node
var failures := 0
func _initialize(): run.call_deferred()
func check(ok:bool,what:String):
	if not ok:
		push_error(what)
		failures+=1
func press(e:InputEvent):
	e.pressed=true
	ring._input(e)
	await physics_frame
	e.pressed=false
	ring._input(e)
	await physics_frame
func button(b:int):
	var e:=InputEventJoypadButton.new()
	e.button_index=b as JoyButton
	await press(e)
func key(k:int):
	var e:=InputEventKey.new()
	e.keycode=k as Key
	e.physical_keycode=k as Key
	await press(e)
func begin(mode:int,chapter:=-1,online:=-1):
	ring.start_match(mode,false,chapter)
	ring.card.hide()
	ring.card.shown=false
	ring.show_ticks=0
	ring.online_side=online
	ring.active=true
	ring.a.hp=61.0
	ring.round_no=2
func same(mode:int,what:String):
	check(ring.mode==mode and ring.round_no==2 and is_equal_approx(ring.a.hp,61.0),what+": the fight is gone (mode %d, round %d, health %.0f)"%[ring.mode,ring.round_no,ring.a.hp])
func run():
	ring=load("res://Ring.tscn").instantiate()
	root.add_child(ring)
	for i in 6: await process_frame
	ring.opening.showing=false
	ring.set_physics_process(false)
	for set in [[0,-1,-1,"a fight"],[2,-1,-1,"two at one screen"],[0,0,-1,"a chapter"],[2,-1,0,"online"],[2,-1,1,"online, the other corner"]]:
		begin(set[0],set[1],set[2])
		for b in [JOY_BUTTON_DPAD_UP,JOY_BUTTON_DPAD_DOWN,JOY_BUTTON_DPAD_LEFT,JOY_BUTTON_DPAD_RIGHT,JOY_BUTTON_BACK,JOY_BUTTON_LEFT_STICK,JOY_BUTTON_RIGHT_STICK]:
			await button(b)
			same(set[0],"%s, button %d"%[set[3],b])
		for k in [KEY_R,KEY_F,KEY_T,KEY_G,KEY_B]:
			await key(k)
			same(set[0],"%s, key %s"%[set[3],OS.get_keycode_string(k)])
	begin(1)
	await button(JOY_BUTTON_DPAD_UP)
	check(ring.mode==ring.DRILL,"practice: d-pad up goes to the drill")
	await button(JOY_BUTTON_DPAD_UP)
	check(ring.mode==1,"and back to open sparring, mode %d"%ring.mode)
	begin(1)
	await button(JOY_BUTTON_BACK)
	check(ring.a.hp>61.0,"practice: Back starts over")
	print("failures: ",failures)
	quit(1 if failures else 0)
