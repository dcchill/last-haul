class_name Interactables
extends RefCounted
## Helpers to make a collider resolve to its interactable node.

static func tag(collider: Node, target: Node) -> void:
	collider.set_meta("interactable", target)

## Aim-only box on the interact layer, for parts of moving things.
static func box_area(target: Node3D, size: Vector3) -> Area3D:
	var area := Area3D.new()
	area.collision_layer = 1 << 4
	area.collision_mask = 0
	area.monitoring = false
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = size
	cs.shape = bs
	area.add_child(cs)
	target.add_child(area)
	tag(area, target)
	return area

## Static box collider on the interact layer only (no movement blocking).
static func add_trigger_box(target: Node3D, size: Vector3, offset := Vector3.ZERO) -> StaticBody3D:
	var sb := StaticBody3D.new()
	sb.collision_layer = 1 << 4
	sb.collision_mask = 0
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = size
	cs.shape = bs
	cs.position = offset
	sb.add_child(cs)
	target.add_child(sb)
	tag(sb, target)
	return sb

## Solid world collider (blocks movement, nav-baked) that is also interactable.
static func add_solid_box(target: Node3D, size: Vector3, offset := Vector3.ZERO, surface := "wood", pen := 9999.0) -> StaticBody3D:
	var sb := StaticBody3D.new()
	sb.collision_layer = 1 | (1 << 4)
	sb.collision_mask = 0
	sb.set_meta("surface", surface)
	sb.set_meta("pen_resist", pen)
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = size
	cs.shape = bs
	cs.position = offset
	sb.add_child(cs)
	target.add_child(sb)
	tag(sb, target)
	return sb
