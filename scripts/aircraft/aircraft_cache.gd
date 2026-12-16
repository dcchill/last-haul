class_name AircraftCache
extends LootContainer
## The cargo bay of a parked aircraft as the scav simulation sees it: a loot target whose grid
## is the aircraft's own cargo, so whatever a scav takes is really gone from the bay and really
## in the scav's pack. It has no prompt and no collision; the player keeps using the cargo door.
## The scav director re-registers it when the aircraft has been flown somewhere else.

var aircraft: Aircraft
## Where the simulation was last told it stands.
var registered_at := Vector3.INF
var key := -1

static func of(a: Aircraft) -> AircraftCache:
	for c in a.get_children():
		if c is AircraftCache:
			return c
	var cache := AircraftCache.new()
	cache.aircraft = a
	cache.name = "ScavCache"
	cache.label = "%s cargo" % String(a.def.get("name", "aircraft"))
	cache.table_id = "aircraft_cargo"
	cache.grid = a.cargo
	cache.searched = true
	cache.search_time = 0.0
	a.add_child(cache)
	cache.position = AircraftDB.vec(a.def.cargo.get("center", [0, 1, 0.3]))
	return cache

## Something stops a scav from working here: someone aboard, the engine turning, not settled
## on the ground, or a wreck that is burning.
func attended() -> bool:
	var a := aircraft
	if a == null or not is_instance_valid(a) or a.is_queued_for_deletion():
		return true
	return not a.occupants.is_empty() or a.engine_running() or not a.grounded() or a.speed_mps() > 0.5 or a.doomed

## Worth the simulation's attention at all: parked, unattended, with something in the bay
## or fuel in the tank.
func open_to_scavs() -> bool:
	return not attended() and (not grid.is_empty() or aircraft.state.fuel_l > 1.0)

func get_prompt(_p) -> String:
	return ""

## What the simulation weighs it at: the cargo plus the fuel a can could carry off.
func grid_value() -> int:
	var fuel := 0.0
	if aircraft != null and is_instance_valid(aircraft):
		var can: Dictionary = ItemDB.get_def(String(aircraft.def.fuel.item))
		var per_l := float(can.get("value", 0)) / maxf(float(can.get("fuel", {}).get("litres", 20)), 1.0)
		fuel = minf(aircraft.state.fuel_l, float(can.get("fuel", {}).get("litres", 20))) * per_l
	return super.grid_value() + int(fuel)
