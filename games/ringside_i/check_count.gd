extends SceneTree
# Knockdowns: the ten count, the balance challenge, getting harder each time,
# the scenes around a fight, the sparring read-out and the robot.
# Run: bash tests/ringside.sh check_count
const F = preload("fighter.gd")
const R = preload("roster.gd")
const REST = [Vector3.ZERO,-1,0]
var ring
var failures := 0

func _initialize():
	call_deferred("run")

func check(ok:bool,what:String):
	if not ok:
		push_error(what)
		failures+=1

# Puts red on the canvas with an honest punch.
func floor_red(before:=0,which:=2,health:=0.1):
	ring.start_match(which,false)
	ring.active=true
	ring.a.position=Vector3(-0.9,0,0)
	ring.b.position=Vector3.ZERO
	ring.b.hp=health
	ring.b.falls=before
	for f in [ring.a,ring.b]: f.get_child(0).plant(f)
	for i in 40:
		ring.simulate([Vector3.ZERO,3 if i==0 else -1,4],REST)
		ring.present()
		if ring.count_ticks or ring.finished(): return

# A player who reacts a sixth of a second late and pushes imperfectly.
func ride(skill:float,late:=10) -> int:
	var seen:=[]
	var ticks:=0
	while ring.count_ticks and ticks<900:
		seen.append([ring.b.tip,ring.b.tip_speed])
		var old:Array=seen[maxi(0,seen.size()-1-late)]
		ring.count_step([Vector2.ZERO,((-old[0]*3.0-old[1]*1.6)*skill).limit_length()])
		ticks+=1
	return ticks

func count_suite():
	floor_red()
	check(ring.count_ticks>0 and not ring.finished(),"An empty bar is a knockdown first")
	check(ring.b.falls==1 and ring.b.drops==1,"Knockdown counted")
	for i in F.FALL_TICKS+30: ring.count_step([Vector2.ZERO,Vector2.ZERO])
	check(ring.b.get_child(0).fall!=null,"Fighter falls to the canvas")
	check(ring.b.get_child(0).joints[2].y<0.6,"Head is down on the canvas %.2f"%ring.b.get_child(0).joints[2].y)
	var highest:=0
	for i in 800:
		if not ring.count_ticks: break
		highest=maxi(highest,ring.b.count())
		ring.count_step([Vector2.ZERO,Vector2.ZERO])
	check(highest>=9 and highest<=10,"Count runs to ten (%d)"%highest)
	check(ring.finished() and ring.circuit.result==1 and ring.circuit.knockout,"Doing nothing is a knockout")
	var last:=0
	for n in 3:
		floor_red(n)
		var took:=ride(1.0)
		print("knockdown ",n+1," took ",took," ticks, health ",ring.b.hp)
		check(not ring.finished() and ring.b.knee==0 and ring.b.get_child(0).fall==null,"Up from knockdown %d"%(n+1))
		check(took>last+40,"Each trip takes longer")
		check(is_equal_approx(ring.b.hp,F.RECOVER[n]),"Less health each time")
		last=took
	floor_red(3)
	check(ring.finished() and not ring.count_ticks,"The fourth time the legs are gone")
	# A clumsy player gets up once and not three times.
	var ups:=[]
	for n in 3:
		floor_red(n)
		ride(0.55,20)
		ups.append(not ring.finished())
	print("clumsy player ",ups)
	check(ups[0] and not ups[2],"Difficulty climbs")
	# Knockdowns carry over between rounds.
	floor_red()
	ride(1.0)
	ring.next_round()
	check(ring.b.falls==1 and ring.b.drops==0,"Tally carries into the next round")

func computer_suite():
	var ups:=[0,0,0]
	for n in 3:
		for s in 60:
			ring.b.guard_roll.seed=s*77+n
			floor_red(n,0)
			while ring.count_ticks: ring.count_step([Vector2.ZERO,null])
			ups[n]+=int(not ring.finished())
	print("computer gets up ",ups," of 60")
	check(ups[0]>ups[1] and ups[1]>ups[2] and ups[2]>2,"Computer gets up less often each time")

func robot_suite():
	check(R.NAMES.size()==R.CUSTOM and R.BIO.size()==R.CUSTOM and R.WORDS.size()==R.CUSTOM and R.PIPS.size()==R.CUSTOM and R.ENGINE.size()==R.CUSTOM and R.CHIN.size()==R.CUSTOM and R.SPEED.size()==R.CUSTOM and R.POWER.size()==R.CUSTOM,"Roster tables complete")
	check(R.GUARD.size()==R.CUSTOM and R.REFLEX.size()==R.CUSTOM and R.POSE.size()==R.CUSTOM and R.HOUSE.size()==R.CUSTOM and R.FULL.size()==R.CUSTOM and R.STYLE.size()==R.CUSTOM and R.HOME.size()==R.CUSTOM and R.INK.size()==R.CUSTOM,"Fighter tables complete")
	ring.circuit.picks=[R.ROBOT,R.ROBOT]
	floor_red()
	check(ring.names==["DYNAMO","DYNAMO"] and ring.a.get_child(0).robot and ring.b.get_child(0).robot,"Robot in both corners")
	check(ring.a.get_child(0).kit_meshes.get("robot",false) and ring.a.get_child(0).kit_meshes.body.get_faces().size()>9000,"Robot has every part")
	ride(1.0)
	ring.circuit.picks=[0,1]
	ring.dress_roster()
	check(not ring.a.get_child(0).robot,"People stay people")

func any_button():
	var e:=InputEventJoypadButton.new()
	e.button_index=JOY_BUTTON_A
	e.pressed=true
	ring._input(e)

func scene_suite():
	var show=ring.scenes
	show.forced=true
	ring.start_match(0,false)
	check(ring.show_ticks==show.TOTAL and not ring.active,"Entrances are queued")
	for i in 60: ring._physics_process(0)
	check(show.stage==show.INTRO and show.visible and ring.a.visible and not ring.b.visible,"Blue walks out alone")
	check(ring.a.position.z>30,"Away from the ring")
	for i in show.WALK: ring._physics_process(0)
	check(absf(ring.a.position.z)<1 and ring.a.visible and not ring.b.visible,"Then the ring")
	any_button()
	for i in 60: ring._physics_process(0)
	check(ring.b.visible and not ring.a.visible,"Then red")
	any_button()
	for i in 30: ring._physics_process(0)
	check(ring.a.visible and ring.b.visible and ring.frame==0 and not ring.active,"Then the round card")
	any_button()
	for i in 92: ring._physics_process(0)
	var gap:float=ring.a.get_child(0).rig["glove1"].global_position.distance_to(ring.b.get_child(0).rig["glove1"].global_position)
	check(ring.show_ticks>0 and gap<0.4,"Gloves touch %.2f"%gap)
	for i in show.TOUCH:
		ring._physics_process(0)
		if ring.show_ticks==0: break
	check(ring.show_ticks==0 and show.stage==0 and ring.active,"Then the bell")
	check(ring.a.position.x<0 and ring.a.gas==100 and ring.circuit.thrown==[0,0] and ring.frame==0,"Showing off costs nothing")
	# Straight to the bell when nothing is shown.
	show.forced=false
	ring.start_match(2,false)
	ring.active=true
	ring._physics_process(0)
	check(show.stage==0 and ring.show_ticks==0 and ring.b.visible,"No entrance without a screen")
	show.forced=true
	floor_red(3,0)
	ring.show_ticks=0
	show.clear()
	ring.active=true
	var seen:=false
	for i in 2000:
		ring._physics_process(0)
		seen=seen or ring.scenes.stage==ring.scenes.OUTRO
		if ring.menu.visible: break
	check(seen,"Winner's scene plays")
	check(ring.menu.visible and ring.menu.page=="result" and ring.scenes.stage==0,"Then the scorecard")
	ring.scenes.forced=false

func sparring_suite():
	ring.start_match(1,false)
	ring.active=true
	ring.a.position=Vector3(-0.9,0,0)
	ring.b.position=Vector3.ZERO
	for n in 3:
		for i in 26:
			ring.simulate([Vector3.ZERO,[0,1,2][n] if i==0 else -1,0],REST)
			ring.present()
			ring.inputs._physics_process(0)
	check(ring.inputs.visible,"Read-out is on in sparring")
	check(ring.inputs.combo==3 and ring.inputs.rows.size()==3,"Three punch combination %d"%ring.inputs.combo)
	check(ring.inputs.rows[0].text=="JAB" and ring.inputs.rows[2].text=="LEFT HOOK","Punches named %s"%[ring.inputs.rows])
	check(ring.inputs.rows[0].result!="","Result shown")
	# The input history: a rolled stick is one line, each new press another.
	var log=ring.inputs
	log.clear()
	log.watch(0,0,0)
	for i in 8: log.watch(3,0,0)
	log.watch(3,2,0)
	log.watch(3,1,0)
	for i in 6: log.watch(3,1,1<<log.R2)
	log.watch(0,0,0)
	var seen:=[]
	for line in log.lines: seen.append([line.move,line.punch,line.buttons,line.frames])
	check(seen.size()==3 and seen[1]==[3,1,1<<log.R2,8] and seen[2]==[3,0,0,9],"Input history %s"%[seen])
	check(log.octant(Vector2(0,-1),0.5)==1 and log.octant(Vector2(1,0),0.5)==3 and log.octant(Vector2(-0.7,-0.7),0.5)==8 and log.octant(Vector2(0.1,0),0.5)==0,"Directions read clockwise from up")
	for i in 90: ring.inputs._physics_process(0)
	for i in 40: ring.simulate([Vector3.ZERO,0 if i==30 else -1,0],REST)
	check(ring.inputs.combo==1,"A pause starts a new combination")
	ring.b.hp=0
	check(not ring.finished(),"Sparring never ends by itself")
	ring.start_match(0,false)
	ring.inputs._physics_process(0)
	check(not ring.inputs.visible,"No read-out in a real fight")

func press(menu,id:String) -> bool:
	for i in menu.rows().size():
		if menu.rows()[i][0]!=id: continue
		menu.choice=i
		menu.choose()
		return true
	return false

func buttons_suite():
	ring.start_match(0,false)
	var quality:int=ring.perf.quality
	for id in [JOY_BUTTON_LEFT_STICK,JOY_BUTTON_RIGHT_STICK]:
		var e:=InputEventJoypadButton.new()
		e.button_index=id
		e.pressed=true
		ring._input(e)
	check(ring.perf.quality==quality and not ring.perf.shown and ring.punches==[-1,-1],"Clicking the sticks does nothing")
	ring.main_menu()
	var menu=ring.menu
	press(menu,"settings")
	check(menu.page=="settings","Settings open")
	check(press(menu,"picture"),"Picture quality is in the settings")
	check(ring.perf.quality!=quality,"and works from there")
	ring.perf.set_quality(quality)

func run():
	ring=load("res://Ring.tscn").instantiate()
	ring.circuit.path=""
	root.add_child(ring)
	count_suite()
	computer_suite()
	robot_suite()
	scene_suite()
	sparring_suite()
	buttons_suite()
	print("Count failures: ",failures)
	quit(1 if failures else 0)
