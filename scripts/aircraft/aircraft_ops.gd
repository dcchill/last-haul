class_name AircraftOps
extends Node
## Per-raid aircraft bookkeeping that belongs to no single airframe:
##  - flying out: a piloted aircraft held high over the edge band of the operating area, with
##    fuel for the leg home, counts down and extracts the player with it (Raid.extract_by_air);
##  - parked aircraft: offered to the scav simulation as loot targets while nobody tends them;
##  - the last place the player's own aircraft was seen, for FIELD OS.
## One instance, added by the aircraft spawner on maps that allow aircraft.

const TICK_S := 1.0

var raid: Raid
## Seconds left on the fly-out countdown, or -1 when none is running.
var countdown := -1.0
## Aircraft uid -> what the player last saw of their own aircraft, from aboard or within
## SEEN_M: {"pos", "t", "health", "stage", "fuel_l", "capacity_l", "cargo", "aboard"}.
var last_seen: Dictionary = {}
const SEEN_M := 40.0

var _t := 0.0
var _flying: Aircraft = null

var airspace: Airspace
## The hangar record of the aircraft deployed with, until it has been set down.
var pending_deploy: Dictionary = {}

func begin(raid_: Raid) -> void:
	raid = raid_
	name = "AircraftOps"
	airspace = Airspace.new()
	add_child(airspace)
	airspace.begin(raid)

static func of(raid_: Raid) -> AircraftOps:
	return raid_.get_node_or_null("AircraftOps") as AircraftOps if raid_ != null else null

## The fly-out rule for this map, or {} where there is none.
func fly_out_cfg() -> Dictionary:
	var zone := String(raid.conditions.get("zone", "")) if raid != null else ""
	return AircraftDB.section("extraction").get(zone, {}).get("fly_out", {})

func _physics_process(dt: float) -> void:
	if raid == null or not raid.started or raid.finished:
		return
	if not pending_deploy.is_empty():
		var rec := pending_deploy
		pending_deploy = {}
		preload("res://scripts/aircraft/aircraft_spawner.gd").set_down(raid, rec)
	_fly_out(dt)
	_t -= dt
	if _t > 0.0:
		return
	_t = TICK_S
	for n in get_tree().get_nodes_in_group("aircraft"):
		var a := n as Aircraft
		if a == null or not is_instance_valid(a) or a.get_parent() != raid:
			continue
		if raid.scav_director != null:
			raid.scav_director.watch_aircraft(a)
		if a.uid != "":
			_witness(a)

func _witness(a: Aircraft) -> void:
	var p := raid.player
	if p == null or not is_instance_valid(p):
		return
	var aboard := a.occupants.values().has(p) or a.pilot() == p
	if not aboard and p.global_position.distance_to(a.global_position) > SEEN_M:
		return
	last_seen[a.uid] = {"pos": a.global_position, "t": raid.elapsed, "health": a.state.health_frac(), "stage": a.state.stage_name(),
		"fuel_l": a.state.fuel_l, "capacity_l": a.state.fuel_capacity(), "cargo": a.cargo.stacks().size(), "aboard": aboard,
		"name": String(a.def.get("name", a.type_id)), "destroyed": a.state.destroyed()}

# ------------------------------------------------------------------ flying out

## Why the aircraft the player is flying cannot leave the map yet, or "" when it can.
func fly_out_blocker(a: Aircraft) -> String:
	var cfg := fly_out_cfg()
	if cfg.is_empty():
		return "no way out by air here"
	if a.doomed or a.state.destroyed():
		return "aircraft failing"
	if a.state.fuel_l < float(cfg.get("min_fuel_l", 8.0)):
		return "not enough fuel for the leg out"
	if is_finite(a.flight.agl) and a.flight.agl < float(cfg.get("min_agl", 80.0)):
		return "climb above %d m" % int(cfg.get("min_agl", 80.0))
	if edge_distance(a.global_position) > float(cfg.get("edge_band_m", 260.0)):
		return "fly to the edge of the area"
	return ""

## Metres from a point to the nearest edge of the operating area (negative outside it).
func edge_distance(at: Vector3) -> float:
	if raid.zone.play_limit:
		return raid.zone.play_limit.distance(at)
	var b: Rect2 = raid.zone.bounds
	return minf(minf(at.x - b.position.x, b.end.x - at.x), minf(at.z - b.position.y, b.end.y - at.z))

func _fly_out(dt: float) -> void:
	if Coop.phase=="active":
		for member: Player in raid.field_squad():
			if member.piloting() and not member.down:
				var air := member.aircraft
				var reason := fly_out_blocker(air)
				var cfg := fly_out_cfg()
				var required := float(cfg.get("countdown",12.0))
				if reason!="":
					air.remove_meta("fly_deadline")
					air.set_meta("extraction_status","FLY OUT · "+reason.to_upper() if edge_distance(air.global_position)<float(cfg.get("edge_band_m",260.0))*2 else "")
					continue
				var deadline := float(air.get_meta("fly_deadline",raid.elapsed+required))
				air.set_meta("fly_deadline",deadline)
				air.set_meta("extraction_status","FLYING OUT · %d s" % ceili(maxf(deadline-raid.elapsed,0.0)))
				if raid.elapsed>=deadline:
					air.remove_meta("fly_deadline")
					raid.extract_by_air(air,"Flight out")
		return
	var a := _piloted()
	if a != _flying:
		if _flying != null and is_instance_valid(_flying):
			_flying.remove_meta("extraction_status")
		_flying = a
		countdown = -1.0
	if a == null:
		return
	var cfg := fly_out_cfg()
	if cfg.is_empty():
		return
	var why := fly_out_blocker(a)
	if why != "":
		countdown = -1.0
		# Only say anything once the pilot is near enough to the edge to be trying.
		var near := edge_distance(a.global_position) < float(cfg.get("edge_band_m", 260.0)) * 2.0
		a.set_meta("extraction_status", "FLY OUT · %s" % why.to_upper() if near else "")
		return
	if countdown < 0.0:
		countdown = float(cfg.get("countdown", 12.0))
	countdown -= dt
	a.set_meta("extraction_status", "FLYING OUT · %d s" % ceili(maxf(countdown, 0.0)))
	if countdown <= 0.0:
		a.remove_meta("extraction_status")
		raid.extract_by_air(a, "Flight out")

func _piloted() -> Aircraft:
	var p := raid.player
	if p == null or not is_instance_valid(p):
		return null
	var a = p.get("aircraft")
	if a is Aircraft and is_instance_valid(a) and (a as Aircraft).pilot() == p:
		return a
	return null
