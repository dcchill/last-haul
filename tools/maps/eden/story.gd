extends RefCounted
## Phase 5 data: what the campus says. Signs, wall fittings, left belongings, records and
## planting, all local to their building. The layers follow PROJECT_EDEN_LORE.md: ordinary
## work, then the early warnings, then the evacuation that failed. Station Zero's findings
## are kept back for Station Zero.

## Rooms people pass through: doors leading off them get a name plate on this side.
const CIRCULATION := ["corridor", "corridor2", "atrium", "eastlobby", "lobby2", "lobby", "exhibit"]

## [room, wall N/S/E/W, position along it 0..1, height, item, width, text, text pixel size].
## Items: "text" painted lettering, "sign" lettering on a plate, "board" pinned notices,
## "whiteboard", "poster", "chart" a wall map, "tools" a shadow board, "extinguisher", "clock".
const WALLS := {
	"hq": [
		["atrium", "W", 0.55, 3.35, "text", 5.0, "PROJECT EDEN", 0.0105],
		["atrium", "W", 0.55, 2.88, "text", 5.0, "GIVING NATURE A SECOND CHANCE", 0.0034],
		["atrium", "W", 0.43, 1.75, "sign", 2.5, "<  LABORATORIES AND WORKSHOP\nEAST WING AND OBSERVATION WARD  >\nOPERATIONS CENTER  UPSTAIRS", 0.0017],
		["atrium", "W", 0.72, 1.6, "sign", 1.25, "ALL STAFF\nASSEMBLE AT THE VISITOR CENTER\nBRING YOUR BADGE\nNO SAMPLES LEAVE SITE", 0.0011],
		["corridor", "N", 0.63, 1.55, "board", 1.4, "", 0.0],
		["corridor", "N", 0.316, 0.75, "extinguisher", 0.3, "", 0.0],
		["corridor", "S", 0.079, 1.55, "board", 1.2, "", 0.0],
		["envlab", "W", 0.52, 1.6, "whiteboard", 2.4, "SURVEYS SUSPENDED\nDO NOT HANDLE WILDLIFE\nDOUBLE BAG EVERYTHING", 0.0022],
		["water", "S", 0.7, 1.6, "chart", 1.8, "SAMPLING POINTS", 0.0016],
		["botany", "S", 0.36, 1.6, "poster", 1.1, "NATIVE WETLAND PLANTS", 0.0012],
		["lockers", "N", 0.75, 1.65, "sign", 1.2, "DECONTAMINATE BOOTS\nAND WADERS BEFORE ENTRY", 0.0012],
		["prep", "S", 0.74, 1.6, "sign", 1.1, "COLD STORE
POWER FAILED  SPECIMENS THAWED
MASK BEFORE ENTRY", 0.0012],
		["workshop", "N", 0.27, 1.55, "tools", 2.2, "", 0.0],
		["workshop", "N", 0.86, 0.75, "extinguisher", 0.3, "", 0.0],
		["security", "N", 0.28, 1.65, "chart", 1.4, "SITE PLAN", 0.0016],
		["observation", "S", 0.54, 1.6, "whiteboard", 2.4, "WARD  7 OF 4 BEDS\nGATOR TEAM  FEVER\nDAWES  BITE, LEFT HAND\nNO VISITORS", 0.002],
		["observation", "S", 0.8, 1.7, "sign", 1.2, "ISOLATION\nMASK AND GLOVES", 0.0016],
	],
	"hq2": [
		["ops", "S", 0.48, 1.9, "chart", 3.2, "RESTORATION AREA  LIVE STATIONS", 0.002],
		["openoffice", "N", 0.22, 1.6, "whiteboard", 2.2, "FIELD ROTA\nSTATION ZERO: VARGAS, OKAFOR\nEVERYONE ELSE: STAY IN", 0.002],
		["openoffice", "N", 0.83, 1.6, "poster", 1.1, "A HEALTHIER FLORIDA", 0.0012],
		["break", "N", 0.83, 1.6, "board", 1.2, "", 0.0],
		["break", "N", 0.14, 2.3, "clock", 0.4, "", 0.0],
		["conference", "S", 0.47, 1.75, "chart", 3.0, "PHASE THREE: RECONNECTING THE RIVER", 0.0019],
		["director", "N", 0.15, 1.7, "poster", 1.2, "FIRST WATER RELEASED", 0.0012],
		["director", "N", 0.83, 1.7, "poster", 1.2, "OUR PARTNERS", 0.0012],
		["server", "W", 0.5, 1.6, "sign", 1.2, "AUTHORISED STAFF ONLY\nDO NOT POWER DOWN", 0.0014],
	],
	"vc": [
		["exhibit", "S", 0.44, 3.9, "text", 6.0, "GIVING NATURE A SECOND CHANCE", 0.0048],
		["exhibit", "E", 0.16, 1.7, "poster", 2.0, "WHERE THE WATER WENT", 0.0016],
		["gift", "S", 0.5, 2.55, "text", 2.4, "SHOP FOR THE WETLANDS", 0.0026],
		["kids", "N", 0.78, 1.5, "poster", 1.3, "BE A JUNIOR RANGER", 0.0014],
		["office", "N", 0.6, 1.6, "whiteboard", 1.8, "TOURS CANCELLED\nBUSES 1100 AND 1500\n1500 NOT CONFIRMED", 0.0018],
		["lobby", "E", 0.18, 1.6, "chart", 1.5, "YOU ARE HERE", 0.0016],
	],
}

## Free lettering: [text, x, y, z, yaw, pixel size, plate width, plate height]. A zero plate
## is painted straight onto what is behind it.
const SIGNS := {
	"hq": [
		["RECEPTION", 11.0, 0.78, 10.52, 0.0, 0.0032, 0.0, 0.0],
	],
	"vc": [
		["A RIVER OF GRASS", -9.5, 2.32, 4.08, 0.0, 0.0024, 0.0, 0.0], ["A RIVER OF GRASS", -9.5, 2.32, 3.92, 180.0, 0.0024, 0.0, 0.0],
		["WHAT WE LOST", 1.08, 2.32, 3.0, 90.0, 0.0024, 0.0, 0.0], ["WHAT WE LOST", 0.92, 2.32, 3.0, -90.0, 0.0024, 0.0, 0.0],
		["GIVING IT BACK", -8.92, 2.32, -7.0, 90.0, 0.0024, 0.0, 0.0], ["GIVING IT BACK", -9.08, 2.32, -7.0, -90.0, 0.0024, 0.0, 0.0],
		["RESTORING THE RIVER OF GRASS", 1.5, 2.32, -7.92, 0.0, 0.0022, 0.0, 0.0], ["YOUR NEIGHBOURS AT WORK", 1.5, 2.32, -8.08, 180.0, 0.0022, 0.0, 0.0],
		["EVACUATION: WAIT HERE\nONE BAG EACH", -3.8, 1.82, 16.52, 180.0, 0.0018, 1.4, 0.34],
		["INFORMATION", 2.08, 0.75, 13.0, -90.0, 0.003, 0.0, 0.0],
	],
	"gh": [
		["GARDEN GUIDE\nPLEASE KEEP TO THE PATHS", -2.31, 1.82, -11.5, 90.0, 0.0016, 1.4, 0.32],
	],
}

## Interpretation plates on the conservatory's lecterns: [text, x, z, yaw].
const PLAQUES := [
	["CABBAGE PALM\nThe state tree.\nSurvives fire, flood\nand salt.", 2.2, -4.4, 0.0],
	["RESTORED, NOT BUILT\nEvery plant here was\nraised on site.", -2.4, 4.2, 180.0],
	["GHOST ORCHID\nPlease do not touch.", 8.8, -6.4, 0.0],
	["THE WATER GARDEN\nClean water starts\nwith living roots.", -10.8, 3.2, 0.0],
]

## [record id, x, height above the floor, z, yaw, model], per storey prefix.
const RECORDS := {
	"hq": [
		["eden_field_journal", -25.0, 0.96, -8.0, 90.0, "paper"],
		["eden_sample_log", -18.0, 0.96, -10.7, 0.0, "paper"],
		["eden_ward_log", 36.2, 0.9, -7.8, 0.0, "paper"],
	],
	"hq2": [
		["eden_early_warning", -17.1, 0.79, -14.0, 0.0, "paper"],
		["eden_station_zero", -3.8, 0.79, -10.3, 0.0, "paper"],
		["eden_director", 30.7, 0.79, 14.25, 180.0, "paper"],
	],
	"vc": [
		["eden_brochure", 2.28, 1.1, 14.0, -90.0, "paper"],
		["eden_evac_list", -3.8, 1.17, 16.48, 180.0, "board"],
		["eden_family_note", 9.0, 0.56, 13.1, 20.0, "paper"],
	],
}

## Belongings and spills with no collision: [kind, x, height above the floor, z, yaw].
const SCATTER := {
	"hq": [
		["luggage", 9.2, 0.0, 13.9, 15.0], ["suitcase", 12.4, 0.0, 11.3, 70.0], ["luggage", 16.2, 0.0, 12.4, -35.0],
		["blanket", 11.6, 0.0, 3.6, 64.0], ["papers", 11.2, 0.0, 8.6, 0.0], ["files", 19.0, 0.0, -3.6, 20.0],
		["papers", -20.0, 0.0, 0.4, 40.0], ["papers", -4.0, 0.0, -0.5, 10.0],
		["waders", -30.8, 0.0, -13.4, 30.0], ["samples", -16.2, 0.0, -8.0, 0.0], ["samples", 4.7, 0.0, -2.6, 180.0],
		["papers", -3.4, 0.0, -4.0, 0.0], ["waders", 4.6, 0.0, 13.6, -20.0], ["waders", 3.9, 0.0, 14.0, 10.0], ["suitcase", -2.8, 0.0, 12.8, 40.0],
		["blanket", 37.4, 0.0, -12.6, 0.0], ["papers", 34.0, 0.0, -9.4, 0.0], ["tins", 23.4, 0.0, -4.2, 0.0], ["files", 27.4, 0.0, 12.4, -10.0],
	],
	"hq2": [
		["files", -28.0, 0.0, -2.9, 12.0], ["papers", -27.7, 0.0, -5.0, 0.0], ["papers", -24.8, 0.0, -3.2, 60.0], ["files", -22.4, 0.0, -13.4, 90.0],
		["papers", -17.6, 0.0, -12.6, 0.0], ["papers", -1.2, 0.0, -5.4, 20.0], ["blanket", -12.8, 0.0, -3.2, 90.0], ["tins", -11.2, 0.0, -3.0, 0.0],
		["tins", -29.2, 0.0, 12.6, 0.0], ["files", -4.4, 0.0, 3.2, 0.0], ["papers", -12.0, 0.0, 4.0, 0.0], ["papers", 1.0, 0.0, 12.8, 0.0],
		["papers", 27.0, 0.0, -6.0, 0.0], ["files", 26.0, 0.0, 15.8, 40.0], ["papers", 28.6, 0.0, 13.0, 0.0], ["suitcase", 33.4, 0.0, 15.6, -25.0],
	],
	"vc": [
		["luggage", -3.4, 0.0, 10.3, 10.0], ["luggage", 4.4, 0.0, 16.6, 190.0], ["suitcase", 1.4, 0.0, 16.4, 25.0], ["suitcase", -2.6, 0.0, 14.8, -60.0],
		["blanket", -12.2, 0.0, 7.4, 4.0], ["blanket", -11.0, 0.0, 7.2, -6.0], ["blanket", 4.2, 0.0, 7.0, 88.0], ["tins", -12.2, 0.0, 5.4, 0.0],
		["luggage", 4.4, 0.0, -0.4, -80.0], ["tins", 3.6, 0.0, 5.8, 30.0], ["papers", -2.0, 0.0, 2.4, 0.0], ["papers", -11.4, 0.0, -9.4, 0.0],
		["toys", 8.8, 0.0, 15.4, 0.0], ["papers", 9.4, 0.0, -3.0, 0.0], ["files", 8.2, 0.0, -7.4, 15.0], ["suitcase", -8.2, 0.0, 10.4, 45.0],
	],
	"gh": [
		["waders", 12.8, 0.0, 10.2, -40.0], ["samples", 6.4, 0.0, 9.0, 90.0], ["blanket", 12.4, 0.0, 13.0, 90.0], ["tins", 11.0, 0.0, 12.6, 0.0],
		["papers", 12.6, 0.0, 11.6, 0.0],
	],
}

## Loose pots standing about the conservatory floor: [x, z, radius].
const POTS := [
	[-2.75, -9.0, 0.2], [-2.7, -9.7, 0.15], [2.7, -9.2, 0.18], [2.75, -13.8, 0.24], [-2.7, -14.0, 0.2], [2.7, -10.0, 0.13],
	[6.5, -6.4, 0.22], [7.2, -5.6, 0.16], [-6.9, 4.0, 0.24], [-6.4, 6.8, 0.2], [6.8, 4.4, 0.18],
	[13.9, 6.9, 0.2], [8.7, -7.2, 0.26], [9.6, -7.3, 0.18], [-9.0, 6.4, 0.22], [-14.2, 1.0, 0.2],
	[-4.4, 9.0, 0.18], [-4.3, 14.2, 0.24], [-3.6, 14.3, 0.17], [4.3, 14.3, 0.2], [1.8, 14.2, 0.16], [4.4, 8.8, 0.15],
]

## Ground planting without collision: [prop, x, height, z, scale]. "grounds" is in world space.
const PLANTS := {
	"hq": [
		# the atrium's own garden, left to grow
		["tree_palm", 14.3, 0.76, 1.6, 0.55], ["palmetto", 13.1, 0.76, 2.7, 0.7], ["palmetto", 15.1, 0.76, 2.9, 0.55],
		["grass_tuft", 13.0, 0.76, 0.9, 1.3], ["grass_tuft", 14.6, 0.76, 3.1, 1.1], ["grass_tuft", 15.2, 0.76, 0.8, 1.4],
		# courtyard
		["grass_tuft", 7.4, 0.82, -13.9, 1.2], ["grass_tuft", 9.1, 0.82, -14.2, 1.0], ["grass_tuft", 18.6, 0.82, -7.2, 1.3], ["sawgrass_clump", 20.5, 0.82, -7.8, 0.6],
		["grass_tuft", 17.2, 0.82, -13.6, 1.2], ["sawgrass_clump", 19.8, 0.82, -13.4, 0.55], ["grass_tuft", 11.0, 0.05, -8.2, 0.9], ["grass_tuft", 16.9, 0.05, -12.9, 1.0],
		["lilypad_patch", 12.4, 0.27, -11.0, 0.8], ["lilypad_patch", 14.8, 0.27, -10.1, 0.7], ["cattail_reeds", 15.6, 0.1, -11.6, 0.8],
	],
	"vc": [
		["grass_tuft", -12.4, 0.77, 19.6, 1.2], ["grass_tuft", -10.0, 0.77, 20.1, 1.0], ["grass_tuft", 10.1, 0.77, 19.5, 1.1], ["sawgrass_clump", 12.4, 0.77, 19.9, 0.55],
		["grass_tuft", -7.6, 0.05, 21.2, 0.8], ["grass_tuft", 8.9, 0.05, 18.6, 0.9], ["grass_tuft", 14.0, 0.0, -9.0, 1.2], ["palmetto", 14.6, 0.0, -2.0, 0.8],
		["sawgrass_clump", 14.5, 0.0, 6.0, 0.8], ["grass_tuft", 14.1, 0.0, 12.6, 1.3], ["palmetto", -14.6, 0.0, -9.0, 0.7],
	],
	"gh": [
		["palmetto", -6.4, 0.05, 5.9, 0.6], ["grass_tuft", 4.0, 0.05, -4.0, 0.9], ["grass_tuft", -3.9, 0.05, 3.9, 1.1], ["grass_tuft", 3.7, 0.05, 4.1, 0.8],
		["sawgrass_clump", 14.2, 0.05, 6.4, 0.6], ["grass_tuft", 8.5, 0.05, -2.4, 1.0], ["grass_tuft", 8.6, 0.05, 3.9, 0.9], ["palmetto", -14.0, 0.05, -2.8, 0.65],
		["grass_tuft", -13.9, 0.05, 2.4, 1.2], ["grass_tuft", -8.4, 0.05, -2.6, 0.8], ["cattail_reeds", -13.0, 0.1, 0.6, 1.0], ["lilypad_patch", -10.6, 0.27, 0.8, 0.9],
		["grass_tuft", -16.2, 0.0, 6.0, 1.4], ["palmetto", -16.6, 0.0, -4.0, 1.0], ["sawgrass_clump", 16.4, 0.0, -5.0, 1.0], ["grass_tuft", 16.0, 0.0, 3.0, 1.5],
		["palmetto", 6.0, 0.0, 16.6, 0.9], ["sawgrass_clump", -7.0, 0.0, 16.2, 0.9],
	],
	"grounds": [
		# beds along both sides of the campus walk, clear of the two link paths
		["palmetto", -101.9, 0.0, 83.0, 0.9], ["grass_tuft", -101.4, 0.0, 87.0, 1.3], ["sawgrass_clump", -102.3, 0.0, 92.0, 0.9], ["palmetto", -101.8, 0.0, 96.5, 0.8],
		["grass_tuft", -101.3, 0.0, 109.0, 1.2], ["palmetto", -102.0, 0.0, 113.5, 1.0], ["grass_tuft", -101.5, 0.0, 118.0, 1.0], ["sawgrass_clump", -102.2, 0.0, 124.0, 0.85],
		["grass_tuft", -94.5, 0.0, 83.5, 1.2], ["sawgrass_clump", -94.0, 0.0, 89.0, 0.9], ["palmetto", -94.4, 0.0, 95.0, 1.0], ["grass_tuft", -94.6, 0.0, 101.0, 1.3],
		["palmetto", -94.2, 0.0, 108.0, 0.8], ["grass_tuft", -94.5, 0.0, 114.0, 1.1], ["sawgrass_clump", -94.1, 0.0, 119.0, 0.8],
		# weeds taking the parking's edges
		["grass_tuft", -171.2, 0.0, 133.0, 0.8], ["grass_tuft", -171.0, 0.0, 152.0, 1.0], ["grass_tuft", -160.0, 0.0, 163.4, 1.1], ["palmetto", -150.0, 0.0, 165.6, 0.8],
		["grass_tuft", -141.0, 0.0, 163.5, 0.9], ["grass_tuft", -118.0, 0.0, 163.6, 1.2], ["sawgrass_clump", -108.0, 0.0, 165.8, 0.9], ["grass_tuft", -92.0, 0.0, 163.4, 0.9],
		["grass_tuft", -152.0, 0.0, 129.7, 0.7], ["grass_tuft", -110.0, 0.0, 129.7, 0.8], ["grass_tuft", -70.0, 0.0, 163.8, 1.2],
		# river boardwalk and the monument
		["cattail_reeds", -108.6, 0.0, 79.4, 1.0], ["cattail_reeds", -101.0, 0.0, 78.8, 0.9], ["sawgrass_clump", -109.4, 0.0, 81.6, 1.0],
		["palmetto", -32.4, 0.0, 131.4, 0.8], ["grass_tuft", -27.4, 0.0, 136.0, 1.1], ["grass_tuft", -30.6, 0.0, 132.4, 1.0],
	],
}

## Climbing growth: [from, to] strands, per building.
const VINES := {
	"gh": [
		[Vector3(-3.3, 0.1, -8.0), Vector3(-3.4, 5.3, -8.0)], [Vector3(8.0, 0.1, -3.4), Vector3(8.0, 5.4, -3.2)], [Vector3(-8.0, 0.1, 3.3), Vector3(-7.9, 5.4, 3.4)],
		[Vector3(-3.3, 5.5, -8.0), Vector3(-2.1, 8.0, -4.95)], [Vector3(8.0, 5.5, -3.3), Vector3(5.0, 8.0, -2.05)], [Vector3(-8.0, 5.5, 3.3), Vector3(-5.0, 8.0, 2.05)],
		[Vector3(-3.2, 0.9, -15.1), Vector3(-3.2, 3.2, -14.0)], [Vector3(-3.2, 3.2, -14.0), Vector3(-0.2, 4.55, -12.7)],
		[Vector3(15.05, 0.4, -7.0), Vector3(15.05, 3.2, -4.6)], [Vector3(15.0, 3.2, -4.6), Vector3(11.5, 4.8, -4.0)],
		[Vector3(-15.05, 0.4, -1.0), Vector3(-15.05, 3.2, 0.8)], [Vector3(-15.0, 3.2, 0.8), Vector3(-12.2, 4.4, 2.0)],
		[Vector3(-5.05, 0.9, 14.0), Vector3(-5.05, 3.0, 11.0)], [Vector3(5.2, 0.2, 15.2), Vector3(7.4, 3.2, 15.2)],
	],
	"vc": [
		[Vector3(13.84, 0.1, -12.0), Vector3(13.84, 4.1, -11.2)], [Vector3(13.84, 0.1, -11.6), Vector3(13.84, 3.0, -9.6)],
		[Vector3(13.84, 0.1, 0.2), Vector3(13.84, 3.9, 1.0)],
	],
}
