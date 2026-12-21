extends "res://tools/architecture/searches.gd"
## Exercise every dressed desk that has an authored loot source, alongside
## the existing Blackwater pickup, transfer, departure and reload checks.
const DESKS := [
	["Buildings/Warehouse/Gulf Cold Storage", "Dispatch Desk"],
	["Buildings/Warehouse/Gulf Cold Storage", "Clerk's Desk"],
	["Buildings/Warehouse/Gulf Cold Storage", "Manager's Desk"],
	["Buildings/East/Boat Repair Shed", "Foreman's Desk"],
	["Buildings/East/Gulf Lodge Motel", "Manager's Desk"],
]

func _loose(carried: Dictionary) -> void:
	for stop: Array in DESKS:
		var site := raid.zone.get_node(stop[0])
		var boxes := raid.zone.containers.filter(func(b):return site.is_ancestor_of(b) and b.label==stop[1])
		if not _check(boxes.size()==1,"unique "+str(stop)):
			continue
		var desk: LootContainer = boxes.front()
		if not _check(not desk.locked and not desk.searched,"fresh "+str(stop)):
			continue
		var contents := desk.grid.stacks()
		for attempt in 2:
			if not _check(await _focus(desk),"floor and focus "+str(stop)) or not await _open(desk):
				break
			_check(contents==desk.grid.stacks(),"stable stacks "+str(stop))
			print("DESK ",stop," pass ",attempt+1," at ",raid.player.position," stacks ",contents.size())
			raid.inventory_ui.abort()
			await _tick(10)
	await super._loose(carried)
