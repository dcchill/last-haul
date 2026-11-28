class_name ThermalFx
extends Node3D
## What the thermal state looks and sounds like. It only reads the simulation, so it
## can be absent in headless runs. Every effect scales with severity and stays subtle:
## there is no camera shake and no blur.

const SHIMMER := "shader_type canvas_item;
uniform sampler2D screen_tex : hint_screen_texture, filter_linear;
uniform float strength = 0.0;
void fragment() {
	vec2 wobble = vec2(sin(SCREEN_UV.y * 42.0 + TIME * 1.9) + sin(SCREEN_UV.y * 19.0 - TIME * 1.4),
		cos(SCREEN_UV.x * 28.0 + TIME * 1.6)) * 0.0007 * strength;
	float low = smoothstep(0.1, 0.65, SCREEN_UV.y);
	COLOR = texture(screen_tex, SCREEN_UV + wobble * low);
}"

const SHIMMER_AIR_START_C := 45.0
const SHIMMER_AIR_FULL_C := 60.0
const SHIMMER_BODY_START := 1.0 / 3.0

var thermal: PlayerThermal
var _rain: GPUParticles3D
var _snow: GPUParticles3D
var _breath: GPUParticles3D
var _drip: GPUParticles3D
var _shimmer: ColorRect
var _shimmer_mat: ShaderMaterial
var _rain_audio: AudioStreamPlayer
var _breath_t := 1.0
var _beat_t := 1.0
var _pant_t := 2.0

func _ready() -> void:
	name = "ThermalFx"
	top_level = true
	_rain = _particles(1400, 0.9, Vector3(16, 0.5, 16), Vector3(0, -1, 0), 15.0, 19.0, Vector2(0.012, 0.42), Color(0.72, 0.78, 0.86, 0.32), 0.0)
	_snow = _particles(1100, 4.0, Vector3(17, 0.5, 17), Vector3(0, -1, 0), 1.0, 1.9, Vector2(0.06, 0.06), Color(0.95, 0.97, 1.0, 0.85), 0.25)
	_rain.position.y = 9.0
	_snow.position.y = 7.0
	# Weather is already falling when the raid starts.
	_rain.preprocess = _rain.lifetime
	_snow.preprocess = _snow.lifetime
	_breath = _particles(7, 1.1, Vector3(0.03, 0.03, 0.03), Vector3(0, 0.25, -1), 0.35, 0.65, Vector2(0.16, 0.16), Color(0.92, 0.95, 1.0, 0.055), 0.0)
	_breath.one_shot = true
	_breath.explosiveness = 0.55
	_breath.emitting = false
	_drip = _particles(10, 0.6, Vector3(0.22, 0.15, 0.22), Vector3(0, -1, 0), 1.5, 2.6, Vector2(0.01, 0.03), Color(0.7, 0.8, 0.9, 0.5), 0.0)
	_drip.position = Vector3(0, 0.9, 0)
	var layer := CanvasLayer.new()
	layer.layer = -1
	add_child(layer)
	_shimmer = ColorRect.new()
	_shimmer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_shimmer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh := Shader.new()
	sh.code = SHIMMER
	_shimmer_mat = ShaderMaterial.new()
	_shimmer_mat.shader = sh
	_shimmer.material = _shimmer_mat
	_shimmer.visible = false
	layer.add_child(_shimmer)
	_rain_audio = Sfx.make_loop("rain_loop", -60.0)
	add_child(_rain_audio)

func _particles(count: int, life: float, box: Vector3, dir: Vector3, v_min: float, v_max: float, size: Vector2, col: Color, turbulence: float) -> GPUParticles3D:
	var g := GPUParticles3D.new()
	g.amount = count
	g.lifetime = life
	g.visibility_aabb = AABB(Vector3(-24, -16, -24), Vector3(48, 28, 48))
	g.local_coords = false
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	m.emission_box_extents = box
	m.direction = dir
	m.spread = 3.0
	m.initial_velocity_min = v_min
	m.initial_velocity_max = v_max
	m.gravity = Vector3.ZERO
	if turbulence > 0.0:
		m.turbulence_enabled = true
		m.turbulence_noise_strength = turbulence
		m.turbulence_noise_scale = 3.0
	g.process_material = m
	var q := QuadMesh.new()
	q.size = size
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y if size.y > size.x * 3.0 else BaseMaterial3D.BILLBOARD_ENABLED
	mat.albedo_color = col
	mat.no_depth_test = false
	q.material = mat
	g.draw_pass_1 = q
	g.emitting = false
	add_child(g)
	return g

func _process(dt: float) -> void:
	if thermal == null or thermal.player == null or thermal.world == null:
		return
	var p := thermal.player
	global_position = p.global_position
	var state := thermal.world.state
	var outdoors := 1.0 - thermal.env.shelter
	_set_fall(_rain, state.rain * outdoors)
	_set_fall(_snow, state.snow * outdoors)
	(_rain.process_material as ParticleProcessMaterial).direction = Vector3(state.wind * 0.03, -1, state.wind * 0.015).normalized()
	(_snow.process_material as ParticleProcessMaterial).direction = Vector3(state.wind * 0.22, -1, state.wind * 0.1).normalized()
	_rain_audio.volume_db = -60.0 if state.rain <= 0.01 else lerpf(-26.0, -9.0, clampf(state.rain, 0.0, 1.0)) - (1.0 - outdoors) * 9.0 + Sfx.gain_db("rain_loop")
	_drip.emitting = not p.dead and thermal.wetness > 0.45 and thermal.env.rain <= 0.05
	_update_breath(p, dt)
	_update_shimmer()
	_update_body_sounds(p, dt)

func _set_fall(g: GPUParticles3D, amount: float) -> void:
	var a := clampf(amount, 0.0, 1.0)
	g.emitting = a > 0.02
	g.amount_ratio = maxf(a, 0.02)

## Breath shows in cold air, quicker when working hard.
func _update_breath(p: Player, dt: float) -> void:
	_breath_t -= dt
	if _breath_t > 0.0:
		return
	var effort := clampf(thermal.body.activity_w / 600.0, 0.0, 1.0)
	_breath_t = lerpf(3.6, 1.5, effort)
	if p.dead or thermal.env.effective_c() > 6.0:
		return
	var col := clampf((6.0 - thermal.env.effective_c()) / 16.0, 0.25, 1.0)
	((_breath.draw_pass_1 as QuadMesh).material as StandardMaterial3D).albedo_color.a = 0.07 * col
	var fwd: Vector3 = p.look_dir()
	_breath.global_position = p.eye_pos() + fwd * 0.34 + Vector3.DOWN * 0.12
	(_breath.process_material as ParticleProcessMaterial).direction = (fwd + Vector3.UP * 0.2).normalized()
	_breath.restart()

## Haze strength. Ordinary heatwave air shows none: it takes standing beside a serious heat
## source, or a body past "Overheating" (heat_level 1/3 is a 39 C core).
static func shimmer_strength(effective_c: float, heat_level: float) -> float:
	var air := smoothstep(SHIMMER_AIR_START_C, SHIMMER_AIR_FULL_C, effective_c)
	var body := smoothstep(SHIMMER_BODY_START, 1.0, heat_level)
	return maxf(air, body * 0.8)

func _update_shimmer() -> void:
	var s := shimmer_strength(thermal.env.effective_c(), thermal.body.heat_level())
	_shimmer.visible = s > 0.03
	if _shimmer.visible:
		_shimmer_mat.set_shader_parameter("strength", s)

## Heavy breathing and a pounding pulse at serious temperatures.
func _update_body_sounds(p: Player, dt: float) -> void:
	if p.dead:
		return
	var level := int(thermal.body.condition().level)
	if level >= 3:
		_beat_t -= dt
		if _beat_t <= 0.0:
			_beat_t = 1.15 if level == 3 else 0.8
			Sfx.play("heartbeat", -19.0 if level == 3 else -15.0, 0.02)
	if level >= 2 and String(thermal.body.condition().kind) == "heat":
		_pant_t -= dt
		if _pant_t <= 0.0:
			_pant_t = 4.2
			Sfx.play("breath_heavy", -19.0, 0.06)
