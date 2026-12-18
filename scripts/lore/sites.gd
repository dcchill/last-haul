extends RefCounted
## Floor pivot in metres, yaw in degrees. Local +Z is the reading side.
## Valley lots follow the graded terrain. Other coordinates are authored in
## the corresponding map scene, including the floor of each alpine building.
const Badlands := preload("res://scripts/world/badlands/records.gd")
const PLACEMENTS := {
	"badlands": Badlands.DESKS,
	"woodlands": {
		"intake": [Vector3(3.02, 0, 9.41), 180, "quarantine_zone"],
		"mill": [Vector3(6.8, 0, 16.16), 180, "industrial_sawmill"],
		"relay": [Vector3(2.25, 0, -3.19), 0, "relay_station"],
		"farm": [Vector3(-4.86, 0, -2.45), 90, "farmhouse"],
		"school_desk": [Vector3(1.97, 0, 5.15), 0, "woodlands_elementary"],
		"school_aid": [Vector3(7.84, -0.012, 11.48), 0, "woodlands_elementary"],
		"school_clinic": [Vector3(-1.32, 0, -5.8), 90, "woodlands_elementary"],
	},
	"everglades": {
		"visitor": [Vector3(-83.54, .06, 135.36), 90],
		"headquarters": [Vector3(-133.85, .06, 119.18), 90],
		"conservatory": [Vector3(-193.52, 0, 155.2), -90],
		"marina": [Vector3(-54.87, .06, -117.23), 147.63],
	},
	"whiteout": {
		"cable": [Vector3(-4.62, 98.12, 314.16), -90],
		"housing": [Vector3(268.05, 13.12, 103.7), 90],
		"research": [Vector3(-57.06, 151.12, -258.35), -90],
		"plant": [Vector3(403.72, 5.12, -244.5), 90],
	},
	"bunker": {
		"operations": [Vector3(37.95, 0, 18.02), 0],
		"garage": [Vector3(13.8, 0, 54), 180],
		"quarters": [Vector3(8.5, 4, 30.25), 90],
	},
	"terminal": {
		"dispatch": [Vector3(88.45, .06, 23.98), 180],
		"freight": [Vector3(-24.6, .06, -8.1), 0],
		"platform": [Vector3(32.94, .012, -31.4), 90],
	},
}

static func placement(zone: Node3D, map: String, site: String) -> Transform3D:
	if map == "badlands":
		return Badlands.desk(zone, site)
	var spec: Array = PLACEMENTS[map][site]
	var anchor: Vector3 = spec[0]
	if map == "woodlands":
		anchor += zone.landmarks[spec[2]]
	return Transform3D(Basis(Vector3.UP, deg_to_rad(spec[1])), anchor)
