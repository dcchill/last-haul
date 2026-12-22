extends RefCounted
const COLORS := {"olive":"9caa74","black":"686966","tan":"e5c399","redline":"a65541","woodland":"b2b684","worn":"aba595"}
static var patterns := {}

static func pattern(key: String) -> Texture2D:
	if not patterns.has(key):
		var noise := FastNoiseLite.new()
		noise.frequency = .031 if key == "woodland" else .14
		var gradient := Gradient.new()
		gradient.offsets = PackedFloat32Array([0,.39,.4,.61,.62,1])
		var palette := ["34332b","39382d","706c47","696848","afa57d","a1976c"] if key == "woodland" else ["75644a","8b806b","908978","b8b4a8","c9c6bd","dedcd6"]
		var colors := PackedColorArray()
		for c in palette:
			colors.append(Color(c))
		gradient.colors = colors
		var tex := NoiseTexture2D.new()
		tex.noise = noise
		tex.color_ramp = gradient
		tex.seamless = true
		patterns[key] = tex
	return patterns[key]

static func apply(model: Node3D, key: String) -> void:
	if not COLORS.has(key):
		return
	for mesh: MeshInstance3D in model.find_children("*","MeshInstance3D",true,false):
		if not mesh.mesh or mesh.get_parent().name in [&"Optic", &"Part_magnifier"]:
			continue
		for i in mesh.mesh.get_surface_count():
			var active := mesh.get_active_material(i)
			if active is ShaderMaterial and active.shader == WeaponModels.EquipmentSurface.SURFACE:
				if active.resource_name.to_lower() in ["rubber", "flashlight glass", "lamp", "brushed"]:
					continue
				var layer := active.duplicate() as ShaderMaterial
				layer.set_shader_parameter("coat", Color(COLORS[key]))
				if key in ["woodland", "worn"]:
					layer.set_shader_parameter("pattern", pattern(key))
				mesh.set_surface_override_material(i, layer)
				continue
			var src := active as StandardMaterial3D
			if not src or src.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED or (src.emission_enabled and src.resource_name != "P9"):
				continue
			var label := src.resource_name.to_lower()
			if ["lens","glass","rubber","wood","attachment"].any(func(k): return label.contains(k)):
				continue
			var mat := src.duplicate() as StandardMaterial3D
			mat.albedo_color *= Color(COLORS[key])
			if key in ["woodland","worn"]:
				mat.detail_enabled = true
				mat.detail_uv_layer = BaseMaterial3D.DETAIL_UV_2
				mat.uv2_triplanar = true
				mat.uv2_scale = Vector3.ONE * 2.5
				mat.detail_blend_mode = BaseMaterial3D.BLEND_MODE_MUL
				mat.detail_albedo = pattern(key)
			mesh.set_surface_override_material(i,mat)
