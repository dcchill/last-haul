extends RefCounted

const SCENE := "res://scenes/maps/badlands/badlands.tscn"
const TITLE := "Badlands"
const CHART := "res://data/field_maps/river_bend.res"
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
		"id": "high_desert", "name": "High desert", "base_c": 27.0, "swing_c": 5.0, "wind": 2.8, "humidity": 0.18,
		"start_hour": 17.4 if cond.time == "dusk" else 9.7, "ground_offset": 4.0,
	}, true)

## The old survey used different ground heights and a wider operating area.
## Move only an outstanding recovery, keeping ownership, cargo and expiry.
## The aircraft parked on the west side of the 52 m pad clears the found spawn.
static func migrate_recovery(profile: Object) -> void:
	if profile.flags.has("badlands_river_bend_survey"):
		return
	var pad: Dictionary = AircraftDB.section("spawns").badlands.sites[0]
	for rec: Dictionary in AircraftHangar.in_field(profile, "badlands"):
		rec.site.pos = [pad.x - 14.0, pad.y, pad.z]
		rec.site.yaw = 0.0
	profile.flags["badlands_river_bend_survey"] = true
