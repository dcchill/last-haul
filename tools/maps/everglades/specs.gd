extends RefCounted
## Floor plans of the Everglades buildings, in local metres with the long axis on X.
## Sides: N = -Z, S = +Z, W = -X, E = +X.
##
## room:    {id: [x0, z0, x1, z1, recipe, options]}
##   options: floor, h (own ceiling), light ("fluor", "warm", "red", "off", ""),
##            spawn [kinds, chance, rest], f [furniture]
## furniture: [kind, side, fraction along the wall]        against that wall, facing in
##            [kind, "C", Vector2 offset, yaw]            free standing, from the room centre
##   A "#" kind is searchable: [..., [label, loot table]] last. A "$" entry is loose loot.
## doors:   [room, other room or side, fraction, kind, width]
##   kinds: "door" (hinged leaf), "open" (leafless doorway), "arch" (wide, no leaf),
##          "dock" (tall roller opening), "gap" (smashed through)
## porches: [side, wall coordinate, from, to, depth] along an outside wall.
## walls: [x0, z0, x1, z1, from, to, material(, rotation)] free-standing cover in building
##   space, heights above the floor: counters, half partitions, broken walls, fallen beams.
## doors also takes "window", an interior window between two rooms.
## look: "timber", "metal", "masonry" or "concrete" (timber.gd).
## pilasters: spacing in metres of the piers down a large building's walls.

const BUILDINGS := {
# ------------------------------------------------------------------ east cluster
"family_cabin": {
	"title": "Family Cabin", "h": 3.0, "look": "timber", "wall": "siding_blue", "inner": "plaster", "floor": "wood_floor", "roof": "pbr_steel_galvanised@rusted",
	"batten": "pbr_planks_white@weathered",
	"roofs": [[-10, -5.75, 10, 5.75]],
	"story": "They were packing for the boat when something came to the door. The sofa went against it.",
	"porches": [["N", -5.75, -9.4, 0.6, 2.2]],
	"lamps": [[-4.2, 2.0, -5.9, 0, -1]],
	"hang": [[-8.2, 2.3, -7.75, "net"], [-1.2, 2.3, -7.75, "buoys"]],
	"walls": [
		[0, -3.2, 1.8, -2.55, 0, 1, "wood_dark"],
		[-0.06, -3.26, 1.86, -2.49, 0.99, 1.05, "wood"],
		[-10, 0, -8.3, 0.22, 0, 1.15, "wood_dark"],
	],
	"rooms": {
		"living": [-10, -5.75, -2, 5.75, "living", {"light": "warm", "f": [["tv_stand", "S", 0.1], ["bookshelf", "S", 0.9], ["dresser", "W", 0.1], ["armchair", "W", 0.45], ["sofa", "C", Vector2(0.3, -2.7), 180], ["coffee_table", "C", Vector2(-2, -1.9), 70], ["boxes", "C", Vector2(2.6, -4.3), 10], ["dining_table", "C", Vector2(0.8, 2.7), 0], ["dining_chair", "C", Vector2(-0.6, 2.7), 90], ["dining_chair", "C", Vector2(2.1, 2.4), -60], ["dining_chair", "C", Vector2(1, 4.2), 180], ["#suitcase", "C", Vector2(-1.7, 1.1), 25, ["Packed Suitcase", "house_bedroom"]], ["suitcase", "C", Vector2(-1.1, 0.7), -10], ["backpack", "C", Vector2(2.8, 0.9), 120]]}],
		"kitchen": [-2, -5.75, 4, -0.2, "kitchen", {"floor": "lino", "light": "off", "f": [["#fridge", "E", 0.15, ["Fridge", "house_kitchen"]], ["#kitchen_counter", "N", 0.25, ["Kitchen Counter", "house_kitchen"]], ["stove", "N", 0.85], ["pantry_cabinet", "E", 0.85], ["food_box", "C", Vector2(1.6, -0.425), 30], ["food_box", "C", Vector2(-1.4, 1.575), -15]]}],
		"hall": [-2, -0.2, 4, 2, "hall", {"light": ""}],
		"bath": [-2, 2, 1, 5.75, "bath", {"floor": "tile", "light": "off", "f": [["bathtub", "W", 0.95], ["toilet", "S", 0.75], ["#bathroom_cabinet", "E", 0.9, ["Bathroom Cabinet", "bathroom_cabinet"]]]}],
		"kids": [1, 2, 4, 5.75, "kids", {"floor": "carpet", "light": "", "f": [["bed_single", "W", 0.8], ["nightstand", "W", 0.2], ["$loose_tech", "W", 0.6, 0.35]]}],
		"bedroom": [4, -5.75, 10, 2, "bedroom", {"floor": "carpet", "light": "warm", "spawn": [["drifter"], 0.5, true], "f": [["bed_double", "E", 0.35], ["nightstand", "E", 0.75], ["#wardrobe", "N", 0.75, ["Wardrobe", "house_bedroom"]], ["#dresser", "W", 0.1, ["Dresser", "house_bedroom"]], ["armchair", "S", 0.05], ["#duffel_bag", "C", Vector2(-1.2, 1.475), 70, ["Duffel Bag", "quick_bag"]], ["mattress", "C", Vector2(-0.8, -1.025), 12], ["boxes", "C", Vector2(0.6, 2.675), -20]]}],
		"mudroom": [4, 2, 10, 5.75, "storage", {"floor": "concrete", "light": "", "f": [["shelf_metal", "E", 0.5], ["outboard_motor", "S", 0.95], ["crab_trap", "N", 0.05], ["crab_trap", "N", 0.2], ["washer", "W", 0.95], ["buoy", "C", Vector2(1.2, -1.375), 0], ["food_cooler", "C", Vector2(-0.8, -0.875), 20]]}],
	},
	"doors": [["living", "N", 0.55, "door"], ["living", "S", 0.8, "door"], ["living", "kitchen", 0.5, "arch", 2.2], ["living", "hall", 0.5, "open"], ["kitchen", "hall", 0.7, "open"], ["hall", "bath", 0.5, "door"], ["hall", "kids", 0.5, "door"], ["hall", "bedroom", 0.5, "door"], ["bedroom", "mudroom", 0.6, "door"], ["kids", "mudroom", 0.1, "door"], ["mudroom", "S", 0.4, "door"], ["kitchen", "N", 0.7, "door"]],
},
"bunkhouse": {
	"title": "Crew Bunkhouse", "h": 3.0, "look": "timber", "wall": "siding_green", "inner": "plywood", "floor": "wood_floor", "roof": "pbr_steel_dark@rusted",
	"roofs": [[-11.5, -5.5, 11.5, 5.5]],
	"story": "The boat crews slept here while they ran people out. Three bunks were never slept in again.",
	"porches": [["S", 5.5, -4.5, 11.5, 2.0]],
	"lamps": [[-2.8, 2.0, 5.65, 0, 1], [9.6, 2.0, 5.65, 0, 1]],
	"hang": [[2.0, 2.3, 7.3, "buoys"]],
	"rooms": {
		"mess": [-11.5, -5.5, -5, 5.5, "break", {"light": "fluor", "f": [["#fridge", "W", 0.05, ["Fridge", "house_kitchen"]], ["#kitchen_counter", "N", 0.6, ["Mess Counter", "food_supply"]], ["water_cooler", "W", 0.95], ["pantry_cabinet", "N", 0.05], ["notice_board", "S", 0.05], ["dining_table", "C", Vector2(-0.15, -0.4), 0], ["dining_table", "C", Vector2(-0.15, 1.4), 0], ["dining_chair", "C", Vector2(-1.55, -0.4), 90], ["dining_chair", "C", Vector2(1.25, -0.5), -90], ["dining_chair", "C", Vector2(-1.45, 1.6), 100], ["dining_chair", "C", Vector2(1.35, 2.4), -40], ["trash_bags", "C", Vector2(-2.15, -2.6), 30], ["boxes", "C", Vector2(2.05, 4.3), 15]]}],
		"dorm_a": [-5, -5.5, 1, 2.8, "dorm", {"light": "off", "spawn": [["drifter"], 0.6, true], "f": [["bed_single", "N", 0], ["bed_single", "N", 1], ["cot", "W", 0.62], ["#locker", "W", 0.98, ["Crew Lockers", "locker"]], ["locker", "C", Vector2(0, -3.05), 90], ["#duffel_bag", "C", Vector2(-0.3, -1.05), 15, ["Duffel Bag", "quick_bag"]], ["mattress", "C", Vector2(-0.4, 1.55), 70], ["backpack", "C", Vector2(1.6, -0.05), -40]]}],
		"dorm_b": [1, -5.5, 7, 2.8, "dorm", {"light": "", "f": [["bed_single", "N", 0], ["cot", "N", 1], ["#locker", "S", 0.98, ["Crew Lockers", "locker"]], ["#supply_stash", "N", 0.5, ["Hidden Stash", "survivor_stash"]], ["cot", "C", Vector2(-1.4, 0.95), 4], ["locker", "C", Vector2(1, 0.75), 0], ["mattress", "C", Vector2(0.4, 2.55), 95], ["boxes", "C", Vector2(1.9, -1.05), 80]]}],
		"washroom": [7, -5.5, 11.5, -0.8, "restroom", {"floor": "tile", "light": "off", "f": [["toilet", "N", 0.1], ["toilet", "N", 0.45], ["bathroom_sink", "E", 0.95], ["#bathroom_cabinet", "E", 0.55, ["Medicine Cabinet", "bathroom_cabinet"]], ["bathtub", "W", 0]]}],
		"drying": [7, -0.8, 11.5, 2.8, "storage", {"floor": "concrete", "light": "", "f": [["washer", "E", 0.1], ["washer", "E", 0.35], ["shelf_metal", "E", 0.9], ["drying_rack", "C", Vector2(-0.25, 0.9), 0]]}],
		"corridor": [-5, 2.8, 11.5, 5.5, "hall", {"light": "fluor", "f": [["bench", "S", 0.12], ["locker", "C", Vector2(-1.35, -0.8), 0], ["boxes", "C", Vector2(3.35, 0.85), 8], ["duffel_bag", "C", Vector2(-4.25, 0.85), 20]]}],
	},
	"doors": [["mess", "S", 0.6, "door"], ["mess", "W", 0.35, "door"], ["corridor", "mess", 0.5, "open"], ["corridor", "dorm_a", 0.3, "door"], ["corridor", "dorm_b", 0.35, "door"], ["dorm_a", "dorm_b", 0.72, "door"], ["corridor", "drying", 0.45, "door"], ["drying", "washroom", 0.5, "door"], ["dorm_b", "washroom", 0.65, "door"], ["corridor", "E", 0.5, "door"], ["corridor", "S", 0.68, "door"], ["dorm_a", "N", 0.5, "door"]],
},
"boat_shed": {
	"title": "Boat Repair Shed", "h": 4.4, "look": "metal", "wall": "metal_galv", "inner": "plywood", "floor": "concrete", "roof": "pbr_steel_dark@rusted",
	"roofs": [[-16, -9, 16, 9]],
	"story": "Every engine in the camp was stripped to keep one boat running. It left without the foreman.",
	"lamps": [[-14.6, 3.4, 9.15, 0, 1], [1.6, 2.4, 9.15, 0, 1]],
	"walls": [
		[-9.1, -9, -8.9, -5.2, 0, 1.25, "concrete"],
		[-2.1, -9, -1.9, -5.2, 0, 1.25, "concrete"],
		[9.2, -0.2, 10.8, 1.2, 0, 0.85, "metal_galv"],
		[9.14, -0.26, 10.86, 1.26, 0.84, 0.9, "metal_galv"],
	],
	"rooms": {
		"workshop": [-16, -9, 5, 9, "workshop", {"light": "fluor", "light_grid": 9.0, "spawn": [["stalker"], 0.5, false], "f": [["workbench", "N", 0.04], ["#tool_chest", "N", 0.22, ["Tool Chest", "tool_cabinet"]], ["workbench", "N", 0.52], ["shelf_metal", "N", 0.8], ["barrel", "W", 0.05], ["barrel", "W", 0.1], ["#metal_crate", "W", 0.97, ["Parts Crate", "crate"]], ["fishing_net_rack", "S", 0.52], ["chain_assembly", "N", 0.34], ["drill_press", "C", Vector2(-8.1, -6.2), 0], ["welding_station", "C", Vector2(-1.9, -5.6), 0], ["compressor_unit", "C", Vector2(2.1, -5.4), 90], ["outboard_motor", "C", Vector2(6.1, -5.8), 140], ["outboard_motor", "C", Vector2(7.3, -5.9), 170], ["tool_trolley", "C", Vector2(-0.1, -3.6), 30], ["skiff", "C", Vector2(-4.7, -0.6), 78], ["skiff", "C", Vector2(2.5, 1.8), 104], ["shelf_metal", "C", Vector2(-1.1, 0.4), 90], ["shelf_metal", "C", Vector2(-1.1, 2.4), 90], ["pallet_stack", "C", Vector2(-7.1, -3.2), 14], ["pallet_stack", "C", Vector2(-7.4, 3.4), -8], ["crate", "C", Vector2(6.3, -1.6), 22], ["cable_spool", "C", Vector2(6.9, 4.6), 25], ["scrap_metal_heap", "C", Vector2(4.1, 6.4), 60], ["forklift", "C", Vector2(-1.5, 6), 60], ["barrel", "C", Vector2(8.9, 1.2), 0], ["barrel", "C", Vector2(9.4, 1.7), 0], ["outboard_motor", "C", Vector2(0.9, -0.8), 200]]}],
		"parts": [5, -9, 16, -2, "storage", {"h": 3.0, "light": "off", "f": [["shelf_metal", "N", 0.05], ["shelf_metal", "N", 0.4], ["#crate", "S", 0.05, ["Crate", "crate"]], ["barrel", "S", 0.95], ["shelf_metal", "C", Vector2(-2.1, 0.5), 90], ["shelf_metal", "C", Vector2(1.1, -0.7), 90], ["pallet_stack", "C", Vector2(3.3, 2.1), 5], ["#tool_box", "C", Vector2(-0.3, 2.3), 40, ["Tool Box", "tool_kit"]], ["boxes", "C", Vector2(3.1, -2.5), 0]]}],
		"icehouse": [5, -2, 16, 3, "storage", {"h": 3.0, "floor": "concrete_dark", "light": "", "f": [["#food_cooler", "N", 0.05, ["Fish Cooler", "food_supply"]], ["food_cooler", "N", 0.18], ["chemical_tank", "S", 0.98], ["crab_trap", "S", 0.05], ["crab_trap", "S", 0.14], ["food_cooler", "C", Vector2(-3.1, 0.4), 15], ["pallet", "C", Vector2(1.5, -0.3), 40]]}],
		"office": [5, 3, 16, 9, "office", {"h": 3.0, "floor": "lino", "light": "warm", "f": [["#desk", "E", 0.4, ["Foreman's Desk", "office_desk"]], ["#filing_cabinet", "N", 0.95, ["Filing Cabinet", "filing_drawer"]], ["#gun_safe", "E", 0.95, ["Gun Safe", "gun_safe"]], ["notice_board", "S", 0.05], ["bookshelf", "S", 0.95], ["chair", "C", Vector2(3.1, -0.4), 90], ["cot", "C", Vector2(-3.3, 1.6), 90], ["boxes", "C", Vector2(-0.5, 1.8), 10]]}],
	},
	"doors": [["workshop", "S", 0.25, "dock", 4.5], ["workshop", "S", 0.8, "door"], ["workshop", "W", 0.55, "dock", 4.5], ["workshop", "N", 0.93, "door"], ["workshop", "parts", 0.5, "arch", 2], ["workshop", "office", 0.2, "door"], ["workshop", "office", 0.7, "window", 2], ["workshop", "icehouse", 0.5, "door"], ["parts", "icehouse", 0.75, "door"], ["office", "S", 0.6, "door"], ["parts", "E", 0.7, "door"]],
},
"gulf_lodge": {
	"title": "Gulf Lodge Motel", "h": 3.0, "look": "timber", "wall": "siding_yellow", "inner": "plaster", "floor": "carpet", "roof": "pbr_metal_painted_red@rusted",
	"batten": "pbr_planks_white@weathered",
	"roofs": [[-21.5, -9, 21.5, 9], [-43, -10.5, -21.5, 1]],
	"story": "People paid for a room while they waited for a boat. When the rooms filled, they slept in the diner.",
	"porches": [["S", 9.0, -21.5, 21.5, 2.4]],
	"roof_sign": {"text": "GULF LODGE", "at": Vector2(-8.0, 6.5), "width": 9.0, "y": 4.6},
	"lamps": [[-14.6, 2.1, 9.15, 0, 1], [0.6, 2.1, 9.15, 0, 1], [13.4, 2.1, 9.15, 0, 1]],
	"walls": [
		[-8.9, -7.2, -8.25, -3.9, 0, 1, "wood_dark"],
		[-8.96, -7.26, -8.19, -3.84, 0.99, 1.05, "wood"],
	],
	"rooms": {
		"kitchen": [-43, -10.5, -33, 1, "kitchen", {"floor": "tile", "light": "off", "f": [["#fridge", "N", 0.1, ["Walk-in Fridge", "food_supply"]], ["fridge", "N", 0.24], ["#kitchen_counter", "W", 0.25, ["Prep Counter", "house_kitchen"]], ["kitchen_counter", "W", 0.8], ["stove", "N", 0.6], ["stove", "N", 0.75], ["#pantry_cabinet", "N", 0.95, ["Pantry", "food_supply"]], ["trash_bags", "S", 0.9], ["shelf_metal", "S", 0.05], ["dining_table", "C", Vector2(-2.4, 2.95), 90], ["food_box", "C", Vector2(2.4, 3.15), 20], ["boxes", "C", Vector2(3, -2.85), -10]]}],
		"storeroom": [-33, -10.5, -21.5, 1, "supply", {"floor": "concrete", "light": "off", "spawn": [["drifter"], 0.45, false], "f": [["shelf_metal", "N", 0.1], ["shelf_metal", "N", 0.9], ["#crate", "W", 0.1, ["Supply Crate", "food_supply"]], ["#boxes", "S", 0.1, ["Boxes", "scrap_bin"]], ["washer", "S", 0.95], ["barrel", "W", 0.9], ["shelf_metal", "C", Vector2(-2.35, -1.65), 90], ["shelf_metal", "C", Vector2(1.85, 0.35), 90], ["shelf_metal", "C", Vector2(-2.35, 1.75), 90], ["pallet_stack", "C", Vector2(2.25, -3.25), 8], ["pallet_stack", "C", Vector2(-0.15, 3.35), -12], ["suitcase", "C", Vector2(3.85, 3.75), 40]]}],
		"diner": [-21.5, -9, -6, -2, "diner", {"floor": "lino", "light": "fluor", "f": [["diner_booth", "N", 0.02], ["diner_booth", "N", 0.24], ["diner_booth", "N", 0.46], ["#display_case", "E", 0.1, ["Display Case", "food_supply"]], ["stove", "E", 0.95], ["#vending", "W", 0.05, ["Vending Machine", "food_supply"]], ["cot", "C", Vector2(-4.65, 2), 90], ["cot", "C", Vector2(-1.85, 2.1), 96], ["dining_table", "C", Vector2(0.55, 0.7), 6], ["dining_chair", "C", Vector2(-0.85, 0.8), 90], ["dining_chair", "C", Vector2(1.85, 1.1), -70], ["trash_bags", "C", Vector2(-6.05, 0.9), 80], ["suitcase", "C", Vector2(1.75, 2.7), 110], ["dining_chair", "C", Vector2(6.75, 0.1), -90], ["dining_chair", "C", Vector2(3.95, -0.1), 90]]}],
		"lobby": [-21.5, -2, -11, 9, "hall", {"floor": "tile", "light": "warm", "f": [["sofa_red", "W", 0.8], ["vending", "E", 0.97], ["plant_pot", "S", 0.97], ["bookshelf", "W", 0.1], ["bench", "S", 0.05], ["#reception_desk", "C", Vector2(-0.75, -2.9), 0, ["Front Desk", "office_desk"]], ["coffee_table", "C", Vector2(-3.15, 2.1), 90], ["#suitcase", "C", Vector2(1.65, -0.9), 15, ["Abandoned Suitcase", "quick_bag"]], ["suitcase", "C", Vector2(1.55, 0), -30], ["duffel_bag", "C", Vector2(1.65, 1), 80], ["suitcase", "C", Vector2(1.75, 2), 5], ["boxes", "C", Vector2(1.85, 2.9), 100], ["backpack", "C", Vector2(3.65, 1.5), 40]]}],
		"corridor": [-11, -2, 21.5, 0.6, "hall", {"floor": "carpet_red", "light": "red", "f": [["barricade", "C", Vector2(3.25, 0), 90], ["boxes", "C", Vector2(2.15, -0.8), 10], ["suitcase", "C", Vector2(13.15, 0.9), 60]]}],
		"corridor_w": [-6, -9, -3.4, -2, "hall", {"floor": "carpet_red", "light": ""}],
		"bath1": [-11, 0.6, -8.4, 3.4, "bath", {"floor": "tile", "light": "", "f": [["bathtub", "W", 0], ["toilet", "N", 0.9], ["bathroom_sink", "S", 0.9]]}],
		"in1": [-8.4, 0.6, -4.5, 3.4, "hall", {"light": ""}],
		"room1": [-11, 3.4, -4.5, 9, "bedroom", {"light": "", "f": [["bed_double", "W", 0.55], ["nightstand", "W", 0.1], ["#wardrobe", "E", 0.1, ["Wardrobe", "house_bedroom"]], ["desk", "S", 0.9], ["chair", "C", Vector2(1.75, 1.2), 20], ["suitcase", "C", Vector2(0.35, -1.2), 25]]}],
		"bath2": [-4.5, 0.6, -1.9, 3.4, "bath", {"floor": "tile", "light": "", "f": [["bathtub", "W", 0], ["toilet", "S", 0.9], ["food_box", "N", 0.9]]}],
		"in2": [-1.9, 0.6, 2, 3.4, "hall", {"light": ""}],
		"room2": [-4.5, 3.4, 2, 9, "bedroom", {"light": "warm", "spawn": [["drifter"], 0.55, true], "f": [["bed_double", "E", 0.55], ["nightstand", "E", 0.1], ["#wardrobe", "W", 0.1, ["Wardrobe", "house_bedroom"]], ["dresser", "W", 0.95], ["armchair", "S", 0.1], ["#backpack", "C", Vector2(-1.15, -0.6), 40, ["Backpack", "quick_bag"]], ["suitcase", "C", Vector2(-0.15, 0.6), -35]]}],
		"bath3": [2, 0.6, 4.6, 3.4, "bath", {"floor": "tile", "light": "", "f": [["toilet", "W", 0.1], ["bathroom_sink", "S", 0.2], ["boxes", "W", 0.95]]}],
		"in3": [4.6, 0.6, 8.5, 3.4, "hall", {"light": ""}],
		"room3": [2, 3.4, 8.5, 9, "bedroom", {"light": "", "f": [["bed_double", "W", 0.55], ["nightstand", "W", 0.1], ["#wardrobe", "E", 0.1, ["Wardrobe", "house_bedroom"]], ["television", "S", 0.7], ["mattress", "C", Vector2(1.15, 1.2), 80], ["boxes", "C", Vector2(1.55, -1.2), 20]]}],
		"bath4": [8.5, 0.6, 11.1, 3.4, "bath", {"floor": "tile", "light": "", "f": [["bathtub", "W", 0], ["bathroom_sink", "N", 0.9], ["food_box", "S", 0.8]]}],
		"in4": [11.1, 0.6, 15, 3.4, "hall", {"light": ""}],
		"room4": [8.5, 3.4, 15, 9, "bedroom", {"light": "off", "f": [["bed_double", "E", 0.55], ["nightstand", "E", 0.1], ["#wardrobe", "W", 0.1, ["Wardrobe", "house_bedroom"]], ["dresser", "S", 0.1], ["armchair", "C", Vector2(-1.75, -0.2), 60], ["suitcase", "C", Vector2(-0.35, 1.4), 70], ["mattress", "C", Vector2(-0.15, -1.4), 15]]}],
		"bath5": [15, 0.6, 17.6, 3.4, "bath", {"floor": "tile", "light": "", "f": [["toilet", "N", 0.2], ["bathroom_sink", "W", 0.6], ["duffel_bag", "S", 0.5]]}],
		"in5": [17.6, 0.6, 21.5, 3.4, "hall", {"light": ""}],
		"room5": [15, 3.4, 21.5, 9, "bedroom", {"light": "", "f": [["bed_double", "E", 0.55], ["nightstand", "E", 0.1], ["#wardrobe", "W", 0.1, ["Wardrobe", "house_bedroom"]], ["#dresser", "W", 0.95, ["Dresser", "house_bedroom"]], ["armchair", "S", 0.5], ["mattress", "C", Vector2(-0.65, 0), 100], ["boxes", "C", Vector2(0.55, 1.6), 15]]}],
		"bath6": [-3.4, -4.8, -0.9, -2, "bath", {"floor": "tile", "light": "", "f": [["bathtub", "W", 0], ["toilet", "N", 0.9]]}],
		"in6": [-0.9, -4.8, 1.6, -2, "hall", {"light": ""}],
		"room6": [-3.4, -9, 1.6, -4.8, "bedroom", {"light": "off", "f": [["bed_double", "W", 0.1], ["#wardrobe", "E", 0.1, ["Wardrobe", "house_bedroom"]], ["boxes", "C", Vector2(1.1, 0.9), -25]]}],
		"bath7": [1.6, -4.8, 4.2, -2, "bath", {"floor": "tile", "light": "", "f": [["bathtub", "W", 0], ["toilet", "N", 0.9]]}],
		"in7": [4.2, -4.8, 7.8, -2, "hall", {"light": ""}],
		"room7": [1.6, -9, 7.8, -4.8, "bedroom", {"light": "", "spawn": [["stalker"], 0.35, false], "f": [["bed_double", "W", 0.1], ["#wardrobe", "E", 0.1, ["Wardrobe", "house_bedroom"]], ["#medical_case", "C", Vector2(0.5, -0.7), 30, ["Medical Case", "medical_case"]], ["mattress", "C", Vector2(0.7, 0.9), 70]]}],
		"laundry": [7.8, -9, 13.6, -2, "laundromat", {"floor": "lino", "light": "off", "f": [["#washer", "N", 0.05, ["Washer", "scrap_bin"]], ["washer", "N", 0.2], ["washer", "N", 0.35], ["shelf_metal", "W", 0.7], ["shelf_metal", "E", 0.15], ["washer", "C", Vector2(-0.5, 0.1), 180], ["washer", "C", Vector2(0.3, 0.1), 180], ["trash_bags", "C", Vector2(-1.3, 2.1), 10]]}],
		"office": [13.6, -9, 21.5, -2, "office", {"floor": "wood_floor", "light": "warm", "f": [["#filing_cabinet", "E", 0.1, ["Filing Cabinet", "filing_drawer"]], ["#wall_safe", "W", 0.1, ["Wall Safe", "safe_valuables"]], ["bookshelf", "E", 0.95], ["water_cooler", "S", 0.97], ["#desk", "C", Vector2(0.25, -0.9), 0, ["Manager's Desk", "office_desk"]], ["chair", "C", Vector2(0.25, -2), 0], ["cot", "C", Vector2(-2.55, -1.9), 0], ["suitcase", "C", Vector2(2.05, 1.5), 0], ["whiteboard", "C", Vector2(2.85, -2.3), -20]]}],
	},
	"doors": [["kitchen", "S", 0.4, "door"], ["kitchen", "storeroom", 0.7, "door"], ["storeroom", "diner", 0.75, "door"], ["storeroom", "S", 0.55, "door"], ["storeroom", "N", 0.4, "door"], ["lobby", "S", 0.5, "door"], ["lobby", "diner", 0.75, "arch", 2.4], ["lobby", "corridor", 0.5, "arch", 2.2], ["corridor", "E", 0.5, "door"], ["corridor_w", "corridor", 0.5, "open"], ["corridor_w", "N", 0.5, "door"], ["corridor_w", "diner", 0.6, "door"], ["in1", "corridor", 0.5, "door"], ["room1", "in1", 0.5, "arch", 3.2], ["bath1", "in1", 0.5, "door"], ["in2", "corridor", 0.5, "door"], ["room2", "in2", 0.5, "arch", 3.2], ["bath2", "in2", 0.5, "door"], ["in3", "corridor", 0.5, "door"], ["room3", "in3", 0.5, "arch", 3.2], ["bath3", "in3", 0.5, "door"], ["in4", "corridor", 0.5, "door"], ["room4", "in4", 0.5, "arch", 3.2], ["bath4", "in4", 0.5, "door"], ["in5", "corridor", 0.5, "door"], ["room5", "in5", 0.5, "arch", 3.2], ["bath5", "in5", 0.5, "door"], ["in6", "corridor", 0.5, "door"], ["room6", "in6", 0.5, "arch", 2.1], ["bath6", "in6", 0.5, "door"], ["in7", "corridor", 0.5, "door"], ["room7", "in7", 0.5, "arch", 3.2], ["bath7", "in7", 0.5, "door"], ["room1", "room2", 0.1, "door"], ["room3", "room4", 0.12, "door"], ["room4", "room5", 0.5, "gap", 1.9], ["laundry", "corridor", 0.5, "door"], ["office", "corridor", 0.3, "door"], ["laundry", "office", 0.7, "door"], ["room2", "S", 0.3, "door"], ["room5", "S", 0.3, "gap"], ["room7", "N", 0.5, "door"], ["laundry", "N", 0.7, "door"]],
},
"wreck_net_shed": {
	"title": "Wrecked Net Shed", "h": 3.0, "look": "timber", "wall": "plywood", "inner": "", "floor": "wood_floor", "roof": "pbr_steel_dark@rusted", "ruin": true,
	"roofs": [[-8, -5, 2, 5]],
	"story": "The storm took half the roof. Someone mended nets under what was left, then slept there, then did not come back.",
	"hang": [[-5.0, 2.4, -4.6, "net"]],
	"walls": [
		[3.2, -0.9, 6.8, -0.65, 0.55, 0.8, "wood_dark", Vector3(0, 0, 7)],
		[3.2, -1, 3.5, -0.55, 0, 0.5, "wood_dark"],
		[4.6, 1.4, 6.8, 1.55, 0, 1.1, "plywood"],
	],
	"rooms": {
		"nets": [-8, -5, 2, 5, "wreck", {"light": "", "spawn": [["drifter"], 0.4, false], "f": [["fishing_net_rack", "N", 0.2], ["workbench", "N", 0.75], ["crab_trap", "W", 0.05], ["crab_trap", "W", 0.2], ["#crate", "S", 0.05, ["Crate", "crate"]], ["barrel", "S", 0.95], ["fishing_net_rack", "C", Vector2(-0.4, 0.4), 90], ["mattress", "C", Vector2(-3.6, 1.6), 5], ["improvised_heater", "C", Vector2(-2.4, 3.6), 0], ["buoy", "C", Vector2(2, 2.6), 0]]}],
		"lean_to": [2, -5, 8, 5, "wreck", {"light": "", "f": [["fishing_net_rack", "E", 0.95], ["#boxes", "N", 0.95, ["Soaked Boxes", "scrap_bin"]], ["debris", "C", Vector2(0.8, -2.6), 30], ["pallet", "C", Vector2(-0.8, 3.4), 15], ["crab_trap", "C", Vector2(1.8, 2.2), 40]]}],
	},
	"doors": [["nets", "S", 0.55, "gap", 2.2], ["nets", "W", 0.65, "door"], ["nets", "lean_to", 0.5, "arch", 3], ["lean_to", "E", 0.35, "gap", 3.2], ["lean_to", "N", 0.4, "gap", 2.4]],
},
"wreck_smokehouse": {
	"title": "Burnt Smokehouse", "h": 3.0, "look": "timber", "wall": "wood_dark", "inner": "", "floor": "concrete_dark", "roof": "pbr_steel_dark@rusted", "ruin": true,
	"roofs": [[-10, -4.5, -3, 4.5]],
	"story": "The smoker was never put out. It took the long room first.",
	"walls": [
		[1, -0.4, 3.4, -0.15, 0, 1.2, "char"],
		[3.15, -0.4, 3.4, 0.9, 0, 0.65, "char"],
		[4.8, -1.6, 5.05, 0.6, 0, 1.5, "char"],
		[5.4, 1, 8.6, 1.22, 0.25, 0.45, "char", Vector3(0, 0, 8)],
	],
	"rooms": {
		"racks": [-10, -4.5, -3, 4.5, "wreck", {"light": "", "f": [["makeshift_stove", "W", 0.5], ["#metal_crate", "S", 0.05, ["Locked Footlocker", "survivor_stash"]], ["barrel", "N", 0.05], ["drying_rack", "C", Vector2(-0.3, -2.2), 0], ["drying_rack", "C", Vector2(0.3, 1), 0]]}],
		"burnt": [-3, -4.5, 10, 4.5, "wreck", {"floor": "char", "light": "", "spawn": [["stalker"], 0.4, true], "f": [["barrel", "E", 0.1], ["debris", "C", Vector2(-4.3, 1.8), 70], ["debris", "C", Vector2(3.9, -2.4), 200], ["scrap_metal_heap", "C", Vector2(2.9, 2.4), 30], ["drying_rack", "C", Vector2(-1.9, -2.4), 12]]}],
	},
	"doors": [["racks", "S", 0.8, "door"], ["racks", "burnt", 0.5, "gap", 2], ["burnt", "S", 0.4, "gap", 4], ["burnt", "E", 0.6, "gap", 3.5], ["burnt", "N", 0.2, "gap", 2.2]],
},
# ------------------------------------------------------------------ north-west cluster
"bait_marina": {
	"title": "Bait & Tackle Marina Store", "h": 3.4, "wall": "pbr_planks_grey@weathered", "inner": "plywood", "floor": "wood_floor", "roof": "pbr_steel_dark@rusted",
	"timber": true, "batten": "pbr_planks_dark@weathered",
	"roof_sign": {"text": "BAIT & TACKLE", "at": Vector2(-7.0, 3.4), "width": 11.0, "y": 5.5},
	"lamps": [[-14.6, 2.0, 7.65, 0, 1], [-1.4, 2.0, 7.65, 0, 1], [8.0, 2.4, 7.65, 0, 1]],
	"hang": [[-10.0, 2.5, 9.9, "buoys"], [-7.4, 2.5, 9.9, "net"], [-0.4, 2.5, 9.9, "buoys"]],
	"roofs": [[-16.5, -7.5, 16.5, 7.5], [-27.5, -6.5, -16.5, 4.5]],
	"sign": "BLACKWATER BAIT & TACKLE", "sign_room": "store",
	"story": "The shelves were emptied into boats; what is left was too heavy or too late.",
	"porches": [["S", 7.5, -16.5, 2.0, 2.6], ["N", -7.5, 2.0, 16.5, 2.4]],
	"rooms": {
		"gear": [-27.5, -6.5, -16.5, 4.5, "supply", {"floor": "concrete", "light": "off", "f": [["shelf_metal", "N", 0.3], ["shelf_metal", "W", 0.3], ["fishing_net_rack", "W", 0.85], ["outboard_motor", "N", 0.85], ["#crate_mil", "C", Vector2(0.3, 0.4), 20, ["Marine Locker", "crate"]], ["crab_trap", "S", 0.15], ["buoy", "S", 0.3], ["fishing_net_rack", "C", Vector2(-1.6, -1.4), 90], ["pallet_stack", "C", Vector2(2.4, -2.8), 10], ["barrel", "S", 0.75], ["barrel", "S", 0.85], ["crab_trap", "E", 0.15], ["cable_spool", "C", Vector2(-1.8, 2.6), 0]]}],
		"store": [-16.5, -7.5, 2, 7.5, "convenience", {"floor": "wood_floor", "light": "fluor", "spawn": [["drifter"], 0.7, false], "f": [["#checkout", "C", Vector2(5.6, 3.2), -90, ["Till", "cash_tray"]], ["#store_shelf", "C", Vector2(-4.6, -2.6), 0, ["Tackle Shelf", "scrap_bin"]], ["store_shelf", "C", Vector2(-1.2, -2.6), 0], ["#store_shelf", "C", Vector2(-4.6, 1.0), 0, ["Dry Goods Shelf", "food_supply"]], ["store_shelf", "C", Vector2(-1.2, 1.0), 0], ["store_shelf", "N", 0.2], ["store_shelf", "N", 0.45], ["#vending", "N", 0.95, ["Vending Machine", "food_supply"]], ["#food_cooler", "W", 0.2, ["Bait Cooler", "food_supply"]], ["store_shelf", "C", Vector2(2.4, -2.6), 0], ["boxes", "C", Vector2(-7.4, 3.8), 12], ["pallet_stack", "C", Vector2(1.4, 4.4), -8], ["crate", "C", Vector2(-6.8, -0.6), 35], ["shopping_cart", "C", Vector2(1.2, 2.8), 70], ["crab_trap", "W", 0.7], ["fishing_net_rack", "W", 0.45], ["food_cooler", "S", 0.42]]}],
		"stock": [2, -7.5, 10, 0, "storage", {"floor": "concrete", "light": "off", "f": [["shelf_metal", "N", 0.3], ["pallet_stack", "C", Vector2(1.1, 1.0), 10], ["#boxes", "E", 0.2, ["Stock Boxes", "food_supply"]], ["boxes", "N", 0.85], ["shelf_metal", "N", 0.75], ["shelf_metal", "C", Vector2(-1.4, 0.2), 90], ["barrel", "S", 0.1], ["crate", "W", 0.15], ["pallet", "C", Vector2(2.2, 1.8), 30]]}],
		"office": [10, -7.5, 16.5, 0, "office", {"floor": "wood_floor", "light": "warm", "f": [["#desk", "E", 0.45, ["Harbormaster's Desk", "office_desk"]], ["chair", "C", Vector2(1.2, -0.2), 90], ["#filing_cabinet", "N", 0.8, ["Filing Cabinet", "filing_drawer"]], ["field_radio", "N", 0.2], ["bookshelf", "E", 0.9], ["boxes", "W", 0.2], ["notice_board", "N", 0.75], ["armchair", "S", 0.85]]}],
		"workshop": [2, 0, 16.5, 7.5, "workshop", {"floor": "concrete", "light": "fluor", "f": [["workbench", "N", 0.35], ["#tool_chest", "N", 0.65, ["Tool Chest", "tool_cabinet"]], ["tool_trolley", "C", Vector2(1.5, 0.2), 15], ["skiff", "C", Vector2(1.2, 1.5), 88], ["outboard_motor", "E", 0.3], ["barrel", "E", 0.9], ["shelf_metal", "N", 0.9], ["barrel", "C", Vector2(-5.4, 1.8), 0], ["crate", "C", Vector2(-4.6, -1.8), 15], ["cable_spool", "C", Vector2(5.0, -1.4), 40], ["crab_trap", "S", 0.15], ["crab_trap", "S", 0.24], ["outboard_motor", "C", Vector2(-5.2, 0.2), 200]]}],
	},
	"doors": [["store", "S", 0.72, "door"], ["store", "S", 0.2, "door"], ["gear", "S", 0.5, "door"], ["gear", "store", 0.5, "door"], ["store", "stock", 0.5, "door"], ["stock", "office", 0.7, "door"], ["store", "workshop", 0.6, "door"], ["workshop", "S", 0.6, "dock", 3.6], ["workshop", "E", 0.5, "door"], ["office", "N", 0.4, "door"], ["gear", "W", 0.62, "door"]],
},
"cook_shack": {
	"title": "Cook Shack", "h": 3.0, "look": "timber", "wall": "siding_grey", "inner": "plywood", "floor": "wood_floor", "roof": "pbr_metal_painted_red@rusted",
	"batten": "pbr_planks_red@weathered",
	"roofs": [[-9, -5.5, 9, 5.5]],
	"sign": "FRIED GATOR - HOT BOILED PEANUTS", "sign_room": "dining",
	"story": "The last meal service ended mid-shift: plates down, pots on, a table thrown over by the door.",
	"porches": [["N", -5.5, -9.0, 2.0, 2.6]],
	"lamps": [[-4.4, 2.0, -5.65, 0, -1]],
	"hang": [[-8.0, 2.3, -7.9, "net"], [0.4, 2.3, -7.9, "buoys"]],
	"walls": [
		[0, -2.1, 0.6, 2.4, 0, 1, "wood_dark"],
		[-0.06, -2.16, 0.66, 2.46, 0.99, 1.05, "wood"],
		[4.4, -2.6, 6.4, -1.8, 0, 0.85, "metal_galv"],
		[4.34, -2.66, 6.46, -1.74, 0.84, 0.9, "metal_galv"],
		[-6.6, -2.9, -5.2, -2.78, 0, 0.85, "wood_dark"],
	],
	"rooms": {
		"dining": [-9, -5.5, 2, 5.5, "diner", {"light": "warm", "f": [["diner_booth", "S", 0.02], ["diner_booth", "S", 0.28], ["diner_booth", "S", 0.54], ["#vending", "W", 0.05, ["Vending Machine", "food_supply"]], ["water_cooler", "N", 0.05], ["dining_table", "C", Vector2(-2.7, -1.2), 20], ["dining_chair", "C", Vector2(-4.1, -0.8), 75], ["dining_chair", "C", Vector2(-1.3, -1.9), -110], ["dining_table", "C", Vector2(0.7, -2.4), -8], ["dining_chair", "C", Vector2(0.7, -3.7), 0], ["dining_chair", "C", Vector2(0.3, -0.4), 175], ["dining_chair", "C", Vector2(2.95, -1.2), 90], ["dining_chair", "C", Vector2(2.95, -0.1), 80], ["dining_chair", "C", Vector2(3, 1.9), 130], ["display_case", "C", Vector2(4.7, -0.8), -90], ["trash_bags", "C", Vector2(-4.3, 3.2), 55]]}],
		"kitchen": [2, -5.5, 9, 1, "kitchen", {"floor": "tile", "light": "off", "spawn": [["drifter"], 0.5, false], "f": [["#fridge", "E", 0.97, ["Fridge", "house_kitchen"]], ["#kitchen_counter", "N", 0.35, ["Counter", "house_kitchen"]], ["stove", "N", 0.85], ["stove", "N", 1], ["kitchen_counter", "S", 0.95], ["food_box", "C", Vector2(2.1, 1.35), 30], ["trash_bags", "C", Vector2(-2.5, 1.95), 0]]}],
		"pantry": [2, 1, 6, 5.5, "supply", {"floor": "concrete", "light": "", "f": [["#pantry_cabinet", "E", 0.95, ["Pantry", "food_supply"]], ["shelf_metal", "S", 0.05], ["food_box", "C", Vector2(-1, 0.65), 10]]}],
		"coldroom": [6, 1, 9, 5.5, "storage", {"floor": "concrete_dark", "light": "off", "f": [["#boxes", "E", 0.9, ["Boxes", "food_supply"]], ["food_cooler", "S", 0.1], ["food_cooler", "W", 0.9], ["propane_cylinder", "E", 0.05]]}],
	},
	"doors": [["dining", "N", 0.25, "door"], ["dining", "W", 0.62, "door"], ["dining", "kitchen", 0.2, "arch", 2], ["dining", "pantry", 0.5, "door"], ["kitchen", "pantry", 0.4, "door"], ["kitchen", "coldroom", 0.5, "door"], ["pantry", "S", 0.5, "door"], ["kitchen", "E", 0.45, "door"]],
},
"wreck_tip_shack": {
	"title": "Collapsed Pier Shack", "h": 2.9, "look": "timber", "wall": "siding_grey", "inner": "", "floor": "wood_floor", "roof": "pbr_steel_galvanised@rusted", "ruin": true,
	"roofs": [[-7.5, -4.5, -1, 4.5]],
	"story": "Boarded for the storm, broken open afterwards. Whoever came through built a wall of what they found.",
	"walls": [
		[2.2, 0.2, 3.9, 0.34, 0, 0.9, "wood"],
		[2, -0.3, 2.25, 0.3, 0, 0.6, "wood_dark"],
	],
	"rooms": {
		"front": [-7.5, -4.5, 0, 4.5, "wreck", {"light": "", "f": [["bed_single", "W", 0.1], ["#dresser", "N", 0.35, ["Dresser", "house_bedroom"]], ["bookshelf", "N", 0.9], ["dining_table", "C", Vector2(0.15, -0.8), 35], ["chair", "C", Vector2(1.75, -1.8), 120], ["debris", "C", Vector2(2.35, 2.6), 45]]}],
		"back": [0, -4.5, 7.5, 4.5, "wreck", {"light": "", "f": [["crab_trap", "N", 0.85], ["buoy", "E", 0.8], ["#crate", "S", 0.9, ["Crate", "loose_med"]], ["skiff", "C", Vector2(0.45, -2.8), 90], ["driftwood", "C", Vector2(-0.35, 2.6), 20], ["crab_trap", "C", Vector2(1.65, 2.8), 30]]}],
	},
	"doors": [["front", "S", 0.6, "door"], ["front", "back", 0.4, "gap", 2.4], ["back", "E", 0.5, "gap", 4], ["back", "S", 0.45, "gap", 2.6]],
},
"wreck_roadside_shack": {
	"title": "Boarded Roadside Shack", "h": 2.9, "look": "timber", "wall": "plywood", "inner": "", "floor": "wood_floor", "roof": "pbr_metal_painted_red@rusted", "ruin": true,
	"roofs": [[-6, -4, 6, 4]],
	"sign": "NO FUEL  NO ROOM", "sign_room": "shack",
	"story": "Someone sold fuel over this counter until there was none, then boarded himself in behind it.",
	"porches": [["N", -4.0, -6.0, 6.0, 2.0]],
	"walls": [
		[-1.4, -1, 1.4, -0.45, 0, 1, "plywood"],
		[-1.46, -1.06, 1.46, -0.39, 0.99, 1.05, "wood_dark"],
	],
	"rooms": {
		"shack": [-6, -4, 6, 4, "wreck", {"light": "", "spawn": [["drifter"], 0.35, false], "f": [["barrel", "W", 0.05], ["barrel", "W", 0.2], ["barrel", "W", 0.35], ["propane_cylinder", "N", 0.1], ["shelf_metal", "S", 0.95], ["#tool_box", "N", 0.2, ["Tool Box", "tool_kit"]], ["cot", "C", Vector2(4.6, 1.2), 0], ["debris", "C", Vector2(1, 2.2), 10], ["barrel", "C", Vector2(-2.6, 1.8), 0], ["barrel", "C", Vector2(-3.2, 2.3), 0]]}],
	},
	"doors": [["shack", "N", 0.7, "door"], ["shack", "S", 0.3, "gap", 2.2], ["shack", "E", 0.6, "gap", 1.9]],
},
# ------------------------------------------------------------------ south
"ranger_station": {
	"title": "Wildlife Ranger Station", "h": 3.2, "look": "masonry", "wall": "brick_pale", "inner": "plaster_green", "floor": "lino", "roof": "pbr_metal_painted_green@rusted",
	"roofs": [[-15.5, -10, 15.5, 10], [15.5, 1, 31, 10]],
	"sign": "STATE WILDLIFE RANGER - AID POST", "sign_room": "entry",
	"story": "The rangers turned the station into an aid post and ran out of beds on the first night. The last room is for the ones who did not need one.",
	"porches": [["S", 10.0, -8.0, 7.0, 2.2]],
	"lamps": [[-2.4, 2.3, 10.15, 0, 1], [1.4, 2.3, 10.15, 0, 1]],
	"walls": [
		[-12.1, -3.7, -10.6, -3.1, 0, 1, "wood_dark"],
		[-12.16, -3.76, -10.54, -3.04, 0.99, 1.05, "wood"],
		[10.9, -1.94, 11.4, -0.5, 0, 1.15, "wood_dark"],
	],
	"rooms": {
		"armory": [-15.5, -10, -8, 1, "armory", {"floor": "concrete", "light": "off", "f": [["#locker", "W", 0.08, ["Ranger Lockers", "locker"]], ["locker", "W", 0.28], ["#gun_safe", "N", 0.05, ["Gun Safe", "gun_safe"]], ["weapon_rack", "N", 0.6], ["#crate_mil", "W", 0.45, ["Ammunition Locker", "military_crate"]], ["shelf_metal", "S", 0.95], ["cell_bars", "C", Vector2(-2.05, 1.1), 0], ["ammo_pallet", "C", Vector2(1.35, -1.9), 8], ["crate_mil", "C", Vector2(2.35, -0.1), 80]]}],
		"front": [-15.5, 1, -3, 10, "office", {"light": "fluor", "f": [["#desk", "W", 0.7, ["Ranger's Desk", "office_desk"]], ["#filing_cabinet", "N", 0.05, ["Filing Cabinet", "filing_drawer"]], ["bench", "S", 0.8], ["notice_board", "N", 0.55], ["bookshelf", "S", 0.1], ["water_cooler", "W", 0.2], ["reception_desk", "C", Vector2(2.25, -0.1), 90], ["chair", "C", Vector2(-4.35, 1.8), -90], ["desk", "C", Vector2(-2.15, -1.5), 90], ["chair", "C", Vector2(-3.15, -1.4), 90], ["whiteboard", "C", Vector2(-3.75, -2.9), 0], ["boxes", "C", Vector2(4.85, 3.1), 20]]}],
		"entry": [-3, 1, 2, 10, "hall", {"floor": "tile", "light": "off", "f": [["bench", "W", 0.9], ["sandbags", "C", Vector2(-1, 0.9), 0], ["sandbags", "C", Vector2(1.1, -2.1), 0], ["wheelchair", "C", Vector2(1.5, 1.1), 30]]}],
		"corridor": [-8, -2, 15.5, 1, "hall", {"light": "red", "spawn": [["drifter"], 0.6, false], "f": [["gurney", "C", Vector2(-7.55, -1), 90], ["gurney_tipped", "C", Vector2(-0.15, 0.8), 80], ["medical_cart", "C", Vector2(4.85, -0.9), 20], ["boxes", "C", Vector2(9.65, 0.9), 5]]}],
		"briefing": [-8, -10, 4, -2, "meeting", {"floor": "carpet", "light": "off", "f": [["field_radio", "N", 0.95], ["bookshelf", "N", 0.6], ["tv_stand", "N", 0.3], ["filing_cabinet", "S", 0.95], ["conference_table", "C", Vector2(0, 0.2), 0], ["chair", "C", Vector2(-3, 0.6), 90], ["chair", "C", Vector2(3, -0.4), -90], ["chair", "C", Vector2(1, -2), 0], ["whiteboard", "C", Vector2(-5, -1.6), 90]]}],
		"break": [4, -10, 15.5, -2, "break", {"light": "", "f": [["#fridge", "E", 0.1, ["Fridge", "house_kitchen"]], ["kitchen_counter", "N", 0.85], ["#vending", "S", 0.95, ["Vending Machine", "food_supply"]], ["sofa", "S", 0.45], ["pantry_cabinet", "E", 0.9], ["dining_table", "C", Vector2(0.25, -0.2), 0], ["dining_chair", "C", Vector2(-1.15, 0), 90], ["dining_chair", "C", Vector2(1.65, -0.6), -90], ["cot", "C", Vector2(-3.75, -2.8), 90], ["cot", "C", Vector2(4.65, 1), 0], ["boxes", "C", Vector2(3.45, 2.8), 10]]}],
		"triage": [2, 1, 15.5, 10, "er", {"floor": "tile", "light": "fluor", "f": [["#med_cabinet", "N", 0.9, ["Medicine Cabinet", "medical_cabinet"]], ["#med_cabinet", "S", 0.05, ["Medicine Cabinet", "medical_cabinet"]], ["biohazard_bin", "S", 0.95], ["shelf_metal", "E", 0.9], ["gurney", "C", Vector2(-4.55, -2.1), 0], ["privacy_curtain", "C", Vector2(-3.35, -2.5), 90], ["gurney", "C", Vector2(-2.15, -2.1), 4], ["privacy_curtain", "C", Vector2(-0.95, -2.5), 90], ["hospital_bed", "C", Vector2(3.65, -2.5), 0], ["nurse_station", "C", Vector2(0.65, 0.9), 0], ["medical_cart", "C", Vector2(-3.35, 1.5), 20], ["iv_stand", "C", Vector2(-5.35, -0.9), 0], ["patient_monitor", "C", Vector2(2.45, -2.9), 0], ["instrument_tray", "C", Vector2(4.65, 0.3), 0], ["body_bag", "C", Vector2(4.45, 2.7), 78], ["boxes", "C", Vector2(-4.75, 3.5), 20]]}],
		"ward": [15.5, 1, 25.5, 10, "ward", {"floor": "lino", "light": "off", "spawn": [["brute"], 0.3, false], "f": [["hospital_bed", "N", 0], ["hospital_bed", "N", 0.38], ["hospital_bed", "N", 0.72], ["#medical_cart", "S", 0.95, ["Medical Cart", "medical_case"]], ["privacy_curtain", "C", Vector2(-2.6, -3.3), 90], ["privacy_curtain", "C", Vector2(0.9, -3.3), 90], ["wheelchair", "C", Vector2(2.1, 0.5), 130], ["mattress", "C", Vector2(-3.1, 0.9), 95], ["iv_stand", "C", Vector2(-2.1, -1.7), 0], ["iv_stand", "C", Vector2(1.9, -1.9), 0], ["cot", "C", Vector2(-0.5, 0.7), 92], ["cot", "C", Vector2(3.1, 2.9), 86], ["patient_monitor", "C", Vector2(-0.3, -3.5), 0]]}],
		"isolation": [25.5, 1, 31, 10, "ward", {"floor": "tile", "light": "red", "f": [["hospital_bed", "N", 0.05], ["biohazard_bin", "W", 0.02], ["shelf_metal", "S", 0.1], ["body_bag", "C", Vector2(1.35, -2.3), 0], ["body_bag", "C", Vector2(0.55, -2.1), 8], ["body_bag", "C", Vector2(1.15, 1.7), 94], ["gurney", "C", Vector2(-1.05, 1.5), 90], ["trash_bags", "C", Vector2(-1.65, 3.3), 0]]}],
	},
	"doors": [["entry", "S", 0.5, "door"], ["entry", "front", 0.55, "door"], ["entry", "corridor", 0.5, "open"], ["corridor", "armory", 0.5, "door"], ["corridor", "briefing", 0.4, "door"], ["corridor", "break", 0.35, "door"], ["corridor", "triage", 0.55, "open"], ["triage", "ward", 0.55, "arch", 2], ["ward", "S", 0.35, "door"], ["ward", "isolation", 0.5, "door"], ["isolation", "E", 0.55, "door"], ["front", "W", 0.3, "door"], ["break", "N", 0.4, "door"], ["triage", "S", 0.5, "door"], ["armory", "briefing", 0.7, "door"], ["briefing", "break", 0.75, "door"], ["armory", "front", 0.6, "door"]],
},
# ------------------------------------------------------------------ warehouse
"cold_store": {
	"title": "Gulf Cold Storage", "h": 6.6, "look": "concrete", "wall": "concrete_panel", "inner": "concrete_white", "floor": "concrete", "roof": "pbr_steel_galvanised@rusted",
	"roofs": [[-36, -29.25, 36, 7.5], [-36, 7.5, 15.2, 29.25]],
	"sign": "GULF COLD STORAGE CO.", "sign_room": "dock", "windows": 7.0,
	"story": "A fish cold store that became the camp's depot. The last trucks were half loaded; the night shift barricaded the canteen and waited for them to come back.",
	"pilasters": 6.0,
	"lamps": [[36.15, 3.8, -14.0, 1, 0], [36.15, 3.8, 3.0, 1, 0]],
	"walls": [
		[-12.1, -29.25, -11.9, -24, 0, 3.2, "concrete_white"],
		[-2.6, -29.25, -2.4, -24, 0, 3.2, "concrete_white"],
		[7.9, -29.25, 8.1, -24, 0, 3.2, "concrete_white"],
		[-4.4, -15.4, -2.4, -14.3, 0, 1.45, "plywood"],
		[0.4, -7.2, 2.6, -6.1, 0, 1.45, "plywood"],
		[-3.8, 0.4, -1.6, 1.5, 0, 1.45, "plywood"],
		[5, -9.6, 10.6, -9.3, 0.35, 0.65, "rust", Vector3(0, 0, 9)],
		[5, -8.1, 10.6, -7.8, 0.75, 1.05, "rust", Vector3(0, 0, -6)],
		[6.4, -9.7, 7.6, -7.7, 0, 0.55, "plywood"],
	],
	"rooms": {
		"cold_a": [-36, -29.25, -18, -16, "storage", {"h": 3.4, "floor": "concrete_dark", "light": "off", "f": [["shelf_metal", "N", 0.1], ["shelf_metal", "N", 0.45], ["shelf_metal", "N", 0.8], ["shelf_metal", "W", 0.15], ["barrel", "S", 0.05], ["barrel", "S", 0.1], ["#food_box", "C", Vector2(-1, 1.225), 20, ["Ration Box", "food_supply"]], ["pallet_stack", "C", Vector2(3.4, 1.425), 5], ["shelf_metal", "C", Vector2(-4, -1.775), 0], ["shelf_metal", "C", Vector2(0, -1.775), 0], ["shelf_metal", "C", Vector2(4.4, -1.775), 0], ["body_bag", "C", Vector2(-4.4, 3.625), 8], ["body_bag", "C", Vector2(-5.6, 3.425), -4], ["pallet_stack", "C", Vector2(-6.4, 0.225), 80], ["pallet", "C", Vector2(6.4, 4.025), 20], ["boxes", "C", Vector2(7.8, -3.375), 90]]}],
		"vault": [-36, -16, -18, -3, "storage", {"h": 3.4, "floor": "concrete_dark", "light": "red", "spawn": [["brute"], 0.55, false], "f": [["#gun_safe", "N", 0.7, ["Depot Gun Safe", "gun_safe"]], ["shelf_metal", "W", 0.25], ["shelf_metal", "W", 0.75], ["ammo_pallet", "N", 0.25], ["#crate_mil", "S", 0.2, ["Military Crate", "military_crate"]], ["#high_security_container", "C", Vector2(7.7, -0.25), 90, ["Sealed Depot Container", "high_security"]], ["#weapon_case", "C", Vector2(5.2, 2.4), 20, ["Weapon Case", "weapon_crate"]], ["shelf_metal", "C", Vector2(-3.8, 0.4), 90], ["shelf_metal", "C", Vector2(-0.6, -1.6), 90], ["pallet_stack", "C", Vector2(1.8, 2.6), 15], ["ammo_pallet", "C", Vector2(-1.8, 3.4), -5], ["crate_mil", "C", Vector2(2, -2.8), 75], ["sandbags", "C", Vector2(5, -2.3), 90]]}],
		"plant": [-36, -3, -18, 7.5, "plant", {"h": 3.4, "light": "off", "f": [["generator", "N", 0.25], ["compressor_unit", "N", 0.6], ["compressor_unit", "N", 0.85], ["battery_bank", "S", 0.55], ["#tool_chest", "S", 0.85, ["Tool Chest", "tool_cabinet"]], ["electrical_box", "W", 0.15], ["chemical_tank", "W", 0.85], ["water_filtration", "E", 0.05], ["transformer", "C", Vector2(-4.6, 2.15), 0], ["water_pump", "C", Vector2(-4.2, -0.65), 90], ["pipe_section", "C", Vector2(1, 0.55), 0], ["pipe_section", "C", Vector2(-2.4, -1.85), 90], ["cable_spool", "C", Vector2(4.6, 1.15), 20], ["compressor_unit", "C", Vector2(3.6, -1.25), 90]]}],
		"hall": [-18, -29.25, 18, 7.5, "warehouse", {"light": "fluor", "light_grid": 11.0, "light_gain": 1.5, "spawn": [["drifter"], 0.8, false], "f": [["boxes", "N", 0.04], ["barrel", "N", 0.6], ["barrel", "N", 0.63], ["rack_pallet", "C", Vector2(-12.5, -8.125), 90], ["rack_pallet", "C", Vector2(-12.5, -5.025), 90], ["rack_pallet", "C", Vector2(-12.5, 5.875), 90], ["rack_pallet", "C", Vector2(-12.5, 8.975), 90], ["rack_pallet", "C", Vector2(-12.5, 12.075), 90], ["rack_pallet", "C", Vector2(-6.4, -8.125), 90], ["rack_pallet", "C", Vector2(-6.4, -5.025), 90], ["rack_pallet", "C", Vector2(-6.4, 5.875), 90], ["rack_pallet", "C", Vector2(-6.4, 8.975), 90], ["rack_pallet", "C", Vector2(4.2, -5.025), 90], ["rack_pallet", "C", Vector2(4.2, -1.925), 90], ["rack_pallet", "C", Vector2(4.2, 5.875), 90], ["rack_pallet", "C", Vector2(4.2, 12.075), 90], ["rack_pallet", "C", Vector2(11.4, -8.125), 90], ["rack_pallet", "C", Vector2(11.4, -5.025), 90], ["rack_pallet", "C", Vector2(11.4, -1.925), 90], ["rack_pallet", "C", Vector2(11.4, 8.975), 90], ["rack_pallet", "C", Vector2(11.4, 12.075), 90], ["forklift", "C", Vector2(0.6, 8.875), 150], ["forklift", "C", Vector2(-15, 1.075), 20], ["pallet_stack", "C", Vector2(-3.4, 1.475), -8], ["#metal_crate", "C", Vector2(4.6, 14.675), 5, ["Shipping Crate", "crate"]], ["#crate", "C", Vector2(-14.8, 15.275), 40, ["Crate", "crate"]], ["#crate", "C", Vector2(15.4, -3.925), 0, ["Crate", "crate"]], ["pallet_stack", "C", Vector2(-15.4, -10.525), 4], ["pallet_stack", "C", Vector2(-14, -10.625), 96], ["pallet_stack", "C", Vector2(7.8, 3.475), -6], ["crate", "C", Vector2(8, 7.275), 55], ["shopping_cart", "C", Vector2(-9.6, 1.875), 120], ["pallet_stack", "C", Vector2(15.6, -11.525), 40], ["boxes", "C", Vector2(7.6, 12.675), -30], ["barrel", "C", Vector2(16.4, 13.275), 0], ["barrel", "C", Vector2(15.7, 13.775), 0], ["pallet", "C", Vector2(1.2, -1.525), -15], ["crate", "C", Vector2(-2.2, 15.475), 10], ["pallet_stack", "C", Vector2(-9.4, 15.475), 85], ["boxes", "C", Vector2(-2, -9.725), 15]]}],
		"dock": [18, -29.25, 36, 7.5, "dock", {"light": "fluor", "light_grid": 13.0, "spawn": [["drifter"], 0.6, false], "f": [["#crate_mil", "W", 0.97, ["Military Crate", "military_crate"]], ["ammo_pallet", "N", 0.75], ["barrel", "S", 0.15], ["barrel", "S", 0.22], ["notice_board", "W", 0.1], ["pallet_stack", "C", Vector2(6.6, -12.125), 4], ["pallet_stack", "C", Vector2(4.8, -12.225), 95], ["pallet_stack", "C", Vector2(3, -11.925), -7], ["pallet", "C", Vector2(1.2, -11.725), 30], ["forklift", "C", Vector2(-1, -9.725), 80], ["pallet_stack", "C", Vector2(6.4, 4.275), 12], ["pallet_stack", "C", Vector2(4.6, 4.475), 100], ["crate", "C", Vector2(2.6, 4.275), 25], ["forklift", "C", Vector2(1.2, 8.275), 95], ["guard_desk", "C", Vector2(-5.8, -1.125), 90], ["#metal_crate", "C", Vector2(1.4, 5.475), -15, ["Manifest Crate", "crate"]], ["pallet_stack", "C", Vector2(-4.4, -14.525), 5], ["pallet_stack", "C", Vector2(-3, -14.625), 92], ["crate", "C", Vector2(4.6, -16.125), 30], ["boxes", "C", Vector2(4, 11.875), 25], ["shipping_container", "C", Vector2(-4.2, 14.275), 90], ["trash_bags", "C", Vector2(6.4, -7.125), 0], ["pallet_stack", "C", Vector2(-4.6, 7.475), 12]]}],
		"stores": [-20, 7.5, -3, 29.25, "storage", {"h": 3.2, "light": "off", "f": [["shelf_metal", "W", 0.2], ["shelf_metal", "W", 0.45], ["shelf_metal", "W", 0.7], ["shelf_metal", "E", 0.3], ["#crate", "E", 0.75, ["Crate", "crate"]], ["boxes", "N", 0.1], ["barrel", "S", 0.95], ["shelf_metal", "C", Vector2(-3.3, -5.975), 90], ["shelf_metal", "C", Vector2(-3.3, -0.775), 90], ["shelf_metal", "C", Vector2(1.3, -3.575), 90], ["shelf_metal", "C", Vector2(1.3, 3.025), 90], ["shelf_metal", "C", Vector2(4.9, -5.975), 90], ["pallet_stack", "C", Vector2(4.5, 7.425), 10], ["pallet_stack", "C", Vector2(-3.1, 6.425), 20], ["crate", "C", Vector2(6.5, 2.625), 0]]}],
		"cage": [-36, 7.5, -20, 29.25, "armory", {"h": 3.2, "light": "off", "spawn": [["stalker"], 0.5, false], "f": [["#locker", "W", 0.15, ["Security Lockers", "locker"]], ["locker", "W", 0.3], ["#gun_safe", "W", 0.55, ["Gun Safe", "gun_safe"]], ["weapon_rack", "N", 0.3], ["desk", "S", 0.4], ["military_locker", "W", 0.45], ["military_locker", "W", 0.7], ["cell_bars", "C", Vector2(-6.4, -2.975), 0], ["cell_bars", "C", Vector2(-3.4, -2.975), 0], ["cell_bars", "C", Vector2(-0.4, -2.975), 0], ["crate_mil", "C", Vector2(-3.4, -6.375), 12], ["ammo_pallet", "C", Vector2(3, -5.775), 30], ["sandbags", "C", Vector2(2.4, 4.025), 90], ["sandbags", "C", Vector2(4.6, 6.225), 10], ["cot", "C", Vector2(-6.4, 8.225), 90], ["chair", "C", Vector2(-3.6, 7.625), 10], ["crate_mil", "C", Vector2(-2.6, 1.025), -8]]}],
		"office": [-3, 7.5, 15.2, 18, "office", {"h": 3.2, "floor": "carpet", "light": "fluor", "f": [["#desk", "N", 0.12, ["Dispatch Desk", "office_desk"]], ["#desk", "N", 0.86, ["Clerk's Desk", "office_desk"]], ["copier", "W", 0.8], ["#filing_cabinet", "E", 0.15, ["Filing Cabinet", "filing_drawer"]], ["filing_cabinet", "E", 0.28], ["water_cooler", "S", 0.5], ["filing_cabinet", "E", 0.8], ["bookshelf", "S", 0.15], ["whiteboard", "S", 0.8], ["chair", "C", Vector2(-6.3, -3.35), 0], ["chair", "C", Vector2(5.7, -3.15), 20], ["cubicle", "C", Vector2(-4.5, 0.45), 0], ["cubicle", "C", Vector2(-1.5, 0.45), 180], ["cubicle", "C", Vector2(2.9, 0.05), 0], ["chair", "C", Vector2(-4.1, 2.45), 15], ["chair", "C", Vector2(4.1, 2.65), -40], ["boxes", "C", Vector2(6.5, 3.05), 0]]}],
		"manager": [-3, 18, 6, 29.25, "exec", {"h": 3.2, "floor": "carpet_red", "light": "warm", "f": [["bookshelf", "W", 0.5], ["#wall_safe", "S", 0.85, ["Wall Safe", "safe_valuables"]], ["sofa", "E", 0.3], ["filing_cabinet", "N", 0.1], ["plant_pot", "E", 0.92], ["#desk", "C", Vector2(0, 2.375), 180, ["Manager's Desk", "office_desk"]], ["chair", "C", Vector2(0, 3.475), 180], ["coffee_table", "C", Vector2(1.4, -1.825), 90], ["armchair", "C", Vector2(-1.2, -2.425), 40], ["boxes", "C", Vector2(-2.6, 0.575), 20]]}],
		"canteen": [6, 18, 15.2, 29.25, "break", {"h": 3.2, "floor": "lino", "light": "off", "f": [["#fridge", "E", 0.1, ["Fridge", "house_kitchen"]], ["kitchen_counter", "S", 0.3], ["#vending", "E", 0.55, ["Vending Machine", "food_supply"]], ["water_cooler", "W", 0.3], ["#pantry_cabinet", "S", 0.85, ["Pantry", "food_supply"]], ["notice_board", "N", 0.05], ["dining_table", "C", Vector2(-1.2, -1.225), 0], ["dining_chair", "C", Vector2(-2.6, -1.225), 95], ["dining_chair", "C", Vector2(0.4, -1.025), -100], ["cot", "C", Vector2(-3.4, 2.375), 0], ["cot", "C", Vector2(-2, 2.575), 4], ["mattress", "C", Vector2(2.4, 2.775), 80], ["trash_bags", "C", Vector2(2.8, 4.375), 0]]}],
	},
	"doors": [["hall", "N", 0.3, "dock", 4.8], ["hall", "N", 0.86, "door"], ["dock", "E", 0.25, "dock", 4.8], ["dock", "E", 0.7, "dock", 4.8], ["dock", "S", 0.6, "door"], ["dock", "N", 0.3, "door"], ["hall", "dock", 0.22, "arch", 4.8], ["hall", "dock", 0.74, "arch", 4.8], ["hall", "cold_a", 0.55, "door"], ["hall", "vault", 0.5, "door"], ["hall", "plant", 0.35, "door"], ["cold_a", "vault", 0.15, "door"], ["plant", "W", 0.5, "door"], ["cold_a", "W", 0.8, "door"], ["hall", "office", 0.5, "door"], ["hall", "stores", 0.5, "arch", 2.6], ["stores", "cage", 0.45, "door"], ["cage", "S", 0.6, "door"], ["office", "stores", 0.3, "door"], ["office", "E", 0.5, "door"], ["office", "manager", 0.4, "door"], ["office", "canteen", 0.5, "door"], ["canteen", "S", 0.5, "door"], ["stores", "S", 0.4, "door"], ["manager", "canteen", 0.3, "door"]],
},
}
