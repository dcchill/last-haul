extends RefCounted
## Surface dressing at measured drainage and wall interfaces. The source
## props retain their original size; none is an interaction or loot source.
const History := preload("res://scripts/world/puas/city_history.gd")
const DATA := preload("res://data/puas/woodlands/district.json")
const MASKS := preload("res://assets/puas/woodlands/weather/register.json")
const PIPE := "pbr_metal_painted_grey@rusted"
const STRAP := "pbr_steel_dark@aged"
const SEALS := "pbr_steel_blued@aged"
# These accessible service properties have an exposed masonry side or rear.
const LEADERS := ["main_1801","main_1813","east_main_freshet","east_main_davis",
	"east_main_halyard","east_main_turn","cary_bonded","east_s13_exchange","east_cary_hicks"]
var leaves: ArrayMesh
var ivy: ArrayMesh
var batches := {}


func _dry_leaves() -> ArrayMesh:
	if leaves:
		return leaves
	# The approved puddle contains separate leaf, paper and water surfaces.
	# Reuse its actual foliage geometry for dry accumulations at the inlets.
	var source := History.prop("puddle_with_leaves_and_litter")
	leaves = ArrayMesh.new()
	for slot in source.get_surface_count():
		var mat := source.surface_get_material(slot)
		if "foliage_dry" in mat.resource_name:
			leaves.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,source.surface_get_arrays(slot))
			leaves.surface_set_material(0,mat)
			break
	return leaves


func _queue(mesh: Mesh, position: Vector3, axes: Basis, scale_factor: float) -> void:
	var box := mesh.get_aabb()
	var frame := axes.scaled_local(Vector3.ONE*scale_factor)
	var origin := position-frame*Vector3(0.,box.position.y,0.)
	var cell := Vector3(floorf(position.x/64.)*64.+32.,224.,floorf(position.z/64.)*64.+32.)
	var group: Dictionary = batches.get_or_add(cell,{})
	group.get_or_add(mesh,[]).append(Transform3D(frame,origin-cell))


func _publish(parent: Node3D) -> void:
	for cell: Vector3 in batches:
		for mesh: Mesh in batches[cell]:
			var transforms: Array = batches[cell][mesh]
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.mesh = mesh
			mm.instance_count = transforms.size()
			for i in transforms.size():
				mm.set_instance_transform(i,transforms[i])
			var node := MultiMeshInstance3D.new()
			node.name = "DrainageAndVerge"
			node.position = cell
			node.multimesh = mm
			DistanceFade.settle(node,94.,12.)
			parent.add_child(node)
	batches.clear()


func drains(parent: Node3D, fittings: Array) -> void:
	var leaf := _dry_leaves()
	var paper := History.prop("papers_caught_against_obstacles")
	var cans := History.prop("crushed_cans_in_dirt")
	var twigs := History.prop("broken_branches_and_twigs")
	var occupied := 0
	var rng := RandomNumberGenerator.new()
	for row: Array in fittings:
		if row[0]!="drain":
			continue
		rng.seed = hash(Vector2(row[1],row[3]))
		if rng.randf()<.19:
			continue
		var p := Vector3(row[1],row[2],row[3])
		var n := Vector3(-row[5],1.,-row[6]).normalized()
		var axes := Basis(Quaternion(Vector3.UP,n))*Basis(Vector3.UP,row[4])
		var side := -1. if rng.randf()<.5 else 1.
		# Accumulations lie along the long axis of the actual drain opening,
		# with an occasional sheet of paper trapped against its outside rim.
		for i in rng.randi_range(2,3):
			var q := p+axes*Vector3(side*rng.randf_range(.39,.96),.012,rng.randf_range(-.19,.20))
			var mesh: Mesh = leaf if leaf.get_surface_count() else twigs
			_queue(mesh,q,axes*Basis(Vector3.UP,rng.randf_range(-.55,.55)),rng.randf_range(.54,.98))
		if rng.randf()<.47:
			var mesh: Mesh = paper if rng.randf()<.72 else cans
			var q := p+axes*Vector3(-side*.72,.009,.03)
			_queue(mesh,q,axes*Basis(Vector3.UP,rng.randf_range(-.75,.75)),rng.randf_range(.73,1.06))
		occupied += 1
	_publish(parent)
	print("COVE fidelity drainage ",occupied,"/",fittings.filter(func(row): return row[0]=="drain").size())


func market_joints(parent: Node3D, terrain: DemTerrain, joints: PackedVector3Array) -> void:
	var plants: Dictionary = terrain._plants.meshes
	var leaf := _dry_leaves()
	var rng := RandomNumberGenerator.new()
	rng.seed = 1801
	for p in joints:
		var rot := Basis(Vector3.UP,rng.randf()*TAU)
		_queue(plants.tuft0,p-Vector3.UP*.013,rot,rng.randf_range(.37,.78))
		if rng.randf()>.42:
			_queue(plants.nettle1,p-Vector3.UP*.012,rot,rng.randf_range(.33,.52))
		if leaf.get_surface_count()>0 and rng.randf()>.38:
			_queue(leaf,p+Vector3.UP*.009,rot,rng.randf_range(.44,.8))
	_publish(parent)


func yards(blocks: Node3D, terrain: DemTerrain) -> void:
	var plants: Dictionary = terrain._plants.meshes
	var rng := RandomNumberGenerator.new()
	var leaf := _dry_leaves()
	var count := 0
	for key: String in DATA.data.grey:
		var pin: Array = DATA.data.grey[key]
		var site: Dictionary = DATA.data.sites[key]
		if key.hash()%6!=5 or key in ["house_395_1055","house_474_1063","house_429_978","house_373_916"]:
			_beds(blocks.get_node(key),terrain,site,key.hash())
		if not pin[6]:
			continue
		rng.seed = key.hash()
		if rng.randf()<.20:
			continue
		var body := blocks.get_node(key) as StaticBody3D
		var side := -1. if rng.randf()<.5 else 1.
		var toe := Vector3(side*(float(site.width)*.5+.18),0.,float(site.depth)*.5-rng.randf_range(.3,1.6))
		for i in rng.randi_range(3,7):
			var pos := body.transform*(toe+Vector3(side*rng.randf_range(.09,.65),0.,rng.randf_range(-1.35,.55)))
			pos.y = terrain.height_at(pos.x,pos.z)
			if absf(pos.y-body.position.y)>1.1:
				continue
			var choice := "nettle1" if i%3!=0 else "tuft0"
			_queue(plants[choice],pos-Vector3.UP*.025,Basis(Vector3.UP,rng.randf()*TAU),rng.randf_range(.85,1.65))
		if leaf.get_surface_count()>0:
			var p := body.transform*toe
			p.y = terrain.height_at(p.x,p.z)+.014
			_queue(leaf,p,body.basis*Basis(Vector3.UP,rng.randf()*TAU),.86)
		count += 1
	_publish(blocks)
	print("COVE fidelity residential corners ",count)


func _existing_leader(host: Node3D, x: float, z: float, height: float) -> bool:
	var bins := [false,false,false,false]
	for part: Node in host.get_children():
		if not part is MeshInstance3D or part.name in [&"Shell",&"Lime",&"Coating",&"Glazing",&"Interiors"]:
			continue
		var xf: Transform3D = part.transform
		var box: AABB = xf*part.get_aabb()
		if box.position.x>x+.46 or box.end.x<x-.46 or box.position.z>z-.025 or box.end.z<z-.56:
			continue
		for slot in part.mesh.get_surface_count():
			var vertices: PackedVector3Array = part.mesh.surface_get_arrays(slot)[Mesh.ARRAY_VERTEX]
			for vertex in vertices:
				var v: Vector3 = xf*vertex
				if absf(v.x-x)<.46 and v.z<z-.025 and v.z>z-.56 and v.y>.46 and v.y<height-.35:
					bins[clampi(int(v.y/height*4.),0,3)] = true
		if bins.count(true)>=3:
			return true
	return false


func _ivy() -> ArrayMesh:
	if ivy:
		return ivy
	var source := History.prop("wall_ivy")
	ivy = ArrayMesh.new()
	# Retain the original rooted woody runners; replace the flat colored
	# leaf triangles with curved photographic leaf sprays.
	for slot in source.get_surface_count():
		var mat := source.surface_get_material(slot)
		if "wood" in mat.resource_name:
			ivy.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,source.surface_get_arrays(slot))
			ivy.surface_set_material(0,mat)
	var atlas := SurfaceTool.new()
	atlas.begin(Mesh.PRIMITIVE_TRIANGLES)
	var leaf := ShaderMaterial.new()
	leaf.shader = preload("res://shaders/cove_understory.gdshader")
	leaf.set_shader_parameter("pigment",preload("res://assets/terrain/cove/canopy/palmate_Diffuse.png"))
	leaf.set_shader_parameter("relief",preload("res://assets/terrain/cove/canopy/palmate_nor_gl.jpg"))
	leaf.set_shader_parameter("arm",preload("res://assets/terrain/cove/canopy/palmate_arm.jpg"))
	leaf.set_shader_parameter("cloud_field",ZoneOutdoor._clouds())
	leaf.set_shader_parameter("live",true)
	leaf.set_shader_parameter("brush",true)
	leaf.set_shader_parameter("wall_vine",true)
	leaf.set_shader_parameter("fade_far",Vector2(44.,61.))
	atlas.set_material(leaf)
	var rng := RandomNumberGenerator.new()
	rng.seed = 8064
	for stem in 4:
		var x := -.29+stem*.17
		var h := .93+.1*stem
		for i in range(1,8):
			var root := Vector3(x+.048*sin(i*1.3+stem),h*i/7.,.022+.014*sin(i*.7)**2)
			var card := Basis.from_euler(Vector3(rng.randf_range(-.29,.16),rng.randf_range(-.32,.32),
				(-1. if (i+stem)%2==0 else 1.)*rng.randf_range(.25,.78)))
			var size := Vector2(rng.randf_range(.19,.27),rng.randf_range(.23,.32))
			var tile := rng.randi_range(0,3)
			for row in 2:
				for col in 2:
					for index: Vector2 in [Vector2(0,0),Vector2(1,0),Vector2(1,1),Vector2(0,0),Vector2(1,1),Vector2(0,1)]:
						var q := (Vector2(col,row)+index)*.5
						var point := Vector3((q.x-.5)*size.x,q.y*size.y,.031*sin(q.x*PI)*sin(q.y*PI))
						atlas.set_uv((Vector2(tile%2,floori(tile/2.))+Vector2(q.x,1.-q.y))*.5)
						atlas.add_vertex(root+card*point)
	atlas.generate_normals()
	atlas.generate_tangents()
	atlas.index()
	atlas.commit(ivy)
	ivy.resource_name = "Woodlands climbing foliage"
	return ivy


func scanned_plants(terrain: DemTerrain) -> Dictionary:
	return {"wall_ivy":_ivy(),"foundation_broadleaf_weeds":terrain._plants.meshes.nettle1,
		"shaded_fern_cluster":terrain._plants.meshes.fern1,"dry_grass_tufts":terrain._plants.meshes.tuft0}


func study_plants(blocks: Node3D, terrain: DemTerrain) -> void:
	var replacement := scanned_plants(terrain)
	for node: MultiMeshInstance3D in blocks.find_children("*","MultiMeshInstance3D",true,false):
		var key := node.multimesh.mesh.resource_name
		if replacement.has(key):
			node.multimesh.mesh = replacement[key]


# Probe the already installed masonry body at several heights. Avoid openings
# and party walls, and use the actual roof elevation instead of a standard pipe.
func leaders(group: Dictionary) -> void:
	for key: String in group:
		if key not in LEADERS:
			continue
		var host: Node3D = group[key].host
		var plan: Dictionary = group[key].plan
		var dims: Array = MASKS.data[key].bounds
		var height: float = float(MASKS.data[key].height)-.75
		var corners := [float(dims[0])+.54,float(dims[2])-.54]
		var found := false
		# The roof is drained on service elevations. Leave the designed street
		# cornices, entries, signage and shopfronts intact.
		for x: float in corners:
			var z := float(dims[1])
			if _existing_leader(host,x,z,height):
				continue
			var clear := true
			for opening: Dictionary in plan.openings:
				if opening.wall=="rear" and "exterior" in [opening.a,opening.b] and absf(opening.at[0]-x)<opening.width*.5+.22:
					clear = false
					break
			if not clear:
				continue
			var world := host.get_world_3d().direct_space_state
			for y: float in [.67,height*.5,height-.28]:
				var wall := host.to_global(Vector3(x,y,z))
				var hit := world.intersect_ray(PhysicsRayQueryParameters3D.create(wall-host.global_basis.z*.85,wall+host.global_basis.z*.23,1))
				if not hit or hit.collider.get_parent()!=host or hit.normal.dot(-host.global_basis.z)<.91:
					clear = false
					break
			if not clear:
				continue
			var mesh := MeshKit.new()
			var pipe_z := z-.105
			var lower := Vector3(x,.26,pipe_z)
			var upper := Vector3(x,height-.31,pipe_z)
			mesh.tube(PIPE,lower,upper,.048,.048,16)
			mesh.tube(PIPE,upper,upper+Vector3(0,.31,.145),.048,.048,16)
			mesh.tube(PIPE,lower,lower+Vector3(0,-.22,-.19),.048,.048,16)
			mesh.tube(SEALS,lower+Vector3(0,-.22,-.19),lower+Vector3(0,-.24,-.22),.052,.052,16,false)
			for i in range(ceili(height/1.7)):
				var y := minf(.43+i*1.7,height-.68)
				var p := Vector3(x,y,pipe_z)
				mesh.cyl(STRAP,p,.056,.034,18)
				mesh.box(STRAP,Vector3(x,y,z-.007),Vector3(.15,.059,.034),.008)
				for side in [-1.,1.]:
					mesh.tube(SEALS,Vector3(x+side*.056,y,z-.026),Vector3(x+side*.056,y,z-.045),.008,.008,8)
				mesh.tube(STRAP,p+Vector3.LEFT*.049,p+Vector3.LEFT*.049+Vector3.BACK*.087,.013,.013,8)
			var part := mesh.build_instance()
			part.name = "RoofRainLeader"
			DistanceFade.settle(part,112.,15.)
			host.add_child(part)
			found = true
			print("COVE fidelity leader ",key," ",x," ",z)
			break
		if not found:
			print("COVE fidelity leader omitted, no surveyed clear wall: ",key)


# Planting beds under the drip edge, with a taller volunteer at the far
# end. Keep the steps, loading doors and drive turning space clear.
func _beds(body: Node3D,terrain: DemTerrain,site: Dictionary,seed_value: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var half: float = site.width*.5
	var front: float = site.depth*.5
	var home: bool = site.use=="house"
	var plants: Dictionary = terrain._plants.meshes
	for side in [-1.,1.]:
		if side<0. and body.name==&"house_429_978":
			continue
		var density := rng.randf_range(.52,1.16)
		for i in (19 if home else 8):
			var x: float = side*(rng.randf_range(1.55,half+.29) if home else half-rng.randf_range(.21,.94))
			var z := front+(rng.randf_range(1.84,2.95) if home else rng.randf_range(.34,.78))
			if i<4:
				x = side*(half-.27)
				z = front+(.28 if not home else 1.86)+rng.randf_range(.13,.58)
			var p := body.transform*Vector3(x,0.,z)
			p.y = terrain.height_at(p.x,p.z)
			if absf(p.y-body.position.y)>1.:
				continue
			var kind := "edge_brush" if i<3 else ("nettle1" if i%3==1 else "tuft0")
			var reach := rng.randf_range(.79,1.53)*density
			if not home:
				reach *= .68
			_queue(plants[kind],p-Vector3.UP*.035,Basis(Vector3.UP,rng.randf()*TAU),reach)
		if home and half>3.:
			var corner := Vector3(side*(half-1.06),-.003,front+.72)
			_queue(_dry_leaves(),body.transform*corner,body.basis,.99)
