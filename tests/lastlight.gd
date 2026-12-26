extends SceneTree
# Run against the standalone project. Both players use the same code as a live match.
const Rules = preload("res://rules.gd")
var failed := false
var a
var b

class Room:
	extends RefCounted
	signal arrived
	signal heard(packet: Dictionary)
	var side: int
	var other
	var max_size := 0
	func same_game(): return true
	func tell(packet):
		var wire := JSON.stringify(packet)
		max_size = maxi(max_size,wire.to_utf8_buffer().size())
		other.heard.emit(JSON.parse_string(wire))

func _initialize():
	run.call_deferred()

func check(ok: bool, what: String):
	if not ok:
		failed = true
		push_error(what)

func mechanics():
	var m := Rules.new()
	m.start(81)
	check(m.snapshot(0).foe==-1,"Rival hidden during setup")
	m.players[0].slot=13
	m.players[1].slot=12
	for i in 32: m.step(0.1,false)
	m.command(1,Rules.point(13),true,true,0,false,false)
	for i in 14: m.step(0.1,false)
	check(m.players[1].reads==1 and m.players[1].seen,"One read per stay")
	m.command(0,Rules.CENTER,false,false,2,true,false)
	check(m.snapshot(1).foe==-1 and m.snapshot(1).echo==13,"Hidden move and decoy")
	m.command(1,Rules.point(13),true,true,0,false,true)
	check(m.phase=="hunt" and m.players[1].exposed>3 and m.snapshot(1).echo==-1,"Decoy penalty")
	for i in 24: m.step(0.1,false)
	check(m.snapshot(1).foe==14 and not m.players[1].seen,"Reacquire after move")
	m.clock=0.05
	m.step(0.1,false)
	check(m.score==[0,1] and m.reason=="MORE SIGHTINGS","Timeout")
	m.new_round()
	m.phase="hunt"
	m.clock=0.01
	m.step(0.02,false)
	check(m.score==[0,1] and m.winner==-1,"Draw")
	m.start(11)
	for i in 2000: m.step(0.05,true)
	check(m.score[1]>0,"Practice opponent can finish a round")
	print("Rules checked")

func tick(count: int):
	for j in count:
		a._process(0.02)
		b._process(0.02)
		if a.link.peer: OS.delay_msec(1)

func sightlines():
	a.begin(true,111)
	a.sim.phase="hunt"
	var area := Rect2(640,360,0,0)
	for i in 27:
		a.sim.players[0].slot=i
		a.view=a.sim.snapshot(0)
		a.position_camera(0)
		for j in 27:
			var p: Vector2=a.hud.project(Rules.point(j))
			area=area.expand(p)
			check(p.x>18 and p.x<1262 and p.y>108 and p.y<530,"Window outside play area %d %d %s" % [i,j,p])
			check(a.hud.touch_action(p)==0,"Touch control covers window %d %d" % [i,j])
	print("729 sightlines at ",root.get_visible_rect().size," in ",area)
	a.leave_round()

func match_test():
	tick(75)
	check(a.mode=="ready" and b.mode=="ready","Handshake")
	a.choose("toggle")
	b.choose("toggle")
	tick(180)
	check(a.active and b.active and a.view.phase=="hunt" and b.view.phase=="hunt","Opening")
	if failed: return
	a.arm=true
	a.dir=2 if int(a.view.slot)%9<8 else 1
	tick(8)
	check(b.view.foe==-1 and b.view.echo>=0,"Decoy sync")
	tick(80)
	for j in 4:
		var player=a if j==1 else b
		player.touch_scope=true
		player.aim=Rules.point(player.view.foe)
		tick(29)
		player.fire=0.23
		tick(14)
		player.touch_scope=false
		check(b.view.wins==j+1-int(j>=1) and a.view.wins==int(j>=1),"Shot %d %s %s" % [j,a.view.phase,b.view.phase])
		if j<3: tick(345)
	check(a.view.phase=="end" and b.view.phase=="end" and b.view.result==1,"Match result")
	if failed: return
	var old=a.epoch
	b.rematch()
	tick(3)
	a.rematch()
	tick(20)
	check(a.active and b.active and a.epoch==b.epoch and a.epoch!=old and a.view.loss==0,"Rematch")
	var before=a.remote_seq
	a.hear({k="input",r=1,id=a.epoch,n=before+1,x=INF})
	check(a.remote_seq==before,"Malformed input ignored")
	b.leave_round()
	tick(24)
	check(not a.active and not a.link.connected,"Peer left the duel")
	a.leave_round()

func run():
	mechanics()
	a=load("res://Ring.tscn").instantiate()
	b=load("res://Ring.tscn").instantiate()
	for g in [a,b]:
		root.add_child(g)
		g.set_process(false)
	await process_frame
	sightlines()
	a.choose("host")
	b.choose("join")
	b.address.text="127.0.0.1"
	b.choose("connect")
	match_test()
	print("Direct match checked")
	var host := Room.new()
	var join := Room.new()
	host.other=join
	join.other=host
	join.side=1
	a.online(host)
	b.online(join)
	match_test()
	check(maxi(host.max_size,join.max_size)<=1600,"Station message budget")
	print("Mock Station checked. Largest packet ",maxi(host.max_size,join.max_size))
	a.online(null)
	b.online(null)
	host.other=null
	join.other=null
	await process_frame
	a.free()
	b.free()
	await create_timer(0.25).timeout
	print("FAIL" if failed else "PASS")
	quit(1 if failed else 0)
