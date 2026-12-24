extends RefCounted
# Building a level: a cursor, something in the hand, and a way back.
const Tiles := preload("tiles.gd")
const TABS := [["ground", "GROUND"], ["things", "THINGS"], ["danger", "DANGER"], ["places", "PLACES"], ["stickers", "STICKERS"]]
var data := {}; var slot := -1; var saved := true; var cur := Vector2(4, 3); var hand := "#"; var st := {id = 0, size = 1.8, turn = 0.0, tone = 1}; var past: Array = []; var stage: Variant; var ring: Node; var eye := Vector2(10, 7); var span := 26.0; var hold := 0.0; var way := Vector2i.ZERO; var last := Vector2i(-99, -99); var busy := false; var note := ""; var note_t := 0.0; var stale := false
func open(d: Dictionary, s: int) -> void: data = d.duplicate(true); slot = s; saved = true; past.clear(); cur = Vector2(4, 3); eye = Vector2(10, 7); stale = true
func w() -> int: return data.rows[0].length()
func h() -> int: return data.rows.size()
func tell(s: String) -> void: note = s; note_t = 2.2
func tab() -> int: return 4 if hand.begins_with("st") else ["ground", "things", "danger", "places"].find(Tiles.ALL[hand][3])
func items(t: int) -> Array: return Tiles.of(TABS[t][0]) if t < 4 else range(Tiles.STICKERS.size()).map(func (i: int) -> String: return "st%d" % i)
func take(k: String) -> void:
	hand = k; if k.begins_with("st"): st.id = int(k.substr(2))
func next(d: int) -> void:
	var l := items(tab()); take(l[posmod(l.find(hand) + d, l.size())])
func next_tab(d: int) -> void: take(items(posmod(tab() + d, 5))[0])
func name_() -> Array: return ["Sticker: " + Tiles.STICKERS[st.id], "Behind the level, just to look at"] if hand.begins_with("st") else [Tiles.ALL[hand][0], Tiles.ALL[hand][1]]
func at(c: Vector2i) -> String: return data.rows[h() - 1 - c.y][c.x] if c.x >= 0 and c.y >= 0 and c.x < w() and c.y < h() else ""
func keep() -> void: past.append([data.rows.duplicate(), data.stickers.duplicate(true)]); saved = false; if past.size() > 60: past.pop_front()
func undo() -> bool:
	if past.is_empty(): return false
	var p: Array = past.pop_back(); data.rows = p[0]; data.stickers = p[1]; stale = true; saved = false; cur = cur.clamp(Vector2.ZERO, Vector2(w() - 1, h() - 1)); return true
func write(c: Vector2i, k: String) -> void:
	var was := at(c); if was == "" or was == k: return
	var y := h() - 1 - c.y; var r: String = data.rows[y]; data.rows[y] = r.substr(0, c.x) + k + r.substr(c.x + 1)
	if plain(was) and plain(k) and stage: stage.put(c, k)
	else: stale = true
static func plain(k: String) -> bool: return not k in ["P", "G", "1", "2", "3", "4", "5", "I", "H", "V", "f", "O"]
# Some things there are only a few of: the oldest makes room.
func room(k: String) -> void:
	var most: int = {"P": 1, "G": 1, "I": 1, "O": 3}.get(k, 9999); if most == 9999: return
	var there: Array = []
	for y in h(): for x in w(): if at(Vector2i(x, y)) == k: there.append(Vector2i(x, y))
	while there.size() >= most: write(there.pop_front(), ".")
func paint(first: bool) -> void:
	if hand.begins_with("st"):
		if first and data.stickers.size() < 200: keep(); data.stickers.append([st.id, cur.x + 0.5, cur.y + 0.5, st.size, st.turn, st.tone]); stale = true; ring.sounds.play("put")
		return
	var c := Vector2i(cur); if not first and c == last: return
	if first: keep()
	last = c; if at(c) != hand: room(hand); write(c, hand); ring.sounds.play("put", 0.0, 1.0 + 0.1 * fmod(c.x * 0.37, 1.0))
func erase(first: bool) -> void:
	var c := Vector2i(cur)
	if hand.begins_with("st"):
		if not first: return
		var best := -1; var far := 1.6
		for i in data.stickers.size(): var q: Array = data.stickers[i]; var d := Vector2(q[1], q[2]).distance_to(cur + Vector2(0.5, 0.5)); if d < far: far = d; best = i
		if best >= 0: keep(); data.stickers.remove_at(best); stale = true; ring.sounds.play("wipe")
		return
	if not first and c == last: return
	if first: keep()
	last = c; if at(c) != ".": write(c, "."); ring.sounds.play("wipe")
func resize(nw: int, nh: int) -> void:
	nw = clampi(nw, Tiles.LEAST_W, Tiles.MOST_W); nh = clampi(nh, Tiles.LEAST_H, Tiles.MOST_H); keep(); var ow := w(); var goal := "G" if "G" in "".join(data.rows) else ""
	for i in h(): var r: String = data.rows[i]; data.rows[i] = r.left(nw) if nw < ow else r + (r[ow - 1] if r[ow - 1] in ["#", "=", "w"] else ".").repeat(nw - ow)
	while data.rows.size() < nh: data.rows.push_front(".".repeat(nw))
	while data.rows.size() > nh: data.rows.pop_front()
	if goal != "" and not "G" in "".join(data.rows): tell("The finish was cut off. Put a new one down")
	data.stickers = data.stickers.filter(func (q: Array) -> bool: return q[1] < nw and q[2] < nh); stale = true; cur = cur.clamp(Vector2.ZERO, Vector2(nw - 1, nh - 1))
# d: where the stick points. One cell at a time, then faster.
func step(dt: float, d: Vector2i, go: bool, went: bool, rub: bool, rubbed: bool) -> void:
	note_t = maxf(0.0, note_t - dt); hold = hold + dt if d != Vector2i.ZERO and d == way else 0.0
	if d != Vector2i.ZERO and (d != way or hold > 0.24):
		if d == way: hold -= 0.045
		cur = (cur + Vector2(d)).clamp(Vector2.ZERO, Vector2(w() - 1, h() - 1)).floor()
	way = d; if go: paint(went)
	elif rub: erase(rubbed)
	view(dt)
func view(dt: float) -> void:
	var tall: float = span / stage.aspect; var half := Vector2(span * 0.5 - 5.0, tall * 0.5 - 4.0).max(Vector2(1, 1)); var to := eye; to.x = clampf(to.x, cur.x + 0.5 - half.x, cur.x + 0.5 + half.x); to.y = clampf(to.y, cur.y + 0.5 - half.y, cur.y + 0.5 + half.y + 1.5)
	to.x = clampf(to.x, minf(span * 0.5 - 1.0, w() * 0.5), maxf(w() - span * 0.5 + 1.0, w() * 0.5)); to.y = clampf(to.y, minf(tall * 0.5 - 3.6, h() * 0.5), maxf(h() - tall * 0.5 + 2.2, h() * 0.5)); eye = eye.lerp(to, 1.0 - exp(-9.0 * dt)); stage.eye = eye; stage.span = span; stage.hold = true
