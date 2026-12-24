extends RefCounted
## Debug-only texture overrides for matched captures.

const CHANNELS := {"base": 0, "metallic": 1, "roughness": 2, "ao": 3, "normal": 4, "specular": 5}
const CHANNEL_SHADER := preload("res://tools/weapons/pbr_channels.gdshader")

static func load_overrides(path: String) -> Dictionary:
	var config = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not config is Dictionary or config.is_empty():
		push_error("Invalid texture override manifest: " + path)
		return {}
	var result := {}
	for key in config:
		var replacement := load(config[key]) as Texture2D
		if not replacement:
			push_error("Missing diagnostic texture: " + String(config[key]))
			return {}
		result[key] = replacement
	return result

## Keep the production assembly, camera and special glass/indicator overrides.
## All diagnostic substitutions are local to the captured model.
static func apply(root: Node3D, texture_overrides: Dictionary, source_materials := false, source_spec_gloss := false) -> void:
	for mesh: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		if not mesh.mesh:
			continue
		for i in mesh.mesh.get_surface_count():
			var active := mesh.get_active_material(i)
			if source_materials:
				var original := mesh.mesh.surface_get_material(i) as StandardMaterial3D
				if original and original.albedo_texture and original.normal_enabled and original.roughness_texture \
						and original.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED and not original.emission_enabled \
						and not (active is StandardMaterial3D and active.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED):
					mesh.set_surface_override_material(i, original)
					active = original
			if not active or texture_overrides.is_empty():
				continue
			var properties := ["albedo_texture", "roughness_texture", "metallic_texture", "ao_texture", "normal_texture"] if active is StandardMaterial3D else ["shader_parameter/paint", "shader_parameter/orm", "shader_parameter/relief"]
			var material: Material
			for property in properties:
				var texture = active.get(property)
				if texture is Texture2D and texture_overrides.has(texture.resource_path):
					if material == null:
						material = active.duplicate()
					material.set(property, texture_overrides[texture.resource_path])
			if material:
				if source_spec_gloss and material is ShaderMaterial:
					material.set_shader_parameter("source_spec_gloss", true)
				mesh.set_surface_override_material(i, material)

## Display the material's decoded PBR inputs at the same pose and camera.
## Procedural grime, paint and device lighting remain in the normal final pass.
static func show_channel(root: Node3D, channel: String, mip: float) -> void:
	var cache := {}
	for mesh: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		if not mesh.mesh:
			continue
		for i in mesh.mesh.get_surface_count():
			var active := mesh.get_active_material(i)
			if not active:
				continue
			if active is StandardMaterial3D and (active.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED or active.emission_enabled):
				continue
			if not cache.has(active):
				var view := ShaderMaterial.new()
				view.shader = CHANNEL_SHADER
				view.resource_name = active.resource_name
				view.set_shader_parameter("channel", CHANNELS[channel])
				view.set_shader_parameter("mip_level", mip)
				if active is StandardMaterial3D:
					view.set_shader_parameter("base_color", active.albedo_color)
					view.set_shader_parameter("color_map", active.albedo_texture)
					view.set_shader_parameter("metallic_factor", active.metallic)
					view.set_shader_parameter("roughness_factor", active.roughness)
					view.set_shader_parameter("specular_factor", active.metallic_specular)
					view.set_shader_parameter("metal_map", active.metallic_texture)
					view.set_shader_parameter("rough_map", active.roughness_texture)
					view.set_shader_parameter("metal_channel", active.metallic_texture_channel)
					view.set_shader_parameter("rough_channel", active.roughness_texture_channel)
					view.set_shader_parameter("vertex_color", active.vertex_color_use_as_albedo)
					if active.ao_enabled:
						view.set_shader_parameter("ao_map", active.ao_texture)
						view.set_shader_parameter("ao_channel", active.ao_texture_channel)
					if active.normal_enabled:
						view.set_shader_parameter("normal_map", active.normal_texture)
				elif active is ShaderMaterial and active.shader == WeaponModels.EquipmentSurface.SURFACE:
					view.set_shader_parameter("base_color", active.get_shader_parameter("base"))
					view.set_shader_parameter("color_map", active.get_shader_parameter("paint"))
					view.set_shader_parameter("normal_map", active.get_shader_parameter("relief"))
					view.set_shader_parameter("vertex_color", active.get_shader_parameter("use_color"))
					var response = active.get_shader_parameter("orm")
					view.set_shader_parameter("metal_map", response)
					view.set_shader_parameter("rough_map", response)
					view.set_shader_parameter("metallic_factor", active.get_shader_parameter("metal"))
					view.set_shader_parameter("roughness_factor", active.get_shader_parameter("rough"))
					if active.get_shader_parameter("source_spec_gloss"):
						view.set_shader_parameter("mapped_specular", true)
						view.set_shader_parameter("specular_map", response)
					else:
						view.set_shader_parameter("response_profile", active.get_shader_parameter("response_profile"))
						if active.get_shader_parameter("has_occlusion"):
							view.set_shader_parameter("ao_map", response)
				else:
					continue
				cache[active] = view
			mesh.set_surface_override_material(i, cache[active])

