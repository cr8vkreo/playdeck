extends Node
# Original short effects, built once. Pitch changes gently between shots.
var clips := {}
var channels: Array = []
var rng := RandomNumberGenerator.new()

func _ready():
	rng.seed = 831
	for id in ["fire","away","slide","tag","tick","miss","click"]:
		clips[id] = make(id)
	for i in 6:
		var p := AudioStreamPlayer.new()
		add_child(p)
		channels.append(p)

func make(id: String) -> AudioStreamWAV:
	var out := AudioStreamWAV.new()
	out.mix_rate = 22050
	out.format = AudioStreamWAV.FORMAT_16_BITS
	var bytes := PackedByteArray()
	var length := 0.94 if id in ["fire","away"] else 0.33
	var count := int(length*out.mix_rate)
	bytes.resize(count*2)
	var low := 0.0
	for i in count:
		var t := float(i)/out.mix_rate
		var n := rng.randf_range(-1,1)
		low = lerpf(low,n,0.15)
		var v := 0.0
		match id:
			"fire","away":
				var d := t if id=="fire" else t*0.8
				v = (low*3.8+sin(385*d+3.5*sin(35*d))*0.52)*exp(-7*d)+n*exp(-56*d)
				if t>0.16: v += low*exp(-8*(t-0.16))
				if id=="away": v *= 0.47
			"slide": v = low*0.86*sin(t*9.5)
			"tag": v = (sin(7020*t)+sin(10530*t)*0.45)*exp(-16*t)*0.35
			"tick": v = sin(3100*t)*exp(-39*t)*0.32
			"miss": v = (n-low)*exp(-17*t)*0.55
			"click": v = (n+sin(1090*t))*exp(-60*t)*0.45
		bytes.encode_s16(i*2,int(clampf(v,-1.0,1.0)*23000.0*minf(1.0,(length-t)*70)))
	out.data = bytes
	return out

func play(id: String):
	if channels.is_empty(): return
	var p: AudioStreamPlayer = channels.pop_front()
	channels.push_back(p)
	p.stream = clips[id]
	p.pitch_scale = rng.randf_range(0.96,1.04)
	p.volume_db = -5.0
	p.play()
