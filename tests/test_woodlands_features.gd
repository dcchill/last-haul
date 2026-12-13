extends RefCounted
## Roads and streams of the Woodlands, baked from tools/maps/woodlands.

var t

func _terrain() -> DemTerrain:
	var terrain := DemTerrain.new()
	terrain.load_data()
	return terrain

func test_mask_matches_features() -> void:
	var terrain := _terrain()
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(DemTerrain.FEATURES))
	t.check(data.roads.size() > 100 and data.rivers.size() > 500, "roads and streams are loaded")
	# The mask carries the cleaned spline roads, not every traced strand.
	var net := RoadNetwork.load_default()
	var on_road := 0
	for r in net.roads:
		var p: Vector3 = r.pts[r.pts.size() / 2]
		if terrain.feature_at(p.x, p.z).x > 0.5:
			on_road += 1
	var on_water := 0
	for line: Dictionary in data.rivers:
		var p: Array = line.p[line.p.size() / 2]
		if terrain.feature_at(p[0], p[1]).y > 0.3:
			on_water += 1
	t.check(on_road >= net.roads.size() * 0.95, "the road mask covers the spline roads (%d of %d)" % [on_road, net.roads.size()])
	t.check(on_water >= data.rivers.size() * 0.95, "the stream mask covers the traced streams (%d of %d)" % [on_water, data.rivers.size()])
	t.eq(terrain.feature_at(-4400, -6900), Vector2.ZERO, "open ground carries no feature")
	terrain.free()

func test_streams_lie_below_their_banks() -> void:
	var terrain := _terrain()
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(DemTerrain.FEATURES))
	var checked := 0
	var low := 0
	for k in range(0, data.rivers.size(), 7):
		var line: Dictionary = data.rivers[k]
		var p: Array = line.p[line.p.size() / 2]
		var bed := terrain.height_at(p[0], p[1])
		var bank := 0.0
		for d in [Vector2(9, 0), Vector2(-9, 0), Vector2(0, 9), Vector2(0, -9)]:
			bank = maxf(bank, terrain.height_at(p[0] + d.x, p[1] + d.y))
		checked += 1
		if bed <= bank - 0.2:
			low += 1
	t.check(low >= checked * 0.9, "stream beds are cut below the ground beside them (%d of %d)" % [low, checked])
	terrain.free()

func test_water_is_built() -> void:
	var terrain := _terrain()
	terrain.add_child(Node3D.new())
	terrain._build_water()
	var streams := terrain.get_children().filter(func(n): return n.name.begins_with("Stream_"))
	t.check(streams.size() > 10, "stream water is built in chunks (%d)" % streams.size())
	terrain.free()

func test_cove_scatter_keeps_trunk_collision_in_sync() -> void:
	var terrain := _terrain()
	var p := DemTerrain.OFFICE
	var area := Rect2(p.x-64,p.z-64,128,128)
	var trees := terrain._trees_in(area)
	t.check(not trees.is_empty(), "the surveyed roadside has a forest")
	t.eq(trees, terrain._trees_in(area), "repeat sampling for solids and MultiMeshes is deterministic")
	var in_yard := 0
	for tree in trees:
		var at: Vector3 = tree[0].origin
		if DemTerrain.YARD.has_point(Vector2(at.x,at.z)):
			in_yard += 1
	t.eq(in_yard, 0, "standing trunks leave the survey office clear")
	terrain.free()

func test_station_footpath_and_survey_network() -> void:
	Profile.new_profile()
	var raid := Raid.new()
	raid.headless_test = true
	raid.setup(Raid.roll_conditions(1, [], "woodlands"))
	t.add_child(raid)
	while not raid.started:
		await t.get_tree().process_frame
	var zone: ZoneWoodlands = raid.zone
	t.eq(zone.extractions.size(), 0, "the survey office is not an exit")
	t.eq(zone.containers.size(), 0, "set dressing does not spawn loot")
	t.eq(zone.enemy_spawns.size(), 0, "Woodlands remains unpopulated")
	t.eq(raid.infected.size(), 0, "no enemies were created")
	for ins in zone.insertions:
		var marker := zone.get_node_or_null("Survey_"+ins.id)
		t.check(marker != null, "survey marker for "+ins.id)
		if marker:
			t.check(marker.position.distance_to(ins.pos)>5.0, "clear player start at "+ins.id)
	var p := raid.player
	var door := DemTerrain.OFFICE+Vector3(-1.43,0.18,-4.9)
	zone.terrain._ensure_solid(door,1,100)
	p.global_position = door
	p._yaw = PI
	p.intent_override = DPMIntent.new()
	for frame in 16:
		await t.get_tree().physics_frame
	t.check(p.is_on_floor(),"solid road at approach")
	p.intent_override.move = Vector2(0,-1)
	for frame in 180:
		await t.get_tree().physics_frame
		if p.position.z>DemTerrain.OFFICE.z:
			break
	p.intent_override.move = Vector2.ZERO
	for frame in 18:
		await t.get_tree().physics_frame
	t.check(p.position.z>DemTerrain.OFFICE.z-1.5 and p.is_on_floor(),"player walks through open door")
	t.check(absf(p.position.y-DemTerrain.OFFICE.y)<0.04,"floor collision follows the visible office")
	zone.update_visited(p.position)
	t.check(zone.current_building>=0,"office shown on the raid map")
	p.intent_override.move = Vector2(0,-1)
	for frame in 80:
		await t.get_tree().physics_frame
	t.check(p.position.z<DemTerrain.OFFICE.z+2.0,"back wall blocks player")
	raid.free()
