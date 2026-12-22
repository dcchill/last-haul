extends RefCounted
## Woodlands only. Stream and trunk colliders share the existing survey indices.
const ROOT := "res://assets/terrain/cove/woodlot/"
const VERGE := "res://assets/terrain/cove/store_verge/"
const LIBRARY := preload(ROOT+"woodlot.glb")
const STORE := preload(VERGE+"plants.glb")
const LEAF := preload("res://shaders/cove_woodlot.gdshader")
# Only the retained woodland floor scans are admitted from these two libraries.
const BED := ["fern1","fern3","fern0","nettle1","twig0","twig1","stump0","windfall0"]
const FIXED := ["fern2","nettle0","nettle2"]
const SOIL := {"creek":"gravel_stones"}
var trees := []
var ground := []
var meshes := {}
var palette := {}

static func bind_soil(material: ShaderMaterial) -> void:
	for key: String in SOIL:
		var path := ROOT + str(SOIL[key])
		for suffix: String in ["","_n","_orm"]:
			var tail: String = {"":"_diffuse","_n":"_nor_gl","_orm":"_arm"}[suffix]
			var map := load(path+tail+".jpg") as Texture2D
			assert(map!=null,"Missing Woodlands scan "+path+tail)
			material.set_shader_parameter(key+suffix,map)

func _init(reach: float) -> void:
	for library in [LIBRARY,STORE]:
		var root: Node3D = library.instantiate()
		for part: MeshInstance3D in root.find_children("*","MeshInstance3D",true,false):
			var id := str(part.name)
			if meshes.has(id) or (id not in BED and id not in FIXED):
				continue
			var mesh: Mesh = part.mesh.duplicate()
			mesh.resource_name = id
			for i in mesh.get_surface_count():
				var slot := mesh.surface_get_material(i).resource_name
				if not palette.has(slot):
					palette[slot] = _material(slot)
				mesh.surface_set_material(i,palette[slot])
			meshes[id] = mesh
		root.free()
	for id in BED:
		ground.append(meshes[id])
	set_ground_reach(reach)

func _material(slot: String) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.resource_name = slot
	material.shader = LEAF
	material.set_shader_parameter("cloud_field",ZoneOutdoor._clouds())
	var base := (VERGE if slot in ["nettle_plant","fern_02"] else ROOT)+slot
	var cutout := ResourceLoader.exists(base+"_color.png")
	material.set_shader_parameter("pigment",load(base+("_color.png" if cutout else "_color.jpg")))
	material.set_shader_parameter("relief",load(base+"_normal.jpg"))
	material.set_shader_parameter("arm",load(base+"_arm.jpg"))
	material.set_shader_parameter("live",cutout)
	material.set_shader_parameter("fade_grow",1. if cutout else 0.)
	return material

func set_ground_reach(reach: float) -> void:
	for mesh: Mesh in ground:
		var mat: ShaderMaterial = mesh.surface_get_material(0)
		var grows: bool = mat.get_shader_parameter("fade_grow")>.5
		mat.set_shader_parameter("fade_far",Vector2(.54 if grows else .74,1.)*reach)

func apply_rain(rate: float) -> void:
	for mat: ShaderMaterial in palette.values():
		mat.set_shader_parameter("rain",rate)
