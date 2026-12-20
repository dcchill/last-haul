extends RefCounted
## Structural walls and their path cutouts come from the terrain bake.
const Records := preload("res://scripts/world/badlands/records.gd")
const Architecture := preload("res://scripts/world/badlands/architecture.gd")
const Wayfinding := preload("res://scripts/world/badlands/wayfinding.gd")
const COLORS := ["metal_olive","siding_green","metal_red","rust","metal_yellow","metal_blue",
	"metal_blue","metal_red","paint_orange","metal_black","metal_white","medical_red","warning_yellow","siding_white"]
var zone: Zone
var root: Node3D
var shapes := {}
var seen := {}

func place(host: Zone, plan: Dictionary) -> void:
	zone = host
	root = Node3D.new()
	root.name = "Districts"
	zone.add_child(root)
	for site in plan.sites:
		zone.poi(site[0],Vector2(site[1],site[3]))
	var rooms := preload("res://scripts/world/badlands/interiors.gd").new()
	for index in plan.units.size():
		var row: Array = plan.units[index]
		_building(row,plan.sites[int(row[0])],plan.rooms[index])
		rooms.place(root,row,plan.rooms[index])
	Architecture.new().place(zone,plan)
	for i in plan.cover.size():
		_landmark(plan.cover[i],i)
	for stop in plan.stops:
		var p := _point(stop)
		var kit: Array = Records.STOPS[stop[0]]
		zone.container(root,kit[0],p,15.0,stop[0],kit[1])
		var gear := zone.place(root,kit[2],p+Vector3(1.3,0,-.2),-7.0)
		zone.roadside_gear.append(gear)
		if stop[0] in plan.get("staging",{}):
			var scene := preload("res://scripts/world/badlands/street.gd").roadside(root,p,plan.staging[stop[0]],plan.stops.find(stop))
			zone.roadside_gear.append(scene)
			for item: Array in plan.staging[stop[0]].slice(5):
				zone.roadside_gear.append(zone.place(root,item[0],p+Vector3(item[1],0,item[2]),item[5]))
	_utilities(plan.sites)
	_helipad(_point(plan.sites[0])+Vector3(149,0,89))
	_cordon(plan.markers)
	_verges(plan.verges)
	root.get_tree().physics_frame.connect(Wayfinding.place.bind(root,plan.sites),CONNECT_ONE_SHOT)
	preload("res://scripts/world/badlands/encounters.gd").new().place(zone,plan)

static func _seat_gear(gear: Node3D) -> void:
	var at := gear.global_position
	var ray := PhysicsRayQueryParameters3D.create(at+Vector3.UP,at+Vector3.DOWN*2,1)
	for child in gear.get_children():
		if child is StaticBody3D:
			ray.exclude = [child.get_rid()]
	var hit := gear.get_world_3d().direct_space_state.intersect_ray(ray)
	if not hit.is_empty() and absf(hit.position.y-at.y)<.65:
		gear.global_position = hit.position
		gear.basis = Basis(Quaternion(Vector3.UP,hit.normal))*gear.basis

func _point(row: Array) -> Vector3:
	return Vector3(row[0],row[1],row[2]) if row.size()==3 else Vector3(row[1],row[2],row[3])

func _view(kit: MeshKit, xf: Transform3D, title: String, reach: float, solid := false) -> MeshInstance3D:
	var node := kit.build_instance()
	node.name = title
	node.transform = xf
	node.visibility_range_end = reach
	node.visibility_range_end_margin = 35
	root.add_child(node)
	if solid:
		node.create_trimesh_collision()
		node.get_child(0).set_meta("surface","metal")
	return node

func _label(parent: Node3D, at: Vector3, words: String, size: float) -> void:
	var label := Label3D.new()
	label.position = at
	label.text = words
	label.font_size = 72
	label.pixel_size = size/72
	label.modulate = Color("eee4c8")
	label.outline_size = 3
	label.visibility_range_end = 190
	label.double_sided = false
	parent.add_child(label)

func _building(row: Array, site: Array, room: Dictionary) -> void:
	var i := int(row[0])
	var role := str(row[1])
	var pos := Vector3(row[2],row[3],row[4])
	var w := float(row[5])
	var d := float(row[6])
	var h := float(row[7])
	var a := float(row[8])
	var open := bool(row[9])
	var xf := Transform3D(Basis(Vector3.UP,-deg_to_rad(a)),pos)
	var accent: String = COLORS[i]
	var bounds := Zone.flat_rect(xf,Rect2(-w*.5,-d*.5,w,d))
	zone.bld(role,bounds)
	var mk := MeshKit.new()
	var hangar := role in ["Hangar","Maintenance"]
	var civic := i==1 or i==2
	var primary := open and not seen.has(i)
	var gap := minf(w*.64,29 if hangar else (8 if h>=8 else 3.6))
	var door_h := h*.76 if hangar else minf(h-.35,4.5 if h>=8 else 2.95)
	var home := role in ["Home","Cottage","Duplex","Trailer"]
	if home:
		gap = 1.55
		door_h = 2.16
	var lip := .2 if open else -.17
	# Folding doors are raised at both ends. Add a deep header and returning
	# jambs, retaining clear passage along the centre of each shell.
	if open:
		seen[i] = true
		# A shallow continuous slab covers the former survey surface up to both thresholds.
		var floor_key := "pbr_concrete_light@aged" if i==0 else "pbr_concrete@dirty"
		if home or role in ["Chapel","Motel","Lodge"]:
			floor_key = "pbr_planks_bare@weathered"
		elif room.style in ["ward","screen","cold","lab"] or role=="Laundry":
			floor_key = "pbr_tile_grey@aged"
		elif room.style in ["diner","store"]:
			floor_key = "pbr_tile_cream@dirty"
		elif room.style in ["watch","archive","quarters"]:
			floor_key = "pbr_tile_grey@aged" if i==0 else "pbr_planks_grey@weathered"
		mk.box(floor_key,Vector3(0,-.08,0),Vector3(w-.06,.24,d-.06))
		Records.place(zone,root,i,role,xf,room,primary)
		zone.add_thermal_room(xf,Rect2(-w*.49,-d*.49,w*.98,d*.98),"office",role,true)
		for side in [-1.0,1.0]:
			var front: float = side*(d*.5-.2)
			mk.box("concrete_panel",Vector3(0,(h+door_h)*.5,front),Vector3(gap+.15,h-door_h+.12,.44))
			for sign_x in [-1.0,1.0]:
				mk.box("steel_dark",Vector3(sign_x*(gap*.5+.12),door_h*.5,front),Vector3(.29,door_h,.62),.025)
			mk.box(accent,Vector3(0,door_h+.17,front),Vector3(gap+.7,.34,.76),.025)
	# The baked roof already has a ceiling and a deck. Keep trim outside
	# the shell so the visible roof line cannot create duplicate contact faces.
	for side in [-1,1]:
		mk.box(accent,Vector3(side*(w*.5+.14),h+lip,0),Vector3(.28,.45,d))
		mk.box(accent,Vector3(0,h+lip,side*(d*.5+.14)),Vector3(w+.56,.45,.28))
	if hangar and room.id == Architecture.REPAIR_BAY:
		Architecture.barrel_roof(mk,w,d,h+lip)
	elif civic or hangar:
		var rise := (1.55 if civic else 4.1)
		var angle := rad_to_deg(atan2(rise,w*.5))
		for side in [-1.0,1.0]:
			mk.box("metal_grey",Vector3(side*w*.25,h+lip+rise*.5+.25,0),
				Vector3(Vector2(w*.5,rise).length()+.62,.31,d+1.1),0,Vector3(0,0,-side*angle))
		for side in [-1.0,1.0]:
			mk.poly("concrete_panel",[Vector3(-w*.5,h+lip,side*d*.5),Vector3(w*.5,h+lip,side*d*.5),
				Vector3(0,h+lip+rise+.3,side*d*.5)],Vector3.BACK*side)
	match role:
		"Control tower":
			mk.tube("concrete",Vector3(0,h,0),Vector3(0,h+4,0),9,14,8)
			mk.cyl("steel_dark",Vector3(0,h+6,0),14.25,4,8)
			mk.cyl("metal_white",Vector3(0,h+8.25,0),15.5,.72,8)
			mk.cyl("paint_red",Vector3(0,h+13,0),.23,10)
		"Headquarters":
			mk.box("metal_olive",Vector3(0,9,d*.5+.1),Vector3(35,2.75,.17))
			mk.box("concrete_white",Vector3(0,h+2.35,-2),Vector3(27,4.3,15))
			mk.box("steel_dark",Vector3(0,h+2.74,5.62),Vector3(24,1.76,.28))
			mk.box("metal_olive",Vector3(0,4.4,d*.5+2),Vector3(22,.44,4.5))
			for side in [-1,1]:
				mk.box("concrete",Vector3(side*9,2.25,d*.5+3.5),Vector3(.84,4.5,.84))
		"Field hospital":
			for size in [Vector3(4,1,.3),Vector3(1,4,.3)]:
				mk.box("medical_red",Vector3(-10,3.5,d*.5+.2),size)
		"Fuel":
			mk.box("metal_red",Vector3(0,5.5,34),Vector3(41,.8,16))
			for x in [-15,0,15]:
				mk.box("metal_white",Vector3(x,2.6,34),Vector3(.56,5.2,.56))
				mk.box("metal_grey",Vector3(x,1.1,35),Vector3(1.1,2.2,.86),.06)
		"Crusher":
			mk.box("rust",Vector3(0,h+4,0),Vector3(17,8,19))
			mk.box("metal_grey",Vector3(32,h+1,0),Vector3(55,2.2,4),0,Vector3(0,0,-13))
		"Chapel":
			mk.tube("siding_white",Vector3(0,h,6),Vector3(0,h+7,6),3.5,.3,4)
		"Intake":
			for side in [-1,1]:
				mk.box("concrete_dark",Vector3(side*11,7,d*.5+1.8),Vector3(3,14,4))
			mk.box("concrete_dark",Vector3(0,12,d*.5+1.8),Vector3(24,4,4))
	var height := minf(h-.58,door_h+1.06)
	var panel_width := minf(w-.6,9.6 if role=="Intake" else 17.5)
	var fascia := d*.5 + (4.28 if role=="Headquarters" else .27)
	if role=="Headquarters":
		height = 5.05
	var sign := (primary and not home and role!="Bakery") or role == "Community hall"
	if sign:
		mk.box("metal_black",Vector3(0,height,fascia),Vector3(panel_width,1.56,.23))
	var reach := 3000.0 if role=="Control tower" else (1250.0 if hangar or primary else 460.0)
	var node := _view(mk,xf,role,reach,open or civic or role=="Control tower")
	PbrRemat.apply(node,"aged" if i == 0 else "weathered")
	if sign:
		_label(node,Vector3(0,height,fascia+.14),site[4],minf(.95,panel_width*1.52/len(site[4])))
	if role=="Headquarters":
		_label(node,Vector3(0,9,d*.5+.23),"REGIONAL COMMAND     /     GEN. HARLOW",1.04)
	if role=="Intake":
		_label(node,Vector3(0,12,d*.5+3.84),"E I D O L O N      /      09",.91)

func _utilities(sites: Array) -> void:
	var tank := MeshKit.new()
	for j in 6:
		tank.push_at(Vector3.ZERO,Vector3(0,60*j,0))
		tank.cyl("metal_grey",Vector3(5,8,0),.28,16)
		tank.tube("steel",Vector3(5,2,0),Vector3(2.5,13,4.33),.125,.125)
		tank.pop()
	tank.cyl("siding_white",Vector3(0,20,0),7,10,20)
	tank.cyl("metal_blue",Vector3(0,20,0),7.04,1.1,20)
	tank.tube("steel",Vector3(0,25,0),Vector3(0,27,0),7.4,.85,20)
	_view(tank,Transform3D(Basis.IDENTITY,_point(sites[6])+Vector3(-119,0,-108)),"Header tank",2500,true)
	var pole := MeshKit.new()
	pole.cyl("rust",Vector3(0,6,0),.25,12)
	pole.box("metal_red",Vector3(0,11,0),Vector3(10,4,.41),.09)
	pole.box("metal_black",Vector3(0,7.7,0),Vector3(9,2,.45))
	var sign := _view(pole,Transform3D(Basis.IDENTITY,_point(sites[7])+Vector3(-27,0,-60)),"Service pylon",900,true)
	_label(sign,Vector3(0,11,.22),"FUEL",2.35)
	_label(sign,Vector3(0,7.7,.24),"CLOSED",1.46)
	# Desert shade trees survive beside the old irrigated cottages. Keep
	# the street and all front doors clear for the inbound player.
	var groves := PackedFloat32Array()
	for pt in [Vector2(-67,47),Vector2(-98,-52),Vector2(13,-81),Vector2(64,-46),
		Vector2(-39,51),Vector2(96,81),Vector2(22,66),Vector2(-101,51),Vector2(70,-117)]:
		var p := _point(sites[1])+Vector3(pt.x,0,pt.y)
		var s := 1.1+absf(sin(pt.y))*.42
		var c := s*cos(pt.x)
		var t := s*sin(pt.x)
		groves.append_array(PackedFloat32Array([c,0,t,p.x,0,s,0,p.y,-t,0,c,p.z]))
	zone.get_node("BasinScrub").populate(0,groves)

func _helipad(center: Vector3) -> void:
	var mk := MeshKit.new()
	for i in 48:
		var a := TAU*i/48.0
		mk.box("road_line",Vector3(cos(a)*16,.036,sin(a)*16),Vector3(.66,.038,2.16),0,Vector3(0,-rad_to_deg(a),0))
	for x in [-4,4]:
		mk.box("metal_white",Vector3(x,.04,0),Vector3(1.5,.035,14))
	mk.box("metal_white",Vector3(0,.04,0),Vector3(8,.035,1.5))
	_view(mk,Transform3D(Basis.IDENTITY,center),"Helipad",1600)

func _landmark(row: Array, index: int) -> void:
	var kind := str(row[0])
	if kind == "rampart":
		return
	var p := _point(row)
	var a := float(row[7])
	var xf := Transform3D(Basis(Vector3.UP,-deg_to_rad(a)),p)
	var size := Vector3(row[4],row[6],row[5])
	match kind:
		"airframe":
			_airframe(xf,index)
			return
		"wreck":
			zone.catalog_prop(root,["pickup_truck","sedan","delivery_van"][index%3],p,90-a,1)
			return
		"divider":
			zone.place(root,"road_barrier",p,-a)
			zone.place(root,"road_barrier",xf*Vector3(2.6,0,.46),-a-15)
			return
		"salvage":
			for s in [-1.3,0,1.3]:
				zone.place(root,"crate",xf*Vector3(s,0,0),-a)
			zone.place(root,"metal_crate",xf*Vector3(0,1,0),-a)
			return
	var key := kind+str(size)
	if kind=="outcrop":
		key += str(index%5)
	if not shapes.has(key):
		var mk := MeshKit.new()
		match kind:
			"backstop":
				# The steel trap backs onto a battered concrete retaining wall.
				mk.box("pbr_concrete_dark@weathered",Vector3(0,2,0),Vector3(size.x,5.8,1.6))
				for j in range(-46,47,2):
					mk.box("pbr_steel_dark@rusted",Vector3(j,2.29,1.17),Vector3(1.98,4.9,.09),.01,Vector3(-8,0,0))
			"target":
				for x in [-.61,.61]:
					mk.box("pbr_steel_dark@weathered",Vector3(x,.96,0),Vector3(.07,2.24,.07),.006)
					mk.box("pbr_steel_galvanised@weathered",Vector3(x,.12,0),Vector3(.13,.16,1.1),.01)
				mk.box("pbr_wood_pine@weathered",Vector3(0,1.57,.062),Vector3(1.4,1.2,.05),.006)
				for j in 5:
					mk.cyl("pbr_metal_painted_black@damaged" if j%2==0 else "pbr_metal_painted_white@dirty",
						Vector3(0,1.59,.097+j*.009),.5-j*.098,.008,32,Vector3.BACK)
			"mast": _mast(mk)
			"solar":
				for j in 14:
					var x := (j-6.5)*9.9
					mk.box("metal_galv",Vector3(x,1,0),Vector3(.33,2.8,.33))
					mk.box("steel_dark",Vector3(x,2,0),Vector3(9.8,.24,5),0,Vector3(22,0,0))
					mk.box("metal_blue",Vector3(x,2.15,0),Vector3(9.5,.08,4.8),0,Vector3(22,0,0))
			"lagoon":
				for j in [-1,1]:
					mk.box("concrete_panel",Vector3(j*21.9,.42,0),Vector3(.5,1.4,57))
					mk.box("concrete",Vector3(0,.42,j*28.5),Vector3(44,1.4,.5))
				for j in [-1,1]:
					mk.box("metal_galv",Vector3(0,2.27,j*.78),Vector3(44,.08,.08))
					for x in range(-21,22,3):
						mk.box("steel",Vector3(x,1.75,j*.78),Vector3(.07,1,.07))
				mk.box("metal_galv",Vector3(0,1.25,0),Vector3(45,.23,1.6))
			"outcrop":
				_outcrop(mk,size,index%5)
			"checkpoint":
				for x in [-4,4]:
					mk.box("concrete_dark",Vector3(x,1.85,0),Vector3(.4,4.7,.4))
				mk.box("metal_olive",Vector3(0,3.8,0),Vector3(9.4,1.4,.33))
				mk.box("warning_yellow",Vector3(0,3.02,0),Vector3(9.4,.2,.35))
		var mesh := mk.build()
		if kind=="outcrop":
			mesh.surface_set_material(0,_rock_material())
		shapes[key] = [mesh,mesh.create_trimesh_shape()]
	var node := MeshInstance3D.new()
	node.mesh = shapes[key][0]
	node.transform = xf
	node.name = kind
	node.visibility_range_end = 3800 if kind in ["mast","solar"] else 850
	root.add_child(node)
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = shapes[key][1]
	body.set_meta("surface","gravel" if kind=="outcrop" else "metal")
	body.add_child(shape)
	node.add_child(body)
	if kind=="lagoon":
		var water := WaterBody.new(Vector2(43.5,56.6),.82)
		water.position = p + Vector3.UP*.82
		root.add_child(water)
	if kind=="checkpoint":
		_label(node,Vector3(0,3.8,.19),"JCC    /    QUARANTINE",.55)

func _rock_material() -> StandardMaterial3D:
	var rock := StandardMaterial3D.new()
	rock.albedo_texture = preload("res://assets/materials/badlands/rock_face_03_albedo.jpg")
	rock.normal_enabled = true
	rock.normal_texture = preload("res://assets/materials/badlands/rock_face_03_normal.jpg")
	rock.roughness_texture = preload("res://assets/materials/badlands/rock_face_03_orm.jpg")
	rock.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
	rock.uv1_triplanar = true
	rock.uv1_world_triplanar = true
	rock.uv1_scale = Vector3.ONE*.29
	rock.albedo_color = Color("d5c7b4")
	return rock

func _outcrop(m: MeshKit, size: Vector3, variant: int) -> void:
	# The exposed bedding planes dip together. Split the shoulder into
	# separate fractured faces and leave smaller spalls at the foot.
	var rng := RandomNumberGenerator.new()
	rng.seed = 329+variant
	var slope := rng.randf_range(-.35,.35)
	const ROCK := "concrete_dark"
	for block in 11:
		var ledge := block<3
		var x := (block-1)*.265 if ledge else rng.randf_range(-.39,.39)
		var z := rng.randf_range(-.085,.085) if ledge else (.32 if block%2 else -.32)
		var extent := Vector3(.22,rng.randf_range(.55,.94),.346) if ledge else Vector3(.108,.21,.14)*rng.randf_range(.46,1.0)
		var rings := [[],[],[],[]]
		for i in 9:
			var angle := TAU*(i+rng.randf_range(-.18,.18))/9
			var dx := cos(angle)*extent.x*rng.randf_range(.74,1.0)
			var dz := sin(angle)*extent.z*rng.randf_range(.78,1.0)
			var y := extent.y*(1+dz*slope+dx*.27)
			var lip := rng.randf_range(.78,.97)
			rings[0].append(Vector3(x+dx*.9,-.66,z+dz*.9)*size)
			rings[1].append(Vector3(x+dx,y*rng.randf_range(.25,.49),z+dz)*size)
			rings[2].append(Vector3(x+dx*lip,y*rng.randf_range(.72,.89),z+dz*lip)*size)
			rings[3].append(Vector3(x+dx*lip*.62,y,z+dz*lip*.62)*size)
		m.poly(ROCK,rings[3],Vector3.UP)
		for j in 3:
			for i in 9:
				var a: Vector3 = rings[j][i]
				var b: Vector3 = rings[j][i-1]
				m.quad(ROCK,a,b,rings[j+1][i-1],rings[j+1][i],Vector3.UP.cross(a-b))

# Jointed weathered blocks share one triplanar finish. Group by size and
# sector so a close cluster does not submit the other side of the valley.
func _verges(data: Dictionary) -> void:
	var batches := {}
	var stone := _rock_material()
	var bedrock := StaticBody3D.new()
	bedrock.name = "Bedrock"
	bedrock.set_meta("surface","gravel")
	root.add_child(bedrock)
	var rocks := {}
	for i in data.tors.size():
		var row: Array = data.tors[i]
		var base := Vector3(row[0],row[1],row[2])
		var size := Vector3(row[3],row[5],row[4])
		var xf := Transform3D(Basis(Vector3.UP,-deg_to_rad(row[6])),base)
		var model: int = int(size.x)*10+i%5
		if not rocks.has(model):
			var kit := MeshKit.new()
			_outcrop(kit,size,i%5)
			var mesh := kit.build()
			mesh.surface_set_material(0,stone)
			rocks[model] = [mesh,mesh.create_trimesh_shape()]
		var sector := Vector3i(floori(base.x/900.),model,floori(base.z/900.))
		if not batches.has(sector):
			batches[sector] = []
		batches[sector].append(xf)
		if row[7]:
			var shape := CollisionShape3D.new()
			shape.shape = rocks[model][1]
			shape.transform = xf
			bedrock.add_child(shape)
	for sector: Vector3i in batches:
		var group: Array = batches[sector]
		var batch := MultiMesh.new()
		batch.mesh = rocks[sector.y][0]
		batch.transform_format = MultiMesh.TRANSFORM_3D
		batch.instance_count = group.size()
		var local_box := batch.mesh.get_aabb()
		var bounds: AABB = group[0] * local_box
		for i in group.size():
			batch.set_instance_transform(i,group[i])
			bounds = bounds.merge(group[i] * local_box)
		batch.custom_aabb = bounds
		var view := MultiMeshInstance3D.new()
		view.multimesh = batch
		# Godot measures from the batch centre. Leave at least 200 m of
		# approach to the nearest collision even on diagonally split cells.
		var radius := bounds.size.length() * .5
		var reach := 1450.0 if sector.y >= 180 else (840.0 if sector.y>=100 else 385.0)
		view.visibility_range_end = maxf(reach,radius+242.0)
		view.visibility_range_end_margin = 42
		bedrock.add_child(view)
	for line: Array in data.lines:
		_feeder(line)

func _feeder(line: Array) -> void:
	var origin := _point(line[0])
	var m := MeshKit.new()
	var previous := Transform3D.IDENTITY
	for j in line.size():
		var p := _point(line[j])
		var bearing := _point(line[mini(j+1,line.size()-1)])-_point(line[maxi(j-1,0)])
		var yaw := atan2(bearing.x,bearing.z)
		var pole := Transform3D(Basis(Vector3.UP,yaw),p-Vector3.UP*.14)
		zone.prop_at("utility_pole",pole,true)
		if j:
			for lateral: float in [-.95,-.35,.35,.95]:
				var pin := Vector3(lateral,8.63,.1)
				var start := previous*pin-origin
				var end := pole*pin-origin
				var last := start
				for segment in range(1,9):
					var t := segment*.125
					var sag := t*(1.-t)*.092*start.distance_to(end)
					var at := start.lerp(end,t)-Vector3.UP*sag
					m.tube("pbr_metal_painted_black@weathered",last,at,.019,.019,5,false)
					last = at
		previous = pole
	var wire := _view(m,Transform3D(Basis.IDENTITY,origin),"Distribution",260)
	wire.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _airframe(xf: Transform3D, index: int) -> void:
	preload("res://scripts/world/badlands/airframes.gd").new().place(root,xf,index,shapes)

func _mast(mk: MeshKit) -> void:
	for i in 8:
		var mat := "metal_white" if i%2==0 else "paint_red"
		for j in 4:
			mk.push_at(Vector3(0,i*6,0),Vector3(0,j*90,0))
			mk.cyl(mat,Vector3(1.5,3,1.5),.17,6,6)
			mk.tube(mat,Vector3(1.5,0,1.5),Vector3(-1.5,6,1.5),.09,.09,5)
			mk.box(mat,Vector3(0,6,1.5),Vector3(3.3,.14,.14))
			mk.pop()
	mk.tube("metal_white",Vector3(0,43,1.5),Vector3(0,43,3.3),.42,3.3,12)
	mk.cyl("steel",Vector3(0,51,0),.2,8)

func _cordon(markers: Array) -> void:
	# Reflective posts face into the polygon, with a FIELD OS dead band at the line.
	var mk := MeshKit.new()
	mk.box("steel_dark",Vector3(0,.1,0),Vector3(.16,5.5,.16))
	mk.box("warning_yellow",Vector3(0,2.35,0),Vector3(1.55,1,.14))
	mk.box("metal_black",Vector3(0,2.34,.085),Vector3(1.42,.77,.04))
	var posts := MultiMesh.new()
	posts.mesh = mk.build()
	posts.transform_format = MultiMesh.TRANSFORM_3D
	posts.instance_count = markers.size()
	for i in markers.size():
		var p := _point(markers[i])
		var dir := _point(markers[(i+1)%markers.size()])-p
		var basis := Basis(Vector3.UP,-atan2(dir.z,dir.x))
		p += basis.z*2.3
		posts.set_instance_transform(i,Transform3D(basis,p))
		if i%3==0:
			var sign := Node3D.new()
			sign.transform = Transform3D(basis,p)
			root.add_child(sign)
			_label(sign,Vector3(0,2.35,.12),"JCC   /   STOP",.155)
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = posts
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)
