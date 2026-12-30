EFFECTS (artist). Everything is in fx.gd. No .import files are needed.

	const Fx := preload("fx/fx.gd")
	var f := Fx.make("spark_h")            Fx.make(name, coat, blood)   coat 1 = second colours, blood false = pale dust instead
	add_child(f); f.position = Vector3(x, y, 0); f.scale.x = face        (face -1 mirrors it)

It plays once and removes itself. Every effect stands still when the game does:
	f.speed = 0.0                          frozen (hitstop), 1.0 goes on
	f.auto = false; f.step(1)              or: you move it on, one tick at a time
Looping ones (dart, fire_ball, bolt_ball, wick) go on until  f.end()  lets them go out.
Fx.names_for(event)                        the names that fit an event of EVENTS.txt, main one first, blood second
Fx.has(name)                               is there such an effect

Names from moves/*.json: ash_double bell_glow black_sky blade_trail bolt bolt_pillar cut_dark cut_lines dart dust ember_burst ember_floor
	ember_h ember_m fire_column flint_spark floor_crack floor_ring floor_wave grab launch lights_out rod_glow sky_split spark_h spark_l
	spark_m spark_wheel storm_dome storm_trail super_flash thunderclap
More: block_l block_h blood_l blood_m blood_h armor wall_hit tech ko speed_lines fire_ball fire_slash fire_trail bolt_ball wick

On the floor (y = 0): bolt bolt_pillar floor_crack floor_ring floor_wave ember_floor fire_column fire_trail dust storm_dome
At the middle of the body: ash_double cut_dark cut_lines grab          All others: at the place of the hit or on the bone.
black_sky lights_out sky_split super_flash bring a dark sheet behind the fighters: place them at the camera's x, y 0 to 1.
