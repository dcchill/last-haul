extends Node
## One-off Everglades coastal test bake. Only writes the named output scene.
const Boundary = preload("res://scripts/world/vegetation/boundary_density_falloff.gd")
const Organic = preload("res://scripts/world/vegetation/organic_density_noise.gd")
const Domain = preload("res://addons/proton_scatter/src/common/domain.gd")
const TransformList = preload("res://addons/proton_scatter/src/common/transform_list.gd")
const Scatter = preload("res://addons/proton_scatter/src/scatter.gd")
const ShapeNode = preload("res://addons/proton_scatter/src/scatter_shape.gd")
const Sphere = preload("res://addons/proton_scatter/src/shapes/sphere_shape.gd")
const OUT = "res://scenes/maps/everglades/districts/coastal_grass_poc.tscn"
const CENTER = Vector3(75.8, 0, -20.84)
const RADIUS = 22.0

func _ready() -> void:
	var started := Time.get_ticks_msec()
	var map = load("res://scenes/maps/everglades/everglades.tscn").instantiate()
	map.get_node("ProtonScatter").enabled = false
	add_child(map)
	await get_tree().process_frame
	var terrain: MapRiverTerrain
	for node in map.find_children("*", "Node3D", true, false):
		if node is MapRiverTerrain:
			terrain = node
			break
	if terrain == null:
		push_error("No terrain found")
		get_tree().quit(1)
		return
	terrain.compute_heights()
	var map_nodes: Array = map.find_children("*", "Node3D", true, false)
	var polygons: Array[PackedVector2Array] = []
	for node in map.get_node("Ground").get_children():
		if node is MeshInstance3D and (node.name.begins_with("Sand") or node.name == "Roads" or node.name == "Yard"):
			var faces: PackedVector3Array = node.mesh.get_faces()
			for i in range(0, faces.size(), 3):
				var polygon := PackedVector2Array()
				for k in 3:
					var p: Vector3 = node.global_transform * faces[i + k]
					polygon.append(Vector2(p.x, p.z))
				polygons.append(polygon)
	var scatter = Scatter.new()
	scatter.enabled = false
	add_child(scatter)
	var shape_node = ShapeNode.new()
	var sphere = Sphere.new()
	sphere.radius = RADIUS
	shape_node.shape = sphere
	shape_node.position = CENTER
	scatter.add_child(shape_node)
	var domain = Domain.new()
	domain.discover_shapes(scatter)
	var candidates = TransformList.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 6012
	for i in 1900:
		var angle := rng.randf_range(0.0, TAU)
		var distance := sqrt(rng.randf()) * RADIUS
		var p := CENTER + Vector3(cos(angle), 0, sin(angle)) * distance
		candidates.list.append(Transform3D(Basis.IDENTITY, p))
	var boundary = Boundary.new()
	boundary._process_transforms(candidates, domain, 612)
	var organic = Organic.new()
	organic.minimum_density = 0.02
	organic._process_transforms(candidates, domain, 991)
	var output := MapScatter.new()
	output.name = "CoastalGrassPOC"
	output.kind = "grass_tuft"
	output.solid = false
	var points := PackedVector3Array()
	var yaws := PackedFloat32Array()
	var scales := PackedFloat32Array()
	for t: Transform3D in candidates.list:
		var p: Vector3 = t.origin
		if _blocked(p, polygons, map_nodes, terrain):
			continue
		var local: Vector3 = terrain.to_local(p)
		p.y = terrain.to_global(Vector3(local.x, terrain.height_at(Vector2(local.x, local.z)), local.z)).y
		points.append(p)
		yaws.append(rng.randf_range(0, 360))
		scales.append(rng.randf_range(0.75, 1.2))
	output.points = points
	output.yaws = yaws
	output.scales = scales
	var packed := PackedScene.new()
	var err := packed.pack(output)
	if err == OK:
		err = ResourceSaver.save(packed, OUT)
	print("Coastal grass: ", points.size(), " instances; bake ms=", Time.get_ticks_msec() - started, " result=", err)
	output.free()
	get_tree().quit(0 if err == OK else 1)

func _blocked(p: Vector3, polygons: Array[PackedVector2Array], map_nodes: Array, terrain: MapRiverTerrain) -> bool:
	var ground: Vector3 = terrain.to_local(p)
	# Conservative shore clearance also covers the triangle material threshold.
	for offset in [Vector2.ZERO, Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]:
		if terrain.height_at(Vector2(ground.x, ground.z) + offset) < -0.001:
			return true
	var flat := Vector2(p.x, p.z)
	for polygon in polygons:
		if Geometry2D.is_point_in_polygon(flat, polygon):
			return true
	for building in map_nodes:
		if building is MapBuilding:
			var local: Vector3 = building.to_local(p)
			if building.footprint.grow(2.0).has_point(Vector2(local.x, local.z)):
				return true
		elif building is MapPath:
			var local: Vector3 = building.to_local(p)
			var q := Vector2(local.x, local.z)
			for i in building.points.size() - 1:
				if q.distance_to(Geometry2D.get_closest_point_to_segment(q, building.points[i], building.points[i + 1])) < building.width * 0.5 + 1.5:
					return true
	return false
