extends RefCounted
# Anything that falls and bumps into things. The point is the middle of its feet.
var p := Vector2.ZERO
var v := Vector2.ZERO
var half := 0.31
var tall := 0.95
var ground := false
var wall := 0                    # -1 left, 1 right
var ride: Variant = null
var under := 0                   # the letter it stands on
var drop := 0.0                  # falls through shelves for this long
var head := Vector2i(-1, -1)     # the cell it hit with its head
func mid() -> Vector2: return p + Vector2(0, tall * 0.5)
func box() -> Rect2: return Rect2(p.x - half, p.y, half * 2.0, tall)
func meets(o: Variant) -> bool: return absf(p.x - o.p.x) < half + o.half and p.y < o.p.y + o.tall and o.p.y < p.y + tall
