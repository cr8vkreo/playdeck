extends RefCounted

# Last Bell. The opponent index is shared by the story, the exhibition
# picker, the model builder and the corner's scouting report.
const Trophies=preload("trophies.gd")
const E=preload("edition.gd")
const F=preload("fighter.gd")
const Wardrobe=preload("wardrobe.gd")
static var Roster=load("res://roster.gd")
const SPEEDS=[50,60,70,80,90,100]
const NAMES=["FUSE","KITE","OX","VESPER","SWITCH","CROWN"]
const FULL=["MACK DOYLE","ELI SOTO","DANTE HOLT","LEON VALE","REN ITO","AMOS REED"]
const STYLE=["Pressure fighter","Outside boxer","Body puncher","Counterpuncher","Combination fighter","City champion"]
const INK=["cf2422","19bca0","f38b2c","a574e8","e0e6eb","efb83e"]
const PLACE=["WARD NINE GYM","PIER 14","THE FOUNDRY","NORTH HALL","STATION EAST","CIVIC ARENA"]
const TITLE=["The spare key","On the ropes","Night shift","The old corner","A seat for two","Last bell"]
const STORY=[
"Coach left you the keys to Ward Nine and six weeks of unpaid rent. Mack, your old sparring partner, has a way into the city tournament. One problem. He wants the same spot.",
"Mack rides with you to the docks. The purse here will keep the lights on for a week. Across the ring, Eli Soto is already moving. The boards squeak twice before every jab.",
"The night crew have pooled their overtime to back Dante Holt. You used to work that line. When your name comes over the speakers, half the floor starts banging on the rails.",
"Leon Vale once held the pads for both you and Amos Reed. Tonight he brings out Coach’s old towel. ‘You still drop that right when you get tired, Brass.’",
"Two tickets for the final are taped inside your locker. One has your name on it. The other says Coach. Ren Ito is the last man between you and a chance to use them.",
"Amos left Ward Nine with a title belt. You stayed to teach the kids. Now your old teammate waits under the house lights. On the empty seat beside Mack sits Coach’s towel."
]
const AFTER=[
"Mack hands you the entry pass. ‘I’m driving. You never could park at the pier.’",
"The first check clears. Back at the gym the old neon sign flickers on, one letter at a time.",
"A steel lunch tin comes down from the stands. Inside are twenty folded bills and a note. ‘Buy the kids some gloves.’",
"Vale throws you the towel. ‘He taught you both the same jab. You learned to wait.’",
"Ito signs the second ticket. ‘Make him fight you in the middle.’ Mack slips it into his coat.",
"Amos helps you buckle the belt. At dawn the rent is paid, the doors are open and two former rivals are holding pads for a line of kids. Mack finally gets his own key."
]
const TIP=["Double the jab. Catch his right hook on your left glove.","Cut off his retreat. Step in as the second jab comes back.","Protect the ribs. Step back before the rising right.","Draw his reply with a single jab and catch the hook.","Cover through the burst. He pauses after the uppercut.","Watch the first shot. Reed changes his finish every exchange."]
const GOAL=["Land 4 jabs","Land 3 body shots","Land 2 uppercuts","Land a counter","Land 2 power shots","Win by knockout"]
const STAT=["Landed","Blocked","Counters","Body shots","Jabs","Uppercuts","Power hits","Pump blocks"]
const SAVE="user://last_bell_v1.cfg"
# Story opponents start out beatable and grow into the final. Each row is
# stamina recovery, punch power, chin, and the share of openings he lets go.
const LEVEL=[[0.26,0.76,0.95,0.34],[0.48,0.82,0.97,0.28],[0.62,0.84,0.99,0.23],[0.67,0.90,1.0,0.18],[0.68,0.85,0.98,0.17],[0.74,0.88,1.0,0.13]]
# Brass gets his wind back a little quicker than he used to.
const OWN_ENGINE:=1.2
const CPU_ENGINE:=0.78
const CPU_POWER:=0.82
# A computer fighter out of breath drops his work rate until he has it back.
const SPENT:=22.0
const RESTED:=52.0
var winded:=false

func handicap(player,rival_fighter):
	var row:Array=LEVEL[chapter]
	player.engine*=OWN_ENGINE
	rival_fighter.engine=row[0]
	rival_fighter.power_rating=row[1]
	rival_fighter.chin=row[2]

# Whether he passes on this opening. Same fight, same answer.
func lets_go(n:int) -> bool:
	return chapter>=0 and fposmod(n*0.61803,1.0)<LEVEL[chapter][3]

func catching_breath(f) -> bool:
	if f.gas<SPENT: winded=true
	elif f.gas>RESTED: winded=false
	return winded

var path:=SAVE
var speed:=100
# Roster picks for each corner.
var picks:=[0,1]
# Who the player takes through Last Bell, and where exhibition bouts are held.
var hero:=0
var arena:=2
# How the punches flow: 0 boxing, 1 the same without tiring, 2 brawl.
var feel:=0
# Picture look: 0 clean, 1 old console, 2 tape.
var look:=0
# Background music on (1) or off (0).
var music:=1
var cleared:=0
var badges:=0
var wins:=0
var losses:=0
var draws:=0
var kos:=0
var lifetime_hits:=0
var fastest:=0
var selected:=0
var chapter:=-1
var rival:=0
var completed:=false
var valid_save:=true
var online_wins:=0
var trophies:=[]            # won so far, see trophies.gd
var fresh:=[]               # won in the fight that just ended
var result:=0
var knockout:=false
var medal:=false
var elapsed:=0
var stats:=[]
var thrown:=[0,0]

# Ringside I, City Gloves, became part of this game. The launcher leaves its
# save here once: the record is added to ours, made fighters move in.
const CITY="user://city_gloves.cfg"
var moved_in:=false
func move_in(file:=CITY):
	if moved_in or not valid_save or not FileAccess.file_exists(file): return
	var cfg:=ConfigFile.new()
	moved_in=true
	if cfg.load(file)!=OK: return
	for key in ["wins","losses","draws","kos","lifetime_hits"]:
		var v=cfg.get_value("career",key,0)
		if v is int and v>0: set(key,get(key)+mini(v,1000000))
	var v=cfg.get_value("career","cleared",0)
	if v is int: cleared=maxi(cleared,clampi(v,0,6))
	v=cfg.get_value("career","badges",0)
	if v is int: badges|=v&63
	v=cfg.get_value("career","fastest",0)
	if v is int and v>0 and (fastest==0 or v<fastest): fastest=v
	var past=cfg.get_value("career","fighters",{})
	if past is Dictionary:
		for called in past:
			var row=past[called]
			if not (called is String and row is Array and row.size()==4 and row.all(func(n): return n is int and n>=0)): continue
			var ours:Array=Roster.career.get(called,[0,0,0,0]).duplicate()
			for i in 4: ours[i]+=row[i]
			Roster.career[called]=ours
	for i in 2:
		if not cfg.has_section_key("locker","fighter%d"%i): continue
		var who=Wardrobe.accept(cfg.get_value("locker","fighter%d"%i))
		if who==null or Roster.own().any(func(n): return Roster.made.has(n) and Roster.made[n]==who): continue
		if Roster.made.has(Roster.CUSTOM+i): Roster.sign_up(who)
		else: Roster.made[Roster.CUSTOM+i]=who
	Trophies.add(self,Trophies.by_record(self))
	store_record()

func restore():
	read_record()
	if path==SAVE: move_in()

func read_record():
	if path=="" or not (FileAccess.file_exists(path) or FileAccess.file_exists(path+".bak")): return
	var cfg:=ConfigFile.new()
	# The spare takes over when the save itself was damaged.
	if not FileAccess.file_exists(path) or cfg.load(path)!=OK:
		cfg.clear()
		if not FileAccess.file_exists(path+".bak") or cfg.load(path+".bak")!=OK:
			valid_save=false
			return
	for key in ["speed","music","cleared","badges","wins","losses","draws","kos","lifetime_hits","fastest","selected","hero","arena","feel","look","online_wins"]:
		var v=cfg.get_value("career",key,get(key))
		if typeof(v)==TYPE_INT and v>=0: set(key,v)
	# Full speed is the default. Saves from when it was 75 and then 90 move
	# over once; whatever is picked in the menu after that stays.
	var marker=cfg.get_value("career","pace_v",0)
	if (marker!=1 and marker!=2 and speed==75) or (marker!=2 and speed==90): speed=100
	for i in 2:
		var who=Wardrobe.accept(cfg.get_value("locker","fighter%d"%i) if cfg.has_section_key("locker","fighter%d"%i) else null)
		if who: Roster.made[Roster.CUSTOM+i]=who
	var more=cfg.get_value("locker","more",{})
	if more is Dictionary:
		for index in more:
			var who=Wardrobe.accept(more[index])
			if who and index is int and index>=Roster.MADE and Roster.made.size()<Roster.MOST+4: Roster.made[index]=who
	for i in 2:
		var p=cfg.get_value("career","pick%d"%i,picks[i])
		if typeof(p)==TYPE_INT and Roster.exists(p): picks[i]=p
	moved_in=bool(cfg.get_value("career","moved_in",false))
	var past=cfg.get_value("career","fighters",{})
	if past is Dictionary:
		for called in past:
			var row=past[called]
			if called is String and row is Array and row.size()==4 and row.all(func(n): return n is int and n>=0): Roster.career[called]=row
	var held=cfg.get_value("career","trophies",[])
	if held is Array:
		for id in held:
			if id is String and id not in trophies and not Trophies.about(id).is_empty(): trophies.append(id)
	cleared=mini(6,cleared)
	if not Roster.exists(hero) or Roster.locked(hero,self): hero=0
	arena=clampi(arena,0,preload("venue.gd").NAMES.size()-1)
	selected=mini(5,selected)
	feel=mini(2,feel)
	look=mini(2,look)
	Trophies.add(self,Trophies.by_record(self))
	if speed not in SPEEDS: speed=clampi(roundi(speed/10.0+0.01)*10,50,100)

func store_record():
	if path=="" or not valid_save: return
	var cfg:=ConfigFile.new()
	for key in ["speed","music","cleared","badges","wins","losses","draws","kos","lifetime_hits","fastest","selected","hero","arena","feel","look","online_wins"]:
		cfg.set_value("career",key,get(key))
	cfg.set_value("career","fighters",Roster.career)
	cfg.set_value("career","trophies",trophies)
	cfg.set_value("career","pace_v",2)
	cfg.set_value("career","moved_in",moved_in)
	for i in 2:
		cfg.set_value("career","pick%d"%i,picks[i])
		if Roster.made.has(Roster.CUSTOM+i): cfg.set_value("locker","fighter%d"%i,Roster.made[Roster.CUSTOM+i])
	var more:={}
	for index in Roster.own():
		if index>=Roster.MADE: more[index]=Roster.made[index]
	if not more.is_empty(): cfg.set_value("locker","more",more)
	# Finished first, then swapped in, so a power cut never leaves half a save.
	valid_save=cfg.save(path+".new")==OK
	if not valid_save: return
	if FileAccess.file_exists(path): DirAccess.rename_absolute(path,path+".bak")
	valid_save=DirAccess.rename_absolute(path+".new",path)==OK

func reset():
	completed=false
	result=0
	medal=false
	knockout=false
	winded=false
	fresh=[]
	stats=[[0,0,0,0,0,0,0,0],[0,0,0,0,0,0,0,0]]
	thrown=[0,0]

func impact(i:int,attacker,victim):
	if victim.defended():
		stats[1-i][1]+=1
		if victim.event in ["PARRY","PUMP"]: stats[1-i][7]+=1
		return
	stats[i][0]+=1
	if victim.event=="COUNTER": stats[i][2]+=1
	if attacker.body: stats[i][3]+=1
	if attacker.kind==0: stats[i][4]+=1
	if attacker.kind in [4,5]: stats[i][5]+=1
	if attacker.power: stats[i][6]+=1

func goal(id:int) -> bool:
	var row=stats[0]
	return [row[4]>=4,row[3]>=3,row[5]>=2,row[2]>=1,row[6]>=2,knockout and result==1][id]

func finalize(scene):
	if completed: return
	completed=true
	elapsed=scene.frame
	knockout=scene.bare or minf(scene.a.hp,scene.b.hp)<=0
	if scene.bare:
		result=int(scene.a.finish!="")-int(scene.b.finish!="")
	elif not knockout and scene.round_scores.size()==E.ROUNDS:
		result=signi(scene.cards[0]-scene.cards[1])
	else:
		result=signi(int(scene.a.hp>scene.b.hp)-int(scene.b.hp>scene.a.hp))
	# Local matches have a scorecard, but only solo wins count on the record.
	if scene.mode!=0: return
	lifetime_hits+=stats[0][0]
	if result==1:
		wins+=1
		if knockout:
			kos+=1
			if fastest==0 or elapsed<fastest: fastest=elapsed
		if chapter>=0:
			cleared=maxi(cleared,chapter+1)
			medal=goal(chapter)
			if medal: badges|=1<<chapter
	elif result<0: losses+=1
	else: draws+=1
	# And on the record of whoever was in the ring.
	var called:String=Roster.card_name(scene.who[0])
	var row:Array=Roster.career.get(called,[0,0,0,0]).duplicate()
	row[[2,0,1][result]]+=1
	if result==1 and knockout: row[3]+=1
	Roster.career[called]=row
	reward(scene,Trophies.by_fight(self,scene))

func reward(scene,won:Array):
	fresh=Trophies.add(self,won+Trophies.by_record(self))
	store_record()
	Trophies.tell(scene)

# An online fight is over and both sides agree on it.
func online_over(scene,side:int):
	if result!=(1 if side==0 else -1): return
	online_wins+=1
	reward(scene,[])

static func clock(ticks:int) -> String:
	return "%d:%02d"%[ticks/3600,(ticks/60)%60]

# Each corner uses a different cycle, preferred range, defensive habit
# and set of combinations. Entries are [time, punch, modifiers].
const PATTERNS=[
	[[34,0,0],[56,3,0],[111,2,1],[142,1,0]],
	[[24,0,0],[41,0,0],[58,1,0],[119,0,0],[138,1,4]],
	[[29,2,1],[54,3,1],[88,5,4],[144,1,1]],
	[[36,0,0],[66,2,4],[122,1,0],[148,4,0]],
	[[25,0,0],[40,0,0],[57,5,0],[106,1,0],[128,2,0],[151,5,4]],
	[[22,0,0],[39,1,1],[63,3,4],[103,0,0],[119,0,0],[136,5,4]]]
func corner(scene,dir:Vector3,dist:float):
	var id:=rival
	var f=scene.b
	var period:int=[225,196,210,188,182,171][id]
	var t:int=scene.frame%period
	var lap:int=scene.frame/period
	var lateral:=dir.cross(Vector3.UP)*(1 if lap%2 else -1)
	var near:float=[0.94,1.04,0.81,0.94,0.87,0.93][id]
	if catching_breath(f):
		# Backing off, gloves dropping every other breath. That is the opening.
		return [lateral*0.36-dir*0.40,-1,F.BLOCK if t%84<38 else 0]
	if dist>near+0.21: return [dir*0.96,-1,0]
	if id in [3,5] and scene.a.tick>=3 and not scene.a.spent and f.tick<0 and (lap+scene.frame-scene.a.tick)%5!=0:
		var flag:=F.BLOCK
		return [Vector3.ZERO,-1,flag]
	for entry in PATTERNS[id]:
		if entry[0]!=t: continue
		if lets_go(lap*7+t): return [lateral*0.3,-1,0]
		var shot:int=entry[1]
		if id==5 and t in [63,136]: shot=[3,4,2,5][(lap+int(t==136))%4]
		return [dir*0.52 if dist>near else Vector3.ZERO,shot,entry[2]]
	if t>period-23: return [lateral*0.57-dir*0.36,-1,F.BLOCK]
	if id==1 and t in range(73,95): return [-dir*0.61+lateral*0.38,-1,0]
	if id==3 and t==86: return [Vector3.ZERO,-1,F.ROLL_LEFT]
	if dist>near: return [dir*0.63,-1,0]
	if t<17 or (t>=81 and t<99 and id!=2): return [lateral*0.42,-1,F.BLOCK]
	return [lateral*0.19,-1,0]
