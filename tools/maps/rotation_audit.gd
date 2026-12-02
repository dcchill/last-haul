extends Node
## Finds props that are turned wrong, on every map:
##   godot --headless --path . res://tools/maps/rotation_audit.tscn
## Furniture has its front at +Z (docs/props.md). Against a wall, a fronted piece should
## show that wall its back. Wall-mounted pieces should have a wall right behind them.
## Rays are cast at the buildings' own collision, so only architecture counts.

const MAPS := {
	"perimeter": "res://scenes/maps/outbreak_perimeter/outbreak_perimeter.tscn",
	"everglades": "res://scenes/maps/everglades/everglades.tscn",
	"terminal": "res://scenes/maps/shipping_terminal/shipping_terminal.tscn",
}
## Pieces with an obvious front, by the start of their kind.
const FRONTED := ["shelf", "locker", "filing_cabinet", "fridge", "vending", "bookshelf", "sofa", "armchair", "gun_safe",
	"wall_safe", "safe", "kitchen_counter", "stove", "cabinet", "bathroom_cabinet", "medical_cabinet", "pantry_cabinet",
	"tool_chest", "water_cooler", "server_rack", "toilet", "bathroom_sink", "medicine", "wardrobe", "dresser", "tv",
	"workbench", "scavenger_workbench", "electrical_box", "notice_board", "weapon_rack", "display", "pharmacy_shelf",
	"reception", "piano", "washer", "dryer", "sink", "urinal", "fire_extinguisher", "control_panel", "lab_bench",
	"food_cooler", "freezer", "bed_single", "bed_double", "hospital_bed", "bench", "radiator", "whiteboard", "painting", "mirror", "clock", "first_aid", "fuse_box"]
const REACH := 3.0

func _ready() -> void:
	var total := 0
	for id: String in MAPS:
		var root: Node3D = (load(MAPS[id]) as PackedScene).instantiate()
		add_child(root)
		for i in 4:
			await get_tree().physics_frame
		var found: Array = []
		var count := _walk(root, found)
		_chairs(root, found)
		print("== %s: %d fronted pieces, %d suspect" % [id, count, found.size()])
		for line: String in found:
			print("  ", line)
		total += found.size()
		root.queue_free()
		for i in 4:
			await get_tree().physics_frame
	print("ROTATION AUDIT: %d suspect" % total)
	get_tree().quit()

func _walk(n: Node, found: Array) -> int:
	var count := 0
	if n is MapFurniture or n is MapProp or n is MapContainer or n is MapCatalogContainer:
		var kind := ""
		if n is MapCatalogContainer:
			var d := PropRegistry.def(n.key)
			if not d.is_empty():
				kind = PropRegistry.variant_kind(d, n.variant)
		else:
			kind = n.kind
		if _fronted(kind):
			count += 1
			var why := _check(n as Node3D, kind)
			if why != "":
				var p := (n as Node3D).global_position
				found.append("%s %s at (%.2f, %.2f, %.2f) yaw %.0f  [%s]" % [why, kind, p.x, p.y, p.z, rad_to_deg((n as Node3D).global_rotation.y), n.get_path().get_concatenated_names().get_slice("/", 3) + "/.../" + n.name])
	for c in n.get_children():
		count += _walk(c, found)
	return count

## A chair pulled up to a table or desk should face it, not show it the backrest.
func _chairs(root: Node, found: Array) -> void:
	var seats: Array = []
	var tables: Array = []
	for n: Node in root.find_children("*", "Node3D", true, false):
		if not (n is MapFurniture or n is MapProp or n is MapContainer):
			continue
		var base := String(n.kind).get_slice("#", 0)
		if base in ["chair", "dining_chair"] and not "topple" in n.kind:
			seats.append(n)
		elif base.ends_with("desk") or base.ends_with("table"):
			tables.append(n)
	for c: Node3D in seats:
		var best: Node3D = null
		var near := 1.25
		for t: Node3D in tables:
			# Distance to the table's top, not its middle: long tables seat people along them.
			var box: AABB = Props.entry(t.kind).mesh.get_aabb()
			var local := t.global_transform.affine_inverse() * c.global_position
			var edge := Vector3(clampf(local.x, box.position.x, box.end.x), local.y, clampf(local.z, box.position.z, box.end.z))
			var d := local.distance_to(edge)
			if d < near and absf(local.y) < 0.5 and t.get_parent() == c.get_parent():
				near = d
				best = t
		if best == null:
			continue
		var box: AABB = Props.entry(best.kind).mesh.get_aabb()
		var local := best.global_transform.affine_inverse() * c.global_position
		var edge := best.global_transform * Vector3(clampf(local.x, box.position.x, box.end.x), 0.0, clampf(local.z, box.position.z, box.end.z))
		var to := edge - c.global_position
		to.y = 0.0
		if to.length() < 0.05:
			continue
		var facing := c.global_basis.z.dot(to.normalized())
		if facing < -0.5:
			var p := c.global_position
			found.append("CHAIR FACES AWAY %s from %s at (%.2f, %.2f, %.2f) yaw %.0f  [%s]" % [c.kind, best.kind, p.x, p.y, p.z, rad_to_deg(c.global_rotation.y), c.get_path()])

func _fronted(kind: String) -> bool:
	var base := kind.get_slice("#", 0)
	if "topple" in kind or "tilt" in kind:
		return false
	return FRONTED.any(func(f: String) -> bool: return base == f or base.begins_with(f + "_"))

func _check(n: Node3D, kind: String) -> String:
	var box: AABB = Props.entry(kind).mesh.get_aabb()
	var c := box.get_center()
	var h := clampf(c.y, 0.35, 1.5)
	var gap := {}
	for dir: Array in [["front", Vector3(0, 0, 1), box.end.z - c.z], ["back", Vector3(0, 0, -1), c.z - box.position.z],
			["right", Vector3(1, 0, 0), box.end.x - c.x], ["left", Vector3(-1, 0, 0), c.x - box.position.x]]:
		var from := n.global_transform * Vector3(c.x, h, c.z)
		var way := (n.global_basis * (dir[1] as Vector3)).normalized()
		var q := PhysicsRayQueryParameters3D.create(from, from + way * (float(dir[2]) + REACH))
		q.hit_from_inside = false
		var hit := n.get_world_3d().direct_space_state.intersect_ray(q)
		gap[dir[0]] = REACH if hit.is_empty() else from.distance_to(hit.position) - float(dir[2])
	var wall_mounted := box.position.y > 0.45 and box.size.z < 0.4 and box.position.z > -0.08
	if gap.front < 0.22 and gap.back > 0.45:
		return "BACKWARDS (front %.2f, back %.2f)" % [gap.front, gap.back]
	if wall_mounted and gap.back > 0.2:
		return "NO WALL BEHIND (front %.2f, back %.2f, sides %.2f/%.2f)" % [gap.front, gap.back, gap.left, gap.right]
	# Side to the wall with room both ahead and behind: turned a quarter out.
	if minf(gap.left, gap.right) < 0.08 and gap.back > 0.7 and gap.front > 0.7 and box.size.x > box.size.z * 1.4:
		return "SIDEWAYS (sides %.2f/%.2f)" % [gap.left, gap.right]
	return ""
