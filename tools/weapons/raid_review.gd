extends "res://tools/maps/woodlands/review.gd"
const Diagnostics := preload("res://tools/weapons/pbr_preview.gd")

func review() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() < 2 or not args[0].is_absolute_path():
		get_tree().quit(1)
		return
	var presets := 0
	var finish := ""
	var zone_id := "woodlands"
	var review_fov := 80.0
	var texture_overrides := {}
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
		elif option.begins_with("zone="):
			zone_id = option.trim_prefix("zone=")
			if not zone_id in ["woodlands", "badlands", "whiteout", "everglades", "perimeter", "terminal", "eidolon"]:
				push_error("Unknown review zone " + zone_id)
				get_tree().quit(1)
				return
		elif option.begins_with("texture-overrides="):
			texture_overrides = Diagnostics.load_overrides(option.trim_prefix("texture-overrides="))
			if texture_overrides.is_empty():
				get_tree().quit(1)
				return
		elif option.begins_with("fov="):
			var value := option.trim_prefix("fov=")
			if not value.is_valid_float() or value.to_float() < 65.0 or value.to_float() > 100.0:
				push_error("Review FOV must be between 65 and 100 degrees")
				get_tree().quit(1)
				return
			review_fov = value.to_float()
		elif option not in ["rain", "low", "medium", "roundtrip", "hd", "motion", "still", "studio", "bench", "spec-gloss", "inspect", "sunlit", "npc"]:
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
	if not texture_overrides.is_empty() and (args.has("bench") or args.has("motion")):
		push_error("Performance and catalog motion reviews require staged production imports")
		get_tree().quit(1)
		return
	var folder := args[0]
	DirAccess.make_dir_recursive_absolute(folder)
	get_window().mode = Window.MODE_WINDOWED
	get_window().size = Vector2i(1920, 1080)
	get_window().position = Vector2i(-5000,-5000)
	await get_tree().process_frame
	Profile.save_path = "user://art_review_%d_%s.json" % [OS.get_process_id(), Crypto.new().generate_random_bytes(8).hex_encode()]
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
	var preset := "Low" if args.has("low") else ("Medium" if args.has("medium") else "High")
	Game.settings.merge(Graphics.PRESETS[preset], true)
	Game.settings.merge({"psx":false,"blocky_upscale":false,"upscaler":0,"grain":0.0}, true)
	Game.settings.fov = review_fov
	if args.has("hd"):
		Game.settings.hd_weapons = true
	Graphics.apply(get_tree())
	if args.has("hd"):
		WeaponModels.hd = true
	ScreenFx.apply()
	Engine.max_fps = 0
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var raid := Raid.new()
	var conditions := Raid.roll_conditions(1, [], zone_id)
	var climate: Dictionary = Climate.roll(1, "day") if zone_id == "woodlands" else conditions.climate
	climate.start_hour = 9.5
	if zone_id != "whiteout":
		climate.precip = ""
	var insertion: String = "woodlands_northwest" if zone_id == "woodlands" else conditions.insertion
	conditions.merge({"insertion":insertion,"time":"day","weather":"clear","climate":climate},true)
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
	# The review begins with the held model regardless of the user's saved
	# camera preference. Later captures explicitly select the chase camera.
	raid.player.view.set_third_person(false)
	raid.zone.get_node("DayCycle").set_process(false)
	raid.zone.light_for_hour(9.5)
	if args.has("sunlit"):
		var sun := DayCycle.light_direction(9.5)
		raid.player._yaw = atan2(sun.x, sun.z)
		raid.player.dpm.state.body_yaw = raid.player._yaw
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
	if not texture_overrides.is_empty():
		Diagnostics.apply(raid.player.weapons.model, texture_overrides, false, args.has("spec-gloss"))
		await settle(5)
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
	if not raid.player.weapons.viewmodel.is_visible_in_tree():
		push_error("Missing first-person view")
		get_tree().quit(1)
		return
	save(folder,"day")
	if args.has("inspect"):
		await get_tree().process_frame
		Input.action_press("inspect_weapon")
		await RenderingServer.frame_post_draw
		Input.action_release("inspect_weapon")
		await get_tree().create_timer(0.95).timeout
		if raid.player.weapons.state != "inspecting":
			push_error("Weapon inspect pose did not start")
			get_tree().quit(1)
			return
		save(folder,"inspect")
		await get_tree().create_timer(1.55).timeout
	if args.has("bench"):
		var valid := await _long_benchmark(raid, folder, args[1], zone_id)
		if valid and args.has("npc"):
			valid = await _npc_review(raid, folder, item.id)
		get_tree().quit(0 if valid else 1)
		return
	if args.has("still"):
		if args.has("npc"):
			if not await _npc_review(raid, folder, item.id):
				get_tree().quit(1)
				return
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
	if not texture_overrides.is_empty() and raid.player.body._weapon:
		Diagnostics.apply(raid.player.body._weapon, texture_overrides, false, args.has("spec-gloss"))
		await settle(5)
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
	if zone_id == "woodlands":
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
	if not texture_overrides.is_empty():
		Diagnostics.apply(pickup, texture_overrides, false, args.has("spec-gloss"))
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

## A deterministic example of the actual NPC held-model route. The fixture
## keeps the actor still to capture the material and hand contact in a raid.
func _npc_review(raid: Raid, folder: String, item_id: String) -> bool:
	var scav := Scavenger.new()
	var player := raid.player
	var pose := player.global_position + player.global_basis.x * 2.0
	scav.setup(raid, {"pos": pose}, item_id, 17)
	raid.add_child(scav)
	scav.set_physics_process(false)
	scav.rotation.y = player.rotation.y
	if not scav._held_weapon or scav.weapon_stack.id != item_id:
		push_error("Missing requested NPC weapon")
		return false
	var view := Camera3D.new()
	add_child(view)
	view.cull_mask = player.view.chase.cull_mask
	var center := scav.global_position + Vector3.UP * 1.25
	view.global_position = center + player.global_basis * Vector3(1.5, 0.15, -1.1)
	view.look_at(center)
	view.fov = 42
	view.make_current()
	await settle(25)
	save(folder, "npc")
	return scav._held_weapon.is_visible_in_tree()

## Fixed view with the actual equipped weapon and raid renderer. Long samples
## exclude deployment, the first shader draws and screenshot readback.
func _long_benchmark(raid: Raid, folder: String, item_id: String, zone_id: String) -> bool:
	var viewport := get_viewport().get_viewport_rid()
	var report := FileAccess.open(folder.path_join("benchmark.csv"), FileAccess.WRITE)
	if not report:
		push_error("Could not open benchmark report")
		return false
	report.store_line("item,zone,run,frames,seconds,mean_ms,median_ms,p95_ms,p99_ms,max_ms,cpu_ms,gpu_ms,cpu_p95_ms,gpu_p95_ms,calls,primitives,texture_mib,video_mib")
	print("BENCH_VIEW ", zone_id, " ", raid.player.global_transform, " camera ", raid.player.camera.global_transform)
	print("BENCH_SETTINGS population ", raid.conditions.get("population", ""), " camera FOV ", raid.player.camera.fov,
		" render scale ", get_viewport().scaling_3d_scale)
	await get_tree().create_timer(5.0).timeout
	for run in 3:
		var times: Array[float] = []
		var cpu_times: Array[float] = []
		var gpu_times: Array[float] = []
		var cpu := 0.0
		var gpu := 0.0
		var start := Time.get_ticks_usec()
		var last := start
		while last - start < 30000000:
			await RenderingServer.frame_post_draw
			var now := Time.get_ticks_usec()
			times.append((now - last) * 0.001)
			last = now
			var cpu_time := RenderingServer.viewport_get_measured_render_time_cpu(viewport)
			var gpu_time := RenderingServer.viewport_get_measured_render_time_gpu(viewport)
			cpu += cpu_time
			gpu += gpu_time
			cpu_times.append(cpu_time)
			gpu_times.append(gpu_time)
		var count := times.size()
		if raid.player.dead or not raid.player.weapons.stack or raid.player.weapons.stack.id != item_id \
				or not raid.player.weapons.viewmodel.is_visible_in_tree():
			push_error("Benchmark subject changed during sample " + str(run + 1))
			return false
		times.sort()
		cpu_times.sort()
		gpu_times.sort()
		var elapsed := (last - start) / 1000000.0
		var row := "%s,%s,%d,%d,%.3f,%.3f,%.3f,%.3f,%.3f,%.3f,%.3f,%.3f,%.3f,%.3f,%d,%d,%.2f,%.2f" % [
			item_id, zone_id, run + 1, count, elapsed, elapsed * 1000.0 / count, times[count / 2],
			times[int(count * 0.95)], times[int(count * 0.99)], times.back(), cpu / count, gpu / count,
			cpu_times[int(count * 0.95)], gpu_times[int(count * 0.95)],
			Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
			Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME),
			Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0,
			Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0]
		report.store_line(row)
		report.flush()
		print("BENCH_LONG ", row)
	return true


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
