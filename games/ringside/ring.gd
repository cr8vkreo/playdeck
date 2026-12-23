extends Node3D
const Fighter = preload("fighter.gd")
const Model = preload("model.gd")
const BLUE = Color("1976ee")
const RED = Color("db2036")
const Circuit=preload("circuit.gd")
const Roster=preload("roster.gd")
var names:=["BRASS","FUSE"]
var circuit:=Circuit.new()
const E=preload("edition.gd")
var street=preload("street.gd").new()
var pace_credit:=99.0
var rate:=1.0
var round_no:=1
var cards:=[0,0]
var points:=[0,0]
var round_scores:=[]
var rest_ticks:=0
var count_ticks:=0
var grit:=false
var curtain:=ColorRect.new()
var previous_screen:=TextureRect.new()
var dissolve:Tween
var last_page:=""
var a = Fighter.new()
var b = Fighter.new()
var cam := preload("broadcast.gd").new()
var fx = preload("feedback.gd").new()
var overlay = preload("display.gd").new()
const Venue=preload("venue.gd")
var venue:=Venue.new()
var canvas_mat:ShaderMaterial
var wear_map:NoiseTexture2D
var walls := []
var stands := []
var ending := 0
var hud := CanvasLayer.new()
var arena = Model.new()
var reduced:=false
var grade:=ColorRect.new()
var retro:=ColorRect.new()
var lamps:=[]
var keys:Array[DirectionalLight3D]=[]
var intensity:=0.0
var menu = preload("match_menu.gd").new()
var card = preload("card.gd").new()
var replay = preload("replay.gd").new()
var perf = preload("perf.gd").new()
var scenes = preload("showtime.gd").new()
var close = preload("closeup.gd").new()
var loose = preload("loose.gd").new()
var faces = preload("portraits.gd").new()
var inputs = preload("inputs.gd").new()
var bare := false
var mode := 0
var frame := 0
var active := false
var paused := false
# Set by the launcher: {messages = Callable, home = Callable}
var launcher := {}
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
# What happens before the first bell, counted down like a rest between
# rounds, so an online match plays it in step too. See showtime.gd.
var show_ticks:=0
var keen:=[false,false]
var eager:=false
# The picture while somebody is stunned.
var danger:=ColorRect.new()
# The titles when the game starts.
var opening=preload("opening.gd").new()
var shock:=0.0
var slow_tail := 0
const DRILL = 3
const LESSON_TIME = 126
const CUE = 64
var practice_result:=""
var practice_time:=0

func _ready():
	if E.FIRST: call_deferred("setup_playdeck_controls")
	circuit.restore()
	for i in 2: sticks[i].layout=circuit.layouts[i]
	add_child(arena)
	add_child(cam)
	add_child(hud)
	cam.fov = cam.lens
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
	wear_map=wear
	add_child(venue)
	add_child(street)
	street.build(wear)
	var surface:=ShaderMaterial.new()
	surface.shader=preload("canvas.gdshader")
	surface.set_shader_parameter("wear",wear)
	canvas_mat=surface
	surface.set_shader_parameter("ink",Venue.Fans.picture("res://tex/canvas.jpg"))
	arena.piece("apron",Vector3(0,-0.52,0),Vector3(7.12,0.8,7.12),Color("14161f"),true)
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
	retro.size=grade.size
	retro.mouse_filter=Control.MOUSE_FILTER_IGNORE
	retro.material=ShaderMaterial.new()
	retro.material.shader=preload("retro.gdshader")
	hud.add_child(retro)
	set_look()
	danger.size=Vector2(1280,800)
	danger.mouse_filter=Control.MOUSE_FILTER_IGNORE
	danger.material=ShaderMaterial.new()
	danger.material.shader=preload("danger.gdshader")
	danger.material.set_shader_parameter("grime",wear)
	danger.visible=false
	hud.add_child(danger)
	for i in 4:
		var pivot := Node3D.new()
		add_child(pivot)
		pivot.rotation.y = i*PI/2
		var wall = Model.new()
		pivot.add_child(wall)
		walls.append(wall)
		wall.piece("pad",Vector3(3.24,0.76,-3.24),Vector3(0.21,1.54,0.21),Color("541910") if i%2 else Color("14394a"),true)
		for j in 4:
			wall.piece(j,Vector3(0,0.41+j*0.31,-3.24),Vector3(6.48,0.052,0.052),[Color("302e2e"),Color("a69782"),Color("b6a994"),Color("ad3524")][j],true)
		for j in 4: wall.parts[j].mesh=rounded(true)
		wall.parts.pad.mesh=rounded(false)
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
	for f in [a,b]:
		add_child(f)
		f.add_child(Model.new())
		f.get_child(0).prepare(f==a)
	add_child(fx)
	add_child(replay)
	add_child(close)
	add_child(loose)
	add_child(faces)
	replay.bind()
	hud.add_child(overlay)
	hud.add_child(inputs)
	hud.add_child(scenes)
	hud.add_child(menu)
	hud.add_child(opening)
	hud.add_child(perf)
	hud.add_child(card)
	curtain.size=Vector2(1280,800)
	curtain.mouse_filter=Control.MOUSE_FILTER_IGNORE
	curtain.color=Color("030710")
	hud.add_child(curtain)
	previous_screen.size=curtain.size
	previous_screen.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	previous_screen.mouse_filter=Control.MOUSE_FILTER_IGNORE
	curtain.add_child(previous_screen)
	if E.FIRST:
		keys[0].light_color=Color("ffe9d2")
		cam.lens=38
		cam.fov=38
	perf.visible=false
	Input.joy_connection_changed.connect(_on_joy_changed)
	main_menu()
	if DisplayServer.get_name()!="headless" and circuit.path!="": opening.start()

# Playdeck 0.3 assigns the boxing overlay only to the original library ID.
# The launcher creates the pad after adding this scene.
func setup_playdeck_controls():
	var host=get_parent()
	if not ("pad" in host and "low" in host) or not is_instance_valid(host.pad): return
	if not host.pad.ring:
		host.pad.ring=true
		host.pad.with_touch=true
		host.pad._ready() # Rebuild the pad's action list for boxing.
	if host.low:
		perf.level=5
		perf.ceiling=5
		perf.apply()

func _notification(what):
	if what in [NOTIFICATION_APPLICATION_PAUSED,NOTIFICATION_APPLICATION_FOCUS_OUT]:
		if in_bout(): menu.open(true)
	elif what==NOTIFICATION_APPLICATION_RESUMED or what==NOTIFICATION_APPLICATION_FOCUS_IN:
		perf.hold()
	# Playdeck handles Android Back for all games.

# The launcher's online room: see app/duel.gd for what each call means.
func online(room):
	menu.net.join(room)

func lobby():
	opening.finish()
	menu.net.enter()

# On our way in, and the others are not there yet. Off again takes the page away.
func waiting(on:bool):
	if on: opening.finish()
	menu.wait(on)

func play_online(setup:Dictionary) -> bool:
	opening.finish()
	return menu.net.play(setup)

func online_over(why:String):
	menu.net.over(why)

func in_bout() -> bool:
	return not menu.visible and not opening.showing and active and not finished()

func _on_joy_changed(device:int,connected:bool):
	overlay.pad_note=150
	overlay.pad_text=("CONNECTED     /     " if connected else "DISCONNECTED     /     ")+Input.get_joy_name(device).to_upper()
	if not connected and in_bout():
		menu.open(true)
		menu.notice="CONTROLLER DISCONNECTED     /     RECONNECT OR USE ANY INPUT TO RESUME"

# Clean, an old console or an old tape. Off costs nothing.
func set_look():
	retro.visible=circuit.look>0
	retro.material.set_shader_parameter("mode",circuit.look)

func set_reduced(value:bool):
	reduced=value
	get_viewport().scaling_3d_scale=0.74 if reduced else 1.0
	for lamp in lamps: lamp.visible=not reduced
	grade.visible=not reduced
	for soft in venue.haze: soft.visible=not reduced
	var worn:=[]
	for f in [a,b]:
		if f!=null: worn.append(f.get_child(0).kit_meshes)
	preload("flesh.gd").set_fine(not reduced,worn)
	menu.queue_redraw()

# Where the fight is held. Bare knuckle bouts are always in the alley.
func set_venue(id:int):
	id=clampi(id,0,Venue.NAMES.size()-1)
	if venue.id==id: return
	venue.build(id,wear_map)
	var look:Array=Venue.LOOKS[id]
	canvas_mat.set_shader_parameter("base",Color(look[0][0]))
	canvas_mat.set_shader_parameter("mark",Color(look[0][1]))
	canvas_mat.set_shader_parameter("second",Color(look[1][3]))
	canvas_mat.set_shader_parameter("lamp",Color(look[4]))
	canvas_mat.set_shader_parameter("back",Color(look[5]))
	for i in walls.size():
		for j in 4: paint(walls[i].parts[j],look[1][j])
		paint(walls[i].parts.pad,look[3] if i%2 else look[2])
	for soft in venue.haze: soft.visible=not reduced
	light_up()

# A round bar one metre long: the ropes along x, the corner posts upright.
static func rounded(along:bool) -> ArrayMesh:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 10:
		var q:=[]
		for k in [i,i+1]:
			var a:float=TAU*k/10.0
			q.append(Vector3(0,cos(a),sin(a)) if along else Vector3(sin(a),0,cos(a)))
		var way:=Vector3.RIGHT*0.5 if along else Vector3.UP*0.5
		for v in [[q[0],-1],[q[1],1],[q[0],1],[q[0],-1],[q[1],-1],[q[1],1]]:
			st.set_normal(v[0])
			st.add_vertex(v[0]*0.5+way*v[1])
	return st.commit()

func paint(node:MeshInstance3D,color):
	var mat:=StandardMaterial3D.new()
	mat.albedo_color=Color(color)
	mat.roughness=0.42
	node.material_override=mat

# The room's lamps, leaning a little toward the opponent's colours.
func light_up():
	var look:Array=Venue.LOOKS[2 if bare else maxi(0,venue.id)]
	keys[0].light_color=Color(look[4])
	keys[1].light_color=Color(look[5]).lerp(accent,0.2)
	keys[2].light_color=Color(look[6])
	cam.environment.ambient_light_color=Color(look[7]).lerp(accent,0.2)
	cam.environment.background_color=Color(look[8])
var accent:=Color("cf2422")

func corner_name(i:int) -> String:
	return names[i]

# Roster index of the fighter in each corner.
var who:=[0,1]

# Story and rival bouts: the player's pick against a circuit fighter.
func dress(id:int):
	circuit.rival=id
	var hero:int=circuit.hero
	who=[hero,id+1]
	Roster.dress(a.get_child(0),hero)
	b.get_child(0).dress(id,hero==id+1)
	names=[Roster.card(hero).name,Circuit.NAMES[id]]
	Roster.apply(a,hero)
	Roster.neutral(b)
	b.style_id=id+1
	b.guard_style=Roster.GUARD[id+1]
	b.reflex=Roster.REFLEX[id+1]
	b.pose_id=Roster.POSE[id+1]
	Roster.size_up(b,id+1)
	if circuit.chapter>=0: circuit.handicap(a,b)
	accent=Color(Circuit.INK[id])
	light_up()

func fade(seconds:=0.53):
	if dissolve: dissolve.kill()
	previous_screen.texture=null
	# One capture on navigation only. In performance mode fade through black.
	if not reduced and last_page!="" and DisplayServer.get_name()!="headless":
		var still:=get_viewport().get_texture().get_image()
		if still and not still.is_empty(): previous_screen.texture=ImageTexture.create_from_image(still)
	curtain.modulate.a=1
	dissolve=create_tween()
	dissolve.tween_property(curtain,"modulate:a",0.0,seconds).set_trans(Tween.TRANS_SINE)

func main_menu():
	online_side=-1
	menu.net.leave()
	circuit.chapter=-1
	dress(circuit.selected)
	set_venue(circuit.arena)
	bare = menu.bare
	mode = 0
	reset()
	a.position.x = 0.0
	b.position.x = 1.6
	b.visible=false
	for f in [a,b]:
		f.get_child(0).plant(f)
		f.cover=0.63
		f.guard_pose=0.88
	menu.open(false)
	present()

# Exhibition bouts use the roster picks for both corners.
func dress_roster(vs_cpu:=false):
	var picks:Array=circuit.picks
	var alt:bool=picks[0]==picks[1]
	who=picks.duplicate()
	Roster.dress(a.get_child(0),picks[0])
	Roster.dress(b.get_child(0),picks[1],alt)
	circuit.rival=Roster.rival(picks[1])
	names=[Roster.card(picks[0]).name,Roster.card(picks[1]).name]
	Roster.apply(a,picks[0])
	Roster.apply(b,picks[1])
	if vs_cpu:
		b.engine*=circuit.CPU_ENGINE
		b.power_rating*=circuit.CPU_POWER
	var ink:=Color(Roster.card(picks[1]).ink)
	accent=ink
	light_up()

func start_match(which:int,knuckles:bool,chapter:=-1):
	online_side=-1
	circuit.chapter=chapter
	if chapter<0 and which in [0,1,2]: dress_roster(which==0)
	else: dress(chapter if chapter>=0 else 0)
	mode=which
	bare=knuckles and mode in [0,2]
	set_venue(chapter if chapter>=0 else (circuit.arena if mode in [0,2] else 0))
	faces.want(who)
	reset()
	present()
	if mode in [0,2]:
		if scenes.forced or DisplayServer.get_name()!="headless": open_show()
		open_card()

# Entrances, the round card and touching gloves, then the bell.
func open_show(whole:=true):
	scenes.prepare()
	show_ticks=scenes.TOTAL if whole else scenes.TOUCH
	keen=[false,false]
	eager=false

# One tick of it. Presses say who wants to move on: offline that is enough,
# online both have to.
func show_step(presses:Array):
	if show_ticks<=0: return
	var t:int=scenes.TOTAL-show_ticks
	for i in 2: keen[i]=keen[i] or (presses[i] and scenes.since(t)>20)
	scenes.play(t)
	show_ticks-=1
	if keen[0] and keen[1]:
		keen=[false,false]
		show_ticks=mini(show_ticks,scenes.TOTAL-scenes.next_part(t))
	if show_ticks<=0: begin_bout()

func begin_bout():
	show_ticks=0
	scenes.clear()
	overlay.show()
	for f in [a,b]:
		f.position=Vector3(-0.69 if f==a else 0.69,0,0)
		f.basis=Basis(Vector3.UP,0.0 if f==a else PI)
		f.reset_state()
		f.get_child(0).plant(f)
	for motion in motions: motion.reset()
	reset_sticks()
	axis=Vector3.RIGHT
	cam.reset()
	replay.clear()
	pace_credit=10.0
	rate=1.0
	active=true
	fx.bell(1)
	present()

func open_card():
	var chapter:int=circuit.chapter
	if mode in [0,2]:
		var title:String=E.RULES[menu.rules] if bare else "BOXING     /     3 ROUNDS"
		if chapter>=0: title="LAST BELL     /     CHAPTER %02d"%(chapter+1)
		elif mode==2: title+="     /     PLAYER VS PLAYER"
		var rival:=Color(Roster.card(who[1]).ink) if chapter<0 and circuit.picks[1]>0 else Color("cf2422")
		card.open(corner_name(0),corner_name(1),title,Color("2a62d8"),rival)

func pad_slot(device:int) -> int:
	var devices:=Input.get_connected_joypads()
	if mode==2 and devices.size()==1 and devices.has(device): return 1
	return devices.find(device)

func pad_id(i:int) -> int:
	if mode==2 and pads.size()==1: return pads[0] if i==1 else -1
	return pads[i] if pads.size()>i else -1

func reset():
	practice_result=""
	show_ticks=0
	scenes.clear()
	inputs.clear()
	practice_time=0
	circuit.reset()
	pace_credit=10.0
	rate=1.0
	count_ticks=0
	rest_ticks=0
	round_no=1
	round_scores.clear()
	cards=[0,0]
	points=[0,0]
	grit=bare and menu.rules==2
	menu.page=""
	menu.hide()
	overlay.show()
	overlay.view_note=0
	get_tree().paused = false
	for f in [a,b]:
		f.position = Vector3(-0.69 if f==a else 0.69,0,0)
		f.basis=Basis(Vector3.UP,0.0 if f==a else PI)
		f.reset_state()
		f.feel=circuit.feel
		f.jab_delay=5 if circuit.speed<=80 else (2 if circuit.speed<100 else 0)
		f.bare=bare
		f.grit=grit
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
	if opening.showing:
		opening.handle(e)
		if e.is_pressed(): get_viewport().set_input_as_handled()
		return
	if card.shown and (e is InputEventKey or e is InputEventJoypadButton or e is InputEventScreenTouch or e is InputEventMouseButton) and e.is_pressed():
		card.skip()
		get_viewport().set_input_as_handled()
		return
	if show_ticks>0:
		if (e is InputEventKey or e is InputEventJoypadButton or e is InputEventScreenTouch or e is InputEventMouseButton) and e.is_pressed() and not e.is_echo():
			eager=true
			punches[0]=0
			get_viewport().set_input_as_handled()
		return
	if scenes.visible and rest_ticks==0:
		if (e is InputEventKey or e is InputEventJoypadButton or e is InputEventScreenTouch or e is InputEventMouseButton) and e.is_pressed() and not e.is_echo():
			scenes.skip()
			get_viewport().set_input_as_handled()
		return
	# Clicking a stick does nothing: it is too easy to do by accident.
	if e is InputEventJoypadButton and e.button_index in [JOY_BUTTON_LEFT_STICK,JOY_BUTTON_RIGHT_STICK]: return
	if e is InputEventKey and e.pressed and not e.echo and e.keycode==KEY_P:
		perf.cycle()
		overlay.detail_note=85
		overlay.queue_redraw()
		menu.queue_redraw()
		return
	if e is InputEventKey and e.pressed and not e.echo and e.keycode==KEY_F3:
		perf.toggle_stats()
		return
	if menu.visible:
		menu.handle(e)
		return
	if rest_ticks>0 and rest_ticks<REST-60 and e.is_pressed() and ((e is InputEventKey and e.keycode==KEY_ENTER) or (e is InputEventJoypadButton and e.button_index==JOY_BUTTON_A)):
		rest_ticks=scenes.GIRL+1 if rest_ticks>scenes.GIRL else 1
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
			sticks[slot].observe(point,E.FIRST and guarded and not straight_lane(point) and point.length()>=Stick.NEUTRAL)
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
	if finished() and ending>110 and (k in [KEY_ENTER,KEY_SPACE] or btn==JOY_BUTTON_A):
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
	var guard:=E.FIRST and bool(flags & Fighter.BLOCK)
	# Only City Gloves reserves the stick for manual cover.
	var straight:=straight_lane(stick) or (stick.length()<Stick.NEUTRAL and straight_lane(sticks[i].peak))
	sticks[i].face=-1 if i==1 or online_side==1 else 1
	var attack:int=sticks[i].sample(stick,guard and not straight)
	if attack>=0: punches[i]=attack
	if sticks[i].loading()>=2: flags|=(sticks[i].loading()-1)*Fighter.LOAD
	if guard and circuit.high_up and stick.y< -0.56 and absf(stick.x)<0.52:
		flags&=~Fighter.LEAN
		flags|=Fighter.HIGH_COVER
	elif guard:
		if stick.y>0.54: flags|=Fighter.LOW_COVER
		if absf(stick.x)>0.52:
			flags |= Fighter.LEFT_COVER if stick.x<0 else Fighter.RIGHT_COVER
	return flags

func read_controls(i):
	var v := Vector2.ZERO
	var flags := 0
	if i==0:
		v=Vector2(int(Input.is_key_pressed(KEY_D))-int(Input.is_key_pressed(KEY_A)),int(Input.is_key_pressed(KEY_S))-int(Input.is_key_pressed(KEY_W)))
		flags=int(Input.is_key_pressed(KEY_SHIFT))+2*int(Input.is_key_pressed(KEY_SPACE))+4*int(Input.is_key_pressed(KEY_CTRL))
		if Input.is_key_pressed(KEY_Q): flags |= Fighter.LEFT_COVER if E.FIRST and flags & Fighter.BLOCK else Fighter.ROLL_LEFT
		if Input.is_key_pressed(KEY_E): flags |= Fighter.RIGHT_COVER if E.FIRST and flags & Fighter.BLOCK else Fighter.ROLL_RIGHT
		if flags&Fighter.BLOCK and Input.is_key_pressed(KEY_X): flags |= Fighter.CHIN_COVER
		if flags&Fighter.BLOCK and Input.is_key_pressed(KEY_Z): flags |= Fighter.HIGH_COVER
		if Input.is_key_pressed(KEY_H): flags|=Fighter.PUSH
		if Input.is_key_pressed(KEY_V): flags|=Fighter.GUARDED_LEAN
		for n in 3:
			if Input.is_key_pressed(KEY_1+n): flags=(flags&~Fighter.TAUNTS)|(n+1)*Fighter.TAUNT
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
			if flags&Fighter.GUARDED_LEAN and v.length()<0.3: flags|=Fighter.LEAN
		# The cross picks a taunt. In the drill it picks the punch instead.
		if mode!=DRILL:
			for n in 3:
				if Input.is_joy_button_pressed(p,[JOY_BUTTON_DPAD_DOWN,JOY_BUTTON_DPAD_LEFT,JOY_BUTTON_DPAD_RIGHT][n]): flags=(flags&~Fighter.TAUNTS)|(n+1)*Fighter.TAUNT
	if dragging and i==0: stick=mouse_stick
	if flags&Fighter.BLOCK and not E.FIRST:
		flags&=~Fighter.READ_MASK
		if flags&Fighter.LEAN: flags|=Fighter.GUARDED_LEAN
	flags=stick_input(i,stick,flags)
	if p>=0 and punches[i]>=0 and Input.is_joy_button_pressed(p,JOY_BUTTON_LEFT_SHOULDER):
		# Leaning away or sideways keeps the shot upstairs.
		flags|=Fighter.PLANTED_PUNCH
		if v.length()<=0.36 or v.x*(1 if i==0 else -1)>=0.25: flags|=Fighter.LEAN
		else: flags&=~Fighter.LEAN
	if punches[i]>=0:
		held_mods[i] |= flags & (Fighter.LEAN | Fighter.POWER)
		flags |= held_mods[i]
	# A launcher from before 0.11 only knows the older moves.
	if online_side>=0 and launcher and not launcher.has("party"): flags&=~(Fighter.LOADS|Fighter.TAUNTS)
	var dir := axis*v.x+axis.cross(Vector3.UP)*v.y
	return [dir.limit_length(),punches[i],flags]

func lesson() -> int:
	return floori(frame/float(LESSON_TIME)) % 8

# What the computer makes of the mind games, on top of its plan: it can fall
# for them, and it plays some of its own.
var cpu_cover:=0
func cpu():
	var plan:Array=cpu_plan()
	if mode!=0: return plan
	var dist:float=b.position.distance_to(a.position)
	var dice:=fposmod(frame*0.61803+b.sequence*0.37,1.0)
	var sharp:float=clampf((b.reflex-2)*0.09,0,0.35)
	cpu_cover=maxi(0,cpu_cover-1)
	var free:bool=b.tick<0 and b.stun==0 and b.rocked==0 and b.roll_tick==0 and b.opening==0
	if not free: return plan
	if a.taunt==26 and dist<1.35 and b.gas>20 and dice<0.62-sharp:
		# Took it personally.
		return [b.position.direction_to(a.position)*0.8,3 if dice<0.3 else 1,Fighter.POWER]
	if dist<1.4 and ((a.cock_age==7 and dice<0.55) or (a.fake==9 and dice<0.60-sharp)): cpu_cover=20
	if cpu_cover>0: return [plan[0]*0.4,-1,Fighter.BLOCK]
	if plan[1]>=0 or plan[2]&(Fighter.BLOCK|Fighter.ROLL_LEFT|Fighter.ROLL_RIGHT): return plan
	# Shows a hook or an uppercut. Sometimes it comes, sometimes it does not.
	var beat:int=frame%(430-20*b.reflex)
	if beat<17 and frame>300 and dist<1.3 and b.gas>40 and a.rocked==0:
		var turn:int=frame/(430-20*b.reflex)
		var shot:int=2+(turn*7+b.style_id)%4
		if beat==16: return [plan[0]*0.5,shot if turn%3==1 else -1,0]
		return [plan[0]*0.5,-1,(shot-1)*Fighter.LOAD]
	if frame%1300==900 and dist>1.12 and b.hp>a.hp: return [Vector3.ZERO,-1,(1+b.pose_id%3)*Fighter.TAUNT]
	return plan

func cpu_plan():
	var dir:Vector3=b.position.direction_to(a.position)
	var dist:float=b.position.distance_to(a.position)
	if mode==1:
		# A sparring partner: comes back to you and covers up now and then.
		var cover:=Fighter.BLOCK if frame%540>360 else 0
		return [dir*0.6 if dist>1.12 else Vector3.ZERO,-1,cover]
	if mode==DRILL:
		var beat := frame%LESSON_TIME
		if beat==CUE:
			return [Vector3.ZERO,[0,1,1,2,2,3,4,5][lesson()],[0,1,4,4,4,4,0,4][lesson()]]
		if beat<CUE-8 and dist>0.92: return [dir*0.67,-1,0]
		return [Vector3.ZERO,-1,0]
	if b.opening>0 and not circuit.lets_go(frame/60): return [Vector3.ZERO,1,4]
	if b.rocked>0:
		var pivot:=dir.cross(Vector3.UP)*(-0.65 if b.position.dot(dir.cross(Vector3.UP))>0 else 0.65)
		if b.rocked%75<23 and b.gas>=9: return [pivot,-1,Fighter.ROLL_RIGHT]
		return [pivot-dir*0.58,-1,Fighter.BLOCK]
	if circuit.chapter<0 and circuit.rival==0 and circuit.catching_breath(b):
		return [dir.cross(Vector3.UP)*0.36-dir*0.40,-1,Fighter.BLOCK if frame%84<38 else 0]
	if a.rocked>0 and b.gas>14 and not circuit.winded:
		if dist>0.99: return [dir,-1,0]
		if b.tick<0 and b.stun==0:
			if b.gas>35 and a.guard: return [Vector3.ZERO,2,Fighter.LEAN]
			return [Vector3.ZERO,3 if b.gas>28 else 1,Fighter.POWER if b.gas>28 else 0]
		return [dir*0.52,-1,0]
	if bare:
		var tactic=bare_tactics(dir,dist)
		if tactic!=null: return tactic
	if b.style_id in [7,Roster.DARIUS] and a.tick>=2 and not a.spent and b.tick<0 and dist<1.14 and frame%60<(46 if b.style_id==7 else 53):
		if not E.FIRST: return [Vector3.ZERO,-1,Fighter.BLOCK]
		var face:int=a.read_direction()
		var cover:int={-1:Fighter.LEFT_COVER,1:Fighter.RIGHT_COVER,2:Fighter.CHIN_COVER}.get(face,0)
		return [Vector3.ZERO,-1,Fighter.BLOCK|(Fighter.LEAN if a.body else cover)]
	if b.style_id==8 and dist<1.07 and b.gas>25 and frame%183 in [16,33,51,74]:
		return [dir*0.35,{16:1,33:0,51:3,74:4}[frame%183],0]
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

# Bodies are frozen on a hit pause, but whoever took a heavy one shakes in
# place. Picture only. Online matches call this from the launcher.
func hold_step():
	if freeze<=0 or reduced and freeze<3: return
	for f in [a,b]:
		if f.reaction_age>0 or not f.heavy() or f.notice<26: continue
		var side:=1.0 if freeze%2 else -1.0
		f.get_child(0).position=Vector3(0.35,0.12*side,side)*0.009*minf(freeze,7)
	cam.shake(freeze)

func finished() -> bool:
	if bare: return a.finish!="" or b.finish!=""
	if mode==1: return false
	return minf(a.hp,b.hp)<=0 or frame>=(E.ROUND*E.ROUNDS if mode in [0,2] else E.ROUND)

const REST:=500
func at_bell():
	if bare or mode not in [0,2] or frame!=E.ROUND*round_no or minf(a.hp,b.hp)<=0: return
	if round_scores.size()>=round_no: return
	var win:=signi(points[0]-points[1])
	var score:=[10-int(win<0),10-int(win>0)]
	for i in 2:
		var f=[a,b][i]
		score[i]=maxi(7,score[i]-f.drops)
		cards[i]+=score[i]
	round_scores.append(score)
	if round_no<E.ROUNDS:
		rest_ticks=REST
		fx.bell(2)
		reset_sticks()

func next_round():
	round_no+=1
	points=[0,0]
	for f in [a,b]:
		# A minute on the stool brings back nearly all that can come back.
		var most:float=minf(100,f.vital+5)
		var health:float=lerpf(f.hp,most,0.85)
		var fuel:float=minf(100,f.gas+60)
		var marks:Array=f.bruises
		var cut:bool=f.bleeding
		var tally:int=f.falls
		var sore:Array=f.sore.map(func(v): return v*0.6)
		f.reset_state()
		f.hp=health
		f.vital=most
		f.gas=fuel
		f.bruises=marks
		f.bleeding=cut
		f.falls=tally
		f.sore=sore
		f.position=Vector3(-0.79 if f==a else 0.79,0,0)
		f.basis=Basis(Vector3.UP,0.0 if f==a else PI)
		f.get_child(0).plant(f)
	reset_sticks()
	axis=Vector3.RIGHT
	cam.reset()
	replay.clear()
	rate=1.0
	impact_tail=0
	slow_tail=0
	scenes.clear()
	overlay.show()
	fx.bell(1)
	fade(0.46)

# One tick between rounds. The fighters go to their corners for the round
# card as part of the match, so that both sides of an online one agree.
func rest_step():
	rest_ticks-=1
	if rest_ticks==0: return next_round()
	if rest_ticks==scenes.GIRL-1: scenes.corners()
	for f in [a,b]: f.settle()

func start_count():
	count_ticks=Fighter.FALL_TICKS+Fighter.BEAT*10
	for f in [a,b]:
		f.down_age=0
		if f.buckled: f.go_down()
		f.clear_requests()
		f.break_chain()
		f.tick=-1
		f.lean=Vector3.ZERO
		f.guard=false
		f.opening=0
		f.cover=0
		f.guard_pose=0
		f.pump_ticks=0
		f.cover_age=0
		f.release_ticks=12
		f.low_pose=0
		f.rib_side=0
		f.shield_side=0
		f.read_pose=0
		f.on_toes=0
		f.rocked=0
		f.shock=0
		f.follow_damage=0
		f.interrupt_motion()
		f.velocity=Vector3.ZERO
	reset_sticks()

# Both sticks steer the balance, so either thumb can save the fight.
func steer_input(i:int) -> Vector2:
	var v:=Vector2.ZERO
	var keyset:=[KEY_A,KEY_D,KEY_W,KEY_S] if i==0 else [KEY_LEFT,KEY_RIGHT,KEY_UP,KEY_DOWN]
	v=Vector2(int(Input.is_key_pressed(keyset[1]))-int(Input.is_key_pressed(keyset[0])),int(Input.is_key_pressed(keyset[3]))-int(Input.is_key_pressed(keyset[2])))
	var p:=pad_id(i)
	if p>=0:
		for pair in [[JOY_AXIS_LEFT_X,JOY_AXIS_LEFT_Y],[JOY_AXIS_RIGHT_X,JOY_AXIS_RIGHT_Y]]:
			var push:=Vector2(Input.get_joy_axis(p,pair[0]),Input.get_joy_axis(p,pair[1]))
			if push.length()>0.15: v+=push
	if dragging and i==0: v+=mouse_stick
	return v.limit_length()

# Commands are a Vector2 per corner, or null where nobody is steering.
# A launcher older than 0.5.7 sends none; then everybody gets up.
func count_step(steers=null):
	var waiting:=false
	var climbing:=false
	for i in 2:
		var f=[a,b][i]
		f.down_age+=1
		f.reaction_age+=1
		f.impulse*=0.83
		f.position+=f.impulse/60
		if not f.buckled:
			if f.down_age<58:
				f.position-=f.basis.x*0.017
				f.stride=0.68
				f.phase+=0.12
			else: f.settle()
			continue
		var model=f.get_child(0)
		if model.fall and not fx.silenced:
			model.fall.creep(fall_rate(model.fall))
			if model.fall.thud>0: fx.canvas_hit(model.fall.thud)
		if f.got_up:
			f.got_up+=1
			f.knee=1.0-smoothstep(20,Fighter.UP_TICKS-4,f.got_up)
			if f.got_up<Fighter.UP_TICKS: climbing=true
			continue
		waiting=true
		if f.down_age<Fighter.FALL_TICKS: continue
		f.knee=1.0
		var before:int=f.count()
		var steer=steers[i] if steers!=null else null
		f.balance(steer if steer!=null else Vector2.ZERO,steer==null,steers==null or mode in [1,DRILL])
		if f.got_up:
			model.square(f)
			fx.play_clip("pick",-9,1.15)
		elif (f.down_age-Fighter.FALL_TICKS)%Fighter.BEAT==0 and before>0:
			fx.play_clip("tick",-3,0.42)
			fx.play_clip("guard",-13,0.62)
	count_ticks=maxi(1,count_ticks-1)
	contain()
	if waiting and count_ticks<=1:
		count_out()
	elif not waiting and not climbing:
		count_ticks=0
		replay.clear()
		for f in [a,b]:
			f.buckled=false
			f.down_age=0
			f.got_up=0
			f.knee=0
			f.stun=0
			f.stride=0
			f.notice=0
			if mode in [1,DRILL]:
				f.falls=0
				f.drops=0
				if f.hp<60: f.hp=100
				f.vital=100
		reset_sticks()
	present()

# Slow all the way down, then real time once the body has settled.
func fall_rate(fall) -> float:
	return lerpf(0.36,1.0,smoothstep(4,26,fall.floor_ticks))

# Ten. Whoever is still down has lost.
func count_out():
	if mode in [1,DRILL]:
		# Practice. Nobody loses, they just get up.
		for f in [a,b]:
			if f.buckled and not f.got_up:
				f.got_up=1
				f.get_child(0).square(f)
		return
	count_ticks=0
	for f in [a,b]:
		if not f.buckled or f.got_up: continue
		f.out_cold=true
		if bare: (b if f==a else a).finish="TEN COUNT"
		else: f.hp=0
	fx.cheer(1.0)
	if finished(): circuit.finalize(self)

# The first moments after somebody is stunned. Both players can see it land
# and get the next move ready: everything pressed meanwhile is kept.
const STUN_BEAT:=16
func stun_beat() -> bool:
	return (a.rocked>a.rock_total-STUN_BEAT or b.rocked>b.rock_total-STUN_BEAT) and not (a.buckled or b.buckled) and not finished()

# Whoever is worse off, and how long ago it happened.
func hurting():
	return a if a.rocked>=b.rocked else b

func pace_step() -> bool:
	# Bend real time smoothly, never shorten the fixed simulation tick.
	var aim:=1.0
	if stun_beat():
		aim=0.22
		rate=minf(rate,0.3)
	elif a.opening>0 or b.opening>0 or slow_tail>0: aim=0.43 if not E.FIRST else 0.58
	elif impact_tail>0: aim=lerpf(1.0,0.49,smoothstep(0,12,impact_tail))
	elif loading_shot(a) or loading_shot(b): aim=0.81
	rate=lerpf(rate,aim,0.19 if aim<rate else 0.095)
	impact_tail=maxi(0,impact_tail-1)
	pace_credit+=rate*circuit.speed
	if pace_credit<100.0: return false
	pace_credit-=100.0
	return true

# Stretch the plant on committed single shots. Never meter a jab,
# a linked follow-up or a timed counter behind this preparation.
func loading_shot(f) -> bool:
	return f.tick>=1 and f.tick<8 and not (f.linked or f.timed_counter or f.quick_jab()) and f.power

const ENDING:=215      # ticks from the last punch to the replay
func _physics_process(_dt):
	pads=Input.get_connected_joypads()
	if opening.showing:
		last_page="titles"
		opening.advance()
		return
	if scenes.stage==scenes.OUTRO and not menu.visible:
		last_page="scene"
		scenes.advance()
		return
	var screen:String=("help" if menu.help else "menu"+menu.page) if menu.visible else ("card" if card.holding() else "fight")
	if screen!=last_page:
		if last_page!="card" or screen!="fight": fade(0.88 if last_page=="" else 0.58)
		last_page=screen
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
	if show_ticks:
		show_step([eager,true])
		eager=false
		return
	if count_ticks:
		count_step([steer_input(0),steer_input(1) if mode==2 else null])
		return
	if rest_ticks:
		rest_step()
		present()
		return
	if freeze>0:
		# A hit pause freezes bodies only. Keep reading releases, modifiers
		# and the next punch even when the physics step is skipped.
		if not finished():
			read_controls(0)
			if mode==2: read_controls(1)
		freeze-=1
		hold_step()
		return
	if finished():
		if ending>=ENDING:
			fx.advance()
			var was:bool=replay.playing
			if replay.tick() or was: overlay.queue_redraw()
			elif mode in [0,2] and not replay.wanted():
				if scenes.wanted(): scenes.celebrate()
				else: menu.scorecard()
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
				f.down=smoothstep(0,110,ending)
				model.fall.creep(fall_rate(model.fall))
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
	# Read and buffer inputs even on the frames between fight ticks.
	if active and not pace_step(): return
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
	var outside:bool=cmd[1]>=0 and a.position.distance_to(b.position)>([a,b][i].reach(cmd[1]))+0.26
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
	practice_time=maxi(0,practice_time-1)
	slow_tail=maxi(0,slow_tail-1)
	if a.tied==1: separate(a,b)
	inside_move(a,b,x[2])
	inside_move(b,a,y[2])
	a.step(b,x[0],x[1],x[2])
	b.step(a,y[0],y[1],y[2])
	a.track(b)
	b.track(a)
	if a.tick==0:
		circuit.thrown[0]+=1
		if mode in [1,DRILL]: inputs.note(a)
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
	var hurt=hurting()
	var beat:int=(hurt.rock_total-hurt.rocked)%38
	if hurt.rocked>15 and beat in [0,9]: fx.play_clip("pulse",-10 if beat==0 else -17,1.0)
	if hit: resolve(a,b,1)
	if reply: resolve(b,a,0)
	if bare:
		# Score both punches in a trade before breaking either chain.
		for f in [a,b]:
			if f.tick==f.wind()+3 and not f.spent: f.break_chain()
		if hit and not b.defended() and b.finish=="": b.break_chain()
		if reply and not a.defended() and a.finish=="": a.break_chain()
	var missed:bool=a.escaped(b)
	if b.escaped(a) or missed:
		fx.play_clip("air",-7,0.41)
		fx.play_clip("body",-18,0.64)
	for f in [a,b]:
		if f.tick==0 and f.timed_counter: slow_tail=9
	for i in 2:
		var f=[a,b][i]
		var foe=[b,a][i]
		if not f.grazes(foe): continue
		foe.graze(f)
		fx.graze(f,foe)
		if i==0 and mode in [1,DRILL]: inputs.outcome(foe)
	if mode==1 and b.reaction_age>150:
		b.vital=minf(100,b.vital+0.3)
		b.hp=minf(b.vital,b.hp+0.4)
	if not finished() and (a.buckled or b.buckled):
		start_count()
	at_bell()
	if finished(): circuit.finalize(self)

func resolve(attacker,victim,slot):
	var exposed:bool = victim.wide_open()
	victim.take_hit(attacker)
	if mode==DRILL and victim==a:
		practice_time=40
		if a.event=="PARRY": practice_result="CLEAN CATCH    /    FIRE BACK"
		elif a.event=="PUMP": practice_result="CLEAN BLOCK    /    PUNCH BACK"
		elif a.defended():
			practice_result="BLOCKED    /    AIM LATER TO PARRY" if E.FIRST and lesson()>=4 else ("BLOCKED" if E.FIRST else "BLOCKED    /    RELEASE AND TAP AGAIN")
		elif a.event=="THROUGH GUARD": practice_result="ARM TIRED    /    RESET THE GUARD"
		elif a.release_ticks==0 and not E.FIRST: practice_result="LATE    /    TAP AS THE PUNCH STARTS"
		elif a.release_ticks==0 and (not a.guard_set or absf(a.cover)<0.8): practice_result="LATE    /    START THE CATCH EARLIER"
		elif a.release_ticks==0 and a.low!=b.body: practice_result="CHECK YOUR GUARD HEIGHT"
		elif a.release_ticks==0: practice_result="GUARD THE OTHER SIDE"
		else: practice_result="OPEN    /    TRY AGAIN"
	circuit.impact(1-slot,attacker,victim)
	if attacker==a and mode in [1,DRILL]: inputs.outcome(victim)
	if who[1 if victim==b else 0]==Roster.ROBOT and not victim.defended(): fx.play_clip("clank",-13+4*minf(1,victim.impact),1.1-0.25*minf(1,victim.impact))
	if bare: attacker.score(victim,exposed)
	elif not victim.defended():
		points[1-slot]+=victim.last_damage+2*int(victim.event=="COUNTER")+12*int(victim.buckled)
	fx.strike(attacker,victim,pads,slot)
	if victim.event=="PUMP": fx.play_clip("tap",-11,0.72)
	# A sore spot sounds deeper. You learn to listen for it.
	if victim.tender>=34 and not victim.defended(): fx.play_clip("body",-7,0.52)
	if victim.event=="PARRY":
		fx.play_clip("air",-7,0.41)
		fx.play_clip("body",-16,0.59)
	# Light shots stay crisp so combinations flow. Heavy ones stop the fight
	# for a moment, and the big moments a little longer.
	var hold := 0 if victim.defended() else (1 if victim.impact<0.5 else (2 if victim.impact<0.68 else (4 if victim.impact<0.95 else 6)))
	if victim.rocked>0 and victim.rocked==victim.rock_total:
		hold=9
		fx.play_clip("air",-9,0.30)
		fx.cheer(0.5)
	# Keep slow motion for the big moments so combinations stay crisp.
	if victim.heavy() or (attacker.timed_counter and not victim.defended()):
		impact_tail=maxi(impact_tail,(16 if victim.impact<0.95 else 22)+(12 if attacker.timed_counter else 0))
	freeze=maxi(freeze,hold)
	if victim.hp<=0 or attacker.finish!="":
		freeze=26
		shock=1.0
		close.knock(victim,attacker)
		loose.pop(victim,attacker.position.direction_to(victim.position))
		fx.burst_out(attacker,victim)
		fx.play_clip("ko" if fx.has_clip("ko") else "heavy",-3 if fx.has_clip("ko") else -5,0.9 if fx.has_clip("ko") else 0.67)
		fx.cheer(1.0)
		fx.flash=1.0
		replay.mark_finish()
		if fx.enabled: fx.kick=1.72
	elif victim.buckled:
		freeze=20
		shock=0.8
		close.knock(victim,attacker)
		loose.pop(victim,attacker.position.direction_to(victim.position))
		fx.burst_out(attacker,victim)
		fx.play_clip("ko" if fx.has_clip("ko") else "heavy",-5,1.0)
		fx.cheer(0.8)
		fx.flash=0.8
		replay.mark_finish()
		if fx.enabled: fx.kick=1.4

func contain():
	for i in 5:
		var push:Vector3=a.position.direction_to(b.position)*maxf(0,0.71-a.position.distance_to(b.position))*0.5
		a.position=(a.position-push).clamp(Vector3.ONE*-2.87,Vector3.ONE*2.87)
		b.position=(b.position+push).clamp(Vector3.ONE*-2.87,Vector3.ONE*2.87)

# Reuse the existing three lights and vignette. The HUD stays ungraded.
func set_intensity(value:float):
	intensity=value
	cam.environment.ambient_light_energy=(0.175 if bare else 0.235)-0.11*value
	keys[0].light_energy=(1.40 if bare else 1.54)-0.27*value
	keys[1].light_energy=(3.95 if bare else 3.12)+1.13*value
	keys[2].light_energy=(1.18 if bare else 0.72)+0.82*value
	keys[2].light_color=(Color("ff5231") if bare else Color(Venue.LOOKS[maxi(0,venue.id)][6])).lerp(Color("ff4b29"),value)
	grade.material.set_shader_parameter("urgency",value)

func present():
	for f in [a,b]: f.get_child(0).position=Vector3.ZERO
	for f in [a,b]:
		# Back on their feet, or an online correction undid the knockdown.
		if f.get_child(0).fall and not f.buckled and not finished(): f.get_child(0).plant(f)
	var hurt=hurting()
	if hurt.rocked>0 or intensity>0:
		var pulse:=0.9+0.1*cos((hurt.rock_total-hurt.rocked)*TAU/38)
		var target:float=pulse*smoothstep(0,25,hurt.rocked) if ending==0 else 0.0
		set_intensity(move_toward(intensity,target,0.14 if target>intensity else 0.041))
	if ending==0: axis=axis.lerp(a.position.direction_to(b.position),0.18).normalized()
	if menu.visible and not paused and menu.page not in ["result","record"]: cam.fov=cam.lens
	if menu.visible and not paused and menu.locker.visible: menu.locker.film(cam,a)
	elif menu.visible and not paused and menu.page=="roster":
		var solo:bool=menu.roster_mode==menu.STORY
		cam.position=Vector3(-0.62 if solo else 0.0,1.32,3.3+0.03*sin(a.breath*0.3))
		cam.look_at(Vector3(-0.62 if solo else 0.0,0.93,0))
	elif menu.visible and not paused and menu.page in ["arena","wait"]:
		# A slow walk around the outside of the room.
		var t:float=a.breath*0.055
		cam.position=Vector3(2.75*cos(0.9+0.32*sin(t)),2.15,2.75*sin(0.9+0.32*sin(t))+0.4)
		cam.fov=56
		cam.look_at(Vector3(-0.5,1.42,-0.9))
	elif menu.visible and not paused and menu.page=="story":
		cam.position=Vector3(-0.51,1.43,1.38)
		cam.look_at(Vector3(0.015,1.37,0.0))
	elif menu.visible and not paused:
		# The player's fighter, alone, with the room behind them.
		var sway:float=0.1*sin(a.breath*0.17)
		cam.position=Vector3(2.5*cos(0.62+sway),1.42,2.5*sin(0.62+sway))
		cam.look_at(Vector3(-0.33,1.22,0.5))
	else:
		cam.follow(a,b,axis,fx)
	var rest:float=0.0 if not menu.visible or paused else (0.86 if menu.page=="" or menu.locker.visible else 0.62)
	for f in [a,b]: f.get_child(0).ease_off=rest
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
	alarm()
	if rest_ticks>0 and rest_ticks<=scenes.GIRL and not menu.visible: scenes.between(scenes.GIRL-rest_ticks)
	if opening.showing: return
	close.mark()
	if not menu.visible and (active or ending>0): replay.record()

# The whole picture says that somebody is about to go: the colour drains out,
# grime creeps in from the edges and both beat with their pulse. Red when it
# is you, amber when it is the other one.
func alarm():
	var hurt=hurting()
	var on:bool=hurt.rocked>0 and ending==0 and count_ticks==0 and show_ticks==0 and not menu.visible
	var part:float=float(hurt.rocked)/hurt.rock_total if on else 0.0
	var level:=smoothstep(0,0.14,part)*lerpf(0.72,1.0,part) if on else 0.0
	alert=move_toward(alert,level,0.09 if level>alert else 0.03)
	shock=maxf(0.0,shock-0.02)
	danger.visible=alert>0.004 or shock>0.0
	if not danger.visible: return
	var mine:bool=hurt==[a,b][my_corner()] if mode!=2 or online_side>=0 else false
	var mat:ShaderMaterial=danger.material
	if on: mat.set_shader_parameter("tint",Color("8f0d12") if mine else Color("a3580f"))
	mat.set_shader_parameter("amount",alert)
	mat.set_shader_parameter("beat",0.5+0.5*cos((hurt.rock_total-hurt.rocked)*TAU/38))
	mat.set_shader_parameter("risk",clampf(hurt.follow_damage/1.6,0,1) if on else 0.0)
	mat.set_shader_parameter("shock",shock)
var alert:=0.0
# Which corner this screen plays in an online match, -1 when offline.
var online_side:=-1
var watched:=false           # somebody else fights and we only look
func my_corner() -> int:
	return maxi(0,online_side)

# Hide the walls and stands between the camera and the ring.
func cull():
	street.visible=bare
	arena.visible=not bare
	if bare: street.cull(cam)
	for wall in walls:
		wall.visible=not bare and wall.to_local(cam.position).z > -3.16
	for stand in stands:
		stand.visible=not bare and venue.id==Venue.FOUNDRY and stand.to_local(cam.position).z > -5.4
	venue.cull(cam,not bare)
