extends RefCounted
## Per-raid presentation only. No writes to conditions, player or ThermalWorld.
## Colours are sRGB. Density is per metre. DayCycle supplies the solar arc.
const COVE := {
	"zenith":Color("6688b1"), "horizon":Color("aebdc9"), "haze":.00059,
	"sun":Color("fff8ec"), "key":3.03, "fill":1.15, "exposure":1.27,
	"saturation":.98, "night_key":.64, "night_fill":.95,
	"deck":.78, "mist":.00155, "indoor":.43,
}
const BEND := {
	"zenith":Color("506e87"), "horizon":Color("a6afb3"), "haze":.000133,
	"sun":Color("fff0d8"), "key":1.55, "fill":.46, "exposure":1.04,
	"saturation":.94, "night_key":.195, "night_fill":.167,
	"deck":.63, "mist":.00085, "indoor":.55,
}

var profile: Dictionary
var desert: bool
var cast_shadows := true
var front := false
var cover := 0.
var storm := 0.
var wet := 0.
var wind := 0.
var speed := 0.
var phase := 0.
var elapsed := 0.
var horizon := Color.WHITE
var humidity := .5
var heat := 0.
var _fixed_rain := 0.
var _last_sample := -1.
var wind_exposure := 1.

func _init(region: Dictionary, conditions: Dictionary) -> void:
	profile = region
	desert = region == BEND
	front = conditions.get("weather") == "fog"
	phase = float(posmod(int(conditions.get("seed",0)),997)) * TAU / 997.
	var climate: Dictionary = conditions.get("climate",{})
	# Unscheduled presets specify a constant rate. Procedural climates
	# include the front duration even when the forecast is dry.
	if not climate.has("front_len") and not climate.has("bands") and climate.get("precip") == "rain":
		_fixed_rain = clampf(float(climate.get("precip_rate",0.)),0.,1.)
	speed = clampf(float(climate.get("wind",2.8))*.32,0.,2.8)
	var state := Climate.State.new()
	Climate.sample(climate,0.,state)
	sample(state,0.)

func sample(state: Climate.State, seconds: float) -> void:
	elapsed = seconds
	wind = state.wind
	humidity = state.humidity
	heat = smoothstep(26.,38.,state.ground_c)
	var rain := clampf(state.rain,_fixed_rain,1.)
	var precip := maxf(rain,state.snow)
	# The dry interval between cloud banks varies by raid, without rolling
	# new gameplay weather. The thermal front always has priority.
	var bank := smoothstep(-.62,.93,sin(phase+seconds*.0036))
	var deck := float(profile.deck)*bank + (humidity-.5)*.23
	storm = maxf(.87 if front else 0.,smoothstep(.02,.8,precip))
	cover = clampf(maxf(maxf(deck,state.cloud),maxf(.81 if front else 0.,smoothstep(0.,.39,precip))),0.,1.)
	# Water drains more slowly than the passing shower.
	wet = maxf(rain,move_toward(wet,0.,maxf(0.,seconds-_last_sample)/145.))
	_last_sample = seconds

func configure(env: Environment, sun: DirectionalLight3D, sky: ShaderMaterial) -> void:
	env.tonemap_exposure = profile.exposure
	env.adjustment_saturation = profile.saturation
	env.adjustment_contrast = 1.014
	env.volumetric_fog_albedo = Color("e2d7c6") if desert else Color("cfdee4")
	env.volumetric_fog_length = 55. if desert else 95.
	env.volumetric_fog_ambient_inject = .22
	env.volumetric_fog_anisotropy = .38 if desert else .47
	env.ssao_radius = .94 if desert else .86
	env.ssao_intensity = 1.97 if desert else 1.63
	env.ssao_light_affect = .30
	env.glow_bloom = .009
	env.glow_intensity = .16
	sun.directional_shadow_blend_splits = true
	sun.light_volumetric_fog_energy = .33 if desert else .72
	sky.set_shader_parameter("zenith",profile.zenith)
	if desert:
		env.tonemap_mode = Environment.TONE_MAPPER_ACES
		env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		env.ambient_light_sky_contribution = .22
		sun.shadow_bias = .031
		sun.shadow_normal_bias = 1.15
		sun.set_meta("basin_cascades",true)
		Graphics.apply_sun(sun)

func light(zone: ZoneOutdoor, hour: float) -> void:
	var sun := zone._sun
	var sky := zone._sky
	var grade := zone.grade
	var night := DayCycle.darkness(hour)
	var late := DayCycle.lateness(hour)
	var dusk := late*(1.-night)
	var elevation := DayCycle.sun_elevation(hour)
	var day := smoothstep(0.,8.,elevation)
	var moon := smoothstep(0.,10.,-elevation)
	var dir := DayCycle.light_direction(hour,zone.sun_height())
	var cloud := smoothstep(.03,1.,cover)
	var direct := lerpf(profile.key,1.34 if desert else 2.85,late)*day
	sun.basis = Basis.looking_at(-dir)
	sun.light_energy = maxf(.005,(direct+moon*profile.night_key)*(1.-.87*cloud))
	sun.light_color = (profile.sun as Color).lerp(Color("ffb575"),late).lerp(Color("abbee2"),moon)
	sun.shadow_blur = (.84 if desert else 1.32)+cloud*2.55
	var fill := lerpf(profile.fill,profile.night_fill,night)*(1.+dusk*.21+cloud*.19)
	if desert:
		zone._env.ambient_light_color = Color("b8c4d4").lerp(Color("c8d1d6"),cloud).lerp(Color("99b0cb"),night)
	else:
		# Retain sky reflections and directionality. A small contribution from
		# diffuse skylight lifts leaf and building shadow detail on cloudy days.
		grade.outdoor_gi_fill = lerpf(.09,.16,maxf(cloud,wet))
		zone._env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		zone._env.ambient_light_sky_contribution = lerpf(.78,1.,night)
		zone._env.ambient_light_color = Color("a0b8cf").lerp(Color("bac3c9"),cloud).lerp(Color("43556d"),night)
	horizon = (profile.horizon as Color).lerp(Color("84909a"),cloud*.75)
	horizon = horizon.lerp(Color("bb8060") if desert else Color("93888a"),late).lerp(Color("28374e"),night)
	var scatter := (.046 if desert else .033)*(1.-cloud)
	sky.set_shader_parameter("horizon",horizon)
	sky.set_shader_parameter("twilight",late)
	sky.set_shader_parameter("night",night)
	sky.set_shader_parameter("storm",storm)
	sky.set_shader_parameter("cover",cover)
	sky.set_shader_parameter("disc",day+moon*.32)
	sky.set_shader_parameter("scatter",scatter)
	sky.set_shader_parameter("ambient_gain",lerpf(.91+.53*dusk,4.5,night))
	grade.base_density = profile.haze*(1.+.39*cloud+.82*wet)
	if front:
		grade.base_density = .00059 if desert else .0028
	grade.sky_drift = speed
	grade.set_time(late,night,fill,scatter)

func publish(zone: ZoneOutdoor, eye: Vector3) -> void:
	var dir := zone._sun.basis.z
	var shade := .41*smoothstep(.07,.48,cover)*(1.-smoothstep(.66,1.,cover))
	shade *= smoothstep(.14,.38,dir.y)*(1.-zone.grade.night)
	if not cast_shadows or Graphics.level("shadows",3) == 0:
		shade = 0.
	var slope := Vector2(dir.x,dir.z)/maxf(.08,dir.y)
	RenderingServer.global_shader_parameter_set(&"lh_cloud_ray",Vector4(slope.x,slope.y,cover,shade))
	RenderingServer.global_shader_parameter_set(&"lh_air",Vector4(eye.x,eye.y,eye.z,clampf(wind*.34*wind_exposure,0.,2.3)))
