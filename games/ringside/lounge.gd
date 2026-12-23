extends RefCounted
# Online play as this game sees it: who picks what before a fight. The launcher
# owns the connection (`room`, app/duel.gd) and runs the fight; everything here
# is the fighter and arena select, on the menu's own pages.
#
# Both sides always send their whole state, so nothing can be missed or arrive
# in the wrong order. The room's creator decides rules, arena and the start.
#
# Somebody who only watches has a room as well (app/gallery.gd). It tells what
# each corner says, and the pages show it without anything to choose.
const R=preload("roster.gd")
const V=preload("venue.gd")
const CHAMPION:=6            # cannot be checked for the other side, so nobody
var menu
var scene
var room=null
var inside:=false            # we are on the select pages
var pick:=0
var lock:=false
var stage:=0                 # 1 once both fighters are locked: rules and arena
var rules:=0
var arena:=0
var their_pick:=1
var their_lock:=false
var their_here:=false
var kept:={}                 # our own settings while online ones are in place
var fresh:=true
var sees:=[{},{}]            # both corners, for whoever watches

func watching() -> bool:
	return room!=null and room.get("watching")==true

func side() -> int:
	return room.side

func creator() -> bool:
	return room!=null and room.side==0

func friend() -> String:
	if watching(): return "%s VS %s"%[who(0),who(1)]
	return room.peer_name.to_upper() if room else ""

# The two corners, whoever is asking.
func who(corner:int) -> String:
	return room.names[corner].to_upper() if watching() else friend()

func here(corner:int) -> bool:
	return sees[corner].get("here",false) if watching() else corner==side() or their_here

# The fighter select belongs to the one who leads the match. Until they are at
# the ring, the others see the waiting page.
func leader_away() -> bool:
	return inside and not creator() and not here(0)

func locked(corner:int) -> bool:
	return sees[corner].get("lock",false) if watching() else (lock if corner==side() else their_lock)

func tally() -> String:
	if watching(): return "%s %d – %d %s"%[who(0),room.wins[0],room.wins[1],who(1)]
	return "YOU %d – %d %s"%[room.wins[0],room.wins[1],friend()]

# ---- The room --------------------------------------------------------------

func join(which):
	if room==which:
		if room: send()
		return
	if room:
		if watching(): room.seen.disconnect(see)
		else:
			room.heard.disconnect(hear)
			room.arrived.disconnect(send)
	var was:bool=inside or not kept.is_empty()
	room=which
	their_here=false
	their_lock=false
	lock=false
	stage=0
	sees=[{},{}]
	if room:
		if watching(): room.seen.connect(see)
		else:
			room.heard.connect(hear)
			room.arrived.connect(send)
		if fresh:
			fresh=false
			pick=scene.circuit.picks[0]
			if pick==CHAMPION or not R.exists(pick): pick=0
			arena=scene.circuit.arena
		send()
	elif was:
		scene.main_menu()
		menu.notice="THE MATCH IS OVER"
	menu.queue_redraw()

func send():
	if not room: return
	if watching(): return room.tell({here=not kept.is_empty()})
	var made=null
	if pick>=R.CUSTOM: made={name=R.custom(pick).name,look=R.custom(pick).look}
	room.tell({here=inside,lock=lock,pick=pick,made=made,stage=stage,rules=rules,arena=arena,feel=scene.circuit.feel if creator() else 0})

func whole(v,limit:int) -> bool:
	return typeof(v) in [TYPE_INT,TYPE_FLOAT] and v==floorf(v) and v>=0 and v<limit

# Everybody from CUSTOM on travels as data, so the number only has to be one.
func fits(v) -> bool:
	return whole(v,R.MADE*10) and int(v)!=CHAMPION

func hear(d:Dictionary):
	if d.is_empty():
		# They closed the game. The room is still there.
		their_here=false
		their_lock=false
	else:
		if not fits(d.get("pick")) or not d.get("here") is bool or not d.get("lock") is bool: return
		if int(d.pick)>=R.CUSTOM and not R.seat(1-side(),d.get("made")): return
		var came:bool=d.here and not their_here
		their_pick=int(d.pick)
		their_here=d.here
		their_lock=d.lock and d.here
		if not creator() and whole(d.get("rules"),3) and whole(d.get("arena"),V.NAMES.size()) and whole(d.get("stage"),2):
			rules=int(d.rules)
			if whole(d.get("feel"),3): scene.circuit.feel=int(d.feel)
			arena=int(d.arena)
			stage=int(d.stage)
		if came and not inside and kept.is_empty() and not room.in_fight() and scene.launcher: scene.launcher.note.call("is ready to fight. Pick ONLINE in the main menu.")
	settle()

# What one of the two said, for whoever watches.
func see(corner:int,d:Dictionary):
	if d.is_empty(): sees[corner]={}
	else:
		if not fits(d.get("pick")) or not d.get("here") is bool or not d.get("lock") is bool: return
		if int(d.pick)>=R.CUSTOM and not R.seat(corner,d.get("made")): return
		sees[corner]={pick=int(d.pick),here=d.here,lock=d.lock and d.here}
		if corner==0 and whole(d.get("rules"),3) and whole(d.get("arena"),V.NAMES.size()) and whole(d.get("stage"),2):
			rules=int(d.rules)
			if whole(d.get("feel"),3): scene.circuit.feel=int(d.feel)
			arena=int(d.arena)
			stage=int(d.stage)
	show_page()

# The creator moves both sides on to the arena and back again.
func settle():
	if creator():
		var next:=1 if lock and their_lock else 0
		if next!=stage:
			stage=next
			send()
	show_page()

# ---- Pages -----------------------------------------------------------------

func enter(why:=""):
	if not room: return
	scene.main_menu()  # puts our own settings back if they were away
	var c=scene.circuit
	kept={feel=c.feel,picks=c.picks.duplicate(),arena=c.arena,speed=c.speed,path=c.path,rules=menu.rules,bare=menu.bare}
	c.path=""          # nothing of this goes into our own save
	inside=true
	lock=false
	menu.roster_mode=menu.ONLINE
	menu.notice=why
	scene.faces.want_all()
	show_page(true)
	settle()
	send()

# Back to our own menu, with our own settings.
func leave():
	if kept.is_empty(): return
	inside=false
	lock=false
	stage=0
	var c=scene.circuit
	c.picks=kept.picks
	c.arena=kept.arena
	c.speed=kept.speed
	c.path=kept.path
	menu.rules=kept.rules
	scene.circuit.feel=kept.feel
	menu.bare=kept.bare
	kept={}
	for f in [scene.a,scene.b]: f.visible=true
	send()

func shown(corner:int) -> int:
	if watching():
		var it:int=sees[corner].get("pick",corner)
		return R.SEAT+corner if it>=R.CUSTOM else it
	if corner==side(): return pick
	return R.SEAT+corner if their_pick>=R.CUSTOM else their_pick

func show_page(now:=false):
	if not inside or room.in_fight(): return
	var page:="arena" if stage==1 and (lock or watching()) else "roster"
	if leader_away(): page="wait"
	menu.roster_side=maxi(0,side())
	menu.cursor=[shown(0),shown(1)]
	scene.circuit.arena=arena
	if menu.rules!=rules or menu.bare!=(rules!=0): menu.change_rules(rules-menu.rules)
	if menu.page!=page or now: menu.turn_to(page)
	if page=="wait": menu.empty_ring(arena)
	elif page=="roster":
		scene.set_venue(arena)
		menu.dress_up()
	else:
		for f in [scene.a,scene.b]: f.visible=false
		scene.set_venue(arena)
		menu.tick(-14)
	menu.queue_redraw()

func move(way:Vector2i):
	if watching() or menu.page=="wait": return
	if menu.page=="roster":
		if lock: return
		choose(R.walk(pick,way,func(i): return i==CHAMPION))
	elif creator():
		if way.x: arena=posmod(arena+way.x,V.NAMES.size())
		elif way.y>0: rules=posmod(rules+1,3)
		else: scene.circuit.feel=posmod(scene.circuit.feel+1,3)
		menu.age=0.12
		menu.pulse=1.0
		show_page()
		send()

func choose(next:int):
	if lock or next==CHAMPION or watching(): return
	pick=next
	menu.age=maxf(menu.age,0.2)
	menu.pulse=1.0
	menu.tick(-12)
	show_page()
	send()

func confirm():
	menu.notice=""
	if watching() or menu.page=="wait": return
	if menu.page=="roster":
		if lock: return
		lock=true
		menu.pulse=1.0
		scene.fx.play_clip("pick_rec" if scene.fx.has_clip("pick_rec") else "pick",-10,1.0)
		send()
		settle()
	elif creator() and their_lock and stage==1:
		var made:=[null,null]
		if pick>=R.CUSTOM: made[side()]=R.custom(pick)
		if their_pick>=R.CUSTOM: made[1-side()]=R.custom(R.SEAT+1-side())
		var both:=[0,0]
		both[side()]=pick
		both[1-side()]=their_pick
		room.go({picks=both,made=made,rules=rules,arena=arena,feel=scene.circuit.feel,show=DisplayServer.get_name()!="headless"})

func back():
	menu.notice=""
	if lock:
		lock=false
		if creator(): stage=0
		send()
		show_page()
	else: scene.main_menu()

# ---- The fight -------------------------------------------------------------

# The same call with the same setup on both sides.
func play(setup:Dictionary) -> bool:
	var picks=setup.get("picks")
	var made=setup.get("made")
	if not picks is Array or picks.size()!=2 or not made is Array or made.size()!=2: return false
	if not whole(setup.get("rules"),3) or not whole(setup.get("arena"),V.NAMES.size()): return false
	var corners:=[0,0]
	for i in 2:
		if not fits(picks[i]): return false
		corners[i]=int(picks[i])
		if corners[i]<R.CUSTOM: continue
		# Both consoles stand the same two fighters in the same seats.
		if not R.seat(i,made[i]): return false
		corners[i]=R.SEAT+i
	if kept.is_empty(): enter()
	inside=false       # until the next select, whatever they send
	lock=false
	their_lock=false
	stage=0
	rules=int(setup.rules)
	arena=int(setup.arena)
	menu.rules=rules
	menu.bare=rules!=0
	scene.circuit.picks=corners
	scene.circuit.arena=arena
	scene.circuit.speed=100
	scene.circuit.feel=int(setup.feel) if whole(setup.get("feel"),3) else 0
	scene.start_match(2,rules!=0)
	scene.show_ticks=0
	if setup.get("show")==true: scene.open_show()
	scene.online_side=side()
	scene.watched=watching()
	return true

# Fought to the end, or stopped for a reason.
func over(why:String):
	scene.online_side=-1
	scene.watched=false
	if why=="":
		menu.scorecard()
		if not watching(): scene.circuit.online_over(scene,side())
		send()
	else: enter(why)
