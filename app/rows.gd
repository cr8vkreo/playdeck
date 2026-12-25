extends RefCounted
# Says which control is next to which. Without it the d-pad picks whatever is
# nearest, which is often a button of another row.

# Left and right stay among the controls that lie level with each other and stop
# at the ends; up and down go to the nearest one of the rows beside them.
static func tie(all: Array):
	var at := {}
	for c in all: at[c] = c.get_global_rect()
	for c in all:
		c.focus_neighbor_left = c.get_path_to(beside(c, at, -1))
		c.focus_neighbor_right = c.get_path_to(beside(c, at, 1))
		c.focus_neighbor_top = c.get_path_to(beyond(c, at, -1))
		c.focus_neighbor_bottom = c.get_path_to(beyond(c, at, 1))

# The same for pages made of columns: only what has a neighbour in its row is
# told so, the rest may step across to the next column.
static func mend(all: Array):
	var at := {}
	for c in all: at[c] = c.get_global_rect()
	for c in all:
		var l := beside(c, at, -1)
		var r := beside(c, at, 1)
		if l != c: c.focus_neighbor_left = c.get_path_to(l)
		if r != c: c.focus_neighbor_right = c.get_path_to(r)

# Whatever can take the cursor inside a page.
static func of(page: Control) -> Array:
	return page.find_children("*", "Control", true, false).filter(func (c): return c.focus_mode == Control.FOCUS_ALL and c.is_visible_in_tree() and not (c is BaseButton and c.disabled))

static func level(p: Rect2, q: Rect2) -> bool:
	return minf(p.end.y, q.end.y) - maxf(p.position.y, q.position.y) >= 0.5 * minf(p.size.y, q.size.y)

static func beside(c: Control, at: Dictionary, way: int) -> Control:
	var best := c
	var least := INF
	for o in at:
		var step: float = (at[o].get_center().x - at[c].get_center().x) * way
		if o != c and step > 1.0 and step < least and level(at[c], at[o]):
			best = o
			least = step
	return best

static func beyond(c: Control, at: Dictionary, way: int) -> Control:
	var best := c
	var least := INF
	var p: Rect2 = at[c]
	for o in at:
		var q: Rect2 = at[o]
		if o == c or (q.get_center().y - p.get_center().y) * way <= 1.0 or level(p, q): continue
		var down := maxf(0.0, q.position.y - p.end.y if way > 0 else p.position.y - q.end.y)
		var over := maxf(0.0, maxf(q.position.x - p.end.x, p.position.x - q.end.x))
		# The middle decides between two that are just as near.
		var far := down + over + absf(q.get_center().x - p.get_center().x) * 0.01
		if far < least:
			best = o
			least = far
	return best
