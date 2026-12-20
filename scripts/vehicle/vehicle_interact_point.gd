class_name VehicleInteractPoint
extends Node3D
## A door, hood, tailgate, fuel cap or cargo hold, aimed at through the existing interaction ray.

var vehicle: Vehicle
var id := ""
var kind := ""
var label := ""
var seat_id := ""
## Opening that has to stand open before this can be reached, or "".
var behind := ""
var _spec: Dictionary
var _area: Area3D
var _box: BoxShape3D

func setup(v: Vehicle, spec: Dictionary) -> void:
	vehicle = v
	id = spec.id
	kind = spec.kind
	label = spec.name
	seat_id = spec.get("seat", "")
	behind = spec.get("behind", "")
	_spec = spec
	name = "Point_" + id
	_area = Interactables.box_area(self, Vehicle._vec(spec.size))
	_box = (_area.get_child(0) as CollisionShape3D).shape
	position = Vehicle._vec(spec.at)

## An opened hood or tailgate moves its handle out of the way of what is behind it.
func refresh() -> void:
	var up: bool = _spec.has("open_at") and vehicle.is_open(id)
	position = Vehicle._vec(_spec.open_at if up else _spec.at)
	_box.size = Vehicle._vec(_spec.open_size if up else _spec.size)
	_area.collision_layer = 1 << 4 if not vehicle.has_meta("operation") and (behind == "" or vehicle.shows_open(behind)) else 0

## Holding sprint asks for the other way: force the lock, or shut an open door.
func _other(p: Player) -> bool:
	return p.intent_override.sprint if p.remote else Input.is_action_pressed("sprint")

func _moving() -> bool:
	return vehicle.speed_kmh() > Vehicle.EXIT_KMH

func get_prompt(p: Player) -> String:
	if not vehicle.get_meta("guest_access",true):
		return "Owner permission required"
	if kind=="door" and vehicle.occupants.has(seat_id):
		return "Seat occupied"
	# A rolled car offers only to be righted, wherever it is aimed at.
	if vehicle.is_tipped():
		return vehicle.get_prompt(p)
	if p.vehicle != null or _moving():
		return ""
	var a := vehicle.access
	if a.locked and kind == "door":
		match _method(p):
			"key": return "Unlock the %s" % label
			"reach": return "Reach in and unlock the %s" % label
			"pick": return "Pick %s lock  /  %s to force" % [label, Game.key_hint("sprint")]
		return "Break the %s window" % label
	if a.locked:
		return "%s unavailable: locked" % label.capitalize()
	match kind:
		"door":
			if not vehicle.is_open(id):
				return "Open the %s" % label
			if _other(p) and vehicle.can_shut(id):
				return "Close the %s" % label
			if p.carrying_bulky():
				return "Requires empty hands to get in"
			return "Get in: %s" % vehicle.seat(seat_id).name.to_lower()
		"cargo":
			return "Open cargo (%d / %d kg)" % [ceili(vehicle.cargo.total_weight()), roundi(vehicle.cargo.max_weight)]
		"fuel":
			var can := VehicleService.find_can(vehicle, p.loadout) if vehicle.is_open(id) else null
			if can != null and not _other(p):
				var why := VehicleService.refuel_blocker(vehicle, can)
				var tank := "%d of %d L" % [floori(vehicle.state.fuel_l), roundi(vehicle.state.fuel_capacity())]
				return "%s (%s)" % ["Pour in %s" % can.def().fuel.type if why == "" else why, tank]
	return ("Close the %s" if vehicle.is_open(id) else "Open the %s") % label

func _method(p: Player) -> String:
	return vehicle.access.door_method(p.loadout, _other(p), vehicle.window_gone(id))

func _pouring(p: Player) -> bool:
	return kind == "fuel" and vehicle.is_open(id) and not _other(p) and VehicleService.refuel_blocker(vehicle, VehicleService.find_can(vehicle, p.loadout)) == ""

func get_interact_time(p: Player) -> float:
	if vehicle.is_tipped():
		return vehicle.get_interact_time(p)
	if vehicle.access.locked:
		if kind != "door":
			return 0.0
		match _method(p):
			"key", "reach": return VehicleAccess.KEY_SECONDS
			"pick": return VehicleAccess.PICK_SECONDS * p.character.mod("service_time_mult")
		return VehicleAccess.FORCE_SECONDS
	return VehicleService.POUR_SECONDS * p.character.mod("service_time_mult") if _pouring(p) else 0.0

func on_hold_start(p: Player) -> void:
	if vehicle.is_tipped():
		vehicle.on_hold_start(p)
	elif _pouring(p):
		Stimuli.emit(global_position, VehicleService.FIELD_NOISE, "interaction", p)

func interact(p: Player) -> void:
	if vehicle.is_tipped():
		vehicle.interact(p)
		return
	if p.vehicle != null or _moving():
		return
	var a := vehicle.access
	if a.locked:
		if kind == "door":
			_unlock(p, _method(p))
		return
	match kind:
		"door":
			if not vehicle.is_open(id):
				vehicle.set_open(id, true)
			elif _other(p) and vehicle.can_shut(id):
				vehicle.set_open(id, false)
			elif not p.carrying_bulky():
				p.board(vehicle, seat_id)
		"cargo":
			vehicle.open_cargo(self)
		_:
			if _pouring(p):
				VehicleService.refuel(vehicle, p.loadout)
			else:
				vehicle.set_open(id, not vehicle.is_open(id))

func _unlock(p: Player, method: String) -> void:
	var a := vehicle.access
	a.locked = false
	var at := global_position
	match method:
		"key":
			a.authorized = true
			Sfx.play_at("ui_click", at, -6.0, 12.0)
		"reach":
			Sfx.play_at("ui_click", at, -6.0, 12.0)
		"pick":
			Sfx.play_at("ui_click", at, -4.0, 12.0)
			Stimuli.emit(at, 4.0, "interaction", p)
		"force":
			vehicle.state.damage(vehicle.state.slot_for("window", "door", id), 1.0)
			vehicle.refresh()
			Sfx.play_at("impact_metal", at, 2.0, VehicleAccess.FORCE_NOISE)
			Stimuli.emit(at, VehicleAccess.FORCE_NOISE, "slam", p)
