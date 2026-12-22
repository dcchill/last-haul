extends "res://tools/weapons/attachments/fit_review.gd"
## One legal full assembly per weapon and pair of neighbouring item IDs.
## Run with -- EXTERNAL_DIRECTORY [--capture] [--only HOST_ID ...].
## The main fit pass handles
## per-parent variations, all rail stops and individual finish overrides.

const LINKS := [
	["under","side"],["under","cover"],["side","cover"],["optic","cover"],
	["rear","optic"],["muzzle","handguard"],["rear","handguard"],["module","sensor"],
	["bipod","under"],["stock","grip"],["sensor","stock"],["optic","cheek"],
	["optic","magnifier"],["mount","optic"],["mount","stock"],["stock","cheek"]
]

func _ready() -> void:
	capture = "--capture" in options
	if options.is_empty() or not options[0].is_absolute_path() or (capture and DisplayServer.get_name() == "headless"):
		push_error("Supply an external directory and use a rendering device for captures")
		get_tree().quit(2)
		return
	folder = options[0]
	DirAccess.make_dir_recursive_absolute(folder)
	report = FileAccess.open(folder.path_join("neighbors.csv"),FileAccess.WRITE)
	if not report:
		get_tree().quit(2)
		return
	report.store_csv_line(["weapon","slot","part","other_slot","other_part","build","surfaces","other_surfaces",
		"nearest_mm","other_nearest_mm","bounds_overlap_mm","screen","visual","evidence"])
	var frame := Control.new()
	frame.size = Vector2(512,256)
	add_child(frame)
	frame.add_child(preview)
	WeaponModels.hd = false
	var ids := ItemDB.items.keys()
	ids.sort()
	for id in ids:
		var p: Dictionary = ItemDB.get_def(id).get("part",{})
		if not p.is_empty():
			parts[id] = p
			by_slot.get_or_add(p.slot,[]).append(id)
	for id in ids:
		if ItemDB.weapon(id).get("slots",[]).is_empty():
			continue
		if "--only" in options and id not in options:
			continue
		for duo in LINKS:
			for host: ItemStack in _roots(id,duo):
				for item in by_slot[duo[0]]:
					var first := _trial(host,duo[0],item)
					if not first:
						continue
					for peer in by_slot[duo[1]]:
						var key := "%s/%s/%s" % [id,item,peer]
						if seen.has(key):
							continue
						var both := _trial(first,duo[1],peer)
						if not both or not both.parts.has(duo[0]):
							continue
						seen[key] = true
						await _review_pair(_complete(both),duo)
		report.flush()
		print("NEIGHBORS through ",id," / ",count," pairs / ",flags," flags / ",failures," failures")
	report.close()
	get_tree().quit(int(failures > 0 or count == 0))

func _trial(host: ItemStack, slot: String, key: String) -> ItemStack:
	var result := WeaponParts.evaluate(host,slot,ItemStack.create(key))
	if result.code != "ok" or not result.plan.out.is_empty():
		return null
	var copy := ItemStack.create(host.id)
	copy.parts = result.plan.parts
	copy.rail_positions = result.plan.positions
	return copy

## Begin without factory conflicts. Choose a supported parent before testing
## children, then fill remaining factory sockets without displacing either item.
func _roots(id: String, duo: Array) -> Array:
	var s := ItemStack.create(id)
	s.parts.clear()
	var roots := [s]
	var need := duo.duplicate()
	for slot in ["magnifier","optic","cheek","under","side","cover","muzzle","handguard"]:
		if slot not in need:
			continue
		if slot == "magnifier":
			need.append("optic")
		if slot == "optic" and id == "rifle_ak47":
			need.append("mount")
		if slot == "cheek" or (slot == "under" and id == "rifle_rem700"):
			need.append("stock")
		if slot in ["side","under","cover"] and "handguard" in s.def().weapon.slots:
			need.append("handguard")
		if slot in ["muzzle","handguard"] and "barrel" in s.def().weapon.slots:
			need.append("barrel")
	for slot in ["barrel","handguard","stock","mount","optic"]:
		if slot in duo or slot not in need:
			continue
		var more := []
		var keys: Array = by_slot[slot].duplicate()
		var factory: String = WeaponParts.factory(id).get(slot,"")
		if factory in keys:
			keys.erase(factory)
			keys.push_front(factory)
		for base: ItemStack in roots:
			for key in keys:
				var n := _trial(base,slot,key)
				if n:
					more.append(n)
		roots = more
	return roots

func _complete(s: ItemStack) -> ItemStack:
	var factory := WeaponParts.factory(s.id)
	for slot in WeaponParts.ORDER:
		if factory.has(slot) and not s.parts.has(slot):
			var n := _trial(s,slot,factory[slot])
			if n:
				s = n
	return s

func _review_pair(s: ItemStack, duo: Array) -> void:
	var issue := WeaponParts.validate_build(s)
	# WeaponModels suppresses these sights with an optic installed. The
	# M249's folded backups remain visible and take the normal mesh checks.
	var hidden_rear: bool = duo == ["rear","optic"] and not WeaponParts.part_of(s.parts.rear).get("folded_backup",false)
	if hidden_rear:
		var copy := ItemStack.from_dict(s.to_dict())
		_remove(copy,"optic")
		preview.inspect(copy)
		var restored := preview.pivot.get_child(0) as Node3D
		var visible := false
		for mesh: MeshInstance3D in restored.find_children("*","MeshInstance3D",true,false):
			if mesh.is_visible_in_tree() and _belongs(mesh,restored,"rear"):
				visible = true
		if not visible or copy.parts.get("rear") == null or copy.parts.rear.id != s.parts.rear.id:
			issue = "rear sight did not return"
	preview.inspect(s)
	var model := preview.pivot.get_child(0) as Node3D
	var boxes := [AABB(), AABB()]
	var surfaces := [0,0]
	var others := []
	for m: MeshInstance3D in model.find_children("*","MeshInstance3D",true,false):
		if not m.is_visible_in_tree():
			continue
		var xf := WeaponModels._relative_xf(m,model)
		if not m.mesh or not xf.is_finite() or absf(xf.basis.determinant()) < .000001:
			issue = "invalid mesh or transform"
			continue
		var bounds := xf * m.get_aabb()
		var i := 0 if _belongs(m,model,duo[0]) else (1 if _belongs(m,model,duo[1]) else -1)
		if i < 0:
			others.append(bounds)
			continue
		boxes[i] = boxes[i].merge(bounds) if boxes[i].has_surface() else bounds
		for index in m.mesh.get_surface_count():
			surfaces[i] += 1
			if not m.get_active_material(index):
				issue = "missing material"
	var gaps := []
	for i in 2:
		if hidden_rear and i == 0:
			if surfaces[i] != 0:
				issue = "unexpected deployed sight"
			gaps.append(0.0)
			continue
		if not boxes[i].has_surface() or surfaces[i] == 0:
			issue = "missing visible slot"
		var gap := INF
		for other: AABB in others + [boxes[1-i]]:
			var delta: Vector3 = boxes[i].position - other.end
			gap = minf(gap,delta.max(other.position - boxes[i].end).max(Vector3.ZERO).length()*1000)
		gaps.append(snappedf(gap,.01))
	var overlap: Vector3 = boxes[0].intersection(boxes[1]).size * 1000
	var depth := snappedf(minf(overlap.x,minf(overlap.y,overlap.z)),.01)
	var screen := "check contact" if gaps.max() > 1.5 else ("overlapping bounds" if depth > 0 else "clear")
	if screen != "clear":
		flags += 1
	elif hidden_rear:
		screen = "rear hidden and restored"
	count += 1
	var evidence := ""
	if capture:
		evidence = "%06d.jpg" % count
		if not await _save(model,boxes[1] if hidden_rear else boxes[0].merge(boxes[1]),evidence):
			issue = "capture failed"
	if issue != "":
		push_error(WeaponParts.signature(s)+" "+issue)
		failures += 1
	report.store_csv_line([s.id,duo[0],s.parts[duo[0]].id,duo[1],s.parts[duo[1]].id,
		WeaponParts.signature(s),str(surfaces[0]),str(surfaces[1]),"" if hidden_rear else str(gaps[0]),str(gaps[1]),str(depth),
		screen if issue == "" else issue,"BLOCKED" if issue == "" else "FAIL",evidence])
