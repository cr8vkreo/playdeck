extends SceneTree
# The roster grows: fighters from fighters.json, any number of made ones, the
# select page, saves and online seats.
# Run: bash tests/ringside.sh check_roster
const R = preload("roster.gd")
const W = preload("wardrobe.gd")
var failures := 0
var ring

func _initialize():
	call_deferred("run")

func check(ok:bool,what:String):
	if not ok:
		push_error(what)
		failures+=1

func file_suite():
	var all:=R.line()
	check(R.problems.is_empty(),"fighters.json: %s"%[R.problems])
	var rows:Array=JSON.parse_string(FileAccess.get_file_as_string("res://fighters.json"))
	check(R.signed.size()==rows.size() and rows.size()>=4,"Everybody in the file is on the roster: %d of %d"%[R.signed.size(),rows.size()])
	for index in all:
		var card:=R.card(index)
		var tale:=R.tale(index)
		check(card.name!="" and card.pips.size()==4 and tale.facts.size()>0 and card.bio.length()>10,"Fighter %d is whole"%index)
		check(R.rival(index)>=0 and R.rival(index)<6,"Fighter %d has a corner plan"%index)
	# A bad row says what is wrong and leaves the others alone.
	var before:=R.signed.size()
	check(not R.take({"name":"NOVA","no":77.0,"look":{}}),"A name is only used once")
	check(not R.take({"name":"GLASS","no":1.0,"look":{}}),"A number is only used once")
	check(not R.take({"name":"GLASS","no":78.0}),"Somebody without a look stays out")
	check(R.problems.size()==3 and R.signed.size()==before,"Three complaints: %s"%[R.problems])
	check(R.take({"name":"GLASS","no":78.0,"look":{"HAIR":"FADE","HAIR COLOUR":99.0,"WINGS":"TWO"}}),"A slip in the look is not the end")
	check(R.problems.size()==5 and R.card(178).name=="GLASS","It is named: %s"%[R.problems.slice(3)])
	check(178 in R.line(),"Somebody new is on the page at once")
	R.signed.erase(178)
	R.problems.clear()

func grow_suite():
	var m=ring.menu
	var c=ring.circuit
	var start:=R.line().size()
	for n in 45: check(R.sign_up()>=R.MADE,"Another one")
	check(R.line().size()==start+45,"Forty-five more on the roster")
	var seen:={}
	for index in R.line(): seen[index]=true
	check(seen.size()==R.line().size(),"Nobody is there twice")
	# Every one of them can be reached, both ways.
	ring.main_menu()
	m.roster(0)
	m.cursor[0]=0
	var met:={}
	for n in R.line().size():
		met[m.cursor[0]]=true
		m.roster_move(1)
	check(met.size()==R.line().size()-1,"One step after another reaches everybody but the locked one: %d of %d"%[met.size(),R.line().size()])
	m.cursor[0]=3
	var rows:=ceili(R.line().size()/10.0)
	for n in rows: m.roster_row(1)
	check(m.cursor[0]==3 or R.line().find(m.cursor[0])/10==0,"Down through all %d rows and back: %d"%[rows,m.cursor[0]])
	m.roster_row(-1)
	check(R.line().find(m.cursor[0])>=(rows-1)*10,"Up from the top goes to the last row")
	# Anybody can be fought, and fight the story.
	var last:int=R.line()[-1]
	for pair in [[last,101],[104,last-7]]:
		c.picks=pair
		ring.start_match(0,false)
		check(ring.names==[R.card(pair[0]).name,R.card(pair[1]).name],"%s"%[ring.names])
		for t in 40: ring.simulate([Vector3.ZERO,0 if t==5 else -1,0],ring.cpu())
	c.hero=102
	ring.start_match(0,false,2)
	check(ring.names[0]=="TWOSTEP","A new fighter in Last Bell: %s"%[ring.names])

func save_suite():
	var c=ring.circuit
	var path:="user://roster_test.cfg"
	c.path=path
	var last:int=R.line()[-1]
	c.picks=[last,103]
	c.hero=last
	var name_of:String=R.card(last).name
	var count:=R.own().size()
	c.store_record()
	R.made.clear()
	var again=load("res://circuit.gd").new()
	again.path=path
	again.restore()
	check(R.own().size()==count and R.card(last).name==name_of,"All %d made fighters are back"%count)
	check(again.picks==[last,103] and again.hero==last,"The picks too: %s %d"%[again.picks,again.hero])
	# Let one go in the locker room.
	c.picks=[last,1]; c.hero=last
	var pen=ring.menu.locker
	pen.open(last)
	check(pen.me()==last,"The last one is on the table")
	pen.row=pen.rows().map(func(x): return x[0]).find("drop")
	pen.accept()
	check(R.exists(last),"Once only asks")
	pen.accept()
	check(not R.exists(last) and c.picks[0]!=last and c.hero==0,"Gone, and nothing points at them")
	pen.row=pen.rows().map(func(x): return x[0]).find("new")
	var before:=R.own().size()
	pen.accept()
	check(R.own().size()==before+1 and pen.me()>=R.MADE,"Another one on the table")
	pen.close()
	check(ring.menu.page=="","Back to the menu")
	c.path=""

# From the select page to the locker room and back with somebody new.
func shortcut_suite():
	var m=ring.menu
	m.roster(0)
	m.roster_confirm()
	var count:=R.line().size()
	m.make_one()
	check(m.locker.visible and R.line().size()==count+1,"The locker room opens on somebody new")
	var who:int=m.locker.me()
	m.locker.close()
	check(m.page=="roster" and m.roster_side==1 and m.cursor[1]==who,"And they are picked for the corner that asked")

func online_suite():
	for index in [101,R.own()[-1]]:
		var it:=R.custom(index)
		var sent=JSON.parse_string(JSON.stringify({name=it.name,look=it.look}))
		check(R.seat(1,sent),"%s takes a seat"%it.name)
		var there:=R.card(R.SEAT+1)
		var home:=R.card(index)
		check(there.name==home.name and there.power==home.power and there.look==home.look,"The same fighter on both sides")
		check(index!=101 or there.full==home.full,"With the same story")
	var net=ring.menu.net
	check(net.fits(101.0) and net.fits(1044.0) and not net.fits(6.0) and not net.fits(-1.0) and not net.fits(1.5) and not net.fits("2") and not net.fits(1e9),"Only sensible numbers from outside")
	check(not R.seat(0,{"name":"X","look":[1,2]}),"And only whole fighters")

func run():
	# Asked for before anybody has seen the list.
	check(R.card(101).name=="NOVA" and R.look(103)!=R.look(104),"The file is read whoever asks first")
	ring=load("res://Ring.tscn").instantiate()
	ring.circuit.path=""
	root.add_child(ring)
	ring.set_physics_process(false)
	file_suite()
	grow_suite()
	save_suite()
	shortcut_suite()
	online_suite()
	print("Roster failures: ",failures)
	quit(1 if failures else 0)
