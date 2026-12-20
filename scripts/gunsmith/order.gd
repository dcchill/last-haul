extends RefCounted
## Quotes contain references only. Re-plan against live inventory on every confirmation.
const PAINT := ["", "olive", "tan", "black", "worn", "woodland", "redline"]
var iid: String
var pending := ""
static var busy := false

func _init(id: String) -> void:
	iid = id

func rules() -> Dictionary:
	var i: Dictionary = Profile.bunker.instances.get(iid, {})
	if not Coop.authority() or Profile.coop_pending or i.get("phase") != "completed" or not i.get("upgrade", {}).is_empty():
		return {}
	return BuildDefs.capability(BuildDefs.buildable(i.def), "gunsmith")

static func design(gun: ItemStack) -> Dictionary:
	var d := {"id":gun.id, "parts":{}, "paint":gun.finish, "name":gun.custom_name, "finishes":{}}
	if not gun.rail_positions.is_empty():
		d.rail_positions = gun.rail_positions.duplicate(true)
	for k in gun.parts:
		d.parts[k] = gun.parts[k].id
		if gun.parts[k].finish != "":
			d.finishes[k] = gun.parts[k].finish
	return d

static func valid(d) -> bool:
	if not d is Dictionary or not d.get("id") is String or not d.get("parts") is Dictionary or not d.get("finishes") is Dictionary:
		return false
	if not d.get("paint") is String or d.paint not in PAINT or not d.get("name") is String or d.name.length() > 32:
		return false
	if not WeaponParts.Rails.well_formed(d.get("rail_positions",{})):
		return false
	for k in d:
		if k not in ["id","parts","paint","name","finishes","rail_positions"]:
			return false
	for k in d.parts:
		if not (k is String or k is StringName) or not d.parts[k] is String or not d.finishes.get(k,"") is String:
			return false
	for k in d.finishes:
		if not d.parts.has(k):
			return false
	return true

static func grids() -> Array:
	var out := []
	for source in BuildInventory.new(Profile).sources():
		if source.grid not in out:
			out.append(source.grid)
	for g in out.duplicate():
		_nested(g, out)
	return out

static func _nested(g: InvGrid, out: Array) -> void:
	for item in g.stacks():
		if item.contents and item.contents not in out:
			out.append(item.contents)
			_nested(item.contents, out)

static func weapons() -> Array:
	var out := []
	for s in Profile.loadout.slots.values() + [Profile.loadout.hands]:
		if WeaponParts.moddable(s) and s not in out:
			out.append(s)
	for g in grids():
		for s in g.stacks():
			if WeaponParts.moddable(s) and s not in out:
				out.append(s)
	return out

static func offers() -> Dictionary:
	var out := {}
	for shop in Trading.SHOPS:
		for id in Trading.stock(shop):
			if not ItemDB.get_def(id).has("part"):
				continue
			var price := Trading.price(id)
			if price <= 0 or Trading.quantity(id) != 1:
				continue
			if not out.has(id) or price < out[id].price:
				out[id] = {"price":price, "shop":Trading.SHOPS[shop], "lock":Trading.locked(id)}
	return out

static func inventory() -> Dictionary:
	var stock := {}
	for g in grids():
		for s in g.stacks():
			if not WeaponParts.part_of(s).is_empty() and s.count == 1:
				if not stock.has(s.id):
					stock[s.id] = []
				stock[s.id].append([g,s])
	return stock

static func source(id: String, stock: Dictionary, shops: Dictionary) -> String:
	if not stock.get(id, []).is_empty():
		return "Owned"
	if not shops.has(id):
		return "Raid / special acquisition"
	var o: Dictionary = shops[id]
	return "Locked · " + o.lock if o.lock != "" else "%s · %d" % [o.shop, o.price]

func plan(guns: Array, d: Dictionary, budget: int, reference_only := false, market := false, incoming := []) -> Dictionary:
	var r := {"error":"", "lines":[], "subtotal":0, "fee":0, "total":0, "jobs":[], "take":[], "back":[], "balance":Profile.currency}
	var cap := rules()
	if cap.is_empty() or guns.is_empty() or not valid(d) or (guns.size() > 1 and cap.tier < 3):
		r.error = "Station or design unavailable"
		return r
	var stock := inventory()
	var shops := offers()
	r.lots = []
	for pair in incoming:
		stock.get_or_add(pair[1].id,[]).push_front(pair)
	var owned := weapons()
	for gun: ItemStack in guns:
		if gun == null or (not reference_only and not owned.has(gun)) or gun.id != d.id:
			r.error = "Weapon unavailable"
			return r
		owned.erase(gun)
		var trial := ItemStack.from_dict(gun.to_dict())
		trial.parts = {}
		trial.rail_positions = {}
		trial.finish = d.paint
		trial.custom_name = d.name
		if cap.tier < 3 and (gun.finish != d.paint or gun.custom_name != d.name):
			r.error = "Personalization requires level 3"
		if gun.rounds > 0 and design(gun).parts.get("magazine") != d.parts.get("magazine"):
			r.error = "Unload rounds before changing magazine"
		var parts := {}
		var removed := []
		for k in gun.parts:
			if gun.parts[k].id != d.parts.get(k):
				removed.append(gun.parts[k])
				r.back.append(gun.parts[k])
				if not reference_only:
					r.lines.append("Return   /   " + ItemDB.display_name(gun.parts[k].id))
		for k in d.parts:
			var id: String = d.parts[k]
			if not ItemDB.has(id) or ItemDB.get_def(id).get("part",{}).get("slot") != k or not WeaponParts.matches_host(gun.def().weapon,ItemDB.get_def(id).part):
				r.lines.append("Missing   /   " + id)
				r.error = "Missing or changed content"
				continue
			var s: ItemStack = gun.parts.get(k)
			var label := "Factory reference" if reference_only else "Installed"
			if not s or s.id != id:
				label = source(id,stock,shops)
				if label == "Owned":
					var pair: Array = stock[id].pop_front()
					r.take.append(pair)
					s = pair[1]
				else:
					s = ItemStack.create(id)
					if market:
						var lot := DeCay.part_offer(id,r.lots)
						if lot.is_empty():
							r.error = "No eligible deCay lot for "+ItemDB.display_name(id)
							label = "No offer"
						else:
							r.lots.append(lot.key)
							var cost: int = lot.price+DeCay.freight(lot)
							r.subtotal += cost
							label = "deCay $%d + $%d freight / %dh" % [lot.price,DeCay.freight(lot),DeCay.eta(lot)]
							s = ItemStack.from_dict(lot.s)
					elif not shops.has(id) or shops[id].lock != "":
						r.error = "Unavailable parts"
					else:
						r.subtotal += shops[id].price
			r.lines.append("%s   /   %s" % [ItemDB.display_name(id), label])
			parts[k] = s
			var copy := ItemStack.from_dict(s.to_dict())
			if d.finishes.has(k):
				if d.finishes[k] not in [""] + WeaponParts.part_of(s).get("finishes",[]):
					r.error = "Unknown finish"
				elif s.finish != d.finishes[k] and cap.tier < 3:
					r.error = "Refinishing requires level 3"
				else:
					copy.finish = d.finishes[k]
			trial.parts[k] = copy
		var positions: Dictionary = d.get("rail_positions",{})
		if not WeaponParts.Rails.valid(gun.id,trial.parts,positions):
			r.error = "Check rail positions and clearance"
		trial.rail_positions = WeaponParts.Rails.resolve(gun.id,trial.parts,positions).positions
		if trial.rail_positions != gun.rail_positions:
			r.lines.append("Adjust rail positions")
		if not WeaponParts.has_barrel(trial) or WeaponParts.needs_magazine(trial):
			r.error = "Incomplete weapon. Fit the barrel and required magazine."
		var rounds := trial.rounds
		trial.rounds = 0
		for part in trial.parts.values():
			var why := WeaponParts.refusal(trial,part)
			if why != "":
				r.error = why
		trial.rounds = rounds
		r.jobs.append({"gun":gun,"trial":trial,"parts":parts,"out":removed,"positions":trial.rail_positions})
	r.fee = 0 if market else ceili(r.subtotal * float(cap.fee) / 100.0)
	r.total = r.subtotal + r.fee
	r.balance -= r.total
	if r.balance < 0:
		r.error = "Insufficient scrip"
	elif budget > 0 and r.total > budget:
		r.error = "Over budget"
	r.ticket = JSON.stringify([iid,r.lots,guns.map(func(g): return [g.uid,g.to_dict()]),d,r.lines,r.total,r.balance,budget,r.take.map(func(t): return [t[1].uid,t[1].to_dict()])])
	return r

func review(guns: Array, d: Dictionary, budget: int) -> Dictionary:
	var r := plan(guns,d,budget)
	pending = r.ticket if r.error == "" else ""
	return r

func confirm(guns: Array, d: Dictionary, budget: int) -> String:
	if busy or pending == "":
		return "Review this order first"
	var ticket := pending
	pending = ""
	var r := plan(guns,d,budget)
	if r.error != "":
		return r.error
	if ticket != r.ticket:
		return "Order changed. Review again."
	busy = true
	var result := _apply(r)
	busy = false
	return result

## No callbacks until the durable write succeeds. Only single, non-stackable parts move.
func _apply(r: Dictionary) -> String:
	var before := {}
	var saved := {}
	var touched := {}
	var funds := Profile.currency
	var destinations := [Profile.stash] + Profile.bunker.containers.values()
	for g in grids():
		before[g] = g.entries
		g.entries = g.entries.duplicate()
	for pair in r.take:
		pair[0].entries.erase(pair[0].find_entry(pair[1]))
		touched[pair[0]] = true
	for j in r.jobs:
		var gun: ItemStack = j.gun
		saved[gun] = [gun.parts,gun.finish,gun.custom_name,gun.found_in_raid,gun.rail_positions]
		for p in j.out + j.parts.values():
			saved[p] = [p.parts,p.finish,p.custom_name,p.found_in_raid]
		WeaponParts._commit(gun,j)
		gun.finish = j.trial.finish
		gun.custom_name = j.trial.custom_name
		for k in gun.parts:
			gun.parts[k].finish = j.trial.parts[k].finish
		for g in before:
			if g.contains(gun):
				touched[g] = true
	var error := ""
	for s in r.back:
		var placed := false
		for g in destinations:
			var space: Dictionary = g.find_space(s)
			if not space.is_empty():
				g.entries.append({"stack":s,"pos":space.pos,"rot":space.rot})
				touched[g] = true
				placed = true
				break
		if not placed:
			error = "No room for returned parts"
	for g in touched:
		if not g.room_for(0):
			error = "Storage weight limit exceeded"
	Profile.currency = r.balance
	if error == "" and not Profile.save():
		error = "Could not save order"
	if error != "":
		Profile.currency = funds
		for g in before:
			g.entries = before[g]
		for s in saved:
			var old: Array = saved[s]
			s.parts = old[0]
			s.finish = old[1]
			s.custom_name = old[2]
			if old.size() > 4:
				s.rail_positions = old[4]
			if old.size() > 3:
				s.found_in_raid = old[3]
		return error
	for g in touched:
		g.changed.emit()
	Profile.loadout.changed.emit()
	Profile.changed.emit()
	return ""
