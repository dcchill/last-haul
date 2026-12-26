extends RefCounted
## One bunker fitting session. Slots hold live references for selection only.
## A stored recipe has type IDs and weapon designs, never serialized possessions.
const Order := preload("res://scripts/gunsmith/order.gd")
const DYES := {"Issue":0,"Moss":0,"Clay":0,"Slate":0,"Riverbed":1,"Night pine":5,"Frost":3,"Ash block":2,"Dune":1,"Charcoal":0}
const PATCHES := {"Issue":0,"Rook 07":0,"Switchback":1,"Night Watch":5}
const REGIONS := {"Jacket":"outer","Yoke":"outer","Shirt":"base","Trousers":"legs","Boot leather":"boots",
	"Gloves":"gloves","Carrier":"armor","Carrier patch":"armor","Cover":"helmet","Pack":"backpack","Pack patch":"backpack"}
const MOUNTS := {"face":"Eye & face protection","ears":"Headset","utility":"External storage","radio":"Radio loop"}
var edits := {}
var redo_stack := []
var _shown := {}
var _baseline := {}
var _stored := {}
var _observed := {}

static func supports(region: String, selection: Dictionary) -> bool:
	if region not in REGIONS:
		return false
	var item: ItemStack = selection[REGIONS[region]]
	match REGIONS[region]:
		"armor": return item != null and item.id.begins_with("armor_jcc_pc")
		"helmet": return item != null and item.id.begins_with("helmet_jcc_h")
		"backpack": return item != null and item.id.begins_with("bag_jcc_bp")
		"boots","legs": return true
	return item != null

static func palette(region: String) -> Dictionary:
	if region.ends_with("patch"):
		return PATCHES
	if region in ["Boot leather","Gloves"]:
		return {"Issue":0,"Moss":0,"Clay":0,"Slate":0,"Charcoal":0,"Riverbed":1,"Night pine":5}
	return DYES
var original: Dictionary
var slots: Dictionary
var dyes: Dictionary
var missing := {}
var history := []
var partial := false
var committing := false

static func allowed() -> bool:
	return Coop.authority() and not Profile.raid_in_progress and not Profile.coop_pending

static func unlocked(id: String, region := "") -> bool:
	var options := palette(region)
	return options.has(id) and int(Profile.stats.get("extracts",0)) >= options[id]

static func colors() -> Dictionary:
	var stored = Profile.wardrobe.get("dyes")
	var out := {}
	if stored is Dictionary:
		for k in REGIONS:
			if stored.get(k) is String and unlocked(stored[k],k):
				out[k] = stored[k]
		# Older profiles used the jacket finish on the shirt when worn alone.
		if not Profile.wardrobe.has("fabric_version") and out.has("Jacket") and not out.has("Shirt"):
			out.Shirt = out.Jacket
	return out

func _init() -> void:
	reset()

func reset() -> void:
	original = Profile.loadout.slots.duplicate()
	slots = original.duplicate()
	dyes = colors()
	_stored = dyes.duplicate()
	_baseline = Profile.loadout.to_dict()
	_observed.clear()
	edits = {}
	redo_stack.clear()
	_refresh_shown()
	missing = {}
	partial = false
	history.clear()

# A draft shell never enters storage. It references the actual child grids for
# read-only comparisons, so Loadout remains the only capacity/weight calculator.
func _refresh_shown() -> void:
	var previous := _shown
	_shown = slots.duplicate()
	for k in edits:
		var item: ItemStack = slots[k]
		var shown_item: ItemStack = previous.get(k)
		if shown_item and shown_item.uid == item.uid and shown_item.parts == edits[k]:
			_shown[k] = shown_item
			continue
		var shell := ItemStack.new()
		shell.id = item.id
		shell.uid = item.uid
		shell.contents = item.contents
		shell.moisture = item.moisture
		shell.durability = item.durability
		shell.parts = edits[k]
		_shown[k] = shell

func shown() -> Dictionary:
	return _shown

func dirty() -> bool:
	return slots != original or dyes != _stored or not edits.is_empty()

func _snapshot() -> Array:
	return [slots.duplicate(),dyes.duplicate(),missing.duplicate(),edits.duplicate(true)]

func _remember() -> void:
	history.append(_snapshot())
	redo_stack.clear()
	partial = false

func _step(src: Array, dst: Array) -> void:
	if src.is_empty():
		return
	dst.append(_snapshot())
	var entry: Array = src.pop_back()
	slots = entry[0]
	dyes = entry[1]
	missing = entry[2]
	edits = entry[3]
	_refresh_shown()
	partial = false

func undo() -> void:
	_step(history,redo_stack)

func redo() -> void:
	_step(redo_stack,history)

func modules(k: String, mount: String) -> Array:
	var parent: ItemStack = slots[k]
	var out := []
	if not parent:
		return out
	if parent.parts.has(mount):
		out.append([parent.parts[mount],"Attached"])
	for src in sources():
		for item in src.grid.stacks():
			if ItemStack.accepts_module(parent.id,mount,item.id):
				out.append([item,src.label])
	return out

func _observe(item: ItemStack) -> void:
	if item and not _observed.has(item):
		_observed[item] = item.to_dict()

func _fit(k: String,mount: String,item: ItemStack) -> void:
	var parent: ItemStack = slots[k]
	var next: Dictionary = edits.get(k,parent.parts).duplicate()
	if item:
		_observe(item)
		next[mount] = item
	else:
		next.erase(mount)
	if next == parent.parts:
		edits.erase(k)
	else:
		edits[k] = next
	missing.erase(k+"."+mount)

func fit(k: String,mount: String,item: ItemStack) -> String:
	var parent: ItemStack = slots.get(k)
	if not parent or not parent.def().get("mounts",{}).has(mount):
		return "Select a compatible parent first"
	if parent.unresolved_parts.has(mount):
		return "Unavailable module preserved on this mount"
	if item:
		if not ItemStack.accepts_module(parent.id,mount,item.id) or item.parts or item.unresolved_parts:
			return "Incompatible module"
		if not modules(k,mount).any(func(pair): return pair[0] == item):
			return "Module no longer available"
		for other in _shown:
			if other != k and _shown[other] and _shown[other].parts.values().has(item):
				return "Already fitted to "+Loadout.SLOT_LABEL[other]
	_remember()
	_fit(k,mount,item)
	_refresh_shown()
	return ""

func tint(region: String, id: String) -> void:
	if region in REGIONS and unlocked(id,region):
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
	if item != slots[slot]:
		edits.erase(slot)
		for key in missing.keys():
			if key.begins_with(slot+"."):
				missing.erase(key)
	_observe(item)
	slots[slot] = item
	_refresh_shown()
	missing.erase(slot)
	return ""

func recipe(title: String) -> Dictionary:
	var ids := {}
	var designs := {}
	var mounted := {}
	for k in slots:
		var item: ItemStack = slots[k]
		ids[k] = item.id if item else ""
		if item and item.def().has("mounts"):
			mounted[k] = {}
			for mount in _shown[k].parts:
				mounted[k][mount] = _shown[k].parts[mount].id
		if WeaponParts.moddable(item):
			designs[k] = Order.design(item)
	return {"version":2,"modules":mounted,"title":title.strip_edges().left(36),"ids":ids,"weapons":designs,"dyes":dyes.duplicate()}

func recall(entry) -> String:
	if not entry is Dictionary or not entry.get("ids") is Dictionary or not entry.get("weapons") is Dictionary or not entry.get("dyes") is Dictionary:
		return "Incomplete recipe"
	var legacy: bool = entry.get("version",1) == 1 and entry.ids.size() == Loadout.LEGACY_SLOTS.size()
	var keys: Array = Loadout.LEGACY_SLOTS if legacy else Loadout.SLOTS
	var version = entry.get("version",1)
	if entry.ids.size() != keys.size() or (version != 1 and version != 2) or not entry.get("modules",{}) is Dictionary:
		return "Unknown recipe format"
	for k in keys:
		if not entry.ids.get(k) is String:
			return "Invalid equipment request"
	for k in entry.weapons:
		if k not in ["primary","secondary"] or not Order.valid(entry.weapons[k]) or entry.weapons[k].id != entry.ids[k]:
			return "Invalid weapon request"
	for k in entry.get("modules",{}):
		if k not in ["helmet","backpack","belt"] or not entry.modules[k] is Dictionary:
			return "Invalid module request"
		for mount in entry.modules[k]:
			if not mount is String or not entry.modules[k][mount] is String:
				return "Invalid module request"
	_remember()
	edits = {}
	slots = original.duplicate()
	missing = {}
	dyes = colors() if legacy else {}
	for k in entry.dyes:
		var dye = entry.dyes[k]
		if k in REGIONS and dye is String and unlocked(dye,k):
			dyes[k] = dye
		else:
			missing[str(k)] = "Finish locked or retired"
	if legacy and dyes.has("Jacket"):
		dyes.Shirt = dyes.Jacket
	for k in keys:
		var id: String = entry.ids[k]
		if id == "":
			slots[k] = null
			continue
		var design: Dictionary = entry.weapons.get(k,{})
		if design:
			design = Order.migrate_design(design)
			# JSON decodes whole numbers as floats. Nested dictionary equality
			# is type-sensitive, including discrete rail stops and schema IDs.
			if design.has("parts_version"):
				design.parts_version = int(design.parts_version)
			for stop in design.get("rail_positions",{}).values():
				stop[1] = int(stop[1])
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
			_observe(match_item)
		if issue != "":
			missing[k] = issue
	var used := []
	for k in entry.get("modules",{}):
		var requests: Dictionary = entry.modules[k]
		var parent: ItemStack = slots[k]
		if missing.has(k) or not parent:
			for mount in requests:
				missing[k+"."+mount] = "Missing parent for "+ItemDB.display_name(requests[mount])
			continue
		var mounts: Dictionary = parent.def().get("mounts",{})
		for mount in requests:
			if not mounts.has(mount):
				missing[k+"."+mount] = "Retired mount · "+mount
		for mount in mounts:
			var key: String = k+"."+mount
			if parent.unresolved_parts.has(mount):
				missing[key] = "Unavailable module · "+mount
				continue
			if not requests.has(mount):
				_fit(k,mount,null)
				continue
			var id: String = requests[mount]
			var found := modules(k,mount).filter(func(pair): return pair[0].id == id and not used.has(pair[0]))
			if found.is_empty() or (found.size()>1 and found[0][0] != parent.parts.get(mount)):
				missing[key] = ("Missing or incompatible " if found.is_empty() else "Choose a specific ")+ItemDB.display_name(id)
				continue
			used.append(found[0][0])
			_fit(k,mount,found[0][0])
	# Do not remove the opposite head layer for a missing replacement.
	for k in ["head","helmet"]:
		if missing.has(k):
			var other := "helmet" if k == "head" else "head"
			if not slots[other]:
				slots[other] = original[other]
	_refresh_shown()
	return ""

func stats(selection: Dictionary) -> Array:
	var l := Loadout.new()
	l.slots = _shown if is_same(selection,slots) else selection
	l.pockets = Profile.loadout.pockets
	l.hands = Profile.loadout.hands
	var clothes := ThermalBody.Clothing.new()
	var worn := []
	for k in ThermalBody.WORN_SLOTS:
		var layer := l.worn_layer(k)
		if layer:
			worn.append(layer)
	ThermalBody.combine(worn,clothes)
	var cells := 0
	for g in l.carried_grids():
		cells += g.width * g.height
	var armor: ItemStack = selection.armor
	return [l.total_weight(),cells,clothes.clo,int(armor.def().armor["class"]) if armor else 0]

func _take(r: Dictionary, scratch: InvGrid, item: ItemStack) -> String:
	if r.take.has(item):
		return "Cannot fit the same item twice"
	for src in sources():
		if src.grid.contains(item):
			if _observed.get(item) != item.to_dict():
				return "Item changed · reset the fitting"
			r.take[item] = src.grid
			if src.grid == Profile.stash:
				scratch.entries.erase(scratch.find_entry(item))
			return ""
	return "No longer in storage · "+ItemDB.display_name(item.id)

func plan() -> Dictionary:
	var r := {"error":"","take":{},"put":[],"returns":[]}
	if not allowed() or original != Profile.loadout.slots or _stored != colors() or _baseline != Profile.loadout.to_dict():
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
		if item and (not probe.slot_accepts(k,item) or slots.values().count(item) > 1):
			r.error = "Conflicting equipment · "+Loadout.SLOT_LABEL[k]
			return r
		if item != original[k]:
			if original[k]:
				r.returns.append(original[k])
			if item:
				r.error = _take(r,scratch,item)
				if r.error:
					return r
		if k in edits:
			if not item or not item.def().has("mounts"):
				r.error = "Parent no longer available"
				return r
			for mount in item.parts:
				if item.parts[mount] != edits[k].get(mount):
					r.returns.append(item.parts[mount])
			for mount in edits[k]:
				var child: ItemStack = edits[k][mount]
				if not ItemStack.accepts_module(item.id,mount,child.id) or child.parts or item.unresolved_parts.has(mount):
					r.error = "Incompatible module · "+mount
					return r
				if child != item.parts.get(mount):
					r.error = _take(r,scratch,child)
					if r.error:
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
	for region in dyes:
		var id = dyes[region]
		if not region in REGIONS or not id is String or not unlocked(id,region):
			return "Finish unavailable"
	committing = true
	var l := Profile.loadout
	var before := {}
	var previous := {}
	var old_book := Profile.wardrobe
	for grid in [Profile.stash] + r.take.values():
		if not before.has(grid):
			before[grid] = grid.entries
			grid.entries = grid.entries.duplicate()
	for item in r.take:
		var grid: InvGrid = r.take[item]
		grid.entries.erase(grid.find_entry(item))
	for k in edits:
		previous[k] = slots[k].parts
		slots[k].parts = edits[k].duplicate()
	Profile.stash.entries.append_array(r.put)
	l.slots = slots.duplicate()
	Profile.wardrobe = old_book.duplicate()
	Profile.wardrobe.dyes = dyes.duplicate()
	Profile.wardrobe.fabric_version = 2
	if not Profile.save():
		Profile.wardrobe = old_book
		l.slots = original.duplicate()
		for k in previous:
			slots[k].parts = previous[k]
		for g in before:
			g.entries = before[g]
		committing = false
		return "Could not save. Nothing moved."
	for item in r.returns:
		item.set_holder(Profile.stash)
		l.watch(item,false)
	for item in r.take:
		item.set_holder(null)
		l.watch(item,true)
	for k in edits:
		l.watch(slots[k],true)
	reset()
	for g in before:
		g.changed.emit()
	l.changed.emit()
	Profile.changed.emit()
	committing = false
	return ""
