extends "city_runtime.gd"
## Deane's exercise uses the real Woodlands deployment and the existing
## disposable practice profile. Never allocate this loot in exploration.
var snapshot: PackedByteArray


func _prepare_profile() -> bool:
	if not snapshot.is_empty():
		return load("res://scripts/world/puas/city_reentry.gd").restore_snapshot(self)
	return super()


func _ready() -> void:
	if Game.main or Game.raid or Coop.active() or Profile.coop_pending or Profile.raid_in_progress:
		_reject("Practice needs an idle session")
		return
	testing = "city-test" in _args
	if _baking or _capture or "district-pilot" in _args or "district-baseline" in _args:
		_reject("Use the Woodlands review scene for survey work")
		return
	if testing:
		get_tree().create_timer(300.,true,false,true).timeout.connect(_reject.bind("Review timed out"))
	_review_display()
	setup({"zone":"woodlands","time":"day","weather":"clear","population":"none","seed":1801,"raid_no":1,
		"insertion":"woodlands_northeast","climate":ThermalDB.neutral_climate()})
	_prepare_weather("day")
	zone = Raid.make_zone("woodlands")
	add_child(zone)
	if not _admit():
		_reject("Could not open practice profile")
		return
	zone.build(rng,conditions)
	var district = zone.district
	district.practice = true
	var bounds := zone.bounds
	_edge.setup(zone,PackedVector2Array([bounds.position,Vector2(bounds.end.x,bounds.position.y),bounds.end,
		Vector2(bounds.position.x,bounds.end.y),bounds.position]))
	thermal = load("res://scripts/world/puas/city_rain.gd").new() if "city-rain" in _args else Weather.new()
	add_child(thermal)
	thermal.setup(conditions,zone.thermal_rooms)
	var eye := Camera3D.new()
	add_child(eye)
	eye.position = Vector3(-2270,224,204)
	eye.current = true
	zone.terrain._show_ground(Vector2(eye.position.x,eye.position.z),DemTerrain.SPLIT)
	zone.terrain._ensure_solid(eye.position,1,100)
	var start := Time.get_ticks_msec()
	while not district.complete or nav_regions.is_empty() or not _tiles_ready(get_world_3d().navigation_map):
		if Time.get_ticks_msec()-start>90000:
			_reject("Woodlands street or navigation installation failed")
			return
		await get_tree().physics_frame
	site = district.city
	buildings = site.buildings
	for row: Dictionary in buildings.values():
		if not Binding.storage(row.host,row.plan,zone):
			_reject("Failed practice allocation at "+row.plan.id)
			return
	plan = buildings.main_1801.plan
	var market: Node3D = buildings.main_1801.host
	zone.player_spawn = market.global_transform.translated_local(point(plan.spawn))
	var map := get_world_3d().navigation_map
	var local_routes := Network.DistrictRoutes.new()
	_portals.assign(site.find_children("*","Door",true,false))
	local_routes.install(map,nav_regions,_portals)
	routes = local_routes
	if not _safe_insertion(map):
		_reject("Deane insertion blocked")
		return
	nav_ms = Time.get_ticks_msec()-start
	eye.free()
	await _insert()
