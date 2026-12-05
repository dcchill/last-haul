class_name LDGameplayPlacer
extends RefCounted
## Evaluates room geometry and places tactical combat elements:
## low cover, high cover, defensive corners, flanking routes, loot points, and ambush markers.

enum CoverType {
	LOW,   # e.g. waist-high barrier, crate, desk (0.8m - 1.0m)
	HIGH,  # e.g. tall cabinet, pillar, structural column (2.0m - 2.5m)
	CORNER # tactical peek corner
}

static func populate_gameplay_elements(root_3d: Node3D, layout: LDLayout, params: LDGeneratorParams = null) -> Node3D:
	var gameplay_root := Node3D.new()
	gameplay_root.name = "GameplayElements"
	root_3d.add_child(gameplay_root)

	var rng := RandomNumberGenerator.new()
	rng.seed = (layout.generation_seed + 9999) if layout != null else 12345

	for fl in layout.floors:
		var floor_gp := Node3D.new()
		floor_gp.name = "Floor_%d_Gameplay" % (fl.floor_index + 1)
		gameplay_root.add_child(floor_gp)

		for r: LDRoom in fl.rooms.values():
			_populate_room_gameplay(r, fl, floor_gp, rng)

	return gameplay_root

static func _populate_room_gameplay(r: LDRoom, fl: LDFloor, parent: Node3D, rng: RandomNumberGenerator) -> void:
	var r_center := r.get_center()
	var r_size := r.rect.size
	var elev := fl.elevation

	var room_gp := Node3D.new()
	room_gp.name = "GP_%s" % r.name.replace(" ", "_")
	parent.add_child(room_gp)

	# 1. Structural Pillars for large rooms (width >= 8 or height >= 8)
	if r_size.x >= 8.0 and r_size.y >= 8.0:
		var pillar_x_offsets := [-r_size.x * 0.25, r_size.x * 0.25]
		var pillar_y_offsets := [-r_size.y * 0.25, r_size.y * 0.25]
		for px in pillar_x_offsets:
			for py in pillar_y_offsets:
				var pillar_pos := Vector3(r_center.x + px, elev + fl.ceiling_height * 0.5, r_center.y + py)
				var pillar := _create_pillar(pillar_pos, fl.ceiling_height)
				room_gp.add_child(pillar)

	# 2. Combat Cover based on room type
	match r.room_type:
		"office", "meeting":
			# Desks / Conference tables providing low cover
			var num_cover := clampi(int(r_size.x * r_size.y / 24.0), 1, 4)
			for i in range(num_cover):
				var cx := rng.randf_range(r.rect.position.x + 1.5, r.rect.position.x + r_size.x - 1.5)
				var cy := rng.randf_range(r.rect.position.y + 1.5, r.rect.position.y + r_size.y - 1.5)
				var cover := _create_cover(Vector3(cx, elev + 0.45, cy), Vector3(1.6, 0.9, 0.8), CoverType.LOW)
				room_gp.add_child(cover)

		"storage", "warehouse", "armory":
			# Crates / High racks providing alternating high and low cover
			var num_crates := clampi(int(r_size.x * r_size.y / 16.0), 2, 6)
			for i in range(num_crates):
				var cx := rng.randf_range(r.rect.position.x + 1.5, r.rect.position.x + r_size.x - 1.5)
				var cy := rng.randf_range(r.rect.position.y + 1.5, r.rect.position.y + r_size.y - 1.5)
				var is_high := rng.randf() < 0.5
				var size := Vector3(1.2, 2.2, 1.0) if is_high else Vector3(1.2, 1.0, 1.2)
				var cover := _create_cover(Vector3(cx, elev + size.y * 0.5, cy), size, CoverType.HIGH if is_high else CoverType.LOW)
				room_gp.add_child(cover)

		"lab", "biolab":
			# Lab benches
			var bench_pos := Vector3(r_center.x, elev + 0.5, r_center.y)
			var bench := _create_cover(bench_pos, Vector3(minf(r_size.x - 2.5, 4.0), 1.0, 1.2), CoverType.LOW)
			room_gp.add_child(bench)

		"entrance":
			# Security desk or reception counter in front of entrance
			var desk_pos := Vector3(r_center.x, elev + 0.55, r_center.y)
			var desk := _create_cover(desk_pos, Vector3(3.0, 1.1, 1.0), CoverType.LOW)
			desk.name = "ReceptionCounter"
			room_gp.add_child(desk)

	# 3. Tactical Markers (Loot Points, Ambush Markers)
	var loot_marker := Marker3D.new()
	loot_marker.name = "LootPoint"
	loot_marker.position = Vector3(r.rect.position.x + 1.0, elev + 0.1, r.rect.position.y + 1.0)
	loot_marker.set_meta("room_id", r.id)
	loot_marker.set_meta("room_type", r.room_type)
	room_gp.add_child(loot_marker)

static func _create_cover(pos: Vector3, size: Vector3, type: CoverType) -> Node3D:
	var sb := StaticBody3D.new()
	sb.name = "Cover_%s" % ("High" if type == CoverType.HIGH else "Low")
	sb.position = pos

	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	cs.shape = shape
	sb.add_child(cs)

	var mi := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.38, 0.42, 0.35) if type == CoverType.LOW else Color(0.28, 0.32, 0.38)
	box.material = mat
	mi.mesh = box
	sb.add_child(mi)

	sb.set_meta("is_cover", true)
	sb.set_meta("cover_type", type)
	return sb

static func _create_pillar(pos: Vector3, height: float) -> Node3D:
	var sb := StaticBody3D.new()
	sb.name = "StructuralPillar"
	sb.position = pos

	var size := Vector3(0.6, height, 0.6)
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	cs.shape = shape
	sb.add_child(cs)

	var mi := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.5, 0.52, 0.55)
	mat.roughness = 0.9
	box.material = mat
	mi.mesh = box
	sb.add_child(mi)

	return sb
