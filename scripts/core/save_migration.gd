class_name SaveMigration
extends RefCounted
## Upgrades raw save dictionaries before any ItemStack is built from them.

const RETIRED_PATH := "res://data/retired_items.json"

static var _retired: Dictionary = {}

## Items that no longer exist, with the value they are refunded at.
static func retired() -> Dictionary:
	if _retired.is_empty():
		var parsed = JSON.parse_string(FileAccess.get_file_as_string(RETIRED_PATH))
		if typeof(parsed) == TYPE_DICTIONARY:
			_retired = parsed.get("items", {})
	return _retired

## v4 retired eight weapons and 5.56. Takes them out of the save, in place, and returns
## {"refund": scrip, "items": {name: count}}. Gear carried in a raid that never ended is
## forfeit like everything else there, so it is removed without a refund.
static func retire_items(d: Dictionary) -> Dictionary:
	var out := {"refund": 0, "items": {}}
	if d.has("stash"):
		_strip_grid(d["stash"], out)
	var lo: Dictionary = d.get("loadout", {})
	var carried := {"refund": 0, "items": {}}
	for key in lo.keys():
		if key == "pockets":
			_strip_grid(lo[key], carried)
		elif _take(lo[key], carried):
			lo.erase(key)
	if not bool(d.get("raid_in_progress", false)):
		out.refund += carried.refund
		for n in carried["items"]:
			out["items"][n] = int(out["items"].get(n, 0)) + int(carried["items"][n])
	return out

## v7 made the AK's wooden furniture and the Model 700's stock into parts, and made the AK's
## accessories need something to sit on. Walks the whole save (stash, loadout, containers, bunker)
## and gives every saved gun what it had before, plus the rail part a fitted accessory now needs.
## Nothing already fitted is moved or removed.
static func fit_new_furniture(value: Variant) -> void:
	if value is Array:
		for v in value:
			fit_new_furniture(v)
		return
	if not value is Dictionary:
		return
	for v in value.values():
		fit_new_furniture(v)
	var parts: Variant = value.get("parts")
	if not parts is Dictionary:
		return
	var id := String(value.get("id", ""))
	var give := {}
	if id == "rifle_ak47":
		give = {"handguard": "part_ak_handguard_wood", "stock": "part_ak_stock_wood"}
		if parts.has("under") or parts.has("side"):
			give.handguard = "part_ak_zenit_liderhg"
		if parts.has("optic"):
			give["mount"] = "part_ak_zenit_b13"
	elif id == "rifle_rem700":
		give = {"stock": "part_bolt_stock_wood"}
	for slot in give:
		if not parts.has(slot):
			var part := {"id": give[slot], "count": 1}
			if bool(value.get("fir", false)):
				part["fir"] = true
			parts[slot] = part

## v11. Resolve nested owned builds after legacy part IDs and furniture
## have been restored. A shorter rail may still take the dot by itself.
static func reseat_attachments(roots: Array) -> Array:
	var returns := []
	var pending := roots.duplicate()
	var seen := {}
	while not pending.is_empty():
		var gun: ItemStack = pending.pop_back()
		if seen.has(gun):
			continue
		seen[gun] = true
		if gun.contents:
			pending.append_array(gun.contents.stacks())
		if gun.parts.is_empty() or not WeaponParts.moddable(gun) or WeaponParts.validate_build(gun) == "":
			continue
		var plan := WeaponParts.removal_plan(gun)
		WeaponParts._commit(gun,plan)
		for part in plan.out:
			returns.append(part.to_dict())
	return returns

## An unknown loose item cannot occupy a cell without its dimensions.
## Preserve records from the attachment ID namespace in owned grids only.
## Never recover market stock, design references or forfeited raid gear.
static func missing_loose_attachments(data: Dictionary, containers: Dictionary) -> Array:
	var pending := [data.get("stash",{})]
	for key in containers:
		pending.append(data.get("bunker",{}).get("containers",{}).get(key,{}))
	if not data.get("raid_in_progress",false):
		var kit: Dictionary = data.get("loadout",{})
		pending.append(kit.get("pockets",{}))
		for slot in Loadout.SLOTS + ["hands"]:
			if kit.get(slot) is Dictionary:
				pending.append(kit[slot].get("contents",{}))
	var missing := []
	while not pending.is_empty():
		var grid = pending.pop_back()
		if not grid is Dictionary or not grid.get("entries") is Array:
			continue
		for entry in grid.entries:
			var item = entry.get("item") if entry is Dictionary else null
			if not item is Dictionary or not item.get("id") is String:
				continue
			if item.id.begins_with("part_") and not ItemDB.has(ItemStack.REPLACED_PARTS.get(item.id,item.id)):
				missing.append(item.duplicate(true))
			elif item.has("contents") and ItemDB.get_def(item.id).has("container"):
				pending.append(item.contents)
	return missing

## Loose retired attachments have already been excluded from the loaded grids.
static func refund_retired_parts(missing: Array, notice: Dictionary) -> int:
	var before := int(notice.refund)
	for i in range(missing.size() - 1, -1, -1):
		if retired().has(missing[i].id) and _take(missing[i], notice):
			missing.remove_at(i)
	return int(notice.refund) - before

## v5 gave survivors a background and traits. Builds a valid one for an older save. The seed
## comes from the save itself, so loading it again before saving gives the same survivor. It
## leaves out traits that change starting HELIX or injuries, so nothing earned is altered.
static func assign_identity(c: CharacterProgression, d: Dictionary) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%s|%s|%d|%d" % [JSON.stringify(d.get("look", {})), JSON.stringify(d.get("stats", {})), int(d.get("raid_counter", 0)), int(d.get("currency", 0))])
	var build := TraitManager.random_build(rng, false)
	c.apply_identity(build.background, build.traits, build.params)

static func _strip_grid(g: Dictionary, out: Dictionary) -> void:
	var keep := []
	for e in g.get("entries", []):
		if not _take(e.get("item", {}), out):
			keep.append(e)
	g["entries"] = keep

## True when this item is retired. Otherwise looks inside it.
static func _take(item: Dictionary, out: Dictionary) -> bool:
	var id := String(item.get("id", ""))
	if not retired().has(id):
		if item.has("contents"):
			_strip_grid(item["contents"], out)
		return false
	var info: Dictionary = retired()[id]
	var n := maxi(1, int(item.get("count", 1)))
	out.refund += int(info.value) * n + _value(String(item.get("ammo", ""))) * int(item.get("rounds", 0))
	out["items"][info.name] = int(out["items"].get(info.name, 0)) + n
	return true

static func _value(id: String) -> int:
	if retired().has(id):
		return int(retired()[id].value)
	return int(ItemDB.get_def(id).get("value", 0))
