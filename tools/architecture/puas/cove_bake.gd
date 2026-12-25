extends Node
## Bake only local ground faces, the three named damage roots and floor plans.
## No street, span, pier or fitting is read from Richmond's highway scene.
const Layout := preload("res://scripts/world/puas/runtime.gd")
const Binding := preload("res://scripts/world/puas/city_bindings.gd")
const Data := preload("res://data/puas/woodlands/district.json")
const OUT := "res://assets/puas/woodlands/"
var terrain := DemTerrain.new()
var packet := Node3D.new()


func _ready() -> void:
	get_tree().create_timer(180.).timeout.connect(get_tree().quit.bind(1))
	var local: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://.godot/cove_streets.json"))
	assert(local.layout==FileAccess.get_sha256(Data.resource_path),"Run the site survey before baking")
	terrain.load_data()
	if "sites-only" in OS.get_cmdline_user_args():
		# Reuse the deployed deck when no terrain or road geometry changed.
		var deck: Node3D = load(OUT+"streets.scn").instantiate()
		add_child(deck)
		await get_tree().physics_frame
		await get_tree().physics_frame
		terrain.grade_streets(load(OUT+"grade.res").get_meta("cuts"))
		var scene := preload("cove_grounds.gd").new().compile(terrain,deck.get_world_3d().direct_space_state,local.grounds)
		assert(ResourceSaver.save(scene,OUT+"sites.scn",ResourceSaver.FLAG_COMPRESS)==OK)
		deck.free()
		terrain.free()
		packet.free()
		get_tree().quit()
		return
	for key: String in Data.data.properties:
		var path := "res://assets/puas/downtown/"+("east/" if key.begins_with("east_") else "")+key+".json"
		var plan: Dictionary = load(path).data
		if not plan.fixtures.any(Binding.Access.is_terminal):
			continue
		var host := Node3D.new()
		add_child(host)
		var pose: Array = Data.data.placements[key]
		var source := Transform3D(Basis(Vector3.UP,deg_to_rad(plan.yaw)),Layout.point(plan.origin))
		host.transform = Transform3D(Basis(Vector3.UP,deg_to_rad(pose[3])),Layout.point(pose))
		var frame := host.transform * source.affine_inverse()
		for sheet: Dictionary in Binding._charts(plan):
			sheet.path = OUT+sheet.path.get_file()
			assert(Binding._bake_plan(host,plan,sheet,frame),key)
		host.free()
	var cuts := PackedVector3Array()
	var placements := {}
	for cut: Array in local.cuts:
		cuts.append(Layout.point(cut))
	var axes := Basis(Vector3.UP,deg_to_rad(128.65))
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
	var world := damage.get_world_3d().direct_space_state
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
		placements[label] = Transform3D(axes,dst-axes*center)
		for x in range(int(dst.x)-44,int(dst.x)+45,4):
			for z in range(floori(dst.z/4)*4-44,floori(dst.z/4)*4+45,4):
				var grid := Vector3(x,dst.y,z)
				var d := grid.distance_to(dst)/radius
				if d>=1.22:
					continue
				var probe := center+axes.inverse()*(grid-dst)
				var hit := world.intersect_ray(PhysicsRayQueryParameters3D.create(probe+Vector3.UP*50,probe-Vector3.UP*20,1))
				if hit:
					grid.y = hit.position.y+dst.y-rim
					grid.y += lerpf(-1.8,.18,smoothstep(.80,1.15,d))
					cuts.append(grid)
	damage.free()
	packet.set_meta("ruins",placements)
	packet.name = "LocalStreets"
	for id: String in local.tiles:
		build_tile(id,local.tiles[id],local.vertices)
	add_child(packet)
	await get_tree().physics_frame
	await get_tree().physics_frame
	var grade := Resource.new()
	grade.set_meta("cuts",cuts)
	grade.set_meta("mask",local.mask)
	var fittings := []
	for row: Array in local.fittings:
		var p := Vector3(row[1],290,row[2])
		var hit := world.intersect_ray(PhysicsRayQueryParameters3D.create(p,p-Vector3.UP*110,1))
		assert(hit and hit.normal.y>.8,str(row))
		var n: Vector3 = hit.normal
		fittings.append([row[0],p.x,hit.position.y,p.z,row[3],-n.x/n.y,-n.z/n.y])
	packet.set_meta("fittings",fittings)
	terrain.grade_streets(cuts)
	grade.set_meta("trees",local.grounds.trees)
	grade.set_meta("herbs",local.grounds.herbs)
	var sites := preload("cove_grounds.gd").new().compile(terrain,world,local.grounds)
	assert(ResourceSaver.save(sites,OUT+"sites.scn",ResourceSaver.FLAG_COMPRESS)==OK)
	remove_child(packet)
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


func build_tile(id: String, surfaces: Dictionary, vertices: Array) -> void:
	var mesh := ArrayMesh.new()
	var batches := {}
	for name_: String in surfaces:
		var finish := "asphalt" if name_ in ["yellow","white"] else name_
		var data: Array = batches.get_or_add(finish,[PackedVector3Array(),PackedVector2Array(),PackedInt32Array()])
		var mapping := {}
		var paint := 2. if name_=="white" else (1. if name_=="yellow" else 0.)
		for i in surfaces[name_]:
			if not mapping.has(i):
				var point: Array = vertices[int(i)]
				mapping[i] = data[0].size()
				data[0].append(Layout.point(point))
				data[1].append(Vector2(paint,point[3]))
			data[2].append(mapping[i])
	for finish: String in batches:
		var data: Array = batches[finish]
		var normals := PackedVector3Array()
		normals.resize(data[0].size())
		var indices: PackedInt32Array = data[2]
		var xyz: PackedVector3Array = data[0]
		for i in range(0,indices.size(),3):
			var a := xyz[indices[i]]
			var n := (xyz[indices[i+2]]-a).cross(xyz[indices[i+1]]-a).normalized()
			for j in 3:
				normals[indices[i+j]] += n
		for i in normals.size():
			normals[i] = normals[i].normalized()
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = xyz
		arrays[Mesh.ARRAY_NORMAL] = normals
		arrays[Mesh.ARRAY_TEX_UV] = data[1]
		arrays[Mesh.ARRAY_INDEX] = indices
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
		mesh.surface_set_name(mesh.get_surface_count()-1,finish)
	var part := MeshInstance3D.new()
	part.name = id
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
