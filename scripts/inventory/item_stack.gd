class_name ItemStack
extends RefCounted
## One concrete item instance (or stack) with per-instance state.

static var _next_uid := 1

var uid: int
var id: String
var count: int = 1
var found_in_raid := false
## Weapons: rounds currently loaded and their ammo id.
var rounds: int = 0
var ammo_type: String = ""
## Multi-use medical items.
var uses: int = 0
## Armor durability.
var durability: float = 0.0
## Backpacks/rigs carry their own grid with them.
var contents: InvGrid = null

static func create(item_id: String, n: int = 1) -> ItemStack:
	var s := ItemStack.new()
	s.uid = _next_uid
	_next_uid += 1
	s.id = item_id
	var d: Dictionary = ItemDB.get_def(item_id)
	s.count = clampi(n, 1, max(1, int(d.get("stack", 1))))
	if d.has("medical"):
		s.uses = int(d["medical"].get("uses", 1))
	if d.has("armor"):
		s.durability = float(d["armor"].get("durability", 0))
	if d.has("container"):
		s.contents = InvGrid.new(int(d["container"]["w"]), int(d["container"]["h"]))
	if d.has("weapon"):
		s.rounds = 0
		var ids := ItemDB.ammo_ids_for_caliber(d["weapon"]["caliber"])
		s.ammo_type = ids[0] if ids.size() > 0 else ""
	return s

func def() -> Dictionary:
	return ItemDB.get_def(id)

func max_stack() -> int:
	return int(def().get("stack", 1))

func footprint(rotated: bool) -> Vector2i:
	var d := def()
	var w := int(d.get("w", 1))
	var h := int(d.get("h", 1))
	return Vector2i(h, w) if rotated else Vector2i(w, h)

## Weight including loaded rounds and nested container contents.
func total_weight() -> float:
	var d := def()
	var w := float(d.get("weight", 0.0)) * count
	if rounds > 0 and ammo_type != "":
		w += float(ItemDB.get_def(ammo_type).get("weight", 0.0)) * rounds
	if contents != null:
		w += contents.total_weight()
	return w

## Trade value including loaded rounds and contents.
func total_value() -> int:
	var v := int(def().get("value", 0)) * count
	if def().has("medical") and int(def()["medical"].get("uses", 1)) > 1:
		v = int(v * float(uses) / float(def()["medical"]["uses"]))
	if rounds > 0 and ammo_type != "":
		v += int(ItemDB.get_def(ammo_type).get("value", 0)) * rounds
	if contents != null:
		v += contents.total_value()
	return v

func can_merge_with(other: ItemStack) -> bool:
	return other != null and other != self and other.id == id and max_stack() > 1 and count < max_stack()

## Merges as much of `other` into this stack as fits. Returns the amount moved.
func merge_from(other: ItemStack) -> int:
	if other.id != id:
		return 0
	var moved: int = min(max_stack() - count, other.count)
	count += moved
	other.count -= moved
	found_in_raid = found_in_raid or other.found_in_raid
	return moved

func split(n: int) -> ItemStack:
	if n <= 0 or n >= count:
		return null
	var s := ItemStack.create(id, n)
	s.found_in_raid = found_in_raid
	count -= n
	return s

func to_dict() -> Dictionary:
	var d := {"id": id, "count": count}
	if found_in_raid:
		d["fir"] = true
	if rounds > 0:
		d["rounds"] = rounds
	if ammo_type != "":
		d["ammo"] = ammo_type
	if def().has("medical"):
		d["uses"] = uses
	if def().has("armor"):
		d["dur"] = snappedf(durability, 0.01)
	if contents != null:
		d["contents"] = contents.to_dict()
	return d

static func from_dict(d: Dictionary) -> ItemStack:
	var item_id: String = d.get("id", "")
	if not ItemDB.has(item_id):
		push_warning("ItemStack: dropping unknown item id '%s' from save" % item_id)
		return null
	var s := ItemStack.create(item_id, int(d.get("count", 1)))
	s.found_in_raid = bool(d.get("fir", false))
	s.rounds = int(d.get("rounds", 0))
	if d.has("ammo") and ItemDB.has(d["ammo"]):
		s.ammo_type = d["ammo"]
	if d.has("uses"):
		s.uses = int(d["uses"])
	if d.has("dur"):
		s.durability = float(d["dur"])
	if d.has("contents") and s.contents != null:
		s.contents = InvGrid.from_dict(d["contents"])
	return s
