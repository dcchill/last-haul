extends RefCounted
## Deterministic layered pressure pulse and wet fibre crackle. Generated once
## per variant, then replayed on the project's positional SFX bus.
const PITCH := {"tendril_lash":83,"tendril_grapple":95,"bone_spikes":163,
	"bio_spike":212,"seismic_slam":56,"bulwark":109,"predator_form":67,
	"reinforcement":132,"corrosive_expulsion":145,"wall_grip":175}
static var clips := {}

static func play(p: Player, id: String, release := false) -> void:
	if not PITCH.has(id) or not p or not p.is_inside_tree() or DisplayServer.get_name()=="headless":
		return
	var key := id+str(release)
	if not clips.has(key):
		clips[key] = build(PITCH[id],release)
	var sound := AudioStreamPlayer3D.new()
	sound.bus = "SFX"
	sound.stream = clips[key]
	sound.max_distance = 18
	sound.volume_db = -11 if release else -6
	sound.unit_size = 2
	p.add_child(sound)
	sound.position = Vector3(0,1.25,-.25)
	sound.finished.connect(sound.queue_free)
	sound.play()

static func build(pitch: float,release: bool) -> AudioStreamWAV:
	var stream := AudioStreamWAV.new()
	stream.mix_rate = 22050
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	var bytes := PackedByteArray()
	var count := int(stream.mix_rate*(.25 if release else .48))
	bytes.resize(count*2)
	var rng := RandomNumberGenerator.new()
	rng.seed = int(pitch)
	var pressure := 0.0
	var phase := 0.0
	for i in count:
		var t := float(i)/count
		var u := 1-t if release else t
		var noise := rng.randf_range(-1,1)
		pressure = lerpf(pressure,noise,.18)
		phase += TAU*pitch*(1.28-u*.63+pressure*.08)/stream.mix_rate
		var snaps := pow(maxf(0,sin(53*u+cos(u*22))),9)
		var bed := sin(phase)*.32 + sin(phase*1.51)*.12 + pressure*.58 + noise*snaps*.23
		var envelope := sin(PI*t)*(.55+.45*sin(13*u))
		bytes.encode_s16(i*2,clampi(int(bed*envelope*32000),-32767,32767))
	stream.data = bytes
	return stream
