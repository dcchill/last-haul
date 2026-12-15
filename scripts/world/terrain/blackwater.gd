extends Node3D
## Visual layer only. Keep all ground shapes, water cells, navigation and interaction nodes.
const Plants := preload("res://scripts/world/terrain/cove_plants.gd")
const SURFACES := {
	"asphalt":"pbr_asphalt", "gravel":"pbr_gravel", "dirt":"pbr_soil",
	"wood":"pbr_planks_dark@weathered", "wood_dark":"pbr_wood_dark@weathered",
	"plywood":"pbr_planks_grey@weathered", "concrete":"pbr_concrete@weathered",
	"concrete_dark":"pbr_concrete_dark@weathered", "steel":"pbr_steel_galvanised@rusted"
}

func build(zone: ZoneOutdoor) -> void:
	var ground := ShaderMaterial.new()
	ground.shader = preload("res://shaders/blackwater_ground.gdshader")
	for layer in ["sward","earth","duff"]:
		for suffix in ["","_n","_orm"]:
			ground.set_shader_parameter(layer+suffix,load("res://assets/terrain/cove/"+layer+suffix+".jpg"))
	var climate: Dictionary = zone.conditions.get("climate",{})
	if climate.get("precip","") == "rain":
		ground.set_shader_parameter("rain",climate.get("precip_rate",0.0))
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
			for i in model.mesh.get_surface_count():
				var key: String = model.mesh.surface_get_name(i)
				if SURFACES.has(key):
					model.set_surface_override_material(i,PbrLib.get_mat(SURFACES[key]))
				elif key == "sand" and model.mesh.resource_path.get_file().begins_with("everglades_ground_sand_"):
					beaches.append(model)
	_beaches(beaches,ground)
	_cover()

func _beaches(beaches: Array, ground: ShaderMaterial) -> void:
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
	var sand := ground.duplicate() as ShaderMaterial
	sand.set_shader_parameter("beach",true)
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
	water.shader = preload("res://shaders/cove_water.gdshader")
	water.set_shader_parameter("ripples",load("res://assets/terrain/cove/earth_n.jpg"))
	for child in body.get_children():
		if child is MeshInstance3D:
			child.material_override = water

func _cover() -> void:
	var reach: float = [26.0,34.0,45.0,53.0][Graphics.level("vegetation",3)]
	var plants := Plants.new(reach,90.0,230.0)
	preload("res://scripts/world/terrain/blackwater_trees.gd").new().dress(get_parent(),plants)
	var data := load("res://scenes/maps/everglades/meshes/cover.res")
	for tile: Vector3i in data.tiles:
		var buf: PackedFloat32Array = data.tiles[tile]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = plants.ground[tile.z]
		mm.instance_count = buf.size()/12
		mm.buffer = buf
		var node := MultiMeshInstance3D.new()
		node.multimesh = mm
		node.visibility_range_end = reach+25.0
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)
