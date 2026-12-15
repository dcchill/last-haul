extends RefCounted
## Phase 6 data: why the campus is worth entering and what it costs. Search points over the
## furniture and belongings already drawn, infected spawns, and contaminated air. Keyed by
## building and storey like story.gd; "grounds" is in world space.
##
## The best loot sits in the contaminated rooms or deep inside. No search box may cover a
## record (test_eden casts the interaction ray at both).

## [x, z, size x, size z, base above the floor, height, label, loot table, locked].
const SEARCH := {
	"hq": [
		# atrium: what evacuees put down
		[9.2, 13.9, 1.2, 1.2, 0.0, 0.7, "Left Luggage", "quick_bag"],
		[12.4, 11.3, 0.7, 0.7, 0.0, 0.7, "Suitcase", "quick_bag"],
		[16.2, 12.4, 1.2, 1.2, 0.0, 0.7, "Left Luggage", "quick_bag"],
		# laboratories
		[-29.0, -10.0, 1.2, 5.0, 0.0, 0.95, "Potting Bench", "tool_kit"],
		[-31.3, -5.0, 0.6, 4.0, 0.0, 2.1, "Herbarium Cabinet", "filing_drawer"],
		[-18.0, -14.4, 4.0, 0.7, 0.0, 0.95, "Preparation Bench", "lab_bench"],
		[-8.4, -10.0, 1.2, 4.6, 0.0, 0.95, "Water Lab Bench", "lab_bench"],
		[-14.4, -5.4, 0.6, 3.0, 0.0, 1.9, "Reagent Fridge", "medical_case"],
		[-4.3, -5.0, 0.8, 2.4, 0.0, 1.9, "Sample Fridge", "lab_bench"],
		[-2.0, -10.5, 4.0, 1.2, 0.0, 0.95, "Instrument Bench", "electronics_case"],
		# cold store: the campus's best research stock, in its worst air
		[-17.4, -3.8, 0.7, 2.6, 0.0, 2.2, "Specimen Freezer", "research_case"],
		[-20.3, -4.2, 0.7, 3.8, 0.0, 2.2, "Specimen Shelves", "research_case"],
		# service side
		[-28.0, -0.9, 1.4, 0.7, 0.0, 1.0, "Service Cart", "tool_kit"],
		[-25.0, 14.2, 4.0, 0.9, 0.0, 0.95, "Tool Bench", "tool_cabinet"],
		[-22.0, 12.0, 0.7, 4.0, 0.0, 2.2, "Parts Shelving", "tool_cabinet"],
		[-9.4, 8.0, 0.7, 8.0, 0.0, 2.2, "Field Equipment Shelving", "electronics_case"],
		[-6.6, 9.5, 0.7, 6.0, 0.0, 2.2, "Instrument Cases", "electronics_case", true],
		[-6.0, 14.2, 3.0, 0.8, 0.0, 1.2, "Field Kit Crates", "crate"],
		[-1.0, 5.25, 0.9, 2.4, 0.0, 2.0, "Staff Lockers", "locker"],
		[-1.0, 7.75, 0.9, 2.4, 0.0, 2.0, "Staff Lockers", "locker"],
		[2.5, 9.0, 0.9, 6.0, 0.0, 2.0, "Field Team Lockers", "locker"],
		# public side and ward
		[24.0, 13.8, 3.0, 1.0, 0.0, 1.05, "Security Desk", "office_desk"],
		[28.4, 8.0, 0.6, 2.6, 0.0, 1.9, "Security Cabinet", "weapon_crate", true],
		[38.4, 9.0, 0.8, 4.0, 0.0, 0.9, "Washroom Counter", "bathroom_cabinet"],
		[23.8, 4.9, 2.4, 0.7, 0.0, 0.9, "First Aid Cabinet", "medical_cabinet"],
		[33.0, -5.0, 0.8, 0.8, 0.0, 1.5, "Ward Medicine Cabinet", "medical_cabinet"],
	],
	"hq2": [
		[-26.4, -8.5, 0.7, 9.0, 0.0, 2.3, "Archive Boxes", "filing_drawer"],
		[-20.4, -9.0, 0.7, 2.0, 0.0, 2.0, "Radio Rack", "electronics_case"],
		[-19.4, -4.4, 0.8, 3.2, 0.0, 2.2, "Data Storage Rack", "server_rack"],
		[-17.2, -4.4, 0.8, 3.2, 0.0, 2.2, "Server Rack", "server_rack"],
		[-10.0, -11.4, 3.0, 1.0, 0.0, 1.05, "Operator Console", "office_desk"],
		[-14.2, -6.0, 0.8, 4.0, 0.0, 2.0, "Monitoring Rack", "server_rack"],
		[-31.2, 9.0, 1.0, 5.0, 0.0, 0.95, "Kitchen Cupboards", "house_kitchen"],
		[-29.2, 12.6, 0.7, 0.7, 0.0, 0.45, "Hoarded Tins", "food_supply"],
		[-16.0, 6.0, 3.2, 1.6, 0.0, 0.76, "Shared Desks", "office_desk"],
		[-8.0, 11.0, 3.2, 1.6, 0.0, 0.76, "Shared Desks", "office_desk"],
		[2.6, 5.0, 1.8, 0.9, 0.0, 0.76, "Field Coordinator's Desk", "office_desk"],
		[2.6, 11.6, 1.8, 0.9, 0.0, 0.76, "Grants Desk", "filing_drawer"],
		[31.0, 2.6, 2.0, 0.9, 0.0, 0.76, "Anteroom Desk", "office_desk"],
		[23.0, -13.6, 1.2, 1.6, 0.0, 1.2, "Packed Boxes", "crate"],
		# only the right-hand pedestal: the director's draft lies on the other side
		[32.1, 14.6, 0.55, 1.15, 0.0, 0.7, "Director's Desk", "safe_valuables", true],
		[33.4, 15.6, 0.7, 0.7, 0.0, 0.7, "Director's Suitcase", "quick_bag"],
	],
	"vc": [
		[-3.4, 10.3, 1.2, 1.2, 0.0, 0.7, "Left Luggage", "quick_bag"],
		[4.4, 16.6, 1.2, 1.2, 0.0, 0.7, "Left Luggage", "quick_bag"],
		[4.4, -0.4, 1.2, 1.2, 0.0, 0.7, "Left Luggage", "quick_bag"],
		[-12.2, 5.4, 0.7, 0.7, 0.0, 0.45, "Evacuee Tins", "food_supply"],
		[4.0, 11.2, 1.8, 0.8, 0.0, 1.1, "Information Desk", "office_desk"],
		[-11.0, 12.0, 3.0, 0.7, 0.0, 1.5, "Gift Rack", "quick_bag"],
		[-6.0, 16.8, 1.6, 0.9, 0.0, 1.05, "Shop Till", "cash_tray"],
		[13.0, 3.0, 0.8, 2.6, 0.0, 0.9, "Washroom Counter", "bathroom_cabinet"],
		[11.8, -4.6, 1.8, 0.9, 0.0, 0.76, "Staff Desk", "office_desk"],
		[7.0, -0.2, 0.7, 1.4, 0.0, 1.8, "Staff Cabinet", "filing_drawer"],
		[12.9, -9.5, 0.8, 5.0, 0.0, 2.2, "Exhibit Shelving", "crate"],
		[7.6, -11.6, 2.4, 1.2, 0.0, 1.2, "Exhibit Crates", "crate"],
	],
	"gh": [
		[10.0, 14.4, 6.0, 0.7, 0.0, 2.1, "Gardener's Shelves", "tool_kit"],
		[13.6, 9.0, 2.0, 1.0, 0.0, 0.9, "Gardener's Bench", "tool_cabinet"],
		[0.0, 12.0, 1.0, 3.6, 0.0, 0.85, "Propagation Bench", "scrap_bin"],
		[11.0, 12.6, 0.7, 0.7, 0.0, 0.45, "Camp Supplies", "survivor_stash"],
	],
}

## Search points on parked vehicles, sized from the prop: [prop, x, z, yaw, label, table].
## The position and yaw must match the vehicle's in build.gd.
const VEHICLES := [
	["ambulance", -100.5, 135.6, 8, "Evacuation Ambulance", "ambulance"],
	["pickup_truck", -107.5, 133.1, 178, "Field Pickup", "vehicle"],
	["delivery_van", -153.0, 144.5, 24, "Supply Van", "vehicle"],
	["car_white", -164.5, 133.0, 0, "Staff Car", "vehicle"],
]

## Contaminated air: [x, z, size x, size z, height, HELIX exposure per second].
const CONTAMINATION := {
	"hq": [
		[-18.0, -4.25, 5.84, 5.34, 3.2, 0.6],   # cold store: thawed specimens
		[30.5, -9.0, 16.5, 11.5, 3.2, 0.25],    # observation ward
	],
	"gh": [
		[-11.5, 0.4, 6.6, 8.0, 2.6, 0.35],      # the water house pool, stagnant
	],
}

## Infected: [x, z, kinds, chance, rest, territory, patrol as [x, z] pairs]. All local, at
## the storey's floor. Kept 35 m or more from every insertion.
const SPAWNS := {
	"hq": [
		# the sick never left the ward
		[33.5, -9.5, ["drifter"], 0.8, true, 12.0, []],
		[26.0, -10.2, ["drifter"], 0.5, true, 12.0, []],
		[13.0, 6.0, ["drifter"], 0.75, false, 0.0, [[13.0, 6.0], [19.0, 1.5], [11.0, 2.0]]],
		[-18.0, 0.0, ["drifter"], 0.6, false, 0.0, [[-18.0, 0.0], [2.0, 0.0]]],
		[-18.8, -4.0, ["stalker"], 0.4, true, 9.0, []],
		[-6.4, -12.4, ["stalker", "drifter"], 0.45, false, 14.0, []],
	],
	"hq2": [
		[-8.0, -3.8, ["drifter"], 0.6, false, 0.0, [[-8.0, -3.8], [1.5, -3.0]]],
		[-12.0, 3.2, ["drifter"], 0.45, true, 0.0, []],
		[29.0, 4.4, ["stalker"], 0.35, true, 10.0, []],
	],
	"vc": [
		[0.0, 14.0, ["drifter"], 0.6, false, 0.0, [[0.0, 14.0], [0.5, 8.0]]],
		[-6.5, -5.5, ["drifter"], 0.7, false, 0.0, [[-6.5, -5.5], [-7.0, 2.0], [-2.0, 4.0]]],
		[-1.5, 1.5, ["brute"], 0.3, true, 16.0, []],
	],
	"gh": [
		[11.0, 0.5, ["stalker"], 0.55, true, 11.0, []],
	],
	"grounds": [
		[-125.0, 142.0, ["drifter"], 0.7, false, 0.0, [[-125.0, 142.0], [-155.0, 141.8]]],
		[-106.0, 156.0, ["drifter"], 0.5, false, 0.0, []],
		[-98.0, 106.0, ["drifter"], 0.5, false, 0.0, [[-98.0, 106.0], [-98.0, 88.0]]],
		[-177.0, 103.0, ["drifter", "stalker"], 0.4, false, 18.0, []],
	],
}

## Growth and seepage that mark the contaminated air from its doorway: wall decals as
## [texture, x, height, z, yaw, width, height] (yaw faces into the room) and climbing
## strands as [from, to].
const STAINS := {
	"hq": [
		["leak_stain", -20.89, 1.5, -3.0, 90.0, 1.6, 2.2],
		["drips", -15.11, 1.7, -5.2, -90.0, 1.4, 2.0],
		["leak_stain", 34.0, 1.6, -14.79, 0.0, 1.8, 2.2],
		["drips_b", 24.0, 1.7, -3.11, 180.0, 1.2, 1.8],
	],
}
const GROWTH := {
	"hq": [
		[Vector3(-20.9, 0.1, -6.6), Vector3(-20.9, 2.9, -5.4)], [Vector3(-20.9, 2.9, -5.4), Vector3(-19.0, 3.7, -4.0)],
		[Vector3(38.78, 0.1, -14.2), Vector3(38.78, 3.0, -12.6)],
	],
}
