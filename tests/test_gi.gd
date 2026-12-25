extends RefCounted

const GI := preload("res://scripts/core/gi_profile.gd")
const Pressure := preload("res://scripts/core/gi_pressure.gd")
var t

func test_saved_ids_and_defaults() -> void:
	var old := ConfigFile.new()
	old.set_value("settings","sdfgi",2)
	Game.migrate_settings(old)
	t.eq(old.get_value("settings","sdfgi"),GI.Quality.ULTRA,"old High GI retains full resolution")
	t.eq(Graphics.PRESETS.Ultra.sdfgi,GI.Quality.ULTRA,"Ultra preset")
	t.eq(Graphics.DEFAULTS.sdfgi,GI.Quality.OFF,"default stays off")
	t.eq(Graphics.DEFAULTS.gi_adaptive,false,"no automatic adaptation")
	t.eq(GI.resolve("woodlands",1,true).rays,8,"old Low retains eight rays")
	t.check(GI.resolve("woodlands",2,false).is_empty(),"renderer wins over Ultra")
	t.check(GI.resolve("bunker",2,true).is_empty(),"bunker is independent")
	t.check(GI.resolve("badlands",33,true).is_empty(),"unknown tier")
	t.check(GI.resolve("badlands",1,true,10.).is_empty(),"camera too short")

func test_profiles_and_server_enums() -> void:
	t.eq(GI.RAYS[16],RenderingServer.ENV_SDFGI_RAY_COUNT_16,"ray count uses enum")
	t.eq(GI.UPDATE[8],RenderingServer.ENV_SDFGI_UPDATE_LIGHT_IN_8_FRAMES,"update uses enum")
	t.eq(GI.CONVERGE[20],RenderingServer.ENV_SDFGI_CONVERGE_IN_20_FRAMES,"convergence uses enum")
	var env := Environment.new()
	for zone in Raid.ZONE_IDS+["future"]:
		for q in GI.CHOICES:
			var p := GI.resolve(zone,q[1],true)
			GI.apply_environment(env,p)
			t.eq(env.sdfgi_enabled,q[1]!=0,"enable "+zone)
			if p.is_empty(): continue
			t.check(p.rays in GI.RAYS and p.update in GI.UPDATE and p.converge in GI.CONVERGE,"valid server controls")
			t.check(is_equal_approx(env.sdfgi_max_distance,p.cell*(64<<int(p.cascades))),"engine distance")
			t.check(env.sdfgi_max_distance<=(96. if zone=="whiteout" else 600.),"stable far plane "+zone)
			t.eq(env.sdfgi_use_occlusion,true,"preserve enclosure")
			t.eq(p.half,q[1]!=2,"Ultra full resolution")

func _seconds(state: Pressure, seconds: int, gpu: float, cpu := 3., dt := .02) -> void:
	for i in roundi(seconds/dt):
		state.sample(dt,gpu,cpu)

func test_sustained_pressure_and_recovery() -> void:
	var state := Pressure.new(32,8,60)
	_seconds(state,4,20.)
	t.eq(state.rays,32,"short overload")
	_seconds(state,1,20.)
	t.eq(state.rays,16,"one step")
	_seconds(state,11,20.)
	t.eq(state.rays,16,"cooldown")
	_seconds(state,10,20.)
	t.eq(state.rays,8,"floor")
	_seconds(state,14,12.)
	t.eq(state.rays,8,"slow recovery")
	_seconds(state,1,12.)
	t.eq(state.rays,16,"recover one step")
	_seconds(state,16,12.)
	t.eq(state.rays,32,"back to selected ceiling")
	t.eq(state.transitions,4,"no extra writes")

func test_no_false_transitions() -> void:
	var state := Pressure.new(32,16,60)
	for bad in [0.,-1.,INF,NAN,17.]:
		_seconds(state,6,bad)
	_seconds(state,6,20.,0.)
	_seconds(state,6,20.,NAN)
	_seconds(state,10,20.,23.)
	_seconds(state,10,20.,2.,.05)
	t.eq(state.rays,32,"unavailable, CPU stalls, near threshold")
	for i in 500:
		state.sample(.02,21. if i%50==0 else 15.,2.)
	t.eq(state.rays,32,"isolated spikes")
	_seconds(state,30,20.)
	t.eq(state.rays,16,"user floor")
	_seconds(state,18,0.)
	t.eq(state.rays,16,"missing samples cannot restore")
	state.interrupt()
	t.check(is_nan(state.median_ms),"discontinuity clears timing history")

func test_moving_geometry_and_light_exceptions() -> void:
	var car := AnimatableBody3D.new()
	var mesh := MeshInstance3D.new()
	var flash := SpotLight3D.new()
	flash.shadow_enabled = true
	flash.light_energy = 4.
	car.add_child(mesh)
	car.add_child(flash)
	Graphics.on_node_added(mesh)
	Graphics.on_node_added(flash)
	t.eq(mesh.gi_mode,GeometryInstance3D.GI_MODE_DYNAMIC,"lift leaves no static contributor")
	t.eq(flash.light_bake_mode,Light3D.BAKE_DISABLED,"moving lamp direct only")
	t.check(flash.shadow_enabled and flash.light_energy==4.,"direct controls untouched")
	flash.set_meta("gi_light","bounce")
	Graphics.on_node_added(flash)
	t.eq(flash.light_bake_mode,Light3D.BAKE_DYNAMIC,"deliberate moving bounce")
	var debris := MultiMeshInstance3D.new()
	debris.set_meta("gi_receiver_only",true)
	Graphics.on_node_added(debris)
	t.eq(debris.gi_mode,GeometryInstance3D.GI_MODE_DISABLED,"receiver override")
	var structure := MeshInstance3D.new()
	Graphics.on_node_added(structure)
	t.eq(structure.gi_mode,GeometryInstance3D.GI_MODE_STATIC,"preserve static shell")
	structure.free()
	debris.free()
	car.free()

func test_raid_lifetime_and_preview() -> void:
	var previous := Game.settings.duplicate(true)
	Game.settings.merge({"gi_adaptive":true,"sdfgi":2,"gi_floor":16},true)
	var viewport := SubViewport.new()
	viewport.own_world_3d = true
	t.add_child(viewport)
	var world := WorldEnvironment.new()
	world.environment = Environment.new()
	viewport.add_child(world)
	var sun := DirectionalLight3D.new()
	viewport.add_child(sun)
	Graphics.register(world,sun,"woodlands")
	t.check(not world.environment.sdfgi_enabled,"preview viewport never owns GI")
	viewport.free()
	world = WorldEnvironment.new()
	world.environment = Environment.new()
	t.add_child(world)
	sun = DirectionalLight3D.new()
	t.add_child(sun)
	Graphics.register(world,sun,"woodlands")
	var session := world.get_node("RaidGI") as Graphics.Session
	t.eq(session.is_processing(),OS.is_debug_build() and GI.supported(),"adaptive sampler requires hardware")
	t.eq(world.environment.sdfgi_enabled,GI.supported(),"effective renderer capability")
	var sampler := session.pressure
	session.refresh()
	t.eq(sampler,session.pressure,"unrelated settings preserve history")
	Game.settings.gi_adaptive = false
	session.refresh()
	t.check(not session.is_processing() and not session.pressure,"fixed mode stops sampling")
	Game.settings.sdfgi = 0
	session.refresh()
	t.check(session.profile.is_empty() and not world.environment.sdfgi_enabled,"off releases profile")
	Game.settings.sdfgi = 3
	session.refresh()
	world.free()
	sun.free()
	Game.settings.merge(previous,true)

func test_secondary_camera_isolation() -> void:
	var source := Environment.new()
	GI.apply_environment(source,GI.resolve("woodlands",2,true))
	source.tonemap_exposure = 1.25
	source.fog_enabled = true
	var preview := GI.secondary_environment(source)
	t.check(source.sdfgi_enabled and not preview.sdfgi_enabled,"only primary viewport runs GI")
	t.check(preview.fog_enabled and preview.tonemap_exposure==1.25,"preview preserves grade")
	preview.tonemap_exposure = 1.
	t.eq(source.tonemap_exposure,1.25,"scope changes isolated")

func test_ssao_uses_authored_light_affect() -> void:
	var previous: int = Game.settings.ssao
	var env := Environment.new()
	env.ssao_light_affect = 0.3
	env.ssao_radius = 0.86
	env.ssao_intensity = 1.63
	for tier in [3, 0, 2]:
		Game.settings.ssao = tier
		Graphics.apply_env(env)
		t.eq(env.ssao_enabled, tier > 0, "SSAO follows live quality selection")
		t.eq(env.ssao_ao_channel_affect, 1.0, "environment AO reaches directly lit materials")
		t.check(is_equal_approx(env.ssao_light_affect, 0.3), "preserve authored light affect")
		t.check(is_equal_approx(env.ssao_radius, 0.86) and is_equal_approx(env.ssao_intensity, 1.63), "preserve authored radius and intensity")
	Game.settings.ssao = previous

func test_one_second_windows() -> void:
	var state := Pressure.new(32,16,60)
	for i in 8:
		_seconds(state,1,20.,3.,.25)
	t.eq(state.rays,32,"four samples cannot establish pressure")
	for i in 500:
		state.sample(.02,0. if i%3==0 else 22.,3.)
	t.eq(state.rays,32,"more than one fifth missing invalidates pressure")
	_seconds(state,4,20.)
	state.sample(.5,20.,3.)
	_seconds(state,3,20.)
	t.eq(state.rays,32,"pause breaks sustained load")

func test_graphics_change_after_leaving_menu() -> void:
	var menu := preload("res://scripts/ui/main_menu.gd").new()
	var holder := VBoxContainer.new()
	t.add_child(holder)
	var previous := Game.settings_changed.get_connections().size()
	menu._slider(holder,"Render scale","render_scale",.25,1.)
	t.eq(Game.settings_changed.get_connections().size(),previous+1,"live menu receives changes")
	holder.free()
	t.eq(Game.settings_changed.get_connections().size(),previous,"leaving menu releases settings callback")
	menu.free()
