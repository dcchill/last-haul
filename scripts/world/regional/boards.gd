extends RefCounted
## The user of a recipe owns its cache. Never mutate Mats or PbrLib entries.
const FINISH := preload("res://scripts/world/regional/boards.gdshader")
const LAP := .177
const BATTEN := .303
const COVE_LAP := .184
const FLOOR := .149

static func make(pitch: float,paint: String,accent: String,woodland: bool) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = FINISH
	for channel in ["albedo","normal","orm"]:
		mat.set_shader_parameter(channel+"_tex",load(PbrLib.MAPS % ["wood","wood",channel]))
	mat.set_shader_parameter("wear_tex",load(PbrLib.WEAR))
	mat.set_shader_parameter("pitch",pitch)
	mat.set_shader_parameter("paint",Color(paint))
	mat.set_shader_parameter("accent",Color(accent))
	mat.set_shader_parameter("floorboards",pitch==FLOOR)
	mat.set_shader_parameter("vertical",pitch==BATTEN)
	mat.set_shader_parameter("woodland",woodland)
	return mat
