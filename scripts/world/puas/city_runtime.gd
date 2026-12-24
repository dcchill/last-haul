extends "runtime.gd"
## Opt-in projected city. This inherits the review raid's disposable-profile
## teardown, door hardware and interaction semantics, never its single lot.
const Mission := preload("city_mission.gd")
const Access := preload("city_access.gd")
const District := preload("city_zone.gd")
const Binding := preload("city_bindings.gd")
const Network := preload("city_nav.gd")
const Weather := preload("city_climate.gd")
@export var east_only := false
var _area := {}
var mission: Mission
var buildings := {}
var _args := OS.get_cmdline_user_args()
var _loaded_at := Time.get_ticks_msec()
var _capture := "city-capture" in _args
var _baking := "city-bake" in _args
var _portals: Array[Door] = []


func _reject(reason: String) -> void:
	push_error("Downtown review rejected. " + reason)
	get_tree().quit(1)


func _review_display() -> void:
	if _capture or (testing and "city-meter" in _args):
		Game.settings.merge(Graphics.PRESETS.Low if "low" in _args else Graphics.PRESETS.High, true)
		Game.settings.show_fps = false
		if "city-profile" in _args:
			Game.settings.merge({"vsync":false, "fps_limit":0, "fps_background":0}, true)
			Engine.max_fps = 0
			DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
		ScreenFx.apply()
		get_window().mode = Window.MODE_WINDOWED
		get_window().position = Vector2i(-5000,-5000)
		get_window().borderless = true
		get_window().size = Vector2i(1920,1080)


func _prepare_weather(time: String) -> void:
	if "city-rain" in _args:
		# Use a real rolled weather front, already raining at insertion.
		var exclude := ThermalDB.climates().keys()
		exclude.erase("cold_rain")
		var front := Climate.roll(conditions.seed,time,exclude)
		front.front_start = -120.
		conditions.climate = front


func _ready() -> void:
	if Game.main != null or Game.raid != null or Coop.active() or Profile.coop_pending or Profile.raid_in_progress:
		push_error("Start the downtown review in its own session")
		queue_free()
		return
	testing = "city-test" in _args
	if int(_capture) + int(_baking) + int(testing) > 1:
		_reject("Choose a single launch mode")
		return
	if _capture or _baking or testing:
		# Guard failed deferred test/camera loads as well as the walk.
		var timeout := 1800. if "bench" in _args or "city-traverse=west" in _args else 300.
		get_tree().create_timer(timeout,true,false,true).timeout.connect(_reject.bind("Review timed out"))
	_review_display()
	var time := "night" if "night" in _args else ("dusk" if "dusk" in _args else "day")
	setup({"zone":Binding.ZONE_ID, "time":time,"weather":"fog" if "fog" in _args else "clear",
		"population":"none", "seed":1801, "raid_no":1})
	_prepare_weather(time)
	var district := District.new()
	zone = district
	add_child(zone)
	zone.build(rng,conditions)
	zone.display_name = "Deane District"
	if east_only:
		_area = load("res://data/puas/richmond/east.json").data
		if _area.boundary != District.Survey.data.id or _area.properties.is_empty():
			_reject("Stale eastern survey")
			return
		zone.display_name = "Eastern Downtown"
	if not district.survey(_area):
		_reject("Missing surveyed boundary")
		return
	_edge.setup(zone, district.ring)
	zone.play_limit = _edge
	site = load("res://scripts/world/puas/city.gd").new()
	zone.add_child(site)
	var installed: bool = site.call("install",_area.properties,true) if east_only else site.call("install")
	if not installed:
		_reject("City assembly")
		return
	buildings = site.get("buildings")
	buildings.sort()
	if not Access.validate_catalog(buildings):
		_reject("Invalid or ambiguous downtown station catalogue")
		return
	var start := "main_1801"
	for arg: String in _args:
		if arg.begins_with("city-start="):
			start = arg.trim_prefix("city-start=")
	for id: String in buildings:
		var row: Dictionary = buildings[id]
		if id != row.plan.id or id.validate_filename() != id or not district.parcel(row.host,row.plan):
			_reject("Check placement, boundary or reachable rooms at " + id)
			return
	if start not in buildings or zone.insertion_name(start) == "":
		_reject("Unknown insertion " + start)
		return
	if testing and "city-mission" in _args and (start != "main_1801" or not buildings.has_all(["main_1785","main_1787"])):
		_reject("The Franklin exercise starts at Deane Market and requires Juniper Lunch and Franklin Coil")
		return
	plan = buildings[start].plan
	zone.choose_insertion(start)
	if _baking:
		var success := _compile(district)
		print("CITY BAKE ", success)
		get_tree().quit(0 if success else 1)
		return
	if not _admit():
		_reject("Could not open a disposable session")
		return
	district.light_site()
	if _capture and zone.has_node("DayCycle"):
		zone.get_node("DayCycle").set_process(false)
	if not _register_city():
		_reject("Inspect the parcel bindings or rebuild with -- city-bake")
		return
	await _sync()


func _compile(district: District) -> bool:
	if east_only and "city-routes-only" in _args:
		return Network.new(_area).bake(site,buildings,district.ring)
	if DirAccess.make_dir_recursive_absolute(Binding.BAKED) != OK:
		return false
	for row: Dictionary in buildings.values():
		if not row.plan.searches.is_empty() and Binding.allocation(row.host,row.plan).is_empty():
			push_error("Invalid environmental loot plan at " + row.plan.id)
			return false
	for row: Dictionary in buildings.values():
		if not Binding.bake(row.host,row.plan):
			push_error("Failed to bake parcel " + row.plan.id)
			return false
	return Network.new(_area).bake(site,buildings,district.ring)


func _prepare_profile() -> bool:
	Profile.new_profile()
	return true


func _admit() -> bool:
	_prior_path = Profile.save_path
	_prior_profile = Profile.to_dict()
	var target := "user://puas_" + Coop.random_id() + ".json"
	if FileAccess.file_exists(target) or FileAccess.file_exists(target + ".tmp") \
			or FileAccess.file_exists(target+".return") or target == _prior_path:
		return false
	_profile_path = target
	Profile.save_path = target
	if not _prepare_profile():
		return false
	admission = Profile.begin_raid(conditions.zone)
	if admission < 1:
		return false
	Game.raid = self
	Stimuli.reset()
	Sfx.world_root = self
	Sfx.set_muffled(false)
	ballistics = Ballistics.new()
	add_child(ballistics)
	zone.rare_loot_mult = Profile.character.mod("rare_loot_mult")
	return true


func _register_city() -> bool:
	var tier := Graphics.level("environment_detail", 2)
	if "puas-off" in _args:
		tier = 0
	elif "puas-low" in _args:
		tier = 1
	elif "puas-detail" in _args:
		tier = 2
	if "city-rain" in _args:
		thermal = load("res://scripts/world/puas/city_rain.gd").new()
	else:
		thermal = Weather.new()
	add_child(thermal)
	thermal.setup(conditions,zone.thermal_rooms)
	for row: Dictionary in buildings.values():
		var host: Node3D = row.host
		var manifest: Dictionary = row.plan
		if "city-occlusion" in _args:
			Binding.screens(host)
		if "city-light-range" in _args:
			for lamp: OmniLight3D in host.find_children("*","OmniLight3D",true,false):
				if lamp.distance_fade_enabled or lamp.omni_range > 7.:
					continue
				lamp.distance_fade_enabled = true
				lamp.distance_fade_begin = 46.
				lamp.distance_fade_length = 14.
				lamp.distance_fade_shadow = 27.
		if not Binding.station(host,manifest) or not Binding.storage(host,manifest,zone) \
				or not Binding.wear(host,manifest,self,tier) or not Access.doors(host,manifest):
			push_error("Missing parcel bindings for " + manifest.id)
			return false
		for opening: Dictionary in manifest.openings:
			if opening.state not in ["operable","conditional"]:
				continue
			var door: Door = host.get_node("Door_" + opening.id)
			var key: String = manifest.id + "/"
			door.set_meta("rooms", [key + opening.a, key + opening.b])
			_portals.append(door)
		if "city-near-shadows" in _args:
			# Keep small building lights lit, with shadows at full strength
			# through 12 m. Graphics owns LAMP_FAR exactly. A distinct range
			# beyond the cordon preserves the local fade on settings changes.
			for lamp: OmniLight3D in host.find_children("*","OmniLight3D",true,false):
				if not lamp.shadow_enabled or lamp.omni_range > 7.:
					continue
				if lamp.distance_fade_enabled and lamp.distance_fade_begin != Graphics.LAMP_FAR:
					continue
				lamp.distance_fade_enabled = true
				lamp.distance_fade_begin = Graphics.LAMP_FAR - 1.
				lamp.distance_fade_length = 8.
				lamp.distance_fade_shadow = 12.
		# Keep unopened drawers, real collision and gate state resident even
		# while the renderer is culling the detailed shop interior.
		var fittings := host.get_node_or_null("Fittings")
		if fittings:
			for mesh: GeometryInstance3D in fittings.find_children("*","GeometryInstance3D",true,false):
				if mesh.visibility_range_end == 0:
					mesh.visibility_range_end = Zone.INDOOR_RANGE
					mesh.visibility_range_end_margin = 5.
					mesh.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	thermal.link_doors(_portals)
	return Access.connect_readers(buildings)


## An early map iteration can contain Main at 18th but none of East Cary.
## Check a face per tile before the route cache or the player sees the map.
func _tiles_ready(map: RID) -> bool:
	for region: NavigationRegion3D in nav_regions:
		if NavigationServer3D.region_get_iteration_id(region.get_rid()) == 0:
			return false
	for region: NavigationRegion3D in nav_regions:
		var mesh := region.navigation_mesh
		var count := mesh.get_polygon_count()
		if count == 0:
			continue
		var vertices := mesh.get_vertices()
		var indices := mesh.get_polygon(count >> 1)
		var center := Vector3.ZERO
		for index in indices:
			center += vertices[index]
		var point := region.to_global(center / indices.size())
		if NavigationServer3D.map_get_closest_point(map,point).distance_to(point) > .25:
			return false
	return true


func _sync() -> void:
	var start := Time.get_ticks_msec()
	var map := get_world_3d().navigation_map
	var prior := NavigationServer3D.map_get_iteration_id(map)
	if not Network.new(_area).install(self,site,buildings):
		_reject("Stale street mesh or collider. Rebuild with -- city-bake")
		return
	for door: Door in _portals:
		var link := NavigationLink3D.new()
		link.name = "Threshold"
		link.start_position = Vector3(door.width*.5,.1,.76)
		link.end_position = Vector3(door.width*.5,.1,-.76)
		link.enabled = door.is_open
		door.add_child(link)
		door.toggled.connect(_move_leaf.bind(door,link))
	# Publish the initial set in a single step. Uncapped review sessions
	# otherwise flood Jolt with empty physics frames during tile registration.
	var was_async := NavigationServer3D.map_get_use_async_iterations(map)
	NavigationServer3D.map_set_use_async_iterations(map,false)
	var attempts := 0
	while Time.get_ticks_msec() - start < NAV_SYNC_TIMEOUT_MS:
		await get_tree().physics_frame
		if not is_inside_tree():
			return
		if NavigationServer3D.map_get_iteration_id(map) <= prior or not _tiles_ready(map):
			continue
		if routes.closest(map,zone.player_spawn.origin).distance_to(zone.player_spawn.origin) > 1.:
			continue
		if not _safe_insertion(map):
			# The navigation iteration can arrive before the first collision
			# query sees the pavement. Recheck the same unmodified position
			# on distinct physics ticks. Never move a blocked start sideways.
			attempts += 1
			if attempts < 6:
				continue
			NavigationServer3D.map_set_use_async_iterations(map,was_async)
			_reject("Blocked or unsupported street insertion at " + str(zone.player_spawn.origin)
				+ " after " + str(attempts) + " physics checks")
			return
		NavigationServer3D.map_set_use_async_iterations(map,was_async)
		if attempts:
			print("CITY insertion synchronized on check ",attempts+1," at ",zone.player_spawn.origin)
		nav_ms = Time.get_ticks_msec() - start
		var district_routes := Network.DistrictRoutes.new()
		district_routes.install(map,nav_regions,_portals)
		routes = district_routes
		_insert()
		return
	NavigationServer3D.map_set_use_async_iterations(map,was_async)
	_reject("Navigation did not synchronize")


func _safe_insertion(map: RID) -> bool:
	var p := zone.player_spawn.origin
	var world := get_world_3d().direct_space_state
	var hit := world.intersect_ray(PhysicsRayQueryParameters3D.create(p+Vector3.UP,p-Vector3.UP,1))
	if hit.is_empty() or hit.normal.y < .8 or absf(hit.position.y - p.y) > .55:
		return false
	var foot: Vector3 = hit.position
	if _edge.distance(foot) < 1 or routes.closest(map,foot).distance_to(foot) > .5:
		return false
	var query := PhysicsShapeQueryParameters3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = .34
	capsule.height = 1.8
	query.shape = capsule
	query.collision_mask = DPMEnv.WORLD_AND_DOORS
	query.transform.origin = foot + Vector3.UP * 1.0
	if not world.intersect_shape(query,1).is_empty():
		return false
	zone.player_spawn.origin = foot + Vector3.UP*.1
	return true


func _insert() -> void:
	if east_only:
		preload("city_history.gd").frontages(buildings)
	_spawn_player()
	if "city-rain" in _args:
		thermal.call("cover",self)
	if buildings.has_all(["main_1801","main_1785","main_1787"]):
		var encounter := not _capture and (not testing or "city-mission" in _args)
		mission = Mission.new()
		if not mission.install(self,buildings.main_1801.host,encounter):
			_reject("Missing support for Deane radio or market encounter")
			return
		inventory_ui.svc.providers.quests = mission if encounter else Access.new()
	elif buildings.has("main_1787"):
		inventory_ui.svc.providers.quests = Access.new()
	player._yaw = zone.player_spawn.basis.get_euler().y
	player.dpm.state.body_yaw = player._yaw
	player.view.set_third_person(false)
	infection_start = Profile.infection.duplicate()
	health_start = Profile.health
	started = true
	if testing and "city-meter" in _args:
		var meter := load("res://scripts/world/puas/city_meter.gd").new() as Node
		add_child(meter)
		meter.call("begin",self)
	ready_to_play.emit()
	if "city-profile" in _args:
		var counters := {"ready_ms":Time.get_ticks_msec()-_loaded_at}
		for group in ["MeshInstance3D","MultiMeshInstance3D","OccluderInstance3D","OmniLight3D",
				"CollisionShape3D","NavigationLink3D"]:
			counters[group] = find_children("*",group,true,false).size()
		print("CITY counts ",JSON.stringify(counters))
	print("CITY READY ", JSON.stringify({"id":plan.id,"buildings":buildings.size(),"storage":zone.containers.size(),
		"rooms":zone.interior_rooms.size(),"regions":nav_regions.size(),"polygons":nav_polygon_count(),
		"nav_ms":nav_ms, "spawn":str(zone.player_spawn.origin)}))
	if _capture:
		inspection_mode()
		_photograph.call_deferred()
	elif testing:
		var path := "res://scripts/world/puas/city_walk.gd"
		if "city-conditions" in _args:
			path = "res://scripts/world/puas/city_conditions.gd"
		var test := load(path).new() as Node
		add_child(test)
		test.call_deferred("run",self)
	elif mission:
		notify("Practice raid. See FIELD OS > Operations for the Franklin job. Progress ends on exit.")
	else:
		notify("Downtown review. No extraction or saved progress. Use Pause > Abandon raid to leave.")


func _photograph() -> void:
	await load("res://scripts/world/puas/plates.gd").new().run(self)
	await get_tree().process_frame
	# The scene tree outlives this standalone raid. Unload the voices first
	# and allow the final audio mix to release its resources before shutdown.
	var tree := get_tree()
	tree.create_timer(.25).timeout.connect(tree.quit)
	queue_free()


func _physics_process(_delta: float) -> void:
	if started and not finished:
		if mission and not _capture:
			mission.tick()
		for actor: Infected in infected:
			if not is_instance_valid(actor) or actor.sleeping:
				continue
			# The capsule meets the 90 mm curb just above the normal
			# floor angle. Only adjust it while touching the surveyed street.
			actor.floor_max_angle = deg_to_rad(46.)
			for i in actor.get_slide_collision_count():
				var contact := actor.get_slide_collision(i)
				var surface := contact.get_collider() as StaticBody3D
				if surface and surface.is_in_group("city_surface") and contact.get_normal().y < .78:
					actor.floor_max_angle = deg_to_rad(54.)
					break
		var focus := player.focus as Door
		if focus and focus.locked and focus.has_meta("access_hint"):
			notify(focus.get_meta("access_hint"))
			focus.remove_meta("access_hint")
		var warning := _edge.restrict(player,"foot")
		if warning.begins_with("Quarantine line crossed"):
			notify(warning)


func _exit_tree() -> void:
	if Profile.save_path == _profile_path and _profile_path.begins_with("user://puas_"):
		var partial := _profile_path + ".return"
		if FileAccess.file_exists(partial) and DirAccess.remove_absolute(ProjectSettings.globalize_path(partial)) != OK:
			push_warning("Could not remove the temporary downtown result")
	super()


func _finish(outcome: String, where: String) -> void:
	if testing or not mission or outcome != "extracted":
		super(outcome,where)
		return
	if finished or Profile.save_path != _profile_path or not _profile_path.begins_with("user://puas_"):
		_reject("Invalid standalone result")
		return
	# Keep the result local. The main menu is absent from this scene.
	finished = true
	inventory_ui.abort()
	player.helix.end_all()
	player.process_mode = Node.PROCESS_MODE_DISABLED
	for actor: Infected in infected:
		if is_instance_valid(actor):
			actor.process_mode = Node.PROCESS_MODE_DISABLED
	var result := build_result(outcome,where)
	Profile.apply_raid_result(result)
	if result.get("save_pending",false) or Profile.raid_in_progress or Profile.stats.extracts != 1 \
			or mission.visible_assignments().front().state != "Recovered":
		_reject("Could not recover both plans")
		return
	Game.set_mouse_captured(false)
	notify("Extracted at Deane Market. Both plans recovered. Practice raid complete.")
	print("CITY extracted ",where," recovered=2")
	get_tree().create_timer(3.5).timeout.connect(get_tree().quit)
