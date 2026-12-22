extends RefCounted
## Woodlands only. Stream and trunk colliders share the existing survey indices.
const ROOT := "res://assets/terrain/cove/woodlot/"
const VERGE := "res://assets/terrain/cove/store_verge/"
const LIBRARY := preload(ROOT+"woodlot.glb")
const STORE := preload(VERGE+"plants.glb")
const LEAF := preload("res://shaders/cove_woodlot.gdshader")
const SPECIES := ["fir0","fir1","hardwood0","fir1","hardwood0"]
# Preserve the authored ground indices, including the eighth blackberry slot.
const BED := ["grass2","fern1","shrub2","stump0","windfall0","stone2","shrub1","nettle1",
	"sod0","grass3","fern3","twig0","twig1","stone0","stone1","grass1","nettle2","shrub3","sod1","fern0","shrub0","rough0","rough1"]
const SOIL := {"sward":"grass_ground","duff":"forest_leaves_02","earth":"forest_ground_06",
	"gravel":"gravel_floor_03","asphalt":"asphalt_02","shale":"mossy_rock",
	"creek":"gravel_stones","trackbed":"gravel_road"}
var trees := []
var ground := []
var meshes := {}
var palette := {}

static func bind_soil(material: ShaderMaterial) -> void:
	for key: String in SOIL:
		var path := ("res://assets/terrain/cove/market/" if key=="asphalt" else ROOT) + str(SOIL[key])
		for suffix: String in ["","_n","_orm"]:
			var tail: String = {"":"_diffuse","_n":"_nor_gl","_orm":"_arm"}[suffix]
			var map := load(path+tail+".jpg") as Texture2D
			assert(map!=null,"Missing Woodlands scan "+path+tail)
			material.set_shader_parameter(key+suffix,map)

func _init(reach: float, swap: float, limit: float) -> void:
	for library in [LIBRARY,STORE]:
		var root: Node3D = library.instantiate()
		for part: MeshInstance3D in root.find_children("*","MeshInstance3D",true,false):
			var id := str(part.name)
			if meshes.has(id):
				continue
			var mesh: Mesh = part.mesh.duplicate()
			mesh.resource_name = id
			for i in mesh.get_surface_count():
				var slot := mesh.surface_get_material(i).resource_name
				if not palette.has(slot):
					palette[slot] = _material(slot,swap,limit)
				mesh.surface_set_material(i,palette[slot])
			meshes[id] = mesh
		root.free()
	for id in SPECIES:
		trees.append([meshes[id],meshes[id+"_far"]])
	for id in BED:
		ground.append(meshes[id])
	set_ground_reach(reach)

func _material(slot: String, swap: float, limit: float) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.resource_name = slot
	material.shader = LEAF
	material.set_shader_parameter("cloud_field",ZoneOutdoor._clouds())
	if slot.ends_with("_horizon"):
		material.set_shader_parameter("pigment",load(ROOT+slot+".png"))
		material.set_shader_parameter("distant",true)
		material.set_shader_parameter("fade_near",Vector2(swap-24.,swap-12.))
		material.set_shader_parameter("fade_far",Vector2(limit-48.,limit))
		return material
	var base := (VERGE if slot.begins_with("fir_tree") or slot in ["grass_medium_02","nettle_plant","shrub_02","fern_02"] else ROOT)+slot
	var cutout := ResourceLoader.exists(base+"_color.png")
	var tree := slot.begins_with("fir_tree") or slot.begins_with("tree_small")
	material.set_shader_parameter("pigment",load(base+("_color.png" if cutout else "_color.jpg")))
	material.set_shader_parameter("relief",load(base+"_normal.jpg"))
	material.set_shader_parameter("arm",load(base+"_arm.jpg"))
	material.set_shader_parameter("live",cutout)
	material.set_shader_parameter("meadow",slot.begins_with("grass_"))
	material.set_shader_parameter("mature",tree)
	material.set_shader_parameter("fade_grow",1. if cutout and not tree else 0.)
	if tree:
		material.set_shader_parameter("fade_far",Vector2(swap-12.,swap))
	return material

func make_far_grass() -> Mesh:
	var tuft: Mesh = meshes.sod2.duplicate()
	tuft.surface_set_material(0,tuft.surface_get_material(0).duplicate())
	tuft.surface_get_material(0).set_shader_parameter("swath",true)
	palette["distant_grass"] = tuft.surface_get_material(0)
	return tuft

func set_ground_reach(reach: float) -> void:
	for mesh: Mesh in ground:
		var mat: ShaderMaterial = mesh.surface_get_material(0)
		var grows: bool = mat.get_shader_parameter("fade_grow")>.5
		mat.set_shader_parameter("fade_far",Vector2(.54 if grows else .74,1.)*reach)

func apply_rain(rate: float) -> void:
	for mat: ShaderMaterial in palette.values():
		mat.set_shader_parameter("rain",rate)
