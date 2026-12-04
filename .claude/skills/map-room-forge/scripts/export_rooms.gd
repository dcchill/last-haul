extends SceneTree
## Export the rooms of a map scene to JSON. Does not modify the map.
## godot --headless --path <project> -s <this file> -- res://maps/map.tscn /abs/rooms.json
## Rooms: nodes in group "room", else the direct children of a node named "Rooms".

const STRUCTURE := ["floor", "wall", "ceiling", "roof"]

func _init() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() < 2:
		printerr("usage: -- res://map.tscn out.json")
		quit(2)
		return
	var packed := load(a[0]) as PackedScene
	if packed == null:
		printerr("cannot load " + a[0])
		quit(2)
		return
	var map := packed.instantiate()
	var rooms: Array = []
	_find_rooms(map, rooms)
	if rooms.is_empty():
		var holder := map.find_child("Rooms", true, false)
		if holder:
			rooms = holder.get_children().filter(func(c): return c is Node3D)
	if rooms.is_empty():
		printerr("no rooms: add rooms to group 'room' or put them under a node named 'Rooms'")
		map.free()
		quit(1)
		return
	var out := {"map": a[0], "rooms": []}
	for r in rooms:
		var data := _room(map, r)
		if not data.is_empty():
			out.rooms.append(data)
	var f := FileAccess.open(a[1], FileAccess.WRITE)
	if f == null:
		printerr("cannot write " + a[1])
		map.free()
		quit(2)
		return
	f.store_string(JSON.stringify(out, " "))
	f.close()
	print("exported %d rooms to %s" % [out.rooms.size(), a[1]])
	map.free()
	quit(0)

func _find_rooms(n: Node, acc: Array) -> void:
	if n is Node3D and n.is_in_group("room"):
		acc.append(n)
		return
	for c in n.get_children():
		_find_rooms(c, acc)

## Transform of node relative to top. Works without the nodes being in the tree.
func _rel(node: Node, top: Node) -> Transform3D:
	var t := Transform3D.IDENTITY
	var n := node
	while n != top and n != null:
		if n is Node3D:
			t = (n as Node3D).transform * t
		n = n.get_parent()
	return t

## Bounds of all geometry under n, expressed in the space of `space`.
func _bounds(n: Node, space: Node) -> Array:
	var found: Array = _own_box(n, space)
	for c in n.get_children():
		found.append_array(_bounds(c, space))
	return found

## Bounds of n's own geometry only.
func _own_box(n: Node, space: Node) -> Array:
	var box := AABB()
	if n is CSGBox3D:
		box = AABB(-n.size / 2.0, n.size)
	elif n is MeshInstance3D and n.mesh != null:
		box = n.mesh.get_aabb()
	elif n is CollisionShape3D and n.shape is BoxShape3D:
		box = AABB(-n.shape.size / 2.0, n.shape.size)
	else:
		return []
	return [_rel(n, space) * box]

## A platform node: its geometry is the deck, children named Stairs* are stairs.
func _platform(p: Node, room: Node3D, lo: Vector2, floor_y: float) -> Dictionary:
	var deck: Array = _own_box(p, room)
	var flights: Array = []
	for c in p.get_children():
		if String(c.name).to_lower().begins_with("stair"):
			flights.append(c)
		else:
			deck.append_array(_bounds(c, room))
	if deck.is_empty():
		printerr("%s/%s: platform has no box or mesh, skipped" % [room.name, p.name])
		return {}
	var b := _merge(deck)
	var x: float = b.position.x - lo.x
	var z: float = b.position.z - lo.y
	var w: float = b.size.x
	var d: float = b.size.z
	var data := {"id": String(p.name), "node": _path(room, p), "height": snappedf(b.end.y - floor_y, 0.01),
		"rect": [snappedf(x, 0.01), snappedf(z, 0.01), snappedf(w, 0.01), snappedf(d, 0.01)], "stairs": []}
	for s in flights:
		var parts := _bounds(s, room)
		if parts.is_empty():
			printerr("%s/%s: stair has no box or mesh, skipped" % [room.name, s.name])
			continue
		var sb := _merge(parts)
		var cx: float = sb.get_center().x - lo.x
		var cz: float = sb.get_center().z - lo.y
		var edge := "E"
		if cz < z:
			edge = "N"
		elif cz > z + d:
			edge = "S"
		elif cx < x:
			edge = "W"
		var along_x: bool = edge == "N" or edge == "S"
		data.stairs.append({"edge": edge,
			"offset": snappedf(cx - x if along_x else cz - z, 0.01),
			"width": snappedf(sb.size.x if along_x else sb.size.z, 0.01),
			"run": snappedf(sb.size.z if along_x else sb.size.x, 0.01)})
	return data

func _is_platform(n: Node) -> bool:
	return n is Node3D and (n.has_meta("room_platform") or String(n.name).to_lower().begins_with("platform"))

func _merge(list: Array) -> AABB:
	var b: AABB = list[0]
	for x in list:
		b = b.merge(x)
	return b

func _is_structure(n: Node) -> bool:
	var s := String(n.name).to_lower()
	return STRUCTURE.any(func(k): return s.begins_with(k))

func _is_door(n: Node) -> bool:
	return n is Node3D and (n.is_in_group("door") or String(n.name).to_lower().begins_with("door"))

func _collect(n: Node, objs: Array, doors: Array, plats: Array) -> void:
	for c in n.get_children():
		if _is_door(c):
			doors.append(c)
		elif _is_platform(c):
			plats.append(c)
		elif _is_structure(c):
			continue
		elif c is Marker3D or c.scene_file_path != "" or c is StaticBody3D or c is RigidBody3D or c is MeshInstance3D or c is CSGBox3D or c.has_meta("room_kind"):
			objs.append(c)
		else:
			_collect(c, objs, doors, plats)

func _room(map: Node, room: Node3D) -> Dictionary:
	var all := _bounds(room, room)
	if all.is_empty():
		printerr("skipped %s: no geometry" % room.name)
		return {}
	var shell := _merge(all)
	var floors: Array = []
	for c in room.find_children("*", "Node3D", true, false):
		if String(c.name).to_lower().begins_with("floor"):
			floors.append_array(_bounds(c, room))
	var floor_y := shell.position.y
	if floors.is_empty():
		printerr("%s: no node named Floor*, size guessed from all geometry" % room.name)
	else:
		shell = _merge(floors)
		floor_y = shell.end.y
	var lo := Vector2(shell.position.x, shell.position.z)
	var size := Vector2(shell.size.x, shell.size.z)
	if room.has_meta("room_min") and room.has_meta("room_size"):
		lo = room.get_meta("room_min")
		size = room.get_meta("room_size")
	var data := {"id": String(room.name), "name": String(room.name), "node": _path(map, room),
		"origin": [lo.x, lo.y], "floor_y": floor_y, "size": [snappedf(size.x, 0.01), snappedf(size.y, 0.01)],
		"archetype": room.get_meta("archetype", ""), "purpose": room.get_meta("purpose", ""), "doors": [], "objects": []}
	var objs: Array = []
	var doors: Array = []
	var plats: Array = []
	_collect(room, objs, doors, plats)
	if room.has_meta("elevation"):
		data["elevation"] = room.get_meta("elevation")
	data["platforms"] = []
	for p in plats:
		var deck := _platform(p, room, lo, floor_y)
		if not deck.is_empty():
			data.platforms.append(deck)
	for d in doors:
		var p: Vector3 = _rel(d, room).origin
		var x := clampf(p.x - lo.x, 0.0, size.x)
		var z := clampf(p.z - lo.y, 0.0, size.y)
		var gaps := [z, size.y - z, x, size.x - x]
		match gaps.find(gaps.min()):
			0: z = 0.0
			1: z = size.y
			2: x = 0.0
			3: x = size.x
		data.doors.append({"id": _path(room, d), "pos": [snappedf(x, 0.01), snappedf(z, 0.01)], "width": d.get_meta("width", 1.2)})
	for n in objs:
		if not n is Node3D:
			continue
		var t := _rel(n, room)
		var parts := _bounds(n, n)
		var kind: String = n.get_meta("room_kind", "")
		var lname := String(n.name).to_lower()
		if kind == "":
			for pair in [["spawn", "spawn_enemy"], ["loot", "loot"], ["landmark", "landmark"], ["light", "light"]]:
				if lname.contains(pair[0]):
					kind = pair[1]
					break
		var local := AABB(Vector3(-0.35, 0, -0.35), Vector3(0.7, 1.8, 0.7))
		if kind != "spawn_enemy":
			if parts.is_empty():
				continue
			local = _merge(parts)
		var sc := t.basis.get_scale().abs()
		var centre: Vector3 = t * local.get_center()
		var height := local.size.y * sc.y
		if centre.y - height / 2.0 - floor_y > 2.0:
			continue  # ceiling fixtures do not affect cover
		if kind == "":
			kind = "cover_full" if height >= 1.5 else ("cover_half" if height >= 0.8 else "dressing")
		var pos := [snappedf(centre.x - lo.x, 0.001), snappedf(centre.z - lo.y, 0.001)]
		var yaw := snappedf(rad_to_deg(t.basis.orthonormalized().get_euler().y), 0.01)
		var o := {"id": _path(room, n), "prop": n.get_meta("prop", _base(n)), "kind": kind,
			"size": [snappedf(local.size.x * sc.x, 0.001), snappedf(local.size.z * sc.z, 0.001), snappedf(height, 0.001)],
			"pos": pos, "rot": yaw, "node": _path(room, n), "orig_pos": pos.duplicate(), "orig_rot": yaw}
		for key in ["locked", "signature", "sentry", "litter", "allow_overlap"]:
			if n.has_meta(key):
				o[key] = n.get_meta(key)
		data.objects.append(o)
	return data

func _base(n: Node) -> String:
	if n.scene_file_path != "":
		return n.scene_file_path.get_file().get_basename().to_snake_case()
	return String(n.name).to_snake_case().rstrip("0123456789_")

func _path(top: Node, n: Node) -> String:
	var names: PackedStringArray = []
	while n != top and n != null:
		names.insert(0, String(n.name))
		n = n.get_parent()
	return "/".join(names) if not names.is_empty() else "."
