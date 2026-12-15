class_name ScavInventory
extends RefCounted
## The real inventory of one scav record. It lives as long as the record, whether or not the
## scav has a body, so looting, eating, healing and shooting offscreen move and spend real
## item stacks, and a body or corpse later carries exactly what is left. The native
## simulation reads only the summary from supplies(); every change goes through here.

## Pockets and chest rig, before any backpack.
const POCKETS := Vector2i(5, 3)
## Starting supplies a scav may carry, rolled from its seed: [item id, chance].
const KIT := [["food_ration", 0.45], ["drink_water", 0.5], ["med_bandage", 0.45], ["med_kit", 0.15]]
## Feature kinds, in the order of the native ItemKind enum (core/inventory.h).
enum Kind { WEAPON, AMMO, MED, BANDAGE, FOOD, WATER, ARMOR, HELMET, VALUABLE, OTHER }
## Native item use kinds (USE_ITEM i0 and CONSUME i0).
enum Use { HEAL, BANDAGE, FOOD, WATER }

var look := ""
var weapon: ItemStack
var spares: Array[ItemStack] = []
var helmet: ItemStack
var gear: Array[ItemStack] = []
var pack: InvGrid
## Bumped on every change, so a body can tell when to refresh what it shows.
var version := 0

## A scav's starting kit from its seed: the same seed always gives the same look and items.
static func outfit(seed_value: int, redline: bool) -> ScavInventory:
	var inv := ScavInventory.new()
	inv.look = Redline.look_for(seed_value) if redline else ScavModel.kind_for(seed_value)
	if redline:
		for id: String in Redline.OUTFITS[inv.look]:
			if ItemDB.category(id) == "helmet":
				inv.helmet = ItemStack.create(id)
			else:
				inv.gear.append(ScavGear.make(seed_value, id))
	else:
		var helmet_id := Helmet.roll(seed_value, inv.look)
		if not helmet_id.is_empty():
			inv.helmet = ItemStack.create(helmet_id)
		for id in ScavGear.roll(seed_value, inv.look):
			inv.gear.append(ScavGear.make(seed_value, id))
	return inv

static func roll(seed_value: int, weapon_id: String, redline := false) -> ScavInventory:
	var inv := outfit(seed_value, redline)
	inv._size_pack()
	if weapon_id != "":
		inv.weapon = ItemStack.create(weapon_id)
		var w: Dictionary = inv.weapon.def().get("weapon", {})
		var ammo_ids := ItemDB.ammo_ids_for_caliber(String(w.get("caliber", "")))
		if not ammo_ids.is_empty():
			inv.weapon.ammo_type = String(ammo_ids[0])
			inv.weapon.rounds = int(w.get("mag", 1))
			inv.add_ammo(inv.weapon.ammo_type, inv.weapon.rounds * 2)
	var r := RandomNumberGenerator.new()
	r.seed = hash("kit-%d" % seed_value)
	for entry in KIT:
		if ItemDB.has(entry[0]) and r.randf() < float(entry[1]):
			inv.pack.add_auto(ItemStack.create(entry[0]))
	return inv

func _size_pack() -> void:
	var w := POCKETS.x
	var h := POCKETS.y
	for g in gear:
		var c: Dictionary = g.def().get("container", {})
		if not c.is_empty():
			# A backpack adds its own rows; the grid stays one block for simplicity.
			w = maxi(w, int(c.get("w", 0)))
			h += int(c.get("h", 0))
	var old := pack
	pack = InvGrid.new(w, h)
	if old != null:
		for s in old.stacks():
			pack.add_auto(s)

func add_ammo(ammo_id: String, n: int) -> int:
	if n <= 0 or not ItemDB.has(ammo_id):
		return 0
	var per := int(ItemDB.get_def(ammo_id).get("stack", 60))
	var left := n
	while left > 0:
		var s := ItemStack.create(ammo_id, mini(left, per))
		if not pack.add_auto(s):
			break
		left -= s.count
	version += 1
	return n - left

## Compatible rounds outside the weapon.
func reserve() -> int:
	if weapon == null or weapon.ammo_type == "":
		return 0
	var n := 0
	for s in pack.stacks():
		if s.id == weapon.ammo_type or _fits(s.id):
			n += s.count
	return n

func _fits(ammo_id: String) -> bool:
	if weapon == null:
		return false
	var cal := String(weapon.def().get("weapon", {}).get("caliber", ""))
	return ItemDB.category(ammo_id) == "ammo" and ItemDB.ammo_ids_for_caliber(cal).has(ammo_id)

func mag_cap() -> int:
	return int(weapon.def().get("weapon", {}).get("mag", 1)) if weapon != null else 0

## Fills the magazine from carried rounds. Returns how many moved.
func reload() -> int:
	if weapon == null:
		return 0
	var need := mag_cap() - weapon.rounds
	if need <= 0:
		return 0
	var moved := 0
	for s in pack.stacks().duplicate():
		if moved >= need:
			break
		if not (s.id == weapon.ammo_type or _fits(s.id)):
			continue
		if weapon.rounds - moved > 0 and s.id != weapon.ammo_type:
			continue # never mix ammunition types in one magazine
		var take := mini(need - moved, s.count)
		weapon.ammo_type = s.id
		s.count -= take
		moved += take
		if s.count <= 0:
			pack.remove(s)
	weapon.rounds += moved
	version += 1
	return moved

func spend(rounds: int) -> void:
	if weapon == null:
		return
	weapon.rounds = maxi(0, weapon.rounds - rounds)
	version += 1

## How good a weapon is for this scav to fight with, 0..1. The same rule rates every weapon,
## so the native side compares like with like.
static func weapon_score(stack: ItemStack) -> float:
	if stack == null:
		return 0.0
	var w: Dictionary = stack.def().get("weapon", {})
	if w.is_empty():
		return 0.0
	var ammo := ItemDB.ammo_ids_for_caliber(String(w.get("caliber", "")))
	var dmg := 40.0
	if not ammo.is_empty():
		dmg = float(ItemDB.ammo(String(ammo[0])).get("damage", 40.0))
	var rpm := float(w.get("rpm", 400.0))
	var auto := 1.0 if String(w.get("mode", "semi")) != "semi" else 0.6
	var dps := dmg * minf(rpm, 900.0) / 60.0 * auto
	var cond := clampf(stack.durability / 100.0, 0.3, 1.0) if stack.durability > 0.0 else 1.0
	return clampf(dps / 700.0, 0.05, 1.0) * cond

func best_spare() -> ItemStack:
	var best: ItemStack = null
	var best_v := 0.0
	for s in spares:
		var v := weapon_score(s)
		if _has_ammo_for(s) and v > best_v:
			best_v = v
			best = s
	return best

func _has_ammo_for(s: ItemStack) -> bool:
	if s.rounds > 0:
		return true
	var cal := String(s.def().get("weapon", {}).get("caliber", ""))
	var ids := ItemDB.ammo_ids_for_caliber(cal)
	for st in pack.stacks():
		if ids.has(st.id):
			return true
	return false

## Swaps in the best usable spare when it beats the weapon in hand. Returns true on a swap.
func equip_best() -> bool:
	var best := best_spare()
	if best == null:
		return false
	if weapon != null and weapon_score(best) <= weapon_score(weapon) * 1.1 and weapon.rounds + reserve() > 0:
		return false
	spares.erase(best)
	if weapon != null:
		spares.append(weapon)
	weapon = best
	if weapon.ammo_type == "":
		var ids := ItemDB.ammo_ids_for_caliber(String(weapon.def().get("weapon", {}).get("caliber", "")))
		if not ids.is_empty():
			weapon.ammo_type = String(ids[0])
	if weapon.rounds <= 0:
		reload()
	version += 1
	return true

func _first(kinds: Array) -> ItemStack:
	for s in pack.stacks():
		if kinds.has(kind_of(s)):
			return s
	return null

## Uses one item of a native use kind. Returns its effect, or an empty dictionary.
func consume(use: int) -> Dictionary:
	var want: Array = []
	match use:
		Use.HEAL: want = [Kind.MED, Kind.BANDAGE]
		Use.BANDAGE: want = [Kind.BANDAGE, Kind.MED]
		Use.FOOD: want = [Kind.FOOD, Kind.WATER]
		Use.WATER: want = [Kind.WATER, Kind.FOOD]
	var s := _first(want)
	if s == null:
		return {}
	var d := s.def()
	var med: Dictionary = d.get("medical", {})
	var food: Dictionary = d.get("consumable", {})
	var effect := {
		"id": s.id,
		"heal": float(med.get("heal", 0.0)),
		"stop_bleed": bool(med.get("stop_bleed", false)),
		"energy": float(food.get("energy", 0.0)),
		"hydration": float(food.get("hydration", 0.0)),
		"kind": use,
	}
	if s.uses > 1:
		s.uses -= 1
	else:
		s.count -= 1
		if s.count <= 0:
			pack.remove(s)
	version += 1
	return effect

static func kind_of(s: ItemStack) -> int:
	var d := s.def()
	match ItemDB.category(s.id):
		"weapon": return Kind.WEAPON
		"ammo": return Kind.AMMO
		"medical":
			return Kind.MED if float(d.get("medical", {}).get("heal", 0.0)) > 0.0 else Kind.BANDAGE
		"food":
			var c: Dictionary = d.get("consumable", {})
			return Kind.WATER if float(c.get("hydration", 0.0)) > float(c.get("energy", 0.0)) else Kind.FOOD
		"armor", "rig": return Kind.ARMOR
		"helmet": return Kind.HELMET
		"valuable", "electronics", "biological": return Kind.VALUABLE
	return Kind.OTHER

## The feature row the native InventoryEvaluator scores (layout in core/inventory.h).
func features(s: ItemStack) -> Array:
	var k := kind_of(s)
	var d := s.def()
	var compatible := 0.0
	if k == Kind.AMMO:
		compatible = 1.0 if _fits(s.id) else 0.0
	elif k == Kind.WEAPON:
		compatible = 1.0 if _has_ammo_for(s) else 0.0
	var armor := 0.0
	if k == Kind.ARMOR or k == Kind.HELMET:
		armor = 0.5 if ItemDB.category(s.id) != "rig" else 0.15
	var cond := clampf(s.durability / 100.0, 0.0, 1.0) if s.durability > 0.0 else 1.0
	return [k, float(s.total_value()), float(int(d.get("w", 1)) * int(d.get("h", 1))), compatible, weapon_score(s) if k == Kind.WEAPON else 0.0, armor, cond]

func free_cells() -> int:
	var used := 0
	for e in pack.entries:
		var d: Dictionary = e.stack.def()
		used += int(d.get("w", 1)) * int(d.get("h", 1))
	return maxi(0, pack.width * pack.height - used)

func count_kind(k: int) -> int:
	var n := 0
	for s in pack.stacks():
		if kind_of(s) == k:
			n += s.count
	return n

## What the native simulation reads.
func supplies() -> Dictionary:
	var w: Dictionary = weapon.def().get("weapon", {}) if weapon != null else {}
	var dmg := 40.0
	if weapon != null and weapon.ammo_type != "":
		dmg = float(ItemDB.ammo(weapon.ammo_type).get("damage", 40.0))
	var alt := best_spare()
	var armor := 0.0
	for g in gear:
		if ItemDB.category(g.id) == "armor":
			armor = 0.5
	var value := pack.total_value()
	for s in spares:
		value += s.total_value()
	return {
		"has_weapon": weapon != null,
		"weapon_auto": String(w.get("mode", "semi")) != "semi",
		"mag": weapon.rounds if weapon != null else 0,
		"mag_cap": mag_cap(),
		"reserve": reserve(),
		"meds": count_kind(Kind.MED),
		"bandages": count_kind(Kind.BANDAGE),
		"food": count_kind(Kind.FOOD),
		"water": count_kind(Kind.WATER),
		"free_cells": free_cells(),
		"total_cells": pack.width * pack.height,
		"value": value,
		"weapon_cond": 1.0,
		"weapon_damage": dmg,
		"weapon_rpm": float(w.get("rpm", 400.0)),
		"weapon_score": weapon_score(weapon),
		"alt_weapon_score": weapon_score(alt) if alt != null else 0.0,
		"armor": armor,
		"helmet": 0.5 if helmet != null else 0.0,
	}

## Takes up to `most` items from `source`, best first by the native scores, while they fit.
## Weapons go to the spares (one at most), armour and helmets are worn if better. Returns
## [items moved, value moved].
func take_from(source: InvGrid, scores: PackedFloat32Array, candidates: Array, most: int) -> Array:
	var order: Array = []
	for i in candidates.size():
		order.append(i)
	order.sort_custom(func(a, b): return scores[a] > scores[b])
	var moved := 0
	var value := 0
	for i in order:
		if moved >= most or scores[i] < 0.12:
			break
		var s: ItemStack = candidates[i]
		if not source.contains(s):
			continue
		var k := kind_of(s)
		var took := false
		if k == Kind.WEAPON:
			if spares.size() < 1:
				source.remove(s)
				spares.append(s)
				took = true
		elif k == Kind.HELMET and helmet == null and not Redline.OUTFITS.has(look):
			source.remove(s)
			helmet = s
			took = true
		elif pack.can_fit(s):
			source.remove(s)
			took = pack.add_auto(s)
			if not took:
				source.add_auto(s)
		if took:
			s.found_in_raid = true
			moved += 1
			value += s.total_value()
	if moved > 0:
		version += 1
	return [moved, value]

## Every stack the scav carries, for a corpse: weapon first, then gear, helmet, spares, pack.
func all_stacks() -> Array:
	var out: Array = []
	if weapon != null:
		out.append(weapon)
	for g in gear:
		out.append(g)
	if helmet != null:
		out.append(helmet)
	out.append_array(spares)
	out.append_array(pack.stacks())
	return out
