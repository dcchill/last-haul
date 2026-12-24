class_name ZoneOutdoor
extends Zone
## An outdoor raid map under the shared overcast sky: environment, sun, district
## grading, lit streetlights and campus-power lamps. Subclasses supply the geography
## and their districts, so maps can't drift apart visually.

## Lamps that light up once power is restored.
var power_lamps: Array = []
## District colour and atmosphere controller (see ZoneGrade).
var grade: ZoneGrade
const Regional := preload("res://scripts/world/regional_atmosphere.gd")
var atmosphere: Regional
var _env: Environment
var _sky: ShaderMaterial
var _sun: DirectionalLight3D
var _street_lamps: Array[OmniLight3D] = []

## ZoneGrade districts: {rect: Rect2 on the ground plane, mood: ZoneGrade.MOODS key}.
func districts() -> Array:
	return []

## Loads the pieces, environment and insertion shared by every outdoor map.
func build_outdoor(rng_: RandomNumberGenerator, conditions_: Dictionary, first_insertion: String) -> void:
	super.build(rng_, conditions_)
	batch = PropBatch.new(self)
	_environment()
	emit_pieces(self)
	drop_pieces(self)
	_limit_probes()
	choose_insertion(String(conditions.get("insertion", first_insertion)))
	power_lamps = find_children("*", "Light3D", true, false).filter(func(l): return l.is_in_group("power_lamps"))
	for l in power_lamps:
		l.visible = false
	if switchgear:
		switchgear.unlocks = powered_extracts
		for l in power_lamps:
			switchgear.add_lamp(l)
	finish_build()

## The reflection atlas holds 64 probes and a frame that needs more crashes the renderer;
## max_distance only limits capture range, not atlas slots, so cap total active probes too.
const PROBE_RANGE := 28.0
const MAX_PROBES := 64

func _limit_probes() -> void:
	var probes := find_children("*", "ReflectionProbe", true, false)
	for p: ReflectionProbe in probes:
		p.max_distance = PROBE_RANGE
	if probes.size() <= MAX_PROBES:
		return
	probes.sort_custom(func(a: ReflectionProbe, b: ReflectionProbe):
		return a.size.x * a.size.z > b.size.x * b.size.z)
	for i in range(MAX_PROBES, probes.size()):
		var p: ReflectionProbe = probes[i]
		p.get_parent().remove_child(p)
		p.free()

## Lit streetlights run on a backup circuit: a sodium practical that makes warm pools
## against the cold fog (Art Direction Bible, practical lights).
func prop_at(kind: String, xf: Transform3D, solid := true) -> void:
	if kind == "streetlight_lit":
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.62, 0.3)
		l.light_energy = _street_energy(DayCycle.lateness(DayCycle.start_hour(conditions)))
		_street_lamps.append(l)
		l.omni_range = 13.0
		l.omni_attenuation = 1.4
		l.shadow_enabled = false
		l.distance_fade_enabled = true
		l.distance_fade_begin = 70.0
		l.distance_fade_length = 20.0
		l.position = xf * Vector3(0, 6.9, 1.8)
		add_child(l)
	super.prop_at(kind, xf, solid)

# ================================================================== environment

const SKY_SHADER := preload("res://shaders/sky_overcast.gdshader")
static func _street_energy(late: float) -> float:
	return lerpf(1.1, 1.8, late)

## Fog colour before ZoneGrade shifts it by district; also the horizon in the ambient map.
const MOOD_FOG_DAY := Color(0.55, 0.58, 0.55)
const MOOD_FOG_DUSK := Color(0.23, 0.21, 0.2)
const MOOD_FOG_NIGHT := Color(0.11, 0.135, 0.19)

## Sky and sky-lighting by time of day; DayCycle blends between them. At night the
## "sun" entries are the moon's. Keys that match sky_overcast.gdshader
## uniforms are passed to it; the rest set the sun, ambient and fog.
const SKY_LOOKS := {
	"day": {
		"cloud_color": Color(0.50, 0.52, 0.52), "belly_color": Color(0.38, 0.40, 0.42), "gap_color": Color(0.63, 0.65, 0.64),
		"ground_color": Color(0.12, 0.12, 0.11), "veil_start": 0.04, "veil_end": 0.32, "cloud_strength": 1.0,
		"glow_color": Color(0.90, 0.88, 0.79), "glow_strength": 0.32, "band_color": Color.BLACK, "band_strength": 0.0,
		"sun_disc_color": Color(1.0, 0.95, 0.86), "sun_disc_strength": 1.0, "sun_disc_radius": 1.4,
		"sun_color": Color(0.95, 0.92, 0.84), "sun_energy": 1.0, "shadow_blur": 2.0, "ambient_gain": 0.68, "ambient": 0.34, "sun_scatter": 0.08,
	},
	"dusk": {
		"cloud_color": Color(0.13, 0.12, 0.13), "belly_color": Color(0.055, 0.055, 0.07), "gap_color": Color(0.23, 0.20, 0.19),
		"ground_color": Color(0.04, 0.04, 0.035), "veil_start": 0.03, "veil_end": 0.26, "cloud_strength": 1.0,
		"glow_color": Color(0.75, 0.42, 0.24), "glow_strength": 0.22, "band_color": Color(0.62, 0.33, 0.17), "band_strength": 0.5,
		"sun_disc_color": Color(1.0, 0.5, 0.24), "sun_disc_strength": 0.8, "sun_disc_radius": 1.7,
		"sun_color": Color(0.85, 0.58, 0.42), "sun_energy": 0.5, "shadow_blur": 2.0, "ambient_gain": 0.55, "ambient": 0.24, "sun_scatter": 0.15,
	},
	"night": {
		"cloud_color": Color(0.10, 0.12, 0.17), "belly_color": Color(0.06, 0.075, 0.11), "gap_color": Color(0.16, 0.20, 0.28),
		"ground_color": Color(0.04, 0.045, 0.055), "veil_start": 0.03, "veil_end": 0.26, "cloud_strength": 1.0,
		"glow_color": Color(0.42, 0.52, 0.72), "glow_strength": 0.16, "band_color": Color.BLACK, "band_strength": 0.0,
		"sun_disc_color": Color(0.72, 0.80, 0.95), "sun_disc_strength": 0.7, "sun_disc_radius": 1.2,
		"sun_color": Color(0.58, 0.70, 0.96), "sun_energy": 0.7, "shadow_blur": 2.0, "ambient_gain": 2.4, "ambient": 0.55, "sun_scatter": 0.04,
	},
}

static func _mix_looks(a: Dictionary, b: Dictionary, w: float) -> Dictionary:
	var out := {}
	for key in a:
		out[key] = lerp(a[key], b[key], w)
	return out

## The sky at an hour, before weather.
static func _look_at(hour: float) -> Dictionary:
	var look := _mix_looks(SKY_LOOKS.day, SKY_LOOKS.dusk, DayCycle.lateness(hour))
	var el := DayCycle.sun_elevation(hour)
	var dark := _mix_looks(look, SKY_LOOKS.night, DayCycle.darkness(hour))
	if el > 0.0:
		# The sun keeps its own disc and colour all the way down; the sky darkens round it.
		for key in ["sun_disc_color", "sun_disc_strength", "sun_disc_radius", "sun_color"]:
			dark[key] = look[key]
		dark.sun_energy = look.sun_energy * smoothstep(0.0, 8.0, el)
	else:
		for key in ["sun_disc_color", "sun_disc_strength", "sun_disc_radius", "sun_color"]:
			dark[key] = SKY_LOOKS.night[key]
		dark.sun_energy = SKY_LOOKS.night.sun_energy * smoothstep(0.0, 10.0, -el)
	# The band sits under the sun, so it has to be gone before the moon takes over.
	dark.band_strength *= smoothstep(0.0, 5.0, el)
	# A light with no energy is dropped from the sky, which would put the disc overhead.
	dark.sun_energy = maxf(dark.sun_energy, 0.005)
	return dark

## A raid's sky at `hour` (its starting hour by default), adjusted for fog or falling
## rain and snow.
static func sky_look(conditions_: Dictionary, hour := -1.0) -> Dictionary:
	var look := _look_at(hour if hour >= 0.0 else DayCycle.start_hour(conditions_))
	if String(conditions_.get("weather", "clear")) == "fog":
		# The cloud washes out high into the fog.
		look.veil_start = 0.12
		look.veil_end = 0.75
		look.cloud_strength = 0.7
		look.glow_strength *= 0.6
		look.band_strength *= 0.4
		look.sun_disc_strength *= 0.45
		look.sun_energy *= 0.7
		look.shadow_blur = 3.0
	var climate: Dictionary = conditions_.get("climate", {})
	var precip := String(climate.get("precip", ""))
	if precip != "":
		var heavy := clampf(float(climate.get("precip_rate", 0.0)), 0.0, 1.0)
		# Rain cloud is dark and heavy; snow cloud is flat and pale.
		var shade := Color(0.74, 0.76, 0.79) if precip != "snow" else Color(1.08, 1.09, 1.11)
		for key in ["cloud_color", "belly_color", "gap_color"]:
			look[key] = (look[key] as Color) * Color.WHITE.lerp(shade, 0.5 + heavy * 0.5)
		if precip == "snow":
			look.belly_color = (look.belly_color as Color).lerp(look.cloud_color, 0.4)
		look.gap_color = (look.gap_color as Color).lerp(look.cloud_color, 0.4 + heavy * 0.4)
		# Falling water or snow lifts the haze, so dark cloud doesn't end in a bright stripe.
		look.veil_end = maxf(look.veil_end, 0.56)
		look.glow_strength *= 0.15 * (1.0 - heavy)
		look.sun_disc_strength *= lerpf(0.4, 0.05, heavy)
		look.band_strength *= 0.3
		look.sun_energy *= lerpf(0.75, 0.45, heavy)
		look.shadow_blur = 3.0 + heavy
		look.sun_scatter = 0.0
	return look

static var _cloud_noise: ImageTexture

## Seamless cloud noise, built once. Made here rather than as a NoiseTexture2D so it
## is ready on the first frame, before the sky's ambient map is rendered.
static func _clouds() -> ImageTexture:
	if _cloud_noise:
		return _cloud_noise
	var layers: Array[Image] = []
	for i in 2:
		var n := FastNoiseLite.new()
		n.seed = 4101 + i * 977
		n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		n.frequency = 0.012 if i == 0 else 0.02
		n.fractal_octaves = 5
		n.fractal_gain = 0.55
		layers.append(n.get_seamless_image(512, 512, false, false, 0.15))
	var img := Image.create(512, 512, false, Image.FORMAT_RGB8)
	for y in 512:
		for x in 512:
			img.set_pixel(x, y, Color(layers[0].get_pixel(x, y).r, layers[1].get_pixel(x, y).r, 0.0))
	img.generate_mipmaps()
	_cloud_noise = ImageTexture.create_from_image(img)
	return _cloud_noise

func _sky_material(look: Dictionary, fog_col: Color) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	if atmosphere:
		mat.shader = preload("res://shaders/regional_sky.gdshader")
		mat.set_shader_parameter("cloud_field",_clouds())
		return mat
	mat.shader = SKY_SHADER
	for u in SKY_SHADER.get_shader_uniform_list():
		if look.has(u.name):
			mat.set_shader_parameter(u.name, look[u.name])
	mat.set_shader_parameter("sun_scatter", look.sun_scatter)
	mat.set_shader_parameter("ambient_horizon", fog_col)
	mat.set_shader_parameter("noise", _clouds())
	return mat

func _environment() -> void:
	# Art Direction Bible, Lighting and atmosphere: dense classic depth fog in the
	# zone's colour, weak sky light, a soft wide bloom. ZoneGrade shifts fog, ambient
	# and the screen grade per district and indoors.
	var we := WorldEnvironment.new()
	var env := Environment.new()
	var hour := DayCycle.start_hour(conditions)
	var look := sky_look(conditions, hour)
	var fog_col := _fog_colour(hour)
	var sky := Sky.new()
	_sky = _sky_material(look, fog_col)
	sky.sky_material = _sky
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = 1.05
	env.ssao_enabled = true
	env.ssao_radius = 1.4
	env.ssao_intensity = 1.8
	# Soft, wide, low-threshold bloom on practicals and bright fog.
	env.glow_enabled = true
	env.glow_intensity = 0.35
	env.glow_bloom = 0.06
	env.glow_hdr_threshold = 0.9
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	for i in 7:
		env.set_glow_level(i, 1.0 if i >= 2 and i <= 5 else 0.0)
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	env.fog_light_color = fog_col
	env.fog_density = 0.008 if conditions.get("weather", "clear") != "fog" else 0.028
	# Falling rain and snow cut visibility on top of any fog.
	var weather_now: Dictionary = conditions.get("climate", {})
	if String(weather_now.get("precip", "")) != "":
		var heavy := float(weather_now.get("precip_rate", 0.0))
		env.fog_density = maxf(env.fog_density, (0.03 if weather_now.precip == "snow" else 0.02) * heavy)
	# The sky shader fogs its own horizon; engine sky fog would paint over the clouds.
	env.fog_sky_affect = 0.0
	# Thin volumetric haze so light beams read; ZoneGrade sets its density
	# (thicker indoors). Player setting "haze" turns it off.
	env.volumetric_fog_enabled = bool(Game.settings.get("haze", true))
	env.volumetric_fog_density = 0.0
	env.volumetric_fog_albedo = Color(0.85, 0.84, 0.8)
	env.volumetric_fog_length = 40.0
	env.volumetric_fog_detail_spread = 2.0
	env.volumetric_fog_ambient_inject = 0.0
	env.volumetric_fog_sky_affect = 0.0
	env.volumetric_fog_gi_inject = 0.0
	env.adjustment_enabled = true
	env.adjustment_saturation = 0.85
	env.adjustment_contrast = 1.08
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.name = "Sun"
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 140.0
	sun.directional_shadow_split_1 = 0.08
	sun.directional_shadow_split_2 = 0.22
	sun.directional_shadow_split_3 = 0.5
	add_child(sun)
	_env = env
	_sun = sun
	Graphics.register(we, sun, str(conditions.get("zone", "perimeter")))
	if atmosphere:
		atmosphere.configure(env,sun,_sky)
	grade = ZoneGrade.new()
	grade.name = "ZoneGrade"
	grade.sky_drift = 0.6 + float(conditions.get("climate", {}).get("wind", 0.0)) * 0.12
	grade.setup(self, env)
	add_child(grade)
	light_for_hour(hour)
	var cycle := DayCycle.new()
	cycle.name = "DayCycle"
	cycle.zone = self
	add_child(cycle)
	_add_ambience_loops()

func _add_ambience_loops() -> void:
	if area_ambience_enabled:
		return
	add_child(Sfx.make_loop("wind_loop", -14.0))
	add_child(Sfx.make_loop("drone_loop", -24.0))

func _fog_colour(hour: float) -> Color:
	return MOOD_FOG_DAY.lerp(MOOD_FOG_DUSK, DayCycle.lateness(hour)).lerp(MOOD_FOG_NIGHT, DayCycle.darkness(hour))

## Per-map changes to the shared sky, e.g. a brighter sun. `late` is DayCycle.lateness().
func adjust_look(_look: Dictionary, _late: float) -> void:
	pass

## Below 1 the sun and moon arc lower on this map, for longer shadows.
func sun_height() -> float:
	return 1.0

## Puts the sun or moon, the sky, fog and lamps where they belong at `hour`.
func light_for_hour(hour: float) -> void:
	if atmosphere:
		atmosphere.light(self,hour)
		return
	var late := DayCycle.lateness(hour)
	var look := sky_look(conditions, hour)
	adjust_look(look, late)
	for u in SKY_SHADER.get_shader_uniform_list():
		if look.has(u.name):
			_sky.set_shader_parameter(u.name, look[u.name])
	_sky.set_shader_parameter("ambient_horizon", _fog_colour(hour))
	_sun.basis = Basis.looking_at(-DayCycle.light_direction(hour, sun_height()))
	_sun.light_color = look.sun_color
	_sun.light_energy = look.sun_energy
	_sun.shadow_blur = look.shadow_blur
	for l in _street_lamps:
		l.light_energy = _street_energy(late)
	grade.set_time(late, DayCycle.darkness(hour), look.ambient, look.sun_scatter)
