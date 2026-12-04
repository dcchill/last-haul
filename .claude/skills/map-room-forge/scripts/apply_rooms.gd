extends SceneTree
## Write room JSON back into a NEW scene file. The source map is not overwritten.
## godot --headless --path <project> -s <this file> -- res://maps/map.tscn /abs/rooms.json res://maps/map_rooms.tscn [/abs/props.json]
## props.json maps prop names to scenes: {"crate": "res://props/crate.tscn"}. Unmapped props become grey-box colliders.

func _init() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() < 3:
		printerr("usage: -- res://map.tscn rooms.json res://out.tscn [props.json]")
		quit(2)
		return
	if ProjectSettings.globalize_path(a[0]).simplify_path() == ProjectSettings.globalize_path(a[2]).simplify_path():
		printerr("refusing to overwrite the source map")
		quit(2)
		return
	if FileAccess.file_exists(a[2]):
		printerr("output already exists, choose a new name: " + a[2])
		quit(2)
		return
	var packed := load(a[0]) as PackedScene
	var data = JSON.parse_string(FileAccess.get_file_as_string(a[1]))
	if packed == null or data == null:
		printerr("cannot load map or JSON")
		quit(2)
		return
	var props: Dictionary = {}
	if a.size() > 3:
		var parsed = JSON.parse_string(FileAccess.get_file_as_string(a[3]))
		if parsed == null:
			printerr("bad props.json")
			quit(2)
			return
		props = parsed
	var map := packed.instantiate(PackedScene.GEN_EDIT_STATE_MAIN)
	var moved := 0
	var added := 0
	var boxed := {}
	var problems := 0
	for r in data.rooms:
		if not r.has("node"):
			printerr("room %s has no node in the map (add an empty room node and export again)" % r.id)
			problems += 1
			continue
		var room := map.get_node_or_null(NodePath(r.node)) as Node3D
		if room == null:
			printerr("missing room node " + r.node)
			problems += 1
			continue
		if room != map and room.scene_file_path != "":
			map.set_editable_instance(room, true)
		room.set_meta("purpose", r.get("purpose", ""))
		room.set_meta("archetype", r.get("archetype", ""))
		var lo := Vector2(r.origin[0], r.origin[1])
		if r.has("elevation"):
			room.set_meta("elevation", r.elevation)
		for p in r.get("platforms", []):
			if not p.get("added", false):
				continue
			if room.has_node(NodePath(p.id)):
				printerr("node %s already exists in %s" % [p.id, r.id])
				problems += 1
				continue
			var deck := _platform(p)
			room.add_child(deck)
			deck.position = Vector3(lo.x + p.rect[0] + p.rect[2] / 2.0, r.floor_y, lo.y + p.rect[1] + p.rect[3] / 2.0)
			_own(deck, map)
			added += 1
		for o in r.objects:
			if o.has("node"):
				if not o.get("moved", false):
					continue
				var n := room.get_node_or_null(NodePath(o.node)) as Node3D
				if n == null:
					printerr("missing node " + o.node)
					problems += 1
					continue
				var parent_t := _rel(n.get_parent(), room)
				var t := parent_t * n.transform
				var old_c := Vector3(lo.x + o.orig_pos[0], t.origin.y, lo.y + o.orig_pos[1])
				var new_c := Vector3(lo.x + o.pos[0], t.origin.y, lo.y + o.pos[1])
				var turn := Basis(Vector3.UP, deg_to_rad(o.rot - o.orig_rot))
				t = Transform3D(turn * t.basis, new_c + turn * (t.origin - old_c))
				t.origin.y += _level(r, o.pos) - _level(r, o.orig_pos)
				n.transform = parent_t.affine_inverse() * t
				moved += 1
			elif o.get("added", false):
				if room.has_node(NodePath(o.id)):
					printerr("node %s already exists in %s" % [o.id, r.id])
					problems += 1
					continue
				var node: Node3D
				if o.kind == "spawn_enemy":
					node = Marker3D.new()
				elif props.has(o.get("prop", "")):
					var ps := load(props[o.prop]) as PackedScene
					if ps == null:
						printerr("cannot load " + props[o.prop])
						problems += 1
						continue
					node = ps.instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE)
				else:
					node = _greybox(o)
					boxed[o.get("prop", o.id)] = true
				node.name = o.id
				room.add_child(node)
				node.position = Vector3(lo.x + o.pos[0], r.floor_y + _level(r, o.pos), lo.y + o.pos[1])
				node.rotation.y = deg_to_rad(o.rot)
				node.set_meta("room_kind", o.kind)
				node.set_meta("prop", o.get("prop", "spawn"))
				for key in ["litter", "sentry", "locked"]:
					if o.has(key):
						node.set_meta(key, o[key])
				_own(node, map)
				added += 1
	var result := PackedScene.new()
	var err := result.pack(map)
	if err == OK:
		err = ResourceSaver.save(result, a[2])
	map.free()
	if err != OK:
		printerr("save failed: %d" % err)
		quit(2)
		return
	print("saved %s: %d moved, %d added, %d problems" % [a[2], moved, added, problems])
	if not boxed.is_empty():
		print("grey boxes (no scene mapped): " + ", ".join(boxed.keys()))
	quit(1 if problems else 0)

func _rel(node: Node, top: Node) -> Transform3D:
	var t := Transform3D.IDENTITY
	var n := node
	while n != top and n != null:
		if n is Node3D:
			t = (n as Node3D).transform * t
		n = n.get_parent()
	return t

func _own(n: Node, owner_node: Node) -> void:
	n.owner = owner_node
	if n.scene_file_path != "":
		return  # keep prop scenes as instances
	for c in n.get_children():
		_own(c, owner_node)

## Height of the platform under a room position, or 0 on the floor.
func _level(r: Dictionary, pos: Array) -> float:
	for p in r.get("platforms", []):
		var q: Array = p.rect
		if pos[0] >= q[0] and pos[0] <= q[0] + q[2] and pos[1] >= q[1] and pos[1] <= q[1] + q[3]:
			return p.height
	return 0.0

## Grey-box platform. Stairs look stepped but collide as a ramp so characters walk up.
func _platform(p: Dictionary) -> Node3D:
	var h: float = p.height
	var w: float = p.rect[2]
	var d: float = p.rect[3]
	var deck := StaticBody3D.new()
	deck.name = p.id
	deck.set_meta("room_platform", true)
	_add_mesh(deck, "Mesh", Vector3(w, h, d), Vector3(0, h / 2.0, 0))
	var cs := CollisionShape3D.new()
	cs.name = "Shape"
	var sh := BoxShape3D.new()
	sh.size = Vector3(w, h, d)
	cs.shape = sh
	cs.position.y = h / 2.0
	deck.add_child(cs)
	var index := 0
	for s in p.stairs:
		index += 1
		var sw: float = s.get("width", 1.2)
		var run: float = s.get("run", h * 1.54)
		var along: float = s.offset
		var up := Vector3.ZERO  # horizontal direction of climb
		var centre := Vector3.ZERO
		match s.edge:
			"N":
				up = Vector3(0, 0, 1)
				centre = Vector3(-w / 2.0 + along, 0, -d / 2.0 - run / 2.0)
			"S":
				up = Vector3(0, 0, -1)
				centre = Vector3(-w / 2.0 + along, 0, d / 2.0 + run / 2.0)
			"W":
				up = Vector3(1, 0, 0)
				centre = Vector3(-w / 2.0 - run / 2.0, 0, -d / 2.0 + along)
			_:
				up = Vector3(-1, 0, 0)
				centre = Vector3(w / 2.0 + run / 2.0, 0, -d / 2.0 + along)
		var flight := StaticBody3D.new()
		flight.name = "Stairs_%d" % index
		flight.position = centre
		var steps := int(ceil(h / 0.2))
		for k in steps:
			var rise: float = h * (k + 1) / steps
			var tread: float = run / steps
			var size := Vector3(sw, rise, tread) if up.x == 0 else Vector3(tread, rise, sw)
			_add_mesh(flight, "Step_%d" % k, size, up * (-run / 2.0 + tread * (k + 0.5)) + Vector3(0, rise / 2.0, 0))
		var side := Vector3(up.z, 0, -up.x) * (sw / 2.0)
		var foot := -up * (run / 2.0)
		var head := up * (run / 2.0)
		var wedge := ConvexPolygonShape3D.new()
		wedge.points = PackedVector3Array([foot + side, foot - side, head + side, head - side,
			head + side + Vector3(0, h, 0), head - side + Vector3(0, h, 0)])
		var ramp := CollisionShape3D.new()
		ramp.name = "Ramp"
		ramp.shape = wedge
		flight.add_child(ramp)
		deck.add_child(flight)
	return deck

func _add_mesh(parent: Node3D, node_name: String, size: Vector3, at: Vector3) -> void:
	var mi := MeshInstance3D.new()
	mi.name = node_name
	var bm := BoxMesh.new()
	bm.size = size
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.55, 0.47, 0.36)
	bm.material = mat
	mi.mesh = bm
	mi.position = at
	parent.add_child(mi)

## Box with its base on the floor. Thin litter gets no collider.
func _greybox(o: Dictionary) -> Node3D:
	var size := Vector3(o.size[0], o.size[2], o.size[1])
	var is_solid: bool = size.y >= 0.35
	var body: Node3D = StaticBody3D.new() if is_solid else Node3D.new()
	var mi := MeshInstance3D.new()
	mi.name = "Mesh"
	var bm := BoxMesh.new()
	bm.size = size
	var mat := StandardMaterial3D.new()
	mat.albedo_color = {"cover_full": Color(0.27, 0.39, 0.55), "cover_half": Color(0.5, 0.65, 0.78),
		"landmark": Color(0.6, 0.35, 0.63), "loot": Color(0.88, 0.7, 0.2)}.get(o.kind, Color(0.6, 0.57, 0.5))
	bm.material = mat
	mi.mesh = bm
	mi.position.y = size.y / 2.0
	body.add_child(mi)
	if is_solid:
		var cs := CollisionShape3D.new()
		cs.name = "Shape"
		var sh := BoxShape3D.new()
		sh.size = size
		cs.shape = sh
		cs.position.y = size.y / 2.0
		body.add_child(cs)
	return body
