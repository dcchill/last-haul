extends RefCounted

const SCENE := "res://scenes/maps/badlands/badlands.tscn"
const TITLE := "Badlands"
const BRIEF := "General Harlow holds Ellis AFB for West JCC. Trace the lost evacuation from Mercy Springs to Camp Haven or follow the 2035 incident records east to Eidolon Site 09. Stay inside the quarantine line."
const INSERTIONS := {
	"ellis_apron": "Ellis Command Court",
	"ellis_fan": "Filter Road",
	"ellis_ridge": "Isolation Approach",
	"ellis_basin": "Mercy Commons",
}

static func prepare(cond: Dictionary) -> void:
	cond.climate = ThermalDB.neutral_climate()
	cond.climate.merge({
		"name": "Dry desert", "base_c": 27.0, "swing_c": 5.0, "wind": 2.8, "humidity": 0.18,
		"start_hour": 17.4 if cond.time == "dusk" else 9.7, "ground_offset": 4.0,
	}, true)
