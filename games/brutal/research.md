# Research: system, feel and animation numbers

This is an original game: own name, fighters, moves, look, stage and music. Other games appear here only as
evidence for general genre mechanics. Do not copy their moves, move names, art, sounds or finishers.

Researched 2026-12-29. 1 tick = 1/60 s. Marks:
- **[S]** sourced, link given. **[S-]** seen only as a search extract of the page, or from one weak source.
- **[R]** recalled genre knowledge, no source opened. **[E]** our estimate: a start value to test, not a fact.
- Nothing here was measured in a running game.

## 1. System

### What the reference game does
| Rule | Finding | Mark |
|---|---|---|
| Chain | Light > medium > heavy > launcher, each cancels into the next | [R] |
| Launcher | Launches, then super jump cancel into an air chain ending in a knockdown | [R] |
| Bounces | Normally one ground and one wall bounce per combo; a few moves force an extra one | [S] [community sheet][sheet] |
| Hit on the ground (OTG) | Exists. "One per combo" is documented for the 2017 successor, not for this game | [S-] [successor notes][mvci] |
| Hitstun decay | Hitstun shrinks as the combo goes on. Exact formula unknown, seems to follow a timer | [S] [sheet][sheet], [forum][decay] |
| Damage scaling | Counts hits, starts at hit 2; floor depends on fighter and move type | [S-] [wiki, 2011 version][scal] |
| Floors, one example | Normals 10 %, specials 10 %, supers 35 % | [S-] [wiki][skrull] |
| Throw starter | Extra 50 % scaling on what follows (2011 version) | [S-] [wiki][scal] |
| Pushblock | Two attack buttons during blockstun; pushes attacker away, less chip | [S-] [sheet][sheet], [guide][gr] |
| Throw escape | About 7 ticks | [S] [sheet][sheet], one source |
| Comeback mode | Once per match, faster and stronger, stronger with fewer fighters left | [S] [sheet][sheet] |
| Its length | 10 / 15 / 20 s with 3 / 2 / 1 fighters: 2011 version only | [S-] [guide][gr] |
| Snapback | Costs one meter level, forces the opponent's fighter out (2011 version) | [S-] [wiki][scal] |
| Health | 750,000 (after a patch) to 1,250,000 (heaviest); 880,000 and 900,000 in between | [S-] [Capcom][cap], [community][thor] |

**Solo and team.** Solo has no assists, so no assist extensions, no covered approaches, no tag recovery of health,
and the comeback mode would always be at its strongest. Leave comeback mode and snapback out of version 1. [E]

### Frame data
Sourced samples [S-], startup/active/recovery: light 5/3/10, +3 on hit, +1 on block, 50,000 damage; medium 8/3/21,
-3 on hit, -5 on block, 75,000 ([wiki][ryu]; extract was jumbled). Launcher 9/4/29, -12 on block, 65,000 ([wiki][str]).

Start values [E], on a scale of 10,000 health (startup / active / recovery):

| Move | Ninja | Thunder | Damage N / T | Hitstun | Blockstun | Hitstop |
|---|---|---|---|---|---|---|
| Light | 5/3/10 | 7/3/12 | 300 / 450 | 17 | 13 | 8 |
| Medium | 8/4/16 | 10/4/19 | 500 / 700 | 21 | 16 | 10 |
| Heavy | 11/4/21 | 15/5/25 | 700 / 1000 | 26 | 19 | 13 |
| Launcher | 9/4/28 | 12/5/30 | 600 / 850 | launch | 19 | 14 |
| Air light, medium, heavy | 5, 7, 9 startup | 6, 9, 12 startup | as ground | 18, 22, 26 | 13, 16, 19 | 8, 10, 13 |
| Throw | 3/2/24 | 5/2/26 (command throw 8) | 1000 / 1400 | knockdown | - | - |
| Super | 5 after the flash | 8 after the flash | 2800 / 3400 | knockdown | 25 | 6 per hit, 20 last |

- A cancel connects when remaining hitstun >= startup of the next move. Test this for every chain in the data.
- Health: Thunder 11,500, Ninja 9,000. [E]
- Aim: easy combo 20-25 % of health, practised combo without meter 30-40 %, with super 45-55 %. 12-25 hits. [E]

### Proposed rules, all integer [E]
- Damage in percent by hit: `100 100 90 80 70 60 52 45 39 34 30 26 23 20`, then 15. Floor 15, supers 40.
  Calculated at 500 base damage per hit: 8 hits 2985, 12 hits 3630, 20 hits 4295, 25 hits 4670. That is 26 / 32 / 37 / 41 %
  of Thunder's health but 33 / 40 / 48 / 52 % of Ninja's: above the aim, so start by lowering heavy damage or raising
  Ninja's health if rounds end too fast.
- Hitstun minus 1 tick per 30 combo ticks up to 180, then 1 per 12. Do not count hitstop or the super flash.
- One ground bounce, one wall bounce, one OTG per combo. A used-up bounce becomes a normal knockdown.
- Pushblock: 20 ticks, moves the attacker 1.6 m; if the defender is in the corner, same distance.

## 2. Movement, stage, camera

No reliable numbers for the reference game were found; the wiki that has them refuses automated readers.
One engine sample [S-]: walk 2.4, back 2.2, run 4.6, jump 8.4 pixels per tick ([docs][kfm]). So run is about
2x walk, and back is about 90 % of forward. All of the following is [E].

| | Ninja | Thunder |
|---|---|---|
| Height | 1.75 m | 2.15 m |
| Walk forward / back, mm per tick | 55 / 48 | 38 / 33 |
| Ground dash | 18 ticks, 2.6 m | 24 ticks, 2.2 m |
| Dash may be cancelled by crouch, attack, jump | from tick 6 | from tick 10 |
| Jump squat | 3 | 5 |
| Jump: start speed, gravity (mm/tick, mm/tick2) | 200, 9 = 2.3 m, 45 ticks | 195, 10 = 2.0 m, 39 ticks |
| Super jump | 285, 9 = 4.7 m, 64 ticks | 280, 9 = 4.5 m, 63 ticks |
| Air dash | 14 ticks, 2.4 m, one per jump | none, or 16 ticks, 1.8 m |

- Wavedash is simply dash, crouch, dash. Keep it: it costs one cancel rule and gives depth.
- Stage 20 m wide; fighters at most 8.5 m apart; start 3 m apart.
- View 7 m wide when close, 10 m when far (about 4 and 5.6 m high in 16:9). A super jump needs 6.5 m of
  height, so the camera must also move up. Follow the midpoint; keep the floor visible except in air combos.
- Zoom in slowly (30-40 ticks), out quickly (10-15). Camera is display only and never decides a wall.

## 3. Input

| Finding | Mark |
|---|---|
| Buffers: Street Fighter 6 and Guilty Gear 4 ticks, Tekken 8 up to 8 | [S-] [forum post][steam], [Tekken guide][tek] |
| Street Fighter 6 widens dash and wake-up buffer to 8 ticks in total | [S-] [wiki][sf6] |
| Its simple controls: one-button specials, assist-button combos, 20 % less damage | [S-] [guide][mod] |
| The same special done with the full motion keeps full damage | [S-] [guide][mod] |

Proposal [E]:
- Buffer 6 ticks for attacks, 8 for dash, wake-up and landing. Presses made during hitstop count.
- Quarter circle: 12 ticks between steps, diagonals may be missing, button up to 10 ticks after the last step.
  Newest and longest motion wins. No motions beyond quarter circles and double tap in version 1.
- Easy combo: pressing light again and again gives light, medium, heavy, launcher, jump, air chain. It
  is real chain data, only chosen automatically. No bounce, no OTG, no super, so it stops near 20-25 %.
  Any other button leaves it at any moment. That is where the depth stays.
- Special button plus a direction = special; the motion does 10-20 % more. Both layouts are always active.

| Xbox pad | Action | Xbox pad | Action |
|---|---|---|---|
| X / Y / B | Light / medium / heavy | RT | Super (special + heavy) |
| A | Launcher; in the air: slam | LT | Dash |
| RB | Special + direction | LB | Throw; later assist 1 |

Up jumps, down then up super jumps, back blocks, two attacks while blocking push away. LB needs a new place for
the throw (forward + heavy) once assists arrive; decide that before players learn it.

## 4. Strong hits

- Hitstop: most fighters about 9 / 11 / 13 ticks, old ones about 14 for all ([article][freeze]) [S]. Capcom's own
  teaching example is 8 / 12 / 16, shortened for multi-hits; projectiles do not freeze the attacker ([column][capstop]) [S-].
- Hit and block usually freeze equally long ([article][freeze]) [S]. We may use 2 less on block. [E]
- The victim shakes more than the attacker, and freeze grows with power ([write-up of a Sakurai video][sak]) [S-].
- Mortal Kombat 1 layers impact, whoosh and drone, makes body, face and blade hits sound different, and lowers
  everything else for the hit ([interview][mk1]) [S].

| [E] | Light | Medium | Heavy | Launcher | Last hit, super, KO |
|---|---|---|---|---|---|
| Victim shake, mm each way | 15 | 25 | 45 | 50 | 70 |
| Camera shake, mm / ticks | 0 | 15 / 6 | 40 / 10 | 60 / 12 | 100 / 18 |
| White flash on victim, ticks | 2 | 2 | 3 | 3 | 4 |
| Zoom | - | - | 2 % | 4 % | 8 % |

- Shake alternates each tick and fades out; it moves the model, never the simulation box.
- KO: 20 ticks freeze, then 60-90 ticks at a third of the speed. Run fewer simulation ticks per second; do not
  change tick length.
- Sound per hit: whoosh at startup, crack on tick 0, body thud, low boom (heavy and up), voice or debris. 3-5
  variants, pitch +/- 5 %, duck music 4-6 dB for 150-250 ms.
- Settings: reduce shake and flashes, gore off. No full-screen flash more than 3 times a second.

**Cinematic hits.** Mortal Kombat X's x-ray uses the full three-part meter ([glossary][mkx]) [S-]. Mortal Kombat
11's fatal blow opens at 30 % health, can be blocked or miss, takes almost 30 %, and counts once per match
([guide][fb]) [S-]. Its timed critical hits work once per match each and cost no meter ([guide][kb]) [S-].
Startup, armour and the wait after a miss: not found.

Structure for ours [E]: (1) a normal hit that can be blocked; (2) on hit, both freeze 20 ticks and the camera cuts;
(3) three beats of 40-60 ticks, each one hit in close-up with a longer hold; (4) knockdown at a fixed distance.
90-180 ticks in all, damage fixed at the start, simulation runs one "locked" state. Finisher after the last
round: prompt, 5 s window, 4-8 s scene, name on screen, result. Both need original choreography.

## 5. Infinites and usual bugs

Past failures [S] ([bug history][bugs]): switching fighters during a super reset scaling and decay; a tag in the air
switched decay off, giving endless combos; landing into crouch skipped the neutral state and kept the juggle alive.
**Lesson: combo state belongs to the victim and is cleared in one place only: when the victim can act again.**
Skullgirls has no decay; it uses an "undizzy" budget and lets the victim burst out ([wiki][sg]) [S-].

Four fences for ours [E]: decay, bounce/OTG limits, falling a little faster after hit 15, and a hard stop at 600
combo ticks (victim falls, cannot be hit until up). Have the computer try random strings and report combos above
60 % or 600 ticks.

| Problem | Rule [E] |
|---|---|
| Victim in the corner | Push the attacker back by the amount the victim could not move |
| Overlap | Split it equally in whole mm; give the odd mm by a fixed rule, not always to player 1 |
| Both at the same x | Keep the previous facing; never take the sign of 0 |
| Side switch | Turn only in neutral, at the start of a move, or on landing; never in a move |
| Crossup | Block direction depends on the attacker's position at the hit; 3 ticks of grace on a change |
| Motion while sides switch | Store left/right, turn into forward/back when read; accept either side for 6 ticks |
| Landing in the corner | Nobody lands between the wall and a cornered fighter |
| Both hit in one tick | Collect all hits from both, then apply. Both are hit. Never one player first |
| Strike against throw in one tick | Strike wins |
| Both throw in one tick | Throw break, both pushed apart. Escape window 9 ticks |
| Throw during hitstun, blockstun, jump squat | Not possible; 5 ticks protection after each |
| Double KO | Draw for the round; last round is replayed |
| One attack hits every tick | Remember who was hit, per hit number of the attack |
| Hitstop | Freeze state timers of both; still read input; projectiles keep moving |

Test: swap the players and mirror the inputs; the result must be the exact mirror image.

## 6. Mixamo

**Licence:** royalty-free in games, also commercial; do not pass on the raw files ([Adobe][ado]) [S-].
**Names:** clips that are already in the library are confirmed by its catalogue. **No other name could be confirmed**:
Mixamo needs a login and no public name list was found. They are from memory; "?" marks the shakier ones. If a
name is missing, search the word in brackets in the shopping list.

**Already here, do not download:** 55 boxing takes (jabs, crosses, hooks, body blows, ducks, nine blocks), hits large and
small from four sides, four deaths, block start/idle/react/end, 12 spells, Mutant roar / flex / swipe / jump attack
/ punch, unarmed walk, run and jump, Great Sword and Axe kicks.
Really missing: kicks, uppercuts, air attacks, sweeps, throws, launch/fall/land, get-ups, dashes, fast poses.

**Settings** [R, check in the dialog]: FBX Binary, Without Skin, 60 fps, keyframe reduction none. The simulation seeks by tick, so
60 fps avoids blending on short hits; 30 is fine for idles and poses. Character: always X Bot (in the
library). Tick "In Place" where offered (walk, run, dash); elsewhere drop the horizontal hip movement at import, because the simulation
moves the fighter. Keep the vertical hip movement for falls and get-ups, drop it for jumps and launches.
Leave the sliders alone. A Godot 4.6 user had arms clipping after retargeting; a T-pose reference was the suspected cure
([forum][godot]) [S-]. Not tested on 4.8: try one clip first.

### 45 states per fighter
| States | No. | Thunder | Ninja |
|---|---|---|---|
| Idle, walk forward, walk back, crouch | 4 | Mutant idle*, walks*, crouch* | Ninja Idle, walks*, crouch* |
| Dash, back dash, jump start, up, down, land | 6 | Mutant run*, Standing Dodge Backward*, Jump* | Sprinting Forward Roll?, Backflip, Jump* |
| Stand L M H | 3 | body jab*, hook*, Mutant swiping* | jab*, Side Kick, Roundhouse Kick |
| Crouch L M H (sweep) | 3 | Body Jab Cross?, body hook*, Leg Sweep | Low Kick?, Rasteira?, Leg Sweep |
| Launcher | 1 | Uppercut | Flip Kick? |
| Air L M H, slam | 4 | Elbow Punch?, Drop Kick, Mutant jump attack* | Flying Kick, Butterfly Twirl?, Hurricane Kick |
| Block stand, crouch, air, block hit | 4 | block set* | boxing blocks* |
| Hit high, low, crouch, air | 4 | reactions*, Stomach Hit | same |
| Launched, fall, ground bounce, wall hit, lying | 5 | Receiving An Uppercut?, Falling, Knocked Down | same |
| Get up, roll up, dizzy | 3 | Getting Up, Stunned | Kip Up, Stand To Roll?, Stunned |
| Throw, throw miss, being thrown | 3 | Double Leg Takedown pair? | same pair, other timing |
| Specials 1-3, super | 4 | 2h magic attacks*, area attack* | Fireball, Martelo 2, 1h magic* |
| Intro, win, lose, taunt | 4 | Mutant roaring*, flexing* | Quick Formal Bow?, Victory |

Rows add up to 48; the last three can wait. `*` = in the library. Victim states can be shared by both fighters.
Source clips are too slow for a fighter: 1-3 s against 18-45 ticks. Cut to wind-up, hit pose and return, and time each part to the move.

[sheet]: https://docs.google.com/spreadsheets/d/10XMXfYznUd9xchT_a91cPemKSwZBrKB5kOJBEVLE62w/edit
[mvci]: https://docs.google.com/document/d/16KLreX4v30LAESkprWXYy7OYMC0ZxeoDomPBvHxOfnw/mobilebasic
[decay]: https://archive.supercombo.gg/t/tips-on-avoiding-hit-stun-decay-in-umvc3/147006
[scal]: https://srk.shib.live/w/Marvel_vs_Capcom_3/Combo_Limiters/Damage_Scaling
[skrull]: https://srk.shib.live/w/UMVC3/Super-Skrull
[gr]: https://www.gamesradar.com/marvel-vs-capcom-3-beginners-guide/2
[cap]: https://news.capcomusa.com/2011/10/28/umvc3-character-change-log-capcom-characters
[thor]: https://reddit.birdcat.cafe/r/MvC3/wiki/thor
[ryu]: https://srk.shib.live/w/UMVC3/Ryu
[str]: https://srk.shib.live/w/UMVC3/Strider
[kfm]: https://elecbyte.com/mugendocs/tutorial3.html
[steam]: https://steamcommunity.com/app/1818750/discussions/0/4409670015902490178
[tek]: https://www.hotspawn.com/fgc/guides/tekken-8-taking-advantage-of-the-input-buffer
[sf6]: https://srk.shib.live/w/Street_Fighter_6/Game_Data
[mod]: https://esports.gg/guides/street-fighter-6/do-modern-controls-do-less-damage-in-sf6
[freeze]: https://sonichurricane.com/?p=1043
[capstop]: https://game.capcom.com/cfn/sfv/column/131545?lang=en
[sak]: https://wikidocs.net/461505
[mk1]: https://www.asoundeffect.com/mortal-kombat-1-game-audio/
[mkx]: https://www.gamepressure.com/mortalkombatx/glossary/z37732
[fb]: https://www.gamepressure.com/mortal-kombat-11/fatal-blow/z0c283
[kb]: https://www.gamepressure.com/mortal-kombat-11/krushing-blow/zfc282
[bugs]: https://words.infil.net/w01-bugs-p3.html
[sg]: https://wiki.gbl.gg/w/Skullgirls/Combo_Mechanics
[ado]: https://helpx.adobe.com/au/creative-cloud/faq/mixamo-faq.html
[godot]: https://forum.godotengine.org/t/mixamo-animation-retarget/137067
