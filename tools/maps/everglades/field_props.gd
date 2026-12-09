extends Node
## Places the garden and waterside dressing props (data/kit.json) on the Everglades map and
## writes them to scenes/maps/everglades/field_props.tscn, which everglades.tscn instances.
##   godot --headless --path . res://tools/maps/everglades/field_props.tscn
## It launches a raid and measures each spot on the built map: floors, walls, table tops and
## pier decks, keeping doors clear. Run it again after the buildings or terrain change. It
## writes only that one scene, so it is safe beside hand edits.
## `-- --shots=<dir>` (with a window) changes nothing and photographs each group in place.

const Gen := preload("res://tools/maps/everglades/gen.gd")
const Plan := preload("res://tools/maps/eden/plan.gd")
## The campus walking loops the eden suite follows; solid props keep off them.
const Walks := preload("res://tests/test_eden.gd")
const OUT := "res://scenes/maps/everglades/field_props.tscn"
const WATER := -0.3
## Interior pieces stop drawing a little past the buildings' own range; outdoor ones farther.
const INDOOR_RANGE := 45.0
const OUTDOOR_RANGE := 90.0

## Walked through rather than blocked by: low or thin clutter.
const SOFT := ["seedling_tray", "watering_can", "trowel_set", "garden_shears", "specimen_press", "label_stake",
	"drip_manifold", "sprinkler_head", "pruning_debris", "dock_cleat", "mooring_rope_coil", "boat_paddle", "fuel_line",
	"tackle_box", "secchi_disk", "dry_bag", "sample_bucket", "insect_light_trap", "boat_fender", "boat_fender_hung",
	"landing_net", "water_sampling_pole", "life_ring", "shade_cloth_roll", "fishing_rod_holder", "nursery_pot_stack",
	"staff_gauge", "dock_ladder"]
## Height of a wall prop's lowest point above the floor.
const HANG := {"life_ring": 0.9, "shade_cloth_roll": 1.75, "fishing_rod_holder": 0.25, "landing_net": 0.45,
	"water_sampling_pole": 0.05, "boat_fender_hung": 0.8}
## These two keep their light; every other lamp prop is dead.
var lit := {"grow_light": 1, "insect_light_trap": 1}

## [how, "Building/Room", prop...]: "wall" against a wall (hung props at their height),
## "floor" in open floor, "top" on a bench, desk or counter (falls back to a wall).
const ROOMS := [
	# Eden conservatory: propagation and the gardener's store
	["wall", "Eden Conservatory/Propagation", "potting_bench", "nursery_pot_stack", "grow_light", "watering_can"],
	["top", "Eden Conservatory/Propagation", "seedling_tray", "seedling_tray", "trowel_set", "garden_shears"],
	["wall", "Eden Conservatory/Store", "shade_cloth_roll", "fertilizer_sacks", "potting_bench", "garden_hose_reel", "compost_sifter"],
	["floor", "Eden Conservatory/Store", "wheelbarrow", "fertilizer_sacks_split"],
	["top", "Eden Conservatory/Ferns", "seedling_tray", "garden_shears", "watering_can", "trowel_set"],
	["floor", "Eden Conservatory/Ferns", "label_stake", "nursery_pot_stack", "sprinkler_head"],
	["floor", "Eden Conservatory/Palms", "tree_stakes", "tree_stakes", "label_stake", "label_stake", "label_stake", "pruning_debris", "sprinkler_head"],
	["floor", "Eden Conservatory/Waters", "sample_bucket", "staff_gauge"],
	["floor", "Eden Conservatory/Entry", "label_stake", "garden_trellis"],
	# Eden headquarters labs and stores
	["top", "Eden Headquarters/HqBotany", "specimen_press", "specimen_press", "seedling_tray", "grow_light", "trowel_set"],
	["wall", "Eden Headquarters/HqBotany", "nursery_pot_stack", "fertilizer_sacks"],
	["top", "Eden Headquarters/HqWater", "secchi_disk", "sample_bucket"],
	["wall", "Eden Headquarters/HqWater", "water_sampling_pole", "dry_bag"],
	["wall", "Eden Headquarters/HqEquipment", "landing_net", "water_sampling_pole", "field_weather_station", "insect_light_trap", "boat_paddle"],
	["wall", "Eden Headquarters/HqWorkshop", "garden_hose_reel", "drip_manifold", "wheelbarrow", "shade_cloth_roll"],
	["top", "Eden Headquarters/HqPrep", "specimen_press"],
	# Visitor centre
	["wall", "Eden Visitor Center/VcGift", "seed_packet_display", "seed_packet_display"],
	["top", "Eden Visitor Center/VcGift", "seedling_tray", "watering_can"],
	["wall", "Eden Visitor Center/VcExhibit", "garden_trellis", "life_ring"],
	["top", "Eden Visitor Center/VcStorage", "specimen_press"],
	["wall", "Eden Visitor Center/VcStorage", "seed_packet_display", "nursery_pot_stack"],
	# marina, boats and fishing camp
	["wall", "Bait & Tackle Marina Store/Gear", "fishing_rod_holder", "landing_net", "life_ring", "mooring_rope_coil", "boat_fender"],
	["top", "Bait & Tackle Marina Store/Gear", "tackle_box", "dock_cleat"],
	["top", "Bait & Tackle Marina Store/Store", "tackle_box", "dry_bag"],
	["wall", "Bait & Tackle Marina Store/Store", "fishing_rod_holder", "boat_fender_hung"],
	["wall", "Bait & Tackle Marina Store/Stock", "boat_paddle", "dry_bag", "mooring_rope_coil"],
	["wall", "Bait & Tackle Marina Store/Workshop", "fuel_line", "boat_launch_roller", "boat_fender"],
	["floor", "Boat Repair Shed/Workshop", "boat_launch_roller", "fuel_line", "fuel_line", "mooring_rope_coil", "boat_fender", "boat_paddle"],
	["wall", "Boat Repair Shed/Workshop", "boat_fender_hung", "boat_fender_hung", "life_ring", "garden_hose_reel"],
	["wall", "Boat Repair Shed/Parts", "boat_fender", "mooring_rope_coil", "sample_bucket"],
	["wall", "Family Cabin/Mudroom", "fishing_rod_holder", "tackle_box", "watering_can"],
	["wall", "Crew Bunkhouse/Drying", "dry_bag", "life_ring", "mooring_rope_coil"],
	["wall", "Cook Shack/Pantry", "sample_bucket"],
	["wall", "Wildlife Ranger Station/Front", "water_sampling_pole", "dry_bag", "life_ring"],
	["wall", "Wildlife Ranger Station/Armory", "boat_paddle", "landing_net", "dry_bag"],
	["top", "Wildlife Ranger Station/Briefing", "secchi_disk", "specimen_press"],
	["floor", "Wrecked Net Shed/Nets", "mooring_rope_coil", "boat_fender", "boat_paddle", "tackle_box"],
	["floor", "Collapsed Pier Shack/Front", "mooring_rope_coil", "tackle_box", "boat_fender"],
	["floor", "Boarded Roadside Shack/Shack", "fertilizer_sacks_split", "watering_can", "pruning_debris"],
]

## Outdoors: [prop, x, z, yaw]. The nearest dry, level, clear ground is used.
const GROUND := [
	# conservatory forecourt and service yard
	["wheelbarrow", -180.0, 146.0, 40.0], ["compost_sifter", -176.0, 148.5, -20.0], ["fertilizer_sacks", -174.5, 146.5, 12.0],
	["fertilizer_sacks_split", -173.5, 150.0, 70.0], ["garden_hose_reel", -183.5, 150.0, 0.0], ["pruning_debris", -178.0, 142.5, 25.0],
	["nursery_pot_stack", -172.5, 148.0, 0.0], ["watering_can", -182.0, 147.5, 100.0], ["garden_trellis", -187.5, 145.0, 0.0],
	["garden_trellis", -190.0, 145.0, 0.0], ["tree_stakes", -184.0, 141.0, 0.0], ["tree_stakes", -178.0, 140.0, 30.0],
	["sprinkler_head", -182.0, 143.0, 0.0], ["label_stake", -186.0, 143.5, 0.0], ["label_stake", -181.0, 141.5, 0.0], ["drip_manifold", -188.5, 143.0, 0.0],
	# campus walk and headquarters court
	["tree_stakes", -99.5, 90.0, 0.0], ["tree_stakes", -99.5, 106.0, 0.0], ["sprinkler_head", -99.0, 98.0, 0.0],
	["label_stake", -96.5, 93.0, 90.0], ["label_stake", -96.5, 112.0, 90.0], ["drip_manifold", -99.0, 115.0, 90.0],
	["pruning_debris", -98.0, 121.0, 80.0], ["wheelbarrow", -97.5, 118.0, 190.0], ["garden_hose_reel", -173.5, 125.0, 90.0],
	["compost_sifter", -176.0, 120.0, 90.0],
	# field research outside the ranger station
	["field_weather_station", -22.0, 40.0, 20.0], ["insect_light_trap", -20.5, 42.5, 0.0], ["sample_bucket", -23.0, 42.0, 0.0],
	# working banks: boat shed, island boat, beaches and the cook shack
	["boat_launch_roller", 37.0, 43.0, -40.0], ["boat_fender", 38.5, 41.0, 20.0], ["fuel_line", 36.0, 40.0, 80.0],
	["mooring_rope_coil", -60.0, -51.0, 0.0], ["dry_bag", -61.5, -49.0, 0.0], ["boat_paddle", -58.0, -49.0, 55.0],
	["boat_fender", -40.0, -152.0, -30.0], ["mooring_rope_coil", -48.0, -154.0, 0.0],
	["boat_fender", 150.0, 127.0, 15.0], ["boat_paddle", 149.0, 130.0, -70.0], ["field_weather_station", 139.0, -25.0, 0.0],
]

## Pier dressing: [pier, prop, along (0 shore end .. 1 water end), side (-1 .. 1), yaw to the pier].
const PIERS := [
	["MarinaPier", "dock_cleat", 0.45, 0.8, 0.0], ["MarinaPier", "dock_cleat", 0.9, 0.8, 0.0], ["MarinaPier", "dock_cleat", 0.9, -0.8, 0.0],
	["MarinaPier", "mooring_rope_coil", 0.72, -0.55, 40.0], ["MarinaPier", "tackle_box", 0.55, -0.7, 15.0], ["MarinaPier", "dry_bag", 0.35, 0.65, 0.0],
	["RangerDock", "dock_cleat", 0.85, 0.8, 0.0], ["RangerDock", "sample_bucket", 0.75, -0.6, 0.0], ["RangerDock", "secchi_disk", 0.6, -0.55, 70.0],
	["NorthCampDock", "dock_cleat", 0.8, -0.8, 0.0], ["NorthCampDock", "boat_paddle", 0.5, 0.6, 5.0], ["NorthCampDock", "tackle_box", 0.7, 0.6, -20.0],
	["BoatShedDock", "dock_cleat", 0.55, 0.8, 0.0], ["BoatShedDock", "dock_cleat", 0.88, 0.8, 0.0], ["BoatShedDock", "mooring_rope_coil", 0.65, -0.6, 0.0],
	["AirboatLanding", "dock_cleat", 0.8, 0.8, 0.0], ["AirboatLanding", "mooring_rope_coil", 0.5, -0.6, 0.0], ["AirboatLanding", "dry_bag", 0.3, 0.65, 0.0],
]
## Off the pier: [pier, "ladder"|"fender"|"gauge", along, side (-1 or 1; 0 is the water end)].
const EDGES := [
	["MarinaPier", "ladder", 1.0, 0], ["MarinaPier", "fender", 0.65, 1], ["MarinaPier", "fender", 0.82, -1], ["MarinaPier", "gauge", 0.75, 1],
	["RangerDock", "gauge", 0.9, -1], ["RangerDock", "ladder", 1.0, 0],
	["BoatShedDock", "fender", 0.6, 1], ["BoatShedDock", "fender", 0.85, 1], ["BoatShedDock", "ladder", 1.0, 0],
	["AirboatLanding", "fender", 0.7, -1], ["AirboatLanding", "gauge", 0.9, 1],
	["NorthCampDock", "fender", 0.75, 1],
]

var raid: Raid
var space: PhysicsDirectSpaceState3D
var rooms := {}          # "Building/Room" -> {xf, rect}
var piers := {}          # name -> {centre, along, across, length, width, top}
var doors: Array = []    # Vector3
var walks: Array = []    # points along the campus routes
var placed: Array = []   # AABB, world
var pieces := {}         # group name -> {items, floor_y, indoor}
var missing: Array = []

func _ready() -> void:
	var shots := ""
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="):
			shots = arg.trim_prefix("--shots=")
	# Start from an empty scene, so a rerun does not measure against its own props.
	if shots == "":
		_save({})
	Profile.save_path = "user://field_props_profile.json"
	Profile.new_profile()
	var origins := {"hq": Plan.HQ_AT, "vc": Plan.VC_AT, "gh": Plan.GH_AT}
	for route: Array in Walks.ROUTES.values():
		var at: Vector2 = origins.get(route[0], Vector2.ZERO)
		var points: Array = route[1].map(func(q): return Vector3(q[0] + at.x, q[1], q[2] + at.y))
		for i in points.size() - 1:
			var steps := ceili((points[i] as Vector3).distance_to(points[i + 1]) / 0.2)
			for k in steps + 1:
				walks.append((points[i] as Vector3).lerp(points[i + 1], float(k) / maxi(steps, 1)))
	var map: Node3D = (load("res://scenes/maps/everglades/everglades.tscn") as PackedScene).instantiate()
	_survey(map, Transform3D.IDENTITY, "")
	map.free()
	var cond := Raid.roll_conditions(1, [], "everglades")
	cond.airboat = true
	cond.time = "day"
	cond.weather = "clear"
	raid = Raid.new()
	raid.headless_test = true
	raid.setup(cond)
	add_child(raid)
	while not raid.started:
		await get_tree().process_frame
	for e in raid.infected:
		e.queue_free()
	raid.infected.clear()
	raid.player.set_physics_process(false)
	raid.player.global_position = Vector3(0, 80, 0)
	await get_tree().physics_frame
	await get_tree().physics_frame
	space = raid.get_world_3d().direct_space_state
	if shots != "":
		await _photograph(shots)
		get_tree().quit()
		return
	_place_piers()
	for row: Array in ROOMS:
		_place_room(row[0], row[1], row.slice(2))
	for row: Array in GROUND:
		_place_ground(row[0], Vector2(row[1], row[2]), row[3])
	_save(pieces)
	var count := 0
	var kinds := {}
	for g: String in pieces:
		count += pieces[g].items.size()
		for item: Array in pieces[g].items:
			kinds[item[0]] = int(kinds.get(item[0], 0)) + 1
	for m: String in missing:
		print("FIELD missed: ", m)
	print("FIELD placed %d props of %d kinds in %d groups, %d missed" % [count, kinds.size(), pieces.size(), missing.size()])
	get_tree().quit()

func _survey(n: Node, xf: Transform3D, building: String) -> void:
	if n is Node3D:
		xf = xf * (n as Node3D).transform
	if n is MapBuilding:
		building = n.name
	if n is MapRoom:
		rooms["%s/%s" % [building, n.name]] = {"xf": xf, "rect": (n as MapRoom).rect()}
	if n is MapDoor:
		doors.append(xf * Vector3((n as MapDoor).width * 0.5, 0, 0))
	if n is CollisionShape3D and n.shape is BoxShape3D and is_equal_approx(n.shape.size.y, 0.16):
		var holder := String(n.get_parent().get_parent().name)
		if holder.ends_with("Dock") or holder.ends_with("Pier") or holder.ends_with("Landing"):
			var size: Vector3 = n.shape.size
			piers[holder] = {"centre": xf.origin, "along": xf.basis.x.normalized(), "across": xf.basis.z.normalized(),
				"length": size.x, "width": size.z, "top": xf.origin.y + size.y * 0.5}
	for c in n.get_children():
		_survey(c, xf, building)

func _add(group: String, name: String, xf: Transform3D, floor_y: float, indoor: bool) -> void:
	var options := {"wear": "abandoned"}
	if name in SOFT:
		options.solid = false
	if name in ["grow_light", "insect_light_trap"]:
		if lit[name] > 0:
			lit[name] -= 1
		else:
			options.lights = false
			options.swap = {"light_warm": "pbr_plastic_white", "light_cool": "pbr_plastic_white"}
	if not pieces.has(group):
		pieces[group] = {"items": [], "floor_y": floor_y, "indoor": indoor}
	pieces[group].items.append([name, xf, options])
	placed.append(xf * _local(name))

func _local(name: String) -> AABB:
	var e := KitLib.entry(name)
	var low := KitLib._v3(e.min)
	return AABB(low, KitLib._v3(e.max) - low)

## Whether `name` fits at `xf`: no collider in it, nothing of ours there, no door close.
## `front` is the space kept free before it, `lift` how much of its foot is ignored.
func _fits(name: String, xf: Transform3D, front: float, side: float, lift := 0.05) -> bool:
	var box := _local(name)
	var world := xf * box
	for other: AABB in placed:
		if other.grow(0.04).intersects(world):
			return false
	var c := xf * box.get_center()
	for d: Vector3 in doors:
		if absf(d.y - xf.origin.y) < 2.0 and Vector2(c.x - d.x, c.z - d.z).length() < 1.5 + minf(box.size.x, box.size.z) * 0.5:
			return false
	if not name in SOFT:
		var inverse := xf.affine_inverse()
		var foot := box.grow(0.6)
		for w: Vector3 in walks:
			var local := inverse * w
			if local.y > -0.6 and local.y < 1.5 and local.x > foot.position.x and local.x < foot.end.x and local.z > foot.position.z and local.z < foot.end.z:
				return false
	var low := box.position + Vector3(-side, lift, 0.015)
	var high := box.end + Vector3(side, 0.0, front)
	high.y = maxf(high.y, low.y + 0.08)
	var shape := BoxShape3D.new()
	shape.size = high - low
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = shape
	q.transform = xf * Transform3D(Basis.IDENTITY, (low + high) * 0.5)
	q.collision_mask = 1
	return space.intersect_shape(q, 1).is_empty()

func _ray(from: Vector3, to: Vector3) -> Dictionary:
	var q := PhysicsRayQueryParameters3D.create(from, to, 1)
	q.hit_from_inside = false
	return space.intersect_ray(q)

## Height under (x, z) searching down from `top`, or NAN.
func _floor(x: float, z: float, top: float, depth := 6.0) -> float:
	var hit := _ray(Vector3(x, top, z), Vector3(x, top - depth, z))
	return NAN if hit.is_empty() else float(hit.position.y)

# ------------------------------------------------------------------ rooms

func _place_room(how: String, key: String, names: Array) -> void:
	if not rooms.has(key):
		missing.append("no room " + key)
		return
	var rng := RandomNumberGenerator.new()
	for i in names.size():
		var name: String = names[i]
		rng.seed = hash("%s|%s|%s|%d" % [how, key, name, i])
		var done := false
		if how == "top":
			done = _on_top(key, name, rng)
		if how == "floor":
			done = _in_open(key, name, rng)
		if not done:
			done = _on_wall(key, name, rng)
		if not done:
			done = _in_open(key, name, rng)
		if not done:
			missing.append("%s in %s" % [name, key])

func _room_point(room: Dictionary, local: Vector2) -> Vector3:
	return (room.xf as Transform3D) * Vector3(local.x, 0, local.y)

func _is_wall(n: Node) -> bool:
	var label := String(n.name)
	return n.get_parent() is MapBuilding and not label.begins_with("Furn_") and not label.to_lower().contains("glass")

func _on_wall(key: String, name: String, rng: RandomNumberGenerator) -> bool:
	var room: Dictionary = rooms[key]
	var r: Rect2 = room.rect
	var box := _local(name)
	var hung: bool = KitLib.entry(name).anchor == "wall"
	var base_y := (room.xf as Transform3D).origin.y
	var spots: Array = []
	# [start of the wall, step along it, outward normal, length] in the room's frame
	for wall: Array in [[r.position, Vector2(1, 0), Vector2(0, -1), r.size.x], [Vector2(r.position.x, r.end.y), Vector2(1, 0), Vector2(0, 1), r.size.x],
			[r.position, Vector2(0, 1), Vector2(-1, 0), r.size.y], [Vector2(r.end.x, r.position.y), Vector2(0, 1), Vector2(1, 0), r.size.y]]:
		var u := box.size.x * 0.5 + 0.25
		while u < wall[3] - box.size.x * 0.5 - 0.25:
			spots.append([wall[0] + wall[1] * u, wall[2]])
			u += 0.3
	_shuffle(spots, rng)
	var basis_room := (room.xf as Transform3D).basis.orthonormalized()
	for spot: Array in spots:
		var out: Vector3 = (basis_room * Vector3(spot[1].x, 0, spot[1].y)).normalized()
		var inside := _room_point(room, spot[0]) - out * 1.0
		var floor_y := _floor(inside.x, inside.z, base_y + 1.0)
		if is_nan(floor_y) or absf(floor_y - base_y) > 0.25:
			continue
		var along := Vector3.UP.cross(-out).normalized()
		var y := floor_y + (float(HANG.get(name, 0.0)) if hung else 0.0)
		# The wall must be flat and solid across the whole prop, so no window or doorway.
		var depth := -1.0
		var flat := true
		var heights := [y + box.position.y + 0.08, y + box.end.y - 0.03] if hung else [floor_y + 0.1, floor_y + maxf(box.end.y - 0.03, 0.15)]
		for h: float in heights:
			for s: float in [-0.5, 0.0, 0.5]:
				var from := inside + along * box.size.x * s
				from.y = h
				var hit := _ray(from, from + out * 2.2)
				if hit.is_empty() or not _is_wall(hit.collider):
					flat = false
					break
				var d: float = (hit.position - from).dot(out)
				if depth < 0.0:
					depth = d
				elif absf(d - depth) > 0.03:
					# Floor props only need the wall where they are tallest to be no nearer.
					if hung or d < depth - 0.03:
						flat = false
						break
			if not flat:
				break
		if not flat:
			continue
		var origin := inside + out * (depth - 0.012)
		origin.y = y
		# Wall props start at z = 0; floor props are centred, so stand them off by their back.
		var xf := Transform3D(Basis(along, Vector3.UP, -out), origin)
		if not hung:
			xf.origin -= xf.basis.z * (-box.position.z + 0.015)
			xf.origin.y = floor_y - minf(box.position.y, 0.0)
		if _fits(name, xf, 0.45 if not name in SOFT else 0.1, 0.06 if not name in SOFT else 0.0, 0.05):
			_add(key, name, xf, floor_y, true)
			return true
	return false

func _in_open(key: String, name: String, rng: RandomNumberGenerator) -> bool:
	# A hung prop with no wall behind it would stand on nothing.
	if KitLib.entry(name).anchor == "wall":
		return false
	var room: Dictionary = rooms[key]
	var r: Rect2 = room.rect
	var base_y := (room.xf as Transform3D).origin.y
	var box := _local(name)
	for i in 240:
		var local := Vector2(rng.randf_range(r.position.x + 0.7, r.end.x - 0.7), rng.randf_range(r.position.y + 0.7, r.end.y - 0.7))
		var p := _room_point(room, local)
		var floor_y := _floor(p.x, p.z, base_y + 1.2)
		if is_nan(floor_y) or floor_y - base_y > 0.9 or floor_y < base_y - 0.25:
			continue
		var xf := Gen.at(Vector3(p.x, floor_y, p.z), rng.randf() * 360.0)
		if not _level(xf, box, 0.05):
			continue
		if _fits(name, xf, 0.25, 0.2 if not name in SOFT else 0.05):
			_add(key, name, xf, floor_y, true)
			return true
	return false

## On a bench, desk, counter or crate 0.5 to 1.35 m above the floor.
func _on_top(key: String, name: String, rng: RandomNumberGenerator) -> bool:
	var room: Dictionary = rooms[key]
	var r: Rect2 = room.rect
	var base_y := (room.xf as Transform3D).origin.y
	var box := _local(name)
	var turn := rad_to_deg((room.xf as Transform3D).basis.get_euler().y)
	for i in 2500:
		var local := Vector2(rng.randf_range(r.position.x + 0.2, r.end.x - 0.2), rng.randf_range(r.position.y + 0.2, r.end.y - 0.2))
		var p := _room_point(room, local)
		var top := _floor(p.x, p.z, base_y + 1.7)
		if is_nan(top) or top - base_y < 0.5 or top - base_y > 1.35:
			continue
		var xf := Gen.at(Vector3(p.x, top - minf(box.position.y, 0.0), p.z), turn + 90.0 * rng.randi_range(0, 3) + rng.randf_range(-8, 8))
		if not _level(xf, box, 0.015):
			continue
		if _fits(name, xf, 0.0, 0.0, 0.02):
			_add(key, name, xf, base_y, true)
			return true
	return false

## Whether the ground under a prop's foot is level within `slack`.
func _level(xf: Transform3D, box: AABB, slack: float) -> bool:
	for c: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		var mid := box.get_center()
		var p := xf * Vector3(mid.x + c.x * box.size.x * 0.42, 0, mid.z + c.y * box.size.z * 0.42)
		var y := _floor(p.x, p.z, xf.origin.y + 0.3, 0.8)
		if is_nan(y) or absf(y - xf.origin.y) > slack:
			return false
	return true

func _shuffle(list: Array, rng: RandomNumberGenerator) -> void:
	for i in range(list.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var held: Variant = list[i]
		list[i] = list[j]
		list[j] = held

# ------------------------------------------------------------------ outdoors

func _place_ground(name: String, at: Vector2, yaw: float) -> void:
	var box := _local(name)
	for ring in 24:
		var reach := ring * 0.4
		for k in maxi(1, ring * 5):
			var a := TAU * k / maxi(1, ring * 5)
			var p := at + Vector2(cos(a), sin(a)) * reach
			var y := _floor(p.x, p.y, 3.0, 4.0)
			if is_nan(y) or y < -0.12 or y > 0.7:
				continue
			var xf := Gen.at(Vector3(p.x, y - 0.012, p.y), yaw)
			if _level(xf, box, 0.07) and _fits(name, xf, 0.3, 0.15, 0.12):
				_add("Outdoor %d_%d" % [floori(at.x / 40.0), floori(at.y / 40.0)], name, xf, y, false)
				return
	missing.append("%s outdoors at %s" % [name, at])

func _place_piers() -> void:
	for row: Array in PIERS:
		if not piers.has(row[0]):
			missing.append("no pier " + row[0])
			continue
		var f: Dictionary = piers[row[0]]
		var along := _seaward(f)
		var p: Vector3 = f.centre + along * (float(row[2]) - 0.5) * f.length + f.across * float(row[3]) * f.width * 0.5
		var deck := _floor(p.x, p.z, f.top + 0.5, 1.0)
		if is_nan(deck):
			deck = f.top
		p.y = deck
		var yaw := rad_to_deg(atan2(-along.z, along.x)) + float(row[4])
		_add(row[0], row[1], Gen.at(p, yaw), deck, false)
	for row: Array in EDGES:
		if not piers.has(row[0]):
			continue
		var f: Dictionary = piers[row[0]]
		var along := _seaward(f)
		var side: int = row[3]
		var out: Vector3 = along if side == 0 else f.across * float(side)
		var p: Vector3 = f.centre + along * (float(row[2]) - 0.5) * f.length
		p += out * (0.0 if side == 0 else f.width * 0.5)
		var face := Basis(Vector3.UP.cross(out).normalized(), Vector3.UP, out)
		match row[1]:
			"ladder":  # its rungs stand off the face, its handholds hook back over the deck
				p.y = f.top - 1.55
				_add(row[0], "dock_ladder", Transform3D(face, p + out * 0.2), f.top, false)
			"fender":  # hung from the deck edge by its lanyard
				p.y = f.top - 0.99
				_add(row[0], "boat_fender_hung", Transform3D(face, p + out * 0.005), f.top, false)
			"gauge":   # standing on the bed beside the pier
				var q := p + out * 0.35
				var bed := _floor(q.x, q.z, f.top - 0.3, 5.0)
				if is_nan(bed):
					bed = WATER - 0.8
				q.y = maxf(bed, WATER - 1.1)
				_add(row[0], "staff_gauge", Transform3D(face, q), f.top, false)

## The pier's long axis pointing from the bank to the water.
func _seaward(f: Dictionary) -> Vector3:
	var ends: Array = []
	for sign: float in [1.0, -1.0]:
		var p: Vector3 = f.centre + f.along * sign * (f.length * 0.5 + 1.2)
		var y := _floor(p.x, p.z, 4.0, 12.0)
		ends.append(-9.0 if is_nan(y) else y)
	return f.along if ends[0] < ends[1] else -f.along

# ------------------------------------------------------------------ output

func _save(groups: Dictionary) -> void:
	var root := Node3D.new()
	root.name = "FieldProps"
	var names := groups.keys()
	names.sort()
	for g: String in names:
		var d: Dictionary = groups[g]
		Gen.piece(root, "map_kit", g.replace("/", " - "), Transform3D.IDENTITY,
			{"items": d.items, "floor_y": d.floor_y, "draw_range": INDOOR_RANGE if d.indoor else OUTDOOR_RANGE})
	Gen.save_scene(root, OUT)
	root.free()

# ------------------------------------------------------------------ review

## Per group, the view that sees most of its props, with a torch indoors.
func _photograph(dir: String) -> void:
	DirAccess.make_dir_recursive_absolute(dir)
	var scene: Node3D = (load(OUT) as PackedScene).instantiate()
	var cam := Camera3D.new()
	cam.fov = 70
	add_child(cam)
	var torch := SpotLight3D.new()
	torch.spot_range = 18.0
	torch.spot_angle = 50.0
	torch.light_energy = 2.0
	cam.add_child(torch)
	var index := 0
	for piece: MapKit in scene.get_children():
		var spots: Array = piece.items.map(func(i): return (i[1] as Transform3D) * _local(i[0]).get_center())
		var indoor := String(piece.name).contains(" - ")
		var best := {"score": -1.0}
		for anchor: Vector3 in spots:
			for k in 16:
				for reach: float in ([2.2, 3.5, 5.0] if indoor else [3.5, 5.5, 8.0]):
					var from := anchor + Vector3(cos(TAU * k / 16), 0, sin(TAU * k / 16)) * reach
					var ground := _floor(from.x, from.z, float(piece.floor_y) + 1.4, 4.0)
					if indoor:
						var room: Dictionary = rooms[String(piece.name).replace(" - ", "/")]
						var local := (room.xf as Transform3D).affine_inverse() * from
						if is_nan(ground) or not (room.rect as Rect2).grow(-0.25).has_point(Vector2(local.x, local.z)):
							continue
					from.y = maxf(float(piece.floor_y), -0.3 if is_nan(ground) else ground) + 1.65
					var point := PhysicsPointQueryParameters3D.new()
					point.position = from
					point.collision_mask = 1
					if not space.intersect_point(point, 1).is_empty():
						continue
					var look := anchor
					var score := 0.0
					for p: Vector3 in spots:
						var to := p - from
						if to.normalized().dot((look - from).normalized()) < 0.8 or to.length() > 12.0:
							continue
						var hit := _ray(from, p)
						if hit.is_empty() or (hit.position as Vector3).distance_to(p) < 0.7:
							score += 1.0 / (1.0 + to.length() * 0.15)
					if score > best.score:
						best = {"score": score, "from": from, "at": look}
		if not best.has("from"):
			print("FIELD no view of ", piece.name)
			continue
		cam.look_at_from_position(best.from, best.at)
		cam.current = true
		torch.visible = indoor
		for i in 12:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var image := get_viewport().get_texture().get_image()
		image.resize(640, image.get_height() * 640 / image.get_width())
		image.save_png("%s/%02d_%s.png" % [dir, index, String(piece.name).replace("&", "and").replace(" ", "_")])
		index += 1
	scene.free()
	print("FIELD photographed %d groups" % index)
