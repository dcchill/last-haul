extends "res://scripts/world/puas/city_runtime.gd"
## Isolated exercise. Use the existing population, encounters, navigation,
## physical player, admission, environmental distributions and LOD.
const Supply := preload("scarcity_budget.gd")
const Director := preload("res://scripts/ai/drifters/director.gd")
var _load := ""
var _receipt := {}
var _counts := {}
var _admitted := 0
var _excluded := []
var _margin := INF
var _cells := {}
var _peak := 0
var _sampling_us := 0
var _breaches := {}
var _heap_bytes := 0
var _samples := 0
var _peak_near := 0
var _awake := 0


class Finish extends Node:
	func close(raid: Raid, passed: bool) -> void:
		raid.queue_free()
		await get_tree().process_frame
		await get_tree().physics_frame
		var deadline := Time.get_ticks_msec()+240
		while Time.get_ticks_msec()<deadline:
			await get_tree().process_frame
		get_tree().quit(0 if passed else 1)


class Circuit extends "res://scripts/world/puas/city_walk.gd":
	func run_circuit(session: Raid) -> void:
		raid = session
		plan = raid.plan
		site = raid.get("buildings")[plan.id].host
		player = raid.player
		player.intent_override = DPMIntent.new()
		await _ticks(120)
		var step := 0
		for x in [-10.,-22.,-31.,-22.,-10.,1.15]:
			await _go(x,2.86,true)
			step += 1
			if "pressure-views" in OS.get_cmdline_user_args() and step in [1,3,5]:
				await RenderingServer.frame_post_draw
				var frame := get_viewport().get_texture().get_image()
				_check(frame.get_size()==Vector2i(1920,1080) and frame.save_jpg("res://view%d.jpg"%step,.93)==OK,"street view")
				await get_tree().physics_frame
		await _ticks(165)


func _ready() -> void:
	var root := ProjectSettings.globalize_path("res://")
	var isolated := OS.get_environment("XDG_DATA_HOME")
	if not root.contains(".godot/puas-pressure-") or not isolated.begins_with(root) \
			or not ProjectSettings.globalize_path("user://").begins_with(isolated+"/"):
		_reject("Use the private pressure launcher")
		return
	for arg: String in _args:
		if arg.begins_with("pressure="):
			_load = arg.trim_prefix("pressure=")
	var graphical := DisplayServer.get_name()!="headless"
	if _load not in ["none","medium","high"] or _capture or _baking \
			or graphical!=("city-test" in _args and "city-meter" in _args):
		_reject("Invalid pressure mode")
		return
	super()


func _register_city() -> bool:
	if not super():
		return false
	_receipt = Supply.admit(self,buildings)
	if _receipt.is_empty() or not Supply.admit(self,buildings).is_empty():
		return false
	var observed := {}
	var count := 0
	for row: Dictionary in buildings.values():
		var stacks := []
		for slot: Dictionary in row.plan.searches:
			var box := row.host.get_node("Storage_"+slot.id) as LootContainer
			count += 1
			stacks.append_array(box.grid.stacks())
		if row.plan.id in _receipt.selected:
			Supply._add(observed,Supply.measure(stacks))
		elif not stacks.is_empty():
			return false
	if observed!=_receipt.total or count!=zone.containers.size():
		return false
	_receipt.erase("nearby")
	_receipt.erase("districts")
	_receipt.erase("groups")
	return true


func _insert() -> void:
	# Use the normal encounter. The launcher's meter settings select
	# the same viewport, tier and uncapped graphics as the city suite.
	testing = false
	super()
	if started:
		_work.call_deferred()


func _cell_key(point_: Vector2) -> Vector2i:
	return Vector2i((point_/24.).floor())


func _observe() -> void:
	var now := Time.get_ticks_usec()
	if drifters:
		var near := 0
		var positions: PackedVector3Array = drifters.pop.pos
		for pos: Vector3 in positions:
			var xz := Vector2(pos.x,pos.z)
			if not Geometry2D.is_point_in_polygon(xz,zone.ring):
				_breaches["boundary"] = str(pos)
			for key: String in _cells.get(_cell_key(xz),[]):
				var lot: Dictionary = zone.lots[key]
				if not lot.envelope.has_point(xz) or not Geometry2D.is_point_in_polygon(xz,lot.polygon):
					continue
				var local: Vector3 = lot.inverse*pos
				if buildings[key].plan.access in ["conditional","inaccessible"]:
					_breaches[key] = str(local)
				else:
					_counts[key] = int(_counts.get(key,0))+1
					var map := get_world_3d().navigation_map
					var path := routes.path(map,zone.landmarks.get(key,player.global_position),pos)
					if path.is_empty() or path[-1].distance_to(pos)>.60:
						_breaches[key+"/sealed"] = str(local)
			if pos.distance_squared_to(player.global_position)<30.*30.:
				near += 1
		_peak = maxi(_peak,drifters.proxies.size())
		_peak_near = maxi(_peak_near,near)
		_samples += positions.size()
	_heap_bytes = maxi(_heap_bytes,int(Performance.get_monitor(Performance.MEMORY_STATIC)))
	_awake = maxi(_awake,infected.size())
	_sampling_us += Time.get_ticks_usec()-now


func _work() -> void:
	await get_tree().physics_frame
	seed(conditions.seed)
	conditions.population = _load
	var began := Time.get_ticks_usec()
	for id: String in buildings:
		var bounds: Rect2 = zone.lots[id].envelope
		var first := _cell_key(bounds.position)
		var last := _cell_key(bounds.end)
		for x in range(first.x,last.x+1):
			for z in range(first.y,last.y+1):
				_cells.get_or_add(Vector2i(x,z),[]).append(id)
		var plan_: Dictionary = buildings[id].plan
		var front: Dictionary = plan_.site.frontage
		var curb := point(front.curb_xyz)
		var toward := curb - point(front.wall_xyz)
		toward.y = 0
		var candidate := curb + toward.normalized()*4.5
		var snapped := routes.closest(get_world_3d().navigation_map,candidate)
		if not snapped.is_finite():
			_excluded.append(id)
			continue
		var clearance := _edge.distance(snapped)
		for row: Dictionary in buildings.values():
			var local: Vector3 = row.host.to_local(snapped)
			for volume: Dictionary in row.plan.volumes:
				var r: Array = volume.rect
				var nearest := Vector2(clampf(local.x,r[0],r[2]),clampf(local.z,r[1],r[3]))
				clearance = minf(clearance,nearest.distance_to(Vector2(local.x,local.z)))
		# Native habitat scatter radius + its allowed snap + body clearance.
		if clearance<3.5+1.8+.3 or snapped.distance_to(candidate)>3.:
			_excluded.append(id)
			continue
		zone.landmarks[id] = snapped
		_admitted+=1
		_margin = minf(_margin,clearance)
	if _admitted<2:
		_reject("No safe street habitat")
		return
	if _load!="none":
		drifters = Director.new()
		add_child(drifters)
		drifters.begin(self)
		drifters.trace = "pressure-trace" in _args
	var admission_us := Time.get_ticks_usec()-began
	print("PRESSURE ready ",_load," ",admission_us," ",_receipt.total)
	if "city-meter" in _args:
		var meter := preload("res://scripts/world/puas/city_meter.gd").new()
		add_child(meter)
		meter.begin(self)
	var traveler := Circuit.new()
	add_child(traveler)
	var start := Engine.get_physics_frames()
	var timer := Timer.new()
	timer.wait_time = .5
	timer.process_callback = Timer.TIMER_PROCESS_PHYSICS
	timer.timeout.connect(_observe)
	add_child(timer)
	_observe()
	timer.start()
	await traveler.run_circuit(self)
	timer.stop()
	_observe()
	var report := {"population":_load,"registered":buildings.size(),"ticks":Engine.get_physics_frames()-start,
		"sampling_us":_sampling_us,"accepted":_admitted,"excluded":_excluded,"min_clearance":_margin,
		"peak_proxies":_peak,"peak_bodies":_awake,"peak_near":_peak_near,"startup_us":admission_us,
		"positions_checked":_samples,
		"peak_mib":snappedf(_heap_bytes/1048576.,.1),"indoor_observations":_counts,"violations":_breaches,
		"checks":traveler.checks,"metres":traveler.route_m,"final_health":player.survivor.health,
		"stream":site.get_node("ShopCells").stats(),"supply":_receipt,"engine":Engine.get_version_info().string,
		"cpu":OS.get_processor_name(),"nav":FileAccess.get_sha256("res://assets/puas/downtown/baked/routes.res")}
	var valid := _breaches.is_empty()
	if drifters:
		var stats: Dictionary = drifters.metrics()
		report["director"] = stats
		if drifters.trace:
			report["phases_us"] = Array(drifters.phases)
		valid = valid and stats.initial==stats.requested and stats.conserved and stats.tick>0
	print("PRESSURE receipt ",JSON.stringify(report))
	var closer := Finish.new()
	get_tree().root.add_child(closer)
	closer.close(self,valid)


func _finish(outcome: String, _where: String) -> void:
	_reject("Pressure walk interrupted "+outcome)
