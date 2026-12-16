class_name AircraftDB
extends RefCounted
## Aircraft definitions, external stores, loadouts, paints, economy and Redline response
## numbers from data/aircraft.json. A new aircraft is a new entry there and a GLB whose
## nodes it names; code reads these keys and never branches on an aircraft id.

const PATH := "res://data/aircraft.json"
const REQUIRED := {
	"": ["name", "class", "model", "mass", "center_of_mass", "inertia", "body", "hull", "skids", "seats", "interactions", "fuel", "cargo", "health", "flight", "landing", "damage", "noise", "maps"],
	"model": ["scene", "main_rotor", "tail_rotor", "anchors"],
	"body": ["length", "width", "rotor_radius", "rotor_height"],
	"fuel": ["item", "type", "capacity_l", "idle_lpm", "hover_lpm", "cruise_lpm", "max_lpm"],
	"cargo": ["grid", "max_kg"],
	"health": ["max", "bands"],
	"flight": ["max_thrust_n", "spool_up_s", "spool_down_s", "ready_rpm", "rate_deg", "assist_tilt_deg", "assist_climb_mps", "drag_area", "ceiling_m"],
}

static var _data: Dictionary = {}

static func data() -> Dictionary:
	if _data.is_empty():
		var parsed = JSON.parse_string(FileAccess.get_file_as_string(PATH))
		if typeof(parsed) == TYPE_DICTIONARY:
			_data = parsed
		else:
			push_error("AircraftDB: cannot read %s" % PATH)
	return _data

static func ids() -> Array:
	return (data().get("aircraft", {}) as Dictionary).keys()

static func get_def(id: String) -> Dictionary:
	return (data().get("aircraft", {}) as Dictionary).get(id, {})

static func weapon(id: String) -> Dictionary:
	return (data().get("weapons", {}) as Dictionary).get(id, {})

static func loadout(id: String) -> Dictionary:
	return (data().get("loadouts", {}) as Dictionary).get(id, {})

static func loadout_ids() -> Array:
	return (data().get("loadouts", {}) as Dictionary).keys()

static func paint(id: String) -> Dictionary:
	return (data().get("paints", {}) as Dictionary).get(id, {})

static func paint_ids() -> Array:
	return (data().get("paints", {}) as Dictionary).keys()

static func section(key: String) -> Dictionary:
	return data().get(key, {})

## Whether aircraft of this type may fly on `zone_id` at all.
static func supports(type: String, zone_id: String) -> bool:
	return zone_id in (get_def(type).get("maps", []) as Array)

## Any aircraft can fly on this map.
static func zone_supported(zone_id: String) -> bool:
	for id in ids():
		if supports(String(id), zone_id):
			return true
	return false

## Everything wrong with a definition. Empty means it can be built.
static func problems(def: Dictionary) -> PackedStringArray:
	var out := PackedStringArray()
	for section_key: String in REQUIRED:
		var d: Dictionary = def if section_key == "" else def.get(section_key, {})
		for key: String in REQUIRED[section_key]:
			if not d.has(key):
				out.append("missing %s%s" % [section_key + "." if section_key != "" else "", key])
	if not out.is_empty():
		return out
	if float(def.mass) <= 0.0:
		out.append("mass must be positive")
	var bands: Array = def.health.bands
	for i in bands.size():
		var b: Dictionary = bands[i]
		if not (b.has("above") and b.has("power") and b.has("handling")):
			out.append("health band %d needs above, power and handling" % i)
		elif i > 0 and float(b.above) >= float(bands[i - 1].get("above", 1.0)):
			out.append("health bands must run from best to worst")
	if not bands.is_empty() and float(bands[-1].get("above", 1.0)) > 0.0:
		out.append("the last health band must reach 0")
	var seats: Array = def.seats
	if seats.is_empty() or not bool(seats[0].get("controls", false)):
		out.append("the first seat must hold the controls")
	if not ItemDB.has(String(def.fuel.item)):
		out.append("unknown fuel item " + String(def.fuel.item))
	for lid in loadout_ids():
		for pylon: String in (loadout(lid).pylons as Dictionary):
			var w := weapon(String(loadout(lid).pylons[pylon]))
			if w.is_empty():
				out.append("loadout %s names an unknown store" % lid)
			elif not ItemDB.has(String(w.ammo_item)):
				out.append("store %s uses unknown ammunition %s" % [loadout(lid).pylons[pylon], w.ammo_item])
	if not ResourceLoader.exists(String(def.model.scene)):
		out.append("missing model " + String(def.model.scene))
	return out

static func vec(a: Array) -> Vector3:
	return Vector3(float(a[0]), float(a[1]), float(a[2]))
