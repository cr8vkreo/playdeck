extends RefCounted
# Positions are defined in the opponent's view. Both players face the canal.
const BANKS := ["RELAY", "HOTEL", "DOCKS"]
const LENGTH := 60.0
const WIN := 3
const REST := 2.15
const LOCK := 0.42
const LIMIT := Vector2(28.5, 10.4)
const CENTER := Vector2(0, 12.5)

static func point(n: int) -> Vector2:
	var block := int((n % 9) / 3)
	return CENTER + Vector2((block-1)*19.0 + (n%3-1)*5.35, (1-int(n/9))*4.95 + [0.0,1.2,-0.8][block])

static func move_from(n: int, way: int) -> int:
	var row := int(n/9)
	var col := n%9
	match way:
		1: col = maxi(0, col-1)
		2: col = mini(8, col+1)
		3: row = maxi(0, row-1)
		4: row = mini(2, row+1)
	return row*9+col

static func callout(slot: int) -> String:
	return "%s   %d%s" % [BANKS[int(slot%9/3)],3-int(slot/9),["A","B","C"][slot%3]]

static func near(p: Vector2, n: int, factor := 1.0) -> bool:
	return n >= 0 and ((p-point(n))/Vector2(0.68,1.01)).length() <= factor

static func unit(slot: int) -> Dictionary:
	return {slot=slot,old=slot,move=0.0,duration=0.0,scope=0.0,held=false,cool=0.0,armed=false,
		charge=true,echo=-1,life=0.0,lock=0.0,reads=0,seen=false,age=0.0,flash=0.0,trace=CENTER,
		shots=0,aim=CENTER,breath=3.0,steady=false,winded=false,exposed=0.0}

var players: Array = []
var score := [0,0]
var round_no := 0
var phase := "idle"
var clock := 0.0
var winner := -1
var reason := ""
var serial := 0
var history: Array = []
var rng := RandomNumberGenerator.new()
var bot_timer := 0.0
var bot_camp := 0.0
var bot_decision := 0.0
var bot_goal := 0

func start(seed_value: int):
	rng.seed = seed_value
	score = [0,0]
	round_no = 0
	serial = 0
	new_round()

func new_round():
	round_no += 1
	history.clear()
	players = [unit(rng.randi_range(0,26)),unit(rng.randi_range(0,26))]
	phase = "prep"
	reason = ""
	winner = -1
	clock = 3.0
	bot_timer = rng.randf_range(2.0,4.0)
	bot_camp = rng.randf_range(6.0,10.0)
	bot_decision = 0.0
	bot_goal = rng.randi_range(0,26)

func finish(who: int, why: String):
	if phase != "hunt": return
	winner = who
	if who >= 0: score[who] += 1
	phase = "end" if score.max() >= WIN else "break"
	clock = 3.6
	reason = why

func exposed(i: int) -> int:
	var p: Dictionary = players[i]
	return p.slot if p.move <= 0.0 else -1

func command(i: int, aim: Vector2, zoom: bool, steady: bool, direction: int, decoy: bool, shot: bool, frame := -1):
	if phase not in ["hunt","prep"] or not aim.is_finite(): return
	var p: Dictionary = players[i]
	var q: Dictionary = players[1-i]
	p.aim = aim.clamp(CENTER-LIMIT,CENTER+LIMIT)
	if decoy and p.charge and p.move <= 0.0: p.armed = not p.armed
	var dest := move_from(p.slot,direction)
	if dest != p.slot and p.move <= 0.0 and p.age >= 0.65:
		if p.armed and p.charge:
			p.charge = false
			p.armed = false
			p.echo = p.slot
			p.life = 6.0
		p.old = p.slot
		p.slot = dest
		p.duration = 1.35 if int(p.old%9/3) != int(dest%9/3) else 0.84
		p.move = p.duration
		p.scope = 0.0
		p.lock = 0.0
		p.age = 0.0
		p.exposed = 0.0
	p.held = zoom and p.move <= 0.0
	p.steady = steady and p.held and not p.winded and p.breath > 0
	if not shot or phase != "hunt" or p.move > 0.0 or p.cool > 0.0 or not p.held or p.scope < 0.13: return
	p.shots += 1
	p.cool = REST
	p.flash = 0.65
	p.trace = p.aim
	p.exposed = 2.1
	var target := exposed(1-i)
	# Reconcile a client's shot against the recent state actually sent to it.
	if frame >= 0:
		for h in history:
			if h.seq == frame:
				target = h.slots[1-i]
				break
	if near(p.aim,target): finish(i,"CLEAN HIT")
	elif q.life > 0.0 and near(p.aim,q.echo,1.25):
		q.life = 0.0
		p.exposed = 3.8

func ai(dt: float):
	var p: Dictionary = players[1]
	var q: Dictionary = players[0]
	bot_timer -= dt
	bot_camp -= dt
	if bot_camp <= 0:
		var direction := rng.randi_range(1,4)
		if move_from(p.slot,direction) == p.slot: direction = 2 if p.slot%9 == 0 else 1
		command(1,p.aim,false,false,direction,p.charge and not p.armed,false)
		bot_camp = rng.randf_range(6.0,12.0)
		bot_decision = 0.0
		return
	if bot_timer <= 0.0:
		var finds: bool = q.exposed > 0 or q.age > 8.0 or clock < 12.0 or rng.randf() < 0.28
		bot_goal = q.slot if finds and q.move <= 0 else rng.randi_range(0,26)
		if q.life > 0.0 and rng.randf() < 0.8: bot_goal = q.echo
		bot_timer = rng.randf_range(2.6,4.6)
		bot_decision = 0.0
	var a: Vector2 = p.aim.move_toward(point(bot_goal),dt*16.0)
	var on: bool = (bot_goal == exposed(0) or (q.life > 0.0 and q.echo == bot_goal)) and near(a,bot_goal)
	bot_decision = bot_decision+dt if on and p.move <= 0.0 else 0.0
	var fire: bool = bot_decision > (1.35 if clock > 12.0 else 0.88) and p.cool <= 0.0
	if fire:
		a += Vector2(rng.randf_range(-0.8,0.8),rng.randf_range(-0.65,0.65))
		bot_decision = 0.0
		bot_timer = 0.0
	command(1,a,true,false,0,false,fire)

func step(dt: float, vs_bot: bool):
	if phase in ["idle","end"]: return
	clock -= dt
	if phase == "break":
		if clock <= 0.0: new_round()
		return
	if phase == "prep" and clock <= 0:
		history.clear()
		phase = "hunt"
		clock = LENGTH
	if phase == "hunt" and vs_bot: ai(dt)
	if phase == "break" or phase == "end": return
	for i in 2:
		var p: Dictionary = players[i]
		var q: Dictionary = players[1-i]
		p.move = maxf(0.0,p.move-dt)
		p.cool = maxf(0.0,p.cool-dt)
		p.life = maxf(0.0,p.life-dt)
		p.flash = maxf(0.0,p.flash-dt)
		p.exposed = maxf(0.0,p.exposed-dt)
		p.scope = p.scope+dt if p.held else 0.0
		p.breath = clampf(p.breath + (-1.0 if p.steady else 0.55)*dt,0.0,3.0)
		if p.breath <= 0: p.winded = true
		if p.breath >= 1.4: p.winded = false
		if p.move <= 0.0: p.age += dt
		if phase != "hunt": continue
		if p.scope > 0.8 and fmod(p.scope-0.8,2.6)<0.37: p.exposed = maxf(p.exposed,0.19)
		if (p.age > 9.0 or clock <= 12.0) and fmod(clock,2.0)<0.5: p.exposed = maxf(p.exposed,0.3)
		if q.move > 0.0: p.seen = false
		if not p.seen and p.held and near(p.aim,exposed(1-i),1.6):
			p.lock += dt
			if p.lock >= LOCK:
				p.reads += 1
				p.seen = true
		else: p.lock = 0.0
	if clock <= 0.0:
		var diff: int = players[0].reads-players[1].reads
		finish(-1 if diff == 0 else (0 if diff > 0 else 1),"EVEN READS" if diff == 0 else "MORE SIGHTINGS")

func snapshot(i: int) -> Dictionary:
	var p: Dictionary = players[i]
	var q: Dictionary = players[1-i]
	var visible := exposed(1-i) if phase != "prep" else -1
	var echo: int = q.echo if q.life > 0.0 and phase != "prep" else -1
	return {k="view",r=round_no,s=serial,phase=phase,t=snappedf(clock,0.01),why=reason,
		result=0 if winner < 0 else (1 if winner == i else -1),
		wins=score[i],loss=score[1-i],slot=p.slot,old=p.old,travel=p.move/p.duration if p.move>0 else 0.0,
		cool=p.cool,armed=p.armed,charge=p.charge,breath=p.breath,tired=p.winded,
		light=p.exposed,reads=p.reads,other=q.reads,lock=p.lock,seen=p.seen,
		foe=visible,flare=q.exposed if visible>=0 else 0.0,echo=echo,
		fake=echo>=0 and fmod(q.life,2.6)<0.57,enemy_shots=q.shots,shots=p.shots,
		flash=q.flash,tx=q.trace.x,ty=q.trace.y}

func record():
	serial += 1
	history.append({seq=serial,slots=[exposed(0),exposed(1)]})
	if history.size()>5: history.pop_front()
