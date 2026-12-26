class_name ItemStack
extends RefCounted
## One concrete item instance (or stack) with per-instance state.

static var _next_uid := 1

var market_id := ""
## Optional per-instance field history. See service_record.gd.
var service := {}
var uid: int
## Host-only raid attribution. Never deserialize ownership from the player.
var raid_origin := ""
var round_origins := []
var id: String
var count: int = 1
var found_in_raid := false
## Picking this up has already counted. Not saved: it only matters during the raid.
var recovered := false
## Weapons: rounds currently loaded and their ammo id.
var rounds: int = 0
var ammo_type: String = ""
## Multi-use medical items.
var uses: int = 0
## Armor durability, and shots left in a wearing attachment (an improvised suppressor).
var durability: float = 0.0
## Attachments: a cosmetic finish key, "" for the factory one. Never affects stats.
var custom_name := ""
var finish := ""
## Lock identifier on keys, collection admission/species/stage on wildlife specimens.
var tag := ""
## Backpacks/rigs carry their own grid with them.
var contents: InvGrid = null
## Clothing: how soaked this garment is, 0..1. Persists until it dries.
var moisture := 0.0
## Current temperature of this object in Celsius.
var temp_c := 16.0
## Effectiveness after temperature abuse, 1 = pristine. Has a per-class floor.
var potency := 1.0
## Weapons: carbon buildup 0..1, lubricant type and amount, current stoppage,
## and the charge of an electronic optic's battery.
var fouling := 0.1
var lube := "general"
var lube_level := 0.7
var jam := ""
var battery := 1.0
## On AR attachments both charge and optical condition belong to this exact
## part. The integrated thermal optic keeps these fields on the rifle.
var optic := 1.0
var ar: Dictionary
var ar_boot := 0.0
## Physical children. Weapon slots use WeaponParts. Wearable mounts accept
## a single leaf item per authored socket and never share weapon records.
var parts: Dictionary = {}
## Keep unrecognized saved records inert. Serialize them back in their original
## slots until the item definition is available again. Never grant substitutes.
var unresolved_parts: Dictionary = {}
## Weapon-local face and stop overrides. Loose parts never carry them.
var rail_positions: Dictionary = {}

static func create(item_id: String, n: int = 1) -> ItemStack:
	var s := ItemStack.new()
	s.uid = _next_uid
	_next_uid += 1
	s.id = item_id
	if AROptic.is_ar(item_id):
		s.ar = AROptic.settings()
	var d: Dictionary = ItemDB.get_def(item_id)
	s.count = clampi(n, 1, max(1, int(d.get("stack", 1))))
	if d.has("medical"):
		s.uses = int(d["medical"].get("uses", 1))
	if d.has("armor"):
		s.durability = float(d["armor"].get("durability", 0))
	if d.get("part", {}).has("durability"):
		s.durability = float(d["part"]["durability"])
	# Vehicle parts keep a condition percentage here; fuel cans keep their litres.
	if d.has("vehicle_part"):
		s.durability = 100.0
	if d.has("fuel"):
		s.durability = float(d["fuel"]["litres"])
	if d.has("container"):
		s.contents = InvGrid.new(int(d["container"]["w"]), int(d["container"]["h"]))
		s.contents.no_containers = bool(d["container"].get("thermal_case", false))
	if d.has("weapon"):
		s.rounds = 0
		var ids := ItemDB.ammo_ids_for_caliber(d["weapon"]["caliber"])
		s.ammo_type = ids[0] if ids.size() > 0 else ""
		for slot in WeaponParts.factory(item_id):
			s.parts[slot] = ItemStack.create(WeaponParts.factory(item_id)[slot])
	return s

func def() -> Dictionary:
	return ItemDB.get_def(id)

func is_thermal_case() -> bool:
	return contents != null and bool(def().get("container", {}).get("thermal_case", false))

static func accepts_module(parent: String, mount: String, child: String) -> bool:
	var d := ItemDB.get_def(child)
	return child in ItemDB.get_def(parent).get("mounts",{}).get(mount,[]) \
		and not d.is_empty() and not d.has("mounts") and not d.has("weapon") and not d.has("part") \
		and int(d.get("stack",1)) == 1

func storage_grids() -> Array:
	var grids := [contents] if contents else []
	if parts and def().has("mounts"):
		for module: ItemStack in parts.values():
			if module.contents:
				grids.append(module.contents)
	return grids

func set_holder(grid: InvGrid) -> void:
	for child in storage_grids():
		child._holder = weakref(grid) if grid and (grid.max_weight > 0.0 or grid._holder != null) else null

## Whether `g` is this stack's grid or a grid nested anywhere inside it.
func holds_grid(g: InvGrid) -> bool:
	for grid in storage_grids():
		if grid == g:
			return true
		for e in grid.entries:
			if e.stack.holds_grid(g):
				return true
	return false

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
	for p in parts.values():
		w += p.total_weight()
	return w

## Trade value including loaded rounds and contents.
func total_value() -> int:
	var v := int(def().get("value", 0)) * count
	if AROptic.is_ar(id):
		v = roundi(v * (0.5 + 0.5 * optic)) - AROptic.recharge_price(self)
	if def().has("medical") and int(def()["medical"].get("uses", 1)) > 1:
		v = int(v * float(uses) / float(def()["medical"]["uses"]))
	if def().has("vehicle_part"):
		v = int(v * clampf(durability / 100.0, 0.1, 1.0))
	if def().has("fuel"):
		v = int(v * (0.2 + 0.8 * durability / float(def()["fuel"]["litres"])))
	if potency < 0.999 and bool(ItemThermal.class_of(id).get("value_scale", false)):
		v = int(v * potency)
	if rounds > 0 and ammo_type != "":
		v += int(ItemDB.get_def(ammo_type).get("value", 0)) * rounds
	if contents != null:
		v += contents.total_value()
	for p in parts.values():
		v += p.total_value()
	return v

## Saved gear and its contents cannot prove a fresh recovery on a later trip.
func mark_brought_in() -> void:
	found_in_raid = false
	for component: ItemStack in parts.values():
		component.mark_brought_in()
	if contents:
		for nested: ItemStack in contents.stacks():
			nested.mark_brought_in()

func can_merge_with(other: ItemStack) -> bool:
	return other != null and other != self and other.id == id and other.raid_origin == raid_origin and max_stack() > 1 and count < max_stack()

## Merges as much of `other` into this stack as fits. Returns the amount moved.
func merge_from(other: ItemStack) -> int:
	if other.id != id or other == self or raid_origin != other.raid_origin:
		return 0
	var moved: int = min(max_stack() - count, other.count)
	# A merged stack holds the average condition of what went into it.
	if moved > 0:
		var share := float(moved) / float(count + moved)
		temp_c = lerpf(temp_c, other.temp_c, share)
		potency = lerpf(potency, other.potency, share)
		moisture = lerpf(moisture, other.moisture, share)
		recovered = recovered or other.recovered
	count += moved
	other.count -= moved
	found_in_raid = found_in_raid or other.found_in_raid
	return moved

func split(n: int) -> ItemStack:
	if n <= 0 or n >= count:
		return null
	var s := ItemStack.create(id, n)
	s.raid_origin = raid_origin
	s.found_in_raid = found_in_raid
	s.recovered = recovered
	s.temp_c = temp_c
	s.potency = potency
	s.moisture = moisture
	count -= n
	return s

func to_dict() -> Dictionary:
	var d := {"id": id, "count": count}
	if market_id!="":
		d.market_id = market_id
	if not service.is_empty():
		d.service = service.duplicate(true)
	if found_in_raid:
		d["fir"] = true
	if rounds > 0:
		d["rounds"] = rounds
	if ammo_type != "":
		d["ammo"] = ammo_type
	if def().has("medical"):
		d["uses"] = uses
	if def().has("armor") or def().get("part", {}).has("durability") or def().has("vehicle_part") or def().has("fuel"):
		d["dur"] = snappedf(durability, 0.01)
	if custom_name != "" and not ItemDB.has_tag(id,"wildlife"):
		d["custom_name"] = custom_name
	if finish != "":
		d["finish"] = finish
	if tag != "":
		d["tag"] = tag
	if not def().has("weapon") and (parts or unresolved_parts):
		d.modules = unresolved_parts.duplicate(true)
		for mount in parts:
			# Member assignment can create a StringName. The preview uses
			# this dictionary directly, before JSON normalises the keys.
			d.modules[String(mount)] = parts[mount].to_dict()
	if contents != null:
		d["contents"] = contents.to_dict()
	if moisture > 0.005:
		d["wet"] = snappedf(moisture, 0.01)
	if potency < 0.999:
		d["pot"] = snappedf(potency, 0.001)
	if is_thermal_case() or def().get("vehicle_part", {}).get("part", "") == "battery":
		d["bat"] = snappedf(battery, 0.001)
	if AROptic.is_ar(id):
		# Sub-percent drain and shot wear must survive repeated short raids.
		d["bat"] = battery
		d["optic"] = optic
		d["ar"] = AROptic.settings(ar)
	if not def().has("weapon") and (is_thermal_case() or not ItemThermal.class_of(id).is_empty()):
		d["tc"] = snappedf(temp_c, 0.1)
	if def().has("weapon"):
		d["tc"] = snappedf(temp_c, 0.1)
		d["foul"] = snappedf(fouling, 0.001)
		d["lube"] = lube
		d["lube_lv"] = snappedf(lube_level, 0.001)
		d["bat"] = snappedf(battery, 0.001)
		if ThermalOptic.fitted(self):
			d["optic"] = snappedf(optic, 0.001)
		if jam != "":
			d["jam"] = jam
		if WeaponParts.moddable(self):
			if def().weapon.has("separated_factory"):
				d["parts_version"] = WeaponParts.parts_version(id)
			if not rail_positions.is_empty():
				d["rail_positions"] = rail_positions.duplicate(true)
			d["parts"] = unresolved_parts.duplicate(true)
			for slot in parts:
				d["parts"][slot] = parts[slot].to_dict()
	return d

const REPLACED_PARTS := {
	"part_red_dot": "part_red_dot_micro",
	"part_holo_sight": "part_holo_compact",
	"part_afg_freedom": "part_grip_angled",
	"part_afg_typewriter": "part_grip_angled",
	"part_afg_jrc1": "part_grip_angled",
	"part_afg_jrc2": "part_grip_angled",
	"part_afg_knuckle": "part_grip_angled",
	"part_vfg_checkered": "part_grip_vertical",
	"part_vfg_bubble": "part_grip_vertical",
}

## Removed equipment must not lock a saved build as an unknown attachment.
## Unrecognized IDs still use the normal recovery path.
const RETIRED_PARTS := [
	"part_aks74u_rail",
	"part_ak_grip_ergo", "part_ak_handguard_long", "part_ak_handguard_polymer",
	"part_ak_handguard_short", "part_ak_railed_cover", "part_ak_side_mount",
	"part_ak_stock_polymer", "part_ak_stock_precision", "part_ak_stock_tactical",
	"part_ak_zenit_rp5", "part_ar_grip_ergo", "part_ar_grip_rubber",
	"part_carry_handle", "part_compensator", "part_flip_sights",
	"part_galil_handguard_long", "part_galil_handguard_polymer", "part_galil_stock_precision",
	"part_grip_folding", "part_handguard_light", "part_handguard_ris",
	"part_handguard_slim", "part_ir_module", "part_laser_light",
	"part_laser_sight", "part_light_high", "part_light_improvised",
	"part_reflex_open", "part_scope_1_4x", "part_scope_1_8x",
	"part_scope_8_16x", "part_slr_can", "part_slr_light",
	"part_stock_padded", "part_stock_precision", "part_stock_skeleton",
	"part_supp_compact", "part_supp_military", "part_supp_oilcan",
	"part_supp_precision", "part_suppressor", "part_weapon_light",
]

static func migrate_loadout(saved_id: String, records: Dictionary) -> Dictionary:
	var carbine := saved_id == "rifle_m4_carbine"
	var factory := WeaponParts.factory("rifle_slr" if carbine else saved_id)
	var result := {}
	if carbine:
		for key in factory:
			result[key] = {"id":factory[key]}
	for key in records:
		var record = records[key]
		if carbine and key in ["barrel","grip","stock","handguard","rear"]:
			continue
		if record is Dictionary and record.get("id") in RETIRED_PARTS:
			if key == "mount" and saved_id == "rifle_ak47" and records.has("optic"):
				result[key] = {"id":"part_ak_zenit_b13"}
			elif key == "handguard" and saved_id == "rifle_ak47" and (records.has("under") or records.has("cover")):
				result[key] = {"id":"part_ak_zenit_liderhg"}
			elif factory.has(key):
				result[key] = {"id":factory[key]}
			continue
		result[key] = record
	return result

static func from_dict(d: Dictionary) -> ItemStack:
	var saved_id: String = d.get("id", "")
	var item_id: String = "rifle_slr" if saved_id == "rifle_m4_carbine" else REPLACED_PARTS.get(saved_id, saved_id)
	if not ItemDB.has(item_id):
		push_warning("ItemStack: cannot instantiate unknown item id '%s'" % item_id)
		return null
	var s := ItemStack.create(item_id, int(d.get("count", 1)))
	s.market_id = d.get("market_id","")
	if d.has("service") and not s.market_id.is_empty() and preload("res://scripts/inventory/service_record.gd").tracks(s.def()):
		s.service = preload("res://scripts/inventory/service_record.gd").restore(d.service)
	s.found_in_raid = bool(d.get("fir", false))
	s.rounds = int(d.get("rounds", 0))
	if d.has("ammo") and ItemDB.has(d["ammo"]):
		s.ammo_type = d["ammo"]
	if d.has("uses"):
		s.uses = int(d["uses"])
	if d.has("dur"):
		s.durability = float(d["dur"])
	s.custom_name = String(d.get("custom_name", ""))
	s.finish = String(d.get("finish", ""))
	s.tag = String(d.get("tag", ""))
	if not s.tag.is_empty() and ItemDB.has_tag(item_id,"wildlife"):
		s.custom_name = preload("res://scripts/wildlife/field_tag.gd").label(item_id,s.tag)
	if d.has("contents") and s.contents != null:
		s.contents = InvGrid.from_dict(d["contents"])
		s.contents.no_containers = s.is_thermal_case()
	s.potency = clampf(float(d.get("pot", 1.0)), 0.0, 1.0)
	s.moisture = clampf(float(d.get("wet", 0.0)), 0.0, 1.0)
	s.temp_c = float(d.get("tc", s.temp_c))
	s.fouling = clampf(float(d.get("foul", s.fouling)), 0.0, 1.0)
	s.lube = String(d.get("lube", s.lube))
	s.lube_level = clampf(float(d.get("lube_lv", s.lube_level)), 0.0, 1.0)
	s.battery = clampf(float(d.get("bat", s.battery)), 0.0, 1.0)
	s.optic = clampf(float(d.get("optic", s.optic)), 0.0, 1.0)
	if AROptic.is_ar(item_id):
		s.ar = AROptic.settings(d.get("ar"))
	s.jam = String(d.get("jam", ""))
	if not s.def().has("weapon") and d.get("modules") is Dictionary:
		for mount in d.modules:
			var record = d.modules[mount]
			if not (mount is String and record is Dictionary and record.get("id") is String \
					and accepts_module(item_id,mount,record.id) and not record.has("modules")):
				s.unresolved_parts[mount] = record
				continue
			var container: Dictionary = ItemDB.get_def(record.id).get("container",{})
			if container and (not record.get("contents") is Dictionary or record.contents.get("w") != container.w \
					or record.contents.get("h") != container.h or record.contents.get("bulky",false)):
				s.unresolved_parts[mount] = record
				continue
			s.parts[mount] = ItemStack.from_dict(record)
	# A saved build is exact: an empty slot stays empty.
	if WeaponParts.moddable(s) and d.get("parts") is Dictionary:
		s.parts.clear()
		var records := migrate_loadout(saved_id, d.parts)
		for slot in records:
			var record = records[slot]
			if not record is Dictionary or not record.get("id") is String or not ItemDB.get_def(REPLACED_PARTS.get(record.id,record.id)).has("part"):
				s.unresolved_parts[slot] = record
				push_warning("ItemStack: preserving unknown attachment on %s in %s" % [item_id,slot])
				continue
			var p := ItemStack.from_dict(record)
			if slot == "optic" and not d.parts.has("magnifier") and p != null and p.id == "part_magnifier_3x":
				# Previous saves used the magnifier as the entire optic.
				s.parts.optic = ItemStack.create("part_red_dot_micro")
				s.parts.magnifier = p
				continue
			if p != null and WeaponParts.part_of(p).get("slot", "") == slot:
				s.parts[slot] = p
			else:
				s.unresolved_parts[slot] = record
				push_warning("ItemStack: preserving misplaced attachment on %s in %s" % [item_id,slot])
		if int(d.get("parts_version", 0)) < WeaponParts.parts_version(s.id) and s.def().weapon.has("separated_factory"):
			var ids := {}
			for slot in s.unresolved_parts:
				ids[slot] = ""
			for slot in s.parts:
				ids[slot] = s.parts[slot].id
			var missing := WeaponParts.legacy_factory(s.id, ids, int(d.get("parts_version", 0)))
			for slot in missing:
				var factory_part := ItemStack.create(missing[slot])
				factory_part.found_in_raid = s.found_in_raid
				s.parts[slot] = factory_part
		if d.has("rail_positions") and WeaponParts.Rails.well_formed(d.rail_positions):
			s.rail_positions = WeaponParts.Rails.resolve(s.id,s.parts,d.rail_positions).positions
	return s
