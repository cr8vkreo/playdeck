extends SceneTree
# Two copies of an online match in one process with delayed, jittery inputs.
# Both must agree on every tick through a knockdown and the balance challenge.
# Run: bash tests/ringside.sh check_rollback (links the launcher's rollback.gd)
const REST=[0,0,-1,0,true]
var failures:=0

func _initialize():
	call_deferred("run")

func check(ok:bool,what:String):
	if not ok:
		push_error(what)
		failures+=1

func bout(skill:float,rules:int):
	var Sim=load("res://rollback.gd")
	var sims:=[]
	for side in 2:
		var r=load("res://Ring.tscn").instantiate()
		r.circuit.path=""
		root.add_child(r)
		r.circuit.picks=[15,1]
		r.menu.rules=rules
		r.scenes.forced=true
		r.start_match(2,rules!=0)
		var sim=Sim.new()
		sim.setup(r,side)
		check(r.scenes.stage==0 and r.a.visible and r.b.visible,"No introduction online")
		r.a.position=Vector3(-0.45,0,0)
		r.b.position=Vector3(0.45,0,0)
		if rules==0: r.b.hp=0.1
		for f in [r.a,r.b]: f.get_child(0).plant(f)
		sims.append(sim)
	var rng:=RandomNumberGenerator.new()
	rng.seed=5
	var lines:=[[],[]]       # [arrives, tick, command] headed for each side
	var sent:=[0,0]
	var hashes:=[{},{}]
	var downs:=0
	var last:=[0,0]
	for now in 1500:
		for side in 2:
			var sim=sims[side]
			while not lines[side].is_empty() and lines[side][0][0]<=now:
				var item=lines[side].pop_front()
				sim.receive(item[1],item[2])
			sim.reconcile()
			if sim.ended or not sim.can_step(): continue
			var r=sim.r
			var cmd:=REST.duplicate()
			if r.count_ticks:
				downs+=1
				var f=[r.a,r.b][side]
				var push:Vector2=((-f.tip*3.0-f.tip_speed*1.6)*skill).limit_length()
				if f.buckled:
					cmd[0]=roundi(push.x*127)
					cmd[1]=roundi(push.y*127)
			elif side==0 and sim.tick%50==8: cmd[2]=3; cmd[3]=4
			elif side==1 and sim.tick%70==30: cmd[2]=0
			lines[1-side].append([maxi(last[side],now+3+rng.randi_range(0,4)),sim.tick,cmd])
			last[side]=lines[1-side][-1][0]
			sim.advance(cmd)
			for n in sim.hashes: hashes[side][n]=sim.hashes[n]
		if sims[0].ended and sims[1].ended: break
	var same:=0
	for n in hashes[0]:
		if not hashes[1].has(n) or n>mini(sims[0].received,sims[1].received): continue
		same+=1
		check(hashes[0][n]==hashes[1][n],"Tick %d differs"%n)
	print("skill ",skill," rules ",rules," compared ",same," corrections ",sims[0].corrections," ",sims[1].corrections," count ticks ",downs," falls ",sims[0].r.b.falls," finished ",sims[0].r.finished()," result ",sims[0].r.circuit.result)
	check(downs>100 and same>3,"The match went through a knockdown")
	check(skill==0 or sims[0].corrections+sims[1].corrections>5,"Late inputs were corrected")
	check(sims[0].r.finished()==sims[1].r.finished(),"Both agree on the ending")
	if skill==0: check(sims[0].r.finished() and sims[0].r.circuit.result==1 and sims[1].r.circuit.result==1,"No steering is a knockout on both sides")
	else: check(sims[0].r.b.falls==sims[1].r.b.falls and sims[0].r.b.falls>=1,"Got up on both sides")
	for sim in sims: sim.r.free()

func run():
	bout(1.0,0)
	bout(0.0,0)
	bout(1.0,2)
	print("Rollback failures: ",failures)
	quit(1 if failures else 0)
