extends RefCounted
## The baked Woodlands road splines (scripts/world/road/road_network.gd).

var t

func test_network_loads_and_is_connected() -> void:
	var net := RoadNetwork.load_default()
	t.check(net.roads.size() > 10, "roads loaded (%d)" % net.roads.size())
	for r in net.roads:
		t.check(r.pts.size() >= 2, "road %s has a line" % str(r.id))
		t.check(r.a >= 0 and r.a < net.nodes.size() and r.b >= 0 and r.b < net.nodes.size(), "road %s ends on nodes" % str(r.id))
		if r.pts.size() < 2:
			return

func test_grade_within_limit() -> void:
	# Main roads keep their class limit; a gravel connector may be as steep as
	# road_network.py's STEEPEST (0.20). Includes the end segments at junctions.
	var net := RoadNetwork.load_default()
	var limit := {"main": 0.08, "gravel": 0.21}
	var worst := 0.0
	for r in net.roads:
		var pts: PackedVector3Array = r.pts
		for i in pts.size() - 1:
			var run := Vector2(pts[i + 1].x - pts[i].x, pts[i + 1].z - pts[i].z).length()
			if run > 0.5:
				worst = maxf(worst, absf(pts[i + 1].y - pts[i].y) / run - limit[r.cls])
	t.check(worst <= 0.0, "no segment is steeper than its class allows (excess %.3f)" % worst)

func test_north_climb_meets_valley_lane() -> void:
	var net := RoadNetwork.load_default()
	var terrain := DemTerrain.new()
	terrain.load_data()
	# The survey is 251 m here. An infeasible climb used to raise the junction
	# to 283 m and disconnect the lane to the southeast.
	var junction := -1
	for i in net.nodes.size():
		var node := net.nodes[i]
		if Vector2(node.x, node.z).distance_to(Vector2(-505, -1152)) < 2.0:
			junction = i
			break
	t.check(junction >= 0 and absf(net.nodes[junction].y - 251.0) < 3.0, "junction follows the valley floor")
	var exits: Array[Vector2] = []
	var highest_bank := 0.0
	for r in net.roads:
		if r.a != junction and r.b != junction:
			continue
		var pts: PackedVector3Array = r.pts
		var end := pts[-1] if r.a == junction else pts[0]
		exits.append(Vector2(end.x, end.z).round())
		# Sample beyond the 16 m terrain blend. A hillside can fall away on
		# one side, but a tall drop on both sides indicates an artificial ridge.
		for i in range(1, pts.size() - 1):
			var p := pts[i]
			var along := pts[i + 1] - pts[i - 1]
			var side := Vector3(-along.z, 0, along.x).normalized() * 24.0
			var left := terrain.height_at(p.x - side.x, p.z - side.z)
			var right := terrain.height_at(p.x + side.x, p.z + side.z)
			highest_bank = maxf(highest_bank, p.y - maxf(left, right))
	t.eq(exits.size(), 3, "both paved approaches and the valley lane meet")
	t.check(Vector2(-333, -1039) in exits, "the climb connects to the southeast lane")
	t.check(highest_bank < 6.0, "no raised causeway (highest bank %.1f m)" % highest_bank)
	terrain.free()

func test_nearest_and_ribbon() -> void:
	var net := RoadNetwork.load_default()
	var p: Vector3 = net.roads[0].pts[net.roads[0].pts.size() / 2]
	var n := net.nearest(p.x, p.z)
	t.check(not n.is_empty() and n.on, "a point on the centreline is on the road")
	t.check(absf(n.y - p.y) < 0.5, "profile height matches")
	t.check(net.surface_at(p.x, p.z) != "", "surface is reported")
	t.check(net.nearest(-4400, -6900, 4.0).is_empty(), "open ground has no road")
	var m := net.ribbon(0)
	t.check(m != null and m.get_surface_count() == 1, "ribbon builds one surface")

func test_terrain_builds_road_collision() -> void:
	var terrain := DemTerrain.new()
	terrain.load_data()
	var net := RoadNetwork.load_default()
	var p: Vector3 = net.roads[0].pts[net.roads[0].pts.size() / 2]
	var root: Node3D = terrain._make_solid(terrain._solid_key(p))
	var found := false
	for c in root.get_children():
		if c is StaticBody3D and str(c.name).begins_with("Road_"):
			found = true
	t.check(found, "the tile under a road carries road collision")
	root.free()
	terrain.free()

func test_road_surfaces_follow_the_graded_grid() -> void:
	var terrain := DemTerrain.new()
	terrain.load_data()
	var net := RoadNetwork.load_default()
	# Paved bend with duplicate survey traces, and a sloping gravel junction.
	for sample in [[26, 145], [16, 15]]:
		var road: Dictionary = net.roads[sample[0]]
		var p: Vector3 = road.pts[sample[1]]
		var tile := terrain._make_solid(terrain._solid_key(p))
		var body := tile.get_node("Road_" + road.cls) as StaticBody3D
		var lift := DemTerrain.PAVED_LIFT if road.cls == "main" else DemTerrain.ROAD_LIFT
		var shape := body.get_child(0).shape as ConcavePolygonShape3D
		var faces := shape.get_faces()
		var matched := false
		for child in tile.get_children():
			if child is MeshInstance3D and child.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX] == faces:
				matched = child.transform == Transform3D.IDENTITY
		t.check(matched, "visible surface matches collision on " + road.cls)
		var worst := 0.0
		for i in range(0, faces.size(), 3):
			var center := (faces[i] + faces[i+1] + faces[i+2]) / 3.0
			for local in [faces[i], faces[i+1], faces[i+2], center]:
				var point: Vector3 = tile.position + local
				var gap := point.y - terrain.height_at(point.x, point.z)
				worst = maxf(worst, absf(gap - lift))
		t.check(lift < 0.01 and worst < 0.001, "road follows terrain throughout each face on " + road.cls)
		if road.cls == "main":
			t.check(absf(terrain.height_at(p.x, p.z) - p.y) < 0.25, "no trench under the through road")
		tile.free()
	terrain.free()


func test_regional_connections_have_render_only_extensions() -> void:
	var net := RoadNetwork.load_default()
	var terrain := DemTerrain.new()
	terrain.load_data()
	for id in [41,42,43,49]:
		var road: Dictionary = net.roads[id]
		var p: Vector3 = road.pts[road.pts.size()/2]
		t.check(not net.nearest(p.x,p.z,2.).is_empty(), "regional road "+str(id)+" is queryable")
		var tile := terrain._make_solid(terrain._solid_key(p))
		t.check(tile.has_node("Road_"+road.cls), "regional road "+str(id)+" has physical pavement")
		tile.free()
	for id in [44,45,46]:
		var road: Dictionary = net.roads[id]
		var p: Vector3 = road.pts[road.pts.size()/2]
		t.check(not DemTerrain.PLAY.has_point(Vector2(p.x,p.z)), "continuation "+str(id)+" is outside play")
		t.check(net.nearest(p.x,p.z,2.).is_empty(), "continuation "+str(id)+" is not routed")
		var faces := net.faces_in(Rect2(Vector2(p.x,p.z)-Vector2.ONE*8.,Vector2.ONE*16.),Vector3.ZERO,0.)
		t.check(faces.has(road.cls+"_visual"), "continuation "+str(id)+" is rendered")
	terrain.free()


func test_county_bridge_deck_above_channel() -> void:
	var net := RoadNetwork.load_default()
	var terrain := DemTerrain.new()
	terrain.load_data()
	var road: Dictionary = net.roads[17]
	var point: Vector3 = road.pts[18]
	var deck := net.span_height(Vector2(point.x,point.z))
	t.check(is_finite(deck) and deck-terrain.height_at(point.x,point.z)>.5,
		"county bridge carries the highway above the channel")
	var tile := terrain._make_solid(terrain._solid_key(point))
	var body := tile.get_node_or_null("Road_main_span") as StaticBody3D
	t.check(body!=null,"county bridge has a dedicated deck collision")
	if body:
		var matched := false
		var faces: PackedVector3Array = body.get_child(0).shape.get_faces()
		for child in tile.get_children():
			if child is MeshInstance3D and child.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]==faces:
				matched = true
		t.check(matched,"county bridge collision matches running surface")
	tile.free()
	terrain.free()


func test_station_utility_poles_clear_the_carriageway() -> void:
	const Station := preload("res://scripts/world/terrain/cove_station.gd")
	var net := RoadNetwork.load_default()
	for offset: Vector2 in Station.POLES:
		var at := DemTerrain.OFFICE+Vector3(offset.x,0,offset.y)
		var nearest := net.nearest(at.x,at.z,10.)
		t.check(not nearest.is_empty() and nearest.dist>nearest.half+.5,
			"Station 07 pole has road clearance "+str(offset))
