extends RefCounted
# Trophies. trophies.json says what there is, this says when it is won. The
# launcher reads the same file for its Trophies page and is only told which are
# won, so a new trophy is a row there and a line here. What is won stays in the
# save and opens pieces in the locker, see EARNED in wardrobe.gd.
static var kept:=[]
static func list() -> Array:
	if kept.is_empty():
		var said=JSON.parse_string(FileAccess.get_file_as_string("res://trophies.json"))
		if said is Array: kept=said
	return kept

static func about(id:String) -> Dictionary:
	for t in list():
		if t.id==id: return t
	return {}

# What the record alone proves. Old saves get these right away.
static func by_record(c) -> Array:
	var won:=[]
	var many:=0
	for called in c.Roster.career:
		if c.Roster.career[called][0]>0: many+=1
	var row:={first_win=c.wins>=1,knockout=c.kos>=1,ten_wins=c.wins>=10,knockouts=c.kos>=25,thousand=c.lifetime_hits>=1000,
		city=c.cleared>=6,bonuses=c.badges==63,stable=many>=10,online_first=c.online_wins>=1,online_ten=c.online_wins>=10}
	for id in row:
		if row[id]: won.append(String(id))
	return won

# What this fight against the computer proves on top of it.
static func by_fight(c,scene) -> Array:
	var mine:Array=c.stats[0]
	var win:bool=c.result==1
	var won:=[]
	var row:={distance=win and not c.knockout,body_work=mine[3]>=12,jabs=mine[4]>=20,uppercuts=mine[5]>=6,counters=mine[2]>=5,power=mine[6]>=8,
		parries=win and mine[7]>=5,own_fighter=win and scene.who[0] in c.Roster.own(),bare=win and scene.bare,get_up=win and not scene.bare and scene.a.falls>0,
		round_one=win and c.knockout and not scene.bare and scene.round_scores.is_empty(),clean_face=win and c.knockout and not scene.bare and c.stats[1][0]<=5}
	for id in row:
		if row[id]: won.append(String(id))
	return won

# Adds what is new, the last one when nothing else is left. Gives the new ones.
static func add(c,won:Array) -> Array:
	var fresh:=[]
	for id in won:
		if id not in c.trophies and not about(id).is_empty():
			c.trophies.append(id)
			fresh.append(id)
	if "undisputed" not in c.trophies and c.trophies.size()>=list().size()-1 and not list().is_empty():
		c.trophies.append("undisputed")
		fresh.append("undisputed")
	return fresh

# The launcher hears all of them and works out itself what is new.
static func tell(scene):
	if scene.launcher and scene.launcher.has("trophies"): scene.launcher.trophies.call(scene.circuit.trophies.duplicate())
