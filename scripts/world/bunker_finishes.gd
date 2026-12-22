extends RefCounted
## The masonry in the original editable scene has thousands of individual
## bricks with the same floor uniform. Batch static leaves before tree entry.
## Markers, doorways, collision bodies and floor visibility stay on the scene.
static func instantiate(scene: PackedScene) -> Node3D:
	var result := scene.instantiate() as Node3D
	_prepare(result)
	if result.has_node("Shops") and result.has_meta("art_pass"):
		preload("res://scripts/world/bunker_stalls.gd").new().install(result)
	return result

static func _prepare(bunker: Node3D) -> void:
	var groups := {}
	var merged := 0
	var batches := 0
	for part: MeshInstance3D in bunker.find_children("*","MeshInstance3D",true,false):
		if not part.name.begins_with("@MeshInstance3D@") or part.get_child_count() or part.get_script():
			continue
		if part.visibility_range_end or part.visibility_range_begin or not part.visible or part.has_meta("floor"):
			continue
		if not part.mesh or part.mesh.get_surface_count()!=1 or part.material_override or part.material_overlay:
			continue
		if not part.basis.is_equal_approx(part.basis.orthonormalized()) or part.basis.determinant()<0:
			continue
		var material := part.get_active_material(0) as ShaderMaterial
		if not material or material.shader!=PbrLib.SHADER:
			continue
		var cell := Vector2i(floori(part.position.x/8.),floori(part.position.z/8.))
		var key := [part.get_parent(),cell,material,part.cast_shadow,part.get_instance_shader_parameter("floor_y")]
		if not groups.has(key):
			groups[key]=[]
		groups[key].append(part)
	# Freeing a rendering RID may flush all pending shader allocations.
	# Detach every retiring surface before releasing the first instance.
	var retired: Array[MeshInstance3D] = []
	for key: Array in groups:
		var parts: Array = groups[key]
		if parts.size()<2:
			continue
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for piece: MeshInstance3D in parts:
			st.append_from(piece.mesh,0,piece.transform)
		st.set_material(key[2])
		var section := MeshInstance3D.new()
		# The baked bricks already use @MeshInstance3D@N names. After several
		# hub visits Godot's automatic counter can collide with a brick that
		# is about to be freed and leave its replacement outside the tree.
		section.name = "MasonryBatch%d" % batches
		section.mesh = st.commit()
		section.cast_shadow = key[3]
		section.set_instance_shader_parameter("floor_y",key[4])
		key[0].add_child(section)
		for piece: MeshInstance3D in parts:
			piece.mesh = null
			retired.append(piece)
		merged += parts.size()
		batches += 1
	for piece in retired:
		piece.free()
	bunker.set_meta("finish_batches",Vector2i(merged,batches))
