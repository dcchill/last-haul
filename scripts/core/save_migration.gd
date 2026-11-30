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
