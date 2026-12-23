extends SceneTree
# Trophies: what earns them, that they stay, that the launcher hears of them,
# and that the locker keeps what has not been won. bash tests/ringside.sh check_trophies
var bad:=0
func check(ok:bool,story:String):
	if ok: return
	bad+=1
	push_error(story)

func _initialize(): run.call_deferred()

func run():
	var ring_scene=load("res://Ring.tscn")   # first: the scripts below read each other
	var T=load("res://trophies.gd")
	var W=load("res://wardrobe.gd")
	var R=load("res://roster.gd")
	var ids:Array=T.list().map(func(t): return t.id)
	check(ids.size()==23 and ids.all(func(i): return ids.count(i)==1),"the list reads and no trophy is there twice")
	var gifts:=[]
	for row in W.EARNED:
		for v in W.EARNED[row]:
			var id:String=W.EARNED[row][v]
			gifts.append(id)
			check(v<W.choices(row) and id in ids,"%s %d belongs to a trophy"%[W.OPTIONS[row][0],v])
			var t:Dictionary=T.about(id)
			check(String(t.get("gives","")).to_upper().split(" ")[0]==W.word(row,v).split(" ")[0],"%s says what it gives: %s"%[id,W.word(row,v)])
			# New ones stand at the end, or shuffling would hand them out.
			check(v>=W.choices(row)-W.EARNED[row].size(),"%s is at the end of its row"%W.word(row,v))
	for t in T.list(): check(t.get("gives","")=="" or t.id in gifts,"%s really gives something"%t.id)
	for i in 300:
		var look:Array=W.shuffle(W.STARTERS[i%2])
		for row in W.EARNED:
			if W.needs(row,look[row],[])!="":
				check(false,"shuffling never hands out a prize")
	var r=ring_scene.instantiate()
	var file:="user://trophies_check.cfg"
	r.circuit.path=file
	for end in ["",".bak",".new"]: DirAccess.remove_absolute(file+end)
	root.add_child(r)
	await process_frame
	r.set_physics_process(false)
	var c=r.circuit
	check(c.trophies.is_empty(),"nobody starts with any")
	var heard:=[]
	r.launcher={trophies=func(all): heard.append(all),home=func(): pass,messages=func(): pass}
	check(heard.size()==1 and heard[0]==[],"the launcher hears at once what there is")
	# A first-round knockout, nearly untouched, with a lot of everything.
	r.start_match(0,false)
	c.reset()
	c.stats=[[60,0,5,12,20,6,8,5],[4,0,0,0,0,0,0,0]]
	r.b.hp=0
	r.round_scores.clear()
	c.finalize(r)
	for id in ["first_win","knockout","round_one","clean_face","counters","body_work","jabs","uppercuts","power","parries"]: check(id in c.trophies,"%s is won"%id)
	for id in ["distance","get_up","bare","own_fighter","ten_wins","online_first","undisputed"]: check(id not in c.trophies,"%s is not"%id)
	check(heard.size()==2 and heard[1].size()==c.trophies.size() and c.fresh.size()==c.trophies.size(),"the launcher is told once")
	c.finalize(r)
	check(heard.size()==2,"and not again for the same fight")
	# A loss wins nothing that asks for a win.
	r.start_match(0,false)
	c.reset()
	c.stats=[[0,0,0,0,0,0,0,9],[9,0,0,0,0,0,0,0]]
	r.a.hp=0
	c.finalize(r)
	check(c.fresh.is_empty(),"a loss gives nothing")
	# Two people on one couch: nothing either.
	r.start_match(2,false)
	c.reset()
	c.stats=[[60,0,9,20,30,9,9,9],[0,0,0,0,0,0,0,0]]
	r.b.hp=0
	var before:int=c.trophies.size()
	c.finalize(r)
	check(c.trophies.size()==before,"a fight on one couch gives nothing")
	# Online: only for the winner, whichever corner that is.
	c.result=1
	c.online_over(r,1)
	check(c.online_wins==0,"losing online does not count")
	c.online_over(r,0)
	check(c.online_wins==1 and "online_first" in c.trophies,"winning online does")
	c.result=-1
	c.online_over(r,1)
	check(c.online_wins==2,"from the other corner too")
	# On points, after a knockdown, with somebody made here.
	r.start_match(0,false)
	r.who=[R.CUSTOM,1] if r.who is Array else r.who
	c.reset()
	r.a.falls=1
	r.round_scores=[[10,9],[10,9],[10,9]]
	r.cards=[30,27]
	r.a.hp=50; r.b.hp=40
	c.finalize(r)
	for id in ["distance","get_up","own_fighter"]: check(id in c.trophies,"%s is won on points"%id)
	# They are still there next time.
	var again=load("res://circuit.gd").new()
	again.path=file
	again.restore()
	check(again.trophies==c.trophies and again.online_wins==2,"trophies are still there after a restart: %s / %s, %d"%[again.trophies,c.trophies,again.online_wins])
	# The last one comes by itself.
	T.add(again,ids.filter(func(i): return i!="undisputed"))
	check("undisputed" in again.trophies and again.trophies.size()==ids.size(),"the last trophy comes with all the others")
	T.add(again,["nonsense"])
	check("nonsense" not in again.trophies,"only trophies that exist")
	# The locker.
	var locker=r.menu.find_children("*","Control",true,false).filter(func(n): return n.get_script() and n.get_script().resource_path.ends_with("locker.gd"))[0]
	c.trophies=["round_one"]
	locker.open(R.CUSTOM)
	locker.look[W.GLOVES]=6
	locker.look[W.BOOTS]=2
	locker.wear()
	locker.look[W.BOOTS]=3
	locker.look[W.HAT]=8
	locker.wear()
	check(locker.waits(W.GLOVES)=="" and locker.waits(W.BOOTS)=="ten_wins" and locker.waits(W.HAT)=="clean_face","the locker knows what is won")
	locker.close()
	var kept:Array=R.made[R.CUSTOM].look
	check(kept[W.GLOVES]==6 and kept[W.BOOTS]==2 and kept[W.HAT]==0,"what is not won comes off, what is stays: %s"%[[kept[W.GLOVES],kept[W.BOOTS],kept[W.HAT]]])
	# Everything there is can be drawn.
	for row in W.EARNED:
		for v in W.EARNED[row]:
			var look:Array=W.STARTERS[0].duplicate()
			look[row]=v
			var kit:Dictionary=load("res://flesh.gd").build(load("res://looks.gd").from_wardrobe(look).merged(load("res://looks.gd").BASE))
			check(kit.body.get_surface_count()>0,"%s can be worn"%W.word(row,v))
	for end in ["",".bak",".new"]: DirAccess.remove_absolute(file+end)
	r.free()
	print("Trophies failures: ",bad)
	quit(bad)
