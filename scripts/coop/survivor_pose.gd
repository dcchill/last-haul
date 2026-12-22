extends RefCounted
## A visual replica carries public equipment IDs, finishes and discrete rail stops. Never send grid contents, handles,
## condition, private inventory state or authored transforms.
const WORN := ["helmet","armor","rig","backpack"]

static func visible_gear(p: Player) -> Dictionary:
	var row := {}
	for slot in WORN:
		var stack := p.loadout.get_slot(slot)
		if stack:
			row[slot] = stack.id
	var weapon := p.weapons.stack
	if weapon and not p.carrying_bulky():
		row.weapon = weapon.id
		if not weapon.rail_positions.is_empty():
			row.rail_positions = weapon.rail_positions.duplicate(true)
		row.parts = {}
		for slot in weapon.parts:
			var part: ItemStack = weapon.parts[slot]
			row.parts[slot] = [part.id,part.finish]
	return row

static func apply_gear(p: Player, row: Dictionary) -> void:
	if not p.remote or Coop.authority() or p.get_meta("shown_gear",{}) == row and p.has_meta("shown_gear"):
		return
	p.set_meta("shown_gear",row)
	for slot in WORN:
		p.loadout.slots[slot] = ItemStack.create(row[slot]) if row.has(slot) and ItemDB.has(row[slot]) else null
	var weapon: ItemStack
	if row.has("weapon") and ItemDB.has(row.weapon) and not ItemDB.weapon(row.weapon).is_empty():
		weapon = ItemStack.create(row.weapon)
		weapon.parts.clear()
		if not row.get("parts") is Dictionary or not WeaponParts.Rails.well_formed(row.get("rail_positions",{})):
			return
		for slot in row.parts:
			var data = row.parts[slot]
			if not data is Array or data.size() != 2 or not data[0] is String or not data[1] is String or not ItemDB.has(data[0]):
				return
			var part := ItemStack.create(data[0])
			part.finish = data[1]
			weapon.parts[slot] = part
		weapon.rail_positions = row.get("rail_positions",{}).duplicate(true)
		if WeaponParts.validate_build(weapon) != "":
			return
	p.loadout.slots.primary = weapon
	p.weapons._set_weapon("primary" if weapon else "")
