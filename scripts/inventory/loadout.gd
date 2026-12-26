class_name Loadout
extends RefCounted
## What the player wears and carries into a raid: equipment slots, pockets,
## the grids provided by an equipped rig/backpack, and one hand-carried bulky item.

signal changed

const LEGACY_SLOTS := ["primary", "secondary", "helmet", "armor", "rig", "backpack", "head", "base", "outer", "gloves"]
const SLOTS := LEGACY_SLOTS + ["legs", "boots", "belt"]
const CLOTHING_SLOTS := ["head", "base", "outer", "gloves", "legs", "boots", "belt"]
const SLOT_LABEL := {"primary": "Primary", "secondary": "Sidearm", "helmet": "Helmet", "armor": "Body Armor", "rig": "Chest Rig", "backpack": "Backpack", "hands": "Hands", "head": "Headwear", "base": "Base Layer", "outer": "Outerwear", "gloves": "Gloves", "legs":"Trousers", "boots":"Boots", "belt":"Belt"}

var slots: Dictionary = {}
var pockets: InvGrid
## Bulky salvage held in both hands (weapon holstered while carried).
var hands: ItemStack = null

func _init() -> void:
	for s in SLOTS:
		slots[s] = null
	pockets = InvGrid.new(4, 1)
	pockets.changed.connect(_on_child_changed)

func get_slot(slot: String) -> ItemStack:
	if slot == "hands":
		return hands
	return slots.get(slot)

## For clothing effects a helmet-mounted mask occupies the otherwise
## exclusive head layer. Inventory ownership stays with the helmet.
func worn_layer(slot: String) -> ItemStack:
	if slot == "head" and not slots.head and slots.helmet:
		return slots.helmet.parts.get("face")
	return slots.get(slot)

## Why a stack cannot go into a slot, or "" if it can. Helmet and headwear are mutually exclusive.
func refusal(slot: String, stack: ItemStack) -> String:
	if slot == "helmet" and stack.def().get("category") == "helmet" and slots["head"] != null:
		return "Take off your headwear first"
	if slot == "head" and String(stack.def().get("clothing", {}).get("slot", "")) == "head" and slots["helmet"] != null:
		return "Take off your helmet first"
	return ""

func slot_accepts(slot: String, stack: ItemStack) -> bool:
	if stack == null:
		return false
	var d := stack.def()
	if refusal(slot, stack) != "":
		return false
	match slot:
		"primary", "secondary":
			return d.has("weapon") and (d["weapon"]["slot"] == slot or slot == "primary")
		"helmet":
			return d.get("category") == "helmet"
		"armor":
			return d.get("category") == "armor"
		"rig":
			return d.get("category") == "rig"
		"backpack":
			return d.get("category") == "backpack"
		"hands":
			return ItemDB.is_bulky(stack.id)
		"head", "base", "outer", "gloves", "legs", "boots", "belt":
			return String(d.get("clothing", {}).get("slot", "")) == slot
	return false

## Whether this exact stack is still worn or carried.
func holds(stack: ItemStack) -> bool:
	return all_stacks_flat().has(stack)

## Puts a stack into an empty slot. Returns false if the slot is occupied or incompatible.
func equip(slot: String, stack: ItemStack) -> bool:
	if not slot_accepts(slot, stack) or get_slot(slot) != null:
		return false
	if slot == "hands":
		hands = stack
	else:
		slots[slot] = stack
		watch(stack,true)
	changed.emit()
	return true

func unequip(slot: String) -> ItemStack:
	var s := get_slot(slot)
	if s == null:
		return null
	if slot == "hands":
		hands = null
	else:
		slots[slot] = null
		watch(s,false)
	changed.emit()
	return s

func watch(stack: ItemStack, active: bool) -> void:
	for grid in stack.storage_grids():
		if active != grid.changed.is_connected(_on_child_changed):
			if active:
				grid.changed.connect(_on_child_changed)
			else:
				grid.changed.disconnect(_on_child_changed)

func _on_child_changed() -> void:
	changed.emit()

## Carried grids in the order the UI shows them.
func carried_grids() -> Array:
	var out := [pockets]
	for slot in ["rig", "backpack", "belt"]:
		var s: ItemStack = slots[slot]
		if s:
			out.append_array(s.storage_grids())
	# Thermal cases carried in those grids stay reachable.
	for i in out.size():
		for e in out[i].entries:
			if e.stack.is_thermal_case():
				out.append(e.stack.contents)
	return out

## Every carried grid plus grids nested inside carried containers, each listed once.
func all_grids() -> Array:
	var out := []
	var seen := {}
	var pending := carried_grids().duplicate()
	while not pending.is_empty():
		var g: InvGrid = pending.pop_front()
		if g == null or seen.has(g):
			continue
		seen[g] = true
		out.append(g)
		for e in g.entries:
			pending.append_array(e.stack.storage_grids())
	return out

## Display title for one of carried_grids().
func grid_title(g: InvGrid) -> String:
	if g == pockets:
		return "Pockets"
	if slots.rig != null and g == slots.rig.contents:
		return "Chest Rig"
	if slots.backpack != null and g == slots.backpack.contents:
		return "Backpack"
	for slot in ["belt","backpack"]:
		if slots[slot]:
			for part: ItemStack in slots[slot].parts.values():
				if part.contents == g:
					return SLOT_LABEL[slot]+" · "+ItemDB.display_name(part.id)
	for owner_grid in carried_grids():
		if owner_grid == null:
			continue
		for e in owner_grid.entries:
			if e.stack.contents == g:
				return ItemDB.display_name(e.stack.id)
	return "Container"

func _grids_for(stack: ItemStack) -> Array:
	var cat: String = stack.def().get("category", "")
	var rig: InvGrid = slots["rig"].contents if slots["rig"] != null else null
	var bag: InvGrid = slots["backpack"].contents if slots["backpack"] != null else null
	var order := []
	if cat in ["ammo", "medical", "treatment"]:
		order = [rig, pockets, bag]
	else:
		order = [bag, pockets, rig]
	for slot in ["belt","backpack"]:
		if slots[slot]:
			for part: ItemStack in slots[slot].parts.values():
				if part.contents:
					order.append(part.contents)
	return order.filter(func(g): return g != null)

## Auto-stores a picked-up stack. Returns true if it was fully stored.
func add_auto(stack: ItemStack) -> bool:
	if ItemDB.is_bulky(stack.id):
		return equip("hands", stack)
	# Empty slot? Equip weapons/armor/bags directly, like grabbing gear off a shelf.
	for slot in SLOTS:
		if slots[slot] == null and slot_accepts(slot, stack) and (stack.contents == null or stack.contents.is_empty()):
			if slot == "primary" and stack.def().has("weapon") and stack.def()["weapon"]["slot"] == "secondary" and slots["secondary"] == null:
				continue
			return equip(slot, stack)
	var grids := _grids_for(stack)
	# Merge pass across all grids first so stacks consolidate.
	if stack.max_stack() > 1:
		for g in grids:
			for e in g.entries:
				if e.stack.can_merge_with(stack):
					e.stack.merge_from(stack)
					if stack.count <= 0:
						g.changed.emit()
						return true
	for g in grids:
		var spot: Dictionary = g.find_space(stack)
		if not spot.is_empty():
			return g.place(stack, spot.pos, spot.rot)
	return false

func can_store(stack: ItemStack) -> bool:
	if ItemDB.is_bulky(stack.id):
		return hands == null
	for slot in SLOTS:
		if slots[slot] == null and slot_accepts(slot, stack):
			return true
	for g in _grids_for(stack):
		if g.can_fit(stack):
			return true
	return false

func count_item(item_id: String) -> int:
	var n := 0
	for g in carried_grids():
		n += g.count_of(item_id)
	return n

func take_item(item_id: String, n: int, origins = null) -> int:
	var taken := 0
	for g in carried_grids():
		if taken >= n:
			break
		taken += g.take(item_id, n - taken, origins)
	return taken

## First carried stack matching a predicate (used for quick-use medical).
func find_stack(pred: Callable) -> ItemStack:
	for g in carried_grids():
		for e in g.entries:
			if pred.call(e.stack):
				return e.stack
	return null

func remove_stack(stack: ItemStack) -> bool:
	for g in all_grids():
		if g.remove(stack):
			return true
	for slot in SLOTS:
		if slots[slot] == stack:
			unequip(slot)
			return true
	if hands == stack:
		unequip("hands")
		return true
	return false

func total_weight() -> float:
	var w := pockets.total_weight()
	for slot in SLOTS:
		if slots[slot] != null:
			w += slots[slot].total_weight()
	if hands != null:
		w += hands.total_weight()
	return w

func total_value() -> int:
	var v := pockets.total_value()
	for slot in SLOTS:
		if slots[slot] != null:
			v += slots[slot].total_value()
	if hands != null:
		v += hands.total_value()
	return v

## Every top-level stack plus the contents of carried containers (for results/loss summaries).
func all_stacks_flat() -> Array:
	var out := []
	for slot in SLOTS:
		if slots[slot] != null:
			out.append(slots[slot])
	if hands != null:
		out.append(hands)
	for g in all_grids():
		out.append_array(g.stacks())
	return out

func is_empty() -> bool:
	return all_stacks_flat().is_empty()

func clear() -> void:
	for slot in SLOTS:
		if slots[slot]:
			watch(slots[slot],false)
		slots[slot] = null
	hands = null
	pockets.clear()
	changed.emit()

func to_dict() -> Dictionary:
	var d := {"pockets": pockets.to_dict()}
	for slot in SLOTS:
		if slots[slot] != null:
			d[slot] = slots[slot].to_dict()
	if hands != null:
		d["hands"] = hands.to_dict()
	return d

static func from_dict(d: Dictionary) -> Loadout:
	var l := Loadout.new()
	if d.has("pockets"):
		var p := InvGrid.from_dict(d["pockets"])
		for e in p.entries:
			l.pockets.place(e.stack, e.pos, e.rot)
	for slot in SLOTS + ["hands"]:
		if d.has(slot):
			var s := ItemStack.from_dict(d[slot])
			if s != null:
				l.equip(slot, s)
	return l
