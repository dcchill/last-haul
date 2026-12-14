extends RefCounted
## Shared helpers for the one-off Everglades generators: scene nodes with owners,
## collision grouped by surface, and baked MeshKit meshes saved without materials.

const ROOT := "res://scenes/maps/everglades/"
const MAP := "res://scripts/world/map/"

## surface preset: [surface id, penetration resistance, thickness]
const SURFACES := {
	"masonry": ["concrete", 9999.0, 0.3],
	"partition": ["concrete", 16.0, 0.14],
	"plank": ["wood", 16.0, 0.14],
	"floor_wood": ["wood", 9999.0, 0.2],
	"floor": ["concrete", 9999.0, 0.2],
	"metal": ["metal", 9999.0, 0.2],
	"sheet": ["metal", 20.0, 0.1],
	"dirt": ["dirt", 9999.0, 0.2],
}

static func node(parent: Node, n: Node, node_name: String) -> Node:
	n.name = node_name
	parent.add_child(n, true)
	return n

static func group(parent: Node, node_name: String) -> Node3D:
	var found := parent.get_node_or_null(node_name)
	if found != null:
		return found
	return node(parent, Node3D.new(), node_name)

## A map piece of the given script, with its exported values set.
static func piece(parent: Node, script: String, node_name: String, xf: Transform3D, props := {}) -> Node3D:
	var n: Node3D = (load(MAP + script + ".gd") as GDScript).new()
	n.transform = xf
	for k in props:
		n.set(k, props[k])
	node(parent, n, node_name)
	return n

static func at(pos: Vector3, yaw_deg := 0.0) -> Transform3D:
	return Transform3D(Basis.from_euler(Vector3(0, deg_to_rad(yaw_deg), 0)), pos)

static func _own(n: Node, root: Node) -> void:
	for c in n.get_children():
		c.owner = root
		# An instanced scene keeps its own children.
		if c.scene_file_path == "":
			_own(c, root)

static func save_scene(root: Node, path: String) -> void:
	_own(root, root)
	var packed := PackedScene.new()
	var err := packed.pack(root)
	assert(err == OK, "pack %s: %d" % [path, err])
	err = ResourceSaver.save(packed, path)
	assert(err == OK, "save %s: %d" % [path, err])

static func save_res(res: Resource, path: String) -> Resource:
	var err := ResourceSaver.save(res, path)
	assert(err == OK, "save %s: %d" % [path, err])
	res.take_over_path(path)
	return res

## Mesh and collision for one fixed structure.
class Shell:
	var mk := MeshKit.new()
	## preset -> [[Transform3D, size]]
	var boxes: Dictionary = {}
	## Builders with surfaces of their own, added to the mesh as it is saved (Boards).
	var skins: Array = []

	func push(t: Transform3D) -> void:
		mk.push(t)

	func pop() -> void:
		mk.pop()

	## Collision only. `rot` is in degrees.
	func collide(preset: String, centre: Vector3, size: Vector3, rot := Vector3.ZERO) -> void:
		if not boxes.has(preset):
			boxes[preset] = []
		var local := Transform3D(Basis.from_euler(rot * (PI / 180.0)), centre)
		boxes[preset].append([mk.xform * local, size])

	## A drawn box that also blocks.
	func solid(mat: String, centre: Vector3, size: Vector3, preset: String, rot := Vector3.ZERO, chamfer := 0.0) -> void:
		mk.box(mat, centre, size, chamfer, rot)
		collide(preset, centre, size, rot)

	func box(mat: String, centre: Vector3, size: Vector3, rot := Vector3.ZERO, chamfer := 0.0) -> void:
		mk.box(mat, centre, size, chamfer, rot)

	## Adds a StaticBody3D per surface preset and the mesh node under `parent`.
	## `rename` swaps material keys on the baked surfaces, for a building in a new look.
	func finish(parent: Node, mesh_path: String, mesh_name := "Mesh", casts := true, rename := {}) -> void:
		var presets := boxes.keys()
		presets.sort()
		for preset: String in presets:
			var body := StaticBody3D.new()
			body.collision_mask = 0
			var s: Array = SURFACES[preset]
			body.set_meta("surface", s[0])
			body.set_meta("pen_resist", s[1])
			body.set_meta("thickness", s[2])
			parent.add_child(body, true)
			body.name = (mesh_name + "_" + preset) if mesh_name != "Mesh" else "Body_" + preset
			var i := 0
			for b: Array in boxes[preset]:
				var cs := CollisionShape3D.new()
				var shape := BoxShape3D.new()
				shape.size = b[1]
				cs.shape = shape
				cs.transform = b[0]
				body.add_child(cs)
				cs.name = "Box%d" % i
				i += 1
		if mk.is_empty():
			return
		var mesh := bake(mesh_path, rename)
		var mi := MeshInstance3D.new()
		mi.set_script(load(MAP + "map_mesh.gd"))
		mi.mesh = mesh
		if not casts:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(mi, true)
		mi.name = mesh_name

	## Saves the mesh alone, its surfaces named by material key.
	func bake(mesh_path: String, rename := {}) -> ArrayMesh:
		var mesh := mk.build()
		for k in mesh.get_surface_count():
			mesh.surface_set_material(k, null)
			var key := mesh.surface_get_name(k)
			if rename.has(key):
				mesh.surface_set_name(k, rename[key])
		for s: RefCounted in skins:
			s.add_to(mesh)
		assert(ResourceSaver.save(mesh, mesh_path) == OK)
		mesh.take_over_path(mesh_path)
		return mesh
