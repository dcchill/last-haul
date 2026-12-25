extends RefCounted
## Woodlands-only finish bindings. Geometry, original material slot names,
## parcel signatures and all gameplay bodies remain owned by their sources.
const WEATHER := "res://assets/puas/woodlands/weather/"
const MASKS := preload("res://assets/puas/woodlands/weather/register.json")
const DATA := preload("res://data/puas/woodlands/district.json")
const SURFACE := preload("res://shaders/cove_weathered_surface.gdshader")
const STREET := preload("res://shaders/cove_street_fidelity.gdshader")
const GLASS := preload("res://shaders/cove_glazing_fidelity.gdshader")
const MARKS := preload("res://assets/materials/shared/wear_mask.jpg")
const SCANS := "res://assets/terrain/cove/fidelity/"
const BRICK := "res://assets/terrain/cove/market/brick_wall_001"
const AGE := {"growth":1.13,"breached":1.05,"searched":.94,"flight":.65,"secured":.48}
const PILOT := ["main_1801","east_main_freshet","franklin_view","cary_moss","east_main_davis","east_cary_hicks"]
const FAMILIES := {
	"brick":0,"stucco":1,"wash":1,"plaster":1,
	"granite":2,"umber_stone":2,"redstone":2,"terra":2,"paver":2,"stone":2,"paving":2,
	"cast":3,"pine":3,"steel":3,"ochre":3,"cream":3,"zinc":3,"iron":3,"slate":3,"tin":3,
	"walnut":4,"wood":4,
}
const BOUNDS := Rect2(-2670.,-420.,950.,1075.)
var streets := {}
var pilot := "fidelity-pilot" in OS.get_cmdline_user_args()


func _maps(mat: ShaderMaterial, prefix: String, stem: String) -> void:
	for channel: Array in [["tex","diffuse"],["normal","nor_gl"],["arm","arm"]]:
		mat.set_shader_parameter(prefix+channel[0],load(stem+"_"+channel[1]+".jpg"))


func street(src: ShaderMaterial) -> ShaderMaterial:
	var key := src.resource_name
	if streets.has(key):
		return streets[key]
	var mat := ShaderMaterial.new()
	mat.resource_name = key
	mat.shader = STREET
	for parameter: String in ["diffuse","nor_gl","arm","other_diffuse","other_nor_gl",
			"other_arm","wear","tone","span","grade"]:
		mat.set_shader_parameter(parameter,src.get_shader_parameter(parameter))
	for pair: Array in [["damaged","road_damaged"],["paver","herringbone_pavement"]]:
		for channel: Array in [["color","diffuse"],["normal","nor_gl"],["arm","arm"]]:
			mat.set_shader_parameter(pair[0]+"_"+channel[0],load(SCANS+pair[1]+"_"+channel[1]+".jpg"))
	if key=="gravel":
		const FINES := "res://assets/terrain/cove/woodlot/recovery/stony_dirt_path"
		for channel: String in ["diffuse","nor_gl","arm"]:
			mat.set_shader_parameter("other_"+channel,load(FINES+"_"+channel+".jpg"))
	if key=="asphalt":
		const SHOULDER := "res://assets/terrain/cove/woodlot/recovery/stony_dirt_path"
		for channel: Array in [["color","diffuse"],["normal","nor_gl"],["arm","arm"]]:
			mat.set_shader_parameter("paver_"+channel[0],load(SHOULDER+"_"+channel[1]+".jpg"))
	mat.set_shader_parameter("cloud_field",ZoneOutdoor._clouds())
	streets[key] = mat
	return mat


func _surface(src: Material, key: String, exterior: bool, family: int) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = SURFACE
	mat.resource_name = src.resource_name
	var values := {}
	if src is StandardMaterial3D:
		if not src.albedo_texture or not src.normal_texture or not src.roughness_texture:
			return null
		values = {"base_tex":src.albedo_texture,"base_normal":src.normal_texture,
			"base_arm":src.roughness_texture,"base_color":src.albedo_color,
			"base_scale":src.uv1_scale,"base_depth":src.normal_scale,
			"base_rough":src.roughness,"metal":src.metallic,
			"triplanar":src.uv1_triplanar,"base_ao":src.ao_enabled}
	elif src is ShaderMaterial and src.shader.resource_path.ends_with("/coating.gdshader"):
		values = {"base_tex":src.get_shader_parameter("base"),"base_normal":src.get_shader_parameter("relief"),
			"base_arm":src.get_shader_parameter("arm"),"base_color":src.get_shader_parameter("tone"),
			"base_scale":Vector3.ONE/float(src.get_shader_parameter("span")),
			"base_depth":src.get_shader_parameter("depth"),"metal":src.get_shader_parameter("metal")}
	elif src is ShaderMaterial and key=="stucco":
		values = {"base_tex":load(SCANS+"concrete_wall_008_diffuse.jpg"),
			"base_normal":load(SCANS+"concrete_wall_008_nor_gl.jpg"),
			"base_arm":load(SCANS+"concrete_wall_008_arm.jpg"),"base_color":Color("eee1cc"),
			"base_scale":Vector3.ONE/2.7,"base_depth":.74,"lime_render":true}
	else:
		return null
	for parameter: String in values:
		mat.set_shader_parameter(parameter,values[parameter])
	mat.set_shader_parameter("marks",MARKS)
	mat.set_shader_parameter("family",family)
	mat.set_shader_parameter("painted_masonry",key=="wash" or key=="stucco")
	mat.set_shader_parameter("slab",key=="paving")
	mat.set_shader_parameter("exterior",exterior)
	var substrate := BRICK if family==1 else SCANS+"concrete_wall_008"
	var span := 1.19 if family==1 else 2.7
	if key=="umber_stone":
		substrate=SCANS+"concrete"
		span=4.
	if key=="plaster":
		# Gypsum and masonry backing in interiors. Do not expose red brick
		# through every internal partition.
		substrate=SCANS+"concrete_wall_008"
		span=2.7
	_maps(mat,"exposed_",substrate)
	mat.set_shader_parameter("exposed_span",span)
	return mat


func _glass_damage(plan: Dictionary, age: float) -> PackedVector4Array:
	var strikes := PackedVector4Array()
	var rng := RandomNumberGenerator.new()
	rng.seed = str(plan.id).hash()
	var windows := []
	for portal: Dictionary in plan.openings:
		if portal.kind=="window" and portal.state=="glazed" and "exterior" in [portal.a,portal.b]:
			windows.append(portal)
	# Cracks are restricted to real fixed glazing. The original solid panes
	# and their collision stay intact, including every traversable entrance.
	var count := mini(5,roundi(windows.size()*.064*maxf(0.,age-.46)*2.))
	if plan.id=="east_main_freshet":
		for portal: Dictionary in windows:
			if portal.wall=="front" and absf(portal.at[0]+10.)<2.1 and portal.at[1]<2.:
				strikes.append(Vector4(portal.at[0]+portal.width*.24,portal.at[1]+portal.height*.15,portal.at[2],.18))
				break
	for i in range(count):
		if windows.is_empty():
			break
		var index := rng.randi_range(0,windows.size()-1)
		var portal: Dictionary = windows.pop_at(index)
		var x: float = portal.at[0]
		var z: float = portal.at[2]
		var offset: float = (-.24 if rng.randf()<.5 else .24)*portal.width
		if portal.wall in ["front","rear"]:
			x += offset
		else:
			z += offset
		var y: float = portal.at[1]+portal.height*.17
		strikes.append(Vector4(x,y,z,minf(.22,minf(portal.width,portal.height)*.115)))
	while strikes.size()<6:
		strikes.append(Vector4(0.,-1000.,0.,.1))
	return strikes


func property(host: Node3D, plan: Dictionary) -> void:
	if pilot and plan.id not in PILOT:
		return
	var record: Dictionary = MASKS.data[plan.id]
	var bounds: Array = record.bounds
	var mask: Texture2D = load(WEATHER+plan.id+".png")
	var age: float = AGE.get(host.get_meta("vacancy","searched"),.94)
	var cache := {}
	for node: MeshInstance3D in host.find_children("*","MeshInstance3D",true,false):
		if node.name not in [&"Shell",&"Roof",&"Interiors",&"Glazing",&"Sashes",&"ServiceTrim",&"Grade",&"DoorTrim",
				&"Lime",&"Coating",&"Window",&"Arcade",&"Cornice",&"Lintels",&"Shop",&"Crown",
				&"Band",&"Entrance",&"Fascia",&"Shipping",&"Vestibule",&"Castings",&"Deck"]:
			continue
		var outside := node.name not in [&"Interiors",&"Deck"]
		for slot in node.mesh.get_surface_count():
			var src := node.get_active_material(slot)
			if not src:
				continue
			var key := src.resource_name
			var index := [src,outside,node.name==&"Deck"]
			if not cache.has(index):
				if key=="tile" and plan.id=="main_1801":
					var floor_tile := ShaderMaterial.new()
					floor_tile.resource_name = key
					floor_tile.shader = preload("res://shaders/cove_sales_floor.gdshader")
					floor_tile.set_shader_parameter("tile",preload("res://assets/terrain/cove/lunch/marble_tile.jpg"))
					floor_tile.set_shader_parameter("arm",preload("res://assets/terrain/cove/lunch/marble_tile_arm.jpg"))
					floor_tile.set_shader_parameter("relief",preload("res://assets/terrain/cove/lunch/marble_tile_nor_gl.jpg"))
					floor_tile.set_shader_parameter("wear",MARKS)
					cache[index] = floor_tile
				elif key=="glass" and node.name==&"Glazing":
					var glazing := ShaderMaterial.new()
					glazing.shader = GLASS
					glazing.resource_name = key
					glazing.set_shader_parameter("wear",MARKS)
					glazing.set_shader_parameter("age",age)
					glazing.set_shader_parameter("storefront",plan.id=="main_1801")
					glazing.set_shader_parameter("strikes",_glass_damage(plan,age))
					cache[index] = glazing
				elif key in FAMILIES and (outside or key in ["plaster","brick","wash"] or (node.name==&"Deck" and key=="wood")):
					var mat := _surface(src,key,outside,FAMILIES[key])
					if mat:
						mat.set_shader_parameter("elevation_mask",mask)
						mat.set_shader_parameter("envelope",Vector4(bounds[0],bounds[1],bounds[2],bounds[3]))
						mat.set_shader_parameter("height",float(record.height))
						mat.set_shader_parameter("floor_finish",node.name==&"Deck" and key=="wood")
						mat.set_shader_parameter("age",age)
						if plan.id=="main_1801" or (outside and key=="brick" and plan.id in ["east_cary_harbor","main_1799"]):
							# One complete running bond spans two brick courses.
							var lattice: Vector2 = {"brick":Vector2(5,7),"wash":Vector2(1,10),
								"wood":Vector2(83,13)}.get(key,Vector2(79,83))
							mat.set_shader_parameter("lattice",lattice)
						mat.set_shader_parameter("palette_offset",float(str(plan.id).hash()%997)*.017)
					cache[index] = mat
				else:
					cache[index] = null
			if cache[index]:
				node.set_surface_override_material(slot,cache[index])


func _study_heights(blocks: Node3D) -> ImageTexture:
	# The original surveyed site bodies give the actual grade. A metre grid
	# supplies height relative to each rotated building even in cell batches.
	var image := Image.create_empty(int(BOUNDS.size.x),int(BOUNDS.size.y),false,Image.FORMAT_RGBAF)
	for key: String in DATA.data.grey:
		var body := blocks.get_node(key) as StaticBody3D
		var pin: Array = DATA.data.grey[key]
		var site: Dictionary = DATA.data.sites[key]
		var size := Vector2(site.width,site.depth)*.5+Vector2(1.3,2.5)
		var condition := .58+float(key.hash()%997)/997.*.66
		var height: float = (3.05 if pin[6] else 3.9)*pin[5]
		var xf := Transform2D(-deg_to_rad(float(site.face)),Vector2(pin[0],pin[1]))
		var rect := xf*Rect2(-size,size*2.)
		var inverse := xf.affine_inverse()
		var lo := Vector2i((rect.position-BOUNDS.position).floor()).max(Vector2i.ZERO)
		var hi := Vector2i((rect.end-BOUNDS.position).ceil()).min(image.get_size())
		for z in range(lo.y,hi.y):
			for x in range(lo.x,hi.x):
				var point := inverse*(BOUNDS.position+Vector2(x+.5,z+.5))
				if absf(point.x)<=size.x and absf(point.y)<=size.y:
					image.set_pixel(x,z,Color(body.position.y,condition,height,1.))
	return ImageTexture.create_from_image(image)


func studies(blocks: Node3D) -> void:
	var grade := _study_heights(blocks)
	var cache := {}
	for part: Node in blocks.get_children():
		if not part is MeshInstance3D or not (part.name.begins_with("shell_") or part.name.begins_with("trim_")):
			continue
		if pilot and (part.position-Vector3(-1980.,224.,-81.)).length()>165.:
			continue
		for slot in part.mesh.get_surface_count():
			var src: Material = part.get_active_material(slot)
			var key: String = part.mesh.surface_get_name(slot)
			if not cache.has(src):
				var mat: ShaderMaterial
				if src is ShaderMaterial and src.shader.resource_path.ends_with("/boards.gdshader"):
					mat = src.duplicate()
					mat.set_shader_parameter("cove_weather",true)
				elif key in ["brick","umber","wash","stone","paving","iron","zinc","tin","slate","oak","aged","cream","red","sage"]:
					var family := 0 if key in ["brick","umber","wash"] else 2 if key in ["stone","paving"] else 3 if key in ["iron","zinc","tin","slate"] else 4
					mat = _surface(src,key,true,family)
					if mat:
						mat.set_shader_parameter("has_atlas",false)
						mat.set_shader_parameter("age",1.08)
						if key=="wash":
							_maps(mat,"base_",SCANS+"worn_brick_wall")
							mat.set_shader_parameter("base_scale",Vector3.ONE/2.)
				if mat:
					mat.set_shader_parameter("study",true)
					mat.set_shader_parameter("study_grade",grade)
					mat.set_shader_parameter("study_bounds",Vector4(BOUNDS.position.x,BOUNDS.position.y,BOUNDS.size.x,BOUNDS.size.y))
				cache[src] = mat
			if cache[src]:
				part.set_surface_override_material(slot,cache[src])


func rural(settlements: Node3D) -> void:
	var vacancy := preload("cove_vacancy.gd").new()
	for lot: Node in settlements.get_children():
		if lot.name in [&"General Store",&"Meadow Cabin"] or (pilot and lot.name!=&"Farmhouse"):
			continue
		if lot.name in [&"Mountain Hotel",&"Sheriff",&"Valley Bank",&"Cove Diner",&"Pharmacy",
				&"Hardware",&"Post Office",&"Barber",&"Farmhouse",&"Industrial Sawmill",&"Hay Barn",
				&"Ridge Cabin",&"Hollow Cabin",&"Orchard Cottage",&"Potter House",&"Motor Service",&"Small Town"]:
			vacancy.rural(lot)
		for part: MeshInstance3D in lot.find_children("*","MeshInstance3D",true,false):
			var key: String = part.get_meta("peds_slot","")
			if key not in ["brick","umber","wash","stone","paving","basalt"]:
				continue
			for slot in part.mesh.get_surface_count():
				var src := part.get_active_material(slot)
				var family := 0 if key in ["brick","umber","wash"] else 2
				var mat := _surface(src,key,true,family)
				if mat:
					mat.set_shader_parameter("has_atlas",false)
					mat.set_shader_parameter("age",.91)
					mat.set_shader_parameter("palette_offset",float(str(lot.name).hash()%997)*.013)
					if key=="wash":
						_maps(mat,"base_",SCANS+"worn_brick_wall")
						mat.set_shader_parameter("base_scale",Vector3.ONE/2.)
					part.set_surface_override_material(slot,mat)
