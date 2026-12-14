extends Area3D
## Author a CollisionShape3D on this area, e.g. per underground security sector.
@export var deny_gps := false
@export var deny_radio := false
@export var local_position_only := false
@export_range(0.0, 1.0) var radio_factor := 1.0

func _ready() -> void:
	collision_layer = 0
	collision_mask = 2
	body_entered.connect(_enter)
	body_exited.connect(_exit)

func _enter(body: Node3D) -> void:
	if body is Player and Game.raid and Game.raid.inventory_ui:
		Game.raid.inventory_ui.svc.volumes[get_instance_id()] = self

func _exit(body: Node3D) -> void:
	if body is Player and Game.raid and Game.raid.inventory_ui:
		Game.raid.inventory_ui.svc.volumes.erase(get_instance_id())
