extends RefCounted
# What a fighter is told to do, by hands (hands.gd) or by a mind. The rules read nothing else, so a foe can do whatever the player can.
var way := Vector3.ZERO          # where to, in the world, length 0 to 1 (the stick)
var sprint := false
var guard := false
var light := false               # still held: the bow stays drawn
var heavy := false               # still held: charges
var at := Vector3.ZERO           # the point under the cross, when aiming
var foe: Node3D                  # looked at (locked on)
var pressed := ""                # newest press: light, heavy, roll, jump, drink, next or the name of a weapon; a foe presses the name of a blow
var age := 0.0                   # seconds since then

func press(what: String) -> void: pressed = what; age = 0.0
func forget() -> void: pressed = ""
func tick(dt: float, kept: float) -> void:
	if pressed == "": return
	age += dt
	if age > kept: pressed = ""
