extends RefCounted
## Props, trees and plants that come and go by their own distance (DistanceFade), and the
## batches and tiles that hold them.

var t

func _batch(kind: String, spots: Array[Vector3]) -> Node3D:
	var root := Node3D.new()
	var batch := PropBatch.new(root)
	for p in spots:
		batch.add(kind, Transform3D(Basis.IDENTITY, p), false)
	batch.flush()
	return root

func _farthest(spots: Array[Vector3], box: AABB) -> float:
	var all := AABB(spots[0] + box.position, box.size)
	for p in spots:
		all = all.merge(AABB(p + box.position, box.size))
	return spots.map(func(p: Vector3): return p.distance_to(all.get_center())).max()

func test_shared_meshes_are_left_alone() -> void:
	var src: ArrayMesh = Props.entry("chair").mesh
	var before := src.surface_get_material(0)
	var copy := DistanceFade.mesh(src, Vector2.ZERO, Vector2(50, 60))
	t.check(copy != src and src.surface_get_material(0) == before, "the prop's own mesh keeps its material")
	t.eq(copy.get_surface_count(), src.get_surface_count(), "the fading copy has every surface")
	for i in src.get_surface_count():
		t.eq(copy.surface_get_name(i), src.surface_get_name(i), "surface %d keeps its name" % i)
		var m := copy.surface_get_material(i) as ShaderMaterial
		t.check(m != null and m.get_shader_parameter("fade_far") == Vector2(50, 60), "surface %d fades" % i)
		t.eq(m.get_shader_parameter("tint"), (src.surface_get_material(i) as ShaderMaterial).get_shader_parameter("tint"), "surface %d keeps its look" % i)
	t.check(copy == DistanceFade.mesh(src, Vector2.ZERO, Vector2(50, 60)), "copies are cached")
	t.check(not "#define LH_DISTANCE_FADE" in Mats.SURFACE_SHADER.code, "walls keep the plain shader")

func test_plants_grow_and_glass_blends() -> void:
	var tuft := DistanceFade.mesh(Props.entry("grass_tuft").mesh, Vector2.ZERO, Vector2(50, 60))
	t.eq((tuft.surface_get_material(0) as ShaderMaterial).get_shader_parameter("fade_grow"), 1.0, "grass grows out of the ground")
	var glass := DistanceFade.material(Mats.get_mat("glass"), Vector2.ZERO, Vector2(50, 60)) as StandardMaterial3D
	t.check(glass != null and glass.distance_fade_mode == BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA, "glass fades by alpha")
	t.eq((Mats.get_mat("glass") as StandardMaterial3D).distance_fade_mode, BaseMaterial3D.DISTANCE_FADE_DISABLED, "shared glass is unchanged")

func test_batches_outlast_their_props() -> void:
	var spots: Array[Vector3] = [Vector3(1, 0, 1), Vector3(62, 0, 60), Vector3(5, 0, 58)]
	var root := _batch("chair", spots)
	var box: AABB = Props.entry("chair").mesh.get_aabb()
	for mmi: MultiMeshInstance3D in root.find_children("Batch_*", "MultiMeshInstance3D", false, false):
		t.check(mmi.visibility_range_end >= PropBatch.vis_range(box) + _farthest(spots, box), "the batch is drawn until its last prop is gone")
	root.free()

func test_tree_meshes_change_over_without_a_gap() -> void:
	var spots: Array[Vector3] = [Vector3(3, 0, 3), Vector3(70, 0, 75)]
	var root := _batch("tree_spruce_a", spots)
	var full := root.find_children("Batch_*", "MultiMeshInstance3D", false, false)[0] as MultiMeshInstance3D
	var far := root.find_children("Lod_*", "MultiMeshInstance3D", false, false)[0] as MultiMeshInstance3D
	var goes: Vector2 = full.multimesh.mesh.surface_get_material(0).get_shader_parameter("fade_far")
	var comes: Vector2 = far.multimesh.mesh.surface_get_material(0).get_shader_parameter("fade_near")
	t.check(comes.y <= goes.x, "the distant tree is whole before the full one goes")
	var spread := _farthest(spots, Props.entry("tree_spruce_a").mesh.get_aabb())
	t.check(full.visibility_range_end >= goes.y + spread, "the full trees' node outlasts them")
	t.check(far.visibility_range_begin <= maxf(0.0, comes.x - spread), "the distant trees' node is there before them")
	root.free()

func test_plant_tiles_are_built_out_of_sight() -> void:
	var terrain := DemTerrain.new()
	terrain.load_data()
	for layer in [[DemTerrain.GRASS_TILE, 48.0], [DemTerrain.FULL_TILE, 120.0], [DemTerrain.TREE_TILE, DemTerrain.TREE_RANGE]]:
		var corner: float = layer[0] * sqrt(0.5)
		t.check(DemTerrain._load_reach(layer[0], layer[1]) - corner >= layer[1] + 1.0, "a %d m tile's nearest corner is out of range when it is built" % layer[0])
	terrain.free()

func test_threaded_scatter_matches() -> void:
	var terrain := DemTerrain.new()
	terrain.load_data()
	terrain._roads = RoadNetwork.load_default()
	var area := Rect2(-2912, -2080, 32, 32)
	var here := terrain._plan_trees(area)
	var out := []
	WorkerThreadPool.wait_for_task_completion(WorkerThreadPool.add_task(func(): out.append(terrain._plan_trees(area))))
	t.check(not here.is_empty(), "the forest tile has trees")
	t.eq(out[0], here, "a worker scatters the same trees")
	# The packed transforms are the ones trunk collision is made from.
	var count := 0
	for group: Array in here:
		count += group[1].size() / 12
	t.eq(count, terrain._trees_in(area).size(), "every tree with a trunk is drawn")
	var at := terrain._middle(area)
	var tree: Transform3D = Transform3D(Basis(Vector3.UP, 0.7).scaled(Vector3.ONE * 1.4), at + Vector3(3, 1, -2))
	var packed := DemTerrain._pack([tree], at)
	t.check(is_equal_approx(packed[0], tree.basis.x.x) and is_equal_approx(packed[2], tree.basis.z.x) and is_equal_approx(packed[8], tree.basis.x.z), "axes are packed by row")
	t.check(is_equal_approx(packed[3], 3.0) and is_equal_approx(packed[7], 1.0) and is_equal_approx(packed[11], -2.0), "positions are relative to the tile")
	terrain.free()
