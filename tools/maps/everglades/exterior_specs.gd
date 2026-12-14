extends RefCounted
## What each camp building looks like from outside, by the key used in specs.gd. Merged into
## the spec as "exterior" by exterior_build.gd; see exterior.gd for the keys. A building
## without an entry keeps the older decoration in timber.gd.

const EXTERIORS := {
	# Salt-grey laps, storm flaps over the workshop windows and a sign that has lost its nerve.
	"bait_marina": {
		"decay": 0.55, "shutter": "pbr_planks_blue@aged", "sash": "pbr_planks_white@silvered",
		"shutters": {"gear": "flap", "store": "side", "stock": "side", "office": "side", "workshop": "flap"},
		"gutters": [[0, "S", 2.2, 16.4, false, true], [1, "S", -27.3, -16.9, true, false], [0, "N", -16.4, 1.6, true, false]],
		"hoods": [["E", 3.75, 1.9], ["W", 0.32, 1.9], ["S", -22.0, 1.9]],
		"sign": {"text": "BAIT & TACKLE", "at": Vector2(-7.0, 3.4), "width": 11.0, "y": 5.45, "tall": 1.25, "foot": 5.13, "back": 5.66,
			"board": "pbr_planks_blue@aged", "ink": "pbr_metal_painted_white@weathered", "letter": 0.7, "slip": {9: [13.0, -0.05]}, "fish": true},
		"yard": [
			["ice_chest", Vector3(-7.6, 0.04, 8.13), 0.0],
			["fuel_tank", Vector3(17.75, 0.0, -5.5), 90.0],
			["bollard", Vector3(8.62, 0.0, 8.85)],
			["bollard", Vector3(12.78, 0.0, 8.85)],
			["fish_table", Vector3(6.6, 0.0, 8.1), 0.0],
			["flue", 13.2, 2.6, 5.43, 19.2],
			["life_ring", 7.2, 1.85, "S"],
			["wall_sign", -17.55, 1.75, "S", Vector2(1.36, 1.14), [["LIVE BAIT", 0.2], ["ICE  GAS", 0.2], ["BOAT HIRE", 0.14]]],
			["wall_sign", 5.2, 2.95, "S", Vector2(2.5, 0.38), [["ENGINE REPAIR", 0.22]], "pbr_planks_white@silvered", "pbr_metal_painted_black@aged", -1.2],
			["air_conditioner", -1.2, 1.95, "E"],
			["meter", 1.45, 1.6, "N", 3.2],
			["float_string", 2.9, 2.1, "W"],
			["cast_net", Vector3(-14.6, 2.46, 10.02)],
			["float_bunch", Vector3(-8.75, 2.46, 10.04)],
			["float_bunch", Vector3(-1.45, 2.46, 10.04), 4],
		],
	},
}
