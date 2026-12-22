extends Node3D
const Fighter = preload("fighter.gd")
const Model = preload("model.gd")
const BLUE = Color("1976ee")
const RED = Color("db2036")
const Circuit=preload("circuit.gd")
const Roster=preload("roster.gd")
var names:=["BRASS","FUSE"]
var circuit:=Circuit.new()
var pace_credit:=99
var a = Fighter.new()
var b = Fighter.new()
var cam := preload("broadcast.gd").new()
var fx = preload("feedback.gd").new()
var overlay = preload("display.gd").new()
var walls := []
var stands := []
var ending := 0
var hud := CanvasLayer.new()
var arena = Model.new()
var reduced:=false
var grade:=ColorRect.new()
var lamps:=[]
var keys:Array[DirectionalLight3D]=[]
var intensity:=0.0
var extras:=[]
var menu = preload("match_menu.gd").new()
var card = preload("card.gd").new()
var replay = preload("replay.gd").new()
var perf = preload("perf.gd").new()
var bare := false
var mode := 0
var frame := 0
var active := false
var paused := false
const Stick = preload("punch_stick.gd")
var sticks := [Stick.new(),Stick.new()]
const Motion=preload("movement.gd")
var motions:=[Motion.new(),Motion.new()]
var left_power:=false
var right_axes:=[Vector2.ZERO,Vector2.ZERO]
var dragging := false
var mouse_origin := Vector2.ZERO
var mouse_stick := Vector2.ZERO
var punches := [-1,-1]
var held_mods := [0,0]
var axis := Vector3.RIGHT
var pads := []
var freeze := 0
var impact_tail:=0
var load_phase:=0
var half_step := false
var slow_tail := 0
const DRILL = 3
const LESSON_TIME = 126
const CUE = 64

func _ready():
	circuit.restore()
	for i in 2: sticks[i].layout=circuit.layouts[i]
	add_child(arena)
	add_child(cam)
	add_child(hud)
	cam.fov = 35
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("07080c")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("98abd2")
	env.ambient_light_energy = 0.26
	cam.environment = env
	for i in 3:
		var light := DirectionalLight3D.new()
		add_child(light)
		keys.append(light)
		light.rotation_degrees = [Vector3(-57,31,0),Vector3(-24,177,0),Vector3(-23,-105,0)][i]
		light.light_energy = [1.55,2.65,0.63][i]
		light.light_color = [Color("ffe1bc"),Color("85d4ff"),Color("ff8052")][i]
	var wear:=NoiseTexture2D.new()
	var noise:=FastNoiseLite.new()
	noise.frequency=0.067
	noise.fractal_octaves=4
	wear.noise=noise
	wear.seamless=true
	var surface:=ShaderMaterial.new()
	surface.shader=preload("canvas.gdshader")
	surface.set_shader_parameter("wear",wear)
	arena.piece("canvas",Vector3(0,-0.06,0),Vector3(7,0.12,7),Color("304767"),true).material_override=surface
	var wall_mat:=ShaderMaterial.new()
	wall_mat.shader=preload("foundry.gdshader")
	wall_mat.set_shader_parameter("wear",wear)
	var bulb:=ShaderMaterial.new()
	bulb.shader=preload("lamps.gdshader")
	grade.size=Vector2(1280,800)
	grade.mouse_filter=Control.MOUSE_FILTER_IGNORE
	grade.material=ShaderMaterial.new()
	grade.material.shader=preload("grade.gdshader")
	hud.add_child(grade)
	for i in 4:
		var pivot := Node3D.new()
		add_child(pivot)
		pivot.rotation.y = i*PI/2
		var wall = Model.new()
		pivot.add_child(wall)
		walls.append(wall)
		wall.piece("pad",Vector3(3.24,0.76,-3.24),Vector3(0.21,1.54,0.21),Color("541910") if i%2 else Color("14394a"),true)
		for j in 4:
			wall.piece(j,Vector3(0,0.41+j*0.31,-3.24),Vector3(6.48,0.036,0.036),[Color("302e2e"),Color("a69782"),Color("b6a994"),Color("ad3524")][j],true)
		var stand = Model.new()
		pivot.add_child(stand)
		stands.append(stand)
		var backing:=MeshInstance3D.new()
		backing.mesh=QuadMesh.new()
		backing.mesh.size=Vector2(22,7)
		backing.position=Vector3(0,2.6,-10.3)
		backing.material_override=wall_mat
		stand.add_child(backing)
		for j in 7:
			var x:float=(j-3)*2.73
			stand.piece(j,Vector3(x,2.4,-9),Vector3(0.16,6,0.17),Color("101114"),true)
			var lamp:=MeshInstance3D.new()
			lamp.mesh=QuadMesh.new()
			lamp.mesh.size=Vector2(4.2,3.5)
			lamp.position=Vector3(x,2.53,-7.9)
			lamp.material_override=bulb
			stand.add_child(lamp)
			lamps.append(lamp)
		stand.piece("girder",Vector3(0,2.68,-8),Vector3(18,0.115,0.12),Color("111117"),true)
		for j in 3:
			wall.piece(50+j,Vector3(3.18,0.71+j*0.31,-3.18),Vector3(0.31,0.23,0.31),Color("241e1e"),true)
		for j in 4:
			wall.piece(40+j,Vector3(-2.8+1.84*j,0.87,-3.24),Vector3(0.055,1.00,0.038),Color("141b2b"),true)
		extras.append(stand.crowd(i))
	for f in [a,b]:
		add_child(f)
		f.add_child(Model.new())
		f.get_child(0).prepare(f==a)
	add_child(fx)
	add_child(replay)
	replay.bind()
	hud.add_child(overlay)
	hud.add_child(menu)
	hud.add_child(perf)
	hud.add_child(card)
	perf.visible=false
	Input.joy_connection_changed.connect(_on_joy_changed)
	main_menu()

# Android sends lifecycle events through notifications. Pause a live bout
# when the app loses focus, and map the system back button to Esc.
func _notification(what):
	if what in [NOTIFICATION_APPLICATION_PAUSED,NOTIFICATION_APPLICATION_FOCUS_OUT]:
		if in_bout(): menu.open(true)
	elif what==NOTIFICATION_APPLICATION_RESUMED or what==NOTIFICATION_APPLICATION_FOCUS_IN:
		perf.hold()
	# Playdeck handles Android Back for all games.

func in_bout() -> bool:
	return not menu.visible and active and not finished()

func _on_joy_changed(device:int,connected:bool):
	overlay.pad_note=150
	overlay.pad_text=("CONNECTED     /     " if connected else "DISCONNECTED     /     ")+Input.get_joy_name(device).to_upper()
	if not connected and in_bout():
		menu.open(true)
		menu.notice="CONTROLLER DISCONNECTED     /     RECONNECT OR USE ANY INPUT TO RESUME"

func set_reduced(value:bool):
	reduced=value
	get_viewport().scaling_3d_scale=0.74 if reduced else 1.0
	for lamp in lamps: lamp.visible=not reduced
	for crowd in extras: crowd.multimesh.visible_instance_count=120 if reduced else -1
	grade.visible=not reduced
	preload("sculpt.gd").fine=not reduced
	for f in [a,b]:
		if f==null: continue
		for mesh in f.get_child(0).kit_meshes.values():
			var mat=mesh.surface_get_material(0) if mesh.get_surface_count() else null
			if mat is ShaderMaterial: mat.set_shader_parameter("detail",0.0 if reduced else 1.0)
	menu.queue_redraw()

func corner_name(i:int) -> String:
	return names[i]

# Story and rival bouts: Brass against a circuit fighter, neutral stats.
func dress(id:int):
	circuit.rival=id
	a.get_child(0).dress(-1)
	b.get_child(0).dress(id)
	names=["BRASS",Circuit.NAMES[id]]
	for f in [a,b]: Roster.neutral(f)
	keys[1].light_color=Color("85d4ff").lerp(Color(Circuit.INK[id]),0.24 if id>0 else 0)
	cam.environment.ambient_light_color=Color("98abd2").lerp(Color(Circuit.INK[id]),0.32 if id>0 else 0)

func main_menu():
	circuit.chapter=-1
	dress(circuit.selected)
	bare = menu.bare
	mode = 0
	reset()
	a.position.x = -0.49
	b.position.x = 0.49
	for f in [a,b]:
		f.get_child(0).plant(f)
		f.cover=0.25
		f.guard_pose=0.25
	menu.open(false)
	present()

# Exhibition bouts use the roster picks for both corners.
func dress_roster():
	var picks:Array=circuit.picks
	var alt:bool=picks[0]==picks[1]
	a.get_child(0).dress(Roster.look(picks[0]))
	b.get_child(0).dress(Roster.look(picks[1]),alt)
	circuit.rival=Roster.rival(picks[1])
	names=[Roster.NAMES[picks[0]],Roster.NAMES[picks[1]]]
	Roster.apply(a,picks[0])
	Roster.apply(b,picks[1])
	var ink:=Color(Roster.INK[picks[1]])
	keys[1].light_color=Color("85d4ff").lerp(ink,0.24 if picks[1]>0 else 0)
	cam.environment.ambient_light_color=Color("98abd2").lerp(ink,0.32 if picks[1]>0 else 0)

func start_match(which:int,knuckles:bool,chapter:=-1):
	circuit.chapter=chapter
	if chapter<0 and which in [0,2]: dress_roster()
	else: dress(chapter if chapter>=0 else 0)
	mode=which
	bare=knuckles and mode in [0,2]
	reset()
	present()
	if mode!=DRILL:
		var title:="BARE KNUCKLE" if bare else "BOXING"
		if chapter>=0: title="LAST BELL     /     CHAPTER %02d"%(chapter+1)
		elif mode==2: title+="     /     PLAYER VS PLAYER"
		var rival:=Color(Roster.INK[circuit.picks[1]]) if chapter<0 and circuit.picks[1]>0 else Color("cf2422")
		card.open(corner_name(0),corner_name(1),title,Color("2a62d8"),rival)

func pad_slot(device:int) -> int:
	var devices:=Input.get_connected_joypads()
	if mode==2 and devices.size()==1 and devices.has(device): return 1
	return devices.find(device)

func pad_id(i:int) -> int:
	if mode==2 and pads.size()==1: return pads[0] if i==1 else -1
	return pads[i] if pads.size()>i else -1

func reset():
	circuit.reset()
	pace_credit=99
	menu.page=""
	menu.hide()
	overlay.show()
	overlay.view_note=0
	get_tree().paused = false
	for f in [a,b]:
		f.position = Vector3(-0.69 if f==a else 0.69,0,0)
		f.rotation.y = 0 if f==a else PI
		f.reset_state()
		f.jab_delay=5 if circuit.speed<=75 else (2 if circuit.speed<100 else 0)
		f.bare=bare
		f.get_child(0).plant(f)
	cam.reset()
	fx.clear()
	set_intensity(0)
	overlay.trailing=[100.0,100.0]
	ending=0
	reset_sticks()
	replay.clear()
	perf.hold()
	axis=Vector3.RIGHT
	frame=0
	active=false
	paused=false
	freeze=0
	impact_tail=0
	load_phase=0
	half_step=false
	slow_tail=0
	punches=[-1,-1]
	held_mods=[0,0]

func reset_sticks():
	for motion in motions: motion.reset()
	right_axes.fill(Vector2.ZERO)
	punches.fill(-1)
	held_mods.fill(0)
	for f in [a,b]:
		f.clear_requests()
	for stick in sticks: stick.reset(true)
	dragging=false
	mouse_stick=Vector2.ZERO

func _input(e):
	if card.shown and (e is InputEventKey or e is InputEventJoypadButton or e is InputEventScreenTouch or e is InputEventMouseButton) and e.is_pressed():
		card.skip()
		get_viewport().set_input_as_handled()
		return
	if (e is InputEventKey and e.pressed and not e.echo and e.keycode==KEY_P) or (e is InputEventJoypadButton and e.pressed and e.button_index==JOY_BUTTON_RIGHT_STICK):
		perf.cycle()
		overlay.detail_note=85
		overlay.queue_redraw()
		menu.queue_redraw()
		return
	if (e is InputEventKey and e.pressed and not e.echo and e.keycode==KEY_F3) or (e is InputEventJoypadButton and e.pressed and e.button_index==JOY_BUTTON_LEFT_STICK):
		perf.toggle_stats()
		return
	if menu.visible:
		menu.handle(e)
		return
	if replay.playing and e.is_pressed() and not (e is InputEventKey and (e.echo or e.keycode in [KEY_R,KEY_ESCAPE])) and not (e is InputEventJoypadButton and e.button_index in [JOY_BUTTON_BACK,JOY_BUTTON_START]) and not e is InputEventJoypadMotion and not e is InputEventMouseMotion:
		replay.skip()
		return
	if e is InputEventJoypadMotion and e.axis in [JOY_AXIS_RIGHT_X,JOY_AXIS_RIGHT_Y] and not finished():
		var slot:=pad_slot(e.device)
		if slot==0 or (slot==1 and mode==2):
			right_axes[slot][e.axis-JOY_AXIS_RIGHT_X]=e.axis_value
			var point:Vector2=right_axes[slot]
			var guarded:=Input.is_joy_button_pressed(e.device,JOY_BUTTON_RIGHT_SHOULDER)
			sticks[slot].observe(point,guarded and not straight_lane(point) and point.length()>=Stick.NEUTRAL)
		return
	if e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT:
		dragging=e.pressed
		mouse_origin=e.position
		mouse_stick=Vector2.ZERO
		return
	if e is InputEventMouseMotion and dragging:
		mouse_stick=((e.position-mouse_origin)/92.0).limit_length()
		return
	if not e.is_pressed() or (e is InputEventKey and e.echo): return
	var k = e.keycode if e is InputEventKey else -1
	var btn = e.button_index if e is InputEventJoypadButton else -1
	if k==KEY_C:
		cam.ringside=not cam.ringside
		fx.enabled=cam.ringside
		overlay.view_note=80
		overlay.queue_redraw()
	if finished() and ending>45 and (k in [KEY_ENTER,KEY_SPACE] or btn==JOY_BUTTON_A):
		menu.scorecard()
		return
	if k==KEY_R or btn==JOY_BUTTON_BACK: reset()
	if circuit.chapter<0 and (k==KEY_F or btn==JOY_BUTTON_DPAD_UP):
		start_match(0 if mode==DRILL else DRILL,false)
	if mode==DRILL and (k in [KEY_G,KEY_B] or btn in [JOY_BUTTON_DPAD_RIGHT,JOY_BUTTON_DPAD_LEFT]):
		reset()
		frame=(6 if k==KEY_B or btn==JOY_BUTTON_DPAD_LEFT else 4)*LESSON_TIME
		active=true
		return
	if k==KEY_T and circuit.chapter<0:
		start_match((mode+1)%4,false)
	if k==KEY_ESCAPE or btn==JOY_BUTTON_START:
		if finished(): main_menu()
		else: menu.open(true)
		return
	if finished(): return
	if paused: return
	var key_id := [KEY_J,KEY_K,KEY_U,KEY_I,KEY_N,KEY_M].find(k)
	if key_id>=0: punches[0]=key_id
	if mode==2:
		var red_id := [KEY_KP_1,KEY_KP_2,KEY_KP_4,KEY_KP_5,KEY_KP_7,KEY_KP_8].find(k)
		if red_id>=0: punches[1]=red_id
	var hand := [JOY_BUTTON_A,JOY_BUTTON_Y,JOY_BUTTON_X,JOY_BUTTON_B].find(btn)
	if hand>=0:
		var id := pad_slot(e.device)
		if id in [0,1]:
			if Input.is_joy_button_pressed(e.device,[JOY_BUTTON_X,JOY_BUTTON_B,JOY_BUTTON_A,JOY_BUTTON_Y][hand]):
				hand=4+hand%2
			punches[id]=hand

func shoulder_flags(rb:bool,lb:bool,rt:bool,lt:bool,_y:float) -> int:
	var flags:=Fighter.BLOCK if rb else 0
	if lb: flags|=Fighter.GUARDED_LEAN if rb else Fighter.LEAN
	if (lt if left_power else rt): flags|=Fighter.POWER
	if (rt if left_power else lt): flags|=Fighter.PUSH
	return flags

func numpad_flags(rb:bool,lb:bool,rt:bool,lt:bool,y:float) -> int:
	var flags := (Fighter.BLOCK if rb else 0) | (Fighter.POWER if rt else 0) | (Fighter.LEAN if lt else 0)
	if lb:
		if rb: flags |= Fighter.GUARDED_LEAN
		else: flags |= Fighter.ROLL_LEFT if y<0 else Fighter.ROLL_RIGHT
	return flags

func straight_lane(point:Vector2) -> bool:
	return not circuit.high_up and point.y< -0.12 and absf(point.x)< -point.y*0.365

func stick_input(i:int,stick:Vector2,flags:int) -> int:
	var guard:=bool(flags & Fighter.BLOCK)
	# R1 reserves both sides and down. A fresh flick up can still jab.
	var straight:=straight_lane(stick) or (stick.length()<Stick.NEUTRAL and straight_lane(sticks[i].peak))
	var attack:int=sticks[i].sample(stick,guard and not straight)
	if attack>=0: punches[i]=attack
	if guard and circuit.high_up and stick.y< -0.56 and absf(stick.x)< -stick.y:
		flags&=~Fighter.AUTO_GUARD
		flags&=~Fighter.LEAN
		flags|=Fighter.HIGH_COVER
	elif guard and stick.y>0.56 and stick.y>absf(stick.x):
		flags |= Fighter.CHIN_COVER
	elif guard and absf(stick.x)>0.56 and absf(stick.x)>absf(stick.y):
		flags |= Fighter.LEFT_COVER if stick.x<0 else Fighter.RIGHT_COVER
	return flags

func read_controls(i):
	var v := Vector2.ZERO
	var flags := 0
	if i==0:
		v=Vector2(int(Input.is_key_pressed(KEY_D))-int(Input.is_key_pressed(KEY_A)),int(Input.is_key_pressed(KEY_S))-int(Input.is_key_pressed(KEY_W)))
		flags=int(Input.is_key_pressed(KEY_SHIFT))+2*int(Input.is_key_pressed(KEY_SPACE))+4*int(Input.is_key_pressed(KEY_CTRL))
		if Input.is_key_pressed(KEY_Q): flags |= Fighter.LEFT_COVER if flags & Fighter.BLOCK else Fighter.ROLL_LEFT
		if Input.is_key_pressed(KEY_E): flags |= Fighter.RIGHT_COVER if flags & Fighter.BLOCK else Fighter.ROLL_RIGHT
		if flags&Fighter.BLOCK and Input.is_key_pressed(KEY_X): flags |= Fighter.CHIN_COVER
		if flags&Fighter.BLOCK and Input.is_key_pressed(KEY_Z): flags |= Fighter.HIGH_COVER
		if Input.is_key_pressed(KEY_H): flags|=Fighter.PUSH
		if Input.is_key_pressed(KEY_V): flags|=Fighter.GUARDED_LEAN
		if flags&Fighter.BLOCK and Input.is_key_pressed(KEY_BRACKETLEFT): flags|=Fighter.ROLL_LEFT
		if flags&Fighter.BLOCK and Input.is_key_pressed(KEY_BRACKETRIGHT): flags|=Fighter.ROLL_RIGHT
	else:
		v=Vector2(int(Input.is_key_pressed(KEY_RIGHT))-int(Input.is_key_pressed(KEY_LEFT)),int(Input.is_key_pressed(KEY_DOWN))-int(Input.is_key_pressed(KEY_UP)))
		flags=numpad_flags(Input.is_key_pressed(KEY_KP_0),Input.is_key_pressed(KEY_KP_6),Input.is_key_pressed(KEY_KP_ADD),Input.is_key_pressed(KEY_KP_3),v.y)
		if flags&Fighter.BLOCK and Input.is_key_pressed(KEY_KP_9): flags|=Fighter.ROLL_RIGHT
		if flags&Fighter.BLOCK and Input.is_key_pressed(KEY_KP_ENTER): flags|=Fighter.ROLL_LEFT
		if Input.is_key_pressed(KEY_KP_PERIOD): flags|=Fighter.PUSH
		if Input.is_key_pressed(KEY_KP_SUBTRACT): flags |= Fighter.CHIN_COVER
		if Input.is_key_pressed(KEY_KP_DIVIDE): flags |= Fighter.LEFT_COVER
		if Input.is_key_pressed(KEY_KP_MULTIPLY): flags |= Fighter.RIGHT_COVER
	var stick:=Vector2.ZERO
	var p:=pad_id(i)
	if p>=0:
		var left := Vector2(Input.get_joy_axis(p,JOY_AXIS_LEFT_X),Input.get_joy_axis(p,JOY_AXIS_LEFT_Y))
		if left.length()>0.18: v=left
		flags |= shoulder_flags(Input.is_joy_button_pressed(p,JOY_BUTTON_RIGHT_SHOULDER),
			Input.is_joy_button_pressed(p,JOY_BUTTON_LEFT_SHOULDER),
			Input.get_joy_axis(p,JOY_AXIS_TRIGGER_RIGHT)>0.35,Input.get_joy_axis(p,JOY_AXIS_TRIGGER_LEFT)>0.35,left.y)
		stick=Vector2(Input.get_joy_axis(p,JOY_AXIS_RIGHT_X),Input.get_joy_axis(p,JOY_AXIS_RIGHT_Y))
		if flags&Fighter.BLOCK and Input.is_joy_button_pressed(p,JOY_BUTTON_RIGHT_SHOULDER):
			flags|=Fighter.AUTO_GUARD
			if flags&Fighter.GUARDED_LEAN and v.length()<0.3: flags|=Fighter.LEAN
	if dragging and i==0: stick=mouse_stick
	flags=stick_input(i,stick,flags)
	if p>=0 and punches[i]>=0 and Input.is_joy_button_pressed(p,JOY_BUTTON_LEFT_SHOULDER):
		# Leaning away or sideways keeps the shot upstairs.
		flags|=Fighter.PLANTED_PUNCH
		if v.length()<=0.36 or v.x*(1 if i==0 else -1)>=0.25: flags|=Fighter.LEAN
		else: flags&=~Fighter.LEAN
	if punches[i]>=0:
		held_mods[i] |= flags & (Fighter.LEAN | Fighter.POWER)
		flags |= held_mods[i]
	var dir := axis*v.x+axis.cross(Vector3.UP)*v.y
	return [dir.limit_length(),punches[i],flags]

func lesson() -> int:
	return floori(frame/float(LESSON_TIME)) % 8

func cpu():
	var dir:Vector3=b.position.direction_to(a.position)
	var dist:float=b.position.distance_to(a.position)
	if mode==1: return [Vector3.ZERO,-1,0]
	if mode==DRILL:
		var beat := frame%LESSON_TIME
		if beat==CUE:
			return [Vector3.ZERO,[0,1,1,2,2,3,4,5][lesson()],[0,1,4,4,4,4,0,4][lesson()]]
		if beat<CUE-8 and dist>0.92: return [dir*0.67,-1,0]
		return [Vector3.ZERO,-1,0]
	if b.opening>0: return [Vector3.ZERO,1,4]
	if b.rocked>0:
		var pivot:=dir.cross(Vector3.UP)*(-0.65 if b.position.dot(dir.cross(Vector3.UP))>0 else 0.65)
		if b.rocked%75<23 and b.gas>=9: return [pivot,-1,Fighter.ROLL_RIGHT]
		return [pivot-dir*0.58,-1,Fighter.BLOCK]
	if a.rocked>0 and b.gas>14:
		if dist>0.99: return [dir,-1,0]
		if b.tick<0 and b.stun==0:
			if b.gas>35 and a.guard: return [Vector3.ZERO,2,Fighter.LEAN]
			return [Vector3.ZERO,3 if b.gas>28 else 1,Fighter.POWER if b.gas>28 else 0]
		return [dir*0.52,-1,0]
	if bare:
		var tactic=bare_tactics(dir,dist)
		if tactic!=null: return tactic
	if circuit.chapter>=0 or circuit.rival>0: return circuit.corner(self,dir,dist)
	# Approach, work behind a jab, reset the range. Vary the follow-up by exchange.
	var cycle:=frame%212
	var pattern:=floori(frame/212.0)%3
	var lateral:=dir.cross(Vector3.UP)*(1 if pattern==1 else -1)
	if cycle>=185 and b.gas>=26: return [lateral*0.44,-1,0]
	if b.gas<26 or cycle>=153: return [-dir*0.57+lateral*0.36,-1,2]
	if dist>1.115: return [dir*0.87,-1,0]
	if cycle<30: return [lateral*0.7+dir*0.17,-1,2]
	if cycle>=79 and cycle<108:
		if pattern==2 and cycle<100: return [Vector3.ZERO,-1,Fighter.ROLL_LEFT]
		return [lateral*0.44,-1,3 if pattern==1 else 2]
	var punch: int = -1
	var flags:=0
	if cycle==32: punch=0
	# Mix in a double jab before the rear hook.
	if pattern==1 and not bare and cycle==44: punch=0
	if cycle==(56 if pattern==1 and not bare else 49): punch=[1,3,1][pattern]
	if bare and cycle==68: punch=2
	if cycle==110:
		punch=[2,0,4][pattern]
		flags=[1,0,4][pattern]
		if bare and pattern==1:
			punch=3
			flags=4
	if cycle==131 and pattern==1: punch=1
	if cycle==131 and pattern==0 and dist<1.0: punch=2
	return [dir*0.56 if dist>0.89 else Vector3.ZERO,punch,flags]

# Bare knuckle: answer a focused opponent, build focus at range and cash
# it in with a single committed shot. Returns null to use the normal plan.
func bare_tactics(dir:Vector3,dist:float):
	var lateral:=dir.cross(Vector3.UP)*(1 if (frame/240)%2 else -1)
	# A focused player is dangerous but wide open. Rush them with a jab or
	# back out of range, depending on the rhythm of the bout.
	if a.focus>=1.0:
		if (frame/300)%2==0:
			if dist>0.95: return [dir*0.9,-1,0]
			if b.tick<0: return [Vector3.ZERO,0,0]
		return [-dir*0.6+lateral*0.4,-1,Fighter.BLOCK]
	if b.focus>=1.0:
		if dist>0.86: return [dir*0.8,-1,0]
		if b.tick<0: return [Vector3.ZERO,3 if frame%2 else 2,0]
		return null
	if dist>1.22 and b.gas>35 and frame%420<150 and a.tick<0:
		return [Vector3.ZERO,-1,0]
	return null

func finished() -> bool:
	if bare: return a.finish!="" or b.finish!=""
	return minf(a.hp,b.hp)<=0 or frame>=10800

# Stretch the plant on committed single shots. Never meter a jab,
# a linked follow-up or a timed counter behind this preparation.
func loading_shot(f) -> bool:
	return f.tick>=1 and f.tick<8 and not (f.linked or f.timed_counter or f.quick_jab()) and f.power

func _physics_process(_dt):
	pads=Input.get_connected_joypads()
	if card.holding():
		present()
		return
	if menu.visible:
		if not paused:
			a.breath+=0.05
			b.breath+=0.043
			present()
		return
	if paused: return
	if freeze>0:
		# A hit pause freezes bodies only. Keep reading releases, modifiers
		# and the next punch even when the physics step is skipped.
		if not finished():
			read_controls(0)
			if mode==2: read_controls(1)
		freeze-=1
		return
	if finished():
		if ending>=128:
			fx.advance()
			var was:bool=replay.playing
			if replay.tick() or was: overlay.queue_redraw()
			elif mode in [0,2] and not replay.wanted(): menu.scorecard()
			return
		if ending==0:
			circuit.finalize(self)
			fx.bell(3)
		ending+=1
		for f in [a,b]:
			var model=f.get_child(0)
			var foe=b if f==a else a
			if foe.finish!="" or f.hp<=0:
				if not model.fall: model.launch(f)
				f.down=smoothstep(0,46,ending)
				# Stretch only the opening beat. Keep the solver step fixed.
				if ending<=22 and ending%2==0: continue
				model.fall.advance()
				if model.fall.thud>0:
					fx.canvas_hit(model.fall.thud)
			else:
				f.settle()
		present()
		return
	var x=read_controls(0)
	var y=read_controls(1) if mode==2 else cpu()
	if not active and (x[0]!=Vector3.ZERO or x[1]>=0 or x[2] or (mode==2 and (y[0]!=Vector3.ZERO or y[1]>=0 or y[2]))):
		active=true
		if mode!=DRILL: fx.bell(1)
	# Poll both controllers at 60 Hz even when the fight clock is slower.
	# Initial credit lets the first move start without a pacing delay.
	if active:
		pace_credit+=circuit.speed
		if pace_credit<100: return
		pace_credit-=100
	# Poll every real tick, preserving queued buttons and stick flicks.
	# Only the fight clock slows, including attack and recovery windows.
	if active and (a.opening>0 or b.opening>0 or slow_tail>0):
		half_step = not half_step
		if half_step: return
		impact_tail=0
	else:
		half_step = false
		if impact_tail>0:
			# Half speed at contact, then two out of every three ticks.
			impact_tail-=1
			if impact_tail in [13,11,9,7,4,1]: return
		elif active and (loading_shot(a) or loading_shot(b)):
			load_phase=(load_phase+1)%4
			if load_phase==0: return
		else: load_phase=0
	if active:
		prepare_moves(0,x)
		if mode==2: prepare_moves(1,y)
		simulate(x,y)
	punches=[-1,-1]
	held_mods=[0,0]
	present()

# Resolve gestures once per committed tick, never once per raw axis event.
func prepare_moves(i:int,cmd:Array):
	var forward:=axis if i==0 else -axis
	var v:=Vector2(cmd[0].dot(forward),cmd[0].dot(forward.cross(Vector3.UP)))
	var outside:bool=cmd[1]>=0 and a.position.distance_to(b.position)>Fighter.REACH[cmd[1]]+0.26
	var action:int=motions[i].sample(v,cmd[2],cmd[1],pad_id(i)>=0,outside)
	cmd[2]=(cmd[2]&~Fighter.PUSH)|action
	if action&(Fighter.CLINCH|Fighter.PUSH): cmd[1]=-1

func inside_move(f,other,flags:int):
	if not flags&(Fighter.PUSH|Fighter.CLINCH): return
	if f.stun or f.tick>=0 or f.shove or f.roll_tick or f.gas<6: return
	if f.tied:
		if flags&Fighter.PUSH: separate(f,other)
		return
	if f.grip_lock: return
	f.clear_requests()
	f.gas-=6
	f.grip_lock=37
	f.interrupt_motion()
	if flags&Fighter.CLINCH:
		if f.position.distance_to(other.position)>1.04 or other.tick>=0 or other.roll_tick: return
		for boxer in [f,other]:
			boxer.interrupt_motion()
			boxer.clear_requests()
			boxer.tied=46
			boxer.velocity=Vector3.ZERO
			boxer.impulse=Vector3.ZERO
			boxer.grip_lock=80
			boxer.break_chain()
	else:
		f.shove=13

func separate(f,other):
	var push:Vector3=f.position.direction_to(other.position)
	f.tied=0
	other.tied=0
	f.impulse=-push*1.45
	other.impulse=push*3.8
	fx.play_clip("guard",-13,0.8)

func simulate(x,y):
	frame+=1
	slow_tail=maxi(0,slow_tail-1)
	if a.tied==1: separate(a,b)
	inside_move(a,b,x[2])
	inside_move(b,a,y[2])
	a.step(b,x[0],x[1],x[2])
	b.step(a,y[0],y[1],y[2])
	if a.tick==0: circuit.thrown[0]+=1
	if b.tick==0: circuit.thrown[1]+=1
	if a.position.distance_to(b.position)<1.03:
		if a.shove==7: separate(a,b)
		elif b.shove==7: separate(b,a)
	if a.tied and b.tied:
		var close:Vector3=a.position.direction_to(b.position)*maxf(0,a.position.distance_to(b.position)-0.77)*0.20
		a.position+=close
		b.position-=close
	contain()
	for f in [a,b]:
		if f.tick==f.wind()-5:
			if fx.has_clip("swing"): fx.play_clip("swing_hard" if f.power else ("swish" if f.kind<2 else "swing"),-15 if f.power else -19,1.0 if f.power else 1.12)
			else: fx.play_clip("air",-17 if f.power else -22,0.91 if f.power else 1.19)
	var hit=a.contact(b)
	var reply=b.contact(a)
	var hurt:=maxi(a.rocked,b.rocked)
	if hurt>15 and (Fighter.ROCK_TIME-hurt)%38 in [0,9]:
		fx.play_clip("pulse",-10 if (Fighter.ROCK_TIME-hurt)%38==0 else -17,1.0)
	if hit: resolve(a,b,1)
	if reply: resolve(b,a,0)
	if bare:
		# Score both punches in a trade before breaking either chain.
		for f in [a,b]:
			if f.tick==f.wind()+3 and not f.spent: f.break_chain()
		if hit and not b.defended() and b.finish=="": b.break_chain()
		if reply and not a.defended() and a.finish=="": a.break_chain()
	if a.escaped(b) or b.escaped(a):
		fx.play_clip("air",-7,0.41)
		fx.play_clip("body",-18,0.64)
	for f in [a,b]:
		if f.tick==0 and f.timed_counter: slow_tail=3
	if finished(): circuit.finalize(self)

func resolve(attacker,victim,slot):
	var exposed:bool = victim.wide_open()
	victim.take_hit(attacker)
	circuit.impact(1-slot,attacker,victim)
	if bare: attacker.score(victim,exposed)
	fx.strike(attacker,victim,pads,slot)
	if victim.event=="PARRY":
		fx.play_clip("air",-7,0.41)
		fx.play_clip("body",-16,0.59)
	var hold := 0 if victim.defended() else (1 if victim.impact<0.42 else (2 if victim.impact<0.87 else 4))
	if victim.rocked==Fighter.ROCK_TIME:
		hold=5
		fx.play_clip("air",-9,0.30)
		fx.cheer(0.5)
	# Keep slow motion for the big moments so combinations stay crisp.
	if not victim.defended() and (victim.impact>=0.87 or attacker.timed_counter):
		impact_tail=maxi(impact_tail,14)
	freeze=maxi(freeze,hold)
	if victim.hp<=0 or attacker.finish!="":
		freeze=5
		fx.play_clip("ko" if fx.has_clip("ko") else "heavy",-3 if fx.has_clip("ko") else -5,0.9 if fx.has_clip("ko") else 0.67)
		fx.cheer(1.0)
		fx.flash=1.0
		replay.mark_finish()
		if fx.enabled: fx.kick=1.72

func contain():
	for i in 5:
		var push:Vector3=a.position.direction_to(b.position)*maxf(0,0.71-a.position.distance_to(b.position))*0.5
		a.position=(a.position-push).clamp(Vector3.ONE*-2.87,Vector3.ONE*2.87)
		b.position=(b.position+push).clamp(Vector3.ONE*-2.87,Vector3.ONE*2.87)

# Reuse the existing three lights and vignette. The HUD stays ungraded.
func set_intensity(value:float):
	intensity=value
	cam.environment.ambient_light_energy=0.26-0.14*value
	keys[0].light_energy=1.55-0.27*value
	keys[1].light_energy=2.65+1.13*value
	keys[2].light_energy=0.63+0.82*value
	keys[2].light_color=Color("ff8052").lerp(Color("ff4b29"),value)
	grade.material.set_shader_parameter("urgency",value)

func present():
	var hurt:=maxi(a.rocked,b.rocked)
	if hurt>0 or intensity>0:
		var pulse:=0.9+0.1*cos((Fighter.ROCK_TIME-hurt)*TAU/38)
		var target:=pulse*smoothstep(0,25,hurt) if ending==0 else 0.0
		set_intensity(move_toward(intensity,target,0.14 if target>intensity else 0.041))
	if ending==0: axis=axis.lerp(a.position.direction_to(b.position),0.18).normalized()
	if menu.visible and not paused and menu.page=="roster":
		cam.position=Vector3(0.0,1.36,2.62+0.03*sin(a.breath*0.3))
		cam.look_at(Vector3(0.0,1.12,0))
	elif menu.visible and not paused and menu.page=="story":
		cam.position=Vector3(-0.51,1.43,1.38)
		cam.look_at(Vector3(0.015,1.37,0.0))
	elif menu.visible and not paused:
		cam.position=Vector3(-0.57+0.05*sin(a.breath*0.39),1.31,2.13)
		cam.look_at(Vector3(-0.455,1.31,0))
	else:
		cam.follow(a,b,axis,fx)
	fx.advance()
	cull()
	for i in 2:
		var f=[a,b][i]
		var model=f.get_child(0)
		var before:int=model.swinging
		model.feet(f)
		if before>=0 and model.swinging<0: fx.play_clip("shoe",-33,0.75)
		model.pose(f)
	overlay.update_bars()
	if not menu.visible and (active or ending>0): replay.record()

# Hide the walls and stands between the camera and the ring.
func cull():
	for wall in walls:
		wall.visible=wall.to_local(cam.position).z > -3.16
	for stand in stands:
		stand.visible=stand.to_local(cam.position).z > -5.4
