extends Node
## Persistent player progression: stash, loadout, currency, condition, infection,
## adaptations, discoveries and stats. The only state that survives a raid.

signal changed

const SAVE_VERSION := 1
const DEFAULT_PATH := "user://last_haul_profile.json"
const STASH_W := 10
const STASH_H := 18
const DEATH_HEALTH := 35.0
const FREE_REST_HEALTH := 60.0

var save_path := DEFAULT_PATH
var currency := 0
var stash: InvGrid
var loadout: Loadout
var health := 100.0
var infection: Dictionary = {}
var adaptations: Array = []
var discoveries: Array = []
var flags: Dictionary = {}
var stats: Dictionary = {}
var raid_counter := 0
var raid_in_progress := false
## Set on load when the previous session ended mid-raid.
var recovered_mia := false
var last_result: Dictionary = {}

func _ready() -> void:
	new_profile()

func has_save() -> bool:
	return FileAccess.file_exists(save_path)

func new_profile() -> void:
	currency = 1800
	stash = InvGrid.new(STASH_W, STASH_H)
	stash.allow_bulky = true
	loadout = Loadout.new()
	health = 100.0
	infection = Infection.new_state()
	adaptations = []
	discoveries = []
	flags = {}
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
	loadout.add_auto(ItemStack.create("ammo_45", 50))
	loadout.add_auto(ItemStack.create("ammo_9mm", 24))
	loadout.add_auto(ItemStack.create("med_bandage", 2))
	loadout.add_auto(ItemStack.create("treat_suppressant", 1))
	stash.add_auto(ItemStack.create("med_kit"))
	stash.add_auto(ItemStack.create("ammo_45", 40))
	stash.add_auto(ItemStack.create("med_bandage", 2))
	stash.add_auto(ItemStack.create("shotgun_farmhand"))
	stash.add_auto(ItemStack.create("ammo_12buck", 16))
	changed.emit()

func _loaded(weapon_id: String, ammo_id: String) -> ItemStack:
	var s := ItemStack.create(weapon_id)
	s.ammo_type = ammo_id
	s.rounds = int(s.def()["weapon"]["mag"])
	return s

func max_health() -> float:
	return Infection.max_health(infection)

func has_discovery(id: String) -> bool:
	return id in discoveries

func add_discovery(id: String) -> bool:
	if id in discoveries:
		return false
	discoveries.append(id)
	changed.emit()
	return true

# ---------------------------------------------------------------- raid lifecycle

func begin_raid() -> int:
	raid_counter += 1
	raid_in_progress = true
	stats.raids = int(stats.get("raids", 0)) + 1
	save()
	return raid_counter

## Applies a finished raid. `result.outcome` is "extracted", "died" or "mia".
## Loss rule (prototype): death/MIA forfeits everything equipped and carried;
## the stash and currency are never at risk.
func apply_raid_result(result: Dictionary) -> void:
	raid_in_progress = false
	var outcome: String = result.get("outcome", "died")
	var lost: Array = []
	if outcome == "extracted":
		stats.extracts = int(stats.get("extracts", 0)) + 1
		var v := int(result.get("value_found", 0))
		stats.value_extracted = int(stats.get("value_extracted", 0)) + v
		stats.best_haul = max(int(stats.get("best_haul", 0)), v)
		# Everything carried out is now verified salvage.
		for s in loadout.all_stacks_flat():
			s.found_in_raid = false
	else:
		stats.deaths = int(stats.get("deaths", 0)) + 1
		for s in loadout.all_stacks_flat():
			lost.append({"id": s.id, "count": s.count, "value": s.total_value()})
		loadout.clear()
		health = DEATH_HEALTH
		Infection.expose(infection, 6.0)
	var kills: Dictionary = stats.get("kills", {})
	for k in result.get("kills", {}):
		kills[k] = int(kills.get(k, 0)) + int(result.kills[k])
	stats.kills = kills
	Infection.settle(infection)
	health = minf(health, max_health())
	result["lost"] = lost
	last_result = result
	save()
	changed.emit()

## Free settlement rest: brings health up to a floor without cost.
func free_rest() -> void:
	health = maxf(health, minf(FREE_REST_HEALTH, max_health()))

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

## Counts an item across stash and loadout.
func owned_count(item_id: String) -> int:
	return stash.count_of(item_id) + loadout.count_item(item_id)

func establish_adaptation(adapt_id: String) -> String:
	var a: Dictionary = Infection.ADAPTATIONS.get(adapt_id, {})
	var blocker := Infection.adaptation_blocker(adapt_id, infection, discoveries, stash.count_of(a.get("requires_item", "")) > 0, currency, adaptations)
	if blocker != "":
		return blocker
	stash.take(a.requires_item, 1)
	currency -= int(a.fee)
	infection.potential = maxf(0.0, infection.potential - float(a.requires_potential))
	infection.severity = clampf(infection.severity + float(a.cost_severity), 0.0, 100.0)
	infection.activity = clampf(infection.activity + float(a.cost_activity), 0.0, 100.0)
	adaptations.append(adapt_id)
	save()
	changed.emit()
	return ""

# ---------------------------------------------------------------- persistence

func to_dict() -> Dictionary:
	return {
		"version": SAVE_VERSION,
		"currency": currency,
		"stash": stash.to_dict(),
		"loadout": loadout.to_dict(),
		"health": snappedf(health, 0.1),
		"infection": infection.duplicate(),
		"adaptations": adaptations.duplicate(),
		"discoveries": discoveries.duplicate(),
		"flags": flags.duplicate(true),
		"stats": stats.duplicate(true),
		"raid_counter": raid_counter,
		"raid_in_progress": raid_in_progress,
	}

func from_dict(d: Dictionary) -> void:
	new_profile()
	currency = int(d.get("currency", currency))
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
	health = float(d.get("health", 100.0))
	var inf: Dictionary = Infection.new_state()
	for k in inf:
		inf[k] = float(d.get("infection", {}).get(k, inf[k]))
	infection = inf
	adaptations = Array(d.get("adaptations", []))
	discoveries = Array(d.get("discoveries", []))
	flags = d.get("flags", {})
	stats = d.get("stats", stats)
	raid_counter = int(d.get("raid_counter", 0))
	raid_in_progress = bool(d.get("raid_in_progress", false))
	recovered_mia = false
	if raid_in_progress:
		# The previous session ended inside a raid. Resolve it as missing in action.
		recovered_mia = true
		apply_raid_result({"outcome": "mia", "duration": 0.0, "kills": {}})

func save() -> bool:
	var text := JSON.stringify(to_dict(), "  ")
	var tmp := save_path + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		push_error("Profile: cannot write %s" % tmp)
		return false
	f.store_string(text)
	f.close()
	var dir := DirAccess.open(save_path.get_base_dir())
	if dir == null:
		return false
	if FileAccess.file_exists(save_path):
		dir.remove(save_path.get_file())
	return dir.rename(tmp.get_file(), save_path.get_file()) == OK

func load_save() -> bool:
	if not has_save():
		return false
	var f := FileAccess.open(save_path, FileAccess.READ)
	if f == null:
		return false
	var parsed = JSON.parse_string(f.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		push_error("Profile: save file is corrupt; keeping a backup and starting fresh")
		DirAccess.copy_absolute(ProjectSettings.globalize_path(save_path), ProjectSettings.globalize_path(save_path + ".corrupt"))
		return false
	from_dict(parsed)
	changed.emit()
	return true

func delete_save() -> void:
	if has_save():
		DirAccess.remove_absolute(ProjectSettings.globalize_path(save_path))
