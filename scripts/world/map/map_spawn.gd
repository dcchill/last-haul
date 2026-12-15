@tool
class_name MapSpawn
extends MapPiece
## An enemy spawn point. One of `kinds` appears here with probability `chance`.

@export var kinds: PackedStringArray = ["drifter"]:
	set(v):
		kinds = v
		update_configuration_warnings()
@export var area := ""
## Patrol route, relative to this node.
@export var patrol: PackedVector3Array:
	set(v):
		patrol = v
		refresh()
@export var rest := false
## Radius the infected will not leave. 0 for none.
@export var territory := 0.0
@export_range(0.0, 1.0) var chance := 1.0
@export var squad_id := ""

func _preview() -> Node3D:
	var scavenger := "scavenger" in kinds or "collector" in kinds or "redline" in kinds
	var root := marker(Color(0.35, 0.65, 0.35) if scavenger else Color(1.0, 0.2, 0.2), Vector3(0.4, 1.7, 0.4))
	for p in patrol:
		var m := marker(Color(1.0, 0.6, 0.2), Vector3(0.25, 0.5, 0.25))
		m.position = p + Vector3(0, 0.25, 0) - root.position
		root.add_child(m)
	return root

func emit(zone: Zone) -> void:
	var xf := zone._rel_xform(self)
	var path := []
	for p in patrol:
		path.append(xf * p)
	zone.spawn(xf.origin, Array(kinds), area, path, rest, territory, chance, squad_id)

func _get_configuration_warnings() -> PackedStringArray:
	var out := PackedStringArray()
	if kinds.is_empty():
		out.append("No kinds set.")
	for k in kinds:
		if not k in ["drifter", "runner", "stalker", "brute", "scavenger", "collector", "redline"]:
			out.append("Unknown enemy kind: %s" % k)
	return out
