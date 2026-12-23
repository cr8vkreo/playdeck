extends RefCounted
# Exhibition roster. Index 0 is Brass, the Ward Nine fighter. Indexes 1-6
# are the Last Bell rivals in circuit order, so rival = index-1.
# Ratings are 1-5 pips for the select screen. The multipliers are small on
# purpose: style and footwork decide fights, not stat gaps.
const C = preload("circuit.gd")
const COUNT := 16
const NAMES := ["BRASS","FUSE","KITE","OX","VESPER","SWITCH","CROWN","BANKS","ZIP","SLATE","GHOST","RELAY","JINX","ANVIL","ACE","DYNAMO"]
const FULL := ["THE WARD NINE KID","MACK DOYLE","ELI SOTO","DARIUS HOLT","LEON VALE","REN ITO","AMOS REED","JULES BANKS","RIO DOMINGO","TEO FORD","NIKO PARK","CAL WINTERS","DEX AMARI","BO KARIM","HUGO CRUZ","WORKSHOP UNIT NINE"]
const STYLE := ["All-rounder","Pressure fighter","Outside boxer","Body puncher","Counterpuncher","Combination fighter","City champion","Shoulder roll","Southpaw flurry","Inside brawler","Slip and pivot","Volume fighter","Counter hook","Body breaker","Ring general","Fighting machine"]
const HOME := ["WARD NINE GYM","WARD NINE GYM","PIER 14","THE FOUNDRY","NORTH HALL","STATION EAST","CIVIC ARENA","UPTOWN","PORT 8","RAIL YARD","NEON ROW","WARD SIX","WEST END","DEPOT","PIER 10","THE SCRAPYARD"]
const INK := ["1687d4","cf2422","19bca0","f38b2c","a574e8","e0e6eb","efb83e","6de3b7","ffb82d","7c99b7","eee5cd","ec5893","afcc40","f35138","55c9f3","8dff6a"]
# POWER, HAND SPEED, CHIN, STAMINA
const PIPS := [[3,3,3,3],[4,3,4,2],[2,4,3,4],[5,2,5,2],[3,4,2,3],[2,4,3,4],[4,4,4,4],[2,5,3,5],[4,5,2,4],[5,2,4,3],[2,5,2,5],[3,4,3,5],[4,4,3,3],[5,2,5,2],[3,4,4,4],[4,2,5,4]]
const POWER := [1.0,1.06,0.92,1.12,1.0,0.95,1.08,0.93,1.04,1.14,0.91,0.97,1.06,1.13,1,1.09]
const SPEED := [0,0,1,-1,1,1,1,2,2,-1,2,1,1,-1,1,-1]
const CHIN := [1.0,1.12,0.95,1.15,0.94,1.0,1.06,0.97,0.88,1.09,0.93,0.96,1,1.17,1.07,1.14]
const ENGINE := [1.0,0.92,1.12,0.9,1.02,1.1,1.06,1.15,1.04,0.96,1.17,1.16,1,0.88,1.08,1.07]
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
	"Built from scrap at the back of a boxing gym to hold pads. Taught itself to hit back. Slow to start, very hard to switch off."]
# One line for the winner.
const WORDS := [
	"That one was for Ward Nine.","I told you. No steps back.","You were always one second late.","Clocking out.",
	"Thank you for the opening.","Count them again.","Still the champion.","You hit a lot of shoulder.",
	"Storm's over.","Come inside any time.","Were you looking for me?","I could go another ten.",
	"You bit. They always bite.","Timber.","My ring. My rules.","TASK COMPLETE. GOOD FIGHT."]

# -1 is the Brass model; rivals use their circuit style id.
static func look(index:int) -> int:
	return -1 if index==0 else index-1

static func rival(index:int) -> int:
	return [0,0,1,2,3,4,5,3,4,0,1,4,3,2,5,2][index]

static func locked(index:int,circuit) -> bool:
	return index==6 and circuit.cleared<6

static func apply(f,index:int):
	f.style_id=index
	f.power_rating=POWER[index]
	f.hand_speed=SPEED[index]
	f.chin=CHIN[index]
	f.engine=ENGINE[index]

static func neutral(f):
	f.style_id=0
	f.power_rating=1.0
	f.hand_speed=0
	f.chin=1.0
	f.engine=1.0

static func step(index:int,delta:int,circuit) -> int:
	if delta==0: return index
	var next:=index
	for i in COUNT:
		next=posmod(next+delta,COUNT)
		if not locked(next,circuit): return next
	return index
