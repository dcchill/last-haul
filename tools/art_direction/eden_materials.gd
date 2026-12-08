extends RefCounted
## Opt-in preview library. Source materials, shaders and imports are never changed.

var _materials: Dictionary = {}
var _textures: Dictionary = {}
var _shader: Shader
var _families: Dictionary = {}

const FAMILIES := {
	"concrete": "pbr_concrete_light", "metal": "pbr_steel_dark", "plastic": "pbr_plastic_white",
	"wood": "pbr_wood_oak", "glass": "pbr_glass_green", "fabric": "pbr_fabric_tan",
	"soil": "pbr_soil_dark", "mud": "pbr_soil_dark", "bark": "pbr_wood_dark", "moss": "pbr_soil_dark",
	"brick": "pbr_brick_red", "plaster": "pbr_drywall_cream", "roofing": "pbr_asphalt_dark",
	"tissue": "pbr_biological_flesh", "membrane": "pbr_glass_green", "display": "",
}
const CONDITIONS := ["clean", "aged", "weathered", "abandoned", "damaged"]

func family(name: String, condition := 2, contaminated := false) -> Material:
	assert(FAMILIES.has(name) and condition >= 0 and condition <= 4)
	var key := "%s|%d|%s" % [name, condition, contaminated]
	if _families.has(key):
		return _families[key]
	var result: Material
	if name == "display":
		var display := StandardMaterial3D.new()
		display.albedo_color = Color("384c59")
		display.emission_enabled = true
		display.emission = Color("4bb9c4")
		display.emission_energy_multiplier = 0.8
		display.roughness = 0.35
		result = display
	else:
		var source := PbrLib.get_mat(FAMILIES[name] + "@" + CONDITIONS[condition])
		result = material(source).duplicate()
		if contaminated and result is ShaderMaterial:
			result.set_shader_parameter("contam", 0.65)
		if name == "mud":
			result.set_shader_parameter("roughness_add", -0.25)
		if name == "moss":
			result.set_shader_parameter("tint", Color("72934b"))
		if name == "membrane":
			result.set_shader_parameter("tint", Color(0.61, 0.68, 0.36, 0.45))
	result.resource_name = "eden_" + key
	_families[key] = result
	return result

func material(source: Material) -> Material:
	if source == null or not source is ShaderMaterial:
		return source
	if _materials.has(source):
		return _materials[source]
	var original := source as ShaderMaterial
	if original.shader != PbrLib.SHADER:
		return source
	if _shader == null:
		_shader = Shader.new()
		_shader.code = PbrLib.SHADER.code.replace("filter_linear_mipmap_anisotropic", "filter_nearest_mipmap")
	var result := original.duplicate() as ShaderMaterial
	result.shader = _shader
	for param in ["albedo_tex", "normal_tex", "orm_tex", "rust_albedo", "rust_normal", "rust_orm", "wear_tex"]:
		var texture := original.get_shader_parameter(param) as Texture2D
		if texture == null:
			continue
		var key := "%s|%s" % [texture.get_instance_id(), param.contains("normal")]
		if not _textures.has(key):
			var img := texture.get_image()
			if img.is_compressed():
				img.decompress()
			img.clear_mipmaps()
			img.resize(256, 256, Image.INTERPOLATE_LANCZOS)
			img.generate_mipmaps(param.contains("normal"))
			_textures[key] = ImageTexture.create_from_image(img)
		result.set_shader_parameter(param, _textures[key])
	result.set_shader_parameter("repeats", 0.5) # 256 texels / 2 m = 128 texels/m.
	result.set_shader_parameter("normal_depth", minf(float(original.get_shader_parameter("normal_depth")), 0.3))
	_materials[source] = result
	return result

func apply(root: Node) -> void:
	if root is MeshInstance3D and root.mesh != null:
		if root.material_override != null:
			root.material_override = material(root.material_override)
		for i in root.mesh.get_surface_count():
			root.set_surface_override_material(i, material(root.get_active_material(i)))
	# shortcut: MultiMesh batches keep source materials; migrate after renderer-backed
	# buffer/transform tests pass, before any approved vegetation conversion.
	for child in root.get_children():
		apply(child)
