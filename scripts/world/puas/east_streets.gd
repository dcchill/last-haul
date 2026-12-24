extends "streets.gd"
## Use the original street finishes and fittings on the surviving terrain.
## Replace only baked tiles intersecting the three eastern impact sites.

func _replace_tiles(ground: Node3D) -> bool:
	var packet := load("res://assets/puas/downtown/baked/east_damage.scn") as PackedScene
	if not packet:
		return false
	var damage := packet.instantiate()
	ground.add_child(damage)
	if OS.has_feature("editor") and damage.get_meta("source") != FileAccess.get_sha256(PATH):
		push_error("Rebuild the eastern blast sites against the installed street survey")
		return false
	for tile in damage.get_children():
		if tile.name.begins_with("Tile_"):
			var original := ground.get_node_or_null(NodePath(tile.name))
			if not original:
				return false
			original.free()
			tile.owner = null
			for part in tile.find_children("*","",true,false):
				part.owner = null
			tile.reparent(ground,false)
	var fittings: Array = ground.get_meta("fittings",[]).duplicate()
	for site: Vector3 in damage.get_meta("sites"):
		fittings = fittings.filter(func(row: Array) -> bool:
			return Vector2(row[1]-site.x,row[3]-site.z).length() > site.y*1.32)
	ground.set_meta("fittings",fittings)
	return true


func install() -> bool:
	if not is_inside_tree() or get_child_count() or not global_transform.is_equal_approx(Transform3D.IDENTITY):
		return false
	var packet := load(PATH) as PackedScene
	if not packet:
		return false
	var ground := packet.instantiate() as Node3D
	if not ground or ground.get_meta("boundary", "") != LIMIT.data.id or ground.get_meta("pilot"):
		if ground:
			ground.free()
		return false
	if not _replace_tiles(ground):
		ground.free()
		return false
	for item: MeshInstance3D in ground.find_children("*", "MeshInstance3D", true, false):
		if ground.get_node("BlastSites").is_ancestor_of(item):
			continue
		var mesh := item.mesh as ArrayMesh
		for i in mesh.get_surface_count():
			var material := finish(mesh.surface_get_name(i))
			if not material:
				ground.free()
				return false
			item.set_surface_override_material(i, material)
	if not ground.get_child_count():
		ground.free()
		return false
	if ground.has_meta("fittings") and not preload("streets_fittings.gd").install(ground, ground.get_meta("fittings")):
		ground.free()
		return false
	add_child(ground)
	return true
