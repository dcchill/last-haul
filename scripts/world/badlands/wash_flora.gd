extends Node3D
## Original, solid pads and folded strap leaves. The same mesh is reused
## across a size cohort. The survey chooses soil, grade and exposure.
const REACH := [84.,105.,0.,0.,0.,88.]
const Flora := preload("res://scripts/world/badlands/bend_flora.gd")
const FORMS := [Flora.PEAR,Flora.YUCCA,-1,-1,-1,Flora.RUSH]
var materials: Array[ShaderMaterial] = []
var groups: Array[Node3D] = []

func populate(stream: StreamPeerBuffer, stock: Node3D) -> void:
	var meshes: Array[ArrayMesh] = []
	for k in REACH.size():
		var group := Node3D.new()
		add_child(group)
		groups.append(group)
		if REACH[k]==0.:
			meshes.append(null)
			materials.append(null)
			continue
		var mesh := Flora.new().build(FORMS[k])
		meshes.append(mesh)
		materials.append(mesh.surface_get_material(0))
	var quality := Graphics.level("vegetation",3)
	while true:
		var k := stream.get_8()-1
		if k<0:
			break
		var buf: PackedFloat32Array = stream.get_data(stream.get_32())[1].to_float32_array()
		if not meshes[k]:
			# Use the existing saltbush, ricegrass and stone chip families.
			stock.populate(5 if k==3 else k,buf)
			continue
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = meshes[k]
		mm.instance_count = buf.size()/12
		mm.buffer = buf
		mm.visible_instance_count = ceili(float(mm.instance_count)/maxi(1,3-quality))
		var patch := MultiMeshInstance3D.new()
		patch.multimesh = mm
		if quality<2:
			patch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		groups[k].add_child(patch)
	Game.settings_changed.connect(_range_update)
	_range_update()

func _range_update() -> void:
	var scale := clampf(float(Graphics.setting("foliage_distance"))/100.,.5,1.5)
	for k in materials.size():
		if materials[k]:
			var reach: float = REACH[k]*scale
			materials[k].set_shader_parameter("reach",reach)
			for patch in groups[k].get_children():
				patch.visibility_range_end = reach+92.
