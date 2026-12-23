extends RefCounted
# Finding somebody to fight without leaving the game: quick play, lobbies,
# friends and friend codes. The launcher does all of it and tells us how things
# stand in plain values (net_state in app/library.gd); these are only pages.
const U=preload("ui.gd")
const E=preload("edition.gd")
const PAGES:=["meet","lobbies","invite","stranger"]
const PER:=8
var menu
var scene
var state:={}
var timer:=0.0
var wanted:=""               # what waits for the word about strangers
var first:=0                 # of the friends shown

func there() -> bool:
	return scene.launcher.has("net")

func act(what:String,arg=null):
	scene.launcher.act.call(what,arg)
	look()

func look():
	state=scene.launcher.net.call()

func open():
	act("open")
	menu.choice=0
	menu.turn_to("meet")

# A few times a second. The cursor stays on its row while others come and go.
func advance(delta:float):
	if not menu.page in PAGES or not there(): return
	timer-=delta
	if timer>0.0: return
	timer=0.25
	var all:Array=menu.rows()
	var on:String=all[clampi(menu.choice,0,all.size()-1)][0]
	var none:bool=state.get("lobbies",[]).is_empty()
	look()
	all=menu.rows()
	# The first lobbies found: straight to them.
	if menu.page=="lobbies" and none and on=="again": on=all[0][0]
	menu.choice=clampi(menu.choice,0,all.size()-1)
	for i in all.size():
		if all[i][0]==on: menu.choice=i
	menu.queue_redraw()

func words() -> String:
	return E.RULES[menu.rules]+", "+E.FEEL[scene.circuit.feel]+" PACE"

func rows(page:String) -> Array:
	var out:=[]
	var how:String=state.get("how","")
	var word:String=state.get("word","")
	match page:
		"meet":
			for i in state.get("asks",[]).size():
				var ask:Dictionary=state.asks[i]
				out.append(["ask%d"%i,ask.name.to_upper(),"ACCEPT",{friend="Wants to be friends.",knock="Wants to join you.",party="Wants you in their party. Your microphone turns on."}[ask.kind]])
			if menu.net.room: out.append(["online","WATCH" if menu.net.watching() else "FIGHT",menu.net.friend(),"Pick fighters, rules and arena together."])
			var busy:String=state.get("blocked","")
			if not menu.net.room and busy=="":
				out.append(["quick","QUICK PLAY","STOP" if how=="quick" else null,word if how=="quick" else "Fight the first player who is looking for one right now."])
				out.append(["lobbies","FIND A LOBBY",null,"See who has a lobby open and pick one."])
				out.append(["host","CLOSE MY LOBBY" if how=="host" else "OPEN A LOBBY","OPEN" if how=="host" else null,word if how=="host" else "Anybody searching can join. Yours says: "+words().capitalize()+"."])
			var here:int=state.get("friends",[]).filter(func(f): return f.on).size()
			out.append(["invite","INVITE A FRIEND","%d ONLINE"%here,"Whoever says yes comes straight into this game."])
			out.append(["add","ADD A FRIEND",null,"Type their friend code. Yours is on the right."])
			for m in state.get("party",[]):
				if m.bond!="": out.append(["pal"+m.peer,"ADD "+m.name.to_upper() if m.bond=="Add friend" else m.name.to_upper(),"SENT" if m.bond=="Friend request sent" else null,m.bond+"." if m.bond!="Add friend" else "You are playing together now. Stay in touch."])
			if state.get("party",[]).size()>0: out.append(["part","LEAVE THE PARTY",null,"You go on alone."])
		"lobbies":
			for l in state.get("lobbies",[]): out.append(["lob%d"%l.n,l.name.to_upper(),"JOIN",(l.line.capitalize()+"." if l.line!="" else "Open for anybody.")])
			out.append(["again","SEARCH AGAIN",null,word])
			out.append(["host","OPEN A LOBBY",null,"Nobody you like? Open your own and let them come."])
		"invite":
			var all:Array=state.get("friends",[])
			if first>=all.size(): first=0
			for f in all.slice(first,first+PER): out.append(["fri"+f.id,f.name.to_upper(),"HERE" if f.inside else ("INVITED" if f.asked else ("INVITE" if f.on else "OFFLINE")),f.line+"."])
			if all.size()>PER: out.append(["more","MORE FRIENDS","%d / %d"%[first/PER+1,ceili(all.size()/float(PER))],""])
			out.append(["add","ADD A FRIEND",null,"Type their friend code. Yours is on the right." if not all.is_empty() else "Nobody on your list yet. Type a friend code to start."])
		"stranger":
			out.append(["go","GO AHEAD",null,"You only see this once."])
	out.append(["back","NOT NOW" if page=="stranger" else "BACK",null,""])
	return out

# Strangers connect to each other directly. Say so before the first time.
func begin(what:String):
	if not state.get("known",false):
		wanted=what
		menu.choice=0
		return menu.turn_to("stranger")
	match what:
		"look":
			if state.get("how","")!="look": act("look")
			menu.choice=0
			menu.turn_to("lobbies")
		"host":
			act("host",words())
			if menu.page!="meet": back()
		_: act(what)

func press(id:String):
	match id:
		"quick": begin("quick")
		"host": begin("host")
		"lobbies": begin("look")
		"again":
			if state.get("how","")=="look": act("again")
			else: act("look")
		"invite":
			first=0
			menu.choice=0
			menu.turn_to("invite")
		"more": first+=PER
		"add": act("add")
		"part": act("leave")
		"go":
			act("known")
			menu.turn_to("meet")
			begin(wanted)
		"back": back()
		_:
			if id.begins_with("ask"): answer(true)
			elif id.begins_with("lob"): act("join",int(id.substr(3)))
			elif id.begins_with("fri"): act("invite",id.substr(3))
			elif id.begins_with("pal"): act("befriend",id.substr(3))

# The other answer to somebody who asks.
func answer(yes:bool):
	var id:String=menu.rows()[menu.choice][0]
	if not id.begins_with("ask"): return
	var n:=int(id.substr(3))
	if n<state.asks.size(): act("yes" if yes else "no",state.asks[n])

func back():
	if menu.page=="meet":
		menu.scene.main_menu()
		for i in menu.rows().size():
			if menu.rows()[i][0]=="meet": menu.choice=i
		return
	# A search nobody looks at is not worth keeping up.
	if menu.page=="lobbies" and state.get("how","")=="look": act("stop")
	var from:String={"lobbies":"lobbies","invite":"invite","stranger":wanted}.get(menu.page,"")
	menu.turn_to("meet")
	for i in menu.rows().size():
		if menu.rows()[i][0]==from: menu.choice=i

func title() -> String:
	return {"meet":"ONLINE","lobbies":"LOBBIES","invite":"FRIENDS","stranger":"ONE THING FIRST"}[menu.page]

func draw(k:float):
	var x:=820.0+(1.0-k)*60.0
	U.slab_fade(menu,Rect2(x-44,146,482,520),Color(0.05,0.07,0.11,0.94*k),Color(0.03,0.04,0.07,0.94*k),0.0)
	menu.draw_rect(Rect2(x-44,146,5,520),Color(U.GOLD,k))
	if menu.page=="stranger":
		U.paragraph(menu,x,214,390,"You are about to play people you do not know. The two devices connect to each other directly, so the other one can see your IP address, as in most games without servers. Your microphone starts off. You can leave at any time and never be matched with somebody again.",23,Color(1,1,1,k))
		return
	U.text(menu,x,196,"YOUR FRIEND CODE",18,Color(U.GOLD,k),U.wide())
	U.title(menu,x-2,262,state.get("code","") if state.get("code","")!="" else "...",66,Color(1,1,1,k))
	U.text(menu,x,294,"Give it to people you know." if state.get("online",false) else "Connecting...",19,Color(U.PALE,k))
	var y:=356.0
	var word:String=state.get("word","")
	if state.get("how","")!="":
		# Lamps running along: something is going on.
		var beat:=Time.get_ticks_msec()/260.0
		for i in 8:
			var on:=maxf(0.0,1.0-absf(fposmod(beat-i+4.0,8.0)-4.0)*0.6)
			menu.draw_rect(Rect2(x+i*36,y-10,30,5),Color(U.GOLD,(0.16+0.84*on)*k))
		U.paragraph(menu,x,y+26,390,word,21,Color(1,1,1,k),3)
		y+=130
	var people:Array=state.get("party",[])
	if not people.is_empty():
		U.text(menu,x,y,"WITH YOU",18,Color(U.GOLD,k),U.wide())
		for m in people.slice(0,6):
			y+=36
			menu.draw_circle(Vector2(x+8,y-7),5,Color("3dffa0"))
			U.text(menu,x+26,y,m.name,22,Color(1,1,1,k),U.bold())
			U.text(menu,x+200,y,m.line,17,Color(U.PALE,0.9*k),null,HORIZONTAL_ALIGNMENT_LEFT,220)
