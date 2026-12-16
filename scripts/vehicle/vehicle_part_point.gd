class_name VehiclePartPoint
extends Node3D
## One component, aimed at on the body: its prompt shows the condition and what F would do.
## Sprint and F takes the part off.

var vehicle: Vehicle
var id := ""
## Opening that has to stand open before this can be reached, or "".
var behind := ""
var _area: Area3D
## What was being asked for when the current hold began: null when not holding.
var _held: Variant = null

func setup(v: Vehicle, spec: Dictionary) -> void:
	vehicle = v
	id = spec.id
	behind = spec.get("behind", "")
	name = "Part_" + id
	position = Vehicle._vec(spec.point)
	_area = Interactables.box_area(self, Vehicle._vec(spec.size))

func refresh() -> void:
	_area.collision_layer = 1 << 4 if not vehicle.has_meta("operation") and (behind == "" or vehicle.shows_open(behind)) else 0

func _remove() -> bool:
	return _held if _held != null else Input.is_action_pressed("sprint")

func _plan(p: Player) -> Dictionary:
	return VehicleService.plan(vehicle, id, p.loadout, VehicleService.FIELD, p.intent_override.sprint if p.remote else _remove())

func get_prompt(p: Player) -> String:
	if not vehicle.get_meta("guest_access",true):
		return "Owner permission required"
	if vehicle.is_tipped():
		return vehicle.get_prompt(p)
	if p.vehicle != null or vehicle.speed_kmh() > Vehicle.EXIT_KMH:
		return ""
	var st := vehicle.state
	var part_name: String = st.slot(id).name
	var now := "missing" if not st.installed(id) else "%d%%, %s" % [roundi(st.condition(id) * 100.0), VehicleState.band_name(st.condition(id))]
	var plan := _plan(p)
	if plan.verb == "":
		return "%s (%s)%s" % [part_name.capitalize(), now, "" if plan.why == "" else ": " + String(plan.why).to_lower()]
	return "%s the %s (%s)" % [String(plan.verb).capitalize(), part_name, now]

func get_interact_time(p: Player) -> float:
	if vehicle.is_tipped():
		return vehicle.get_interact_time(p)
	return float(_plan(p).seconds) * p.character.mod("service_time_mult")

func on_hold_start(p: Player) -> void:
	if vehicle.is_tipped():
		vehicle.on_hold_start(p)
		return
	_held = Input.is_action_pressed("sprint")
	Sfx.play_at("rummage", global_position, -4.0, 18.0)
	Stimuli.emit(global_position, VehicleService.FIELD_NOISE, "interaction", p)

func on_hold_cancel(_p: Player) -> void:
	_held = null

func interact(p: Player) -> void:
	if vehicle.is_tipped():
		vehicle.interact(p)
	elif p.vehicle == null and VehicleService.perform(vehicle, id, p.loadout, VehicleService.FIELD, p.intent_override.sprint if p.remote else _remove()):
		Sfx.play_at("impact_metal", global_position, -14.0, 14.0)
		Stimuli.emit(global_position, VehicleService.FIELD_NOISE, "interaction", p)
	if not p.remote:
		_held = null
