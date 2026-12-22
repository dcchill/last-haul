extends RefCounted
## One deployed lot. The same Blender construction pass exports the structural
## solids and the mesh sections in the original store frame (floor y=0).
const ROOT := "res://assets/terrain/cove/market/"
const BUILDING := preload(ROOT+"storefront.glb")
const FINISH := preload("res://shaders/cove_store.gdshader")
const WEAR := preload("res://assets/materials/shared/wear_mask.jpg")
const LAMP := preload(ROOT+"industrial_wall_lamp/industrial_wall_lamp.gltf")
const TUBES := preload(ROOT+"mounted_fluorescent_lights/mounted_fluorescent_lights.gltf")
const DRAIN := preload(ROOT+"modular_metal_gutter/modular_metal_gutter.gltf")
const BASKET := preload(ROOT+"plastic_crate_02/plastic_crate_02.gltf")
# Family, albedo multiplier, metres per tile, metallic, relief, roughness.
const SURFACE := {
	"brick":["brick_wall_001","fff7ea",1.19,0.,1.14,1.],
	"wash":["painted_worn_brick","f1f9ff",1.47,0.,.8,1.],
	"floor":["wood_floor_worn","f8ffff",1.62,0.,.73,1.16],
	"paving":["cracked_concrete_02","ffffff",2.23,0.,1.,1.],
	"stone":["concrete","ded7c6",1.31,0.,.77,1.],
	"pine":["metal_painted","315b52",.92,0.,.38,.79],
	"cream":["metal_painted","f1e0bf",.89,0.,.3,.93],
	"fir":["wood","795139",1.69,0.,.57,.92],
	"pole":["wood","655449",2.51,0.,.72,1.],
	"soldier":["concrete","ab5f42",.61,0.,.7,1.],
	"tar":["rubber","363634",1.,0.,.4,1.],
	"rubber":["rubber","55524a",.78,0.,.6,1.],
	"ceiling":["drywall","faf1dc",1.94,0.,.61,.98],
	"iron":["steel","514943",.83,.53,.37,.91],
	"zinc":["steel","b0b0a3",.71,.62,.47,.87],
	"gold":["steel","dbb46d",.52,.52,.22,.74],
	"blind":["fabric_canvas","c1ad84",1.38,0.,.33,1.],
	"enamel":["metal_painted","f9eedb",1.38,0.,.26,.67],
	"gravel":["gravel","ac926d",.22,0.,.87,1.]
}
var lot
var materials := {}


static func install(site) -> void:
	var store = new()
	store.lot = site
	store._build()


func _build() -> void:
	var shell := BUILDING.instantiate()
	shell.name = "MillCreek"
	lot.add_child(shell)
	for part: MeshInstance3D in shell.find_children("*","MeshInstance3D"):
		var key := String(part.name).get_slice("__",1)
		if not materials.has(key):
			materials[key] = _finish(key)
		part.material_override = materials[key]
		part.set_meta("peds_slot","market_"+key)
		if key == "glass":
			part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		DistanceFade.settle(part,640,40)
	for s: Array in preload(ROOT+"solids.json").data:
		var b: Array = s[3]
		lot.solid(s[0],_vec(s[1]),_vec(s[2]),Basis(_vec(b[0]),_vec(b[1]),_vec(b[2])))
	# Keep the locked loading dock, sloping apron, meter and delivery sacks.
	# The upper sashes are now cut through the shell.
	preload("res://scripts/world/terrain/cove_frontage.gd").new(lot).receiving(6.94)
	lot.terrain.reserve_plot(Rect2(-2151,259,2.45,11))
	for j in [-1,0,1]:
		lot.fitting("sitework","porcelain",Vector3(4.44,7.989,7.76+j*.91))
	_utilities()
	_lighting()
	preload("res://scripts/world/terrain/cove_market.gd").install(lot)


func _vec(row: Array) -> Vector3:
	return Vector3(row[0],row[1],row[2])


func _finish(key: String) -> Material:
	if key in ["glass","date","sign","address"]:
		var mat := StandardMaterial3D.new()
		mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		if key == "glass":
			mat.albedo_color = Color(.56,.69,.64,.14)
			mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			mat.roughness = .37
			mat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
			mat.roughness_texture = WEAR
			mat.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_BLUE
		else:
			mat.albedo_texture = load(ROOT+key+".png")
			mat.roughness = .57 if key=="sign" else .87
		return mat
	var spec: Array = SURFACE[key]
	var family: String = spec[0]
	var local := key in ["brick","wash","paving","floor"]
	var stem := ROOT+family if local else "res://assets/materials/"+family+"/"+family
	var mat := ShaderMaterial.new()
	mat.shader = FINISH
	mat.resource_name = "market_"+key
	mat.set_shader_parameter("base",load(stem+("_diffuse.jpg" if local else "_albedo.jpg")))
	mat.set_shader_parameter("relief",load(stem+("_nor_gl.jpg" if local else "_normal.jpg")))
	mat.set_shader_parameter("arm",load(stem+("_arm.jpg" if local else "_orm.jpg")))
	mat.set_shader_parameter("wear",WEAR)
	mat.set_shader_parameter("tone",Color(spec[1]))
	for i in 4:
		mat.set_shader_parameter(["span","metal","depth","finish"][i],spec[2+i])
	if key in ["brick","paving","stone","pole","pine"]:
		mat.set_shader_parameter("sun_rain",1.)
		mat.set_shader_parameter("rain",lot.terrain.rain)
		lot.terrain.rain_changed.connect(func(amount): mat.set_shader_parameter("rain",amount))
	if key in ["pine","cream","gold","iron","zinc"]:
		mat.set_shader_parameter("coating",1.)
	if key == "floor":
		mat.set_shader_parameter("traffic",1.)
	return mat


func _piece(mesh: Mesh,at: Vector3,scale := Vector3.ONE,yaw := 0.) -> void:
	var item := MeshInstance3D.new()
	item.mesh = mesh
	item.transform = Transform3D(Basis(Vector3.UP,yaw).scaled_local(scale),at)
	DistanceFade.settle(item,90,15)
	lot.add_child(item)


func _utilities() -> void:
	var drain := DRAIN.instantiate()
	var parts := {}
	for child: MeshInstance3D in drain.find_children("*","MeshInstance3D"):
		parts[String(child.name).trim_prefix("modular_metal_gutter")] = child.mesh
	for j in 10:
		var x := -5.+j
		_piece(parts[""],Vector3(x,2.672,7.184),Vector3(.663,.64,.54))
		_piece(parts._gutter_coupler,Vector3(x,2.672,7.184),Vector3(.62,.64,.54))
	for i in 3:
		_piece(parts._section,Vector3(-4.733,.143+.783*i,7.18),Vector3(.69,.787,.69))
		_piece(parts._coupler,Vector3(-4.733,.143+.783*i,7.18),Vector3(.69,.46,.69))
	_piece(parts._funnel,Vector3(-4.733,2.455,7.18),Vector3(.61,.61,.61))
	drain.free()
	var basket := BASKET.instantiate()
	var crate: Mesh = basket.find_children("*","MeshInstance3D")[0].mesh
	for level in 2:
		for x in [2.753,3.283]:
			_piece(crate,Vector3(x,.227+level*.379,5.64))
	basket.free()


func _lighting() -> void:
	var lamp := LAMP.instantiate()
	var cage: Mesh = lamp.find_children("*","MeshInstance3D")[0].mesh
	for side in [-1,1]:
		_piece(cage,Vector3(side*4.413,2.156,5.04),Vector3.ONE*.74)
	_piece(cage,Vector3(2.51,2.178,-5.04),Vector3.ONE*.82,PI)
	lamp.free()
	var strip := fluorescent()
	for offset in [-.054,.054]:
		_piece(strip,Vector3(0,2.551,4.622+offset))
	var entry := OmniLight3D.new()
	entry.position = Vector3(0,2.415,4.622)
	entry.light_color = Color("fff4dd")
	entry.light_energy = 1.29
	entry.light_specular = 0.
	entry.light_size = .24
	entry.omni_range = 3.86
	entry.omni_attenuation = .81
	entry.distance_fade_enabled = true
	entry.distance_fade_begin = 25
	lot.add_child(entry)
	for z in [-3.05,-.615,1.82]:
		for x in [-2.3,.12,2.67]:
			for offset in [-.057,.057]:
				_piece(strip,Vector3(x,3.023,z+offset))
			# Direct illumination follows the reflectors. Low diffuse spill
			# keeps the pressed ceiling readable above the tubes.
			var spot := SpotLight3D.new()
			spot.position = Vector3(x,2.95,z)
			spot.rotation.x = -PI/2
			spot.spot_angle = 75.
			spot.spot_angle_attenuation = .53
			spot.spot_attenuation = .77
			spot.spot_range = 5.4
			spot.light_color = Color("fff3dc")
			spot.light_energy = 1.62 if x<0. else 1.98
			spot.light_specular = .16
			spot.light_size = .085
			spot.shadow_enabled = x==.12 or (x==2.67 and z!=-.615) or (x<0. and z==-.615)
			spot.shadow_opacity = .82
			spot.shadow_bias = .022
			spot.shadow_normal_bias = .33
			spot.distance_fade_enabled = true
			spot.distance_fade_begin = 30.
			spot.distance_fade_shadow = 20.
			spot.distance_fade_length = 12.
			lot.add_child(spot)
		var bounce := OmniLight3D.new()
		bounce.position = Vector3(.12,2.46,z)
		bounce.omni_range = 5.36
		bounce.omni_attenuation = .43
		bounce.light_color = Color("ffeacb")
		bounce.light_energy = .59
		bounce.light_specular = 0.
		bounce.distance_fade_enabled = true
		bounce.distance_fade_begin = 32.
		lot.add_child(bounce)


static func fluorescent() -> Mesh:
	var tubes := TUBES.instantiate()
	var strip: Mesh = tubes.find_children("*_a","MeshInstance3D")[0].mesh.duplicate()
	for i in strip.get_surface_count():
		var material: StandardMaterial3D = strip.surface_get_material(i).duplicate()
		if "glass" in material.resource_name:
			material.emission_enabled = true
			material.emission = Color("fff1d3")
			material.emission_energy_multiplier = 2.9
		strip.surface_set_material(i,material)
	tubes.free()
	return strip
