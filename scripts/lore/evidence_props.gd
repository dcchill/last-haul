extends RefCounted
## Floor-centred, +Z toward the reader. The gameplay owner handles collision
## and interactions. Paper and labels are baked from the same evidence rows.
const ART := "res://assets/lore/props/"
const FINISH := preload("res://shaders/loot.gdshader")


static func build(site_id: String, records: Array) -> Node3D:
	var holder := Node3D.new()
	holder.name = "Records_" + site_id
	var path := ART + site_id
	if not ResourceLoader.exists(path + ".res"):
		push_error("Missing evidence assembly " + site_id)
		holder.set_meta("size", Vector3(1.0, 1.2, 0.55))
		holder.set_meta("focus", Vector3(0, 0.95, 0))
		return holder
	var display := MeshInstance3D.new()
	display.name = "PrintedEvidence"
	display.mesh = load(path + ".res")
	display.visibility_range_end = 62.0
	display.visibility_range_end_margin = 5.0
	var material := ShaderMaterial.new()
	material.shader = FINISH
	material.set_shader_parameter("grain", preload("res://assets/loot/grain.png"))
	material.set_shader_parameter("patina", preload("res://assets/loot/wear/patina.png"))
	material.set_shader_parameter("artwork", load(path + ".png"))
	var seed_value := site_id.hash()
	material.set_shader_parameter("drift", Vector3(seed_value & 255,
		(seed_value >> 8) & 255, (seed_value >> 16) & 255) / 256.0)
	display.material_override = material
	holder.add_child(display)
	holder.set_meta("size", display.get_aabb().size)
	holder.set_meta("focus", display.mesh.get_meta("focus"))
	holder.set_meta("speaker", display.mesh.get_meta("speaker", holder.get_meta("focus")))
	if OS.is_debug_build():
		var documents := PackedStringArray()
		for row in records:
			if row is Dictionary and row.get("kind") == "document":
				documents.append(row.id)
		if not documents.is_empty() and documents != display.mesh.get_meta("documents"):
			push_warning("Rebuild printed evidence for %s with tools/lore/props" % site_id)
	return holder
