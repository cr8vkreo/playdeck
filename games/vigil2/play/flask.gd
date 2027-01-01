extends RefCounted
# A small flask with a few sips (data/feel.json "flask"). Rules only. It heals when the sip is down, not when the button is pressed; who is hit before keeps the sip.
const NEAR := 0.0001
const Moves := preload("moves.gd")
var who: Node3D; var f: Dictionary = Moves.feel.flask; var left := 0; var on := false; var t := 0.0; var drunk := false
func fresh() -> void: drop(); fill()
func fill() -> void:
	if left == int(f.sips): return
	left = int(f.sips); if who and who.events and who.bag.size() > 0: who.events.sipped.emit(left)
func drop() -> void: on = false; t = 0.0; drunk = false
func allows(what: String) -> bool: return not on or what == "out" and t >= f.roll - NEAR
func begin() -> void:
	who.orders.forget(); if left <= 0: who.events.sipped.emit(0); return          # empty: say so
	who.end_cut(); who.go("ground"); who.blow = {}; who.blow_id = ""; who.sprinting = false; who.pivot = 0.0; who.guard_t = 0.0; who.bow.drop(); on = true; t = 0.0; drunk = false
func tick(dt: float) -> void:
	if not on: return
	t += dt
	if not drunk and t >= f.healed - NEAR: drunk = true; left -= 1; var had: float = who.health; who.health = minf(who.health_all, had + float(f.health)); who.events.sipped.emit(left); who.events.healed.emit(who, who.health - had)
	if t >= f.all - NEAR: drop()
func raised() -> float: var m: Array = f.mouth; return smoothstep(m[0], m[1], t) * (1.0 - smoothstep(m[2], m[3], t)) if on else 0.0          # how far the hand is at the mouth
