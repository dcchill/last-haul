extends Node
## Replay the builds in fit.csv and neighbors.csv through a disposable save
## and the production world drop. Also exercise each loose part and finish.
## Run headless with -- EXTERNAL_DIRECTORY INPUT_CSV [INPUT_CSV ...].

const BATCH := 64
var total := 0
var failures := 0
var models := 0
var surfaces := 0
var saves := 0
var worst := 0.0
var flags := 0
var ledger: FileAccess
var seen := {}

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() < 2 or not args[0].is_absolute_path():
		push_error("Supply an external output directory and input fit or neighbor CSV files")
		get_tree().quit(2)
		return
	var start := Time.get_ticks_msec()
	Profile.save_path = "user://world-review-%d.json" % OS.get_process_id()
	Profile.new_profile()
	DirAccess.make_dir_recursive_absolute(args[0])
	ledger = FileAccess.open(args[0].path_join("world.csv"),FileAccess.WRITE)
	if not ledger:
		get_tree().quit(2)
		return
	ledger.store_csv_line(["index","source","weapon","part","slot","other_slot","build","meshes","surfaces","ground_mm","screen"])
	var rows := []
	for index in range(1,args.size()):
		var input := FileAccess.open(args[index],FileAccess.READ)
		if not input:
			push_error("Missing "+args[index])
			failures += 1
			continue
		var header := input.get_csv_line()
		var source := args[index].get_base_dir().get_file()+"/"+args[index].get_file()
		if not ["weapon","part","slot","build"].all(func(key): return key in header):
			push_error("Unexpected columns in "+source)
			failures += 1
			continue
		while not input.eof_reached():
			var values := input.get_csv_line()
			if values.size() < 2:
				continue
			if values.size() != header.size():
				push_error("Incomplete row in "+source)
				failures += 1
				continue
			var row := {"source":source,"other_slot":""}
			for i in header.size():
				row[header[i]] = values[i]
			var key := "%s/%s/%s/%s" % [row.weapon,row.slot,row.other_slot,row.build]
			if seen.has(key):
				continue
			seen[key] = true
			rows.append(row)
			if rows.size() == BATCH:
				_page(rows)
				rows.clear()
				if total % 2048 == 0:
					print("WORLD ",total," / ",failures," failures")
					ledger.flush()
					await get_tree().process_frame
	if rows:
		_page(rows)
		rows.clear()
	var guns := total
	for id in ItemDB.items:
		var p: Dictionary = ItemDB.get_def(id).get("part",{})
		if p.is_empty():
			continue
		for finish in [""] + p.get("finishes",[]):
			rows.append({"source":"loose","weapon":"","part":id,"slot":p.slot,"other_slot":"",
				"finish":finish,"build":id+("@"+finish if finish else "")})
			if rows.size() == BATCH:
				_page(rows)
				rows.clear()
	if rows:
		_page(rows)
	print("WORLD ",guns," assemblies / ",total-guns," loose parts / ",saves," profile save loads / ",
		models," meshes / ",surfaces," surfaces / ",failures," errors / ",flags," offsets above 1 mm / peak ",
		worst*1000," mm / ",Time.get_ticks_msec()-start," ms")
	ledger.close()
	Profile.delete_save()
	get_tree().quit(int(failures > 0 or guns == 0))

## Reconstruct just the states encoded by WeaponParts.signature, then let
## the regular profile loader rebuild all nested ItemStacks from JSON.
func _fixture(row: Dictionary) -> ItemStack:
	if not row.weapon:
		var loose := ItemStack.create(row.part)
		loose.finish = row.finish
		return loose
	var s := ItemStack.create(row.weapon)
	s.parts.clear()
	var entries: PackedStringArray = row.build.split("|")
	if "@" in entries[0]:
		s.finish = entries[0].get_slice("@",1)
	for i in range(1,entries.size()):
		var text := entries[i]
		if text == "HD":
			continue
		var item := text.get_slice("#",0)
		var id := item.get_slice("@",0).trim_suffix("!")
		if not ItemDB.get_def(id).has("part"):
			return null
		var p := ItemStack.create(id)
		if "!" in item:
			p.durability = 0
		if "@" in item:
			p.finish = item.get_slice("@",1)
		var slot: String = p.def().part.slot
		s.parts[slot] = p
		if "#" in text:
			var rail := text.get_slice("#",1)
			s.rail_positions[slot] = [rail.get_slice("/",0),int(rail.get_slice("/",1))]
	return s

func _page(rows: Array) -> void:
	Profile.stash = InvGrid.new(12,rows.size()*5+18)
	for i in rows.size():
		var s := _fixture(rows[i])
		if not s or not Profile.stash.place(s,Vector2i(0,i*5),false):
			push_error("Cannot store "+rows[i].build)
			failures += 1
			return
	if not Profile.save() or not Profile.load_save() or Profile.stash.entries.size() != rows.size():
		failures += rows.size()
		push_error("Failed test save after row "+str(total))
		return
	saves += 1
	for i in rows.size():
		_inspect(Profile.stash.entries[i].stack,rows[i])

func _inspect(s: ItemStack, row: Dictionary) -> void:
	total += 1
	var issue := ""
	var wanted := []
	WeaponModels.hd = row.build.ends_with("|HD")
	if row.weapon == "":
		if s.id != row.part or s.finish != row.finish:
			issue = "loose mismatch"
	else:
		if s.id != row.weapon or WeaponParts.validate_build(s) != "" or WeaponParts.signature(s) != row.build.trim_suffix("|HD"):
			issue = "save mismatch"
		if not s.parts.has(row.slot) or s.parts[row.slot].id != row.part:
			issue = "wrong part"
		if not WeaponModels.hd:
			wanted.append(row.slot)
			if row.other_slot:
				wanted.append(row.other_slot)
			if "rear" in wanted and s.parts.has("optic") and not WeaponParts.part_of(s.parts.get("rear")).get("folded_backup",false):
				wanted.erase("rear")
	var dropped := LooseItem.new()
	dropped.setup(s)
	add_child(dropped)
	var holder := dropped.get_child(0) as Node3D
	var model := holder.get_child(0) as Node3D
	var box := AABB()
	var count := 0
	var slots := 0
	if WeaponModels.hd != model.get_meta("hd",false):
		issue = "HD mismatch"
	for m: MeshInstance3D in holder.find_children("*","MeshInstance3D",true,false):
		if not m.is_visible_in_tree():
			continue
		count += 1
		var xf := m.global_transform
		if not m.mesh or not xf.is_finite() or absf(xf.basis.determinant()) < .000001:
			issue = "invalid mesh"
			continue
		var bounds := xf * m.get_aabb()
		if not bounds.is_finite():
			issue = "bad bounds"
		box = box.merge(bounds) if box.has_surface() else bounds
		var node: Node = m
		while not wanted.is_empty() and node and node != model:
			wanted.erase(node.get_meta("slot",""))
			if node.name == "Optic":
				wanted.erase("optic")
			elif node.name == "Mag":
				wanted.erase("magazine")
			elif node.name.begins_with("Part_"):
				wanted.erase(String(node.name).trim_prefix("Part_"))
			node = node.get_parent()
		for k in m.mesh.get_surface_count():
			slots += 1
			if not m.get_active_material(k):
				issue = "missing material"
	if count == 0 or slots == 0 or not box.has_surface() or not wanted.is_empty():
		issue = "empty visual"
	if dropped.stack != s or dropped.find_children("*","CollisionShape3D",true,false).is_empty():
		issue = "drop identity or trigger"
	models += count
	surfaces += slots
	var offset := box.position.y
	worst = maxf(worst,absf(offset))
	if absf(offset) > .001:
		flags += 1
	if issue:
		failures += 1
		if failures < 5:
			push_error(issue+" "+row.build)
	ledger.store_csv_line([str(total),row.source,row.weapon,row.part,row.slot,row.other_slot,row.build,
		str(count),str(slots),str(snappedf(offset*1000,.001)),issue if issue else ("check height" if absf(offset)>.001 else "clear")])
	dropped.free()
