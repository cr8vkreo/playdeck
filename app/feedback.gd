extends Node
# What players want to tell the people who make the games: something broken, an
# idea, or what they think. Written on a page of its own or over a game, kept
# here, and handed to every friend who collects it, over the same sealed line as
# messages. Nothing goes to a server and nobody else can read it.
const Keep = preload("keep.gd")
const Friends = preload("friends.gd")
const Look = preload("look.gd")
const KINDS := {broken = ["Something is broken", "What happened, and what did you do just before?"], idea = ["I have an idea", "What should be in the game?"], thoughts = ["What I think", "What is good, and what is not?"]}
const SHORT := {broken = "PROBLEM", idea = "IDEA", thoughts = "THOUGHTS"}
const TINT := {broken = Color("ff6b74"), idea = Color("ffd23f"), thoughts = Color("5ee6c5")}
const LONGEST := 900
const KEEP := 300             # of mine, and per friend in the box
const STATION := "station"
signal changed
signal came(who, about, text)
signal reader(id)            # a friend started to collect: may they read this box, too?
var friends
var settings: ConfigFile
var store := "user://feedback.cfg"
var mine := []                # [{mid, about, title, kind, text, ver, app, os, at, to = {friend: true}}]
var box := []                 # the same, with who and done
var collects := false         # this player makes the games
var readers := {}             # friend -> may read my box (true) or not (false); no entry: never decided
var wondered := {}            # asked since the start; the page has the answer either way
var draft := {about = "", kind = "broken", text = ""}
var sheet := "write"
var filter := ""
var page := 0
var word := ""

func setup(cfg: ConfigFile, f):
	settings = cfg
	friends = f
	collects = settings.get_value("feedback", "collects", false) == true
	for id in settings.get_value("feedback", "readers", {}): readers[str(id)] = settings.get_value("feedback", "readers", {})[id] == true
	friends.extra = func (): return {mk = collects}
	friends.other.connect(heard)
	var file := ConfigFile.new()
	if Keep.open(file, store):
		for q in file.get_value("feedback", "mine", []): if q is Dictionary and sound(q): mine.append(q)
		for q in file.get_value("feedback", "box", []): if q is Dictionary and sound(q): box.append(q)

func save():
	var file := ConfigFile.new()
	file.set_value("feedback", "mine", mine)
	file.set_value("feedback", "box", box)
	Keep.save(file, store)

static func sound(q: Dictionary) -> bool: return q.get("mid") is String and q.get("text") is String and q.get("about") is String and q.get("title") is String and KINDS.has(q.get("kind"))

func collect(on: bool):
	collects = on
	settings.set_value("feedback", "collects", on)
	Keep.save(settings)
	# What I wrote before belongs in my own box, too.
	if on: for q in mine: into_box(q, "", "You")
	save()
	for id in friends.peers: if friends.seen.has(id): friends.ping(id)
	changed.emit()

# One box, read from more than one account: the friends picked here get a copy of
# everything in it, old and new.
func let_read(id: String, on: bool):
	readers[id] = on
	settings.set_value("feedback", "readers", readers)
	Keep.save(settings)
	if on: pass_on(id)
	changed.emit()

func reading(id: String) -> String:
	if readers.get(id) != true: return "Does not read it"
	if not friends.peers[id].get("maker", false): return "Has to turn on “I make games”"
	var left := box.filter(func (b): return b.from != id and not b.get("to", {}).has(id)).size()
	return "Has everything" if left == 0 else "%d on the way" % left

func pass_on(id: String):
	if not collects or readers.get(id) != true or not friends.peers.has(id) or not friends.peers[id].get("maker", false): return
	var left := 8
	for b in box:
		if left == 0: return
		if b.from == id or b.get("to", {}).has(id): continue
		left -= 1
		hand_over(id, b, "note_copy")

func makers() -> Array: return friends.peers.keys().filter(func (id): return friends.peers[id].get("maker", false))

func write(about: String, title: String, ver: String, app: String, kind: String, text: String) -> bool:
	text = Friends.clean(text.replace("\n", " "), LONGEST)
	if text.length() < 3 or not KINDS.has(kind): return false
	var q := {mid = Friends.random(6), about = about, title = title, kind = kind, text = text, ver = ver, app = app, os = OS.get_name(), at = int(Time.get_unix_time_from_system()), to = {}}
	mine.append(q)
	while mine.size() > KEEP: mine.pop_front()
	if collects: into_box(q, "", "You")
	save()
	for id in makers(): hand_over(id, q)
	changed.emit()
	return true

func into_box(q: Dictionary, from: String, who: String, most := KEEP) -> bool:
	if box.any(func (b): return b.mid == q.mid and b.from == from): return false
	if box.filter(func (b): return b.from == from).size() >= most: return false
	var b := {done = false, from = from, who = who}
	for key in ["mid", "about", "title", "kind", "text", "ver", "app", "os", "at"]: b[key] = q[key]
	box.append(b)
	return true

func hand_over(id: String, q: Dictionary, type := "note"):
	if not friends.seen.has(id): return
	var p := {type = type}
	if type == "note_copy":
		p.who = q.who if q.from != "" else friends.nickname
		p.done = q.done
	for key in ["mid", "about", "title", "kind", "text", "ver", "app", "os", "at"]: p[key] = q[key]
	friends.tell(id, p)

func heard(id: String, p: Dictionary):
	match p.get("type"):
		"ping":
			var maker: bool = p.get("mk") is bool and p.mk
			if friends.peers[id].get("maker", false) != maker:
				friends.peers[id].maker = maker
				friends.save()
				changed.emit()
			if maker and collects:
				if not readers.has(id) and not box.is_empty() and not wondered.has(id):
					wondered[id] = true
					reader.emit(id)
				pass_on(id)
			if maker:
				var left := 5
				for q in mine:
					if left > 0 and not q.to.has(id):
						left -= 1
						hand_over(id, q)
		"note", "note_copy":
			if not collects: return
			var copy: bool = p.type == "note_copy"
			var q := {mid = p.get("mid"), about = Friends.clean(p.get("about"), 32), title = Friends.clean(p.get("title"), 40), kind = p.get("kind"), text = Friends.clean(p.get("text"), LONGEST), ver = Friends.clean(p.get("ver"), 24), app = Friends.clean(p.get("app"), 24), os = Friends.clean(p.get("os"), 16), at = int(p.at) if p.get("at") is float else 0}
			if not q.mid is String or q.mid.length() != 12 or not q.mid.is_valid_hex_number() or not q.kind is String or not KINDS.has(q.kind) or q.text == "": return
			friends.tell(id, {type = "note_copy_got" if copy else "note_got", mid = q.mid})
			# The same note can come from its writer and from another reader.
			if box.any(func (b): return b.mid == q.mid): return
			var who: String = Friends.clean(p.get("who"), 24) if copy else friends.peers[id].name
			if into_box(q, id, who if who != "" else friends.peers[id].name, KEEP * 5 if copy else KEEP):
				if copy and p.get("done") is bool: box[-1].done = p.done
				save()
				if not copy:
					came.emit(friends.peers[id].name, q.title, q.text)
					for other in readers: if other != id: pass_on(other)
				changed.emit()
		"note_copy_got":
			for b in box:
				if b.mid == p.get("mid") and readers.get(id) == true: b.to = b.get("to", {}).merged({id: true})
			save()
		"note_got":
			for q in mine:
				if q.mid == p.get("mid") and not q.to.has(id):
					q.to[id] = true
					save()
					changed.emit()

func state(q: Dictionary) -> String:
	if not q.to.is_empty(): return "Delivered to " + ", ".join(q.to.keys().map(func (id): return friends.peers[id].name if friends.peers.has(id) else "a friend"))
	if collects: return "In your box"
	if makers().is_empty(): return "Kept until a friend who makes the games is on your list"
	return "Goes out as soon as " + friends.peers[makers()[0]].name + " is online"

func waiting() -> int: return box.filter(func (b): return not b.done).size()

func shown_box() -> Array:
	var list := box.filter(func (b): return filter == "" or b.about == filter)
	list.sort_custom(func (a, b): return int(a.done) * 1e12 - a.at < int(b.done) * 1e12 - b.at)
	return list

# Everything open, as plain text to paste into a chat or a to-do list.
func as_text() -> String:
	var out := []
	var by := {}
	for b in shown_box(): if not b.done: by[b.title] = by.get(b.title, []) + [b]
	for title in by:
		out.append(title.to_upper())
		for b in by[title]: out.append("- [%s] %s   (%s, v%s, %s)" % [SHORT[b.kind].to_lower(), b.text, b.who, b.ver, b.os])
		out.append("")
	return "\n".join(out).strip_edges()

# For the bar over a game: my lines about it.
func lines(about: String) -> Array: return mine.filter(func (q): return q.about == about).map(func (q): return {me = true, text = SHORT[q.kind].capitalize() + ":  " + q.text, ok = true, state = "\n(" + state(q) + ")"})
