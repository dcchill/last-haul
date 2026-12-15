extends RefCounted
## The western and southern wilds, traced from
## "Documentation/development/Everglades/wilds plan.png" (2500 px, 0.25 m a pixel:
## x = px * 0.25 - 412.1, z = py * 0.25 - 187.5). Everything here is world metres.

const BOUNDS := Rect2(-412.1, -187.5, 625.0, 625.0)
## The first map's ground, which this build leaves alone.
const OLD := Rect2(-212.9, -187.5, 425.8, 375.0)
## The terrain grid keeps its 1.25 m corners where they were, so old banks and sand fit.
const TERRAIN_SIZE := Vector2(720, 720)
const TERRAIN_AT := Vector3(-100, 0, 125)
const WATER_LEVEL := -0.3
const DEEP := 2.4
const BANK := 3.2
const FORD := 0.55

## Open channels: [name, width, [x, z]...].
const CHANNELS := [
	["WildNorth", 18.5, [[-228, -205], [-237, -242]]],
	["WildSouth", 20.0, [[-220, 80], [-250, 76], [-282, 68], [-308, 55], [-330, 32], [-350, 11], [-376, -7], [-412, -24], [-470, -50]]],
	["WildWest", 24.0, [[-302, 60], [-325, 92], [-342, 125], [-343, 163], [-321, 217], [-293, 262], [-277, 303], [-285, 350], [-307, 382], [-330, 415], [-344, 437], [-368, 492]]],
	["WildBranch", 19.0, [[-312, 385], [-285, 368], [-250, 343], [-200, 318], [-170, 298], [-140, 262], [-105, 233], [-66, 229], [-30, 244], [-8, 266], [6, 290]]],
	["PondRing", 18.0, [[-333, -129], [-315, -120], [-309, -107], [-318, -92], [-337, -83], [-355, -90], [-358, -108], [-349, -124], [-333, -129]]],
	["PondStream", 14.0, [[-346, -78], [-351, -52], [-357, -26], [-353, 2], [-348, 16]]],
]
## The thin creek between the lakes, shallow enough to wade.
const CREEK := [[-100, 338], [-80, 330], [-65, 320], [-49, 330], [-30, 322], [-12, 316]]
## Filled basins: [name, depth, bank, [x, z]...].
const BASINS := [
	["WildPondArm", 2.2, 5.0, [[-380, -103], [-363, -111], [-350, -100], [-344, -88], [-338, -73], [-347, -64], [-373, -68], [-381, -86]]],
	["WildBigLake", 2.6, 9.0, [[-52, 265], [-23, 249], [9, 254], [30, 249], [42, 252], [57, 272], [54, 292], [42, 311], [43, 337], [52, 347], [38, 362], [9, 367], [-13, 351], [-26, 328], [-35, 304], [-45, 281]]],
	["WildSouthLake", 2.4, 8.0, [[-209, 410], [-201, 382], [-178, 366], [-159, 353], [-136, 340], [-114, 327], [-104, 312], [-87, 309], [-75, 327], [-72, 356], [-88, 376], [-120, 392], [-143, 405], [-169, 416], [-196, 415]]],
]
## Shallow crossings: [channel, x, z, landmark name].
const FORDS := [
	["WildSouth", -262, 73, "ford_wild_south"],
	["WildSouth", -392, -15, "ford_wild_far"],
	["WildWest", -342, 140, "ford_wild_river_north"],
	["WildWest", -279, 302, "ford_wild_river_south"],
	["WildBranch", -200, 318, "ford_wild_branch"],
	["WildBranch", -68, 229, "ford_wild_lakes"],
	["PondStream", -356, -30, "ford_wild_pond"],
]

## The highway carries on from both of its old ends.
const HIGHWAY_NORTH := [[-260.4, -140.0], [-292, -160], [-322, -174], [-354, -188], [-386, -204], [-445, -234]]
const HIGHWAY_SOUTH := [[102.6, 217.5], [115, 248], [124, 285], [127, 330], [126, 380], [131, 420], [135, 440], [141, 487]]
const HIGHWAY_WIDTH := 11.0

## The two roadblocks: [old beacon, old outward direction, new beacon, new outward direction].
const ROADBLOCKS := [
	[[-204.4, -108.0], [-140, -102], [-335, -180], [-32, -14]],
	[[82.6, 181.0], [12.5, 16.5], [130.8, 419], [4, 17]],
]

## Places people got to: [name, x, z, radius]. Kept clear of plants and relief.
const CAMPS := [
	["LakeFishCamp", -158, 331, 11.0],
	["HuntingCamp", -386, 232, 9.0],
	["StrandedSkiff", 12, 377, 7.0],
	["BackwaterCamp", -92, 414, 8.0],
	["NorthWreck", -300, -157, 6.0],
	["SouthWreck", 118, 262, 7.0],
	["PondCache", -333, -106, 5.0],
]
## Dressing: [camp, kind, dx, dz, yaw] and, if searchable, label and loot table.
const CAMP_PROPS := [
	["LakeFishCamp", "scavenger_tent", -4.0, -2.0, 35], ["LakeFishCamp", "campfire", 0.0, 0.0, 0], ["LakeFishCamp", "drying_rack", 3.5, -3.0, 70],
	["LakeFishCamp", "skiff", 6.0, 5.0, -48], ["LakeFishCamp", "crab_trap", 3.0, 3.0, 12], ["LakeFishCamp", "crab_trap", 3.5, 3.4, 51],
	["LakeFishCamp", "lawn_chair", 1.4, 1.2, 215], ["LakeFishCamp", "food_cooler", -1.8, 2.2, 15, "Fish Cooler", "food_supply"],
	["LakeFishCamp", "duffel_bag", -3.2, 0.8, 80, "Duffel Bag", "survivor_stash"],
	["HuntingCamp", "scavenger_tent", -2.5, 1.0, 110], ["HuntingCamp", "campfire", 1.0, 0.0, 0], ["HuntingCamp", "barrel", 3.0, -2.0, 0],
	["HuntingCamp", "crate", 2.0, 2.5, 25, "Hunting Crate", "crate"], ["HuntingCamp", "crate_mil", -3.6, -2.4, 62, "Ammunition Case", "loose_ammo"],
	["StrandedSkiff", "skiff", 0.0, 0.0, 128], ["StrandedSkiff", "buoy", 2.4, 1.0, 0], ["StrandedSkiff", "food_cooler", -1.9, 1.4, 40, "Cooler", "food_supply"],
	["BackwaterCamp", "fishing_net_rack", 0.0, -2.0, 15], ["BackwaterCamp", "campfire", 2.0, 1.5, 0], ["BackwaterCamp", "pallet_stack", -3.0, 1.0, 40],
	["BackwaterCamp", "metal_crate", -1.0, 2.5, 8, "Tackle Locker", "tool_kit"],
	["NorthWreck", "car_rust", 0.0, 0.0, 62, "Abandoned Car", "vehicle"], ["NorthWreck", "suitcase", 2.2, 1.6, 30],
	["SouthWreck", "pickup_truck", 0.0, 0.0, -80, "Pickup Truck", "vehicle"], ["SouthWreck", "utility_trailer", 1.2, -5.5, -78], ["SouthWreck", "trash_bags", 3.4, 2.0, 0],
	["PondCache", "duffel_bag", 0.0, 0.0, 20, "Stashed Bag", "hidden_cache"], ["PondCache", "lawn_chair", 1.6, 0.8, 160],
]

## Infected: [kinds, x, z, chance, area, patrol offsets].
const SPAWNS := [
	[["drifter"], -268, -122, 0.7, "Heron Pond", [[0, 0], [10, 8]]],
	[["drifter", "stalker"], -338, -40, 0.6, "Heron Pond", []],
	[["stalker"], -300, 12, 0.7, "Cypress Strand", [[0, 0], [-12, 6], [-4, 16]]],
	[["drifter"], -252, 128, 0.8, "Cypress Strand", [[0, 0], [8, 20]]],
	[["brute"], -283, 190, 0.5, "Cypress Strand", []],
	[["drifter"], -382, 215, 0.8, "Hunting Camp", [[0, 0], [6, 22]]],
	[["stalker"], -372, 330, 0.6, "Hunting Camp", []],
	[["drifter"], -230, 250, 0.7, "Mangrove Reach", [[0, 0], [18, -6]]],
	[["drifter", "stalker"], -170, 345, 0.8, "Twin Lakes", [[0, 0], [14, -12]]],
	[["drifter"], -145, 300, 0.6, "Twin Lakes", []],
	[["stalker"], -58, 392, 0.7, "Twin Lakes", [[0, 0], [28, 6]]],
	[["drifter"], 74, 300, 0.7, "Coast Highway South", [[0, 0], [8, 34]]],
	[["brute"], 60, 405, 0.5, "South Hammock", []],
	[["drifter"], 160, 330, 0.7, "South Hammock", [[0, 0], [-6, 30]]],
]

## Southern way in.
const INSERTION := {"id": "lake_camp", "at": [-150, 399], "look": [-150, 340]}
## [name, x, z, width, depth] for the raid map.
const PLACES := [
	["Heron Pond", -333, -90, 130, 110], ["Cypress Strand", -345, 130, 130, 190], ["Mangrove Reach", -200, 290, 180, 90],
	["Twin Lakes", -75, 345, 270, 130], ["South Hammock", 120, 345, 180, 160],
]

## Areas the vegetation scenes are split into: [file, rect]. First match wins.
const AREAS := [
	["northwest_pond", Rect2(-413, -188, 200, 215)],
	["west_cypress", Rect2(-413, 27, 200, 200)],
	["southwest_swamp", Rect2(-413, 227, 200, 211)],
	["south_lakes", Rect2(-213, 187, 215, 251)],
	["southeast_hammock", Rect2(2, 187, 211, 251)],
]
