# What the rules tell, and what they need

## Listening
`Ring.tscn` looks for `res://ui/hud.gd`, `res://sfx/sounds.gd` and `res://fx/fx.gd`. If the file is there, it makes one with `new()`, adds it as a child and calls **`listen(ring)`** once. Until then plain stand-ins from `play/plain/` do the work: `hud.gd` replaces the bars, `sounds.gd` the sounds, `fx.gd` trail and sparks. Listeners only listen, they change nothing.

```gdscript
extends Node
func listen(ring: Node) -> void:
	ring.events.hit.connect(func(kind, strength, place, direction): pass)
```
From `ring`: `events`, `player`, `foes`, `eye` (the camera; `eye.foe` = locked on), `hands` (`hands.pads` = last touched a controller), `arena`, `stone` (`stone.called`, signal `near_mark(who)`: the player stands at the mark that calls `who`, "" when he leaves it; Use calls), `waves` (`waves.on` = endless foes run, `waves.beaten`).
The bow: `player.bow.has()` it is in his hand, `up` he aims (show the cross in the middle of the screen, the arrow goes there and falls a little on the way), `drawing()`, `power` 0 to 1, `arrows`. Stand-in for all of it: `play/plain/bars.gd`.
The flask: `player.flask.left` sips, `flask.on` he drinks (`flask.t` seconds since the button; `flask.f` its numbers).
From `player` and each foe: `health`, `health_all`, `breath` (may go to -20), `stance`, `stance_all`, `state`, `weapon`, `tall`, `bag` (weapons he carries), `sort` and `mind` (foes only: "straw", "soldier", "knight"; `mind.awake` = he has seen the player), `figure` (`figure.arm` = the weapon, `figure.blade()` = [grip, Base, Tip] in the world).

## Signals of `ring.events`
All are sent in the rules' tick, 60 a second. Places and directions are in the world, in metres.

| Signal | When | Arguments |
|---|---|---|
| `swung(who, weapon, blow, strength)` | 0.06 before the blade cuts: the whoosh | `weapon` "great", "axe", or for a foe its kind, "soldier", "knight"; `blow` its name in `data/moves.json`; `strength` "small", "large", "down" |
| `readied(who, weapon, blow, strength)` | a foe begins a blow that can be read, 0.4 to 1.35 before it cuts: a breath, a clank | |
| `armed(who, weapon)` | another weapon is in the hand, 0.22 after the press | |
| `died(who)` | falls for good; the player stands at the start again 2.0 later | |
| `cut(who, blow, on)` | the cut begins and ends: the trail | `on` true, then false. Always ends, also when he is struck |
| `hit(kind, strength, place, direction)` | a blade meets something | `kind` "cloth", "steel", "stone", or what the solid thing says of itself: metadata `kind` on its StaticBody3D, for arrows only (for example "straw" on a target); `direction` the way of the blade or the arrow, length 1: sparks fly there |
| `struck(by, whom, damage, stop)` | once for each body hit, with `hit` | `stop` seconds of standing still |
| `blocked(who, place, direction)` | `who` guarded a blow | |
| `broken(who, what)` | | `what` "guard" or "stance". A foe whose stance breaks kneels open for 2.6 (`state` "open"): show it, light is now the deep blow |
| `landed(height)` | the player is on the ground again | metres fallen from the highest point |
| `jumped(who)`, `rolled(who, back)` | at the start | `back` = step backwards |
| `stepped(who, place, speed)` | a foot is set down, seen in the picture | `speed` 0 to 6.4: loudness |
| `locked(whom)` | lock on, off or to the next | `null` = off |
| `fell(who)` | out of the world | |
| `drew(who, power)` | he begins to draw (`power` 0.0), and once more when an aimed or heavy shot is full (1.0). A quick shot sends only the first | |
| `loosed(who, power, place, direction)` | the string is let go | `power` 0.4 to 1; `place` the tip of the arrow |
| `dry(who)` | wanted to shoot, no arrow left | |
| `took(id)` | picked up. Now only `"arrow"`: one of his own, whole again (every second one that hit). Other things: step 2 | |
| `came(who)` | an endless foe appears, at least 10 m away, 14 m if in sight | |
| `beaten(count)` | endless foes: how many fell in this life. 0 = it begins again | |
| `healed(who, much)` | the player gained health: a sip from the flask (45), or endless foes: after every third one 40 and 5 arrows. `much` = what he really gained | |
| `sipped(left)` | the flask: a sip went down, 0.75 after the button (`left` = sips that are left, just before `healed`); full again, when somebody is called at the stone and after death (3); he wanted to drink and it is empty (0 once more) | |
| `entered(who)` | Ithrane gets up from its knee: now name, bar and music. 2.2 after it was called; after a death when the player comes within 12 m or shoots. It strikes 1.3 later at the earliest | |
| `phase(who, n)` | it changes: 2 = second phase. **Not sent yet**, comes with step B2 | |
| `sign(who, on)` | before the one blow with a false rhythm: `false` all eyes of the rings shut (the blow begins), `true` they spring open, always 0.40 before the blade comes: roll now. Nothing else uses it | |
| `waved(kind, place, from, to, speed)` | something runs out over the floor in a circle | `kind` "quake" the ring of fire (0.35 high), "beat" the wings, "land" it came down; `from`, `to` radius in metres; `speed` metres a second, 0 = the whole circle at once, for 0.10 |
| `marked(place, radius, seconds)` | here something lands in so many seconds: Ithrane, when it is called (1.7) and in its flight (0.30, from then on the place no longer changes) | |

## Ithrane (`play/foes/ithrane.gd`), and what replaces the plain figure
`sort` is "ithrane", `state` also "come" (falls from the sky, lands 1.7, on its knee until 2.2) and "kneel" (waits after a death). `readied`, `swung`, `cut`, `struck` come as with every foe; names of the blows: reap, back, fall, fall_held, fall_end, mow, quake, descent, beat. `veiled()`: the second pair of wings is before it, arrows do 0.3.
Each file is taken as soon as it is there, one by one, no code needed:
- `people/ithrane/body.glb`: **3.50 m tall itself**, rules as below. Until then a plain figure.
- `people/ithrane/wings.glb`: clips `folded`, `veil`, `open`, `beat`, `glide`, `torn` for the wing bones of body.glb (`Wing1L_a` ...), on the skeleton `%GeneralSkeleton`, as AnimationLibrary or scene. Used only when the body has the bone `Wing1L_a`; otherwise six boxes. They must not move the 52 bones of the body.
- `people/ithrane/ring_outer.glb`, `ring_inner.glb`: origin in the middle, axis +Z; a ShaderMaterial with the value `eyelid` (0 shut, 1 wide).
- `arms/ithrane.glb`: in the player's size (`Base` y 0.10, `Tip` 1.80, `Grip2` -0.20); the game draws it 1.944 times larger.
- The ring of fire is a plain orange band until `fx/fx.gd` has a function named `waved`; the dark disc under it when it flies is drawn by `foes/ithrane_look.gd`.

## Body: `people/<name>/body.glb` (the player is `keeper`, the foes `soldier` and `knight`)
- One `Skeleton3D` with the bone names of Godot's `SkeletonProfileHumanoid` (`Hips`, `Spine`, ... all fingers). In a glb the names must already be these, or be mapped by the import's BoneMap. The names the game cannot do without: Hips, Neck, Head, both Hand, UpperArm, LowerArm, UpperLeg, LowerLeg, Foot, Toes. A missing one gives a warning `SKELETON:`.
- **Rest pose: T-pose with the rest rotations of that profile** ("Fix Silhouette" and "Overwrite Axis" in the import). The clips hold rotations against it; another rest twists every limb.
- Looks to **+Z**, origin on the floor between the feet, metres, player and soldier 1.80-1.82 tall, Tide Knight 2.05. The toe bone lies near the floor, as it tells the game when a foot stands. Scale 1 on everything.
- An AnimationPlayer in the file is thrown away. Everything on the skeleton is drawn; armour pieces are skinned to the same bones.
- Hips to foot, bone by bone, decide how deep he can stand: no legs that are fully straight in the rest pose.

## Weapon: `arms/<name>.glb` (now `arms/greatsword.glb` and `arms/axe.glb`)
- Origin = middle of the **right** hand's grip. Blade along **+Y**, edges along **+X and -X**, flat along Z.
- Three empties, straight on the Y axis: `Base` where the blade begins to cut (stand-in 0.22), `Tip` its point (1.62), `Grip2` the middle of the **left** hand (-0.20). They are what hits: move them and the reach changes, no code needed.
- The grip needs room for the left hand from -0.10 to -0.28: at a full stretch the hand slides up to 0.10 towards the right one. Thickness of the grip 0.03 to 0.035.
- **Axe**, one hand: `Base` 0.42 and `Tip` 0.82 on the Y axis, the edge towards **+X**; no `Grip2` needed (`"hands": 1` in `moves.json`). Soldier and Tide Knight carry the same two files; the knight's is drawn 1.139 times larger with him.
- **Bow** `arms/bow.glb`, as it is now: origin = middle of the **left** hand's grip, limbs along **+Y and -Y**, shoots towards **+Z**. Bones `Upper1` to `Upper3`, `Lower1` to `Lower3` and `String` in one skeleton; empties `Nock` (middle of the string, now 0, 0, -0.113) and `Rest` (where the arrow lies, 0, 0.03, 0.018). The string is part of the mesh, its middle on the bone `String`, its ends on the last limb bones at y +-0.717, z -0.113 (other places: empties `Top` and `Bottom`). The game bends the limbs until the string, which does not stretch, reaches his fingers: about 0.55 back. No animation needed.
- **Arrow** `arms/arrow.glb`: origin = nock, flies towards **+Y**, 0.812 long to the point (empty `Tip`). At full draw 0.1 of it stands out before the bow. In walls and bodies the last 0.10 disappears.
- **Sockets**: the hands have them, made by the game. Nothing to put into the body file. A place on back or hip for a second weapon comes with step 2.

## Arena
A scene with empties `Start`, `Foe_<kind>_<n>` (kinds: `data/foes.json`) and, if foes are to be called, `Stone_soldier`, `Stone_knight`, `Stone_both`, `Stone_nobody`, `Stone_ithrane` (if it is missing it is put at (-3.9, 0, 7.2)), `Stone_endless` (this one runs when the player enters; if it is missing, one without letters is put beside the first mark, 1.2 m further); without them every foe is there from the beginning. Foes find their way over everything solid by Godot's navigation, baked when the arena starts (their -Z does not matter, their **+Z** is where he looks), solid things on collision layer 1. `Ring.tscn` opens `world/arena.tscn`; the plain yard: `-- --arena=res://play/yard/Yard.tscn`.
Ithrane comes down at `Foe_ithrane_1`, or at (0, 0, -6) when there is none.
**Endless foes** (`data/waves.json`) come from empties `Come_*` if the arena has any, for example in a gate, on the floor where one can walk; never nearer than 10 m to the player. Without them, and while he is near all of them, from any floor out of his sight that leads to him.
