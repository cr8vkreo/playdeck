# The new movements: `ds_*` (you) and `bw_*` (Bellward)

Seconds from the first frame, at rate 1.0. The tables are measured in `moves.txt` itself by `tools/library/measure.py`
(run it again after a change; it only rewrites the tables). Metres are in the world: for Bellward already times 1.55.

- **Cut from-to**: the point of the weapon moves at 45% or more of its top speed. **Straight ahead**: it is furthest in front.
  To hurt only with the front half of the arc, begin 0.05 before "straight ahead".
- **End pose reached**: the follow-through is over and the pose holds. **Way back starts**: the weapon leaves that pose.
- **Travel**: the way is IN the clip, with real steps under it. Take the body along with it (`actor.moved`, times the size),
  as `carried` does. Do not add a `go` of your own over it and do not let `tread` step as well, or the feet will slide.
  If a blow has to go further or less far, scale `actor.moved` only a little: the standing foot slides by the difference.

## You
<!-- ds_ -->
| clip | length | wind-up ready | cut from-to | straight ahead at | end pose reached | way back starts | travel | travel at the end of the cut | point at most | other marks |
|---|---|---|---|---|---|---|---|---|---|---|
| `ds_idle` | 3.20 loop |  |  |  |  |  | 0 |  |  |  |
| `ds_cut_1` | 1.10 | 0.17 | 0.20-0.37 | 0.30 | 0.43 | 0.67 | +0.78 ahead | 0.59 | 34 m/s |  |
| `ds_cut_2` | 1.10 | 0.1 | 0.20-0.37 | 0.27 | 0.43 | 0.67 | +0.68 ahead | 0.61 | 32 m/s |  |
| `ds_cut_3` | 1.50 | 0.27 | 0.30-0.47 | 0.43 | 0.57 | 0.93 | +0.92 ahead | 0.81 | 28 m/s |  |
| `ds_heavy` | 1.50 | 0.3 | 0.50-0.67 | 0.63 | 0.77 | 1.1 | +1.10 ahead | 0.92 | 25 m/s | hold 0.40 |
| `ds_run_cut` | 1.27 | 0.13 | 0.23-0.40 | 0.33 | 0.47 | 0.77 | +2.73 ahead | 2.23 | 36 m/s |  |
| `ds_roll_cut` | 1.10 | 0.1 | 0.13-0.30 | 0.27 | 0.4 | 0.63 | +1.01 ahead | 0.77 | 31 m/s |  |
| `ds_counter` | 1.40 | 0.17 | 0.23-0.40 | 0.37 | 0.5 | 0.8 | +1.30 ahead | 1.10 | 28 m/s |  |
| `ds_roll` | 0.77 |  |  |  |  |  | +4.27 ahead |  |  |  |
| `ds_backstep` | 0.63 |  |  |  |  |  | -1.90 ahead |  |  |  |
| `ds_jog_left` | 0.70 loop |  |  |  |  |  | +2.38 to his left, 3.40 m/s |  |  |  |
| `ds_jog_right` | 0.70 loop |  |  |  |  |  | -2.38 to his left, 3.40 m/s |  |  |  |
| `ds_jog_back` | 0.67 loop |  |  |  |  |  | -2.27 ahead, 3.40 m/s |  |  |  |
| `ds_stop` | 0.70 |  |  |  |  |  | +0.59 ahead |  |  |  |
<!-- /ds_ -->

- **Chain**: `ds_cut_2` begins in the pose `ds_cut_1` holds, `ds_cut_3` in the one `ds_cut_2` holds. Leave the first between
  0.43 and 0.60 and start the next at 0.0 with a short join (0.06 to 0.08). Left alone, each walks back to `ds_idle` by itself.
- `ds_heavy`: stop the clip at 0.40 to charge. That pose is still, so nothing jumps when it goes on.
- `ds_run_cut` begins in the middle of a sprint, `ds_roll_cut` crouched as after a roll, `ds_counter` behind a raised shield.
- `ds_roll`: he is off his feet from about 0.10 and stands on one again from 0.45; from 0.60 a run may follow.
- `ds_backstep`: the way is done at 0.43; from 0.40 anything may follow.
- `ds_stop`: made for a run of about 4 m/s; it brakes by itself in 0.20 and settles until 0.45.
- `ds_jog_*`: 3.4 m/s, chest and shield stay on the foe while hips and legs go sideways. `roam` may stretch them as usual.

## Bellward
<!-- bw_ -->
| clip | length | wind-up ready | cut from-to | straight ahead at | end pose reached | way back starts | travel | travel at the end of the cut | point at most | other marks |
|---|---|---|---|---|---|---|---|---|---|---|
| `bw_idle` | 4.00 loop |  |  |  |  |  | 0 |  |  |  |
| `bw_walk` | 1.20 loop |  |  |  |  |  | +2.51 ahead, 2.09 m/s |  |  |  |
| `bw_side` | 2.70 | 0.57 | 0.93-1.20 | 1.07 | 1.37 | 1.53 | +1.60 ahead | 1.30 | 35 m/s |  |
| `bw_two` | 3.60 | 0.53 | 0.87-1.10, 1.73-2.00 | 0.97, 1.87 | 2.13 | 2.27 | +2.79 ahead | 1.33, 2.63 | 34 m/s, 37 m/s |  |
| `bw_slam` | 3.57 | 0.7 | 1.20-1.37 | 1.33 | 1.43 | 2.27 | +1.50 ahead | 1.18 | 37 m/s |  |
| `bw_leap` | 3.87 | 1.03 | 1.47-1.67 | 1.60 | 1.73 | 2.6 | 0 | 0.11 | 40 m/s | off 0.80, down 1.60 |
| `bw_rush` | 3.87 | 0.43 | 1.63-1.87 | 1.77 | 2.0 | 2.13 | +8.00 ahead | 7.42 | 41 m/s | off 0.85 |
| `bw_toll` | 4.10 | 0.57 | 1.23-1.37, 2.03-2.17 | 1.37, 2.17 | 2.3 | 2.5 | 0 | 0.03, 0.03 | 19 m/s, 19 m/s |  |
| `bw_three` | 5.17 | 0.5 | 0.87-1.10, 1.73-1.97, 2.97-3.17 | 0.97, 1.83, 3.10 | 3.23 | 3.8 | +3.78 ahead | 1.30, 2.46, 3.60 | 34 m/s, 35 m/s, 34 m/s | glint 2.57 |
| `bw_drag` | 2.93 | 0.47 | 0.93-1.23 | 1.13 | 1.37 | 1.73 | +2.20 ahead | 1.80 | 35 m/s |  |
| `bw_rouse` | 2.60 |  |  |  |  |  | 0 |  |  | ring 1.05 |
| `bw_stagger` | 3.60 |  |  |  |  |  | -0.45 ahead |  |  | down 0.50 |
<!-- /bw_ -->

- Both hands are on the pole in all of them except `bw_toll`: there set `both_goal = 0` from 0.35 to 2.60, or the left hand
  is pulled off its place.
- `bw_leap`: the crouch is reached at 0.48 (the 1.03 in the table is the bell over his head, in the air). It has NO way and NO height in it: the feet leave the ground at 0.80 and are down at 1.60. The game carries him in between.
- `bw_rush`: he scrapes the ground with his foot at 0.39-0.51 and 0.64-0.77 (sound, dust), runs from 0.85.
- `bw_slam`, `bw_leap`, third of `bw_three`: the bell is on the ground at the end of the cut and stays there; he pulls at it and it
  comes free at about 2.4, 2.8 and 3.9.
- `bw_three`: the third is held over his head from 2.46 to 2.90, the glint belongs at 2.57.
- `bw_toll`: the bell drops and springs back, lowest at 1.30 and 2.10. Those are not cuts, only the moments it rings.
- `bw_rouse`: on one knee from 0.45, the bell strikes the stones at 1.05, over his head at 2.04.
- `bw_stagger`: on both knees 0.50 to 3.0, on his feet again at 3.4.
- `bw_idle` and `bw_walk` go together with `roam`; `bw_walk` was made for 2.1 m/s.
