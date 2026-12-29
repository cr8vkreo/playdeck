# Vigil: design of the fight (you with the sword, and Bellward)

Builds on `docs/superpowers/plans/2026-12-28-vigil-souls.md`. All numbers are starting values, not tested.
What hurts the game most today: a boss blow costs half your health and you get 0.5 to 1.6 s to answer. So the main rule is:
**every blow can be read, and every blow you answer pays you with time to hit back.**

**How to read the numbers**
- Seconds from the first frame of the move, metres in the world, damage against 100 health.
- If `MOVES.md` gives another time for a clip, take its time. The minimums in section 6 still hold.
- "Gap" is `foe.far()`. In `moves.gd` a foe's `go` is multiplied by `size * 0.9` (Bellward: 1.395) and `near` by
  `size * 0.8` (1.24). Divide the metres and `near` values below by those.
- "Opening" is from the end of his last cut to the end of the move. He stands in place all that time.

## 1. You, with the sword

`power()` at the start is 25. Damage is a multiple of it. Damage and stance of the three light cuts stay as they are today,
so husks, soldiers and knights fall in the same number of cuts.

| Blow | Damage | Stance | Stamina | Cut | Roll from | Next blow from | Walk or guard from | Length | Forward | Hit stop |
|---|---|---|---|---|---|---|---|---|---|---|
| `ds_cut_1` | 1.00 (25) | 18 | 14 | 0.28-0.38 | 0.42 | 0.46 | 0.60 | 0.90 | 0.6 | 0.05 |
| `ds_cut_2` | 1.05 (26) | 18 | 14 | 0.28-0.38 | 0.42 | 0.46 | 0.60 | 0.90 | 0.6 | 0.05 |
| `ds_cut_3` | 1.60 (40) | 32 | 14 | 0.40-0.52 | 0.62 | 0.72 | 0.80 | 1.10 | 0.9 | 0.07 |
| `ds_heavy` | 2.00 (50) | 42 | 25 | 0.55-0.68 | 0.80 | 0.88 | 0.95 | 1.35 | 1.1 | 0.10 |
| `ds_run_cut` | 1.35 (34) | 28 | 18 | 0.22-0.40 | 0.58 | 0.64 | 0.72 | 1.00 | 2.4 | 0.07 |
| `ds_roll_cut` | 1.00 (25) | 18 | 14 | 0.20-0.32 | 0.44 | 0.48 | 0.60 | 0.85 | 0.9 | 0.05 |
| `ds_counter` | 1.70 (42) | 60 | 20 | 0.25-0.37 | 0.58 | 0.64 | 0.75 | 1.00 | 0.8 | 0.10 |

**Charging.** `ds_heavy` holds its raised pose at 0.40 for up to 0.60 while the button is down. A full charge gives damage
x1.5 (75) and stance x1.4 (59), rising evenly. A gleam on the blade shows it is full. You can turn at 3.2 rad/s while holding.

**Chaining**
- Light, light, light gives cuts 1, 2, 3, then 1 again. The third cut starts 1.32 after the first press, the roll out of it
  is free at 1.54. The chain is forgotten 0.45 after a blow ends.
- Light out of a sprint of at least 0.35: `ds_run_cut`. Heavy out of a sprint: the same.
- Light in a roll: `ds_roll_cut`, from 0.58 of the roll; it counts as cut 1. Heavy in a roll: `ds_heavy`, from 0.58.
- Light after a backstep: `ds_cut_1`, from 0.32.
- A press is kept 0.35; the newest wins. Nothing cancels a blow before its cut is over.

**Roll and backstep**

| | Length | Cannot be hit | Way | Stamina | Next roll from |
|---|---|---|---|---|---|
| Roll | 0.76 | 0.00-0.45 | 4.3 | 16 | 0.68 |
| Backstep | 0.40 | 0.00-0.25 | 1.9 | 9 | 0.36 |

**Stamina.** 100. Comes back 0.45 after the last cost at 45 a second, 16 with the guard up, not during a blow. Any action
is allowed above 0. At 0 or below it waits 1.0 and there is no sprinting until 25. A chain and a roll cost 58; two chains
and a roll cost all of it. That is the price of greed.

**Guard (hold).** Works to the front, 77 degrees each way. Health lost: 18% of the blow. Stamina lost: 0.74 x damage plus
the blow's `drain`. At 0 stamina the guard breaks: 0.95 helpless, roll from 0.60. Walking with the guard up: 2.1.

**Guard counter.** Heavy within 0.60 of a blocked blow gives `ds_counter`. It may start 0.10 after the block. The window
shows as a short glint on the sword. Blocking shock waves does not open it. In the middle of a combo it is a bad trade: his next cut comes
before you are out of it. After the last blow it is the best answer there is.

**Parry.** Guard pressed less than 0.20 before the blow lands, as today. Costs nothing, you take nothing. Bellward loses
80 stance; Maren and Osric keep 45. It does not cut his combo short unless the stance breaks.

**Healing.** Unchanged: 48 health at 0.62, free at 1.10, walking at 1.3, roll out from 0.12. A hit before 0.62 stops it and
the flask is not used. It fits into any of his openings. He never reacts to the button.

**Being hit**
- Ordinary: 0.38 helpless, roll from 0.24. Knocked down: up at 1.95, roll from 1.45, cannot be hit from 0.35 until up.
- New, against everybody: after any hit that costs health nothing can hit you for 0.40, and for 0.30 after getting up.

## 2. Bellward

| | Today | New |
|---|---|---|
| Health | 1150 | **1150**, unchanged (46 first cuts, or about 12 full chains) |
| Stance | 130 | **240** (a chain takes 68, a counter 60, a parry 80) |
| Stance comes back | after 4 s, 35% a second | after 6.0 without a hit, 20 a second |
| Between attacks | 0.7-1.6, x0.75 in phase two | **1.0-2.2 in both phases** |
| Speed in phase two | x1.10 | **x1.00** |
| Phase two at | 55% | 50% (575) |

Why 1150 is right: one round is about 0.9 wind-up + 0.3 cut + 1.7 opening + 1.6 walking = 4.5 s. A person who lands two to
three cuts in six rounds of ten, plus two or three stance breaks, does about 13 a second: about 90 s.

### His blows
Wave damage is separate. All cuts, waves and tolls can be blocked from the front.

| Blow | Phase | Gap | Wind-up | Cut | Opening | Length | Forward | Damage | Drain | Parry | Knock |
|---|---|---|---|---|---|---|---|---|---|---|---|
| `bw_side` | 1, 2 | 0-3.5 | 0.95 | 0.95-1.20 | 1.50 | 2.70 | 1.6 | 22 | 0 | yes | stumble |
| `bw_two` | 1, 2 | 0-3.5 | 0.85 | 0.85-1.10, 1.75-2.00 | 1.60 | 3.60 | 1.4 + 1.4 | 18, 20 | 0 | yes | stumble |
| `bw_slam` | 1, 2 | 0.5-4.0 | 1.20 | 1.20-1.38 | 2.20 | 3.58 | 1.5 | 34, wave 14 to 5.0 m | 25 | no | down |
| `bw_leap` | 1, 2 | 5.0-11.0 | 0.80, in the air to 1.60 | 1.48-1.66 | 2.20 | 3.86 | to you | 32, wave 14 to 6.0 m | 25 | no | down |
| `bw_rush` | 1, 2 | 6.0-13.0 | 0.85, runs to 1.65 | 1.65-1.87 | 2.00 | 3.87 | 8.0 | 28 | 15 | yes | down |
| `bw_toll` | 2 | 3.0-9.0 | 1.30 | rings at 1.30, 2.10 | 2.00 | 4.10 | 0 | 18 each, to 9.0 m | 0 | no | stumble |
| `bw_three` | 2 | 0-3.5 | 0.85 | 0.85-1.10, 1.72-1.97, 2.97-3.17 | 2.00 | 5.17 | 1.3 + 1.3 + 1.2 | 18, 18, 24 | 0 | first two | stumble |
| `bw_drag` | 2 | 0-3.5 | 0.95 | 0.95-1.25 | 1.70 | 2.95 | 2.2 | 24 | 0 | no | stumble |

**One blow, one hurt.** A cut and its wave share one mark. If the cut hit you, was blocked, or passed through your roll, its
wave does nothing. The two tolls are two blows with a mark each. A wave starts 0.05 before the cut ends.

**Turning.** He follows you at 2.0 rad/s in the wind-up and stops 0.25 before each cut. Between the blows of a combo: 1.5.
In the opening he does not turn until its last 0.40. `bw_leap`: the landing place is fixed when his feet leave the ground
(0.80), 1.4 m short of you. `bw_rush`: 0.8 rad/s while running, none from 1.40. `bw_toll`: no turning needed.

### What you see, and the answer
The pose must be recognisable as a black shape at 6 m, and be reached by 60% of the wind-up. Then he holds it, still moving a little.

| Blow | What it is for | Shape in the wind-up | Differs by | Right answer |
|---|---|---|---|---|
| `bw_side` | The plain one. Teaches the roll. | Bell low and far out at his **right hip**, chest turned right, knees soft | Only one with the bell low at the side | Roll in towards him; or block, then counter |
| `bw_two` | Punishes hitting after the first blow | Bell up over his **left shoulder**, elbow pointing at you, back half shown | Only one that starts on the left | Roll in, wait, roll again; or block both, counter |
| `bw_slam` | The big one with the big reward | Both arms straight up, bell **above his head**, standing at his tallest | Tallest, symmetrical shape | Roll past his side, late. Do not back away: the wave follows |
| `bw_leap` | Ends running away and safe healing far off | **Deep crouch**, both knees bent, bell on the ground behind him | Lowest shape, seen only from 5 m or more | Roll in under him as he comes down |
| `bw_rush` | Closes a long gap | Left shoulder forward, bell **hugged to his chest**, foot scrapes twice | Bell hidden behind the body, leaning at you | Walk sideways until he is 3 m away, then roll across; or block |
| `bw_toll` | Makes you roll in rhythm | Upright and still, bell **held out in front** on one straight arm, warm glow gathers | Only one that glows, only one with the arm in front | Roll in through each ring, 0.80 apart; or be further than 9 m |
| `bw_three` | Tests patience: the third waits | Bell up on his **right shoulder**, left foot a full step forward | High right, where `bw_side` is low right | Two rolls, then wait for the glint, then the third |
| `bw_drag` | Ends backing off all the time | Turned away, bell **on the stones behind him**, a scrape and sparks | Standing, not crouching; sparks | Roll in. Its sweep reaches 5.5 m, so rolling back fails |

- `bw_three`, third blow: he lifts the bell overhead and holds. At 2.57, 0.40 before the cut, the bell glints and
  clinks once. The glint is always at the same moment.
- One sound rule for all: blows that **cannot be parried** begin with a deep hum of the bell, the others with a rattle of its chain.

### How he chooses
1. After an opening he walks and measures you for 1.0 to 2.2 (evenly random), holding a gap of 2.5 to 3.5 and circling at 1.7.
   If you hit him in that time, the rest of it is cut, but never to less than 1.0 in all.
2. Then he takes a blow that fits the gap. If none fits, he walks to you at 2.3, or runs at 4.0 when the gap is above 5.
3. Never the same blow twice in a row. Never two of `bw_leap`, `bw_rush`, `bw_toll` in a row. After them he comes close.
   If this leaves nothing for the gap, he walks in and chooses again.
4. `bw_slam`, `bw_leap` and `bw_rush` rest 8.0 after use, `bw_toll` 14.0, the others 0.
5. He does not start a blow while you lie on the ground, nor in the first 0.60 after you are up.
6. He never looks at your buttons, your healing or your stamina.

| Weight | side | two | slam | leap | rush | toll | three | drag |
|---|---|---|---|---|---|---|---|---|
| Phase one | 3 | 3 | 2 | 3 | 3 | - | - | - |
| Phase two | 2 | 2 | 2 | 2 | 2 | 2 | 3 | 3 |

**The first three blows of every fight are `bw_side`, `bw_slam`, `bw_two`**, in that order. He walks up to use each. If you
stay further than 5 m away for 4.0, he may leap or rush, and then goes on with the order.

### Phase two
- At 575 health he finishes the move he is in, with its whole opening. If his stance is broken, that ends first.
- Then `bw_rouse`, 2.6 long: he goes down on one knee, strikes the bell, rises, and the bell glows from then on. The game slows for 0.5
  as today, music and sound change. It does no damage and pushes nobody. Your hits count, his stance does not move.
  It is a gift: heal or hit.
- Then 1.0 to 2.2 of walking, then the three new blows in a fixed order: `bw_toll`, `bw_drag`, `bw_three`. For the toll he
  accepts any gap below 9. After that he chooses freely. Old blows keep exactly their times.

### Stance break
- At 0 stance, at any time except `bw_rouse`: `bw_stagger`, on his knees for **3.0**. A blow under way ends at once, and so
  does its wave if it has not started.
- Light, close to him, is the deep thrust: 85 damage (3.4, unchanged). He then stays down until 1.90 after the thrust began, which is
  room for two more cuts. Today cuts miss him in the state `pierced`; for Bellward they must land once the thrust is over.
- Cuts while he is down do x1.25, as today. One thrust per break. The whole reward is about 150, 13% of his health.
- He gets up with full stance and walks 1.0 to 2.2 before the next blow.

## 3. GENTLE, STEADY, CRUEL
Keep the two numbers in `play.gd`; add nothing.

| | Damage | Walking between attacks | Biggest blow | Ordinary blows you survive |
|---|---|---|---|---|
| GENTLE | x0.55 | x1.6 (1.6-3.5) | 19 | 7 |
| STEADY | x1.0 | x1.0 (1.0-2.2) | 34 | 4 |
| CRUEL | x1.35 | x0.7 (0.7-1.5) | 46 | 3 |

Wind-ups, cuts, openings, health and rules of choice are the same on all three. What you learn on one is true on the others.
On CRUEL the floor in rule 1 of the choosing is 0.7.

## 4. Teaching without a wall of text
One line at a time in the existing `hint` place, at most eight words, only in a fight, gone as soon as you have done it once.
Not saved (the save format is fixed): it may come again after a restart of the game.

| You learn | From what | Line, only if it goes wrong |
|---|---|---|
| Rolling in | First blow is always `bw_side`, slow and alone | After 2 hits taken: "[ROLL] into the blow, not away" |
| The big opening | Second is always `bw_slam`; he pulls at the stuck bell | none |
| Waiting for a second blow | Third is always `bw_two` | none |
| Guard counter | Glint on your sword after a block | After 3 blocks without one: "After a block: [HEAVY]" |
| Stance | The bar under his health and its sound | At the first break: "[LIGHT] close to him: strike deep" |
| Stamina | The bar flashes when a press is refused | After 3 refusals: "Keep some stamina for a roll" |
| Healing | `bw_rouse` leaves 2.6 of peace | The present flask line stays |
| New blows of phase two | They come one by one, in a fixed order | none |

Two lines never show within 6 s. The death screen gives no advice.

## 5. The other foes
They keep their moves, health and rests. These shared changes reach them:

| Change | For the player |
|---|---|
| Roll safe 0.00-0.45 (was 0.03-0.42), costs 16 (was 20) | easier |
| Stamina back after 0.45 (was 0.55), heavy costs 25 (was 28), third cut 14 (was 20) | easier |
| 0.40 without a second hit; 0.30 after getting up | easier, most of all against Maren's and Osric's combos |
| First cut lands at 0.28 (was 0.16), a chain takes 1.64 (was 1.39) | **harder**: fewer cuts fit, more trades with husks |
| Full run after 0.25 (was 0.14), slower stop | **harder**: walking out of a blow |

- Phase-two speed, phase-two rest, the 55% line, the parry's 45 and stance recovery become values of each boss in `KIND`.
  Maren and Osric get today's values, Bellward the new ones. Do not change the shared code for all three.
- Greatsword and spear keep all their present blows and costs. With them, light after a roll still gives the running
  blow, and heavy after a block is their normal heavy.
- Test: same player bot, same seeds, before and after, for each other foe. Wins may not fall by more than 5 in 100, hits
  taken may not rise by more than 10%. If one fails, multiply **that foe's** `rest` by 1.15, once. Change nothing else.
- Honest note: Maren and Osric stay as hard as the owner finds them now (blows up to 50). They are the next part.

## 6. Checklist for the tester (STEADY, level 0, no shards, sword, 3 flasks)

| # | Measure | Passes when |
|---|---|---|
| 1 | Person-like bot (reacts in 0.30 +- 0.06, misjudges 1 in 5, sometimes greedy), 100 fights | 40 to 60 wins |
| 2 | Length of the fights it wins | median 75-120 s, nine of ten within 60-150 s |
| 3 | Same bot on GENTLE and CRUEL, 100 each | GENTLE at least 75 wins, CRUEL fewer than STEADY |
| 4 | Stand still at 100 health, take only ordinary blows (side, two, three, drag) | alive after 4 hits, whichever they are |
| 5 | Biggest loss from one blow with its wave | 34 or less, and never two losses from one mark |
| 6 | Every wind-up (leap and rush: until his feet leave the spot) | 0.70 to 1.30 |
| 7 | End of one cut to start of the next in a combo | 0.55 or more, every time |
| 8 | His turning before each cut | 0 degrees in the last 0.20 |
| 9 | Opening after each blow; after slam and leap | 1.50 or more; 2.00 or more |
| 10 | Dodge the last blow of each attack by a roll in, then light x3 | all three cuts land before his next cut, for all 8 |
| 11 | End of an opening to the next wind-up, 200 attacks | 1.0 or more; no more than 2.2 when a blow fits the gap |
| 12 | Same 200 attacks | no blow twice in a row; first three are side, slam, two |
| 13 | Same blow in phase one and two | times equal to within 1 frame |
| 14 | `bw_rouse` | once per fight, 2.6 long, 0 damage to you |
| 15 | Stance break | 3.0 down; thrust 85; two more cuts land after it |
| 16 | Press to first visible change | 2 frames or fewer for light, heavy, roll, guard |
| 17 | Roll started 0.40, 0.25 and 0.05 before a cut of 0.20 or less | hit only for 0.40 |
| 18 | Pictures of the eight wind-ups as black shapes at 6 m, names hidden | somebody who has seen them once names 7 of 8 |
| 19 | Other foes, before and after | limits of section 5 |

**Tune in this order, one at a time, then measure again.** Fight too long or short: his health, steps of 100. Too few wins:
damage of `bw_two` and `bw_three`, steps of 2. Still too few: raise the 1.0 between attacks to 1.3. Too many wins: the opening
of `bw_side` and `bw_two`, never below 1.50. Do not shorten a wind-up to make him harder.

## 7. Where the plan's rules rub, and what this design does
1. **"Opening of 1.5" and "walks 1.0 to 2.2".** They could mean the same time. Here they are added. That is slow on purpose:
   the owner finds him far too hard. Stamina, not his speed, stops you from cutting on and on.
2. **"0.55 after the last" blow.** Counted from cut start to cut start it would come before a second roll is possible (0.68).
   Here it is counted from the **end** of one cut to the **start** of the next. With cuts of 0.25 that is 0.80 or more.
3. **"Every wind-up 0.7 to 1.3".** Leap and rush also travel before the cut. The rule counts for the part on the spot.
4. **"A roll or guard answers at once" and "blows commit".** At once means from standing, walking and running, not in a blow.
5. **"Four ordinary blows".** With 100 health none may exceed 24. Slam, leap, rush and toll are not ordinary.
6. **"Light 14, heavy 25" and other weapons unchanged.** These costs are for the sword only. Roll and backstep are for all.

## 8. Can wait
His own music for phase two; the hum and rattle, if the sounds are not ready (the shapes must be enough without them); a
different deep thrust for him; new numbers for Maren, Osric, greatsword and spear.
