extends SceneTree
# Presses the real d-pad on every button of every page: left and right stay in
# their row, and everything can be reached.
var bad := 0
var lib
func _initialize(): go.call_deferred()
func expect(ok: bool, story: String):
	print("PASS " if ok else "FAIL ", story)
	bad += int(not ok)
func spots() -> Array:
	return lib.ui.find_children("*", "Control", true, false).filter(func (c): return c.focus_mode == Control.FOCUS_ALL and c.is_visible_in_tree() and not c.is_queued_for_deletion() and not (c is BaseButton and c.disabled))
func called(c: Control) -> String:
	var r := c.get_global_rect()
	return "%s (%d,%d)" % [c.text if "text" in c and c.text != "" else c.get_meta("game", "-"), r.position.x, r.position.y]
func press(b: int) -> Control:
	for down in [true, false]:
		var e := InputEventJoypadButton.new()
		e.button_index = b; e.pressed = down
		root.push_input(e)
	return root.gui_get_focus_owner()
# How much of the lower one lies level with the other.
func level(a: Control, b: Control) -> float:
	var p := a.get_global_rect(); var q := b.get_global_rect()
	return (minf(p.end.y, q.end.y) - maxf(p.position.y, q.position.y)) / minf(p.size.y, q.size.y)
func walk(name: String, strict := true):
	await process_frame
	var start: Control = root.gui_get_focus_owner()
	var all := spots()
	if all.is_empty(): return
	if start == null: start = all[0]
	var jumps := []
	var seen := {start: true}
	var todo := [start]
	while not todo.is_empty():
		var at: Control = todo.pop_back()
		for b in [JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_RIGHT, JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_DOWN]:
			# At the ends of a long shelf the page turns; go() looks at that.
			var side: NodePath = {JOY_BUTTON_DPAD_LEFT: at.focus_neighbor_left, JOY_BUTTON_DPAD_RIGHT: at.focus_neighbor_right}.get(b, NodePath())
			if at.has_meta("game") and not side.is_empty() and at.get_node(side) == at: continue
			at.grab_focus()
			var to := press(b)
			if to == null or to == at: continue
			if b in [JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_RIGHT] and level(at, to) < 0.5: jumps.append(["left ", "right "][int(b == JOY_BUTTON_DPAD_RIGHT)] + called(at) + " -> " + called(to))
			if not seen.has(to): seen[to] = true; todo.append(to)
	var lost := all.filter(func (c): return not seen.has(c)).map(called)
	if strict: expect(jumps.is_empty(), "%s: left and right stay in the row%s" % [name, "" if jumps.is_empty() else "\n     " + "\n     ".join(jumps)])
	elif not jumps.is_empty(): print("     ", name, " steps across columns: ", ", ".join(jumps))
	expect(lost.is_empty(), "%s: all %d reachable%s" % [name, all.size(), "" if lost.is_empty() else ", not " + ", ".join(lost)])
	start.grab_focus()
func go():
	lib = load("res://Library.tscn").instantiate()
	root.add_child(lib)
	await process_frame
	var s = lib.store
	expect(lib.releases.read_feed(FileAccess.get_file_as_string(OS.get_cmdline_user_args()[0])), "feed is read")
	lib.releases.read.emit()
	lib.change(13)
	for shelf in ["games", "beta", "mine"]:
		s.show_shelf(shelf); await walk("store, " + shelf)
	# Over the end of the row is the next page, and back again.
	s.show_shelf("beta"); await process_frame
	var name_at := func (): return root.gui_get_focus_owner().get_meta("game", "?")
	var row: Array = s.shown().map(func (e): return e.id)
	expect(name_at.call() == row[0], "the shelf starts at the first case")
	var ok := true
	for i in range(1, row.size()): press(JOY_BUTTON_DPAD_RIGHT); ok = ok and name_at.call() == row[i]
	press(JOY_BUTTON_DPAD_RIGHT); expect(ok and name_at.call() == row[-1], "right goes through all %d cases and stops at the last" % row.size())
	for i in range(row.size() - 2, -1, -1): press(JOY_BUTTON_DPAD_LEFT); ok = ok and name_at.call() == row[i]
	press(JOY_BUTTON_DPAD_LEFT); expect(ok and name_at.call() == row[0], "left goes all the way back")
	for id in s.entries("beta").slice(0, 3).map(func (e): return e.id) + ["ringside"]:
		s.look_at(id); await walk("store, page of " + id)
	s.leave()
	for t in [1, 2, 3, 5, 6, 7, 8, 9, 10, 11, 12, 14, 15, 16, 17]:
		lib.change(t); await walk("page %d" % t, false)
	print("ROWS ", "all good" if bad == 0 else "%d WRONG" % bad)
	quit(int(bad > 0))
