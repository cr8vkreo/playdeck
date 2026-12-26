extends Control
const Rules=preload("rules.gd")
const INK:=Color("09131f")
const PAPER:=Color("fff2d9")
const ICE:=Color("9ec5ce")
const AMBER:=Color("ffb254")
const HOT:=Color("ff604a")
const GREEN:=Color("83efcf")
const GLASS:=Color("07101ee6")
const MID:=Vector2(640,360)
var game
var bold:=FontVariation.new()
var normal: Font
var gradient:=GradientTexture2D.new()
var touch_keys:=[Vector2(54,595),Vector2(196,595),Vector2(125,536),Vector2(125,657),Vector2(1073,640),Vector2(1192,598),Vector2(1072,539),Vector2(959,640),Vector2(1230,50)]

func _ready():
	normal=ThemeDB.fallback_font
	bold.base_font=normal
	bold.variation_embolden=0.85
	gradient.gradient=Gradient.new()
	gradient.gradient.offsets=PackedFloat32Array([0,0.39,0.74,1])
	gradient.gradient.colors=PackedColorArray([Color("05101bff"),Color("09121fed"),Color("0e142433"),Color("0a112000")])
	gradient.width=512
	gradient.height=2
	gradient.fill_from=Vector2.ZERO
	gradient.fill_to=Vector2(1,0)

func factor() -> float: return minf(size.x/1280.0,size.y/720.0)
func offset() -> Vector2: return size*0.5-MID*factor()
func at(p: Vector2) -> Vector2: return offset()+p*factor()
func local(p: Vector2) -> Vector2: return (p-offset())/maxf(0.001,factor())
func bar(x: float,y: float,w: float,h: float,c: Color): draw_rect(Rect2(x,y,w,h),c)
func stroke(a: Vector2,b: Vector2,col: Color,w:=1.0): draw_line(a,b,col,w,true)
func label(s: String,x: float,y: float,px: int,c:=PAPER,fat:=false,align:=0):
	var f: Font=bold if fat else normal
	var a:=x-f.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x*align*0.5
	draw_string(f,Vector2(roundf(a),roundf(y)),s,HORIZONTAL_ALIGNMENT_LEFT,-1,px,c)
func poly(coords: Array,col: Color):
	var a:=PackedVector2Array()
	for i in range(0,coords.size(),2): a.append(Vector2(coords[i],coords[i+1]))
	draw_colored_polygon(a,col)

func button_rect(i: int) -> Rect2:
	var y:=309
	match game.mode:
		"join": y=421
		"guide": y=594
		"ready","waiting": y=430
		"friends","browse": y=341
	return Rect2(86,y+i*51,420,45)

func touch_action(p: Vector2) -> int:
	for i in touch_keys.size():
		if p.distance_to(touch_keys[i])< (57 if i==5 else 42): return i+1
	return 0

func _draw():
	if not is_instance_valid(game) or size.x<=0: return
	var f:=factor()
	draw_set_transform(offset(),0.0,Vector2(f,f))
	var extra:=size/f-Vector2(1280,720)
	if game.active:
		match_view()
		if game.guide: guide_view()
	else: front()
	if extra.x>0.1:
		bar(-extra.x/2,0,extra.x/2+1,720,INK)
		bar(1279,0,extra.x/2+1,720,INK)
	if extra.y>0.1:
		bar(0,-extra.y/2,1280,extra.y/2+1,INK)
		bar(0,719,1280,extra.y/2+1,INK)

func birds():
	for i in 7:
		var x:=fmod(game.t*21+i*39,1600)-170
		var y:=108+sin(i*13.4)*24+sin(game.t+i)*4
		var b:=sin(game.t*5.5+i)*4
		stroke(Vector2(x-6,y-b),Vector2(x,y+2),INK,1.5)
		stroke(Vector2(x+6,y-b),Vector2(x,y+2),INK,1.5)

func mark(x: float,y: float):
	for i in 3:
		var xx:=x+i*8
		poly([xx,y,xx+5,y,xx+11,y-16,xx+6,y-16],AMBER)
	label("C R 8 V    /    D U E L S",x+41,y-1,14,ICE,true)

func front():
	birds()
	var p:String=game.mode
	draw_texture_rect(gradient,Rect2(0,0,1280,720),false)
	mark(86,71)
	if p=="menu":
		label("LAST",81,164,86,PAPER,true)
		label("LIGHT",81,239,86,AMBER,true)
		label("Find the glint. Leave a decoy. Move.",88,279,19,ICE)
		var center:=Vector2(948,326)
		draw_arc(center,157,0,TAU,120,Color("ffe1ad55"),1.5,true)
		for i in 4:
			var n:=Vector2.RIGHT.rotated(i*PI/2)
			stroke(center+n*140,center+n*174,PAPER,1.5)
		draw_circle(center,2.2,AMBER)
		bar(813,618,385,54,GLASS)
		bar(813,618,4,54,AMBER)
		label("01     /     VESPER QUAY",839,651,18,PAPER,true)
		label("1  v  1",1170,651,17,AMBER,true,2)
	else:
		var names:={"station":"ONLINE","ready":"DUEL ROOM","waiting":"STANDBY","join":"JOIN DUEL","friends":"FRIENDS","browse":"LOBBIES","guide":"FIELD GUIDE"}
		label(names.get(p,""),82,164,56,PAPER,true)
		if p=="guide": guide_lines(86,220)
		elif p=="ready":
			label("VESPER QUAY    /    FIRST TO THREE",88,218,16,AMBER,true)
			label("YOU",88,288,22,PAPER,true)
			label("RIVAL",88,337,22,PAPER,true)
			label("READY" if game.local_ready else "WAITING",501,288,18,GREEN if game.local_ready else ICE,true,2)
			label("READY" if game.rival_ready else "WAITING",501,337,18,GREEN if game.rival_ready else ICE,true,2)
		elif p=="waiting":
			var line:=str(game.message)
			label(line.left(43),86,237,18,PAPER)
			if game.link.hosting:
				label("SHARE A REACHABLE ADDRESS",86,284,14,AMBER,true)
				var n:=0
				for ip in game.link.addresses:
					if ip.contains(":") or ip.begins_with("127.") or ip.begins_with("169.254."): continue
					label(ip,86,320+n*27,19,PAPER,true)
					n+=1
					if n==3: break
				if n==0: label("Use the host's LAN or VPN address.",86,322,17,ICE)
			else: label("Waiting for your opponent",86,300,17,ICE)
		elif p=="join":
			label("Enter the address of the hosting player.",86,234,19,PAPER)
			label("DIRECT CONNECTION    /    UDP 28176",86,280,15,AMBER,true)
		elif p=="station": label("Play through your Station account.",86,242,19,ICE)
		elif p in ["friends","browse"]: label(str(game.message).left(44),86,252,17,AMBER)
	for j in game.options.size():
		var rect:=button_rect(j)
		var selected: bool=j==game.cursor
		draw_rect(rect,AMBER if selected else Color("203147ce"))
		bar(rect.position.x,rect.position.y,3,rect.size.y,Color("fff1b9") if selected else Color("476176"))
		label(str(game.options[j][0]),rect.position.x+19,rect.position.y+30,20,INK if selected else PAPER,true)
		if selected: label("›",rect.end.x-19,rect.position.y+31,25,INK,true,2)
	if p in ["menu","join"] and game.message!="": label(str(game.message).left(49),86,647,16,AMBER)
	label("A   /   ENTER    SELECT          B   /   ESC    BACK",86,689,13,ICE,true)

func guide_lines(x: int,y: int):
	var lines:=[
		["AIM    /    SCOPE    /    FIRE","Mouse or right stick   •   RMB / LT   •   LMB / RT"],
		["CHANGE WINDOW","WASD or D-pad. You disappear in transit."],
		["PLANT A DECOY    /    E or X","Arm once. Your next move leaves a fake glint."],
		["STEADY    /    SHIFT or LB","Hold to settle the scope. Rest to recover."],
		["BREAK THE TIE","Track a rival for 0.42s to score a sighting."],
		["ONE HIT WINS    /    FIRST TO THREE","Most sightings wins at zero. Watch for late glints."]]
	for i in lines.size():
		label(lines[i][0],x,y+60*i,16,AMBER,true)
		label(lines[i][1],x,y+60*i+24,16,PAPER)

func guide_view():
	bar(0,0,1280,720,Color("050c17d9"))
	bar(348,65,584,584,INK)
	label("FIELD GUIDE",396,132,35,PAPER,true)
	label("PAUSED" if game.bot else "DUEL STILL LIVE",882,130,14,AMBER,true,2)
	guide_lines(396,185)
	bar(395,552,230,55,AMBER)
	bar(653,552,230,55,Color("29354c"))
	label("Resume   /   A",510,587,19,INK,true,1)
	label("Leave   /   Q or Y",768,587,19,PAPER,true,1)

func project(pt: Vector2) -> Vector2:
	return local(game.camera.unproject_position(Vector3(pt.x,pt.y,0.81)))

func glint(n: int,peak: bool):
	if n<0: return
	var p:=project(Rules.point(n)+Vector2(0,0.30))
	var s: float=1+game.zoom*1.9
	var col:=Color("fff5bf") if not peak else Color("ffaf66")
	for i in 5: draw_circle(p,(i+1)*s*2.6,Color(1,0.62,0.14,0.10))
	stroke(p-Vector2(18*s,0),p+Vector2(18*s,0),col,1.0)
	stroke(p-Vector2(0,8*s),p+Vector2(0,8*s),col,1.0)
	draw_circle(p,2.6*s,PAPER)

func weapon():
	var k: float=game.kick*26.0
	draw_set_transform(at(Vector2(42+sin(game.t*1.5)*3,87+cos(game.t*2.4)*2-k)),0.0,Vector2.ONE*factor())
	poly([669,536,698,516,880,555,1120,635,1196,730,820,741],Color("0d1220"))
	poly([674,532,691,520,918,575,891,602],Color("273341"))
	poly([688,518,714,508,902,552,893,564],Color("131e2b"))
	poly([716,530,790,533,1056,617,1188,741,967,744,720,572],Color("1f2f3f"))
	poly([737,546,824,568,939,649,936,697,759,588],Color("354557"))
	for i in 7:
		var x:=743+19*i
		stroke(Vector2(x,551+8*i),Vector2(x+7,580+9*i),INK,6)
	poly([822,541,879,509,960,534,1055,584,1074,637,963,691,833,591],INK)
	poly([836,502,871,487,969,517,1059,542,1067,581,888,541],Color("384452"))
	poly([813,485,839,459,956,480,1067,516,1069,612,830,555],Color("192433"))
	poly([810,486,843,462,1014,501,999,522],Color("46505b"))
	for i in 9:
		var x:=830+i*6
		stroke(Vector2(x,475+i),Vector2(x-7,551+i*2),INK,3)
	bar(919,458,47,53,Color("101b27"))
	bar(911,454,62,25,Color("273342"))
	bar(914,466,56,4,AMBER)
	for i in 7: bar(916+i*8,455,2,8,INK)
	var p:=Vector2(1054,579)
	for a in [[104,"101623"],[98,"354250"],[94,"1d2935"],[86,"09131f"],[78,"49515a"],[75,"0c1724"],[67,"182637"],[61,"081422"]]:
		draw_circle(p,a[0],Color(a[1]))
	draw_arc(p,99,3.32,5.21,52,Color("bb8e66"),3,true)
	draw_arc(p,65,3.54,5.71,50,Color("86a8ac"),2,true)
	draw_arc(p,55,3.78,5.64,54,Color("505167"),9,true)
	draw_arc(p,59,0.47,1.71,36,Color("904f47"),3,true)
	for i in 24:
		var n:=Vector2.from_angle(i*PI/12)
		stroke(p+n*89,p+n*96,INK,2)
	poly([1068,704,1137,633,1195,643,1287,717,1290,783,1018,773],Color("172131"))
	draw_set_transform(offset(),0.0,Vector2.ONE*factor())

func glass():
	var p:=MID
	draw_arc(p,601.0,0,TAU,180,Color("040912fa"),582)
	draw_arc(p,304,0,TAU,150,Color("11182599"),10)
	draw_arc(p,310,0,TAU,150,Color("b8a088"),2,true)
	for i in 80:
		var n:=Vector2.from_angle(i*PI/40)
		stroke(p+n*(286 if i%10==0 else (291 if i%5==0 else 299)),p+n*304,Color("fff2dfaa"),1.25)
	for i in 4:
		var n:=Vector2.from_angle(i*PI/2)
		stroke(p+n*9,p+n*291,Color("060b12"),1.9)
		stroke(p+n*162,p+n*288,Color("060b12"),5)
		for k in range(1,8):
			var vv:=n.orthogonal()*(8 if k%2==0 else 4)
			stroke(p+n*k*19-vv,p+n*k*19+vv,INK,2)
	draw_circle(p,3,Color("ff6843"))
	draw_circle(p,1.25,PAPER)
	bar(577,572,126,24,GLASS)
	label("4×    /    OPTIC",640,589,13,PAPER,true,1)

func status(v: Dictionary):
	bar(435,18,410,56,GLASS)
	bar(435,18,4,56,GREEN)
	bar(841,18,4,56,HOT)
	label("YOU",463,52,15,GREEN,true)
	label("RIVAL",818,52,15,HOT,true,2)
	for i in 3:
		bar(512+17*i,40,12,12,GREEN if i<v.wins else Color("435567"))
		bar(722+17*i,40,12,12,HOT if i<v.loss else Color("435567"))
	var secs:=ceili(v.t)
	label("%02d:%02d" % [int(secs/60),secs%60],640,56,26,AMBER if secs<=12 else PAPER,true,1)
	bar(523,75,234,26,GLASS)
	label("R%d     /     SIGHTINGS    %d   –   %d" % [int(v.r),int(v.reads),int(v.other)],640,93,13,ICE,true,1)
	bar(24,23,250,64,GLASS)
	label(Rules.callout(int(v.slot)),42,48,16,PAPER,true)
	for j in 27:
		var x:=42+(j%9)*24
		var y:=58+int(j/9)*7
		bar(x,y,18,4,AMBER if j==int(v.slot) else Color("516277"))
	if v.phase=="hunt":
		var alert: String = "EXPOSED" if v.light>0 else ("LAST LIGHT" if v.t<=12 else "IN COVER" if v.travel>0 else "WATCHING")
		bar(1025,23,167,36,GLASS)
		label(alert,1108,47,15,HOT if v.light>0 else ICE,true,1)
	if not game.touch:
		bar(24,614,300,82,GLASS)
		label("DECOY    /    "+("ARMED" if v.armed else "READY" if v.charge else "USED"),43,641,16,AMBER if v.charge else ICE,true)
		label("BREATH",43,673,14,ICE,true)
		bar(119,664,177,6,Color("405465"))
		bar(119,664,177*v.breath/3,6,GREEN if not v.tired else HOT)
		bar(410,665,460,32,GLASS)
		label("LT  Scope     RT  Shoot     LB  Steady     X  Decoy     +  Move" if game.pad>=0 else "RMB  Scope    LMB  Shoot    Shift  Steady    E  Decoy    WASD  Move",640,686,13,PAPER,true,1)
	else:
		bar(520,661,240,32,GLASS)
		label("BREATH",533,682,14,ICE,true)
		bar(609,674,135,6,Color("405465"))
		bar(609,674,135*v.breath/3,6,GREEN if not v.tired else HOT)
		var labels:=["‹","›","↑","↓","ZOOM","FIRE","DECOY" if v.charge else "USED","HOLD","II"]
		for j in touch_keys.size():
			var sel: bool=j==4 and game.touch_scope or j==7 and game.touch_still or j==6 and v.armed
			var center: Vector2=touch_keys[j]
			var radius:=49 if j==5 else 33 if j!=8 else 21
			draw_circle(center,radius,AMBER if sel else GLASS)
			draw_arc(center,radius,0,TAU,48,HOT if j==5 else ICE,1.4,true)
			label(labels[j],center.x,center.y+(7 if j<4 else 5),22 if j<4 else 14,INK if sel else PAPER,true,1)

func match_view():
	var v: Dictionary=game.view
	if v.phase in ["break","end"]:
		result_view(v)
		return
	if game.zoom<0.4: birds()
	if v.flare>0: glint(int(v.foe),v.flash>0)
	if v.fake: glint(int(v.echo),false)
	if v.seen and v.foe>=0:
		var p:=project(Rules.point(int(v.foe)))
		var off:=Vector2(0,28+game.zoom*64)
		poly([p.x-6,p.y-off.y-8,p.x+6,p.y-off.y-8,p.x,p.y-off.y],AMBER)
	if game.zoom>0.57: glass()
	else:
		weapon()
		var p:=project(game.cross)
		draw_arc(p,10,0,TAU,32,Color("fff4dfbb"),1.3,true)
		draw_circle(p,2,PAPER)
		for i in 4:
			var n:=Vector2.from_angle(i*PI/2)
			stroke(p+n*12,p+n*17,PAPER,1.7)
	if game.danger>0:
		var x: float=clampf(640+(v.tx-Rules.point(v.slot).x)*12,90,1190)
		bar(0,0,1280,720,Color(1.0,0.31,0.11,game.danger*0.13))
		stroke(Vector2(x-30,116),Vector2(x,104),HOT,4)
		stroke(Vector2(x+30,116),Vector2(x,104),HOT,4)
	if v.lock>0: draw_arc(MID,33,-PI/2,-PI/2+TAU*v.lock/Rules.LOCK,48,AMBER,3,true)
	if v.cool>0:
		bar(549,502,182,30,GLASS)
		label("CYCLING    %.1f" % v.cool,640,523,15,PAPER,true,1)
		bar(549,532,182*(1.0-v.cool/Rules.REST),3,AMBER)
	if v.travel>0:
		bar(0,0,1280,720,Color(0.02,0.045,0.075,0.84))
		label("MOVING    /    "+Rules.callout(v.slot),640,362,26,PAPER,true,1)
		bar(500,392,280*(1.0-v.travel),4,AMBER)
	status(v)
	if game.cue_time>0 and v.phase=="hunt":
		bar(466,127,348,34,GLASS)
		label(game.cue,640,149,15,AMBER,true,1)
	if v.phase=="prep":
		bar(424,286,432,144,GLASS)
		label("PICK YOUR WINDOW",640,327,21,AMBER,true,1)
		label("%d" % ceili(v.t),640,387,49,PAPER,true,1)
		label("MOVE NOW    /    RIVAL HIDDEN",640,413,14,ICE,true,1)

func result_view(v: Dictionary):
	draw_rect(Rect2(0,0,1280,720),Color("09132235"))
	draw_texture_rect(gradient,Rect2(0,0,1280,720),false)
	if v.foe>=0:
		var target:=project(Rules.point(int(v.foe)))
		draw_arc(target,146,0,TAU,100,Color("ffd5a692"),1.5,true)
		for i in 4:
			var axis:=Vector2.RIGHT.rotated(i*PI/2)
			stroke(target+axis*133,target+axis*160,AMBER,2.5)
		bar(826,571,288,40,GLASS)
		label("RIVAL     /     "+Rules.callout(int(v.foe)),970,597,16,AMBER,true,1)
	draw_set_transform(at(Vector2(-258,0)),0.0,Vector2.ONE*factor())
	bar(340,221,600,276,GLASS)
	var end: bool=v.phase=="end"
	var word: String=("VICTORY" if v.result==1 else "DEFEAT") if end else ("ROUND WON" if v.result==1 else "ROUND LOST" if v.result==-1 else "DRAW")
	label(word,640,309,49,GREEN if v.result==1 else AMBER,true,1)
	label("%s    /    %d   –   %d" % [v.why,int(v.wins),int(v.loss)],640,358,22,PAPER,true,1)
	if end:
		bar(393,407,235,55,AMBER)
		bar(652,407,235,55,Color("29354c"))
		label("Rematch   /   A",510,442,18,INK,true,1)
		label("Leave   /   B",768,442,18,PAPER,true,1)
	else: label("NEXT ROUND IN %d" % ceili(v.t),640,443,17,ICE,true,1)
	draw_set_transform(offset(),0.0,Vector2.ONE*factor())
