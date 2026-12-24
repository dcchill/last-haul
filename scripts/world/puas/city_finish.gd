extends RefCounted
## Local Richmond finishes. Do not mutate regional mesh or material resources.
const FLAG := "city-original-finishes"
const PRINT := preload("res://assets/puas/downtown/richmond_transfers.png")
const LEAF := preload("res://scripts/world/puas/city_leaf.gdshader")
const OLD := "res://assets/terrain/cove/transfers.png"
const BODY := "pbr_metal_painted_grey@aged"
const PLATE := "pbr_stainless_brushed"
const Kits := preload("res://scripts/world/terrain/cove_fittings.gd")
static var _valley: WeakRef


static func valley():
	# Seed a private palette before importing the Valley meshes. The generic
	# library only reads that sheet when its transfer slot is still empty.
	if FLAG in OS.get_cmdline_user_args():
		return Kits.acquire("valley_props")
	var bank = _valley.get_ref() if _valley else null
	if not bank:
		bank = Kits.new()
		var label := StandardMaterial3D.new()
		label.resource_name = "transfer"
		label.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		label.albedo_texture = PRINT
		label.roughness = .55
		bank.palette["transfer"] = label
		bank.load_set("valley_props")
		_valley = weakref(bank)
	return bank


static func dress(host: Node3D, plan: Dictionary) -> bool:
	if FLAG in OS.get_cmdline_user_args():
		return true
	for door in host.get_children():
		if not door is Door or not door.has_meta("portal"):
			continue
		var mesh := door.panel.get_node_or_null("KitLeaf/Body") as MeshInstance3D
		if not mesh or mesh.mesh.get_surface_count() != 2:
			return false
		var plate := door.panel.get_node_or_null("KitLeaf/Hardware") as MeshInstance3D
		var portal := str(door.get_meta("portal"))
		var match_open: Array = plan.openings.filter(func(o): return o.id == portal)
		if not plate or match_open.size() != 1:
			return false
		var dest: Array = plan.rooms.filter(func(q): return q.id == match_open[0].b)
		if dest.size() != 1:
			return false
		var room: Array = dest[0].rect
		var center := Vector3((room[0]+room[2])*.5,0,(room[1]+room[3])*.5)
		# The thumb turn belongs on the tenant's side. Only the supplemental
		# lock trim differs between the two faces. Keep the hinge unchanged.
		var toward: bool = door.basis.z.dot(center-door.position)>0.
		plate.basis = Basis.IDENTITY if toward == (portal=="delivery") else Basis.FLIP_Z
		var key := str(plan.id, "/", door.get_meta("portal"))
		var shift := Vector2(float(key.hash()%1021)/1021., float(key.hash()%1867)/1867.)
		for slot in 2:
			var source := mesh.get_active_material(slot) as ShaderMaterial
			var name: String = mesh.mesh.surface_get_name(slot)
			if not source or name not in [BODY,PLATE] or source.get_shader_parameter("projection") != 2:
				return false
			var paint := ShaderMaterial.new()
			paint.shader = LEAF
			for param in ["tint","albedo_tex","normal_tex","orm_tex","wear_tex","repeats",
					"normal_depth","roughness_add","metallic_v","specular_v","dust","grime",
					"value_mul","desaturate","substrate","substrate_roughness","substrate_metallic"]:
				paint.set_shader_parameter(param,source.get_shader_parameter(param))
			paint.set_shader_parameter("plate",name == PLATE)
			paint.set_shader_parameter("shift",shift)
			paint.set_shader_parameter("service",door.get_meta("portal") == "delivery")
			mesh.set_surface_override_material(slot,paint)
	return true
