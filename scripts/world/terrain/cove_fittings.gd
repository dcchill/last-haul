extends RefCounted
## Private Woodlands meshes, with their own material slots. A cached copy keeps
## shared GLBs and the imported scene resources immutable across raids.
const ROOT := "res://assets/terrain/cove/"
const VEHICLES := ["car_green","car_rust","delivery_van","pickup_truck","truck_box"]
const VEHICLE_SLOTS := {
	"metal_white":"fleet_white","metal_olive":"fleet_olive","metal_red":"fleet_red",
	"metal_grey":"fleet_grey","rubber":"fleet_tire","polymer":"fleet_trim",
	"plastic_grey":"fleet_plastic","glass_dirty":"fleet_glass","glass_blue":"fleet_blue",
	"light_red":"fleet_tail","light_amber":"fleet_amber","chrome":"fleet_chrome",
	"steel":"fleet_steel","steel_dark":"fleet_frame","rust":"corroded","stain":"fleet_dirt"}
const SURFACE := {
	"fleet_white":["metal_painted","e3dfc9"],"fleet_red":["metal_painted","ac4236"],
	"fleet_olive":["metal_painted","7a805c"],"fleet_grey":["metal_painted","adb1ae"],
	"fleet_tire":["rubber","3b3936"],"fleet_trim":["plastic_moulded","363637"],
	"fleet_plastic":["plastic","888a85"],"fleet_glass":["plastic","596767"],
	"fleet_blue":["plastic","546e83"],"fleet_amber":["plastic","ffa343"],
	"fleet_tail":["plastic","b52218"],"fleet_chrome":["stainless","d5d8d9",0.91],
	"fleet_steel":["steel","a7a49c",0.72],"fleet_frame":["steel","484943",0.56],
	"fleet_dirt":["soil","857562"],
	"patina":["metal_painted","487068"],"ochre":["metal_painted","db9339"],
	"slate":["metal_painted","4c6063"],"oxide":["metal_painted","854839"],
	"signal":["plastic","cd3625"],"jade":["plastic","358258"],
	"enamel":["metal_painted","d8d6c6"],"iron":["steel","595955",0.67],
	"zinc":["steel","a7aaa5",0.66],"bolt":["stainless","b6b4a5",0.82],
	"turned":["stainless_brushed","ced0c7",0.86],"rubber":["rubber","393839"],
	"smoke":["plastic","374b50"],"mirror":["stainless","92a4a6",0.84],
	"laminate":["plastic","527079"],
	"redpaint":["metal_painted","9e4334"],"olive":["metal_painted","72764f"],
	"navy":["metal_painted","466980"],"corroded":["rust","b1724b",0.1],
	"ivory":["plastic_moulded","e6e3d3"],"brass":["stainless","cc9958",0.78],
	"walnut":["wood","925f3d"],"linen":["fabric","e9e3ce"],
	"surgical":["fabric","83a69d"],"denim":["fabric_canvas","647580"],
	"mosscloth":["fabric_canvas","7a7951"],"hide":["fabric","943c2e"],
	"leaf":["fabric","547435"],"straw":["fabric","ab9e5d"],
	"cast":["concrete","9a9688"],"kraft":["fabric","c3a478"],
	"oak":["wood","af8657"],"ironwood":["wood","675039"],"rind":["wood","c6b398"],
	"transfer":["","ffffff"],"endgrain":["","ffffff"]}
var vehicles := {}
var meshes := {}
var palette := {}
static var cache := {}

static func acquire(set_name: String):
	var library = cache[set_name].get_ref() if cache.has(set_name) else null
	if not library:
		library = new()
		library.load_set(set_name)
		cache[set_name] = weakref(library)
	return library

func fit(id: String,bounds: AABB) -> Array:
	var mesh: Mesh = meshes[id]
	var source := mesh.get_aabb()
	var axes := Basis.from_scale(bounds.size/source.size)
	return [mesh,Transform3D(axes,bounds.get_center()-axes*source.get_center())]

func load_set(path: String) -> void:
	var scene: Node3D = load(ROOT+path+".glb").instantiate()
	for item: MeshInstance3D in scene.find_children("*","MeshInstance3D",true,false):
		var mesh: Mesh = item.mesh.duplicate()
		mesh.resource_name = str(item.name)
		for i in mesh.get_surface_count():
			var slot := mesh.surface_get_material(i).resource_name
			mesh.surface_set_material(i,finish(slot))
		meshes[str(item.name)] = mesh
	scene.free()

# Retain every authored part, including the door and wheel pivots. Change
# surface bindings only on the cached Woodlands copy of each original mesh.
func vehicle_parts(id: String,path: String) -> Array:
	if vehicles.has(id):
		return vehicles[id]
	var root := (load(path) as PackedScene).instantiate() as Node3D
	var parts := []
	for node: MeshInstance3D in root.find_children("*","MeshInstance3D",true,false):
		var xf := node.transform
		var parent := node.get_parent()
		while parent != root:
			xf = parent.transform * xf
			parent = parent.get_parent()
		var mesh: Mesh = node.mesh.duplicate()
		for i in mesh.get_surface_count():
			var slot := mesh.surface_get_material(i).resource_name
			if id=="car_rust" and slot=="rust":
				mesh.surface_set_material(i,_sills())
			else:
				mesh.surface_set_material(i,finish(VEHICLE_SLOTS[slot]))
		parts.append([mesh,xf])
	root.free()
	vehicles[id] = parts
	return parts

func _sills() -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.resource_name = "sills"
	mat.shader = preload("res://shaders/cove_sill.gdshader")
	var paint := finish("redpaint")
	var rust := finish("corroded")
	mat.set_shader_parameter("paint",paint.albedo_texture)
	mat.set_shader_parameter("relief",paint.normal_texture)
	mat.set_shader_parameter("orm",paint.roughness_texture)
	mat.set_shader_parameter("oxide",rust.albedo_texture)
	mat.set_shader_parameter("pitting",rust.normal_texture)
	mat.set_shader_parameter("damage",preload("res://assets/materials/shared/wear_mask.jpg"))
	return mat

func finish(key: String) -> StandardMaterial3D:
	if palette.has(key):
		return palette[key]
	var mat := StandardMaterial3D.new()
	var spec: Array = SURFACE[key]
	mat.resource_name = key
	mat.albedo_color = Color(spec[1])
	mat.metallic = spec[2] if spec.size()>2 else 0.0
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	if key == "transfer":
		mat.albedo_texture = load(ROOT+"transfers.png")
		mat.roughness = 0.55
	elif key == "endgrain":
		mat.albedo_texture = load(ROOT+"endgrain.jpg")
		mat.roughness = 0.92
	else:
		var path := "res://assets/materials/%s/%s" % [spec[0],spec[0]]
		mat.albedo_texture = load(path+"_albedo.jpg")
		mat.normal_enabled = true
		mat.normal_texture = load(path+"_normal.jpg")
		mat.normal_scale = 0.65
		mat.roughness_texture = load(path+"_orm.jpg")
		mat.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
		mat.ao_enabled = true
		mat.ao_texture = mat.roughness_texture
		if key.begins_with("fleet_"):
			mat.normal_scale = 0.36
			if spec[0]=="metal_painted":
				mat.roughness = 0.72
			elif key in ["fleet_glass","fleet_blue","fleet_amber","fleet_tail"]:
				# Original cabins are sealed shells. Leave the glazing opaque.
				mat.normal_scale = 0.045
				mat.roughness = 0.32 if key=="fleet_glass" else 0.22
			elif key=="fleet_chrome":
				mat.normal_scale = 0.12
				mat.roughness = 0.41
		if key == "rind":
			mat.albedo_texture = load(ROOT+"pine.jpg")
			mat.normal_texture = load(ROOT+"pine_n.jpg")
			mat.normal_scale = 1.0
		if key == "turned":
			mat.roughness = 0.72
		if key in ["smoke","mirror"]:
			mat.normal_scale = 0.075
			mat.roughness = 0.24
		if key == "laminate":
			mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			mat.cull_mode = BaseMaterial3D.CULL_DISABLED
			mat.albedo_color.a = 0.43
			mat.normal_scale = 0.037
			mat.roughness = 0.15
		if key in ["leaf","linen","kraft","denim","surgical","mosscloth"]:
			mat.uv1_scale = Vector3.ONE*2.2
	palette[key] = mat
	return mat
