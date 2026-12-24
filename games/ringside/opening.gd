extends Control
# What a console game does when it starts: who presents it, a few shots of the
# two fighters going at it, the title slamming in, and then it waits for a
# button. Left alone it plays the shots again, like a demo in a shop window.
# Purely a show: the ring stands still behind it until the main menu.
const E=preload("edition.gd")
const U=preload("ui.gd")
const V=preload("venue.gd")
const MAKER:=125           # ticks of "presents"
const SHOTS:=[105,105,150,130]
const IDLE:=60*22          # at the title before the shots return
const NAME:="RINGSIDE"
# Two shows, turn about: the city at night, and the old gym it began in.
const SHOWS:=[
	{part="AFTER DARK",lines=["THE CITY SLEEPS.","THE RING DOES NOT.","THREE MINUTES.","MAKE THEM COUNT."],gold=U.GOLD,hot=U.HOT,night=U.NIGHT,pale=U.PALE,ink=Color(0.90,1.0,1.0)},
	{part="CITY GLOVES",lines=["ONE GYM.","ONE NAME ON THE DOOR.","THREE ROUNDS.","NO EXCUSES."],gold=Color("ffbc54"),hot=Color("ff8a3c"),night=Color("150c08"),pale=Color("cdbfae"),ink=Color.WHITE}]
var gym:=false
var show_:Dictionary=SHOWS[0]
func pick(old_gym:bool):
	gym=old_gym
	show_=SHOWS[int(gym)]
# Punches in the third and fourth shot: [tick, corner, punch, modifiers].
const BLOWS:=[[14,0,0,0],[30,0,1,0],[52,1,2,0],[72,0,3,4],[100,1,1,0],[120,0,5,4],[160,1,0,0],[176,1,3,0],[204,0,1,4],[232,1,5,0],[252,0,2,4]]
var scene
var t:=0
var showing:=false
var drops:=[]              # rain at night, embers in the old gym
var seconds:=0.0
var leaving:=0.0

func _ready():
	scene=get_parent().get_parent()
	mouse_filter=MOUSE_FILTER_IGNORE
	set_anchors_preset(PRESET_FULL_RECT)
	var rng:=RandomNumberGenerator.new()
	rng.seed=7
	for i in 90: drops.append([rng.randf()*1280.0,rng.randf()*900.0,rng.randf_range(0.5,1.0),rng.randf()*TAU])
	hide()

func start():
	showing=true
	t=0
	pick(int(Time.get_unix_time_from_system())%2==1)
	scene.menu.hide()
	scene.overlay.hide()
	scene.b.visible=true
	scene.last_page="titles"
	scene.fade(0.3)
	show()

func finish(quietly:=false):
	if not showing: return
	showing=false
	hide()
	for f in [scene.a,scene.b]: f.reset_state()
	if quietly: return
	scene.main_menu()

func title_at() -> int:
	var sum:=MAKER
	for n in SHOTS: sum+=n
	return sum

func handle(e:InputEvent):
	var pressed:bool=e.is_pressed() and not e.is_echo() and (e is InputEventKey or e is InputEventJoypadButton or e is InputEventScreenTouch or e is InputEventMouseButton)
	if not pressed or leaving>0.0: return
	if t<title_at():
		if t>12: t=title_at()
		return
	if t<title_at()+14: return
	leaving=0.001
	scene.fx.bell(1)
	scene.fx.play_clip("heavy",-7,0.8)

# One physics tick.
func advance():
	seconds+=1.0/60.0
	if leaving>0.0:
		leaving+=1.0/24.0
		if leaving>=1.0:
			leaving=0.0
			finish()
			return
	var at:=t-MAKER
	if at<0:
		if t==6: scene.fx.play_clip("swish",-16,0.6)
		scene.present()
	elif t<title_at():
		var n:=0
		while at>=SHOTS[n]:
			at-=SHOTS[n]
			n+=1
		film(n,at)
	else: rest(t-title_at())
	t+=1
	if t>title_at()+IDLE and leaving==0.0:
		t=MAKER
		pick(not gym)
	queue_redraw()

func stand(gap:float):
	for i in 2:
		var f=[scene.a,scene.b][i]
		f.reset_state()
		f.position=Vector3(gap*(-0.5 if i==0 else 0.5),0,0)
		f.rotation.y=0.0 if i==0 else PI
		f.visible=true
		f.guard_pose=0.9 if gap>0.0 and gap<2.0 else 0.0
		f.cover=0.7*f.guard_pose
		f.get_child(0).plant(f)

func film(n:int,k:int):
	var a=scene.a
	var b=scene.b
	if k==0:
		stand([2.4,2.4,1.16,1.12][n])
		scene.fx.play_clip("swish",-13,0.7+n*0.08)
	var u:=k/float(SHOTS[n])
	if n>=2:
		var past:int=k+(140 if n==3 else 0)
		var hit:=[-1,-1]
		var flags:=[0,0]
		for blow in BLOWS:
			if blow[0]==past:
				hit[blow[1]]=blow[2]
				flags[blow[1]]=blow[3]
				scene.fx.play_clip("swing",-11,1.0)
			if blow[0]+9==past: scene.fx.play_clip("heavy" if blow[3] else "jab",-9,0.94)
		a.step(b,Vector3.ZERO,hit[0],flags[0])
		b.step(a,Vector3.ZERO,hit[1],flags[1])
	for f in [a,b]:
		f.gas=100
		f.breath+=0.05
	scene.axis=Vector3.RIGHT
	scene.present()
	var cam=scene.cam
	cam.fov=30
	match n:
		0,1:
			# Eye to eye.
			var f=[a,b][n]
			var side:=1.0 if n==0 else -1.0
			cam.global_position=f.position+Vector3(side*lerpf(1.75,1.35,u),1.52*f.tall,side*lerpf(0.95,0.60,u))
			cam.look_at(f.position+Vector3(0,1.60*f.tall,-side*0.20))
		2:
			cam.fov=36
			cam.global_position=Vector3(lerpf(-1.5,1.3,smoothstep(0,1,u)),0.62,2.75)
			cam.look_at(Vector3(0,1.24,0))
		3:
			cam.fov=40
			var turn:=lerpf(0.4,1.5,u)
			cam.global_position=Vector3(cos(turn)*2.9,lerpf(2.7,1.9,u),sin(turn)*2.9)
			cam.look_at(Vector3(0,1.0,0))
	scene.cull()
	scene.scenes.shine(1.0)

# The title: the player's fighter to the right, breathing.
func rest(k:int):
	var f=scene.a
	if k==0:
		stand(0.0)
		scene.b.visible=false
		scene.fx.play_clip("ko",-8,0.8)
	f.breath+=0.05
	f.guard_pose=0.0
	f.cover=0.0
	scene.present()
	var sway:float=0.16*sin(seconds*0.35)
	scene.cam.fov=32
	scene.cam.global_position=Vector3(2.75*cos(0.50+sway),1.18,2.75*sin(0.50+sway))
	scene.cam.look_at(Vector3(-0.36,1.26,0.64))
	scene.cull()
	scene.scenes.shine(1.25)

# ---- Drawing ---------------------------------------------------------------

func centred(y:float,s:String,px:int,c:Color,font:Font):
	U.text(self,0,y,s,px,c,font,HORIZONTAL_ALIGNMENT_CENTER,1280)

func weather(a:float):
	for d in (drops.slice(0,46) if gym else drops):
		if gym:
			# Embers, drifting up through the lamp light.
			var y:=fposmod(d[1]-seconds*(26.0+34.0*d[2]),900.0)-50.0
			var x:float=d[0]+sin(seconds*0.7+d[3])*26.0
			draw_circle(Vector2(x,y),1.1+1.7*d[2],Color(1.0,0.62,0.25,a*(0.22+0.38*absf(sin(seconds*1.7+d[3])))),true,-1.0,true)
		else:
			var y:=fposmod(d[1]+seconds*(820.0+560.0*d[2]),900.0)-50.0
			draw_line(Vector2(d[0],y),Vector2(d[0]-7.0*d[2],y+46.0*d[2]),Color(0.62,0.86,1.0,a*0.20*d[2]),1.4)

func _draw():
	if t<MAKER: maker()
	elif t<title_at(): shots()
	else: title_page(t-title_at())
	if leaving>0.0: draw_rect(Rect2(0,0,1280,800),Color(1,1,1,1.0-leaving*4.0) if leaving<0.25 else Color(show_.night,(leaving-0.25)/0.75))

func maker():
	draw_rect(Rect2(0,0,1280,800),Color.BLACK)
	var k:=t/float(MAKER)
	var a:=smoothstep(0.06,0.28,k)*(1.0-smoothstep(0.80,0.98,k))
	centred(396,"CR8V GAMES",60,Color(1,1,1,a),U.display())
	draw_rect(Rect2(640-150*a,418,300*a,2),Color(show_.gold,a))
	centred(456,"PRESENTS",22,Color(show_.pale,a),U.wide())

func shots():
	var at:=t-MAKER
	var n:=0
	while at>=SHOTS[n]:
		at-=SHOTS[n]
		n+=1
	weather(0.8)
	draw_rect(Rect2(0,0,1280,86),Color.BLACK)
	draw_rect(Rect2(0,714,1280,86),Color.BLACK)
	U.veil(self,Rect2(0,520,1280,194),Color(show_.night,0),Color(show_.night,0.75))
	var u:=at/float(SHOTS[n])
	var a:=smoothstep(0.08,0.22,u)*(1.0-smoothstep(0.86,1.0,u))
	var x:=88.0+u*36.0
	U.title(self,x if n%2==0 else 1192.0-700.0-u*36.0,672,show_.lines[n],62,Color(1,1,1,a),700,HORIZONTAL_ALIGNMENT_LEFT if n%2==0 else HORIZONTAL_ALIGNMENT_RIGHT)
	# A cut is a flash and a slash of colour.
	if at<9:
		var f:=1.0-at/9.0
		draw_rect(Rect2(0,86,1280,628),Color(show_.hot.lerp(Color.WHITE,0.6),f*0.55))
		U.slab(self,Rect2(-400+(1.0-f)*1700,86,260*f+20,628),Color(show_.gold,f),0.5)

func title_page(k:int):
	var on:=smoothstep(0,18,k)
	U.scrim(self,Rect2(0,0,900,800),Color(show_.night,0.93*on),Color(show_.night,0))
	U.veil(self,Rect2(0,560,1280,240),Color(show_.night,0),Color(show_.night,0.9*on))
	if gym:
		# A low sun behind the name.
		for i in 7: draw_circle(Vector2(330,380),300.0-i*28.0,Color(1.0,0.45,0.14,0.035*on),true,-1.0,true)
	weather(on)
	# The name comes from the front and lands hard.
	var land:=clampf(k/11.0,0,1)
	var big:=1.0+2.2*pow(1.0-land,2.0)
	var jolt:=Vector2(sin(k*2.9),cos(k*3.7))*maxf(0.0,1.0-(k-11)/12.0)*(9.0 if k>=11 else 0.0)
	var flick:=1.0
	if not gym: flick=0.72 if (k>40 and k<44) or (k>50 and k<52) or fposmod(seconds,7.3)<0.07 else 1.0
	draw_set_transform(Vector2(84,418)+jolt+Vector2(-60,-60)*(big-1.0),0,Vector2.ONE*big)
	var font:=U.display()
	var px:=176
	var ink:Color=show_.ink
	for g in [[26,0.05],[16,0.08],[9,0.14]]: draw_string_outline(font,Vector2.ZERO,NAME,HORIZONTAL_ALIGNMENT_LEFT,-1,px,g[0],Color(show_.hot,g[1]*land*flick))
	for d in range(7,0,-1): draw_string(font,Vector2(d,d),NAME,HORIZONTAL_ALIGNMENT_LEFT,-1,px,Color(show_.hot.darkened(0.45+d*0.05),land))
	draw_string(font,Vector2.ZERO,NAME,HORIZONTAL_ALIGNMENT_LEFT,-1,px,Color(ink*Color(flick,flick,flick),land))
	draw_set_transform(Vector2.ZERO)
	var wide_now:=U.width(NAME,px,font)
	var late:=ease(clampf((k-14)/16.0,0,1),0.3)
	U.slab(self,Rect2(80-60*(1.0-late),444,(wide_now+10)*late,60),Color(show_.gold,0.96*late*flick),0.3)
	if late>0.5: U.title(self,112,493,show_.part,50,Color(show_.night,(late-0.5)*2.0))
	if late>0.5: U.title(self,80+wide_now-70,493,"II",50,Color(show_.night,(late-0.5)*2.0),64,HORIZONTAL_ALIGNMENT_CENTER)
	# Light runs over the name now and then.
	var run:=fposmod(seconds,5.0)/0.7
	if run<1.0 and k>40: U.slab_fade(self,Rect2(70+run*(wide_now-20),286,46,140),Color(1,1,1,0),Color(1,1,1,0.28*sin(run*PI)),0.3)
	if k>=11 and k<20: draw_rect(Rect2(0,0,1280,800),Color(1,1,1,0.6*(1.0-(k-11)/9.0)))
	if k>34:
		var beat:=0.55+0.45*sin(seconds*4.2)
		U.text(self,84,596,"PRESS ANY BUTTON",30,Color(1,1,1,beat),U.wide())
		U.text(self,84,752,"A CR8V GAME",15,Color(show_.pale,0.7),U.wide())
