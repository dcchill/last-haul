extends RefCounted
## Measured render data, with explicit warnings instead of inferred approvals.

static func geometry(root: Node) -> Array:
	var result := []
	for node: Node3D in root.find_children("*", "Node3D", true, false):
		if not (node is MeshInstance3D or node is MultiMeshInstance3D or node is CollisionShape3D):
			continue
		var row := [String(root.get_path_to(node)), str(node.global_transform)]
		if node is CollisionShape3D:
			row.append(node.shape.get_instance_id() if node.shape != null else 0)
		if node is MeshInstance3D:
			row.append(node.mesh.get_instance_id() if node.mesh != null else 0)
		if node is MultiMeshInstance3D:
			row.append(node.multimesh.get_instance_id() if node.multimesh != null else 0)
		result.append(row)
	return result

static func inspect(root: Node) -> Dictionary:
	var records := []
	for node: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		if node.mesh == null:
			continue
		var triangles := 0
		var uv := true
		var normals := true
		for i in node.mesh.get_surface_count():
			var arrays := node.mesh.surface_get_arrays(i)
			var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
			triangles += (indices.size() if not indices.is_empty() else vertices.size()) / 3
			uv = uv and arrays[Mesh.ARRAY_TEX_UV] != null and arrays[Mesh.ARRAY_TEX_UV].size() == vertices.size()
			normals = normals and arrays[Mesh.ARRAY_NORMAL] != null and arrays[Mesh.ARRAY_NORMAL].size() == vertices.size()
		records.append({"node": String(root.get_path_to(node)), "triangles": triangles,
			"surfaces": node.mesh.get_surface_count(), "uv": uv, "normals": normals,
			"dimensions_m": str(node.mesh.get_aabb().size), "status": "warn",
			"reason": "Aggregate scene mesh: classify source modules before applying per-asset budgets; projection, scale, LOD and appearance need review"})
	return {"meshes": records, "collision_shapes": root.find_children("*", "CollisionShape3D", true, false).size(),
		"multimesh_batches": root.find_children("*", "MultiMeshInstance3D", true, false).size(),
		"status": "warn", "reason": "Existing gameplay geometry retained; numeric inspection is not visual approval"}
