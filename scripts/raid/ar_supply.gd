extends RefCounted
## The raid gets one allocation, shared by secured storage and recoverable equipment.
## Keep this outside the table RNG. Tables also feed simulated scavenging and previews.
const Optic := preload("res://scripts/inventory/ar_optic.gd")
const SECURITY := ["E01", "B2-04", "B2-08"]
const RESEARCH := ["C01", "B2-09"]
const GUARDS := ["E01", "B2-09"]

## The ordinary map seed repeats at a given raid number across profiles.
## Use the existing admission identity so that number cannot predict a sight.
static func admission_seed(map_seed: int, ticket: String) -> int:
	return hash([map_seed, ticket]) if ticket != "" else map_seed

static func draw(raid_seed: int) -> String:
	var roll := hash(["optics", raid_seed]) % 10000
	if roll < 14:
		return Optic.SPECTRE
	return Optic.SENTINEL if roll < 84 else ""

static func eligible(region: String, box: LootContainer, id: String) -> bool:
	var issue := id == Optic.SENTINEL
	if not issue and id != Optic.SPECTRE:
		return false
	match region:
		"whiteout":
			if not box.get_parent():
				return false
			var block := str(box.get_parent().name)
			var fixture: String = box.get_meta("fixture", "")
			if issue and block in SECURITY and box.table_id == "high_security":
				return fixture == "military_locker"
			return block in RESEARCH and box.table_id == "wo_restricted" and fixture == "research_case"
		"badlands":
			if issue and box.table_id == "bl_west":
				return box.get_meta("fixture", "") in ["steel_locker", "crate_mil"]
			return box.table_id == "bl_isolation" and box.locked
		"everglades":
			return issue and box.table_id == "high_security" and box.label == "Sealed Depot Container"
	return false

static func allocate(raid: Raid) -> void:
	var region := String(raid.conditions.get("zone", ""))
	if region not in ["whiteout", "badlands", "everglades"] or raid.has_meta("ar_allocated"):
		return
	raid.set_meta("ar_allocated", true)
	var ticket: String = Coop.raid_id if Coop.active() else Profile.career.ticket
	var raid_seed := admission_seed(int(raid.conditions.get("seed", 1)), ticket)
	var id := draw(raid_seed)
	if id == "" or (id == Optic.SPECTRE and region == "everglades"):
		return
	var unit := ItemStack.create(id)
	var sources := []
	for box in raid.zone.containers:
		if box is LootContainer and eligible(region, box, id) and box.grid.can_fit(unit):
			sources.append(box.grid)
	if region == "whiteout":
		for actor in raid.scavengers:
			if actor.kind == "overseer":
				sources.append(actor)
			elif id == Optic.SENTINEL and not raid.scav_director and actor.squad_id in GUARDS and actor.get_meta("faction", "") == "mercenary":
				sources.append(actor)
		# Include distant contracts even if the native simulation has no physical body yet.
		if id == Optic.SENTINEL and raid.scav_director:
			var director := raid.scav_director
			for key in director.inventories:
				var pack: InvGrid = director.inventories[key].pack
				if director.sim.faction_of(key) == "mercenary" and director.sim.squad_of(key) in GUARDS and pack.can_fit(unit):
					sources.append(key)
	if sources.is_empty():
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(["issue", raid_seed])
	unit.found_in_raid = true
	unit.battery = rng.randf_range(0.25, 0.94)
	unit.optic = rng.randf_range(0.66, 0.97)
	var selected = sources[rng.randi_range(0, sources.size() - 1)]
	if selected is Scavenger:
		selected.gear_stacks.append(unit)
	elif selected is int:
		var inv: ScavInventory = raid.scav_director.inventories[selected]
		if inv.pack.add_auto(unit):
			inv.version += 1
			raid.scav_director.supplies_changed(selected)
	elif not selected.add_auto(unit):
		push_warning("No room in the selected issue store for " + id)
