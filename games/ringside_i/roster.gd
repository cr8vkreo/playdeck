extends RefCounted
# Exhibition roster. Index 0 is Brass, the Ward Nine fighter. Indexes 1-6
# are the Last Bell rivals in circuit order, so rival = index-1.
# Ratings are 1-5 pips for the select screen. The multipliers are small on
# purpose: style and footwork decide fights, not stat gaps.
const C = preload("circuit.gd")
const W = preload("wardrobe.gd")
const COUNT := 20
const DARIUS := 16
const SHARKIESHA := 17
# 18 and 19 are the two fighters made in the locker room. In an online match
# both consoles need both fighters, so there each corner has a seat of its
# own after the roster: 20 for blue, 21 for red. See seat().
const CUSTOM := 18
const SEAT := 20
static var made := [null,null,null,null]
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
			chin=CHIN[index],engine=ENGINE[index],guard=GUARD[index],reflex=REFLEX[index],pose=POSE[index],bio=BIO[index],words=WORDS[index],house=HOUSE[index],look=wear(index)}
	var who:Dictionary=custom(index)
	var look:Array=who.look
	var plan:Array=W.PLANS[look[W.PLAN]]
	var ink:=Color(W.COLORS[look[W.TRUNKS_COLOR]])
	if ink.get_luminance()<0.12: ink=Color(W.COLORS[look[W.TRIM]])
	var plan_name:String=W.word(W.PLAN,look[W.PLAN]).capitalize().replace("All Rounder","All-rounder")
	return {name=who.name,full="YOUR FIGHTER" if index<SEAT else "ONLINE FIGHTER",style=plan_name,home=W.word(W.HOME,look[W.HOME]),ink=ink.to_html(false),pips=plan[0],power=plan[1],speed=plan[2],
		chin=plan[3],engine=plan[4],guard=look[W.GUARD],reflex=plan[5],pose=look[W.POSE],bio=PLAN_BIO[look[W.PLAN]],words="Remember the name.",house=look[W.HOME],look=look}
# The tale of the tape: height and reach in inches, weight in pounds, then
# wins, losses and knockouts. Height and reach are real in the ring.
const TAPE := [
	[71,72,167,18,2,9],[68,69,160,21,5,17],[73,77,154,19,3,6],[74,75,214,23,6,20],[72,75,168,26,4,11],[67,68,147,17,3,8],
	[75,79,201,34,0,26],[70,74,160,28,1,9],[66,67,140,14,4,11],[69,70,186,22,7,18],[71,73,152,20,2,5],[72,74,165,25,5,7],
	[68,71,156,16,3,10],[76,78,232,27,8,25],[73,76,175,30,3,13],[77,80,310,11,2,10],[71,75,165,32,0,21],[67,70,148,15,1,12]]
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
	var mine:Array=career.get(card_name(index),[0,0,0,0]) if index<SEAT else [0,0,0,0]
	var won:int=row[3]+mine[0]
	var lost:int=row[4]+mine[1]
	var kos:int=row[5]+mine[3]
	return {height=row[0],reach=row[1],weight=row[2],won=won,lost=lost,drawn=mine[2],kos=kos,facts=facts,mine=mine,
		record="%d-%d"%[won,lost]+("-%d"%mine[2] if mine[2] else ""),tape=[["RECORD","%d-%d"%[won,lost]],["KO",str(kos)],["HEIGHT",feet(row[0])],["REACH","%d\""%row[1]],["WEIGHT","%d lb"%row[2]]]}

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
	var spot:=index-CUSTOM
	if made[spot]==null: made[spot]=W.starter(spot)
	return made[spot]

# Gives an online fighter from the other console a place to stand.
static func seat(corner:int,data) -> bool:
	var who=W.accept(data)
	if who==null: return false
	made[SEAT-CUSTOM+corner]=who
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
	f.tireless=false
	f.tall=1.0
	f.arm=1.0

static func step(index:int,delta:int,circuit) -> int:
	if delta==0: return index
	var next:=index
	for i in COUNT:
		next=posmod(next+delta,COUNT)
		if not locked(next,circuit): return next
	return index
