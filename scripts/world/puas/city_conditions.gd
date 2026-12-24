extends "city_walk.gd"
## Separate wet-weather rehearsal. Walk the normal doors and slopes, hold an
## infected listener in the staff office and repeat one quiet step at the
## same range. A fresh listener removes awareness left by the last noise.
var contacts := []
var voices := 0
var street_db := 0.


func _survey_cover() -> void:
	var sample := ThermalSample.new()
	var rooms := 0
	var fronts := 0
	var volumes := 0
	for row: Dictionary in raid.buildings.values():
		var lot: Dictionary = raid.zone.lots[row.plan.id]
		volumes += lot.shelter.size()
		rooms += lot.rooms.size()
		for box: AABB in lot.shelter:
			raid.thermal.sample(row.host.to_global(box.get_center()),sample)
			_check(sample.volume != null and sample.rain == 0. and sample.shelter == 1.,
				"room cover at %s %s" % [row.plan.id,box.get_center()])
		if row.plan.access == "inaccessible":
			continue
		var at: Vector3 = row.host.to_global(raid.point(row.plan.spawn)) + Vector3.UP
		raid.thermal.sample(at,sample)
		_check(sample.volume == null and sample.rain > .65 and sample.shelter == 0.,
			"street exposure at %s %s" % [row.plan.id,at])
		fronts += 1
	_check(volumes == raid.thermal.rooms_by_id.size() and fronts > 0,"all active chambers")
	if DisplayServer.get_name() != "headless":
		_check(raid.thermal.covers == volumes,"collision boxes for the weather emitters")
	print("CITY cover rooms=",rooms," streets=",fronts," supports=",volumes)


func _reading(tag: String, room := "") -> void:
	await _ticks(68)
	var sample: ThermalSample = player.thermal.env
	var outside := room.is_empty()
	if outside:
		_check(sample.volume == null and sample.rain > .65 and sample.shelter == 0.
			and sample.wind > 1.,tag + " receives the front")
	else:
		_check(sample.volume != null and sample.volume.label == plan.id + "/" + room
			and sample.shelter == 1. and sample.rain == 0. and sample.wind < raid.thermal.state.wind
			and sample.air_c > raid.thermal.state.ambient_c + .2,tag + " dry interior with buffered air")
	_check(is_finite(player.thermal.body.core_c) and not player.dead,tag + " thermal model")
	var sound := ""
	if DisplayServer.get_name() != "headless":
		var fx := player.thermal.get_node("ThermalFx") as ThermalFx
		var db := fx._rain_audio.volume_db
		if tag == "street":
			street_db = db
		_check(fx._rain.emitting == outside and not fx._snow.emitting and fx._rain_audio.playing
			and is_equal_approx(street_db-db, 0. if outside else 9.),tag + " particles and rain loop")
		sound = " rain_dB=%.2f emitting=%s" % [db,fx._rain.emitting]
	print("CITY weather %s rain=%.2f shelter=%.2f wind=%.2f air_C=%.3f wetness=%.5f core_C=%.4f%s" % [
		tag,sample.rain,sample.shelter,sample.wind,sample.air_c,player.thermal.wetness,player.thermal.body.core_c,sound])
	await _capture(tag)


func _voice(child: Node) -> void:
	if child is AudioStreamPlayer3D and child.stream in Sfx.variants("door_open"):
		_check(child.bus == "SFX" and child.max_distance > 0.,"spatial door cue")
		voices += 1


func _listener() -> Infected:
	var listener := raid.spawn_infected("stalker",_world(-5.25,-11.84))
	listener.set_physics_process(false)
	return listener


func _listen(tag: String, open: bool) -> void:
	await _go(-5.25,-8.08)
	player.intent_override.crouch = true
	await _ticks(26)
	var actor := _listener()
	var position := player.global_position
	var ear := actor.eye_pos()
	var clear := actor.line_of_sight(ear,position+Vector3.UP*.5)
	var blocked := not actor.line_of_sight(ear,position+Vector3.UP*.5+site.global_basis.x*1.8)
	# Publish a calibrated single real crouch step while stationary. Radius
	# comes from the active surface, clothing, load and player condition.
	player._step_noise()
	var event: Dictionary = Stimuli.recent.back()
	var distance := actor.global_position.distance_to(position)
	var reach: float = event.radius * actor.hearing_mult()
	var heard := actor.state == Infected.S.INVESTIGATE and actor.reason == "heard footstep"
	print("CITY hearing %s range_m=%.2f reach_m=%.2f clear=%s wall=%s response=%s" % [
		tag,distance,reach,clear,blocked,actor.reason])
	_check(player.crouching and event.kind == "footstep" and event.source == player
		and event.pos == position and distance < reach and distance > reach*.5,tag + " in weak hearing range")
	_check(heard == open and clear == open and blocked and (open or actor.awareness == 0.),
		tag + " acoustic path follows the moving panel")
	raid.clear_infected()
	player.intent_override.crouch = false
	await _ticks(26)


func _door(id: String, room: String) -> void:
	var volume: ThermalVolume = raid.thermal.rooms_by_id[plan.id + "/" + room]
	var initial := volume.target_c(raid.thermal.state)
	var air := volume.air_c
	var before := voices
	var ear := _listener() if id == "staff" else null
	await _toggle(id)
	var door := site.get_node("Door_" + id) as Door
	var target := volume.target_c(raid.thermal.state)
	print("CITY air %s target_C=%.3f -> %.3f air_C=%.4f -> %.4f voices=%d" % [
		id,initial,target,air,volume.air_c,voices])
	_check(voices == before+1, id + " single sound")
	_check((target-initial) * (-1. if door.is_open else 1.) > .04 and absf(volume.air_c-air) < .1,
		id + " air exchange changes before room temperature")
	if ear:
		_check(ear.reason == "heard door" and ear.investigate_pos == door.global_position,
			id + " attracted office listener")
		var sample := ThermalSample.new()
		raid.thermal.sample(door.doorway_center(),sample)
		_check(sample.rain == 0. and sample.shelter == 1.,"dry interior threshold")
		raid.clear_infected()
		await _ticks(3)


func _record(body: Node, point: Vector3) -> void:
	contacts.append({"body":body,"point":point})


func _coatings() -> void:
	var args := OS.get_cmdline_user_args()
	var tier := 0 if "puas-off" in args else (1 if "puas-low" in args else 2)
	var applied := 0
	var slots := 0
	for key: String in raid.buildings:
		var host: Node3D = raid.buildings[key].host
		var receiver := raid.zone.get_node_or_null("Wear_" + key) as Binding.Detail.Receiver
		if tier == 0:
			_check(not receiver,key + " disabled detail")
			continue
		var shell := host.get_node("Shell")
		var masonry := host.get_node("Solid_concrete")
		_check(receiver != null and receiver.quality == tier and receiver.warnings.is_empty()
			and receiver.receivers.has(shell) and receiver.receivers.has(masonry)
			and receiver.receivers[masonry] == receiver.receivers[shell]
			and raid.ballistics.surface_impact.is_connected(receiver.impact),key + " wall receiver")
		_check(receiver.weather.x > .5 and not receiver.materials.is_empty(),key + " accumulated rain")
		for finish: ShaderMaterial in receiver.materials.values():
			var wetness: Vector3 = finish.get_shader_parameter("ped_weather")
			_check(wetness.x > .1 and wetness.y == 0.,key + " weather in material")
			slots += 1
		applied += 1
	# Same sight line across the return route for all tiers. Use a live
	# projectile without actor damage to hit the masonry under the front glass.
	raid.ballistics.surface_impact.connect(_record)
	var start := player.eye_pos()
	var to := _world(-2.25,0.,.32)
	raid.ballistics.fire(start,start.direction_to(to),{},"",player,start,false,false,true)
	await _ticks(10)
	_check(contacts.size() == 1 and contacts[0].body == site.get_node("Solid_concrete")
		and contacts[0].point.distance_to(to) < .06,"single masonry impact")
	var at: Vector3 = contacts[0].point
	var affected := 0
	for key: String in raid.buildings:
		var mesh: MeshInstance3D = raid.buildings[key].host.get_node("Shell/Shell")
		var mark = mesh.get_instance_shader_parameter("ped_hit")
		if tier and key == plan.id:
			_check(mark != null and mark.is_equal_approx(Vector4(at.x,at.y,at.z,1.)),key + " local impact")
			affected += 1
		else:
			_check(mark == null or mark == Vector4.ZERO,key + " no spurious impact")
	print("CITY coating tier=",tier," active=",applied," wet_materials=",slots,
		" contact=",at," marked=",affected)
	await _ticks(40)


func run(session: Raid) -> void:
	raid = session
	player = raid.player
	plan = raid.plan
	site = raid.buildings[plan.id].host
	tablet = raid.inventory_ui
	player.intent_override = DPMIntent.new()
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("city-route="):
			evidence = arg.trim_prefix("city-route=")
			_check(evidence.is_absolute_path() and DisplayServer.get_name() != "headless"
				and DirAccess.make_dir_recursive_absolute(evidence) == OK,"graphical evidence directory")
			Game.settings.show_fps = false
			ScreenFx.apply()
			get_window().content_scale_size = Vector2i(1920,1080)
			get_window().content_scale_mode = Window.CONTENT_SCALE_MODE_VIEWPORT
			get_window().content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP
	await _ticks(40)
	_check(Profile.save_path != Profile.DEFAULT_PATH and Profile.raid_in_progress
		and plan.id == "main_1801" and raid.thermal.climate.id == "cold_rain", "wet-market admission")
	raid.child_entered_tree.connect(_voice)
	_survey_cover()
	var start_wet: float = player.thermal.wetness
	await _reading("street")
	_check(player.thermal.wetness > start_wet,"rain wets player")
	await _go(1.15,-1.83,true)
	await _go(.65,-1.83)
	await _go(.65,-5.18)
	await _reading("sales","sales")
	await _go(.65,-8.08)
	await _listen("closed",false)
	await _go(-5.25,-8.78)
	await _door("staff","office")
	await _listen("open",true)
	await _go(-5.25,-11.84)
	await _reading("office","office")
	await _go(-5.25,-8.78)
	await _door("staff","office")
	await _listen("reclosed",false)
	await _go(3.2,-8.08)
	await _go(3.2,-12.32)
	await _go(5.92,-12.32)
	await _reading("service_closed","receiving")
	await _door("delivery","receiving")
	await _reading("service_open","receiving")
	await _go(8.94,-12.32,true)
	await _door("delivery","receiving")
	await _reading("apron")
	await _go(10.,-12.32,true)
	await _go(10.,2.85,true)
	await _go(1.15,2.85,true)
	_check(voices == 4 and raid.infected.is_empty(),"listeners retired after four door sounds")
	if "city-contact" in OS.get_cmdline_user_args():
		await _coatings()
	print("CITY WALK PASS ",JSON.stringify({"id":plan.id,"checks":checks,"metres":snappedf(route_m,.01),
		"storage_views":0,"door_transitions":door_transitions,"voices":voices}))
	get_tree().quit()
