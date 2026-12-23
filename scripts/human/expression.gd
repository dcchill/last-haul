extends RefCounted
## Separate RNG from combat, inventory and world events. No change to movement speed.
const ACTIONS := ["scan","shift","nod","check"]
static var profiles: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/human_profiles.json"))
var rng := RandomNumberGenerator.new()
var profile: Dictionary
var identity := ""
var traits := {}
var breath := 0.0
var sway := 0.0
var lean := 0.0
var gaze := Vector2.ZERO
var gesture := -1
var weight := 0.0
var tempo := 1.0
var cold_stress := -1.0
var cold := 0.0
var stress := 0.0
var fatigue := 0.0
var burden := 0.0
var wound := 0.0
var impact := Vector2.ZERO
var recoil := Vector2.ZERO
var _motion := Vector2.ZERO
var _breathing := 0.0
var _clock := 0.0
var _next := 0.0
var _start := -10.0
var _length := 0.0
var _side := 1.0
var _exposure := ThermalSample.new()
var _weather := 0.0

func configure(faction: String, key: int, personality := {}) -> void:
	identity = faction if profiles.has(faction) else "scav"
	if "jcc" in faction.to_lower():
		identity = "jcc"
	elif "redline" in faction:
		identity = "redline"
	elif faction in ["collector","overseer"]:
		identity = "boss"
	profile = profiles[identity]
	rng.seed = key
	var confidence := clampf(float(personality.get("bravery",rng.randi_range(23,77)))*.01,0,1)
	var caution := clampf(float(personality.get("caution",rng.randi_range(25,75)))*.01,0,1)
	traits = {"confidence":confidence,"vigilance":caution,"restless":rng.randf_range(.78,1.25),"breath":rng.randf_range(.88,1.12)}
	tempo = profile.tempo*rng.randf_range(.95,1.05)
	_clock = rng.randf_range(0,20)
	_breathing = _clock
	_next = _clock+rng.randf_range(.4,3.6)
	_weather = rng.randf()
	gesture = -1

func hit(local: Vector3, severity: float) -> void:
	if local.is_finite() and severity>0:
		_motion += Vector2(local.x,local.z+.32).limit_length(1)*minf(severity*.055,2.4)

func update(dt: float, actor: Node3D, busy: bool, look: Vector3, near: bool) -> void:
	_clock += dt
	_weather -= dt
	if _weather<=0 and near and Game.raid and Game.raid.thermal:
		_weather = 1.2
		Game.raid.thermal.sample(actor.global_position+Vector3.UP,_exposure)
		var air := _exposure.effective_c()
		var outside := 1.0-_exposure.shelter
		cold = cold_stress if cold_stress>=0 else (1.0-smoothstep(-18,6,air))*(1.0-.25*burden)
		stress = clampf(smoothstep(30,45,air)+outside*(.45*_exposure.rain+.25*_exposure.snow+.04*_exposure.wind),0,1)
	if busy or not near:
		_next = maxf(_next,_clock+1.1)
		_start = -10
	elif _clock>=_next:
		var choices := PackedFloat32Array(profile.weights)
		if gesture>=0:
			choices[gesture] = 0
		gesture = rng.rand_weighted(choices)
		_side = -1 if rng.randf()<.5 else 1
		_start = _clock
		_length = rng.randf_range(1.25,2.8)
		_next = _clock+_length+rng.randf_range(profile.delay[0],profile.delay[1])/traits.restless
	var u := (_clock-_start)/maxf(.1,_length)
	weight = smoothstep(0,.27,u)*(1.0-smoothstep(.65,1,u))
	var target := Vector2.ZERO
	if look.length_squared()>.001:
		target = Vector2(clampf(atan2(-look.x,-look.z),-.68,.68),clampf(asin(clampf(look.normalized().y,-1,1)),-.44,.46))
	elif gesture == 0:
		target.x = weight*_side*profile.scan*(.72+traits.vigilance*.56)
	elif gesture == 2:
		target.y = .095*weight*sin(u*TAU)
	elif gesture == 3:
		target = Vector2(.11*_side,-.29)*weight
	gaze = gaze.lerp(target,1-exp(-dt*8))
	var effort := clampf(fatigue+.4*stress+.34*wound,0,1)
	_breathing += dt*1.7*traits.breath*(1+effort)
	breath = sin(_breathing)*(.004+.005*effort)
	sway = lerpf(sway,_side*.022*weight if gesture==1 else 0.0,1-exp(-dt*6))
	lean = lerpf(lean,profile.posture*(1.4-.8*traits.confidence)+.07*cold+.035*stress+.065*wound+.038*burden,1-exp(-dt*5))
	# A damped upper-body impulse. Integrate in short steps even at reduced pose rates.
	var remaining := dt
	while remaining>0:
		var step := minf(remaining,.016)
		_motion -= (impact*148+_motion*20)*step
		impact = (impact+_motion*step).limit_length(.12)
		remaining -= step
	recoil = impact+Vector2(sin(_clock*43)*cold*.006,0)
