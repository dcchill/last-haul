extends RefCounted
static func atlas(source: StandardMaterial3D, maps: Dictionary) -> StandardMaterial3D:
	var mat := source.duplicate(false) as StandardMaterial3D
	mat.albedo_texture = maps.basecolor
	mat.normal_texture = maps.normal
	mat.ao_texture = maps.orm
	mat.roughness_texture = maps.orm
	mat.metallic_texture = maps.orm
	return mat

## Only bind named, imported StandardMaterial3D slots. All overrides are local to the model.
static func apply(model: Node, asset: Dictionary, maps: Dictionary) -> int:
	var shared := {}
	var changed := 0
	for mi: MeshInstance3D in model.find_children("*","MeshInstance3D",true,false):
		for i in mi.mesh.get_surface_count():
			var src := mi.get_active_material(i) as StandardMaterial3D
			if not src or src.resource_name not in asset.slots or src.next_pass or src.emission_enabled:
				continue
			if not shared.has(src):
				var mat: Material = src.duplicate(false)
				if asset.policy == "atlas":
					if not src.albedo_texture or not src.normal_texture or not src.roughness_texture:
						continue
					mat = atlas(src,maps)
				elif asset.policy == "overlay":
					if not src.albedo_texture or not src.normal_texture or not src.roughness_texture:
						continue
					mat = ShaderMaterial.new()
					mat.shader = load("res://tools/asset_pipeline/runtime/atlas.gdshader")
					mat.set_shader_parameter("artwork",src.albedo_texture)
					mat.set_shader_parameter("packed",src.roughness_texture)
					mat.set_shader_parameter("relief",src.normal_texture)
					mat.set_shader_parameter("wear",maps.wear)
				elif asset.id == "kestrel":
					mat = ShaderMaterial.new()
					mat.shader = load("res://tools/asset_pipeline/runtime/panels.gdshader")
					mat.set_shader_parameter("coat",maps.basecolor)
					mat.set_shader_parameter("packed",maps.orm)
					mat.set_shader_parameter("relief",maps.normal)
				else:
					if maps.has("normal"):
						mat.normal_enabled = true
						mat.normal_texture = maps.normal
						mat.normal_scale = 0.55 if asset.category == "specialty" else 1.0
					mat.roughness_texture = maps.orm
					mat.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
					mat.roughness = 1.0
					if asset.policy == "tile" and not src.albedo_texture and src.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED:
						mat.albedo_texture = maps.basecolor
						mat.albedo_color = Color.WHITE
						if src.resource_name == "concrete_dark":
							mat.albedo_color = Color(.71,.71,.69)
						mat.metallic = 1.0
						mat.metallic_texture = maps.orm
						mat.metallic_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_BLUE
						mat.ao_enabled = true
						mat.ao_texture = maps.orm
						mat.ao_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
				shared[src] = mat
			mi.set_surface_override_material(i,shared[src])
			changed += 1
	return changed
