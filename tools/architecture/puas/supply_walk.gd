extends "res://scripts/world/puas/city_runtime.gd"
## Research scene only. Reuse the registered district, controls, profile,
## physical loot and walk. Keep the deployed review's supply policy intact.
const Budget := preload("scarcity_budget.gd")
var _withheld := []


func _register_city() -> bool:
	if not testing or DisplayServer.get_name()!="headless" or not super():
		return false
	var receipt := Budget.admit(self,buildings)
	if receipt.is_empty() or not Budget.admit(self,buildings).is_empty():
		return false
	var observed := {}
	for key: String in buildings:
		var row: Dictionary = buildings[key]
		if row.plan.searches.is_empty():
			continue
		var stocks := []
		for entry: Dictionary in row.plan.searches:
			var box := row.host.get_node("Storage_"+entry.id) as LootContainer
			stocks.append_array(box.grid.stacks())
		if key in receipt.withheld:
			if not stocks.is_empty():
				return false
		else:
			Budget._add(observed,Budget.measure(stocks))
	if observed!=receipt.total or receipt.handles!=zone.containers.size():
		return false
	receipt.erase("nearby")
	_withheld = receipt.withheld
	print("CITY district supply ",JSON.stringify(receipt))
	return true


class WithheldWalk extends "res://scripts/world/puas/city_walk.gd":
	# Preserve all physical controls and normal accounting for searches,
	# transfers and settlement. This plan has no admission budget.
	func _budget() -> Dictionary:
		return {}

	func _allocation() -> Dictionary:
		var before := {}
		_check(raid.get_meta("supply_admission")==raid.admission and site.get_meta("allocation")==plan.loot_table,
			"withheld admission and site table")
		for socket: Dictionary in plan.searches:
			var box := site.get_node("Storage_"+socket.id) as LootContainer
			_check(box and not box.searched and box.grid.is_empty(),"empty source "+socket.id)
		for item: ItemStack in player.loadout.all_stacks_flat():
			before[item.id] = player.loadout.count_item(item.id)
		print("CITY withheld visit ",plan.id," compartments=",plan.searches.size())
		return before


func _insert() -> void:
	super()
	if plan.id not in _withheld:
		return
	# The base raid defers run() until after insertion. Only the test node
	# gets the empty-budget expectation, before that first call.
	for child in get_children():
		if child.get_script()==preload("res://scripts/world/puas/city_walk.gd"):
			child.set_script(WithheldWalk)
			return
	_reject("Missing physical test walker")
