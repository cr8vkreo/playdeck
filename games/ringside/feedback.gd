extends Node3D

# Precompute short original sounds. All playback and effects are local.
var clips := {}
var voices := []
var channel := 0
var spray := []
var blood := StandardMaterial3D.new()
var spray_index := 0
var rng := RandomNumberGenerator.new()
var jolt := Vector3.ZERO
var kick := 0.0
var roll := 0.0
var enabled := true
# Crowd reaction. Excitement drives the looping murmur, the spectators'
# bounce and the photo flashes in fans.gdshader.
const CALM := 0.12
var excitement := CALM
var flash := 0.0
# Background music: an original lo-fi hip-hop loop (sfx/music.ogg).
var music := AudioStreamPlayer.new()
var bells := 0
var bell_wait := 0

# Impact bursts at the point of contact, pooled.
var bursts:=[]
var focus_ready:=[false,false]
var burst_index:=0

func make_bursts():
	for i in 4:
		var m:=MeshInstance3D.new()
		var quad:=QuadMesh.new()
		quad.size=Vector2.ONE
		m.mesh=quad
		var mat:=ShaderMaterial.new()
		mat.shader=preload("burst.gdshader")
		m.material_override=mat
		m.visible=false
		add_child(m)
		bursts.append([m,0,0.0,0.0])

func burst(at:Vector3,force:float,blocked:bool):
	var b=bursts[burst_index]
	burst_index=(burst_index+1)%bursts.size()
	b[0].position=at
	b[1]=7 if blocked else 9
	b[2]=force
	b[3]=0.24+0.3*force if not blocked else 0.18
	var mat:ShaderMaterial=b[0].material_override
	mat.set_shader_parameter("tint",Vector3(0.55,0.75,1.0) if blocked else Vector3(1.0,0.86,0.62))
	mat.set_shader_parameter("spin",rng.randf()*TAU)
	b[0].visible=true

# Everything here leaves through one bus: a big hit pushes the rest back for a
# moment, as on television, and nothing ever distorts.
const BUS:="Ringside"
static func bus():
	if AudioServer.get_bus_index(BUS)>=0: return
	AudioServer.add_bus()
	var n:=AudioServer.bus_count-1
	AudioServer.set_bus_name(n,BUS)
	var press:=AudioEffectCompressor.new()
	press.threshold=-14.0
	press.ratio=2.5
	press.attack_us=3000.0
	press.release_ms=140.0
	press.gain=2.0
	AudioServer.add_bus_effect(n,press)
	var limit:=AudioEffectHardLimiter.new()
	limit.ceiling_db=-0.8
	AudioServer.add_bus_effect(n,limit)

func _ready():
	make_bursts()
	bus()
	rng.seed = 364
	for sound in ["guard","body","snap","heavy","air","shoe","pulse"]:
		clips[sound] = synth(sound)
	clips["bell"] = synth_bell()
	clips["clank"] = synth_clank()
	for sound in ["smack","thump","focus","tick","pick"]:
		clips[sound] = synth_extra(sound)
	load_recorded()
	# No crowd murmur: the arena is quiet apart from the fight and the music.
	var path:="res://sfx/music.ogg"
	var beat=AudioStreamOggVorbis.load_from_file(path) if FileAccess.file_exists(path) else null
	if not beat and ResourceLoader.exists(path): beat=load(path)
	if beat:
		beat.loop=true
		music.stream=beat
	music.volume_db=-15
	music.bus=BUS
	speaker.bus=BUS
	add_child(music)
	add_child(speaker)
	set_music.call_deferred(true)
	for i in 10:
		var v := AudioStreamPlayer.new()
		v.bus=BUS
		add_child(v)
		voices.append(v)
	var mesh := BoxMesh.new()
	var white := StandardMaterial3D.new()
	white.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	white.albedo_color = Color("deedff")
	mesh.material = white
	blood.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	blood.albedo_color=Color("ca142a")
	for i in 90:
		var m := MeshInstance3D.new()
		m.mesh = mesh
		add_child(m)
		m.hide()
		spray.append([m, Vector3.ZERO, 0, 1.0])

func synth(sound:String) -> AudioStreamWAV:
	var rate := 24000
	var data := PackedByteArray()
	var samples := int(rate*(0.165 if sound in ["air","shoe"] else 0.33))
	data.resize(samples*2)
	var low := 0.0
	var slow := 0.0
	var base:float = {"body":70,"guard":138,"snap":108,"heavy":78,"air":0,"shoe":0,"pulse":0}[sound]
	var crack:float = {"body":0.28,"guard":0.54,"snap":0.87,"heavy":0.69,"air":0,"shoe":0,"pulse":0}[sound]
	for i in range(samples):
		var t := float(i)/rate
		var noise := rng.randf_range(-1,1)
		low += (noise-low)*0.38
		slow += (low-slow)*0.095
		var value:float
		if sound=="pulse":
			value=sin(TAU*(54*t+0.23*(1-exp(-36*t))))*exp(-t*17)*smoothstep(0,0.011,t)
		elif base==0:
			value = (low-slow)*sin(PI*minf(1,t*6))*exp(-t*7)
			if sound=="shoe": value = (noise-low)*exp(-t*36)
		else:
			var tone := sin(TAU*base*(t+0.011*(1-exp(-t*81))))
			value = tone*0.62*exp(-t*(base*0.18+6))
			value += slow*2.4*exp(-t*17)+low*0.92*exp(-t*44)
			value += crack*(noise-low)*exp(-t*124)
			value += (low-slow)*0.14*exp(-t*10)
		data.encode_s16(i*2,int(29500*tanh(value*1.52)*minf(1,t*2400)*minf(1,(samples-i)/260.0)))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.data = data
	return wav

# Extra layers. smack: bare skin on skin, bright and short. thump: a sub
# drop under heavy shots. focus: a rising metallic shimmer when a bare
# knuckle fighter is set. tick and pick: menu cursor and confirm.
func synth_extra(sound:String) -> AudioStreamWAV:
	var rate := 24000
	var seconds:float={"smack":0.16,"thump":0.42,"focus":0.7,"tick":0.05,"pick":0.22}[sound]
	var samples := int(rate*seconds)
	var data := PackedByteArray()
	data.resize(samples*2)
	var low := 0.0
	var band := 0.0
	for i in samples:
		var t := float(i)/rate
		var noise := rng.randf_range(-1,1)
		low += (noise-low)*0.55
		band += ((noise-low)-band)*0.35
		var value := 0.0
		match sound:
			"smack":
				value = band*2.2*exp(-t*70)+(noise-low)*0.9*exp(-t*190)
				value += sin(TAU*180*t)*0.35*exp(-t*40)
			"thump":
				var f := 46.0+60.0*exp(-t*22)
				value = sin(TAU*f*t)*exp(-t*7.5)*smoothstep(0,0.004,t)*1.3
			"focus":
				var rise := 520.0+380.0*smoothstep(0,0.45,t)
				value = (sin(TAU*rise*t)+0.5*sin(TAU*rise*2.01*t)+0.25*sin(TAU*rise*3.03*t))*0.45
				value *= smoothstep(0,0.08,t)*exp(-maxf(0,t-0.3)*6)
			"tick":
				value = sin(TAU*1850*t)*exp(-t*160)*0.8+band*0.4*exp(-t*300)
			"pick":
				value = (sin(TAU*660*t)*exp(-t*18)+sin(TAU*990*t)*exp(-maxf(0,t-0.06)*16)*float(t>0.06))*0.55
		data.encode_s16(i*2,int(27000*tanh(value)*minf(1,(samples-i)/180.0)))
	return wave(data,rate)

# Recorded impacts and whooshes (CC0, see sfx/LICENSE-SOUNDS.txt). A raw
# .ogg loads from inside a launcher package; an exported standalone build
# only has the imported copy, so fall back to load(). Missing files keep
# the synthesised sound under the same name.
const RECORDED := {"swish":"swish","tap":"tap","pick_rec":"pick"}
# These have several takes, and the same one never comes twice in a row. Each is
# a finished sound: skin, bone, weight and room in one, see tools/sound/mix.py.
const TAKES := {"jab":6,"cross":6,"heavy":6,"body":6,"guard":6,"light":4,"ko":3,"drop":4,"step":8,"squeak":4,"swing":5,"breath":6}
const Voices = preload("voices.gd")
var takes := {}            # key -> streams
var last := {}             # key -> the take played last

func recorded(file:String):
	var path:="res://sfx/"+file+".ogg"
	var stream=AudioStreamOggVorbis.load_from_file(path) if FileAccess.file_exists(path) else null
	if not stream and ResourceLoader.exists(path): stream=load(path)
	return stream

func load_recorded():
	for key in RECORDED:
		var stream=recorded(RECORDED[key])
		if stream: clips[key]=stream
	for key in TAKES:
		var all:=[]
		for i in TAKES[key]:
			var stream=recorded(key+str(i+1))
			if stream: all.append(stream)
		if not all.is_empty(): takes[key]=all
	for i in 2:
		var m:=AudioStreamPlayer.new()
		m.bus=BUS
		add_child(m)
		mouths.append(m)

# ---- What a fighter lets out -------------------------------------------------
# One mouth each: words go over grunts, and nobody grunts through a sentence.
var mouths:=[]
var talking:=[0,0]         # ticks left of a sentence
var hush:=[0,0]            # ticks before the next grunt
var taunting:=[0,0]
var later:=[]              # [ticks, corner, line]
var spoken:={}             # file -> stream, loaded the first time

func corner(f) -> int:
	return 0 if f==get_parent().a else 1

func utter(who:int,file:String,volume:float,pitch:float) -> bool:
	if silenced or DisplayServer.get_name()=="headless": return false
	if not spoken.has(file): spoken[file]=recorded("voice/"+file)
	if not spoken[file]: return false
	mouths[who].stream=spoken[file]
	mouths[who].volume_db=volume
	mouths[who].pitch_scale=pitch
	mouths[who].play()
	return true

# sort: "e" effort, "h" hurt, "d" going down.
func cry(f,sort:String,volume:float,pause:=34):
	if silenced: return
	var who:=corner(f)
	if sort!="d" and (hush[who]>0 or talking[who]>0): return
	var voice:Dictionary=Voices.of(get_parent().who[who])
	var many:int=Voices.TAKES[sort]
	var key:String=voice.cry+sort
	var n:int=rng.randi()%many
	if n==last.get(key,-1): n=(n+1)%many
	last[key]=n
	hush[who]=pause
	talking[who]=0
	utter(who,"%s_%s%d"%[voice.cry,sort,n+1],volume,voice.pitch*rng.randf_range(0.96,1.05))

func speak(who:int,line:String,volume:=-3.0):
	var voice:Dictionary=Voices.of(get_parent().who[who])
	if utter(who,voice.words+"_"+line,volume,1.0): talking[who]=int(mouths[who].stream.get_length()*60)+10

# An arm going out: cloth and air, a sharp breath, a grunt behind the big ones.
func throw(f):
	if silenced: return
	var big:bool=f.power or f.kind>=2
	play_clip("swing",-13 if f.power else (-17 if big else -21),0.86 if f.power else (1.0 if big else 1.2))
	if get_parent().who[corner(f)]!=15: play_clip("breath",-14 if f.power else -19,0.9 if f.power else 1.0)
	if f.power or big and rng.randf()<0.3: cry(f,"e",-8 if f.power else -12)

func step(f,speed:float):
	if silenced: return
	var machine:bool=get_parent().who[corner(f)]==15
	play_clip("step",clampf(-19+speed*3.2,-19,-11)+(4 if machine else 0),0.72 if machine else 1.0)
	if not machine and speed>1.0 and rng.randf()<0.10: play_clip("squeak",-23,rng.randf_range(0.9,1.15))

func voices_advance():
	var scene=get_parent()
	for i in 2:
		hush[i]=maxi(0,hush[i]-1)
		talking[i]=maxi(0,talking[i]-1)
		var f=[scene.a,scene.b][i]
		if f.taunt>0 and taunting[i]==0 and scene.active: speak(i,"t%d"%clampi(f.taunt_kind,0,2))
		taunting[i]=f.taunt
	for l in later.duplicate():
		l[0]-=1
		if l[0]>0: continue
		later.erase(l)
		if not scene.menu.visible: speak(l[1],l[2],-2.0)

# The ring announcer. One line at a time; the music makes room for it.
var speaker:=AudioStreamPlayer.new()
func say(line:String):
	if silenced or DisplayServer.get_name()=="headless": return
	var stream=recorded("voice/"+line)
	if not stream: return
	speaker.stream=stream
	speaker.volume_db=-2
	speaker.play()

func has_clip(key:String) -> bool:
	return clips.has(key) or takes.has(key)

# A struck ring bell: inharmonic partials with separate decay rates.
func synth_bell() -> AudioStreamWAV:
	var rate := 22050
	var samples := int(rate*1.5)
	var data := PackedByteArray()
	data.resize(samples*2)
	var ratios := [1.0,2.0,2.76,5.4,8.93]
	var gains := [1.0,0.45,0.6,0.22,0.1]
	for i in samples:
		var t := float(i)/rate
		var value := 0.0
		for p in ratios.size():
			value += gains[p]*sin(TAU*760.0*ratios[p]*t)*exp(-t*(2.2+p*2.6))
		value += rng.randf_range(-1,1)*exp(-t*260)*0.6
		data.encode_s16(i*2,int(21000*tanh(value*0.7)*minf(1,(samples-i)/400.0)))
	return wave(data,rate)

func wave(data:PackedByteArray,rate:int) -> AudioStreamWAV:
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.data = data
	return wav

# A dented steel panel, for the robot.
func synth_clank() -> AudioStreamWAV:
	var rate := 22050
	var samples := int(rate*0.42)
	var data := PackedByteArray()
	data.resize(samples*2)
	for i in samples:
		var t := float(i)/rate
		var value := 0.0
		for p in 5:
			value += [0.8,0.7,0.5,0.35,0.25][p]*sin(TAU*[212.0,547.0,911.0,1630.0,2470.0][p]*t)*exp(-t*(9.0+p*7.0))
		value += rng.randf_range(-1,1)*exp(-t*130)*0.8
		data.encode_s16(i*2,int(20000*tanh(value*0.8)*minf(1,(samples-i)/300.0)))
	return wave(data,rate)

# Rings the bell count times, about a third of a second apart.
func bell(count:int):
	bells = count
	bell_wait = 0

var silenced:=false

func shutdown():
	silenced=true
	music.stop()
	music.stream=null
	speaker.stop()
	speaker.stream=null
	for m in mouths:
		m.stop()
		m.stream=null
	spoken={}
	later=[]
	for voice in voices:
		voice.stop()
		voice.stream=null

func set_music(on:bool):
	if silenced: return
	if DisplayServer.get_name()=="headless" or music.stream==null: return
	if on and get_parent().circuit.music:
		if not music.playing: music.play()
	else: music.stop()

func cheer(amount:float):
	excitement = minf(1,excitement+amount)
	# Excitement still drives the crowd's bounce and photo flashes; no roar.

func play_clip(key,volume,pitch):
	if silenced: return
	if DisplayServer.get_name()=="headless": return
	var player = voices[channel]
	channel = (channel+1)%voices.size()
	if takes.has(key):
		var n:int=rng.randi()%takes[key].size()
		if n==last.get(key,-1): n=(n+1)%takes[key].size()
		last[key]=n
		player.stream=takes[key][n]
	else: player.stream = clips[key]
	player.volume_db = volume
	player.pitch_scale = pitch*rng.randf_range(0.94,1.055)
	player.play()

var weight:=0.0            # how hard the camera leans in on a heavy hit

func clear():
	for v in voices: v.stop()
	for m in mouths: m.stop()
	talking=[0,0]
	hush=[0,0]
	later=[]
	for b in bursts:
		b[1]=0
		b[0].visible=false
	for d in spray:
		d[2]=0
		d[0].hide()
	for s in spots: s.hide()
	speaker.stop()
	jolt=Vector3.ZERO
	kick=0
	weight=0
	roll=0
	excitement=CALM
	flash=0
	bells=0

# A glove skimming past: mostly air, a little leather.
func graze(attacker,victim):
	burst(attacker.to_global(attacker.glove(attacker.kind%2)),0.2,true)
	play_clip("swing",-13,1.25)
	play_clip("light",-13,1.1)

func strike(attacker,victim,pads,slot):
	var force:float = victim.impact
	var push:Vector3 = attacker.position.direction_to(victim.position)
	var blocked:bool = victim.defended()
	burst(attacker.to_global(attacker.glove(attacker.kind%2)),minf(1.0,force),blocked)
	# One full sound for each hit, chosen by the punch and how well it landed.
	var sound:="jab" if attacker.kind==0 and force<0.6 else "cross"
	if force>0.66 or force>0.52 and attacker.kind>=2: sound="heavy"
	if victim.folded: sound="body"
	if blocked: sound="guard"
	play_clip(sound,(-9 if blocked else -6)+minf(1,force)*6,1.06-force*0.12)
	# Without gloves there is more skin in it.
	if attacker.bare and not blocked: play_clip("light",-8+force*5,0.9)
	if not blocked:
		if victim.hp<=0 or victim.buckled or attacker.finish!="": cry(victim,"d",-4,90)
		elif force>0.45 and rng.randf()<force*0.65: cry(victim,"h",-12+force*6,70)
	if victim.heavy():
		# Low end, and room for the camera.
		play_clip("thump",-9+force*4,0.92)
		weight=clampf((force-0.6)*1.9,0.4,1.0)
	if not blocked and force>0.69:
		excitement=minf(1,excitement+0.14*force)
		flash=maxf(flash,0.35*force)
	for i in mini(pads.size(),2):
		var pad_slot:int = 1 if get_parent().mode==2 and pads.size()==1 else i
		var gain := clampf(force*(0.82 if pad_slot==slot else 0.52),0.06,1)
		Input.start_joy_vibration(pads[i],gain*0.52,gain,(0.17 if victim.heavy() else 0.035)+0.083*gain)
	if enabled:
		jolt += (push*0.04+Vector3.UP*(0.035 if attacker.rising() else 0.014))*force
		kick = maxf(kick,force)
		roll = force*signf(push.dot(get_parent().axis))*(0.02 if victim.heavy() else 0.009)
	if not blocked and not victim.folded and force>0.48:
		# Worse off, wetter: sweat flies all night, blood once they are cut up.
		var worn:float=0.0 if victim.bare else 1.0-victim.hp/100.0
		for i in roundi(((20 if victim.grit else 11)+15*worn)*force):
			var d = spray[spray_index]
			spray_index=(spray_index+1)%spray.size()
			var red:bool = victim.bleeding and victim.style_id!=15 and (worn>0.6 or i%(5 if victim.grit else 3)!=0)
			d[0].material_override=blood if red else null
			d[0].position = victim.to_global(victim.head()+Vector3(0.105,-0.055 if red else 0.073,0))
			d[1]=push*rng.randf_range(0.65,2.45)+Vector3(rng.randf_range(-0.35,0.35),rng.randf_range(0.35,1.9),rng.randf_range(-1,1))
			d[2]=rng.randi_range(12,26)
			d[3]=1.0
			d[0].scale=Vector3.ONE*0.01
			d[0].show()

# The punch that puts somebody down: a sheet of sweat, and blood with it.
func burst_out(attacker,victim):
	if silenced or victim.folded: return
	var push:Vector3=attacker.position.direction_to(victim.position)
	var side:Vector3=push.cross(Vector3.UP)*(1.0 if attacker.kind%2==0 else -1.0)
	var machine:bool=victim.style_id==15
	for i in 64:
		var red:bool=not machine and i%5<(3 if victim.bleeding else 2)
		var way:Vector3=push*rng.randf_range(0.5,2.9)+side*rng.randf_range(-0.3,1.9)+Vector3.UP*rng.randf_range(0.2,2.3)+Vector3(rng.randf_range(-0.5,0.5),0,rng.randf_range(-0.5,0.5))
		drop(victim.to_global(victim.head()+Vector3(0.10,-0.04 if red else 0.06,0)),way,red,rng.randi_range(34,72),1.35)

func drop(at:Vector3,way:Vector3,red:bool,life:int,size:=1.0):
	var d=spray[spray_index]
	spray_index=(spray_index+1)%spray.size()
	d[0].material_override=blood if red else null
	d[0].position=at
	d[1]=way
	d[2]=life
	d[3]=size
	d[0].scale=Vector3.ONE*0.01
	d[0].show()

# Sweat and blood running off a fighter who is in trouble.
func drip(f):
	if f.style_id==15 or f.buckled or rng.randf()>0.05+0.10*(1.0-f.hp/100.0)+(0.10 if f.rocked>0 else 0.0): return
	var red:bool=f.bleeding and rng.randf()<0.6
	drop(f.to_global(f.head()+Vector3(0.10,-0.10,rng.randf_range(-0.05,0.05))),Vector3(0,-0.2,0)+f.velocity*0.4,red,rng.randi_range(22,34),0.7)

# Spots left on the canvas.
var spots:=[]
var spot_index:=0
func stain(at:Vector3):
	if spots.size()<26:
		var m:=MeshInstance3D.new()
		var disc:=CylinderMesh.new()
		disc.height=0.0015
		disc.top_radius=1.0
		disc.bottom_radius=1.0
		disc.radial_segments=9
		disc.rings=0
		m.mesh=disc
		var mat:=StandardMaterial3D.new()
		mat.albedo_color=Color("5d0d14")
		mat.roughness=0.35
		m.material_override=mat
		add_child(m)
		spots.append(m)
	var s:MeshInstance3D=spots[spot_index%spots.size()]
	spot_index=(spot_index+1)%26
	s.position=Vector3(at.x,0.003,at.z)
	var wide:=rng.randf_range(0.008,0.024)
	s.scale=Vector3(wide,1,wide*rng.randf_range(0.6,1.0))
	s.rotation.y=rng.randf()*TAU
	s.show()

func advance():
	for b in bursts:
		if b[1]<=0: continue
		b[1]-=1
		var life:float=b[1]/9.0
		var mat:ShaderMaterial=b[0].material_override
		mat.set_shader_parameter("strength",life*(0.55+0.6*b[2]))
		var size:float=b[3]*(1.35-life*0.5)
		b[0].scale=Vector3.ONE*size
		if b[1]==0: b[0].visible=false
	if bells>0:
		bell_wait-=1
		if bell_wait<=0:
			play_clip("bell",-8,1.0)
			bells-=1
			bell_wait=19
	var scene=get_parent()
	if scene.bare:
		for k in 2:
			var f=[scene.a,scene.b][k]
			var ready:bool=f.focus>=1.0
			if ready and not focus_ready[k]: play_clip("focus",-13,1.0 if k==0 else 0.9)
			focus_ready[k]=ready
	var target:float=maxf(CALM,scene.intensity*0.75)
	excitement=move_toward(excitement,target,0.0035 if excitement>target else 0.02)
	flash*=0.965
	var quiet:bool=scene.menu.visible
	# Music sits back during the fight and comes up in the menus.
	if speaker.playing and (quiet or scene.active and scene.ending==0 and scene.rest_ticks==0 and scene.show_ticks==0): speaker.stop()
	music.volume_db=move_toward(music.volume_db,-21.0 if speaker.playing else (-11.0 if quiet or scene.show_ticks>0 else -17.0),0.4)
	var people:ShaderMaterial=preload("fans.gd").material()
	people.set_shader_parameter("excite",excitement)
	people.set_shader_parameter("flash",flash)
	voices_advance()
	jolt *= 0.69
	kick *= 0.87
	weight *= 0.86
	roll *= 0.75
	if scene.active and scene.ending==0 and not scene.menu.visible:
		for f in [scene.a,scene.b]:
			if f.hp<52 or f.rocked>0 or f.bleeding: drip(f)
	# Drops hang in the air while the fight itself is in slow motion.
	var pace:float=0.36 if scene.close.hit or scene.close.mix>0.0 else 1.0
	for d in spray:
		if d[2]<=0: continue
		if pace<1.0 and rng.randf()>0.5: d[2]+=1
		d[1].y -= 0.16*pace
		d[0].position += d[1]*pace/60
		# A drop stretches along the way it flies.
		var big:float=minf(0.0085 if d[0].material_override else 0.0062,d[2]*0.0011)*d[3]
		var speed:float=d[1].length()
		if speed>0.2: d[0].quaternion=Quaternion(Vector3.UP,d[1]/speed)
		d[0].scale=Vector3(big,big*(1.0+minf(speed,3.0)*0.7),big)
		if d[0].position.y<0.006:
			if d[0].material_override and not scene.bare: stain(d[0].position)
			d[2]=1
		d[2]-=1
		if d[2]==0: d[0].hide()

func canvas_hit(speed:float):
	var force:=clampf(speed/6.0,0.4,1.2)
	play_clip("drop",-5+force*4,0.95)
	if enabled:
		jolt=Vector3.DOWN*force*0.083
		kick=force*0.86
