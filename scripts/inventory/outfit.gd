extends RefCounted
## One bunker fitting session. Slots hold live references for selection only.
## A stored recipe has type IDs and weapon designs, never serialized possessions.
const Order := preload("res://scripts/gunsmith/order.gd")
const DYES := {"Issue":0,"Moss":0,"Clay":0,"Slate":0,"Riverbed":1,"Night pine":5}
const REGIONS := ["Jacket","Trousers","Gloves"]
var original: Dictionary
var slots: Dictionary
var dyes: Dictionary
var missing := {}
var history := []
var partial := false
var committing := false

static func allowed() -> bool:
	return Coop.authority() and not Profile.raid_in_progress and not Profile.coop_pending

static func unlocked(id: String) -> bool:
	return DYES.has(id) and int(Profile.stats.get("extracts",0)) >= DYES[id]

static func colors() -> Dictionary:
	var stored = Profile.wardrobe.get("dyes")
	var out := {}
	if stored is Dictionary:
		for k in REGIONS:
			if stored.get(k) is String and unlocked(stored[k]):
				out[k] = stored[k]
	return out

func _init() -> void:
	reset()

func reset() -> void:
	original = Profile.loadout.slots.duplicate()
	slots = original.duplicate()
	dyes = colors()
	missing = {}
	partial = false
	history.clear()

func dirty() -> bool:
	return slots != original or dyes != colors()

func _remember() -> void:
	history.append([slots.duplicate(),dyes.duplicate(),missing.duplicate()])
	partial = false

func undo() -> void:
	if history.is_empty():
		return
	var entry: Array = history.pop_back()
	slots = entry[0]
	dyes = entry[1]
	missing = entry[2]
	partial = false

func tint(region: String, id: String) -> void:
	if region in REGIONS and unlocked(id):
		if dyes.get(region,"Issue") == id and not missing.has(region):
			return
		_remember()
		if id == "Issue":
			dyes.erase(region)
		else:
			dyes[region] = id
		missing.erase(region)

func sources() -> Array:
	# Physical storage only. Exclude carried grids so a pack change cannot
	# move the source of a second selection or change a nested weight limit.
	return BuildInventory.new(Profile).sources().filter(func(s): return s.kind != "carried")

func options(slot: String) -> Array:
	var out := []
	var probe := Loadout.new()
	if original[slot]:
		out.append([original[slot],"Equipped"])
	for src in sources():
		for item in src.grid.stacks():
			if probe.slot_accepts(slot,item):
				out.append([item,src.label])
	return out

func choose(slot: String, item: ItemStack) -> String:
	var probe := Loadout.new()
	probe.slots = slots.duplicate()
	if item and not probe.slot_accepts(slot,item):
		var why := probe.refusal(slot,item)
		return why if why != "" else "Wrong equipment slot"
	if item and item in slots.values() and slots[slot] != item:
		return "Already selected in another slot"
	_remember()
	slots[slot] = item
	missing.erase(slot)
	return ""

func recipe(title: String) -> Dictionary:
	var ids := {}
	var designs := {}
	for k in slots:
		var item: ItemStack = slots[k]
		ids[k] = item.id if item else ""
		if WeaponParts.moddable(item):
			designs[k] = Order.design(item)
	return {"title":title.strip_edges().left(36),"ids":ids,"weapons":designs,"dyes":dyes.duplicate()}

func recall(entry) -> String:
	if not entry is Dictionary or not entry.get("ids") is Dictionary or not entry.get("weapons") is Dictionary or not entry.get("dyes") is Dictionary:
		return "Incomplete recipe"
	if entry.ids.size() != Loadout.SLOTS.size():
		return "Unknown recipe format"
	for k in Loadout.SLOTS:
		if not entry.ids.get(k) is String:
			return "Invalid equipment request"
	for k in entry.weapons:
		if k not in ["primary","secondary"] or not Order.valid(entry.weapons[k]) or entry.weapons[k].id != entry.ids[k]:
			return "Invalid weapon request"
	_remember()
	slots = original.duplicate()
	missing = {}
	dyes = colors()
	for k in entry.dyes:
		var dye = entry.dyes[k]
		if k in REGIONS and dye is String and unlocked(dye):
			dyes[k] = dye
		else:
			missing[str(k)] = "Finish locked or retired"
	for k in Loadout.SLOTS:
		var id: String = entry.ids[k]
		if id == "":
			slots[k] = null
			continue
		var design: Dictionary = entry.weapons.get(k,{})
		if design:
			design = Order.migrate_design(design)
			id = design.id
		var issue := "Missing " + ItemDB.display_name(id) if ItemDB.has(id) else "Retired " + id
		var match_item: ItemStack
		for pair in options(k):
			var item: ItemStack = pair[0]
			if item.id != id or (slots[k] != item and slots.values().has(item)):
				continue
			if design and Order.design(item) != design:
				issue = "Different build · " + ItemDB.display_name(id)
				continue
			if WeaponParts.moddable(item) and design.is_empty():
				issue = "Missing weapon design"
				break
			if match_item:
				issue = "Choose a specific " + ItemDB.display_name(id)
				break
			match_item = item
			issue = ""
			if item == original[k]:
				break
		if issue == "":
			slots[k] = match_item
		if issue != "":
			missing[k] = issue
	# Do not remove the opposite head layer for a missing replacement.
	for k in ["head","helmet"]:
		if missing.has(k):
			var other := "helmet" if k == "head" else "head"
			if not slots[other]:
				slots[other] = original[other]
	return ""

func stats(selection: Dictionary) -> Array:
	var l := Loadout.new()
	l.slots = selection
	l.pockets = Profile.loadout.pockets
	l.hands = Profile.loadout.hands
	var clothes := ThermalBody.Clothing.new()
	var worn := []
	for k in ThermalBody.WORN_SLOTS:
		if selection[k]:
			worn.append(selection[k])
	ThermalBody.combine(worn,clothes)
	var cells := 0
	for g in l.carried_grids():
		cells += g.width * g.height
	var armor: ItemStack = selection.armor
	return [l.total_weight(),cells,clothes.clo,int(armor.def().armor["class"]) if armor else 0]

func plan() -> Dictionary:
	var r := {"error":"","take":{},"put":[],"returns":[]}
	if not allowed() or original != Profile.loadout.slots:
		r.error = "Equipment changed or unavailable. Reset to refresh."
		return r
	if missing and not partial:
		r.error = "Review missing items before applying available changes."
		return r
	var scratch := InvGrid.new(Profile.stash.width,Profile.stash.height)
	scratch.entries = Profile.stash.entries.duplicate()
	scratch.max_weight = Profile.stash.max_weight
	scratch.no_containers = Profile.stash.no_containers
	var probe := Loadout.new()
	probe.slots = slots
	for k in Loadout.SLOTS:
		var item: ItemStack = slots[k]
		if item == original[k]:
			continue
		if original[k]:
			r.returns.append(original[k])
		if not item:
			continue
		if not probe.slot_accepts(k,item) or slots.values().count(item) > 1:
			r.error = "Conflicting equipment · " + Loadout.SLOT_LABEL[k]
			return r
		for src in sources():
			if src.grid.contains(item):
				r.take[item] = src.grid
				if src.grid == Profile.stash:
					scratch.entries.erase(scratch.find_entry(item))
				break
		if not r.take.has(item):
			r.error = "No longer in storage · " + ItemDB.display_name(item.id)
			return r
	for item in r.returns:
		var spot := scratch.find_space(item)
		if spot.is_empty():
			r.error = "Make space in the stash for " + ItemDB.display_name(item.id)
			return r
		var entry := {"stack":item,"pos":spot.pos,"rot":spot.rot}
		scratch.entries.append(entry)
		r.put.append(entry)
	return r

func apply() -> String:
	if committing or not dirty():
		return "No changes"
	var r := plan()
	if r.error != "":
		return r.error
	for id in dyes.values():
		if not id is String or not unlocked(id):
			return "Finish unavailable"
	committing = true
	var l := Profile.loadout
	var before := {}
	var holders := {}
	var old_book := Profile.wardrobe
	for grid in [Profile.stash] + r.take.values():
		if not before.has(grid):
			before[grid] = grid.entries
			grid.entries = grid.entries.duplicate()
	for item in r.take:
		var grid: InvGrid = r.take[item]
		grid.entries.erase(grid.find_entry(item))
		if item.contents:
			holders[item] = item.contents._holder
			item.contents._holder = null
	Profile.stash.entries.append_array(r.put)
	l.slots = slots.duplicate()
	Profile.wardrobe = old_book.duplicate()
	Profile.wardrobe.dyes = dyes.duplicate()
	if not Profile.save():
		Profile.wardrobe = old_book
		l.slots = original.duplicate()
		for item in holders:
			item.contents._holder = holders[item]
		for g in before:
			g.entries = before[g]
		committing = false
		return "Could not save. Nothing moved."
	for item in r.returns:
		if item.contents and Profile.stash.max_weight > 0.0:
			item.contents._holder = weakref(Profile.stash)
		if item.contents and item.contents.changed.is_connected(l._on_child_changed):
			item.contents.changed.disconnect(l._on_child_changed)
	for item in r.take:
		if item.contents and not item.contents.changed.is_connected(l._on_child_changed):
			item.contents.changed.connect(l._on_child_changed)
	reset()
	for g in before:
		g.changed.emit()
	l.changed.emit()
	Profile.changed.emit()
	committing = false
	return ""
