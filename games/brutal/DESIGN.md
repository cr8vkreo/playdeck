# Multiverse Brutal: design

**An original game.** Own name, worlds, characters, looks, moves, stage and music. It belongs to the genre of fast air-combo fighters;
it copies no existing game, character, screen or sound. If something starts to look like a known character, change it.

Numbers live in `moves/*.json`; when this text and the JSON differ, the JSON is right. 60 ticks a second, millimetres, whole numbers.

## 1. The feel
1. Every button does something loud, and every touch can become a combo.
2. Hits stop the world for a blink, then throw the body: you feel weight first, speed after.
3. The fight leaves the floor all the time: launch, chase, slam, pick up, launch again.
4. The longer the combo, the heavier the victim falls, so the end is a race the attacker feels coming.
5. The loser always has one more way out or one more way back.

**The first version must prove one thing:** launch, air chain, slam and pick-up feel great with both a giant and a small fast fighter.
Test: a new player does the one-button combo within 2 minutes; somebody who knows the genre asks to stay in the training room.
Tune first, in this order: hitstop, launch height, gravity step, hitstun. Not damage.

## 2. Controls
Directions are relative to the opponent: "back" is away. Up jumps.
| Action | Controller (Xbox / PlayStation) | Keyboard, player 1 | Keyboard, player 2 |
|---|---|---|---|
| Move | stick or D-pad | W A S D | arrows |
| Light L | X / Square | F | Num 4 |
| Medium M | Y / Triangle | G | Num 5 |
| Heavy H | B / Circle | H | Num 6 |
| Special S (alone: launcher; in the air: slam) | A / Cross | V | Num 2 |
| Throw T (in guard: pushblock) | RT / R2, or L+M | B | Num 3 |
| Dash D (with back: away; in the air: air dash) | RB / R1, or tap a direction twice | C | Num 1 |
| Assist 1, 2 (reserved, do nothing yet) | LB, LT / L1, L2 | R, T | Num 7, 8 |
| Pause | Menu / Options | Esc | Esc |

- **Guard:** hold back. Low guard: back + down. Works in the air. Low attacks must be guarded low, overheads (air attacks) standing.
- **Specials:** direction + S: forward, back, down, up. S pressed during the jump-off with up held gives the up special.
- **Super:** H+S. **Big super** (3 bars): down + H+S. **Outbreak** (section 3): T+D.
- **Motions are optional** and give the same move, written as on a number pad: `236H` = down, down-forward, forward, H. No bonus.
- **One-button combo:** press L again and again. When it hits, the game plays `auto_combo` from the fighter file, jump included,
  for 75% damage. It is L, M, H, launcher, jump, air L, M, H: no slam, no bounce, no super. Per player setting, on by default. Any other button leaves it. When off, L only does what `cancels` allow.
- Buttons can be changed. Many keyboards lose keys when two people press at once: suggest a controller for player 2.
- **Throw, final:** its own button on RT, or L+M together. Not on LB or LT, which wait for assists. No forward + heavy: that would throw by accident in the middle
  of a chain. The same button breaks throws and pushes back in guard, so new players learn one thing: T = get off me.
- Two buttons count as together within 3 ticks. If the first already started a move, replace it when it is at most 3 ticks old and has not hit.
- **Buffer:** a press is kept 8 ticks. Frozen ticks (hitstop, super flash) do not age it.

## 3. System rules (`moves/system.json`)

### Order inside one tick
1. Super flash, if any: count down, nothing else happens. 2. Read inputs, start or cancel moves. 3. Move both fighters and projectiles.
4. Push bodies apart, stop at walls. 5. Find ALL hits of both fighters. 6. Apply them all. 7. Advance move and stun counters.
A fighter in hitstop skips 2, 3, 5 (own attacks) and 7; inputs are still buffered.

### Counting frames
`startup` = ticks before the first active tick, so the first active tick has number `startup`. Total = startup + active + recovery.
On a hit both freeze for `hitstop`. On the first live tick after it the attacker may start the cancelled move at its tick 0, and the victim's stun starts
to count. **A cancel connects when startup of the next move < stun.** A link (no cancel) connects when remaining ticks of the old move + startup < stun.

### Movement
| | Veldgrom | Sumiro |
|---|---|---|
| Health | 11500 | 9000 |
| Walk forward / back, mm a tick | 48 / 38 | 70 / 60 |
| Jump-off ticks, jump speed | 5, 172 | 4, 180 |
| Super jump speed (down then up, or up after a launcher) | 246 | 250 |
| Second jump / air dash | no / no | 1 / 1 (14 ticks, 170) |
| Dash ticks, speed, attack from tick | 20, 120, 8 | 15, 190, 4 |

Gravity takes 8 from the vertical speed each tick, then the body moves. Jumps carry forward, back or nothing; in the air speed is not steered.
A back dash cannot be hit for its first ticks. Dashes, jumps and landings can be guarded only when the fighter is free again.
A landing ends an air attack and costs its `landing` ticks (at least `land`).

### Chains, cancels, launcher
L > M > H > launcher, standing and crouching mixed; normals > specials > super. The exact list is `cancels` per move, from the first touch
until the end of the move. `on`: `contact` = hit or guarded, `hit`, `always`. A launcher that HITS may be cancelled into a super jump: hold up.
In the air L > M > H > S. In the air a hit sets the speed of both (`launch`, `self_launch`), so they rise together.

### Strain: the one rule that ends every combo
The victim carries a number, **strain**, 0 at the start of a combo. Every hit adds its `juggle` value (1 to 6).
Using the same move again in one combo adds 2 more for each earlier use (counted once per use, not per hit).
- **Heavier:** gravity = 8 + strain / 12. **Shorter stun:** stun = base x (100 - strain x 7 / 10)%, never under 30%. Uses the strain before the hit.
- **At 100 the victim slips out:** no new attack touches it until it has recovered. A super that has already caught finishes.

**Why nothing is endless.** Every touch costs at least 1, nothing ever lowers strain, and at 100 all attacks pass through. So 100 touches is the
hard ceiling before the last super, and the stun limits the time between touches. Repeats make 30 to 40 hits the real limit.

**Combo state belongs to the victim**: hits, damage scaling, strain, uses per move, bounces, pick-up, supers used. It is cleared in exactly ONE place in the code:
when the victim is free again (stun over, recovery or rising finished, or an escaped throw). Never on landing, on lying down, when the attacker
changes move or, later, when fighters are tagged.
 A small stand-in simulation also played 63500 random fights without supers: longest 21 hits, none endless.

### Damage
- Scaling: hits 1 and 2 do 100%, then 9% less for each hit; never under 15% (normals), 20% (specials), 40% (supers). A combo from a throw starts at 60%.
- Multiply first, divide by 100, round down. Order: scaling, one-button 75%, counter hit 110%, Outbreak.
- Aim: one-button 15 to 25% of a life bar, a good combo without meter 30 to 40%, with a super 40 to 60%.
- Counter hit (the victim was in startup or active ticks): +4 stun, 110% damage.

### Bounces, floor, getting up
- **Wall crack, once per combo.** A move with `bounce: wall` throws the victim back; after 2400 mm, or at the real wall, it hits a crack between the worlds
  that shatters like glass and returns it. It works anywhere on the stage.
- **Ground bounce, once per combo**, from the slam (air S) or Cloud Hook. When used up, the victim simply falls down.
- **Pick-up (OTG), once per combo:** moves with `otg: 1` hit a victim lying down during its first 26 of 34 ticks.
- A victim that touches the floor in stun lies down. After 34 ticks it rises in 18 and cannot be hit for the first 24 ticks after it starts to rise.
  Holding down = quick rise (12), left or right = roll (24 ticks, 80 a tick).
- Stun that ends in the air: automatic recovery, 16 ticks safe, a direction steers it. It cannot attack during those ticks.

### Guard, throws, pushblock
- Guarded attacks do `chip` damage: none for normals. Only supers can win by chip. Guarding slides back `push_block`.
- **Pushblock:** T in guard stun pushes the attacker 2200 mm away over 18 ticks. Free. It answers endless pressure.
- **Throw:** range is the box of `throw`, only against a standing or crouching victim that is free and has been out of stun for 6 ticks.
  The victim escapes with T within 10 ticks: both slide 900 apart, no damage. It adds 18 strain, a pick-up is possible.
- `then` names the follow-up move when a grab or super catches: it starts at tick 0, `hold` places the victim, hits with level `locked` cannot miss.
- **A slide of X mm** (`push`): each tick move a quarter of what is left, rounded up. In the corner the attacker slides instead.

### Hitstop
| | Light | Medium | Heavy, slam, launcher | Specials | Last hit of a super |
|---|---|---|---|---|---|
| Veldgrom | 9 | 11 | 14 | 10 to 16 | 20 to 24 |
| Sumiro | 7 | 9 | 11 to 12 | 5 to 11 | 18 to 24 |

A projectile freezes only the victim and itself. Camera shake and flash scale with this number.

### Meter and Outbreak
- 5 bars of 1000, start with 1, kept between rounds. Gain = `meter` on hit, half when guarded; the victim gets half of what the attacker gets. Supers give nothing.
- Super 1 costs 1 bar, super 2 costs 3. Each at most once per combo.
- **Outbreak, once per round, one of two uses. That choice is the point.**
  - **Burst**, while being hit or guarding (not in a grab or a super): a shock wave, startup 4, safe for 14 ticks, throws the attacker 2600 away, no damage.
    If it misses, 28 ticks of recovery: a clever attacker stops, guards and punishes.
  - **Rage**, while free or from a normal that touched: 6 seconds over half health, 9 under half, 12 under a quarter. Damage 115 / 125 / 135%,
    no chip damage, and each hit adds only half the strain (rounded up, so at least 1: combos still end).

### Same tick, sides, corner
- Both hit in one tick: both are hit, both take full damage, hitstop is the longer one. Strike against throw: the strike wins. Two throws: automatic escape.
- Two projectiles that meet each lose 1 `durability`. One projectile per fighter.
- Both reach 0 in one tick: both get the round. If that gives both the match, one last round starts with 30% health.
- Facing changes only when a move, jump or dash starts and after a teleport, never during a move. "Back" is judged from the ATTACKER's body
  on the tick of the hit, also for projectiles. In a combo the picture may switch sides, inputs turn with it.
- When both stand at exactly the same x, keep the old facing. Swapping the players and mirroring the inputs must give the exact mirror fight.
- Bodies push each other only when both stand on the floor. Who lands on somebody in the corner comes out on the open side.
- Distance between fighters is at most 7000; the edge of the picture is a wall for the one walking away.
- `invincible.what`: `all`, `strike`, `throw`, `air` (attacks from airborne opponents). `armor` takes that many hits without stun; damage counts, grabs go through.

### Rounds
Best of three, 99 seconds. Clock out: higher share of health wins; equal = both get the round. The last blow slows time to a third for 90 ticks.
**Last word:** in the deciding round the winner may press H+S during that slow motion to play the finisher, from anywhere, free.
With gore off the bloodless version plays, same length. The computer uses it from level 3.

### The move file, field by field
`moves/thunder.json`, `moves/ninja.json`: fighter numbers, `body` (push box), `hurt` boxes per posture, `auto_combo`, `moves`, `combos`.
Every move has all fields; empty means none. Ticks in ranges are included at both ends, counted from 0. Boxes are `[x, y, w, h]`: x from the feet towards the
opponent, y up, corner bottom-left, facing right.
| Field | Meaning |
|---|---|
| `kind` | normal, launcher, special, throw, super, follow (only started by `then`) |
| `state`, `input` | where it may start; `dir`, `press` (together), optional `motion` |
| `startup active recovery landing` | ticks |
| `meter_cost flash` | cost; ticks of super freeze at the start |
| `hits[]` | each entry hits once per use. `from to boxes`; `level` mid, low, high, grab, grab_air, locked; `floor` which scaling floor |
| ... `hitstun air_hitstun blockstun hitstop` | `air_hitstun` when the victim is airborne or gets launched |
| ... `push push_block` | slide on hit, on guard |
| ... `react launch` | stagger = stays standing if it stood; launch and knockdown = goes into the air with `[vx, vy]`. An airborne victim always gets `launch` |
| ... `self_launch` | new speed of an airborne attacker, `[]` = unchanged |
| ... `bounce bounce_launch` | wall, ground or ""; speed after the bounce (minus x = back towards the attacker) |
| ... `otg juggle meter then sound fx` | pick-up allowed, strain, meter gain, follow-up move, tags |
| `hurt` | replaces the posture's boxes in that range |
| `invincible armor cancels` | ranges as described above |
| `motion` | sets the speed each tick in the range; a `vy` other than 0 also lifts off and switches gravity off |
| `teleport` | at `tick`, stand `x` (minus = behind) from the opponent, at its height when either is airborne |
| `hold` | where the caught victim is, relative to the attacker |
| `projectiles[]` | made at `tick` at `x y`, speed `vx vy` (`air_vx air_vy` when thrown in the air), `life` ticks, `durability`, `hit` like above |
| `sound fx anim` | tags of the move itself; `anim` is the animation state |
| `combos[]` | trial: `against`, start `distance`, `steps` = [move, extra ticks to wait after it is first possible], expected `hits` and `damage` |

## 4. The two fighters

Both fight on a side view. The silhouette must be clear at 160 pixels tall. Sizes are fixed: hit boxes use them.
Everything here is our own. Things to stay away from are named so nobody drifts there by accident.

### `thunder`: VELDGROM, the Storm That Stayed
A storm that was caught by a mountain village and tied to its bell tower for four hundred years.
The tower fell when the worlds collided. He kept the bell, and he wants to know who rang it.

**Body.** 2350 mm to the top of the head, about 1500 mm across the shoulders. A wedge: enormous shoulders and
forearms, thick waist, short strong legs, small head set low and forward between the shoulders. Stands square, fists low,
knees bent; never upright and heroic.
**Silhouette in three shapes.** (1) A cracked bronze bell worn as the LEFT shoulder, mouth down, 700 mm wide.
(2) Three bent copper lightning rods rising from the back, uneven, the tallest 500 mm over the head.
(3) A RIGHT forearm twice as thick as the left, cased in stacked copper rings.
**Colours and materials.**
| Part | Colour | Material |
|---|---|---|
| Skin | storm slate `#3D4654`, lighter on the chest `#566273` | matt, like wet stone; faint pale veins `#BFE6FF` that glow while he attacks |
| Bell shoulder, belt plate, knee caps | old bronze `#8A6A3A`, green rust `#4F8F7B` in the hollows | rough metal, worn bright on edges, one crack with light inside |
| Right gauntlet, rods | copper `#B8653A` | shinier than the bell, scorched black at the tips |
| Ropes | bleached hemp `#CDBE9A` | torn bell ropes wound around waist and left forearm; two loose ends hang to the knee (spring bones) |
| Cloth | heavy charcoal wool kilt `#23262C`, torn edge | to the knee, split at the sides so legs read |
| Lightning | white core `#F4FBFF`, edge violet-blue `#7C8CFF` | effect only |

**Face.** Broad, flat nose broken twice, heavy brow, deep small eyes: pale irises with a slow flicker, not blank white.
Bald. A short beard of twisted copper wire in five stiff points. Mouth can snarl and shout. Looks about 55, tired, then furious.
**Feet.** Bare, stone-grey, thick toes. **Hands.** Left bare with all fingers; right a copper fist with all fingers.
**Weapon parts to model as separate meshes.** The bell (it comes off in the finisher), the clapper inside it, the
right gauntlet (its rings slide forward 80 mm on heavy hits), the three rods.
**Stay away from.** Hammer, axe, winged or horned helmet, long blond or red hair, cape, wide straw hat, robe, a lightning
bolt on the chest, runes, staff.
**Strong.** Damage, reach, armour on S H and Stormwalk, he needs half as many hits for the same damage.
**Weak.** Slow start (fastest attack 7 ticks), big target, no double jump, no air dash, shorter combos (up to about 26 hits with a super), poor when cornered.

| Move | What we see |
|---|---|
| `s_l` Rod Jab | straight poke with the copper fist, weight on the front foot |
| `s_m` Elbow Peal | step in, elbow at chest height |
| `s_h` Bell Ram | drops the shoulder and rams with the bell; it rings; 1 armour |
| `c_l` Toe Stamp | short stamp forward (low) |
| `c_m` Rope Whip | loose rope lashes the shins (low) |
| `c_h` Mountain Sweep | forearm sweep along the floor, knocks down (low) |
| `a_l` Knee | flying knee |
| `a_m` Back Fist | wide backhand |
| `a_h` Double Drop | both fists down on the head (overhead) |
| `a_s` Downpour | hammering palm that throws the victim to the ground |
| `launcher` Upward Toll | bell-side uppercut from the floor, whole body rises on the toes |
| `sp_f` Stormwalk (forward + S) | three charging steps behind the bell, 2 armour, wall bounce |
| `sp_b` Rod Call (back + S) | slams a rod in the ground; lightning drops 2600 mm in front; also hits fallen victims |
| `sp_d` Ground Peal (down + S) | stamp; a ring of cracked floor runs forward (low); lifts fallen victims |
| `sp_u` Cloud Hook (up + S) | reaches up, catches an airborne victim and smashes it down for a ground bounce |
| `throw` Bell Lesson | grips the face, headbutts through the bell rim |
| `super1` Nine Tolls (1 bar) | plants both feet and beats his bell; every toll drops lightning around him |
| `super2` Eye of the Storm (3 bars) | catches the victim, sky goes black, rides the lightning down with it |

**Finisher: The Tenth Toll.** 300 ticks. Takes the bell off his shoulder, drops it over the standing victim, waits one breath of silence,
then drives the copper fist into it. Hit pose: fist buried in the bell, crack running to the top. The bell lifts: red mist,
bones and boots. *Without blood:* the bell lifts and the victim stands stiff, humming, hair on end, tips over like a plank.
**Intro.** 150 ticks: lightning hits an empty floor, he rises from one knee in the smoke and the bell gives one low note.
**Victory.** 180 ticks: sits down heavily, stills the bell with his left hand, looks at the sky.

### `ninja`: SUMIRO, the Last Wick
Keeper of the fire that kept a hidden city warm, until the city was swallowed by another world.
The last ember lives in the end of her braid. When it goes out, so does she, so she never stands still.

**Body.** 1600 mm tall, small and wiry, about 30 years old. Long forearms and shins, visible muscle, no big chest or hips.
Low side-on stance on the balls of the feet, one hand near the floor.
**Silhouette in three shapes.** (1) One braid, 900 mm, thick at the root and thin at the end, whose tip always BURNS like a candle wick.
(2) A short quilted coat with one long sleeve (left) and one bare arm (right), cut high at the front, two tails at the back.
(3) An iron fire basket the size of a fist on the back of the belt, glowing.
**Colours and materials.**
| Part | Colour | Material |
|---|---|---|
| Coat | charcoal `#26232A`, inside teal `#1F7F80` | matt quilted cotton, burnt holes on the hem |
| Trousers, foot wraps | ash white `#D9D2C6` | rough linen, wrapped tight under the knee |
| Striker plates | dark steel `#4A4E57` | on both forearms, scratched bright in lines |
| Skin | warm brown `#9B6A4B` | burn scars like fine tree roots on the right arm, they glow `#FF7A1F` during specials |
| Hair | black `#15131A`, ember orange `#FF7A1F` along the last 250 mm | braid is 5 spring bones |
| Fire | white-yellow core `#FFE9A8`, orange `#FF7A1F`, thin teal edge `#2BC4B6` | teal edge is her mark: nobody else's fire has it |

**Face.** Uncovered. Narrow, sharp cheekbones, amber eyes, a hand-wide band of black soot painted across both eyes, a crooked smile.
Short uneven fringe. Must be able to blow (she blows on embers) and grin.
**Feet.** Split-toe cloth shoes with blackened soles.
**Weapon parts to model as separate meshes.** Two fat flint knives, blades 180 mm, chipped grey stone, cord grips. She strikes
them on the forearm plates to make fire. The fire basket. The last braid section, so the flame can grow.
**Stay away from.** Face mask or hood, skull face, yellow, red or blue ninja suit, chain or rope spear, headband with a plate,
long scarf, sword on the back, hand signs, animal spirits, scissor blades.
**Strong.** Speed, double jump, air dash, teleport, longest combos (up to about 35 hits with a super), hard to pin down.
**Weak.** 9000 health against 11500, short reach, low damage per hit, teleport is easily punished when guessed.

| Move | What we see |
|---|---|
| `s_l` Spark | quick flint jab, spark at the tip |
| `s_m` Side Kick | snapping kick at the ribs |
| `s_h` Cross Cut | both knives crossed outward, two orange lines |
| `c_l` Ankle Pick | low jab (low) |
| `c_m` Low Slice | sliding cut (low) |
| `c_h` Coal Sweep | spinning leg sweep, embers on the floor (low), knocks down |
| `a_l` Air Spark | downward jab |
| `a_m` Heel | turning heel kick |
| `a_h` Split Flare | both knives down in a V (overhead) |
| `a_s` Snuff | axe kick that throws the victim to the ground |
| `launcher` Flare Up | handstand kick, both feet up, braid draws a circle |
| `sp_f` Cinder Dart (forward + S, also in the air) | flicks a burning flint |
| `sp_b` Smoke Step (back + S, also in the air) | drops into ash and steps out behind the victim; the ash keeps her pose for a moment |
| `sp_d` Flint Wheel (down + S) | rolls forward as a wheel of sparks, 3 hits, lifts fallen victims |
| `sp_u` Rising Wick (up + S) | spins upward in a thin column of fire, 4 hits |
| `throw` Ember Kiss | climbs the victim, blows embers in the face, kicks off |
| `super1` Thousand Sparks (1 bar) | crosses the victim again and again, 12 cuts, last one ignites |
| `super2` Burning Hour (3 bars) | catches the victim with the braid; light goes out except her flame; seven cuts in the dark |

**Finisher: Burnt Down.** 300 ticks. Walks around the victim once, her braid leaves a thin burning line; she turns her back, strikes one spark
on her forearm. Hit pose: back to the victim, arm raised, spark in the air. The victim burns from the top down
like a candle, skin, muscle, bone, to a puddle. *Without blood:* the victim's clothes smoke and turn to soot, it coughs one black
cloud and falls on its back.
**Intro.** 150 ticks: a floating ember comes from the dark, she steps out from under it, it lands on her braid.
**Victory.** 180 ticks: crouches, warms her hands on the smoking floor, grins, pinches the flame small.

**Other parts for the artist.** Hands need all fingers (grips, claw, open palm). Bell, rods, ropes, coat tails and braid follow
with spring bones; hit boxes ignore them. Each fighter needs a second colour set for mirror matches: Veldgrom black iron with
green lightning, Sumiro white coat with teal fire and orange edge.

### Frames and damage
Advantage = who can move first after the first hit lands on its first tick, + is good for the attacker. Specials and grabs that launch have no hit advantage.

**Veldgrom**
| Move | Startup | Active | Recovery | Damage | Height | On hit | On guard |
|---|---|---|---|---|---|---|---|
| `s_l` Rod Jab | 7 | 3 | 12 | 290 | mid | +8 | +0 |
| `s_m` Elbow Peal | 11 | 4 | 17 | 470 | mid | +5 | -3 |
| `s_h` Bell Ram | 15 | 5 | 23 | 690 | mid | +4 | -6 |
| `c_l` Toe Stamp | 8 | 3 | 13 | 260 | low | +7 | -1 |
| `c_m` Rope Whip | 12 | 4 | 20 | 430 | low | +2 | -6 |
| `c_h` Mountain Sweep | 17 | 5 | 25 | 630 | low | knocks down | -8 |
| `a_l` Knee | 7 | 4 | 12 | 270 | overhead |  |  |
| `a_m` Back Fist | 10 | 5 | 16 | 440 | overhead |  |  |
| `a_h` Double Drop | 13 | 5 | 20 | 630 | overhead |  |  |
| `a_s` Downpour | 12 | 5 | 24 | 610 | overhead |  |  |
| `launcher` Upward Toll | 14 | 4 | 30 | 610 | mid | launches | -13 |
| `sp_f` Stormwalk | 16 | 14 | 18 | 690 | mid | launches | -9 |
| `sp_b` Rod Call | 22 | 8 | 15 | 650 | mid |  |  |
| `sp_d` Ground Peal | 15 | 4 | 25 | 580+490 | low | launches | -8 |
| `sp_u` Cloud Hook | 9 | 6 | 30 | 0 | grab, airborne only |  |  |
| `sp_u_hit` Cloud Hook, slam | 14 | 2 | 24 | 480 | follow-up |  |  |
| `throw` Bell Lesson, grab | 5 | 2 | 24 | 0 | grab |  |  |
| `throw_hit` Bell Lesson | 28 | 2 | 26 | 1500 | follow-up |  |  |
| `super1` Nine Tolls | 9 | 10 | 40 | 500 | mid |  |  |
| `super1_hit` Nine Tolls, bells | 8 | 65 | 32 | 3760 in 8 hits | follow-up |  |  |
| `super2` Eye of the Storm | 7 | 6 | 44 | 500 | mid |  |  |
| `super2_hit` Eye of the Storm, fall | 50 | 121 | 40 | 900+900+4200 | follow-up |  |  |

**Sumiro**
| Move | Startup | Active | Recovery | Damage | Height | On hit | On guard |
|---|---|---|---|---|---|---|---|
| `s_l` Spark | 5 | 3 | 9 | 270 | mid | +9 | +3 |
| `s_m` Side Kick | 8 | 4 | 13 | 430 | mid | +7 | -1 |
| `s_h` Cross Cut | 11 | 4 | 18 | 640 | mid | +7 | -3 |
| `c_l` Ankle Pick | 5 | 3 | 9 | 250 | low | +9 | +3 |
| `c_m` Low Slice | 8 | 4 | 14 | 400 | low | +6 | -2 |
| `c_h` Coal Sweep | 11 | 4 | 20 | 600 | low | knocks down | -5 |
| `a_l` Air Spark | 5 | 4 | 9 | 250 | overhead |  |  |
| `a_m` Heel | 7 | 4 | 13 | 400 | overhead |  |  |
| `a_h` Split Flare | 9 | 5 | 17 | 600 | overhead |  |  |
| `a_s` Snuff | 9 | 5 | 20 | 560 | overhead |  |  |
| `launcher` Flare Up | 9 | 4 | 26 | 560 | mid | launches | -12 |
| `sp_f` Cinder Dart | 12 | 3 | 19 | 480 | mid |  |  |
| `sp_b` Smoke Step | 10 | 2 | 10 | - | - |  |  |
| `sp_d` Flint Wheel | 11 | 16 | 18 | 240+240+380 | mid | launches | -6 |
| `sp_u` Rising Wick | 6 | 18 | 30 | 1120 in 4 hits | mid | launches | -16 |
| `throw` Ember Kiss, grab | 4 | 2 | 22 | 0 | grab |  |  |
| `throw_hit` Ember Kiss | 32 | 2 | 22 | 1000 | follow-up |  |  |
| `super1` Thousand Sparks | 7 | 12 | 36 | 300 | mid |  |  |
| `super1_hit` Thousand Sparks, cuts | 6 | 73 | 26 | 3100 in 11 hits | follow-up |  |  |
| `super2` Burning Hour | 6 | 6 | 40 | 300 | mid |  |  |
| `super2_hit` Burning Hour, seven cuts | 40 | 111 | 36 | 5120 in 7 hits | follow-up |  |  |

## 5. Five combos each

Checked with a small stand-in for the engine (boxes, speeds, gravity, stun), against both bodies. They are stored in `combos`.
Read `s_m 12/22` as: this hit landed with 12 ticks of stun left on the victim, and gave it 22 new ones. The first number must be above 0: that is the proof
that it connects, and the smaller it is, the harder it is. Ticks are counted without hitstop.

**One step by hand:** Sumiro's `s_l` gives 20 stun. `s_m` has startup 8. 20 - 8 = 12 left. It connects.
**A pick-up by hand:** the slam throws the victim down, it lies 34 ticks and can be picked up during the first 26. Flint Wheel needs 11, so landing within 14 ticks after the victim is in time.

**Veldgrom**
1. **One button**, 7 hits, 2024 damage: 22% of Sumiro, 17% of Veldgrom. Strain 23. One-button: press L seven times, the jump is automatic.
   `s_l > s_m > s_h > launcher > super_jump > a_l > a_m > a_h`
   s_l -/22, s_m 11/24, s_h 9/30, launcher 16/65, a_l 52/23, a_m 13/28, a_h 15/33
2. **By hand**, 9 hits, 3102 damage: 34% of Sumiro, 26% of Veldgrom. Strain 34.
   `c_l > c_m > s_h > launcher > super_jump > a_l > a_m > a_h > a_s > sp_d (wait 2)`
   c_l -/22, c_m 10/24, s_h 9/30, launcher 16/65, a_l 52/23, a_m 13/28, a_h 15/33, a_s 21/67, sp_d 34/45
3. **Called down**, 18 hits, 5248 damage: 58% of Sumiro, 45% of Veldgrom. Strain 47. 1 bar.
   `sp_b > dash > launcher > super_jump (wait 4) > a_l (wait 29) > a_m > a_h > a_s > s_m (wait 3) > s_h > sp_f > super1 (wait 5)`
   sp_b -/70, launcher 37/67, a_l 18/24, a_m 14/29, a_h 16/33, a_s 21/68, s_m 23/26, s_h 11/30, sp_f 14/62, super1 40/44
4. **Crack and hook**, 12 hits, 3800 damage: 42% of Sumiro, 33% of Veldgrom. Strain 56.
   `c_l > s_m > s_h > sp_f > sp_u > s_m > s_h > launcher > super_jump > a_m > a_h > a_s > sp_d`
   c_l -/22, s_m 11/24, s_h 9/30, sp_f 14/75, sp_u 34/54, sp_u_hit 54/71, s_m 33/27, s_h 12/31, launcher 17/53, a_m 32/23, a_h 10/27, a_s 15/55, sp_d 9/39
5. **The long storm**, 26 hits, 5506 damage: 61% of Sumiro, 47% of Veldgrom. Strain 85. 1 bar.
   `c_l > s_l > c_m > s_h > sp_f > launcher > super_jump > a_l (wait 5) > a_m > a_h > a_s > s_m > s_h > launcher > super_jump (wait 8) > a_m > a_h > a_s > sp_d > super1`
   c_l -/22, s_l 15/21, c_m 9/24, s_h 9/29, sp_f 13/74, launcher 28/62, a_l 41/22, a_m 12/26, a_h 13/31, a_s 19/63, s_m 24/24, s_h 9/27, launcher 13/48, a_m 24/20, a_h 7/23, a_s 11/44, sp_d 9/30, super1 21/28

**Sumiro**
1. **One button**, 7 hits, 1873 damage: 16% of Veldgrom, 20% of Sumiro. Strain 23. One-button: press L seven times, the jump is automatic.
   `s_l > s_m > s_h > launcher > super_jump > a_l > a_m > a_h`
   s_l -/20, s_m 12/22, s_h 11/27, launcher 18/62, a_l 52/23, a_m 16/26, a_h 17/31
2. **By hand**, 11 hits, 2977 damage: 25% of Veldgrom, 33% of Sumiro. Strain 34.
   `c_l > s_m > s_h > launcher > super_jump > a_l > a_m > a_h > a_s > sp_d (wait 9)`
   c_l -/20, s_m 12/22, s_h 11/27, launcher 18/62, a_l 52/23, a_m 16/26, a_h 17/31, a_s 22/63, sp_d 21/32, sp_d 30/31, sp_d 25/46
3. **Second lift**, 17 hits, 3338 damage: 29% of Veldgrom, 37% of Sumiro. Strain 66.
   `c_l > s_l > s_m > s_h > launcher > super_jump > a_l > a_m > a_h > a_s > s_m (wait 11) > launcher > super_jump > a_m (wait 2) > a_h > a_s > sp_d`
   c_l -/20, s_l 15/19, s_m 11/22, s_h 11/26, launcher 17/61, a_l 51/23, a_m 16/26, a_h 17/30, a_s 21/63, s_m 22/23, launcher 14/50, a_m 33/21, a_h 12/24, a_s 15/47, sp_d 14/23, sp_d 18/22, sp_d 16/33
4. **Two jumps**, 33 hits, 4855 damage: 42% of Veldgrom, 53% of Sumiro. Strain 101. 1 bar.
   `c_l > s_l > s_m > s_h > launcher > super_jump > a_l > a_m > a_h > jump > a_l > a_m > a_h > a_s > s_l (wait 7) > s_m > launcher > super_jump > a_m > a_h > a_s > sp_d > super1`
   c_l -/20, s_l 15/19, s_m 11/22, s_h 11/26, launcher 17/61, a_l 51/23, a_m 16/26, a_h 17/30, a_l 25/21, a_m 14/24, a_h 15/27, a_s 18/54, s_l 16/17, s_m 8/19, launcher 10/41, a_m 27/17, a_h 8/19, a_s 10/35, sp_d 13/16, sp_d 11/16, sp_d 10/24, super1 17/22
5. **Behind you**, 35 hits, 4871 damage: 42% of Veldgrom, 54% of Sumiro. Strain 111. 1 bar.
   `c_l > s_l > c_m > s_m > s_h > sp_b > s_l > s_m > launcher > super_jump > a_l > a_m > a_h > jump > a_l > a_m > a_h > a_s > s_m > launcher > super_jump > a_m > a_h > a_s > sp_d > super1`
   c_l -/20, s_l 15/19, c_m 11/22, s_m 14/22, s_h 11/26, s_l 6/18, s_m 10/20, launcher 11/55, a_l 45/21, a_m 14/23, a_h 14/27, a_l 22/19, a_m 12/21, a_h 12/24, a_s 15/48, s_m 14/18, launcher 9/36, a_m 23/15, a_h 6/16, a_s 7/30, sp_d 13/14, sp_d 9/13, sp_d 7/19, super1 12/18

## 6. Training room and computer player

**Training room.** Endless clock. Reset button puts both in the middle; with a direction, in that corner.
- Victim: stand, crouch, jump, guard all, guard after the first hit, or a level of the computer player. Health refills when the combo ends. Meter: normal or full.
- Shake, flash and zoom per strength: start with the table in `research.md`, section 4.
- Display: damage, hits, strain 0 to 100 as a bar, stun left, last move's startup / active / recovery and the advantage. Switch for boxes: hurt green, hit red, push blue.
- Trials: the five combos per fighter from the `combos` list, with a demonstration that plays the stored steps. A step turns bright when it lands.
- Can wait: recording the victim, slow motion, frame by frame.

**Computer player.** It presses the same buttons as a person and sees the fight late. No extra damage or health.
| | 1 Calm | 2 Ready | 3 Hard | 4 Brutal |
|---|---|---|---|---|
| Sees things after, ticks | 32 | 24 | 17 | 12 |
| Guards when attacked | 25% | 50% | 72% | 88% |
| Right height of guard | 50% | 70% | 85% | 95% |
| Combo after a hit | up to 3 hits | one-button | trials 1 to 3 | trials 1 to 5 |
| Mistake per combo step | 20% | 12% | 6% | 2% |
| Escapes throws | 5% | 25% | 50% | 70% |
| Pushblock / Burst | never | 10% / never | 30% / under 40% health | 45% / after hit 4 of a combo |
| Pause between attacks, ticks | 50 to 90 | 30 to 60 | 14 to 35 | 6 to 20 |
| Super | random | after a combo | in trials | in trials, and when it wins the round |

Veldgrom walks in, uses Rod Call at 2200 to 3000 mm, Stormwalk against projectiles. Sumiro throws darts beyond 2500 mm, enters by air dash or Smoke Step
(at most once in 3 seconds), leaves after a guarded chain. Random choices use the fight's own seeded numbers.
Level 4 must be beatable: it never reacts faster than 12 ticks.

## 7. Animation states

Lengths come from the JSON. "Hit" is the tick the contact pose must be on screen; it holds during hitstop. All in place: the fight moves the body.

**Poses that must read as a still picture (the others follow the look tables in section 4)**
- Veldgrom `s_h`: bell in front of the face, back foot stretched. `a_s`: arm straight down, body folded. `launcher`: on the toes, arm straight up, face to the sky.
  `sp_f`: head hidden behind the bell. `sp_d`: knee just past the floor hit, both fists back. `sp_u_hit`: both arms down, victim under them.
- Sumiro `s_h`: arms wide open, knives out, chest low. `a_s`: leg straight down past the hip. `launcher`: on both hands, feet together straight up.
  `sp_d`: tight ball. `sp_u`: arms over the head, legs crossed. `sp_b`: sinks to one knee, then stands up already in guard.

| State | Veldgrom total | hit | Sumiro total | hit |
|---|---|---|---|---|
| `s_l` | 22 | 7 | 17 | 5 |
| `s_m` | 32 | 11 | 25 | 8 |
| `s_h` | 43 | 15 | 33 | 11 |
| `c_l` | 24 | 8 | 17 | 5 |
| `c_m` | 36 | 12 | 26 | 8 |
| `c_h` | 47 | 17 | 35 | 11 |
| `a_l` | 23 | 7 | 18 | 5 |
| `a_m` | 31 | 10 | 24 | 7 |
| `a_h` | 38 | 13 | 31 | 9 |
| `a_s` | 41 | 12 | 34 | 9 |
| `launcher` | 48 | 14 | 39 | 9 |
| `sp_f` | 48 | 16 | 34 | 12 |
| `sp_b` | 45 | 22 | 22 | vanish 10 |
| `sp_d` | 44 | 15 | 45 | 11, 16, 22 |
| `sp_u` | 45 | 9 | 54 | 6, 11, 16, 21 |
| `sp_u_hit` | 40 | 14 | - | - |
| `throw` | 31 | 5 | 28 | 4 |
| `throw_hit` | 56 | 28 | 56 | 32 |
| `super1` | 59 | 9 | 55 | 7 |
| `super1_hit` | 105 | 8 to 72 | 105 | 6 to 78 |
| `super2` | 57 | 7 | 52 | 6 |
| `super2_hit` | 211 | 50, 80, 170 | 187 | 40, 52, 64, 76, 88, 100, 150 |

**Shared states, wanted ticks**
| State | Veldgrom | Sumiro | Note |
|---|---|---|---|
| `idle` loop | 96 | 64 | breathing; never quite still |
| `walk`, `back` loop | 44, 48 | 28, 32 | |
| `crouch` loop, `squat` (jump-off) | 80, 5 | 60, 4 | crouch must be reached in 4 ticks |
| `jump`, `jump2` | 43 | 45, 38 | tucked at the top |
| `land` | 3 | 2 | |
| `dash`, `backdash`, `airdash` | 20, 24, none | 15, 18, 14 | |
| `block`, `block_crouch`, `block_air` | 4 in, hold | 3 in, hold | |
| `hit_high`, `hit_low`, `hit_heavy`, `hit_gut`, `hit_crouch` | 22 to 31 | same | strongest pose on tick 0, not later |
| `air_hit` loop, `spin` (after a wall crack) | 24, 30 | same | |
| `down`, `rise`, `roll`, `recover` | 34, 18, 24, 16 | same | |
| `thrown`, `tired`, `lose` | 30, 90 loop, 120 | same | `tired` is also the pose during the last word |
| `intro`, `win`, `finisher`, `finished` | 150, 180, 300, 300 | same | `finisher` hit pose: 190 Veldgrom, 170 Sumiro |

## 8. Later (notes only, build nothing)
- **3 against 3:** a side is a list of fighters with one meter. The first version has a list with one entry. Red health: half of the damage taken can heal while resting.
- **Assists:** LB and LT are reserved. An assist is one existing move of a resting fighter, with its own wait time. Strain stays with the victim, whoever hits.
- **Tag and team combos:** tag = hold an assist. A tag in the air continues the combo; strain is not reset.
- **Team super:** both supers in a row for 2 bars, one strain count.
- Strength versions of specials through the motions; more fighters, stages, online. The simulation is already repeatable, which online play needs.

## 9. Who does what, and how the tester can tell
| Who | Task | Files |
|---|---|---|
| Programmer | sections 2, 3, 6; replay every entry of `combos` as an automatic test | `*.gd`, `anim/` |
| Artist | section 4 bodies, stage, effects for the `fx` tags | `fighters/`, `stage/`, `fx/` |
| Interface | health, meter, clock, hit counter, strain bar in training, trials list, settings | `ui/`, `sfx/`, `fonts/` |
| Tester | the list below | none |

1. All 20 stored combos give the listed hits and damage in the engine. 2. The same inputs give the same fight twice.
3. No combo passes strain 100 except the end of a super. 4. Both fighters win against each other on level 3 about equally: 40 to 60 of 100 computer fights.
5. A round lasts 30 to 70 seconds between two people. 6. With gore off nothing red is ever shown. 7. Five people try it: do they repeat a combo without being asked?
