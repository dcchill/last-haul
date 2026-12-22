extends RefCounted
## Woodlands tree stands. The five survey indices each have a detailed tree
## and its own eight-bearing bake. Both bands use the same survey transform.
const ROOT := "res://assets/terrain/cove/canopy/"
const LIBRARY := preload(ROOT+"canopy.glb")
const SHADER := preload("res://shaders/cove_canopy.gdshader")
const SPECIES := ["ridge_hardwood","hemlock","forked_maple","pasture_hardwood","pasture_maple"]

static func _material(slot: String, swap: float, limit: float) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.resource_name = slot
	mat.shader = SHADER
	mat.set_shader_parameter("cloud_field",ZoneOutdoor._clouds())
	if slot.ends_with("_far"):
		mat.set_shader_parameter("pigment",load(ROOT+slot+".png"))
		mat.set_shader_parameter("horizon",true)
		mat.set_shader_parameter("bearing_normals",load(ROOT+slot+"_field.jpg"))
		mat.set_shader_parameter("fade_near",Vector2(swap-20.,swap-10.))
		mat.set_shader_parameter("fade_far",Vector2(limit-48.,limit))
	else:
		var leaves := slot in ["palmate","serrate","needles"]
		mat.set_shader_parameter("leaves",leaves)
		mat.set_shader_parameter("pigment",load(ROOT+slot+"_Diffuse"+(".png" if leaves else ".jpg")))
		mat.set_shader_parameter("relief",load(ROOT+slot+"_nor_gl.jpg"))
		mat.set_shader_parameter("arm",load(ROOT+slot+"_arm.jpg"))
		mat.set_shader_parameter("fade_far",Vector2(swap-12.,swap))
	return mat

static func install(plants, swap: float, limit: float) -> void:
	var root: Node3D = LIBRARY.instantiate()
	for part: MeshInstance3D in root.find_children("*","MeshInstance3D",true,false):
		var id := str(part.name)
		var mesh: Mesh = part.mesh.duplicate()
		mesh.resource_name = id
		for i in mesh.get_surface_count():
			var slot := mesh.surface_get_material(i).resource_name
			if not plants.palette.has(slot):
				plants.palette[slot] = _material(slot,swap,limit)
			mesh.surface_set_material(i,plants.palette[slot])
		plants.meshes[id] = mesh
	root.free()
	assert(plants.trees.is_empty())
	for id in SPECIES:
		plants.trees.append([plants.meshes[id],plants.meshes[id+"_far"]])
