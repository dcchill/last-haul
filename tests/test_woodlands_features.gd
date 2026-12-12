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
