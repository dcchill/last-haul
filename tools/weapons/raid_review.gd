extends "res://tools/maps/woodlands/review.gd"

func review() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() < 2 or not args[0].is_absolute_path():
		get_tree().quit(1)
		return
	var presets := 0
	var finish := ""
	for option in args.slice(2):
		if option in ["alternate", "reverse", "fitted", "variant", "mixed", "ace", "collector"]:
			presets += 1
		elif option in ["rails","paired","slr_kit","ak105_kit"]:
			presets += 1
		elif option.begins_with("finish=") and finish.is_empty():
			finish = option.trim_prefix("finish=")
			if finish not in ["black", "tan", "olive", "worn"]:
				push_error("Invalid review finish")
				get_tree().quit(1)
				return
		elif option not in ["rain", "low", "roundtrip", "hd", "motion", "still", "studio"]:
			push_error("Unknown capture option " + option)
			get_tree().quit(1)
			return
	var galil := args.has("mixed") or args.has("ace") or args.has("collector")
	if (galil and args[1] != "rifle_galil") or (finish != "" and not args.has("variant")) or presets > 1 or ((args.has("fitted") or args.has("variant")) and args[1] != "rifle_parallax"):
		push_error("Incompatible review presets")
		get_tree().quit(1)
		return
	print("CAPTURE ", args.slice(1))
	if args.has("motion") and (presets or args.has("hd") or args.has("still")):
		push_error("Motion review uses the complete default catalog")
		get_tree().quit(1)
		return
	var folder := args[0]
	DirAccess.make_dir_recursive_absolute(folder)
	get_window().mode = Window.MODE_WINDOWED
	get_window().size = Vector2i(1920, 1080)
	get_window().position = Vector2i(-5000,-5000)
	await get_tree().process_frame
	Profile.save_path = "user://art_review_%d.json" % OS.get_process_id()
	Profile.new_profile()
	var item := ItemStack.create(args[1])
	var w := ItemDB.weapon(item.id)
	var slot := String(w.slot)
	if args.has("alternate") or args.has("reverse"):
		# Sample opposite ends of the catalog without changing any saved build.
		var ids := ItemDB.items.keys()
		ids.sort()
		if args.has("reverse"):
			ids.reverse()
		var changed := 0
		for key in WeaponParts.slots(item):
			for id in ids:
				var entry: Dictionary = ItemDB.items[id]
				if entry.get("part", {}).get("slot", "") != key:
					continue
				if item.parts.has(key) and item.parts[key].id == id:
					continue
				var option := ItemStack.create(id)
				if not WeaponParts.refusal(item, option).is_empty():
					continue
				var bag := InvGrid.new(10, 10)
				bag.add_auto(option)
				if WeaponParts.fit(item, option, [bag]).is_empty():
					changed += 1
					break
		print("PREVIEW changed slots ", changed)
		if changed == 0:
			push_error("No alternate appearance available")
			get_tree().quit(1)
			return
	if galil or args.has("fitted") or args.has("variant") or args.has("slr_kit") or args.has("ak105_kit"):
		var selection := ["part_bipod", "part_weapon_light"]
		if args.has("ak105_kit"):
			selection = ["part_ak105_railed", "part_ak_zenit_rk3a", "part_grip_vertical"]
		elif args.has("slr_kit"):
			selection = ["part_slr_cqb", "part_slr_skeleton", "part_slr_bcm", "part_slr_abyss", "part_slr_peq_edc"]
		elif galil:
			selection = ["part_galil_handguard_modern"]
			if not args.has("mixed"):
				selection.append("part_galil_stock_modern")
			if args.has("collector"):
				selection.append_array(["part_galil_grip_vertical", "part_scope_1_4x"])
		elif args.has("variant"):
			selection = ["part_px_thermal","part_px_stabilizer","part_px_stock"]
		for part in selection:
			var grid := InvGrid.new(10, 10)
			var accessory := ItemStack.create(part)
			if args.has("variant"):
				accessory.finish = "tan" if finish.is_empty() else finish
			grid.add_auto(accessory)
			if not WeaponParts.fit(item, accessory, [grid]).is_empty():
				push_error("Cannot preview " + part)
				get_tree().quit(1)
				return
	if args.has("rails") or args.has("paired"):
		var bag := InvGrid.new(16,16)
		if item.parts.has("rear"):
			WeaponParts.remove(item,"rear",[bag])
		var ids := ["part_holo_compact"]
		if item.id in ["rifle_ak105", "rifle_aks74u"]:
			# The compact holo leaves too little rail for the magnifier.
			if args.has("paired"):
				ids = ["part_vzor4"]
		if item.id=="rifle_ak47":
			ids.push_front("part_ak_railed_cover")
			ids.append_array(["part_ak_handguard_long","part_grip_vertical","part_laser_light"])
		if args.has("paired"):
			ids.append("part_magnifier_3x")
		for id in ids:
			var part := ItemStack.create(id)
			bag.add_auto(part)
			var error := WeaponParts.fit(item,part,[bag])
			if error != "":
				push_error(error)
				get_tree().quit(1)
				return
		for slot_name in ["under","side"]:
			var choices := WeaponParts.Rails.choices(item,slot_name)
			if not choices.is_empty():
				var result := WeaponParts.Rails.move(item,slot_name,choices.back().key,WeaponParts.signature(item))
				if result!="":
					push_error(result)
					get_tree().quit(1)
					return
	item.rounds = 1
	if args.has("roundtrip"):
		var serialized := JSON.stringify(item.to_dict())
		var restored := ItemStack.from_dict(JSON.parse_string(serialized))
		if restored == null or JSON.stringify(restored.to_dict()) != serialized:
			push_error("Build did not survive JSON round trip for " + item.id)
			get_tree().quit(1)
			return
		item = restored
		print("RESTORED ", item.id, " parts ", item.parts.size())
	if slot == "secondary":
		Profile.loadout.unequip("primary")
	Profile.loadout.unequip(slot)
	Profile.loadout.equip(slot, item)
	Profile.loadout.add_auto(ItemStack.create(item.ammo_type, 20))
	Game.settings.merge(Graphics.PRESETS.Low if args.has("low") else Graphics.PRESETS.High, true)
	Game.settings.merge({"psx":false,"blocky_upscale":false,"upscaler":0,"grain":0.0}, true)
	if args.has("hd"):
		Game.settings.hd_weapons = true
	Graphics.apply(get_tree())
	if args.has("hd"):
		WeaponModels.hd = true
	ScreenFx.apply()
	Engine.max_fps = 0
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var raid := Raid.new()
	var conditions := Raid.roll_conditions(1, [], "woodlands")
	var climate := Climate.roll(1, "day")
	climate.start_hour = 9.5
	climate.precip = ""
	conditions.merge({"insertion":"woodlands_northwest","time":"day","weather":"clear","climate":climate},true)
	if args.has("studio"):
		# An encounter can obscure the subject or interrupt the walk into Station 07.
		conditions.population = "none"
	if args.has("rain"):
		climate.merge({"precip":"rain","precip_rate":0.75,"name":"Rain",
			"front_start":-120.0,"front_len":1800.0},true)
	var load_start := Time.get_ticks_msec()
	raid.setup(conditions)
	add_child(raid)
	while not raid.started:
		await get_tree().process_frame
	print("RAID ready ms ", Time.get_ticks_msec() - load_start)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if args.has("studio"):
		raid.player.view.set_third_person(false)
	raid.zone.get_node("DayCycle").set_process(false)
	raid.zone.light_for_hour(9.5)
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(),true)
	var simulation := DisplayServer.get_name() == "headless"
	if simulation:
		await get_tree().create_timer(1.7).timeout
	else:
		if args.has("still"):
			await get_tree().create_timer(1.2).timeout
			await settle(3)
		else:
			await settle(100)
	print("RENDER scale ", get_viewport().scaling_3d_scale)
	if raid.player.weapons.stack == null or raid.player.weapons.stack.id != item.id:
		push_error("Unexpected initial loadout")
		get_tree().quit(1)
		return
	if args.has("motion"):
		await motion_review(raid, folder, simulation)
		return
	if not finish.is_empty():
		var paint := load(WeaponModels.FINISH_PATH % finish) as StandardMaterial3D
		var mapped := 0
		for mi: MeshInstance3D in raid.player.weapons.model.find_children("*", "MeshInstance3D", true, false):
			if not mi.is_visible_in_tree():
				continue
			for i in mi.mesh.get_surface_count():
				var mat := mi.get_active_material(i) as StandardMaterial3D
				if not mat or mat.albedo_texture != paint.albedo_texture:
					continue
				if not mat.normal_enabled or not mat.normal_texture or not mat.ao_enabled or not mat.ao_texture \
						or mat.roughness_texture != mat.ao_texture or mat.metallic_texture != mat.ao_texture:
					push_error("Incomplete material in player view")
					get_tree().quit(1)
					return
				mapped += 1
		if not mapped:
			push_error("Selected finish absent from player view")
			get_tree().quit(1)
			return
		print("FINISH ",finish," mapped surfaces ",mapped)
	if simulation:
		print("HEADLESS checked player model only, no images or frame timings")
		get_tree().quit()
		return
	if args.has("rails") or args.has("paired"):
		raid.player.view.set_third_person(false)
		var stops := WeaponParts.Rails.choices(item,"optic")
		for label in ["near","default","far"]:
			var target: Array = stops.front().key if label=="near" else (stops.back().key if label=="far" else ["top",0])
			var error := WeaponParts.Rails.move(item,"optic",target,WeaponParts.signature(item))
			if error != "":
				push_error(error)
				get_tree().quit(1)
				return
			Profile.loadout.changed.emit()
			await get_tree().create_timer(0.8).timeout
			Input.action_press("aim")
			await get_tree().create_timer(1.1).timeout
			await settle(4)
			var pw := raid.player.weapons
			if not pw.viewmodel.is_visible_in_tree() or pw.ads_t<0.99 or pw._signature!=WeaponParts.signature(item):
				push_error("Wrong camera, pose or build in rail review")
				get_tree().quit(1)
				return
			print("RAIL ",label," ",target," ads ",pw.ads_t," sight ",pw.model.get_node("Sight").position)
			save(folder,"aim_"+label)
			Input.action_release("aim")
			await get_tree().create_timer(0.8).timeout
			save(folder,"hip_"+label)
	if args.has("studio") and not raid.player.weapons.viewmodel.is_visible_in_tree():
		push_error("Missing first-person view")
		get_tree().quit(1)
		return
	save(folder,"day")
	if args.has("still"):
		get_tree().quit()
		return
	await measure(args[1])
	if raid.inventory_ui != null:
		if not raid.inventory_ui.open("Inventory"):
			push_error("Inventory failed to open for review")
			get_tree().quit(1)
			return
		raid.inventory_ui.panel.rebuild()
		# A fixed frame count can miss the equipped item on faster presets.
		var deadline := Time.get_ticks_msec() + 5000
		while raid.inventory_ui.fraction < 1.0 and Time.get_ticks_msec() < deadline:
			await get_tree().process_frame
		if not raid.inventory_ui.is_open or raid.inventory_ui.fraction < 1.0:
			push_error("Inventory capture did not reach the open pose")
			get_tree().quit(1)
			return
		await settle(2)
		print("CAMERA inventory verified")
		save(folder,"inventory")
		raid.inventory_ui._set_open(false)
		# The closing animation restores the camera saved when inventory opened.
		# Let it finish before selecting a different camera for these two frames.
		deadline = Time.get_ticks_msec() + 5000
		while raid.player.tablet_active and Time.get_ticks_msec() < deadline:
			await get_tree().process_frame
		if raid.player.tablet_active:
			push_error("Inventory did not release the review camera")
			get_tree().quit(1)
			return
	raid.player.view.set_third_person(true)
	await settle(45)
	if get_viewport().get_camera_3d() != raid.player.view.chase or raid.player.weapons.viewmodel.is_visible_in_tree():
		push_error("Chase capture still shows the first-person model")
		get_tree().quit(1)
		return
	print("CAMERA chase verified")
	save(folder,"third")
	var side := Camera3D.new()
	add_child(side)
	side.cull_mask = raid.player.view.chase.cull_mask
	var center := raid.player.global_position + Vector3.UP * 1.3
	side.global_position = center + raid.player.camera.global_basis * Vector3(-1.45,0.26,-0.9)
	side.look_at(center - raid.player.camera.global_basis.z * 0.34)
	side.fov = 42
	side.make_current()
	await settle(25)
	if get_viewport().get_camera_3d() != side or raid.player.weapons.viewmodel.is_visible_in_tree():
		push_error("Profile capture still shows the first-person model")
		get_tree().quit(1)
		return
	print("CAMERA profile verified")
	save(folder,"profile")
	side.queue_free()
	raid.player.view.set_third_person(false)
	Input.action_press("aim")
	await get_tree().create_timer(0.9).timeout
	save(folder,"ads")
	Input.action_release("aim")
	await get_tree().create_timer(0.65).timeout
	raid.player.weapons.start_reload()
	await get_tree().create_timer(float(w.reload)*0.45).timeout
	print("POSE ",raid.player.weapons.state)
	save(folder,"reload")
	await get_tree().create_timer(float(w.reload)).timeout
	raid.player.intent_override = DPMIntent.new()
	raid.player.intent_override.move = Vector2(0,-1)
	await get_tree().create_timer(0.38).timeout
	save(folder,"walking")
	raid.player.intent_override.move = Vector2.ZERO
	await traverse(raid,folder)
	raid.zone.light_for_hour(22.0)
	await settle(50)
	save(folder,"night")
	raid.player.flashlight.visible = true
	await settle(25)
	save(folder,"torch")
	raid.zone.light_for_hour(9.5)
	raid.player.flashlight.visible = false
	var pickup := LooseItem.new()
	pickup.setup(item)
	raid.add_child(pickup)
	pickup.global_position = raid.player.global_position + Vector3(0,0,-1.13)
	var inspection := Camera3D.new()
	add_child(inspection)
	inspection.cull_mask = raid.player.view.chase.cull_mask
	inspection.global_position = pickup.global_position + Vector3(0,1.43,-0.42)
	inspection.look_at(pickup.global_position)
	inspection.make_current()
	await settle(45)
	save(folder,"pickup")
	get_tree().quit()


## Reuse one deployment and repeat the same walk for each default appearance.
## Defer screenshot readback until all frame intervals have been recorded.
func motion_review(raid: Raid, folder: String, simulation: bool) -> void:
	var player := raid.player
	var start := player.global_position
	var yaw := player._yaw
	var viewport := get_viewport().get_viewport_rid()
	var items: Dictionary = ItemDB.items
	var report := FileAccess.open(folder.path_join("simulation.csv" if simulation else "motion.csv"), FileAccess.WRITE)
	if not report:
		get_tree().quit(1)
		return
	report.store_line("item,steps,travel_m" if simulation else "item,frames,seconds,travel_m,mean_ms,p95_ms,p99_ms,max_ms,cpu_ms,gpu_ms,calls,video_mib,texture_mib")
	player.intent_override = DPMIntent.new()
	for id in items:
		if not items[id].has("weapon"):
			continue
		var payload := JSON.stringify(ItemStack.create(id).to_dict())
		var restored := ItemStack.from_dict(JSON.parse_string(payload))
		if not restored or JSON.stringify(restored.to_dict()) != payload:
			push_error("Could not restore " + str(id))
			get_tree().quit(1)
			return
		for slot in ["primary","secondary"]:
			player.loadout.unequip(slot)
		player.loadout.equip(ItemDB.weapon(id).slot, restored)
		player.weapons.equip_initial()
		player.global_position = start
		player.velocity = Vector3.ZERO
		player._yaw = yaw
		await get_tree().create_timer(1.2).timeout
		if player.weapons.stack != restored or not player.weapons.model.is_visible_in_tree():
			push_error("Missing preview for " + str(id))
			get_tree().quit(1)
			return
		print("WALK start ",id)
		if simulation:
			var prev := player.global_position
			var travel := 0.0
			for step in 480:
				player.intent_override.move = Vector2(0, -1 if step % 240 < 120 else 1)
				await get_tree().physics_frame
				travel += prev.distance_to(player.global_position)
				prev = player.global_position
			player.intent_override.move = Vector2.ZERO
			report.store_line("%s,480,%.2f" % [id,travel])
			report.flush()
			if travel < 1.0 or player.dead or player.weapons.stack != restored:
				push_error("Simulation failed for " + str(id))
				get_tree().quit(1)
				return
			continue
		var samples: Array[float] = []
		var cpu := 0.0
		var gpu := 0.0
		var distance := 0.0
		var previous := player.global_position
		var began := Time.get_ticks_usec()
		var last := began
		while last - began < 8000000:
			player.intent_override.move = Vector2(0, -1 if (last - began) % 4000000 < 2000000 else 1)
			await RenderingServer.frame_post_draw
			var now := Time.get_ticks_usec()
			samples.append((now-last)*0.001)
			last = now
			cpu += RenderingServer.viewport_get_measured_render_time_cpu(viewport)
			gpu += RenderingServer.viewport_get_measured_render_time_gpu(viewport)
			distance += previous.distance_to(player.global_position)
			previous = player.global_position
		player.intent_override.move = Vector2.ZERO
		samples.sort()
		var count := samples.size()
		var seconds := (last-began)*0.000001
		var line := "%s,%d,%.3f,%.2f,%.2f,%.2f,%.2f,%.2f,%.2f,%.2f,%d,%d,%d" % [
			id,count,seconds,distance,seconds*1000/count,samples[ceili(count*.95)-1],
			samples[ceili(count*.99)-1],samples.back(),cpu/count,gpu/count,
			Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
			Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)/1048576,
			Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED)/1048576]
		report.store_line(line)
		report.flush()
		print("WALK result ",line)
		if distance < 1.0 or player.dead:
			push_error("Movement check failed for " + str(id))
			get_tree().quit(1)
			return
	report.close()
	if not simulation:
		save(folder,"finish")
	get_tree().quit()
