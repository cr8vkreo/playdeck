extends SceneTree
# A player and a friend who makes the games. The stand-in for the network hands
# sealed notes straight over, so sealing, checking and keeping are the real thing.
var failures := 0
func expect(ok: bool, story: String):
	if not ok: failures += 1
	print("PASS " if ok else "FAIL ", story)
func _initialize(): call_deferred("run")
var two := []
var boxes := []
var line := true
func start(n: int):
	var f = load("res://friends.gd").new(); f.settings = ConfigFile.new(); f.store = "user://fb_chat%d.cfg" % n; f.nickname = ["Dre", "Marcus"][n]; f.identity(); root.add_child(f); f.set_process(false); f.online = true
	var b = load("res://feedback.gd").new(); b.store = "user://fb%d.cfg" % n; root.add_child(b); b.setup(f.settings, f)
	return [f, b]
func run():
	var F = load("res://friends.gd")
	for n in 2: var x = start(n); two.append(x[0]); boxes.append(x[1])
	var id: String = F.random(16); var key: String = F.random(32)
	for n in 2: two[n].peers[id] = {name = two[1 - n].nickname, peer = two[1 - n].me, key = key}
	var a = boxes[0]; var b = boxes[1]
	# Nobody collects yet.
	expect(not a.write("clash", "CR8V Clash", "0.4.0", "0.22.0", "idea", " a "), "two letters are not feedback"); expect(not a.write("clash", "x", "", "", "nonsense", "hello there"), "only the three kinds")
	expect(a.write("clash", "CR8V Clash", "0.4.0", "0.22.0", "idea", "More stages\nplease"), "written down"); expect(a.mine[0].text == "More stages please", "line breaks become spaces")
	for n in 2: two[n].seen[id] = {time = Time.get_ticks_msec(), game = "", party = 0}
	pass_on(id); two[1].ping(id); drain(id); expect(b.box.is_empty() and a.mine[0].to.is_empty(), "a friend who does not collect gets nothing")
	b.collect(true); drain(id); two[1].ping(id); drain(id); expect(two[0].peers[id].maker, "the player learns who collects"); expect(b.box.size() == 1 and b.box[0].who == "Dre" and b.box[0].text == "More stages please", "what was waiting arrives"); expect(a.mine[0].to.has(id), "and is confirmed")
	two[1].ping(id); drain(id); a.hand_over(id, a.mine[0]); drain(id); expect(b.box.size() == 1, "nothing arrives twice")
	a.write("ringside", "Ringside II", "0.9.17", "0.22.0", "broken", "x".repeat(2000)); drain(id); expect(b.box.size() == 2 and b.box[1].text.length() == 900, "long ones are cut and go out at once")
	# Notes with nonsense in them.
	for bad in [{mid = "zz"}, {mid = F.random(6), kind = "evil", text = "hi there"}, {mid = 5, kind = "idea", text = "hi there"}, {mid = F.random(6), kind = "idea", text = ["x"]}, {mid = F.random(6), kind = ["idea"], text = "hi"}]: two[0].tell(id, bad.merged({type = "note"})); drain(id)
	expect(b.box.size() == 2, "nonsense is thrown away"); two[0].tell(id, {type = "note", mid = F.random(6), kind = "idea", text = "ok then", at = "soon", title = 5, about = null}); drain(id); expect(b.box.size() == 3 and b.box[2].title == "", "missing facts do no harm")
	var before: int = b.box.size(); for i in 320: b.into_box({mid = "%012x" % i, about = "", title = "", kind = "idea", text = "y", ver = "", app = "", os = "", at = 0}, id, "Dre")
	expect(b.box.size() == 300, "one friend cannot fill the box without end"); b.box.resize(before); b.box[0].done = true; b.save(); expect(b.waiting() == 2, "done ones no longer count"); expect("- [problem]" in b.as_text() and "RINGSIDE II" in b.as_text() and not "More stages" in b.as_text(), "the open ones as text")
	var again = load("res://feedback.gd").new(); again.store = b.store; root.add_child(again); again.setup(two[1].settings, two[1]); expect(again.collects and again.box.size() == before and again.box[0].done, "still there after a restart")
	b.write("recoil", "CR8V Recoil", "0.1.0", "0.22.0", "thoughts", "my own note"); expect(b.box[-1].who == "You", "my own notes are in my box")
	quit(failures)
var post := []
func pass_on(_id): 
	for n in 2: two[n].wires.queue_free(); var w = Stub.new(); w.posted = post; w.from = n; two[n].wires = w
class Stub extends "res://wires.gd":
	var posted: Array
	var from: int
	func _process(_dt): pass
	func send(to, sealed): posted.append([from, to, sealed])
	func trust(_p): pass
	func wake(_p): pass
func drain(_id):
	while not post.is_empty(): var q: Array = post.pop_front(); two[1 - q[0]].receive(two[q[0]].me, JSON.parse_string(JSON.stringify(q[2])), Time.get_ticks_msec())
