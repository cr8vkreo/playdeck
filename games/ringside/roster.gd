extends RefCounted
# The roster. Index 0 is Brass, the Ward Nine fighter. Indexes 1-6 are the Last
# Bell rivals in circuit order, so rival = index-1. The first eighteen are
# written out here. Everybody after them is data, and the list, the select
# page, random picks, portraits, the story and online play grow with it:
#   SIGNED and up   fighters from fighters.json, see ROSTER.md
#   CUSTOM, MADE    fighters made by the player, as many as they like
# An index never changes its owner, saves hold on to it.
# Ratings are 1-5 pips for the select screen. The multipliers are small on
# purpose: style and footwork decide fights, not stat gaps.
const C = preload("circuit.gd")
const W = preload("wardrobe.gd")
const Edges = preload("edges.gd")
const DARIUS := 16
const SHARKIESHA := 17
# 18 and 19 are the first two fighters made in the locker room, the others
# start at MADE. In an online match both consoles need both fighters, so there
# each corner has a seat of its own: 20 for blue, 21 for red. See seat().
const CUSTOM := 18
const SEAT := 20
const SIGNED := 100
const MADE := 1000
const MOST := 300          # made fighters kept on one device
static var made := {}      # index -> {name, look}
static var signed := {}    # index -> the row of fighters.json, with its look
static var problems := []  # what was wrong with that file
static var told := false
const NAMES := ["BRASS","FUSE","KITE","OX","VESPER","SWITCH","CROWN","BANKS","ZIP","SLATE","GHOST","RELAY","JINX","ANVIL","ACE","DYNAMO","DARIUS","SHARKIESHA"]
const FULL := ["THE WARD NINE KID","MACK DOYLE","ELI SOTO","DANTE HOLT","LEON VALE","REN ITO","AMOS REED","JULES BANKS","RIO DOMINGO","TEO FORD","NIKO PARK","CAL WINTERS","DEX AMARI","BO KARIM","HUGO CRUZ","WORKSHOP UNIT NINE","UNTOUCHABLE","THE MAIN EVENT"]
const STYLE := ["All-rounder","Pressure fighter","Outside boxer","Body puncher","Counterpuncher","Combination fighter","City champion","Shoulder roll","Southpaw flurry","Inside brawler","Slip and pivot","Volume fighter","Counter hook","Body breaker","Ring general","Fighting machine","Defensive master","Showtime brawler"]
const HOME := ["WARD NINE GYM","WARD NINE GYM","PIER 14","THE FOUNDRY","NORTH HALL","STATION EAST","CIVIC ARENA","UPTOWN","PORT 8","RAIL YARD","NEON ROW","WARD SIX","WEST END","DEPOT","PIER 10","THE SCRAPYARD","THE GOLD ROOM","THE ROOFTOP"]
const INK := ["1687d4","cf2422","19bca0","f38b2c","a574e8","e0e6eb","efb83e","6de3b7","ffb82d","7c99b7","eee5cd","ec5893","afcc40","f35138","55c9f3","8dff6a","f2b632","2fb6e8"]
# POWER, HAND SPEED, CHIN, STAMINA
const PIPS := [[3,3,3,3],[4,3,4,2],[2,4,3,4],[5,2,5,2],[3,4,2,3],[2,4,3,4],[4,4,4,4],[2,5,3,5],[4,5,2,4],[5,2,4,3],[2,5,2,5],[3,4,3,5],[4,4,3,3],[5,2,5,2],[3,4,4,4],[4,2,5,4],[4,5,5,5],[4,4,3,4]]
const POWER := [1.0,1.06,0.92,1.12,1.0,0.95,1.08,0.93,1.04,1.14,0.91,0.97,1.06,1.13,1,1.09,1.08,1.05]
const SPEED := [0,0,1,-1,1,1,1,2,2,-1,2,1,1,-1,1,-1,2,1]
const CHIN := [1.0,1.12,0.95,1.15,0.94,1.0,1.06,0.97,0.88,1.09,0.93,0.96,1,1.17,1.07,1.14,1.18,1.02]
const ENGINE := [1.0,0.92,1.12,0.9,1.02,1.1,1.06,1.15,1.04,0.96,1.17,1.16,1,0.88,1.08,1.07,1.2,1.08]
# Which of the three guards, reaction speed out of 5, and how they salute.
const GUARD := [0,0,2,1,2,0,0,2,0,1,2,0,0,1,0,1,2,1]
const REFLEX := [3,2,3,2,4,3,4,5,4,2,5,3,4,2,4,2,6,3]
# The punch they are known for (0 straights, 1 hooks, 2 uppercuts, -1 none)
# and where they do not like to be hit (0 chin, 1 temples, 2 ribs).
const GIFT := [0,1,0,1,0,1,-1,0,1,2,0,0,1,2,0,1,0,1]
const SOFT := [2,1,0,1,0,2,2,2,0,1,0,2,1,2,1,2,2,1]
const POSE := [0,1,2,0,1,2,0,1,2,0,1,2,0,1,2,0,2,2]
const HOUSE := [0,0,1,2,3,4,5,3,1,4,6,0,3,4,1,2,7,6]
const STAT_NAMES := ["POWER","HAND SPEED","CHIN","STAMINA"]
const ROBOT := 15
# Read out before the bell.
const BIO := [
	"Grew up sweeping the floor at Ward Nine and never left. Does everything well and nothing by halves.",
	"Lives in your chest and never takes a step back. Hits hard early, but the tank runs low late.",
	"Learned to box on wet dock boards. Moves first, jabs twice and is gone before you answer.",
	"Night shift at the foundry, fights on weekends. Slow hands, heavy hands, and ribs are the target.",
	"Waits. Lets you make the mistake, then makes you pay for it. Do not lead with the right.",
	"Never throws just one. The hands come in bursts and the last punch is the one that hurts.",
	"The city champion. No weak side, no bad habits, and a belt nobody has taken yet.",
	"Shoulder up, chin tucked, smiling. You will hit gloves and elbows all night long.",
	"A lefty who throws in storms. Dangerous from the first bell, easy to hurt when it clears.",
	"Built in the rail yard. Walks through jabs to get inside, then does not let you out.",
	"Hard to find and harder to hit. Slips, pivots and turns up on your blind side.",
	"Out-works everybody. A punch every second for three rounds and still breathing easy.",
	"Baits you into swinging, then folds the left hook over the top. Loves a wild opponent.",
	"The heaviest hands on the roster and a chin like his name. Take him into deep water.",
	"Owns the middle of the ring and makes you walk around it. Smart, steady and hard to rattle.",
	"Built from scrap at the back of a boxing gym to hold pads. Taught itself to hit back. Slow to start, very hard to switch off.",
	"Nobody has figured him out. Shoulder up, chin gone, and the counter is there before your punch lands. He does not get tired. Ever.",
	"Walks in like the show already started. Talks first, swings first, and has the hands to back up every word of it."]
# One line for the winner.
const WORDS := [
	"That one was for Ward Nine.","I told you. No steps back.","You were always one second late.","Clocking out.",
	"Thank you for the opening.","Count them again.","Still the champion.","You hit a lot of shoulder.",
	"Storm's over.","Come inside any time.","Were you looking for me?","I could go another ten.",
	"You bit. They always bite.","Timber.","My ring. My rules.","TASK COMPLETE. GOOD FIGHT.","Easy work. Not even breathing hard.","Somebody get that on camera? Good."]

# Everything about one fighter, wherever they come from.
static func card(index:int) -> Dictionary:
	if index<CUSTOM:
		return {name=NAMES[index],full=FULL[index],style=STYLE[index],home=HOME[index],ink=INK[index],pips=PIPS[index],power=POWER[index],speed=SPEED[index],
			chin=CHIN[index],engine=ENGINE[index],guard=GUARD[index],reflex=REFLEX[index],pose=POSE[index],bio=BIO[index],words=WORDS[index],house=HOUSE[index],gift=GIFT[index],soft=SOFT[index],edge=Edges.of(index),look=wear(index)}
	var who:Dictionary=custom(index)
	var look:Array=who.look
	var row:Dictionary=file_of(index)
	var plan:Array=W.PLANS[look[W.PLAN]].duplicate(true)
	for i in 4:
		var said:int=look[W.POWER+i]
		if said==0: continue
		plan[0][i]=said
		plan[1+i]=W.BY_PIPS[i][said-1]
	var ink:=Color(W.COLORS[look[W.TRUNKS_COLOR]])
	if ink.get_luminance()<0.12: ink=Color(W.COLORS[look[W.TRIM]])
	var plan_name:String=W.word(W.PLAN,look[W.PLAN]).capitalize().replace("All Rounder","All-rounder")
	return {name=who.name,full=row.get("full","YOUR FIGHTER" if mine(index) else "ONLINE FIGHTER"),style=row.get("style",plan_name),home=row.get("home",W.word(W.HOME,look[W.HOME])),ink=ink.to_html(false),pips=plan[0],power=plan[1],speed=plan[2],
		chin=plan[3],engine=plan[4],guard=look[W.GUARD],reflex=plan[5],pose=look[W.POSE],bio=row.get("bio",PLAN_BIO[look[W.PLAN]]),words=row.get("words","Remember the name."),house=look[W.HOME],gift=look[W.BEST]-1,soft=look[W.SOFT],edge=Edges.of(index,look[W.PLAN],row.get("edge","")),look=look}

# Best punch and soft spot, for the select page.
static func known_for(data:Dictionary) -> String:
	var out:=[]
	if data.gift>=0: out.append(["SHARP STRAIGHTS","HEAVY HOOKS","NASTY UPPERCUTS"][data.gift])
	out.append(["SOFT CHIN","SOFT TEMPLES","SOFT RIBS"][data.soft])
	return "   /   ".join(out)
# The tale of the tape: height and reach in inches, weight in pounds, then
# wins, losses and knockouts. Height and reach are real in the ring.
const TAPE := [
	[71,72,167,18,2,9],[68,69,160,21,5,17],[73,77,154,19,3,6],[74,75,214,23,6,20],[72,75,168,26,4,11],[67,68,147,17,3,8],
	[75,79,201,34,0,26],[70,74,160,28,1,9],[66,67,140,14,4,11],[69,70,186,22,7,18],[71,73,152,20,2,5],[72,74,165,25,5,7],
	[68,71,156,16,3,10],[76,78,232,27,8,25],[73,76,175,30,3,13],[77,80,310,11,2,10],[68,72,156,32,0,21],[67,70,148,15,1,12]]
# Two things worth knowing about each of them.
const FACTS := [
	["Still opens the gym at five every morning.","Has never once sat down between rounds."],
	["Won his first four fights in under a round.","Keeps every pair of gloves he has broken."],
	["Learned footwork dodging puddles on Pier 14.","Has not been knocked down since his debut."],
	["Works the night shift the day before a fight.","Once dropped three men in one evening."],
	["Studies film with the sound off.","Eleven opponents never saw the punch that did it."],
	["Trains to a metronome set to double time.","Holds the North Hall record: 112 punches in a round."],
	["Six title defences. Six knockouts.","Walks out last. Always has."],
	["Has been hit clean fewer times than he has fought.","Smiles more the harder you swing."],
	["Fastest knockout on the circuit: nine seconds.","Every fight he has lost was a war."],
	["Moved freight for ten years before he moved people.","Has never taken a step back on purpose."],
	["Photographers say he never shows up in the shot.","Trains in the dark, on purpose."],
	["Runs home from every fight, win or lose.","Never been past his limit. Nobody has found it."],
	["Lost on purpose at cards for a year to learn a tell.","Nine of ten knockouts came off the left hook."],
	["Broke two heavy bags in one training camp.","Has never been counted out."],
	["Thirty wins, and he remembers every combination.","Coaches the kids' class on Sundays."],
	["Weighed on a truck scale.","Learned the uppercut from a broken jukebox arm."],
	["Undefeated. Nobody has even won a round clean.","Never been seen breathing through his mouth."],
	["Picks her own walkout music, every single time.","Twelve knockouts, and she called nine of them."]]
# Results on this device, by fighter name: wins, losses, draws, knockouts.
static var career := {}

static func feet(inches:int) -> String:
	return "%d'%d\""%[inches/12,inches%12]

# Height, reach, weight and record of anybody, with what they have done here.
static func tale(index:int) -> Dictionary:
	var row:Array
	var facts:Array
	if index<CUSTOM:
		row=TAPE[index]
		facts=FACTS[index]
	else:
		var look:Array=custom(index).look
		var high:int=W.INCHES[look[W.HEIGHT]]
		var weight:int=roundi(high*high*[0.0300,0.0325,0.0362,0.0412][look[W.BUILD]]*(0.93 if look[W.FRAME]==1 else 1.0))
		row=[high,high+[-2,2,5][look[W.REACH]],weight,0,0,0]
		facts=["Built from scratch in the locker room.","Every fight on the record is one you had."]
		var told_of:Dictionary=file_of(index)
		if not told_of.is_empty():
			for i in 3: row[3+i]=told_of.record[i]
			facts=told_of.facts
	var here:Array=career.get(card_name(index),[0,0,0,0]) if index not in [SEAT,SEAT+1] else [0,0,0,0]
	var won:int=row[3]+here[0]
	var lost:int=row[4]+here[1]
	var kos:int=row[5]+here[3]
	return {height=row[0],reach=row[1],weight=row[2],won=won,lost=lost,drawn=here[2],kos=kos,facts=facts,mine=here,
		record="%d-%d"%[won,lost]+("-%d"%here[2] if here[2] else ""),tape=[["RECORD","%d-%d"%[won,lost]],["KO",str(kos)],["HEIGHT",feet(row[0])],["REACH","%d\""%row[1]],["WEIGHT","%d lb"%row[2]]]}

static func card_name(index:int) -> String:
	return NAMES[index] if index<CUSTOM else custom(index).name

# How big they stand and how far they reach, next to five ten and 72 inches.
static func size_up(f,index:int):
	var t:=tale(index)
	f.tall=1.0+(t.height-70)/70.0*0.9
	f.arm=1.0+(t.reach-72)/72.0*0.8

const PLAN_BIO := [
	"New to the ring and built from scratch. No weak side, and nobody has any film to study.",
	"New to the ring. Works behind the jab, keeps the range and lets the rounds add up.",
	"New to the ring. Comes to end it early. Every shot has bad intentions behind it.",
	"New to the ring. Hands arrive in twos and threes before you have seen the first one.",
	"New to the ring. Slow to start, almost impossible to move, and happy to trade.",
	"New to the ring. Walks you down, cuts you off and makes every second feel crowded.",
	"New to the ring. Watches, waits, and makes you wish you had not thrown that."]

# The wardrobe look of whoever has one, or null for the original sixteen.
static func wear(index:int):
	if index==DARIUS: return W.DARIUS
	if index==SHARKIESHA: return W.SHARKIESHA
	return custom(index).look if index>=CUSTOM else null

static func custom(index:int) -> Dictionary:
	read_file()
	if signed.has(index): return signed[index]
	if not made.has(index): made[index]=W.starter(index)
	return made[index]

# ---- Growing ---------------------------------------------------------------

# Everybody there is, in the order of the select page.
static func line() -> Array:
	read_file()
	var out:=range(CUSTOM)
	var more:=signed.keys()
	more.sort()
	out+=more
	out+=own()
	return out

# The fighters made on this device. The first two are always there.
static func own() -> Array:
	var out:=made.keys().filter(func(i): return i>=MADE)
	out.sort()
	return [CUSTOM,CUSTOM+1]+out

static func exists(index:int) -> bool:
	read_file()
	return index>=0 and (index<SEAT or signed.has(index) or (index>=MADE and made.has(index)))

static func mine(index:int) -> bool:
	return index in [CUSTOM,CUSTOM+1] or index>=MADE

# A new fighter in the locker room. -1 when the room is full.
static func sign_up(who=null) -> int:
	var all:=own()
	if all.size()>=MOST: return -1
	var index:int=maxi(MADE,all.max()+1)
	made[index]=who if who else W.fighter("ROOKIE %d"%(all.size()+1),W.shuffle(W.STARTERS[all.size()%2]))
	return index

static func let_go(index:int) -> bool:
	return index>=MADE and made.erase(index)

# fighters.json: one row per fighter, in words. A row that makes no sense is
# left out and named in problems, the rest of the roster is not affected.
static func read_file():
	if told: return
	told=true
	var rows=JSON.parse_string(FileAccess.get_file_as_string("res://fighters.json"))
	if not rows is Array:
		problems.append("fighters.json is not a list")
		return
	for row in rows: take(row)

static func take(row) -> bool:
	if not row is Dictionary:
		problems.append("a row is not a fighter")
		return false
	var called:=W.clean_name(row.get("name"))
	var no=row.get("no")
	if called=="" or not no is float or no!=floorf(no) or no<1 or no>=MADE-SIGNED:
		problems.append("%s needs a name and a number"%[row.get("name")])
		return false
	var index:=SIGNED+int(no)
	if signed.has(index) or called in NAMES or signed.values().any(func(f): return f.name==called):
		problems.append("%s: the number or the name is taken"%called)
		return false
	var read:=W.from_words(row.get("look"))
	for word in read[1]: problems.append("%s: %s"%[called,word])
	if read[0].is_empty(): return false
	var out:={name=called,look=read[0]}
	for key in ["full","style","home","bio","words","edge"]:
		if row.get(key) is String and row[key]!="": out[key]=row[key].left(200)
	var facts=row.get("facts")
	out.facts=facts.filter(func(f): return f is String and f!="") if facts is Array else []
	if out.facts.is_empty(): out.facts=["New on the circuit."]
	var record=row.get("record")
	out.record=[0,0,0]
	if record is Array and record.size()==3 and record.all(func(n): return n is float and n>=0 and n<1000): out.record=record.map(func(n): return int(n))
	signed[index]=out
	return true

# The row behind a fighter from the file, also when they stand in an online
# seat. Empty for anybody else.
static func file_of(index:int) -> Dictionary:
	read_file()
	if signed.has(index): return signed[index]
	if index in [SEAT,SEAT+1]:
		var who:=custom(index)
		for row in signed.values():
			if row.name==who.name and row.look==who.look: return row
	return {}

# One step on the select page, ten to a row. shut says who is not open.
const ROW := 10
static func walk(index:int,way:Vector2i,shut:Callable) -> int:
	var all:=line()
	var at:int=maxi(0,all.find(index))
	if way.y:
		var rows:int=ceili(all.size()/float(ROW))
		at=mini(posmod(at/ROW+way.y,rows)*ROW+at%ROW,all.size()-1)
		if not shut.call(all[at]): return all[at]
	var side:int=way.x if way.x else 1
	for i in all.size():
		at=posmod(at+side,all.size())
		if not shut.call(all[at]): return all[at]
	return index

# Gives an online fighter from the other console a place to stand.
static func seat(corner:int,data) -> bool:
	var who=W.accept(data)
	if who==null: return false
	made[SEAT+corner]=who
	return true

# -1 is the Brass model; rivals use their circuit style id.
static func look(index:int) -> int:
	return -1 if index==0 else index-1

# Which corner plan the computer fights them with.
static func rival(index:int) -> int:
	if index>=CUSTOM: return [4,1,2,4,2,0,3][custom(index).look[W.PLAN]]
	return [0,0,1,2,3,4,5,3,4,0,1,4,3,2,5,2,3,4][index]

static func dress(model,index:int,alt:=false):
	var data=wear(index)
	model.dress(look(index),alt,data)

static func locked(index:int,circuit) -> bool:
	return index==6 and circuit.cleared<6

static func apply(f,index:int):
	var c:=card(index)
	f.style_id=index
	f.power_rating=c.power
	f.hand_speed=c.speed
	f.chin=c.chin
	f.engine=c.engine
	f.guard_style=c.guard
	f.reflex=c.reflex
	f.pose_id=c.pose
	f.gift=c.gift
	f.edge=c.edge
	f.soft=c.soft
	f.tireless=index==DARIUS
	size_up(f,index)

static func neutral(f):
	f.style_id=0
	f.power_rating=1.0
	f.hand_speed=0
	f.chin=1.0
	f.engine=1.0
	f.guard_style=GUARD[0]
	f.reflex=REFLEX[0]
	f.pose_id=0
	f.gift=-1
	f.edge=-1
	f.soft=0
	f.tireless=false
	f.tall=1.0
	f.arm=1.0

static func step(index:int,delta:int,circuit) -> int:
	if delta==0: return index
	return walk(index,Vector2i(signi(delta),0),locked.bind(circuit))
