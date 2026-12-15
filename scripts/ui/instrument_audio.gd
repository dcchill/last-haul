extends RefCounted
## Short locally synthesized control sounds. The sequence uses no gameplay RNG.
const RATE := 22050
const PITCH := {"hover":920,"key":560,"launch":440,"transfer":235,"reject":152,"urgent":770,"notice":650,"boot":320,"switch":170}
const VOICE := {"Inventory":0.68,"Home":1.0,"Navigation":1.20,"Network":1.6,"Intelligence":1.48,"HELIX":0.8,"Medical":1.34,"deCay":0.9,"Hardware":0.55,"Build":0.45,"Garage":0.4,"Messages":1.16,"Operations":1.1}
static var bank := {}
static var index := 0
static var hover_time := -1000

static func play(action:String, family := "", amount := 0.0, origin:Node3D = null) -> void:
	if DisplayServer.get_name()=="headless":
		return
	if action=="hover":
		if Time.get_ticks_msec()-hover_time<85:
			return
		hover_time=Time.get_ticks_msec()
	var key := [action,family,roundi(amount*4)]
	if not bank.has(key):
		bank[key] = _make(action,family,key[2]*0.25)
	var a
	if origin and action != "urgent":
		a = AudioStreamPlayer3D.new()
		a.unit_size = 1.0
		a.max_distance = 6
		origin.add_child(a)
	else:
		a = AudioStreamPlayer.new()
		Sfx.add_child(a)
	a.stream = bank[key]
	a.bus = &"SFX"
	a.volume_db = {"hover":-30,"key":-22,"urgent":-10,"reject":-17}.get(action,-19)
	index = (index+1)%3
	a.pitch_scale = [1.0,0.972,1.035][index]
	a.finished.connect(a.queue_free)
	a.play()

static func _make(action:String, family:String, amount:float) -> AudioStreamWAV:
	var seconds:float = {"key":0.065,"hover":0.032,"transfer":0.12,"switch":0.11,"urgent":0.34,"boot":0.42}.get(action,0.19)
	var hz:float = PITCH[action]*VOICE.get(family,1.0)
	var data := PackedByteArray()
	data.resize(roundi(seconds*RATE)*2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 376
	var noise := 0.0
	for i in data.size()/2:
		var t := float(i)/RATE
		var f := t/seconds
		var local := fmod(f,0.5) if action in ["urgent","boot","launch"] else f
		var bend := 1.0 if f<0.5 else (1.5 if action in ["boot","launch"] else 1.0)
		var phase := TAU*hz*local*seconds*bend
		noise = lerpf(noise,rng.randf_range(-1,1),0.37)
		var sample := noise*exp(-local*23)*0.82
		sample += (sin(phase)*0.43+sin(phase*2.013)*0.09)*exp(-local*9)
		if family=="HELIX":
			sample += amount*sin(phase*0.136+noise)*0.4*exp(-local*5)
		elif family=="deCay":
			sample = snappedf(sample,0.065)
		elif action in ["transfer","switch"]:
			sample += noise*0.5*exp(-absf(f-0.46)*10)
		data.encode_s16(i*2,int(30000*clampf(sample,-1,1)*minf(1,local*180)*minf(1,(1-f)*24)))
	var clip := AudioStreamWAV.new()
	clip.mix_rate = RATE
	clip.format = AudioStreamWAV.FORMAT_16_BITS
	clip.data = data
	return clip
