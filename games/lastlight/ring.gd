extends Node3D
const Rules = preload("rules.gd")
const Link = preload("link.gd")
const Hud = preload("hud.gd")
const Quay = preload("quay.gd")
const Audio = preload("sounds.gd")
var launcher := {}
var sim := Rules.new()
var link := Link.new()
var hud := Hud.new()
var city := Quay.new()
var camera := Camera3D.new()
var sound := Audio.new()
var view := {}
var mode := "menu"
var message := ""
var cursor := 0
var options := []
var bot := false
var local_ready := false
var rival_ready := false
var epoch := 0
var last_epoch := 0
var snap_timer := 0.0
var send_timer := 0.0
var silence := 0.0
var guide := false
var active := false
var address: LineEdit
var t := 0.0
var cross := Rules.CENTER
var aim := Rules.CENTER
var zoom := 0.0
var scoped := false
var still := false
var touch_scope := false
var touch_still := false
var touch := false
var move_latch := 0
var fire_latch := false
var dir := 0
var arm := false
var fire := 0.0
var kick := 0.0
var danger := 0.0
var cue := ""
var cue_time := 0.0
var pad := -1
var drag := -1
var old_mouse := Input.MOUSE_MODE_VISIBLE
var resume_input := 0.0
var net_clock := 0.0
var reveal := 0.0
var reveal_camera := Transform3D.IDENTITY
var reveal_fov := 40.0
var remote_seq := -1
var net_seq := 0
var net_silence := 0.0

func _ready():
	old_mouse = Input.mouse_mode
	touch = DisplayServer.is_touchscreen_available()
	add_child(city)
	add_child(camera)
	camera.current = true
	camera.near = 0.12
	camera.far = 320
	add_child(sound)
	var layer := CanvasLayer.new()
	layer.layer = 2
	add_child(layer)
	hud.game = self
	layer.add_child(hud)
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	address = LineEdit.new()
	address.placeholder_text = "Host IP or DNS name"
	address.max_length = 120
	address.alignment = HORIZONTAL_ALIGNMENT_CENTER
	address.add_theme_font_size_override("font_size",22)
	address.text_submitted.connect(func(_s): choose("connect"))
	address.visible = false
	hud.add_child(address)
	link.message.connect(hear)
	link.state.connect(status)
	link.gone.connect(disconnected)
	Input.joy_connection_changed.connect(pad_changed)
	menus()
	position_camera(0.0)

func pad_changed(device: int,here: bool):
	if not here and pad == device:
		pad = -1
		if bot and active: toggle_guide(true)
		else: notify_user("CONTROLLER DISCONNECTED")

func _exit_tree():
	link.detach()
	Input.mouse_mode = old_mouse

func _notification(what):
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and active and is_inside_tree():
		toggle_guide(true)

func capture():
	if DisplayServer.get_name() == "headless": return
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if active and not guide and not touch else Input.MOUSE_MODE_VISIBLE

func status(note: String):
	message = note
	if link.connected and not active:
		set_page("ready")
		say_ready()

func disconnected(why: String):
	link.connected = false
	if bot and active: return
	local_ready = false
	rival_ready = false
	active = false
	guide = false
	message = why
	set_page("menu")

func online(room: Object):
	if link.room == room: return
	if link.peer and active: return
	if link.room and room == null and not bot: disconnected("Room closed")
	link.station(room)

# Station's boxing rollback setup is separate from this game's snapshots.
func play_online(_setup: Dictionary) -> bool:
	return false

func online_over(why: String):
	disconnected(why)

func lobby():
	if link.connected and not active: set_page("ready")

func waiting(on: bool):
	if on and not active and not link.connected:
		message = "Connecting through Station…"
		set_page("waiting")
	elif not on and mode=="waiting" and link.connected: lobby()

func in_bout() -> bool:
	return active and view.get("phase") != "end"

func notify_user(s: String):
	cue = s
	cue_time = 1.15

func set_page(p: String):
	mode = p
	cursor = 0
	address.visible = mode == "join"
	if address.visible: address.grab_focus()
	else: address.release_focus()
	menus()
	capture()

func menus():
	options = []
	match mode:
		"menu":
			if link.connected: options.append(["Return to duel","ready"])
			if not link.connected and launcher.has("act") and launcher.net.call().get("can",false):
				options.append(["Online matchmaking","station"])
			if not link.connected:
				options.append_array([["Host a duel","host"],["Join by address","join"]])
			options.append_array([["Solo practice","bot"],["How to play","guide"]])
			if launcher.has("home"): options.append(["Leave game","leave"])
			else: options.append(["Quit","leave"])
		"join": options = [["Connect","connect"],["Back","back"]]
		"station":
			options = [["Quick match","quick"],["Open a lobby","open_lobby"],["Find lobbies","browse"],["Invite friend","friends"],["Back","back"]]
		"friends","browse":
			var state: Dictionary = launcher.net.call()
			for item in state.friends if mode=="friends" else state.lobbies:
				if mode=="friends" and not item.on: continue
				options.append([str(item.name).left(20),"invite" if mode=="friends" else "pick",item.id if mode=="friends" else item.n])
				if options.size()>=5: break
			message = "No friends online" if mode=="friends" and options.is_empty() else str(state.word)
			options.append(["Back","back"])
		"waiting": options=[["Cancel","back"]]
		"ready": options=[["Cancel ready" if local_ready else "Ready up","toggle"],["Leave duel","back"]]
		"guide": options=[["Back","back"]]
	cursor = clampi(cursor,0,maxi(0,options.size()-1))

func say_ready():
	if link.connected: link.send({k="ready",yes=local_ready})

func leave_round():
	if not bot and link.connected: link.send({k="bye"})
	if link.peer: link.detach()
	elif not bot and link.room and launcher.has("act"): launcher.act.call("leave",null)
	guide=false
	active=false
	local_ready=false
	rival_ready=false
	bot=false
	view={}
	message=""
	set_page("menu")

func choose(key: String, value: Variant=null):
	sound.play("click")
	message=""
	match key:
		"leave":
			if launcher.has("home"): launcher.home.call()
			else: get_tree().quit()
		"back":
			if mode in ["browse","friends"]:
				if mode=="browse": launcher.act.call("stop",null)
				set_page("station")
			elif mode in ["ready","waiting"]:
				if launcher.has("act") and not link.peer:
					launcher.act.call("stop",null)
					if launcher.has("stay"): launcher.stay.call()
				leave_round()
			else: set_page("menu")
		"station":
			launcher.act.call("open",null)
			set_page("station")
		"join","guide","ready": set_page(key)
		"friends": set_page("friends")
		"browse":
			launcher.act.call("look",null)
			if launcher.net.call().how=="look": set_page("browse")
		"quick","open_lobby","pick","invite":
			if key=="pick": launcher.act.call("join",value)
			elif key=="invite": launcher.act.call("invite",value)
			elif key=="open_lobby": launcher.act.call("host","Last Light • 1v1")
			else: launcher.act.call("quick",null)
			if key in ["quick","open_lobby"] and launcher.net.call().how=="": return
			if not link.connected:
				set_page("waiting")
				message = "Waiting for a player…"
		"host":
			if link.direct(""):
				message = "Waiting on UDP 28176"
				set_page("waiting")
		"connect":
			var ip := address.text.strip_edges()
			if ip.is_empty():
				message = "Enter a host address"
				return
			if link.direct(ip):
				message = "Connecting to host…"
				set_page("waiting")
		"toggle":
			local_ready = not local_ready
			say_ready()
			menus()
			launch_pair()
		"bot": begin(true,randi_range(1,99999999))

func launch_pair():
	if link.side == 0 and local_ready and rival_ready and link.connected and not active:
		var id := randi_range(1,99999999)
		link.send({k="go",id=id})
		begin(false,id)

func begin(solo: bool,id: int):
	epoch=id
	last_epoch=id
	remote_seq=-1
	net_seq=0
	bot=solo
	active=true
	guide=false
	local_ready=false
	rival_ready=false
	snap_timer=0.0
	send_timer=0.0
	silence=0.0
	net_silence=0.0
	cue_time=0
	zoom=0.0
	kick=0.0
	danger=0.0
	touch_scope=false
	touch_still=false
	aim=Rules.CENTER
	cross=aim
	fire=0
	arm=false
	dir=0
	sim.start(id)
	view=sim.snapshot(0 if solo else link.side)
	mode="match"
	resume_input=0.22
	capture()
	if not solo and link.side==0: transmit()

func rematch():
	if bot: begin(true,randi_range(1,99999999))
	else:
		active=false
		guide=false
		set_page("ready")
		local_ready=true
		say_ready()
		menus()
		launch_pair()

func transmit():
	sim.record()
	var state := sim.snapshot(1)
	state.id=epoch
	link.send(state)

static func number(x: Variant,lo: float,hi: float) -> bool:
	return (x is int or x is float) and is_finite(x) and x>=lo and x<=hi

static func valid_view(d: Dictionary) -> bool:
	if d.get("phase") not in ["hunt","prep","break","end"]: return false
	if d.get("why") not in ["","CLEAN HIT","EVEN READS","MORE SIGHTINGS"]: return false
	for key in ["armed","charge","tired","fake","seen"]:
		if not d.get(key) is bool: return false
	for key in ["foe","slot","old","echo"]:
		if not number(d.get(key),-1 if key in ["foe","echo"] else 0,26): return false
	for key in ["wins","loss","s","r","t","cool","breath","light","reads","other","lock","flare","shots","enemy_shots","flash"]:
		if not number(d.get(key),0,10000000): return false
	return number(d.get("result"),-1,1) and number(d.get("travel"),0,1) and number(d.get("tx"),-40,40) and number(d.get("ty"),0,30)

func hear(d: Dictionary):
	if bot and active: return
	match d.get("k",""):
		"hello":
			if not active and mode!="ready": set_page("ready")
			say_ready()
		"ready":
			if d.get("yes") is bool:
				rival_ready=d.yes
				if not active: launch_pair()
		"bye": disconnected("Your rival left the duel")
		"go":
			if link.side==1 and not active and local_ready and number(d.get("id"),1,99999999) and int(d.id)!=last_epoch: begin(false,int(d.id))
		"input":
			if not active or link.side!=0 or d.get("id")!=epoch or d.get("r")!=sim.round_no: return
			if not number(d.get("x"),-40,40) or not number(d.get("y"),0,30) or not number(d.get("dir"),0,4): return
			if not number(d.get("s"),0,sim.serial) or not number(d.get("n"),0,9999999) or d.n<=remote_seq: return
			for key in ["arm","fire","z","hold"]:
				if not d.get(key) is bool: return
			remote_seq=int(d.n)
			silence=0
			net_silence=0
			sim.command(1,Vector2(d.x,d.y),d.z,d.hold,int(d.dir),d.arm,d.fire,int(d.s))
			if d.fire: snap_timer=0
		"view":
			if not active or link.side!=1 or d.get("id")!=epoch or not valid_view(d) or d.s<=view.s: return
			silence=0
			apply_view(d)

func apply_view(d: Dictionary):
	if view.r!=d.r:
		aim=Rules.CENTER
		touch_scope=false
		touch_still=false
		cue_time=0
		fire=0
		danger=0
		zoom=0
	if d.shots>view.shots:
		kick=1.0
		sound.play("fire")
		if d.phase=="hunt": notify_user("MISS   /   POSITION EXPOSED")
	if d.enemy_shots>view.enemy_shots:
		danger=1.0
		sound.play("away")
		if d.phase=="hunt": sound.play("miss")
	if d.slot!=view.slot: sound.play("slide")
	if d.reads>view.reads:
		sound.play("tag")
		notify_user("SIGHTING   +1")
	if d.phase != view.phase:
		if d.phase in ["break","end"]:
			reveal=0
			reveal_camera=camera.transform
			reveal_fov=camera.fov
		sound.play("tag" if d.phase!="hunt" else "click")
		if d.phase=="end":
			guide=false
			Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
			resume_input=0.45
	if d.phase=="prep" and ceili(d.t)!=ceili(view.t): sound.play("tick")
	view=d

func toggle_guide(on: bool):
	guide=on
	dir=0
	fire=0
	arm=false
	touch_still=false
	resume_input=0.20
	capture()

func highlight(delta: int):
	cursor=posmod(cursor+delta,options.size())
	sound.play("tick")

func select():
	var item: Array=options[cursor]
	choose(item[1],item[2] if item.size()>2 else null)

func _input(e: InputEvent):
	if not is_inside_tree(): return
	var key := KEY_NONE
	var joy := -1
	if e is InputEventKey and e.pressed and not e.echo: key=e.keycode
	if e is InputEventJoypadButton and e.pressed:
		pad=e.device
		joy=e.button_index
	if e is InputEventJoypadMotion and absf(e.axis_value)>0.45: pad=e.device
	var confirm: bool = key in [KEY_ENTER,KEY_SPACE] or joy==JOY_BUTTON_A
	var back: bool = key==KEY_ESCAPE or joy in [JOY_BUTTON_B,JOY_BUTTON_START]
	var click: bool = (e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT)
	var tap: bool = e is InputEventScreenTouch and e.pressed
	if tap: touch=true
	if e is InputEventMouseButton and e.device==InputEvent.DEVICE_ID_EMULATION: return
	var pos:=Vector2.ZERO
	if click or tap or e is InputEventMouseMotion: pos=hud.local(e.position)
	if not active:
		if mode=="join" and address.has_focus() and not back and not click and not tap and joy<0: return
		if back and mode!="menu": choose("back")
		elif key in [KEY_DOWN,KEY_S] or joy==JOY_BUTTON_DPAD_DOWN: highlight(1)
		elif key in [KEY_UP,KEY_W] or joy==JOY_BUTTON_DPAD_UP: highlight(-1)
		elif confirm and not address.has_focus(): select()
		elif tap or click or e is InputEventMouseMotion:
			for j in options.size():
				if hud.button_rect(j).has_point(pos):
					cursor=j
					if tap or click: select()
					break
		return
	if view.phase=="end":
		if resume_input>0: return
		if back or (tap or click) and Rect2(394,407,235,55).has_point(pos): leave_round()
		elif confirm or (tap or click) and Rect2(135,407,235,55).has_point(pos): rematch()
		return
	if back:
		toggle_guide(not guide)
		return
	if guide:
		if key==KEY_Q or joy==JOY_BUTTON_Y or (tap or click) and Rect2(653,552,230,55).has_point(pos): leave_round()
		elif confirm or (tap or click) and Rect2(395,552,230,55).has_point(pos): toggle_guide(false)
		return
	if resume_input>0: return
	if e is InputEventMouseMotion and not touch: adjust(e.relative*0.037)
	if click or key==KEY_SPACE or joy==JOY_BUTTON_A: fire=0.23
	if key==KEY_E or joy==JOY_BUTTON_X: arm=true
	if key==KEY_A or joy==JOY_BUTTON_DPAD_LEFT: dir=1
	if key==KEY_D or joy==JOY_BUTTON_DPAD_RIGHT: dir=2
	if key==KEY_W or joy==JOY_BUTTON_DPAD_UP: dir=3
	if key==KEY_S or joy==JOY_BUTTON_DPAD_DOWN: dir=4
	if e is InputEventScreenTouch:
		if e.pressed:
			var hit:=hud.touch_action(pos)
			match hit:
				5: touch_scope=not touch_scope
				6: fire=0.23
				7: arm=true
				8: touch_still=not touch_still
				9: toggle_guide(true)
				0: drag=e.index
				_: dir=hit
		elif drag==e.index: drag=-1
	if e is InputEventScreenDrag and e.index==drag: adjust(e.relative*0.069/hud.factor())

func adjust(delta: Vector2):
	aim=(aim+Vector2(delta.x,-delta.y)*lerpf(1.0,0.23,zoom)).clamp(Rules.CENTER-Rules.LIMIT,Rules.CENTER+Rules.LIMIT)

func inputs(dt: float):
	var devices:=Input.get_connected_joypads()
	if pad<0 and not devices.is_empty(): pad=devices[0]
	var trigger := false
	scoped=touch_scope or Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT) or Input.is_key_pressed(KEY_Z)
	still=touch_still or Input.is_key_pressed(KEY_SHIFT)
	var stick := Vector2(float(Input.is_key_pressed(KEY_RIGHT))-float(Input.is_key_pressed(KEY_LEFT)),float(Input.is_key_pressed(KEY_DOWN))-float(Input.is_key_pressed(KEY_UP)))
	if pad>=0:
		var axis:=Vector2(Input.get_joy_axis(pad,JOY_AXIS_RIGHT_X),Input.get_joy_axis(pad,JOY_AXIS_RIGHT_Y))
		if axis.length()>0.15: stick=axis.normalized()*pow(minf(1.0,(axis.length()-0.15)/0.85),1.55)
		var left:=Vector2(Input.get_joy_axis(pad,JOY_AXIS_LEFT_X),Input.get_joy_axis(pad,JOY_AXIS_LEFT_Y))
		if left.length()<0.4: move_latch=0
		if left.length()>0.76 and move_latch==0:
			dir=(1 if left.x<0 else 2) if absf(left.x)>absf(left.y) else (3 if left.y<0 else 4)
			move_latch=dir
		scoped=scoped or Input.get_joy_axis(pad,JOY_AXIS_TRIGGER_LEFT)>0.38
		still=still or Input.is_joy_button_pressed(pad,JOY_BUTTON_LEFT_SHOULDER)
		trigger=Input.get_joy_axis(pad,JOY_AXIS_TRIGGER_RIGHT)>0.42
	if trigger and not fire_latch: fire=0.23
	fire_latch=trigger
	if guide or resume_input>0.0 or view.phase not in ["prep","hunt"]:
		scoped=false
		still=false
		arm=false
		dir=0
		fire=0
		stick=Vector2.ZERO
	if view.travel>0: scoped=false
	adjust(stick*dt*27.0)
	zoom=move_toward(zoom,1.0 if scoped else 0.0,dt*6.2)
	var sway := 0.055 if still and not view.tired else 0.34
	cross=aim+Vector2(sin(t*2.0),cos(t*2.71)*0.61)*zoom*sway
	cross=cross.clamp(Rules.CENTER-Rules.LIMIT,Rules.CENTER+Rules.LIMIT)
	fire=maxf(0.0,fire-dt)
	if fire>0 and not scoped:
		notify_user("SCOPE IN TO FIRE")
		fire=0
	var shot: bool=fire>0 and zoom>0.96 and view.cool<0.06 and view.phase=="hunt"
	if shot: fire=0
	if bot or link.side==0:
		sim.command(0,cross,scoped,still,dir,arm,shot)
	elif send_timer<=0 or shot or arm or dir!=0:
		net_seq+=1
		link.send({k="input",r=view.r,s=view.s,n=net_seq,id=epoch,x=cross.x,y=cross.y,z=scoped,hold=still,dir=dir,arm=arm,fire=shot})
		send_timer=0.04
	arm=false
	dir=0

func position_camera(dt: float):
	if not active:
		city.show_targets({},t)
		camera.position=Vector3(-16+sin(t*0.13)*4,11.5,44)
		camera.fov=40
		camera.look_at(Vector3(-6,15.6,0))
		return
	var here:=Rules.point(int(view.slot))
	var old:=Rules.point(int(view.old))
	var origin:=here.lerp(old,smoothstep(0.0,1.0,view.travel))
	if view.phase in ["break","end"] and view.foe>=0:
		# Catch the rival's window after the shot, even if you never spotted them.
		reveal=minf(reveal+dt,1.0)
		var target:=Rules.point(int(view.foe))
		var focus:=Vector3(target.x,target.y,0.81)
		var eye:=Vector3(origin.x,origin.y,54)
		var shot:=Transform3D(Basis.IDENTITY,eye).looking_at(focus)
		var span:=eye.distance_to(focus)
		shot.origin-=shot.basis.x*3.5
		var amount:=smoothstep(0.0,0.72,reveal)
		camera.transform=reveal_camera.interpolate_with(shot,amount)
		var scale:=maxf(1.0,(16.0/9.0)/get_viewport().get_visible_rect().size.aspect())
		camera.fov=lerpf(reveal_fov,rad_to_deg(2.0*atan(3.8*scale/span)),amount)
		city.show_targets(view,t)
		return
	camera.position=Vector3(origin.x,origin.y,54)
	var base := lerpf(40.0,10.5,smoothstep(0.0,1.0,zoom))
	# Keep the same playable area when the HUD is letterboxed.
	var aspect := get_viewport().get_visible_rect().size.aspect()
	camera.fov=rad_to_deg(2.0*atan(tan(deg_to_rad(base)*0.5)*maxf(1.0,(16.0/9.0)/aspect)))
	var point:=Rules.CENTER.lerp(cross,smoothstep(0,1,zoom))
	camera.look_at(Vector3(point.x,point.y+kick*0.7,0.81))
	city.show_targets(view,t)

func _process(dt: float):
	dt=minf(dt,0.1)
	t+=dt
	kick=move_toward(kick,0.0,dt*4.0)
	danger=move_toward(danger,0.0,dt*1.6)
	cue_time-=dt
	resume_input-=dt
	net_clock-=dt
	link.poll()
	if not active:
		if mode=="join":
			address.position=hud.at(Vector2(86,333))
			address.size=Vector2(420,56)*hud.factor()
		if net_clock<=0:
			net_clock=0.55
			if mode in ["menu","friends","browse"] and launcher.has("net"): menus()
			if mode=="waiting" and launcher.has("net") and not link.peer:
				var n: Dictionary=launcher.net.call()
				if str(n.word)!="": message=n.word
	elif not (guide and bot):
		send_timer-=dt
		inputs(dt)
		if not bot and view.phase!="end":
			silence+=dt
			net_silence+=dt
			if silence>12.0:
				leave_round()
				message="Duel timed out"
				return
		if bot or link.side==0:
			if not bot and net_silence>0.4: sim.command(1,Rules.CENTER,false,false,0,false,false)
			sim.step(dt,bot)
			if sim.phase!=view.phase: snap_timer=0.0
			apply_view(sim.snapshot(0))
			if not bot:
				snap_timer-=dt
				if snap_timer<=0:
					transmit()
					snap_timer=0.05 if view.phase!="end" else 0.65
	position_camera(dt)
	hud.queue_redraw()
