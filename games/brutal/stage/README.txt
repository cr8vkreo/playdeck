THE STAGE (artist).   Its name for the menu:  Bellbreak Roof
A city roof and the bell temple Veldgrom was tied to, torn into each other in a storm.

	var stage := (load("stage/Stage.tscn") as PackedScene).instantiate(); add_child(stage)

It brings its own light, shadow and air (WorldEnvironment): do not add others. No .import files are needed.
The floor is y = 0, the fight is on z = 0, x from -8 to 8. The floor art reaches from x -13 to 13.
Made for a camera at z 5 to 8, y 1.2 to 2.4, FOV 36 to 46. The layers shift by themselves when it moves.
	stage.running = false                  everything stands still (hitstop, pause); stage.step(1.0 / 60) moves it on by one tick
	stage.lightning(1.0)                   a flash behind the clouds (heavy thunder moves, KO)
	stage.dim(0.3)   stage.dim(1.0)        dark during a super, and back
