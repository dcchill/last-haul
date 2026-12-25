extends RefCounted
## Offline survey fitting. Ray-test the finished street packet, falling back
## to the actual graded DEM only outside its edge. No per-frame placement.
const Front := preload("cove_fronts.gd")
const Library := preload("res://scripts/world/terrain/cove_fittings.gd")
const Pins := preload("res://scripts/world/terrain/cove_infill.gd")
const DATA := preload("res://data/puas/woodlands/district.json")
const OAK := "pbr_wood_oak@weathered"
const DARK := "pbr_wood_dark@weathered"
const IRON := "pbr_steel_dark@aged"
const TAR := "pbr_plastic_black"
const TIN := "pbr_stainless_brushed"
var terrain: DemTerrain
var world: PhysicsDirectSpaceState3D
var root := Pins.new()
var hardware := Node3D.new()
var parts := {}
var kit := {}
var palette := {}
var clusters := {}
var libraries := {}
var models := {}


func at(x: float,z: float) -> Vector3:
	var p := Vector3(x,290,z)
	var hit := world.intersect_ray(PhysicsRayQueryParameters3D.create(p,p-Vector3.UP*110,1))
	p.y = terrain.height_at(x,z)
	if hit:
		p.y = maxf(p.y,hit.position.y)
	return p


func compile(dem: DemTerrain, state: PhysicsDirectSpaceState3D, spec: Dictionary) -> PackedScene:
	terrain = dem
	world = state
	root.name = "Infill"
	for key: String in DATA.data.grey:
		var pin: Array = DATA.data.grey[key]
		var s: Dictionary = DATA.data.sites[key]
		var axes := Basis(Vector3.UP,deg_to_rad(s.face))
		var toe := Vector3(s.front[0],0,s.front[1])+axes.z*(1.72 if pin[6] else .34)
		var floor_y := at(toe.x,toe.z).y+(.145 if pin[6] else .067)
		root.solid(key,pin,s,floor_y,terrain)
		var lot := Front.new()
		lot.study(terrain,key,pin,s,floor_y,palette,parts,kit)
		lot.free()
	Front.publish(root,parts)
	for anchor: Vector3 in kit:
		for mesh: Mesh in kit[anchor]:
			var found := false
			for set_name: String in ["sitework","valley_props"]:
				var library_key := "library/"+set_name
				if palette.has(library_key) and palette[library_key].meshes.has(mesh.resource_name):
					var id := set_name+"/"+mesh.resource_name
					models.get_or_add(anchor,{})[id] = [83.,kit[anchor][mesh]]
					found = true
					break
			assert(found,mesh.resource_name)
	parts.clear()
	kit.clear()
	hardware.name = "Service"
	root.add_child(hardware)
	hardware.owner = root
	for line: Array in spec.poles:
		_feed(line)
	for line: Array in spec.fences:
		_rail(line)
	for row: Array in spec.equipment:
		_place(row)
	_main_street()
	_aprons()
	for pos: Vector3 in clusters:
		var detail := MeshInstance3D.new()
		detail.position = pos
		detail.mesh = clusters[pos].build()
		detail.visibility_range_end = 245.
		detail.visibility_range_end_margin = 12.
		hardware.add_child(detail)
		detail.owner = root
	var scene := PackedScene.new()
	root.set_meta("models",models)
	root.set_meta("layout",FileAccess.get_sha256(DATA.resource_path))
	assert(scene.pack(root)==OK)
	root.free()
	return scene


func _post(x: float,z: float) -> Vector3:
	return Vector3(floorf(x/64)*64+32,224.,floorf(z/64)*64+32)


func _batch(base: Vector3) -> MeshKit:
	if not clusters.has(base):
		clusters[base] = MeshKit.new()
	return clusters[base]


func _hit(centre: Vector3, size: Vector3, surface: String, axes := Basis.IDENTITY) -> void:
	var body := StaticBody3D.new()
	body.set_meta("surface",surface)
	body.transform = Transform3D(axes,centre)
	hardware.add_child(body)
	body.owner = root
	var hit := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	hit.shape = shape
	body.add_child(hit)
	hit.owner = root


func _kit(name: String, key: String, p: Vector3, axes: Basis, reach: float) -> Mesh:
	if not libraries.has(name):
		libraries[name] = Library.acquire(name)
	var group: Dictionary = models.get_or_add(_post(p.x,p.z),{})
	var record: Array = group.get_or_add(name+"/"+key,[reach,[]])
	record[1].append(Transform3D(axes,p))
	return libraries[name].meshes[key]


func _feed(line: Array, market_start := -1) -> void:
	var previous: Array[Vector3] = []
	for i_post in line.size():
		var row: Array = line[i_post]
		var p := at(row[0],row[1])
		var base := _post(p.x,p.z)
		var m := _batch(base)
		var q := p-base
		var yaw := deg_to_rad(row[2])
		var axes := Basis(Vector3.UP,yaw)
		_hit(p+Vector3.UP*3.8,Vector3(.32,8.2,.32),"wood")
		var market := market_start>=0 and i_post>=market_start
		if market:
			var id := "transformer" if row[3] else "line_post"
			root.get_meta("deane").service.append([id,Transform3D(Basis(Vector3.UP,PI),p)])
		else:
			m.tube(DARK,q-Vector3.UP*.39,q+Vector3.UP*8.53,.182,.115,16)
			m.box(OAK,q+Vector3.UP*7.9,Vector3(.176,.181,2.46),.009,Vector3(0,row[2],0))
			for y in [7.27,7.82,7.99,8.41]:
				m.cyl(IRON,q+Vector3.UP*y,.14,.045,16)
		var ends: Array[Vector3] = []
		for s: int in ([-1,1,0] if market else [-1,1]):
			var top := q+Vector3(-1.05*s,9.716,.895)
			if not market:
				var arm := q+Vector3.UP*8.+axes.z*s*.995
				_kit("sitework","porcelain",base+arm,axes,112.)
				m.tube(IRON,q+Vector3.UP*7.26,arm-Vector3.UP*.165,.032,.029,8)
				top = arm+Vector3.UP*.21
			if s==0:
				top = q+Vector3(0,10.15,.79)
			if ends.size()<previous.size():
				var a := previous[ends.size()]-base
				var last := a
				for i in range(1,13):
					var t := float(i)/12.
					var next := a.lerp(top,t)-Vector3.UP*(t*(1.-t)*a.distance_to(top)*.124)
					var radius := .012 if market else .022
					m.tube(TAR,last,next,radius,radius,6,false)
					last = next
			ends.append(base+top)
		previous = ends
		if row[3] and not market:
			# A rolled, strapped transformer can with a pair of bushings.
			var can := q+axes.z*.415+Vector3.UP*6.6
			m.cyl(IRON,can,.283,.792,22)
			for y in [-.385,-.244,.217,.393]:
				m.cyl(TIN,can+Vector3.UP*y,.296,.034,24)
			for s: int in [-1,1]:
				var cap := can+Vector3.UP*.49+axes.x*.126*s
				_kit("sitework","porcelain",base+cap,axes,100.)
				m.tube(TAR,cap+Vector3.UP*.2,ends[(s+1)/2]-base,.013,.013,6)


func _rail(line: Array) -> void:
	var a := at(line[0][0],line[0][1])
	var b := at(line[1][0],line[1][1])
	var n := ceili(a.distance_to(b)/2.53)
	var base := _post(a.x,a.z)
	var m := _batch(base)
	var last := a
	for i in n+1:
		var p := a.lerp(b,float(i)/n)
		p = at(p.x,p.z)
		m.tube(DARK,p-base-Vector3.UP*.27,p-base+Vector3.UP*(1.1+.017*sin(p.x)),.09,.074,9)
		if i:
			var yaw := atan2(last.z-p.z,p.x-last.x)
			_hit((p+last)*.5+Vector3.UP*.51,Vector3(p.distance_to(last),1.08,.14),"wood",Basis(Vector3.UP,yaw))
			for h: float in [.39,.87]:
				var delta := Vector3.UP*h-base
				m.tube(OAK if i%3 else DARK,last+delta,p+delta,.067,.058,7)
				m.cyl(IRON,p+delta,.087,.033,9)
		last = p


func _place(row: Array, replacement := "") -> void:
	var p := at(row[1],row[2])
	var axes := Basis(Vector3.UP,deg_to_rad(row[3]))
	var car: bool = row[0] in Library.VEHICLES
	var step := 1.48 if car else .38
	var x := at(p.x+step,p.z)-at(p.x-step,p.z)
	var z := at(p.x,p.z+step)-at(p.x,p.z-step)
	axes = Basis(Quaternion(Vector3.UP,z.cross(x).normalized()))*axes
	var utility: bool = row[0] in ["utility_box","hydrant"]
	var library := "regional_utilities" if utility else ("fleet" if car else "valley_props")
	var mesh: Mesh
	if replacement.is_empty():
		mesh = _kit(library,row[0],p,axes,203. if car else 88.)
	else:
		# Keep the original shell's exact contact box and nav obstacle.
		mesh = libraries[library].meshes[row[0]] if libraries.has(library) else Library.acquire(library).meshes[row[0]]
		root.get_meta("deane").service.append([replacement,Transform3D(axes,p)])
	var bounds := mesh.get_aabb()
	if car or bounds.size.y>.55:
		_hit(p+axes*bounds.get_center(),bounds.size*Vector3(.91,.98,.91),"metal" if car or utility else "wood",axes)


func _main_street() -> void:
	# The awning table and receiving stack need reproducible contact frames
	# and navigation clearance even when this deck streams in from a distance.
	var pose: Array = DATA.data.placements.main_1801
	var lot := Transform3D(Basis(Vector3.UP,deg_to_rad(pose[3])),Vector3(pose[0],pose[1],pose[2]))
	var frames := {"service":[]}
	for item in [["produce",-3.59,.74,-2.,Vector3(2.85,1.08,.8)],
			["returns",7.97,-9.69,84.,Vector3(1.22,.91,1.01)]]:
		var p := lot*Vector3(item[1],0.,item[2])
		p = at(p.x,p.z)
		var across := at(p.x+.44,p.z)-at(p.x-.44,p.z)
		var along := at(p.x,p.z+.44)-at(p.x,p.z-.44)
		var tilt := Basis(Quaternion(Vector3.UP,along.cross(across).normalized()))
		var axes := tilt*lot.basis*Basis(Vector3.UP,deg_to_rad(item[3]))
		frames[item[0]] = lot.affine_inverse()*Transform3D(axes,p)
		_hit(p+axes.y*item[4].y*.5,item[4],"wood",axes)
	root.set_meta("deane",frames)
	_market_edge(frames,lot)
	_place(["delivery_van",-2356.6,101.12,-1.5],"panel_van")
	_place(["car_green",-2330.84,111.2,179.],"saloon")
	_place(["pickup_truck",-2330.94,139.8,-87.],"crew")
	_place(["car_rust",-2337.23,162.4,-3.])
	_place(["car_green",-2330.87,176.6,184.])
	_place(["pickup_truck",-2303.8,96.36,2.])
	# Service feed from the existing southern corner back through the
	# vacant frontage, crossing Franklin at the end of the shop row.
	_feed([[-2327.14,183.4,90.,0],[-2327.16,156.8,90.,1],[-2327.18,132.2,90.,0],
		[-2327.11,107.,90.,0],[-2327.1,91.9,90.,1]],2)
	_rail([[-2324.1,158.],[-2324.1,171.]])
	_rail([[-2324.1,176.],[-2324.1,185.]])
	_rail([[-2324.1,185.],[-2311.,185.]])


# Follow both edges of the finished ramp, including the crossfall. The
# battered face and eased nose stay inside the existing 270 mm curb strip.
func _market_edge(frames: Dictionary, lot: Transform3D) -> void:
	var base := _post(-2340.,106.)
	var m := MeshKit.new()
	var stone := "pbr_concrete_light@weathered"
	frames["joints"] = PackedVector3Array()
	for run in [[Vector3(-2338.8,0,110.),Vector3.BACK,Vector3.LEFT],
			[Vector3(-2345.6,0,102.3),Vector3.LEFT,Vector3.BACK]]:
		var along: Vector3 = run[1]
		var across: Vector3 = run[2]
		for i in 11:
			var ends := []
			for station in [.005,1.19]:
				var p: Vector3 = run[0]+along*(1.2*i+station)
				var q := p+across*.266
				var foot := at(p.x,p.z)-base
				var back := at(q.x,q.z)-base
				var nose := foot+across*.061
				nose.y = minf(back.y,foot.y+.071)
				ends.append([foot-Vector3.UP*.02,nose-Vector3.UP*.013,
					nose+across*.014,back+Vector3.UP*.005,back-Vector3.UP*.075])
			for k in 4:
				m.quad(stone,ends[0][k],ends[1][k],ends[1][k+1],ends[0][k+1],
					[ -across,Vector3.UP-across,Vector3.UP,across ][k])
			for j in 2:
				var face: Array = ends[j]
				m.poly(stone,face,along*(2*j-1))
			if i in [1,4,5,9]:
				frames.joints.append(ends[1][3]+base+across*.018)
	var curb := m.build_instance()
	curb.name = "Curb"
	curb.position = base
	curb.visibility_range_end = 92.
	curb.visibility_range_end_margin = 8.
	hardware.add_child(curb)
	curb.owner = root
	for xz in [Vector2(-6.72,.22),Vector2(-4.98,.32),Vector2(-2.18,.17),
			Vector2(4.91,.18),Vector2(7.41,-2.57),Vector2(7.45,-8.83)]:
		var p := lot*Vector3(xz.x,0.,xz.y)
		frames.joints.append(at(p.x,p.z))


func _aprons() -> void:
	# Short lay-bys beside the service openings. Leave the surveyed drive
	# and entry splines unobstructed, including the grass break on County.
	for item in [["truck_box",-2040.66,6.29,5.6],["pallet_stack",-2032.08,1.97,4.],
			["cable_spool_unwound",-2030.43,2.18,-12.],["pallet_stack",-2032.36,3.31,11.],
			["broken_produce_crate",-2030.84,3.74,-18.],["tire_stack",-2019.65,24.86,0.],
			["tire_stack",-2018.8,24.74,18.],["barrel",-2019.83,23.94,-3.],
			["pickup_truck",-2013.81,21.19,-80.],["car_rust",-2110.36,12.42,5.],
			["pallet_stack",-2118.91,10.26,3.],["cable_spool_unwound",-2117.26,10.44,-4.],
			["delivery_van",-1996.23,1.54,89.],["tire_stack",-1998.16,-2.16,-14.],
			["wheelbarrow",-2000.17,-77.48,48.],["nursery_pot_stack",-1999.43,-76.42,11.],
			["car_green",-1977.65,-92.4,-10.],["car_rust",-2147.16,317.16,177.],
			["delivery_van",-2139.11,295.65,-87.],["car_green",-2146.65,283.22,-2.],
			["pickup_truck",-2227.87,560.11,7.],["car_rust",-2189.83,547.16,3.],
			["pickup_truck",-2403.38,101.41,-3.],["car_green",-2362.81,192.94,87.],
			["delivery_van",-2300.,199.,-1.],["car_rust",-2279.57,192.91,-87.],
			["car_green",-2204.1,102.,-88.],["pickup_truck",-2218.,96.,-3.],
			["pallet_stack",-2369.35,135.,8.],["barrel",-2368.18,135.35,-4.],
			["cable_spool_unwound",-2370.92,135.61,-4.]]:
		_place(item)
	_rail([[-2003.,-78.9],[-1999.,-78.1]])
	_rail([[-1994.2,-77.18],[-1991.61,-76.67]])
