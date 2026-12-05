class_name LDSceneConstructor
extends RefCounted
## Assembles and exports generated level geometry, collisions, navigation regions,
## gameplay elements, and dressing into a clean, reusable Godot PackedScene (.tscn).

static func construct_full_level(
	layout: LDLayout,
	build_params: LDBuilderParams = null,
	asset_library: LDAssetLibrary = null,
	generate_navmesh: bool = true
) -> Node3D:
	if build_params == null:
		build_params = LDBuilderParams.new()
	if asset_library == null:
		asset_library = LDAssetLibrary.create_default_library()

	# 1. Base 3D Architecture
	var root := LDMeshBuilder.build_layout_3d(layout, build_params)

	# 2. Gameplay Elements Pass (cover, pillars, loot points)
	LDGameplayPlacer.populate_gameplay_elements(root, layout)

	# 3. Dressing & Props Pass (furniture, lights, equipment)
	LDPropPlacer.dress_level(root, layout, asset_library)

	# 4. Optional NavigationRegion3D wrapping
	if generate_navmesh:
		var nav_region := NavigationRegion3D.new()
		nav_region.name = "LevelNavRegion"
		var nav_mesh := NavigationMesh.new()
		nav_mesh.agent_radius = 0.5
		nav_mesh.agent_height = 1.8
		nav_mesh.agent_max_climb = 0.35
		nav_mesh.agent_max_slope = 45.0
		nav_region.navigation_mesh = nav_mesh

		# Re-parent under nav_region or add nav_region to root
		root.add_child(nav_region)

	return root

static func export_to_scene_file(root_node: Node3D, file_path: String) -> Error:
	var packed_scene := PackedScene.new()
	_set_owner_recursive(root_node, root_node)
	var pack_err := packed_scene.pack(root_node)
	if pack_err != OK:
		printerr("Failed to pack scene: ", pack_err)
		return pack_err

	var save_err := ResourceSaver.save(packed_scene, file_path)
	if save_err != OK:
		printerr("Failed to save scene to ", file_path, ": ", save_err)
		return save_err

	return OK

static func _set_owner_recursive(node: Node, scene_owner: Node) -> void:
	for child in node.get_children():
		child.owner = scene_owner
		_set_owner_recursive(child, scene_owner)
