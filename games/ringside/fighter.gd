extends Node3D

# Local X is forward. Distances are metres, durations are ticks at 60 Hz.
const E=preload("edition.gd")
const Edges=preload("edges.gd")
var style_id:=0
var grit:=false
var drops:=0
var knee:=0.0
var buckled:=false
# Knockdowns. A fighter goes down up to three times and gets a ten count.
# They stand up by holding their balance: the tip point leans away on its own
# and the sticks push it back inside the circle. Every trip to the canvas in
# the same bout makes the circle smaller, the wobble stronger and the climb
# longer. All of it lives on the fighter so online matches can rewind it.
const FALL_TICKS:=118
const BEAT:=60
const UP_TICKS:=88
const MAX_FALLS:=3
const CIRCLE:=[0.44,0.36,0.29]
const CLIMB:=[2.4,3.7,5.0]     # seconds of balance needed
const WOBBLE:=[1.0,1.45,1.9]
const RECOVER:=[44.0,31.0,20.0]  # health after getting up from an empty bar
const CPU_RISES:=[0.92,0.6,0.28]
var falls:=0
var down_age:=0
var got_up:=0
var rise:=0.0
var tip:=Vector2.ZERO
var tip_speed:=Vector2.ZERO
var luck:=0.0
var out_cold:=false
var cheer:=0.0
# Build: 1.0 is five foot ten with a 72 inch reach. The model is drawn at
# this size, and head, body and gloves are where they look.
var tall:=1.0
var arm:=1.0

# ---- Mind games ------------------------------------------------------------
# A punch that is being drawn on the stick is loaded where everybody can see
# it. Thrown, it leaves sooner and, held a while, harder. Let go, it was a
# feint. It costs a little breath to stand there loaded.
var cock:=0.0
var cock_kind:=-1
var cock_age:=0
var charge:=0.0
var ahead:=0              # ticks of the wind-up already done
# Hands down on purpose. A swing that misses them now leaves its owner open.
const TAUNT_TIME:=46
var taunt:=0
var taunt_kind:=0
var taunt_held:=false
var taunt_pose:=0.0
var bait:=0

func load_shape(flags:int,attack:int):
	var want:=(flags&LOADS)/LOAD
	var free:=tick<0 and stun==0 and roll_tick==0 and not (tied or shove or flags&BLOCK or taunt)
	if want>0 and want<5 and free and attack<0 and requests.is_empty():
		if cock_kind!=want+1:
			cock_kind=want+1
			cock_age=0
			cock*=0.4
			kind=cock_kind
			wild=false
		cock_age+=1
		cock=move_toward(cock,1.0,0.17)
		if cock_age>26: gas=maxf(0,gas-0.40)
		return
	cock=move_toward(cock,0.0,0.13)
	if cock_kind<0: return
	if attack==cock_kind or (not requests.is_empty() and requests[0].x==cock_kind): return
	if want==0 and free and attack<0 and cock_age>=5 and gas>=2 and fake==0:
		fake=11
		gas-=2
	cock_kind=-1
	cock_age=0

func show_off(flags:int,attack:int):
	var want:=(flags&TAUNTS)/TAUNT
	bait=maxi(0,bait-1)
	if want and not taunt_held and taunt==0 and tick<0 and stun==0 and rocked==0 and roll_tick==0 and hop<0 and not (tied or shove or flags&BLOCK) and requests.is_empty():
		taunt=TAUNT_TIME
		taunt_kind=want-1
		bait=TAUNT_TIME+12
	elif taunt>0:
		taunt-=1
		if attack>=0 or flags&(BLOCK|ROLL_LEFT|ROLL_RIGHT|LEAN|FOOTWORK|GUARDED_LEAN|LOADS): taunt=0
		elif taunt==0: gas=minf(100,gas+6)
	taunt_held=want>0
	taunt_pose=move_toward(taunt_pose,float(taunt>0),0.13)

# ---- Pace ------------------------------------------------------------------
# BOXING: a burst of five or six, then the hands need a moment. ENDLESS is the
# same without ever getting tired. BRAWL has no limit.
enum { BOXING, ENDLESS, BRAWL }
const WORK_MOST:=3.4
const WORK_BACK:=0.024
var feel:=BOXING
var work:=0.0
# The kind of punch they are best at: 0 straights, 1 hooks, 2 uppercuts.
var gift:=-1
# What only this fighter has, see edges.gd.
var edge:=-1
var heat:=0.0
var edge_age:=0
var edge_long:=0.0
var edge_last:=-1
var lit:=false
var hit:=1.0
var fast:=0

func talent() -> bool:
	return gift>=0 and (shot()>>1)%3==gift

func winded() -> bool:
	return feel!=BRAWL and work>WORK_MOST and opening==0

# ---- Sore spots ------------------------------------------------------------
# Where somebody keeps getting hit it adds up, and one of them was soft to
# begin with. A sore spot hurts more and shows in how they stand.
enum { CHIN, HEAD_RIGHT, HEAD_LEFT, RIBS_RIGHT, RIBS_LEFT }
const SPOTS:=["CHIN","RIGHT TEMPLE","LEFT TEMPLE","RIGHT RIBS","LEFT RIBS"]
const SORE_UP:=0.034      # per point of damage
const SORE_BACK:=0.00035  # per tick
var sore:=[0.0,0.0,0.0,0.0,0.0]
var soft:=0               # 0 chin, 1 temples, 2 ribs
var hit_at:=0
var hit_way:=0            # 0 straight, 1 hook, 2 uppercut
var hit_mix:=0            # which of the reactions
var tender:=0

static func spot_of(other) -> int:
	if other.body: return RIBS_LEFT if other.kind%2 else RIBS_RIGHT
	return (HEAD_LEFT if other.kind%2 else HEAD_RIGHT) if other.shot() in [2,3,8,9] else CHIN

static func soft_at(spot:int) -> int:
	return [0,1,1,2,2][spot]

func wear_down(spot:int,damage:float) -> bool:
	var was:float=sore[spot]
	sore[spot]=minf(1.5,was+damage*SORE_UP*(1.5 if soft_at(spot)==soft else 1.0))
	if was<1.0 and sore[spot]>=1.0: tender=70
	return was>=1.0

func difficulty() -> int:
	return clampi(falls-1+int(grit),0,2)

# What the referee has counted so far.
func count() -> int:
	return clampi((down_age-FALL_TICKS)/BEAT,0,10) if down_age>=FALL_TICKS else 0

func go_down():
	falls+=1
	drops+=1
	luck=guard_roll.randf()
	got_up=0
	rise=0.0
	Edges.fell(self)
	tip=Vector2.ZERO
	tip_speed=Vector2.ZERO
	if not bare:
		hp-=10
		vital-=14
	hp=maxf(hp,1.0)
	vital=maxf(vital,hp)

# One tick on the canvas. computer: nobody is steering. sure: always gets up.
func balance(steer:Vector2,computer:bool,sure:bool):
	var hard:=difficulty()
	var t:=(down_age-FALL_TICKS)/60.0
	var turn:=falls*1.7+style_id
	var pull:Vector2=Vector2(sin(t*1.7+turn)+0.55*sin(t*3.9),cos(t*1.35+turn*2.0)+0.55*sin(t*4.4+1.0))*WOBBLE[hard]
	if computer:
		var able:bool=sure or luck<CPU_RISES[hard]+(chin-1.0)*0.7
		var needed:float=minf(9.2,2.4+1.7*hard+fmod(luck*7.0,1.0)*2.4)
		tip=tip.lerp(pull*(0.13 if able else 0.36),0.09).limit_length()
		rise=t/needed if able else minf(0.72,0.6*(1.0-exp(-t*0.6))+0.09*sin(t*2.1))
	else:
		tip_speed+=(pull*1.15+tip*1.4+steer*4.8)/60.0
		tip_speed*=0.97
		tip+=tip_speed/60.0
		if tip.length()>1.0:
			tip=tip.normalized()
			tip_speed=Vector2.ZERO
		# Rounded so two different processors online always agree.
		tip=tip.snapped(Vector2.ONE/4096.0)
		tip_speed=tip_speed.snapped(Vector2.ONE/4096.0)
		rise+=1.0/(CLIMB[hard]*60.0) if tip.length()<CIRCLE[hard] else -0.1/60.0
	rise=clampf(rise,0,1)
	if rise>=1.0:
		got_up=1
		hp=maxf(hp,RECOVER[clampi(falls-1,0,2)])
		vital=maxf(hp,minf(maxf(vital,hp+12),CEILING[clampi(falls-1,0,2)]))
		gas=maxf(gas,54)
		strength=maxf(strength,72)
# Health has two parts. hp is what is left now. vital is how far it can come
# back: a clean hit takes hp and a smaller share of vital, and hp climbs back
# up to vital when nobody lands for a while. Being stunned burns most of the
# part that could still have come back.
const HURT:=6.4           # health per point of punch damage, see hurt()
const LASTING:=0.30       # share of a hit that never comes back
const MEND:=0.05          # health per tick once the rest starts
const MEND_WAIT:=105      # ticks without being hit before it starts
const STUN_TOLL:=9.0      # health a stun takes at once
const STUN_BURN:=0.65     # share of the recoverable part it takes for good
const CEILING:=[78.0,58.0,40.0]  # most health after each knockdown
var vital:=100.0
var untouched:=0

func hurt(amount:float,lasting:=LASTING):
	hp=maxf(0,hp-amount)
	vital=maxf(hp,vital-amount*lasting)
	untouched=0

# A punch that is going to miss turns into its wide, flared version and the
# body goes with it: more reach than the shot really has, never the same
# amount twice, and a long way back afterwards. See commit() and graze().
var wild:=false
var root:=-1              # what it was before it opened up
var flare:=0.0
var stretch:=0.0
var fortune:=0.0
var closest:=9.0
const GRAZE:=0.075        # metres past the glove that still skims
var read_pose:=0.0
var high_pose:=0.0
var low_pose:=0.0
var shell_age:=0
var catch_arm:=-1
var catch_motion:=0.0
var auto_cover:=false
# A new block requires a real release. A brief return to guard after
# throwing or a height change doesn't grant another perfect block.
var release_ticks:=12
var pump_ticks:=0
var cover_age:=0
var pump_hit:=false
var bounce:=0.0
var on_toes:=0.0
var slip_launch:=Vector3.ZERO
var shield_side:=0.0
var rib_side:=0.0
var last_line:=0
const LOW_COVER=1048576
enum { TEXTBOOK, CROSS, SHELL }
var guard_style:=TEXTBOOK
var reflex:=3
var pose_id:=0
# Never short of breath: stamina, arms and guard are always fresh.
var tireless:=false
const GUARD_NAMES=["TEXTBOOK","CROSS ARM","SHOULDER ROLL"]

func block_style() -> int:
	return guard_style

func base_reflex() -> int:
	return reflex

func pump_ready() -> bool:
	return not E.FIRST and guard and pump_ticks>0 and not pump_hit and protecting() and rocked==0

func rhythm(flags:int):
	if flags&BLOCK:
		if release_ticks>=3:
			cover_age=0
			pump_ticks=12 if tick<0 and not stun and not E.FIRST else 0
			pump_hit=false
		release_ticks=0
		cover_age+=1
	else:
		pump_ticks=0
		release_ticks+=1
		if release_ticks>=3: cover_age=0

# Evaluate only after both fighters advance, so identical inputs from the
# two corners get identical reaction time. No reads of queued punches.
func track(foe):
	var line:=0.0
	var rib:=0.0
	var shield:=0.0
	var rate:=0.23
	auto_cover=not E.FIRST and guard
	if auto_cover:
		var fresh:=pump_ticks>0 and not pump_hit
		var tired:=mini(4,cover_age/50)+int(rocked>0)+int(gas<25)
		var lead:=5+base_reflex()-tired+(2 if fresh else 0)
		rate=clampf(0.25+0.017*base_reflex()-0.026*tired+(0.09 if fresh else 0.0),0.14,0.43)
		cover_body=maxi(0,cover_body-1)
		if foe.tick>=1 and not foe.spent and foe.tick>=foe.wind()-lead:
			cover_body=5 if foe.body else 0
			last_line=1 if foe.kind%2==0 else -1
			line=last_line
			if not foe.body and foe.kind in [2,3,8,9]: shield=line
		elif cover_body>0: line=last_line
		low=cover_body>0
		if low: rib=line
	else:
		cover_body=0
		if guard and low: rib=side_pose
		if guard and not low: shield=side_pose
	# Hands come up late on shaky legs.
	if rocked>0: rate*=0.5
	var goal:=(-1.0 if low else 1.0) if guard else (1.0 if tick>=0 and release_ticks==0 else 0.0)
	cover=move_toward(cover,goal,rate*1.35 if auto_cover else (0.33 if goal else 0.16))
	guard_pose=move_toward(guard_pose,absf(goal),rate if auto_cover else (0.33 if goal else 0.16))
	low_pose=move_toward(low_pose,float(low),rate*0.68)
	read_pose=move_toward(read_pose,line,rate)
	shield_side=move_toward(shield_side,shield,rate)
	rib_side=move_toward(rib_side,rib,rate)
	commit(foe)

# Half way out, see whether the punch is going to get there. Nothing is
# read from the other player's inputs, only where the target is now.
func commit(foe):
	if tick<0: return
	if wild:
		flare=move_toward(flare,1.0,0.28)
		return
	if spent or timed_counter or tick!=maxi(2,wind()/2): return
	# Good footwork keeps its reward: a step or a timed slip is not chased.
	if foe.hop>=0 or (foe.evading and foe.evade_age<=13): return
	var mark:Vector3=to_local(foe.to_global(foe.torso() if body else foe.head()))
	var coming:=1.0-smoothstep(0,wind(),tick)
	mark.x-=follow_distance*coming
	if hop>=0: mark.x-=step_shot*hop_distance*(1.0-smoothstep(0,STEP_TIME,hop))
	var short:=Vector2(mark.x-target.x,mark.z-target.z).length()-(0.32 if body else 0.251)
	# A jab from outside is only measuring, and nobody lunges across a ring.
	if short<=0.0 or short>(0.2 if kind==0 else 0.46): return
	wild=true
	root=kind
	if kind<6: kind=6+kind
	fortune=guard_roll.randf()
	stretch=0.05+0.17*fortune
	target.x=minf(target.x+stretch,mark.x-0.1)
	target.z=clampf(mark.z,-0.13,0.13)*fortune
	gas=maxf(0,gas-effort(root,power)*0.3)

# The shot that decides timing and footwork, whatever it looks like now.
func shot() -> int:
	return root if wild else kind

func jabbing() -> bool:
	return shot()==0 and not power and not body and not timed_counter

const START = [8, 11, 14, 15, 15, 16, 10, 12, 16, 17, 14, 16]
const RECOVERY = [12, 15, 16, 17, 17, 18, 14, 16, 19, 20, 17, 18]
func reach(k:int) -> float:
	return REACH[k]*arm

const REACH = [0.94, 1.0, 0.79, 0.82, 0.72, 0.75, 0.89, 0.94, 0.87, 0.91, 0.76, 0.79]
# Share of COST a punch really takes. Tuned so a full burst leaves you
# breathing hard, not empty: about 13 nonstop punches.
const EFFORT := 0.65
const COST = [7, 11, 12, 13, 14, 15, 9, 12, 15, 16, 13, 15]
const DRIVE = [0.26, 0.58, 0.62, 0.72, 0.66, 0.78, 0.39, 0.60, 0.73, 0.81, 0.64, 0.75]
const DAMAGE = [5,6,7,8,9,10,6,7,9,10,8,9]
const LEFT_COVER = 64
const RIGHT_COVER = 128
const CHIN_COVER = 262144
# R1 + right stick up: the tight high guard. Blocks straights and uppercuts
# and parries uppercuts.
const HIGH_COVER = 524288
const READ_MASK = LEFT_COVER|RIGHT_COVER|CHIN_COVER|HIGH_COVER
const SET_TICKS = 4
# A parry only works this many ticks after the guard reaches its direction;
# held any longer it is an ordinary directional block. Flick it on time.
const PARRY_WINDOW = 9
const RESET_TICKS = 3
const LEAN = 1
const BLOCK = 2
const POWER = 4
const ROLL_LEFT = 8
const ROLL_RIGHT = 16
const GUARDED_LEAN = 32
const ADVANCE=256
const RETREAT=512
const SIDE_UP=1024
const SIDE_DOWN=2048
const WEAVE_STEP=4096
const FEINT=8192
const PUSH=16384
const CLINCH=32768
const PLANTED_PUNCH=131072
# Which shape the punch stick is drawing, 1 to 4 for hooks and uppercuts, and
# the three taunts.
const LOAD=2097152
const LOADS=7*LOAD
const TAUNT=16777216
const TAUNTS=3*TAUNT
const FOOTWORK=ADVANCE|RETREAT|SIDE_UP|SIDE_DOWN|WEAVE_STEP
const STEP_TIME=14
var hop:=-1
var hop_dir:=Vector3.ZERO
var hop_origin:=Vector3.ZERO
var hop_distance:=0.0
var step_shot:=0
var step_lock:=0
var fake:=0
var shove:=0
var tied:=0
var grip_lock:=0
var cover_body:=0
const CHAIN_TIME = 42
const FINISH_DAMAGE = 17
const OPENING = 20
const ROLL_TIME = 26
# What a stun takes out of a fighter for as long as it lasts.
const WEAK_HIT := 0.58      # force and damage of their own punches
const WEAK_HANDS := 8       # extra ticks on every punch, out and back
const WEAK_ROLL := 0.68     # how far they still slip and duck
const WEAK_GUARD := 0.40    # added odds of a shot coming through the gloves
var bare := false
# Roster attributes. 1.0 / 0 is the neutral baseline.
var power_rating := 1.0
var chin := 1.0
var hand_speed := 0
var engine := 1.0
# Bare knuckle wounds and focus. A blocked power shot hurts the arm that
# took it. Clean power shots to the body hurt the ribs. Standing still with
# the hands down builds focus; a focused clean head shot ends the fight.
const FOCUS_START := 30
const FOCUS_FULL := 90
var wounds := [0,0]
var ribs := 0
var still := 0
var focus := 0.0
var focused := false
var was_caught := false
var wound_note := ""
var wound_time := 0
var chain := 0
var total := 0
var remaining := 0
var finish := ""
var last_damage := 0
var bruises := [0.0,0.0]
var bleeding := false
var down := 0.0
var hp := 100.0
var gas := 100.0
var lean := Vector3.ZERO
var velocity := Vector3.ZERO
var side_guard := 0
var side_age := 0
var side_pose := 0.0
var chin_pose:=0.0
var guard_set:=true
var catch_ticks:=0
var caught_upper:=false
var parry_lock := 0
var parry_armed := false
var guard := false
var low := false
var cover := 0.0
var roll_tick := 0
var roll_side := 0.0
var roll_held := false
var evade_age := 100
var evading := false
var opening := 0
var timed_counter := false
var overextended := false
var near_miss := false
var strength := 100.0
# Hit recovery interrupts a punch. A rocked boxer can still fight and defend.
# The less health is left, the longer the legs stay gone.
const ROCK_FRESH := 330
const ROCK_SPENT := 690
var rock_total := ROCK_FRESH
var stun := 0
var rocked := 0
var shock := 0.0
var follow_damage := 0.0
var arm_load := [0.0,0.0]
var arm_kick := [0.0,0.0]
var block_run := 0
var block_timer := 0
var guard_roll := RandomNumberGenerator.new()
var tick := -1
var kind := 0
var power := false
var body := false
var spent := false
var target := Vector3.ZERO
var phase := 0.0
var stride := 0.0
var event := ""
var notice := 0
# One waiting punch: kind, modifiers and the tick it runs out. A newer press
# takes its place and an old one is forgotten, so the hands stop when the
# player does.
const BUFFER_TICKS := 14
const BUFFER_COMBO := 19   # when it goes on to a different punch
# Being hit for longer than this drops a press, the rest of it is kept.
const STUN_PRESS := 12
var requests:Array[Vector3i]=[]
var clock:=0
var last_jab:=-100
var jab_delay:=0
var jab_wind:=0
var double_jab:=false
const TURN_SHOTS=[2,3,4,5,8,9,10,11]
var linked:=false
var follow_distance:=0.0
# Where both gloves were when one punch ran into the next, so the new one
# leaves from there and not from beside the chin.
var carry:=[Vector3.ZERO,Vector3.ZERO]
var carried:=-1          # the tick they were taken over
var carry_reach:=0.0
var carry_hand:=0
var chained:=false
var form:=0.0
var sequence:=0
var ready_pose:=0.0
var arm_effort:=[0.0,0.0]
# Punches thrown on top of each other. They keep the rhythm of the thumb: each
# one takes a tick or two more than the last, never a different speed. What a
# burst costs is behind the punch: less on the end of it, and hands that are
# slow to come home when the burst is over. A short pause brings it all back.
const RUSH_HAND := 1.6      # ticks a punch loses for each one before it
const RUSH_SWITCH := 0.7    # the same when the other hand throws
const RUSH_MOST := 5
const RUSH_SOFT := 0.09     # force lost for each one before it
const RUSH_HOME := 1.8      # ticks the hands are late when the burst is over
const RUSH_REST := 0.05     # how much of the burst is forgotten every tick between punches
var rush:=0.0
var last_hand:=-1
var drag:=0
var snap:=1.0
var strain:=0.0
var fatigue := 0
var breath := 0.0
var launch_lift := 0.0
var impulse := Vector3.ZERO
var recoil := Vector3.ZERO
var twist := 0.0
var impact := 0.0
var reaction_age := 100
var reaction_length := 1
var folded := false
var glove_compression := 0.0
var deflected := false
var guard_pose := 0.0

func clear_requests():
	requests.clear()
	last_jab=-100

func begin_step(flags:int,attack:int):
	if step_lock>0 or stun>0 or hop>=0 or roll_tick>0 or tied or shove: return
	if tick>=0 and tick>=wind()-2: return
	var weave:=bool(flags & WEAVE_STEP)
	# A step in or out is part of standing there. Circling costs a little more.
	var cost:=8 if weave else (1 if flags&(ADVANCE|RETREAT) else 2)
	if gas<cost or (weave and (tick>=0 or roll_held)): return
	if not weave:
		if attack>=0 and gas<cost+effort(attack,flags&POWER): return
		gas-=cost
	var unit:=Vector3.RIGHT
	if flags&RETREAT: unit=Vector3.LEFT
	elif flags&SIDE_UP: unit=Vector3.FORWARD
	elif flags&SIDE_DOWN: unit=Vector3.BACK
	hop_origin=position
	hop_dir=basis*unit
	hop_distance=0.23 if weave else (0.385 if unit.x>0 else 0.31)
	if rocked: hop_distance*=0.55
	hop=0
	step_lock=20
	if tick>=0: step_shot=roundi(unit.x)

func hop_pose() -> Vector3:
	if hop<0: return Vector3.ZERO
	var t:=float(hop)/STEP_TIME
	var arc:=sin(PI*t)
	var local:=basis.inverse()*hop_dir
	return Vector3(local.x*0.053,0.056*arc-0.032,local.z*0.067)*arc

func gesture() -> float:
	if tied: return 1.0
	if shove: return sin(PI*(13-shove)/13.0)
	if fake: return sin(PI*(11-fake)/11.0)
	return 0.0

func interrupt_motion():
	hop=-1
	catch_ticks=0
	last_jab=-100
	step_shot=0
	fake=0
	shove=0
	tied=0
	cock_kind=-1
	cock_age=0
	cock=0.0

func quick_jab() -> bool:
	return jabbing() and not wild

# Overlap the return of a landed jab with a short rotational punch.
func linking() -> bool:
	return tick>=0 and quick_jab() and spent and not deflected and not requests.is_empty() and requests[0].x in TURN_SHOTS

func handoff() -> float:
	if not chained or tick<0: return 0.0
	return 1.0-smoothstep(0,5,tick)

func effort(punch:int,hard) -> float:
	return COST[punch]*EFFORT*(1.8 if hard else 1.0)

func wind() -> int:
	if double_jab: return maxi(4,6+fatigue+drag-hand_speed/2)
	return maxi(4,-ahead-fast-int(talent())+START[shot()] + (2 if E.FIRST and shot()>1 and not linked else 0) + (jab_wind if jabbing() else 0) - (3 if linked else (2 if chained and shot()>1 else 0)) + (2 if step_shot>0 else 0) + (6 if power else 0) + fatigue + drag - (3 if timed_counter else 0) - hand_speed + (wounds[kind%2]*2 if bare else 0))

func recovery() -> int:
	var duration:int = RECOVERY[kind] + (9 if power else 0) + fatigue + Edges.late(self)
	# A connected punch can flow into the opposite hand during retraction.
	if overextended: return duration + 12
	var next:bool=not requests.is_empty()
	# Hands thrown in a long burst are slow to come home.
	var late:=0 if next else roundi(minf(rush-1.0,4.0)*RUSH_HOME)
	# Everything went into reaching. A miss leaves you hanging out there.
	if wild: return (0 if feel==BRAWL else 3)+(10 if root==0 else duration)+late+(1 if spent else (4 if root==0 else (3 if next else 9)))
	var tired:=mini(fatigue,4)
	# A jab snaps back into position while the feet are still moving.
	# The four return ticks include the entire miss / counter test.
	if quick_jab(): return (2 if next and spent else 4)+(tired if next else fatigue+late)
	if next and requests[0].x%2!=kind%2: return (5 if spent else 7)+(4 if power else 0)+tired
	if next: return (8 if spent else 9)+(4 if power else 0)+tired
	return duration+late

func start_attack(gap:Vector3,dir:Vector3,their_height:=1.0):
	var request:Vector3i=requests.pop_front()
	linked=quick_jab() and spent and not overextended and request.x in TURN_SHOTS and clock-last_jab<=18+jab_delay+drag+fatigue and opening==0
	chained=carried==clock
	jab_wind=jab_delay
	wild=false
	root=-1
	flare=0
	stretch=0
	closest=9.0
	kind=request.x
	sequence+=1
	# A drawn punch has part of its wind-up behind it.
	ahead=0
	charge=0.0
	if cock_kind==kind:
		ahead=mini(6,cock_age)
		charge=smoothstep(16,48,cock_age)
	else: cock*=0.3
	cock_kind=-1
	cock_age=0
	var mods:=request.y
	power = bool(mods & POWER)
	body = bool(mods & LEAN)
	slip_launch=lean if E.FIRST else lean*0.48
	timed_counter = opening > 0
	focused = bare and focus>=1.0
	focus = 0.0
	still = 0
	fake=0
	step_shot=roundi((basis.inverse()*hop_dir).x) if hop>=0 and hop<10 else 0
	double_jab=quick_jab() and not step_shot and clock-last_jab<=18+jab_delay+drag+fatigue
	last_jab=clock if quick_jab() else -100
	opening = 0
	overextended = false
	near_miss = false
	roll_tick = 0
	fatigue = ceili(maxf(0,30-gas)/10.0) + (WEAK_HANDS if rocked else 0)
	# Let the first burst fly. The arm being worked loses snap on
	# repeated efforts. The other arm continues recovering independently.
	var hand:=kind%2
	strain=clampf((arm_effort[hand]-0.8)*0.38,0,1)
	arm_effort[hand]=minf(3.6,arm_effort[hand]+(1.4 if power else 1.0))
	fatigue+=roundi(strain*2)
	# A punch that answers an opening starts fresh.
	if timed_counter: rush=0.0
	drag=mini(RUSH_MOST,roundi(rush*(RUSH_HAND if hand==last_hand else RUSH_SWITCH)))
	snap=1.0-RUSH_SOFT*minf(4.0,rush)*(1.0 if hand==last_hand else 0.45)
	rush=minf(5.0,rush+1.0)
	last_hand=hand
	work+=(0.75 if kind==0 else (1.0 if kind==1 else 1.3))+(0.5 if power else 0.0)
	gas -= effort(kind,power)
	spent = false
	Edges.swing(self)
	tick = 0
	glove_compression = 0
	deflected = false
	var aim := basis.inverse()*gap
	# Shift the feet into the space earned by a connected jab. Never
	# drag the opponent or add artificial range to the contact sphere.
	follow_distance=0.0
	if linked and hop<0 and dir.dot(basis.x)>-0.12 and not mods&PLANTED_PUNCH:
		follow_distance=clampf(aim.x-reach(kind)-0.13,0,0.195)
		aim.x-=follow_distance*0.84
	# Compact inside, wider at long range. Change the load and angle
	# with stance, forward speed, arm use and breathing rhythm.
	form=clampf((aim.x-0.92)*2.6+0.29*velocity.dot(basis.x)+0.36*sin(sequence*2.4+phase)-0.42*strain,-1,1)
	if step_shot!=0:
		aim.x-=step_shot*hop_distance*(1.0-smoothstep(0,STEP_TIME,hop))*0.72
	# Straight at the chin or the ribs of whoever is there, however tall.
	target = Vector3(minf(reach(kind), aim.x-(0.09 if body else 0.17)),(1.13 if body else 1.64)*their_height,0)

# Move the same head used by rendering and contact tests. A roll travels
# down one shoulder and comes up on the other side of the centre line.
func defense(local: Vector3, flags: int) -> bool:
	var pressed := flags & (ROLL_LEFT | ROLL_RIGHT)
	var can_evade := tick < 0 and not tied and not shove
	if can_evade and pressed and not roll_held and roll_tick == 0 and gas >= 8:
		roll_tick = 1
		roll_side = -1 if pressed & ROLL_LEFT else 1
		gas -= 8
		evade_age = 0
	roll_held = bool(pressed)
	var planted := can_evade and not guard and bool(flags & LEAN)
	var range_scale:=1.0 if E.FIRST else 0.76+0.064*base_reflex()
	var tilt := Vector3.ZERO
	if roll_tick > 0:
		var t := float(roll_tick) / ROLL_TIME
		var dip := sin(PI*t)
		tilt = Vector3(0.116*dip, -0.398*dip, roll_side*0.24*sin(TAU*t))
		# Two thirds of the speed on shaky legs.
		if rocked==0 or clock%3!=0: roll_tick = (roll_tick + 1) % (ROLL_TIME+1)
		planted = true
	elif planted:
		tilt = Vector3(local.x*0.32,-maxf(0,local.x)*0.29-absf(local.z)*0.085,local.z*0.355)
		tilt*=range_scale
		if not evading and lean.length()<0.09 and tilt.length()>0.12:
			evade_age = 0
	elif guard:
		tilt = Vector3(0.035,-0.037-0.048*low_pose,0)
		if flags & GUARDED_LEAN:
			planted=true
			tilt+=Vector3(local.x*0.282,-maxf(0,local.x)*0.223-absf(local.z)*0.065,local.z*0.317)*range_scale
			if not evading and lean.length()<0.11 and local.length()>0.4: evade_age=0
	elif tick>=0:
		tilt=slip_launch*(1.0-smoothstep(0.4,1.6,float(tick)/wind()))
	if rocked>0 and (roll_tick>0 or evade_age<100): tilt*=WEAK_ROLL
	evading = planted and tilt.length_squared()>0.019
	var agility:=0.032+gas*0.00036+(0.005*base_reflex() if E.FIRST else 0.012)
	if rocked>0: agility*=0.6
	lean = lean.move_toward(tilt,agility)
	return planted

func update_side(flags:int):
	var side:=0
	if E.FIRST and guard:
		match flags & READ_MASK:
			LEFT_COVER: side=-1
			RIGHT_COVER: side=1
			CHIN_COVER: side=2
			HIGH_COVER: side=3
	parry_lock=maxi(0,parry_lock-1)
	if side_guard!=side:
		side_guard=side
		side_age=0
		parry_armed=false
	side_age+=1
	# Travel continuously between the temples and the split chin catch.
	# Reversing the read cannot instantly activate another defense.
	var goal:=Vector2.DOWN if side==2 else (Vector2.ZERO if side==3 else Vector2(side,0))
	var pose:=Vector2(side_pose,chin_pose).move_toward(goal,1.0/SET_TICKS)
	side_pose=pose.x
	chin_pose=pose.y
	guard_set=pose.is_equal_approx(goal) and (side==0 or side_age>=SET_TICKS)
	parry_armed=E.FIRST and guard_set and side!=0 and parry_lock==0 and opening==0 and side_age<=SET_TICKS+PARRY_WINDOW

# Whether the current directional guard stops, and can parry, a punch
# arriving from this direction (see read_direction).
func covers(incoming:int) -> bool:
	return side_guard==incoming or (side_guard==3 and incoming in [0,2])

func parries(incoming:int) -> bool:
	return parry_armed and (side_guard==incoming or (side_guard==3 and incoming==2))

func recover_pressure():
	rocked = maxi(0,rocked-1)
	shock = maxf(0,shock-(0.011 if bare else 0.021))
	# Backing off lets them find their feet again.
	follow_damage=maxf(0,follow_damage-0.0022) if rocked>0 else 0.0
	block_timer=maxi(0,block_timer-1)
	if block_timer==0: block_run=0
	for i in 2:
		arm_kick[i]*=0.79
		arm_load[i]=maxf(0,arm_load[i]-(0.003 if guard else 0.014))

func stagger() -> Vector3:
	if rocked<=0: return Vector3.ZERO
	var age:=rock_total-rocked
	var amount:=smoothstep(0,13,age)*smoothstep(0,37,rocked)
	return Vector3(0.045*sin(age*0.092),-0.08-0.035*cos(age*0.16),0.101*sin(age*0.105))*amount

func step(foe, dir:Vector3, attack:int, flags:int):
	if tireless:
		gas=100
		strength=100
		arm_effort.fill(0.0)
	elif feel==ENDLESS: gas=100
	notice -= 1
	untouched+=1
	tender=maxi(0,tender-1)
	work=maxf(0,work-(WORK_BACK+0.0035*hand_speed))
	for i in 5: sore[i]=maxf(0,sore[i]-SORE_BACK)
	if untouched>MEND_WAIT and rocked==0 and hp<vital: hp=minf(vital,hp+MEND*engine)
	wound_time = maxi(0,wound_time-1)
	recover_pressure()
	if remaining>0:
		remaining -= 1
		if remaining==0: break_chain()
	evade_age += 1
	reaction_age += 1
	breath += 0.075 + (100-gas)*0.0004
	clock+=1
	step_lock=maxi(0,step_lock-1)
	grip_lock=maxi(0,grip_lock-1)
	fake=maxi(0,fake-1)
	shove=maxi(0,shove-1)
	tied=maxi(0,tied-1)
	if hop>=0:
		hop+=1
		if hop>=STEP_TIME: hop=-1
	if flags&FOOTWORK: begin_step(flags,attack)
	if flags&FEINT and tick<0 and not (tied or stun or shove or guard or roll_tick) and gas>=2:
		fake=11
		gas-=2
	if tied or shove:
		attack=-1
		flags=0
		dir=Vector3.ZERO
		clear_requests()
	catch_ticks=maxi(0,catch_ticks-1)
	# Raising guard cancels an outstanding open attack. Inputs actually
	# thrown from guard carry BLOCK in the queue so holding R1 keeps them.
	pump_ticks=maxi(0,pump_ticks-1)
	rhythm(flags)
	var covering:=bool(flags&BLOCK)
	if covering and not requests.is_empty() and not requests[0].y&BLOCK:
		clear_requests()
	if flags&BLOCK: fake=0
	show_off(flags,attack)
	load_shape(flags,attack)
	for i in 2: arm_effort[i]=maxf(0,arm_effort[i]-0.036)
	if tick<0: rush=maxf(0,rush-RUSH_REST)
	while not requests.is_empty() and requests[0].z<clock:
		requests.pop_front()
	if flags & (ROLL_LEFT|ROLL_RIGHT) and not covering and not roll_held:
		clear_requests()
	elif attack>=0 and stun<=STUN_PRESS:
		# Out of a roll the punch waits for the head to come up.
		var expiry:=clock+(BUFFER_COMBO if tick>=0 and attack!=shot() else BUFFER_TICKS)+(ROLL_TIME-roll_tick if roll_tick>0 else 0)
		requests.clear()
		requests.append(Vector3i(attack,flags & (POWER|LEAN|PLANTED_PUNCH|BLOCK),expiry))
	if tick >= 0:
		tick += 1
		if tick >= wind()+recovery():
			if not requests.is_empty():
				carry=[glove(0),glove(1)]
				carry_reach=extension()
				carry_hand=1 if kind%2 else -1
				carried=clock
			tick = -1
	var prior_low:=low
	guard = false
	low = false
	if stun > 0:
		on_toes=move_toward(on_toes,0.0,0.24)
		stun -= 1
		velocity *= 0.65
		lean *= 0.78
	else:
		if tick < 0:
			var gap:Vector3 = foe.position-position
			rotation.y = rotate_toward(rotation.y,atan2(-gap.z,gap.x),0.14)
			guard = covering
			low=guard and E.FIRST and (bool(flags&LOW_COVER) or (bool(flags&LEAN) and not flags&HIGH_COVER))
			if guard and E.FIRST and flags&GUARDED_LEAN and not flags&READ_MASK:
				var shade:float=(basis.inverse()*dir).z
				if absf(shade)>0.54: flags|=LEFT_COVER if shade<0 else RIGHT_COVER
			var from_guard:=not requests.is_empty() and bool(requests[0].y&BLOCK)
			if not catch_ticks and not requests.is_empty() and (roll_tick==0 or opening>0 or from_guard) and gas>=effort(requests[0].x,requests[0].y&POWER) and not winded():
				guard=false
				low=false
				start_attack(gap,dir,foe.tall)
			elif roll_tick==0:
				gas = minf(100,gas+(0.15 if guard else 0.31)*(0.55 if rocked else 1.0)*engine*(1.0-0.28*ribs))
		var local := basis.inverse()*dir
		var planted := defense(local,flags) or bool(flags&PLANTED_PUNCH) or (tick>=0 and bool(flags&LEAN))
		var speed := 1.25 if local.x>0.3 else (0.98 if local.x < -0.3 else 1.08)
		if rocked: speed *= 0.62
		speed *= 1.0-0.09*ribs
		if guard: speed *= (0.56 if low else 0.66) if E.FIRST else 0.78
		if tick>=0: speed *= 0.13 if power else 0.32
		elif cock_kind>=0 or taunt>0: speed *= 0.7
		# Light pressure shifts weight in place. Walking and the full
		# stride blend continuously so circling across a threshold is quiet.
		var amount:=dir.length()
		var stride_speed:=0.46*smoothstep(0.29,0.59,amount)+0.30*smoothstep(0.53,0.8,amount)+0.32*smoothstep(0.79,1.0,amount)
		on_toes=move_toward(on_toes,1.0 if not planted and tick<0 and amount>0.18 and amount<0.44 else 0.0,0.14)
		bounce+=0.236
		var desired := Vector3.ZERO if planted else dir.normalized()*stride_speed*speed*(0.63+gas*0.0037)
		velocity = velocity.move_toward(desired,0.25 if planted else (0.17 if desired.is_zero_approx() else 0.091))
	if linked and tick>=0 and tick<wind() and hop<0 and follow_distance>0:
		var portion:=smoothstep(0,wind(),tick+1)-smoothstep(0,wind(),tick)
		velocity+=basis.x*follow_distance*portion*60.0-velocity.project(basis.x)
	if hop>=0:
		var advance:=smoothstep(0,STEP_TIME,hop+1)-smoothstep(0,STEP_TIME,hop)
		velocity=hop_dir*hop_distance*advance*60.0
	var busy:=tick>=0 or cock_kind>=0
	ready_pose=move_toward(ready_pose,1.0 if busy else 0.0,0.22 if busy else 0.095)
	opening = maxi(0,opening-1)
	strength = clampf(strength + (-0.23 if guard else 0.65),0,100)
	high_pose=move_toward(high_pose,float(E.FIRST and guard and bool(flags&HIGH_COVER)),0.24)
	catch_motion=move_toward(catch_motion,0.0,0.092)
	update_side(flags)
	shell_age=shell_age+1 if guard and low==prior_low and not side_guard else 0
	if bare:
		var calm:bool=tick<0 and not guard and stun==0 and rocked==0 and roll_tick==0 and hop<0 and not tied and velocity.length()<0.14 and not evading
		still = still+1 if calm else 0
		focus = clampf(float(still-FOCUS_START)/(FOCUS_FULL-FOCUS_START),0,1)
	# A separate impulse lets a planted boxer give ground even with guard held.
	position += (velocity+impulse)/60
	impulse *= 0.81
	stride = lerpf(stride,minf(1,(velocity+impulse).length()),0.22)
	phase += stride*0.184

func reaction() -> float:
	if reaction_age>=reaction_length: return 0
	var t := float(reaction_age)/reaction_length
	return (0.29+0.71*smoothstep(0,0.19,t))*(1-smoothstep(0.19,1.0,t))

func extension() -> float:
	if tick < 0: return 0
	var w := wind()
	if tick < w:
		var t := float(tick)/w
		if jabbing(): return smoothstep(0,1,t)
		if shot() in [4,5]:
			# Sit down on the back leg before exploding up through the chin.
			return smoothstep(0.22 if power else 0.10,1,t*t)
		if shot() in [2,3]:
			# Coil on the hip first, then the whole side comes round.
			return smoothstep(0.16 if power else 0.07,1,t*lerpf(0.36,1,t))
		if not power: return smoothstep(0,1,t*lerpf(0.48,1,t))
		return smoothstep(0.18,1,t*t)
	if quick_jab(): return 1.0-smoothstep(0,4+fatigue,tick-w)
	# Falls short, hangs a moment, then has to be hauled back.
	if wild: return 1.0-smoothstep(3,maxi(6,recovery()-1),tick-w)
	var retract:int=RECOVERY[kind]+(5 if power else 0)
	if spent and not power and not deflected: retract-=6 if kind==1 else 4
	return 1.0-smoothstep(1,retract,tick-w)

# Let a missed swing carry the shoulder beyond the target, then
# rebalance over the lead leg before the boxer can attack again.
func follow_through() -> float:
	if not overextended or tick < 0: return 0
	var age := tick-wind()
	return smoothstep(3,9,age)*(1.0-smoothstep(10,RECOVERY[kind]+11,age))

func load_up() -> float:
	if tick<0: return cock*0.85
	if tick>=wind(): return 0
	var draw:=0.06 if double_jab else ((0.33 if jab_wind else 0.18) if jabbing() else (1.0 if power else 0.48))
	if shot() in [2,3,4,5]: draw+=0.23 if power else 0.31
	# The coil is deepest early: the body answers the press at once, and the
	# other corner gets to see what is coming.
	return maxf(sin(PI*pow(float(tick)/wind(),0.7))*draw*(1.0+form*0.13),cock*0.85)

func rising() -> bool:
	return kind in [4,5,10,11]

func drive_up() -> float:
	if tick<0 or body or shot() not in [4,5]: return 0.0
	return extension()*(1.12 if power else 1.0)

func arm_cover(i:int) -> float:
	return guard_pose*(1.0-0.21*maxf(0,side_pose if i==0 else -side_pose))

# Shoulders and head travel with a punch that had to reach.
func lunge() -> Vector3:
	if not wild or tick<0: return Vector3.ZERO
	return Vector3(0.045+0.5*stretch,-0.035-0.12*stretch,0.03 if kind%2 else -0.03)*flare*extension()

func foot_load() -> Vector3:
	return Vector3(0.024*cos(bounce),0.027*sin(bounce*2)-0.012,0.036*sin(bounce))*on_toes

func head() -> Vector3:
	var reach := maxf(extension(),handoff()*carry_reach)
	var shift := Vector3(0.09+0.082*reach-0.057*load_up(),1.619*tall+0.015*sin(breath)+0.018*stride*sin(phase*2),0.024*sin(breath)+0.032*stride*sin(phase))
	shift.y+=0.061*drive_up()
	shift.z+=(1 if kind%2 else -1)*(0.048+0.018*form)*load_up()
	shift.y -= (0.24 if body else 0.02)*reach + load_up()*(0.13 if rising() else 0.052)
	shift += Vector3(0.054,-0.087,0.058 if kind%2 else -0.058)*follow_through()
	shift+=hop_pose()+Vector3(0.04,-0.052,0.022)*gesture()+Vector3(0.055,-0.012,0)*taunt_pose
	return shift+foot_load()+stagger()+lean+lunge()+recoil*reaction()

func torso() -> Vector3:
	return Vector3(0,1.13*tall,0)+foot_load()*0.75+hop_pose()*0.72+stagger()*0.65+lean*0.56+lunge()*0.6+recoil*reaction()*0.44

# How far a glove swings off the straight line, by punch.
func arc(k:int,side:int,swing:float,approach:float) -> Vector3:
	match k:
		# Straight means straight. Only a punch thrown off a slip has an angle.
		0,1: return Vector3(0,slip_launch.x*0.12,slip_launch.z*0.4)*swing
		2,3:
			var path:=Vector3(-0.055*swing*approach-0.05*load_up(),swing*(0.045+0.06*form)-0.10*load_up(),side*((0.40+form*0.075)*swing*approach+0.21*load_up()))
			if tick>wind()+1 and not deflected:
				# Through the target and round, not back the way it came.
				path+=Vector3(-0.10,0.02,-side*0.30)*smoothstep(1,7,tick-wind())*extension()
			return path
		4,5:
			var path:=Vector3(-0.093, -0.27-0.05*form,side*0.058)*swing*approach
			path.y-=0.156*load_up()
			if not body and tick>wind() and not deflected:
				path.y+=0.14*smoothstep(0,4,tick-wind())*extension()
			return path
		6,7: return Vector3(0,0.045,side*0.143)*swing
		8,9: return Vector3(-0.07,0.26,side*0.17)*swing
	return Vector3(0,-0.19,side*0.25)*swing

func glove(i:int) -> Vector3:
	var side := 1 if i else -1
	# Relax the elbows beside the ribs between exchanges. The glove
	# comes up along the launch path without adding a wind-up tick.
	var relaxed:=Vector3(0.055 if i else 0.116,-0.592 if i else -0.549,side*0.231)
	var working:=Vector3(0.20 if i else 0.29,-0.194 if i else -0.246,side*0.17)
	var home:=head()/tall+relaxed.lerp(working,ready_pose)
	if tick>=0 and i!=kind%2:
		home+=Vector3(-0.065,0.047,-side*0.012)*extension()
	# The lead hand probes ahead of the cheek, rear knuckles tuck under
	# the eye. Move to a temple, close the middle, or pin the elbows low.
	var shell:=Vector3(0.151 if i else 0.216,-0.031 if i else -0.007,side*0.109)
	if block_style()==SHELL:
		shell=Vector3(0.125,-0.046,0.11) if i else Vector3(0.184,-0.292,0.054)
	elif block_style()==CROSS:
		shell=Vector3(0.173,-0.05,-0.096) if i else Vector3(0.168,-0.221,0.106)
	elif style_id==8: shell.x+=0.055*side
	shell=shell.lerp(Vector3(0.151,0.039,side*0.077),high_pose)
	var drop:=low_pose*(1.0-0.81*maxf(0,-side*rib_side))
	shell=shell.lerp(Vector3(0.165,-0.294,side*0.134),drop)
	var outside:=maxf(0.0,shield_side*side)
	shell=shell.lerp(Vector3(0.043,0.024,side*0.166),outside)
	shell=shell.lerp(Vector3(0.151,-0.107,side*0.072),chin_pose)
	var meet:=maxf(0,read_pose*side)
	shell=shell.lerp(Vector3(0.185,-0.027,side*0.082),meet*(1.0-absf(shield_side))*(1.0-low_pose))
	shell+=Vector3(0.041,0.015,side*0.017)*meet
	if i==catch_arm: shell+=Vector3(0.043,0.061,side*0.087)*sin(PI*catch_motion)
	shell += Vector3(-0.049,-0.036,side*0.041)*arm_kick[i]
	shell += Vector3(0,-0.081,side*0.042)*arm_load[i]
	shell.y-=0.066*(1.0-strength/100.0)+0.028*wounds[i]
	if rocked>0: home.y-=0.105*smoothstep(0,37,rocked)
	home = home.lerp(head()/tall+shell,arm_cover(i))*tall
	if tied: return Vector3(0.51,1.36*tall,side*0.265)
	if shove: return home.lerp(Vector3(0.70,1.33*tall,side*0.135),gesture())
	if fake and i==1: return home+Vector3(0.18,0.086,-0.06)*gesture()
	if handoff()>0: home=home.lerp(carry[i],handoff())
	if taunt_pose>0.0 and tick<0: home=home.lerp(taunt_glove(i,side),taunt_pose*(1.0-guard_pose))
	if tick<0 and cock>0.0 and i==kind%2: return home+(Vector3(-0.16 if kind in [2,3] else -0.098,-0.035,0)*load_up()+arc(kind,side,0.0,1.0))*(1.0-guard_pose)
	if tick < 0 or i != kind%2: return home
	var t := extension()
	var swing := sin(t*PI)
	var approach:=1.0 if tick<=wind() else 0.48
	var offset := Vector3(-0.098*load_up(),-0.035*load_up(),0)
	if wild: offset+=arc(root,side,swing,approach).lerp(arc(kind,side,swing,approach)*Vector3(1,0.62,1.35),flare*0.45)
	else: offset+=arc(kind,side,swing,approach)
	if wild and not spent and not deflected:
		# Carries on past the target, across and down.
		offset+=Vector3(-0.05,-0.13,-side*0.27)*smoothstep(1,9,tick-wind())*t
	if deflected:
		# Follow the catching glove away from the temple.
		var turn:=smoothstep(-2,6,tick-wind())
		offset += Vector3(-0.105*turn,0.145*turn,side*(0.145+0.08*turn))*t
	elif overextended:
		# Carry the glove across the line of the missed punch, clear of
		# the rising opponent, instead of retracing the outbound arc.
		var carry := smoothstep(3,10,tick-wind())*t
		offset += Vector3(-0.21,-0.068,-side*(0.54 if kind in [2,3] else 0.19))*carry
	if shot() in [0,1]:
		# Onto the line first: the fist leaves from beside the chin, level
		# with the shoulder, and never bends off it again.
		home=home.lerp(head()+Vector3(0.23,-0.115,side*0.125)*tall,smoothstep(0,0.28,t))
	return home.lerp(target-Vector3.RIGHT*glove_compression,t)+offset

# Hands at the sides and the chin out, waving them in, or arms wide.
func taunt_glove(i:int,side:int) -> Vector3:
	var beat:=sin(taunt*0.42)
	match taunt_kind:
		0: return Vector3(0.08,(0.93+0.02*beat)*tall,side*0.27)
		1: return Vector3(0.44+0.06*beat,(1.33+0.07*beat)*tall,-0.10) if i==0 else Vector3(0.05,0.95*tall,0.26)
	return Vector3(0.13,(1.24+0.03*beat)*tall,side*0.60)

func read_direction() -> int:
	if body: return 0
	if kind in [4,5,10,11]: return 2
	return 1 if kind in [2,8] else (-1 if kind in [3,9] else 0)

func contact(foe) -> bool:
	if spent or tick < wind()-(0 if wild else 2) or tick > wind()+3: return false
	var centre:Vector3 = foe.torso() if body else foe.head()
	var fist := to_global(glove(kind%2))
	var reach := (0.32 if body else 0.251) - (0.034 if bare else 0.0)
	var landed := fist.distance_to(foe.to_global(centre)) < reach
	if not landed: closest=minf(closest,fist.distance_to(foe.to_global(centre))-reach)
	# Compare with this same opponent standing upright at the same range.
	# A distant whiff or an already-held lean cannot earn a counter.
	if not landed and not body and foe.evading and foe.evade_age>=3 and foe.evade_age<=13:
		var allowed:bool=not foe.guard or foe.protecting()
		if allowed and fist.distance_to(foe.to_global(centre-foe.lean)) < reach:
			near_miss = true
	# They wanted this one.
	if not landed and foe.bait>0 and foe.tick<0 and fist.distance_to(foe.to_global(centre))<reach+0.42: near_miss=true
	# Only actual displacement earns a step counter. A cornered fighter
	# who fails to clear the punch, or a step from outside, gets none.
	if not landed and foe.hop>=3 and foe.hop<14 and foe.tick<0 and foe.hop_dir.dot(foe.basis.x)<0.45:
		var before:Vector3=foe.hop_origin+foe.basis*(centre-foe.hop_pose()*(0.72 if body else 1.0))
		if fist.distance_to(before)<reach: near_miss=true
	return landed

func escaped(foe) -> bool:
	if tick != wind()+3 or spent or not near_miss or foe.tick>=0 or foe.stun>0:
		return false
	if foe.guard and not foe.protecting(): return false
	overextended = true
	foe.opening = OPENING+(12 if foe.edge==Edges.BLIND else 0)
	return true

# A clean miss that went by close enough to skim. Gloves in the way, a
# timed slip and a step all save you from it.
func grazes(foe) -> bool:
	return tick==wind()+3 and not spent and not near_miss and not overextended and closest<GRAZE and not foe.guard and foe.stun==0

func graze(other):
	var damage:float=DAMAGE[other.kind]*(0.75+0.0025*other.gas)*(1.5 if other.power else 1.0)*other.power_rating*0.35
	last_damage=maxi(1,roundi(damage))
	if not bare: hurt(damage*0.054*HURT/chin,0.1)
	if not other.body: bruises[other.kind%2]=minf(1.0,bruises[other.kind%2]+damage*0.006)
	event="GRAZE"
	notice=26
	impact=0.17
	folded=other.body
	reaction_age=0
	reaction_length=9
	twist=(1.0 if other.kind%2 else -1.0)*0.13
	recoil=Vector3(-0.02,0.0,twist*0.4)*impact
	still=0
	focus=0.0

func protecting() -> bool:
	return guard and guard_pose>=0.78 and guard_set and gas>=9 and strength>=12 and (cover<=-0.8 if low else cover>=0.8)

func defended() -> bool:
	return event in ["BLOCK","PARRY","PUMP"]

func break_chain():
	chain = 0
	total = 0
	remaining = 0

func score(victim, exposed:bool):
	if victim.defended():
		break_chain()
		return
	chain += 1
	total += victim.last_damage
	remaining = CHAIN_TIME
	if focused and not body and kind!=0:
		finish = "FOCUS STRIKE"
	elif power and not body and victim.was_caught:
		finish = "CAUGHT"
	elif power and not body and kind!=0 and (victim.event=="COUNTER" or (kind in [2,3,4,5] and exposed)):
		finish = "ONE PUNCH"
	elif not grit and not body and kind!=0 and victim.event!="THROUGH GUARD" and (victim.was_caught or victim.event=="COUNTER" or (exposed and victim.impact>=0.57) or victim.impact>=1.0):
		finish="CLEAN BREAK"
	elif not grit and chain>=2 and total>=12:
		finish="TWO PIECE"
	elif chain>=3 and total>=FINISH_DAMAGE:
		finish = "COMBINATION"

	# Grit grants one recovery. Single body shots can drop an opponent
	# without scoring an immediate KO. A second fall ends the bout.
	if victim.folded and power and victim.event!="THROUGH GUARD" and (not grit or victim.ribs>=2):
		finish="BODY STOPPAGE"
	if grit and finish=="" and not body and kind!=0 and (victim.impact>=1.0 or (exposed and victim.impact>0.67)):
		finish="CLEAN BREAK"
	if grit and finish!="" and victim.drops==0:
		victim.buckled=true
		finish=""

func wide_open() -> bool:
	return not guard and stun==0 and tick<0 and lean.length()<0.1 and velocity.length()<0.28

# The first two catches of a sequence hold. Work on the same arm
# raises the odds, and even a leak loses energy against the glove.
func leak_chance(arm:int, heavy:bool) -> float:
	if block_run<2: return 0
	return clampf(0.035+arm_load[arm]*0.46+(100-strength)*0.0035+0.10*(block_run-2)+(0.14 if heavy else 0.0),0,0.88)

func exposure(kind_in:int,body_in:bool,heavy:bool) -> float:
	# Relative vulnerabilities once a guard is under pressure.
	var value:=0.0
	match block_style():
		SHELL:
			value=-0.14 if kind_in in [2,3,8,9] else (0.13 if kind_in<2 else 0.03)
			if rocked: value+=0.22
		CROSS:
			value=0.12 if body_in or heavy else -0.065
		TEXTBOOK:
			value=0.085 if kind_in==5 or (body_in and kind_in<2) else (-0.08 if kind_in==2 else 0.0)
	return value

func absorb(arm:int,heavy:bool,kind_in:int,body_in:bool,fresh:bool) -> bool:
	var odds:=leak_chance(arm,heavy)
	if not E.FIRST:
		var decay:=smoothstep(42,212,cover_age)
		if fresh:
			odds=0.0
			block_run=0
			pump_hit=true
		elif block_run>=2 or decay>0.0:
			odds=clampf(odds+decay*0.39+exposure(kind_in,body_in,heavy)+0.025*(3-base_reflex()),0.0,0.89)
	# A stunned fighter still gets the gloves up, but shots come through.
	if rocked>0: odds=clampf(odds+WEAK_GUARD,0.5,0.92)
	arm_kick[arm]=minf(1,impact+0.35)
	arm_load[arm]=minf(1,arm_load[arm]+(0.10 if fresh else 0.20+impact*0.31))
	block_timer=49
	block_run+=1
	return odds>0 and guard_roll.randf()<odds

func check_stagger(other, counter:bool, caught:bool, leaked:bool):
	var weight:float=impact*(0.56 if folded else 1.0)*(1.0 if bare else other.power_rating)
	if rocked>0:
		follow_damage+=weight*(0.6 if leaked else 1.0)
		if (not folded and not leaked and impact>=(0.91 if bare else 1.05)) or follow_damage>=(1.34 if bare else lerpf(1.1,2.3,hp/100.0)):
			if bare: other.finish="STOPPAGE"
			elif falls>=MAX_FALLS: hp=0
			else: buckled=true
		return
	# Shots during a windup, timed counters and low reserves magnify shock.
	var exposure:=1.0+(100-gas)*0.003+(100-hp)*0.002
	if counter: exposure+=0.34
	elif caught: exposure+=0.24
	if taunt_pose>0.4: exposure+=0.22
	if sore[hit_at]>=1.0: exposure+=0.14
	if other.power and not folded and (other.rising() or other.kind in [2,3,8,9]): exposure+=0.19
	shock+=weight*exposure/chin
	var limit:=1.28 if bare else lerpf(1.3,2.0,hp/100.0)
	if shock>=limit and hp>0:
		rock_total=roundi(lerpf(ROCK_SPENT,ROCK_FRESH,clampf(hp/100.0,0,1)))
		rocked=rock_total
		shock=0
		follow_damage=0
		if not bare:
			vital=hp+(vital-hp)*(1.0-STUN_BURN)
			hp=maxf(1.0,hp-STUN_TOLL)
			vital=maxf(hp,vital-STUN_TOLL*0.5)
			untouched=0

func take_hit(other):
	last_damage = 0
	was_caught = tick>=0 and tick<wind() and not spent
	still = 0
	focus = 0.0
	other.spent = true
	var blocked:bool = protecting() and low==other.body
	# The attacker's left hook arrives at the defender's right temple.
	var incoming:int=other.read_direction()
	if side_guard!=0:
		if other.body: incoming=1 if other.kind%2==0 else -1
		blocked=blocked and covers(incoming)
	var parried:=blocked and side_guard!=0 and parries(incoming) and rocked==0
	# City Gloves rewards meeting a straight or body shot with a fresh
	# two-arm block. Holding it indefinitely still stops the blow.
	if E.FIRST and blocked and side_guard==0 and incoming==0 and shell_age>=3 and shell_age<=8 and not parry_lock and not opening and rocked==0:
		parried=true
	var counter:bool = other.timed_counter or (tick>=0 and not spent and tick>wind()+3)
	var push:Vector3 = other.position.direction_to(position)
	var closing := clampf((other.velocity-velocity).dot(push),-1,1)
	var force:float = DRIVE[other.kind]*(0.75+0.0025*other.gas)*(1+0.14*closing)
	force *= (1.67 if other.power else 1.0)*(1.24 if counter else 1.0)
	force*=(1.0-other.strain*0.32)*other.snap
	if other.shot() in [4,5] and not other.body: force*=1.12
	if other.step_shot>0: force*=1.09
	if other.rocked>0: force*=WEAK_HIT
	var own:float=other.hit*Edges.taken(self,other)
	force*=(1.0+0.17*other.charge)*(1.05 if other.talent() else 1.0)*own
	# Off balance and at full stretch. Now and then it is the one that hurts.
	if other.wild: force*=0.62+0.38*other.fortune+(0.2 if other.fortune>0.9 else 0.0)
	impact = clampf(force,0.17,1.32)
	var leaked:=false
	var fresh:=blocked and pump_ready()
	if blocked and not parried:
		leaked=absorb(1-other.kind%2,other.power,other.kind,other.body,fresh)
		if leaked:
			blocked=false
			strength=maxf(0,strength-8)
			impact*=0.88 if rocked>0 else 0.72
	if not blocked or parried:
		block_run=0
		block_timer=0
	var side:float = 1.0 if other.kind%2 else -1.0
	var hook:bool = other.shot() in [2,3]
	var upper:bool = other.rising()
	launch_lift = 1.19 if upper and not other.body else (0.12 if not other.body else -0.34)
	folded = other.body and not blocked
	notice = 26
	event = "BLOCK" if blocked else ("COUNTER" if counter else ("WILD SHOT" if other.wild else ("BODY" if folded else "HIT")))
	reaction_age = 0
	# Arrest extension on the outside of the actual gloves, including
	# when the fighters have stepped closer since the punch began.
	other.glove_compression = 0.024
	if blocked:
		var shield := to_global(glove(1-other.kind%2))
		if abs(side_guard)==1: shield=to_global(glove(1 if side_guard>0 else 0))
		var stop:float = maxf(0.30,other.to_local(shield).x-(0.098 if bare else 0.126))
		other.glove_compression = maxf(0,other.target.x-stop)
	velocity *= 0.22
	if blocked:
		if parried:
			event="PARRY"
			catch_arm=1-other.kind%2
			catch_motion=1.0
			parry_armed=false
			parry_lock=23
			caught_upper=incoming==2
			catch_ticks=RESET_TICKS+1
			opening=OPENING
			other.overextended=true
			other.deflected=true
			other.clear_requests()
			clear_requests()
		if fresh:
			event="PUMP"
			catch_arm=1-other.kind%2
			catch_motion=0.85
		elif not bare:
			# What comes through the gloves heals. More of it does on shaky legs.
			hurt(minf(maxf(0.0,hp-1.0),(1.9 if rocked>0 else 0.35)*impact),0.0)
		# Blocking costs no stamina. The arms still get heavy: see strength.
		strength = maxf(0,strength-(4 if parried or fresh else 10+9*impact)*(1.6 if rocked>0 else 1.0))
		if bare and other.power and not parried and not fresh:
			var arm:int=1-other.kind%2
			if abs(side_guard)==1: arm=1 if side_guard>0 else 0
			if wounds[arm]<2:
				wounds[arm]+=1
				wound_note="LEFT ARM HURT" if arm==0 else "RIGHT ARM HURT"
				wound_time=90
		impact *= 0.17 if fresh else 0.28
		reaction_length = 10
		twist = 0
		recoil = Vector3(-0.16,0,0)*impact
	else:
		var damage:float = DAMAGE[other.kind]*(0.75+0.0025*other.gas)*(1.65 if other.power else 1.0)*(1.3 if counter else 1.0)*other.power_rating
		if other.bare: damage*=1.0-0.2*other.wounds[other.kind%2]
		damage*=(1.0-other.strain*0.32)*other.snap
		if other.step_shot>0: damage*=1.10
		if other.rocked>0: damage*=WEAK_HIT
		if other.wild: damage*=0.7+0.3*other.fortune
		damage*=(1.0+0.17*other.charge)*(1.05 if other.talent() else 1.0)*own
		if leaked:
			event="THROUGH GUARD"
			damage*=0.85 if rocked>0 else 0.66
		hit_at=spot_of(other)
		hit_way=(other.shot()>>1)%3
		hit_mix=(clock*5+other.sequence*3+int(impact*50))%3
		if wear_down(hit_at,damage):
			damage*=1.22
			impact=minf(1.4,impact*1.1)
			tender=maxi(tender,34)
		last_damage = roundi(damage)
		if not bare:
			# Accumulated wear is separate from the short-lived shock of a clean hit.
			hurt(damage*(0.043 if folded else 0.054)*HURT/chin)
		# Landing clean gives a little breath back, so accuracy beats volume.
		other.gas=minf(100,other.gas+other.effort(other.shot(),other.power)*0.35)
		if not folded:
			var cheek:int = other.kind%2
			bruises[cheek] = minf(1.0,bruises[cheek]+damage*(0.073 if grit else (0.052 if bare else 0.009)))
			if (grit and impact>0.43) or bruises[cheek]>0.75: bleeding = true
		if folded: gas = maxf(0,gas-damage)
		if bare and folded and other.power and ribs<2:
			ribs+=1
			wound_note="RIBS HURT"
			wound_time=90
		check_stagger(other,counter,tick>=0 and tick<wind(),leaked)
		# An empty bar is a knockdown too, until the legs have gone for good.
		if not bare and hp<=0 and falls<MAX_FALLS: buckled=true
		if buckled:
			hp=maxf(hp,1.0)
			vital=maxf(vital,hp)
		# Some walk through a jab with their own punch still on its way.
		if not Edges.walks_through(self,other):
			clear_requests()
			interrupt_motion()
			taunt=0
			bait=0
			stun = 4+roundi(impact*10) + (5 if other.timed_counter else 0)
			opening = 0
			roll_tick = 0
			evading = false
			evade_age = 100
			tick = -1
			guard = false
		reaction_length = 11+roundi(impact*11)
		twist = side*impact*(0.80 if hook else 0.13)
		recoil = Vector3(-0.19,0.151 if upper else 0.026,side*(0.225 if hook else 0.03))*impact
		if folded: recoil = Vector3(0.092,-0.238,side*0.034)*impact
	# Hooks rotate the shoulders, straights carry through, body blows buckle the knees.
	var lateral := push.cross(Vector3.UP)*(-side*0.41 if hook else 0.0)
	var travel := 0.58 if folded else (0.81 if hook or upper else 1.0)
	impulse = (push*travel+lateral)*impact*3.72
	if heavy():
		# The whole body goes with a heavy one.
		recoil*=1.35
		twist*=1.2
		reaction_length+=6
		if stun>0: stun+=3
		impulse*=1.16
	Edges.landed(self,other,blocked,float(last_damage))

# The last hit taken was a big one.
func heavy() -> bool:
	return impact>=0.82 and not defended()

func settle():
	reaction_age += 1
	if tick>=0:
		tick+=1
		if tick>=wind()+recovery(): tick=-1
	position+=impulse/60
	impulse*=0.81
	velocity=Vector3.ZERO
	stride*=0.81

func reset_state():
	# Everything, so that both sides of an online match start the same.
	cock=0.0
	cock_kind=-1
	cock_age=0
	heat=0.0
	edge_age=0
	edge_long=0.0
	edge_last=-1
	lit=false
	hit=1.0
	fast=0
	charge=0.0
	ahead=0
	taunt=0
	taunt_kind=0
	taunt_held=false
	taunt_pose=0.0
	bait=0
	work=0.0
	sore=[0.0,0.0,0.0,0.0,0.0]
	hit_at=0
	hit_way=0
	hit_mix=0
	tender=0
	kind=0
	target=Vector3.ZERO
	recoil=Vector3.ZERO
	twist=0.0
	reaction_length=1
	release_ticks=12
	pump_ticks=0
	cover_age=0
	pump_hit=false
	on_toes=0
	bounce=0
	shield_side=0
	rib_side=0
	slip_launch=Vector3.ZERO
	last_line=0
	vital=100
	untouched=0
	wild=false
	root=-1
	flare=0
	stretch=0
	fortune=0
	closest=9.0
	drops=0
	falls=0
	down_age=0
	got_up=0
	rise=0
	tip=Vector2.ZERO
	tip_speed=Vector2.ZERO
	luck=0
	out_cold=false
	cheer=0
	knee=0
	buckled=false
	read_pose=0
	high_pose=0
	low_pose=0
	shell_age=0
	catch_arm=-1
	catch_motion=0
	auto_cover=false
	catch_ticks=0
	glove_compression=0
	interrupt_motion()
	wounds=[0,0]
	ribs=0
	still=0
	focus=0.0
	focused=false
	was_caught=false
	wound_note=""
	wound_time=0
	step_lock=0
	grip_lock=0
	cover_body=0
	break_chain()
	finish=""
	down=0
	last_damage=0
	bruises=[0.0,0.0]
	bleeding=false
	hp=100
	gas=100
	strength=100
	tick=-1
	stun=0
	rocked=0
	rock_total=ROCK_FRESH
	shock=0
	follow_damage=0
	arm_load.fill(0.0)
	arm_kick.fill(0.0)
	block_run=0
	block_timer=0
	notice=0
	event=""
	clear_requests()
	clock=0
	double_jab=false
	last_jab=-100
	linked=false
	carry=[Vector3.ZERO,Vector3.ZERO]
	carried=-1
	carry_reach=0.0
	carry_hand=0
	chained=false
	snap=1.0
	follow_distance=0
	sequence=0
	form=0
	ready_pose=0.0
	arm_effort.fill(0.0)
	strain=0
	rush=0.0
	last_hand=-1
	drag=0
	guard=false
	lean=Vector3.ZERO
	velocity=Vector3.ZERO
	impulse=Vector3.ZERO
	launch_lift=0
	stride=0
	breath=0
	phase=0
	impact=0
	reaction_age=100
	folded=false
	guard_pose=0
	side_guard=0
	side_pose=0
	chin_pose=0
	caught_upper=false
	guard_set=true
	side_age=0
	parry_lock=0
	parry_armed=false
	low=false
	cover=0
	roll_tick=0
	roll_held=false
	evade_age=100
	evading=false
	near_miss=false
	opening=0
	timed_counter=false
	overextended=false
	deflected=false
	spent=false
	fatigue=0
	power=false
	body=false
