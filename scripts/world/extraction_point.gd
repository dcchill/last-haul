class_name ExtractionPoint
extends Node3D
## Physical extraction. The player signals from the beacon, then must hold the
## extraction zone through a countdown. Signalling is noisy, so infected may come.

signal state_changed

var extract_id := "north"
var display_name := "North Checkpoint"
var radius := 6.0
var countdown := 10.0
var call_time := 1.6
## "available" | "locked" | "calling" | "done"
var state := "available"
var requirement := ""
var noise_radius := 40.0
## A vehicle may leave by this exit. Driven into the zone and stopped, it calls the
## extraction itself, and goes out with its driver.
var vehicle_ok := false
var _t := 0.0
var _beep_t := 0.0
var _last_refusal := ""
var _noise_t := 0.0
var zone_center := Vector3.ZERO
var light: OmniLight3D

func setup(id: String, name_: String, zone_offset: Vector3, locked_reason := "") -> void:
	extract_id = id
	display_name = name_
	zone_center = zone_offset
	if locked_reason != "":
		state = "locked"
		requirement = locked_reason
	add_to_group("extractions")
	light = OmniLight3D.new()
	light.light_color = Color(0.3, 1.0, 0.45) if state == "available" else Color(1.0, 0.25, 0.15)
	light.omni_range = 4.0
	light.light_energy = 0.8
	light.position = Vector3(0, 1.6, 0)
	add_child(light)

func unlock() -> void:
	if state == "locked":
		state = "available"
		requirement = ""
		light.light_color = Color(0.3, 1.0, 0.45)
		state_changed.emit()

func zone_pos() -> Vector3:
	return global_transform * zone_center

func get_prompt(p) -> String:
	match state:
		"locked":
			return "%s — unavailable: %s" % [display_name, requirement]
		"available":
			return "Signal extraction at %s" % display_name
		"calling":
			return "Extraction inbound — hold the zone (%ds)" % ceili(countdown - _t)
	return ""

func get_interact_time(_p) -> float:
	return call_time if state == "available" else 0.0

## Why `v` cannot leave this way. Empty means it can.
func vehicle_blocker(v: Vehicle) -> String:
	if not vehicle_ok:
		return "Vehicles cannot leave here"
	if v.state.destroyed():
		return "The vehicle is wrecked"
	if v.is_tipped():
		return "The vehicle is on its side"
	var rule: Dictionary = VehicleDB.data().extraction
	if v.state.fuel_l < float(rule.min_fuel_l):
		return "The vehicle is out of fuel"
	if bool(rule.needs_engine) and not v.drive.engine_running:
		return "The engine is not running"
	return ""

func _begin_call(p) -> void:
	state = "calling"
	_t = 0.0
	Sfx.play_at("radio_static", global_position + Vector3.UP, 0.0, 40.0)
	Stimuli.emit(global_position, noise_radius, "machinery", p)
	state_changed.emit()

func interact(p) -> void:
	if state == "available":
		_begin_call(p)

func player_in_zone(p: Node3D) -> bool:
	var a := zone_pos()
	return Vector2(p.global_position.x - a.x, p.global_position.z - a.z).length() <= radius and absf(p.global_position.y - a.y) < 3.0

## A driver who has pulled up in the zone calls the extraction without leaving the seat.
func _watch_for_vehicle(p: Player) -> void:
	var v := p.vehicle
	if v == null or p.seat_id != "driver" or not player_in_zone(p) or v.speed_kmh() > Vehicle.EXIT_KMH:
		return
	var why := vehicle_blocker(v)
	if why != "":
		if why != _last_refusal:
			_last_refusal = why
			Game.raid.notify("%s: %s" % [display_name, why], "danger")
		return
	_last_refusal = ""
	_begin_call(p)

## The vehicle that leaves with the player, or null. Only the one they are driving, and only
## by an exit that takes vehicles.
func departing_vehicle(p: Player) -> Vehicle:
	var v := p.vehicle
	if v == null or p.seat_id != "driver" or vehicle_blocker(v) != "":
		return null
	return v

func progress() -> float:
	return clampf(_t / countdown, 0.0, 1.0) if state == "calling" else 0.0

func _process(dt: float) -> void:
	if Game.raid == null or Game.raid.player == null:
		return
	if not Coop.authority():
		if state=="calling":
			_t = minf(countdown,_t+dt)
			light.light_energy = 0.8 + 1.2 * absf(sin(_t*4.0))
		return
	var p: Player = Game.raid.player
	if Coop.phase == "active":
		for member in Game.raid.squad():
			if not member.dead and player_in_zone(member):
				p = member
				if member.vehicle and member.seat_id=="driver" and not member.down:
					break
	if p.dead:
		return
	if state == "available" and vehicle_ok and not p.down:
		_watch_for_vehicle(p)
	if state != "calling":
		return
	if not player_in_zone(p):
		state = "available"
		_t = 0.0
		Game.raid.notify("Left the extraction zone — extraction aborted", "danger")
		Sfx.ui("ui_error")
		state_changed.emit()
		return
	_t += dt
	_beep_t -= dt
	_noise_t -= dt
	if _beep_t <= 0.0:
		_beep_t = 1.0
		Sfx.play("extract_beep", -10.0, 0.0)
	if _noise_t <= 0.0:
		_noise_t = 4.0
		Stimuli.emit(zone_pos(), noise_radius * 0.6, "machinery", null)
	light.light_energy = 0.8 + 1.2 * absf(sin(_t * 4.0))
	if _t >= countdown:
		state = "done"
		Sfx.play("extract_done", -4.0, 0.0)
		Game.raid.extract(self)
