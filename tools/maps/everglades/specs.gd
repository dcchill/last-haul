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
## pilasters: spacing in metres of the piers down a large building's walls.

const BUILDINGS := {
# ------------------------------------------------------------------ east cluster
"family_cabin": {
	"title": "Family Cabin", "h": 3.0, "wall": "siding_blue", "inner": "plaster", "floor": "wood_floor", "roof": "metal_galv",
	"roofs": [[-10, -5.75, 10, 5.75]],
	"story": "A family packed in a hurry and never came back for the bags.",
	"porches": [["N", -5.75, -9.4, 0.6, 2.2]],
	"rooms": {
		"living": [-10, -5.75, -2, 5.75, "living", {"light": "warm", "f": [["sofa", "W", 0.4], ["tv_stand", "S", 0.25], ["coffee_table", "C", Vector2(-1.2, -0.4), 90], ["armchair", "N", 0.1], ["bookshelf", "S", 0.8], ["#suitcase", "C", Vector2(1.6, 2.6), 25, ["Packed Suitcase", "house_bedroom"]], ["boxes", "C", Vector2(1.9, -3.8), 10], ["boxes", "E", 0.12], ["plant_pot", "N", 0.95], ["backpack", "C", Vector2(2.2, 1.4), 120], ["dresser", "W", 0.92]]}],
		"kitchen": [-2, -5.75, 4, 0, "kitchen", {"floor": "lino", "light": "off", "f": [["#fridge", "E", 0.1, ["Fridge", "house_kitchen"]], ["#kitchen_counter", "N", 0.25, ["Kitchen Counter", "house_kitchen"]], ["stove", "N", 0.85], ["dining_table", "C", Vector2(0.2, 0.7), 0]]}],
		"hall": [-2, 0, 4, 2, "hall", {"light": ""}],
		"bath": [-2, 2, 1.2, 5.75, "bath", {"floor": "tile", "light": "off", "f": [["bathtub", "W", 0.9], ["toilet", "S", 0.6], ["#bathroom_cabinet", "E", 0.9, ["Bathroom Cabinet", "bathroom_cabinet"]]]}],
		"kids": [1.2, 2, 4, 5.75, "kids", {"floor": "carpet", "light": "", "f": [["bed_single", "E", 1.0], ["nightstand", "S", 0.2], ["$loose_tech", "W", 0.7, 0.35], ["dresser", "W", 0.2]]}],
		"bedroom": [4, -5.75, 10, 5.75, "bedroom", {"floor": "carpet", "light": "warm", "spawn": [["runner"], 0.5, true], "f": [["bed_double", "E", 0.35], ["nightstand", "E", 0.72], ["#wardrobe", "N", 0.7, ["Wardrobe", "house_bedroom"]], ["#dresser", "S", 0.35, ["Dresser", "house_bedroom"]], ["#duffel_bag", "C", Vector2(-0.6, 2.4), 70, ["Duffel Bag", "quick_bag"]], ["mattress", "C", Vector2(-1.4, -2.2), 12], ["boxes", "W", 0.12], ["armchair", "E", 0.95]]}],
	},
	"doors": [["living", "N", 0.55, "door"], ["living", "S", 0.55, "door"], ["living", "kitchen", 0.4, "arch", 2.2], ["living", "hall", 0.5, "open"], ["hall", "kitchen", 0.75, "open"], ["hall", "bath", 0.5, "door"], ["hall", "kids", 0.5, "door"], ["hall", "bedroom", 0.5, "door"], ["bedroom", "S", 0.2, "door"]],
},
"bunkhouse": {
	"title": "Crew Bunkhouse", "h": 3.0, "wall": "siding_green", "inner": "plywood", "floor": "wood_floor", "roof": "rust",
	"roofs": [[-11.5, -5.5, 11.5, 5.5]],
	"story": "The boat crews slept here while they ran people out. The bunks were stripped last.",
	"porches": [["S", 5.5, -4.5, 11.5, 2.0]],
	"rooms": {
		"mess": [-11.5, -5.5, -4.5, 5.5, "break", {"light": "fluor", "f": [["#fridge", "W", 0.1, ["Fridge", "house_kitchen"]], ["#kitchen_counter", "N", 0.45, ["Mess Counter", "food_supply"]], ["dining_table", "C", Vector2(0.2, 0.6), 0], ["dining_chair", "C", Vector2(0.2, 2.1), 180], ["dining_chair", "C", Vector2(1.5, 0.6), -90], ["water_cooler", "W", 0.9], ["pantry_cabinet", "N", 0.85, ["Pantry", "food_supply"]], ["dining_chair", "C", Vector2(-1.2, 0.8), 80], ["trash_bags", "C", Vector2(-2.2, -3.8), 30], ["notice_board", "S", 0.15], ["boxes", "C", Vector2(1.8, 3.8), 15]]}],
		"dorm_a": [-4.5, -5.5, 3, 3.2, "dorm", {"light": "off", "spawn": [["runner"], 0.6, true], "f": [["bed_single", "N", 0.1], ["bed_single", "N", 0.5], ["bed_single", "N", 0.9], ["cot", "W", 0.65], ["#locker", "E", 0.25, ["Crew Lockers", "locker"]], ["#duffel_bag", "E", 0.7, ["Duffel Bag", "quick_bag"]], ["cot", "C", Vector2(0.4, -0.2), 8], ["mattress", "C", Vector2(-0.9, 2.0), 74], ["boxes", "S", 0.1], ["backpack", "C", Vector2(1.4, 1.2), -40], ["nightstand", "N", 0.3]]}],
		"dorm_b": [3, -5.5, 8.2, 3.2, "dorm", {"light": "", "f": [["bed_single", "N", 0.15], ["cot", "N", 0.9], ["#locker", "W", 0.3, ["Crew Lockers", "locker"]], ["#supply_stash", "E", 0.5, ["Hidden Stash", "survivor_stash"]], ["bed_single", "E", 0.9], ["boxes", "S", 0.15], ["mattress", "C", Vector2(-0.3, 0.8), 5]]}],
		"washroom": [8.2, -5.5, 11.5, 3.2, "restroom", {"floor": "tile", "light": "off", "f": [["toilet", "N", 0.15], ["toilet", "N", 0.85], ["bathroom_sink", "E", 0.7], ["#bathroom_cabinet", "E", 0.2, ["Medicine Cabinet", "bathroom_cabinet"]]]}],
		"corridor": [-4.5, 3.2, 11.5, 5.5, "hall", {"light": "fluor"}],
	},
	"doors": [["mess", "S", 0.6, "door"], ["mess", "W", 0.35, "door"], ["corridor", "mess", 0.5, "open"], ["corridor", "dorm_a", 0.35, "door"], ["corridor", "dorm_b", 0.45, "door"], ["corridor", "washroom", 0.5, "door"], ["corridor", "E", 0.5, "door"], ["corridor", "S", 0.75, "door"], ["dorm_a", "N", 0.7, "door"]],
},
"boat_shed": {
	"title": "Boat Repair Shed", "h": 4.4, "wall": "metal_galv", "inner": "plywood", "floor": "concrete", "roof": "rust",
	"roofs": [[-16, -9, 16, 9]],
	"story": "Engines came apart here faster than they went back together.",
	"rooms": {
		"workshop": [-16, -9, 5, 9, "workshop", {"light": "fluor", "spawn": [["stalker"], 0.5, false], "f": [["workbench", "N", 0.2], ["workbench", "N", 0.45], ["#tool_chest", "N", 0.65, ["Tool Chest", "tool_cabinet"]], ["tool_trolley", "C", Vector2(-3.2, -3.4), 30], ["skiff", "C", Vector2(-1.5, 0.8), 80], ["welding_station", "C", Vector2(5.5, -2.5), 0], ["outboard_motor", "C", Vector2(4.4, -4.4), 140], ["outboard_motor", "N", 0.85], ["barrel", "W", 0.08], ["barrel", "W", 0.16], ["#metal_crate", "W", 0.9, ["Parts Crate", "crate"]], ["pallet_stack", "C", Vector2(7.2, 4.8), 12], ["shelf_metal", "N", 0.05], ["pallet_stack", "C", Vector2(-7.6, 3.8), 14], ["pallet", "C", Vector2(-6.0, 4.6), -30], ["cable_spool", "C", Vector2(-7.8, -4.0), 25], ["scrap_metal_heap", "C", Vector2(6.4, 1.6), 60], ["skiff", "C", Vector2(-4.8, -1.2), 104], ["fishing_net_rack", "C", Vector2(1.8, -4.6), 8], ["barrel", "C", Vector2(3.4, 3.6), 0], ["barrel", "C", Vector2(4.1, 3.9), 0], ["chain_assembly", "N", 0.34], ["compressor_unit", "C", Vector2(8.2, -5.6), 90], ["tool_trolley", "C", Vector2(2.2, 1.8), -50], ["crate", "C", Vector2(-2.0, 5.4), 22]]}],
		"parts": [5, -9, 16, -2, "storage", {"h": 3.0, "light": "off", "f": [["shelf_metal", "N", 0.2], ["shelf_metal", "N", 0.55], ["shelf_metal", "E", 0.5], ["#tool_box", "C", Vector2(0, 0.8), 40, ["Tool Box", "tool_kit"]], ["#crate", "W", 0.1, ["Crate", "crate"]], ["cable_spool", "S", 0.15], ["pallet_stack", "C", Vector2(-2.8, 0.9), 5], ["barrel", "S", 0.8], ["boxes", "S", 0.45]]}],
		"icehouse": [5, -2, 16, 3, "storage", {"h": 3.0, "floor": "concrete_dark", "light": "", "f": [["#food_cooler", "N", 0.3, ["Fish Cooler", "food_supply"]], ["food_cooler", "N", 0.45], ["boxes", "E", 0.4], ["chemical_tank", "S", 0.75], ["crab_trap", "S", 0.2], ["food_cooler", "C", Vector2(-1.6, 0.3), 15], ["pallet", "C", Vector2(1.4, 0.4), 40], ["barrel", "W", 0.15]]}],
		"office": [5, 3, 16, 9, "office", {"h": 3.0, "floor": "lino", "light": "warm", "f": [["#desk", "E", 0.4, ["Foreman's Desk", "office_desk"]], ["chair", "C", Vector2(3.1, -0.2), 90], ["#filing_cabinet", "N", 0.85, ["Filing Cabinet", "filing_drawer"]], ["#gun_safe", "N", 0.05, ["Gun Safe", "gun_safe"]], ["notice_board", "W", 0.8], ["bookshelf", "E", 0.85], ["boxes", "W", 0.15]]}],
	},
	"doors": [["workshop", "S", 0.25, "dock", 4.5], ["workshop", "S", 0.75, "door"], ["workshop", "W", 0.5, "dock", 4.5], ["workshop", "N", 0.93, "door"], ["workshop", "parts", 0.5, "arch", 2.0], ["workshop", "office", 0.4, "door"], ["parts", "icehouse", 0.7, "door"], ["office", "S", 0.6, "door"], ["parts", "E", 0.7, "door"]],
},
"gulf_lodge": {
	"title": "Gulf Lodge Motel", "h": 3.0, "wall": "siding_yellow", "inner": "plaster", "floor": "carpet", "roof": "shingle_brown",
	"roofs": [[-21.5, -9, 21.5, 9], [-43, -10.5, -21.5, 1]],
	"story": "People paid for a room while they waited for a boat. Some waited too long.",
	"porches": [["S", 9.0, -21.5, 21.5, 2.4]],
	"rooms": {
		"kitchen": [-43, -10.5, -33, 1, "kitchen", {"floor": "tile", "light": "off", "f": [["#fridge", "N", 0.1, ["Walk-in Fridge", "food_supply"]], ["fridge", "N", 0.28], ["#kitchen_counter", "W", 0.3, ["Prep Counter", "house_kitchen"]], ["kitchen_counter", "W", 0.75], ["stove", "N", 0.6], ["stove", "N", 0.75], ["dining_table", "C", Vector2(1.0, 0.6), 90], ["pantry_cabinet", "W", 0.05, ["Pantry", "food_supply"]], ["trash_bags", "S", 0.85], ["dining_table", "C", Vector2(-1.4, 2.8), 90], ["food_box", "C", Vector2(-2.8, 3.8), 20], ["shelf_metal", "E", 0.15], ["boxes", "C", Vector2(2.4, 3.6), -10]]}],
		"storeroom": [-33, -10.5, -21.5, 1, "supply", {"floor": "concrete", "light": "off", "spawn": [["runner"], 0.45, false], "f": [["shelf_metal", "N", 0.25], ["shelf_metal", "N", 0.7], ["#crate", "W", 0.2, ["Supply Crate", "food_supply"]], ["pallet_stack", "C", Vector2(0.4, 0.8), 8], ["#boxes", "S", 0.2, ["Boxes", "scrap_bin"]], ["washer", "S", 0.85], ["shelf_metal", "C", Vector2(-1.8, -1.6), 90], ["shelf_metal", "C", Vector2(1.8, -1.6), 90], ["pallet_stack", "C", Vector2(-2.6, 2.8), -12], ["barrel", "W", 0.7], ["boxes", "N", 0.5], ["suitcase", "C", Vector2(3.2, 2.0), 40]]}],
		"diner": [-21.5, -9, -6, -2, "diner", {"floor": "lino", "light": "fluor", "f": [["diner_booth", "N", 0.1], ["diner_booth", "N", 0.34], ["diner_booth", "N", 0.58], ["diner_booth", "N", 0.82], ["stove", "E", 0.15], ["#display_case", "E", 0.75, ["Display Case", "food_supply"]], ["#vending", "W", 0.9, ["Vending Machine", "food_supply"]], ["dining_table", "C", Vector2(-3.6, 0.9), 6], ["dining_chair", "C", Vector2(-4.9, 0.9), 90], ["dining_chair", "C", Vector2(-2.3, 1.1), -70], ["dining_chair", "C", Vector2(-3.4, 2.3), 175], ["dining_table", "C", Vector2(1.8, 0.6), -10], ["dining_chair", "C", Vector2(0.5, 0.6), 90], ["dining_chair", "C", Vector2(3.1, 0.8), -70], ["dining_chair", "C", Vector2(2.0, 2.0), 175], ["dining_chair", "C", Vector2(5.0, 1.4), 35], ["trash_bags", "C", Vector2(-5.8, 1.6), 80], ["suitcase", "C", Vector2(4.2, -0.4), 110]]}],
		"lobby": [-21.5, -2, -11, 9, "hall", {"floor": "tile", "light": "warm", "f": [["#reception_desk", "C", Vector2(-1.4, -2.0), 0, ["Front Desk", "office_desk"]], ["sofa_red", "W", 0.75], ["coffee_table", "C", Vector2(-2.7, 2.7), 90], ["vending", "E", 0.9], ["#suitcase", "C", Vector2(1.6, 0.8), 15, ["Abandoned Suitcase", "quick_bag"]], ["suitcase", "C", Vector2(2.2, 1.3), -30], ["plant_pot", "S", 0.95], ["bookshelf", "W", 0.25], ["armchair", "W", 0.55], ["notice_board", "N", 0.1], ["boxes", "C", Vector2(2.8, 3.6), 30], ["duffel_bag", "C", Vector2(0.2, 2.8), -20], ["bench", "S", 0.12]]}],
		"corridor": [-11, -2, 21.5, 0.6, "hall", {"floor": "carpet_red", "light": "red"}],
		"corridor_w": [-6, -9, -3.4, -2, "hall", {"floor": "carpet_red", "light": ""}],
		"room1": [-11, 0.6, -4.5, 9, "bedroom", {"light": "", "f": [["bed_double", "W", 0.65], ["nightstand", "W", 0.25], ["#wardrobe", "E", 0.7, ["Wardrobe", "house_bedroom"]], ["desk", "N", 0.2], ["chair", "C", Vector2(-1.6, -2.4), 160], ["suitcase", "C", Vector2(1.2, 2.2), 25], ["boxes", "S", 0.9]]}],
		"room2": [-4.5, 0.6, 2, 9, "bedroom", {"light": "warm", "spawn": [["runner"], 0.55, true], "f": [["bed_double", "E", 0.65], ["nightstand", "E", 0.25], ["#wardrobe", "W", 0.7, ["Wardrobe", "house_bedroom"]], ["#backpack", "C", Vector2(-0.8, -1.6), 40, ["Backpack", "quick_bag"]], ["dresser", "N", 0.15], ["armchair", "W", 0.15], ["suitcase", "C", Vector2(0.2, 1.6), -35]]}],
		"room3": [2, 0.6, 8.5, 9, "bedroom", {"light": "", "f": [["bed_double", "W", 0.55], ["nightstand", "W", 0.95], ["#wardrobe", "N", 0.85, ["Wardrobe", "house_bedroom"]], ["mattress", "C", Vector2(1.7, 1.6), 20], ["television", "E", 0.35], ["desk", "S", 0.2], ["chair", "C", Vector2(-1.4, 2.4), 20], ["boxes", "E", 0.95]]}],
		"room4": [8.5, 0.6, 15, 9, "bedroom", {"light": "off", "f": [["bed_double", "E", 0.5], ["nightstand", "E", 0.92], ["#wardrobe", "W", 0.45, ["Wardrobe", "house_bedroom"]], ["barricade", "C", Vector2(0.3, 2.9), 8], ["armchair", "N", 0.2], ["dresser", "S", 0.1], ["suitcase", "C", Vector2(-0.8, -2.0), 70], ["television", "W", 0.85]]}],
		"room5": [15, 0.6, 21.5, 9, "bedroom", {"light": "", "f": [["bed_double", "E", 0.6], ["nightstand", "E", 0.2], ["#wardrobe", "N", 0.8, ["Wardrobe", "house_bedroom"]], ["#dresser", "W", 0.8, ["Dresser", "house_bedroom"]], ["armchair", "S", 0.75], ["mattress", "C", Vector2(-0.8, 1.4), 100], ["boxes", "C", Vector2(1.0, -2.4), 15]]}],
		"room6": [-3.4, -9, 1.6, -2, "bedroom", {"light": "off", "f": [["bed_double", "N", 0.3], ["nightstand", "N", 0.75], ["#wardrobe", "E", 0.4, ["Wardrobe", "house_bedroom"]], ["dresser", "W", 0.7], ["armchair", "S", 0.2], ["boxes", "C", Vector2(1.0, 1.4), -25]]}],
		"room7": [1.6, -9, 7.8, -2, "bedroom", {"light": "", "spawn": [["stalker"], 0.35, false], "f": [["bed_double", "W", 0.35], ["nightstand", "N", 0.45], ["#wardrobe", "E", 0.4, ["Wardrobe", "house_bedroom"]], ["#medical_case", "C", Vector2(0.6, -1.9), 30, ["Medical Case", "medical_case"]], ["dresser", "S", 0.8], ["boxes", "N", 0.9]]}],
		"laundry": [7.8, -9, 13.6, -2, "laundromat", {"floor": "lino", "light": "off", "f": [["#washer", "N", 0.1, ["Washer", "scrap_bin"]], ["washer", "N", 0.35], ["washer", "N", 0.6], ["shelf_metal", "W", 0.5], ["boxes", "E", 0.5], ["washer", "N", 0.85], ["shelf_metal", "E", 0.15], ["trash_bags", "C", Vector2(0.4, 0.6), 10], ["boxes", "C", Vector2(-1.2, 1.6), 40]]}],
		"office": [13.6, -9, 21.5, -2, "office", {"floor": "wood_floor", "light": "warm", "f": [["#desk", "N", 0.5, ["Manager's Desk", "office_desk"]], ["chair", "C", Vector2(0, -1.9), 180], ["#filing_cabinet", "E", 0.2, ["Filing Cabinet", "filing_drawer"]], ["#wall_safe", "W", 0.2, ["Wall Safe", "safe_valuables"]], ["bookshelf", "E", 0.75], ["armchair", "S", 0.1], ["boxes", "E", 0.9], ["suitcase", "C", Vector2(-1.8, 1.2), 0], ["water_cooler", "S", 0.95]]}],
	},
	"doors": [["kitchen", "S", 0.4, "door"], ["kitchen", "storeroom", 0.5, "door"], ["storeroom", "diner", 0.35, "door"], ["storeroom", "S", 0.55, "door"], ["storeroom", "N", 0.45, "door"], ["lobby", "S", 0.5, "door"], ["lobby", "diner", 0.75, "arch", 2.4], ["lobby", "corridor", 0.5, "arch", 2.2], ["corridor", "E", 0.5, "door"], ["corridor_w", "corridor", 0.5, "open"], ["corridor_w", "N", 0.5, "door"], ["corridor_w", "diner", 0.6, "door"], ["room1", "corridor", 0.5, "door"], ["room2", "corridor", 0.4, "door"], ["room3", "corridor", 0.6, "door"], ["room4", "corridor", 0.4, "door"], ["room5", "corridor", 0.5, "door"], ["room6", "corridor", 0.5, "door"], ["room7", "corridor", 0.4, "door"], ["laundry", "corridor", 0.5, "door"], ["office", "corridor", 0.3, "door"], ["room2", "S", 0.25, "door"], ["room5", "S", 0.25, "gap"], ["room7", "N", 0.5, "door"], ["laundry", "N", 0.7, "door"]],
},
"wreck_net_shed": {
	"title": "Wrecked Net Shed", "h": 3.0, "wall": "plywood", "inner": "", "floor": "wood_floor", "roof": "rust", "ruin": true,
	"roofs": [[-8, -5, 2, 5]],
	"story": "The storm took half the roof; someone sheltered under what was left.",
	"rooms": {
		"nets": [-8, -5, 2, 5, "wreck", {"light": "", "spawn": [["runner"], 0.4, false], "f": [["fishing_net_rack", "N", 0.4], ["crab_trap", "W", 0.2], ["crab_trap", "W", 0.34], ["#crate", "S", 0.15, ["Crate", "crate"]], ["barrel", "S", 0.9], ["buoy", "C", Vector2(1.5, 1.4), 0]]}],
		"lean_to": [2, -5, 8, 5, "wreck", {"light": "", "f": [["debris", "C", Vector2(0.5, -1.4), 30], ["fishing_net_rack", "E", 0.7], ["pallet", "C", Vector2(-1.0, 2.2), 15], ["#boxes", "N", 0.7, ["Soaked Boxes", "scrap_bin"]]]}],
	},
	"doors": [["nets", "S", 0.5, "gap", 2.2], ["nets", "W", 0.65, "door"], ["nets", "lean_to", 0.5, "arch", 3.0], ["lean_to", "E", 0.35, "gap", 3.2], ["lean_to", "N", 0.4, "gap", 2.4]],
},
"wreck_smokehouse": {
	"title": "Burnt Smokehouse", "h": 3.0, "wall": "wood_dark", "inner": "", "floor": "concrete_dark", "roof": "rust", "ruin": true,
	"roofs": [[-10, -4.5, -3, 4.5]],
	"story": "The smoker was never put out.",
	"rooms": {
		"racks": [-10, -4.5, -3, 4.5, "wreck", {"light": "", "f": [["drying_rack", "N", 0.35], ["drying_rack", "S", 0.3], ["makeshift_stove", "W", 0.5], ["#metal_crate", "S", 0.95, ["Locked Footlocker", "survivor_stash"]]]}],
		"burnt": [-3, -4.5, 10, 4.5, "wreck", {"floor": "char", "light": "", "spawn": [["stalker"], 0.4, true], "f": [["debris", "C", Vector2(-2.6, 0.8), 70], ["debris", "C", Vector2(3.4, -1.2), 200], ["scrap_metal_heap", "N", 0.75], ["barrel", "E", 0.15]]}],
	},
	"doors": [["racks", "S", 0.8, "door"], ["racks", "burnt", 0.5, "gap", 2.0], ["burnt", "S", 0.4, "gap", 4.0], ["burnt", "E", 0.6, "gap", 3.5], ["burnt", "N", 0.2, "gap", 2.2]],
},
# ------------------------------------------------------------------ north-west cluster
"bait_marina": {
	"title": "Bait & Tackle Marina Store", "h": 3.4, "wall": "siding_white", "inner": "plywood", "floor": "lino", "roof": "metal_galv",
	"roofs": [[-16.5, -7.5, 16.5, 7.5], [-27.5, -6.5, -16.5, 4.5]],
	"sign": "BLACKWATER BAIT & TACKLE", "sign_room": "store",
	"story": "The shelves were emptied into boats; what is left was too heavy or too late.",
	"porches": [["S", 7.5, -16.5, 2.0, 2.6]],
	"rooms": {
		"gear": [-27.5, -6.5, -16.5, 4.5, "supply", {"floor": "concrete", "light": "off", "f": [["shelf_metal", "N", 0.3], ["shelf_metal", "W", 0.3], ["fishing_net_rack", "W", 0.85], ["outboard_motor", "N", 0.85], ["#crate_mil", "C", Vector2(0.3, 0.4), 20, ["Marine Locker", "crate"]], ["crab_trap", "S", 0.15], ["buoy", "S", 0.3], ["fishing_net_rack", "C", Vector2(-1.6, -1.4), 90], ["pallet_stack", "C", Vector2(2.4, -2.8), 10], ["barrel", "S", 0.75], ["barrel", "S", 0.85], ["crab_trap", "E", 0.15], ["cable_spool", "C", Vector2(-1.8, 2.6), 0]]}],
		"store": [-16.5, -7.5, 2, 7.5, "convenience", {"light": "fluor", "spawn": [["runner"], 0.7, false], "f": [["#checkout", "C", Vector2(5.6, 3.2), -90, ["Till", "cash_tray"]], ["#store_shelf", "C", Vector2(-4.6, -2.6), 0, ["Tackle Shelf", "scrap_bin"]], ["store_shelf", "C", Vector2(-1.2, -2.6), 0], ["#store_shelf", "C", Vector2(-4.6, 1.0), 0, ["Dry Goods Shelf", "food_supply"]], ["store_shelf", "C", Vector2(-1.2, 1.0), 0], ["store_shelf", "N", 0.2], ["store_shelf", "N", 0.45], ["#vending", "N", 0.95, ["Vending Machine", "food_supply"]], ["#food_cooler", "W", 0.2, ["Bait Cooler", "food_supply"]], ["store_shelf", "C", Vector2(2.4, -2.6), 0], ["boxes", "C", Vector2(-7.4, 3.8), 12], ["pallet_stack", "C", Vector2(1.4, 4.4), -8], ["crate", "C", Vector2(-6.8, -0.6), 35], ["shopping_cart", "C", Vector2(1.2, 2.8), 70], ["crab_trap", "W", 0.7], ["fishing_net_rack", "W", 0.45], ["food_cooler", "S", 0.42]]}],
		"stock": [2, -7.5, 10, 0, "storage", {"floor": "concrete", "light": "off", "f": [["shelf_metal", "N", 0.3], ["pallet_stack", "C", Vector2(1.1, 1.0), 10], ["#boxes", "E", 0.2, ["Stock Boxes", "food_supply"]], ["boxes", "N", 0.85], ["shelf_metal", "N", 0.75], ["shelf_metal", "C", Vector2(-1.4, 0.2), 90], ["barrel", "S", 0.1], ["crate", "W", 0.15], ["pallet", "C", Vector2(2.2, 1.8), 30]]}],
		"office": [10, -7.5, 16.5, 0, "office", {"floor": "wood_floor", "light": "warm", "f": [["#desk", "E", 0.45, ["Harbormaster's Desk", "office_desk"]], ["chair", "C", Vector2(1.2, -0.2), 90], ["#filing_cabinet", "N", 0.8, ["Filing Cabinet", "filing_drawer"]], ["field_radio", "N", 0.2], ["bookshelf", "E", 0.9], ["boxes", "W", 0.2], ["notice_board", "N", 0.75], ["armchair", "S", 0.85]]}],
		"workshop": [2, 0, 16.5, 7.5, "workshop", {"floor": "concrete", "light": "fluor", "f": [["workbench", "N", 0.35], ["#tool_chest", "N", 0.65, ["Tool Chest", "tool_cabinet"]], ["tool_trolley", "C", Vector2(1.5, 0.2), 15], ["skiff", "C", Vector2(1.2, 1.5), 88], ["outboard_motor", "E", 0.3], ["barrel", "E", 0.9], ["shelf_metal", "N", 0.9], ["barrel", "C", Vector2(-5.4, 1.8), 0], ["crate", "C", Vector2(-4.6, -1.8), 15], ["cable_spool", "C", Vector2(5.0, -1.4), 40], ["crab_trap", "S", 0.15], ["crab_trap", "S", 0.24], ["outboard_motor", "C", Vector2(-5.2, 0.2), 200]]}],
	},
	"doors": [["store", "S", 0.72, "door"], ["store", "S", 0.2, "door"], ["gear", "S", 0.5, "door"], ["gear", "store", 0.5, "door"], ["store", "stock", 0.5, "door"], ["stock", "office", 0.7, "door"], ["store", "workshop", 0.6, "door"], ["workshop", "S", 0.6, "dock", 3.6], ["workshop", "E", 0.5, "door"], ["office", "N", 0.4, "door"], ["gear", "W", 0.62, "door"]],
},
"cook_shack": {
	"title": "Cook Shack", "h": 3.0, "wall": "siding_grey", "inner": "plywood", "floor": "wood_floor", "roof": "shingle_red",
	"roofs": [[-9, -5.5, 9, 5.5]],
	"sign": "FRIED GATOR - HOT BOILED PEANUTS", "sign_room": "dining",
	"story": "The last meal service ended mid-shift.",
	"porches": [["N", -5.5, -9.0, 2.0, 2.6]],
	"rooms": {
		"dining": [-9, -5.5, 2, 5.5, "diner", {"light": "warm", "f": [["diner_booth", "S", 0.12], ["diner_booth", "S", 0.45], ["diner_booth", "S", 0.78], ["dining_table", "C", Vector2(-2.0, -1.2), 20], ["dining_chair", "C", Vector2(-3.4, -0.8), 75], ["stove", "E", 0.9], ["#vending", "W", 0.1, ["Vending Machine", "food_supply"]], ["dining_table", "C", Vector2(-2.6, 1.0), -15], ["dining_chair", "C", Vector2(-3.9000000000000004, 1.0), 90], ["dining_chair", "C", Vector2(-1.3, 1.2), -70], ["dining_chair", "C", Vector2(-2.4, 2.4), 175], ["dining_table", "C", Vector2(2.2, -1.4), 5], ["dining_chair", "C", Vector2(2.4, -2.7), 10], ["trash_bags", "C", Vector2(4.0, 3.0), 55], ["display_case", "N", 0.85], ["water_cooler", "N", 0.08]]}],
		"kitchen": [2, -5.5, 9, 1.5, "kitchen", {"floor": "tile", "light": "off", "spawn": [["runner"], 0.5, false], "f": [["#fridge", "E", 0.1, ["Fridge", "house_kitchen"]], ["#kitchen_counter", "N", 0.35, ["Counter", "house_kitchen"]], ["stove", "N", 0.85], ["stove", "E", 0.5], ["kitchen_counter", "S", 0.2], ["trash_bags", "C", Vector2(-1.8, 0.4), 0], ["food_box", "C", Vector2(0.6, 0.6), 30]]}],
		"pantry": [2, 1.5, 9, 5.5, "supply", {"floor": "concrete", "light": "", "f": [["#pantry_cabinet", "E", 0.5, ["Pantry", "food_supply"]], ["shelf_metal", "S", 0.2], ["#boxes", "S", 0.75, ["Boxes", "food_supply"]], ["propane_cylinder", "N", 0.9]]}],
	},
	"doors": [["dining", "N", 0.35, "door"], ["dining", "W", 0.6, "door"], ["dining", "kitchen", 0.4, "arch", 2.0], ["kitchen", "pantry", 0.4, "door"], ["pantry", "S", 0.45, "door"]],
},
"wreck_tip_shack": {
	"title": "Collapsed Pier Shack", "h": 2.9, "wall": "siding_grey", "inner": "", "floor": "wood_floor", "roof": "rust", "ruin": true,
	"roofs": [[-7.5, -4.5, -1, 4.5]],
	"story": "Boarded for the storm, broken open afterwards.",
	"rooms": {
		"front": [-7.5, -4.5, 0, 4.5, "wreck", {"light": "", "f": [["bed_single", "W", 0.2], ["#dresser", "N", 0.4, ["Dresser", "house_bedroom"]], ["debris", "C", Vector2(1.2, 1.0), 45]]}],
		"back": [0, -4.5, 7.5, 4.5, "wreck", {"light": "", "f": [["debris", "C", Vector2(0.6, -0.8), 120], ["crab_trap", "N", 0.8], ["buoy", "E", 0.7], ["#crate", "S", 0.8, ["Crate", "loose_med"]]]}],
	},
	"doors": [["front", "S", 0.6, "door"], ["front", "back", 0.4, "gap", 2.4], ["back", "E", 0.5, "gap", 4.0], ["back", "S", 0.5, "gap", 2.6]],
},
"wreck_roadside_shack": {
	"title": "Boarded Roadside Shack", "h": 2.9, "wall": "plywood", "inner": "", "floor": "wood_floor", "roof": "shingle_brown", "ruin": true,
	"roofs": [[-6, -4, 6, 4]],
	"sign": "NO FUEL  NO ROOM", "sign_room": "shack",
	"story": "Someone sold fuel from here until there was none.",
	"porches": [["N", -4.0, -6.0, 6.0, 2.0]],
	"rooms": {
		"shack": [-6, -4, 6, 4, "wreck", {"light": "", "spawn": [["runner"], 0.35, false], "f": [["barrel", "W", 0.2], ["barrel", "W", 0.45], ["propane_cylinder", "N", 0.1], ["#tool_box", "N", 0.55, ["Tool Box", "tool_kit"]], ["cot", "E", 0.3], ["debris", "C", Vector2(1.2, 0.6), 10]]}],
	},
	"doors": [["shack", "N", 0.7, "door"], ["shack", "S", 0.3, "gap", 2.2]],
},
# ------------------------------------------------------------------ south
"ranger_station": {
	"title": "Wildlife Ranger Station", "h": 3.2, "wall": "brick_pale", "inner": "plaster_green", "floor": "lino", "roof": "shingle",
	"roofs": [[-15.5, -10, 15.5, 10], [15.5, 1, 31, 10]],
	"sign": "STATE WILDLIFE RANGER - AID POST", "sign_room": "entry",
	"story": "The rangers turned the station into an aid post and ran out of beds on the first night.",
	"porches": [["S", 10.0, -8.0, 7.0, 2.2]],
	"rooms": {
		"armory": [-15.5, -10, -8, 1, "armory", {"floor": "concrete", "light": "off", "f": [["#locker", "W", 0.15, ["Ranger Lockers", "locker"]], ["locker", "W", 0.45], ["#gun_safe", "W", 0.8, ["Gun Safe", "gun_safe"]], ["weapon_rack", "N", 0.5], ["#crate_mil", "S", 0.3, ["Ammunition Locker", "military_crate"]], ["ammo_pallet", "C", Vector2(0.4, 1.6), 8], ["shelf_metal", "E", 0.2], ["crate_mil", "C", Vector2(-0.6, -1.2), 40]]}],
		"front": [-15.5, 1, -3, 10, "office", {"light": "fluor", "f": [["reception_desk", "C", Vector2(1.2, -1.2), 0], ["#desk", "W", 0.65, ["Ranger's Desk", "office_desk"]], ["chair", "C", Vector2(-4.4, 1.5), -90], ["#filing_cabinet", "N", 0.08, ["Filing Cabinet", "filing_drawer"]], ["bench", "S", 0.8], ["notice_board", "N", 0.7], ["bookshelf", "S", 0.1], ["water_cooler", "W", 0.1], ["desk", "C", Vector2(-2.4, 1.8), 90], ["chair", "C", Vector2(-3.4, 1.9), -80], ["filing_cabinet", "N", 0.2], ["boxes", "C", Vector2(3.8, 2.6), 20], ["whiteboard", "W", 0.35]]}],
		"entry": [-3, 1, 2, 10, "hall", {"floor": "tile", "light": "off", "f": [["bench", "W", 0.8]]}],
		"corridor": [-8, -2, 15.5, 1, "hall", {"light": "red", "spawn": [["runner"], 0.6, false]}],
		"briefing": [-8, -10, 4, -2, "meeting", {"floor": "carpet", "light": "off", "f": [["conference_table", "C", Vector2(0, -0.2), 0], ["whiteboard", "W", 0.5], ["field_radio", "E", 0.15], ["bookshelf", "N", 0.9], ["chair", "C", Vector2(-3.2, 1.2), 100], ["chair", "C", Vector2(3.2, -0.6), -95], ["chair", "C", Vector2(1.2, 2.2), 190], ["tv_stand", "E", 0.8], ["filing_cabinet", "S", 0.08], ["boxes", "C", Vector2(-4.2, 2.4), 0]]}],
		"break": [4, -10, 15.5, -2, "break", {"light": "", "f": [["#fridge", "E", 0.1, ["Fridge", "house_kitchen"]], ["kitchen_counter", "N", 0.7], ["dining_table", "C", Vector2(-1.6, 0.2), 0], ["#vending", "W", 0.2, ["Vending Machine", "food_supply"]], ["cot", "W", 0.85], ["sofa", "S", 0.75], ["pantry_cabinet", "N", 0.9, ["Pantry", "food_supply"]], ["dining_chair", "C", Vector2(-2.9, 0.4), 85], ["boxes", "C", Vector2(3.4, 1.8), 10]]}],
		"triage": [2, 1, 15.5, 10, "er", {"floor": "tile", "light": "fluor", "f": [["gurney", "N", 0.2], ["gurney", "N", 0.45], ["#med_cabinet", "N", 0.75, ["Medicine Cabinet", "medical_cabinet"]], ["#med_cabinet", "S", 0.1, ["Medicine Cabinet", "medical_cabinet"]], ["medical_cart", "C", Vector2(-1.4, 0.4), 20], ["iv_stand", "C", Vector2(-3.4, -1.9), 0], ["biohazard_bin", "S", 0.9], ["body_bag", "C", Vector2(2.4, 2.2), 78], ["gurney", "N", 0.05], ["hospital_bed", "C", Vector2(3.4, 1.2), 90], ["instrument_tray", "C", Vector2(1.8, -0.6), 0], ["shelf_metal", "E", 0.8], ["boxes", "C", Vector2(-5.2, 2.6), 20], ["wheelchair", "C", Vector2(4.8, -1.4), -110], ["body_bag", "C", Vector2(0.8, 2.8), 96], ["patient_monitor", "N", 0.62]]}],
		"ward": [15.5, 1, 31, 10, "ward", {"floor": "lino", "light": "off", "spawn": [["brute"], 0.3, false], "f": [["hospital_bed", "N", 0.12], ["hospital_bed", "N", 0.38], ["hospital_bed", "N", 0.64], ["hospital_bed", "N", 0.9], ["privacy_curtain", "C", Vector2(-2.1, -2.6), 90], ["privacy_curtain", "C", Vector2(2.0, -2.6), 90], ["wheelchair", "C", Vector2(1.2, 1.6), 130], ["#medical_cart", "S", 0.75, ["Medical Cart", "medical_case"]], ["mattress", "C", Vector2(-4.6, 2.0), 95], ["body_bag", "C", Vector2(5.2, 2.0), 100], ["iv_stand", "C", Vector2(-4.2, -2.4), 0], ["iv_stand", "C", Vector2(3.4, -2.2), 0], ["patient_monitor", "C", Vector2(0.6, -2.8), 0], ["cot", "C", Vector2(-1.6, 1.8), 92], ["cot", "C", Vector2(3.8, 1.4), 86], ["trash_bags", "C", Vector2(6.2, -0.6), 0], ["biohazard_bin", "W", 0.15]]}],
	},
	"doors": [["entry", "S", 0.5, "door"], ["entry", "front", 0.55, "door"], ["entry", "corridor", 0.5, "open"], ["corridor", "armory", 0.5, "door"], ["corridor", "briefing", 0.4, "door"], ["corridor", "break", 0.35, "door"], ["corridor", "triage", 0.55, "open"], ["triage", "ward", 0.55, "arch", 2.0], ["ward", "S", 0.35, "door"], ["ward", "E", 0.5, "door"], ["front", "W", 0.3, "door"], ["break", "N", 0.4, "door"], ["triage", "S", 0.5, "door"]],
},
# ------------------------------------------------------------------ warehouse
"cold_store": {
	"title": "Gulf Cold Storage", "h": 6.6, "wall": "concrete_panel", "inner": "concrete_white", "floor": "concrete", "roof": "metal_galv",
	"roofs": [[-36, -29.25, 36, 7.5], [-36, 7.5, 15.2, 29.25]],
	"sign": "GULF COLD STORAGE CO.", "sign_room": "dock", "windows": 7.0,
	"story": "A fish cold store that became the camp's depot. They were loading the last trucks when it was left.",
	"pilasters": 6.0,
	"rooms": {
		"cold_a": [-36, -29.25, -18, -16, "storage", {"h": 3.4, "floor": "concrete_dark", "light": "off", "f": [["shelf_metal", "N", 0.2], ["shelf_metal", "N", 0.5], ["shelf_metal", "N", 0.8], ["shelf_metal", "W", 0.5], ["#food_box", "C", Vector2(-1.0, 0.6), 20, ["Ration Box", "food_supply"]], ["pallet_stack", "C", Vector2(2.6, 1.4), 5], ["body_bag", "C", Vector2(-4.2, 3.2), 8], ["shelf_metal", "C", Vector2(-3.4, -1.6), 0], ["shelf_metal", "C", Vector2(0.2, -1.6), 0], ["shelf_metal", "C", Vector2(3.8, -1.6), 0], ["pallet_stack", "C", Vector2(-5.6, 2.4), 80], ["pallet", "C", Vector2(5.4, 3.4), 20], ["boxes", "E", 0.8], ["barrel", "S", 0.1], ["barrel", "S", 0.18]]}],
		"vault": [-36, -16, -18, -3, "storage", {"h": 3.4, "floor": "concrete_dark", "light": "red", "spawn": [["brute"], 0.55, false], "f": [["#high_security_container", "C", Vector2(7.7, -0.25), 90, ["Sealed Depot Container", "high_security"]], ["#gun_safe", "N", 0.7, ["Depot Gun Safe", "gun_safe"]], ["#weapon_case", "C", Vector2(5.2, 2.4), 20, ["Weapon Case", "weapon_crate"]], ["shelf_metal", "W", 0.25], ["shelf_metal", "W", 0.75], ["ammo_pallet", "N", 0.25], ["#crate_mil", "S", 0.2, ["Military Crate", "military_crate"]], ["shelf_metal", "C", Vector2(-3.8, 0.4), 90], ["shelf_metal", "C", Vector2(-0.6, -1.6), 90], ["pallet_stack", "C", Vector2(1.8, 2.6), 15], ["ammo_pallet", "C", Vector2(-1.8, 3.4), -5], ["crate_mil", "C", Vector2(2.0, -2.8), 75]]}],
		"plant": [-36, -3, -18, 7.5, "plant", {"h": 3.4, "light": "off", "f": [["generator", "N", 0.25], ["compressor_unit", "N", 0.6], ["compressor_unit", "N", 0.85], ["transformer", "C", Vector2(-4.6, 2.2), 0], ["battery_bank", "S", 0.55], ["#tool_chest", "S", 0.85, ["Tool Chest", "tool_cabinet"]], ["pipe_section", "C", Vector2(1.0, 0.6), 0], ["electrical_box", "W", 0.15], ["water_pump", "C", Vector2(-4.2, -0.6), 90], ["cable_spool", "C", Vector2(4.6, 1.2), 20], ["barrel", "E", 0.8], ["barrel", "E", 0.9], ["chemical_tank", "W", 0.85], ["pipe_section", "C", Vector2(-2.4, -1.8), 90], ["water_filtration", "E", 0.1]]}],
		"hall": [-18, -29.25, 18, 7.5, "warehouse", {"light": "fluor", "spawn": [["runner"], 0.8, false], "f": [["rack_pallet", "C", Vector2(-11, -11), 90], ["rack_pallet", "C", Vector2(-11, -6.5), 90], ["rack_pallet", "C", Vector2(-11, -2), 90], ["rack_pallet", "C", Vector2(-11, 6.5), 90], ["rack_pallet", "C", Vector2(-4, -11), 90], ["rack_pallet", "C", Vector2(-4, -6.5), 90], ["rack_pallet", "C", Vector2(-4, 2.5), 90], ["rack_pallet", "C", Vector2(-4, 7), 90], ["rack_pallet", "C", Vector2(4, -6.5), 90], ["rack_pallet", "C", Vector2(4, -2), 90], ["rack_pallet", "C", Vector2(4, 6.5), 90], ["rack_pallet", "C", Vector2(11, -11), 90], ["rack_pallet", "C", Vector2(11, 2.5), 90], ["rack_pallet", "C", Vector2(11, 7), 90], ["forklift", "C", Vector2(1.0, 11.0), 150], ["pallet_stack", "C", Vector2(7.4, -13.4), 20], ["pallet_stack", "C", Vector2(-7.6, 2.4), -8], ["#metal_crate", "C", Vector2(4.2, 12.6), 5, ["Shipping Crate", "crate"]], ["#crate", "C", Vector2(-13.6, 12.6), 40, ["Crate", "crate"]], ["#crate", "C", Vector2(13.8, -4.6), 0, ["Crate", "crate"]], ["boxes", "N", 0.2], ["barrel", "N", 0.7], ["barrel", "N", 0.74], ["pallet_stack", "C", Vector2(-14.6, -14.8), 4], ["pallet_stack", "C", Vector2(-13.2, -14.9), 96], ["pallet", "C", Vector2(-0.4, -13.6), 25], ["boxes", "C", Vector2(0.6, -3.8), 15], ["pallet_stack", "C", Vector2(7.6, -3.0), -6], ["crate", "C", Vector2(7.8, 0.4), 55], ["shopping_cart", "C", Vector2(-7.4, -8.6), 120], ["pallet_stack", "C", Vector2(14.6, -13.2), 40], ["forklift", "C", Vector2(-14.4, 3.4), 20], ["boxes", "C", Vector2(7.2, 8.2), -30], ["barrel", "C", Vector2(15.6, 10.4), 0], ["barrel", "C", Vector2(14.9, 10.9), 0], ["pallet", "C", Vector2(1.8, 1.6), -15], ["crate", "C", Vector2(-0.8, 13.8), 10], ["pallet_stack", "C", Vector2(-7.8, 13.2), 85]]}],
		"dock": [18, -29.25, 36, 7.5, "dock", {"light": "off", "spawn": [["runner"], 0.6, false], "f": [["forklift", "C", Vector2(-3.4, -9.0), 30], ["pallet_stack", "C", Vector2(2.4, -4.4), 4], ["pallet_stack", "C", Vector2(3.8, -4.2), 95], ["pallet", "C", Vector2(-1.4, 3.0), 30], ["#metal_crate", "C", Vector2(1.4, 5.8), -15, ["Manifest Crate", "crate"]], ["#crate_mil", "W", 0.9, ["Military Crate", "military_crate"]], ["ammo_pallet", "N", 0.75], ["barrel", "S", 0.15], ["barrel", "S", 0.22], ["pallet_stack", "C", Vector2(-5.4, -14.2), 5], ["pallet_stack", "C", Vector2(-4.0, -14.3), 92], ["pallet_stack", "C", Vector2(-5.2, -12.4), -7], ["crate", "C", Vector2(4.6, -13.6), 30], ["pallet", "C", Vector2(3.2, -0.6), 70], ["pallet_stack", "C", Vector2(-5.6, 7.8), 12], ["pallet_stack", "C", Vector2(-4.2, 7.6), 100], ["boxes", "C", Vector2(3.8, 11.6), 25], ["shipping_container", "C", Vector2(-4.2, 14.2), 90], ["guard_desk", "W", 0.45], ["notice_board", "W", 0.15], ["trash_bags", "C", Vector2(5.6, -7.2), 0]]}],
		"stores": [-20, 7.5, -3, 29.25, "storage", {"h": 3.2, "light": "off", "f": [["shelf_metal", "W", 0.2], ["shelf_metal", "W", 0.45], ["shelf_metal", "W", 0.7], ["shelf_metal", "C", Vector2(-1.0, -3.4), 90], ["shelf_metal", "C", Vector2(-1.0, 1.4), 90], ["shelf_metal", "E", 0.3], ["#crate", "E", 0.75, ["Crate", "crate"]], ["pallet_stack", "C", Vector2(4.2, 6.4), 10], ["shelf_metal", "C", Vector2(3.2, -6.4), 90], ["shelf_metal", "C", Vector2(3.2, -1.6), 90], ["shelf_metal", "C", Vector2(3.2, 3.2), 90], ["shelf_metal", "C", Vector2(-4.4, 5.6), 90], ["pallet_stack", "C", Vector2(-1.2, 7.4), 20], ["crate", "C", Vector2(6.0, -7.4), 0], ["boxes", "N", 0.2], ["barrel", "S", 0.85]]}],
		"cage": [-36, 7.5, -20, 29.25, "armory", {"h": 3.2, "light": "off", "spawn": [["stalker"], 0.5, false], "f": [["#locker", "W", 0.15, ["Security Lockers", "locker"]], ["locker", "W", 0.3], ["#gun_safe", "W", 0.55, ["Gun Safe", "gun_safe"]], ["cell_bars", "C", Vector2(-1.0, -0.6), 90], ["weapon_rack", "N", 0.3], ["desk", "S", 0.6], ["cot", "W", 0.9], ["sandbags", "C", Vector2(2.4, 4.0), 90], ["shelf_metal", "C", Vector2(2.6, -6.2), 0], ["shelf_metal", "C", Vector2(-3.4, -6.2), 0], ["crate_mil", "C", Vector2(-2.8, 3.2), 12], ["crate_mil", "C", Vector2(-2.6, 4.4), -8], ["ammo_pallet", "C", Vector2(3.8, -2.4), 30], ["military_locker", "W", 0.45], ["military_locker", "W", 0.7], ["sandbags", "C", Vector2(4.6, 5.6), 80], ["chair", "C", Vector2(-3.6, 7.6), 10]]}],
		"office": [-3, 7.5, 15.2, 18, "office", {"h": 3.2, "floor": "carpet", "light": "fluor", "f": [["#desk", "N", 0.12, ["Dispatch Desk", "office_desk"]], ["chair", "C", Vector2(-6.2, -3.4), 180], ["#desk", "N", 0.86, ["Clerk's Desk", "office_desk"]], ["chair", "C", Vector2(5.8, -3.4), 160], ["copier", "W", 0.8], ["#filing_cabinet", "E", 0.15, ["Filing Cabinet", "filing_drawer"]], ["filing_cabinet", "E", 0.28], ["water_cooler", "S", 0.5], ["cubicle", "C", Vector2(-4.2, 0.4), 0], ["cubicle", "C", Vector2(-1.2, 0.4), 180], ["cubicle", "C", Vector2(2.8, 0.4), 0], ["chair", "C", Vector2(-4.0, 2.2), 15], ["chair", "C", Vector2(3.4, 2.4), -40], ["filing_cabinet", "E", 0.8], ["bookshelf", "S", 0.15], ["whiteboard", "S", 0.8], ["boxes", "C", Vector2(6.4, 2.6), 0]]}],
		"manager": [-3, 18, 6, 29.25, "exec", {"h": 3.2, "floor": "carpet_red", "light": "warm", "f": [["#desk", "C", Vector2(0, 2.4), 180, ["Manager's Desk", "office_desk"]], ["chair", "C", Vector2(0, 3.5), 180], ["bookshelf", "W", 0.5], ["#wall_safe", "S", 0.85, ["Wall Safe", "safe_valuables"]], ["sofa", "E", 0.3], ["coffee_table", "C", Vector2(1.4, -1.8), 90], ["armchair", "C", Vector2(-1.2, -2.4), 40], ["filing_cabinet", "N", 0.1], ["plant_pot", "E", 0.92], ["boxes", "C", Vector2(-2.6, 0.6), 20]]}],
		"canteen": [6, 18, 15.2, 29.25, "break", {"h": 3.2, "floor": "lino", "light": "off", "f": [["#fridge", "E", 0.15, ["Fridge", "house_kitchen"]], ["kitchen_counter", "S", 0.3], ["dining_table", "C", Vector2(-0.8, -1.2), 0], ["dining_table", "C", Vector2(-0.8, 2.0), 0], ["#vending", "E", 0.7, ["Vending Machine", "food_supply"]], ["water_cooler", "W", 0.3], ["pantry_cabinet", "S", 0.85, ["Pantry", "food_supply"]], ["dining_chair", "C", Vector2(-2.4, -1.2), 95], ["dining_chair", "C", Vector2(0.8, 2.2), -100], ["dining_chair", "C", Vector2(-0.8, 3.6), 175], ["notice_board", "N", 0.2], ["trash_bags", "C", Vector2(2.8, 4.0), 0]]}],
	},
	"doors": [["hall", "N", 0.3, "dock", 4.8], ["hall", "N", 0.86, "door"], ["dock", "E", 0.25, "dock", 4.8], ["dock", "E", 0.7, "dock", 4.8], ["dock", "S", 0.6, "door"], ["dock", "N", 0.3, "door"], ["hall", "dock", 0.22, "arch", 4.8], ["hall", "dock", 0.74, "arch", 4.8], ["hall", "cold_a", 0.55, "door"], ["hall", "vault", 0.5, "door"], ["hall", "plant", 0.35, "door"], ["cold_a", "vault", 0.15, "door"], ["plant", "W", 0.5, "door"], ["cold_a", "W", 0.8, "door"], ["hall", "office", 0.5, "door"], ["hall", "stores", 0.5, "arch", 2.6], ["stores", "cage", 0.45, "door"], ["cage", "S", 0.6, "door"], ["office", "stores", 0.3, "door"], ["office", "E", 0.5, "door"], ["office", "manager", 0.4, "door"], ["office", "canteen", 0.5, "door"], ["canteen", "S", 0.5, "door"], ["stores", "S", 0.4, "door"]],
},
}
