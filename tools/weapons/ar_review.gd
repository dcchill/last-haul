extends "res://tools/weapons/attachments/ads_review.gd"
## Actual local raid, real ADS, temporary character. A staged SD-4 and door
## exercise the same sight line in recognition, scan and unpowered states.
## godot --path . res://tools/weapons/ar_review.tscn -- ABS_FOLDER woodlands [bench|rain]

const Drone := preload("res://scripts/world/whiteout/watch.gd")
var zone_id: String

func review() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() < 2 or not args[0].is_absolute_path() or args[1] not in Raid.ZONE_IDS or DisplayServer.get_name()=="headless":
		get_tree().quit(2)
		return
	zone_id = args[1]
	folder_path = args[0]
	DirAccess.make_dir_recursive_absolute(folder_path)
	get_window().mode = Window.MODE_WINDOWED
	get_window().size = Vector2i(1920,1080)
	get_window().position = Vector2i(-5000,-5000)
	await get_tree().process_frame
	Profile.save_path = "user://ar_review_%d.json" % OS.get_process_id()
	Profile.new_profile()
	Profile.loadout.unequip("primary")
	Profile.loadout.equip("primary", ItemStack.create("rifle_mcx"))
	Game.settings.merge(Graphics.PRESETS.High,true)
	Game.settings.merge({"psx":false,"blocky_upscale":false,"upscaler":0,"grain":0.0},true)
	Graphics.apply(get_tree())
	ScreenFx.apply()
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	var raid := Raid.new()
	var conditions := Raid.roll_conditions(1,[],zone_id)
	conditions.population = "none"
	conditions.time = "day"
	conditions.climate.start_hour = 9.5
	if zone_id == "woodlands":
		conditions.insertion = "woodlands_northwest"
		conditions.weather = "fog" if args.has("rain") else "clear"
		conditions.climate.precip = ""
		if args.has("rain"):
			conditions.climate.merge({"precip":"rain","precip_rate":.8,"front_start":-120.0,"front_len":1800.0},true)
	elif zone_id == "whiteout":
		conditions.climate.bands = [[0,3]]
		conditions.climate.precip_rate = .75
	elif zone_id == "badlands":
		conditions.weather = "fog"
		conditions.climate.wind = 8.0
	print("CONDITIONS ",conditions)
	raid.setup(conditions)
	add_child(raid)
	while not raid.started:
		await get_tree().process_frame
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	actor = raid.player
	actor.intent_override = DPMIntent.new()
	actor.view.set_third_person(false)
	if raid.zone.has_node("DayCycle"):
		raid.zone.get_node("DayCycle").set_process(false)
	if raid.zone is ZoneOutdoor:
		raid.zone.light_for_hour(9.5)
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(),true)
	await settle(100)
	actor.weapons.set_process(false)
	actor.set_physics_process(false)
	if args.has("bench"):
		await _benchmark()
	else:
		for id in [AROptic.SENTINEL, AROptic.SPECTRE]:
			await _exercise(raid,id)
		if zone_id == "whiteout":
			await _interior(raid)
	Input.action_release("aim")
	print("AR REVIEW ",zone_id," failures ",failures)
	if is_instance_valid(raid):
		raid.queue_free()
		await settle(2)
	# The usual return to the bunker gives wind ambience two seconds to
	# fade. This capture process exits directly, so stop it before shutdown.
	AmbienceManager.stop_ambience(0.0)
	await get_tree().create_timer(.25).timeout
	Profile.delete_save()
	get_tree().quit(int(failures>0))

func _equip(id: String, zoom := false) -> void:
	Input.action_release("aim")
	var gun := ItemStack.create("rifle_mcx")
	if not _fit(gun,id) or (zoom and not _fit(gun,"part_magnifier_3x")):
		push_error("Could not fit "+id)
		failures += 1
		return
	actor.loadout.unequip("primary")
	actor.loadout.equip("primary",ItemStack.from_dict(JSON.parse_string(JSON.stringify(gun.to_dict()))))
	actor.weapons.equip_initial()
	_advance(46)
	Input.action_press("aim")
	_advance(38)

func _shot(label: String, active := true, contacts := -1) -> void:
	await settle(4)
	var w := actor.weapons
	var display := w.ar_display
	var live: bool = display._current != null
	var n := 0
	if live:
		n = display._current.get_shader_parameter("count")
	print("LENS ",label," active ",live," contacts ",n," mode ",AROptic.mode(display.part)," ads ",w.ads_t," eye ",actor.camera.current)
	if active != live or (contacts>=0 and n != contacts) or (live and not actor.camera.current):
		failures += 1
		push_error("Unexpected state "+label)
	save(folder_path,label)

func _exercise(raid: Raid, id: String) -> void:
	var prefix: String = id.trim_prefix("part_ar_") + "_"
	_equip(id)
	var w := actor.weapons
	var eye := actor.camera
	var unit := w.ar_display.part
	await _shot(prefix+"day",true,0)
	var pos := eye.global_transform * Vector3(.65,0,-12)
	var drone := Drone.new()
	drone.assemble(pos,"SD-4",true)
	raid.add_child(drone)
	drone.global_position = pos
	await get_tree().physics_frame
	await get_tree().physics_frame
	_advance(8)
	await _shot(prefix+"visible",true,1)
	if OS.get_cmdline_user_args().has("chase"):
		Input.action_release("aim")
		_advance(40)
		actor.view.set_third_person(true)
		_advance(32)
		await _shot(prefix+"chase",false)
		Input.action_press("aim")
		_advance(3)
		await _shot(prefix+"raising",false)
		_advance(36)
		await _shot(prefix+"handoff",true,1)
		Input.action_release("aim")
		_advance(1)
		await _shot(prefix+"lowering",false)
		_advance(36)
		await _shot(prefix+"back",false)
		if not actor.view.chase.current:
			failures += 1
		actor.view.set_third_person(false)
		Input.action_press("aim")
		_advance(40)
	var panel := Door.new()
	panel.setup(1.8,2.45,"wood")
	raid.add_child(panel)
	panel.global_transform = eye.global_transform * Transform3D(Basis.IDENTITY,Vector3(-.9,-1.3,-6))
	await get_tree().physics_frame
	await get_tree().physics_frame
	_advance(1)
	await _shot(prefix+"blocked",true,0)
	if id == AROptic.SPECTRE:
		AROptic.press(unit,"mode")
		_advance(5)
		await _shot(prefix+"scan",true,1)
		_advance(16)
		await _shot(prefix+"quiet",true,0)
		AROptic.press(unit,"mode")
		AROptic.press(unit,"mode")
	panel.queue_free()
	await get_tree().physics_frame
	await get_tree().physics_frame
	for style in 3:
		AROptic.press(unit,"color")
		AROptic.press(unit,"reticle")
		_advance(5)
		await _shot(prefix+"pattern"+str(style),true,1)
	Input.action_press("optic_power")
	_advance(1)
	Input.action_release("optic_power")
	await settle(2)
	_advance(5)
	await _shot(prefix+"press",false)
	_advance(12)
	await _shot(prefix+"off",false)
	Input.action_press("optic_power")
	_advance(1)
	Input.action_release("optic_power")
	await settle(2)
	_advance(5)
	await _shot(prefix+"boot",true,0)
	_advance(28)
	if w.grip_hands.channels[0].owner != &"":
		failures += 1
	unit.battery = .07
	_advance(3)
	await _shot(prefix+"low",true,1)
	unit.battery = .000000001
	_advance(2)
	await _shot(prefix+"flat",false)
	_equip(id,true)
	drone.global_position = eye.global_transform * Vector3(.28,0,-16)
	await get_tree().physics_frame
	_advance(7)
	await _shot(prefix+"zoom",true,1)
	var second := Door.new()
	second.setup(1.8,2.45,"wood")
	raid.add_child(second)
	second.global_transform = Transform3D(actor.global_basis,eye.global_transform * Vector3(-.9,-1.3,-6))
	await get_tree().physics_frame
	await get_tree().physics_frame
	_advance(1)
	await _shot(prefix+"zoom_blocked",true,0)
	if id == AROptic.SPECTRE:
		AROptic.press(w.ar_display.part,"mode")
		_advance(4)
		await _shot(prefix+"zoom_scan",true,1)
		AROptic.press(w.ar_display.part,"mode")
		_advance(1)
		await _shot(prefix+"zoom_basic",true,0)
		AROptic.press(w.ar_display.part,"mode")
	second.queue_free()
	await get_tree().physics_frame
	await get_tree().physics_frame
	w._toggle_riser()
	_advance(3)
	await _shot(prefix+"flip",false)
	_advance(14)
	await _shot(prefix+"open",true,1)
	Input.action_release("aim")
	_advance(1)
	await _shot(prefix+"release",false)
	_advance(38)
	await _shot(prefix+"hip",false)
	drone.queue_free()
	_equip(id)
	if raid.zone is ZoneOutdoor:
		raid.zone.light_for_hour(22.0)
		await settle(40)
		_advance(24)
		await _shot(prefix+"night")
		actor.flashlight.visible = true
		await settle(16)
		_advance(18)
		await _shot(prefix+"torch")
		actor.flashlight.visible = false
		raid.zone.light_for_hour(9.5)
		await settle(45)

func _interior(raid: Raid) -> void:
	# Existing underground B2 corridor, away from the moving lift.
	var w := actor.weapons
	actor.global_position = Vector3(0,64.14,184)
	actor._yaw = 0
	actor._pitch = 0
	actor.rotation.y = 0
	actor.head.rotation.x = 0
	actor.velocity = Vector3.ZERO
	raid.zone.update_visited(actor.global_position)
	await settle(100)
	for id in [AROptic.SENTINEL, AROptic.SPECTRE]:
		var prefix: String = id.trim_prefix("part_ar_") + "_"
		_equip(id)
		await _shot(prefix+"interior")
		actor.flashlight.visible = true
		_advance(15)
		await _shot(prefix+"lamp")
		w.set_process(true)
		actor.set_physics_process(true)
		actor.intent_override.move = Vector2(.5,-.85)
		var start := actor.global_position
		await get_tree().create_timer(.36).timeout
		w.add_sway(Vector2(70,-38))
		actor.turn_camera(Vector2(6,-2))
		await _shot(prefix+"stride")
		print("STRIDE ",actor.global_position.distance_to(start))
		if actor.global_position.distance_to(start) < .1:
			failures += 1
		w._apply_shot_recoil()
		await _shot(prefix+"recoil")
		actor.intent_override.move = Vector2.ZERO
		await get_tree().create_timer(.45).timeout
		w.set_process(false)
		actor.set_physics_process(false)
		actor.flashlight.visible = false

func _benchmark() -> void:
	for id in ["part_holo_compact",AROptic.SENTINEL,AROptic.SPECTRE,AROptic.SENTINEL,"part_holo_compact"]:
		_equip(id)
		if id == AROptic.SPECTRE:
			AROptic.press(actor.weapons.ar_display.part,"mode")
		actor.weapons.set_process(true)
		await settle(80)
		await measure(id)
		actor.weapons.set_process(false)
