extends Node
# The room of a game for more than two. It rides on the party's connections.
# The game gets it through online(room), like the two-player one, and has:
#   room.players             [{id, name, me}] in the same order for everybody;
#                            the first runs whatever needs one referee
#   room.tell(data, to)      a Dictionary to one player, or to all without `to`.
#                            It arrives complete and in order
#   room.heard(from, data)   the same, from another player
#   room.left(id)            somebody is gone
signal heard(from, data)
signal left(id)
signal changed
const watching := false
var party
var n := 0
var players := []
var here := ""
var game
var early := []              # what came before our game was open

func begin(number: int, table: Dictionary):
	n = number
	early = []
	players = table.seats.map(func (p): return {id = p, name = party.name_of(p), me = p == party.friends.me})
	changed.emit()

func close():
	if n == 0: return
	n = 0
	players = []
	if is_instance_valid(game): game.online(null)
	game = null
	changed.emit()

func together() -> bool: return n != 0

func in_fight() -> bool: return false

func enter(id: String, opened, _layer):
	here = id
	if game == opened: return
	game = opened
	game.online(self)
	for e in early: heard.emit(e[0], e[1])
	early = []

func leave_game():
	if is_instance_valid(game): game.online(null)
	game = null
	here = ""

func look():
	for p in players.duplicate():
		if p.me or party.members.has(p.id): continue
		players.erase(p)
		left.emit(p.id)

func tell(data: Dictionary, to := ""):
	for p in players:
		if not p.me and (to == "" or p.id == to): party.tell(p.id, {type = "crowd", k = n, d = data})

func hear(src: String, p: Dictionary):
	if not p.get("d") is Dictionary or not players.any(func (x): return x.id == src): return
	if is_instance_valid(game): heard.emit(src, p.d)
	elif early.size() < 200: early.append([src, p.d])
