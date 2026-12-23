extends SceneTree
# Bare knuckle wounds, focus and caught finishes, plus the exhibition roster.
# Run: bash tests/ringside.sh check_bare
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

func bout(knuckles:=true):
	ring.circuit.picks=[0,1]
	ring.start_match(2,knuckles)
	ring.active=true
	ring.a.position=Vector3(-0.9,0,0)
	ring.b.position=Vector3.ZERO
	for f in [ring.a,ring.b]: f.get_child(0).plant(f)

func tick(x:Array,y:Array=REST):
	ring.simulate(x,y)
	ring.present()

# Throw one punch for blue and run until it resolves or the bout ends.
func throw(kind:int,flags:int,red:Array=REST,ticks:=40):
	for i in ticks:
		tick([Vector3.ZERO,kind if i==0 else -1,flags],red)
		if ring.finished(): return

func focus_suite():
	bout()
	for i in F.FOCUS_FULL+2: tick(REST)
	check(ring.a.focus>=1.0,"Standing still builds focus (%.2f)"%ring.a.focus)
	tick([Vector3.RIGHT,-1,0])
	for i in 4: tick([Vector3.RIGHT,-1,0])
	check(ring.a.focus<1.0,"Moving breaks focus")
	bout()
	for i in F.FOCUS_FULL+2: tick(REST)
	tick([Vector3.ZERO,-1,F.BLOCK])
	check(ring.a.focus==0.0,"Raising guard breaks focus")
	# A focused hook that lands clean ends the bout even without power.
	bout()
	for i in F.FOCUS_FULL+2: tick(REST)
	check(ring.a.focus>=1.0,"Focus ready")
	throw(2,0)
	check(ring.a.finish=="FOCUS STRIKE","Focus strike finish, got '%s'"%ring.a.finish)
	# In Flash KO the same clean hook can stop a stationary opponent.
	bout()
	throw(2,0)
	check(ring.a.finish=="CLEAN BREAK","Exposed chin '%s'"%ring.a.finish)

func caught_suite():
	bout()
	# Red starts a slow power uppercut; blue's quicker power hook lands first.
	ring.a.position=Vector3(-0.8,0,0)
	throw(2,F.POWER,[Vector3.ZERO,5,F.POWER],1)
	throw(-1,0,REST,30)
	check(ring.a.finish=="CAUGHT" or ring.a.finish=="ONE PUNCH","Trade finish, got '%s'"%ring.a.finish)
	check(ring.b.finish=="","Slower fighter also finished")

func wound_suite():
	bout()
	var wind_before:int
	ring.b.kind=0
	for i in 8: tick(REST,[Vector3.ZERO,-1,F.BLOCK])
	throw(3,F.POWER,[Vector3.ZERO,-1,F.BLOCK],30)
	check(ring.b.wounds.max()==1,"Blocked power shot wounds an arm %s"%[ring.b.wounds])
	check(ring.b.event=="BLOCK","Wound keeps the block event")
	var arm:int=ring.b.wounds.find(1)
	ring.b.kind=arm
	ring.b.power=false
	ring.b.linked=false
	ring.b.step_shot=0
	ring.b.fatigue=0
	ring.b.double_jab=false
	ring.b.timed_counter=false
	wind_before=F.START[arm]-ring.b.hand_speed
	check(ring.b.wind()>=wind_before+2,"Wounded arm winds slower")
	bout()
	throw(3,F.POWER|F.LEAN,REST,30)
	check(ring.b.ribs==1,"Power body shot hurts the ribs (%d)"%ring.b.ribs)
	bout(false)
	for i in 8: tick(REST,[Vector3.ZERO,-1,F.BLOCK])
	throw(3,F.POWER,[Vector3.ZERO,-1,F.BLOCK],30)
	check(ring.b.wounds==[0,0],"Boxing has no wounds")
	ring.reset()
	check(ring.b.wounds==[0,0] and ring.b.ribs==0 and ring.b.focus==0.0,"Reset clears wounds")

func roster_suite():
	ring.circuit.cleared=0
	check(R.locked(6,ring.circuit),"Champion locked before Last Bell")
	check(R.step(5,1,ring.circuit)==7,"Cursor skips the locked champion")
	ring.circuit.cleared=6
	check(not R.locked(6,ring.circuit),"Champion unlocks")
	ring.circuit.cleared=0
	ring.circuit.picks=[3,4]
	ring.start_match(0,false)
	check(ring.names==["OX","VESPER"],"Roster names %s"%[ring.names])
	check(is_equal_approx(ring.a.power_rating,R.POWER[3]) and ring.b.hand_speed==R.SPEED[4],"Roster stats applied")
	check(ring.circuit.rival==3,"CPU style follows the pick")
	ring.circuit.picks=[2,2]
	ring.start_match(2,false)
	check(ring.b.get_child(0).outfit!=ring.a.get_child(0).outfit,"Mirror match uses the alternate kit")
	ring.start_match(0,false,1)
	check(ring.names[0]=="BRASS" and is_equal_approx(ring.a.power_rating,1.0),"Story uses Brass with neutral stats")
	# Menu flow: roster page, both picks, then the bout starts.
	ring.main_menu()
	ring.menu.roster(0)
	check(ring.menu.page=="roster","Roster page opens")
	ring.menu.roster_move(1)
	ring.menu.roster_confirm()
	check(ring.menu.roster_side==1,"Second pick")
	ring.menu.roster_back()
	check(ring.menu.roster_side==0,"Back returns to first pick")
	ring.menu.roster_confirm()
	ring.menu.roster_confirm()
	check(ring.menu.page=="arena","Then the arena")
	ring.menu.arena_move(1)
	var room:int=ring.circuit.arena
	ring.menu.advance_page()
	check(not ring.menu.visible and ring.mode==0 and ring.venue.id==room,"Bout starts in the arena picked")
	ring.menu.change_rules(1)
	ring.menu.roster(2)
	ring.menu.roster_confirm()
	ring.menu.roster_confirm()
	check(not ring.menu.visible and ring.bare and ring.mode==2,"Street fights skip the arena")
	ring.menu.change_rules(2)

func run():
	ring=load("res://Ring.tscn").instantiate()
	ring.circuit.path=""
	root.add_child(ring)
	focus_suite()
	caught_suite()
	wound_suite()
	roster_suite()
	print("Bare failures: ",failures)
	quit(1 if failures else 0)
