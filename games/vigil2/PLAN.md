# Vigil, rebuilt: the plan
Godot 4.8, an ordinary project (`"native": true`). 1 unit = 1 metre. Times in seconds, rules run 60 times a second.
Marks: **[M]** measured or read from game data by others (sources in 9). **[A]** measured in our own files. **Everything without a mark is our starting guess, to be tuned by playing.**

**What hurt the old game most** (read in its code, 0.6.0; not played for this plan): you always see the same swing. Every weapon had one row of three quick cuts and one heavy. One clip, `cut_thrust`, served four of the spear's six blows, and nothing branched. No jump at all. The town was one lane 375 m long, so there was nothing to discover either.
## 0. Decided by the supervisor, stronger than anything below
- **Nothing on him may look like a dress, kilt or skirt.** Jacket or breastplate ends at the hip bone and lies close, no flaring hem; trousers and boots plainly visible. No long coats, tabards, tunics, robes. **No cloak** unless he asks for one. This holds for all armour he can wear.
- He himself will be the main character: a man; his photos follow. Until then a plain face.
- The new game is `vigil2`, "Vigil Reborn", beside the old one.
- Material, licences and what was tried: `C:\Dev\CR8V-Assets\Vigil_Sources\FOUND.md`. Body MakeHuman (CC0), castle Poly Haven Modular Fort 01 (CC0) with our own roofs, rooms and windows in the same pictures.
## 1. The game
1. You are the last Keeper, a man in worn steel and a dark blue jacket with a lamp at his hip. The Great Lamp of Tidewell has gone out and the drowned come ashore.
2. Third person, one open headland: go where you like, fight, jump, climb, find better gear.
3. Fights are about reading a blow, answering it, and choosing which swing comes next.
4. Weapons, armour and arrows are things you find in places, not numbers in a menu.
5. You win by beating the three who failed the Lamp (Bellward, Maren, Osric) and lighting it again. This plan goes up to Bellward.

**The first hour.** 0-5 min: wake on the shore, move, jump, first Husk. 5-15: ruined gatehouse, first lantern, the axe or the bow (two paths, one each). 15-35: the open land: camp, mill, chapel roof; armour pieces, arrows, a Tide Knight guarding something good. 35-50: into the castle by the gate or by a jump over the broken wall; open a shortcut to the first lantern. 50-60: Bellward. **The loop:** see something, find a way to it, fight for it, wear it, rest, go further.

**We keep from the old game:** story, names, the sentences on screen that still fit, all of `sfx/`, both fonts, `signs.gd` (names of controller buttons), trophy ids, Bellward's attack ideas, the pictures of brick, cobble, stone, tile and wood (768-1024 pixels, CC0). **We do not keep:** its figures, clothes, town mesh, fighting code, home-made animation format. The old save `user://vigil.cfg` stays untouched on disk; the new one is `user://keep.cfg`.
## 2. Feel
### 2.1 Buttons
| | Controller | Keyboard and mouse |
|---|---|---|
| Move, look | sticks | WASD, mouse |
| Light, heavy (hold: charge) | RB, RT | left button, F (hold) |
| Guard; with the bow: aim | LB | right button |
| Jump | A | Space |
| Roll (tap), sprint (hold) | B | Shift |
| Lock on; crouch (step 5) | R3; L3 | Q; C |
| Drink; use, pick up | X; Y | R; E |
| Next weapon; arrow kind (step 3) | D-pad right; up | 1 2 3; X |
| Inventory; pause | View; Menu | Tab; Esc |

This is Elden Ring's own layout for the main buttons [M], so hands that know it feel at home. LT stays free for weapon arts (waits).
### 2.2 Moving
| | Number | Remark |
|---|---|---|
| Walk / run / sprint | 1.7 / 4.4 / 6.4 m/s | stick below 55% walks. `great_sword_run_2` really covers 4.42 m/s [A], so running needs no stretching |
| Locked on: side / back | 3.4 / 2.8 m/s | eyes on the foe; sprint turns you away from it |
| Start / stop | 0.20 to full run / 0.18 to a stand | sprint: 0.35 to stop, with a slide of the feet |
| Turn | 12 rad/s running, 5 rad/s sprinting, at once when standing | reversing at a run: 0.22 pivot |
| Input to first visible movement | at most 0.05 | above 0.10 is noticeable [M] |
| **Jump** | highest 1.25 m, up 0.35, down 0.31 | gravity 20 up, 26 down, take-off speed 7.07 m/s. Leaves the ground 0.05 after the press |
| Jump length on level ground | standing 0, run 2.9 m, sprint 4.2 m | the speed you leave with is the speed you fly with |
| Air control | 4 m/s² , never above take-off speed or 2.0 m/s from standing | you can correct, not turn round |
| Forgiveness | jump still works 0.10 after an edge; pressed 0.12 before landing it counts | |
| Landing | fall under 2.5 m: free at once, speed kept. 2.5-8 m: 0.35 (roll possible after 0.15) | |
| Fall damage | from 8 m 20%, rising to death at 16 m | Elden Ring: from 16 m, death at 20 m [M]; our land is lower |
| Low blows | an attack marked `low` misses anyone with feet above 0.35 m | Elden Ring: legs and trunk safe for 25 frames of 1/30 s [M] |
| Steps and slopes | steps to 0.35 m walked over; slopes to 42° | |

**Roll.** Tap = roll in the stick's direction when the button is let go within 0.18; holding longer = sprint. Elden Ring rolls on release too [M]. No stick: backstep.
| | Safe | Next roll, light or jump from | Walk from | Way | Breath |
|---|---|---|---|---|---|
| Roll | 0.00-0.43 | 0.70 | 0.77 | 4.0 m | 14 |
| Backstep | 0.00-0.20 | 0.38 | 0.45 | 1.9 m | 9 |

Elden Ring's middle roll is safe for 13 frames by one table and 14 by another, at 30 a second = 0.43-0.47, then 8 frames until the next action [M].

**Breath (stamina), 100.** Comes back 45 a second, 0.45 after the last effort (1.0 when it hit zero; 16 a second while guarding). Jump 12. Sprint 10 a second, only when a foe is awake within 25 m (free otherwise, as in Elden Ring [M]). Any breath above 0 allows any action; it may go to -20. We found no measured costs for Elden Ring; all of this comes from the old game or is guessed.
### 2.3 Memory and cancelling
- **Buffer:** the newest press of light, heavy, roll, jump or drink is remembered 0.35 and done at the first allowed moment. Presses during hit stop count. No measured length exists for Elden Ring that we could find.
- **Cancel rule, the same for every weapon:** wind-up can be cancelled by a roll only in its first 0.12 (a change of mind). Active: by nothing. Recovery: next blow from `next`, roll or jump from `out`, walking and guard from the end.
- A blow turns you towards the stick (or the locked foe) at up to 400°/s during the first 60% of the wind-up, then 60°/s, and not at all while active.
- Travel stops 0.9 m before the foe's body, so you never push through anyone.
- **Weight:** great sword blows from half the wind-up to the end of the active time, and axe heavies, are not interrupted by small hits. Damage still counts.
### 2.4 Weapons
Every number of a blow is one line in `play/data/moves.json`, so tuning needs no code. **Base damage:** great sword 40, axe 28, bow 24, x the factor below. Player health 100.
Wind-up / active / recovery are lengths, one after the other. `next` and `out` count from the press. Reach: body centre to blade tip, straight ahead. Clips are cut and sped up to fit; wind-up speed at most 2.2 times.
**Stance** uses Elden Ring's scale, so it can be compared: great sword light 10, heavy 11, jump heavy 22, charged and guard counter 33; two hands add 30% to light, 10% to heavy. Axe 5, 10, 20, 30 [M].

**The route rule: inside one route no swing is seen twice.** Neighbours must also come from different sides. The clip names below do not tell the side, so the measuring sheet (step 1, A0) confirms each; two alike: exchange one from the reserve line.

**Decided by the lead after A0:** the clip names below are the first idea. Where `anim/MEASURED.md` ("Exchanged against PLAN 2.4" and "To change before the axe and the foes are built") names another clip or cut, that one counts: great sword routes, axe L1-L3, guard counter and sprint, the soldier's two cuts, and the Tide Knight's low sweep (`attack_360_low`). Light and heavy presses are remembered 0.50 instead of 0.35; roll, jump and drink stay at 0.35.

**Great sword** (two hands, blade tip 2.6 m): slow, wide, breaks stance.
| Blow | Clip (`Melee/Great_Sword/great_sword_...`) | Wind-up / active / recovery | next / out | Way | Dmg x | Stance | Breath |
|---|---|---|---|---|---|---|---|
| L1 | `slash` | 0.40 / 0.12 / 0.55 | 0.68 / 0.80 | 0.7 | 1.0 | 13 | 18 |
| L2 | `attack` | 0.34 / 0.12 / 0.55 | 0.62 / 0.74 | 0.7 | 1.0 | 13 | 18 |
| L3 | `slash_5` | 0.48 / 0.13 / 0.75 | 0.95 / 0.95 | 1.0 | 1.35 | 18 | 22 |
| H tap | `slash_3` (contact at 0.70 [A]) | 0.60 / 0.13 / 0.80 | 1.05 / 1.05 | 0.9 | 1.5 | 14 | 24 |
| H full charge | same, held at the top 0.65 more | 1.25 / 0.13 / 0.90 | 1.75 / 1.75 | 1.1 | 2.4 | 36 | 32 |
| after L1: H | `high_spin_attack` (contact 0.30 or 0.62 [A]) | 0.42 / 0.24 / 0.75 | 1.05 / 1.05 | 2.0 | 1.5 | 18 | 26 |
| after L2: H | `slash_4`, a full turn | 0.50 / 0.22 / 0.80 | 1.15 / 1.15 | 1.2 | 1.7 | 22 | 28 |
| after H: H | `slash_2`, one cut of it | 0.50 / 0.15 / 0.85 | 1.10 / 1.10 | 1.6 | 1.7 | 16 | 26 |
| Sprint + L or H | `slide_attack`, `low` | 0.22 / 0.20 / 0.75 | 0.95 / 0.95 | 3.2 | 1.25 | 14 | 22 |
| Roll + L | `attack`, entered late | 0.26 / 0.12 / 0.55 | 0.60 / 0.70 | 0.8 | 0.9 | 11 | 18 |
| Jump + L | `slash`, upper body only | 0.18 / 0.14 / 0.30 after landing | landing + 0.20 | flight | 1.1 | 13 | 16 |
| Jump + H | `Axe/standing_melee_run_jump_attack` 1.50-2.20 (contact 1.76 [A]) | at least 0.28, falls with you / until landing / 0.55 | landing + 0.45 | flight | 1.7 | 24 | 24 |
| Guard counter | `slash_3` from the top | 0.34 / 0.13 / 0.75 | 0.80 / 0.90 | 0.8 | 1.7 | 36 | 22 |

Routes: L L L · L H · L L H · H H · H L2 L3 · sprint L, L2, H · roll L, H · jump L, L1 · guard counter, L2. Reserve: `jump_attack` (two full turns, 3.3 m; later the weapon art), `kick`, `kick_2`.

**Axe** (tip 2.1 m): quick, close, you keep moving.
| Blow | Clip (`Melee/Axe/standing_melee_...`) | Wind-up / active / recovery | next / out | Way | Dmg x | Stance | Breath |
|---|---|---|---|---|---|---|---|
| L1 | `attack_horizontal` (contact 0.95 [A]) | 0.26 / 0.10 / 0.42 | 0.44 / 0.56 | 0.5 | 1.0 | 8 | 12 |
| L2 | `attack_backhand` | 0.22 / 0.10 / 0.42 | 0.42 / 0.54 | 0.5 | 1.0 | 8 | 12 |
| L3 | `combo_attack_ver_3`, one cut | 0.30 / 0.10 / 0.50 | 0.62 / 0.66 | 0.7 | 1.2 | 10 | 14 |
| H tap | `attack_downward` (contact 0.84 [A]) | 0.46 / 0.11 / 0.62 | 0.80 / 0.80 | 0.6 | 1.5 | 12 | 20 |
| H full charge | same, held 0.55 more | 1.01 / 0.11 / 0.70 | 1.40 / 1.40 | 0.8 | 2.3 | 30 | 26 |
| after L1: H | `attack_360_low` (contact 1.03 [A]), `low`, all round | 0.40 / 0.16 / 0.60 | 0.86 / 0.86 | 0.3 | 1.4 | 14 | 18 |
| after L2 or H: H | `attack_360_high`, all round | 0.42 / 0.18 / 0.65 | 0.92 / 0.92 | 0.5 | 1.6 | 16 | 20 |
| Sprint + L or H | `combo_attack_ver_1`, its first cut | 0.20 / 0.14 / 0.55 | 0.68 / 0.72 | 2.6 | 1.3 | 10 | 16 |
| Roll + L | `attack_backhand`, entered late | 0.18 / 0.10 / 0.42 | 0.42 / 0.50 | 0.6 | 0.9 | 7 | 12 |
| Jump + L | `attack_horizontal`, upper body only | 0.14 / 0.12 / 0.22 after landing | landing + 0.14 | flight | 1.1 | 8 | 12 |
| Jump + H | `attack_downward` 0.50-1.20 | at least 0.24 / until landing / 0.45 | landing + 0.36 | flight | 1.7 | 20 | 20 |
| Guard counter | `combo_attack_ver_2`, one cut | 0.28 / 0.11 / 0.60 | 0.66 / 0.74 | 0.6 | 1.6 | 30 | 18 |

Reserve: `attack_kick_ver_1` and `_2`.

**Bow** (`Archery/Longbow/standing_...`). Aim over the right shoulder, not in first person as Elden Ring does [M]: you want to see yourself.
| Shot | Clips | Times | Dmg x | Stance | Breath |
|---|---|---|---|---|---|
| Quick: RB without aiming | `draw_arrow`, `aim_recoil` | loose at 0.45, next 0.85, out 0.65 | 0.6 | 3 | 8 |
| Aimed: LB, hold RB, let go | `draw_arrow`, `aim_overdraw`, `aim_recoil`, `aim_walk_...` | full after 0.80; earlier 0.4-1.0 of the power; next 0.55 after loosing | 1.0 | 5 | 10 |
| Heavy: LB, hold RT | the same, pulled further | full after 1.35 | 1.7 | 12 | 18 |
| Jump or roll + RB | upper body only (step 3) | loose at 0.35 | 0.6 | 3 | 10 |

Full arrow: 45 m/s, falls with 4 m/s², so 0.9 m lower at 30 m; gone after 80 m. Quick arrow 28 m/s. Head x 1.8. Walking while aiming 1.3 m/s. A roll ends drawing at any time and keeps the arrow. With a lock the quick shot leads a moving target. Controller help: looking slows to 55% while a foe is within 2° of the cross; the arrow is never bent. Start with 20, carry 40; half of the arrows that hit can be picked up again.

**Guard (great sword, axe; from step 1).** Up in 0.08; `great_sword_blocking`, `Axe/standing_block_idle`. Takes 65% off the damage, costs breath = damage x 0.8; no breath left: guard broken, 0.9 open. **Guard counter:** heavy within 0.60 after a blocked blow. Sources call the window generous, nobody gives a number.

**Sword and shield, when the set is there** (starting numbers: light 0.20 / 0.10 / 0.36, x 0.85, stance 6; heavy 12; charged 30; guard takes 100% off; parry safe 0.05-0.20). It adds: a true shield guard and a guard walk, parry, shield bash, thrusts, a quick weapon, soldiers with shields. Nothing before step 5 waits for it.
### 2.5 Stance, reactions and what makes a hit good
- **Stance of foes:** fills up; when full they fall open for 2.6 and a light within 1.8 m is the deep blow: damage x 3.2, 1.6 long, you cannot be hurt. It mends at 13 a second after a pause of (stance / 13) seconds. Elden Ring: exactly this rate and pause, ordinary foes 15-65, bosses 80-120 [M].
- **Hit stop** (attacker and victim both stand still; breath, buffer and the world go on): axe light 0.05, great sword light 0.07, heavies 0.10, charged and jump heavy 0.13, stance broken 0.18, blocked 0.04, arrow 0.04 for the victim only, player hit 0.06. A row of hits in one swing: full stop for the first, 0.02 for the others. Fighting games use about 0.13 / 0.20 / 0.27 [M]; no numbers exist for Elden Ring. We begin shorter because you fight several foes. **Tune this first.**
- **Reaction = strength x direction of the blow** (`Reactions/Hits_And_Deaths/standing_react_...`): small `from_front/back/left/right` 0.45; large `from_...` 0.90 and 1.1 m pushed; down: 2.2 on the floor. Light = small, heavy = large, charged or jump heavy on an ordinary foe = down. The body goes the way the blade went. Death: `death_backward/forward/left/right`, same rule. A foe that is not interrupted still shows it: chest and head jerk 6° for 0.12 on top of its movement.
- **At the moment of contact, all in the same picture:** victim trembles 0.03 m during the stop (attacker does not); sparks on steel, dark cloth dust and water on the drowned, sprayed along the blade's path; two sounds, blade and material (`hit1-3`, `hit_armour1-3`, `Impacts/impactplate_heavy`), pitch ±6%, never the same twice running; camera pushed 0.03 m for light, 0.08 for heavy along the blow, gone in 0.15; rumble 0.08 / 0.16.
- **Trail:** a thin pale streak from the real blade, only while active, 0.10 long. Not a glowing crescent.
- **Whoosh** 0.06 before the active time begins. Misses have no stop and no shake.
### 2.6 Camera and lock
Behind you 4.2 m, pivot 1.5 m high, view 55° up and down; aiming 1.9 m, 0.45 to the right, 45°, in 0.18. (Elden Ring's lock camera data defaults: 4.0 m, 43°, 15 m [M]; single bosses may use others.) Follows with 0.10 delay, vertically 0.20, so a jump is seen as a jump. Against walls: a ball of 0.25 m is pushed out from you; in at once, out again with 3 m/s. Things nearer than 0.6 m fade.
Lock: nearest to the middle of the picture within 18 m and in sight; right stick flicks to the next; lets go beyond 22 m or 2.0 after losing sight. Bosses over 2.5 m: aim at the chest, distance 5.5 m, and never lower than your knees.
## 3. Animation, with Godot's own nodes only
- **One skeleton for every human:** the 52 bones of `SkeletonProfileHumanoid`, all fingers, T-pose, 1.80 m. Foes and Bellward use the same one, larger or smaller. Rules: `playdeck-brutal/games/brutal/anim/SKELETON.txt`.
- **Clips:** copy Brutal's `anim/importer.gd` and its list `CLIPS.txt` (file, from, contact, to, flags). It runs Godot's own FBX import with a BoneMap and saves an `AnimationLibrary`. Raw Mixamo files never enter the repository.
- **No root motion.** Clips are saved standing on the spot; walking, jumping, rolling and the way of each blow come from our numbers. Why: a blow has to stop before a foe, buffers and cancels cut clips anywhere, one number tunes a distance, and root motion taken from the hips also swallows their up and down. Price: feet can slide. So the way of a blow happens only while its feet step (from the measuring sheet), and foot IK holds the standing foot.
- **AnimationTree**, advanced by hand once per rules tick, so hit stop is simply "do not advance" and the blade that hits is the blade you see. Built as: `BlendSpace2D` per weapon for idle, walk, run in 8 directions → state machine (ground, air, landing, roll, blow, hurt, down) → upper-body layer with a bone filter (drawing the bow, drinking, jump lights) → additive layer (jerk when hit, lean into turns up to 7°). Blows use a time scale per phase, so wind-up, active and recovery take exactly the time in the table. Blend in 0.06-0.10, back to idle 0.20.
- **Skeleton modifiers, in this order below the skeleton** (they run after the animation): `LookAtModifier3D` for chest (25°) and head (60°) towards the locked foe or, in peace, things of interest; `TwoBoneIK3D` left hand on the grip of two-handed weapons; `TwoBoneIK3D` both feet on the ground (ray down 0.5 m, hips sink at most 0.25 m, off in the air, during rolls and when lying); `SpringBoneSimulator3D` for belt ends and lamp.
- **Hits:** during active time the blade (three points, grip to tip) is swept from its last to its present place against body capsules, a head ball and walls. One blow hurts each foe once. No invisible fan in front of you.
- **Missing clips and stand-ins:** roll `Longbow/standing_dive_forward` (3.66 m, played about 2 times as fast: check that it does not look hurried), backstep `Longbow/standing_dodge_backward`, sprint `great_sword_run_2` faster, down `Mutant/mutant_dying` part, getting up `Zombies/Classic/zombie_stand_up`, drinking and resting none. Wish list in 8.
## 4. Items
- **Found, not bought.** Every weapon and armour piece lies in one place: on a dead soldier, in a chest, on a wall, on a strong foe that wears or swings it. A small warm light marks it from 12 m. Y takes it; a card shows name, picture and one line for 3 seconds without stopping the game. No random loot, no rarities, no levels of things.
- **Weapons before Bellward:** great sword (at the start), axe, longbow, then two others that differ by *moves*, not only numbers: a light axe with a 4th light, a heavy sword with other heavies (step 5). You carry all; three are at hand on D-pad right.
- **Armour: four places, head, chest, arms, legs.** Three sets: Keeper (start; blue padded jacket, mail, steel breast), Garrison (plate), Drowned (scales, found in the marsh). A piece takes 3-9% off damage and has a weight. **One rule:** total weight above 70% of what you can carry: roll safe 0.40 instead of 0.43, free 0.93 instead of 0.70, way 3.2 m.
- **How a piece shows:** each is a mesh skinned to the same 52 bones, hung on the player's skeleton with the same skin. The body underneath is four meshes (head, trunk, arms, legs); a piece names the ones it hides, so skin never pokes through. Head pieces say whether hair is hidden. A face button in the inventory hides the helmet: it is your face.
- **Arrows:** plain; fire (step 3, more damage to the drowned, lights braziers). Found in bundles of 5-10, crafted never.
- **Healing:** a flask of lamp oil, 3 drinks, 45 health each, 1.3 long, healed at 0.75, walking at 1.2 m/s; a hit before 0.75 wastes nothing. Filled at lanterns; up to 6 by finding vessels.
- **Lanterns** (resting places): heal, fill, save, foes return, travel between lit ones. Fall and you wake at the last one; everything you own stays yours. **Light as money and levelling up waits** until step 6: first the gear has to be fun.
- **Inventory:** game pauses. Left four tabs (Weapons, Armour, Arrows and flask, Keys) with LB/RB; middle a grid of pictures, 5 wide; right your figure, turning, wearing what is selected; below it at most three compared numbers (weapon: damage, stance, reach; armour: protection, weight). A wears, Y puts at hand, B closes. Mouse: click, double-click wears. Open to wearing something new: at most 4 presses. No drag and drop, no sorting.
- **On screen while playing:** health and breath top left, weapon with arrows and flask bottom left, boss name and health below, stance as a thin line under it. Bars fade after 4 seconds of peace.
- **Saved** (ConfigFile, number of the format inside, written at each lantern, pick-up and quit): place and last lantern, items owned, worn, at hand, arrows, flask, taken places, opened doors, lit lanterns, beaten strong foes, trophies, settings. A broken file is kept as `.bad` and a new one begun.
## 5. The world: the Tidewell headland
One piece of land, 320 x 240 m, sea on three sides, heights 0-34 m, no loading. From nearly everywhere you see the dark **Great Lamp** (tower 50 m, closed for now) and the **castle**.
| Landmark | Size | Why go there |
|---|---|---|
| Shore and wreck | 60 x 40 m | start; jump lessons on the wreck, the axe in its belly |
| Ruined gatehouse | 16 x 12 m, 10 high | first lantern; bow on its roof |
| Garrison camp | 40 x 30 m | fight several, or thin them out with arrows; Garrison breastplate |
| Mill on the hill | 10 x 10 m, 18 high | view over everything; wheel and roof are a climb by jumps |
| Drowned chapel | 28 x 14 m, 12 high | Tide Knight; Drowned helmet under the altar; later Maren's way |
| **Castle Bellhold** | 72 x 64 m; walls 9 m, keep 24 m, bell tower 36 m | yard 30 x 26, hall 20 x 12, wall walk 3 m wide, chapel stair, cellar; Bellward at the top of the keep, floor 26 x 26 m |

Walking from the shore to the castle gate: about 230 m, 55 seconds at a run. Between two interesting things never more than 45 m. Lanterns: gatehouse, camp edge, castle yard, before Bellward (at most 25 s run to him).
**Shortcuts:** bar on the castle's sea door (yard to shore), a chain lift in the keep, a fallen tree from the mill to the wall walk.
**Jumps that matter:** the gap in the castle wall (3.0 m, second way in), hall beams above the guards (falling attack), mill roof, bell tower ledges, the low sweep of the Tide Knight. A missed jump costs time or some health, death only where the drop is plainly seen.
**Measures for every jump:** gap to 2.4 m = run, 2.5-3.6 m = sprint, 4.6 m and more = impossible, on level ground (a landing 1 m lower adds about 0.7 m); nothing between 3.6 and 4.6. Ledge to 1.0 m = jumpable, 1.6 m and more = not; nothing between.
### Rules for solid buildings (the tester checks each)
1. Kit on a grid: 4 m wide, 4 m high, half pieces 2 m, turned only by 90°. Built in Blender, placed with Godot's `GridMap` (cell 2 x 2 x 2 m). Pivot at the lower corner. No piece is stretched.
2. Outer walls 1.0 m thick, inner 0.5 m, floors and roofs 0.4 m. **No single-sided planes.** Every piece is closed: each edge belongs to exactly two faces.
3. Neighbours meet exactly at the grid line, corners have their own corner piece, walls reach 0.2 m into the ground, roofs lie 0.3 m over the wall. Ruins use broken pieces with modelled thickness, never a missing piece.
4. Every room has floor, walls, ceiling. Every hole is on a list `OPENINGS` with its reason.
5. Rooms at least 3.6 m clear height; passages 3 m wide; doors 2.0 x 3.0 m; rooms with fights 10 x 10 m; so the camera always fits.
6. Collision: boxes and convex shapes made by hand in the kit piece (never the picture mesh), at most 0.03 m from what you see. Stairs have a ramp, at most 34°.
7. Nothing floats or sinks more than 0.02 m. No two faces lie in one another.
8. Surfaces: 1 picture repeat = 2 m, so 384-512 pixels a metre with ours; dirt at the foot, water marks below, 3 variants of each wall piece, so that no 12 m look the same.
## 6. Foes
Every blow: a wind-up with its own silhouette, at least 0.55 (strong 0.75), a sound at its beginning, turning ends 0.20 before contact, then a rest. People need about 0.23 to react, plus the game's own delay [M]. At most two attack at once; the others circle at 4-6 m.

**Garrison soldier** (step 1; axe; health 130, stance 40; you need 3-4 great sword or 5 axe blows)
| Blow | Clip | Wind-up / active / rest | Damage | Answer |
|---|---|---|---|---|
| Side cut, to 2.4 m | `attack_horizontal` | 0.60 / 0.14 / 0.80 | 20 | any roll, guard counter |
| Two cuts | `horizontal`, `backhand` | 0.55 / 0.14, 0.40 / 0.14 / 0.95 | 16 + 18 | wait for the second |
| Leaping chop, 3-5 m | `run_jump_attack` | 0.80 / 0.16 / 1.20 | 28 | roll in or aside, then charge |

**Tide Knight** (step 1, the strong one; 2.05 m, great sword; health 420, stance 65; small hits do not stop him; a fight of 45-90 s)
| Blow | Clip | Wind-up / active / rest | Damage | Answer |
|---|---|---|---|---|
| Diagonal, sometimes followed by one back | `slash`, `attack` | 0.85 / 0.18, 0.50 / 0.18 / 1.10 | 30 + 30 | roll towards his sword arm |
| **Low sweep** | `slide_attack`, `low` | 0.90 / 0.22 / 1.30 | 28 | **jump, with a heavy from above** |
| Held chop, 0.35 longer half the time | `slash_3` | 1.00 or 1.35 / 0.14 / 1.60 | 42, not to be guarded | watch the blade, not the clock |
| Turn, when you stay behind him | `slash_4` | 0.70 / 0.24 / 1.20 | 32 | step away |

**Husk** (step 4; the drowned; health 70, stance 15; swipe 0.65, grab-lunge 0.80; `Zombies`, `Mutant/mutant_swiping`): slow in threes; one wide blow stops them all. **Archer** (step 4; 70; `Longbow`): draws 1.1 with a glint, 18 damage, runs when you come within 5 m; guard, cover, or shoot him first. **Drowned Brute** (step 5; `Mutant`, 2.4 m; health 380, stance 60): charge, slam with a ring you jump over, swipe; slow to turn.

**Bellward, Who Rang Too Late** (step 5; 2.75 m; carries the bell's clapper as a hammer; health 1400, stance 110; fight 2-4 minutes)
| Blow | Wind-up / rest | Answer |
|---|---|---|
| Side sweep, `low` in every second one, dragged along the floor with sparks | 0.95 / 1.30 | roll or jump |
| Slam; ring along the floor, 5 m | 1.20 / 1.90 | jump the ring, blow from above |
| Two and one: two sweeps, pause of 0.7, chop | 0.85 / 1.80 | do not strike before the third |
| Run over 8 m | 0.85 / 1.70 | aside at the last step |
| Half health, the toll: three rings at 1.0 spacing | 1.60 / 2.20 | three jumps in the rhythm of the bell |

At half health the bell above him rings, roof slabs fall, light changes. Arrow in the bell rope: it swings and staggers him once a fight. He is beaten by stance: about 8 heavies or 4 charged ones break him.
## 7. Steps
After each step the supervisor plays; only then the next begins. Folder `C:\Dev\playdeck-vigil2\games\vigil2`.
| Who | Owns, for the whole project |
|---|---|
| Lead | `PLAN.md`, `project.godot`, `game.json`, `CREDITS.txt`, `trophies.json`; `.gitignore` in the root needs `!games/vigil2/**/*.import` |
| Programmer | `Ring.tscn`, `play/` (all rules, camera, foes' thinking, `play/data/*.json`, saves), `anim/` (importer, `CLIPS.txt`, libraries, tree) and all `check_*.gd` |
| Artist | `people/` (bodies, armour, foes), `arms/`, `world/` (kit, land, scenes, light), `fx/` |
| Interface | `ui/`, `sfx/`, `fonts/`, `case/`, `signs.gd` |
| Tester | nothing in the project; reports with numbers, pictures and films |

**Agreements between them.** Body: `people/<name>/body.glb`, looks to +Z, origin between the feet. Weapon: `arms/<name>.glb`, origin at the right hand's grip, blade along +Y, empties `Grip2`, `Base`, `Tip`. Arena or land: a scene with empties `Start`, `Foe_<kind>_<n>`, `Lantern_<n>`, `Item_<id>`. Rules send signals (`swung`, `hit(kind, strength, place, direction)`, `blocked`, `broken`, `landed(height)`, `drew`, `loosed`, `took(id)`); `ui/`, `sfx/` and `fx/` only listen. No autoloads, no `@tool`, no plugins, no `change_scene_to_file` (NATIVE.md).
### Step 1: the arena. Is fighting fun?
A walled yard, 36 x 36 m, with two ledges (1.0 and 2.0 m, stairs), one 3.0 m gap, four pillars, three targets for the bow. Great sword, axe and bow at hand from the start. One soldier, one Tide Knight, both can be called back at a stone; choice "soldier, knight, both, nobody". Death: again in 2 s.
- **A0, first (programmer): the measuring sheet.** For each clip in 2.4 and 6: contact time, side the blade comes from, when the feet step, five pictures. Correct the clip names in 2.4 with the lead if a route shows two swings from the same side.
- **A1 (programmer):** moving, camera, jump, roll, great sword, against a target that only stands there. *The supervisor can already play this if he likes.* **A2:** axe, guard, stance, both foes. **A3:** bow.
- **Artist:** the Keeper's body (a man, 1.82 m, plain face until the photo) in one proper outfit: padded dark blue jacket to the hip, mail, breastplate, bracers, belt, lamp, trousers, boots; four separate pieces from the start. Soldier, Tide Knight; three weapons, bow, arrow; the yard from the first 12 kit pieces; sparks, dust, trail.
- **Interface:** two bars, foe's bar, cross for the bow, pause with sensitivity and buttons; hit, swing, step and bow sounds.
- **Not in it:** inventory, saving, armour rules, lanterns, story, sword and shield.
- **Tester, done when:** (1) `check_feel.gd` prints every time in 2.2-2.4 within 0.017 and every distance within 5%; (2) press to first visible change at most 0.05; (3) 100 rolls started 0.05-0.25 before the soldier's cut lands, the roll's way switched off so that only its safe time counts: 0 hits; started 0.55 before: hit; (4) the low sweep misses a man who jumps 0.12-0.40 before it lands 20 of 20 times, hits a standing one 20 of 20; (5) every route in 2.4 filmed from the side, no swing twice in one route; (6) standing foot slides less than 0.04 m, left hand within 0.02 m of the grip; (7) blade seen touching and no hit, or hit without touching: 0 in 60 filmed swings; (8) 60 pictures a second at 1920 x 1080 with both foes, slowest over 20 ms less than once a minute; (9) no script error in 30 minutes.
- **And the only measure that decides:** the supervisor plays 10 minutes and says whether he wants another go. Ask three things: does it answer at once, does the hit feel heavy, which swing is ugly? Tune in this order: hit stop, `out` and `next`, wind-ups, breath.
### Step 2: gear
Pick up, inventory, wear, save. In the yard: three chests, the Garrison set, five foes in waves.
- Programmer: `play/items.gd`, `play/save.gd`, `play/data/items.json`, weight rule. Artist: `people/armour/garrison/` in four pieces, chest, item light. Interface: `ui/inventory.*`, item pictures, pick-up card.
- Done when: all 16 mixes of two sets show no skin through armour in idle, roll, both jump attacks and drawing the bow (pictures); 4 presses to wear a new thing; mouse, keyboard and controller each do everything; quit and return keeps all of 4's list; a broken file does not stop the game.
### Step 3: the corner of the land
Shore, wreck, gatehouse, 90 x 80 m of the real land with its light. Jump shot, fire arrows, lantern, flask, death and return.
- Programmer: `play/lantern.gd`, `play/world.gd`, `check_solid.gd`. Artist: `world/land/`, `world/kit/` to about 30 pieces, `world/shore.tscn`, `world/gatehouse.tscn`. Interface: lantern page, sea and wind, first hints (one line, gone once done).
- Done when `check_solid.gd` finds nothing: **edges** (each kit mesh closed), **leaks** (from every indoor cell, rays every 0.25 m in all directions leave only through listed openings), **collision** (picture to shape at most 0.03 m), **walker** (a body pushed against all walls for 30 minutes, jumping, never outside or stuck), **grid**, **floating**, **jumps** (each gap and ledge within the allowed measures). Then the tester walks along every wall with the camera and reports by picture.
- Somebody who has never seen it finds axe or bow within 10 minutes without being told.
### Step 4: the open land
The whole headland outside the castle: camp, mill, chapel; Husk, Archer, more soldiers; Drowned set; travel between lanterns.
- Programmer: foes, waking and sleeping by distance, tokens for attacking. Artist: `world/camp`, `mill`, `chapel`, two foes, Drowned set, Great Lamp far away. Interface: names of places, music near danger.
- Done when: `check_solid.gd` clean; 60 pictures a second at the worst of 20 marked places; nowhere over 45 m without something; 5 foes at once never attack with more than 2.
### Step 5: Bellhold and Bellward
The castle, its two ways in, shortcuts, Brute, Bellward, two more weapons, crouching with the blow from behind, sword and shield if the set is there.
- Programmer: `play/foes/bellward.gd`, doors, lift. Artist: `world/castle/`, Bellward, bell, weapons. Interface: boss bar and music (`boss_bellward`, `toll` exist).
- Done when: castle clean in `check_solid.gd`; both ways in work; every blow of his is avoided 10 of 10 times by the answer in the table; a player who knows the game wins after 3-8 tries; one run from shore to victory in 45-75 minutes without an error.
### Step 6 and later (can wait)
Levelling with light, Maren, Osric and the Great Lamp, weapon arts on LT, more sets, dodging bodies as ragdolls, crafting never.
## 8. Questions for the supervisor
1. **Old Vigil in the launcher until the new one is larger?** Recommendation: keep it, and show the rebuild beside it as its own beta entry until step 4. An arena should not replace a game with three bosses. (The lead has to check how a second entry is packed from this folder.)
2. **Your picture.** Recommendation: a likeness made here in Blender, with front, left and right photos in daylight. It would be in a game others download: say yes to that first. No outside service gets the photo unless you allow that one by name.
3. **Look of the start outfit.** Recommendation: blue padded jacket to the hip, mail, worn steel breast, trousers, boots, no helmet, so your face shows. The other choice: full dark plate.
4. **Roll when the button is let go (as Elden Ring) or when pressed?** Recommendation: let go, because then B can also sprint. If it feels late in step 1, sprint moves to L3 and B rolls at once.
5. **How hard?** Recommendation: one difficulty like the soldier and knight above, plus a "gentler" switch (60% damage taken) in the pause menu.
6. **From Mixamo when you have ten minutes** (FBX Binary, 30 a second, without skin). First: *Stand To Roll* or *Sprinting Forward Roll*, *Sprint*, *Knocked Down*, *Getting Up*, *Drinking*, *Kneeling*. Then the sword and shield pack. Step 1 works without them.

Decided by the team unless you object: Forward+ renderer (better light and shadow; step 1 proves the speed, else back to Compatibility); no blood, drowned foes lose water and dust.
## 9. Where the numbers come from
- Roll 13 safe frames + 8 at 30 a second, hit stun lengths: [Elden Ring PvP Lexicon](https://docs.google.com/document/d/1dTJsUb28vCvyTeQZPOMY5KFei4MG9TfLqHzkrvPzvXQ/mobilebasic). It also gives a two-handed great sword 15 frames (0.50) from a jump light to a dodge. We are quicker on purpose.
- Roll 14 safe frames; jump 25, legs and trunk only: [wiki.gg, Invincibility Frames](https://eldenring.wiki.gg/wiki/Invincibility_Frames).
- Stance damage per blow and class: [Fextralife, Stance](https://eldenring.wiki.fextralife.com/Stance). Stance of foes, 13 a second, pause: [wiki.gg, Stance](https://eldenring.wiki.gg/wiki/Stance).
- Buttons: [Fextralife, Controls](https://eldenring.wiki.fextralife.com/Controls). Bow, first-person aim: [Fextralife, Bow](https://eldenring.wiki.fextralife.com/Bow). Roll on release: [Nexus mod 101](https://www.nexusmods.com/eldenring/mods/101). Sprint free out of combat, jump costs breath: [GameRant](https://gamerant.com/elden-ring-running-input-guide), [Bandai Namco](https://www.bandainamcoent.com/news/elden-ring-introduction-part-4-combat-guide). (These last three and the falls were read as search summaries, not the whole page.)
- Falls 16 and 20 m: [Attack of the Fanboy](https://attackofthefanboy.com/news/new-elden-ring-video-explains-why-fall-damage-feels-so-inconsistent/). Lock camera: [libER, field defaults](https://dasaav-dsv.github.io/libER/dd/dab/structfrom_1_1paramdef_1_1LOCK__CAM__PARAM__ST.html).
- Reaction time, input delay: [Anatomy of an Enemy Attack in Dark Souls 3](https://www.gamedeveloper.com/game-platforms/anatomy-of-an-enemy-attack-in-dark-souls-3) (another game of the same makers). Hit stop 8 / 12 / 16 frames: `playdeck-brutal/games/brutal/research.md`.
- Godot: [TwoBoneIK3D](https://docs.godotengine.org/en/latest/classes/class_twoboneik3d.html), [SkeletonModifier3D](https://docs.godotengine.org/en/latest/classes/class_skeletonmodifier3d.html), [AnimationMixer](https://docs.godotengine.org/en/latest/classes/class_animationmixer.html). Clip lengths and ways: `CR8V-Assets/CATALOG.csv`; contact times: Brutal's `anim/CLIPS.txt`.
- **Not found, so guessed:** Elden Ring's walking speeds, jump height, buffer length, guard counter window, breath costs and return, hit stop, blow-by-blow timing of the great sword.
