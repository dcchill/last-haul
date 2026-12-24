extends Node
## Trim only ground tiles. No span, pier, ramp, rail or survey boundary is packed.
const Source := preload("res://scripts/world/puas/east_streets.gd")
const Layout := preload("res://scripts/world/puas/runtime.gd")
const Binding := preload("res://scripts/world/puas/city_bindings.gd")
const Data := preload("res://data/puas/woodlands/district.json")
const OUT := "res://assets/puas/woodlands/"
var terrain := DemTerrain.new()
var edge := PackedVector2Array()
var packet := Node3D.new()
var anchor := Layout.point(Data.data.anchor)
var frame := Transform3D(Basis(Vector3.UP,deg_to_rad(Data.data.yaw)),anchor).translated_local(-Layout.point(Data.data.source))
var distances := {}
var groves: Array[Vector3] = []
var world: PhysicsDirectSpaceState3D


func margin(p: Vector3) -> float:
	var v := Vector2(p.x-anchor.x,p.z-anchor.z)
	if distances.has(v):
		return distances[v]
	var d := INF
	for i in edge.size():
		d = minf(d,v.distance_to(Geometry2D.get_closest_point_to_segment(v,edge[i-1],edge[i])))
	if not Geometry2D.is_point_in_polygon(v,edge):
		d = -d
	for grove in groves:
		# Feather at the back of vacant lots without changing foundation grades.
		var offset := Vector2(p.x-grove.x,p.z-grove.z)
		d = minf(d,3.*(offset.length()-grove.y+.9*sin(offset.angle()*3.)))
	distances[v] = d
	return d


func _ready() -> void:
	get_tree().create_timer(180.).timeout.connect(get_tree().quit.bind(1))
	for pair: Array in Data.data.edge:
		edge.append(Vector2(pair[0],pair[1]))
	terrain.load_data()
	for key: String in Data.data.properties:
		var path := "res://assets/puas/downtown/"+("east/" if key.begins_with("east_") else "")+key+".json"
		var plan: Dictionary = load(path).data
		if not plan.fixtures.any(Binding.Access.is_terminal):
			continue
		var host := Node3D.new()
		add_child(host)
		host.transform = frame * Transform3D(Basis(Vector3.UP,deg_to_rad(plan.yaw)),Layout.point(plan.origin))
		for sheet: Dictionary in Binding._charts(plan):
			sheet.path = OUT+sheet.path.get_file()
			assert(Binding._bake_plan(host,plan,sheet,frame),key)
		host.free()
	var cuts := PackedVector3Array()
	var placements := {}
	var damage: Node3D = load("res://assets/puas/downtown/baked/east_damage.scn").instantiate()
	add_child(damage)
	for child in damage.get_children():
		if not Data.data.ruins.has(str(child.name)):
			child.free()
			continue
		for body in child.get_children().slice(1):
			body.free()
	await get_tree().physics_frame
	await get_tree().physics_frame
	world = damage.get_world_3d().direct_space_state
	for scar: Dictionary in preload("res://data/puas/richmond/blasts.json").data:
		var label: String = scar.id.capitalize()
		if not Data.data.ruins.has(label):
			continue
		var pair: Array = Data.data.ruins[label]
		var dst := Vector3(pair[0],terrain.height_at(pair[0],pair[1]),pair[1])
		var center := Vector3(scar.x,0,scar.z)
		var radius: float = scar.radius
		var rim := 0.
		for n in 32:
			var probe := center+Vector3.RIGHT.rotated(Vector3.UP,n*TAU/32.)*radius*1.16
			var rim_hit := world.intersect_ray(PhysicsRayQueryParameters3D.create(probe+Vector3.UP*50,probe-Vector3.UP*20,1))
			assert(rim_hit)
			rim += rim_hit.position.y/32.
		center.y = rim
		var offset := dst-frame*center
		placements[label] = frame.basis.inverse()*offset
		for x in range(int(dst.x)-44,int(dst.x)+45,4):
			for z in range(floori(dst.z/4)*4-44,floori(dst.z/4)*4+45,4):
				var grid := Vector3(x,dst.y,z)
				var d := grid.distance_to(dst)/radius
				if d>=1.22:
					continue
				var probe := center+frame.basis.inverse()*(grid-dst)
				var hit := world.intersect_ray(PhysicsRayQueryParameters3D.create(probe+Vector3.UP*50,probe-Vector3.UP*20,1))
				if hit:
					grid.y = hit.position.y+dst.y-rim
					grid.y += lerpf(-1.8,.18,smoothstep(.80,1.15,d))
					cuts.append(grid)
	damage.free()
	packet.set_meta("ruins",placements)
	var original: Node3D = load(Source.PATH).instantiate()
	var donor := Source.new()
	assert(donor._replace_tiles(original))
	donor.free()
	# Probe the actual street deck without any elevated collision or rubble.
	for child in original.get_children():
		if not child.name.begins_with("Tile_"):
			child.free()
	add_child(original)
	original.transform = frame
	await get_tree().physics_frame
	await get_tree().physics_frame
	world = original.get_world_3d().direct_space_state
	packet.name = "LocalStreets"
	for x in range(-2520,-2160,4):
		for z in range(-64,388,4):
			var p := Vector3(x,300,z)
			var d := margin(p)
			if d <= 0:
				continue
			var hit := world.intersect_ray(PhysicsRayQueryParameters3D.create(p,p-Vector3.UP*130,1))
			var level: float = hit.position.y-.52 if hit else 220.
			if not hit:
				assert(Vector2(x+2437,z-129).length()<26.,str(p))
			p.y = lerpf(terrain.height_at(x,z),level,smoothstep(1.,19.,d))
			cuts.append(p)
	terrain.grade_streets(cuts)
	var grade := Resource.new()
	grade.set_meta("cuts",cuts)
	var fittings := []
	for row: Array in original.get_meta("fittings"):
		if margin(frame*Vector3(row[1],row[2],row[3])) > 23.:
			fittings.append(row)
	packet.set_meta("fittings",fittings)
	for pad: Array in Data.data.groves:
		groves.append(Vector3(pad[0],pad[2],pad[1]))
	distances.clear()
	for tile: MeshInstance3D in original.get_children():
		trim(tile)
	print("STREETS ",packet.get_child_count()," tiles ",cuts.size()," samples ",fittings.size()," fixtures")
	assert(packet.get_child_count()>0)
	grade.set_meta("layout",FileAccess.get_sha256(Data.resource_path))
	assert(ResourceSaver.save(grade,OUT+"next.res",ResourceSaver.FLAG_COMPRESS)==OK)
	var scene := PackedScene.new()
	assert(scene.pack(packet)==OK)
	var temp := OUT+"next.scn"
	assert(ResourceSaver.save(scene,temp,ResourceSaver.FLAG_COMPRESS)==OK)
	assert(DirAccess.rename_absolute(temp,OUT+"streets.scn")==OK)
	assert(DirAccess.rename_absolute(OUT+"next.res",OUT+"grade.res")==OK)
	packet.free()
	terrain.free()
	get_tree().quit()


func trim(tile: MeshInstance3D) -> void:
	var area := frame * tile.get_aabb()
	if not area.intersects(AABB(Vector3(-2510,180,-58),Vector3(340,90,440))):
		return
	var mesh := ArrayMesh.new()
	for slot in tile.mesh.get_surface_count():
		var src := tile.mesh.surface_get_arrays(slot)
		var vertices: PackedVector3Array = src[Mesh.ARRAY_VERTEX]
		var indices: PackedInt32Array = src[Mesh.ARRAY_INDEX]
		var margins := PackedFloat32Array()
		for v in vertices:
			margins.append(margin(frame*v))
		var kept := PackedInt32Array()
		var mapping := {}
		for i in range(0,indices.size(),3):
			if minf(margins[indices[i]],minf(margins[indices[i+1]],margins[indices[i+2]]))<0.:
				continue
			for j in range(i,i+3):
				kept.append(mapping.get_or_add(indices[j],mapping.size()))
		if kept.is_empty():
			continue
		var xyz := PackedVector3Array()
		var normal := PackedVector3Array()
		var uv := PackedVector2Array()
		for i: int in mapping:
			var v := vertices[i]
			var p := frame*v
			# Bury the last strip in the same graded DEM used by physics.
			if margins[i]<21.:
				var h := terrain.height_at(p.x,p.z)-anchor.y
				v.y = lerpf(h+clampf((margins[i]-5.)*.05,-.24,.12),v.y,smoothstep(13.,21.,margins[i]))
			xyz.append(v)
			normal.append(src[Mesh.ARRAY_NORMAL][i])
			uv.append(src[Mesh.ARRAY_TEX_UV][i])
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = xyz
		arrays[Mesh.ARRAY_NORMAL] = normal
		arrays[Mesh.ARRAY_TEX_UV] = uv
		arrays[Mesh.ARRAY_INDEX] = kept
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
		mesh.surface_set_name(mesh.get_surface_count()-1,tile.mesh.surface_get_name(slot))
	if mesh.get_surface_count()==0:
		return
	var part := MeshInstance3D.new()
	part.name = tile.name
	part.mesh = mesh
	packet.add_child(part)
	part.owner = packet
	var body := StaticBody3D.new()
	part.add_child(body)
	body.owner = packet
	body.add_to_group("city_surface",true)
	body.set_meta("surface","concrete")
	var shape := CollisionShape3D.new()
	shape.shape = mesh.create_trimesh_shape()
	body.add_child(shape)
	shape.owner = packet
