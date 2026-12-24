extends Raid
## Opt-in, standalone exploration scene. The menu's raid registry stays untouched.
const Allocation := preload("res://scripts/world/environmental_loot.gd")
const Survey := preload("field_plan.gd")
const Detail := preload("detail.gd")
const NAV_PATH := "res://assets/puas/wharf_nav.res"
const LEAF := "kit_inst_doorleaf_security_155"

var site: Node3D
var plan: Dictionary
var testing := false
var _profile_path := ""
var _prior_path := ""
var _prior_profile := {}
var _edge := preload("res://scripts/world/play_limit.gd").new()


func prepare(building: Node3D, manifest: Dictionary) -> void:
	site = building
	plan = manifest
	testing = "puas-test" in OS.get_cmdline_user_args()
	setup({"zone": "puas_wharf", "population": "none", "time": "day", "weather": "clear",
		"seed": int(manifest.seed), "raid_no": 1})


static func point(v: Array) -> Vector3:
	return Vector3(v[0], v[1], v[2])


static func rect(edges: Array) -> Rect2:
	return Rect2(edges[0], edges[1], edges[2] - edges[0], edges[3] - edges[1]).abs()


static func footprint(manifest: Dictionary) -> Rect2:
	var result := rect(manifest.volumes[0].rect)
	for volume: Dictionary in manifest.volumes:
		result = result.merge(rect(volume.rect))
	return result


static func walk_limits(manifest: Dictionary) -> Rect2:
	var sides: Array = manifest.get("walk_bounds", [])
	var shop := footprint(manifest)
	if sides.is_empty():
		return shop.grow(12.0)
	if sides.size() == 4 and sides[0] < sides[2] and sides[1] < sides[3]:
		var bounds := rect(sides)
		var spawn := point(manifest.spawn)
		if bounds.is_finite() and bounds.encloses(shop) and bounds.has_point(Vector2(spawn.x, spawn.z)):
			return bounds
	push_error("Review bounds must include the parcel and insertion")
	return Rect2()


## Fit the actual security leaf in its own 1.55 m kit coordinates. The old
## kick plate and cast lever stay in place. Both faces rotate with the panel.
static func _hardware(leaf: Node3D, service: bool) -> void:
	const BLACK := "pbr_steel_blued@aged"
	const GRIP := "pbr_stainless_brushed"
	const BRASS := "pbr_steel_brass@aged"
	var metal := MeshKit.new()
	for side: int in [-1, 1]:
		var out := Vector3.BACK * side
		# Dark reinforcing plate, polished lever collar and returned grip.
		var post := Vector3(1.46, 1, 0)
		metal.box(BLACK, post + out*.026, Vector3(.095,.205,.008), .003)
		metal.tube(GRIP, post + out*.030, post + out*.039, .037,.031,24)
		metal.cyl(BLACK, post + out*.047, .018, .032, 18, out)
		var grip := post + out*.058
		metal.tube(GRIP, grip, grip + Vector3.LEFT*.154, .015,.014,20)
		metal.sphere(GRIP, grip + Vector3.LEFT*.154, Vector3.ONE*.0141, 2)
		metal.tube(GRIP, grip + Vector3.LEFT*.154, grip + Vector3.LEFT*.17 - out*.021, .014,.011,20)
		for y in [.921,1.079]:
			metal.cyl(GRIP, Vector3(post.x,y,0) + out*.031, .004,.003,12,out)
		# The service lock turns from inside receiving. The office lock
		# turns from inside the office, on the other side of its door.
		var lock := Vector3(1.4,1.24,0)
		metal.box(BLACK, lock + out*.025, Vector3(.115,.164,.006), .002)
		metal.tube(BLACK, lock + out*.047, lock + out*.055, .034,.028,24)
		metal.cyl(BRASS, lock + out*.056, .021,.006,24,out)
		if (side == 1) == service:
			metal.box(BRASS, lock + out*.067, Vector3(.057,.014,.018), .006)
		else:
			metal.box(BLACK, lock + out*.059, Vector3(.004,.022,.002), .0008)
		# Fasteners and rolled protection above the stainless kick plate.
		metal.box(BLACK, Vector3(.77,.308,0) + out*.031, Vector3(1.45,.043,.018), .006)
		for x in [.071,.53,1.01,1.469]:
			for y in [.063,.266]:
				metal.cyl(BLACK, Vector3(x,y,0) + out*.026, .006,.004,12,out)
		if service:
			var eye := Vector3(.77,1.56,0)
			metal.tube(BRASS, eye + out*.022, eye + out*.031, .024,.02,24)
			metal.cyl(BLACK, eye + out*.032, .013,.004,20,out)
	var instance := metal.build_instance()
	instance.name = "Hardware"
	leaf.add_child(instance)


static func install_doors(host: Node3D, manifest: Dictionary) -> bool:
	for opening: Dictionary in manifest.openings:
		if opening.state != "operable":
			continue
		if opening.kind != "door" or not KitLib.has(LEAF) or KitLib.meshes(LEAF).is_empty():
			push_error("Missing compatible leaf at " + opening.id)
			return false
		var door := Door.new()
		door.name = "Door_" + opening.id
		door.set_meta("portal", opening.id)
		door.rotation_degrees.y = 90.0 if opening.wall in ["east", "west"] else 0.0
		door.position = point(opening.at) - door.basis.x * opening.width * .5
		host.add_child(door)
		door.setup(opening.width, opening.height, "metal")
		if not door.apply_kit_leaf("security", {"wear": "aged"}):
			door.free()
			return false
		var leaf := door.panel.get_node("KitLeaf") as Node3D
		_hardware(leaf, opening.id == "delivery")
		for mesh in leaf.find_children("*", "MeshInstance3D", true, false):
			mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			mesh.visibility_range_end = Door.VIS_RANGE
			mesh.visibility_range_end_margin = 5.0
			mesh.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	return true


## The wharf has one playable floor. A solid set on its slab cannot also
## contribute a second walkable surface above or underneath. This includes
## the locked outside stair and van. Keep the surveyed street triangles.
static func _exclude_solids(host: Node3D, geometry: NavigationMeshSourceGeometryData3D) -> void:
	var local := host.global_transform.affine_inverse()
	for node: CollisionShape3D in host.find_children("*", "CollisionShape3D", true, false):
		if node.disabled or not node.get_parent() is StaticBody3D or not node.shape is BoxShape3D:
			continue
		var box := node.shape as BoxShape3D
		var bounds := (local * node.global_transform) * AABB(-box.size*.5, box.size)
		var a := bounds.position
		var b := bounds.end
		if a.y > .2 or b.y < .2:
			continue
		var corners := PackedVector3Array([Vector3(a.x,0,a.z), Vector3(b.x,0,a.z),
			Vector3(b.x,0,b.z), Vector3(a.x,0,b.z)])
		geometry.add_projected_obstruction(corners, -2.5, 5.0, true)


## Only keep components with a street insertion or a playable search stance.
## The office is separate until the staff door opens. A strip of flat paving
## behind the sealed stair has neither and must not attract patrol targets.
static func _prune_routes(mesh: NavigationMesh, manifest: Dictionary) -> bool:
	var anchors := [Vector2(manifest.spawn[0], manifest.spawn[2])]
	for search: Dictionary in manifest.searches:
		anchors.append(Vector2(search.stand[0], search.stand[1]))
	var vertices := mesh.get_vertices()
	var neighbors := {}
	var faces: Array[PackedInt32Array] = []
	var pending: Array[int] = []
	for i in mesh.get_polygon_count():
		var face := mesh.get_polygon(i)
		faces.append(face)
		var ring := PackedVector2Array()
		for j in face.size():
			var p := vertices[face[j]]
			ring.append(Vector2(p.x, p.z))
			neighbors[Vector2i(face[j-1], face[j])] = i
		for anchor: Vector2 in anchors:
			if Geometry2D.is_point_in_polygon(anchor, ring):
				pending.append(i)
				break
	var keep := {}
	while not pending.is_empty():
		var i: int = pending.pop_back()
		if i in keep:
			continue
		keep[i] = true
		var face := faces[i]
		for j in face.size():
			var opposite := Vector2i(face[j], face[j-1])
			if neighbors.has(opposite):
				pending.append(neighbors[opposite])
	if keep.is_empty():
		return false
	var compact := PackedVector3Array()
	var ids := {}
	mesh.clear_polygons()
	for i in faces.size():
		if i not in keep:
			continue
		var face := faces[i]
		for j in face.size():
			var v := face[j]
			if not ids.has(v):
				ids[v] = compact.size()
				compact.append(vertices[v])
			face[j] = ids[v]
		mesh.add_polygon(face)
	mesh.set_vertices(compact)
	return true


static func bake_detail(host: Node3D, manifest: Dictionary) -> bool:
	if not host.is_inside_tree() or not host.transform.is_equal_approx(Transform3D.IDENTITY):
		push_error("Bake the wharf parcel in tree at the origin")
		return false
	if DirAccess.make_dir_recursive_absolute(NAV_PATH.get_base_dir()) != OK:
		return false
	var building := footprint(manifest)
	var limits := walk_limits(manifest)
	if not limits.has_area():
		return false
	# Use Raid's collider mask and player clearances. Limit the single tile to
	# street level so no hidden floors, low roofs or sealed proxies get routes.
	var mesh := Raid._nav_template()
	mesh.agent_max_climb = .2
	mesh.agent_radius = .4
	mesh.filter_baking_aabb = AABB(Vector3(limits.position.x, -2.5, limits.position.y),
		Vector3(limits.size.x, 5.0, limits.size.y))
	var geometry := NavigationMeshSourceGeometryData3D.new()
	NavigationServer3D.parse_source_geometry_data(mesh, geometry, host)
	_exclude_solids(host, geometry)
	for opening: Dictionary in manifest.openings:
		if opening.state != "operable":
			continue
		# Cut the sill, then cross the cut with one link driven by the real leaf.
		var center := point(opening.at)
		var half := Vector3(opening.width * .5 + .25, 0, .26)
		if opening.wall in ["east", "west"]:
			half = Vector3(half.z, 0, half.x)
		var other := Vector3(half.x, 0, -half.z)
		var corners := PackedVector3Array([center - half, center + other, center + half, center - other])
		geometry.add_projected_obstruction(corners, center.y - .2, opening.height, true)
	NavigationServer3D.bake_from_source_geometry_data(mesh, geometry)
	if not _prune_routes(mesh, manifest):
		push_error("No playable navigation component in the wharf parcel")
		return false
	mesh.set_meta("puas_plan", JSON.stringify(manifest).sha256_text())
	if mesh.get_polygon_count() == 0 or ResourceSaver.save(mesh, NAV_PATH, ResourceSaver.FLAG_COMPRESS) != OK:
		return false
	return Survey.bake(manifest, building) and Detail.bake(host, manifest)


func _ready() -> void:
	# Reject nested deployments without quitting the owner's session, touching
	# its save writer, or resetting the other raid's audio and stimuli.
	if Game.main != null or Game.raid != null or Coop.active() or Profile.coop_pending or Profile.raid_in_progress:
		push_error("The PUAS review requires an independent session")
		queue_free()
		return
	if not is_instance_valid(site) or site.get_parent() or not site.transform.is_equal_approx(Transform3D.IDENTITY):
		push_error("Expected a detached parcel in local metre coordinates")
		get_tree().quit(1)
		return
	var limits := walk_limits(plan)
	if not limits.has_area():
		get_tree().quit(1)
		return
	# Keep the original in-memory state separate until the review is gone.
	# A fresh random filename also isolates temporary writes and profile locks.
	_prior_path = Profile.save_path
	_prior_profile = Profile.to_dict()
	_profile_path = "user://puas_" + Coop.random_id() + ".json"
	if FileAccess.file_exists(_profile_path) or FileAccess.file_exists(_profile_path + ".tmp"):
		push_error("Review profile already exists")
		_profile_path = ""
		get_tree().quit(1)
		return
	Profile.save_path = _profile_path
	Profile.new_profile()
	admission = Profile.begin_raid(conditions.zone)
	if admission < 1:
		push_error("Could not create a disposable wharf profile")
		get_tree().quit(1)
		return
	Game.raid = self
	Stimuli.reset()
	Sfx.world_root = self
	Sfx.set_muffled(false)
	ballistics = Ballistics.new()
	add_child(ballistics)
	zone = preload("sky.gd").new()
	add_child(zone)
	zone.add_child(site)
	zone.build(rng, conditions)
	zone.call("light_site")
	zone.display_name = plan.title
	zone.rare_loot_mult = Profile.character.mod("rare_loot_mult")
	zone.insertions.append({"id": "walk", "name": "Shopfront", "pos": site.transform * point(plan.spawn)})
	zone.choose_insertion("walk")
	_register_rooms(limits)
	if not install_doors(site, plan) or not _register_storage() or not Survey.install(site, plan, footprint(plan)):
		push_error("Incomplete bindings for " + plan.id)
		get_tree().quit(1)
		return
	thermal = ThermalWorld.new()
	add_child(thermal)
	thermal.setup(conditions, zone.thermal_rooms)
	thermal.link_doors(get_tree().get_nodes_in_group("doors"))
	var tier := Graphics.level("environment_detail", 2)
	if "puas-detail" in OS.get_cmdline_user_args():
		tier = 2
	elif "puas-low" in OS.get_cmdline_user_args():
		tier = 1
	elif "puas-off" in OS.get_cmdline_user_args():
		tier = 0
	if tier > 0 and not Detail.install(site, plan, self, tier):
		push_error("Rebuild the PUAS receiver with -- puas-bake")
		get_tree().quit(1)
		return
	_install_routes()


func _install_routes() -> void:
	var mesh := load(NAV_PATH) as NavigationMesh
	if not mesh or mesh.get_meta("puas_plan", "") != JSON.stringify(plan).sha256_text():
		push_error("Missing or stale PUAS navigation. Rebuild with -- puas-bake")
		get_tree().quit(1)
		return
	var start := Time.get_ticks_msec()
	var map := get_world_3d().navigation_map
	var initial := NavigationServer3D.map_get_iteration_id(map)
	_add_nav_region(mesh)
	for door: Door in get_tree().get_nodes_in_group("doors"):
		var link := NavigationLink3D.new()
		link.name = "Threshold"
		link.start_position = Vector3(door.width * .5, .1, .72)
		link.end_position = Vector3(door.width * .5, .1, -.72)
		link.enabled = door.is_open
		door.add_child(link)
		door.toggled.connect(_move_leaf.bind(door, link))
	# This is one pre-baked tile. Wait for its registration and a valid spawn.
	while Time.get_ticks_msec() - start < NAV_SYNC_TIMEOUT_MS:
		await get_tree().physics_frame
		if not is_inside_tree():
			return
		var spawn := zone.player_spawn.origin
		if NavigationServer3D.map_get_iteration_id(map) > initial and routes.closest(map, spawn).distance_to(spawn) < .6:
			nav_ms = Time.get_ticks_msec() - start
			_insert()
			return
	push_error("PUAS navigation did not synchronize at the insertion")
	get_tree().quit(1)


func _move_leaf(open: bool, door: Door, link: NavigationLink3D) -> void:
	link.enabled = false
	if open:
		# The leaf tween pauses with the raid. Keep its link in sync if the
		# pause menu was opened in mid-swing.
		await get_tree().create_timer(.46, false).timeout
		if is_instance_valid(door) and door.is_open and absf(door.panel.rotation_degrees.y) >= 85:
			link.enabled = true


func _register_rooms(limits: Rect2) -> void:
	var building := Zone.flat_rect(site.transform, footprint(plan))
	zone.bld(plan.title, building)
	zone.bounds = Zone.flat_rect(site.transform, limits)
	var a := zone.bounds.position
	var b := zone.bounds.end
	# The patrol cordon disables radio 18 m from its edge. This small fixture
	# only needs its out-of-bounds recovery, not the raid's radio restriction.
	_edge.setup(zone, PackedVector2Array([a, Vector2(b.x, a.y), b, Vector2(a.x, b.y), a]))
	var levels := {}
	for level: Dictionary in plan.floors:
		levels[level.id] = level
	for room: Dictionary in plan.rooms:
		if not room.reachable:
			continue
		var level: Dictionary = levels[room.floor]
		var xf := site.transform.translated_local(Vector3.UP * level.y)
		var r := rect(room.rect)
		zone.interior_rooms.append({"id": room.id, "recipe": room.use, "mood": "",
			"rect": r, "xform": xf, "building": plan.id})
		var box := AABB(Vector3(r.position.x, 0, r.position.y), Vector3(r.size.x, level.clear, r.size.y))
		zone.thermal_rooms.append({"aabb": xf * box, "building": plan.id, "kind": room.use, "ruin": false})


func _register_storage() -> bool:
	var budget := {"name": plan.title, "furniture": [], "searches": []}
	var fixtures := {}
	var solids := {}
	for node in site.find_children("*", "Node3D", true, false):
		if node.has_meta("fixture_id"):
			solids[node.get_meta("fixture_id")] = node
	for fixture: Dictionary in plan.fixtures:
		fixtures[fixture.id] = budget.furniture.size()
		budget.furniture.append([fixture.kind, fixture.at[0], fixture.at[2], fixture.yaw])
	for socket: Dictionary in plan.searches:
		if not fixtures.has(socket.fixture) or not solids.has(socket.fixture):
			return false
		var s := socket.duplicate()
		s.index = fixtures[s.fixture]
		var source: Dictionary = plan.fixtures[s.index]
		if source.kind != s.kind or source.room != s.room or source.yaw != s.yaw:
			return false
		budget.searches.append(s)
	if not Allocation.valid_plan(budget) or not ItemDB.loot_tables.has(plan.loot_table):
		return false
	Allocation.install(zone, site, budget, plan.loot_table)
	if zone.containers.size() != plan.searches.size():
		return false
	for i in zone.containers.size():
		var box: LootContainer = zone.containers[i]
		box.name = "Storage_" + plan.searches[i].id
		box.set_meta("search_id", plan.id + "/" + plan.searches[i].id)
	return true


## Keep the project's real movement, HUD, searches and FIELD OS. Skip the global
## systems that deploy encounters and additional supplies on registered maps.
func _insert() -> void:
	_spawn_player()
	player.view.set_third_person(false)
	infection_start = Profile.infection.duplicate()
	health_start = Profile.health
	started = true
	if not testing and "puas-capture" not in OS.get_cmdline_user_args():
		notify("Site review. No extraction or saved progress. Use Pause > Abandon raid to leave.")
	ready_to_play.emit()
	if testing:
		get_tree().create_timer(120).timeout.connect(func():
			push_error("PUAS walk timed out")
			get_tree().quit(1))
		var test := load("res://scripts/world/puas/walk.gd").new() as Node
		add_child(test)
		test.call_deferred("run", self)


func _physics_process(_delta: float) -> void:
	if started and not finished:
		var returned := _edge.distance(player.global_position) < 0
		_edge.restrict(player, "foot")
		if returned:
			notify("Reached the review lot boundary")


func inspection_mode() -> void:
	player.process_mode = Node.PROCESS_MODE_DISABLED
	player.hide()
	hud.hide()
	inventory_ui.hide()
	Game.set_mouse_captured(false)


func _exit_tree() -> void:
	if Game.raid == self:
		super._exit_tree()
		Game.set_mouse_captured(false)
	if _profile_path != "" and Profile.save_path == _profile_path:
		# Reset the admission before restoring the destination. Even a late
		# close notification must never checkpoint review data into a real save.
		Profile.from_dict(_prior_profile)
		Profile.delete_save()
		var tmp := _profile_path + ".tmp"
		if FileAccess.file_exists(tmp) and DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp)) != OK:
			push_warning("Could not remove review write " + tmp)
		Profile.save_path = _prior_path
	if is_instance_valid(site) and not site.get_parent():
		site.free()
	_edge.free()


func _finish(outcome: String, where: String) -> void:
	if testing and outcome == "extracted":
		# Raid's standard test branch returns its result instead of opening the menu.
		headless_test = true
		super._finish(outcome, where)
		return
	finished = true
	Game.set_mouse_captured(false)
	get_tree().quit(1 if testing else 0)
