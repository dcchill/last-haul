extends Node3D
## A repeatable local gameplay route using the real player in the movement range
## or the real Woodlands raid. Run with a fixed FPS for comparable pose traces.
var player: Player
var raid: Raid
var trace: FileAccess
var events: FileAccess
var elapsed := 0.0
var frame := 0
var folder := ""
var film := false
var item: ItemStack
var duration := 17.0
var tablet := false
var measure_pose := false
var third_shot := false

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() < 2 or not args[0].is_absolute_path() or not ItemDB.items.get(args[1], {}).has("weapon"):
		printerr("Usage: -- absolute-output-folder weapon-id [film] [raid] [alternate] [low] [tablet] [perf] [contacts]")
		get_tree().quit(2)
		return
	folder = args[0]
	film = args.has("film") and DisplayServer.get_name() != "headless"
	tablet = args.has("tablet")
	third_shot = args.has("tp_fire")
	measure_pose = args.has("perf")
	duration = 34.0 if measure_pose else 17.0
	DirAccess.make_dir_recursive_absolute(folder)
	Profile.save_path = "user://weapon_replay_%d.json" % OS.get_process_id()
	Profile.new_profile()
	seed(51841)
	Game.settings.merge(Graphics.PRESETS.Low if args.has("low") else Graphics.PRESETS.High, true)
	Game.settings.merge({"start_third_person":false,"fov":80.0,"head_bob":true,"ui_reduce_motion":false,
		"aim_preset":"hybrid","aim_free_mode":"hold","aim_free_intensity":1.0,"aim_inertia":1.0,"aim_procedural":1.0,
		"aim_camera":1.0,"aim_roll":1.0,"psx":false,"grain":0.0,"upscaler":0,"vsync":false,"fps_limit":0,"fps_background":0}, true)
	Graphics.apply(get_tree())
	ScreenFx.apply()
	item = ItemStack.create(args[1])
	if args.has("alternate"):
		var bag := InvGrid.new(10, 10)
		var original := WeaponParts.signature(item)
		if item.id == "rifle_ak47":
			for id in ["part_ak_zenit_liderhg", "part_ak_zenit_b13", "part_ak_zenit_rl1", "part_vzor4"]:
				var part := ItemStack.create(id)
				bag.add_auto(part)
				var error := WeaponParts.fit(item, part, [bag])
				if not error.is_empty():
					printerr("Could not fit alternate test build: ", id, " ", error)
					get_tree().quit(2)
					return
		else:
			var ids := ItemDB.items.keys()
			ids.sort()
			for slot in ["under", "optic"]:
				for id in ids:
					if ItemDB.items[id].get("part", {}).get("slot", "") != slot or (item.parts.has(slot) and item.parts[slot].id == id):
						continue
					var part := ItemStack.create(id)
					if WeaponParts.refusal(item, part).is_empty() and bag.add_auto(part) and WeaponParts.fit(item, part, [bag]).is_empty():
						break
		if WeaponParts.signature(item) == original:
			printerr("Alternate build is identical to the factory build")
			get_tree().quit(2)
			return

	item.rounds = mini(8, int(WeaponParts.effective(item).mag))
	for slot in ["primary", "secondary"]:
		Profile.loadout.unequip(slot)
	Profile.loadout.equip(ItemDB.weapon(item.id).slot, item)
	Profile.loadout.add_auto(ItemStack.create(item.ammo_type, 20))
	if args.has("raid"):
		raid = Raid.new()
		var conditions := Raid.roll_conditions(51841, [], "woodlands")
		var climate := Climate.roll(51841, "day")
		climate.start_hour = 9.5
		climate.precip = ""
		conditions.merge({"insertion":"woodlands_northwest","time":"day","weather":"clear","climate":climate},true)
		raid.setup(conditions)
		add_child(raid)
		while not raid.started:
			await get_tree().process_frame
		player = raid.player
	else:
		var arena := DPMArena.new()
		add_child(arena)
		player = arena.player
	player.view.set_third_person(false)
	player.intent_override = DPMIntent.new()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	await get_tree().create_timer(5.0 if measure_pose else 2.0).timeout
	if player.weapons.stack != item:
		printerr("Unexpected equipped weapon")
		get_tree().quit(2)
		return
	var metadata := FileAccess.open(folder.path_join("manifest.json"),FileAccess.WRITE)
	metadata.store_string(JSON.stringify({"args":args,"engine":Engine.get_version_info(),"seed":51841,
		"renderer":RenderingServer.get_current_rendering_method(),"gpu":RenderingServer.get_video_adapter_name(),
		"viewport":str(get_viewport().get_visible_rect().size),"command":OS.get_cmdline_args(),
		"settings":Game.settings,"item":item.to_dict(),"conditions":raid.conditions if raid else {},
		"processor":OS.get_processor_name(),"duration":duration},"\t"))
	metadata.close()
	trace = FileAccess.open(folder.path_join("trace.csv"),FileAccess.WRITE)
	events = FileAccess.open(folder.path_join("events.csv"),FileAccess.WRITE)
	trace.store_line("frame,time,dt,state,rounds,reserve,shots,ads,speed,pitch,yaw,pos_x,pos_y,pos_z,rot_x,rot_y,rot_z,scale_x,scale_y,scale_z,eye,sight_x,sight_y,draw_ms,cpu_ms,gpu_ms,weapon_pose_us,body_pose_us,physics_ms,ram,vram,wrist_l_mm,wrist_r_mm,player_x,player_y,player_z,tablet")
	if measure_pose:
		player.weapons.set("_profile_pose", true)
		player.body.set("_profile_pose", true)
	events.store_line("time,shot,rounds")
	player.weapons.fired.connect(func(_id): events.store_line("%.6f,%d,%d" % [elapsed,player.weapons.shots_fired,item.rounds]))
	var viewport := get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(viewport,true)
	var last_draw := Time.get_ticks_usec()
	while elapsed < duration:
		await get_tree().process_frame
		var dt := get_process_delta_time()
		drive(fposmod(elapsed, 17.0),dt)
		elapsed += dt
		if film or DisplayServer.get_name() != "headless":
			await RenderingServer.frame_post_draw
		var now := Time.get_ticks_usec()
		var w := player.weapons
		if not w.model or player.dead:
			printerr("Replay lost weapon or player")
			get_tree().quit(1)
			return
		var pose := w.model.transform
		var angles := pose.basis.get_euler()
		var scale := pose.basis.get_scale()
		var sight := player.camera.unproject_position(w.model.get_node("Sight").global_position)
		var wrists := Vector2(-1,-1)
		if args.has("contacts") and is_instance_valid(w.arms) and w.arms.is_visible_in_tree() and w.grip_hands:
			for i in 2:
				var target: Transform3D = w.grip_hands.left if i == 0 else w.grip_hands.right
				var actual := w.arms.rig.global_transform * w.arms.rig.get_bone_global_pose(w.arms._chains[i][4]).origin
				wrists[i] = actual.distance_to(w.model.global_transform * target.origin) * 1000.0
		trace.store_csv_line(PackedStringArray([str(frame),str(elapsed),str(dt),w.state,str(item.rounds),str(w.reserve_count()),str(w.shots_fired),str(w.ads_t),str(player.velocity.length()),str(player._pitch),str(player._yaw),str(pose.origin.x),str(pose.origin.y),str(pose.origin.z),str(angles.x),str(angles.y),str(angles.z),str(scale.x),str(scale.y),str(scale.z),str(player.head.position.y),str(sight.x),str(sight.y),str((now-last_draw)*0.001),str(RenderingServer.viewport_get_measured_render_time_cpu(viewport)),str(RenderingServer.viewport_get_measured_render_time_gpu(viewport)),str(w.get("_pose_usec") if measure_pose else 0),str(player.body.get("_pose_usec") if measure_pose else 0),str(Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)*1000.0),str(OS.get_static_memory_usage()),str(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)),str(wrists.x),str(wrists.y),str(player.position.x),str(player.position.y),str(player.position.z),str(player.tablet_active)]))
		last_draw = now
		if film:
			get_viewport().get_texture().get_image().save_jpg(folder.path_join("%04d.jpg" % frame),0.88)
		frame += 1
	Input.action_release("aim")
	Input.action_release("fire")
	Profile.delete_save()
	print("REPLAY ",args[1]," ",frame," frames ",player.weapons.shots_fired," shots ",item.rounds," rounds")
	get_tree().quit()

func drive(t: float, dt: float) -> void:
	var intent := player.intent_override
	intent.move = Vector2.ZERO
	intent.sprint = false
	intent.crouch = t >= 4.0 and t < 4.7
	if t >= 1.0 and t < 2.0:
		intent.move = Vector2.UP
	elif t >= 2.0 and t < 2.6:
		intent.move = Vector2.RIGHT
	elif t >= 2.6 and t < 3.2:
		intent.move = Vector2.LEFT
	elif t >= 3.2 and t < 4.0:
		intent.sprint = true
		intent.move = Vector2.UP
	if t >= 2.0 and t < 2.6:
		player.weapons.add_sway(Vector2(125.0*dt,0))
		player.turn_camera(Vector2(12.0*dt,0))
	if t >= 4.9 and t < 5.5 or t >= 5.7 and t < 7.1:
		Input.action_press("aim")
	else:
		Input.action_release("aim")
	if (t >= 6.3 and t < 6.5) or (t >= 7.6 and t < 8.25) or (third_shot and t >= 15.5 and t < 15.7):
		Input.action_press("fire")
	else:
		Input.action_release("fire")
	if t <= 8.7 and t + dt > 8.7:
		player.weapons.start_reload()
	if t <= 12.8 and t + dt > 12.8 and player.weapons.state == "idle":
		player.weapons._start_inspect()
	if t <= 13.7 and t + dt > 13.7:
		if tablet and raid and raid.inventory_ui:
			raid.inventory_ui.open("Inventory")
		else:
			player.weapons.lower_for_item()
	if t <= 14.6 and t + dt > 14.6:
		if tablet and raid and raid.inventory_ui:
			raid.inventory_ui._set_open(false)
		else:
			player.weapons.raise_after_item()
	if t <= 15.1 and t + dt > 15.1:
		player.view.set_third_person(true)
	if t >= 15.1 and t < 16.2:
		intent.move = Vector2.DOWN
	if t <= 16.2 and t + dt > 16.2:
		player.view.set_third_person(false)
