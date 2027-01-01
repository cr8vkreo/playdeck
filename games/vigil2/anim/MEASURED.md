# The measuring sheet (step 1, A0)

Measured in code on every 1/60 s of the source clip, on the skeleton all clips share, with a blade of 1.4 m in the right hand; then looked at in strips of five pictures. Seconds are seconds of the **source file**. Side is what the man himself sees: R = his right (-X), L = his left (+X). "Contact" is when the tip crosses straight ahead at speed. Reach: hips to tip.

## How the hand holds the blade
The same in all great sword clips, so it is written once, in `play/figure.gd`:

| | In the space of the bone `RightHand` |
|---|---|
| Middle of the grip (`PALM`) | (0, 0.085, 0.03) |
| Blade points to (`BLADE`) | (0.86, 0.5, -0.05) |
| Edge points to (`EDGE`) | (-0.35, 0.55, -0.76) |
| Left palm | 0.18 to 0.20 m behind the right one along the grip: `Grip2` at y = -0.2 |

## Great sword (`Melee/Great_Sword/great_sword_...`)
| Clip | Contact | Comes from | Height of tip | Tip m/s | Feet step | Way of hips |
|---|---|---|---|---|---|---|
| `slash` | 0.65 | R above to L below; first swings back low past his right (0.17-0.37) | 1.8 | 32 | left 0.15-0.42 | 0 |
| `attack` | none | **a blow with the hilt**: the blade goes back over the shoulder and never comes to the front | - | 17 | none | 0 |
| `slash_2`, 1st cut | 0.83 | R above to L below, a chop | 2.0 | 27 | left 0.25-0.55 | 3.16 m, whole clip |
| `slash_2`, 2nd cut | 1.77 | L to R, level and rising | 1.3 | 39 | right 0.85-1.48 | |
| `slash_2`, 3rd cut | 2.68 | L to R out of a full turn | 1.7 | 32 | left 1.78-2.13, right 2.32-2.50 | |
| `slash_3` | **0.94** (not 0.70) | L below to R, rising; blade high 0.4-0.6 | 1.1 | 31 | right 0.22-0.50, 1.27-1.48 | 0 |
| `slash_4` | 0.75-0.83 | L to R, a full turn, rising | 1.3-2.4 | 27 | right 0.33-0.65, left 0.92-1.42 | 1.15 m |
| `slash_5` | 0.48 | R to L, level, out of a deep squat (hips 0.52 m) | 1.0 | 24 | right 0.18-0.43 | 0 |
| `high_spin_attack` | 0.38, 0.80, **1.13** | R to L three times: high, high in the turn, then R above to L below | 2.6, 2.1, 1.6 | 38 | left 0.52-0.95, right 1.22-1.40 | 2.38 m |
| `slide_attack` | 1.28 | R to L, level, kneeling (hips 0.68) | **1.0** | 30 | slides on the knee 0.3-1.0 | 3.55 m |
| `jump_attack` | 1.10 | R above to L below out of a hop (feet off 0.5-1.0) | 2.0 | 31 | left 1.27-1.78 | 3.24 m |

## Axe (`Melee/Axe/standing_melee_...`), one hand unless noted
| Clip | Contact | Comes from | Height of tip | Tip m/s | Feet step |
|---|---|---|---|---|---|
| `attack_horizontal` | 0.95 | R to L, level | 1.2 | 48 | left 0.33-0.48 |
| `attack_backhand` | 1.05 | **R below to L above**, an uppercut; not a backhand | 2.1 | 37 | right 0.78-1.17 |
| `attack_downward` | 0.85 | R above to L below, steep | 1.2 | 43 | none |
| `combo_attack_ver_1` | 1.98; 2.93 | R to L level; L to R rising | 1.1; 1.7 | 34 | right 1.78-2.28, left 2.85-3.58 |
| `combo_attack_ver_2` | 1.03; 1.63; 2.65 | R to L level; **L to R level**; straight from above | 0.9; 0.9; 1.1 | 39 | left 0.48-0.62, right 2.22-2.62 |
| `combo_attack_ver_3` | 1.02; 1.67 | R to L level; **L to R level** | 1.1 | 36 | none |
| `attack_360_low` | 1.00 | L to R, a full turn | **0.3** | 36 | right 0.23-0.83, left 0.78-0.88 |
| `attack_360_high` | 1.07 | L to R, a full turn, level | 1.0 | 48 | left 0.12-0.35, right 0.38-0.82 |
| `run_jump_attack` (both hands) | 1.75 | straight from above, ends in a deep squat | 1.5 at the front | 40 | lands 1.6 |

## Others in section 6 (bare hand, so speeds are of the hand)
| Clip | Contact | What it is |
|---|---|---|
| `Mutant/mutant_swiping` | 0.68 and 1.07 right hand, 1.30 left hand | three swipes; the left one from above is the strong one (20 m/s). Left foot steps 1.08-1.27 |
| `Mutant/mutant_jump_attack` | about 1.6 left hand | runs up 0.6-1.0, jumps 1.1-1.5, way 1.75 m |
| `Zombies/Classic/zombie_attack` | 0.78, 1.45 | both hands up, then down; feet stay |
| `Zombies/Scary/zombie_attack` | 1.05 | right hand R to L, 8.7 m/s; feet stay |
| `Longbow/standing_draw_arrow` | hand to the quiver 0.33 | whole clip 1.03 |
| `Longbow/standing_aim_overdraw` | - | stands drawn, almost still, 3.77 |
| `Longbow/standing_aim_recoil` | loosed 0.10-0.20 | whole clip 0.70 |

## Walking: the speed the clip really has, metres a second
Great sword: walk 1.11, walk_2 is **backwards** 1.03, strafe is left 1.18, strafe_2 right 1.27, run_2 forwards 4.37, `run` is **backwards** 2.64, strafe_3 left 2.40, strafe_4 right 3.16. Sprint: `Fantasy/Magic/standing_sprint_forward` 5.65. `Longbow/standing_dive_forward` rolls 3.61 m, `standing_dodge_backward` goes 2.19 m.

## Exchanged against PLAN 2.4, great sword
| Blow | Plan | Now | Why |
|---|---|---|---|
| L2 | `attack` | `slash_2`, 2nd cut | `attack` has no cut; this one comes from the left, against L1 |
| L3 | `slash_5` | `jump_attack`, its first cut | the squat looked ugly and stuck; the hop gives the third blow weight |
| after L1: H | `high_spin_attack` | `slash_4` | the plan's order gave R to L after R to L |
| after L2: H | `slash_4` | `high_spin_attack`, last cut | the same, the other way round |
| after H: H | `slash_2`, one cut | `slash_2`, 1st cut | confirmed: L to R, then R to L |
| Roll + L | `attack`, late | `slash_2`, 1st cut, entered late | as L2 |
| after H: L | L2 | L1 | H and L2 both come from the left |

Routes now, side measured in the game by `check_feel.gd -- routes`: L L L = RL LR RL; L H = RL LR; L L H = RL LR RL; H H = LR RL; H L L = LR RL LR; sprint L H = RL LR RL; roll H = RL LR; jump L, L2 = above, LR; jump H, L2 = above, LR; guard counter, L1 = LR RL.

## To change before the axe and the foes are built (A2)
- **Axe L1, L2 as planned come from the same side.** Proposal: L1 `attack_horizontal` (RL), L2 `combo_attack_ver_3` 2nd cut (LR), L3 `attack_backhand` (RL, rising).
- After L2 a heavy from the right is needed: `combo_attack_ver_2` 3rd cut, from above. `attack_360_high` (LR) fits after H (`attack_downward`, RL), `attack_360_low` (LR) after L1.
- Guard counter `combo_attack_ver_2`: take its 2nd cut (LR). Sprint `combo_attack_ver_1`, 1st cut: fits (RL, then L2).
- **Soldier, two cuts**: horizontal and backhand are again one side. `combo_attack_ver_2`, cuts 1 and 2, is one flowing pair, RL and LR.
- **Tide Knight, low sweep**: `slide_attack` cuts at 1.0 m, nobody would believe that a jump of 0.35 m clears it. `attack_360_low` has the tip at 0.3 m.

## Axe and foes as built (A2)
| Blow | Clip in the library | Side in the game |
|---|---|---|
| Axe L1, L2, L3 | `level_left` (attack_horizontal), `swing_right` (combo ver_2, 2nd cut), `rise_left` (attack_backhand) | RL, LR, RL |
| after L1: H / after L2: H / H, H | `low_right` (360_low) / `fall_chop` (combo ver_2, 3rd) / `steep`, `high_right` (360_high) | LR / above / RL, LR |
| sprint, roll, guard counter, jump L, jump H | `pass_left` (combo ver_1), `rise_left`, `swing_right`, `level_left`, `steep` | RL, RL, LR, RL, RL |
| Deep blow, both weapons; knight's chops | `base/deep` (great_sword_casting) | above |
| Soldier: cut / pair / leap | `swing_left` / `level_left`, `swing_right` / `leap_in` (run_jump_attack) | RL / RL, LR / above |
| Tide Knight: slash, back / sweep / chop, late chop / turn | `down_left`, `back_right` / `low_right` / `deep` / `turn_right` | RL, LR / LR low / above / LR |

- **Axe L2** was to be `combo_attack_ver_3`: the arm stays at the belly, reach 0.92 m. `combo_attack_ver_2`, 2nd cut, has the arm out: 1.28 m.
- **The soldier's single cut** passes at 0.9 m, the first of the pair at 1.1 m: over somebody still curled up from a roll. So the lower one is the single cut (tester's criterion 3: rolled 0.55 too early = hit).
- **The knight's turn** rises: straight ahead it is at 1.6 m and more. He aims 38 degrees past the player (`aside`), so that it meets him at 1.4 m.
- Running with the axe: legs `Magic/standing_run_*` 3.93 forwards, 3.25 back, 3.51 left, 3.95 right, arms of `Axe/standing_run_forward` from 1.6 m/s on.
- Reach of the axe, tip in front of where he stood when it began: L 1.61, 1.28, 1.72; H 1.70; deep 1.81. Great sword: L 2.44, 2.26, 1.87; H 2.83; deep 2.55.

## The bow (A3), library `bow`
| What | Clip | Seconds |
|---|---|---|
| `draw` | standing_draw_arrow | hand at the quiver 0.36, arrow on the string 0.60 (hands 0.20 apart), full 1.03 |
| `loose` | standing_aim_recoil | string let go at 0.17, arm comes down from 0.39 |
| `aim`, `aim_walk`, `aim_back`, `aim_left`, `aim_right` | the aiming ones | 1.11, 0.91, 1.43, 1.41 m/s; played faster for 1.3 |
| `walk*`, `run*` | bow in the left hand | walk 1.11, back 0.91, left 1.43, right 1.53; run 3.48, back 2.78, left 3.09, right 3.11; sprint: legs of `base/sprint`, arms of `run` |

- Fully drawn the hands are 0.66 apart, the line between them 3 degrees beside and 3 below straight ahead. Spine, Chest and UpperChest turn by a third each until that line is the way of the arrow (`bones/aim.gd`); left over: 2.2 degrees at most, measured in the game looking level, 35 degrees up and 31 down.
- The bow in the left hand: upper limb (-0.94, 0.14, -0.30), target (0.26, 0.93, -0.26) in the axes of the bone, middle of the grip as in the right hand (0, 0.085, 0.03).

## Ithrane (B0, B1), library `ithrane`
Measured in the game, 3.5 m tall, glaive, with the way of each blow, a man of 1.80 standing straight ahead. Metres between the middles (`check_ithrane.gd -- reach`).

| Blow | Clip, stoop | Hits from-to | Remark |
|---|---|---|---|
| `reap` | `swing_left`, **26** | 1.5-5.5 | with 8 the blade passes over a man at 1.5; with 22 it hit 16 of 20 |
| `back` | `swing_right`, 8 | 1.5-5.75 | |
| `fall`, `fall_held`, `fall_end` | `deep`, 8 | 2.0-6.75 | |
| `mow` | `low_right`, 0 | 2.25-6.25 | |
| `quake` | `fall_chop`, 16 | 2.25-6.5, the blade alone | the ring starts 0.45 after the cut begins |
| `descent` | `leap_in`, 0 | 0.75-7.25 | lands 2.4 short of him, a circle of 1.4 round the feet hits as well |

- Without `floor` the long blade went up to 1.9 m into the ground in Fall, Quake and Descent. Now the right hand is turned until the blade lies on the floor (`figure.gd`, `lay`): 0.14 at the deepest.
- `area2` (Wingbeat) is good: bent forward with crossed arms 0.90-1.50, opens 1.55-1.78. Held at 1.15.
- `area1`: a low stroke, then from above into the ground at 1.40-1.50. Not used.
- `power` (Gaze): he stands, blade upright before the face. The blade is **not** planted.
- `roar` (change of phase): arms wide 2.0-3.2.
- Nobody drinks in our collection: the left hand is brought to the mouth by `TwoBoneIK3D` (`figure.gd`, `sip`), wrist (0.08, 0.02, 0.17) in the axes of the head.
