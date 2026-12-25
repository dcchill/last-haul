extends Node3D
## Output is external. Fixed framing across revisions, irrespective of mesh bounds.
const CASES := {
	"holo":["rifle_mcx","holo_compact","magnifier_3x"],
	"micro":["rifle_slr","red_dot_micro","magnifier_3x"],
	"mount":["rifle_ak47","ak_zenit_b13"],
	"cover":["smg_vektor_m45","vektor_handguard_compact","rail_covers"],
	"long":["smg_vektor_m45","vektor_handguard_long","rail_covers"],
	"field":["lmg_m249_field"],
	"para":["lmg_m249_para"],
}
var folder: String
var camera := Camera3D.new()
var errors := 0

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty() or not args[0].is_absolute_path():
		get_tree().quit(2)
		return
	folder = args[0]
	DirAccess.make_dir_recursive_absolute(folder)
	WeaponModels.hd = false
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("899098")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color.WHITE
	env.ambient_light_energy = 0.8
	camera.environment = env
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	add_child(camera)
	var light := DirectionalLight3D.new()
	light.rotation = Vector3(-0.8,0.9,0)
	light.light_energy = 2.0
	add_child(light)
	var data := {}
	var migrations := ItemStack.REPLACED_PARTS.duplicate()
	migrations["rifle_m4_carbine"] = "rifle_slr"
	FileAccess.open(folder.path_join("migration.json"),FileAccess.WRITE).store_string(
		JSON.stringify({"aliases":migrations,"retired":ItemStack.RETIRED_PARTS},"\t"))
	var ids := ItemDB.items.keys()
	# Only registered sources belong in the release ledger and lineup.
	# Private reference captures live with their local animation job.
	ids.erase(ItemDB.AR15.ID)
	ids.sort()
	for id in ids:
		var d: Dictionary = ItemDB.items[id]
		if not d.has("weapon") and not d.has("part"):
			continue
		var stack := ItemStack.create(id)
		var model := WeaponModels.build_stack(stack) if d.has("weapon") else ItemModels.build_stack(stack)
		add_child(model)
		var row := measure(model)
		row["model"] = d.get("weapon",d.get("part")).model
		row["signature"] = WeaponParts.signature(stack) if d.has("weapon") else id
		if d.has("weapon"):
			row["markers"] = {}
			for m: Marker3D in model.find_children("*","Marker3D",true,false):
				row.markers[str(model.get_path_to(m))] = vec(WeaponModels._relative_xf(m,model).origin)
			sample(stack,model)
		data[id] = row
		model.free()
	var render := DisplayServer.get_name() != "headless"
	for key in CASES:
		var spec: Array = CASES[key]
		var stack := ItemStack.create(spec[0])
		for suffix in spec.slice(1):
			var item := ItemStack.create("part_"+suffix)
			var result := WeaponParts.evaluate(stack,WeaponParts.part_of(item).slot,item)
			if result.code != "ok":
				push_error(key+" "+str(result))
				errors += 1
				continue
			WeaponParts._commit(stack,result.plan)
		var model := WeaponModels.build_stack(stack)
		add_child(model)
		var row := measure(model)
		row["signature"] = WeaponParts.signature(stack)
		for slot in ["Part_magnifier","Part_cover","Part_mount","Optic"]:
			var node := model.get_node_or_null(slot) as Node3D
			if node:
				row[slot] = {"basis":str(node.basis),"position":vec(node.position),"size":vec(ItemModels.visual_bounds(node).size)}
		data["case_"+key] = row
		if render:
			var target := Vector3(0,.067,0)
			if key in ["long","cover"]:
				target = Vector3(0,.044,-.226)
			elif key=="mount":
				target.y = .02
			await shot(key,target,.158,Vector3(.22,PI/2,0))
			await shot(key+"-top",target,.158,Vector3(-1.24,-PI/2,0))
		model.free()
	FileAccess.open(folder.path_join("catalog.json"),FileAccess.WRITE).store_string(JSON.stringify(data,"\t"))
	if render:
		var group := Node3D.new()
		add_child(group)
		for id in ["rifle_mcx","rifle_slr","smg_hornet","pistol_p9","rifle_rem700"]:
			var model := WeaponModels.build_stack(ItemStack.create(id))
			model.position.y = .54 - .30 * group.get_child_count()
			group.add_child(model)
		var body := (load("res://assets/survivor/bodies/operator.glb") as PackedScene).instantiate() as Node3D
		body.position = Vector3(0,-.88,1.0)
		group.add_child(body)
		await shot("lineup",Vector3(0,0,.26),1.96,Vector3(0,PI/2,0))
		await shot("crowns",Vector3(0,.43,-.07),.52,Vector3(-.32,PI/2,0))
		group.free()
		var hosts := ids.filter(func(id): return ItemDB.items[id].has("weapon") and id!="rifle_slr")
		for start in range(0,hosts.size(),3):
			var page := Node3D.new()
			add_child(page)
			var lineup := ["rifle_slr"] + hosts.slice(start,start+3)
			for id in lineup:
				var model := WeaponModels.build_stack(ItemStack.create(id))
				model.position.y = .71 - page.get_child_count()*.44
				page.add_child(model)
			print("LINEUP ",start," ",lineup)
			await shot("profile-%02d"%start,Vector3(0,0,-.11),1.92,Vector3(0,PI/2,0))
			page.free()
		for i in 2:
			var stack := ItemStack.create(["rifle_slr","rifle_mcx"][i])
			for id in ["part_red_dot_micro","part_magnifier_3x"]:
				var item := ItemStack.create(id)
				var result := WeaponParts.evaluate(stack,WeaponParts.part_of(item).slot,item)
				if result.code!="ok":
					errors += 1
					continue
				WeaponParts._commit(stack,result.plan)
			var model := WeaponModels.build_stack(stack)
			add_child(model)
			model.position.y = .22 - i*.36
		await shot("shared",Vector3(0,0,0),.76,Vector3(-.14,PI/2,0))
	print("Catalog ",data.size()," errors ",errors)
	get_tree().quit(int(errors>0))

func vec(p: Vector3) -> Array:
	return [p.x,p.y,p.z]

func measure(root: Node3D) -> Dictionary:
	var box := AABB()
	var bases := {}
	for m: MeshInstance3D in root.find_children("*","MeshInstance3D",true,false):
		if not m.is_visible_in_tree():
			continue
		var xf := WeaponModels._relative_xf(m,root)
		bases[str(xf.basis)] = true
		var b := xf * m.get_aabb()
		box = box.merge(b) if box.has_surface() else b
	return {"min":vec(box.position),"size":vec(box.size),"bases":bases.keys()}

func sample(s: ItemStack, model: Node3D) -> void:
	var rail := WeaponParts.Rails.rail(s.id,s.parts,"optic")
	if rail.is_empty():
		return
	var points := {}
	for m: MeshInstance3D in model.find_children("*","MeshInstance3D",true,false):
		if not m.is_visible_in_tree() or m.get_meta("slot","") in ["optic","rear","magnifier","riser"]:
			continue
		var xf := WeaponModels._relative_xf(m,model)
		for i in m.mesh.get_surface_count():
			for vertex: Vector3 in m.mesh.surface_get_arrays(i)[Mesh.ARRAY_VERTEX]:
				var p := xf * vertex * 1000
				if -p.z >= rail[0] and -p.z <= rail[1] and absf(p.y-rail[2])<6 and absf(p.x)<18:
					points[p.snapped(Vector3.ONE*.05)] = true
	var f := FileAccess.open(folder.path_join(s.id+".csv"),FileAccess.WRITE)
	for p: Vector3 in points:
		f.store_line("%f,%f,%f"%[-p.z,p.x,p.y-rail[2]])

func shot(key: String, target: Vector3, height: float, angles: Vector3) -> void:
	camera.rotation = angles
	camera.position = target + camera.basis.z * 3
	camera.size = height
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	if get_viewport().get_texture().get_image().save_jpg(folder.path_join(key+".jpg"),.96) != OK:
		errors += 1
