extends Node3D
## One local frame per lot. The finished floor is y=0, w and d are half extents.
const BOUNDS = preload("res://scripts/world/terrain/cove_bounds.gd")
const FRONTAGE := preload("res://scripts/world/terrain/cove_frontage.gd")
const Boards := preload("res://scripts/world/regional/boards.gd")
const PALETTE := {
	"lap_cream":["wood","a0927a"],"lap_red":["wood","8e3f2b"],
	"lap_sage":["wood","617665"],"lap_aged":["wood","705848"],
	"floor_oak":["wood","805f44"],
	"farm_sage":["metal_painted","779073"],"farm_iron":["steel","514f49"],
	"farm_rust":["rust","ae7958"],"farm_rubber":["rubber","3d3b36"],
	"farm_tin":["stainless","99958b"],"farm_dust":["plastic","e6cea3"],
	"zinc":["steel","a4aaab"],"oxide":["metal_painted","913d28"],"enamel":["metal_painted","d9d6bf"],
	"slate":["metal_painted","44575b"],"duck":["fabric","d2c3a2"],"linen":["fabric","eee6d3"],
	"stripe":["fabric","9e4836"],"board":["wood","d5b385"],"basalt":["concrete","66655e"],
	"bark":["wood","533922"],"lichen":["soil","656438"],"hay":["hay","ffffff"],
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
	ruin = title.ends_with("Homestead")
	town = title in ["General Store","Post Office","Cove Diner","Hardware","Mountain Hotel",
		"Sheriff","Barber","Pharmacy","Valley Bank","Chapel"]
	barn = title == "Hay Barn"
	home = title == "Farmhouse"
	rotation.y = site[3]*PI/2
	position = Vector3(site[1],0,site[2])
	var highest := -INF
	for i in range(-ceili(w),ceili(w)+1):
		for j in range(-ceili(d),ceili(d)+1):
			highest = maxf(highest,land(i,j))
	position.y = highest + (0.24 if home else 0.10)
	_regrow()
	if ruin:
		_ruins()
	else:
		box("stone",0,-1.07,0,w*2,1.9,d*2,true)
		var deck := "oak" if published_cabin() else "floor_oak"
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
		_barn_front()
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
		if mesh.get_aabb().get_longest_axis_size()>3.7 or mesh.resource_name in ["arc","roll","trestle","infeed"]:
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
			terrain.add_regrowth(Vector2(p.x,p.z),6 if sapling else (1 if i%3 else 2),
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
	if not materials.has(key) and (key.begins_with("lap_") or key=="floor_oak"):
		var floorboards := key=="floor_oak"
		materials[key] = Boards.make(Boards.FLOOR if floorboards else Boards.COVE_LAP,
			PALETTE[key][1],"b08963" if floorboards else "745237",true)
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
			mat.albedo_color.a = 0.20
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

func solid(tag: String, at: Vector3, size: Vector3, axes := Basis.IDENTITY) -> void:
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
func prop(id: String,x: float,y: float,z: float,turn := 0.0,block := true) -> void:
	var path := "res://assets/"+("realism_props/" if id.begins_with("+") else "props/")+id.trim_prefix("+")+".glb"
	# Preserve the old collision and pivot without instantiating the legacy
	# scenes on every load. tools/maps/woodlands/bounds.gd checks the bake.
	var bounds: AABB = BOUNDS.ENVELOPES[path]
	var library = fittings("valley_props")
	var parts: Array
	if id in library.VEHICLES:
		parts = library.vehicle_parts(id,path)
	else:
		parts = [library.fit(id.trim_prefix("+"),bounds)]
	var axes := Basis(Vector3.UP,turn)
	var centre := Vector3(x,y+bounds.size.y/2,z)
	var placement := Transform3D(axes,centre-axes*bounds.get_center())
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
	var hotel := title=="Mountain Hotel"
	var upper := title in ["General Store","Valley Bank","Pharmacy","Mountain Hotel","Sheriff"]
	var h := 9.7 if hotel else (6.7 if upper else rng.randf_range(3.75,4.5))
	var wall := "brick" if title in ["General Store","Sheriff","Hardware","Mountain Hotel"] else ("stone" if title in ["Valley Bank","Cove Diner"] else "umber")
	var trim := "green" if title in ["General Store","Pharmacy","Sheriff"] else ("red" if title in ["Post Office","Cove Diner","Barber"] else "tar")
	var shop := FRONTAGE.new(self)
	box(wall,0,h/2,-d+0.11,2*w,h,0.22,true)
	for s in [-1,1]:
		if opened and (s==1 if title=="Cove Diner" else s==-1):
			shop.shop_side(s,wall,h)
		else:
			box(wall,s*(w-0.11),h/2,0,0.22,h,2*d-0.44,true)
		box(wall,s*(w-0.38),1.42,d-0.11,0.76,2.84,0.22,true)
		box("stone",s*(w-0.38),0.36,d,0.82,0.72,0.34)
		box("stone",s*(w-0.38),2.71,d,0.84,0.19,0.39)
		if opened:
			shop.display(s,trim)
		else:
			var span := w-1.56
			var x: float = s*(0.8+span/2)
			box(trim,x,0.35,d-0.1,span,0.7,0.2,true)
			_window(x,1.6,d,span,1.8,true,trim)
			box(trim,s*0.76,1.26,d,0.13,2.52,0.3,true)
		box("iron",s*(w-0.37),1.43,d+0.17,0.085,2.86,0.08)
		box("rust",s*(w-0.37),0.32,d+0.19,0.11,0.64,0.11)
		for j in range(1,5):
			box("stone",s*(w-0.38),j*0.51,d+0.015,0.79,0.063,0.27)
	if not opened:
		_board_door()
	if hotel:
		box(wall,0,4.63,d-0.12,2*w,4.26,0.24,true)
		box(wall,-w*0.5,8.23,d-0.12,w,2.94,0.24)
		for i in 11:
			var rise := rng.randf_range(0.17,0.72)+(10-i)*0.132
			box(wall,(i+0.5)*w/11,6.76+rise/2,d-0.12,w/11,rise,0.24)
	else:
		box(wall,0,(h+2.5)/2,d-0.12,2*w,h-2.5,0.24,true)
	_shop_sides(h)
	shop.receiving(h)
	shop.street(h)
	box(trim,0,3.17,d+0.08,w*2-0.42,0.85,0.19)
	for y in ([2.73,3.61] if hotel else [2.73,3.61,h+0.08]):
		box("stone",0,y,d+0.12,w*2+0.14,0.12,0.44)
	lettering(title,3.16,d+0.185,minf(w*1.65,title.length()*0.54))
	if upper:
		for level in (2 if hotel else 1):
			for j in 4:
				if hotel and level == 1 and j>1:
					continue
				_window((j-1.5)*w*0.48,5.12+level*3,d+0.05,1.27,1.96,true,"cream")
		for j in int((w if hotel else 2*w)/0.44):
			box("stone",-w+0.22+j*0.44,h-0.21,d+0.08,0.22,0.31,0.27)
	if hotel:
		box("tar",-w/2,h-0.29,0,w,0.18,2*d)
		box("stone",-w/2,h+0.08,d+0.12,w,0.12,0.44)
		for i in 8:
			box("aged",0.3+i*0.77,h-1.4,rng.randf_range(-1.0,1.0),0.19,0.25,d*1.5,false,Basis(Vector3.RIGHT,rng.randf_range(-0.5,0.5)))
		box("tin",w*0.55,h-1.9,0,w-1,0.13,d*1.6,false,Basis(Vector3.FORWARD,0.47))
	else:
		box("tar",0,h-0.15,0,2*w,0.18,2*d)
		box("brick",-w+1,h+0.52,-d+1,0.8,1.18,0.8)
		box("stone",-w+1,h+1.12,-d+1,0.93,0.12,0.93)
	if upper:
		box("lime",0,3.24,0,2*w-0.44,0.2,2*d-0.5)
	if title in ["Barber","Hardware"]:
		var count := int((w-0.65)*5)
		var stripe := (w-0.65)*2/count
		for i in count:
			if title=="Hardware" and i in [3,4,6]:
				continue
			var tone := "cream" if i%3==0 else trim
			var x := (i-(count-1)*0.5)*stripe
			box(tone,x,2.56,d+0.78,stripe,0.045,1.61,false,Basis(Vector3.RIGHT,0.21))
			box(tone,x,2.30,d+1.56,stripe,0.19,0.042)
		for s in [-1,1]:
			beam("iron",Vector3(s*(w-0.69),1.86,d),Vector3(s*(w-0.69),2.38,d+1.56),0.045,0.045)
	if title=="Pharmacy":
		box("green",w-0.5,3.8,d+0.84,0.15,1.45,1.45)
		for s in [-1,1]:
			box("cream",w-0.5+s*0.09,3.8,d+0.84,0.04,1,0.33)
			box("cream",w-0.5+s*0.09,3.8,d+0.84,0.05,0.33,1)
	if title in ["Sheriff","Post Office"]:
		box("cream",0,1.48,d+0.195,0.88,0.52,0.025)
		box("red",0,1.48,d+0.216,0.85,0.46,0.02)
		lettering("HELIX\nEVACUATE",1.48,d+0.234,0.44)

func _window(x: float,y: float,z: float,a: float,b: float,boards: bool,trim: String) -> void:
	var through := opened and y<2
	box("pane" if through else "glass",x,y,z-0.024 if through else z+0.016,a,b,0.028)
	for s in [-1,1]:
		box(trim,x+s*(a/2-0.035),y,z+0.055,0.08,b,0.11)
		box(trim,x,y+s*b/2,z+0.055,a+0.1,0.095,0.14)
		# Glazing stops sit inboard of the sash. The upper flashing throws
		# water clear of the head. Keep boarded windows clear of the drip.
		box("tar",x+s*(a/2-0.083),y,z+0.042,0.023,b-0.082,0.036)
		box("tar",x,y+s*(b/2-0.054),z+0.046,a-0.154,0.021,0.036)
		box(trim,x+s*(a/2-0.031),y,z+0.116,0.045,b,0.018)
	box("tin",x,y+b/2+0.059,z+0.093,a+0.212,0.026,0.229,false,Basis(Vector3.RIGHT,0.127))
	box("tin",x,y-b/2-0.047,z+0.114,a+0.194,0.022,0.211,false,Basis(Vector3.RIGHT,0.093))
	box("stone",x,y-b/2-0.08,z+0.075,a+0.19,0.08,0.26)
	box(trim,x,y,z+0.068,0.052,b,0.053)
	box(trim,x,y+b*0.22,z+0.067,a,0.053,0.054)
	if boards:
		for i in 3:
			var angle := rng.randf_range(-0.18,0.18)
			box("aged" if i%2 else "oak",x,y+(i-1)*0.32,z+0.135+i*0.036,a+0.2,0.19,0.035,false,Basis(Vector3.BACK,angle))
			for s in [-1,1]:
				var end: float = s*(a/2-0.05)
				box("iron",x+end,y+(i-1)*0.32+end*tan(angle),z+0.157+i*0.036,0.022,0.022,0.011)
	if through:
		solid("glass",Vector3(x,y,z-0.024),Vector3(a,b,0.05))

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
	box(paint,0,h/2,-d+0.09,2*w,h,0.18,true)
	for s in [-1,1]:
		box(paint,s*(w-0.09),h/2,0,0.18,h,2*d-0.36,true)
		if opened and not barn:
			var centre: float = s*(w+gap)/2
			box(paint,centre,0.4275,d-0.09,w-gap,0.855,0.18,true)
			box(paint,centre,(h+2.165)/2,d-0.09,w-gap,h-2.165,0.18,true)
			for bounds in [[gap,w*0.57-0.63],[w*0.57+0.63,w]]:
				box(paint,s*(bounds[0]+bounds[1])/2,1.51,d-0.09,bounds[1]-bounds[0],1.31,0.18,true)
		else:
			box(paint,s*(w+gap)/2,h/2,d-0.09,w-gap,h,0.18,true)
		for end in [-1,1]:
			box("cream" if barn else "tar",s*(w-0.07),h/2,end*(d-0.04),0.21,h,0.22)
		if barn or garage:
			for i in int(d*4):
				box("tar" if i%7==0 else paint,s*(w+0.018),h/2,-d+0.25+i*0.5,0.045,h,0.06)
			for i in int((w-gap)*3):
				box("aged" if i%6==0 else paint,s*(gap+0.16+i/3.0),h/2,d+0.018,0.053,h,0.052)
		else:
			for i in int(h/0.215):
				var y := 0.11+i*0.215
				box(paint,s*(w+0.012),y,0,0.029,0.216,2*d,false,Basis(Vector3.BACK,s*0.083))
				if not opened or y<0.85 or y>2.17:
					box(paint,s*(w+gap)/2,y,d+0.008,w-gap,0.216,0.023,false,Basis(Vector3.RIGHT,-0.094))
				if s==1:
					box(paint,0,y,-d-0.011,w*2,0.216,0.024,false,Basis(Vector3.RIGHT,0.09))
			if w>3:
				_window(s*w*0.57,1.51,d+0.04,1.26,1.31,not opened,"cream")
				if tall:
					_window(s*w*0.57,4.47,d+0.04,1.22,1.4,not opened,"tar")
		for i in range(1,int(d/1.6)+1):
			var z := -d+i*2*d/(int(d/1.6)+1)
			var y := h-1.04 if barn else 1.6
			if i%2==1:
				box("tar",s*(w+0.056),y,z,0.106,1.45,1.09)
				box("glass",s*(w+0.114),y,z,0.035,1.27,0.92)
				box("cream",s*(w+0.15),y,z,0.065,1.31,0.048)
				box("cream",s*(w+0.15),y,z,0.065,0.05,0.94)
	box(paint,0,(h+lintel)/2,d-0.09,2*gap,h-lintel,0.18,true)
	if garage or barn:
		box("iron",0,lintel+0.2,d+0.14,minf(9,w*2),0.14,0.18)
		for s in [-1,1]:
			var x: float = s*(3.12 if barn else 1.01)
			box("red" if barn else "aged",x,lintel/2,d+0.13,2.02,lintel,0.14,true)
			for end in [-1,1]:
				box("cream",x+end*0.95,lintel/2,d+0.24,0.11,lintel,0.09)
				beam("cream",Vector3(x-0.95,lintel/2+end*(lintel/2-0.12),d+0.3),Vector3(x+0.95,lintel/2-end*(lintel/2-0.12),d+0.3),0.12,0.07)
				box("iron",x+end*0.75,lintel,d+0.26,0.1,0.52,0.064)
			box("iron",x-s*0.8,1.14,d+0.34,0.047,0.32,0.09)
			for t in [-1,1]:
				box("iron",x-s*0.8,1.14+t*0.142,d+0.282,0.056,0.042,0.176)
				box("iron",x+t*0.75,lintel+0.21,d+0.261,0.196,0.158,0.083)
				box("zinc",x+t*0.75,lintel+0.21,d+0.309,0.056,0.052,0.028)
	elif not opened:
		_board_door()
	_roof(h,pitch,paint)
	if garage or barn or chapel:
		FRONTAGE.new(self).outbuilding(garage)
	if chapel:
		box("cream",0,7.13,d-1.26,2.42,4.18,2.42)
		box("tar",0,8.21,d,1.33,1.4,0.12)
		for i in 7:
			box("sage",0,7.6+i*0.19,d+0.08,1.34,0.08,0.14)
		var spire := CylinderMesh.new()
		spire.radial_segments = 4
		spire.bottom_radius = 2
		spire.top_radius = 0.04
		emit("tin",spire,Vector3(0,11,d-1.26),Vector3(1,1.86,1),Basis(Vector3.UP,PI/4))
		box("cream",0,13.2,d-1.26,0.12,1.36,0.12)
		box("cream",0,13.41,d-1.26,0.82,0.12,0.12)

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
	if town:
		_shop_details()
		FRONTAGE.new(self).counter()
		box("aged",-2.23,0.48,-0.76,1.02,0.96,4.5,true)
		box("oak",-2.23,1,-0.76,1.15,0.09,4.64)
		for i in 6:
			box("tar",-1.706,0.47,-2.59+i*0.73,0.04,0.84,0.055)
			if i<5:
				box("oak",-1.713,0.467,-2.225+i*0.73,0.036,0.688,0.614)
		for y in [0.113,0.826]:
			box("tar",-1.692,y,-0.76,0.063,0.093,4.474)
		box("zinc",-1.655,1.003,-0.76,0.028,0.034,4.62)
		prop("cash_register",-2.18,1.045,0.96,PI/2,false)
		prop("+chipped_ceramic_mug",-2.12,1.045,0.29,0,false)
		prop("+papers_caught_against_obstacles",0.6,0.01,2,0,false)
		if title=="Cove Diner":
			for z in [-2.6,0,2.6]:
				prop("diner_booth",3.5,0,z,-PI/2)
			prop("+coffee_maker",-2.22,1.045,-2.01,PI/2,false)
			prop("stove",-4.57,0,-2,PI/2)
			prop("fridge",-4.57,0,-3.37,PI/2)
		else:
			for z in [-2.4,0,2.4]:
				prop("store_shelf",w-0.79,0,z,-PI/2)
			for x in [-2.8,0,2.8]:
				prop("med_cabinet" if title=="Pharmacy" else "store_shelf",x,0,-d+0.78)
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
		_barn_details()
		for j in 5:
			var z := -8+j*4
			box("aged",0,5.73,z,w*2,0.3,0.23)
			for s in [-1,1]:
				box("oak",s*3.23,2.86,z,0.24,5.72,0.24,true)
				box("iron",s*3.23,0.134,z,0.272,0.268,0.273)
				box("iron",s*3.23,4.236,z,0.283,0.174,0.277)
				beam("oak",Vector3(s*3.23,4.2,z),Vector3(s*1.76,5.63,z),0.19,0.17)
				beam("aged",Vector3(s*w,5.72,z),Vector3(0,9.64,z),0.2,0.19)
				for k in 4:
					box("aged",s*5.27,0.29+k*0.29,z,4.04,0.19,0.11)
				solid("wood",Vector3(s*5.27,0.71,z),Vector3(4.04,1.42,0.11))
		box("oak",-5.24,3,0,4.13,0.24,d*2-0.4,true)
		for j in 14:
			var bale := -rng.randf_range(4,6.4)
			_bale(Vector3(bale,3.471,-8+j*1.19),true,j)
		for s in [-1,1]:
			box("oak",-3.02,1.79,5+s*0.29,0.086,3.58,0.09)
		for j in 12:
			box("aged",-3.02,0.2+j*0.29,5,0.08,0.06,0.59)
		prop("+fertilizer_sacks",4.5,0,6)
		prop("barrel",-4.4,0,6)
		prop("crate",2.1,0,-7)
		return
	if home:
		_upper_floor()
		_pendant(-2.54,2.82,-1.96,0.71)
		_pendant(1.6,5.86,2.8,0.54)
		_panel(-3.32,1.56,0.089,1.43,0.84)
		prop("+child_backpack",1.3,3,-1,0.75,false)
		prop("kitchen_counter",-2.7,0,-d+0.74)
		prop("fridge",-0.56,0,-d+0.79)
		prop("stove",-4.44,0,-d+0.78)
		prop("dining_table",-2.54,0,-1.96)
		prop("sofa",-4.56,0,2.3,PI/2)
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
	var cushion := SphereMesh.new()
	cushion.radial_segments = 8
	cushion.rings = 3
	cushion.height = 1.0
	cushion.is_hemisphere = true
	# Moss follows the wet footing and breaks into smaller lobes at the edge.
	for s in [-1,1]:
		for i in 9:
			var z := rng.randf_range(-d,d)
			var x: float = s*(w+0.07)
			var spread := rng.randf_range(0.28,0.69)
			var foot := Vector3(x,land(x,z)-0.035,z)
			emit("moss",cushion,foot,Vector3(spread,0.121,0.57+0.15*sin(i)),Basis(Vector3.UP,i*2.41))
			emit("lichen",cushion,foot+Vector3(spread*0.34*s,-0.011,0.15),Vector3(spread*0.59,0.088,0.366),Basis.IDENTITY)
		var x: float = s*(w+0.32)
		prop("+foundation_broadleaf_weeds",x,land(x,d-0.36),d-0.36,s*0.76,false)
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
		box("stone",x,y-0.079,d+walk/2,width-0.018,0.29,walk,true)
		box("stone",x,y-0.051,d+walk+0.09,width-0.012,0.26,0.17,true)
	terrain.reserve_plot(Rect2(Vector2(position.x+basis.z.x*(d+walk/2)-walk/2,position.z-w),Vector2(walk+0.18,2*w)))
	prop("+weeds_through_pavement",w-0.33,land(w-0.33,d+1)+0.065,d+1,0,false)
	if title in ["General Store","Cove Diner","Mountain Hotel"]:
		var x := w-0.56
		var z := d+2.76
		box("aged",x,3.79,z,0.23,9.08,0.23,true)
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
	if title=="Chapel":
		for j in 6:
			var x := 6.67+(j%2)*2.02
			var z := -4.0+floorf(j/2.0)*3
			box("stone",x,land(x,z)+0.36,z,0.63,0.92,0.17,true,Basis(Vector3.BACK,j*0.037))
	if title in ["Post Office","Pharmacy"]:
		prop("+torn_refuse_sack",-w+1.72,land(-w+1.72,-d-0.73),-d-0.73,0,false)
		prop("barrel",-w+.79,land(-w+.79,-d-0.57),-d-0.57)

# Farmyard in farmhouse coordinates. Local X follows the road south.
func _farm() -> void:
	for j in 27:
		var z := 26.5-j
		var slope := atan2(land(-14.5,z-0.5)-land(-14.5,z+0.5),1)
		box("grit",-14.5,land(-14.5,z)-0.062,z,4.12,0.16,1.02,false,Basis(Vector3.RIGHT,slope))
	for j in 9:
		var z := 1.5+j*2.1
		for k in 8:
			var x := -43.0-k*1.74
			box("earth",x,land(x,z)-0.075,z,1.77,0.27,0.62,false,Basis(Vector3.BACK,rng.randf_range(-0.025,0.025)))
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
	var y := land(x,z)
	var wheel := CylinderMesh.new()
	wheel.radial_segments = 24
	wheel.rings = 1
	wheel.top_radius = 1
	wheel.bottom_radius = 1
	wheel.height = 1
	for s in [-1,1]:
		for j in 2:
			var r := 0.78 if j==0 else 0.46
			var at := Vector3(x+s*0.94,y+r,z-1+j*2.22)
			for k in 2:
				var radius := r if k==0 else r*0.61
				emit("farm_rubber" if k==0 else "farm_rust",wheel,at,Vector3(radius,0.39+k*0.046,radius),Basis(Vector3.BACK,PI/2))
			for n in 20:
				var axes := Basis(Vector3.RIGHT,n*TAU/20)
				emit("farm_rubber",cube,at+axes.y*r,Vector3(0.39,0.062,0.094),axes)
		box("farm_rust",x+s*0.91,y+1.72,z-1,0.53,0.08,1.18)
		box("farm_sage",x+s*0.69,y+1.37,z-1,0.08,0.72,1.16)
	box("farm_iron",x,y+0.65,z,1.34,0.4,3.44)
	box("farm_sage",x,y+1.29,z+0.76,1.04,0.94,1.98)
	box("farm_iron",x,y+1.28,z+1.76,0.87,0.72,0.08)
	for i in 11:
		box("farm_rust",x-0.38+i*0.076,y+1.28,z+1.81,0.033,0.7,0.04)
	box("farm_rust",x+0.36,y+2.19,z+0.75,0.11,1.04,0.11)
	box("farm_rubber",x,y+1.13,z-0.94,0.61,0.19,0.64)
	box("farm_rubber",x,y+1.43,z-1.27,0.61,0.57,0.14)
	beam("farm_iron",Vector3(x,y+1.31,z-0.04),Vector3(x,y+1.79,z-0.47),0.055,0.055)
	var steering := TorusMesh.new()
	steering.inner_radius = 0.20
	steering.outer_radius = 0.23
	steering.rings = 20
	steering.ring_segments = 6
	emit("farm_rubber",steering,Vector3(x,y+1.79,z-0.47),Vector3.ONE,Basis(Vector3.RIGHT,-0.75))
	box("farm_iron",x,y+1.79,z-0.47,0.44,0.027,0.032)
	for s in [-1,1]:
		box("farm_iron",x+s*0.59,y+1.55,z+1.63,0.18,0.19,0.25)
		box("farm_dust",x+s*0.59,y+1.55,z+1.76,0.15,0.15,0.025)
		for i in 12:
			box("farm_iron",x+s*0.529,y+1.3,z+0.47+i*0.064,0.027,0.46,0.024,false,Basis(Vector3.RIGHT,0.15))
		for j in 2:
			var r := 0.78 if j==0 else 0.46
			emit("farm_iron",wheel,Vector3(x+s*1.16,y+r,z-1+j*2.22),Vector3(0.13,0.12,0.13),Basis(Vector3.BACK,PI/2))
			for i in 6:
				var a := TAU*i/6
				box("farm_tin",x+s*1.173,y+r+sin(a)*0.17,z-1+j*2.22+cos(a)*0.17,0.041,0.045,0.044)
		box("farm_iron",x+s*0.72,y+0.64,z-0.02,0.37,0.065,0.48)
	box("farm_rust",x,y+0.64,z+1.85,1.63,0.17,0.16)
	solid("metal",Vector3(x,y+0.85,z),Vector3(2.25,1.7,3.49))


func _pendant(x: float,ceiling: float,z: float,drop: float,task := false) -> void:
	var y := ceiling-drop
	box("rubber",x,y+drop/2,z,0.019,drop,0.019)
	box("iron",x,ceiling-0.027,z,0.17,0.055,0.17)
	var shade := CylinderMesh.new()
	shade.radial_segments = 24
	shade.top_radius = 0.068
	shade.bottom_radius = 0.235
	shade.height = 0.16
	emit("green",shade,Vector3(x,y,z),Vector3.ONE,Basis.IDENTITY)
	var lens := CylinderMesh.new()
	lens.radial_segments = 30
	lens.rings = 0
	lens.bottom_radius = 0.168
	lens.top_radius = 0.192
	lens.height = 0.036
	emit("bulb",lens,Vector3(x,y-0.091,z),Vector3.ONE,Basis.IDENTITY)
	var lip := TorusMesh.new()
	lip.inner_radius = 0.22
	lip.outer_radius = 0.239
	lip.rings = 30
	lip.ring_segments = 6
	emit("iron",lip,Vector3(x,y-0.077,z),Vector3.ONE,Basis.IDENTITY)
	box("iron",x,y+0.111,z,0.088,0.087,0.091)
	var light := OmniLight3D.new()
	light.position = Vector3(x,y-0.24,z)
	light.omni_range = 3.12 if task else (5.4 if barn else 4.48)
	light.light_energy = 1.18 if task else (2.45 if barn else 1.72)
	light.light_color = Color("ffcf98")
	light.shadow_enabled = not task
	if has_wash_station():
		# A frosted emitter softens the shade's hard ceiling shadow. Retain
		# cast shadows on furniture and reduce the hot spot in the glazing.
		light.light_specular = 0.
		light.light_size = .16
		light.light_energy = 1.41 if task else 2.16
		light.omni_attenuation = .76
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
	_pendant(-1.84,3.14,0,0.68)
	_pendant(1.34,3.14,-2,0.58)
	if title=="Pharmacy":
		_panel(-1.46,2.35,-d+0.236,1.64,0.88)
		box("green",1.49,2.41,-d+0.29,3.36,0.65,0.11)
		lettering("PRESCRIPTIONS",2.41,-d+0.359,2.78,1.49)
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
		box("iron",1.487,2.549,-d+.301,.286,.116,.148)
		box("enamel",1.487,2.541,-d+.407,1.629,.085,.185)
		box("zinc",1.487,2.486,-d+.416,1.535,.025,.16)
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
	var turn := (PI if index%2 else 0.0) + (0.007 if loft else 0.051)*sin(index+centre.x)
	emit("hay",hay_meshes[id],centre,Vector3.ONE,Basis(Vector3.UP,turn))

func _barn_details() -> void:
	_pendant(0,5.69,4,2.04)
	_pendant(0,5.69,-4,2.04)
	for s in [-1,1]:
		for i in 19:
			box("aged",s*(w-0.21),2.78,i-9,0.12,5.56,0.083)
		for j in 3:
			box("oak",s*(w-0.31),1.55+j*1.72,0,0.14,0.17,d*2-0.4)
		for i in 3:
			var z := -6+i*4
			_bale(Vector3(s*5.57,0.351,z),false,i+(3 if s<0 else 0))
	prop("+mooring_rope_coil",2.42,0,5,0,false)
	prop("+watering_can",4.36,0,1.1,0,false)
	prop("+industrial_workbench",0,0,-8.42)
	prop("+stepladder",-1.96,0,-5.32,0.45)
	prop("+folded_burlap_sack",2.35,0,1.1,0,false)

func _barn_front() -> void:
	for s in [-1,1]:
		for i in 7:
			box("aged" if i%3==1 else "red",s*(0.3+i*0.57),6.53,d+0.027,0.055,3.45-i*0.29,0.085)
		beam("cream",Vector3(s*6.87,5.87,d+0.11),Vector3(s*1.77,4.61,d+0.11),0.14,0.097)
	box("cream",0,5.83,d+0.09,w*2,0.14,0.13)
	box("cream",0,6.93,d+0.146,2.37,1.94,0.15)
	box("tar",0,6.93,d+0.233,2.13,1.7,0.04)
	for i in 9:
		box("aged",0,6.2+i*0.18,d+0.295,2.11,0.116,0.11,false,Basis(Vector3.RIGHT,0.22))
	box("rust",0,4.67,d+0.41,8.59,0.09,0.92,false,Basis(Vector3.RIGHT,0.24))
	for s in [-1,1]:
		beam("iron",Vector3(s*3.65,4.38,d+0.09),Vector3(s*3.65,4.56,d+0.77),0.08,0.06)
		for j in 5:
			box("aged",s*(2.24+j*0.44),1.94,d+0.213,0.037,3.83,0.036)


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
		if title=="General Store" and s==1:
			_mural(s,"COVE FEED",4.32,0.96)
			_mural(s,"GRAIN   •   SEED",3.19,0.55)
			for y in [2.63,5.12]:
				box("dust",s*(w+0.02),y,0,0.044,0.075,6.24)
		elif h>5:
			for j in 3:
				var z := (j-1)*2.47
				box("glass",s*(w+0.013),4.96,z,0.038,1.61,1.04)
				box("stone",s*(w+0.067),4.12,z,0.19,0.123,1.27)
				for k in 4:
					box("aged" if k%2 else "tar",s*(w+0.063),4.41+k*0.36,z,0.054,0.22,1.19,false,Basis(Vector3.RIGHT,rng.randf_range(-0.09,0.09)))

func _mural(side: int,words: String,y: float,size: float) -> void:
	var letters := TextMesh.new()
	letters.text = words
	letters.font_size = 64
	letters.pixel_size = size/64
	letters.depth = 0.008
	letters.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	letters.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	emit("dust",letters,Vector3(side*(w+0.014),y,0),Vector3.ONE,Basis(Vector3.UP,side*PI/2))
