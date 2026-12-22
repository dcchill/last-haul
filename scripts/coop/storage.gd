extends RefCounted
## Short-lived, owner-only views of ordinary world grids. Keep the actual grid
## in one place. A stale view invalidates the action before touching a stack.
var sessions := {}
var sequence := 0
var current := 0
var rev := 0

static func reachable(p: Player, anchor: Node3D) -> bool:
	if not is_instance_valid(anchor) or anchor.is_queued_for_deletion() or not anchor.is_inside_tree() or p.down or p.dead or p.evacuating or p.seated():
		return false
	if anchor is LootContainer and (not anchor.searched or anchor.locked):
		return false
	if anchor is VehicleInteractPoint:
		var v: Vehicle = anchor.vehicle
		if v.speed_kmh()>Vehicle.EXIT_KMH or v.access.locked or (anchor.behind!="" and not v.is_open(anchor.behind)):
			return false
	if anchor is AircraftInteractPoint and anchor.aircraft.cargo_blocker()!="":
		return false
	if p.global_position.distance_to(anchor.global_position)>maxf(3.2,p.interaction_range):
		return false
	return unobstructed(p,anchor)

static func unobstructed(p: Player, anchor: Node3D) -> bool:
	var point := preload("res://scripts/field_os/spatial_inventory.gd").source_point(anchor)
	var ray := PhysicsRayQueryParameters3D.create(p.eye_pos(),point,DPMEnv.WORLD_AND_DOORS)
	ray.hit_from_inside = true
	var hit := p.get_world_3d().direct_space_state.intersect_ray(ray)
	return hit.is_empty() or p._resolve_interactable(hit.collider) == anchor

func begin(slot: String, p: Player, anchor: Node3D, grid: InvGrid, title: String) -> void:
	if not reachable(p,anchor):
		return
	if grid.has_meta("recovery_hold"):
		title = "Unclaimed cargo   /   Take only"
	sequence += 1
	sessions[slot] = {"anchor":anchor,"grid":grid,"title":title,"session":sequence,"rev":0,"signature":[]}
	publish(slot,true)

## Invalidate every open view before custody of the aircraft hold changes.
func seal_hold(grid: InvGrid) -> void:
	grid.set_meta("recovery_hold", true)
	for slot in sessions.keys():
		var view: Dictionary = sessions[slot]
		if view.grid == grid:
			sessions.erase(slot)
			Coop.send_to(slot,{"op":"close_grid","raid":Coop.raid_id,"session":view.session})

func signature(grid: InvGrid) -> Array:
	var out := []
	for e in grid.entries:
		out.append([e.stack.uid,e.stack.count,e.pos,e.rot])
	return out

func publish(slot: String, first := false) -> void:
	var s: Dictionary = sessions[slot]
	s.signature = signature(s.grid)
	s.rev += 1
	var refs := []
	for e in s.grid.entries:
		refs.append(e.stack.uid)
	Coop.send_to(slot,{"op":"storage","raid":Coop.raid_id,"session":s.session,"rev":s.rev,"title":s.title,
		"first":first,"grid":s.grid.to_dict(),"handles":refs})

func check_views(actors: Dictionary) -> void:
	for slot in sessions.keys():
		var s: Dictionary = sessions[slot]
		if not actors.has(slot) or not Coop.roster[slot].live or not is_instance_valid(s.anchor) or not reachable(actors[slot],s.anchor):
			Coop.send_to(slot,{"op":"close_grid","raid":Coop.raid_id,"session":s.session})
			sessions.erase(slot)
		elif signature(s.grid)!=s.signature:
			publish(slot)

func receive(scene: Raid, msg: Dictionary) -> void:
	if not scene.inventory_ui:
		return
	var ui = scene.inventory_ui
	if msg.op=="close_grid":
		if current==msg.session:
			current = 0
			if scene.player.spatial_inventory:
				ui.abort()
			else:
				ui.release_target()
		return
	if not msg.first and (current!=msg.session or rev>=msg.rev or not ui.is_open or not ui.container):
		return
	var grid := InvGrid.from_dict(msg.grid)
	if grid.entries.size()!=msg.handles.size():
		return
	for i in grid.entries.size():
		grid.entries[i].stack.set_meta("handle",int(msg.handles[i]))
	current = int(msg.session)
	rev = int(msg.rev)
	if msg.first:
		var anchor := scene.player.focus
		if not anchor is LootContainer and not anchor is VehicleInteractPoint and not anchor is AircraftInteractPoint:
			close()
			return
		if anchor is LootContainer:
			anchor.mark_searched()
		ui.open_grid(grid,msg.title,anchor)
		if ui.container!=anchor:
			close()
	else:
		ui.panel.set_other(grid,msg.title)

func close() -> void:
	if current>0:
		Coop.request("storage_close",{"session":current})
	current = 0
	rev = 0

func request(command: String, s: ItemStack = null, matching := false) -> void:
	Coop.request("transfer",{"session":current,"rev":rev,"command":command,"handle":s.get_meta("handle",-1) if s else 0,"matching":matching})

func transfer(slot: String, p: Player, msg: Dictionary) -> bool:
	if not sessions.has(slot) or p.condition.using_item() or p.traversing() or p.swimming():
		return false
	var session: Dictionary = sessions[slot]
	if msg.get("session")!=session.session or msg.get("rev")!=session.rev or not is_instance_valid(session.anchor) or not reachable(p,session.anchor):
		return false
	var grid: InvGrid = session.grid
	if signature(grid)!=session.signature:
		publish(slot)
		return false
	var changed := false
	var command = msg.get("command")
	var matching: bool = msg.get("matching", false) == true
	if command=="store":
		if grid.has_meta("recovery_hold"):
			return false
		for s: ItemStack in p.loadout.all_stacks_flat():
			if s.uid!=msg.get("handle"):
				continue
			if s.max_stack() > 1:
				for src: InvGrid in p.loadout.all_grids():
					if src.contains(s):
						for item: ItemStack in src.transfer_stacks(s, matching):
							if src.transfer_to(item, grid):
								changed = true
						break
			elif grid.can_fit(s) and p.loadout.remove_stack(s):
				changed = grid.add_auto(s)
				if not changed:
					p.loadout.add_auto(s)
			break
	elif command in ["take","all"]:
		var stacks := grid.stacks()
		if command == "take":
			var index := stacks.find_custom(func(s): return s.uid == msg.get("handle"))
			if index < 0:
				return false
			stacks = grid.transfer_stacks(stacks[index], matching)
		for s: ItemStack in stacks:
			if grid.transfer_to(s, p.loadout):
				changed = true
				if Game.raid and not grid.contains(s):
					Game.raid.on_item_picked(s,p)
	if changed:
		publish(slot)
	return changed
