# The first boss: Ithrane
Same units and marks as `PLAN.md`: metres, seconds, 60 rules a second. **[A]** measured in our own files. **Everything without a mark is a starting guess, to be tuned by playing.** Nothing here is built yet.

**The idea in one line:** a burning, winged thing twice your size that you can only beat by staying close and watching it, because everything you do from afar makes it come to you.

**What would hurt this fight most:** our clips are made for a man of 1.80 m. On a body of 3.5 m half of them pass over the player's head. Measured for this plan, see 3.1. Only clips that really reach him are used below.

## 1. Who it is
**Ithrane, Who Could Not Look Away.** *It came down out of the dark to look at the Great Lamp, loved the light too much, and swallowed what it could.*
It is optional and none of the three who failed the Lamp. On screen we never say angel or demon, and use no real religious name, sign or writing.

### 1.1 Silhouette
From 20 m, against the grey yard: a tall, thin, armoured man-shape, a crown of horns, ragged wings crossed over face and breast, and behind the shoulders two great rings full of eyes. Beautiful from far away, wrong from near.

| Part | Size | Made as |
|---|---|---|
| Body | **3.50 m to the top of the head**, slim, long arms, shoulders 0.95 wide | `people/ithrane/body.glb`, the 52 bones, T-pose, rules of `play/EVENTS.md`. **The file itself is 3.50 m tall**; the game does not enlarge bodies |
| Horns | six, uneven, growing out of the brow like a crown, 0.65 above the head | in the body mesh, on `Head` |
| Face | a calm, handsome stone face, eyelids shut, two ember tracks down the cheeks. Phase 2: lids open, light behind them | in the body mesh; the lids are one blend shape, `open` |
| Dress | close breastplate ending **at the hip bone**, plates on arms, thighs and shins, dark trousers, boots, belt. Legs plainly visible from every side | in the body mesh |
| Wings 1, upper | 2.9 long each; folded they stand 0.6 above the horns, open 6 m across | 3 bones each: `Wing1L_a`, `_b`, `_c`, and `R` |
| Wings 2, **the veil** | 1.7 long; crossed before face and breast in phase 1, torn away in phase 2 | 3 bones each, `Wing2...` |
| Wings 3, lower | 1.1 long, from the small of the back, pointing **back and out**, like broken blades. Never round the hips, never before the legs: together they must not read as a cloak or skirt | 2 bones each, `Wing3...` |
| Rings | outer 3.0 across, inner 2.2, band 0.16 wide; 12 and 8 eyes | two own meshes `people/ithrane/ring_outer.glb`, `ring_inner.glb`, origin in the middle, axis +Z |
| Glaive | the hooked pole the Lamp was once lit with, grown into a blade. **Drawn 4.1 long, blade tip 3.50 from the hand** | `arms/ithrane.glb` in the player's scale; the game draws it 1.944 times larger. `Base` y 0.10, `Tip` 1.80, `Grip2` -0.20, butt end -0.32. The shaft cuts too, on purpose |

**Colours.** Skin like cooled ash, `#CFC8BA`, cracked, embers in the cracks `#FF7A2A`. Armour blackened bronze `#2A2420`, worn gold edges `#8E6B32`. Feathers ash grey at the root, burnt black at the ends. Phase 2: cracks, eyes and blade go to white gold `#FFE2A8`. No red fluids of any kind: when hit it loses ash and sparks.

### 1.2 What moves it
| What | By |
|---|---|
| Body | our clips, as every foe |
| Wings, 16 extra bones | six wing clips made by the artist in Blender on this same skeleton: `folded`, `veil`, `open`, `beat`, `glide`, `torn`; file `people/ithrane/wings.glb`, imported by Godot as an AnimationLibrary. A second `AnimationPlayer` plays them, advanced once a tick **before** `between.keep`, so they are as smooth as the rest. The last bone of each wing trails by `SpringBoneSimulator3D` |
| Rings | `Node3D` `Halo` following `UpperChest` 0.35 behind it, two `MeshInstance3D` turned about their own axis. Phase 1: flat behind it, 12 and -18 degrees a second. Phase 2: tilted 25 and -35 degrees, 70 and -95 a second |
| Eyes of the rings | one `eyelid` value in the rings' shader (0 shut, 1 wide): 0.35 at peace, 1 in phase 2. See the **sign** in 2.4 |
| Fire | `GPUParticles3D`, few and small, on horns, blade and rings; one `OmniLight3D` without shadow in the middle of the rings, range 7 |

**Guide, not a limit:** body 45 000 triangles, wings 35 000, both rings 16 000, glaive 6 000, together about 100 000. The yard draws 1.17 million today, a foe 35 000 [A]. Pictures: body 4096, wings 2048, rings and glaive share 2048; colour, normal and ORM as for the knight. Feathers: cut-out (alpha scissor with alpha antialiasing), never see-through layers. The yard takes 5.9 ms of the GTX 1070 at 1920x1080 with 4x smoothing, 11.9 at worst [A], and 16.7 is there for 60 pictures; what costs is fire over the whole screen, not triangles.

## 2. The fight
### 2.1 Numbers
| | Start | Why |
|---|---|---|
| Health | **2400**, phase 2 at 1200 | a good player should do 9-14 a second: 170-270 s. Tune this first |
| Stance | **120**; own mending: pause 5.0, then 6 a second | with the common rule (13 a second after stance/13) a great sword light is forgotten 2 s later and it would never break: it opens only every 4-5 s. So `stance_mend`, `stance_wait` per foe. Aim: broken every 35-45 s |
| Broken | kneels 2.6, deep blow as always; afterwards it **stands up in 1.2, it does not lie down** (wings in the floor) | |
| Unmoved | no blow but a broken stance stops or turns it; chest and head still jerk | a great sword heavy stops the knight whenever he is not striking; a boss would be juggled |
| Turning | 2.4 rad/s, in the wind-up 150 degrees a second, **ends 0.20 before contact**, always | |
| Walks / runs | 1.7 / 4.4, runs from 7 m on | the same as the player; sprinting gets away |
| Damage | 18 to 42, table 3.2 | reap + back + fall = 98: in phase 1 no combo kills a man in full health. Only all four of the long row in phase 2 do (124) |
| Pause between attacks | 0.5-1.2; phase 2: 0.2-0.7 | |
| **Breather** | after every 4th attack 2.0 of walking and looking; phase 2 every 5th, 1.6 | this is when one drinks |

### 2.2 The flask: yes, a small one
Without it four mistakes end the fight and nobody sees phase 2. On the reserved button, X / R, for **all** fights in the yard.

3 sips, **45 health** each, whole 1.30, healed at 0.75, roll possible from 1.05, walking 1.2 m/s meanwhile. Hit before 0.75: no healing, the sip is kept. Full again on calling somebody at the stone and after death. So a man has 235 health, about 7 mistakes.

### 2.3 What it does against cowards
One rule: **distance and height never help, because it comes by air.**

| You | It |
|---|---|
| drink more than 4 m away | sees the flask at your mouth for 0.30 (it reads what is visible, never a button), then Descent as soon as it is free: blade 1.40 after the drink began at the earliest. You can roll from 1.05, so it is a gamble, not a sentence. Drinking in a breather or right after a long rest is safe |
| stand behind it for 0.6 | Wingbeat, all round |
| stand on the 1, 2 or 3 m ledges (more than 0.9 higher or lower) | Descent, at most every 2.5 s: it lands where you stand. Phase 2: Gaze as well |
| shoot while it walks towards you | in phase 1 the veil takes arrows: damage x 0.3, no stance, a dull clank, feathers fly. **While it strikes or rests arrows do full damage.** Phase 2: the veil is gone, all arrows count and the bare face x 1.8 |
| hide behind a pillar | the stone stops the blade, not the rings on the floor and not Descent |

### 2.4 Fairness
1. Each blow has its own pose, held almost still, and its own sound at the beginning.
2. **The sign:** before the one blow with a false rhythm (Held Fall) all eyes of the rings shut, and spring open **0.40 before contact**, with `bw_glint`. Roll on the eyes. Nothing else ever uses this sign.
3. Rests of 1.2 to 2.0 are real: it does nothing in them, whatever you do.
4. A blow thrown from outside the picture does not happen: if the camera does not see it, it waits up to 1.5 s (Wingbeat and Descent excepted; Descent has a shadow on the floor).

## 3. Blows
### 3.1 Which clips reach a man
Measured on 2026-12-31 for this plan [A]: all blow clips on the knight's body enlarged to 3.50 m, blade as in 1.1, a man of 1.80 standing straight ahead, without the way of the blow. **Stoop** = the trunk bends forward by so many degrees, shared by `Spine`, `Chest`, `UpperChest`.

| Clip | Hits from-to, upright | Best stoop, hits from-to |
|---|---|---|
| `axe/swing_left`, `axe/swing_right` | 2.2-4.6, 1.2-4.4 | **8: 1.4-4.6, 1.0-4.4** |
| `base/deep` | 2.2-5.4 | **8: 2.0-5.4** |
| `great/low_right` | 2.0-5.4, tip 0.03 above the floor | **0** (more goes into the floor) |
| `axe/leap_in` | 1.4-5.0 | **0** |
| `great/up_right` | 2.2-5.4 | **8: 2.2-5.4** |
| `axe/fall_chop` | 2.2-5.4 | **16: 1.8-5.4** |
| `great/slide`, `great/back_right` (reserve) | 1.4-3.2, almost never | 16: 1.2-4.8 both |
| `great/down_left`, `hop_left`, `chop`, `turn_right` | **never** | not usable, nor `level_left`, `steep`, `high_right`, `spin_chop` without 16 and more |

So between 1.0 and 2.0 m, right at its knees, Fall, Mow and Harrow miss. That is wanted: courage is the best place. Wingbeat is the price of it.

### 3.2 The table
Wind-up / active / rest. Clip cut = [begin, cut begins, cut ends, end], seconds in our library. "Chosen at": metres between the middles. Way: it stops so that you stand 2.6 to 3.2 away.

| Blow, id | Clip, stoop | Times | Chosen at; way | Damage | Answer |
|---|---|---|---|---|---|
| **1 Reap** `reap`: one hand, wide, from its right | `swing_left` [0, 0.57, 0.80, 1.0], 8 | 0.95 / 0.16 / 1.35 | 0-5.0; 1.6 | 28, small | roll **towards** the blade. 3 of 4 times Back follows |
| **2 Back** `back`: returns from its left | `swing_right` [0, 0.33, 0.55, 1.05], 8 | 0.60 / 0.16 / 1.35 | only after 1; 1.2 | 28, small | second roll. Then the **open end**: 35% nothing, 40% Held Fall, 25% Mow |
| **3 Fall** `fall`: both hands high, straight down | `deep` [0.1, 1.32, 1.52, 2.6], 8 | 1.05 / 0.14 / 1.80 | 0-5.0; 1.6 | 42, down, not to be guarded | roll aside or in; best rest for a heavy |
| **4 Held Fall** `fall_held`: the same, **0.60 longer** | the same | 1.65 / 0.14 / 1.80; as end of a combo 1.25 (own line, `fall_end`, with the same sign) | as 3 | 42, down, not to be guarded | **punishes the early roll.** Roll when the eyes open |
| **5 Mow** `mow`, `low`: full turn along the floor | `low_right` [0.1, 0.56, 0.84, 1.5], 0 | 1.00 / 0.22 / 1.50 | 1.5-5.0; 0.8 | 26, large | **jump, heavy from above** |
| **6 Quake** `quake`: blade into the ground, a ring of fire runs out | `fall_chop` [0.12, 0.53, 0.75, 1.3], 16 | 1.30 / 0.14 / 2.00 | 0-6; 0.6 | blade 36, ring 24 | **jump the ring** (0.35 high, 8 m/s, out to 8 m), then charge |
| **7 Descent** `descent`: crouch 0.45, wings open, flight 0.65, lands blade first. **Gap closer** | `leap_in` [0, 0.83, 1.0, 2.3], 0; wings `open` | 1.10 / 0.16 / 1.90 | 6-12, or height, or flask; flies as far as you are, up to 4 m higher or lower | 36, down, not to be guarded | place fixed 0.30 before contact: roll **under** it, forwards |
| **8 Wingbeat** `beat`: arms cross, all wings strike outwards. **Area** | `Magic/standing_2h_magic_area_attack_02` (3.27 long), **still to be measured**; until then `base/deep` held at 0.45 | 0.80 / 0.10 / 1.20 | behind it 0.6; or nearer than 2.0, seldom | 22, pushes 3 m | everything within 3.8 m, any height: roll through, or walk out in time |
| **9 Harrow** `harrow`, phase 2: glides over the floor, blade dragging sparks, rips it upwards | `up_right` [0.05, 0.82, 0.99, 1.6], 8; feet loose, 0.15 above the floor, wings `glide` | 1.30 / 0.14 / 1.60 | 4.5-9; 6.5 between 0.55 and 1.25 | 34, large | roll **sideways** at the last moment, not back |
| **10 Gaze** `gaze`, phase 2: blade planted, all eyes on you | `Great_Sword/great_sword_power_up` (3.50 long), **still to be measured**; until then `base/open` | 0.90 / - / 1.20 | 3-16, any height, at most every 12 s | 18 each, not to be guarded | 4 marks under your feet, 0.45 apart, each bursts 0.90 later, 1.5 m round: **keep running one way** |

Weights, phase 1: Reap 4, Fall 1.2, Held Fall 1.2, Mow 3, Quake 2, Wingbeat near 0.8 (behind: 20), Descent 4. Phase 2: Reap 3, Harrow 4, Gaze 2, the others the same. Never the same first blow three times running.
**Phase 2 changes two old ones:** Quake sends a second ring 0.70 after the first. Reap can run through to four: Reap, Back, Mow, Held Fall (3 in 10).
Pair: Back lands 0.76 after Reap does. Who rolls 0.10 before the first cut lands is free again 0.16 before the second. So never shorten its 0.60.

**Tune in this order:** health, pause between attacks, damage, chance of the open ends. Wind-ups last, never under 0.75 for a first blow.

## 4. Phase two: it looks at you (3.4 s)
At 1200 health, as soon as its present blow or fall is over. No cutscene: camera and buttons stay yours.

| At | |
|---|---|
| 0.0 | drops to one knee, cannot be hurt; music stops dead. A free sip for you |
| 0.8 | the veil tears; burning feathers |
| 1.4 | it raises its face; its eyes open, then all twenty eyes of the rings, running round in 0.6 |
| 2.6 | rises with all wings open: a wave to 6 m that **pushes 3 m and does no damage** |
| 3.4 | rings tilted and fast, cracks and blade white gold, second music; it walks |

Clip: `base/open` (kneeling), then the end of `base/deep` backwards or `great_sword_power_up`, once measured. The sun goes from 1 to 0.55 of its strength and a little redder in 2 s; the baked light stays. After the fight back in 4 s. Stance begins again at 0.
**The fight turns round:** faster and longer, but its face and heart are open: arrows count, and pauses are filled with rushes that end beside you.

## 5. Meeting it
**Now, in the castle yard.** Mark `Stone_ithrane` at (-3.9, 0, 7.2), on its own low stone, scorched, left of where you start, mirrored to the bench. Until that stone is made `stone.gd` puts the mark there by itself, as it did for the endless foes. `Foe_ithrane_1` at (0, 0, -6).
- First call: 0.8 s nothing but its shadow on the paving, then it falls from 14 m, lands kneeling (2.2 s, `boss_go`), stands, name appears. You can move all the time; it does nothing before 3.5 s.
- After a death: you are at the start 2.5 s later, health, sips and arrows full; it already kneels in the middle, back in phase 1, and wakes when you come within 12 m or shoot. **From death to fighting again under 6 s.** The long entrance comes only when it is called.

**Later:** the drowned chapel's roofless yard on the headland, at least 26 x 26 m, floor level within 0.25, seen from the path 60 m before; one can walk past it and come back stronger. It waits there kneeling with its back to you. Step 4 of `PLAN.md`; nothing to build now.

**In the endless waves: yes, but as step B4.** When the group with the tenth fallen foe is down (eleven, as the groups are now), 5 s of silence, then Ithrane **alone**, health 60% (1440, phase 2 at 720). Beaten: health and sips full, 10 arrows, and the waves go on; it returns after every 15 more. Not before the fight by itself is good: a wall at foe eleven spoils the endless mode for all who have not learned it.

## 6. Sound and screen
Chosen by name, length and the old game's use; **nobody has listened to them for this plan**, the interface designer decides by ear. None of these is used by the new game yet.

| For | Now | Later |
|---|---|---|
| Music | `boss.ogg` (16.0 loop), phase 2 `boss2.ogg` (13.8 loop); fade in 0.5, out 2.0 | own theme |
| Voice | `boss_maren` (6.6, four women's notes) on entrance and at 1.4 of phase 2, pitch 0.8 | **own choir**, Maren needs hers back |
| Entrance, landing | `bw_leap`, `slam`, `boss_go1/2` | |
| Reap / Back | `bw_side` / `bw_two` | |
| Fall, Held Fall / the sign | `bw_slam` / `bw_glint` 0.40 before contact | |
| Mow | `bw_drag` | |
| Quake | `bw_toll`, then `slam`, `fire` | |
| Descent / Harrow | `bw_leap` / `bw_rush` with `bw_drag` | |
| Wingbeat, Gaze | `swing_big` pitch 0.5 / `ember`, burst `fire` | one true wing sound, one rising glass tone |
| Phase 2 | `bw_rouse` (3.8) | |
| Stance / flask | `stagger`, `stance_broken` / `drink`, `healed` | |
| End | `fall_boss` (7.0), then `won` (9.4); death: `dead` | rings falling: `Impacts/impactbell_heavy`, CC0 |
| Never | `boss_bellward`, `boss_king`: they belong to Bellward and Osric | |

**Bar:** bottom middle, 1080 wide at 1920; name "Ithrane" large, "Who Could Not Look Away" small behind it; health with the lost part running after it in 0.7; stance as a thin line below, which blinks while it kneels. In phase 2 the bar turns from dark red to gold. In from 3.5 s of the entrance. The small bar over its head is off. **Flask:** a picture with the number of sips beside the arrows; empty = grey.
**Victory:** picture and sound stand still 0.30; it kneels; the eyes of the rings shut one after another in 2.5 s; the rings drop and ring on the stone; wings and body go to ash from the ends inwards (dissolve in the shader, 2 s); evening light returns. Words: **"Ithrane has looked away"**, with time and number of tries.
**Death:** the present "You died", under it small "Ithrane: 34% left". That number is what makes one try again.

## 7. Building it
### 7.1 Who may change what
| Who | Files, for all steps |
|---|---|
| **Programmer** | everything in `play/`, new: `play/foes/ithrane.gd` (extends `foe.gd`: phases, veil, sign, flight), `play/wave.gd` (7.2), `play/flask.gd`; `anim/`; `check_ithrane.gd` |
| **Artist** | `people/ithrane/`, `arms/ithrane.glb` and its pictures, `fx/`, `world/arena.tscn`, `world/arena.gd`, `world/kit/stone_burnt.*`, `people/CREDITS.txt`, `arms/CREDITS.txt` |
| **Interface** | `ui/`, `sfx/`, `fonts/` |
| **Lead** | `BOSS.md`, `PLAN.md`, `game.json`, `CREDITS.txt`, trophies |
| **Tester** | nothing; reports |

### 7.2 For the programmer: what the present code does not have
1. **`stoop`** in a blow: bend the three trunk bones in `figure.gd` after `tree.advance` and before `between.keep`, in over the wind-up, out over the rest. There, not as a modifier: `blade()` is read in the tick, and the blade that is seen must be the blade that hits.
2. **`PALM` is a fixed 0.085 m** in the hand; a hand twice as large needs it times `tall / 1.8`. Check the fixed lengths in `bones/feet.gd` too.
3. **`sweep()` looks for walls from 1.2 m** above the feet; take 0.67 of `tall`.
4. **`Pain.bears`**: `unmoved` for a foe. **`mend`**: own `stance_mend`, `stance_wait`. After the deep blow `kneels` instead of "down".
5. **`mind.gd`**: `ends` = list of [chance, blow] after a blow; `phases` with their own `choose` and `wait`; `cool` seconds for one blow; `behind` 0.6; height only by Descent; what it sees (`state` "drink" for 0.30).
6. **One new way to hurt: `play/wave.gd`**, a circle on the floor: place, from radius, to radius, metres a second, height, damage, delay. The Quake ring, Wingbeat, each Gaze mark and the push of phase 2 are the same thing with other numbers. It goes through `receive()`, so rolls, guard and hit stop work as always.
7. **Flight** for Descent: from its place to yours on a curve, 2.2 m above the higher of the two, without collision; it lands only where Godot's navigation has floor within 0.8 m of you, else as near as it can.
8. **Its own clip library** `anim/ithrane.res`: the seven clips above as lines in `CLIPS.txt`, great sword walking, and an entry in `tree.gd` `LEGS`.
9. **Camera, `eye.gd`**: `PLAN.md` 2.6 promised it, it is not there: locked on somebody over 2.5 m, distance 5.5, never lower than your knees.
10. Signals, for the listeners, into `events.gd` and `EVENTS.md`: `entered(who)`, `phase(who, n)`, `sign(who, on)`, `waved(kind, place, from, to, speed)`, `marked(place, radius, seconds)`, `sipped(left)`.

### 7.3 Steps
After each one the supervisor plays. The artist begins at once: sizes and names in 1.1 are fixed, only the glaive's `Tip` may still move after B1.

**B0, measuring (programmer).** Points 1 to 3, then 3.1 again in the game with the real way, plus the clips still open: area_attack_01 and _02, power_up, `Mutant/mutant_roaring`. Exchange what does not reach.
**B1, the plain figure that fights.** Puppet of 3.5 m, glaive of boxes, two `TorusMesh` rings, wings as six flat boxes that open and close. Phase 1 whole (blows 1-8), flask, camera, mark at the stone, plain bar. **This step decides whether the boss is good. If it is not fun here, stop and change it here.**
**B2, phase two (still plain).** 9, 10, double ring, four-row, moment, victory, retry under 6 s. Interface: bar, flask, music, sounds.
**B3, the body.** Artist: body, wings, rings, glaive, then `fx/` for fire, ash, floor ring, marks, sun; burnt stone. Programmer: puts them on, wing clips.
**B4, the waves**, as in 5.
**Can wait:** own place, own theme and choir, reward (its glaive as a weapon), trophy, saved best time.

### 7.4 The tester decides: done when
**B1 and B2** (`check_ithrane.gd`, and playing)
1. Every time in 3.2 right within 0.017; turning ends 0.20 or more before each contact.
2. Each blow hits a man standing at 1.5 (only 1, 2 and 8), 2.5 and 4.0 m straight ahead 20 of 20 (Wingbeat: 1.5 and 2.5); the answer in the table avoids it 20 of 20.
3. Mow and ring miss who presses jump 0.12-0.40 before contact 20 of 20. Held Fall hits who rolls 0.25 after its start 20 of 20, and misses who rolls 0.25 after the eyes open 20 of 20.
4. Blade seen touching and no hit, or the other way round: 0 in 60 filmed blows. Glaive never more than 0.15 m in the floor before contact.
5. Cowards, 20 tries each: drinks at 8 m without rolling, hit 18 or more; stands on each ledge, on the 3 m block and behind it for 10 s, hit 18 or more; quick shots from 10 m while it walks do 30% damage. It is never stuck: 30 minutes against a man who cannot die and walks everywhere.
6. A drink begun in the first 0.3 of a breather is never answered before it has healed.
7. **People, not machines:** the supervisor and one more who has not seen it, everything written down: middle length of the first three tries under 60 s; first victory between try 5 and 15; a victorious fight 150-300 s; stance broken 3 to 7 times in it. `fights` with the plain player of `check_feel.gd`: 50 fights, he wins at most 5 of them.
8. After each death ask: "What killed you, and what should you have done?" In 8 of 10 he knows it. If not, that blow is unreadable, not hard.

**B3**
9. 60 pictures a second at 1920x1080 on the GTX 1070 in the yard, both phases, during Quake, Gaze and phase change: graphics time 12 ms or less in the middle, slowest over 20 ms less than once a minute.
10. Ten pictures (front, back, both sides, running, kneeling, both phases): legs visible in all; nothing looks like cloak, skirt or robe; somebody who has not read this says "angel" or "demon" unasked. The blow's start is recognised from a still picture in 8 of 10.
11. Wings and rings go through its own body by less than 0.10 m, and never hide the blade in a wind-up.
**B4:** `check_feel.gd -- endless` still clean; it comes alone, after the right group, 10 of 10; the waves go on after it.
**All:** no script error in 30 minutes; soldier, knight and endless foes as before (`check_feel.gd` all parts, BAD 0).

## Changes after building phase one (2027-01-01). These replace the numbers above.
- Health 3300 (was 2400). Wait between attacks 0.35-0.9 (was 0.5-1.2). Back after death 2.1.
- Reap stoop 26 (was 8). Quake's ring leaves 0.45 after the cut begins. Descent lands 2.4 m short, and 1.4 m round the feet also hits. The blade lies on the floor.
- Reach in the game: Reap 1.5-5.5, Back 1.5-5.75, Fall 2.0-6.75, Mow 2.25-6.25, Quake blade 2.25-6.5, Descent 0.75-7.25.
- The plain player wins 7 of 50 (goal: at most 5); 60% right answers 0 of 10, 80% 1 of 10, 95% 9 of 10.
- Still open: phase two (B2). Rings at chest height + 0.42 and 0.55 behind the further back of chest and hips; wings `folded` in reap, back and mow. Looks for phase two and death: `phase`, `torn`, blend shape `open`, `eyelid`, `ash` on the artist's materials. Big bar, sips and sounds (interface). Graphics time with the real body. The artist's files and pictures: C:\Dev\CR8V-Assets\Blender_Files\Vigil_Reborn\ithrane.
