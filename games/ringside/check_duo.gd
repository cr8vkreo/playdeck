extends SceneTree
const F=preload("res://fighter.gd")
const E=preload("res://edition.gd")
const REST=[Vector3.ZERO,-1,0]
var r
var errors:=0

func _initialize():
	call_deferred("run")

# The pages under ONLINE, with somebody playing the launcher.
func online_pages(r):
	var said:=[]
	var now:={known=false,code="ABCD 2345",online=true,how="",word="",blocked="",lobbies=[],asks=[{kind="friend",id="x",name="Andre"}],party=[],
		friends=[{id="f1",name="Marcus",line="Online",on=true,asked=false,inside=false}]}
	r.launcher={net=func(): return now,act=func(what,arg=null): said.append([what,arg]),home=func(): pass}
	var m=r.menu
	m.open(false)
	var ids:=func(): return m.rows().map(func(row): return row[0])
	var go:=func(id:String):
		m.choice=ids.call().find(id)
		m.choose()
	check("meet" in ids.call(),"ONLINE is in the menu")
	go.call("meet")
	check(m.page=="meet" and ids.call()[0]=="ask0","somebody who asks comes first")
	m.meet.answer(false)
	check(said[-1][0]=="no" and said[-1][1].name=="Andre","and can be told no")
	go.call("quick")
	check(m.page=="stranger","a word about strangers the first time")
	now.known=true
	go.call("go")
	check(said[-1][0]=="quick" and m.page=="meet","then quick play starts")
	go.call("lobbies")
	now.how="look"
	now.lobbies=[{n=2,name="Ray",line="BOXING"}]
	m.meet.timer=0.0
	m.meet.advance(1.0)
	check(m.page=="lobbies" and m.rows()[m.choice][0]=="lob2","the cursor goes to the first lobby found")
	m.choose()
	check(said[-1]==["join",2],"and joins it")
	m.back()
	check(said[-1][0]=="stop" and m.page=="meet","leaving the list ends the search")
	go.call("invite")
	go.call("frif1")
	check(said[-1]==["invite","f1"],"a friend is invited")
	m.back()
	go.call("host")
	check(said[-1][0]=="host" and "BOXING" in said[-1][1],"a lobby says what is played")
	m.back()
	check(m.page=="" and m.rows()[m.choice][0]=="meet","back to the menu")
	r.launcher={}

func check(ok:bool,why:String):
	if not ok:
		errors+=1
		push_error(why)

func start(rules:int):
	r.menu.rules=rules
	r.circuit.picks=[0,1]
	r.start_match(2,rules!=0)
	r.a.position.x=-0.42
	r.b.position.x=0.42
	r.active=true
	for f in [r.a,r.b]: f.get_child(0).plant(f)

func shot(kind:int,flags:int,defense:int=0):
	for t in 34:
		r.simulate([Vector3.ZERO,kind if t==0 else -1,flags],[Vector3.ZERO,-1,defense])
		if r.finished() or r.count_ticks or r.b.notice==26: break

func run():
	r=load("res://Ring.tscn").instantiate()
	r.circuit.path=""
	root.add_child(r)
	check(r.sticks[0].layout==1,"edition stick layout")
	check(r.fx.music.stream!=null,"music included")
	for key in r.fx.TAKES: check(r.fx.takes.get(key,[]).size()==r.fx.TAKES[key],"all takes of "+key)
	var Voices=load("res://voices.gd")
	for i in load("res://roster.gd").line():
		var v:Dictionary=Voices.of(i)
		for line in ["t0","t1","t2","k","w"]: check(r.fx.recorded("voice/"+v.words+"_"+line)!=null,"%d says %s"%[i,line])
		for sort in Voices.TAKES:
			for n in Voices.TAKES[sort]: check(r.fx.recorded("voice/%s_%s%d"%[v.cry,sort,n+1])!=null,"%d sounds %s"%[i,sort])
	online_pages(r)
	check(r.a.get_child(0).kit_meshes.size()>8,"fighters loaded")
	for i in r.Roster.line():
		r.circuit.picks=[i,i]
		r.dress_roster()
		r.present()
		check(r.circuit.rival<6,"AI profile out of bounds")
	start(0)
	# Three full rounds, one tied, one to each corner with a knockdown.
	for n in 3:
		var hp:float=r.a.hp
		for i in E.ROUND-1: r.simulate(REST,REST)
		r.points=[[14,11],[15,21],[12,12]][n]
		if n==1: r.a.drops=1
		r.a.hurt(18,1.0)   # lasting damage, so little of it may heal
		r.a.bruises[0]=0.7
		r.simulate(REST,REST)
		check(r.round_scores.size()==n+1,"bell scored once")
		if n<2:
			check(r.rest_ticks==r.REST and not r.finished() and not r.circuit.completed,"early decision")
			for i in r.REST: r._physics_process(1.0/60.0)
			check(r.round_no==n+2 and r.frame==E.ROUND*(n+1),"intermission clock")
			check(r.a.hp>hp-18 and r.a.hp<hp-12 and r.a.vital<hp-12 and r.a.bruises[0]==0.7,"damage carry")
	check(r.finished() and r.cards==[28,29] and r.circuit.result==-1 and not r.circuit.knockout,"three-round decision")
	start(0)
	shot(3,F.LEAN,F.BLOCK)
	check(r.b.defended()!=E.FIRST,"reactive vs manual body cover "+r.b.event)
	start(0)
	shot(1,0,F.BLOCK)
	check(r.b.defended(),"both guards block straight")
	start(0)
	for i in 9: r.simulate([Vector3.ZERO,-1,F.BLOCK|F.RIGHT_COVER],REST)
	var temple:Vector3=r.a.glove(1)
	r.simulate([Vector3.ZERO,-1,F.BLOCK|F.LEFT_COVER],REST)
	if E.FIRST:
		check(not r.a.guard_set and not r.a.parry_armed,"no instant reversal")
		for i in 10: r.simulate([Vector3.ZERO,-1,F.BLOCK|F.LEAN],REST)
		check(temple.y-r.a.glove(1).y>0.24,"glove drops toward ribs")
	else:
		check(r.a.side_guard==0 and not r.a.parry_armed,"no manual override")
		for i in 10: r.simulate([Vector3.ZERO,-1,F.BLOCK|F.LEAN],REST)
		check(not r.a.low and r.a.auto_cover,"no low lock")
	r.a.opening=10
	r.pace_step()
	check(r.rate>0.8 and r.rate<1,"slow motion ramp in")
	for i in 25: r.pace_step()
	var low:float=r.rate
	r.a.opening=0
	r.pace_step()
	check(low<0.61 and r.rate>low and r.rate<0.75,"slow motion ramp out")
	start(1)
	shot(0,0)
	check(not r.finished(),"one ordinary jab should not end a street fight")
	start(1)
	shot(3,F.POWER)
	check(r.finished() and r.street.visible and not r.arena.visible,"flash knockout")
	start(2)
	shot(3,F.POWER)
	check(not r.finished() and r.b.drops==1 and r.count_ticks>0 and r.b.bleeding,"grit recovery")
	for i in 700:
		if r.count_ticks: r.count_step([Vector2.ZERO,(-r.b.tip*3.0-r.b.tip_speed*1.6).limit_length()])
	check(r.b.knee==0 and r.b.drops==1 and r.count_ticks==0,"back on feet")
	r.a.position.x=-0.42
	r.b.position.x=0.42
	shot(2,F.POWER)
	check(r.finished() and r.circuit.result==1,"second knockdown ends grit")
	print(E.TITLE," failures: ",errors)
	quit(1 if errors else 0)
