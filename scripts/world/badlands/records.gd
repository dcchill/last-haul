extends RefCounted
## Physical cargo leaves with its carrier. FIELD OS keeps separate copies of
## the papers on the nearby desk, even if the carrier never gets home.
const Stores := preload("res://scripts/world/badlands/stores.gd")
const TABLES := [
	"bl_west", "bl_mercy", "food_supply", "tool_cabinet", "bl_boneyard",
	"bl_sunfield", "tool_kit", "vehicle", "bl_blackrock", "bl_isolation",
	"electronics_case", "medical_case", "bl_trials", "bl_haven",
]
const CARGO := {
	0: "bl_west_orders", 1: "bl_ellis_records", 9: "bl_eidolon_data",
	12: "bl_prototype", 13: "bl_haven_triage",
}
const DESKS := {
	"bl_ellis": 0, "bl_mercy": 1, "bl_boneyard": 4, "bl_sunfield": 5,
	"bl_quarry": 8, "bl_site09": 9, "bl_range": 12, "bl_haven": 13,
}
# A single searchable item and the equipment left by its owner. Keep the
# adjacent vehicle or barrier in its own surveyed navigation cutout.
const STOPS := {
	"Flood gauge": ["electronics_case","tool_kit","valve_assembly"],
	"Crash cart": ["medical_case","medical_case","medical_cart"],
	"West roadblock": ["crate_mil","military_crate","stop_sign"],
	"Cut fence": ["duffel_bag","survivor_stash","tool_box"],
	"Radio van": ["electronics_case","electronics_case","field_radio"],
	"Aid convoy": ["pharma_case","medical_case","wheelchair"],
	"Survey cairn": ["research_case","quick_bag","field_radio"],
	"Line crew": ["tool_box","tool_kit","cable_spool"],
	"Pump bypass": ["tool_chest","tool_cabinet","valve_assembly"],
	"Haul wreck": ["truck_box","vehicle","traffic_cone"],
	"Salvage camp": ["food_cooler","food_supply","lawn_chair"],
	"Mile 17": ["supply_stash","survivor_stash","propane_cylinder"],
	"Mail route": ["duffel_bag","quick_bag","mailbox"],
	"Crash tender": ["tool_box","tool_kit","tool_trolley"],
	"Forward observer": ["ammo_box","military_crate","field_radio"],
	"Array service": ["electronics_case","electronics_case","cable_spool"],
	"Dust sampler": ["research_case","lab_bench","plastic_chemical_barrel"],
	"Convoy tail": ["crate","food_supply","traffic_cone"],
	"Signal team": ["duffel_bag","electronics_case","cable_bundle"],
	"Medevac halt": ["medical_case","medical_case","wheelchair"],
}
const SERVICES := {
	"Field hospital": "medical_case", "Clinic": "medical_case", "Mess": "food_supply",
	"Hangar": "bl_flightline", "Maintenance": "tool_cabinet", "Motor pool": "vehicle",
	"Transport": "vehicle", "Diner": "food_supply", "Testing lab": "lab_bench",
	"Motel": "house_bedroom", "Cold store": "food_supply",
	"Triage": "medical_case", "Laundry": "locker", "Records": "filing_drawer",
	"Briefing": "office_desk", "Control tower": "electronics_case",
	"Exchange": "food_supply", "Office": "office_desk", "Post": "filing_drawer",
	"Wash": "tool_cabinet", "Weigh office": "office_desk", "Lodge": "house_bedroom",
	"Guard": "military_crate", "Exhaust": "tool_kit", "Generators": "tool_kit",
}

static func desk(zone: Node3D, site: String) -> Transform3D:
	# The raid owns the survey. The standalone art review has no terrain.
	var plan: Dictionary = zone.plan if "plan" in zone else JSON.parse_string(
		FileAccess.get_file_as_string("res://data/terrain/river_bend.json"))
	if plan.has("buildings"):
		for unit: Dictionary in plan.buildings.values():
			if int(unit.site)==DESKS[site] and unit.points.has("reader"):
				var base := Transform3D(Basis(Vector3.UP,deg_to_rad(unit.yaw)),Vector3(unit.anchor[0],unit.floor_y,unit.anchor[1]))
				var at: Array = unit.points.reader
				return base*Transform3D(Basis(Vector3.UP,deg_to_rad(at[2])),Vector3(at[0],.005,at[1]))
		for group: Dictionary in plan.yards:
			for row: Array in group.items:
				if row[0]=="field_desk" and row[4]==site:
					var base := Transform3D(Basis(Vector3.UP,deg_to_rad(group.yaw)),Vector3(group.anchor[0],group.anchor[1],group.anchor[2]))
					return base*Transform3D(Basis(Vector3.UP,deg_to_rad(row[3])),Vector3(row[1],.005,row[2]))
		push_error("Missing field records at "+site)
		return Transform3D.IDENTITY
	for row in plan.units:
		if int(row[0]) != DESKS[site] or not row[9]:
			continue
		var xf := Transform3D(Basis(Vector3.UP, -deg_to_rad(row[8])), Vector3(row[2], row[3], row[4]))
		return xf * Transform3D(Basis(Vector3.UP, PI), Vector3(row[5]*.32, .04, row[6]*.5-1.2))
	push_error("No open building for " + site)
	return Transform3D.IDENTITY

## The retired Owens survey still feeds the cargo fixture and art tools.
## Its dwellings use local room fittings even when loaded without terrain.
static func _home(zone: Zone,root: Node3D,room: Dictionary,xf: Transform3D,table: String) -> void:
	var keys := {"fridge":"provisions","bathroom_cabinet":"health","dresser":"linen",
		"nightstand":"personal","shelf_metal":"utility"}
	var sockets := []
	var holder := Node3D.new()
	holder.name = "Supplies_"+room.id
	holder.transform = xf.translated_local(Vector3.UP*.04)
	root.add_child(holder)
	for index in room.fittings.size():
		var f: Array = room.fittings[index]
		if not keys.has(f[0]):
			continue
		var bounds: AABB = Props.entry(f[0]).mesh.get_aabb()
		var axis := Basis(Vector3.UP,deg_to_rad(f[3]))
		var at := Vector3(f[1],0,f[2])+axis*Vector3(bounds.get_center().x,minf(.91,bounds.size.y*.51),bounds.end.z)
		var stand := at+axis.z*.65
		sockets.append({"index":index,"role":keys[f[0]],"room":room.style,"at":[at.x,at.y,at.z],
			"stand":[stand.x,stand.z],"size":[minf(.79,bounds.size.x*.8),minf(.89,bounds.size.y*.78),.13]})
		keys.erase(f[0])
	if not keys.is_empty():
		push_error("Incomplete occupied home "+room.id)
		return
	preload("res://scripts/world/environmental_loot.gd").install(zone,holder,
		{"name":room.id,"family":"house","furniture":room.fittings,"searches":sockets},table)

static func place(zone: Zone, root: Node3D, i: int, role: String, xf: Transform3D,
		room: Dictionary, primary: bool) -> void:
	var box := "crate_mil" if i in [0, 9] else "metal_crate"
	var luggage := role in ["Cottage","Home","Duplex","Trailer"]
	if room.get("revised",false) and room.style in ["screen","cold","ward","lab"]:
		box = "research_case" if room.style=="lab" else ("pharma_case" if room.style=="cold" else "medical_case")
	var table: String = SERVICES.get(role, TABLES[i])
	var angle := rad_to_deg(atan2(xf.basis.z.x,xf.basis.z.z))
	var at: Array = room.stores
	var rise := Stores.height(room,role)
	var base := xf * Transform3D(Basis(Vector3.UP,deg_to_rad(at[2])),Vector3(at[0],.04,at[1]))
	if luggage:
		_home(zone,root,room,xf,table)
	else:
		if rise>0.0:
			Stores.place(root,base,room,i,rise)
		var stores := zone.container(root,box,base.origin+Vector3.UP*rise,angle+at[2],role,table)
		stores.locked = table == "bl_isolation" or role == "Prototypes"
	if not primary:
		return
	var label: String = zone.map_data.pois[i].name
	var cargo := CARGO.has(i)
	at = room.courier
	var title := label + (" driver's suitcase" if luggage else " courier crate") if cargo else label
	var crate := zone.container(root, "suitcase" if luggage else "crate",
		xf * Vector3(at[0], .04, at[1]), angle+at[2], title, "bl_courier" if cargo else "quick_bag")
	if cargo:
		# At most two small rolls leave space for every objective, even rotated.
		var item := ItemStack.create(CARGO[i])
		item.found_in_raid = true
		if not crate.grid.add_auto(item):
			push_error("No cargo space for " + item.id)
