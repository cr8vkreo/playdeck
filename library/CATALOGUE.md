# Every movement

415 movements.

Written by `tools/library/catalogue.py`; do not edit by hand. Seconds; `go` is metres forward for one run of it on a body of 1.80 m; for a blow: the frame it lands (30 a second), how far it reaches and at what height.

## Getting about  (`move`, 31)

| name | what | s | go | starts, ends | blow |
|---|---|---|---|---|---|
| `idle` | idle stand calm | 2.5 loop | -0.0 | stand, stand |  |
| `walk` | walk calm | 1.1 loop | 1.7 | stand, stand |  |
| `walk_slow` | walk slow | 1.3 loop | 1.5 | stand, stand |  |
| `walk_brisk` | walk fast | 0.9 loop | 1.9 | stand, stand |  |
| `walk_long` | walk long stride proud | 1.3 loop | 2.6 | stand, stand |  |
| `walk_back` | walk back retreat | 1.4 loop | -0.9 | stand, stand |  |
| `walk_left` | walk side strafe left | 1.5 loop | 0.0 | stand, stand |  |
| `walk_right` | walk side strafe right | 1.5 loop | 0.0 | stand, stand |  |
| `jog` | jog run easy | 0.8 loop | 2.4 | stand, stand |  |
| `jog_soft` | jog run easy | 0.9 loop | 3.9 | stand, stand |  |
| `run` | run | 0.7 loop | 2.8 | stand, stand |  |
| `run_hard` | run fast | 0.7 loop | 2.7 | stand, stand |  |
| `sprint` | sprint fastest run | 0.6 loop | 4.2 | stand, stand |  |
| `run_left` | run lean curve left | 0.8 loop | 1.9 | stand, stand |  |
| `run_right` | run lean curve right | 0.7 loop | 1.7 | stand, stand |  |
| `run_start` | run start stand | 1.6 | 4.8 | stand, stand |  |
| `jog_start` | jog start stand | 2.6 | 4.5 | stand, stand |  |
| `run_stop` | run stop brake | 1.8 | 4.6 | stand, stand |  |
| `run_stop_hard` | run stop brake sudden | 2.0 | 5.1 | stand, stand |  |
| `run_stop_run` | run stop start again | 3.2 | 4.7 | stand, stand |  |
| `run_dodge_left` | run sidestep dodge juke | 1.5 | 5.4 | stand, stand |  |
| `run_dodge_right` | run sidestep dodge juke | 1.2 | 4.7 | stand, stand |  |
| `run_corner_left` | run turn corner left | 1.3 | 2.2 | stand, stand |  |
| `run_corner_right` | run turn corner right | 1.7 | 2.7 | stand, stand |  |
| `walk_corner_left` | walk turn corner left | 4.3 | 2.5 | stand, stand |  |
| `walk_corner_right` | walk turn corner right | 3.4 | 2.0 | stand, stand |  |
| `carry_walk` | walk carry box both hands | 2.0 loop | 1.3 | stand, stand |  |
| `stairs_up` | stairs up climb steps walk | 8.2 | 3.1 | stand, stand |  |
| `push_walk` | push heavy box shove walk | 3.0 loop | 1.6 | stand, stand |  |
| `push_soft` | push box shove walk | 2.6 loop | 0.9 | stand, stand |  |
| `pull_walk` | pull heavy drag walk back | 2.7 loop | -1.1 | stand, stand |  |

## Ways to walk  (`style`, 27)

| name | what | s | go | starts, ends | blow |
|---|---|---|---|---|---|
| `walk_drunk` | walk drunk stagger | 2.6 loop | 1.4 | stand, stand |  |
| `walk_sad` | walk sad slow | 1.9 loop | 1.3 | stand, stand |  |
| `walk_low_spirits` | walk depressed slump | 1.5 loop | 1.3 | stand, stand |  |
| `walk_limp` | walk limp hurt leg | 1.0 loop | 1.5 | stand, stand |  |
| `walk_hurt_leg` | walk limp hurt leg heavy | 1.8 loop | 0.8 | stand, stand |  |
| `walk_drag_leg` | walk drag leg hurt | 1.4 loop | 0.7 | stand, stand |  |
| `walk_hurt_side` | walk hurt stomach wounded hold | 1.4 loop | 1.3 | stand, stand |  |
| `walk_tough` | walk macho tough swagger | 1.7 loop | 1.2 | stand, stand |  |
| `walk_cool` | walk cool swagger | 1.1 loop | 1.6 | stand, stand |  |
| `walk_cooler` | walk cool strut | 1.4 loop | 1.3 | stand, stand |  |
| `walk_scared` | walk scared careful | 2.3 loop | 1.1 | stand, stand |  |
| `walk_careful` | walk careful look around | 2.3 loop | 1.3 | stand, stand |  |
| `walk_shy` | walk shy small | 1.4 loop | 1.4 | stand, stand |  |
| `walk_lavish` | walk lavish grand | 1.5 loop | 1.4 | stand, stand |  |
| `walk_clumsy` | walk clumsy | 2.2 loop | 1.6 | stand, stand |  |
| `walk_aching` | walk old ache | 1.8 loop | 1.0 | stand, stand |  |
| `walk_happy` | walk happy skip bounce | 4.5 | 6.1 | stand, stand |  |
| `walk_angry` | walk angry stomp | 1.4 loop | 1.1 | stand, stand |  |
| `walk_heavy` | walk heavy big strong | 1.5 loop | 1.1 | stand, stand |  |
| `walk_hobble` | walk hobble old | 1.4 loop | 1.0 | stand, stand |  |
| `walk_jaunty` | walk jaunty happy whistle | 1.5 loop | 1.2 | stand, stand |  |
| `walk_stern` | walk stern soldier | 0.9 loop | 2.0 | stand, stand |  |
| `walk_attitude` | walk attitude strut | 1.3 loop | 1.4 | stand, stand |  |
| `march` | march soldier walk | 1.2 loop | 1.4 | stand, stand |  |
| `walk_undead` | walk undead shamble creature | 1.3 loop | 1.3 | stand, stand |  |
| `walk_undead_stiff` | walk undead shamble creature stiff arms | 1.9 loop | 1.0 | stand, stand |  |
| `idle_undead` | idle undead creature | 1.3 loop | 0.0 | stand, stand |  |

## Jumps and drops  (`jump`, 22)

| name | what | s | go | starts, ends | blow |
|---|---|---|---|---|---|
| `jump_up` | jump up high both feet | 1.7 | -0.1 | stand, stand |  |
| `jump_up_big` | jump up crouch big both feet | 2.6 | 0.5 | stand, stand |  |
| `jump_forward` | jump forward both feet | 1.9 | 1.4 | stand, stand |  |
| `jump_far` | jump forward long both feet | 2.0 | 0.7 | stand, stand |  |
| `jump_run` | jump run forward one foot | 2.7 | 3.4 | stand, stand |  |
| `jump_run_over` | jump run over obstacle hurdle | 1.0 | 2.8 | stand, stand |  |
| `jump_run_over_far` | jump run over obstacle far | 1.0 | 2.4 | stand, stand |  |
| `leap` | leap run long split graceful | 1.1 | 3.3 | stand, stand |  |
| `jump_turn_half` | jump turn half | 2.5 | 0.2 | stand, stand |  |
| `jump_turn_full` | jump turn full spin | 2.9 | 0.3 | stand, stand |  |
| `hop_one_foot` | hop one foot | 0.5 loop | 0.0 | stand, stand |  |
| `hopscotch` | hop playful game | 6.2 | 2.4 | stand, stand |  |
| `jump_start` | jump start takeoff | 1.3 | 0.1 | stand, air |  |
| `jump_air` | jump air fall loop | 2.5 loop | 0.0 | stand, stand |  |
| `jump_land` | jump land | 1.3 | -0.0 | stand, stand |  |
| `jump_ninja_start` | jump start flip agile | 1.0 | 0.1 | stand, air |  |
| `jump_ninja_air` | jump air agile | 2.0 loop | -0.0 | air, air |  |
| `jump_ninja_land` | jump land agile | 1.3 | -0.0 | air, stand |  |
| `drop_ledge` | drop ledge down land | 1.8 | -1.2 | ledge, stand |  |
| `drop_ledge_hands` | drop ledge down land forward | 3.4 | 1.2 | stand, stand |  |
| `jump_reach` | reach up tiptoe grab high shelf | 2.3 | 0.3 | stand, stand |  |
| `reach_high` | reach up tiptoe idle high | 1.0 loop | 0.1 | stand, stand |  |

## Climbing, vaults, ledges, ladders  (`climb`, 20)

| name | what | s | go | starts, ends | blow |
|---|---|---|---|---|---|
| `climb_up_1m` | climb up ledge vault mantle one meter | 0.7 | 0.0 | stand, stand |  |
| `climb_down_ledge` | climb down ledge backwards careful | 6.0 | 1.2 | stand, stand |  |
| `ladder_up` | climb ladder up rung | 1.0 loop | 0.1 | ladder, ladder |  |
| `ladder_on` | climb ladder mount get on | 2.0 | 0.4 | stand, ladder |  |
| `ladder_down` | climb ladder down get off | 4.1 | -0.5 | ladder, stand |  |
| `ladder_whole` | climb ladder up down whole | 9.1 | -0.1 | stand, stand |  |
| `step_over` | climb step over obstacle on top | 3.3 | 0.7 | stand, stand |  |
| `step_up` | climb step up onto box | 2.1 | 0.7 | stand, stand |  |
| `step_down` | climb step down from box | 1.9 | 0.6 | stand, stand |  |
| `bar_swing` | swing hang bar | 7.5 | -1.0 | stand, stand |  |
| `climb_bars_up` | climb up bars frame | 2.8 | 0.4 | stand, bar |  |
| `hang_lean` | hang lean swing out bars | 1.7 | -0.4 | bar, bar |  |
| `hang_pull_up` | climb pull up onto bar | 3.5 | 0.6 | bar, bar |  |
| `hang_swing_drop` | hang swing drop land bar | 4.1 | 0.6 | bar, stand |  |
| `vault_hand` | vault wall over one hand run waist high | 1.1 | 3.4 | stand, stand |  |
| `vault_dive` | vault wall over two hands dive run waist high | 1.1 | 3.5 | stand, stand |  |
| `ledge_hang` | hang ledge idle | 2.4 loop | -0.0 | ledge, ledge |  |
| `ledge_left` | hang ledge move sideways left shimmy | 1.0 loop | -0.0 | ledge, ledge |  |
| `ledge_right` | hang ledge move sideways right shimmy | 1.0 loop | -0.0 | ledge, ledge |  |
| `ledge_up` | hang ledge climb up pull up | 2.0 | 0.7 | ledge, stand |  |

## Low and quiet  (`sneak`, 9)

| name | what | s | go | starts, ends | blow |
|---|---|---|---|---|---|
| `crouch_idle` | crouch idle low hide | 2.9 loop | 0.0 | low, low |  |
| `crouch_walk` | crouch walk low sneak | 2.0 loop | 1.5 | low, low |  |
| `sneak` | sneak stealth low walk creep | 1.5 loop | 1.8 | stand, stand |  |
| `sneak_tall` | sneak stealth tiptoe walk | 2.8 loop | 1.4 | stand, stand |  |
| `duck_under` | duck under run low | 1.0 | 3.1 | stand, stand |  |
| `duck_under_walk` | duck under low | 1.1 | 4.3 | stand, stand |  |
| `crawl_under` | crawl under roll low | 1.4 | 4.4 | stand, stand |  |
| `crawl` | crawl hands knees low | 0.8 loop | 0.2 | knees, knees |  |
| `look_round_corner` | peep look corner lean | 2.8 | 0.1 | stand, stand |  |

## Rolls, flips, slides  (`acro`, 21)

| name | what | s | go | starts, ends | blow |
|---|---|---|---|---|---|
| `roll_forward` | roll forward dodge | 1.5 | 0.1 | low, stand |  |
| `dive_roll` | roll dive run forward dodge | 1.7 | 3.9 | stand, stand |  |
| `dive_roll_far` | roll dive run forward | 2.4 | 4.0 | stand, stand |  |
| `roll_back` | roll back backward | 2.8 | -2.3 | stand, stand |  |
| `backflip` | flip back backflip | 2.5 | -2.2 | stand, stand |  |
| `backflip_hands` | flip back backflip | 2.4 | -0.8 | stand, stand |  |
| `sideflip` | flip side aerial | 2.6 | 1.0 | stand, stand |  |
| `frontflip_hands` | flip front handspring | 2.6 | 2.4 | stand, stand |  |
| `handspring` | flip front handspring fast | 1.3 | 3.8 | stand, stand |  |
| `handspring_back` | flip back handspring | 1.1 | 0.3 | stand, stand |  |
| `cartwheel` | cartwheel side hands | 2.2 | 1.6 | stand, stand |  |
| `cartwheel_long` | cartwheel side hands | 2.7 | 3.0 | stand, stand |  |
| `cartwheel_flip` | cartwheel backflip combo | 2.5 | 5.5 | stand, stand |  |
| `handstand_kicks` | handstand kicks breakdance | 6.7 | 0.9 | stand, stand |  |
| `kick_flip` | flip kick | 1.7 | 0.9 | stand, low |  |
| `helicopter` | breakdance helicopter spin floor | 3.1 | -0.2 | stand, low |  |
| `spin_kick_air` | kick jump spin aerial | 10.2 | 0.7 | stand, stand |  |
| `spin_kick_air_2` | kick jump spin aerial | 2.7 | -1.6 | stand, stand |  |
| `slide_start` | slide start run low | 0.8 | 0.0 | stand, slide |  |
| `slide` | slide low loop | 2.0 loop | 0.0 | slide, slide |  |
| `slide_exit` | slide exit stand up | 0.5 | -0.0 | slide, stand |  |

## Fists  (`box`, 28)

| name | what | s | go | starts, ends | blow |
|---|---|---|---|---|---|
| `box_idle` | box guard idle stance orthodox | 0.7 loop | 0.0 | stand, stand |  |
| `box_bounce` | box guard bounce stance orthodox | 0.5 loop | -0.1 | stand, stand |  |
| `box_jab` | punch jab lead left straight | 0.8 | 0.2 | stand, stand | hand_l at 12, 1.01 m, 1.34 m high |
| `box_jab_long` | punch jab lead left straight long | 0.7 | 0.2 | stand, stand | hand_l at 12, 0.96 m, 1.30 m high |
| `box_jab_quick` | punch jab lead left quick | 0.3 | -0.0 | stand, stand | hand_l at 3, 0.70 m, 1.36 m high |
| `box_cross` | punch cross rear right straight | 0.8 | 0.0 | stand, stand | hand_r at 11, 0.97 m, 1.15 m high |
| `box_cross_long` | punch cross rear right straight long | 0.7 | -0.1 | stand, stand | hand_r at 9, 0.76 m, 1.40 m high |
| `box_one_two` | punch combo jab cross | 1.1 | 0.2 | stand, stand | hand_r at 18, 1.14 m, 1.15 m high |
| `box_upper_lead` | punch uppercut lead left | 0.7 | 0.0 | stand, stand | hand_l at 9, 0.66 m, 1.49 m high |
| `box_upper_rear` | punch uppercut rear right | 0.8 | -0.1 | stand, stand | hand_r at 10, 0.65 m, 1.49 m high |
| `box_upper_rear_2` | punch uppercut rear right | 0.7 | -0.2 | stand, stand | hand_r at 7, 0.64 m, 1.58 m high |
| `box_upper_rear_3` | punch uppercut rear right | 0.8 | 0.1 | stand, stand | hand_r at 7, 0.80 m, 1.35 m high |
| `box_upper_rear_4` | punch uppercut rear right | 0.8 | 0.6 | stand, stand | hand_r at 7, 0.76 m, 1.64 m high |
| `box_hook_rear` | punch hook rear right | 0.9 | -0.1 | stand, stand | hand_r at 8, 0.70 m, 1.36 m high |
| `box_hook_lead` | punch hook lead left | 0.7 | 0.2 | stand, stand | hand_l at 9, 0.65 m, 1.20 m high |
| `box_body` | punch body rear right low | 0.8 | -0.0 | stand, stand | hand_r at 12, 0.73 m, 1.15 m high |
| `brawl_jab` | punch jab brawl street | 0.9 | 0.0 | stand, stand | hand_l at 9, 0.72 m, 1.34 m high |
| `brawl_cross` | punch cross brawl street | 1.0 | 0.0 | stand, stand | hand_r at 10, 0.69 m, 1.32 m high |
| `brawl_hook` | punch hook brawl street | 0.5 | 0.3 | stand, low | hand_r at 9, 1.31 m, 0.62 m high |
| `brawl_hook_back` | punch hook recover | 0.6 | -0.4 | low, stand |  |
| `brawl_idle` | fight guard stance idle fists street brawl | 1.6 loop | -0.0 | stand, stand |  |
| `brawl_hook_whole` | punch hook right brawl street big step whole | 1.1 | -0.1 | stand, stand | hand_r at 9, 1.30 m, 0.63 m high |
| `brawl_hook_left` | punch hook left brawl street big | 0.9 | 0.0 | stand, stand | hand_l at 7, 0.61 m, 1.20 m high |
| `brawl_body` | punch body cross ribs brawl street | 0.9 | 0.0 | stand, stand | hand_r at 8, 0.85 m, 0.94 m high |
| `brawl_body_left` | punch body hook left liver brawl street | 0.9 | 0.0 | stand, stand | hand_l at 8, 0.50 m, 0.74 m high |
| `brawl_upper` | punch uppercut right brawl street | 1.0 | 0.0 | stand, stand | hand_r at 9, 0.39 m, 1.18 m high |
| `brawl_upper_left` | punch uppercut left brawl street | 1.0 | 0.0 | stand, stand | hand_l at 9, 0.39 m, 1.16 m high |
| `brawl_elbow` | elbow strike right brawl street close | 0.9 | -0.0 | stand, stand | lowerarm_r at 8, 0.82 m, 1.00 m high |

## Kicks, martial arts, blocks  (`kick`, 29)

| name | what | s | go | starts, ends | blow |
|---|---|---|---|---|---|
| `karate_front` | kick front karate right | 1.1 | 1.1 | stand, stand | foot_r at 15, 1.33 m, 1.17 m high |
| `karate_round` | kick round karate right | 1.1 | 0.8 | stand, stand | foot_r at 15, 1.36 m, 1.33 m high |
| `karate_lunge` | punch lunge step karate | 1.3 | 0.9 | stand, stand | hand_r at 14, 1.28 m, 1.19 m high |
| `karate_side` | kick side karate right | 1.0 | 0.7 | stand, stand | foot_r at 11, 1.34 m, 1.31 m high |
| `karate_knife_idle` | guard idle stance knife hand karate | 0.7 loop | -0.0 | stand, stand |  |
| `karate_knife_step` | block knife hand step forward karate | 1.5 | 0.8 | stand, stand |  |
| `karate_knife_step_2` | block knife hand step forward karate | 1.4 | 0.8 | stand, stand |  |
| `kick_high` | kick front high right | 1.1 | 0.1 | stand, stand | foot_r at 17, 1.03 m, 1.62 m high |
| `kick_front_left` | kick front high left | 1.1 | 0.4 | stand, stand | foot_l at 16, 1.08 m, 1.25 m high |
| `kick_mid_left` | kick front middle left | 1.0 | 0.4 | stand, stand | foot_l at 18, 1.16 m, 1.35 m high |
| `kick_low_left` | kick low left shin | 0.8 | 0.2 | stand, stand | foot_l at 11, 0.92 m, 0.64 m high |
| `kick_low_right` | kick low right shin | 0.9 | 0.3 | stand, stand | foot_r at 15, 1.02 m, 0.52 m high |
| `brawl_knee` | knee strike right close brawl street | 1.0 | -0.0 | stand, stand | calf_r at 9, 0.77 m, 0.99 m high |
| `brawl_front` | kick front push heel brawl street | 1.1 | -0.0 | stand, stand | foot_r at 10, 0.93 m, 0.99 m high |
| `brawl_low` | kick low leg shin round brawl street | 1.2 | -0.0 | stand, stand | foot_r at 11, 0.87 m, 0.41 m high |
| `brawl_mid` | kick round middle ribs shin brawl street | 1.2 | -0.0 | stand, stand | foot_r at 11, 0.93 m, 1.09 m high |
| `brawl_high` | kick round high head brawl street | 1.2 | -0.0 | stand, stand | foot_r at 11, 0.79 m, 1.61 m high |
| `brawl_side` | kick side turn heel brawl street | 1.3 | -0.0 | stand, stand | foot_r at 12, 1.06 m, 1.09 m high |
| `kick_combo` | punch kick combo low side | 2.2 | 0.3 | stand, stand | foot_r at 14, 0.54 m, 0.48 m high |
| `kick_jump` | kick jump flying | 2.0 | 2.4 | stand, stand | foot_r at 30, 2.03 m, 0.79 m high |
| `kick_jump_2` | kick jump flying | 1.6 | 2.2 | stand, stand | foot_r at 23, 1.32 m, 1.18 m high |
| `kick_jump_3` | kick jump flying | 2.0 | 1.9 | stand, stand | foot_r at 28, 1.12 m, 0.97 m high |
| `kick_jump_run` | kick jump run flying | 2.1 | 2.2 | stand, stand | foot_r at 32, 2.38 m, 1.42 m high |
| `block_left` | block left arm parry high | 1.4 | 0.0 | stand, stand |  |
| `block_left_mid` | block left arm parry middle | 1.5 | 0.0 | stand, stand |  |
| `block_right` | block right arm parry step in | 1.5 | 0.0 | stand, stand |  |
| `block_right_up` | block right arm parry high step in | 1.6 | 0.0 | stand, stand |  |
| `block_right_low` | block right arm parry low step in | 1.7 | 0.0 | stand, stand |  |
| `tai_chi` | tai chi form slow calm | 10.3 | 0.1 | stand, stand |  |

## Two people (grabs, throws, greetings)  (`pair`, 22)

| name | what | s | go | starts, ends | blow |
|---|---|---|---|---|---|
| `grab_pull_a` | grab pull arm drag pair attacker with `grab_pull_b` | 3.6 | -1.2 | stand, stand |  |
| `grab_pull_b` | grab pull arm drag pair victim with `grab_pull_a` | 3.6 | 1.6 | stand, stand |  |
| `pull_a` | pull both hands pair with `pull_b` | 4.9 | -0.5 | stand, stand |  |
| `pull_b` | pull both hands pair resist with `pull_a` | 4.9 | 1.0 | stand, stand |  |
| `whip_a` | whip swing around pair throw with `whip_b` | 4.1 | 2.0 | stand, stand |  |
| `whip_b` | whip swing around pair throw with `whip_a` | 4.1 | 1.2 | stand, stand |  |
| `high_five_a` | high five pair with `high_five_b` | 1.9 | 1.9 | stand, stand |  |
| `high_five_b` | high five pair with `high_five_a` | 1.9 | 1.9 | stand, stand |  |
| `shake_a` | shake hands pair hello with `shake_b` | 2.5 | 0.0 | stand, stand |  |
| `shake_b` | shake hands pair hello with `shake_a` | 2.5 | 0.1 | stand, stand |  |
| `help_up_a` | help up pull up seat pair with `help_up_b` | 6.5 | 3.2 | stand, stand |  |
| `help_up_b` | help up pull up seat pair with `help_up_a` | 6.5 | 1.2 | stand, stand |  |
| `bump_a` | stumble bump pair with `bump_b` | 2.5 | 2.0 | low, stand |  |
| `bump_b` | stumble bump pair with `bump_a` | 2.5 | 2.4 | stand, stand |  |
| `threaten_a` | strike stool threaten pair with `threaten_b` | 3.1 | 0.6 | low, stand |  |
| `threaten_b` | strike stool threaten pair with `threaten_a` | 3.1 | 0.0 | low, low |  |
| `hip_throw_a` | throw hip judo grab with `hip_throw_b` | 2.0 | 0.1 | stand, stand |  |
| `hip_throw_b` | throw hip judo thrown with `hip_throw_a` | 2.0 | -1.7 | stand, back |  |
| `clinch_knee_a` | clinch knee neck grab attack with `clinch_knee_b` | 1.5 | -0.0 | stand, stand | calf_r at 16, 0.58 m, 0.70 m high |
| `clinch_knee_b` | clinch knee neck grabbed hurt body with `clinch_knee_a` | 1.5 | 0.2 | stand, stand |  |
| `stab_back_a` | backstab stab behind sword grab execute with `stab_back_b` | 2.0 | 0.1 | stand, stand | hand_r at 13, 0.00 m, 0.00 m high |
| `stab_back_b` | backstab stab behind stabbed die with `stab_back_a` | 2.0 | 0.8 | stand, face |  |

## Swords, spears, axes, shields, bows  (`blade`, 46)

| name | what | s | go | starts, ends | blow |
|---|---|---|---|---|---|
| `sword_idle` | sword idle guard stance one hand | 1.6 loop | 0.0 | stand, stand |  |
| `sword_a` | sword slash combo first one hand | 0.4 | -0.1 | stand, low | hand_r at 6, 0.51 m, 0.41 m high |
| `sword_a_back` | sword slash recover | 1.0 | -0.1 | low, stand |  |
| `sword_b` | sword slash combo second one hand | 0.5 | 0.1 | low, low | hand_r at 7, 0.84 m, 0.67 m high |
| `sword_b_back` | sword slash recover | 1.0 | -0.0 | low, stand |  |
| `sword_c` | sword slash combo third heavy one hand | 2.0 | -0.0 | low, stand | hand_r at 19, 0.87 m, 1.31 m high |
| `sword_a_whole` | sword slash first with its way back one hand | 1.4 | -0.0 | stand, stand | hand_r at 6, 0.54 m, 0.44 m high |
| `sword_b_whole` | sword slash second with its way back one hand | 1.6 | 0.1 | low, stand | hand_r at 8, 0.95 m, 0.90 m high |
| `sword_combo` | sword slash combo whole one hand | 3.0 | 0.0 | stand, stand |  |
| `sword_heavy_combo` | sword slash combo heavy whole | 4.3 | 0.0 | stand, stand |  |
| `sword_attack` | sword slash overhead one hand | 1.5 | 0.0 | stand, stand | hand_r at 18, 0.63 m, 0.50 m high |
| `sword_dash` | sword dash thrust charge | 1.6 | 0.0 | stand, stand |  |
| `sword_block` | sword block parry guard | 1.2 | 0.0 | stand, stand |  |
| `cut_idle` | sword guard stance idle one hand | 2.4 loop | -0.0 | stand, stand |  |
| `cut_right` | sword slash cut from the right side one hand | 1.1 | 0.3 | stand, stand | hand_r at 13, 0.76 m, 1.18 m high |
| `cut_left` | sword slash cut backhand from the left side one hand | 1.1 | 0.2 | stand, stand | hand_r at 12, 0.75 m, 1.33 m high |
| `cut_down` | sword slash cut overhead down one hand | 1.2 | 0.3 | stand, stand | hand_r at 14, 0.82 m, 1.39 m high |
| `cut_up` | sword slash cut rising up from below one hand | 1.1 | 0.2 | stand, stand | hand_r at 13, 0.74 m, 1.21 m high |
| `cut_low` | sword slash cut low legs sweep one hand | 1.2 | 0.2 | stand, stand | hand_r at 14, 0.77 m, 0.57 m high |
| `cut_thrust` | sword thrust stab lunge one hand | 1.1 | 0.1 | stand, stand | hand_r at 14, 0.86 m, 1.28 m high |
| `cut_poke` | sword thrust stab quick poke one hand | 0.8 | 0.0 | stand, stand | hand_r at 9, 0.75 m, 1.35 m high |
| `cut_parry` | sword parry deflect block one hand | 0.7 | -0.0 | stand, stand | hand_r at 4, 0.47 m, 1.23 m high |
| `great_down` | sword great overhead cut two hands heavy | 2.0 | -0.0 | stand, stand | hand_r at 38, 0.59 m, 0.82 m high |
| `great_down_2` | sword great overhead cut two hands heavy | 1.9 | 0.0 | stand, stand | hand_r at 28, 0.66 m, 0.91 m high |
| `great_across` | sword great diagonal cut two hands heavy | 2.2 | -0.0 | stand, stand | hand_r at 24, 0.58 m, 1.16 m high |
| `great_low` | sword great low sweep two hands heavy crouch | 3.0 | 0.0 | stand, stand | hand_r at 22, 0.46 m, 0.76 m high |
| `axe_chop` | axe chop down two hands wood | 1.3 | -0.1 | stand, stand | hand_r at 19, 0.46 m, 1.23 m high |
| `axe_chop_big` | axe chop down two hands big overhead | 1.8 | 0.0 | stand, stand | hand_r at 29, 0.51 m, 1.42 m high |
| `axe_loop` | axe chop wood side work | 0.9 loop | 0.0 | stand, stand |  |
| `hammer_down` | hammer smash down two hands overhead | 1.5 | 0.0 | stand, stand | hand_r at 28, 0.62 m, 1.39 m high |
| `shield_idle` | shield idle guard up | 2.5 loop | -0.0 | stand, stand |  |
| `shield_break` | shield broken guard stagger open | 1.1 | 0.0 | stand, stand |  |
| `shield_dash` | shield dash bash charge | 1.1 | 0.0 | low, stand |  |
| `shield_take` | shield block hit taken guard | 0.8 | 0.0 | stand, stand |  |
| `shield_bash` | shield bash push strike | 0.9 | 0.1 | stand, stand | hand_l at 10, 0.65 m, 1.24 m high |
| `bow_shoot` | bow draw aim shoot arrow | 3.9 | 0.0 | stand, stand |  |
| `claw` | claw scratch creature attack | 1.8 | 0.0 | stand, stand | hand_r at 18, 0.81 m, 1.03 m high |
| `great_idle` | guard idle stance greatsword two hands | 2.4 loop | -0.0 | stand, stand |  |
| `great_over` | attack greatsword overhead heavy step two hands | 1.7 | 0.3 | stand, stand | hand_r at 21, 0.00 m, 0.00 m high |
| `great_diag` | attack greatsword diagonal down right to left step two hands | 1.5 | 0.3 | stand, stand | hand_r at 19, 0.00 m, 0.00 m high |
| `great_back` | attack greatsword across left to right backhand two hands combo | 1.4 | 0.1 | stand, stand | hand_r at 14, 0.00 m, 0.00 m high |
| `great_thrust` | attack greatsword thrust stab lunge two hands | 1.3 | 0.1 | stand, stand | hand_r at 16, 0.00 m, 0.00 m high |
| `great_block` | block guard greatsword two hands | 0.9 | 0.0 | stand, stand |  |
| `spear_idle` | guard idle stance spear two hands | 2.4 loop | 0.0 | stand, stand |  |
| `spear_thrust` | attack spear thrust stab lunge two hands | 1.0 | 0.0 | stand, stand | hand_r at 11, 0.00 m, 0.00 m high |
| `spear_sweep` | attack spear sweep across right to left two hands | 1.3 | 0.0 | stand, stand | hand_r at 15, 0.00 m, 0.00 m high |

## Slow, heavy sword fights (Vigil)  (`souls`, 26)

| name | what | s | go | starts, ends | blow |
|---|---|---|---|---|---|
| `ds_idle` | sword shield guard stance idle relaxed breathing | 3.2 loop | -0.0 | stand, stand |  |
| `ds_cut_1` | sword slash cut light first from the right step chain | 1.1 | 0.8 | stand, stand | hand_r at 9, 1.18 m, 1.22 m high |
| `ds_cut_2` | sword slash cut light second backhand from the left step chain | 1.1 | 0.7 | stand, stand | hand_r at 9, 1.15 m, 1.17 m high |
| `ds_cut_3` | sword slash cut light third overhead down step chain | 1.5 | 0.9 | stand, stand | hand_r at 12, 1.35 m, 1.49 m high |
| `ds_heavy` | sword heavy attack overhead charge hold step | 1.5 | 1.1 | stand, stand | hand_r at 18, 1.39 m, 1.38 m high |
| `ds_run_cut` | sword slash running attack out of a sprint | 1.3 | 2.7 | stand, stand | hand_r at 10, 2.70 m, 1.20 m high |
| `ds_roll_cut` | sword slash rising attack out of a roll | 1.1 | 1.0 | stand, stand | hand_r at 7, 1.20 m, 0.90 m high |
| `ds_counter` | sword heavy guard counter after a block | 1.4 | 1.3 | stand, stand | hand_r at 10, 1.58 m, 1.42 m high |
| `ds_roll` | dodge roll forward shoulder low quick | 0.8 | 4.3 | stand, stand |  |
| `ds_backstep` | dodge backstep hop back | 0.6 | -1.9 | stand, stand |  |
| `ds_jog_left` | strafe jog left sword shield guard | 0.7 loop | 0.0 | stand, stand |  |
| `ds_jog_right` | strafe jog right sword shield guard | 0.7 loop | 0.0 | stand, stand |  |
| `ds_jog_back` | jog backwards sword shield guard | 0.7 loop | -2.3 | stand, stand |  |
| `ds_stop` | stop out of a run brake settle | 0.7 | 0.6 | stand, stand |  |
| `bw_idle` | guard idle stance giant heavy bell hammer two hands | 4.0 loop | -0.0 | stand, stand |  |
| `bw_walk` | walk giant heavy bell hammer two hands | 1.2 loop | 1.6 | stand, stand |  |
| `bw_side` | attack giant bell sweep level right to left two hands | 2.7 | 1.0 | stand, stand | hand_r at 32, 1.24 m, 0.93 m high |
| `bw_two` | attack giant bell two blows over the left shoulder and back two hands combo | 3.6 | 1.8 | stand, stand | hand_r at 29, 1.35 m, 1.14 m high |
| `bw_slam` | attack giant bell overhead slam ground stuck two hands | 3.6 | 1.0 | stand, stand | hand_r at 39, 1.49 m, 1.26 m high |
| `bw_leap` | attack giant bell jump leap slam two hands | 3.9 | 0.0 | stand, stand | hand_r at 48, 0.97 m, 0.98 m high |
| `bw_rush` | attack giant bell charge run shoulder sweep two hands | 3.9 | 5.2 | stand, stand | hand_r at 52, 5.01 m, 0.91 m high |
| `bw_toll` | giant bell ring twice held out one arm | 4.1 | 0.0 | stand, stand | hand_r at 39, 0.00 m, 0.00 m high |
| `bw_three` | attack giant bell three blows shoulder delayed overhead two hands combo | 5.2 | 2.4 | stand, stand | hand_r at 29, 1.39 m, 1.07 m high |
| `bw_drag` | attack giant bell low drag sweep ground turned away two hands | 2.9 | 1.4 | stand, stand | hand_r at 33, 1.50 m, 0.69 m high |
| `bw_rouse` | giant bell kneel strike rise roar two hands | 2.6 | 0.0 | stand, stand |  |
| `bw_stagger` | giant bell stance broken on his knees two hands | 3.6 | -0.3 | stand, stand |  |

## Guns  (`gun`, 14)

| name | what | s | go | starts, ends | blow |
|---|---|---|---|---|---|
| `pistol_idle` | gun pistol aim idle stance | 1.6 loop | 0.0 | stand, stand |  |
| `pistol_aim_up` | gun pistol aim up | 0.2 | 0.0 | stand, stand |  |
| `pistol_aim` | gun pistol aim | 0.2 | 0.0 | stand, stand |  |
| `pistol_aim_down` | gun pistol aim down | 0.2 | 0.0 | stand, stand |  |
| `pistol_shoot` | gun pistol shoot fire recoil | 0.6 | 0.0 | stand, stand |  |
| `pistol_reload` | gun pistol reload | 1.7 | 0.0 | stand, stand |  |
| `pistol_draw` | gun pistol draw pull out holster | 4.2 | 0.0 | stand, stand |  |
| `rifle_hold` | gun rifle long shoulder aim | 2.1 | 0.0 | stand, stand |  |
| `grenade` | throw overhand grenade ball | 1.3 | 0.0 | stand, stand |  |
| `rifle_aim` | rifle aim shoulder idle | 2.0 loop | 0.0 | stand, stand |  |
| `rifle_low` | rifle low ready idle | 2.0 loop | 0.0 | stand, stand |  |
| `rifle_up` | rifle raise shoulder | 0.4 | 0.0 | stand, stand |  |
| `rifle_shot` | rifle shoot recoil | 0.3 | 0.0 | stand, stand |  |
| `rifle_reload` | rifle reload magazine | 2.3 | 0.0 | stand, stand |  |

## Being hit, falling, getting up  (`hurt`, 19)

| name | what | s | go | starts, ends | blow |
|---|---|---|---|---|---|
| `hurt_chest` | hurt hit chest flinch | 0.3 | -0.0 | stand, stand |  |
| `hurt_head` | hurt hit head flinch | 0.4 | 0.0 | stand, stand |  |
| `knock_back` | hurt hit knock back stagger | 0.8 | -0.1 | stand, back |  |
| `die_back` | die fall back dead | 2.4 | -0.5 | stand, back |  |
| `fall_back` | fall back rug pulled | 0.9 | 0.0 | stand, back |  |
| `fall_face` | fall face forward down | 1.7 | 0.4 | stand, face |  |
| `fall_slip` | fall slip | 1.3 | 1.5 | stand, back |  |
| `fall_flip` | fall failed flip crash | 1.8 | -0.9 | stand, back |  |
| `stumble` | stumble bump into someone | 2.5 | 2.0 | low, stand |  |
| `stumble_walk` | stumble walk trip | 4.6 | 5.0 | stand, stand |  |
| `up_face` | get up from face down lie | 2.9 | -0.6 | face, stand |  |
| `up_face_slow` | get up from face down lie slow | 3.3 | -0.9 | face, stand |  |
| `up_face_tired` | get up from face down lie very slow kneel | 8.0 | 0.0 | side, stand |  |
| `up_back` | get up from back lie | 3.4 | -0.0 | back, stand |  |
| `up_back_slow` | get up from back lie slow | 4.3 | 0.8 | back, stand |  |
| `up_back_fast` | get up from back lie fast | 1.5 | 0.2 | back, stand |  |
| `up_side` | get up from side lie | 4.9 | -0.1 | side, stand |  |
| `lie_down` | lie down floor sleep | 5.3 | -0.2 | stand, back |  |
| `roll_over` | roll over floor lie | 7.1 | -0.3 | side, side |  |

## Basketball and other sports  (`ball`, 27)

| name | what | s | go | starts, ends | blow |
|---|---|---|---|---|---|
| `dribble_stand` | basketball dribble low handle fast | 1.9 loop | -0.6 | stand, stand |  |
| `dribble_walk` | basketball dribble walk forward right | 1.0 loop | 1.5 | stand, stand |  |
| `dribble_side` | basketball dribble side low | 0.7 loop | 0.0 | stand, stand |  |
| `dribble_back` | basketball dribble back | 1.1 loop | -1.4 | stand, stand |  |
| `dribble_free` | basketball dribble freestyle legs cross | 9.3 | -1.4 | stand, stand |  |
| `drive` | basketball drive burst from stop | 1.8 | 5.4 | stand, stand |  |
| `spin_move_left` | basketball spin move | 1.4 | 1.2 | stand, stand |  |
| `spin_move_right` | basketball spin move | 1.5 | 1.4 | stand, stand |  |
| `juke_left_right` | basketball feint juke | 1.9 | 5.0 | stand, stand |  |
| `fake_shot` | basketball fake shot break | 5.0 | 5.2 | stand, stand |  |
| `guard_slide` | basketball defend slide low side | 1.4 | 0.2 | stand, stand |  |
| `guard_zigzag` | basketball defend zigzag | 3.7 | -3.8 | stand, stand |  |
| `pivot` | basketball pivot foot | 6.6 | 0.2 | stand, stand |  |
| `jump_shot` | basketball shot jump shoot release | 2.2 | 0.5 | stand, stand |  |
| `jump_shot_2` | basketball shot jump shoot release | 2.3 | 0.7 | stand, stand |  |
| `layup` | basketball layup run finish | 2.4 | 4.3 | stand, stand |  |
| `soccer_kick` | soccer football kick ball | 1.5 | 1.6 | stand, stand | foot_r at 24, 2.40 m, 0.26 m high |
| `soccer_kick_run` | soccer football kick ball run | 1.7 | 1.2 | stand, stand | foot_r at 26, 1.77 m, 0.25 m high |
| `pitch` | baseball throw pitch windup | 3.1 | 1.1 | stand, stand |  |
| `bat_swing` | baseball bat swing two hands | 2.3 | -0.0 | stand, stand | hand_r at 42, 0.69 m, 1.03 m high |
| `golf_swing` | golf swing two hands | 2.4 | -0.0 | stand, stand | hand_r at 48, 0.53 m, 1.35 m high |
| `throw_ball` | throw ball overhand | 1.3 | 0.2 | stand, stand |  |
| `throw_ball_2` | throw ball overhand | 1.3 | -1.0 | stand, stand |  |
| `football_throw` | throw football catch | 1.8 | 0.0 | stand, stand |  |
| `skate_push` | skateboard push ride | 1.5 | 2.2 | stand, stand |  |
| `skate_crouch` | skateboard crouch ride low | 1.5 | 1.3 | stand, stand |  |
| `skate_jump` | skateboard jump ollie | 1.3 | 0.6 | stand, stand |  |

## Horse and motorbike  (`ride`, 14)

| name | what | s | go | starts, ends | blow |
|---|---|---|---|---|---|
| `horse_on` | horse mount get on ride from the left | 3.1 | -0.4 | stand, horse |  |
| `horse_on_right` | horse mount get on ride from the right | 3.1 | -0.4 | stand, horse |  |
| `horse_off` | horse dismount get off to the left | 2.3 | 0.1 | horse, stand |  |
| `horse_off_right` | horse dismount get off to the right | 2.3 | 0.1 | horse, stand |  |
| `horse_sit` | horse ride sit idle | 3.0 loop | 0.0 | horse, horse |  |
| `horse_walk` | horse ride walk | 1.1 loop | -0.0 | horse, horse |  |
| `horse_trot` | horse ride trot posting | 0.7 loop | -0.0 | horse, horse |  |
| `horse_gallop` | horse ride gallop run two point | 0.5 loop | -0.0 | horse, horse |  |
| `horse_halt` | horse ride stop rein in | 1.4 | -0.0 | horse, horse |  |
| `bike_on` | motorcycle bike mount get on | 2.0 | 0.0 | stand, bike |  |
| `bike_off` | motorcycle bike dismount get off | 2.0 | -0.0 | bike, stand |  |
| `bike_sit` | motorcycle bike ride sit | 2.4 loop | 0.0 | bike, bike |  |
| `bike_lean_left` | motorcycle bike ride lean turn left | 1.2 loop | 0.0 | bike, bike |  |
| `bike_lean_right` | motorcycle bike ride lean turn right | 1.2 loop | 0.0 | bike, bike |  |

## Everyday  (`life`, 49)

| name | what | s | go | starts, ends | blow |
|---|---|---|---|---|---|
| `talk` | talk idle gesture | 2.9 loop | 0.0 | stand, stand |  |
| `phone` | talk phone idle | 2.9 loop | 0.0 | stand, stand |  |
| `fold_arms` | idle arms folded wait | 2.5 loop | -0.0 | stand, stand |  |
| `lean_rail` | idle lean rail | 2.5 loop | 0.0 | stand, stand |  |
| `call_out` | call shout rail | 2.5 | 0.0 | stand, stand |  |
| `no` | no shake head | 2.5 loop | -0.0 | stand, stand |  |
| `yes` | yes nod | 2.5 | 0.0 | stand, stand |  |
| `torch_idle` | idle torch hold light | 1.2 loop | 0.0 | stand, stand |  |
| `lantern_idle` | idle lantern hold light | 2.5 loop | -0.0 | stand, stand |  |
| `interact` | use press button interact | 2.0 | 0.0 | stand, stand |  |
| `pick_table` | pick up table take | 0.8 | 0.0 | stand, stand |  |
| `pick_floor` | pick up floor bend quick take | 1.3 | 0.6 | stand, stand |  |
| `pick_floor_squat` | pick up floor squat box take | 1.2 | 0.9 | stand, stand |  |
| `lift_box` | lift box squat heavy pick up | 3.6 | 0.0 | stand, stand |  |
| `open_chest` | open chest lid | 1.4 | 0.0 | stand, stand |  |
| `fix_kneel` | fix repair kneel work | 5.2 | 0.0 | stand, stand |  |
| `eat_drink` | eat drink potion | 1.3 | 0.0 | stand, stand |  |
| `drink` | drink water glass | 4.5 | 0.0 | stand, stand |  |
| `fish` | fishing rod cast wait | 6.2 | -0.0 | stand, stand |  |
| `dig` | dig shovel work | 7.6 | -0.0 | stand, stand |  |
| `rake` | rake sweep work | 4.5 | 0.0 | stand, stand |  |
| `harvest` | farm harvest pick plant | 2.5 | 0.0 | stand, stand |  |
| `plant_seed` | farm plant seed kneel | 2.8 | 0.0 | stand, stand |  |
| `water_plants` | farm water can plants | 3.8 | 0.0 | stand, stand |  |
| `row_boat` | row paddle boat stand | 6.4 | 0.0 | stand, stand |  |
| `wave` | wave hello hand | 2.7 | -0.0 | stand, stand |  |
| `wave_big` | wave hello hand big | 2.5 | -0.0 | stand, stand |  |
| `shrug` | shrug do not know | 1.7 | -0.0 | stand, stand |  |
| `yawn` | yawn stretch tired | 5.0 | -0.0 | stand, stand |  |
| `flex` | flex muscles show off strong | 5.4 | 0.1 | stand, stand |  |
| `very_happy` | happy cheer jump celebrate win | 5.1 | 0.0 | stand, stand |  |
| `bow_deep` | bow balance lean forward leg | 2.7 | 0.0 | stand, stand |  |
| `laugh` | laugh hard bend | 3.1 | -0.1 | stand, stand |  |
| `laugh_lean` | laugh hard lean back | 3.4 | -0.1 | stand, stand |  |
| `sit_down` | sit down chair | 1.3 | -0.3 | stand, chair |  |
| `sit` | sit chair idle | 1.6 loop | 0.0 | chair, chair |  |
| `sit_talk` | sit chair talk | 2.9 loop | 0.0 | chair, chair |  |
| `stand_up` | stand up from chair | 1.0 | 0.3 | chair, stand |  |
| `sit_stool_down` | sit down stool | 3.2 | -0.2 | stand, stool |  |
| `sit_stool_think` | sit stool think chin hand idle | 1.0 loop | -0.0 | stool, stool |  |
| `sit_stool_up` | stand up from stool | 2.2 | 0.3 | stool, stand |  |
| `steer` | drive car steer wheel sit | 1.6 loop | 0.0 | chair, chair |  |
| `swim` | swim forward water | 1.3 loop | -0.0 | swim, swim |  |
| `swim_idle` | swim tread water idle | 3.3 loop | -0.0 | swim, swim |  |
| `swim_freestyle` | swim freestyle crawl stroke | 1.6 loop | 0.0 | swim, swim |  |
| `cast_start` | magic cast start | 0.5 | -0.0 | stand, stand |  |
| `cast_hold` | magic cast hold | 2.1 loop | 0.0 | stand, stand |  |
| `cast_shoot` | magic cast shoot | 0.5 | 0.0 | stand, stand |  |
| `cast_end` | magic cast end | 0.4 | 0.0 | stand, stand |  |

## Dancing  (`dance`, 11)

| name | what | s | go | starts, ends | blow |
|---|---|---|---|---|---|
| `dance` | dance groove party | 1.0 loop | -0.0 | stand, stand |  |
| `dance_twist` | dance twist | 4.7 | -0.7 | stand, stand |  |
| `dance_salsa` | dance salsa steps | 16.1 | 2.1 | stand, stand |  |
| `dance_break` | dance breakdance floor spin | 4.4 | -0.0 | stand, floor |  |
| `dance_break_end` | dance breakdance freeze end | 6.4 | 0.5 | stand, stand |  |
| `dance_russian` | dance squat kicks | 6.3 | 0.1 | stand, stand |  |
| `dance_glide` | dance glide backwards smooth slide | 6.0 | -4.3 | stand, stand |  |
| `dance_ballet` | dance ballet turn leap | 4.3 | -2.4 | stand, stand |  |
| `dance_modern` | dance modern expressive | 5.8 | 1.2 | stand, stand |  |
| `side_twists` | exercise twist warm up | 2.4 | 0.0 | stand, stand |  |
| `squats` | exercise squat warm up | 2.4 | 0.0 | stand, stand |  |
