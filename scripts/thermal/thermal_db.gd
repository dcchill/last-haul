class_name ThermalDB
extends RefCounted
## Thermal tuning, loaded from data/thermal.json. Simulation code reads every
## threshold, profile and climate through here and hardcodes none of them.

const PATH := "res://data/thermal.json"

static var _data: Dictionary = {}

static func data() -> Dictionary:
	if _data.is_empty():
		load_data()
	return _data

static func load_data(path := PATH) -> void:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		push_error("ThermalDB: cannot open %s" % path)
		_data = _fallback()
		return
	var parsed = JSON.parse_string(f.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		push_error("ThermalDB: invalid JSON in %s" % path)
		_data = _fallback()
		return
	_data = parsed
	for e in validate():
		push_warning("ThermalDB: " + e)

## Replaces the loaded definitions (tests, modding). Pass {} to reload from disk.
static func override(d: Dictionary) -> void:
	_data = d.duplicate(true)
	if _data.is_empty():
		load_data()

static func _fallback() -> Dictionary:
	return {
		"tick_hz": 4,
		"neutral_climate": {"id": "neutral", "name": "Temperate", "base_c": 20.0, "swing_c": 0.0, "trend_c_h": 0.0, "wind": 0.0, "humidity": 0.5, "precip": "", "precip_rate": 0.0, "front_start": 0.0, "front_len": 0.0, "start_hour": 12.0, "interior_offset": 0.0, "ground_offset": 0.0},
		"climates": {},
		"volumes": {"building": {"priority": 1, "leak": 0.26, "tau_s": 420.0, "shelter": 0.88, "humidity": 0.55}},
		"room_kinds": {},
		"object_profiles": {},
	}

static func num(key: String, default := 0.0) -> float:
	return float(data().get(key, default))

static func climates() -> Dictionary:
	return data().get("climates", {})

static func neutral_climate() -> Dictionary:
	return (data().get("neutral_climate", {}) as Dictionary).duplicate()

static func volume_profile(kind: String) -> Dictionary:
	var v: Dictionary = data().get("volumes", {})
	return v.get(kind, v.get("building", {}))

static func room_profile_for(room_kind: String) -> String:
	return String((data().get("room_kinds", {}) as Dictionary).get(room_kind, "room"))

static func object_profile(id: String) -> Dictionary:
	return (data().get("object_profiles", {}) as Dictionary).get(id, {})

static func reliability() -> Dictionary:
	return data().get("reliability", {})

## The reliability profile for a weapon id, or {} when it has none.
static func weapon_profile(id: String) -> Dictionary:
	var r := reliability()
	var key := String((r.get("weapons", {}) as Dictionary).get(id, ""))
	return (r.get("profiles", {}) as Dictionary).get(key, {})

## Problems in the loaded data, as readable strings. Empty means valid.
static func validate() -> Array:
	var out: Array = []
	var rel := reliability()
	for w in rel.get("weapons", {}):
		if not (rel.get("profiles", {}) as Dictionary).has(String(rel.weapons[w])):
			out.append("weapon %s: unknown reliability profile" % w)
	for cause in rel.get("cause_weights", {}):
		for kind in rel.cause_weights[cause]:
			if not (rel.get("stoppages", {}) as Dictionary).has(kind):
				out.append("cause %s: unknown stoppage %s" % [cause, kind])
	if num("tick_hz") <= 0.0:
		out.append("tick_hz must be positive")
	var total := 0.0
	for id in climates():
		var c: Dictionary = climates()[id]
		total += float(c.get("weight", 0.0))
		for k in ["base_c", "wind", "humidity", "trend_c_h"]:
			if not (c.get(k) is Array and (c[k] as Array).size() == 2):
				out.append("climate %s: %s must be [min, max]" % [id, k])
		if not String(c.get("precip", "")) in ["", "rain", "snow"]:
			out.append("climate %s: unknown precip" % id)
	if not climates().is_empty() and total <= 0.0:
		out.append("climate weights sum to zero")
	var vols: Dictionary = data().get("volumes", {})
	for id in vols:
		if float(vols[id].get("tau_s", 0.0)) <= 0.0:
			out.append("volume %s: tau_s must be positive" % id)
	for k in data().get("room_kinds", {}):
		if not vols.has(String(data()["room_kinds"][k])):
			out.append("room kind %s: unknown volume profile" % k)
	for id in data().get("object_profiles", {}):
		var p: Dictionary = data()["object_profiles"][id]
		if float(p.get("conductance_w", 0.0)) <= 0.0 or float(p.get("mass_kg", 0.0)) <= 0.0:
			out.append("object profile %s: mass and conductance must be positive" % id)
	return out
