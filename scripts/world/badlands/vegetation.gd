extends Node3D
## River Bend wash margins, sage slopes and dry fans. The six positions
## match the survey stream. Only the willow trunks obstruct the player.
const Flora := preload("res://scripts/world/badlands/bend_flora.gd")
const NAMES := ["Red willow","Big sagebrush","Desert saltbush","Rubber rabbitbrush","Talus","Indian ricegrass"]
const REACH := [860.0,290.0,146.0,252.0,115.0,78.0]
var _plants: Array[ArrayMesh] = []
var _groups: Array[Node3D] = []
var _quality := 2
var _crown: ArrayMesh

func prepare() -> void:
	_quality = Graphics.level("vegetation",3)
	for k in NAMES.size():
		var group := Node3D.new()
		group.name = NAMES[k]
		add_child(group)
		_groups.append(group)
		var mesh: ArrayMesh
		if k == 4:
			mesh = preload("res://scripts/world/badlands/bend_shale.gd").new().build()
		else:
			mesh = Flora.new().build(k)
		_plants.append(mesh)
	_crown = Flora.new().build(Flora.WILLOW,true)
	_crown.surface_set_material(0,_plants[0].surface_get_material(0))
	_update_reach()
	Game.settings_changed.connect(_update_reach)

func _range_end(k: int) -> float:
	var scale: float = [.56,.79,1.0,1.15][_quality]
	if k!=0:
		scale *= clampf(float(Graphics.setting("foliage_distance"))/100.0,.5,1.5)
	return REACH[k]*scale

func _update_reach() -> void:
	for k in _groups.size():
		var mat := _plants[k].surface_get_material(0) as ShaderMaterial
		if mat:
			mat.set_shader_parameter("reach",_range_end(k))
		for cell: MultiMeshInstance3D in _groups[k].get_children():
			cell.visibility_range_end = _range_end(k)+_cell_radius(k)

func _cell_radius(k: int) -> float:
	# Godot culls by the centre of the whole MultiMesh, the shader by plant.
	return 285.0 if k==0 else 94.0 if k>=4 else 140.0

func populate(k: int, transforms: PackedFloat32Array) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = _plants[k]
	if k!=0 and _quality<2:
		# Thin the CPU buffer before upload. Reading transforms back from
		# the renderer one at a time stalls loading on integrated GPUs.
		var stride := 3 if _quality==0 else 2
		var subset := PackedFloat32Array()
		for start in range(0,transforms.size(),12*stride):
			subset.append_array(transforms.slice(start,start+12))
		transforms = subset
	mm.instance_count = transforms.size()/12
	mm.buffer = transforms
	var view := MultiMeshInstance3D.new()
	view.multimesh = mm
	view.visibility_range_end = _range_end(k)+_cell_radius(k)
	if k==5 or (k!=0 and _quality==0):
		view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_groups[k].add_child(view)
	if k != 0:
		return view
	var lod := MultiMeshInstance3D.new()
	var distant := MultiMesh.new()
	distant.transform_format = MultiMesh.TRANSFORM_3D
	distant.mesh = _crown
	distant.instance_count = mm.instance_count
	distant.buffer = transforms
	lod.multimesh = distant
	lod.visibility_range_begin = 350.0 if _quality>=2 else 285.0
	lod.visibility_range_begin_margin = 20
	lod.visibility_range_end = view.visibility_range_end
	lod.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_groups[0].add_child(lod)
	view.visibility_parent = view.get_path_to(lod)
	var trunks := StaticBody3D.new()
	trunks.set_meta("surface","wood")
	view.add_child(trunks)
	for i in mm.instance_count:
		var pose := mm.get_instance_transform(i)
		var shape := CylinderShape3D.new()
		shape.radius = .16*pose.basis.x.length()
		shape.height = 1.95*pose.basis.y.length()
		var trunk := CollisionShape3D.new()
		trunk.shape = shape
		trunk.position = pose.origin+Vector3.UP*(shape.height*.5-.14)
		trunks.add_child(trunk)
	return view
