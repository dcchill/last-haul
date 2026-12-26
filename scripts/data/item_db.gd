extends Node
## Immutable item and loot-table definitions loaded from data/*.json.
## Gameplay code reads definitions through here; it never hardcodes item behavior by id.

const AR15 := preload("res://scripts/art/ar15_kit.gd")
const ITEMS_PATH := "res://data/items.json"
const LOOT_PATH := "res://data/loot_tables.json"
## Every weapon attachment and how its modifiers stack (generated, see tools/weapons/attachments).
const ATTACHMENTS_PATH := "res://data/attachments.json"

const CATEGORY_LABEL := {
	"gear_module": "Equipment Module",
	"weapon": "Weapon", "ammo": "Ammunition", "medical": "Medical", "treatment": "Infection Treatment",
	"armor": "Armor", "rig": "Chest Rig", "backpack": "Backpack", "electronics": "Electronics",
	"industrial": "Industrial", "biological": "Biological", "valuable": "Valuable",
	"clothing": "Clothing", "food": "Food & Water", "maintenance": "Weapon Maintenance", "case": "Thermal Case", "book": "Training Volume", "part": "Weapon Part", "helmet": "Helmet",
	"material": "Construction Material", "blueprint": "Blueprint", "vehicle": "Vehicle Supplies",
}
const CATEGORY_COLOR := {
	"gear_module": Color(0.39, 0.38, 0.29),
	"weapon": Color(0.36, 0.38, 0.34), "ammo": Color(0.55, 0.45, 0.22), "medical": Color(0.62, 0.62, 0.58),
	"treatment": Color(0.30, 0.52, 0.50), "armor": Color(0.36, 0.40, 0.28), "rig": Color(0.34, 0.38, 0.26),
	"backpack": Color(0.40, 0.36, 0.26), "electronics": Color(0.24, 0.34, 0.42), "industrial": Color(0.52, 0.34, 0.20),
	"biological": Color(0.50, 0.18, 0.20), "valuable": Color(0.58, 0.50, 0.24),
	"clothing": Color(0.34, 0.36, 0.46), "food": Color(0.46, 0.44, 0.24), "maintenance": Color(0.42, 0.40, 0.36), "case": Color(0.28, 0.42, 0.50), "book": Color(0.44, 0.36, 0.28), "part": Color(0.36, 0.38, 0.40), "helmet": Color(0.36, 0.40, 0.30),
	"material": Color(0.46, 0.38, 0.28), "blueprint": Color(0.28, 0.40, 0.52), "vehicle": Color(0.34, 0.30, 0.28),
}
const RARITY_COLOR := {
	"exceptional": Color(0.84, 0.62, 0.26),
	"common": Color(0.62, 0.62, 0.58), "uncommon": Color(0.48, 0.66, 0.40),
	"rare": Color(0.40, 0.58, 0.80), "epic": Color(0.84, 0.62, 0.26),
	"legendary": Color(0.78, 0.36, 0.26), "experimental": Color(0.56, 0.84, 0.78),
}

var items: Dictionary = {}
var loot_tables: Dictionary = {}
## "stats", "conditional_limits" and "floor" from attachments.json. See WeaponStats.
var stat_config: Dictionary = {}

func _ready() -> void:
	load_data()

func load_data() -> void:
	items = _read_json(ITEMS_PATH).get("items", {})
	items.merge(_read_json("res://data/armory.json").get("items", {}))
	if AR15.installed():
		items[AR15.ID] = AR15.definition(items.rifle_mcx)
	loot_tables = _read_json(LOOT_PATH).get("tables", {})
	for path in ["res://data/whiteout_items.json", "res://data/badlands_items.json"]:
		var regional := _read_json(path)
		items.merge(regional.get("items", {}))
		loot_tables.merge(regional.get("tables", {}))
	stat_config = _read_json(ATTACHMENTS_PATH)
	items.merge(stat_config.get("items", {}))
	items.merge(SkillDB.book_items())
	var volumes := SkillDB.book_loot()
	for table in volumes:
		if loot_tables.has(table):
			loot_tables[table].entries.append_array(volumes[table])
	for id in items:
		var d: Dictionary = items[id]
		d["id"] = id
		d["stack"] = int(d.get("stack", 1))
		d["w"] = int(d.get("w", 1))
		d["h"] = int(d.get("h", 1))

func _read_json(path: String) -> Dictionary:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		push_error("ItemDB: cannot open %s" % path)
		return {}
	var parsed = JSON.parse_string(f.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		push_error("ItemDB: invalid JSON in %s" % path)
		return {}
	return parsed

func has(id: String) -> bool:
	return items.has(id)

func get_def(id: String) -> Dictionary:
	return items.get(id, {})

func display_name(id: String) -> String:
	return get_def(id).get("name", id)

func category(id: String) -> String:
	return get_def(id).get("category", "")

func is_bulky(id: String) -> bool:
	return bool(get_def(id).get("bulky", false))

func weapon(id: String) -> Dictionary:
	return get_def(id).get("weapon", {})

func ammo(id: String) -> Dictionary:
	return get_def(id).get("ammo", {})

func ammo_ids_for_caliber(caliber: String) -> Array:
	var out := []
	for id in items:
		if items[id].get("ammo", {}).get("caliber", "") == caliber:
			out.append(id)
	out.sort_custom(func(a: String, b: String) -> bool:
		var a_default := bool(items[a].get("ammo", {}).get("default", false))
		var b_default := bool(items[b].get("ammo", {}).get("default", false))
		return a_default if a_default != b_default else a < b
	)
	return out

func has_tag(id: String, tag: String) -> bool:
	return tag in get_def(id).get("tags", [])

func sell_price(id: String) -> int:
	return int(round(float(get_def(id).get("value", 0)) * 0.6))

## A weapon is sold complete, so its price includes its factory parts.
func buy_price(id: String) -> int:
	var v := int(get_def(id).get("value", 0))
	for part in weapon(id).get("factory", {}).values():
		v += int(get_def(part).get("value", 0))
	return v

## Rolls a loot table into a list of ItemStacks using the given RNG.
func roll_table(table_id: String, rng: RandomNumberGenerator, rare_mult := 1.0) -> Array:
	var t: Dictionary = loot_tables.get(table_id, {})
	var out: Array = []
	if t.is_empty():
		return out
	var rolls: Array = t.get("rolls", [1, 1])
	var n := rng.randi_range(int(rolls[0]), int(rolls[1]))
	var entries: Array = t.get("entries", [])
	var total := 0.0
	for e in entries:
		total += _loot_weight(e, rare_mult)
	for i in n:
		var pick := rng.randf() * total
		for e in entries:
			pick -= _loot_weight(e, rare_mult)
			if pick <= 0.0:
				var count := rng.randi_range(int(e[2]), int(e[3]))
				var s := ItemStack.create(e[0], count)
				s.found_in_raid = true
				out.append(s)
				break
	return out

func _loot_weight(entry: Array, rare_mult: float) -> float:
	return float(entry[1]) * (rare_mult if get_def(entry[0]).get("rarity", "") == "rare" else 1.0)
