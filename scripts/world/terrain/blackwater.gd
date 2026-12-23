extends Node3D
## Visual layer only. Keep all ground shapes, water cells, navigation and interaction nodes.
const Plants := preload("res://scripts/world/terrain/cove_woodlot.gd")
const Recovery := preload("res://scripts/world/terrain/cove_recovery.gd")
const SURFACES := {
	"asphalt":"pbr_asphalt", "gravel":"pbr_gravel", "dirt":"pbr_soil",
	"wood":"pbr_planks_dark@weathered", "wood_dark":"pbr_wood_dark@weathered",
	"plywood":"pbr_planks_grey@weathered", "concrete":"pbr_concrete@weathered",
	"concrete_dark":"pbr_concrete_dark@weathered", "steel":"pbr_steel_galvanised@rusted"
}

const BASIN := preload("res://assets/terrain/blackwater/basin.res")
const RECOVERY := "res://assets/terrain/cove/woodlot/recovery/"
const SCANS := {"field":"sparse_grass","peat":"forest_ground_05","litter":"forest_leaves_04",
	"rut":"stony_dirt_path","chips":"gravel_ground_01","road":"worn_asphalt","sand":"damp_sand"}
const CORRIDOR := {"dirt":2,"asphalt":3,"gravel":4,"paint_white":6,"road_line":7}
var rain := 0.

func _ground() -> Array[ShaderMaterial]:
	var base := ShaderMaterial.new()
	base.shader = preload("res://shaders/blackwater_ground.gdshader")
	base.set_shader_parameter("basin",BASIN)
	base.set_shader_parameter("rain",rain)
	for layer: String in SCANS:
		var coast := layer=="sand"
		var root := "res://assets/third_party/polyhaven/damp_sand/" if coast else RECOVERY
		var suffix := ["_albedo","_normal","_orm"] if coast else ["_diffuse","_nor_gl","_arm"]
		for i in 3:
			var path: String = root+SCANS[layer]+suffix[i]+".jpg"
			var scan := load(path) as Texture2D
			assert(scan,"Missing basin scan "+path)
			base.set_shader_parameter(layer+["_c","_n","_a"][i],scan)
	var layers: Array[ShaderMaterial] = [base]
	for i in range(1,9):
		var copy: ShaderMaterial = base.duplicate()
		copy.set_shader_parameter("surface",i)
		layers.append(copy)
	return layers

func build(zone: ZoneOutdoor) -> void:
	var climate: Dictionary = zone.conditions.get("climate",{})
	if climate.get("precip","") == "rain":
		rain = climate.get("precip_rate",0.)
	var layers := _ground()
	var ground := layers[0]
	for tile in zone.get_node("RiverGround").get_children():
		if tile is MeshInstance3D:
			tile.material_override = ground
		elif tile is WaterBody:
			if tile.is_node_ready():
				_water(tile)
			else:
				tile.ready.connect(_water.bind(tile),CONNECT_ONE_SHOT)
	var beaches := []
	for model in zone.find_children("*","MeshInstance3D",true,false):
		if model is MapMesh:
			if model.mesh.resource_path.get_file() in ["footbridge_west_mesh.res","footbridge_east_mesh.res"]:
				preload("res://scripts/world/terrain/blackwater_crossing.gd").fit(model)
				continue
			for i in model.mesh.get_surface_count():
				var key: String = model.mesh.surface_get_name(i)
				var file: String = model.mesh.resource_path.get_file()
				if file in ["everglades_ground_roads.res","wilds_roads.res","highway_bridge_mesh.res"] and CORRIDOR.has(key):
					model.set_surface_override_material(i,layers[CORRIDOR[key]])
				elif file=="everglades_ground_yard.res" and key=="gravel":
					model.set_surface_override_material(i,layers[5])
				elif file=="grounds_paving.res" and key.begins_with("pbr_asphalt"):
					model.set_surface_override_material(i,layers[8])
				elif SURFACES.has(key):
					model.set_surface_override_material(i,PbrLib.get_mat(SURFACES[key]))
				elif key == "sand" and model.mesh.resource_path.get_file().begins_with("everglades_ground_sand_"):
					beaches.append(model)
	_beaches(beaches,layers[1])
	_cover()

func _beaches(beaches: Array, sand: ShaderMaterial) -> void:
	# Six triangles meet at every interior vertex of the terrain grid.
	# Count across chunks so the sand fades only at the actual beach boundary.
	var adjacent := {}
	for beach: MapMesh in beaches:
		var arrays := beach.mesh.surface_get_arrays(0)
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var indices = arrays[Mesh.ARRAY_INDEX]
		for i in (indices.size() if indices != null else points.size()):
			var p := points[indices[i] if indices != null else i]
			adjacent[p] = adjacent.get(p,0)+1
	for beach: MapMesh in beaches:
		var arrays := beach.mesh.surface_get_arrays(0)
		var mask := PackedColorArray()
		for p in arrays[Mesh.ARRAY_VERTEX]:
			mask.append(Color.WHITE if adjacent.get(p,0) == 6 else Color.BLACK)
		arrays[Mesh.ARRAY_COLOR] = mask
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
		mesh.surface_set_name(0,"sand")
		mesh.surface_set_material(0,sand)
		beach.mesh = mesh

func _water(body: WaterBody) -> void:
	var water := ShaderMaterial.new()
	water.shader = preload("res://shaders/blackwater_tide.gdshader")
	water.set_shader_parameter("basin",BASIN)
	water.set_shader_parameter("rain",rain)
	for child in body.get_children():
		if child is MeshInstance3D:
			child.material_override = water

func _cover() -> void:
	var reach: float = [32.,41.,54.,62.][Graphics.level("vegetation",3)]
	var plants := Plants.new(reach)
	Recovery.install(plants,reach)
	# The basin has roughly one grass root per square metre, including
	# open, wet margins. Keep a continuous stand throughout the near band.
	plants.palette.pasture.set_shader_parameter("fade_near",Vector2.ZERO)
	plants.palette.edge_brush.set_shader_parameter("fade_far",DistanceFade.band(reach))
	plants.apply_rain(rain)
	_fords(plants.meshes.scree)
	preload("res://scripts/world/terrain/blackwater_trees.gd").new().dress(get_parent(),plants,rain)
	var data := load("res://scenes/maps/everglades/meshes/cover.res")
	# Retain every surveyed root, the equipment exclusions and the dry route.
	# Separate wind-bent blades on the nearest patches from the wider stand.
	for tile: Vector3i in data.tiles:
		var buf: PackedFloat32Array = data.tiles[tile]
		var key := posmod(tile.x*7+tile.y*13,3)
		var kind: String = ["pasture"+str(key),"fern"+str(key),"edge_brush","","","scree"][tile.z]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = plants.meshes[kind]
		mm.instance_count = buf.size()/12
		mm.buffer = buf
		var node := MultiMeshInstance3D.new()
		node.multimesh = mm
		node.visibility_range_end = reach+25.0
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)
		if tile.z==0:
			_stems(node,buf,plants.meshes["basal"+str(key)])

# Keep the same roots at both distances. Split only the close geometry
# so a tile corner seven metres away needn't submit 32 m of fine blades.
func _stems(tile: Node, buf: PackedFloat32Array, mesh: Mesh) -> void:
	var cells := {}
	# Add the individual seed stems to every third root. The full stand
	# still covers all positions and does not recede under the player's feet.
	var origin := ZoneEverglades.BOUNDS.position
	for j in range(0,buf.size(),36):
		var index := Vector2i(floori((buf[j+3]-origin.x)/16.),floori((buf[j+11]-origin.y)/16.))
		if not cells.has(index):
			cells[index] = PackedFloat32Array()
		cells[index].append_array(buf.slice(j,j+12))
	for group: PackedFloat32Array in cells.values():
		var stems := MultiMeshInstance3D.new()
		var patch := MultiMesh.new()
		patch.transform_format = MultiMesh.TRANSFORM_3D
		patch.mesh = mesh
		patch.instance_count = group.size()/12
		patch.buffer = group
		stems.multimesh = patch
		stems.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		stems.visibility_range_end = Recovery.CLOSE.y+13.
		tile.add_child(stems)

# The two baked crossing resources reserve twenty triangles per marker.
# Use those dimensions and centres for submerged rock, leaving the painted
# bank stakes, walkable heights, river limits and landmarks alone.
func _fords(stone: ArrayMesh) -> void:
	var shapes: Array[Transform3D] = []
	for node in get_parent().find_children("*","MapMesh",true,false):
		if node.mesh.resource_path.get_file() not in ["wilds_fords.res","ford_markers_mesh.res"]:
			continue
		var source: ArrayMesh = node.mesh
		var posts := ArrayMesh.new()
		for i in source.get_surface_count():
			var key := source.surface_get_name(i)
			var arrays := source.surface_get_arrays(i)
			if key!="concrete_dark":
				posts.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
				posts.surface_set_name(posts.get_surface_count()-1,key)
				posts.surface_set_material(posts.get_surface_count()-1,node.get_active_material(i))
				continue
			var positions: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var idx = arrays[Mesh.ARRAY_INDEX]
			var count: int = positions.size() if idx==null else idx.size()
			assert(count%60==0,"Changed ford marker topology")
			for start in range(0,count,60):
				var bounds := AABB()
				for j in range(start,start+60):
					var q: Vector3 = positions[j if idx==null else idx[j]]
					bounds = AABB(q,Vector3.ZERO) if j==start else bounds.expand(q)
				var base := stone.get_aabb()
				var axis := Basis(Vector3.UP,start*.0401).scaled_local(bounds.size/base.size)
				shapes.append(node.global_transform*Transform3D(axis,bounds.get_center()-axis*base.get_center()))
		node.mesh = posts
		for i in posts.get_surface_count():
			node.set_surface_override_material(i,null)
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.mesh = stone.duplicate()
	var material: ShaderMaterial = stone.surface_get_material(0).duplicate()
	material.set_shader_parameter("fade_far",DistanceFade.band(144.))
	batch.mesh.surface_set_material(0,material)
	batch.instance_count = shapes.size()
	for i in shapes.size():
		batch.set_instance_transform(i,shapes[i])
	var display := MultiMeshInstance3D.new()
	display.name = "FordStones"
	display.multimesh = batch
	add_child(display)
