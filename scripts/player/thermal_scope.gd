class_name ThermalScope
extends Node
## First-person presentation of the M-77 Parallax's thermal optic. Logic lives in ThermalOptic.
##
## The scope already renders through its own SubViewport (PlayerWeapons). While a thermal mode is shown
## this node adds the ThermalSignature layer to that camera only, drops the real character meshes the
## proxies stand in for, swaps in a plain environment, and feeds every signature its apparent
## temperature. The lens shader turns the picture into the selected mode. Nothing reaches the player's
## own screen or any other camera, and nothing renders at all while the scope is down.

signal notice(text: String, kind: String)

const LENS_SHADER := preload("res://assets/shaders/thermal/thermal_lens.gdshader")
const MODE_INDEX := {"": 0, "digital": 1, "white_hot": 2, "black_hot": 3, "gradient": 4, "night": 5}

var weapons: PlayerWeapons
var stack: ItemStack
var material: ShaderMaterial
## The mode the shooter picked; `shown` is what the optic can actually display.
var selected := "digital"
var shown := "digital"
var switched_on := true
var powered := true
var bloom := 0.0
var ambient_c := 15.0
var _raised := false
var _startup := 1.0
var _imaging := false
var _update_t := 0.0
var _burst := 0.0
var _fail := 0.0
var _blink := 0.0
var _low_warned := false
var _env: Environment
var _probe := ThermalSample.new()
var _selected_by_uid := {}
var _rng := RandomNumberGenerator.new()

func _ready() -> void:
	_rng.seed = hash("thermal-optic-%d" % int(Game.raid.conditions.get("seed", 1))) if Game.raid else 7

func _exit_tree() -> void:
	_set_imaging(false)

static func cfg() -> Dictionary:
	return ThermalOptic.cfg()

## The weapon in hand changed. Remembers each rifle's selected mode for the raid.
func on_weapon(s: ItemStack) -> void:
	_set_imaging(false)
	if stack != null:
		_selected_by_uid[stack.uid] = selected
	stack = s if ThermalOptic.electronic(s) else null
	material = null
	if stack == null:
		return
	selected = String(_selected_by_uid.get(stack.uid, "digital"))
	powered = ThermalOptic.powered(stack, switched_on, true)
	shown = ThermalOptic.shown_mode(stack, selected, powered)
	_raised = false
	_startup = 0.0
	_low_warned = ThermalOptic.low_battery(stack)

func lens_material(tex: Texture2D) -> ShaderMaterial:
	material = ShaderMaterial.new()
	material.shader = LENS_SHADER
	material.set_shader_parameter("scope_tex", tex)
	material.render_priority = Material.RENDER_PRIORITY_MAX
	return material

## Magnification the optic is locked to, or 0 when the shooter chooses. The backup glass is fixed.
func forced_zoom() -> float:
	if stack != null and shown == ThermalOptic.PASSIVE:
		return float(WeaponParts.integrated_optic(stack).get("fallback_zoom", 2.0))
	return 0.0

func cycle_mode() -> void:
	if stack == null:
		return
	if not powered:
		notice.emit("Optic has no power: backup glass only", "info")
		Sfx.play("dry_fire", -18.0)
		return
	var before := selected
	selected = ThermalOptic.next_mode(stack, shown, powered)
	if selected == before and shown == before:
		if stack.optic <= 0.0:
			notice.emit("Thermal sensor dead: digital only. Service the optic", "warn")
		else:
			notice.emit("This sight has a single mode", "info")
		return
	Sfx.play("relay_click", -12.0, 0.02)
	# The processor resyncs to the new mode.
	_startup = minf(_startup, 0.6)
	notice.emit("Optic: %s" % String(ThermalOptic.mode_def(selected).get("label", selected)), "info")

func toggle_power() -> void:
	if stack == null:
		return
	switched_on = not switched_on
	Sfx.play("relay_click", -10.0, 0.02)
	if switched_on:
		_startup = 0.0
		Sfx.play("power_on", -20.0, 0.02)
		notice.emit("Optic on", "info")
	else:
		notice.emit("Optic off: backup glass at %d×" % int(forced_zoom() if forced_zoom() > 0.0 else float(WeaponParts.integrated_optic(stack).get("fallback_zoom", 2))), "info")

## One line for the HUD under the lens.
func status_text(zoom: int) -> String:
	if stack == null:
		return ""
	if shown == ThermalOptic.PASSIVE:
		return "%d×  ·  BACKUP GLASS  ·  OFF" % zoom
	var opt := "" if ThermalOptic.band(stack.optic) == "ok" else "  ·  OPTIC %d%%" % roundi(stack.optic * 100.0)
	return "%s  ·  %d×%s" % [String(ThermalOptic.mode_def(shown).get("short", "")), zoom, opt]

func status_warn() -> bool:
	return stack != null and (shown == ThermalOptic.PASSIVE or ThermalOptic.low_battery(stack) or ThermalOptic.band(stack.optic) in ["failures", "dead"])

## Per frame from PlayerWeapons. `open` is how far the scope picture is up (0 = not aiming).
func update(open: float, dt: float, cam: Camera3D, normal_env: Environment) -> void:
	if stack == null:
		_set_imaging(false)
		return
	var was := powered
	powered = ThermalOptic.powered(stack, switched_on, powered)
	if was and not powered and switched_on:
		Sfx.play("relay_click", -14.0)
		if stack.battery <= 0.01:
			notice.emit("Optic battery flat: backup glass only. Fit a new battery", "warn")
		else:
			notice.emit("Optic battery too cold: backup glass only. Warm it or fit a fresh one", "warn")
	elif powered and not was:
		_startup = 0.0
	shown = ThermalOptic.shown_mode(stack, selected, powered)
	var raised := open > 0.0
	if raised and not _raised and powered:
		_startup = 0.0
		Sfx.play("power_on", -22.0, 0.03)
	_raised = raised
	if not raised:
		_set_imaging(false)
		if cam.environment == _env and normal_env != null:
			cam.environment = normal_env
		return
	_startup = minf(1.0, _startup + dt / maxf(0.05, float(cfg().get("startup_s", 0.45))))
	ThermalOptic.drain(stack, shown, dt)
	if powered and ThermalOptic.low_battery(stack):
		if not _low_warned:
			_low_warned = true
			Sfx.play("extract_beep", -18.0, 0.0)
			notice.emit("Optic battery low: %d%%" % roundi(stack.battery * 100.0), "warn")
	else:
		_low_warned = false
	var thermal := ThermalOptic.is_thermal(shown)
	_set_imaging(thermal)
	if thermal:
		cam.cull_mask = (cam.cull_mask | ThermalSignature.PROXY_LAYER) & ~Zone.CHARACTER_LAYER
		cam.environment = thermal_environment()
		_update_t -= dt
		if _update_t <= 0.0:
			_update_t = 1.0 / maxf(1.0, float(cfg().get("update_hz", 10.0)) * float(_enhance().get("update_hz", 1.0)))
			refresh_signatures(cam)
	elif normal_env != null:
		cam.environment = normal_env
	_impair(dt, thermal)
	_push(dt)

## Apparent temperatures for every signature, and the fire bloom for what the scope looks at.
func refresh_signatures(cam: Camera3D) -> void:
	var world: ThermalWorld = Game.raid.thermal if Game.raid != null and Game.raid.get("thermal") != null else null
	var now := world.sim_time if world != null else Time.get_ticks_msec() / 1000.0
	var env: ThermalSample = weapons.player.thermal.env if weapons.player.thermal != null else null
	ambient_c = env.effective_c() if env != null else 15.0
	var rain := env.rain if env != null else 0.0
	var fog := 1.0 if Game.raid != null and String(Game.raid.conditions.get("weather", "")) == "fog" else 0.0
	var eye := cam.global_position
	var fwd := -cam.global_basis.z
	var reach := cam.fov * 0.5 + float(cfg().get("bloom_reach_deg", 14.0))
	var flare := 0.0
	for s in ThermalSignature.registry:
		if s.holder == weapons.player:
			continue
		var at: Vector3 = s.world_position()
		var local := ambient_c
		if world != null:
			world.sample(at, _probe)
			local = _probe.effective_c()
		var surface: float = s.surface_c(local, now)
		s.display(ThermalOptic.apparent_c(surface, ambient_c, eye.distance_to(at), rain, fog), ambient_c)
		if s.is_fire():
			var ang := rad_to_deg(fwd.angle_to(at - eye))
			if ang < reach and _clear(eye, at):
				flare = maxf(flare, 1.0 - ang / reach)
	bloom = flare

func _clear(eye: Vector3, at: Vector3) -> bool:
	var q := PhysicsRayQueryParameters3D.create(eye, at, 1)
	q.exclude = [weapons.player.get_rid()]
	var hit := weapons.player.get_world_3d().direct_space_state.intersect_ray(q)
	return hit.is_empty() or (hit.position as Vector3).distance_to(at) < 1.5

## Damaged optics: noise bursts in any powered mode, imaging dropouts in thermal modes.
func _impair(dt: float, thermal: bool) -> void:
	var imp := ThermalOptic.impairment(stack.optic)
	_burst = maxf(0.0, _burst - dt)
	_fail = maxf(0.0, _fail - dt)
	if not powered:
		return
	if _burst <= 0.0 and _rng.randf() < float(imp.burst) * dt:
		_burst = _rng.randf_range(0.15, 0.5)
	if thermal and _fail <= 0.0 and _rng.randf() < float(imp.fail) * dt:
		_fail = _rng.randf_range(0.25, 0.9)
		Sfx.play("radio_static", -24.0, 0.05)

## What a fitted sensor module improves, if anything.
func _enhance() -> Dictionary:
	return WeaponParts.electronic_optic(stack).get("enhance", {}) if stack != null else {}

func _push(dt: float) -> void:
	if material == null:
		return
	var imp := ThermalOptic.impairment(stack.optic)
	var thermal := ThermalOptic.is_thermal(shown)
	_blink = fmod(_blink + dt, 1.0)
	material.set_shader_parameter("mode", int(MODE_INDEX.get(shown, 1)))
	material.set_shader_parameter("ambient_c", ambient_c)
	material.set_shader_parameter("floor_c", ThermalOptic.floor_c(ambient_c))
	material.set_shader_parameter("span_c", ThermalOptic.span_c(ambient_c))
	material.set_shader_parameter("bloom", bloom if thermal else 0.0)
	var clean := float(_enhance().get("impairment", 1.0))
	# A prototype sensor adds its own grain and warm clutter.
	var clutter := float(WeaponParts.electronic_optic(stack).get("noise", 0.0))
	material.set_shader_parameter("noise", (float(imp.noise) * 0.4 + (0.22 if _burst > 0.0 else 0.0)) * clean + clutter * 0.5)
	material.set_shader_parameter("clutter", clutter if thermal else 0.0)
	material.set_shader_parameter("blur", float(imp.blur) * clean if thermal else 0.0)
	material.set_shader_parameter("mode_marks", 1.0 if ThermalOptic.fitted(stack) else 0.0)
	material.set_shader_parameter("dropout", 1.0 if _fail > 0.0 else 0.0)
	material.set_shader_parameter("startup", _startup if powered else 1.0)
	material.set_shader_parameter("battery", stack.battery)
	material.set_shader_parameter("low_battery", 1.0 if ThermalOptic.low_battery(stack) and _blink > 0.5 else 0.0)
	material.set_shader_parameter("seed", floorf(Time.get_ticks_msec() / 41.0))
	var size := Vector2.ONE * float(weapons.scope_resolution())
	material.set_shader_parameter("texel", Vector2.ONE / size)

## A plain view for imaging: no sky, fog or screen-space effects, so the background stays far below
## the signature range and the proxies are the only thing that reads as heat.
func thermal_environment() -> Environment:
	if _env == null:
		_env = Environment.new()
		_env.background_mode = Environment.BG_COLOR
		_env.background_color = Color(0.0, 0.0, 0.0)
		_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		_env.ambient_light_color = Color(0.5, 0.5, 0.5)
		_env.ambient_light_energy = 0.6
		_env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
		_env.tonemap_exposure = 1.0
		_env.fog_enabled = false
		_env.volumetric_fog_enabled = false
		_env.glow_enabled = false
		_env.sdfgi_enabled = false
		_env.ssao_enabled = false
		_env.ssil_enabled = false
		_env.ssr_enabled = false
	return _env

func _set_imaging(on: bool) -> void:
	if on == _imaging:
		return
	_imaging = on
	ThermalSignature.set_imaging(on)
	if on:
		_update_t = 0.0

func imaging() -> bool:
	return _imaging
