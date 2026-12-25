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


func _feed(line: Array) -> void:
	var previous: Array[Vector3] = []
	for row: Array in line:
		var p := at(row[0],row[1])
		var base := _post(p.x,p.z)
		var m := _batch(base)
		var q := p-base
		var yaw := deg_to_rad(row[2])
		var axes := Basis(Vector3.UP,yaw)
		m.tube(DARK,q-Vector3.UP*.39,q+Vector3.UP*8.53,.182,.115,16)
		_hit(p+Vector3.UP*3.8,Vector3(.32,8.2,.32),"wood")
		m.box(OAK,q+Vector3.UP*7.9,Vector3(.176,.181,2.46),.009,Vector3(0,row[2],0))
		for y in [7.27,7.82,7.99,8.41]:
			m.cyl(IRON,q+Vector3.UP*y,.14,.045,16)
		var ends: Array[Vector3] = []
		for s: int in [-1,1]:
			var arm := q+Vector3.UP*8.+axes.z*s*.995
			_kit("sitework","porcelain",base+arm,axes,112.)
			m.tube(IRON,q+Vector3.UP*7.26,arm-Vector3.UP*.165,.032,.029,8)
			var top := arm+Vector3.UP*.21
			if not previous.is_empty():
				var a := previous[ends.size()]-base
				var last := a
				for i in range(1,13):
					var t := float(i)/12.
					var next := a.lerp(top,t)-Vector3.UP*(t*(1.-t)*a.distance_to(top)*.124)
					m.tube(TAR,last,next,.022,.022,6,false)
					last = next
			ends.append(base+top)
		previous = ends
		if row[3]:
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


func _place(row: Array) -> void:
	var p := at(row[1],row[2])
	var axes := Basis(Vector3.UP,deg_to_rad(row[3]))
	var car: bool = row[0] in Library.VEHICLES
	var step := 1.48 if car else .38
	var x := at(p.x+step,p.z)-at(p.x-step,p.z)
	var z := at(p.x,p.z+step)-at(p.x,p.z-step)
	axes = Basis(Quaternion(Vector3.UP,z.cross(x).normalized()))*axes
	var utility: bool = row[0] in ["utility_box","hydrant"]
	var library := "regional_utilities" if utility else ("fleet" if car else "valley_props")
	var mesh := _kit(library,row[0],p,axes,203. if car else 88.)
	var bounds := mesh.get_aabb()
	if car or bounds.size.y>.55:
		_hit(p+axes*bounds.get_center(),bounds.size*Vector3(.91,.98,.91),"metal" if car or utility else "wood",axes)
