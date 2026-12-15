extends RefCounted
## UV2 carries the baked wear and cavity masks. Keep imported LODs and share
## finish overrides between inventory, world and first-person instances.
const SURFACE := preload("res://shaders/equipment.gdshader")
static var materials := {}

static func apply(instance: MeshInstance3D, generated := false) -> void:
	var source := instance.mesh
	for i in source.get_surface_count():
		var mat := instance.get_active_material(i) as StandardMaterial3D
		if generated:
			var key := (source as ArrayMesh).surface_get_name(i)
			if Mats.DEFS.has(key):
				if not materials.has(key):
					var properties: Array = Mats.DEFS[key]
					var plain := StandardMaterial3D.new()
					plain.resource_name = key
					plain.albedo_color = properties[0]
					plain.roughness = properties[1]
					plain.metallic = properties[2]
					materials[key] = _surface(plain)
				instance.set_surface_override_material(i, materials[key])
				continue
		# Preserve glass, luminous elements and non-glTF texture layouts.
		if not mat or mat.emission_enabled or mat.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
			continue
		if mat.roughness_texture != mat.metallic_texture or mat.ao_enabled:
			continue
		if mat.resource_name.contains("Optical") or mat.resource_name.contains("indicator"):
			continue
		if not materials.has(mat):
			materials[mat] = _surface(mat)
		instance.set_surface_override_material(i, materials[mat])
static func _surface(src: StandardMaterial3D) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = SURFACE
	mat.set_shader_parameter("patina",preload("res://assets/loot/wear/patina.png"))
	mat.set_shader_parameter("command_shell",src.resource_name=="Overseer")
	mat.resource_name = src.resource_name
	var label := src.resource_name.to_lower()
	var wood := label.contains("wood")
	var palette := label.begins_with("qt_")
	mat.set_shader_parameter("base", src.albedo_color)
	if src.albedo_texture:
		mat.set_shader_parameter("paint", src.albedo_texture)
	if src.roughness_texture:
		mat.set_shader_parameter("orm", src.roughness_texture)
	if src.normal_enabled and src.normal_texture:
		mat.set_shader_parameter("relief", src.normal_texture)
		mat.set_shader_parameter("depth", src.normal_scale)
	mat.set_shader_parameter("wood", wood)
	mat.set_shader_parameter("palette", palette)
	mat.set_shader_parameter("use_color", src.vertex_color_use_as_albedo)
	mat.set_shader_parameter("metal", src.metallic)
	mat.set_shader_parameter("rough", src.roughness)
	return mat
