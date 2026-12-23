extends RefCounted
# Everything a fighter can wear. A look is one number per row of OPTIONS, in
# that order, so it saves as a list and travels to an online opponent as one.
# DARIUS and SHARKIESHA are ordinary looks: whatever they wear, a custom fighter
# can wear too.
const SKINS := ["ffd9bf","f2bf9c","e3a67d","d69061","c98a5e","b97a50","a5663f","8d5231","774328","643620","502a19","3d2015","2c1710","c4b7a8"]
const HAIRS := ["100e13","221815","3a231a","553223","7a4a2b","a1692f","c9994c","ead08c","8c2f1c","c4502a","8f8f98","e9e7e4","2b5fd0","18a89a","8b3fc4","e0448f","d42f2f","3fae4a"]
const EYES := ["2a1710","4a2c18","6b4a22","4d6b3a","3f78a8","7b8794"]
const COLORS := ["f4f1ea","15161c","3c424e","8c95a3","1f5fe0","2ea8ff","19bca0","1f8f4e","8dd63a","f4d13a","ffb02e","f3762b","d3262b","7d1420","ec5893","f59ac4","8b45d9","4a2a8f","8a5a34","d9b26a","1593bd","62c4c8"]
const COLOR_NAMES := ["WHITE","BLACK","GRAPHITE","SILVER","ROYAL BLUE","SKY","TEAL","GREEN","LIME","YELLOW","GOLD","ORANGE","RED","OXBLOOD","PINK","ROSE","PURPLE","INDIGO","BROWN","SAND","OCEAN","AQUA"]
enum {FRAME,BUILD,SKIN,FRECKLES,MARK,TATTOO,JAW,EYE,BROW,HAIR,HAIR_COLOR,BEARD,HAT,HAT_COLOR,GLASSES,JEWELRY,TOP,TOP_COLOR,TRUNKS,TRUNKS_COLOR,TRIM,BELT,GLOVES,GLOVES_COLOR,WRAPS,BOOTS,BOOTS_COLOR,SOCKS,KNEES,GUARD,PLAN,POSE,HOME,HEIGHT,REACH,POWER,HANDS,CHIN,STAMINA,BEST,SOFT}
const GROUPS := ["BODY","FACE","HAIR","EXTRAS","KIT","GLOVES & BOOTS","FIGHT STYLE","SKILLS"]
const BY_HAND := ["BY FIGHT PLAN","1  /  5","2  /  5","3  /  5","4  /  5","5  /  5"]
# [name, group, choices]. A string picks its list from the colours above.
const OPTIONS := [
	["FRAME",0,["MAN","WOMAN"]],
	["BUILD",0,["LEAN","ATHLETIC","POWERFUL","HEAVY"]],
	["SKIN",0,"skin"],
	["FRECKLES",1,["NONE","LIGHT","HEAVY"]],
	["FACE MARK",1,["NONE","BROW SCAR","CHEEK SCAR","EYE BLACK","WAR PAINT","NOSE STRIP","STAR"]],
	["TATTOOS",0,["NONE","ARM BANDS","LEFT SLEEVE","RIGHT SLEEVE","BOTH SLEEVES","CHEST","CHEST + SLEEVES"]],
	["JAW",1,["SLIM","NATURAL","SQUARE","ROUND"]],
	["EYES",1,"eyes"],
	["BROWS",1,["THIN","NATURAL","THICK","SLIT"]],
	["HAIR",2,["BALD","BUZZ CUT","FADE","WAVES","SHORT AFRO","BIG AFRO","BIG CURLS","CURLY TOP","HIGH TOP","CORNROWS","SHORT LOCS","LONG LOCS","BOX BRAIDS","TOP KNOT","MOHAWK","PONYTAIL","SLICKED BACK","SPIKES","TWO PUFFS","BOB","LONG STRAIGHT","LONG WAVES","SLEEK TAIL"]],
	["HAIR COLOUR",2,"hair"],
	["BEARD",2,["NONE","STUBBLE","MOUSTACHE","GOATEE","CHIN BEARD","CHIN STRAP","FULL BEARD","LONG BEARD"]],
	["HEADWEAR",3,["NONE","HEADBAND","BANDANA","BEANIE","BACKWARDS CAP","DURAG","CROWN","DIAMOND CROWN","HALO","HORNS"]],
	["HEADWEAR COLOUR",3,"color"],
	["EYEWEAR",3,["NONE","SHADES","ROUND GLASSES"]],
	["JEWELRY",3,["NONE","STUDS","HOOPS","CHAIN","STUDS + CHAIN","HOOPS + CHAIN","DIAMOND STUDS","DIAMOND CHAIN"]],
	["TOP",4,["NONE","TANK","T-SHIRT","SPORTS TOP","SLEEVELESS","COMPRESSION"]],
	["TOP COLOUR",4,"color"],
	["TRUNKS",4,["PLAIN","SIDE STRIPE","TWO TONE","FLAMES","STARS","CHECKED","SPLIT","LIGHTNING"]],
	["TRUNKS COLOUR",4,"color"],
	["TRIM COLOUR",4,"color"],
	["WAISTBAND",4,["CLASSIC","TRIM COLOUR","CHAMPION BELT","PLATINUM BELT"]],
	["GLOVES",5,["CLASSIC","TWO TONE","STRIPED","METALLIC","SMILEY","GOLD","NEON","DIAMOND"]],
	["GLOVE COLOUR",5,"color"],
	["WRIST WRAPS",5,"color"],
	["BOOTS",5,["CLASSIC","HIGH","TASSELS","GOLD","NEON"]],
	["BOOT COLOUR",5,"color"],
	["SOCKS",5,["WHITE","NONE","TRIM COLOUR"]],
	["KNEES",5,["NONE","PADS","SLEEVES"]],
	["GUARD",6,["TEXTBOOK","CROSS ARM","SHOULDER ROLL"]],
	["FIGHT PLAN",6,["ALL-ROUNDER","BOXER","PUNCHER","SPEEDSTER","TANK","PRESSURE FIGHTER","COUNTERPUNCHER"]],
	["SALUTE",6,["BOTH ARMS UP","ONE FIST UP","ARMS WIDE"]],
	["HOME ARENA",6,"arena"],
	["HEIGHT",0,["5'2\"","5'4\"","5'6\"","5'8\"","5'10\"","6'0\"","6'2\"","6'4\"","6'6\""]],
	["REACH",0,["SHORT","AVERAGE","LONG"]],
	["POWER",7,BY_HAND],
	["HAND SPEED",7,BY_HAND],
	["CHIN",7,BY_HAND],
	["STAMINA",7,BY_HAND],
	["BEST PUNCH",7,["NONE","STRAIGHTS","HOOKS","UPPERCUTS"]],
	["SOFT SPOT",7,["CHIN","TEMPLES","RIBS"]]]
# Pieces that have to be won: which trophy opens each one, see trophies.json.
# New choices go at the end of a row, so that saved looks stay what they are.
const EARNED := {HAT:{7:"bonuses",8:"clean_face",9:"bare"},JEWELRY:{6:"online_ten",7:"city"},BELT:{3:"stable"},GLOVES:{5:"knockouts",6:"round_one",7:"undisputed"},BOOTS:{3:"ten_wins",4:"online_first"}}
# The trophy a choice still waits for, or nothing.
static func needs(i:int,v:int,won:Array) -> String:
	var id:String=EARNED.get(i,{}).get(v,"")
	return "" if id in won else id
# Heights in inches, one per choice above. Fighters saved before there were
# heights get the last two of these.
const INCHES := [62,64,66,68,70,72,74,76,78]
const SINCE_THEN := [4,1]
# Set by hand, one value per pip: power, ticks off a punch, chin, stamina.
const BY_PIPS := [[0.90,0.95,1.0,1.07,1.13],[-2,-1,0,1,2],[0.90,0.95,1.0,1.08,1.16],[0.90,0.95,1.0,1.09,1.17]]
# What each fight plan is worth: pips for the card, then power, hand speed,
# chin, stamina and reflexes. None of them is simply better than another.
const PLANS := [
	[[3,3,3,3],1.0,0,1.0,1.0,3],
	[[2,4,3,4],0.93,1,0.97,1.12,4],
	[[5,2,4,2],1.13,-1,1.06,0.92,2],
	[[2,5,2,4],0.91,2,0.92,1.10,4],
	[[4,2,5,3],1.08,-1,1.15,0.98,2],
	[[4,3,4,3],1.05,0,1.06,0.99,2],
	[[3,4,2,3],1.02,1,0.93,1.0,5]]
#            frame build skin freck mark tat jaw eye brow hair hc beard hat hc gls jwl top tc trk tc trim belt glv gc wrap boot bc sock knee guard plan pose home height reach
const DARIUS := [0,1,3,2,0,0,1,0,1,6,0,4,0,4,0,1,0,4,7,1,9,0,4,12,0,0,12,0,0,2,3,2,7,3,2,0,0,0,0,1,2]
const SHARKIESHA := [1,1,8,0,0,0,1,1,0,12,0,0,3,21,0,2,2,20,0,1,20,0,1,20,1,1,1,0,0,0,5,2,6,3,2,0,0,0,0,2,1]
const STARTERS := [
	[0,1,6,0,0,0,1,1,1,2,0,3,0,4,0,0,0,4,1,12,0,0,0,12,0,0,1,0,0,0,0,0,0,4,1,0,0,0,0,0,0],
	[1,1,4,0,0,0,1,2,1,15,2,0,1,6,0,1,3,6,1,6,0,0,0,6,0,1,0,0,0,0,1,1,1,2,1,0,0,0,0,0,0]]
const LETTERS := "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789 -.'"
const NAME_MAX := 10

static func choices(i:int) -> int:
	var list=OPTIONS[i][2]
	if list is Array: return list.size()
	return {skin=SKINS.size(),hair=HAIRS.size(),eyes=EYES.size(),color=COLORS.size(),arena=preload("venue.gd").NAMES.size()}[list]

# The colour a choice stands for, or null where it is a word.
static func swatch(i:int,v:int):
	match OPTIONS[i][2]:
		"skin": return Color(SKINS[v])
		"hair": return Color(HAIRS[v])
		"eyes": return Color(EYES[v])
		"color": return Color(COLORS[v])
	return null

static func word(i:int,v:int) -> String:
	var list=OPTIONS[i][2]
	if list is Array: return list[v]
	if list=="color": return COLOR_NAMES[v]
	if list=="arena": return preload("venue.gd").NAMES[v]
	return "%d OF %d"%[v+1,choices(i)]

# Anything can be in a save file or come from the network.
static func valid(look) -> bool:
	if not look is Array or look.size()!=OPTIONS.size(): return false
	for i in look.size():
		if typeof(look[i]) not in [TYPE_INT,TYPE_FLOAT] or look[i]!=floorf(look[i]) or look[i]<0 or look[i]>=choices(i): return false
	return true

# A look in words, as fighters.json has it: {"HAIR":"FADE","SKIN":7,...}. Whatever
# is not named is that of the starter. Rows without words (skin, hair and eye
# colours) take the number the editor shows. Gives the look and what was wrong
# with it; an empty look when nothing can be made of it.
static func from_words(said) -> Array:
	if not said is Dictionary: return [[],["it has no look"]]
	var out:Array=STARTERS[1 if String(said.get("FRAME","MAN"))=="WOMAN" else 0].duplicate()
	var wrong:=[]
	var names:=OPTIONS.map(func(o): return o[0])
	for key in said:
		var i:=names.find(key)
		if i<0:
			wrong.append("there is no %s"%key)
			continue
		var value=said[key]
		var at:=-1
		if value is String:
			for v in choices(i):
				if word(i,v)==value.to_upper(): at=v
		elif value is float and value==floorf(value) and value>=1 and value<=choices(i): at=int(value)-1
		if at<0: wrong.append("%s cannot be %s"%[key,value])
		else: out[i]=at
	return [out,wrong]

static func clean_name(value) -> String:
	var out:=""
	if value is String:
		for c in value.to_upper():
			if c in LETTERS and out.length()<NAME_MAX: out+=c
	return out.strip_edges()

static func fighter(name_text:String,look:Array) -> Dictionary:
	var ints:=[]
	for v in look: ints.append(int(v))
	return {name=name_text,look=ints}

# A saved or received fighter, or null if anything about it is off.
static func accept(data):
	if not data is Dictionary or not data.get("look") is Array: return null
	var look:Array=data.look.duplicate()
	if look.size()==HEIGHT: look+=SINCE_THEN
	if look.size()==POWER: look+=[0,0,0,0,0,0]
	if not valid(look): return null
	var called:=clean_name(data.get("name"))
	return fighter(called if called!="" else "ROOKIE",look)

static func starter(slot:int) -> Dictionary:
	return fighter(["ROOKIE","CONTENDER"][slot%2],STARTERS[slot%2])

static func shuffle(look:Array) -> Array:
	var out:=look.duplicate()
	for i in out.size():
		if i in [GUARD,PLAN,POSE,HOME] or i>=POWER: continue
		out[i]=randi()%(choices(i)-EARNED.get(i,{}).size())
	# Keep most of them believable.
	if randf()<0.85: out[SKIN]=randi()%13
	if randf()<0.75: out[HAIR_COLOR]=randi()%6
	for i in [MARK,HAT,GLASSES,KNEES,TATTOO]:
		if randf()<0.6: out[i]=0
	if out[FRAME]==1: out[BEARD]=0
	elif randf()<0.75: out[TOP]=0
	return out
