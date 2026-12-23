extends "res://tools/architecture/survey.gd"
## Project the four original, static scatter patches once against the actual
## raid floor. Use a graphics renderer so the instance buffers can be read.
const Scatter := preload("res://addons/proton_scatter/src/scatter.gd")
const TARGET := "res://assets/terrain/blackwater/patches.scn"

func _ready() -> void:
	child_entered_tree.connect(_reproject)
	super._ready()

func _reproject(n: Node) -> void:
	if n is ZoneEverglades:
		for patch in n.get_children():
			if patch is Scatter:
				patch.force_rebuild_on_load = true

func _frames(_id: String, _dir: String) -> void:
	if DisplayServer.get_name()=="headless":
		printerr("Use a graphics renderer to bake the grass")
		errors += 1
		return
	var screen := Camera3D.new()
	add_child(screen)
	screen.current = true
	screen.position = Vector3(28,1.65,0)
	for i in 460:
		await get_tree().physics_frame
	var root := Node3D.new()
	root.name = "TidalGrass"
	var total := 0
	for patch in zone.get_children():
		if not patch is Scatter:
			continue
		var count := 0
		var group := Node3D.new()
		group.name = patch.name
		root.add_child(group)
		group.owner = root
		for chunk: MultiMeshInstance3D in patch.find_children("*","MultiMeshInstance3D",true,false):
			var mm := chunk.multimesh
			if not mm or mm.instance_count<=0:
				continue
			var copy := chunk.duplicate() as MultiMeshInstance3D
			group.add_child(copy)
			copy.owner = root
			copy.transform = zone.global_transform.affine_inverse()*chunk.global_transform
			count += mm.instance_count
			if mm.buffer.size()!=mm.instance_count*12 or mm.get_instance_transform(0).basis.determinant()==0.:
				errors += 1
		print("GRASS ",patch.name," ",group.get_child_count()," chunks ",count," instances, ",patch.transforms.size() if patch.transforms else 0," roots")
		if not patch.transforms or count!=patch.transforms.size():
			errors += 1
		total += count
	if root.get_child_count()!=4 or total==0:
		errors += 1
	if args.has("check"):
		# Match every instance against a fresh run, including any rotation
		# or scale introduced by the original scatter item and its parent.
		var saved: Node = load(TARGET).instantiate()
		for group in root.get_children():
			var previous := saved.get_node(NodePath(group.name))
			if previous.get_child_count()!=group.get_child_count():
				errors += 1
			for piece: MultiMeshInstance3D in group.get_children():
				var old := previous.get_node_or_null(NodePath(piece.name)) as MultiMeshInstance3D
				if old==null or old.multimesh.buffer!=piece.multimesh.buffer or old.transform!=piece.transform:
					errors += 1
		saved.free()
	elif not errors:
		var result := PackedScene.new()
		if result.pack(root)!=OK or ResourceSaver.save(result,TARGET,ResourceSaver.FLAG_COMPRESS)!=OK:
			errors += 1
	root.free()
	screen.free()
	print("GRASS ",total," stems, ",errors," errors")
