extends RefCounted
## Floor plans of the Eidolon buildings, in the format of
## tools/maps/everglades/specs.gd (read its header). Local metres, long axis on X,
## N = -Z. Surface buildings are placed by build.gd PLACEMENTS (centred on the
## layout rects).
##
## The substructure ("eidolon_sub") is ONE level at world y = -7. Its building node
## sits at the world origin, so its room coordinates below are WORLD x/z directly.
## Furniture offsets are relative to each room's centre and must stay inside it.
##
## Loot keys (data/items.json): key_eidolon_cache (boardroom), key_eidolon_security
## (ramp bay), key_eidolon_proto (R&D).

const BUILDINGS := {
# ================================================================== SURFACE
# ------------------------------------------------------------------ corporate HQ
# U-shaped block around a courtyard (per eidolon_hq_realistic.png): west wing full
# height, north and south wings east of the courtyard. The boardroom holds the cache
# key; offices hold evacuation-note records.
"eidolon_hq": {
	"title": "Eidolon HQ", "h": 4.2, "wall": "concrete_panel", "inner": "plaster", "floor": "carpet", "roof": "concrete",
	"roofs": [[-84, -27, -20, 27], [-20, -27, 84, -12], [-20, 12, 84, 27]],
	"sign": "EIDOLON SYSTEMS", "sign_room": "lobby", "windows": 5.0, "pilasters": 6.0,
	"story": "The executives left last. The boardroom still shows the deck of the MedTac partnership talk, with the slides deleted.",
	"rooms": {
		"lobby": [-84, -12, -20, 12, "office", {"h": 4.2, "floor": "concrete", "light": "fluor", "light_grid": 12.0, "light_gain": 2.2, "f": [["#desk", "W", 0.2, ["Reception Desk", "office_desk"]], ["chair", "W", 0.45], ["sofa", "C", Vector2(-8.0, -3.0), 90], ["sofa", "C", Vector2(-8.0, 3.0), 90], ["#vending", "N", 0.15, ["Vending Machine", "food_supply"]], ["#filing_cabinet", "N", 0.55, ["Visitor Files", "filing_drawer"]], ["bookshelf", "S", 0.2], ["notice_board", "S", 0.55], ["boxes", "C", Vector2(4.0, 6.0), 15], ["trash_bags", "C", Vector2(-14.0, 8.0), 20]]}],
		"offices_w": [-84, -27, -20, -12, "cubicles", {"light": "fluor", "light_grid": 9.0, "light_gain": 2.0, "f": [["cubicle", "C", Vector2(-24.0, -3.5), 0], ["cubicle", "C", Vector2(-18.0, -3.5), 0], ["cubicle", "C", Vector2(-12.0, -3.5), 0], ["cubicle", "C", Vector2(-24.0, 3.5), 180], ["cubicle", "C", Vector2(-18.0, 3.5), 180], ["cubicle", "C", Vector2(-12.0, 3.5), 180], ["#desk", "C", Vector2(-4.5, 0.0), 90, ["Manager's Desk", "office_desk"]], ["chair", "C", Vector2(-6.1, 0.0), 90], ["#filing_cabinet", "N", 0.3, ["HR Files", "filing_drawer"]], ["water_cooler", "S", 0.5]]}],
		"offices_e": [-20, -27, 84, -12, "cubicles", {"light": "fluor", "light_grid": 9.0, "light_gain": 2.0, "f": [["cubicle", "C", Vector2(12.0, -3.5), 0], ["cubicle", "C", Vector2(18.0, -3.5), 0], ["cubicle", "C", Vector2(24.0, -3.5), 0], ["cubicle", "C", Vector2(12.0, 3.5), 180], ["cubicle", "C", Vector2(18.0, 3.5), 180], ["cubicle", "C", Vector2(24.0, 3.5), 180], ["#desk", "C", Vector2(4.5, 0.0), -90, ["Team Lead's Desk", "office_desk"]], ["chair", "C", Vector2(6.1, 0.0), -90], ["water_cooler", "S", 0.35]]}],
		"offices_s": [-20, 12, 34, 27, "cubicles", {"light": "fluor", "light_grid": 9.0, "light_gain": 2.0, "f": [["cubicle", "C", Vector2(-16.0, 2.0), 0], ["cubicle", "C", Vector2(-8.0, 2.0), 0], ["cubicle", "C", Vector2(0.0, 2.0), 0], ["cubicle", "C", Vector2(8.0, 2.0), 0], ["cubicle", "C", Vector2(16.0, 2.0), 0], ["#desk", "C", Vector2(-8.0, -5.0), 0, ["Corner Office Desk", "office_desk"]], ["chair", "C", Vector2(-8.0, -6.4), 180], ["#filing_cabinet", "E", 0.3, ["Finance Files", "filing_drawer"]], ["notice_board", "N", 0.6]]}],
		"boardroom": [34, 12, 84, 27, "meeting", {"h": 4.2, "floor": "wood_floor", "light": "warm", "f": [["#conference_table", "C", Vector2(0.0, 0.0), 0, ["Executive Boardroom Table", "office_desk"]], ["chair", "C", Vector2(-3.0, -1.4), 90], ["chair", "C", Vector2(-3.0, 1.4), 90], ["chair", "C", Vector2(3.0, -1.4), -90], ["chair", "C", Vector2(3.0, 1.4), -90], ["#wall_safe", "N", 0.5, ["Boardroom Safe", "safe_valuables"]], ["whiteboard", "N", 0.15], ["#electronics_case", "S", 0.5, ["AV Cabinet", "electronics_case"]]]}],
	},
	"doors": [
		["lobby", "W", 0.5, "arch", 3.2], ["lobby", "offices_w", 0.5, "door"],
		["offices_w", "offices_e", 0.5, "door"], ["offices_w", "W", 0.5, "door"],
		["offices_e", "E", 0.5, "door"], ["offices_e", "S", 0.5, "door"],
		["offices_s", "N", 0.5, "door"], ["offices_s", "S", 0.5, "door"], ["offices_s", "boardroom", 0.5, "door"],
		["boardroom", "N", 0.3, "door"], ["boardroom", "S", 0.3, "door"],
	],
},
# ------------------------------------------------------------------ parking garage
"eidolon_garage": {
	"title": "Parking Garage", "h": 3.4, "wall": "concrete_panel", "inner": "", "floor": "concrete", "roof": "concrete",
	"roofs": [[-59, -29, 59, 29]],
	"sign": "PARKING", "sign_room": "deck", "windows": 0.0,
	"story": "Staff cars that never left. The stairwell down is the open pit west of the building.",
	"rooms": {
		"deck": [-59, -29, 59, 29, "dock", {"light": "fluor", "light_grid": 13.0, "light_gain": 1.6, "f": [["car_rust", "C", Vector2(-40.0, -12.0), 4], ["car_rust", "C", Vector2(-24.0, -12.0), -6], ["car_burnt", "C", Vector2(-8.0, -12.0), 2], ["car_rust", "C", Vector2(8.0, -12.0), -3], ["car_rust", "C", Vector2(24.0, -12.0), 7], ["car_rust", "C", Vector2(40.0, -12.0), -2], ["car_rust", "C", Vector2(-40.0, 8.0), -4], ["car_burnt", "C", Vector2(-16.0, 8.0), 12], ["car_rust", "C", Vector2(0.0, 8.0), 3], ["car_rust", "C", Vector2(16.0, 8.0), -8], ["car_rust", "C", Vector2(36.0, 8.0), 5], ["forklift", "C", Vector2(-52.0, -22.0), -20], ["pallet_stack", "C", Vector2(-44.0, -22.0), 10], ["#crate", "C", Vector2(-50.0, 20.0), 20, ["Garage Crate", "crate"]], ["#tool_box", "C", Vector2(46.0, 20.0), -30, ["Garage Toolbox", "tool_kit"]], ["barrel", "C", Vector2(-46.0, 22.0), 0], ["barrel", "C", Vector2(-43.0, 22.5), 0]]}],
	},
	"doors": [["deck", "S", 0.12, "dock", 4.8], ["deck", "S", 0.82, "dock", 4.8], ["deck", "N", 0.5, "dock", 4.8], ["deck", "W", 0.5, "dock", 4.8]],
},
# ------------------------------------------------------------------ R&D / prototype
"eidolon_rd": {
	"title": "R&D Prototype Hall", "h": 6.5, "wall": "metal_galv", "inner": "", "floor": "concrete", "roof": "rust",
	"roofs": [[-66, -42, 66, 42]],
	"sign": "AUTONOMOUS SYSTEMS", "sign_room": "hall", "windows": 9.0, "pilasters": 8.0,
	"story": "Destroyed platforms behind observation glass. Something got out of its pen; the pens are open.",
	"rooms": {
		"hall": [-66, -42, 10, 42, "warehouse", {"light": "fluor", "light_grid": 13.0, "light_gain": 2.4, "spawn": [["stalker"], 0.7, false], "f": [["#lab_bench", "N", 0.15, ["Test Bench", "lab_bench"]], ["#lab_bench", "N", 0.45, ["Test Bench", "lab_bench"]], ["#research_case", "N", 0.75, ["Research Case", "research_case"]], ["hydraulic_press", "C", Vector2(-28.0, -24.0), 0], ["welding_station", "C", Vector2(-24.0, 26.0), 90], ["rack_pallet", "C", Vector2(-24.0, -6.0), 0], ["rack_pallet", "C", Vector2(-24.0, 2.0), 0], ["rack_pallet", "C", Vector2(-24.0, 10.0), 0], ["forklift", "C", Vector2(-32.0, 6.0), 40], ["pallet_stack", "C", Vector2(-4.0, 28.0), 15], ["barrel", "C", Vector2(-30.0, -34.0), 0], ["cable_spool", "C", Vector2(-2.0, -34.0), 20], ["crate_mil", "C", Vector2(0.0, 36.0), 10, "Military Crate", "military_crate"]]}],
		"prototype": [10, -42, 66, -8, "lab", {"h": 4.6, "light": "fluor", "light_gain": 1.8, "spawn": [["brute"], 0.6, true], "f": [["#lab_bench", "N", 0.2, ["Prototype Bench", "lab_bench"]], ["#lab_bench", "N", 0.55, ["Prototype Bench", "lab_bench"]], ["#research_case", "E", 0.3, ["Prototype Vault", "research_case"]], ["#research_case", "E", 0.6, ["Prototype Vault", "research_case"]], ["decon_shower", "W", 0.2], ["sample_rack", "N", 0.85], ["computer_workstation", "C", Vector2(-6.0, -8.0), 180], ["#electronics_case", "C", Vector2(6.0, 6.0), 15, ["Electronics Case", "electronics_case"]], ["vehicle_chassis", "C", Vector2(-14.0, 14.0), 30]]}],
		"glass": [10, -8, 66, 8, "meeting", {"h": 3.6, "light": "fluor", "f": [["#conference_table", "C", Vector2(-8.0, 0.0), 0, ["Observation Table", "office_desk"]], ["chair", "C", Vector2(-10.2, -1.0), 90], ["chair", "C", Vector2(-10.2, 1.0), 90], ["surveillance_station", "C", Vector2(14.0, -1.0), 180], ["#filing_cabinet", "W", 0.2, ["Observation Logs", "filing_drawer"]], ["whiteboard", "S", 0.5]]}],
		"bay": [10, 8, 66, 42, "warehouse", {"light": "off", "spawn": [["runner"], 0.7, false], "f": [["#crate", "C", Vector2(-12.0, -4.0), 0, ["Supply Crate", "crate"]], ["#crate", "C", Vector2(16.0, 8.0), 30, ["Supply Crate", "crate"]], ["rack_pallet", "C", Vector2(-30.0, 14.0), 0], ["rack_pallet", "C", Vector2(-22.0, 14.0), 0], ["forklift", "C", Vector2(2.0, 14.0), -50], ["barrel", "C", Vector2(-20.0, -10.0), 0], ["pallet_stack", "C", Vector2(20.0, 8.0), 20], ["boxes", "C", Vector2(24.0, 10.0), 20]]}],
	},
	"doors": [
		["hall", "S", 0.15, "dock", 4.8], ["hall", "W", 0.5, "dock", 4.8], ["hall", "N", 0.5, "door"],
		["hall", "prototype", 0.3, "arch", 3.0], ["hall", "glass", 0.55, "door"], ["hall", "bay", 0.7, "arch", 3.4],
		["prototype", "E", 0.5, "door"], ["prototype", "glass", 0.5, "door"],
		["bay", "S", 0.3, "dock", 4.8], ["bay", "E", 0.5, "dock", 4.8],
	],
},
# ------------------------------------------------------------------ security ops / ramp bay
"eidolon_security": {
	"title": "Security Operations", "h": 4.0, "wall": "concrete_panel", "inner": "plaster", "floor": "concrete", "roof": "concrete",
	"roofs": [[-45, -19, 45, 19]],
	"sign": "SECURITY OPERATIONS", "sign_room": "ops", "windows": 6.0,
	"story": "The lockdown ran from this room. The recordings are still on the rack.",
	"rooms": {
		"ops": [-45, -19, 5, 19, "office", {"light": "fluor", "light_grid": 10.0, "light_gain": 2.0, "spawn": [["scavenger"], 0.7, false, "eidolon_ramp"], "f": [["surveillance_station", "N", 0.3], ["surveillance_station", "N", 0.55], ["control_console", "N", 0.8], ["#desk", "C", Vector2(-10.0, 2.0), 90, ["Security Desk", "office_desk"]], ["chair", "C", Vector2(-11.6, 2.0), 90], ["#gun_safe", "S", 0.15, ["Security Safe", "gun_safe"]], ["#weapon_case", "S", 0.45, ["Security Case", "weapon_crate"]], ["#filing_cabinet", "S", 0.8, ["Lockdown Records", "filing_drawer"]], ["#wall_safe", "W", 0.5, ["Key Cabinet", "safe_valuables"]], ["field_radio", "C", Vector2(-2.0, -8.0), 0]]}],
		"bay": [5, -19, 45, 19, "dock", {"light": "off", "f": [["military_truck", "C", Vector2(12.0, -8.0), 90], ["#crate_mil", "C", Vector2(-8.0, 10.0), 10, ["Security Crate", "military_crate"]], ["forklift", "C", Vector2(8.0, 8.0), 0], ["pallet_stack", "C", Vector2(14.0, 10.0), 0], ["pallet_stack", "C", Vector2(-16.0, -8.0), 20], ["boxes", "C", Vector2(16.0, -12.0), 15]]}],
	},
	"doors": [["ops", "W", 0.5, "door"], ["ops", "S", 0.3, "door"], ["ops", "bay", 0.5, "arch", 3.0], ["bay", "E", 0.4, "dock", 4.8], ["bay", "N", 0.5, "dock", 4.8]],
},

# ================================================================== UNDERGROUND (one level, y = -7)
# Rooms in WORLD x/z (the building node sits at the origin, y = -7). Connected rooms
# share exact wall lines. Circulation from the plan: garage pit -> shaft tunnel ->
# stair entry -> stair run -> bottom lane; north service run cooling -> stair entry;
# east run down the east side with the AI core E door; AI core W/E/wide-S entrances;
# bottom lane along the south; depot (SW) at the ramp tunnel mouth; cooling NW;
# crawlway + west lane + nook on the west.
"eidolon_sub": {
	"title": "Eidolon Substructure", "h": 4.0, "wall": "concrete_panel", "inner": "", "floor": "concrete_dark", "roof": "concrete",
	"roofs": [[25, 50, 350, 270]],
	"windows": 0.0,
	"story": "One level under the campus. Power radiates from the live AI core: dark and flooded in the west, flickering on the east ring.",
	"rooms": {
		# ---- the live heart (plan: huge AI centre / server room / data library)
		"ai_core": [150, 130, 290, 170, "server", {"h": 6.0, "floor": "concrete", "light": "fluor", "light_grid": 11.0, "light_gain": 2.6, "spawn": [["stalker"], 0.7, false, "eidolon_core"], "f": [["server_rack", "C", Vector2(-45.0, -12.0), 0], ["server_rack", "C", Vector2(-39.0, -12.0), 0], ["server_rack", "C", Vector2(-33.0, -12.0), 0], ["server_rack", "C", Vector2(-27.0, -12.0), 0], ["server_rack", "C", Vector2(-21.0, -12.0), 0], ["server_rack", "C", Vector2(-45.0, -4.0), 0], ["server_rack", "C", Vector2(-33.0, -4.0), 0], ["server_rack", "C", Vector2(-21.0, -4.0), 0], ["server_rack", "C", Vector2(25.0, -12.0), 0], ["server_rack", "C", Vector2(31.0, -12.0), 0], ["server_rack", "C", Vector2(37.0, -12.0), 0], ["server_rack", "C", Vector2(25.0, -4.0), 0], ["server_rack", "C", Vector2(37.0, -4.0), 0], ["#server_rack", "C", Vector2(55.0, 10.0), 0, ["Core Rack", "server_rack"]], ["#research_case", "C", Vector2(62.0, 12.0), -90, ["Core Archive", "research_case"]], ["#electronics_case", "C", Vector2(62.0, 6.0), -90, ["Core Electronics", "electronics_case"]], ["computer_workstation", "C", Vector2(10.0, 12.0), 180], ["control_console", "C", Vector2(16.0, 12.0), 180]]}],
		# ---- north-west: cooling (flickering; steam vents, fans, hacking terminal)
		"cooling": [60, 55, 180, 100, "plant", {"h": 4.5, "light": "fluor", "light_grid": 10.0, "light_gain": 1.2, "spawn": [["runner"], 0.6, false], "f": [["generator", "C", Vector2(-50.0, -15.0), 0], ["generator", "C", Vector2(-42.0, -15.0), 0], ["transformer", "C", Vector2(-25.0, -18.0), 0], ["compressor_unit", "C", Vector2(-10.0, -15.0), 0], ["compressor_unit", "C", Vector2(-2.0, -15.0), 0], ["industrial_fan", "C", Vector2(-40.0, 0.0), 0], ["industrial_fan", "C", Vector2(-15.0, 0.0), 0], ["ventilation_duct", "C", Vector2(-25.0, -8.0), 0], ["pipe_section", "C", Vector2(-55.0, 10.0), 90], ["pipe_section", "C", Vector2(-49.0, 10.0), 90], ["pressure_vessel", "C", Vector2(5.0, 10.0), 0], ["valve_assembly", "C", Vector2(15.0, 12.0), 0], ["water_filtration", "C", Vector2(-50.0, 15.0), 0], ["#electronics_case", "C", Vector2(35.0, 15.0), 0, ["Cooling Spares", "electronics_case"]], ["#terminal", "C", Vector2(30.0, -18.0), 180, ["Cooling Control", "server_rack"]]]}],
		# ---- west: dark/flooded depot, ramp tunnel mouth at its south wall
		"depot": [30, 200, 120, 265, "dock", {"light": "off", "spawn": [["brute"], 0.7, true, "eidolon_nest"], "f": [["rack_pallet", "C", Vector2(-38.0, -12.0), 0], ["rack_pallet", "C", Vector2(-30.0, -12.0), 0], ["pallet_stack", "C", Vector2(-25.0, -5.0), 15], ["pallet_stack", "C", Vector2(-23.0, -3.0), 75], ["forklift", "C", Vector2(-35.0, 15.0), -30], ["#crate", "C", Vector2(-5.0, -20.0), 0, ["Depot Crate", "crate"]], ["#high_security_container", "C", Vector2(-35.0, 25.0), 0, ["Depot Sealed Crate", "high_security"]], ["barrel", "C", Vector2(0.0, 25.0), 0], ["barrel", "C", Vector2(3.0, 25.5), 0], ["boxes", "C", Vector2(-20.0, 28.0), 20], ["vehicle_chassis", "C", Vector2(-35.0, -25.0), 80]]}],
		# ---- west lanes: cooling down to the crawlway, nook dead-end off the lane
		"west_lane": [60, 100, 90, 200, "hall", {"light": "off", "f": [["#supply_stash", "W", 0.5, ["Dead-drop Cache", "survivor_stash"]], ["pallet_stack", "C", Vector2(8.0, 40.0), 20]]}],
		"crawlway": [90, 150, 150, 155, "hall", {"light": "off", "h": 1.8, "f": []}],
		"nook": [40, 155, 60, 175, "storage", {"light": "off", "f": [["#crate", "C", Vector2(0.0, 0.0), 10, ["Forgotten Crate", "crate"]], ["#duffel_bag", "C", Vector2(2.0, 1.0), -30, ["Left Duffel", "quick_bag"]]]}],
		# ---- open ground before the core's wide south entrance, with the lift
		"south_hall": [180, 170, 260, 215, "hall", {"light": "off", "f": [["jersey", "C", Vector2(-20.0, 0.0), 90], ["jersey", "C", Vector2(20.0, 2.0), 90], ["boxes", "C", Vector2(0.0, -10.0), 10]]}],
		# ---- south: the bottom lane (~240 m straight) and its rooms
		"bottom_lane": [120, 215, 330, 225, "hall", {"light": "off", "f": [["jersey", "C", Vector2(-30.0, 0.0), 90], ["jersey", "C", Vector2(-30.0, 3.0), 90], ["jersey", "C", Vector2(30.0, -1.0), 90], ["jersey", "C", Vector2(30.0, 2.0), 90], ["jersey", "C", Vector2(90.0, 0.0), 90], ["jersey", "C", Vector2(90.0, 3.0), 90], ["boxes", "C", Vector2(0.0, -1.0), 10], ["pallet_stack", "C", Vector2(60.0, -2.0), 30]]}],
		"security_room": [150, 225, 200, 250, "armory", {"light": "red", "spawn": [["scavenger"], 0.6, true], "f": [["#locker", "N", 0.15, ["Weapon Lockers", "locker"]], ["#locker", "N", 0.35, ["Weapon Lockers", "locker"]], ["#gun_safe", "N", 0.6, ["Security Safe", "gun_safe"]], ["weapon_rack", "N", 0.85], ["#crate_mil", "C", Vector2(0.0, 6.0), 0, ["Ammo Crate", "military_crate"]], ["ammo_pallet", "C", Vector2(6.0, 8.0), 20], ["#weapon_case", "S", 0.3, ["Sidearm Case", "weapon_crate"]]]}],
		"cache": [200, 225, 230, 250, "storage", {"light": "off", "f": [["#high_security_container", "C", Vector2(0.0, 0.0), 0, ["Security Cache", "high_security"]], ["#wall_safe", "N", 0.5, ["Cache Safe", "safe_valuables"]], ["#weapon_case", "C", Vector2(-4.0, 2.0), 20, ["Cache Case", "weapon_crate"]], ["#supply_stash", "E", 0.4, ["Buried Allotment", "survivor_stash"]]]}],
		# ---- east: flickering ring (garage pit -> shaft tunnel -> stair entry -> stair
		# run -> bottom lane; north service run cooling -> stair entry)
		"east_run": [290, 100, 310, 215, "hall", {"light": "fluor", "light_grid": 14.0, "light_gain": 1.0, "f": [["electrical_box", "C", Vector2(0.0, -40.0), 90], ["pipe_section", "C", Vector2(0.0, 30.0), 0], ["boxes", "C", Vector2(0.0, 45.0), 10]]}],
		"stair_run": [310, 100, 330, 215, "hall", {"light": "fluor", "light_gain": 1.0, "f": [["#crate", "C", Vector2(0.0, 45.0), 15, ["Stair Landing Crate", "crate"]]]}],
		"stair_entry": [310, 85, 330, 100, "hall", {"light": "fluor", "f": []}],
		"shaft_tunnel": [330, 85, 350, 100, "hall", {"light": "off", "f": []}],
		"north_run": [180, 60, 330, 85, "hall", {"light": "fluor", "light_grid": 16.0, "light_gain": 1.0, "f": [["pipe_section", "C", Vector2(-40.0, 0.0), 0], ["electrical_box", "C", Vector2(20.0, 0.0), 90]]}],
		# ---- the solid block, carved: locked prototype testing room (key off the lane)
		"proto_room": [235, 225, 310, 250, "lab", {"h": 4.0, "light": "fluor", "light_gain": 1.6, "spawn": [["brute"], 0.7, true, "eidolon_proto"], "f": [["#lab_bench", "N", 0.2, ["Test Bench", "lab_bench"]], ["#lab_bench", "N", 0.5, ["Test Bench", "lab_bench"]], ["#research_case", "E", 0.25, ["Prototype Archive", "research_case"]], ["#research_case", "E", 0.5, ["Prototype Archive", "research_case"]], ["surgical_table", "C", Vector2(-20.0, 6.0), 90], ["#electronics_case", "C", Vector2(10.0, 6.0), 0, ["Prototype Parts", "electronics_case"]], ["vehicle_chassis", "C", Vector2(-30.0, 6.0), 15]]}],
	},
	"doors": [
		# AI core: exactly three entrances — W, E, wide S
		["ai_core", "W", 0.5, "arch", 3.0], ["east_run", "ai_core", 0.5, "door"], ["ai_core", "south_hall", 0.5, "arch", 6.0],
		# cooling: south door down the west lane, east door to the north service run
		["cooling", "S", 0.3, "door"], ["cooling", "north_run", 0.5, "door"],
		# west lane: cooling -> lane -> crawlway -> AI core W approach; nook off the lane
		["west_lane", "cooling", 0.5, "arch", 2.4], ["west_lane", "crawlway", 0.5, "gap", 1.2],
		["crawlway", "ai_core", 0.2, "gap", 1.2], ["west_lane", "nook", 0.5, "door"],
		# depot: east door to the bottom lane, south door = the ramp tunnel mouth
		["depot", "bottom_lane", 0.2, "arch", 3.4], ["depot", "S", 0.3, "arch", 4.5],
		# bottom lane: west end at the depot, east end at the stair run / east run
		["bottom_lane", "stair_run", 0.8, "arch", 3.0], ["bottom_lane", "east_run", 0.2, "arch", 3.0],
		["security_room", "bottom_lane", 0.45, "door", 1.55, "key_eidolon_security"],
		# the cache: single exit off the bottom lane, boardroom key
		["cache", "bottom_lane", 0.5, "door", 1.55, "key_eidolon_cache"],
		# garage shaft: stair entry -> tunnel -> the open pit east of it
		["stair_entry", "shaft_tunnel", 0.5, "arch", 2.4], ["shaft_tunnel", "E", 0.5, "arch", 2.4],
		# north service run joins the stair entry (east ring loop)
		["north_run", "stair_entry", 0.8, "arch", 2.4],
		# prototype room: keyed door off the bottom lane (the plan's second access from
		# the stair run has no shared wall in this greybox; documented deviation)
		["proto_room", "bottom_lane", 0.35, "door", 1.55, "key_eidolon_proto"],
	],
},
}
