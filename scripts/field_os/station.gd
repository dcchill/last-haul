extends Node3D
## One local security sector. Register only explicitly addressable devices.
## Device hooks re-read world state. No mirrored door, circuit or alarm state.
@export var station_id := ""
@export var sector := ""
@export var coverage_m := 12.0
@export var wired := false
@export var powered := false
@export var operational := true
@export var positioning := false
@export var uplink := false
@export var command_delay := 0.65
@export var catalog: Dictionary = {}
var power_check: Callable
var denied: Callable
var devices := {}
var authorized := {}
var cable: WeakRef

func _ready() -> void:
	add_to_group("field_stations")

func live() -> bool:
	return is_inside_tree() and not is_queued_for_deletion() and operational and (power_check.call() if power_check.is_valid() else powered)

func connect_cable(p: Player) -> bool:
	if not wired or not live() or global_position.distance_to(p.global_position) > 2.4:
		return false
	cable = weakref(p)
	return true

func in_range(p: Player, gain: float) -> bool:
	if not live() or station_id == "" or sector == "":
		return false
	var distance := global_position.distance_to(p.global_position)
	if wired:
		if distance > 2.4:
			cable = null
		return cable != null and cable.get_ref() == p
	return distance <= coverage_m * gain

func authorize_terminal(p: Player, level: int) -> bool:
	if not live() or global_position.distance_to(p.global_position) > 2.4:
		return false
	authorized[p.get_instance_id()] = level
	return true

func register(id: String, read: Callable, rules: Dictionary, command := Callable(), camera: Camera3D = null) -> void:
	devices[id] = {"read": read, "rules": rules, "command": command, "camera": camera}

## Explicit opt-in for a physical door. Keep locks and the normal interact path.
func register_door(id: String, door: Door, rules: Dictionary) -> void:
	var policy := rules.duplicate()
	var power: Callable = rules.get("available",Callable())
	policy.available = func(): return is_instance_valid(door) and power.is_valid() and power.call()
	register(id,func(): return "Locked" if door.locked else ("Open" if door.is_open else "Closed"),policy,
		func(p):
			if door.locked:
				return "Unlock locally first"
			var before := door.is_open
			door.interact(p)
			return "" if door.is_open != before else "Door did not move")

## Only authored, powered switches may be operated. Fuel and startup remain local.
func register_machine(id: String, machine: ThermalMachine, rules: Dictionary, remote := false) -> void:
	var policy := rules.duplicate()
	var restricted := rules.has("available")
	var available: Callable = rules.get("available", Callable())
	policy.available = func():
		return is_instance_valid(machine) and machine.has_power() and (not restricted or (available.is_valid() and available.call()))
	var action := Callable()
	if remote and machine.needs_power() and not machine.uses_fuel():
		action = func(p):
			if machine.get_interact_time(p) > command_delay:
				return "Local operation required"
			var before := machine.switched_on
			machine.interact(p)
			return "" if before != machine.switched_on else "No change"
	register(id,func(): return "Running" if machine.running else "Stopped",policy,action)
