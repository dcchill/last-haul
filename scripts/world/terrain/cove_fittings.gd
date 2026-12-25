@tool
extends RefCounted
## Private Woodlands meshes, with their own material slots. A cached copy keeps
## shared GLBs and the imported scene resources immutable across raids.
const ROOT := "res://assets/terrain/cove/"
const VEHICLES := ["car_green","car_rust","delivery_van","pickup_truck","truck_box"]
const SURFACE := {
	"merchant_print":["","ffffff"],"shop_green":["metal_painted","215550"],
	"shop_canvas":["fabric_canvas","246056"],"shop_ink":["metal_painted","213442"],
	"homestead_check":["fabric","ffffff"],"homestead_spruce":["fabric","ffffff"],
	"homestead_ridge":["drywall","ffffff"],
	"homestead_coverlet":["fabric","ffffff"],"homestead_dogwood":["drywall","ffffff"],
	"homestead_pine":["wood","416357"],"homestead_lime":["wood","e7ddc0"],
	"lunch_welt":["fabric","c59768"],"lunch_side":["fabric","913a31"],
	"imprint":["","ffffff"],"oxblood":["","ffffff"],"linen_top":["","ffffff"],
	"market_print":["","ffffff"],"main_street_print":["","ffffff"],"vinyl":["plastic_moulded","ad4030"],
	"opal":["plastic","fffde2"],"amber":["plastic","783b21"],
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
			if path=="regional_utilities":
				continue
			if item.name=="tractor" and slot.begins_with("farm_"):
				mesh.surface_set_material(i,_tractor_finish(slot))
			elif slot.begins_with("road_"):
				mesh.surface_set_material(i,_motor_finish(slot))
			else:
				mesh.surface_set_material(i,finish(slot))
		meshes[str(item.name)] = mesh
	scene.free()

func _tractor_finish(slot: String) -> ShaderMaterial:
	# Keep the tractor's paint, tread dust and exposed castings off other vehicles.
	const FINISH := {
		"farm_vermilion":["redpaint","8f2017"],
		"farm_enamel":["enamel","b6aa90"],
		"farm_cast":["redpaint","612119"],
		"farm_iron":["iron","403d34"],
		"farm_tire":["rubber","212121"],
	}
	var mat := ShaderMaterial.new()
	mat.resource_name = slot
	mat.shader = preload("res://shaders/cove_tractor.gdshader")
	var base := finish(FINISH[slot][0])
	var rust := finish("corroded")
	mat.set_shader_parameter("tint",Color(FINISH[slot][1]))
	mat.set_shader_parameter("tire",slot=="farm_tire")
	mat.set_shader_parameter("iron",slot=="farm_iron")
	mat.set_shader_parameter("casting",slot=="farm_cast")
	mat.set_shader_parameter("paint",base.albedo_texture)
	mat.set_shader_parameter("relief",base.normal_texture)
	mat.set_shader_parameter("orm",base.roughness_texture)
	mat.set_shader_parameter("oxide",rust.albedo_texture)
	mat.set_shader_parameter("pitting",rust.normal_texture)
	mat.set_shader_parameter("damage",preload("res://assets/materials/shared/wear_mask.jpg"))
	return mat

func _motor_finish(slot: String) -> Material:
	if palette.has(slot):
		return palette[slot]
	if slot in ["road_ink","road_glass"]:
		var sheet := StandardMaterial3D.new()
		sheet.resource_name = slot
		sheet.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		if slot=="road_ink":
			sheet.albedo_texture = preload("res://assets/terrain/cove/motor_print.png")
			sheet.roughness = .61
		else:
			sheet.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS
			sheet.albedo_color = Color("455960",.48)
			sheet.roughness = .145
			sheet.metallic = .19
			sheet.cull_mode = BaseMaterial3D.CULL_DISABLED
		palette[slot] = sheet
		return sheet
	const FINISHES := {
		"road_pine":"27584e","road_oxide":"7d3727","road_red":"8b251e","road_white":"d8d4bd",
		"road_blue":"20446c","road_amber":"e3a22d","road_scarlet":"942718",
		"road_tread":"464548","road_floor":"ac9c89","road_sage":"357467"}
	var mat := ShaderMaterial.new()
	mat.resource_name = slot
	mat.shader = preload("res://shaders/cove_motor.gdshader")
	var paint := finish("cast" if slot=="road_floor" else "rubber" if slot=="road_tread" else "redpaint")
	var rust := finish("corroded")
	mat.set_shader_parameter("tint",Color(FINISHES[slot]))
	mat.set_shader_parameter("worn",slot=="road_oxide")
	mat.set_shader_parameter("machine",slot in ["road_blue","road_amber","road_scarlet","road_sage"])
	mat.set_shader_parameter("tire",slot=="road_tread")
	mat.set_shader_parameter("floor_slab",slot=="road_floor")
	mat.set_shader_parameter("paint",paint.albedo_texture)
	mat.set_shader_parameter("relief",paint.normal_texture)
	mat.set_shader_parameter("orm",paint.roughness_texture)
	mat.set_shader_parameter("oxide",rust.albedo_texture)
	mat.set_shader_parameter("pitting",rust.normal_texture)
	mat.set_shader_parameter("damage",preload("res://assets/materials/shared/wear_mask.jpg"))
	palette[slot] = mat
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
	if key=="imprint":
		mat.albedo_texture = preload("res://assets/terrain/cove/lunch/imprint.png")
		mat.roughness = .62
	elif key in ["oxblood","linen_top"]:
		var src := ROOT+"lunch/"+key
		mat.albedo_texture = load(src+".jpg")
		mat.roughness_texture = load(src+"_arm.jpg")
		mat.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
		mat.ao_enabled = true
		mat.ao_texture = mat.roughness_texture
		mat.normal_enabled = true
		mat.normal_texture = load(src+"_nor_gl.jpg")
		mat.normal_scale = .66
	elif key in ["main_street_print","market_print","merchant_print"]:
		mat.albedo_texture = load(ROOT+key+".png")
		mat.roughness = .54
	elif key == "transfer":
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
		if key in ["homestead_check","homestead_spruce","homestead_coverlet","homestead_dogwood","homestead_ridge"]:
			mat.albedo_texture = load(ROOT+"homestead/"+key.trim_prefix("homestead_")+".jpg")
			mat.normal_scale = .32
			if key in ["homestead_check","homestead_spruce"]:
				mat.cull_mode = BaseMaterial3D.CULL_DISABLED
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
		if key=="opal":
			mat.emission_enabled = true
			mat.emission = Color("ffe9c5")
			mat.emission_energy_multiplier = 2.61
		if key in ["vinyl","amber"]:
			mat.roughness = .55
			mat.normal_scale = .12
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


# Flatten the hierarchy relative to the imported base, including drawer and
# handle pivots. Preserve UVs and PBR slots from the source glTF.
var scanned := {}

func furniture_parts(id: String, folder := ROOT+"woodlot/") -> Array:
	var path := folder+id+"/"+id+".gltf"
	if not scanned.has(path):
		var scene: PackedScene = load(path)
		var root := scene.instantiate() as Node3D
		var parts := []
		var bounds := AABB()
		for node: MeshInstance3D in root.find_children("*","MeshInstance3D",true,false):
			var xf := node.transform
			var parent := node.get_parent()
			while parent!=root:
				xf = parent.transform * xf
				parent = parent.get_parent()
			var rect := xf*node.mesh.get_aabb()
			bounds = rect if parts.is_empty() else bounds.merge(rect)
			parts.append([node.mesh,xf])
		root.free()
		assert(not parts.is_empty(),"Empty furniture import "+path)
		scanned[path] = [bounds,parts]
	return scanned[path]
