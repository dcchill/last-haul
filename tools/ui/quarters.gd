extends Node
## Render-only extract of the actual level-one quarters. Keep controllers, physics
## and other floors out of the title. Use the source meshes and their materials.
const BOUNDS := AABB(Vector3(-0.08,3.94,23.94),Vector3(8.22,4.11,5.12))
var room := Node3D.new()

func _ready() -> void:
	var bunker := (load("res://scenes/maps/bunker/bunker_greybox.tscn") as PackedScene).instantiate()
	room.name = "PersonalQuarters"
	collect(bunker,Transform3D.IDENTITY)
	bunker.free()
	print("Quarters surfaces ",room.get_child_count())
	var scene := PackedScene.new()
	var err := scene.pack(room)
	if err==OK:
		err=ResourceSaver.save(scene,"res://assets/ui/quarters.scn",ResourceSaver.FLAG_COMPRESS)
	room.free()
	get_tree().quit(err)

func collect(node:Node, parent_transform:Transform3D) -> void:
	var transform := parent_transform
	if node is Node3D:
		if not node.visible:
			return
		transform *= node.transform
	if node is MeshInstance3D and node.mesh and BOUNDS.intersects(transform*node.get_aabb()):
		var piece := MeshInstance3D.new()
		piece.mesh = node.mesh
		piece.transform = transform
		piece.material_override = node.material_override
		for i in node.get_surface_override_material_count():
			piece.set_surface_override_material(i,node.get_surface_override_material(i))
		for parameter in node.get_property_list():
			var key:String=parameter.name
			if key.begins_with("instance_shader_parameters/"):
				piece.set(key,node.get(key))
		room.add_child(piece)
		piece.owner=room
	for child in node.get_children():
		collect(child,transform)
