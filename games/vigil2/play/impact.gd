extends Node3D
# What a blow does to the picture, the controller and the ears: camera push, rumble, and plain stand-ins for trail, sparks and sounds as long as
# fx/fx.gd and sfx/sounds.gd are not there.
const Moves := preload("moves.gd")
const Trail := preload("plain/trail.gd")
const Burst := preload("plain/burst.gd")
const Ears := preload("plain/noise.gd")
const OWN := {fx = "res://fx/fx.gd", sounds = "res://sfx/sounds.gd"}
var eye: Node; var hands: Node; var player: Node3D; var trails := {}; var burst: Burst; var noise: Ears
func begin(ev: Node, eye_: Node, hands_: Node, player_: Node3D) -> void:
	eye = eye_; hands = hands_; player = player_
	if not ResourceLoader.exists(OWN.fx): burst = Burst.new(); add_child(burst)
	if not ResourceLoader.exists(OWN.sounds): noise = Ears.new(); add_child(noise)
	ev.struck.connect(struck); ev.hit.connect(hit)
	ev.cut.connect(func(who: Node3D, _b: String, on: bool) -> void: if burst: trail(who).on = on)
	ev.swung.connect(func(who: Node3D, _w: String, _b: String, strength: String) -> void: if noise: noise.say("swing", who.global_position + Vector3.UP, -4.0, 1.05 if strength == "small" else 0.85))
	ev.readied.connect(func(who: Node3D, _w: String, _b: String, strength: String) -> void: if noise: noise.say("roll", who.global_position + Vector3.UP * 1.4, -9.0, 1.25 if strength == "small" else 0.8))
	ev.armed.connect(func(who: Node3D, _w: String) -> void: if noise: noise.say("roll", who.global_position + Vector3.UP * 1.4, -10.0, 1.4))
	ev.drew.connect(func(who: Node3D, power: float) -> void: if noise: noise.say("roll", who.global_position + Vector3.UP * 1.4, -12.0 if power < 1.0 else -18.0, 0.7 if power < 1.0 else 1.6))
	ev.loosed.connect(func(who: Node3D, power: float, _p: Vector3, way: Vector3) -> void: if noise: noise.say("swing", who.global_position + Vector3.UP * 1.4, -4.0, 1.3); if who == player: eye.kick(-way, 0.02 + 0.02 * power))
	ev.dry.connect(func(who: Node3D) -> void: if noise: noise.say("step", who.global_position + Vector3.UP * 1.4, -8.0, 1.6))
	ev.died.connect(func(who: Node3D) -> void: if noise: noise.say("down", who.global_position, -8.0))
	ev.broken.connect(func(who: Node3D, _what: String) -> void: if noise: noise.say("block", who.global_position + Vector3.UP, 6.0, 0.6))
	ev.stepped.connect(func(_who: Node3D, place: Vector3, speed: float) -> void: if noise: noise.say("step", place, -20.0 + minf(speed, 6.4) * 1.6))
	ev.rolled.connect(func(who: Node3D, _back: bool) -> void: if noise: noise.say("roll", who.global_position, -6.0))
	ev.landed.connect(func(h: float) -> void: if noise and h > 0.3: noise.say("step", player.global_position, -6.0 + minf(h, 6.0), 0.8))
	ev.blocked.connect(func(_who: Node3D, place: Vector3, way: Vector3) -> void: if noise: noise.say("block", place); if burst: burst.hit("steel", "small", place, way))
func trail(who: Node3D) -> Trail:
	if not trails.has(who): trails[who] = Trail.new(); add_child(trails[who]); trails[who].build(who)
	return trails[who]
func hit(kind: String, strength: String, place: Vector3, way: Vector3) -> void:
	if burst: burst.hit(kind, strength, place, way)
	if noise: noise.say(kind, place, 0.0 if strength == "small" else 4.0, 1.0 if strength == "small" else 0.88); if strength == "down": noise.say("down", place, -4.0)
func struck(by: Node3D, whom: Node3D, _damage: float, _stop: float) -> void:
	if by != player and whom != player: return
	if by.bow.has(): if by == player: hands.rumble(0.3, 0.1, 0.05); return
	var strength: String = by.blow.get("strength", "small"); var k: Dictionary = Moves.feel.kick; var way: Vector3 = (by.last_blade[2] - by.figure.blade()[2]) if by.last_blade.size() > 0 else by.forward(); if way.length() < 0.01: way = by.forward()
	eye.kick(-way, k[strength]); hands.rumble(0.35 if strength == "small" else 0.7, 0.3 if strength == "small" else 1.0, k.rumble if strength == "small" else k.rumble_large)
