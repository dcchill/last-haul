extends RefCounted
## Camera staging only. Reposition the disabled, hidden observer for the
## transfer and reader operation. Ordinary route tests use player input.
const Access := preload("res://scripts/world/puas/city_access.gd")


static func release(raid: Raid, id: String) -> bool:
	if "city-capture" not in OS.get_cmdline_user_args() or not raid.get("_capture") or raid.get("testing") \
			or Game.raid != raid or not Profile.raid_in_progress or not Profile.save_path.begins_with("user://puas_") \
			or raid.player.visible or raid.player.process_mode != Node.PROCESS_MODE_DISABLED:
		return false
	var buildings: Dictionary = raid.get("buildings")
	if id not in buildings:
		return false
	var row: Dictionary = buildings[id]
	if row.plan.access != "conditional":
		return true
	var rule: Dictionary = Access.rule_for(row.plan)
	var door := row.host.get_node("Door_" + rule.portal) as Door
	if door.is_open and not door.locked:
		return true
	var old := raid.player.global_transform
	var service = raid.inventory_ui.svc
	var active: String = service.active_id
	var success := await _open(raid,row,buildings[rule.source],door,rule)
	raid.player.global_transform = old
	raid.player.reset_physics_interpolation()
	service.active_id = active
	service.scan()
	print("CITY inspection ",id," pass=",service.data.files.has("credential/" + row.plan.condition),
		" locked=",door.locked," open=",door.is_open," restored=",raid.player.global_transform.is_equal_approx(old))
	return success


static func _open(raid: Raid, row: Dictionary, source: Dictionary, door: Door, rule: Dictionary) -> bool:
	var player := raid.player
	var service = raid.inventory_ui.svc
	var key: String = "credential/" + row.plan.condition
	var issuer := Access.issuer(source.plan,rule)
	var desk := source.host.get_node(Access.node_name(issuer)) as Access.Station
	if not service.data.files.has(key):
		player.global_position = source.host.to_global(Access.operator_point(source.plan,issuer))
		service.active_id = desk.station_id
		service.scan()
		if not service.connected(desk) or service.request(key) != "":
			return false
		for i in 240:
			await raid.get_tree().physics_frame
			if not service.jobs.has(key):
				break
		if not service.data.files.has(key):
			return false
	var reader := row.host.get_node("Reader_" + rule.portal) as Access.Station
	var opening := Access.public_entry(row.plan)
	var at: Vector3 = row.host.to_global(Access.Layout.point(opening.at)+Access.outward(opening)*1.13)
	player.global_position = at
	service.active_id = reader.station_id
	service.scan()
	var device: String = reader.devices.keys()[0]
	if not service.valid_device(reader,device):
		return false
	service.command(device)
	for i in 120:
		await raid.get_tree().physics_frame
		if not service.commands.has(device):
			break
	if door.locked or door.is_open:
		return false
	door.interact(player)
	await raid.get_tree().create_timer(.62,false).timeout
	return door.is_open and absf(door.panel.rotation_degrees.y) > 85. and door.get_node("Threshold").enabled
