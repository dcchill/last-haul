extends Node3D
## One local frame per lot. The finished floor is y=0, w and d are half extents.
const GRANGE := preload("res://scripts/world/terrain/cove_grange.gd")
const BOUNDS = preload("res://scripts/world/terrain/cove_bounds.gd")
const FRONTAGE := preload("res://scripts/world/terrain/cove_frontage.gd")
const Boards := preload("res://scripts/world/regional/boards.gd")
const LOTS := preload("res://scripts/world/terrain/cove_lots.gd")
const COMMERCE := preload("res://scripts/world/terrain/cove_commerce.gd")
const SCANS := {
	"drive":["worn_asphalt",2.,"dfdad4"],
	"earth":["forest_ground_05",2.,"ccb796"],"grit":["stony_dirt_path",2.17,"dbe5ff"],
	"basalt":["cracked_concrete_02",2.23,"b6b8ae"],
	"brick":["brick_wall_001",1.19,"fff6ea"],"umber":["brick_wall_001",1.19,"dfc4ad"],
	"wash":["painted_worn_brick",1.47,"fbf7ea"],"floor_oak":["wood_floor_worn",1.62,"c0d8f2"],
	"stone":["cracked_concrete_02",2.23,"f4efe1"],"paving":["cracked_concrete_02",2.23,"d7d2c6"]}
const PALETTE := {
	"thresh":["concrete","ffffff"],"wash":["brick","ffffff"],"paving":["concrete","ffffff"],
	"lap_cream":["wood","a0927a"],"lap_red":["wood","8e3f2b"],
	"lap_sage":["wood","617665"],"lap_aged":["wood","705848"],
	"floor_oak":["wood","805f44"],"marble_tile":["wood","ffffff"],
	"farm_sage":["metal_painted","779073"],"farm_iron":["steel","514f49"],
	"farm_rust":["rust","ae7958"],"farm_rubber":["rubber","3d3b36"],
	"farm_tin":["stainless","99958b"],"farm_dust":["plastic","e6cea3"],
	"zinc":["steel","a4aaab"],"oxide":["metal_painted","913d28"],"enamel":["metal_painted","d9d6bf"],
	"slate":["metal_painted","44575b"],"duck":["fabric","d2c3a2"],"linen":["fabric","eee6d3"],
	"stripe":["fabric","9e4836"],"board":["wood","d5b385"],"basalt":["concrete","66655e"],
	"bark":["wood","533922"],"hay":["hay","ffffff"],
	"oak":["wood","bc966e"],"aged":["wood","867261"],"tar":["wood","544739"],
	"cream":["wood","ddd4bc"],"red":["wood","b14d3b"],"sage":["wood","809483"],
	"brick":["brick","c68367"],"umber":["brick","8c6957"],"lime":["drywall","cec5a8"],
	"stone":["concrete","acab9e"],"iron":["steel","524e47"],"tin":["metal_painted","797a74"],
	"rust":["rust","ac7855"],"glass":["steel","283235"],"gold":["metal_painted","d49b50"],
	"green":["metal_painted","305450"],"dust":["drywall","bba884"],
	"earth":["soil","796248"],"grit":["gravel","a79980"],"rubber":["rubber","393632"],
	"straw":["fabric","b89958"],"moss":["soil","626442"],"pane":["steel","77878a"],"bulb":["drywall","fff1cd"]}
var terrain: DemTerrain
var w: float
var d: float
var title: String
var opened: bool
# The valley survey currently has no raid roll. Keep fitted, indoor
# locations attached to the exact render pivot for future supply schedules.
var storage_locations: Array[Dictionary] = []
var ruin: bool
var town: bool
var barn: bool
var home: bool
var rng := RandomNumberGenerator.new()
var cube := BoxMesh.new()
var batches := {}
var prop_batches := {}
var hay_meshes := {}
var bodies := {}
var materials: Dictionary
var near := false
var window_spill: Array[SpotLight3D] = []
## Optional review hook, before batching erases the instance boundaries.
static var census: Callable

func construct(ground: DemTerrain, site: Array, finishes: Dictionary) -> void:
	terrain = ground
	materials = finishes
	cube.size = Vector3.ONE
	title = site[0]
	name = title
	rng.seed = title.hash()
	w = site[4]*0.5
	d = site[5]*0.5
	opened = site[6]
	var kit := LOTS.resolve(site)
	if kit.is_empty():
		push_error("Unqualified Woodlands property or changed access at "+title)
		set_meta("unresolved_kit",true)
		return
	set_meta("woodlands_kit",kit)
	ruin = kit=="ruin"
	town = kit in ["store","high_street","chapel"]
	barn = kit=="barn"
	home = kit=="farmhouse"
	rotation.y = site[3]*PI/2
	position = Vector3(site[1],0,site[2])
	var highest := -INF
	for i in range(-ceili(w),ceili(w)+1):
		for j in range(-ceili(d),ceili(d)+1):
			highest = maxf(highest,land(i,j))
	position.y = highest + (0.24 if home else 0.10)
	if title == "General Store":
		preload("res://scripts/world/terrain/cove_store.gd").install(self)
		flush()
		return
	LOTS.grounds(self)
	_regrow()
	if ruin:
		_ruins()
	else:
		box("stone",0,-1.07,0,w*2,1.9,d*2,true)
		var deck := "oak" if published_cabin() else "thresh" if barn else "floor_oak"
		if title=="Cove Diner":
			# The composition tile is glued to the existing timber deck.
			deck = "marble_tile"
		box(deck if opened else "stone",0,-0.06,0,w*2,0.12,d*2,true)
		if town and title != "Chapel":
			_shop()
		else:
			_country()
		if opened:
			_entry()
			near = true
			_inside()
			near = false
		_weather()
	if town:
		_street()
	if barn:
		GRANGE.new(self).hay_door()
	if home:
		_farm()
	flush()

func flush() -> void:
	for key: String in batches:
		var mi := MeshInstance3D.new()
		mi.mesh = batches[key].commit()
		mi.set_meta("peds_slot",key)
		if key=="pane":
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if key.begins_with("@"):
			DistanceFade.settle(mi,64,10)
		else:
			DistanceFade.settle(mi,640 if barn or town or home else 360,40)
		add_child(mi)
	batches.clear()
	for mesh: Mesh in prop_batches:
		var instances: Array = prop_batches[mesh]
		var node: GeometryInstance3D
		if instances.size()==1:
			var single := MeshInstance3D.new()
			single.mesh = mesh
			single.transform = instances[0]
			node = single
		else:
			var repeated := MultiMesh.new()
			repeated.transform_format = MultiMesh.TRANSFORM_3D
			repeated.mesh = mesh
			repeated.instance_count = instances.size()
			# The fade is measured to the node, so it stands in the middle of its props.
			var middle := Vector3.ZERO
			for at: Transform3D in instances:
				middle += at.origin/instances.size()
			for i in instances.size():
				repeated.set_instance_transform(i,(instances[i] as Transform3D).translated(-middle))
			var multi := MultiMeshInstance3D.new()
			multi.position = middle
			multi.multimesh = repeated
			node = multi
		if mesh.resource_name in ["pressed_cap","lockup","bracket_lamp","chair_rail0","chair_rail1"]:
			DistanceFade.settle(node,175,16)
		elif mesh.get_aabb().get_longest_axis_size()>3.7 or mesh.resource_name in ["arc","roll","trestle","infeed"]:
			DistanceFade.settle(node,145,16)
		else:
			DistanceFade.settle(node,42,8)
		add_child(node)
	prop_batches.clear()

func fittings(set_name: String):
	var key := "library/"+set_name
	if not materials.has(key):
		materials[key] = preload("res://scripts/world/terrain/cove_fittings.gd").acquire(set_name)
	return materials[key]

func fitting(set_name: String, id: String, pos: Vector3, axes := Basis.IDENTITY) -> void:
	var mesh: Mesh = fittings(set_name).meshes[id]
	if not prop_batches.has(mesh):
		prop_batches[mesh] = []
	prop_batches[mesh].append(Transform3D(axes,pos))
	if census.is_valid():
		census.call(self,set_name+"/"+id,mesh,Transform3D(axes,pos),null)

func _regrow() -> void:
	var growth := RandomNumberGenerator.new()
	growth.seed = rng.seed + 91
	for s in [-1,1]:
		for i in 12:
			var x: float = s*(w+growth.randf_range(0.46,0.89))
			var z := growth.randf_range(-d,d)
			if i<5:
				z = d+growth.randf_range(0.6,1.33)
				x = s*(w-growth.randf_range(0.08,0.94))
			if ruin:
				x *= growth.randf_range(0.3,0.96)
			var p := transform * Vector3(x,0,z)
			var sapling := ruin and i==1
			if has_meta("peds_vegetation"):
				get_meta("peds_vegetation").append(Vector3(x,land(x,z),z))
			var kind := 6 if sapling else (1 if i%3 else 2)
			# A mature shrub spans more than the two metre alley and sends
			# branches through the booth wall. Keep low ferns at those roots.
			if title=="Cove Diner" and x>w and absf(z)<d:
				kind = 1
			terrain.add_regrowth(Vector2(p.x,p.z),kind,
				0.48 if sapling else growth.randf_range(0.52,1.27),growth.randf()*TAU)

func land(x: float,z: float) -> float:
	var p := transform * Vector3(x,0,z)
	return terrain.height_at(p.x,p.z)-position.y

# The published PEDS pilot binds the original oak and sage batches by name
# and vertex order. Its adapter supports StandardMaterial3D, not Boards.
func published_cabin() -> bool:
	return title=="Meadow Cabin"

func has_wash_station() -> bool:
	return title in ["Ridge Cabin","Hollow Cabin","Potter House","Orchard Cottage","Meadow Cabin"]

func finish(key: String) -> Material:
	if key=="thresh" and key not in materials:
		const CAST := "res://assets/terrain/cove/market/cracked_concrete_02"
		var floor_mat := ShaderMaterial.new()
		floor_mat.shader = preload("res://shaders/cove_thresh.gdshader")
		floor_mat.set_shader_parameter("slab",load(CAST+"_diffuse.jpg"))
		floor_mat.set_shader_parameter("fracture",load(CAST+"_nor_gl.jpg"))
		floor_mat.set_shader_parameter("arm",load(CAST+"_arm.jpg"))
		floor_mat.set_shader_parameter("chaff",load("res://assets/terrain/cove/hay_albedo.png"))
		floor_mat.set_shader_parameter("stem",load("res://assets/terrain/cove/hay_normal.png"))
		floor_mat.set_shader_parameter("dust",load("res://assets/materials/shared/wear_mask.jpg"))
		materials[key] = floor_mat
	if key.begins_with("batten_") and key not in materials:
		materials[key] = Boards.make(Boards.BATTEN,PALETTE[key.replace("batten_","lap_")][1],"745237",true)
		materials[key].set_shader_parameter("cove_weather",true)
	if key=="marble_tile" and not materials.has(key):
		var tile := ShaderMaterial.new()
		tile.resource_name = key
		tile.shader = preload("res://shaders/cove_diner_floor.gdshader")
		const SHEET := "res://assets/terrain/cove/lunch/"
		tile.set_shader_parameter("tile",load(SHEET+"marble_tile.jpg"))
		tile.set_shader_parameter("relief",load(SHEET+"marble_tile_nor_gl.jpg"))
		tile.set_shader_parameter("arm",load(SHEET+"marble_tile_arm.jpg"))
		tile.set_shader_parameter("use_marks",load(SHEET+"service_lane.png"))
		materials[key] = tile
	if key in SCANS and not materials.has(key):
		var scan: Array = SCANS[key]
		var folder := "woodlot/recovery" if key in ["drive","earth","grit"] else "market"
		var path: String = "res://assets/terrain/cove/"+folder+"/"+scan[0]
		var mat := StandardMaterial3D.new()
		mat.resource_name = scan[0]
		mat.uv1_triplanar = true
		mat.uv1_scale = Vector3.ONE/float(scan[1])
		mat.albedo_color = Color(scan[2])
		mat.albedo_texture = load(path+"_diffuse.jpg")
		mat.normal_enabled = true
		mat.normal_texture = load(path+"_nor_gl.jpg")
		mat.roughness_texture = load(path+"_arm.jpg")
		mat.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
		mat.ao_enabled = true
		mat.ao_texture = mat.roughness_texture
		mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		materials[key] = mat
	if not materials.has(key) and key.begins_with("lap_"):
		materials[key] = Boards.make(Boards.COVE_LAP,PALETTE[key][1],"745237",true)
		materials[key].set_shader_parameter("cove_weather",true)
	if not materials.has(key):
		var family: String = PALETTE[key][0]
		var path := "res://assets/terrain/cove/hay" if key=="hay" else "res://assets/materials/"+family+"/"+family
		var ext := ".png" if key=="hay" else ".jpg"
		var mat := StandardMaterial3D.new()
		mat.albedo_texture = load(path+"_albedo"+ext)
		mat.albedo_color = Color(PALETTE[key][1])
		mat.normal_enabled = true
		mat.normal_texture = load(path+"_normal"+ext)
		mat.roughness_texture = load(path+"_orm"+ext)
		mat.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
		mat.ao_enabled = true
		mat.ao_texture = mat.roughness_texture
		mat.uv1_triplanar = true
		mat.uv1_scale = Vector3.ONE*(0.44 if family=="brick" else 0.64)
		mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		if key in ["iron","zinc","farm_iron","farm_tin"]:
			mat.metallic = 0.69
		if key=="farm_sage":
			mat.roughness = 0.83
			mat.normal_scale = 0.39
		if key=="farm_dust":
			mat.roughness = 0.29
			mat.normal_scale = 0.09
		if key == "bark":
			mat.albedo_texture = load("res://assets/terrain/cove/pine.jpg")
			mat.normal_texture = load("res://assets/terrain/cove/pine_n.jpg")
			mat.albedo_color = Color("bca88d")
			mat.roughness = 0.94
		if family == "wood":
			mat.normal_scale = 0.69
		if key == "hay":
			mat.uv1_triplanar = false
			mat.vertex_color_use_as_albedo = true
			mat.uv1_scale = Vector3.ONE
			mat.roughness = 0.98
		if family == "brick":
			mat.uv1_scale = Vector3.ONE*0.69
		if key == "pane":
			mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			mat.albedo_color.a = 0.14
			mat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
			mat.roughness = 0.29
		if key == "bulb":
			mat.emission_enabled = true
			mat.emission = Color(1,0.62,0.33)
			mat.emission_energy_multiplier = 2.7
		if key in ["tin","oxide"]:
			mat.detail_enabled = true
			mat.detail_blend_mode = BaseMaterial3D.BLEND_MODE_MUL
			mat.detail_mask = load("res://assets/materials/shared/wear_mask.jpg")
			mat.detail_albedo = load("res://assets/materials/rust/rust_albedo.jpg")
		if key in ["glass","pane"]:
			mat.roughness = 0.2
			mat.normal_scale = 0.06
		materials[key] = mat
	return materials[key]

func emit(key: String, mesh: Mesh, at: Vector3, size: Vector3, axes: Basis) -> void:
	if census.is_valid():
		census.call(self,key,mesh,Transform3D(axes.scaled_local(size),at),null)
	var group := ("@" if near else "")+key
	if not batches.has(group):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.set_material(finish(key))
		batches[group] = st
	batches[group].append_from(mesh,0,Transform3D(axes.scaled_local(size),at))

func solid(tag: String, at: Vector3, size: Vector3, axes := Basis.IDENTITY) -> CollisionShape3D:
	if not bodies.has(tag):
		var body := StaticBody3D.new()
		body.set_meta("surface",tag)
		add_child(body)
		bodies[tag] = body
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	col.shape = shape
	col.transform = Transform3D(axes,at)
	bodies[tag].add_child(col)
	return col

func box(key: String,x: float,y: float,z: float,a: float,b: float,c: float,block := false,axes := Basis.IDENTITY) -> void:
	var at := Vector3(x,y,z)
	var size := Vector3(a,b,c)
	emit(key,cube,at,size,axes)
	if block:
		var family: String = PALETTE[key][0]
		solid("wood" if family == "wood" else ("concrete" if family in ["brick","concrete","drywall"] else "metal"),at,size,axes)

func beam(key: String,a: Vector3,b: Vector3,width: float,depth: float,block := false) -> void:
	var axes := Basis(Quaternion(Vector3.UP,(b-a).normalized()))
	var size := Vector3(width,a.distance_to(b),depth)
	emit(key,cube,(a+b)/2,size,axes)
	if block:
		solid("wood",(a+b)/2,size,axes)

## Tube axis follows the endpoints. A few cylinder profiles feed the per-finish
## SurfaceTools, including tapered ducting, ferrules, bolts and dressed log ends.
var cylinders := {}

func tube(key: String,a: Vector3,b: Vector3,r: float,tip := -1.0,sides := 12) -> void:
	if sides == 12 or sides>12 and r>0.25:
		sides = maxi(sides,clampi(ceili(14.0+sqrt(r)*24),16,56))
	var ratio := tip/r if tip >= 0 else 1.0
	var profile := Vector2(sides,ratio)
	if not cylinders.has(profile):
		var cylinder := CylinderMesh.new()
		cylinder.radial_segments = sides
		cylinder.rings = 0
		cylinder.top_radius = ratio
		cylinder.bottom_radius = 1
		cylinder.height = 1
		cylinders[profile] = cylinder
	emit(key,cylinders[profile],(a+b)*0.5,Vector3(r,a.distance_to(b),r),Basis(Quaternion(Vector3.UP,(b-a).normalized())))

func conduit(key: String,pts: Array,r: float) -> void:
	# Roll a continuous tube through the bend. A pair of capped cylinders
	# leaves a wedge of daylight on the outside of a right-angle elbow.
	var path: Array[Vector3] = [pts[0]]
	for i in range(1,pts.size()-1):
		var p: Vector3 = pts[i]
		var a: Vector3 = pts[i-1]-p
		var b: Vector3 = pts[i+1]-p
		var span := minf(minf(a.length(),b.length())*0.42,maxf(0.049,r*2.86))
		if span<0.001:
			continue
		var start := p+a.normalized()*span
		var end := p+b.normalized()*span
		var steps := 5 if a.normalized().dot(b.normalized())>-0.84 else 2
		for j in steps+1:
			path.append(start.bezier_interpolate(start.lerp(p,0.55),end.lerp(p,0.55),end,float(j)/steps))
	path.append(pts.back())
	var mesh := SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	var sides := 10 if r<0.025 else 16
	var axis := (path[1]-path[0]).normalized()
	var right := axis.cross(Vector3.FORWARD if absf(axis.z)<0.9 else Vector3.RIGHT).normalized()
	var length := 0.0
	for j in path.size():
		var tangent := (path[mini(j+1,path.size()-1)]-path[maxi(0,j-1)]).normalized()
		right = Basis(Quaternion(axis,tangent))*right
		axis = tangent
		if j>0:
			length += path[j].distance_to(path[j-1])
		for i in sides+1:
			var angle := TAU*i/sides
			var normal := right*cos(angle)+right.cross(axis)*sin(angle)
			mesh.set_normal(normal)
			mesh.set_uv(Vector2(r*angle,length))
			mesh.add_vertex(path[j]+normal*r)
			if i<sides and j<path.size()-1:
				for corner in [0,1,sides+1,sides+1,1,sides+2]:
					mesh.add_index(j*(sides+1)+i+corner)
	mesh.generate_tangents()
	emit(key,mesh.commit(),Vector3.ZERO,Vector3.ONE,Basis.IDENTITY)

func lettering(words: String,y: float,z: float,width: float,x := 0.0) -> void:
	var label := Label3D.new()
	label.text = words.to_upper()
	label.font_size = 86
	label.pixel_size = width/(label.font.get_string_size(label.text,HORIZONTAL_ALIGNMENT_LEFT,-1,86).x if label.font else maxf(80,words.length()*58))
	label.outline_size = 0
	label.shaded = true
	label.modulate = Color("ecd6a5")
	label.position = Vector3(x,y,z)
	label.visibility_range_end = 100
	add_child(label)

# Static copies only. Use the authored mesh bounds for contact and simple collision.
func planting(id: String,x: float,y: float,z: float,turn: float,scale_by: float,up := Vector3.UP) -> void:
	var mesh := terrain.local_plant(id)
	if not prop_batches.has(mesh):
		prop_batches[mesh] = []
	var basis := Basis(Quaternion(Vector3.UP,up))*Basis(Vector3.UP,turn).scaled(Vector3.ONE*scale_by)
	prop_batches[mesh].append(Transform3D(basis,Vector3(x,y-.008,z)))

func furniture(id: String,at: Vector3,size: float,angle: float) -> void:
	var scan: Array = fittings("valley_props").furniture_parts(id)
	var bounds: AABB = scan[0]
	var axes := Basis(Vector3.UP,angle)
	var centre := at+Vector3.UP*bounds.size.y*size*.5
	var frame := axes.scaled(Vector3.ONE*size)
	var origin := Transform3D(frame,centre-frame*bounds.get_center())
	for part in scan[1]:
		if not prop_batches.has(part[0]):
			prop_batches[part[0]] = []
		prop_batches[part[0]].append(origin*part[1])
	solid("wood",centre,bounds.size*size,axes)
	if census.is_valid():
		census.call(self,"woodlot/"+id,scan[1],origin,true)

func prop(id: String,x: float,y: float,z: float,turn := 0.0,block := true) -> void:
	var path := "res://assets/"+("realism_props/" if id.begins_with("+") else "props/")+id.trim_prefix("+")+".glb"
	# Preserve the old collision and pivot without instantiating the legacy
	# scenes on every load. tools/maps/woodlands/bounds.gd checks the bake.
	var bounds: AABB = BOUNDS.ENVELOPES[path]
	var library = fittings("valley_props")
	var parts: Array
	if id=="diner_booth":
		# Native size within the old collision. Keep the laminate at 757 mm.
		parts = [[fittings("lunch_room").meshes[id],Transform3D.IDENTITY]]
	elif (home or has_wash_station()) and id in ["dining_table","coffee_table"]:
		# Match the actual search supports at 764 mm and 440 mm.
		var kind := "dining" if home or title in ["Ridge Cabin","Orchard Cottage"] else "breakfast"
		if id=="coffee_table":
			kind = "reading"
		parts = [[fittings("homestead").meshes[kind],Transform3D.IDENTITY]]
	elif id=="store_shelf" and title=="Pharmacy":
		parts = [fittings("main_street").fit("dispensary",bounds)]
	elif id in library.VEHICLES:
		parts = [fittings("fleet").fit(id,bounds)]
	else:
		parts = [library.fit(id.trim_prefix("+"),bounds)]
	var axes := Basis(Vector3.UP,turn)
	var centre := Vector3(x,y+bounds.size.y/2,z)
	var placement := Transform3D(axes,centre-axes*bounds.get_center())
	if (home or has_wash_station()) and id in ["bed_single","bed_double"]:
		fitting("homestead","single" if id=="bed_single" else "double",placement.origin,axes)
	if opened and absf(x)<w and absf(z)<d and id in ["fridge","kitchen_counter","nightstand","dresser","wardrobe","store_shelf","crate","desk","coffee_table","dining_table"]:
		storage_locations.append({"fixture":id,"xf":placement,"bounds":bounds,
			"surface":id in ["coffee_table","dining_table"]})
	if census.is_valid():
		census.call(self,path,parts,placement,block)
	for part in parts:
		if not prop_batches.has(part[0]):
			prop_batches[part[0]] = []
		prop_batches[part[0]].append(placement * part[1])
	if block:
		solid("wood" if id in ["bed_double","bed_single","sofa","dining_table","crate","dining_chair","kitchen_counter"] else "metal",centre,bounds.size,axes)


func _shop() -> void:
	COMMERCE.new(self).build()

func _evacuation_notice() -> void:
	if title in ["Sheriff","Post Office"]:
		box("cream",0,1.48,d+0.195,0.88,0.52,0.025)
		box("red",0,1.48,d+0.216,0.85,0.46,0.02)
		lettering("HELIX\nEVACUATE",1.48,d+0.234,0.44)

func _board_door() -> void:
	box("tar",0,1.24,d,1.56,2.48,0.13,true)
	for s in [-1,1]:
		box("oak",0.806*s,1.24,d+0.063,0.097,2.48,0.142)
		for h in [0.42,1.34,1.8]:
			box("iron",s*0.782,h,d+0.172,0.029,0.029,0.026)
	box("tin",0,2.499,d+0.073,1.824,0.057,0.217)
	for i in 4:
		box("aged" if i%2 else "oak",0,0.42+i*0.46,d+0.1,1.92,0.24,0.057,false,Basis(Vector3.BACK,rng.randf_range(-0.13,0.13)))
	box("aged",0,1.2,d+0.16,0.19,2.7,0.05,false,Basis(Vector3.BACK,0.56))

func _entry() -> void:
	var start := 0.0 if town or barn else (1.9 if home else 1.56)
	var length := start+2.0
	var width := 3.9 if barn else 1.84
	var drop := maxf(0.04,-land(0,d+length)+0.035)
	var span := length-start
	var slope := Basis(Vector3.RIGHT,atan2(drop,span))
	var size := Vector3(width,0.12,Vector2(span,drop).length())
	var centre := Vector3(0,-drop/2,d+(start+length)/2)-slope.y*0.06
	solid("wood",centre,size,slope)
	if town:
		emit("paving",cube,centre,size,slope)
		for s in [-1,1]:
			emit("zinc",cube,centre+slope.y*.064+Vector3.RIGHT*s*.891,Vector3(.039,.012,size.z),slope)
		for j in range(2,17):
			emit("basalt",cube,centre+slope.y*.057+slope.z*(j*.112-.99),Vector3(1.72,.012,.014),slope)
	else:
		for s in [-1,1]:
			emit("tar",cube,centre+Vector3.RIGHT*s*width*0.436-slope.y*0.104,Vector3(0.107,0.118,size.z),slope)
		for i in 10:
			emit("oak" if i%3 else "aged",cube,centre+slope.z*size.z*((i+0.5)/10.0-0.5),Vector3(width,0.12,size.z*0.099),slope)
	if not barn:
		var threshold := d-FRONTAGE.setback(title) if town else d
		box("tin",0,0.014,threshold+0.086,1.39,0.026,0.155)
		for s in [-1,1]:
			box("cream",s*0.747,1.23,threshold+0.04,0.098,2.46,0.22)
			box("tar",s*0.704,1.222,threshold+0.09,0.036,2.44,0.041)
			box("aged",s*0.758,0.127,threshold+0.158,0.123,0.253,0.031)
			for y in [0.25,1.3,2.2]:
				box("iron",s*0.701,y,threshold+0.16,0.025,0.11,0.03)
		box("cream",0,2.45,threshold+0.04,1.62,0.12,0.25)


func _country() -> void:
	var chapel := title=="Chapel"
	var garage := title in ["Roadside Garage","Equipment Shed"]
	var tall := home or title in ["Mill House","Orchard House","Boarding House","Parsonage"]
	var h := 5.9 if tall or barn else (5.0 if chapel else (3.6 if garage else 2.85))
	var pitch := 0.75 if chapel else (0.53 if barn else (0.32 if garage else 0.47))
	var paint := "red" if barn else ("cream" if home or chapel else ("sage" if title in ["Meadow Cabin","Tenant House","Henhouse"] else "aged"))
	match title:
		"Potter House","Riverside House":
			paint = "sage"
		"Parsonage","Orchard Cottage","Hill Cottage":
			paint = "cream"
		"Joinery","Smokehouse":
			paint = "red"
		"Boarding House":
			paint = "umber"
	var gap := 2.0 if barn or garage else 0.8
	var lintel := 3.9 if barn else (2.6 if garage else 2.48)
	# Rebake the Meadow Cabin PEDS pilot after changing this house assembly.
	if not (garage or barn or chapel):
		FRONTAGE.new(self).house(h,paint)
		return
	var front := FRONTAGE.new(self)
	front.paint = paint
	front._face(0,-d,PI)
	var rear := []
	if barn:
		rear = [[-4.98,4.19,1.69,1.16],[0.,4.19,1.64,1.16],[4.98,4.19,1.69,1.16]]
	elif chapel:
		rear = [[-2.17,1.69,1.18,1.97],[2.17,1.69,1.18,1.97]]
	else:
		rear = [[-1.99,1.74,1.36,.88],[1.99,1.74,1.36,.88]]
	front._wall(w,0,h,rear)
	for side in [-1,1]:
		front._face(side*w,0,side*PI/2)
		var openings := []
		if chapel:
			for bay in 5:
				openings.append([(bay-2)*2.74,1.19,1.16,2.45])
		elif barn:
			for bay in 4:
				openings.append([(bay-1.5)*4.,4.19,1.53,1.16])
		else:
			openings = [[-1.81,1.67,1.23,.85],[1.81,1.67,1.23,.85]]
		front._wall(d-.18,0,h,openings)
		for end in [-1,1]:
			box("cream" if barn else "tar",side*(w-.07),h/2,end*(d-.04),.21,h,.22)
	front._face(0,d,0)
	if chapel:
		front._wall(w,0,h,[[-2.86,1.31,1.11,2.06],[0.,0.,gap*2,lintel],[2.86,1.31,1.11,2.06]])
	else:
		front._wall(w,0,h,[[0.,0.,gap*2,lintel]])
	if garage or barn:
		GRANGE.new(self).sliders(lintel)
	elif not opened:
		_board_door()
	_roof(h,pitch,paint)
	if garage or barn or chapel:
		FRONTAGE.new(self).outbuilding(garage)
	if chapel:
		GRANGE.new(self).belfry()

func _roof(h: float,pitch: float,paint: String) -> void:
	var ridge := h+w*pitch
	var run := w+0.46
	var span := run*sqrt(1+pitch*pitch)
	# Keep the gable UV and tangent channels compatible with the wall batch.
	var infill := PrismMesh.new()
	infill.size = Vector3(2*w,w*pitch,.18)
	for s in [-1,1]:
		emit(paint,infill,Vector3(0,(h+ridge)*.5,s*(d-.09)),Vector3.ONE,Basis.IDENTITY)
		# Screened attic vent behind overlapping hickory slats. Barn vents
		# occupy the high bay over the hayloft.
		var vents := 2 if barn else 1
		for i in vents:
			var x := 0. if vents==1 else (i-.5)*w*.64
			var y := h+(ridge-h)*(.35 if barn else .43)
			var trim := "aged" if barn else "cream"
			box("tar",x,y,s*(d+.012),.74,.44,.047)
			for j in 6:
				box(trim,x,y-.176+j*.071,s*(d+.078),.69,.036,.122,false,Basis(Vector3.RIGHT,s*.48))
			for edge in [-1,1]:
				box(trim,x+.375*edge,y,s*(d+.066),.065,.491,.107)
			box("zinc",x,y+.243,s*(d+.109),.874,.04,.208,false,Basis(Vector3.RIGHT,s*.14))
		var axes := Basis(Vector3.BACK,-s*atan(pitch))
		var p := Vector3(s*run/2,ridge-run*pitch/2,0)
		emit("tar",cube,p,Vector3(span,0.17,d*2+0.96),axes)
		var sheets := ceili(d*2+0.94)
		var width := (d*2+0.94)/sheets
		for i in sheets:
			var z := (i+0.5)*width-d-0.47
			var metal := "rust" if rng.randf()<0.23 else "tin"
			emit(metal,cube,p+axes.y*0.107+Vector3.BACK*z,Vector3(span,0.043,width),axes)
			emit(metal,cube,p+axes.y*0.148+Vector3.BACK*(z-width/2),Vector3(span,0.054,0.039),axes)
		for end in [-1,1]:
			emit("cream" if barn or home else "aged",cube,p+Vector3.BACK*end*(d+0.49),Vector3(span,0.23,0.105),axes)
		box("rust",s*run,h-0.46*pitch-0.076,0,0.14,0.14,2*d+0.95)
		box("rust",s*(w+0.09),h*0.5-0.22,-d+0.09,0.107,h-0.25,0.1)
		beam("rust",Vector3(s*(w+.09),h-.37,-d+.09),Vector3(s*run,h-.46*pitch-.079,-d+.09),.108,.102)
		for j in ceili(h/1.56):
			box("tin",s*(w+0.086),0.43+j*1.56,-d+0.09,0.173,0.062,0.132)
		beam("rust",Vector3(s*(w+0.09),0.16,-d+0.09),Vector3(s*(w+0.37),0.057,-d+0.09),0.108,0.101)
	box("iron",0,ridge+0.1,0,0.29,0.19,2*d+1)

func _porch() -> void:
	var length := 1.9 if home else 1.56
	var half := w+1.7 if home else w-0.41
	if home:
		for s in [-1,1]:
			box("aged",s*(w+0.85),-0.1,0,1.7,0.2,d*2,true)
			box("tin",s*(w+0.94),2.64,0,1.97,0.15,d*2,false,Basis(Vector3.BACK,-s*0.17))
			for j in 4:
				box("aged",s*(w+1.5),0.92,-d+j*d/2,0.16,3.17,0.16,true)
	box("aged",0,-0.11,d+length/2,2*half,0.21,length,true)
	box("tin",0,2.68,d+length/2,2*half+0.35,0.15,length+0.25,false,Basis(Vector3.RIGHT,0.17))
	box("tar",0,2.46,d+length-0.12,2*half,0.18,0.19)
	for i in ceili(2*half/.62):
		box("aged",-half+.24+i*.62,2.554,d+length*.5,.061,.121,length+.16,false,Basis(Vector3.RIGHT,.17))
	box("zinc",0,2.85,d+.04,2*half,.191,.091)
	for s in [-1,1]:
		for x in [1.21,half-0.18]:
			box("aged",x*s,0.73,d+length-0.12,0.16,3.38,0.16,true)
			fitting("sitework","shoe",Vector3(x*s,0,d+length-0.12))
			beam("aged",Vector3(x*s,1.93,d+length-0.12),Vector3(x*s,2.56,d+length-0.81),0.103,0.13)
		box("aged",s*(half+1.04)/2,0.88,d+length-0.12,half-1.4,0.095,0.13,true)
		for j in int((half-1.55)*4):
			box("aged",s*(1.45+j*0.25),0.42,d+length-0.12,0.046,0.85,0.055)


func _inside() -> void:
	# Skirting stops short of the door and follows the inside face of the walls.
	if not barn:
		for s in [-1,1]:
			var inside := w-(0.22 if town else 0.18)
			box("tar",s*(inside-0.021),0.069,0,0.046,0.136,d*2-0.39)
			box("oak",s*(inside-0.041),0.143,0,0.018,0.022,d*2-0.39)
		if home:
			# The service sill is flush with the working porch.
			box("tar",-2.79,.067,-d+.195,6.02,.132,.069)
			box("tar",3.78,.067,-d+.195,4.04,.132,.069)
		else:
			box("tar",0,0.067,-d+0.195,2*w-0.4,0.132,0.069)
	if has_wash_station():
		spill(Vector3(-1.68,1.91,-.48),.98,5.21)
		spill(Vector3(1.54,2.12,.61),.81,5.23)
	if town:
		_shop_details()
		FRONTAGE.new(self).counter()
		COMMERCE.new(self).fixtures()
		fitting("main_street","coffee",Vector3(-1.94,1.045,.34))
		if title=="Cove Diner":
			prop("+coffee_maker",-2.22,1.045,-2.01,PI/2,false)
			prop("stove",-4.57,0,-2,PI/2)
			prop("fridge",-4.57,0,-3.37,PI/2)
		else:
			prop("+papers_caught_against_obstacles",0.6,0.01,2,0,false)
			for x in [-2.8,2.8]:
				prop("med_cabinet",x,0,-d+0.78)
			prop("crate",2.4,0,2.7,0.14)
			if title=="Pharmacy":
				prop("pharma_case",1.65,0,-1.4,0.3)
				prop("+wash_bottle",-2.13,1.045,-1.47,0,false)
			else:
				prop("+broken_produce_crate",1.91,0,-1.28,0.42,false)
				prop("suitcase",-1.17,0,-1.86,0.14)
				prop("+folded_burlap_sack",-2.24,1.045,-1,0,false)
		for j in 5:
			box("tar",0,3.03,-4+j*2,w*2-0.44,0.18,0.14)
		return
	if barn:
		for z in [-5.,1.,6.]:
			spill(Vector3(0,3.52,z),1.01,8.22)
		for side in [-1.,1.]:
			for depth in [-4.,4.]:
				spill(Vector3(4.57*side,2.27,depth),.63,5.63)
		_pendant(0,5.69,4,2.04)
		_pendant(0,5.69,-4,2.04)
		var stable := GRANGE.new(self)
		stable.stalls()
		stable.feed()
		return
	if home:
		fitting("main_street","entry_mat",Vector3(.05,.001,d-.837))
		prop("bench",1.624,0,d-.594,PI)
		prop("+folded_burlap_sack",2.813,0,d-.612,.231,false)
		spill(Vector3(-2.46,2.09,-2.64),.91,5.42)
		spill(Vector3(-2.53,2.07,2.54),.72,5.36)
		spill(Vector3(-2.93,5.31,1.47),.84,5.17)
		_upper_floor()
		_pendant(-2.54,2.82,-1.96,0.71)
		_pendant(1.6,5.86,2.8,0.54)
		fitting("homestead","landscape",Vector3(-4.12,1.56,.076))
		prop("+child_backpack",1.3,3,-1,0.75,false)
		prop("kitchen_counter",-2.7,0,-d+0.74)
		prop("fridge",-0.56,0,-d+0.79)
		prop("stove",-4.44,0,-d+0.78)
		prop("dining_table",-2.54,0,-1.96)
		fitting("main_street","break_room",Vector3(-2.184,.764,-2.111),Basis(Vector3.UP,-.18))
		fitting("main_street","coffee",Vector3(-2.769,.764,-1.789))
		fitting("main_street","coffee",Vector3(-2.977,.44,2.408))
		furniture("sofa_03",Vector3(-4.93,0,2.3),.86,PI/2)
		prop("coffee_table",-2.76,0,2.3)
		box("lime",-3.83,1.42,0,4,2.84,0.15,true)
		_pendant(-1.46,5.88,-2.24,0.58)
		box("lime",0,5.96,0,w*2-0.36,0.14,d*2-0.36)
		prop("bed_double",-2.9,3,-3.5)
		prop("nightstand",-1.32,3,-4.75)
		prop("suitcase",-1.31,3,-3.58,0.27)
		prop("wardrobe",-5.1,3,-1.54,PI/2)
		prop("dresser",1.84,3,-4.75)
		prop("duffel_bag",2.67,3,2.07,0.55)
		_panel(-2.94,4.68,-d+0.2,1.38,0.69)
		box("straw",-2.98,3.009,-1.62,2.65,0.018,1.14)
		for s in [-1,1]:
			box("tar",-2.98+s*1.19,3.024,-1.62,0.058,0.012,1.14)
		prop("bed_single",1.58,3,3.56,PI)
		box("lime",-2.56,4.43,0,6.4,2.86,0.15,true)
		box("lime",3.07,4.43,0,1.66,2.86,0.15,true)
		FRONTAGE.new(self).farm_rooms()
	else:
		_pendant(0,2.81,0,0.58)
		if not has_wash_station():
			_panel(0.13,1.52,-d+0.2,1.18,0.77)
		FRONTAGE.new(self).cabin_rooms()
		if not has_wash_station():
			_legacy_hearth()
		for j in 4:
			box("tar",0,2.7,(j-1.5)*1.49,2*w-0.36,0.17,0.16)

func _legacy_hearth() -> void:
	box("umber",-w+0.92,0.76,-d+0.65,1.48,1.52,1.01,true)
	box("tar",-w+0.92,0.47,-d+1.17,0.95,0.86,0.045)
	box("basalt",-w+0.92,0.043,-d+1.27,1.71,0.085,0.47)
	box("iron",-w+0.92,0.926,-d+1.198,1.128,0.095,0.12)
	for s in [-1,1]:
		box("brick",-w+0.92+s*0.542,0.47,-d+1.206,0.144,0.913,0.163)
		box("iron",-w+0.92+s*0.33,0.195,-d+1.284,0.037,0.243,0.043)
	for i in 5:
		box("tar" if i%2 else "aged",-w+0.927,0.144+i*0.044,-d+1.236,0.573,0.051,0.082,false,Basis(Vector3.UP,0.11*sin(i)))
	box("oak",-w+0.92,1.56,-d+0.65,1.65,0.11,1.26)

func _upper_floor() -> void:
	box("aged",-1.04,2.91,0,9.56,0.18,10.64,true)
	for s in [-1,1]:
		box("aged",4.78,2.91,s*4.01,2.08,0.18,2.62,true)
	var axes := Basis(Vector3.RIGHT,atan2(3,5.4))
	solid("wood",Vector3(4.78,1.5,0)-axes.y*0.08,Vector3(2,0.16,Vector2(3,5.4).length()),axes)
	for j in 18:
		box("oak",4.78,(j+0.5)/6.0-0.085,2.55-j*0.3,2,0.17,0.3)
		box("aged",4.78,(j+0.5)/6.0-0.016,2.703-j*0.3,2.01,0.034,0.058)
		if j%2==0:
			box("aged",3.85,(j+0.5)/6.0+0.39,2.55-j*0.3,0.076,1.05,0.076)
	for x in [3.93,5.62]:
		box("aged",x,1.31,0,0.16,0.27,6.17,false,axes)
	box("oak",3.85,2.39,0,0.105,0.1,6.26,true,axes)
	box("aged",3.68,3.88,0,0.09,0.1,5.42,true)
	for j in 17:
		box("aged",3.68,3.41,-2.62+j*0.32,0.055,0.84,0.055)

func _ruins() -> void:
	var charred := title.begins_with("Burned")
	preload("res://scripts/world/terrain/cove_residence.gd").remains(self,charred)
	var timber := "tar" if charred else "aged"
	box("umber",-w+1,1.51,-d+1,1.02,4.63,0.95,true)
	# Bonded hearth, projecting lintel, flue and exposed courses at the break.
	box("brick",-w+1,0.34,-d+1.58,1.54,0.31,0.61)
	box("tar",-w+1,0.91,-d+1.484,0.76,0.83,0.037)
	box("basalt",-w+1,1.356,-d+1.503,1.19,0.144,0.258)
	for j in 3:
		for i in 4:
			if i+j<5:
				box("umber" if (i+j)%2 else "brick",-w+0.626+0.248*i,3.864+j*0.085,-d+1.377,0.239,0.081,0.216)
	for j in 4:
		box("brick",-w+0.609,3.859,-d+0.61+j*0.213,0.214,0.079,0.206)
	for s in [-1,1]:
		box("stone",s*w,-0.29,0,0.35,0.97,d*2,true)
		if s==1:
			box("stone",0,-0.29,-d,w*2,0.96,0.38,true)
		for i in 6:
			var h := rng.randf_range(0.41,2.78)
			var z := -d+0.35+i
			box(timber,s*w,h/2,z,0.14,h,0.14,true)
			for k in 3:
				var top := Vector3(s*w+0.045*(k-1),h-0.057,z)
				beam(timber,top,top+Vector3(0.023*(k-1),0.074+0.111*absf(sin(k+i*4)),0.02*s),0.032,0.096)
	for i in 16:
		var x := rng.randf_range(-w+1,w-1)
		var z := rng.randf_range(-d+0.1,d-0.34)
		box(timber,x,land(x,z)+0.06,z,2.1,0.14,0.18,false,Basis(Vector3.UP,rng.randf_range(-1.4,1.4)))
	beam(timber,Vector3(-w,2.1,-d+1),Vector3(0,-0.4,d-1),0.23,0.29,true)
	prop("+burned_debris_pile",1,land(1,0),0,0,false)

func _weather() -> void:
	near = true
	for s in [-1,1]:
		for i in 9:
			var z := rng.randf_range(-d,d)
			var x: float = s*(w+.29)
			var spread := rng.randf_range(.29,.72)
			if not town and i%2:
				planting("fern2" if i%3 else "tuft1",x,land(x,z),z,i*2.41,spread)
		var x: float = s*(w+0.32)
		planting("nettle0",x,land(x,d-0.36),d-0.36,s*0.76,0.59)
		for j in (6 if town else 0):
			var length := rng.randf_range(0.16,0.85)
			box("rust",s*(w-0.29-j*0.047),2.63-length/2,d+0.003,0.012+0.016*sin(j*1.41)*sin(j*1.41),length,0.007)
	near = false


func _street() -> void:
	var walk := 2.25
	var count := ceili(w*1.5)
	var width := 2*w/count
	for i in count:
		var x := -w+width*(i+0.5)
		var y := land(x,d+walk/2)
		box("paving",x,y-0.079,d+walk/2,width-0.018,0.29,walk,true)
		box("stone",x,y-0.051,d+walk+0.09,width-0.012,0.26,0.17,true)
	terrain.reserve_plot(Rect2(Vector2(position.x+basis.z.x*(d+walk/2)-walk/2,position.z-w),Vector2(walk+0.18,2*w)))
	# Grass survives in fractured curb joints, around the poles and at the
	# two ends of each slab run. Keep entries and the parking strip clear.
	var weeds := RandomNumberGenerator.new()
	weeds.seed = title.hash()+137
	for side in [-1.,1.]:
		for i in 29:
			var x: float = side*(w-weeds.randf_range(.18,minf(w*.63,2.94)))
			var z := d+2.45+weeds.randf_range(.01,.43)
			if i<5:
				x = side*(w-.009)
				z = d+weeds.randf_range(.17,2.14)
			var stature := weeds.randf_range(.32,1.19)
			var id := "tuft"+str(i%3)
			if i%9==5:
				id = "nettle1"
			planting(id,x,land(x,z)+(.063 if i<5 else 0.),z,i*2.39,stature)
	if title in ["General Store","Cove Diner","Mountain Hotel"]:
		var x := w-0.56
		var z := d+2.76
		tube("aged",Vector3(x,-.75,z),Vector3(x,8.33,z),.15,.104,20)
		solid("wood",Vector3(x,3.79,z),Vector3(.238,9.08,.238))
		for level in [1.04,2.79,7.872]:
			tube("iron",Vector3(x,level,z),Vector3(x,level+.041,z),.155)
		box("tar",x,7.91,z,0.2,0.19,2.42)
		for j in [-1,0,1]:
			fitting("sitework","porcelain",Vector3(x,7.989,z+j*0.91))
			if j:
				beam("iron",Vector3(x,7.33,z),Vector3(x,7.86,z+j*0.82),0.043,0.057)
		if title!="General Store":
			var length := 24.5 if title=="Cove Diner" else 28.0
			var drift := 0.0 if title=="Cove Diner" else -1.0
			for side in [-1,1]:
				var last := Vector3(x,8.17,z+side*0.91)
				for j in range(1,13):
					var t := j/12.0
					var p := Vector3(x+length*t,8.17+0.17*t-3.2*t*(1-t),z+side*0.91+drift*t)
					beam("rubber",last,p,0.032,0.032)
					last = p
	if title in ["Hardware","Barber"]:
		prop("pickup_truck",0,land(0,d+3.57),d+3.57,0.055)
	if title in ["Post Office","Pharmacy"]:
		prop("+torn_refuse_sack",-w+1.72,land(-w+1.72,-d-0.73),-d-0.73,0,false)
		prop("barrel",-w+.79,land(-w+.79,-d-0.57),-d-0.57)

# Farmyard in farmhouse coordinates. Local X follows the road south.
func _farm() -> void:
	var start := transform*Vector3(-14.5,0,-.48)
	var end := transform*Vector3(-14.5,0,27.)
	terrain.wear_lane(Vector2(start.x,start.z),Vector2(end.x,end.z),2.06)
	# Nine contoured ridges at the fence. Tops are pressed down where
	# the rows have been harvested. Leave a bare headland at each end.
	for j in 9:
		var z := 1.5+j*2.1
		var earth := SurfaceTool.new()
		earth.begin(Mesh.PRIMITIVE_TRIANGLES)
		for k in 52:
			var x := -55.44+k*.257
			var broken := .5+.5*sin(j*6.91+k*.49+sin(k*.26)*1.59)
			var height := (.096+.094*broken)*smoothstep(0.,3.4+2.*sin(j),minf(k,51-k))
			var line := z+.09*sin(j*71.+k*.181)
			for i in 7:
				var q := line+(i-3)*(.155+broken*.048)+.035*sin(i*3.1+k*.92)
				earth.set_uv(Vector2(x,q))
				earth.add_vertex(Vector3(x,land(x,q)+height*sin(i*PI/6)+sin(k*7.12+i*1.14)*.019-.029,q))
				if i<6 and k<51:
					for v in [0,7,1,1,7,8]:
						earth.add_index(k*7+i+v)
			if k<2 or k>=50:
				continue
			if k%2==0 and j not in [2,6,7] and broken>.18:
				var strength := .77+.75*broken
				planting("nettle2" if j%2 else "nettle0",x,land(x,line)+height-.047,line,j*2.23+k,strength)
				planting("tuft1",x+.08,land(x,line)+height-.055,line+.116,k*1.3,.79)
			elif broken>.64:
				planting("tuft0",x,land(x,line)+height-.048,line,k,.71)
			for i in 2 if broken>.28 else 1:
				var edge := line+(.61+.29*absf(sin(k*7.76+j)))*(1 if i else -1)
				planting("scree" if k%3 else "tuft0",x,land(x,edge)-.004,edge,k*1.52,.038+.056*broken if k%3 else .62)
		earth.generate_normals()
		earth.generate_tangents()
		emit("earth",earth.commit(),Vector3.ZERO,Vector3.ONE,Basis.IDENTITY)
	var field := transform*Vector3(-48.75,0,9.9)
	terrain.mark_garden(field)
	terrain.reserve_plot(Rect2(field.x-10.1,field.z-7.19,20.2,14.38))
	for i in 2:
		var z := -25.5 if i==0 else 21.0
		for j in 24:
			var x := -54.0+2.81*j
			if i==1 and x>-19 and x< -10:
				continue
			var y := land(x,z)
			box("aged",x,y+0.51,z,0.16,1.38,0.16,true)
			if j==23 or (i==1 and x+2.81> -19 and x+2.81< -10):
				continue
			for height in [0.47,1.01]:
				if rng.randf()<0.14:
					continue
				beam("oak",Vector3(x,y+height,z),Vector3(x+2.81,land(x+2.81,z)+height,z),0.134,0.076,true)
	var y := land(-9,3)
	box("tin",-9,y+0.27,3,2.61,0.53,0.84,true)
	box("glass",-9,y+0.54,3,2.49,0.03,0.73)
	_tractor(-21,4)
	prop("+fertilizer_sacks_split",-11,land(-11,1),1,0,false)

func _tractor(x: float,z: float) -> void:
	terrain.mark_tractor(transform*Vector3(x,0,z))
	var y := land(x,z)
	fitting("fleet","tractor",Vector3(x,y+.017,z))
	solid("metal",Vector3(x,y+0.85,z),Vector3(2.25,1.7,3.49))


func spill(at: Vector3,power: float,reach: float) -> void:
	var light := OmniLight3D.new()
	light.position = at
	light.light_energy = power
	light.omni_range = reach
	light.omni_attenuation = .48
	light.light_specular = 0.
	light.light_color = Color("ffebd1")
	light.distance_fade_enabled = true
	light.distance_fade_begin = 26.
	light.distance_fade_length = 12.
	add_child(light)

func _pendant(x: float,ceiling: float,z: float,drop: float,task := false) -> void:
	var y := ceiling-drop
	tube("rubber",Vector3(x,y+.089,z),Vector3(x,ceiling,z),.011)
	tube("iron",Vector3(x,ceiling-.045,z),Vector3(x,ceiling,z),.073)
	fitting("main_street","pendant",Vector3(x,y,z))
	var light: Light3D
	var booth := title=="Cove Diner" and x>0.
	if booth:
		# The enamel reflector casts down onto the table. A single cone
		# keeps the floor contact without drawing the entire room six times.
		var down := SpotLight3D.new()
		down.rotation.x = -PI/2
		down.spot_angle = 73.
		down.spot_angle_attenuation = .41
		down.spot_range = 3.12
		down.spot_attenuation = .86
		light = down
	else:
		var globe := OmniLight3D.new()
		globe.omni_range = 3.12 if task else (5.4 if barn else 4.48)
		if not town:
			globe.omni_attenuation = .76
		light = globe
	light.position = Vector3(x,y-0.24,z)
	light.light_energy = 1.18 if task else (2.45 if barn else 1.72)
	light.light_color = Color("ffe4ba")
	light.shadow_enabled = not task or booth
	if title=="Cove Diner":
		light.light_size = .087
		light.light_specular = .42
		light.shadow_bias = .019
		light.shadow_normal_bias = .29
		light.shadow_opacity = .75
	if not town:
		# A frosted emitter softens the shade's hard ceiling shadow. Retain
		# cast shadows on furniture and reduce the hot spot in the glazing.
		light.light_specular = 0.
		light.light_size = .16
		light.light_energy = 1.56 if task else (3.4 if barn else 2.24)
		light.shadow_opacity = .62
	light.distance_fade_enabled = true
	light.distance_fade_begin = 28
	light.distance_fade_length = 12
	add_child(light)

func _panel(x: float,y: float,z: float,a: float,b: float) -> void:
	box("tar",x,y,z+0.031,a,b,0.061)
	box("oak",x,y,z+0.071,a-0.096,b-0.096,0.026)
	if not materials.has("forms"):
		var paper := StandardMaterial3D.new()
		paper.albedo_texture = preload("res://assets/terrain/cove/station_print.png")
		paper.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		paper.roughness = 0.86
		materials.forms = paper
	var pin := SphereMesh.new()
	pin.height = 1
	pin.radial_segments = 10
	pin.rings = 4
	for i in 6:
		var px := x+(i%3-1)*a*0.25
		var py := y+(0.5-floorf(i/3.0))*b*0.42+0.021*cos(i*4.3)
		var frame := Basis(Vector3.BACK,rng.randf_range(-0.17,0.17))
		var origin := Vector3(px,py,z+0.091)
		var width := minf(a*0.185,b*0.248)
		var height := b*(0.306+0.048*sin(i*4.0))
		# Crop the table or handwritten fields only. Station identifiers stay at 07.
		var sheet := SurfaceTool.new()
		sheet.begin(Mesh.PRIMITIVE_TRIANGLES)
		for j in 3:
			for side in 2:
				sheet.set_uv(Vector2(0.25*((i*3+1)%4)+0.009+0.23*side,0.065+j*0.084))
				sheet.set_normal(Vector3(0,-0.17 if j==2 else 0,1).normalized())
				sheet.add_vertex(Vector3((side-0.5)*width,(1-j)*height*0.5,0.014 if j==2 and i%2==side else 0))
		for n in [0,1,2,2,1,3,2,3,4,4,3,5]:
			sheet.add_index(n)
		emit("forms",sheet.commit(),origin,Vector3.ONE,frame)
		emit("red" if i%2 else "zinc",pin,origin+frame*Vector3(0,height*0.417,0.006),Vector3.ONE*0.018,frame)

func _shop_details() -> void:
	if title=="Pharmacy":
		_panel(-2.369,2.443,-d+.181,1.457,.821)
		fitting("merchants","script_header",Vector3(.493,2.501,-d+.178))
	elif title=="Cove Diner":
		# Waiting bench, coat hooks and a hat shelf above the chair backs.
		box("oak",1.49,1.765,-d+.25,2.48,.189,.062)
		box("tar",1.49,1.971,-d+.385,2.61,.055,.349)
		for i in 6:
			var x := .463+i*.411
			conduit("zinc",[Vector3(x,1.79,-d+.27),Vector3(x,1.702,-d+.396),Vector3(x,1.762,-d+.437)],.011)
			if i in [0,5]:
				beam("iron",Vector3(x,1.816,-d+.28),Vector3(x,1.957,-d+.531),.028,.037)
		prop("+folded_burlap_sack",.748,1.9985,-d+.401,.028,false)
		prop("+child_backpack",.271,0,-d+.551,.326,false)
		# Broken service light and the former cream/tomato wainscot by the booths.
		for i in 24:
			box("aged",.118+i*.206,.562,-d+.247,.202,1.12,.048)
		box("oak",2.487,1.182,-d+.284,4.945,.094,.101)
		box("red",2.487,1.266,-d+.267,4.945,.06,.064)
		box("enamel",2.487,1.324,-d+.267,4.945,.024,.064)
		box("iron",1.487,2.713,-d+.301,.286,.116,.148)
		box("enamel",1.487,2.705,-d+.407,1.629,.085,.185)
		box("zinc",1.487,2.65,-d+.416,1.535,.025,.16)
	else:
		# Spillover stock sits on a bracketed beam clear of the circulation.
		box("aged",0,2.098,-d+.542,7.994,.067,.64)
		for i in 6:
			var x := (i-2.5)*1.472
			box("iron",x,1.906,-d+.271,.061,.354,.086)
			beam("iron",Vector3(x,1.768,-d+.29),Vector3(x,2.083,-d+.806),.039,.042)
		for x: float in [-3.51,-2.73,.839,1.561]:
			prop("+broken_produce_crate",x,2.1315,-d+.541,.058*x,false)
		prop("+fertilizer_sacks",-1.368,2.1315,-d+.55,.026,false)
		prop("+folded_burlap_sack",-2.077,2.1315,-d+.563,-.14,false)
		prop("+nursery_pot_stack",3.138,2.1315,-d+.543,.082,false)
	for j in 3:
		box("iron",0,2.93,-4+j*0.086,2*w-0.44,0.055,0.056)
	for s in [-1,1]:
		for i in 11:
			box("aged",s*(w-0.237),0.62,-d+0.55+i*0.87,0.057,1.23,0.84)
		box("oak",s*(w-0.21),1.26,0,0.13,0.068,d*2-0.4)
	if title=="Cove Diner":
		prop("+crushed_food_tin",-1.52,0.02,-1.6,0.38,false)
	elif title=="General Store":
		prop("+child_backpack",-1.17,0,1.5,0.38,false)
		prop("+crushed_cans_in_dirt",2.32,0.01,1.02,0.38,false)
	else:
		prop("+discarded_disposable_glove",-1.2,.012,1.34,.68,false)

func _bale(centre: Vector3,loft: bool,index: int) -> void:
	var id := (3 if loft else 0)+index%3
	if not hay_meshes.has(id):
		hay_meshes[id] = preload("res://scripts/world/terrain/cove_hay.gd").build(loft,index%3)
	var turn := (PI if index%2 else 0.0) + (0.029 if loft else 0.042)*sin(index+centre.x)
	emit("hay",hay_meshes[id],centre,Vector3.ONE,Basis(Vector3.UP,turn))

func _shop_sides(h: float) -> void:
	var pipe := CylinderMesh.new()
	pipe.height = 1
	pipe.rings = 0
	pipe.radial_segments = 18
	pipe.top_radius = 0.069
	pipe.bottom_radius = 0.069
	for s in [-1,1]:
		box("stone",s*(w+0.043),0.34,0,0.09,0.48,d*2)
		var toe := Vector3(s*(w+0.11),0.273,-d+0.34)
		emit("zinc",pipe,toe+Vector3.UP*(h-0.273)/2,Vector3(1,h-0.273,1),Basis.IDENTITY)
		var elbow := Basis(Vector3.BACK,s*0.79)
		emit("rust",pipe,toe-elbow.y*0.119,Vector3(1.078,0.321,1.078),elbow)
		emit("iron",pipe,toe-elbow.y*0.269,Vector3(1.14,0.021,1.14),elbow)
		for j in int(h):
			emit("iron",pipe,toe+Vector3.UP*(j+0.307),Vector3(1.13,0.047,1.13),Basis.IDENTITY)
			box("iron",s*(w+0.035),j+0.58,-d+0.34,0.091,0.047,0.196)
		box("stone",s*(w+0.02),h-0.12,0,0.24,0.22,2*d)
		box("rust",s*(w+0.068),1.45,-d+1.08,0.15,0.78,0.53)
		box("iron",s*(w+0.09),0.61,-d+1.09,0.05,1.21,0.062)
