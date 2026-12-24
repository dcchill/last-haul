extends Node
## Test only. Keep a copy of the settled save while the first scene and
## every live permission go away. The next scene restores the saved
## data from a different private file. No live inventory or nodes cross over.


class RepeatRaid extends "city_runtime.gd":
	var snapshot: PackedByteArray

	func _prepare_profile() -> bool:
		return load("res://scripts/world/puas/city_reentry.gd").restore_snapshot(self)


static func restore_snapshot(session) -> bool:
	if not session.testing or "city-reentry" not in session._args or "city-mission" not in session._args \
			or Profile.save_path != session._profile_path or not session._profile_path.begins_with("user://puas_") \
			or FileAccess.file_exists(session._profile_path) or session.snapshot.is_empty():
		return false
	var file := FileAccess.open(session._profile_path,FileAccess.WRITE)
	if not file:
		return false
	file.store_buffer(session.snapshot)
	file.close()
	if FileAccess.get_file_as_bytes(session._profile_path) != session.snapshot:
		return false
	session.snapshot.clear()
	if not Profile.load_save() or Profile.raid_in_progress or Profile.raid_counter != 1 \
			or Profile.stats.extracts != 1 or Profile.career.last != 1:
		return false
	print("CITY reentry profile loaded")
	session.conditions.raid_no = 2
	return true


static func _carried() -> Dictionary:
	var counts := {}
	for item: ItemStack in Profile.loadout.all_stacks_flat():
		counts[item.id] = counts.get(item.id,0)+item.count
	return counts


func _fail(reason: String) -> void:
	push_error("Re-entry test failed. " + reason)
	get_tree().quit(1)


func restart(session: Raid, ticket: String) -> void:
	var path := Profile.save_path
	var original: String = session.get("_prior_path")
	if not session.finished or not session.get("testing") or session.admission != 1 or ticket.is_empty() \
			or Profile.raid_in_progress or Profile.stats.extracts != 1 or Profile.career.last != 1 \
			or path != session.get("_profile_path") or not path.begins_with("user://puas_") \
			or path == original or path == Profile.DEFAULT_PATH or not Profile.save():
		_fail("First result did not settle in the disposable file")
		return
	var image := FileAccess.get_file_as_bytes(path)
	var receipt := {"ticket":ticket,"prior":session.get_meta("result").duplicate(true),"path":path,
		"carried":_carried(),"stations":get_tree().get_nodes_in_group("field_stations").size()}
	var old_id := session.get_instance_id()
	var eastern: bool = session.get("east_only")
	var valley := session.zone is ZoneWoodlands
	session.queue_free()
	await get_tree().process_frame
	await get_tree().physics_frame
	await get_tree().process_frame
	if is_instance_id_valid(old_id) or is_instance_valid(Game.raid) or Profile.raid_in_progress \
			or Profile.save_path != original or FileAccess.file_exists(path) \
			or FileAccess.file_exists(path+".return") or FileAccess.file_exists(path+".tmp") \
			or not get_tree().get_nodes_in_group("field_stations").is_empty():
		_fail("Raid, stations or private files survived the first teardown")
		return
	print("CITY reentry first teardown clean")
	# A standalone scene receives a new physics space and navigation map.
	var old := get_tree().root.world_3d
	get_tree().root.world_3d = World3D.new()
	if old.navigation_map == get_tree().root.world_3d.navigation_map:
		_fail("Reused the old navigation map")
		return
	var next = load("res://scripts/world/puas/woodlands_practice.gd").new() if valley else RepeatRaid.new()
	next.east_only = eastern
	next.name = "Downtown"
	next.snapshot = image
	next.set_meta("receipt",receipt)
	get_tree().root.add_child(next)
	get_tree().current_scene = next
	print("CITY reentry second scene installed")
	queue_free()


static func resume_walk(test: Node, receipt: Dictionary) -> void:
	var session: Raid = test.raid
	var mission = session.get("mission")
	var files: Dictionary = Profile.tablet.files
	var service = test.tablet.svc
	var gate := session.get("buildings").main_1787.host.get_node("Door_shop") as Door
	test._check(session.admission == 2 and Profile.raid_counter == session.admission and Profile.career.last == 1
		and Profile.stats.raids == 2 and Profile.stats.extracts == 1 and Profile.save_path != receipt.path
		and not Profile.career.ticket.is_empty() and Profile.career.ticket != receipt.ticket,"new ticket and admission")
	Profile.apply_raid_result(receipt.prior)
	test._check(Profile.raid_in_progress and Profile.stats.extracts == 1 and _carried() == receipt.carried,
		"stale settlement refused and recovered stacks brought in")
	for item: ItemStack in Profile.loadout.all_stacks_flat():
		test._check(not item.found_in_raid,"brought-in stack excluded from new salvage")
	test._check(test.get_tree().get_nodes_in_group("field_stations").size() == receipt.stations
		and service.jobs.is_empty() and service.commands.is_empty() and session.zone.visited_buildings.is_empty()
		and mission.beacon.state == "locked" and session.infected.has(mission.hunter), "fresh visit and encounter")
	test._check(gate.locked and not gate.is_open and not gate.get_node("Threshold").enabled
		and not gate.get_parent().get_node("Terminal_dispatch").live(),"new closed and locked workshop")
	for box: LootContainer in session.zone.containers:
		test._check(not box.searched,"all new search handles")
	for key: String in mission.FILES:
		test._check(files.get(key,{}).get("state") == "recovered","file survived reload " + key)
	test._check(service.chart.plans.size() == 2 and service.chart.pois.has("Franklin Coil")
		and "Plan reader" in service.data.software, "surviving FIELD OS charts and software")
	await test._assignment("Recovered")
	print("CITY reentry ticket renewed, replay refused, gear retained, pass recovered, plans=2, gate locked, radio locked")
	await test._radio_trip(true)
	await test._workshop()
	test._check(Profile.stats.extracts == 2 and Profile.career.last == 2
		and session.zone.visited_buildings.size() == 1, "single settlement on both raids without revisiting Juniper")
	print("CITY reentry extractions=2 admissions=2 visits=1")


## Fixed-rate mission trials steer the player back into the radio
## circle after a shove. The live timing route stays stationary.
static func hold(test: Node, beacon: ExtractionPoint, hunter: Infected, ticks: int) -> float:
	var player: Player = test.player
	var site: Node3D = test.site
	var nearest := INF
	for attempt in 3:
		for i in ticks:
			var toward := hunter.global_position-player.global_position
			nearest = minf(nearest,toward.length())
			player._yaw = atan2(-toward.x,-toward.z)
			player._pitch = -.09
			# If pushed, use normal movement input to hold the circle.
			var delta := beacon.zone_pos()-player.global_position
			var back := Vector2(delta.x,delta.z)
			if back.length() > .18:
				player.intent_override.move = (back*2.4).limit_length().rotated(player._yaw)
			else:
				player.intent_override.move = Vector2.ZERO
			await test.get_tree().physics_frame
			if beacon.state != "calling":
				break
		player.intent_override.move = Vector2.ZERO
		if beacon.state != "available" or player.dead or attempt == 2:
			break
		print("CITY interrupted departure, returning to radio")
		var target := site.to_local(beacon.zone_pos())
		await test._go(target.x,target.z,true)
		await test._use(beacon,beacon.global_position + Vector3.UP*.72,beacon.call_time)
		test._check(beacon.state == "calling","signal again after interruption")
	return nearest


func shutdown(session: Raid) -> void:
	var id := session.get_instance_id()
	var restored: String = session.get("_prior_path")
	var path := Profile.save_path
	if not session.finished or not session.get("testing") or session.admission != 2 \
			or path == restored or not path.begins_with("user://puas_"):
		_fail("Invalid second teardown")
		return
	session.queue_free()
	await get_tree().process_frame
	await get_tree().physics_frame
	var end := Time.get_ticks_msec() + 240
	while Time.get_ticks_msec() < end:
		# There is no scene left to tick. Limit the fixed-rate runner
		# while the audio thread releases voices in real time.
		OS.delay_msec(4)
		await get_tree().process_frame
	if is_instance_id_valid(id) or is_instance_valid(Game.raid) or Profile.save_path != restored \
			or Profile.raid_in_progress or FileAccess.file_exists(path) or FileAccess.file_exists(path+".return") \
			or FileAccess.file_exists(path+".tmp") or not get_tree().get_nodes_in_group("field_stations").is_empty():
		_fail("Live state after second teardown")
		return
	print("CITY reentry second teardown clean")
	get_tree().quit()
