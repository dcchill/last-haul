extends Node3D
## Explicit interaction anchors drive collision-checked DPM climbing in either direction.
@export var climb_height := 2.8
@export var opening_width := 1.4

func _ready() -> void:
	add_to_group("helix_anchor")
	Interactables.add_trigger_box(self,Vector3(opening_width,2,1.4),Vector3(0,1,0.5))
	Interactables.add_trigger_box(self,Vector3(opening_width,2,2.8),Vector3(0,climb_height+1,-0.7))

func get_prompt(actor: Node) -> String:
	if not actor is Player: return ""
	var upper := to_local(actor.global_position).y>climb_height/2
	return "Climb down" if upper else "Climb ladder"

func landing(upper: bool) -> Vector3:
	return to_global(_local_landing(upper))

func _local_landing(upper: bool) -> Vector3:
	return Vector3(0, climb_height, -1.8) if upper else Vector3(0, 0, 0.6)

func interact(actor: Node) -> void:
	if not actor is Player or actor.global_position.distance_to(global_position)>climb_height+3: return
	var lower := _local_landing(false) + Vector3.UP * 0.05
	var high := lower + Vector3.UP * climb_height
	var exit := _local_landing(true) + Vector3.UP * 0.05
	var upper := to_local(actor.global_position).y>climb_height/2
	var points: Array[Vector3] = []
	for p: Vector3 in ([high, lower] if upper else [lower, high, exit]): points.append(to_global(p))
	actor.dpm.begin_ladder(points)
