extends Control
# Create a fighter. Everything here only edits a wardrobe look, see
# wardrobe.gd; the fighter in the ring is rebuilt as you go.
const U=preload("ui.gd")
const W=preload("wardrobe.gd")
const R=preload("roster.gd")
const Model=preload("model.gd")
const TABS := ["PROFILE","SKILLS","BODY","FACE","HAIR","EXTRAS","KIT","GLOVES & BOOTS"]
const GROUP := [6,7,0,1,2,3,4,5]      # wardrobe group shown under each tab
# Camera for each tab: distance, height it looks at.
const VIEW := [[3.5,1.02],[3.5,1.02],[3.5,1.02],[1.5,1.6],[1.75,1.6],[1.6,1.55],[3.1,0.95],[2.75,0.72]]
const KEYS := 10
var menu
var scene
var slot:=0                 # which of R.own()
var back_to:=Callable()     # the page that sent us here, or the main menu
var sure:=false
var tab:=0
var row:=0
var look:=[]
var called:=""
var typing:=false
var key_at:=0
var turn:=0.0
var spin:=0.0
var dragging:=false
var dirty:=false
var zoom:=3.5
var aim:=1.02
var spots:=[]
var ready_x:=true
var ready_y:=true
var undo:=[]
var fits:=[]                # the look with only what is really theirs

func _ready():
	menu=get_parent()
	scene=menu.scene
	mouse_filter=MOUSE_FILTER_IGNORE
	set_anchors_preset(PRESET_FULL_RECT)
	hide()

# The fighter on the table, as a roster index.
func me() -> int:
	return R.own()[clampi(slot,0,R.own().size()-1)]

func open(index:=-1):
	if index>=0: slot=maxi(0,R.own().find(index))
	tab=0
	row=0
	typing=false
	turn=0.0
	spin=0.0
	show()
	load_slot(slot)
	scene.set_venue(0)
	scene.b.visible=false
	menu.queue_redraw()

func load_slot(which:int):
	slot=posmod(which,R.own().size())
	sure=false
	var who:=R.custom(me())
	look=who.look.duplicate()
	fits=look.duplicate()
	called=who.name
	undo.clear()
	wear()

func wear():
	dirty=false
	for i in look.size():
		if waits(i)=="": fits[i]=look[i]
	var old:Dictionary=R.custom(me())
	if old.look!=look: Model.forget(R.look(me()),old.look)
	R.made[me()]=W.fighter(called,look)
	R.dress(scene.a.get_child(0),me())
	R.apply(scene.a,me())
	queue_redraw()

# What has not been won can be tried on, and comes off again on the way out.
func waits(i:int) -> String:
	return W.needs(i,look[i],scene.circuit.trophies)

func settle():
	for i in look.size():
		if waits(i)!="": look[i]=fits[i] if W.needs(i,fits[i],scene.circuit.trophies)=="" else 0

func close():
	settle()
	if called.strip_edges()=="": called="ROOKIE"
	wear()
	scene.circuit.store_record()
	scene.faces.want([me()])
	var who:=me()
	hide()
	if back_to.is_valid():
		var there:=back_to
		back_to=Callable()
		scene.b.visible=true
		there.call(who)
	else: scene.main_menu()

func keep():
	settle()
	if called.strip_edges()=="": called="ROOKIE"
	wear()
	scene.circuit.store_record()
	scene.faces.want([me()])

# Somebody new, straight on the table.
func recruit():
	keep()
	var index:=R.sign_up()
	if index<0: return
	load_slot(R.own().find(index))
	scene.fx.play_clip("step",-12,1.0)

func drop():
	if me()<R.MADE: return
	if not sure:
		sure=true
		return
	var index:=me()
	var c=scene.circuit
	Model.forget(R.look(index),R.made[index].look)
	R.let_go(index)
	for i in 2:
		if c.picks[i]==index: c.picks[i]=i
	if c.hero==index: c.hero=0
	c.store_record()
	row=0
	load_slot(slot-1)

# [kind, wardrobe index or ""]
func rows() -> Array:
	var out:=[]
	if tab==0: out=[["slot",-1],["name",-1]]
	for i in W.OPTIONS.size():
		if W.OPTIONS[i][1]==GROUP[tab]: out.append(["option",i])
	if tab==0:
		out+=[["shuffle",-1],["new",-1]]
		if me()>=R.MADE: out.append(["drop",-1])
		out.append(["done",-1])
	return out

func change(delta:int):
	var r:Array=rows()[row]
	match r[0]:
		"slot":
			keep()
			load_slot(slot+delta)
		"option":
			undo=look.duplicate()
			look[r[1]]=posmod(look[r[1]]+delta,W.choices(r[1]))
			dirty=true
		_: return
	menu.tick(-14)
	queue_redraw()

func set_option(i:int,value:int):
	look[i]=value
	dirty=true
	menu.tick(-14)
	queue_redraw()

func accept():
	match rows()[row][0]:
		"slot","option": change(1)
		"name":
			typing=true
			key_at=0
		"shuffle": shuffle()
		"new": recruit()
		"drop": drop()
		"done": close()
	queue_redraw()

func shuffle():
	undo=look.duplicate()
	look=W.shuffle(look)
	dirty=true
	scene.fx.play_clip("step",-14,1.1)
	queue_redraw()

func to_tab(next:int):
	tab=posmod(next,TABS.size())
	row=0
	menu.tick(-12)
	queue_redraw()

func step_row(delta:int):
	row=posmod(row+delta,rows().size())
	sure=false
	menu.tick(-16)
	queue_redraw()

# ---- Name entry ------------------------------------------------------------

func add(letter:String):
	if called.length()<W.NAME_MAX and letter in W.LETTERS: called+=letter
	queue_redraw()

func press_key():
	if key_at<W.LETTERS.length(): add(W.LETTERS[key_at])
	elif key_at==W.LETTERS.length(): called=called.left(-1)
	else: done_typing()
	menu.tick(-14)
	queue_redraw()

func done_typing():
	typing=false
	called=W.clean_name(called)
	if called=="": called="ROOKIE"
	wear()

func move_key(way:Vector2i):
	var last:int=W.LETTERS.length()+1
	if way.x: key_at=posmod(key_at+way.x,last+1)
	if way.y:
		if key_at>=40: key_at=(0 if way.y>0 else 30)+(2 if key_at==40 else 7)
		else:
			key_at+=way.y*KEYS
			if key_at<0 or key_at>=40: key_at=40+int(posmod(key_at,KEYS)>4)
	menu.tick(-18)
	queue_redraw()

# ---- Input -----------------------------------------------------------------

func handle(e):
	if e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT:
		if not e.pressed:
			dragging=false
			return
		for i in range(spots.size()-1,-1,-1):
			if spots[i][0].has_point(e.position):
				spots[i][1].call()
				return
		dragging=e.position.x>640
		return
	if e is InputEventMouseMotion:
		if dragging: turn+=e.relative.x*0.011
		return
	if e is InputEventJoypadMotion:
		if e.axis==JOY_AXIS_RIGHT_X: spin=e.axis_value if absf(e.axis_value)>0.2 else 0.0
		elif e.axis==JOY_AXIS_LEFT_X:
			if absf(e.axis_value)<0.35: ready_x=true
			elif ready_x and absf(e.axis_value)>0.69:
				ready_x=false
				go(Vector2i(signi(roundi(e.axis_value)),0))
		elif e.axis==JOY_AXIS_LEFT_Y:
			if absf(e.axis_value)<0.35: ready_y=true
			elif ready_y and absf(e.axis_value)>0.69:
				ready_y=false
				go(Vector2i(0,signi(roundi(e.axis_value))))
		return
	if not e.is_pressed(): return
	var key:int=e.keycode if e is InputEventKey else -1
	var button:int=e.button_index if e is InputEventJoypadButton else -1
	if e is InputEventKey and e.echo and key not in [KEY_LEFT,KEY_RIGHT,KEY_UP,KEY_DOWN]: return
	if key==KEY_LEFT or button==JOY_BUTTON_DPAD_LEFT: go(Vector2i.LEFT)
	elif key==KEY_RIGHT or button==JOY_BUTTON_DPAD_RIGHT: go(Vector2i.RIGHT)
	elif key==KEY_UP or button==JOY_BUTTON_DPAD_UP: go(Vector2i.UP)
	elif key==KEY_DOWN or button==JOY_BUTTON_DPAD_DOWN: go(Vector2i.DOWN)
	elif typing:
		if key in [KEY_ENTER,KEY_KP_ENTER,KEY_ESCAPE] or button in [JOY_BUTTON_START,JOY_BUTTON_Y]: done_typing()
		elif key==KEY_BACKSPACE or button==JOY_BUTTON_X or button==JOY_BUTTON_B:
			called=called.left(-1)
			queue_redraw()
		elif button==JOY_BUTTON_A: press_key()
		elif e is InputEventKey and e.unicode>0: add(String.chr(e.unicode).to_upper())
	elif key in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE] or button==JOY_BUTTON_A: accept()
	elif key in [KEY_ESCAPE,KEY_BACKSPACE] or button in [JOY_BUTTON_B,JOY_BUTTON_START]: close()
	elif key==KEY_Q or button==JOY_BUTTON_LEFT_SHOULDER: to_tab(tab-1)
	elif key==KEY_E or button==JOY_BUTTON_RIGHT_SHOULDER: to_tab(tab+1)
	elif key==KEY_X or button==JOY_BUTTON_X: shuffle()
	elif (key==KEY_Y or button==JOY_BUTTON_Y) and not undo.is_empty():
		var now:=look.duplicate()
		look=undo
		undo=now
		dirty=true
		queue_redraw()

func go(way:Vector2i):
	if typing: move_key(way)
	elif way.x: change(way.x)
	else: step_row(way.y)

func _process(delta:float):
	if not visible: return
	if dirty: wear()
	turn+=spin*delta*3.2

# The ring asks for this instead of its own menu camera.
func film(cam:Camera3D,f):
	f.position=Vector3.ZERO
	f.rotation.y=-turn
	f.guard_pose=0.0
	f.cover=0.0
	f.get_child(0).plant(f)
	zoom=lerpf(zoom,VIEW[tab][0],0.12)
	aim=lerpf(aim,VIEW[tab][1],0.12)
	cam.fov=34
	# Left third belongs to the panel, so the fighter stands right of centre.
	var eye:=Vector3(zoom*0.94,aim+0.03,zoom*0.34)
	var side:=(Vector3(0,aim,0)-eye).cross(Vector3.UP).normalized()
	cam.position=eye
	cam.look_at(Vector3(0,aim,0)-side*zoom*0.235)

# ---- Drawing ---------------------------------------------------------------

func spot(r:Rect2,act:Callable):
	spots.append([r,act])

func pick_row(i:int,act:=0):
	if row!=i: sure=false
	row=i
	if act: change(act)
	else: accept()

func _draw():
	spots.clear()
	U.scrim(self,Rect2(0,0,560,800),Color(U.NIGHT,0.95),Color(U.NIGHT,0.88))
	U.scrim(self,Rect2(560,0,200,800),Color(U.NIGHT,0.88),Color(U.NIGHT,0))
	draw_rect(Rect2(56,34,34,4),U.GOLD)
	U.text(self,102,43,"CREATE A FIGHTER",17,U.GOLD,U.wide())
	U.title(self,54,104,called if called!="" else "_",64,Color.WHITE,540)
	var x:=56.0
	for i in TABS.size():
		var w:=U.width(TABS[i],18,U.bold())
		U.text(self,x,142,TABS[i],18,Color.WHITE if i==tab else U.DIM,U.bold())
		if i==tab: U.slab(self,Rect2(x,150,w,4),U.GOLD,0.4)
		spot(Rect2(x-8,120,w+16,40),to_tab.bind(i))
		x+=w+20
	if typing:
		draw_keys()
		return
	var all:=rows()
	var h:=minf(62.0,560.0/all.size())
	for i in all.size():
		var y:=176+i*h
		var sel:=i==row
		var here:=Rect2(48,y,560,h-8)
		if sel:
			U.slab_fade(self,here,Color(U.GOLD,0.2),Color(U.GOLD,0.05),0.2)
			U.slab(self,Rect2(38,y,5,h-8),U.GOLD,0.2)
		var kind:String=all[i][0]
		var ink:=Color.WHITE if sel else Color(1,1,1,0.75)
		var name_text:String={"slot":"YOUR FIGHTERS","name":"NAME","shuffle":"SHUFFLE THE LOOK","new":"MAKE ANOTHER ONE","drop":"REALLY LET THEM GO?" if sure else "LET THEM GO","done":"SAVE AND LEAVE"}.get(kind,"")
		if kind=="option": name_text=W.OPTIONS[all[i][1]][0]
		U.text(self,68,y+35,name_text,24,ink,U.display() if kind!="option" else U.bold())
		spot(here,pick_row.bind(i))
		if kind=="name": U.text(self,300,y+35,called+"     (change)",22,U.GOLD,U.bold())
		if kind not in ["slot","option"]: continue
		var value:="%d OF %d"%[slot+1,R.own().size()] if kind=="slot" else W.word(all[i][1],look[all[i][1]])
		var tone=null if kind=="slot" else W.swatch(all[i][1],look[all[i][1]])
		var lock:="" if kind=="slot" else waits(all[i][1])
		if lock!="":
			U.text(self,300,y+26,value,U.fit(value,230,21,U.bold()),U.DIM if not sel else U.PALE,U.bold(),HORIZONTAL_ALIGNMENT_CENTER,260)
			var how:="WIN  "+String(preload("trophies.gd").about(lock).get("name","")).to_upper()
			U.text(self,300,y+44,how,U.fit(how,250,14,U.bold()),U.GOLD,U.bold(),HORIZONTAL_ALIGNMENT_CENTER,260)
		elif tone==null:
			U.text(self,300,y+35,value,U.fit(value,250,23,U.bold()),U.GOLD if sel else U.PALE,U.bold(),HORIZONTAL_ALIGNMENT_CENTER,260)
		else: swatches(all[i][1],y,sel)
		if sel and lock!="": padlock(lock)
		if sel or tone==null:
			U.chevron(self,Vector2(290,y+27),-1,U.GOLD if sel else U.DIM)
			U.chevron(self,Vector2(572,y+27),1,U.GOLD if sel else U.DIM)
		spot(Rect2(264,y,50,h-8),pick_row.bind(i,-1))
		spot(Rect2(548,y,60,h-8),pick_row.bind(i,1))
		if tone!=null: swatch_spots(all[i][1],y)
	var plan:=R.card(me())
	if tab<2:
		U.veil(self,Rect2(0,500,1280,300),Color(U.NIGHT,0),Color(U.NIGHT,0.9))
		U.text(self,900,586,plan.style.to_upper(),18,U.GOLD,U.wide(),HORIZONTAL_ALIGNMENT_RIGHT,324)
		for i in 4:
			U.text(self,918,618+i*28,R.STAT_NAMES[i],15,U.PALE,U.bold())
			U.pips(self,1040,608+i*28,plan.pips[i],Color(plan.ink).lightened(0.15),32,10)
	U.footer(self,[["move","Change"],["tabs","Section"],["turn","Turn"],["alt","Shuffle"],["top","Undo"],["back","Save"]])

# Which trophy opens the piece that is being tried on.
func padlock(id:String):
	var t:Dictionary=preload("trophies.gd").about(id)
	U.slab(self,Rect2(690,664,534,76),Color(U.NIGHT,0.9),0.1)
	var c:=Vector2(728,706)
	draw_arc(c+Vector2(0,-8),9,PI,TAU,16,U.GOLD,3.5,true)
	draw_rect(Rect2(c-Vector2(13,8),Vector2(26,21)),U.GOLD)
	U.text(self,760,696,"JUST TRYING IT ON   /   TROPHY  "+String(t.get("name","")).to_upper(),17,U.GOLD,U.bold())
	U.text(self,760,722,String(t.get("how","")),19,Color.WHITE)

# The colours themselves, in a line. Every one can be tapped.
func cell(i:int,k:int,y:float) -> Rect2:
	var n:=W.choices(i)
	var w:=minf(38.0,250.0/n)
	return Rect2(306+(250.0-w*n)/2+k*w,y+(12 if n>10 else 9),w-2,30 if n>10 else 36)

func swatches(i:int,y:float,sel:bool):
	for k in W.choices(i):
		var r:=cell(i,k,y)
		var on:bool=look[i]==k
		draw_rect(r.grow(0) if not on else r.grow_individual(1,5,1,5),W.swatch(i,k))
		if on: draw_rect(r.grow_individual(3,7,3,7),Color.WHITE if sel else U.PALE,false,2.5)

func swatch_spots(i:int,y:float):
	for k in W.choices(i): spot(cell(i,k,y).grow_individual(0,8,2,8),set_option.bind(i,k))

func press_at(i:int):
	key_at=i
	press_key()

func draw_keys():
	U.text(self,58,204,"NAME YOUR FIGHTER",18,U.GOLD,U.wide())
	U.text(self,58,232,"Up to %d letters. You can type on a keyboard too."%W.NAME_MAX,18,U.PALE)
	for i in W.LETTERS.length()+2:
		var r:=Rect2(56+(i%KEYS)*55,262+(i/KEYS)*62,49,54)
		var s:=W.LETTERS[i] if i<40 else ("DELETE" if i==40 else "DONE")
		if i>=40: r=Rect2(56+(i-40)*276,262+4*62,268,54)
		if s==" ": s="SPACE"
		var on:=i==key_at
		draw_rect(r,U.GOLD if on else Color(1,1,1,0.09))
		U.text(self,r.position.x,r.position.y+36,s,24 if s.length()<4 else (15 if s=="SPACE" else 21),U.NIGHT if on else Color.WHITE,U.bold(),HORIZONTAL_ALIGNMENT_CENTER,r.size.x)
		spot(r,press_at.bind(i))
	U.footer(self,[["ok","Type"],["back","Delete"],["top","Done"]])
