extends SceneTree
## godot --headless --path . --script res://tools/maps/badlands/verify_flora.gd
## Drop --headless to check the renderer's scaled collision transform.
## Validate all eight nursery species, both willow meshes, and the actual
## thinning and collision logic with known, independently scaled poses.
var count := 0
var failures := 0

func _check(ok: bool, message: String) -> void:
	count += 1
	if not ok:
		printerr("FAIL ",message)
		failures += 1

func _initialize() -> void:
	await process_frame
	var factory = load("res://scripts/world/badlands/bend_flora.gd")
	for i in [0,1,2,3,5,6,7,8,10]:
		var nursery = factory.new()
		var mesh: ArrayMesh = nursery.build(i%10,i==10)
		var label := "kind %d " % i
		var bounds := mesh.get_aabb()
		_check(bounds.position.y<0. and bounds.end.y>.31,label+"ground contact")
		_check(bounds.end.y<(5.9 if i%10==0 else 1.55),label+"height")
		var mat: ShaderMaterial = mesh.surface_get_material(0)
		for key in ["pigment","arm","relief","cloud_field"]:
			_check(mat.get_shader_parameter(key) is Texture2D,label+key)
		var full: PackedInt32Array = nursery._full
		var far: PackedInt32Array = nursery._coarse
		_check(far.size()>0 and far.size()<full.size(),label+"LOD reduction")
		_check(full.size()%3==0 and far.size()%3==0,label+"complete triangles")
		var vertices: PackedVector3Array = nursery._vertices
		var normals: PackedVector3Array = nursery._normals
		var valid := true
		for j in vertices.size():
			if not vertices[j].is_finite() or not normals[j].is_normalized():
				valid = false
				break
		_check(valid,label+"surface frame")
		for j in far:
			if j<0 or j>=vertices.size():
				valid = false
				break
		_check(valid,label+"reduced indices")
		print(label,full.size()/3," full, ",far.size()/3," reduced, ",bounds)
	var plants = load("res://scripts/world/badlands/vegetation.gd").new()
	root.add_child(plants)
	plants.prepare()
	var buffer := PackedFloat32Array()
	for j in 6:
		buffer.append_array(PackedFloat32Array([1.5,0,0,float(j)*3.,0,.8,0,0,0,0,1.5,0]))
	for level in 4:
		plants._quality = level
		var near_view: MultiMeshInstance3D = plants.populate(0,buffer)
		var far_view := near_view.get_node(near_view.visibility_parent) as MultiMeshInstance3D
		_check(far_view.multimesh.mesh==plants._crown,"distant crown binding")
		_check(near_view.multimesh.mesh.surface_get_material(0)==plants._crown.surface_get_material(0),"willow reach shared")
		_check(far_view.multimesh.instance_count==6,"willow population")
		var body := near_view.get_child(0)
		_check(body.get_child_count()==6,"willow collision count")
		var shape: CylinderShape3D = body.get_child(0).shape
		# The dummy renderer discards MultiMesh transform buffers.
		if DisplayServer.get_name()=="headless":
			_check(is_equal_approx(shape.radius,.16) and is_equal_approx(shape.height,1.95),"nominal trunk")
		else:
			_check(is_equal_approx(shape.radius,.24) and is_equal_approx(shape.height,1.56),"trunk scale")
			_check(is_equal_approx(body.get_child(5).position.x,15.),"trunk position")
		for k in [1,2,3,5]:
			var cell: MultiMeshInstance3D = plants.populate(k,buffer)
			_check(cell.multimesh.instance_count==[2,3,6,6][level],"thinning tier %d" % level)
			_check(cell.get_child_count()==0,"nonblocking undergrowth")
	# Use one batch in every wash slot. Verify the three local forms and
	# the three delegated kinds without touching deployed terrain data.
	var wash = load("res://scripts/world/badlands/wash_flora.gd").new()
	root.add_child(wash)
	var stream := StreamPeerBuffer.new()
	for i in 6:
		stream.put_8(i+1)
		stream.put_32(buffer.size()*4)
		stream.put_data(buffer.to_byte_array())
	stream.put_8(0)
	stream.seek(0)
	var prior := {}
	for k in [2,4,5]:
		prior[k] = plants._groups[k].get_child_count()
	wash.populate(stream,plants)
	_check(stream.get_position()==stream.get_size(),"wash stream consumed")
	for k in [0,1,5]:
		var patch: MultiMeshInstance3D = wash.groups[k].get_child(0)
		var material: ShaderMaterial = patch.multimesh.mesh.surface_get_material(0)
		_check(material.get_shader_parameter("kind")==wash.FORMS[k],"wash form %d" % k)
		_check(is_equal_approx(patch.visibility_range_end,material.get_shader_parameter("reach")+92.),"wash reach")
		_check(patch.get_child_count()==0,"nonblocking wash")
	for k in [2,4,5]:
		_check(plants._groups[k].get_child_count()==prior[k]+1,"delegated batch %d" % k)
	wash.free()
	plants.free()
	print("River Bend plants ",count," checks, ",failures," failures")
	quit(int(failures>0))
