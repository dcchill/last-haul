extends RefCounted
## One shared bind-space coordinate channel per rig, no per-colour copies.
const CLOTH := preload("res://shaders/field_cloth.gdshader")
const TONES := {"Moss":"666842","Clay":"996f50","Slate":"46525a","Riverbed":"807756","Night pine":"394942"}
const ISSUE := {"cloth_parka":"817a69","cloth_rainshell":"4e625c","cloth_fleece":"735547",
	"cloth_hazmat":"a7833d","cloth_thermal":"606660","cloth_vent_shirt":"9d8e72","cloth_issue_jacket":"555844"}
static var models := {}

static func _mapped(source: ArrayMesh, key: String) -> ArrayMesh:
	if models.has(key):
		return models[key]
	var mesh := ArrayMesh.new()
	var original: Array = source.get("_surfaces")
	for i in source.get_surface_count():
		var a := source.surface_get_arrays(i)
		if a.size() != Mesh.ARRAY_MAX:
			return source
		if i == 0:
			var points: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var cut := PackedVector2Array()
			cut.resize(points.size())
			for n in points.size():
				cut[n] = Vector2(points[n].x,points[n].y)
			a[Mesh.ARRAY_TEX_UV2] = cut
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a,[],{},source.surface_get_format(i) & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS)
		mesh.surface_set_material(i,source.surface_get_material(i))
	# The index order never changes. Retain all importer-generated LODs.
	var data: Array = mesh.get("_surfaces")
	for i in original.size():
		if original[i].has("lods"):
			data[i].lods = original[i].lods
	var result := ArrayMesh.new()
	result.set("_surfaces",data)
	models[key] = result
	return result

static func _pattern(dye: String) -> int:
	return ["Issue","Riverbed","Night pine"].find(dye)

static func dress(node: MeshInstance3D, key: String, l: Loadout, dyes: Dictionary) -> void:
	if not node or not l or DisplayServer.get_name() == "headless":
		return
	var outer: ItemStack = l.slots.outer
	var shirt: ItemStack = l.slots.base
	var gloves: ItemStack = l.slots.gloves
	var id := outer.id if outer else (shirt.id if shirt else "")
	var top: String = dyes.get("Jacket","Issue")
	var pants: String = dyes.get("Trousers","Issue")
	var glove: String = dyes.get("Gloves","Issue")
	var signature := [id,top,pants,glove,gloves.id if gloves else ""]
	if node.get_meta("cloth",[]) == signature:
		return
	node.set_meta("cloth",signature)
	node.mesh = _mapped(node.mesh,key)
	var fabric := node.mesh.surface_get_material(0) as StandardMaterial3D
	var mat := ShaderMaterial.new()
	mat.shader = CLOTH
	mat.set_shader_parameter("fibre",preload("res://assets/loot/wear/fibre.png"))
	mat.set_shader_parameter("base_map",fabric.albedo_texture)
	mat.set_shader_parameter("normal_map",fabric.normal_texture)
	mat.set_shader_parameter("orm_map",fabric.roughness_texture)
	mat.set_shader_parameter("view_arms",key == "arms")
	mat.set_shader_parameter("sleeve",outer != null or id == "cloth_thermal")
	mat.set_shader_parameter("jacket",outer != null)
	mat.set_shader_parameter("loft",.022 if id == "cloth_parka" else (.013 if outer else .005))
	mat.set_shader_parameter("sheen",.22 if id in ["cloth_rainshell","cloth_hazmat"] else 0.0)
	mat.set_shader_parameter("top",Color(TONES.get(top,ISSUE.get(id,"343538"))))
	mat.set_shader_parameter("pants",Color(TONES.get(pants,"393738")))
	mat.set_shader_parameter("top_print",_pattern(top))
	mat.set_shader_parameter("leg_print",_pattern(pants))
	mat.set_shader_parameter("tinted_legs",pants != "Issue")
	node.set_surface_override_material(0,mat)
	if node.mesh.get_surface_count() > 1:
		var base := node.mesh.surface_get_material(1) as StandardMaterial3D
		var hand := base.duplicate() as StandardMaterial3D
		if gloves:
			var color := Color(TONES.get(glove,"814238" if gloves.id == "cloth_redline_gloves" else "986749"))
			hand.albedo_color = color.lightened(.14)
		node.set_surface_override_material(1,hand)
