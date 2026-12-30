THE FIGHTERS (artist): fighters/thunder and fighters/ninja, each body.glb (no textures inside), color0.jpg, color1.jpg, mask.jpg, dress.gd.
	dress.gd: dress(body) once, then coat(body, 0 or 1).      More, for the game, in dresser.gd:
	const Look := preload("fighters/dresser.gd")
	Look.put(body, "power", 1.0)     0..1 cracks and scars flare: use it on attacks (about 0.6), supers and Outbreak (1.0)
	Look.put(body, "flash", 1.0)     0..1 the whole figure white (hit), with "flash_color" another colour (armour)
	Look.put(body, "dark", 1.0)      0..1 burnt
	Look.put(body, "clock", seconds) lets the glow flicker; stop it in hitstop
	Look.freeze(body, true)          hitstop for braid, ropes, coat tails and flame
	Look.face(body, "shout", 1.0)    shout hurt blink, thunder also snarl, ninja also grin blow; "" = calm
	Look.shape(body, "slide", 1.0)   thunder: the copper rings slide forward 80 mm
	Separate meshes: thunder Bell Clapper Gauntlet Rods Body, ninja KnifeLeft KnifeRight Basket BraidTip Body.
