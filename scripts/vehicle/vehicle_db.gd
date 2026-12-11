class_name VehicleDB
extends RefCounted
## Vehicle definitions and surface traction from data/vehicles.json. A new vehicle is a
## new entry there; code reads these keys and never branches on a vehicle id.

const PATH := "res://data/vehicles.json"
## Keys every definition must carry, by section ("" is the top level).
const REQUIRED := {
	"": ["name", "description", "class", "size", "mass", "center_of_mass", "cargo_center", "body", "engine", "transmission", "drivetrain", "max_speed_kmh", "offroad_speed_kmh", "reverse_speed_kmh", "drag_area", "steering", "brakes", "suspension", "wheels", "wading_depth", "fuel", "cargo", "hull", "seats", "interactions", "model", "slots", "electrical", "cooling", "wear", "damage"],
		"fuel": ["type", "capacity_l", "idle_lpm", "drive_lpm", "offroad_lpm", "heavy_lpm"],
	"body": ["width", "length", "clearance"],
	"engine": ["torque_curve", "idle_rpm", "stall_converter_rpm", "redline_rpm", "braking_nm", "start_seconds"],
	"transmission": ["gears", "reverse", "final_drive", "efficiency", "upshift_rpm", "downshift_rpm", "shift_seconds"],
	"steering": ["lock_deg", "lateral_limit", "rate", "return_rate"],
	"brakes": ["force", "front_bias", "handbrake_force", "handbrake_grip"],
	"suspension": ["stiffness", "damping_bump", "damping_rebound", "travel", "anti_roll", "roll_influence"],
	"wheels": ["radius", "width", "track", "wheelbase", "grip", "slide_grip"],
	"model": ["scene", "wheels", "openings", "windows", "steering", "needles", "warnings", "headlights"],
}
const DRIVETRAINS := ["awd", "fwd", "rwd"]

static var _data: Dictionary = {}

static func data() -> Dictionary:
	if _data.is_empty():
		var parsed = JSON.parse_string(FileAccess.get_file_as_string(PATH))
		if typeof(parsed) == TYPE_DICTIONARY:
			_data = parsed
		else:
			push_error("VehicleDB: cannot read %s" % PATH)
	return _data

static func ids() -> Array:
	return (data().get("vehicles", {}) as Dictionary).keys()

static func get_def(id: String) -> Dictionary:
	return (data().get("vehicles", {}) as Dictionary).get(id, {})

## A component category: its effect curve and how it is serviced.
static func part(id: String) -> Dictionary:
	return data().get("parts", {}).get(id, {})

static func surface(id: String) -> Dictionary:
	var table: Dictionary = data().get("surfaces", {})
	return table.get(id, table.get(data().get("fallback_surface", ""), {"grip": 1.0, "rolling": 0.015}))

## Everything wrong with a definition. Empty means it can be built.
static func problems(def: Dictionary) -> PackedStringArray:
	var out := PackedStringArray()
	for section: String in REQUIRED:
		var d: Dictionary = def if section == "" else def.get(section, {})
		for key: String in REQUIRED[section]:
			if not d.has(key):
				out.append("missing %s%s" % [section + "." if section != "" else "", key])
	if not out.is_empty():
		return out
	if String(def.drivetrain) not in DRIVETRAINS:
		out.append("unknown drivetrain " + String(def.drivetrain))
	if float(def.mass) <= 0.0:
		out.append("mass must be positive")
	if (def.transmission.gears as Array).is_empty():
		out.append("no forward gears")
	var seats: Array = def.seats
	if seats.is_empty() or String(seats[0].id) != "driver":
		out.append("the first seat must be the driver's")
	for s: Dictionary in def.slots:
		if part(String(s.part)).is_empty():
			out.append("slot %s names unknown part %s" % [s.id, s.part])
		elif String(s.item) != "" and not ItemDB.has(String(s.item)):
			out.append("slot %s names unknown item %s" % [s.id, s.item])
	if not ResourceLoader.exists(String(def.model.scene)):
		out.append("missing model " + String(def.model.scene))
	return out
