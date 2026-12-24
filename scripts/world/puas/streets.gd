extends Node3D
## Generated only from the locked downtown survey. Each tile owns static geometry and collision.
const LIMIT := preload("res://data/puas/richmond/boundary.json")
const PATH := "res://assets/puas/streets.scn"
const NEXT := "res://temp/puas/streets_next.scn"
const PILOT := "res://temp/puas/streets_pilot.scn"
const COVE := "res://assets/terrain/cove/"
const MARKET := COVE + "market/"
const RECOVERY := COVE + "woodlot/recovery/"
const FINISH := {
	"asphalt": [MARKET + "asphalt_02", 0, 3.0, "d4d5d5"],
	"sett": [MARKET + "cracked_concrete_02", 1, 1.42, "766f64"],
	"granite": [MARKET + "cracked_concrete_02", 2, 1.52, "d9d5d0"],
	"brick": [MARKET + "cracked_concrete_02", 3, 1.17, "dd997c"],
	"concrete": [MARKET + "cracked_concrete_02", 4, 2.23, "ded8cc"],
	"gravel": [MARKET + "leaf_scattered_gravel", 5, 1.8, "d3cbba"],
	"yard": [RECOVERY + "stony_dirt_path", 6, 2.91, "ccbaa6"],
	"pier": [MARKET + "cracked_concrete_02", 7, 2.23, "c4bfb5"],
	"girder": [MARKET + "cracked_concrete_02", 8, 2.23, "5b635f"],
	"rail": [MARKET + "cracked_concrete_02", 9, 1.54, "885133"],
	"stem": [MARKET + "cracked_concrete_02", 7, 3.25, "c9c7c2"],
	"tie": [MARKET + "cracked_concrete_02", 10, 1.3, "564337"],
	"steel": [MARKET + "cracked_concrete_02", 11, 1.27, "a4a5a0"]
}
var _palette := {}


func finish(key: String) -> Material:
	if key in _palette:
		return _palette[key]
	if key not in FINISH:
		return null
	var spec: Array = FINISH[key]
	var paint := ShaderMaterial.new()
	paint.shader = preload("streets.gdshader")
	paint.resource_name = key
	paint.set_shader_parameter("grade", spec[1])
	paint.set_shader_parameter("span", spec[2])
	paint.set_shader_parameter("tone", Color(spec[3]))
	paint.set_shader_parameter("wear", preload("res://assets/materials/shared/wear_mask.jpg"))
	var second := RECOVERY + ("sparse_grass" if key == "yard" else "worn_asphalt")
	for part: String in ["diffuse", "nor_gl", "arm"]:
		var channel: String = {"diffuse":"albedo","nor_gl":"normal","arm":"orm"}[part]
		var path: String = spec[0] + "_" + part + ".jpg"
		if key in ["steel","rail","girder","tie"]:
			var source := "wood" if key == "tie" else "rust" if key == "rail" else "steel"
			path = "res://assets/materials/%s/%s_%s.jpg" % [source,source,channel]
		var texture: Texture2D = load(path)
		var alternate_path := second + "_" + part + ".jpg"
		if key == "asphalt":
			alternate_path = "res://assets/materials/asphalt/asphalt_" + channel + ".jpg"
		var alternate: Texture2D = load(alternate_path)
		if not texture or not alternate:
			return null
		paint.set_shader_parameter(part, texture)
		paint.set_shader_parameter("other_" + part, alternate)
	_palette[key] = paint
	return paint


func install() -> bool:
	return _install_packet(PATH, false)


func _install_packet(path: String, pilot: bool) -> bool:
	if not is_inside_tree() or get_child_count() or not global_transform.is_equal_approx(Transform3D.IDENTITY):
		return false
	var packet := load(path) as PackedScene
	if not packet:
		return false
	var ground := packet.instantiate() as Node3D
	if not ground or ground.get_meta("boundary", "") != LIMIT.data.id or ground.get_meta("pilot") != pilot:
		if ground:
			ground.free()
		return false
	for item: MeshInstance3D in ground.find_children("*", "MeshInstance3D", true, false):
		var mesh := item.mesh as ArrayMesh
		for i in mesh.get_surface_count():
			var material := finish(mesh.surface_get_name(i))
			if not material:
				ground.free()
				return false
			item.set_surface_override_material(i, material)
	if not ground.get_child_count():
		ground.free()
		return false
	if ground.has_meta("fittings") and not preload("streets_fittings.gd").install(ground, ground.get_meta("fittings")):
		ground.free()
		return false
	add_child(ground)
	return true
