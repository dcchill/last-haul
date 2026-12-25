extends Node
## Persistent player progression: stash, loadout, currency, condition, infection,
## adaptations, discoveries, stats and the survivor's progression. The only state that
## survives a raid.

signal changed

const SAVE_VERSION := 12
const Career := preload("res://scripts/campaign/career.gd")
const ServiceRecord := preload("res://scripts/inventory/service_record.gd")
var career := Career.fresh()
const FieldStore := preload("res://scripts/field_os/store.gd")
var tablet := FieldStore.restore()
const DEFAULT_PATH := "user://last_haul_profile.json"
const STASH_W := 10
const STASH_H := 18
const DEATH_HEALTH := 35.0
const FREE_REST_HEALTH := 60.0

var _writer := preload("res://scripts/coop/profile_lock.gd").new()
var save_path := DEFAULT_PATH:
	set(path):
		if save_path!=path:
			_writer.release()
		save_path = path
var coop_pending := false
var decay := {}
var currency := 0
var stash: InvGrid
var loadout: Loadout
var health := 100.0
## Hunger and thirst, 0..100. Low values weaken you but never kill directly.
var energy := 100.0
var hydration := 100.0
var infection: Dictionary = {}
## Body-region injuries, 0..1 per region. See LimbInjuries.
var injuries: Dictionary = {}
## Chosen appearance, {"outfit": id, "head": id}. See SurvivorLook.
var look: Dictionary = SurvivorLook.default_look()
## Who this survivor is and what they have learned: background, traits, skills and perks.
var character := CharacterProgression.new()
## Established HELIX adaptation families (permanent).
var genome := HelixProgression.fresh()
var adaptations: Array = []
## Pre-raid HELIX loadout: [{family, cap}] per slot. See HelixProgression.
var helix_loadout: Array = []
var discoveries: Array = []
var flags: Dictionary = {}
var stats: Dictionary = {}
## Plans and preferences survive the removal of individual benches.
var gunsmith := {}
var wardrobe := {}
## Bunker furniture, containers, recipes, rooms and finishes. See BuildState; saved under "bunker".
var bunker := BuildState.new()
## Vehicles kept at home: [{"uid", "type", "data"}]. See VehicleGarage. Saved from v8.
var vehicles: Array = []
## The vehicle chosen to deploy with, and the one actually out on the current raid.
var selected_vehicle := ""
var deployed_vehicle := ""
## Aircraft owned, at home or left in the field: see AircraftHangar. Saved from v10.
var aircraft: Array = []
## The aircraft chosen to deploy with, and the one actually out on the current raid.
var selected_aircraft := ""
var deployed_aircraft := ""
## Why the chosen aircraft did not go out on this raid, for the hub to show. Not saved.
var aircraft_notice := ""
var raid_counter := 0
var raid_in_progress := false
## Set on load when the previous session ended mid-raid.
var recovered_mia := false
var last_result: Dictionary = {}
## The save as it stood when the current raid began. Only its character block is ever
## updated during the raid (see checkpoint_character).
var _raid_save: Dictionary = {}

func _ready() -> void:
	new_profile()

func _exit_tree() -> void:
	_writer.release()

func claim_save() -> bool:
	return _writer.acquire(save_path)

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		checkpoint_character()

func has_save() -> bool:
	return FileAccess.file_exists(save_path)

func new_profile() -> void:
	career = Career.fresh()
	decay = {}
	tablet = FieldStore.restore()
	currency = 1800
	stash = InvGrid.new(STASH_W, STASH_H)
	stash.allow_bulky = true
	loadout = Loadout.new()
	health = 100.0
	energy = 100.0
	hydration = 100.0
	infection = Infection.new_state()
	injuries = LimbInjuries.new_state()
	look = SurvivorLook.default_look()
	character.reset()
	_raid_save = {}
	genome = HelixProgression.fresh()
	adaptations = []
	helix_loadout = HelixProgression.empty_loadout()
	discoveries = []
	flags = {}
	bunker.reset()
	gunsmith = {}
	wardrobe = {}
	vehicles = []
	selected_vehicle = ""
	deployed_vehicle = ""
	aircraft = []
	selected_aircraft = ""
	deployed_aircraft = ""
	aircraft_notice = ""
	stats = {"raids": 0, "extracts": 0, "deaths": 0, "kills": {}, "value_extracted": 0, "best_haul": 0}
	raid_counter = 0
	raid_in_progress = false
	recovered_mia = false
	last_result = {}
	# Starting kit: a modest, workable loadout. Everything else is earned.
	loadout.equip("primary", _loaded("smg_hornet", "ammo_45"))
	loadout.equip("secondary", _loaded("pistol_p9", "ammo_9mm"))
	loadout.equip("rig", ItemStack.create("rig_chest"))
	loadout.equip("backpack", ItemStack.create("bag_sling"))
	issue_basic_clothing()
	loadout.add_auto(ItemStack.create("ammo_45", 50))
	loadout.add_auto(ItemStack.create("ammo_9mm", 24))
	loadout.add_auto(ItemStack.create("med_bandage", 2))
	loadout.add_auto(ItemStack.create("treat_suppressant", 1))
	stash.add_auto(ItemStack.create("med_kit"))
	stash.add_auto(ItemStack.create("ammo_45", 40))
	stash.add_auto(ItemStack.create("med_bandage", 2))
	stash.add_auto(ItemStack.create("shotgun_farmhand"))
	stash.add_auto(ItemStack.create("ammo_12buck", 16))
	for gear in loadout.all_stacks_flat() + stash.stacks():
		ServiceRecord.received(gear,"issue")
	changed.emit()

func _loaded(weapon_id: String, ammo_id: String) -> ItemStack:
	var s := ItemStack.create(weapon_id)
	s.ammo_type = ammo_id
	s.rounds = int(s.def()["weapon"]["mag"])
	return s

## Fills empty torso slots with worthless settlement clothing, so nobody deploys
## bare after a death. Issued items sell for nothing.
func issue_basic_clothing() -> void:
	for pair in [["base", "cloth_issue_shirt"], ["outer", "cloth_issue_jacket"]]:
		if loadout.get_slot(pair[0]) == null:
			loadout.equip(pair[0], ItemStack.create(pair[1]))

func max_health() -> float:
	return Infection.max_health(infection)

func has_discovery(id: String) -> bool:
	return id in discoveries

func add_discovery(id: String) -> bool:
	if id in discoveries:
		return false
	discoveries.append(id)
	if id in HelixDB.data().research.Eidolon.record:
		HelixProgression.award(genome,"record/"+id,2)
	changed.emit()
	return true

# ---------------------------------------------------------------- raid lifecycle

func begin_raid(zone := "") -> int:
	var before := {} if coop_pending else to_dict()
	raid_counter += 1
	career.away = zone
	career.ticket = "" if coop_pending else Coop.random_id()
	raid_in_progress = true
	for stack: ItemStack in loadout.all_stacks_flat():
		stack.mark_brought_in()
	if not coop_pending or Coop.authority():
		VehicleGarage.deploy(self)
		aircraft_notice = AircraftHangar.deploy(self)
	else:
		deployed_vehicle = ""
		deployed_aircraft = ""
	stats.raids = int(stats.get("raids", 0)) + 1
	character.begin_raid()
	_raid_save = to_dict()
	if not _write(_raid_save):
		from_dict(before)
		return -1
	return raid_counter

## Writes what has been learned so far into the save made when this raid began. Nothing else
## changes: quitting mid-raid still resolves as MIA with the gear lost, but experience is kept.
func checkpoint_character() -> bool:
	if not raid_in_progress or _raid_save.is_empty():
		return false
	_raid_save["genome"] = genome.duplicate(true)
	_raid_save["character"] = character.to_dict()
	_raid_save["tablet"] = tablet.duplicate(true)
	return _write(_raid_save)

func checkpoint_market() -> bool:
	if not raid_in_progress:
		return save()
	if _raid_save.is_empty():
		return false
	var image := _raid_save.duplicate(true)
	image.decay = decay.duplicate(true)
	image.currency = currency
	if not _write(image):
		return false
	_raid_save = image
	return true

## Applies a finished raid. `result.outcome` is "extracted", "died" or "mia".
## Loss rule (prototype): death/MIA forfeits everything equipped and carried;
## the stash and currency are never at risk.
func apply_raid_result(result: Dictionary) -> void:
	# Per-owner admission serials are independent of the squad host's raid_no.
	if result.has("admission") and (not raid_in_progress or result.admission!=raid_counter or raid_counter<=career.last):
		return
	var admitted := raid_in_progress
	if admitted and not coop_pending:
		result["admission"] = raid_counter
	# Interrupted raid cargo follows the normal MIA loss rule. Refund uncompleted escrow.
	if decay.has("pickup"):
		var pending: Dictionary = decay.pickup
		if pending.buyer!="":
			decay.people[pending.buyer].cash += pending.price
		decay.erase("pickup")
	if raid_in_progress and result.get("outcome","")=="extracted":
		genome.instability *= 1.0-HelixDB.num("extraction_relief")
		genome.crisis = 0.0
		if int(result.get("helix_successes",0))>0 and int(result.get("value_found",0))>0:
			HelixProgression.award(genome,"field/"+str(raid_counter),1)
	raid_in_progress = false
	_raid_save = {}
	character.clear_conditions()
	var outcome: String = result.get("outcome", "died")
	FieldStore.settle(tablet, outcome == "extracted")
	VehicleGarage.settle(self, result)
	AircraftHangar.settle(self, result)
	if admitted:
		Career.settle(self,result,not coop_pending or Coop.authority())
	var lost: Array = []
	if outcome == "extracted":
		stats.extracts = int(stats.get("extracts", 0)) + 1
		var v := int(result.get("value_found", 0))
		stats.value_extracted = int(stats.get("value_extracted", 0)) + v
		stats.best_haul = max(int(stats.get("best_haul", 0)), v)
		if result.get("conditions", {}).get("zone") == "badlands":
			preload("res://scripts/world/badlands/dispatch.gd").file_returns(self)
		if admitted:
			ServiceRecord.extracted(loadout,result)
		# Everything carried out is now verified salvage.
		for s in loadout.all_stacks_flat():
			s.found_in_raid = false
	else:
		stats.deaths = int(stats.get("deaths", 0)) + 1
		for s in loadout.all_stacks_flat():
			lost.append({"id": s.id, "count": s.count, "value": s.total_value()})
		loadout.clear()
		health = DEATH_HEALTH
		var revive := float((ThermalDB.data().get("needs", {}) as Dictionary).get("death_value", 60.0))
		energy = revive
		hydration = revive
		Infection.expose(infection, 6.0)
		# Whoever dragged you back patched you up, at the cost of everything you carried.
		LimbInjuries.clear(injuries, character.injury_floors())
	var kills: Dictionary = stats.get("kills", {})
	for k in result.get("kills", {}):
		kills[k] = int(kills.get(k, 0)) + int(result.kills[k])
	stats.kills = kills
	Infection.settle(infection)
	if outcome == "died" and result.get("death_cause", "") == "HELIX infection":
		infection = Infection.new_state()
	LimbInjuries.treat(injuries, DPMConfig.shared().injury_settle, character.injury_floors())
	health = minf(health, max_health())
	# The stash too, so nothing put away wet or cold stays that way.
	for s in loadout.all_stacks_flat() + stash.stacks():
		Reliability.settle_between_raids(s)
	result["lost"] = lost
	last_result = result
	if admitted and not coop_pending:
		# A crash between flush and rename leaves one complete candidate.
		# Only this exact admission can promote it during the next load.
		if not _write_image(to_dict(),".return"):
			result.save_pending = true
	else:
		save()
	changed.emit()

## Free settlement rest: brings health up to a floor without cost.
func free_rest() -> void:
	_retry_rail_returns()
	health = maxf(health, minf(FREE_REST_HEALTH, max_health()))
	# The settlement's free ration: a floor, so being broke can't lock anyone out.
	var floor_v := float((ThermalDB.data().get("needs", {}) as Dictionary).get("hub_floor", 60.0))
	energy = maxf(energy, floor_v)
	hydration = maxf(hydration, floor_v)
	issue_basic_clothing()

# ---------------------------------------------------------------- economy

func can_afford(n: int) -> bool:
	return currency >= n

func spend(n: int) -> bool:
	if currency < n:
		return false
	currency -= n
	changed.emit()
	return true

func earn(n: int) -> void:
	currency += n
	changed.emit()

## Bunker grants fill carried storage first; preflight keeps rejected purchases atomic.
func store_item(stack: ItemStack) -> bool:
	var trial := ItemStack.from_dict(stack.to_dict())
	var carried := Loadout.from_dict(loadout.to_dict())
	carried.pockets = InvGrid.from_dict(loadout.pockets.to_dict())
	var storage := InvGrid.from_dict(stash.to_dict())
	if not carried.add_auto(trial) and not storage.add_auto(trial):
		return false
	if not loadout.add_auto(stack):
		return stash.add_auto(stack)
	return true

## Counts an item across stash and loadout.
func owned_count(item_id: String) -> int:
	return stash.count_of(item_id) + loadout.count_item(item_id)

# ---------------------------------------------------------------- HELIX adaptations

## All bunker changes share one durable commit, including legacy callers.
func mutate(op: String,id: String,expected: String) -> String:
	if raid_in_progress or coop_pending:
		return "Bunker only"
	if op=="slot" and not expected.is_valid_int():
		return "No such slot"
	var before := to_dict().duplicate(true)
	var why := HelixProgression.equip(int(expected),id,self) if op=="slot" else HelixProgression.transact(self,op,id,expected)
	if why!="":
		return why
	if op=="learn" and expected=="0":
		character.award("establish", {"source":id})
	if op=="analyze":
		career.milestones.get_or_add(id+" study",raid_counter)
	if not save():
		from_dict(before)
		return "Storage unavailable. Procedure cancelled."
	changed.emit()
	return ""

func establish_adaptation(family_id: String) -> String:
	var id: String = HelixProgression.LEGACY.get(family_id,family_id)
	if id in adaptations:
		return "Already established."
	return mutate("learn",id,"0")

func equip_adaptation(slot: int, family_id: String) -> String:
	return mutate("slot",family_id,str(slot))

func set_adaptation_cap(slot: int, cap: int) -> void:
	mutate("limit",str(slot),str(clampi(cap,1,HelixDB.max_tier())))

func has_adaptation(family_id: String) -> bool:
	return family_id in adaptations

func equipped_adaptations() -> Array:
	return helix_loadout.map(func(e): return e.family).filter(func(f): return f != "")

# ---------------------------------------------------------------- persistence

func to_dict() -> Dictionary:
	return {
		"version": SAVE_VERSION,
		"career": career.duplicate(true),
		"tablet": tablet.duplicate(true),
		"decay": decay.duplicate(true),
		"currency": currency,
		"stash": stash.to_dict(),
		"loadout": loadout.to_dict(),
		"health": snappedf(health, 0.1),
		"energy": snappedf(energy, 0.1),
		"hydration": snappedf(hydration, 0.1),
		"infection": infection.duplicate(),
		"injuries": injuries.duplicate(),
		"look": look.duplicate(),
		"character": character.to_dict(),
		"genome": genome.duplicate(true),
		"adaptations": adaptations.duplicate(),
		"helix_loadout": helix_loadout.duplicate(true),
		"discoveries": discoveries.duplicate(),
		"flags": flags.duplicate(true),
		"stats": stats.duplicate(true),
		"raid_counter": raid_counter,
		"raid_in_progress": raid_in_progress,
		"gunsmith": gunsmith.duplicate(true),
		"wardrobe": wardrobe.duplicate(true),
		"bunker": bunker.to_dict(),
		"vehicles": vehicles.duplicate(true),
		"selected_vehicle": selected_vehicle,
		"deployed_vehicle": deployed_vehicle,
		"aircraft": aircraft.duplicate(true),
		"selected_aircraft": selected_aircraft,
		"deployed_aircraft": deployed_aircraft,
	}

func from_dict(d: Dictionary) -> void:
	new_profile()
	tablet = FieldStore.restore(d.get("tablet"))
	if d.get("decay") is Dictionary and d.decay.get("version") == 1:
		decay = d.decay.duplicate(true)
	var version := int(d.get("version", 1))
	var retired := {}
	if version < 4:
		d = d.duplicate(true)
		retired = SaveMigration.retire_items(d)
	# v7 made the AK's and Model 700's furniture separate parts.
	if version < 7:
		d = d.duplicate(true)
		SaveMigration.fit_new_furniture(d)
	currency = int(d.get("currency", currency)) + int(retired.get("refund", 0))
	if d.has("stash"):
		stash = InvGrid.from_dict(d["stash"])
		stash.allow_bulky = true
		if stash.width < STASH_W or stash.height < STASH_H:
			var bigger := InvGrid.new(STASH_W, STASH_H)
			bigger.allow_bulky = true
			for e in stash.entries:
				bigger.place(e.stack, e.pos, e.rot)
			stash = bigger
	if d.has("loadout"):
		loadout = Loadout.from_dict(d["loadout"])
		# v3 added clothing slots. Older characters get the free settlement issue.
		if version < 3:
			issue_basic_clothing()
	health = float(d.get("health", 100.0))
	energy = clampf(float(d.get("energy", 100.0)), 0.0, 100.0)
	hydration = clampf(float(d.get("hydration", 100.0)), 0.0, 100.0)
	var inf: Dictionary = Infection.new_state()
	for k in inf:
		inf[k] = float(d.get("infection", {}).get(k, inf[k]))
	infection = inf
	injuries = LimbInjuries.sanitize(d.get("injuries", {}))
	look = SurvivorLook.sanitize(d.get("look", {}))
	character.from_dict(d.get("character", {}))
	# v1 saves used "sensory" for the passive sensory graft; it is now Hyperawareness.
	adaptations = HelixProgression.migrate_ids(Array(d.get("adaptations", [])))
	helix_loadout = HelixProgression.sanitize_loadout(Array(d.get("helix_loadout", [])), adaptations)
	if not d.has("helix_loadout"):
		for fid in adaptations:
			if not HelixDB.is_passive(fid) and HelixProgression.slot_of(fid, helix_loadout) < 0:
				for e in helix_loadout:
					if e.family == "":
						e.family = fid
						break
	HelixProgression.restore(self,d)
	discoveries = Array(d.get("discoveries", []))
	flags = (d.get("flags", {}) as Dictionary).duplicate(true)
	# The hub tells the player once what was taken and paid for.
	if int(retired.get("refund", 0)) > 0:
		flags["retired_refund"] = retired
	stats = d.get("stats", stats)
	raid_counter = int(d.get("raid_counter", 0))
	career = Career.restore(d.get("career"), raid_counter)
	raid_in_progress = bool(d.get("raid_in_progress", false))
	wardrobe = d.wardrobe.duplicate(true) if d.get("wardrobe") is Dictionary else {}
	gunsmith = d.gunsmith.duplicate(true) if d.get("gunsmith") is Dictionary else {}
	# v6 added the bunker. Older saves simply start with an empty one.
	if d.get("bunker") is Dictionary:
		bunker.from_dict(d["bunker"])
	# v8 added owned vehicles. Older saves start with none.
	vehicles = []
	if d.get("vehicles") is Array:
		for rec in d["vehicles"]:
			if rec is Dictionary and rec.has("uid") and rec.has("type") and VehicleDB.get_def(String(rec.type)).size() > 0:
				vehicles.append({"uid": String(rec.uid), "type": String(rec.type), "data": (rec.get("data", {}) as Dictionary).duplicate(true)})
	selected_vehicle = String(d.get("selected_vehicle", ""))
	if VehicleGarage.find(self, selected_vehicle) < 0:
		selected_vehicle = ""
	deployed_vehicle = String(d.get("deployed_vehicle", ""))
	# v10 added owned aircraft. Older saves start with none.
	aircraft = []
	if d.get("aircraft") is Array:
		for rec in d["aircraft"]:
			if rec is Dictionary and rec.has("uid") and rec.has("type") and not AircraftDB.get_def(String(rec.type)).is_empty():
				var r: Dictionary = (rec as Dictionary).duplicate(true)
				r["status"] = String(r.get("status", AircraftHangar.STORED))
				if not r.get("data") is Dictionary:
					r["data"] = {}
				aircraft.append(r)
	selected_aircraft = String(d.get("selected_aircraft", ""))
	if AircraftHangar.find(self, selected_aircraft) < 0:
		selected_aircraft = ""
	deployed_aircraft = String(d.get("deployed_aircraft", ""))
	recovered_mia = false
	# v5 added identity. Older survivors are given one, before an unfinished raid saves.
	if version < 5:
		SaveMigration.assign_identity(character, d)
		flags["assigned_identity"] = true
	# Check owned builds on every restore. Catalog and supplied models can
	# change without a save schema bump. Do not refund shop stock or presets.
	var roots := stash.stacks()
	for container in bunker.containers.values():
		roots.append_array(container.stacks())
	for sockets in bunker.displays.values():
		roots.append_array(sockets.values())
	if not raid_in_progress:
		roots.append_array(loadout.all_stacks_flat())
	var returns := SaveMigration.reseat_attachments(roots)
	if not returns.is_empty():
		flags.get_or_add("rail_returns",[]).append_array(returns)
		flags["attachment_returns_notice"] = int(flags.get("attachment_returns_notice",0)) + returns.size()
	var missing := SaveMigration.missing_loose_attachments(d,bunker.containers)
	var notice: Dictionary = flags.get("retired_refund", {"refund":0, "items":{}})
	var refund := SaveMigration.refund_retired_parts(missing, notice)
	if refund > 0:
		currency += refund
		flags["retired_refund"] = notice
	if not missing.is_empty():
		flags.get_or_add("rail_returns",[]).append_array(missing)
		flags["attachment_missing_notice"] = true
	if flags.has("rail_returns"):
		_retry_rail_returns()
	if raid_in_progress:
		# The previous session ended inside a raid. Resolve it as missing in action.
		recovered_mia = true
		apply_raid_result({"outcome": "mia", "duration": 0.0, "kills": {}})

## Keep exact stacks, including finish and found-in-raid status. Retry
## overflow on bunker visits without granting copies on a later load.
func _retry_rail_returns() -> void:
	if not flags.has("rail_returns"):
		return
	var waiting := []
	for record in flags.rail_returns:
		if not record is Dictionary or not record.get("id") is String or not ItemDB.get_def(ItemStack.REPLACED_PARTS.get(record.id,record.id)).has("part"):
			waiting.append(record)
			continue
		var part := ItemStack.from_dict(record)
		if not part or not stash.add_auto(part):
			waiting.append(record)
	if waiting.is_empty():
		flags.erase("rail_returns")
	else:
		flags.rail_returns = waiting

func save() -> bool:
	return _write(to_dict())

func _write(data: Dictionary) -> bool:
	if coop_pending:
		return true # The owner journal publishes the final image once.
	return _write_image(data)

func _write_image(data: Dictionary, suffix := ".tmp") -> bool:
	if not claim_save():
		return false
	var text := JSON.stringify(data, "  ")
	var tmp := save_path + suffix
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		push_error("Profile: cannot write %s" % tmp)
		return false
	f.store_string(text)
	f.flush()
	var ok := f.get_error() == OK
	f.close()
	if not ok:
		return false
	var dir := DirAccess.open(save_path.get_base_dir())
	if dir == null:
		return false
	return dir.rename(tmp.get_file(), save_path.get_file()) == OK

func load_save() -> bool:
	if coop_pending or not claim_save():
		return false
	if not preload("res://scripts/coop/journal.gd").new(save_path).recover(self):
		push_error("Profile locked or co-op journal damaged")
		return false
	if not has_save():
		return false
	var f := FileAccess.open(save_path, FileAccess.READ)
	if f == null:
		return false
	var parsed = JSON.parse_string(f.get_as_text())
	# Resolving an unfinished raid saves, and Windows can't replace a file that is still open.
	f.close()
	if typeof(parsed) != TYPE_DICTIONARY:
		push_error("Profile: save file is corrupt; keeping a backup and starting fresh")
		DirAccess.copy_absolute(ProjectSettings.globalize_path(save_path), ProjectSettings.globalize_path(save_path + ".corrupt"))
		return false
	var version := int(parsed.get("version", 1))
	if version>SAVE_VERSION or (parsed.get("career") is Dictionary and parsed.career.get("schema",1)!=1):
		push_error("Profile requires a different save version. Original left untouched.")
		return false
	if version==SAVE_VERSION and parsed.get("raid_in_progress")==true and parsed.get("career") is Dictionary:
		var path := save_path+".return"
		var ticket = parsed.career.get("ticket","")
		if ticket is String and ticket!="" and FileAccess.file_exists(path):
			var candidate = JSON.parse_string(FileAccess.get_file_as_string(path))
			if _matching_return(parsed,candidate):
				var dir := DirAccess.open(save_path.get_base_dir())
				if not dir or dir.rename(path.get_file(),save_path.get_file())!=OK:
					return false
				parsed = candidate
	if version < SAVE_VERSION:
		_backup_old_save(version)
	from_dict(parsed)
	changed.emit()
	return true

func _matching_return(original: Dictionary, candidate: Variant) -> bool:
	if not candidate is Dictionary or not candidate.has_all(original.keys()):
		return false
	if candidate.version!=SAVE_VERSION or candidate.raid_in_progress!=false or candidate.raid_counter!=original.raid_counter:
		return false
	var record = candidate.get("career")
	return record is Dictionary and record.get("schema")==1 and record.get("ticket")==original.career.ticket and record.get("last")==original.raid_counter and record.get("journal") is Array and not record.journal.is_empty() and record.journal[0] is Dictionary and record.journal[0].get("raid")==original.raid_counter

## Keeps the file as it was before an upgrade. Never replaces an earlier backup.
func _backup_old_save(version: int) -> void:
	var to := "%s.v%d.bak" % [save_path, version]
	if FileAccess.file_exists(to):
		to = "%s.v%d.%d.bak" % [save_path, version, int(Time.get_unix_time_from_system())]
	var err := DirAccess.copy_absolute(ProjectSettings.globalize_path(save_path), ProjectSettings.globalize_path(to))
	if err != OK:
		push_error("Profile: could not back up the save before upgrading it (%d)" % err)

func delete_save() -> void:
	if not coop_pending and has_save() and claim_save():
		DirAccess.remove_absolute(ProjectSettings.globalize_path(save_path))
