extends RefCounted
## One adapter per mask. Explicit equip, inspection or durability events only.
var material: ShaderMaterial
var source: ShaderMaterial

static func ratio(stack) -> float:
	if stack == null or stack.id != "helmet_steel":
		return 1.0
	var maximum := float(stack.def().get("armor",{}).get("durability",0.0))
	var value := float(stack.durability)
	if not is_finite(maximum) or maximum <= 0 or not is_finite(value):
		return 1.0
	return clampf(value / maximum,0.0,1.0)

func apply(model: Node, stack, mask: Texture2D, enabled: bool) -> int:
	var shell := model.find_child("Shell",true,false) as MeshInstance3D
	if not shell:
		return 0
	var original := shell.material_override as ShaderMaterial
	if material != null and original == material:
		original = source
	if not original or not original.shader or original.shader.resource_path != "res://shaders/loot.gdshader":
		return 0
	if not enabled or not mask or not stack or stack.id != "helmet_steel" or RenderingServer.get_current_rendering_method() != "forward_plus":
		shell.material_override = original
		return 0
	if not material:
		var code := original.shader.code.strip_edges()
		var wear := FileAccess.get_file_as_string("res://tools/asset_pipeline/runtime/wear.gdshaderinc")
		if wear.is_empty() or not code.ends_with("}") or code.count("void fragment()") != 1:
			return 0
		var uniforms := "uniform sampler2D wear_map : filter_linear_mipmap, repeat_enable;\ninstance uniform float item_condition : hint_range(0.0,1.0) = 1.0;\n"
		var variant := Shader.new()
		variant.code = code.trim_suffix("}").replace("void fragment()",uniforms+"void fragment()")+wear+"\n}"
		source = original
		material = original.duplicate(false)
		material.shader = variant
		for uniform in source.shader.get_shader_uniform_list():
			var value = source.get_shader_parameter(uniform.name)
			if value != null:
				material.set_shader_parameter(uniform.name,value)
		material.set_shader_parameter("wear_map",mask)
	if original != source or mask != material.get_shader_parameter("wear_map"):
		return 0
	shell.material_override = material
	shell.set_instance_shader_parameter("item_condition",ratio(stack))
	return 1
