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
# bounce and the photo flashes in crowd.gdshader.
const CALM := 0.12
var excitement := CALM
var flash := 0.0
var crowd := AudioStreamPlayer.new()
var bells := 0
var bell_wait := 0

func _ready():
	rng.seed = 364
	for sound in ["guard","body","snap","heavy","air","shoe","pulse"]:
		clips[sound] = synth(sound)
	clips["bell"] = synth_bell()
	clips["roar"] = synth_crowd(2.4,true)
	crowd.stream = synth_crowd(3.0,false)
	crowd.volume_db = -30
	add_child(crowd)
	if DisplayServer.get_name()!="headless": crowd.play()
	for i in 6:
		var v := AudioStreamPlayer.new()
		add_child(v)
		voices.append(v)
	var mesh := BoxMesh.new()
	var white := StandardMaterial3D.new()
	white.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	white.albedo_color = Color("deedff")
	mesh.material = white
	blood.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	blood.albedo_color=Color("ca142a")
	for i in 24:
		var m := MeshInstance3D.new()
		m.mesh = mesh
		add_child(m)
		m.hide()
		spray.append([m, Vector3.ZERO, 0])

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

# Arena crowd from shaped noise. The murmur loops seamlessly through a
# crossfade. The roar is a one-shot swell for knockdowns and big moments.
func synth_crowd(seconds:float,roar:bool) -> AudioStreamWAV:
	var rate := 22050
	var samples := int(rate*seconds)
	var fade := 0 if roar else int(rate*0.4)
	var raw := PackedFloat32Array()
	raw.resize(samples+fade)
	var low := 0.0
	var slow := 0.0
	var chat := 0.0
	var phases := []
	for i in 6: phases.append(rng.randf()*TAU)
	for i in raw.size():
		var t := float(i)/rate
		var noise := rng.randf_range(-1,1)
		low += (noise-low)*(0.42 if roar else 0.26)
		slow += (low-slow)*0.03
		chat += (noise-chat)*0.6
		var sway := 0.0
		for j in 4: sway += sin(TAU*[0.7,1.3,2.9,4.7][j]*t+phases[j])
		var talk := 0.5+0.5*sin(TAU*6.3*t+phases[4])*sin(TAU*8.9*t+phases[5])
		var value := (low-slow)*(0.75+0.09*sway)+(chat-low)*0.18*talk
		if roar: value *= 1.7*smoothstep(0,0.3,t)*exp(-maxf(0,t-0.45)*1.5)
		raw[i] = value
	var data := PackedByteArray()
	data.resize(samples*2)
	for i in samples:
		var value := raw[i]
		if i<fade:
			var w := float(i)/fade
			value = raw[i]*w+raw[samples+i]*(1-w)
		data.encode_s16(i*2,int(26000*tanh(value*1.6)))
	var stream := wave(data,rate)
	if not roar:
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		stream.loop_end = samples
	return stream

func wave(data:PackedByteArray,rate:int) -> AudioStreamWAV:
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.data = data
	return wav

# Rings the bell count times, about a third of a second apart.
func bell(count:int):
	bells = count
	bell_wait = 0

func cheer(amount:float):
	excitement = minf(1,excitement+amount)
	if amount>=0.5:
		play_clip("roar",-15+amount*7,rng.randf_range(0.92,1.05))

func play_clip(key,volume,pitch):
	if DisplayServer.get_name()=="headless": return
	var player = voices[channel]
	channel = (channel+1)%voices.size()
	player.stream = clips[key]
	player.volume_db = volume
	player.pitch_scale = pitch*rng.randf_range(0.94,1.055)
	player.play()

func clear():
	for v in voices: v.stop()
	for d in spray:
		d[2]=0
		d[0].hide()
	jolt=Vector3.ZERO
	kick=0
	roll=0
	excitement=CALM
	flash=0
	bells=0

func strike(attacker,victim,pads,slot):
	var force:float = victim.impact
	var push:Vector3 = attacker.position.direction_to(victim.position)
	var blocked:bool = victim.defended()
	var sound := "heavy" if force>0.69 else "snap"
	if blocked: sound="guard"
	elif victim.folded: sound="body"
	play_clip(sound,-9+minf(1,force)*6,1.09-force*0.22)
	if force>0.69 and not blocked and not victim.folded:
		play_clip("body",-18+force*3,0.68)
	if not blocked and force>0.69:
		excitement=minf(1,excitement+0.14*force)
		flash=maxf(flash,0.35*force)
	for i in mini(pads.size(),2):
		var pad_slot:int = 1 if get_parent().mode==2 and pads.size()==1 else i
		var gain := clampf(force*(0.82 if pad_slot==slot else 0.52),0.06,1)
		Input.start_joy_vibration(pads[i],gain*0.52,gain,0.035+0.083*gain)
	if enabled:
		jolt += (push*0.04+Vector3.UP*(0.035 if attacker.rising() else 0.014))*force
		kick = maxf(kick,force)
		roll = force*signf(push.dot(get_parent().axis))*0.009
	if not blocked and not victim.folded and force>0.48:
		for i in roundi(11*force):
			var d = spray[spray_index]
			spray_index=(spray_index+1)%spray.size()
			var red:bool = victim.bleeding and i%3!=0
			d[0].material_override=blood if red else null
			d[0].position = victim.to_global(victim.head()+Vector3(0.105,-0.055 if red else 0.073,0))
			d[1]=push*rng.randf_range(0.65,2.45)+Vector3(rng.randf_range(-0.35,0.35),rng.randf_range(0.35,1.9),rng.randf_range(-1,1))
			d[2]=rng.randi_range(9,20)
			d[0].scale=Vector3.ONE*0.01
			d[0].show()

func advance():
	if bells>0:
		bell_wait-=1
		if bell_wait<=0:
			play_clip("bell",-8,1.0)
			bells-=1
			bell_wait=19
	var scene=get_parent()
	var target:float=maxf(CALM,scene.intensity*0.75)
	excitement=move_toward(excitement,target,0.0035 if excitement>target else 0.02)
	flash*=0.965
	var quiet:bool=scene.menu.visible
	crowd.volume_db=move_toward(crowd.volume_db,(-34.0 if quiet else lerpf(-27,-12,excitement)),0.6)
	for c in scene.extras:
		var mat:ShaderMaterial=c.multimesh.mesh.material
		mat.set_shader_parameter("excite",excitement)
		mat.set_shader_parameter("flash",flash)
	jolt *= 0.69
	kick *= 0.87
	roll *= 0.75
	for d in spray:
		if d[2]<=0: continue
		d[1].y -= 0.16
		d[0].position += d[1]/60
		d[0].scale = Vector3.ONE*minf(0.016 if d[0].material_override else 0.009,d[2]*0.0016)
		d[2]-=1
		if d[2]==0: d[0].hide()

func canvas_hit(speed:float):
	var force:=clampf(speed/6.0,0.4,1.2)
	play_clip("body",-9+force*5,0.59)
	play_clip("shoe",-13,0.57)
	if enabled:
		jolt=Vector3.DOWN*force*0.083
		kick=force*0.86
