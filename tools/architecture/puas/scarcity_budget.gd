extends RefCounted
## One admission, one packet per selected building. Furniture slots never add
## supply. A packet over a limit is withheld in full without a second draw.
## Limits come from the civilian blocks in River Bend. See the comparison
## in Documentation/Architecture/Richmond/runtime/Scarcity.md.
const CITY := {"lots":39,"value":13900,"rare":3}
const NEIGHBOURHOOD := {"lots":14,"value":6200,"rare":1}
const RADIUS_M := 100.
const PROGRAM := preload("res://data/puas/richmond/program.json")
var _centres := {}
var _districts := {}
var _sites := {}


static func register() -> Dictionary:
	var rows := {}
	for group: String in PROGRAM.data.groups:
		var district: Dictionary = PROGRAM.data.groups[group]
		for access: String in ["full","partial","conditional","inaccessible"]:
			for parcel: Array in district[access]:
				if rows.has(parcel[0]):
					return {}
				rows[parcel[0]] = {"group":group,"district":district.district,"access":access}
	return rows


static func measure(stacks: Array) -> Dictionary:
	var counts := {"lots":1,"stocked":int(not stacks.is_empty()),"stacks":stacks.size(),"units":0,"value":0,"rare":0}
	for item: ItemStack in stacks:
		counts.units += item.count
		counts.value += item.total_value()
		if item.def().get("rarity","common") not in ["common","uncommon"]:
			counts.rare += item.count
	return counts


## Locations are the registered frontages. A building debits every 100 m
## neighbourhood it touches. Spatial caps apply across district edges.
func index(records: Dictionary) -> bool:
	if records.is_empty() or not _sites.is_empty():
		return false
	var programme := register()
	var taken := {}
	for key: String in records:
		var r: Dictionary = records[key]
		var address: Dictionary = programme.get(r.parcel,{})
		if address.is_empty() or address.access=="inaccessible" or address.access!=r.access \
				or taken.has(r.parcel) or not r.at.is_finite() or key.is_empty():
			_sites.clear()
			return false
		taken[r.parcel] = true
		_sites[key] = address
	_sites.sort()
	for key: String in _sites:
		var here: Vector2 = records[key].at
		var nearby := []
		for other: String in _sites:
			if here.distance_squared_to(records[other].at) <= RADIUS_M*RADIUS_M:
				nearby.append(other)
		_centres[key] = nearby
		var district: String = _sites[key].district
		_districts.get_or_add(district,[]).append(key)
	return true


static func _add(total: Dictionary, packet: Dictionary) -> void:
	for k: String in packet:
		total[k] = total.get(k,0)+packet[k]


static func _fits(total: Dictionary, packet: Dictionary, ceiling: Dictionary) -> bool:
	for field: String in ceiling:
		if total.get(field,0)+packet.get(field,0) > ceiling[field]:
			return false
	return true


## Rotate the first district as well as each local queue at admission.
## The hold order depends only on host-provided integers and stable IDs.
func draw_order(seed_: int, admission: int) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(["Richmond",seed_,admission])
	var districts := _districts.keys()
	var queues := _districts.duplicate(true)
	var result := []
	while not districts.is_empty():
		var round_ := districts.duplicate()
		while not round_.is_empty():
			var d: String = round_.pop_at(rng.randi_range(0,round_.size()-1))
			var queue: Array = queues[d]
			result.append(queue.pop_at(rng.randi_range(0,queue.size()-1)))
			if queue.is_empty():
				districts.erase(d)
	return result


func allocate(offers: Dictionary, seed_: int, admission: int) -> Dictionary:
	if admission<1 or _sites.is_empty() or offers.size()!=_sites.size() or not offers.has_all(_sites.keys()):
		return {}
	var order := draw_order(seed_,admission)
	var local := {}
	var blocks := {}
	var sectors := {}
	var used := {}
	var selected := []
	var attempted := 0
	for key: String in order:
		var packet: Dictionary = offers[key]
		var address: Dictionary = _sites[key]
		if packet.get("lots")!=1 or packet.get("value",-1)<0 or packet.get("rare",-1)<0:
			return {}
		var sector: Dictionary = sectors.get_or_add(address.district,{})
		var block: Dictionary = blocks.get_or_add(address.group,{})
		if attempted>=CITY.lots or block.get("lots",0)>=NEIGHBOURHOOD.lots:
			continue
		attempted += 1
		if not _fits(used,packet,CITY) or not _fits(block,packet,NEIGHBOURHOOD):
			continue
		var eligible := true
		for id: String in _centres[key]:
			if not _fits(local.get(id,{}),packet,NEIGHBOURHOOD):
				eligible = false
				break
		if not eligible:
			continue
		selected.append(key)
		_add(used,packet)
		_add(block,packet)
		_add(sector,packet)
		for id: String in _centres[key]:
			_add(local.get_or_add(id,{}),packet)
	return {"selected":selected,"checked":attempted,"districts":sectors,"groups":blocks,
		"nearby":local,"total":used}


## Admission adapter. Run after EnvironmentalLoot has packed each native
## source and before physics, AI, player insertion or any interactions.
## The original slots, equipment, tags and container IDs stay in place.
static func admit(raid: Raid, buildings: Dictionary) -> Dictionary:
	if raid.started or raid.finished or raid.admission<1 or raid.has_meta("supply_admission") \
			or Game.raid!=raid or not Profile.raid_in_progress or not Profile.save_path.begins_with("user://puas_"):
		return {}
	var records := {}
	var offers := {}
	var boxes := {}
	var slots := {}
	var ids := {}
	for row: Dictionary in buildings.values():
		var host: Node3D = row.host
		var p: Dictionary = row.plan
		if p.searches.is_empty():
			if host.has_meta("allocation"):
				return {}
			continue
		if host.get_meta("allocation","")!=p.loot_table or p.id in records or p.access=="inaccessible":
			return {}
		var at: Array = p.site.frontage.wall_xyz
		records[p.id] = {"parcel":p.parcel_id,"access":p.access,"at":Vector2(at[0],at[2])}
		var stacks := []
		boxes[p.id] = []
		for socket: Dictionary in p.searches:
			# The trial covers search compartments only. Do not erase cargo,
			# keys, field evidence, loose surfaces or inventory belonging to AI.
			var box := host.get_node_or_null("Storage_"+socket.id) as LootContainer
			var key: String = p.id+"/"+socket.id
			if socket.role=="surface" or not box or box.searched or box.first_searcher \
					or box.table_id!=p.loot_table or key in slots or box.get_meta("search_id","")!=key \
					or box not in raid.zone.containers or box.get_meta("room","")!=socket.room:
				return {}
			slots[key] = true
			boxes[p.id].append(box)
			for item: ItemStack in box.grid.stacks():
				if item.uid in ids or item.tag!="" or not item.found_in_raid or item.recovered \
						or item.id.begins_with("key_") or item.def().has("field_access"):
					return {}
				ids[item.uid] = true
				stacks.append(item)
		offers[p.id] = measure(stacks)
	var policy := new()
	if not policy.index(records):
		return {}
	var receipt := policy.allocate(offers,int(raid.conditions.seed),raid.admission)
	if receipt.is_empty():
		return {}
	# Every check finished before any inventory change. An empty compartment
	# remains searchable and cannot request a fresh draw on a later visit.
	raid.set_meta("supply_admission",raid.admission)
	var closed := []
	for key: String in boxes:
		if key in receipt.selected:
			continue
		closed.append(key)
		for box: LootContainer in boxes[key]:
			box.grid.clear()
	receipt["withheld"] = closed
	receipt["handles"] = slots.size()
	return receipt
