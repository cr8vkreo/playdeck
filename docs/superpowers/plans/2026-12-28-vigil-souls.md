# Vigil: a real souls-like fight (part one: you, the sword, Bellward)

Approved by the owner on 2026-12-28. Folder `C:\Dev\playdeck-vigil`, branch `claude/vigil-souls`, from `beta/next`.
Nothing goes to `beta/next` or `main`. Only the lead commits and pushes.

## Why
The owner: mechanics, movement and animations are "trash", bosses "way too hard"; the goal is Dark Souls / Elden Ring.

- Boss blows take 44 to 50 of 100 health, rests are 0.5 to 1.6 s, and phase two only makes them faster.
- The practice bot wins 29 of 30 because it reads the blow's exact time from inside the game. People cannot.
- Wind-ups are slow motion: a clip's first 0.4 s stretched over 1 s, then the cut at another speed.
- You reach full speed in about 0.14 s, and no strafe, start or stop movement is used.

## Approaches weighed
1. Rebuild fighting, movement and animation inside this game. **Chosen**: keeps town, story, people, weapons, saves.
2. Only change numbers: quick, but the animations and movement stay bad.
3. Start over on a souls-like template: throws away a good town and our own movement library.

## Not in this part
Maren, Osric, the greatsword and spear, husks, soldiers and knights must keep working as they are; they come next.
No new levels, no jumping, no change to the save format or the controls players already know.

## Rules for the feel (seconds)
- A press shows within 2 frames. One press is remembered for up to 0.35, the newest wins.
- Blows commit: no cancelling before the cut is over. Roll out of the recovery first, then the next blow, then walking.
- Roll: 0.70 to 0.80 long, cannot be hit from 0.00 to 0.45, about 4.3 m, eight ways when locked on. Backstep: safe to 0.25.
- Walk 1.9, run 4.2, sprint 6.2 m/s. Full run takes about 0.25 to reach, stopping about 0.20 with a visible settle.
  Turning is quick but not instant. A roll or guard still answers at once.
- Locked on you face the foe and use real strafe and backward steps. Sprinting turns you the way you go.
- Stamina 100: light 14, heavy 25, roll 16, backstep 9. It returns after 0.45 at about 45 a second, slower with the guard up.
- Guard counter: heavy within 0.6 of a blocked blow gives a fast strong strike that shakes the foe's stance a lot.
- A hit stops both for 3 to 7 frames, moves the struck part, and has sound and a spark at the place.

## Rules for Bellward on STEADY
- With starting health (100) you survive four ordinary blows, and the heaviest single blow takes at most 34.
  A blow and its own shock wave never both hurt you.
- Every wind-up has its own silhouette and lasts 0.7 to 1.3; no blow after a combo's first comes sooner than 0.55 after the last.
- He turns with you in the wind-up and stops turning at least 0.20 before the cut.
- After every combo there is an opening of at least 1.5 (room for a full three-cut chain), 2.0 or more after his heaviest.
- Between attacks he walks and measures you, 1.0 to 2.2.
- Phase two at half health is shown by a clear moment and adds moves. It does not make the old ones faster.
- GENTLE stays gentler, CRUEL may be hard.
- Goal: someone who reacts in 0.30 +- 0.06, misjudges one blow in five and sometimes gets greedy wins about half
  of the tries at starting strength, in 60 to 150 s.

## Animation contract
Written at natural speed, so the game plays them at rate 1.0. New names; no old clip is changed, other foes use them.

| You | |
|---|---|
| `ds_cut_1`, `ds_cut_2`, `ds_cut_3` | light chain: each flows from where the last one ends; cut at about 0.28, 0.28, 0.40 |
| `ds_heavy` | raised, a pose that can be held for charging, then down |
| `ds_run_cut`, `ds_roll_cut`, `ds_counter` | out of a sprint, out of a roll, after a block |
| `ds_roll`, `ds_backstep` | on the shoulder, low, ends on the feet ready to run |
| `ds_idle` | relaxed fighting stance that breathes |
| `ds_jog_left`, `ds_jog_right`, `ds_jog_back` | loops at about 3.4 m/s, sword and shield ready |
| `ds_stop` | short settle out of a run |

| Bellward | |
|---|---|
| `bw_idle`, `bw_walk` | the weight of the bell shows in every step |
| `bw_side`, `bw_two`, `bw_slam`, `bw_leap`, `bw_rush`, `bw_toll` | his present attacks, each his own |
| `bw_three`, `bw_drag` | new in phase two: a delayed third blow; a low dragging sweep |
| `bw_rouse`, `bw_stagger` | the change to phase two; his stance broken |

The artist writes `games/vigil/motion/MOVES.md`: for every clip its length, when the wind-up is ready, when the blade cuts
(from, to), when the recovery starts and how far the body travels. Its numbers win over the ones above.

## Who owns which files (nobody touches another's)
- Designer: `docs/superpowers/specs/2026-12-28-vigil-souls-design.md`
- Artist: `tools/library/*`, `library/moves/*`, `library/CATALOGUE.md`, `games/vigil/motion/moves.txt`, `games/vigil/motion/MOVES.md`
- Programmer: `games/vigil/{moves,knight,fighter,foe,cam,pads,play,figure,fx,tread,menu,ring}.gd`, `games/vigil/motion/{actor,body}.gd`
- Interface: `games/vigil/hud.gd`, `games/vigil/sounds.gd`, `games/vigil/sfx/*`, `tools/vigil/sounds.py`
- Tester: `games/vigil/check_*.gd`, `tests/vigil.sh`
- Lead: this plan, `games/vigil/game.json`, Git

## Order
1. At once: designer (design), artist (your movements, then Bellward's), programmer (movement, roll, stamina, camera, input),
   interface (bars and cues), tester (a bot with human reactions, built against the last commit).
2. Programmer puts in the new clips and Bellward from the design and MOVES.md.
3. Tester measures and films everything; faults go back to the owner of the file.
4. Lead checks the pictures and results, commits, pushes the work branch. The owner plays it.
