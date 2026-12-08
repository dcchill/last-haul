extends RefCounted
## Keeps hand edits across a rebuild of the campus scenes. Every prop, search box, record
## and sign the builder makes carries a "gen_id", and the scene remembers which ids it was
## given. Rebuilding then:
##  - keeps where each of them was moved or turned to,
##  - leaves out the ones that were deleted,
##  - carries over duplicates made in the editor,
##  - copies a root child named "Hand" untouched, for props added from scratch.
## Everything else (walls, lamps, rooms, spawns) is rewritten from the data files.

## Groups whose children are movable. "Furnishings" ids are set by dress.gd.
const GROUPS := ["Furnishings", "Props", "Planting", "Search", "Records", "Signs"]
## How far outside a thing's box something still counts as resting on it.
const RIDES := 0.08

static func apply(root: Node3D, path: String) -> void:
	_tag(root)
	_mount(root)
	var ids: Array = _tagged(root).map(func(n): return n.get_meta("gen_id"))
	if ResourceLoader.exists(path):
		var old: Node = (ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_REPLACE) as PackedScene).instantiate()
		_restore(root, old)
		old.free()
	root.set_meta("generated", PackedStringArray(ids))

static func _tag(root: Node3D) -> void:
	var seen := {}
	for group: String in GROUPS:
		var holder := root.get_node_or_null(group)
		if holder == null or group == "Furnishings":
			continue
		for n: Node3D in holder.get_children():
			var what: Variant = n.get("kind")
			if what == null:
				what = n.get("record_id") if n.get("record_id") != null else n.get("label")
			if what == null:
				what = n.get("text")
			var p := n.position
			var id := "%s|%s|%d,%d,%d" % [group, what, roundi(p.x * 100.0), roundi(p.y * 100.0), roundi(p.z * 100.0)]
			seen[id] = int(seen.get(id, 0)) + 1
			n.set_meta("gen_id", "%s#%d" % [id, seen[id]])

## Hangs search boxes, records and lettering on the thing they lie on or against.
static func _mount(root: Node3D) -> void:
	var hosts := []
	for group: String in ["Furnishings", "Props"]:
		var holder := root.get_node_or_null(group)
		if holder != null:
			for n: Node3D in holder.get_children():
				hosts.append([n, _bounds(n).grow(RIDES)])
	for group: String in ["Search", "Records", "Signs"]:
		var holder := root.get_node_or_null(group)
		if holder == null:
			continue
		for n: Node3D in holder.get_children():
			var best: Node3D = null
			var least := INF
			for h: Array in hosts:
				var box: AABB = h[1]
				if box.has_point((h[0] as Node3D).transform.affine_inverse() * n.position) and box.get_volume() < least:
					best = h[0]
					least = box.get_volume()
			if best != null:
				var local := best.transform.affine_inverse() * n.transform
				holder.remove_child(n)
				best.add_child(n, true)
				n.transform = local

## A thing's extent in its own space.
static func _bounds(n: Node3D) -> AABB:
	if n is MapProp:
		return Props.entry(n.kind).mesh.get_aabb()
	var out := AABB()
	for c: Node in n.get_children():
		if c is MeshInstance3D:
			out = c.mesh.get_aabb() if out.size == Vector3.ZERO else out.merge(c.mesh.get_aabb())
		elif c is StaticBody3D:
			for cs: CollisionShape3D in c.get_children():
				var box: AABB = cs.transform * AABB(-(cs.shape as BoxShape3D).size * 0.5, (cs.shape as BoxShape3D).size)
				out = box if out.size == Vector3.ZERO else out.merge(box)
	return out

## Nodes carrying a gen_id, parents before children.
static func _tagged(root: Node) -> Array:
	var out := []
	for c: Node in root.get_children():
		if c.has_meta("gen_id"):
			out.append(c)
		out.append_array(_tagged(c))
	return out

## `n`'s transform relative to the scene root, outside the tree.
static func _placed(n: Node, root: Node) -> Transform3D:
	var t := Transform3D.IDENTITY
	while n != root:
		t = (n as Node3D).transform * t
		n = n.get_parent()
	return t

static func _restore(root: Node3D, old: Node) -> void:
	var hand := old.get_node_or_null("Hand")
	if hand != null:
		root.add_child(hand.duplicate())
	var known: PackedStringArray = old.get_meta("generated", PackedStringArray())
	if known.is_empty():
		return
	var before := {}
	for n: Node in _tagged(old):
		var id: String = n.get_meta("gen_id")
		if not before.has(id):
			before[id] = []
		before[id].append(n)
	var gone := []
	var copies := []
	for n: Node3D in _tagged(root):
		var id: String = n.get_meta("gen_id")
		if not before.has(id):
			if known.has(id):
				gone.append(n)
			continue
		# The one still under its own name is the original; the rest were duplicated.
		var found: Array = before[id]
		var mine: Node = found[0]
		for o: Node in found:
			if o.name == n.name:
				mine = o
		n.transform = _placed(n.get_parent(), root).affine_inverse() * _placed(mine, old)
		for o: Node in found:
			if o != mine:
				copies.append(o)
	# Children first: freeing a parent would take the others in the list with it.
	gone.reverse()
	for n: Node in gone:
		n.get_parent().remove_child(n)
		n.free()
	for o: Node in copies:
		# A duplicate inside another duplicate comes with it.
		var p := o.get_parent()
		while p != old and not copies.has(p):
			p = p.get_parent()
		if p != old:
			continue
		var holder: Node = root.get_node_or_null(old.get_path_to(o.get_parent()))
		if holder == null:
			holder = root
		var copy: Node3D = o.duplicate()
		holder.add_child(copy, true)
		copy.transform = _placed(holder, root).affine_inverse() * _placed(o, old)
