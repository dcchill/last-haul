extends RefCounted
## One shared bind-space coordinate channel per rig, no per-colour copies.
const CLOTH := preload("res://shaders/field_cloth.gdshader")
const TONES := {"Moss":"666842","Clay":"996f50","Slate":"46525a","Riverbed":"807756","Night pine":"394942","Frost":"a5a9a1","Ash block":"515961","Dune":"947859","Charcoal":"353539"}
const ISSUE := {"cloth_parka":"817a69","cloth_rainshell":"4e625c","cloth_fleece":"735547",
	"cloth_hazmat":"a7833d","cloth_thermal":"606660","cloth_vent_shirt":"9d8e72","cloth_issue_jacket":"555844"}
# Uncompressed thickness in metres. The harness bears on the chest and back.
const LOFT := {"cloth_thermal":.004, "cloth_issue_jacket":.012, "cloth_rainshell":.008,
	"cloth_parka":.027, "cloth_fleece":.016, "cloth_hazmat":.010}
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
		if i <= 1:
			var points: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var cut := PackedVector2Array()
			cut.resize(points.size())
			var depth := PackedFloat32Array()
			depth.resize(points.size())
			for n in points.size():
				depth[n] = points[n].z
				cut[n] = Vector2(points[n].x,points[n].y)
			a[Mesh.ARRAY_TEX_UV2] = cut
			if i == 0:
				a[Mesh.ARRAY_CUSTOM0] = depth
		var flags := source.surface_get_format(i) & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS
		if i == 0:
			flags |= Mesh.ARRAY_CUSTOM_R_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a,[],{},flags)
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
	return ["Issue","Riverbed","Night pine","Frost","Ash block","Dune"].find(dye)

static func dress(node: MeshInstance3D, key: String, l: Loadout, dyes: Dictionary) -> void:
	if not node or not l or DisplayServer.get_name() == "headless":
		return
	var outer: ItemStack = l.slots.outer
	var shirt: ItemStack = l.slots.base
	var gloves: ItemStack = l.slots.gloves
	var id := outer.id if outer else (shirt.id if shirt else "")
	var top: String = dyes.get("Jacket","Issue") if outer else dyes.get("Shirt","Issue")
	var yoke: String = dyes.get("Yoke","Issue")
	var boot: String = dyes.get("Boot leather","Issue")
	var shoes: String = l.slots.boots.id if l.slots.boots else ""
	var legs: String = l.slots.legs.id if l.slots.legs else ""
	var pants: String = dyes.get("Trousers","Issue")
	var glove: String = dyes.get("Gloves","Issue")
	var harness := l.slots.armor != null or l.slots.rig != null
	var pack := l.slots.backpack != null
	var signature := [id,harness,pack,top,pants,yoke,boot,shoes,legs,glove,gloves.id if gloves else ""]
	if node.get_meta("cloth",[]) == signature:
		return
	node.set_meta("cloth",signature)
	# Keep the original skin, animation owner and equipped mesh for reversible swaps.
	if not node.has_meta("equipped_mesh"):
		node.set_meta("equipped_mesh",node.mesh)
	var source: ArrayMesh = node.get_meta("equipped_mesh")
	var fabric := source.surface_get_material(0) as StandardMaterial3D
	if gloves == null and key != "lower":
		key += "_bare"
		if not models.has(key):
			source = preload("res://assets/survivor/bare_arms.res") if key == "arms_bare" else preload("res://assets/survivor/bare_body.res")
	var mapped := _mapped(source,key)
	if mapped != node.mesh:
		for i in node.get_surface_override_material_count():
			node.set_surface_override_material(i,null)
		node.mesh = mapped
	var mat := ShaderMaterial.new()
	mat.shader = CLOTH
	mat.set_shader_parameter("fibre",preload("res://assets/loot/wear/fibre.png"))
	mat.set_shader_parameter("base_map",fabric.albedo_texture)
	mat.set_shader_parameter("normal_map",fabric.normal_texture)
	mat.set_shader_parameter("orm_map",fabric.roughness_texture)
	mat.set_shader_parameter("view_arms",key.begins_with("arms"))
	mat.set_shader_parameter("sleeve",outer != null or id == "cloth_thermal")
	mat.set_shader_parameter("jacket",outer != null)
	mat.set_shader_parameter("loft",LOFT.get(id,.0))
	mat.set_shader_parameter("harness",harness)
	mat.set_shader_parameter("pack",pack)
	mat.set_shader_parameter("gloved",gloves != null)
	mat.set_shader_parameter("pile",id in ["cloth_fleece","cloth_thermal"])
	mat.set_shader_parameter("sheen",.22 if id in ["cloth_rainshell","cloth_hazmat"] else 0.0)
	mat.set_shader_parameter("top",Color(TONES.get(top,ISSUE.get(id,"343538"))))
	mat.set_shader_parameter("pants",Color(TONES.get(pants,"716451" if legs == "cloth_lined_trousers" else "636449")))
	mat.set_shader_parameter("workwear",legs == "cloth_lined_trousers")
	mat.set_shader_parameter("boots",Color(TONES.get(boot,"4c473b" if shoes == "cloth_insulated_boots" else "79533e")))
	mat.set_shader_parameter("tinted_boots",boot != "Issue" or shoes != "")
	mat.set_shader_parameter("high_boot",shoes == "cloth_insulated_boots")
	mat.set_shader_parameter("yoke_color",Color(TONES[yoke]) if TONES.has(yoke) else Color.TRANSPARENT)
	mat.set_shader_parameter("yoke_print",_pattern(yoke))
	mat.set_shader_parameter("top_print",_pattern(top))
	mat.set_shader_parameter("leg_print",_pattern(pants))
	mat.set_shader_parameter("tinted_legs",pants != "Issue" or legs != "")
	node.set_surface_override_material(0,mat)
	if gloves and node.mesh.get_surface_count() > 1:
		var base := node.mesh.surface_get_material(1) as StandardMaterial3D
		var hand := ShaderMaterial.new()
		hand.shader = preload("res://shaders/wear_finish.gdshader")
		hand.set_shader_parameter("gloves",true)
		hand.set_shader_parameter("insulated",gloves.id == "cloth_gloves")
		hand.set_shader_parameter("hide_map",base.albedo_texture)
		hand.set_shader_parameter("finish_map",preload("res://assets/survivor/gloves_orm.png"))
		hand.set_shader_parameter("fibre",preload("res://assets/loot/wear/fibre.png"))
		hand.set_shader_parameter("tint",Color(TONES.get(glove,"814238" if gloves.id == "cloth_redline_gloves" else "986749")))
		node.set_surface_override_material(1,hand)
