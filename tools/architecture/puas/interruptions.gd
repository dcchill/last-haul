extends "res://scripts/world/puas/city_runtime.gd"
## Headless state-transition test. The observer changes position between
## real stations. The route suite separately walks those paths by hand.
var _service
var _completed := []
var _errors := []
var _checks := 0


func _expect(ok: bool, scope: String) -> void:
	_checks += 1
	if not ok:
		_errors.append(scope)


func _ticks(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _visit(at: Vector3, station: Node) -> void:
	player.global_position = at
	player.reset_physics_interpolation()
	_service.active_id = station.station_id
	_service.scan()
	_expect(_service.connected(station),"link to "+station.station_id)


func _barrier(gate: Door, locked: bool) -> bool:
	var center := gate.doorway_center()
	var normal := gate.global_basis.z
	var ray := PhysicsRayQueryParameters3D.create(center+normal,center-normal,DPMEnv.WORLD_AND_DOORS)
	var hit := get_world_3d().direct_space_state.intersect_ray(ray)
	return gate.locked == locked and not gate.is_open and not gate.get_node("Threshold").enabled \
		and hit.get("collider") == gate.panel


func _exercise(row: Dictionary) -> void:
	var p: Dictionary = row.plan
	var rule := Access.rule_for(p)
	var source: Dictionary = buildings[rule.source]
	var fixture := Access.issuer(source.plan,rule)
	var desk := source.host.get_node(Access.node_name(fixture)) as Access.Station
	var issuer: Vector3 = source.host.to_global(Access.operator_point(source.plan,fixture))
	var opening := Access.public_entry(p)
	var outside: Vector3 = row.host.to_global(point(opening.at)+Access.outward(opening)*1.13)
	var reader := row.host.get_node("Reader_"+rule.portal) as Access.Station
	var gate := row.host.get_node("Door_"+rule.portal) as Door
	var link := gate.get_node("Threshold") as NavigationLink3D
	var key: String = "credential/"+p.condition
	var device: String = reader.devices.keys().front()
	var local := []
	for item: Node in row.host.get_children():
		if item is Access.Station and item != reader:
			local.append(item)
	var room: ThermalVolume = thermal.rooms_by_id[gate.get_meta("rooms").back()]
	var doors_before := room.open_doors
	_visit(outside,reader)
	_expect(_barrier(gate,true) and not _service.data.files.has(key),"initial latch")
	_expect(local.all(func(s): return not s.live()),"silent interior before permission")
	_expect(not _service.valid_device(reader,device),"other credentials grant no permission here")
	_service.command(device)
	await _ticks(43)
	_expect(_service.commands.is_empty() and _barrier(gate,true),"denied command")
	_visit(issuer,desk)
	desk.powered = false
	_expect(_service.request(key) != "" and _service.jobs.is_empty(),"unpowered source")
	desk.powered = true
	_expect(_service.request(key) == "" and _service.request(key) != "","single transfer")
	await _ticks(24)
	_service.radio_blocked = true
	_service.scan()
	await _ticks(130)
	if not _service.jobs.has(key):
		_expect(false,"lost paused job")
		return
	_expect(_service.jobs[key].paused and not _service.data.files.has(key),"no progress without radio")
	_service.radio_blocked = false
	_visit(issuer,desk)
	await _ticks(130)
	var file: Dictionary = _service.data.files.get(key,{})
	_expect(file.get("station")==reader.station_id and file.get("sector")==reader.sector \
		and _service.jobs.is_empty() and _service.request(key)!="","resume one copy at the issuer")
	_expect(_barrier(gate,true),"issuer cannot open gate")
	_visit(outside,reader)
	for failure: String in ["power","radio","distance"]:
		_service.command(device)
		_service.command(device)
		await _ticks(8)
		_expect(_service.commands.size()==1 and gate.locked,"one pending release")
		match failure:
			"power": reader.powered = false
			"radio": _service.radio_blocked = true
			"distance": _visit(issuer,desk)
		await _ticks(52)
		_expect(_barrier(gate,true) and _service.commands.is_empty() and room.open_doors == doors_before,
			"cancelled release at "+p.id+" after loss of "+failure)
		_expect(local.all(func(s): return not s.live()) and not _service.chart.pois.has(p.title),
			"closed interior after "+failure)
		reader.powered = true
		_service.radio_blocked = false
		_visit(outside,reader)
	_service.command(device)
	await _ticks(52)
	_expect(_barrier(gate,false) and room.open_doors == doors_before,"latch independent of hinge")
	_expect(local.all(func(s): return s.live()),"interior powered after release")
	for station in local:
		station.powered = false
		_expect(not station.live(),"independent terminal power")
		station.powered = true
	gate.interact(player)
	await _ticks(48)
	_expect(link.enabled and gate.is_open and room.open_doors == doors_before+1,"manual opening")
	_service.command(device)
	await _ticks(48)
	_expect(link.enabled and gate.is_open and not gate.locked and room.open_doors == doors_before+1,
		"repeat does not move the leaf")
	reader.powered = false
	gate.interact(player)
	await _ticks(48)
	_expect(_barrier(gate,false) and room.open_doors == doors_before,"no relock after power loss")
	player.global_position = row.host.to_global(point(opening.at)-Access.outward(opening)*1.13)
	gate.interact(player)
	await _ticks(48)
	_expect(link.enabled and gate.is_open and room.open_doors == doors_before+1,"egress with dead reader")
	reader.powered = true
	_visit(outside,reader)
	gate.interact(player)
	await _ticks(48)
	_expect(_barrier(gate,false) and room.open_doors == doors_before,"closed after exit")
	_completed.append(p.id)
	print("CITY interruption ",p.id," file=",key," other_passes=",_completed.size()-1,
		" terminals=",local.size()," latch_released=",not gate.locked," errors=",_errors)


func _photograph() -> void:
	if DisplayServer.get_name() != "headless" or not _capture or not Profile.save_path.begins_with("user://puas_") \
			or player.process_mode != Node.PROCESS_MODE_DISABLED:
		_reject("Run interruption tests as a headless observer in a disposable session")
		return
	_service = inventory_ui.svc
	await _ticks(8)
	for row: Dictionary in buildings.values():
		if row.plan.access == "conditional":
			await _exercise(row)
			if not _errors.is_empty():
				break
	_expect(not _completed.is_empty() and _service.jobs.is_empty() and _service.commands.is_empty(),
		"completed without leftover requests")
	_expect(_service.chart.plans.is_empty() and zone.containers.all(func(box): return not box.searched),
		"no floor plans or searches from gate release")
	print("CITY interruptions ",JSON.stringify({"properties":_completed,"checks":_checks,"failed":_errors}))
	# The headless fixed physics rate can outrun the real-time audio mixer.
	for source in Sfx.get_children() + get_children():
		if source is AudioStreamPlayer or source is AudioStreamPlayer3D:
			source.stop()
	var until := Time.get_ticks_msec() + 200
	while Time.get_ticks_msec() < until:
		await get_tree().process_frame
	var tree := get_tree()
	tree.create_timer(.25).timeout.connect(tree.quit.bind(0 if _errors.is_empty() else 1))
	queue_free()
