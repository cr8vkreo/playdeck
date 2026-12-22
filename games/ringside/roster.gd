extends RefCounted
# Exhibition roster. Index 0 is Brass, the Ward Nine fighter. Indexes 1-6
# are the Last Bell rivals in circuit order, so rival = index-1.
# Ratings are 1-5 pips for the select screen. The multipliers are small on
# purpose: style and footwork decide fights, not stat gaps.
const C = preload("circuit.gd")
const COUNT := 7
const NAMES := ["BRASS","FUSE","KITE","OX","VESPER","SWITCH","CROWN"]
const FULL := ["THE WARD NINE KID","MACK DOYLE","ELI SOTO","DARIUS HOLT","LEON VALE","REN ITO","AMOS REED"]
const STYLE := ["All-rounder","Pressure fighter","Outside boxer","Body puncher","Counterpuncher","Combination fighter","City champion"]
const HOME := ["WARD NINE GYM","WARD NINE GYM","PIER 14","THE FOUNDRY","NORTH HALL","STATION EAST","CIVIC ARENA"]
const INK := ["1687d4","cf2422","19bca0","f38b2c","a574e8","e0e6eb","efb83e"]
# POWER, HAND SPEED, CHIN, STAMINA
const PIPS := [[3,3,3,3],[4,3,4,2],[2,4,3,4],[5,2,5,2],[3,4,2,3],[2,4,3,4],[4,4,4,4]]
const POWER := [1.0,1.06,0.92,1.12,1.0,0.95,1.08]
const SPEED := [0,0,1,-1,1,1,1]
const CHIN := [1.0,1.12,0.95,1.15,0.94,1.0,1.06]
const ENGINE := [1.0,0.92,1.12,0.9,1.02,1.1,1.06]
const STAT_NAMES := ["POWER","HAND SPEED","CHIN","STAMINA"]

# -1 is the Brass model; rivals use their circuit style id.
static func look(index:int) -> int:
	return -1 if index==0 else index-1

static func rival(index:int) -> int:
	return maxi(0,index-1)

static func locked(index:int,circuit) -> bool:
	return index==6 and circuit.cleared<6

static func apply(f,index:int):
	f.power_rating=POWER[index]
	f.hand_speed=SPEED[index]
	f.chin=CHIN[index]
	f.engine=ENGINE[index]

static func neutral(f):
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
