# The library: how to give a game its movements

One body of movements for every game here, 3D or flat. Real recordings and hand-made pieces, all on the same 22 bones, all able to follow one another. Look a movement up in `CATALOGUE.md`, or by words: `Moves.find("kick high right")`.

## Put it in a game (a game package stands alone, so files are copied)
1. `python3 tools/library/pick.py library/moves games/NAME/moves.txt idle walk run …` writes one file with only the movements the game uses.
2. Copy `library/play/*.gd` that are needed: always `moves.gd` and `actor.gd`; `body.gd` for a 3D skeleton, `flat.gd` for a side view, `hits.gd` for blows.
3. Blades and tools: `library/kit/blades.txt` with `things.gd`; surfaces: `library/kit/stuff/`.

## Move somebody
```
Moves.open("res://moves.txt")
var b := Body.new(); add_child(b); b.setup(skeleton)
b.actor.play("jog")                       # joined to whatever came before, no jump
b.actor.go("sit_down")                    # the same, but gets up / climbs off / lies down first
b.actor.roam(way, "idle", ["walk", "jog", "sprint", "walk_back", "walk_left", "walk_right"])
b.actor.over("rifle_aim")                 # upper body only
b.step(delta); position += b.motion       # the feet decide how far; they do not slide
```
`python3 tools/library/pick.py library/moves --find kick high` looks from outside.
`actor.reach.r = [place, how_much, turn]` puts a hand exactly on something (a rail, a ball, a lapel, a door handle).

## Blows
A blow is the way the blade, fist or shin really takes, frame to frame. `hits.start(actor, {limb = "hand_r", r = .06})` or `{hold = "r", low = .15, high = .95, r = .03}`, then `hits.test(foes)` every frame. Never use a circle in front of somebody. `may_leave()` says when a movement can be broken off.

## Rules for what is playable
1. **At once.** A press shows within 2 frames; a press up to 0.2 s early is remembered.
2. **Never stuck.** Every state has a way out by itself. After a blow has landed or missed, moving, guarding or the next blow ends it at the marked place, and killing somebody never leaves the player frozen.
3. **No free escape.** A blow that is on its way cannot be turned into a guard. A parry needs a fresh press.
4. **Feet stand, hands hold.** No sliding soles; both hands on what they hold; a grab puts the hand on the arm or the cloth it grabs.
5. **Nothing goes through anything.** Bodies, limbs, walls, weapons, cars. Every game has `check_solid.gd` that measures it.
6. **A hit is felt** on the same frame: both stop for 3 to 7 frames, the struck part moves the way it was struck, sound, a spark at the place, a small push of the camera.
7. **Only what a person can do.** Weight goes over a foot before the other lifts; hips lead, then shoulders, then hands.
8. **Everything visible at once** in a choice. No arrows left and right to go through characters.
9. Works from the first press with a controller, a keyboard, and both together; nothing on L3 and R3.
10. Before publishing: the game's own suite, `check_hands`, `tests/mash.sh GAME` (random hands through every mode, then: does the player still listen, does the pause open, does the way home work), `tests/feel.sh GAME` (how many pictures until a press shows), `tests/finished_game.sh`, and somebody looks at pictures of every movement.

## "CR8V GAMES presents"
Every game opens with it, in its own fonts, colours and movement: `presents.gd` in the game's folder, three seconds at most, called at the end of `_ready`. Any button skips it and chooses nothing in the menu; it is cut short when another player waits. A new game copies one from another game and writes its own `LONG`, `HITS` and `paint()`; the rest stays the same in all of them, which `tests/presents.sh` checks.

## Check the library itself
`godot --headless --path library -s view/check.gd` (feet, joins, ways between postures, every blow lands).
Pictures: `view/scenes.gd`, `view/flat.gd`. Build: `python3 tools/library/compile.py library/moves [family …]`, then `catalogue.py`.
