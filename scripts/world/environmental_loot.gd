extends RefCounted
## One budget per source, arbitrary empty furniture. See Documentation/Architecture.
## Plan indices refer to the very same transforms used to build the fixtures.
const LABELS := {
	"bathroom_sink":"Vanity cupboard", "kitchen_counter":"Kitchen cupboards",
	"dresser":"Dresser drawers", "desk":"Desk drawers", "checkout":"Till cabinet",
	"rack_pallet":"Pallet rack", "shelf_metal":"Parts shelves",
	"office_desk":"Office drawers", "industrial_workbench":"Bench drawers"
}
const SMALL := ["bathroom_sink","laundry_basket","nightstand","tool_box","checkout"]
const HOUSE := {
	"food":["provisions"], "health":["health"], "clothing":["linen","utility"],
	"personal":["personal","linen"], "repair":["utility","personal"], "equipment":["linen","personal"]
}
const WORK := {
	"food":["provisions","stock","linen","records","personal"],
	"health":["health","issue","linen","stock","service","records","personal"],
	"clothing":["issue","linen","personal","stock","records"],
	"personal":["records","personal","issue","stock","service","linen"],
	"repair":["service","stock","issue","personal","records","linen"],
	"equipment":["issue","stock","service","linen","personal","records"]
}
const PORTABLE := ["food_canned","drink_water","med_bandage","drink_electrolyte","food_ration",
	"elec_radio","val_watch","salvage_camping_cup","salvage_flashlight","ind_fuse","ind_wire",
	"salvage_glass_fuse","salvage_flathead_screwdriver","salvage_tape_measure","salvage_adjustable_wrench"]

static func purpose(id: String) -> String:
	if id.begins_with("food_") or id.begins_with("drink_") or id=="salvage_camping_cup":
		return "food"
	if id.begins_with("med_") or id.begins_with("treat_") or id.begins_with("salvage_sterile") or id in [
			"salvage_saline_bag","salvage_pulse_oximeter","val_antibiotics","salvage_needle_holder",
			"salvage_laboratory_vortex_mixer","salvage_automated_surgical_instrument_kit",
			"salvage_antiseptic_wipes","salvage_stethoscope","bio_samples","case_med"]:
		return "health"
	if id.begins_with("cloth_") or id in ["salvage_emergency_blanket"]:
		return "clothing"
	if id.begins_with("val_") or id.begins_with("elec_") or id.begins_with("book_") or id in ["salvage_personal_diary","salvage_silver_bracelet","salvage_flashlight"]:
		return "personal"
	if id.begins_with("ind_") or id.begins_with("maint_") or id.begins_with("salvage_") or id.begins_with("mat_"):
		return "repair"
	return "equipment"

static func position_of(socket: Dictionary) -> Vector3:
	var p: Array = socket.at
	return Vector3(p[0],p[1],p[2])

# Reject malformed plans before the first roll or scene mutation. Specific
# field bags and protected cases use their separate authored paths.
static func valid_plan(plan: Dictionary) -> bool:
	if not plan.get("name","") or not plan.get("furniture",[]) or not plan.get("searches",[]):
		return false
	var indices := {}
	var roles := {}
	var storage := 0
	for s: Dictionary in plan.searches:
		var i := int(s.get("index",-1))
		var role: String = s.get("role","")
		if i<0 or i>=plan.furniture.size() or indices.has(i) or not s.get("room",""):
			return false
		if s.get("at",[]).size()!=3 or s.get("stand",[]).size()!=2 or s.get("size",[]).size()!=3:
			return false
		var row: Array = plan.furniture[i]
		if row.size()<4 or row[0] in ["duffel_bag","duffle_bag","suitcase","backpack","quick_bag"]:
			return false
		if not position_of(s).is_finite() or s.at[1]<=0 or s.size.min()<=0:
			return false
		if role=="surface":
			if row[0] not in ["dining_table","camp_table"]:
				return false
		elif role in ["provisions","health","linen","personal","utility","service","stock","records","issue"]:
			storage += 1
		else:
			return false
		indices[i] = true
		roles[role] = true
	if plan.get("family")=="house" and not roles.has_all(["provisions","health","linen","personal","utility"]):
		return false
	return storage>=2

static func install(zone: Zone, building: Node3D, plan: Dictionary, table: String) -> void:
	if building.has_meta("allocation"):
		return
	if not ItemDB.loot_tables.has(table) or not valid_plan(plan):
		push_error("Missing storage plan or table for "+str(building.name))
		return
	building.set_meta("allocation",table)
	# Pack once in the original footprint, including its normal merge rules
	# and rare multiplier. Subsequent transfers preserve object identity.
	var budget := LootContainer.new()
	budget.setup(plan.name,table,zone.rng,zone.rare_loot_mult)
	var targets := []
	var tops := []
	for socket: Dictionary in plan.searches:
		var i := int(socket.index)
		var row: Array = plan.furniture[i]
		var kind: String = row[0]
		if socket.role=="surface":
			tops.append(socket)
			continue
		var box := LootContainer.new()
		box.name = "Storage_%d"%i
		var size := Vector3(socket.size[0],socket.size[1],socket.size[2])
		var capacity := Vector2i(3,3) if kind in SMALL else Vector2i.ZERO
		box.prepare(LABELS.get(kind,kind.replace("_"," ").capitalize()),table,capacity)
		box.set_meta("fixture",kind)
		box.set_meta("room",socket.room)
		box.set_meta("role",socket.role)
		box.set_meta("stand",Vector3(socket.stand[0],0,socket.stand[1]))
		building.add_child(box)
		var piece := building.get_node_or_null("Movable_%d"%i)
		if piece:
			box.prop_mesh = piece.get_child(0)
			box.looted_kind = PropRegistry._looted_kind(kind)
			box.remat = "weathered"
			for collider in piece.get_children():
				if collider is StaticBody3D:
					Interactables.tag(collider,box)
		box.rotation_degrees.y = row[3]
		box.position = position_of(socket)+box.basis.z*.048
		Interactables.add_trigger_box(box,size)
		zone.containers.append(box)
		targets.append(box)
	var dwelling: bool = plan.get("family")=="house"
	var prefs: Dictionary = HOUSE if dwelling else WORK
	for stack: ItemStack in budget.grid.stacks():
		var choices: Array = prefs[purpose(stack.id)]
		var best: LootContainer
		var cost := INF
		for box: LootContainer in targets:
			var rank := choices.find(box.get_meta("role"))
			if rank<0 or not box.grid.can_fit(stack):
				continue
			var score := rank*.68 + box.grid.entries.size()*2.0
			if score<cost:
				best = box
				cost = score
		# Never spend a second random roll or display the same stack twice.
		# The wire can decode the raid seed as a float. Normalize it just
		# as Raid.setup does, so peers derive the same loose-item keys.
		var spot := absi(hash([int(zone.conditions.get("seed",0)),building.name,stack.id]))%4
		if not tops.is_empty() and (spot==0 or cost>=2.0) and _on_top(building,plan,tops[0],stack):
			budget.grid.remove(stack)
			tops.pop_front()
		elif best and budget.grid.transfer_to(stack,best.grid):
			continue
		else:
			push_warning("No eligible placement for %s in %s" % [stack.id,building.name])
	budget.free()

static func _on_top(parent: Node3D, plan: Dictionary, socket: Dictionary, stack: ItemStack) -> bool:
	var stand := Vector3(socket.stand[0],0,socket.stand[1])
	var axis := Basis(Vector3.UP,deg_to_rad(plan.furniture[int(socket.index)][3]))
	return place_on(parent,stack,Transform3D(axis,position_of(socket)),stand,
		Vector3(socket.size[0],socket.size[1],socket.size[2]))

## Caller removes the original stack only on success. The transform is at
## finished surface height, never at the centre of a prop's collision box.
static func place_on(parent: Node3D,stack: ItemStack,anchor: Transform3D,stand: Vector3,clearance: Vector3) -> bool:
	if stack.id not in PORTABLE or stack.contents or ItemDB.is_bulky(stack.id):
		return false
	var li := LooseItem.new()
	li.setup(stack)
	var model := li.get_child(0) as Node3D
	var bounds := ItemModels.visual_bounds(model)
	if not bounds.has_volume() or bounds.size.x>clearance.x or bounds.size.y>clearance.y or bounds.size.z>clearance.z:
		li.free()
		return false
	model.position -= Vector3(bounds.get_center().x,bounds.position.y,bounds.get_center().z)
	li.transform = anchor
	li.set_meta("stand",stand)
	li.set_meta("support",anchor.origin)
	parent.add_child(li)
	for mesh in li.find_children("*","GeometryInstance3D",true,false):
		DistanceFade.settle(mesh,45.,5.)
	return true
