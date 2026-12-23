extends RefCounted
## Surface-only resources. The exact DEM, thermal contact, independent tile
## seeds and collision plans stay with Terrain, Snow and Alpine.
const ROOT := "res://assets/terrain/whiteout/"
const COVE := "res://assets/terrain/cove/"
const RECOVERY := COVE+"woodlot/recovery/"
const TREES := ["spruce","subalpine","fir","snag"]
const LEDGES := ["talus0","talus1","talus2","talus4"]
const SWEEP := "res://data/terrain/whiteout_sweep.gz"
const WIDTH := 2400
const STAND := preload(ROOT+"treeline/treeline.glb")
const ROCKS := preload(RECOVERY+"understory.glb")

static func _bind_scans(mat: ShaderMaterial, key: String, path: String, packed := true) -> void:
	for channel: String in ["diffuse","nor_gl","arm" if packed else "roughness"]:
		var file := path+"_"+channel+".jpg"
		var scan := load(file) as Texture2D
		assert(scan,"Snowpack missing "+file)
		mat.set_shader_parameter(key+"_"+channel,scan)

static func ground(mask: Texture2D) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/whiteout_snowpack.gdshader")
	mat.set_shader_parameter("features",mask)
	var pixels := FileAccess.get_file_as_bytes(SWEEP).decompress_dynamic(WIDTH*WIDTH*3,FileAccess.COMPRESSION_GZIP)
	assert(pixels.size()==WIDTH*WIDTH*3,"Run tools/maps/whiteout/snowline.py")
	var sweep := Image.create_from_data(WIDTH,WIDTH,false,Image.FORMAT_RGB8,pixels)
	sweep.generate_mipmaps()
	mat.set_shader_parameter("sweep",ImageTexture.create_from_image(sweep))
	_bind_scans(mat,"tarmac",ROOT+"snowline/asphalt_snow")
	_bind_scans(mat,"tread",ROOT+"snowline/snow_05")
	_bind_scans(mat,"ridge",ROOT+"snowline/snow_field_aerial")
	_bind_scans(mat,"crust",ROOT+"snowline/Snow006",false)
	_bind_scans(mat,"lake",ROOT+"snowline/Ice003",false)
	_bind_scans(mat,"bed",RECOVERY+"rock_face_03")
	_bind_scans(mat,"salt",RECOVERY+"gravel_ground_01")
	return mat

static func _tree_material(ground_node: Node, slot: String, young: bool, swap: float, limit: float) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.resource_name = slot
	mat.shader = preload("res://shaders/whiteout_spruce.gdshader")
	var far := slot.ends_with("_far")
	if far:
		mat.set_shader_parameter("bearing_normals",load(ROOT+"treeline/"+slot+"_field.jpg"))
		mat.set_shader_parameter("pigment",load(ROOT+"treeline/"+slot+".png"))
		mat.set_shader_parameter("horizon",true)
		mat.set_shader_parameter("fade_near",Vector2(swap-18.,swap-9.))
		mat.set_shader_parameter("fade_far",Vector2(limit-50.,limit))
	else:
		if slot=="needles":
			mat.set_shader_parameter("leaves",true)
			mat.set_shader_parameter("pigment",load(COVE+"canopy/needles_Diffuse.png"))
			mat.set_shader_parameter("relief",load(COVE+"canopy/needles_nor_gl.jpg"))
			mat.set_shader_parameter("arm",load(COVE+"canopy/needles_arm.jpg"))
		elif slot=="pine":
			mat.set_shader_parameter("pigment",load(COVE+"pine.jpg"))
			mat.set_shader_parameter("relief",load(COVE+"pine_n.jpg"))
		else:
			assert(slot=="load")
			mat.set_shader_parameter("mantle",true)
			mat.set_shader_parameter("pigment",load(ROOT+"snowline/Snow006_diffuse.jpg"))
			mat.set_shader_parameter("relief",load(ROOT+"snowline/Snow006_nor_gl.jpg"))
		mat.set_shader_parameter("fade_far",Vector2(42.,77.) if young else Vector2(swap-10.,swap))
	ground_node.frost_surface(mat)
	return mat

static func library(ground_node: Node, swap: float, limit: float) -> Dictionary:
	var bank := {}
	var palette := {}
	var root: Node3D = STAND.instantiate()
	for part: MeshInstance3D in root.find_children("*","MeshInstance3D",true,false):
		var id := String(part.name)
		var mesh: Mesh = part.mesh.duplicate()
		mesh.resource_name = id
		for i in mesh.get_surface_count():
			var slot := mesh.surface_get_material(i).resource_name
			var key := "low_"+slot if id=="krummholz" else slot
			if not palette.has(key):
				palette[key] = _tree_material(ground_node,slot,id=="krummholz",swap,limit)
			mesh.surface_set_material(i,palette[key])
		bank[id] = mesh
	root.free()
	var ledge := ShaderMaterial.new()
	ledge.shader = preload("res://shaders/whiteout_talus.gdshader")
	_bind_scans(ledge,"talus",RECOVERY+"rock_moss_set_02")
	_bind_scans(ledge,"bed",RECOVERY+"rock_face_03")
	_bind_scans(ledge,"crust",ROOT+"snowline/Snow006",false)
	ground_node.frost_surface(ledge)
	root = ROCKS.instantiate()
	for part: MeshInstance3D in root.find_children("*","MeshInstance3D",true,false):
		var id := String(part.name)
		if id not in LEDGES and id!="scree":
			continue
		var mesh: Mesh = part.mesh.duplicate()
		mesh.resource_name = id
		mesh.surface_set_material(0,ledge)
		bank[id] = mesh
	root.free()
	return bank

static func trim(mesh: Mesh) -> Transform3D:
	var bounds := mesh.get_aabb()
	var size := Vector3(1.76,1.53,1.67)
	if mesh.resource_name=="scree":
		size = Vector3(1.88,1.22,1.47)
	elif mesh.resource_name=="krummholz":
		size = Vector3(1.42,1.98,1.28)
		var scale := Basis.from_scale(size/bounds.size)
		return Transform3D(scale,Vector3.UP*(size.y*.44)-scale*bounds.get_center())
	var fit := Basis.from_scale(size/bounds.size)
	# Project the underside back into the rising grade. Preserve the exposed
	# lip height of the surveyed blocking volume on the downhill side.
	return Transform3D(fit,Vector3.DOWN*.092-fit*bounds.get_center())
