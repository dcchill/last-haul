extends RefCounted
## Floor plans of the Shipping Terminal's three enterable buildings, in the format of
## tools/maps/everglades/specs.gd (read its header). Local metres, long axis on X,
## N = -Z. Each building is placed on the map by BUILDINGS in layout.gd.
##
## Racks and stacks are laid out by the helpers below rather than typed out.

## Double and single rows of pallet racking. `rows` are z offsets from the room centre, the
## racks run along X from x0 to x1 and every `every`th rack is left out as a cross aisle.
static func racks(rows: Array, x0: float, x1: float, every := 6, step := 3.05, phase := 0) -> Array:
	var out: Array = []
	var n := int((x1 - x0) / step)
	for z: float in rows:
		for i in n:
			if (i + phase) % every == every - 1:
				continue
			out.append(["rack_pallet", "C", Vector2(x0 + (i + 0.5) * step, z), 0])
	return out

## Pallet stacks, crates and barrels scattered on the floor from a seeded pattern.
static func clutter(seed_: int, count: int, area: Rect2, kinds: Array) -> Array:
	var r := RandomNumberGenerator.new()
	r.seed = seed_
	var out: Array = []
	for i in count:
		var k: String = kinds[r.randi() % kinds.size()]
		out.append([k, "C", Vector2(r.randf_range(area.position.x, area.end.x), r.randf_range(area.position.y, area.end.y)), r.randf_range(-180.0, 180.0)])
	return out

const BUILDINGS := {
# ------------------------------------------------------------------ warehouse A
"warehouse_a": {
	"title": "Customs Warehouse A", "h": 7.0, "wall": "concrete_panel", "inner": "", "floor": "concrete", "roof": "metal_galv",
	"roofs": [[-59, -16, 59, 16]],
	"sign": "BONDED WAREHOUSE A", "sign_room": "dock", "windows": 7.0, "pilasters": 6.0,
	"story": "Seized freight waiting on paperwork that never cleared. The racking is still full; the cage at the east end was emptied first.",
	"rooms": {
		"hall": [-59, -16, 25, 9, "warehouse", {"light": "fluor", "light_grid": 13.0, "light_gain": 3.4, "spawn": [["drifter"], 0.8, false], "f": [] }],
		"dock": [-59, 9, 25, 16, "dock", {"h": 7.0, "light": "warm", "light_grid": 17.0, "light_gain": 2.6, "spawn": [["stalker"], 0.5, false], "f": [["forklift", "C", Vector2(-30, -0.8), 20], ["forklift", "C", Vector2(18, 0.6), 160], ["pallet_stack", "C", Vector2(-12, 1.9), 10], ["pallet_stack", "C", Vector2(-10.5, 1.8), 95], ["pallet", "C", Vector2(4, -1.8), 30], ["#metal_crate", "C", Vector2(-4, 2.0), 0, ["Dock Crate", "crate"]], ["pallet_stack", "C", Vector2(28, 1.9), 40], ["boxes", "C", Vector2(33, -2.0), 20]]}],
		"cage": [25, -16, 59, -2, "storage", {"h": 7.0, "floor": "concrete_dark", "light": "red", "spawn": [["brute"], 0.5, false], "f": [["#high_security_container", "C", Vector2(10, 0), 90, ["Bonded Container", "high_security"]], ["#gun_safe", "N", 0.2, ["Customs Safe", "gun_safe"]], ["#crate_mil", "S", 0.8, ["Seized Military Crate", "military_crate"]], ["#weapon_case", "C", Vector2(-8, 3.0), 30, ["Seized Weapon Case", "weapon_crate"]], ["shelf_metal", "N", 0.55], ["shelf_metal", "N", 0.85], ["shelf_metal", "W", 0.5], ["pallet_stack", "C", Vector2(-3, -3.4), 10], ["crate_mil", "C", Vector2(-10, -3.4), 70], ["ammo_pallet", "C", Vector2(4, 4.4), 15]]}],
		"office": [25, -2, 42, 16, "office", {"h": 3.4, "floor": "carpet", "light": "fluor", "f": [["#desk", "N", 0.2, ["Inspector's Desk", "office_desk"]], ["chair", "C", Vector2(-3.4, -5.6), 180], ["#desk", "N", 0.75, ["Clerk's Desk", "office_desk"]], ["chair", "C", Vector2(3.2, -5.6), 160], ["#filing_cabinet", "E", 0.2, ["Manifest Cabinet", "filing_drawer"]], ["filing_cabinet", "E", 0.35], ["bookshelf", "W", 0.3], ["water_cooler", "S", 0.15], ["cubicle", "C", Vector2(-3.4, 1.4), 0], ["cubicle", "C", Vector2(1.0, 1.4), 180], ["notice_board", "S", 0.7], ["boxes", "C", Vector2(5.0, 5.8), 10]]}],
		"break": [42, -2, 59, 16, "break", {"h": 3.4, "floor": "lino", "light": "off", "f": [["#fridge", "E", 0.15, ["Fridge", "house_kitchen"]], ["kitchen_counter", "N", 0.35], ["dining_table", "C", Vector2(-1.0, 1.0), 0], ["dining_table", "C", Vector2(-1.0, 4.4), 0], ["dining_chair", "C", Vector2(-2.6, 1.0), 95], ["dining_chair", "C", Vector2(0.6, 4.6), -100], ["#vending", "E", 0.7, ["Vending Machine", "food_supply"]], ["water_cooler", "W", 0.3], ["trash_bags", "C", Vector2(2.4, -3.8), 20], ["notice_board", "S", 0.2]]}],
	},
	"doors": [["dock", "S", 0.1, "dock", 4.8], ["dock", "S", 0.3, "dock", 4.8], ["dock", "S", 0.52, "dock", 4.8], ["dock", "S", 0.8, "door"],
		["hall", "N", 0.12, "dock", 4.8], ["hall", "N", 0.4, "door"], ["hall", "N", 0.7, "dock", 4.8],
		["hall", "dock", 0.1, "arch", 4.8], ["hall", "dock", 0.32, "arch", 4.8], ["hall", "dock", 0.55, "arch", 4.8], ["hall", "dock", 0.85, "arch", 4.8],
		["hall", "cage", 0.5, "door"], ["hall", "office", 0.5, "door"], ["dock", "office", 0.5, "door"],
		["cage", "E", 0.5, "door"], ["office", "break", 0.5, "door"], ["break", "E", 0.5, "door"], ["office", "S", 0.5, "door"]],
},
# ------------------------------------------------------------------ warehouse B
"warehouse_b": {
	"title": "Freight Station B", "h": 6.6, "wall": "metal_galv", "inner": "", "floor": "concrete", "roof": "rust",
	"roofs": [[-43, -17.5, 43, 17.5]],
	"sign": "FREIGHT STATION B", "sign_room": "dock", "windows": 8.0, "pilasters": 7.0,
	"story": "Trucks backed in here to be unloaded by hand once the cranes stopped. The last shift left in the middle of a pallet.",
	"rooms": {
		"hall": [-43, -17.5, 15, 4, "warehouse", {"light": "fluor", "light_grid": 13.0, "light_gain": 3.4, "spawn": [["drifter"], 0.7, false], "f": []}],
		"dock": [-43, 4, 15, 17.5, "dock", {"light": "warm", "light_grid": 17.0, "light_gain": 2.6, "spawn": [["drifter"], 0.6, false], "f": [["forklift", "C", Vector2(-20, 1.5), -40], ["utility_trailer", "C", Vector2(-4, 3.0), 90], ["conveyor_section", "C", Vector2(6, -3.0), 0], ["conveyor_section", "C", Vector2(9.2, -3.0), 0], ["pallet_stack", "C", Vector2(-12, -3.4), 10], ["pallet_stack", "C", Vector2(-10.6, -3.5), 80], ["#crate", "C", Vector2(18, 2.8), 25, ["Freight Crate", "crate"]], ["pallet", "C", Vector2(22, -2.0), 0], ["boxes", "C", Vector2(24, 3.2), 50]]}],
		"cold": [15, -17.5, 43, -4, "storage", {"h": 3.6, "floor": "concrete_dark", "light": "off", "f": [["#food_cooler", "N", 0.2, ["Cold Locker", "food_supply"]], ["food_cooler", "N", 0.4], ["shelf_metal", "N", 0.7], ["shelf_metal", "N", 0.9], ["#food_box", "C", Vector2(0, 0.5), 20, ["Ration Box", "food_supply"]], ["pallet_stack", "C", Vector2(-6, 1.6), 5], ["boxes", "E", 0.5], ["barrel", "S", 0.15], ["shelf_metal", "C", Vector2(5, -2.0), 90]]}],
		"plant": [15, -4, 29, 8, "plant", {"h": 3.6, "light": "off", "f": [["generator", "N", 0.3], ["compressor_unit", "N", 0.7], ["transformer", "C", Vector2(0, 1.4), 0], ["battery_bank", "S", 0.4], ["#tool_chest", "S", 0.8, ["Tool Chest", "tool_cabinet"]], ["electrical_box", "W", 0.2], ["barrel", "E", 0.8], ["cable_spool", "C", Vector2(3.6, -1.4), 30]]}],
		"workshop": [29, -4, 43, 8, "workshop", {"h": 3.6, "light": "fluor", "f": [["workbench", "N", 0.25], ["workbench", "N", 0.6], ["#tool_chest", "N", 0.9, ["Tool Chest", "tool_cabinet"]], ["tool_trolley", "C", Vector2(-2.0, 0.6), 20], ["welding_station", "C", Vector2(3.2, 1.6), 0], ["industrial_lathe", "E", 0.55], ["drill_press", "S", 0.3], ["barrel", "S", 0.8], ["shelf_metal", "W", 0.25]]}],
		"stores": [15, 8, 43, 17.5, "supply", {"h": 3.6, "light": "off", "spawn": [["stalker"], 0.5, true], "f": [["shelf_metal", "S", 0.15], ["shelf_metal", "S", 0.4], ["shelf_metal", "S", 0.65], ["#crate", "N", 0.2, ["Supply Crate", "crate"]], ["#boxes", "N", 0.55, ["Stock Boxes", "scrap_bin"]], ["pallet_stack", "C", Vector2(-4, 0.0), 12], ["pallet_stack", "C", Vector2(5, 0.4), -60], ["barrel", "N", 0.9], ["shelf_metal", "C", Vector2(0, -1.0), 90]]}],
	},
	"doors": [["dock", "S", 0.12, "dock", 4.8], ["dock", "S", 0.32, "dock", 4.8], ["dock", "S", 0.52, "dock", 4.8], ["dock", "S", 0.72, "door"],
		["hall", "N", 0.2, "dock", 4.8], ["hall", "N", 0.6, "door"], ["hall", "W", 0.5, "dock", 4.8],
		["hall", "dock", 0.15, "arch", 4.8], ["hall", "dock", 0.4, "arch", 4.8], ["hall", "dock", 0.7, "arch", 4.8],
		["hall", "cold", 0.5, "door"], ["hall", "plant", 0.5, "door"], ["dock", "plant", 0.4, "door"], ["plant", "workshop", 0.5, "door"],
		["dock", "stores", 0.6, "arch", 2.8], ["stores", "workshop", 0.5, "door"], ["workshop", "E", 0.5, "door"], ["stores", "E", 0.5, "door"], ["cold", "N", 0.5, "door"]],
},
# ------------------------------------------------------------------ the Collector's compound
# Three sheds inside the container wall (see build.gd _compound). Plated in rusted
# container steel; each is placed by BASE_BUILDINGS in layout.gd.
"collector_lair": {
	"title": "The Collector's Lair", "h": 3.0, "wall": "rust", "inner": "plywood", "floor": "concrete_dark", "roof": "rust",
	"roofs": [[-10, -4.5, 10, 4.5]],
	"sign": "EVERYTHING HAS A PRICE", "sign_room": "office", "windows": 6.0,
	"story": "Where the Collector counts what the port gave him. The armory behind it has a lock he hasn't lost the key to.",
	"rooms": {
		"office": [-10, -4.5, 0, 4.5, "office", {"floor": "wood_floor", "light": "warm", "spawn": [["collector"], 1.0, true, "terminal_collector"], "f": [["#desk", "C", Vector2(0.4, -1.2), 180, ["The Collector's Desk", "office_desk"]], ["chair", "C", Vector2(0.4, -2.3), 0], ["#wall_safe", "N", 0.2, ["Ledger Safe", "safe_valuables"]], ["#filing_cabinet", "W", 0.3, ["Ledgers", "filing_drawer"]], ["field_radio", "E", 0.8], ["bookshelf", "W", 0.75], ["sofa", "S", 0.3], ["boxes", "C", Vector2(-3.4, 2.6), 20], ["notice_board", "S", 0.8]]}],
		"armory": [0, -4.5, 7, 4.5, "armory", {"light": "red", "spawn": [["scavenger"], 1.0, false, "terminal_collector"], "f": [["#locker", "N", 0.15, ["Armoury Lockers", "locker"]], ["locker", "N", 0.3], ["#gun_safe", "N", 0.5, ["Armoury Safe", "gun_safe"]], ["weapon_rack", "N", 0.75], ["#weapon_case", "C", Vector2(0.4, 0.4), 30, ["Weapon Case", "weapon_crate"]], ["#crate_mil", "S", 0.3, ["Military Crate", "military_crate"]], ["crate_mil", "S", 0.5], ["ammo_pallet", "S", 0.8]]}],
		"stash": [7, -4.5, 10, 4.5, "storage", {"light": "off", "f": [["#high_security_container", "C", Vector2(0, 0), 0, ["The Collector's Stash", "high_security"]], ["#supply_stash", "E", 0.25, ["Hidden Stash", "survivor_stash"]]]}],
	},
	"doors": [["office", "S", 0.3, "door"], ["office", "N", 0.65, "gap", 2.2], ["office", "armory", 0.5, "door", 1.55, "key_collector_armory"], ["armory", "S", 0.5, "door", 1.55, "key_collector_armory"], ["armory", "stash", 0.5, "door"]],
},
"collector_barracks": {
	"title": "Crew Barracks", "h": 3.0, "wall": "metal_olive", "inner": "plywood", "floor": "wood_floor", "roof": "rust",
	"roofs": [[-11, -3.5, 11, 3.5]],
	"windows": 6.0,
	"story": "The crew sleeps in shifts. Somebody is always awake.",
	"rooms": {
		"dorm_w": [-11, -3.5, 0, 3.5, "dorm", {"light": "off", "spawn": [["scavenger"], 0.9, true, "terminal_barracks"], "f": [["cot", "N", 0.15], ["cot", "N", 0.4], ["cot", "N", 0.65], ["bed_single", "S", 0.2], ["#locker", "W", 0.5, ["Crew Lockers", "locker"]], ["locker", "S", 0.8], ["#duffel_bag", "C", Vector2(1.2, 0.4), 40, ["Duffel Bag", "quick_bag"]]]}],
		"dorm_e": [0, -3.5, 11, 3.5, "dorm", {"light": "warm", "spawn": [["scavenger"], 0.8, true, "terminal_barracks"], "f": [["cot", "N", 0.1], ["cot", "N", 0.3], ["bed_single", "N", 0.55], ["bed_single", "S", 0.15], ["#locker", "E", 0.5, ["Crew Lockers", "locker"]], ["locker", "S", 0.6], ["mattress", "C", Vector2(0.6, 0.6), 12], ["boxes", "S", 0.85]]}],
	},
	"doors": [["dorm_w", "N", 0.5, "door"], ["dorm_w", "S", 0.5, "door"], ["dorm_e", "S", 0.6, "door"], ["dorm_w", "dorm_e", 0.5, "door"], ["dorm_e", "N", 0.7, "gap", 2.0]],
},
"collector_shop": {
	"title": "Mess and Workshop", "h": 3.0, "wall": "metal_grey", "inner": "plywood", "floor": "concrete", "roof": "rust",
	"roofs": [[-8, -4, 8, 4]],
	"windows": 5.0,
	"story": "Hot food and hot welds. The crew eats well and fixes everything it takes.",
	"rooms": {
		"mess": [-8, -4, 0, 4, "break", {"floor": "lino", "light": "warm", "spawn": [["scavenger"], 0.8, true, "terminal_shop"], "f": [["#fridge", "W", 0.15, ["Fridge", "house_kitchen"]], ["#kitchen_counter", "N", 0.45, ["Mess Counter", "food_supply"]], ["stove", "N", 0.85], ["dining_table", "C", Vector2(0.6, 0.6), 0], ["dining_chair", "C", Vector2(-1.0, 0.6), 90], ["dining_chair", "C", Vector2(2.2, 0.6), -90], ["#pantry_cabinet", "S", 0.6, ["Pantry", "food_supply"]]]}],
		"workshop": [0, -4, 8, 4, "workshop", {"light": "fluor", "spawn": [["scavenger"], 0.8, true, "terminal_shop"], "f": [["workbench", "N", 0.3], ["scavenger_workbench", "N", 0.75], ["#tool_chest", "E", 0.3, ["Tool Chest", "tool_cabinet"]], ["tool_trolley", "C", Vector2(-1.4, 1.0), 20], ["generator", "E", 0.8], ["welding_station", "S", 0.3], ["barrel", "S", 0.7]]}],
	},
	"doors": [["mess", "S", 0.5, "door"], ["workshop", "S", 0.6, "door"], ["mess", "workshop", 0.5, "door"], ["workshop", "E", 0.5, "dock", 3.0], ["mess", "N", 0.5, "door"]],
},
}

## Fills the racking and floor clutter that is generated rather than typed out.
static func finish(key: String, spec: Dictionary) -> Dictionary:
	if key == "warehouse_a":
		# hall is x -59..25, z -16..9: centre (-17, -3.5)
		var hall: Array = spec.rooms.hall[5].f
		hall.append_array(racks([-9.9, -4.5, -3.3, 3.4, 4.6], -40, 40))
		hall.append_array(clutter(11, 26, Rect2(-40, -11.4, 80, 21.6), ["pallet_stack", "pallet_stack", "pallet", "crate", "boxes", "barrel"]))
		hall.append_array([["#crate", "C", Vector2(-20, 7.2), 20, ["Freight Crate", "crate"]], ["#metal_crate", "C", Vector2(5, 7.4), 0, ["Cargo Crate", "crate"]], ["#boxes", "C", Vector2(28, 7.2), 30, ["Boxes", "scrap_bin"]], ["#crate_mil", "C", Vector2(-34, 3.2), 10, ["Seized Crate", "military_crate"]], ["#electronics_case", "C", Vector2(12, -2.0), 40, ["Electronics Case", "electronics_case"]], ["#food_box", "C", Vector2(-8, 2.0), 20, ["Ration Box", "food_supply"]]])
	elif key == "warehouse_b":
		# hall is x -43..15, z -17.5..4: centre (-14, -6.75)
		var hall: Array = spec.rooms.hall[5].f
		hall.append_array(racks([-9.2, -4.4, -3.2, 3.2, 4.4], -26, 26, 5, 3.05, 2))
		hall.append_array(clutter(23, 18, Rect2(-26, -10.0, 52, 19.0), ["pallet_stack", "pallet", "crate", "boxes", "barrel"]))
		hall.append_array([["#crate", "C", Vector2(-18, 7.6), 20, ["Freight Crate", "crate"]], ["#metal_crate", "C", Vector2(8, 7.4), 0, ["Cargo Crate", "crate"]], ["#boxes", "C", Vector2(20, 7.2), 30, ["Boxes", "scrap_bin"]], ["#crate", "C", Vector2(-4, -1.2), 20, ["Pallet Crate", "crate"]]])
	return spec
