extends Node
## Scoped to the registered raid environment. The global renderer has no
## per-camera ray control. Never let a preview or secondary world take it over.
const Profiles := preload("res://scripts/core/gi_profile.gd")
const Pressure := preload("res://scripts/core/gi_pressure.gd")
var zone: String
var profile := {}
var pressure: Pressure
var _last_usec := 0
var _last_eye := Vector3.ZERO
var _view := ""
var _speed := 0.
var _viewport: RID

func _ready() -> void:
	set_process(false)
	refresh()

func refresh() -> void:
	var world := get_parent() as WorldEnvironment
	var enabled := get_viewport()==get_tree().root and Profiles.supported()
	var selection := int(Graphics.setting("sdfgi"))
	var next := Profiles.resolve(zone,selection,enabled)
	var changed := profile!=next
	if changed:
		if next.is_empty():
			Profiles.restore_global()
		else:
			Profiles.apply_global(next)
		profile = next
	var want_gi := not profile.is_empty()
	if changed or world.environment.sdfgi_enabled!=want_gi:
		Profiles.apply_environment(world.environment,profile)
	var minimum := 16 if int(Graphics.setting("gi_floor"))==16 else 8
	var target := int(Graphics.setting("gi_target"))
	if target not in [60,90,120]: target = 60
	var cap := int(Graphics.setting("fps_limit"))
	if cap>0: target = mini(target,cap)
	if enabled and bool(Graphics.setting("vsync")):
		var hz := DisplayServer.screen_get_refresh_rate(get_window().current_screen)
		if hz>=30.: target = mini(target,roundi(hz))
	var adaptive: bool = OS.is_debug_build() and bool(Graphics.setting("gi_adaptive")) and want_gi and profile.rays>minimum
	if pressure and (changed or not adaptive or minimum!=pressure.floor_rays or not is_equal_approx(pressure.budget,1000./target)):
		if not changed and pressure.rays!=profile.rays:
			RenderingServer.environment_set_sdfgi_ray_count(Profiles.RAYS[profile.rays])
		_stop_sampling()
	if adaptive and not pressure:
		pressure = Pressure.new(profile.rays,minimum,target)
		_viewport = get_viewport().get_viewport_rid()
		RenderingServer.viewport_set_measure_render_time(_viewport,true)
		_last_usec = 0
		set_process(true)

func _stop_sampling() -> void:
	set_process(false)
	RenderingServer.viewport_set_measure_render_time(_viewport,false)
	pressure = null

func _exit_tree() -> void:
	if pressure: _stop_sampling()
	if not profile.is_empty():
		Profiles.restore_global()
		profile.clear()

func _process(_delta: float) -> void:
	var now := Time.get_ticks_usec()
	var dt := (now-_last_usec)*.000001
	_last_usec = now
	var cam := get_viewport().get_camera_3d()
	if not cam or cam.environment or not get_window().has_focus() or not get_parent().environment.sdfgi_enabled:
		pressure.interrupt()
		return
	var mode := _camera_mode(cam)
	var distance := cam.global_position.distance_to(_last_eye)
	_last_eye = cam.global_position
	_speed = distance/maxf(dt,.000001)
	if mode!=_view or distance>25.:
		_view = mode
		pressure.interrupt()
		return
	if pressure.sample(dt,RenderingServer.viewport_get_measured_render_time_gpu(_viewport),
			RenderingServer.viewport_get_measured_render_time_cpu(_viewport)):
		RenderingServer.environment_set_sdfgi_ray_count(Profiles.RAYS[pressure.rays])

func _camera_mode(cam: Camera3D) -> String:
	if not cam: return "loading"
	var parent := cam.get_parent()
	if parent is AircraftView:
		return "flight_chase" if parent.third_person else "cockpit"
	if parent is VehicleView:
		return "drive_chase" if parent.third_person else "drive"
	return "third_person" if parent is DPMView else "foot"

func report() -> Dictionary:
	var data := {"zone":zone,"profile":profile.duplicate(),"adaptive":pressure!=null,
		"view":_camera_mode(get_viewport().get_camera_3d())}
	if pressure:
		data.merge({"speed_mps":_speed,"rays":pressure.rays,"steps":pressure.transitions,
			"gpu_ms":pressure.median_ms if is_finite(pressure.median_ms) else null,"budget_ms":pressure.budget})
	return data
