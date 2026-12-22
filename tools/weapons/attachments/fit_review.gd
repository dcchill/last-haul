extends Node
## Actual FIELD OS preview and two opposing close views of the selected slot.
## -- ABSOLUTE_OUTPUT [--capture] [--finishes] [--stops] [--scale] [--host=ID] [--only ITEM_ID ...]
## Every row is a build, not an inference from the platform string.
const Preview := preload("res://scripts/field_os/preview.gd")
const Rails := WeaponParts.Rails
const SPECIAL := {
	"rifle_galil":["part_galil_handguard_modern","part_galil_stock_modern"],
	"rifle_ak47":["part_ak_zenit_liderhg","part_ak_zenit_pt1","part_ak_zenit_rk3a","part_ak_zenit_b13"]
}
const SCOPED := ["rifle_ak47","rifle_rem700","shotgun_farmhand","smg_vektor_m45"]
var preview := Preview.new()
var cameras := []
var folder: String
var report: FileAccess
var options := OS.get_cmdline_user_args()
var seen := {}
var count := 0
var failures := 0
var flags := 0
var parts := {}
var by_slot := {}
var capture := false
var scale_check := preload("res://tools/weapons/scale/geometry.gd").new()
var cycles := {}

func _ready() -> void:
	capture = "--capture" in options
	if options.is_empty() or not options[0].is_absolute_path() or (capture and DisplayServer.get_name() == "headless"):
		push_error("Supply an external directory and use a rendering device for captures")
		get_tree().quit(2)
		return
	folder = options[0]
	DirAccess.make_dir_recursive_absolute(folder)
	report = FileAccess.open(folder.path_join("fit.csv"),FileAccess.WRITE)
	if not report:
		get_tree().quit(2)
		return
	report.store_csv_line(["weapon","part","slot","finish","face","stop","build","surfaces","gap_mm","screen","visual","evidence"])
	var frame := Control.new()
	frame.size = Vector2(512,256)
	add_child(frame)
	frame.add_child(preview)
	WeaponModels.hd = false
	var ids := ItemDB.items.keys()
	ids.sort()
	var selected_host := ""
	for arg in options:
		if arg.begins_with("--host="):
			selected_host = arg.trim_prefix("--host=")
	for id in ids:
		var p: Dictionary = ItemDB.items[id].get("part",{})
		if p.is_empty():
			continue
		parts[id] = p
		if not by_slot.has(p.slot):
			by_slot[p.slot] = []
		by_slot[p.slot].append(id)
	for gun in ids:
		if selected_host != "" and gun != selected_host:
			continue
		if ItemDB.weapon(gun).get("slots",[]).is_empty():
			continue
		for id in parts:
			if "--only" in options and id not in options and gun not in options:
				continue
			var p: Dictionary = parts[id]
			if not WeaponParts.matches_host(ItemDB.weapon(gun),p):
				continue
			for host: ItemStack in _hosts(gun,p.slot):
				if _install(host,id):
					await _positions(host,p.slot)
		if gun == "rifle_ak47" and "--only" not in options:
			WeaponModels.hd = true
			var factory := ItemStack.create(gun)
			for slot in factory.parts:
				await _positions(factory,slot)
			WeaponModels.hd = false
		report.flush()
		print("FIT through ",gun," ",count," rows, ",flags," warnings, ",failures," errors")
	report.close()
	if "--cycles" in options:
		await _cycles()
	print("Fit audit ",count," builds, ",flags," warnings, ",failures," failures")
	get_tree().quit(int(failures > 0 or count == 0))

func _install(s: ItemStack, id: String) -> bool:
	var item := ItemStack.create(id)
	var result := WeaponParts.evaluate(s,parts[id].slot,item)
	if result.code != "ok":
		return false
	WeaponParts._commit(s,result.plan)
	return true

func _remove(s: ItemStack, slot: String) -> void:
	if not s.parts.has(slot):
		return
	var result := WeaponParts.evaluate(s,slot,null,"remove")
	if result.code == "ok":
		WeaponParts._commit(s,result.plan)

## Vary ancestors independently of unrelated siblings. Keep both the normal
## furniture and the sets that replace the underlying artwork as whole units.
func _vary(hosts: Array, parent: String) -> Array:
	var out := hosts.duplicate()
	for s: ItemStack in hosts:
		for key in by_slot[parent]:
			if not WeaponParts.matches_host(s.def().weapon,parts[key]):
				continue
			var copy := ItemStack.from_dict(s.to_dict())
			if _install(copy,key):
				out.append(copy)
	return out

func _hosts(gun: String, slot: String) -> Array:
	var host := ItemStack.create(gun)
	if slot in ["optic","magnifier","riser","rear"]:
		_remove(host,"optic")
		_remove(host,"rear")
	var hosts := [host]
	if slot == "magnifier" and gun in ["lmg_m249_field","lmg_m249_para"]:
		# The parked rear leaf is part of the visible saddle in this pairing.
		hosts.append(ItemStack.create(gun))
	# Factory furniture can reject a different barrel. Its bare parent is
	# selectable after the player has removed the handguard in the editor.
	if slot == "barrel":
		var bare := ItemStack.create(gun)
		_remove(bare,"handguard")
		hosts.append(bare)
	if slot in ["handguard","muzzle","rear","under","cover","side"] and "barrel" in WeaponParts.slots(host):
		_remove(host,"handguard")
		hosts = _vary(hosts,"barrel")
	if slot in ["under","side","cover","rear"]:
		hosts = _vary(hosts,"handguard")
	if slot == "cheek" or (gun == "rifle_rem700" and slot == "under"):
		hosts = _vary(hosts,"stock")
	if slot in ["optic","magnifier","riser"]:
		hosts = _vary(hosts,"mount")
	if gun in SPECIAL:
		var special := ItemStack.create(gun)
		for key in SPECIAL[gun]:
			if not _install(special,key):
				push_error("Cannot build "+gun+" with "+key)
				failures += 1
		hosts.append(special)
	if slot in ["magnifier","riser"]:
		hosts = _vary(hosts,"optic")
		if slot == "magnifier" and "--scale" in options:
			hosts = _vary(hosts,"riser")
			for build: ItemStack in hosts.duplicate():
				if build.parts.has("riser"):
					var low := ItemStack.from_dict(build.to_dict())
					_remove(low,"riser")
					hosts.append(low)
	elif slot not in ["optic","rear"] and gun in SCOPED:
		# The first mounted dot selects the common scoped host resource.
		for build: ItemStack in hosts.duplicate():
			var scoped := ItemStack.from_dict(build.to_dict())
			if gun == "rifle_ak47" and not scoped.parts.has("mount"):
				_install(scoped,"part_ak_zenit_b13")
			if _install(scoped,"part_red_dot_micro"):
				hosts.append(scoped)
	return hosts

func _positions(s: ItemStack, slot: String) -> void:
	var part: ItemStack = s.parts[slot]
	var key := s.id + ":" + slot + ":" + WeaponParts.signature(s) + str(WeaponModels.hd)
	if seen.has(key):
		return
	seen[key] = true
	if "--cycles" in options and not WeaponModels.hd:
		cycles.get_or_add(part.id,[]).append([s.to_dict(),slot])
	var rail_slot := "optic" if slot in ["magnifier","riser"] else slot
	var rows := Rails.choices(s,rail_slot) if "--stops" in options else []
	if rows.is_empty():
		rows.append({"blocked":false,"key":["fixed",0]})
	var finishes := [""]
	if "--finishes" in options and not WeaponModels.hd:
		finishes.append_array(parts[part.id].get("finishes",[]))
	for row in rows:
		if row.blocked:
			continue
		if row.key[0] != "fixed" and Rails.move(s,rail_slot,row.key,WeaponParts.signature(s)) != "":
			push_error("Invalid seat "+key)
			failures += 1
			continue
		for finish in finishes:
			part.finish = finish
			await _check(s,slot,row.key)

## Alternate complete presets grouped by shared item. Reconstruct from the
## save, remove, and refit the same instance. Restore dependencies in order.
func _cycles() -> void:
	var file := FileAccess.open(folder.path_join("cycles.csv"),FileAccess.WRITE)
	file.store_csv_line(["cycle","item","weapon","slot","build","result"])
	for cycle in 20:
		for id in cycles:
			for entry in cycles[id]:
				var s := ItemStack.from_dict(entry[0])
				var slot: String = entry[1]
				var signature := WeaponParts.signature(s)
				var result := _refit(s,slot)
				if not result.is_empty():
					failures += 1
				file.store_csv_line([str(cycle+1),id,s.id,slot,signature,"pass" if result.is_empty() else result])
		file.flush()
		print("Switch pass ",cycle+1," failures ",failures)
		await get_tree().process_frame
	file.close()

func _refit(s: ItemStack, slot: String) -> String:
	var signature := WeaponParts.signature(s)
	var original := s.parts.duplicate()
	var removal := WeaponParts.evaluate(s,slot,null,"remove")
	if removal.code!="ok":
		return removal.code
	WeaponParts._commit(s,removal.plan)
	if s.parts.has(slot):
		return "stale part"
	for key in WeaponParts.ORDER:
		if not original.has(key) or s.parts.has(key):
			continue
		var fit := WeaponParts.evaluate(s,key,original[key])
		if fit.code!="ok":
			return fit.code
		WeaponParts._commit(s,fit.plan)
	if WeaponParts.signature(s)!=signature:
		return "changed preset"
	var model := WeaponModels.build_stack(s)
	var selected := []
	for m: MeshInstance3D in model.find_children("*","MeshInstance3D",true,false):
		if m.visible and m.name!="Carrier" and _belongs(m,model,slot):
			selected.append(m)
	var issue := scale_check.compare(s,slot,selected,model)
	model.free()
	return issue

func _belongs(m: MeshInstance3D, model: Node3D, slot: String) -> bool:
	if m.has_meta("slot"):
		return m.get_meta("slot") == slot
	var parent := m.get_parent()
	while parent and parent != model:
		if parent.name == "Part_" + slot or (parent.name == "Optic" and slot == "optic") or (parent.name == "Mag" and slot == "magazine"):
			return true
		parent = parent.get_parent()
	return false

func _check(s: ItemStack, slot: String, stop: Array) -> void:
	var item: ItemStack = s.parts[slot]
	var issue := WeaponParts.validate_build(s)
	var signature := WeaponParts.signature(s)
	var restored := ItemStack.from_dict(s.to_dict())
	if not restored or WeaponParts.signature(restored) != signature:
		issue = "save mismatch"
	preview.inspect(s)
	var model := preview.pivot.get_child(0) as Node3D
	var box := AABB()
	var others := []
	var surfaces := 0
	var selected := []
	for m: MeshInstance3D in model.find_children("*","MeshInstance3D",true,false):
		if not m.is_visible_in_tree():
			continue
		var xf := WeaponModels._relative_xf(m,model)
		if not m.mesh or not xf.is_finite() or absf(xf.basis.determinant()) < .000001:
			issue = "invalid mesh or transform"
			continue
		var bounds := xf * m.get_aabb()
		if not _belongs(m,model,slot):
			others.append(bounds)
			continue
		if m.name != "Carrier":
			selected.append(m)
		for index in m.mesh.get_surface_count():
			surfaces += 1
			if not m.get_active_material(index):
				issue = "missing material"
		box = box.merge(bounds) if box.has_surface() else bounds
	var hd := model.get_meta("hd",false) as bool
	if hd:
		signature += "|HD"
		box = ItemModels.visual_bounds(model.get_child(0))
	elif not box.has_surface() or surfaces == 0:
		issue = "no visible slot mesh"
	elif issue.is_empty() and "--scale" in options:
		issue = scale_check.compare(s,slot,selected,model)
		if issue.is_empty() and slot == "magnifier":
			var front := []
			for m: MeshInstance3D in model.find_children("*","MeshInstance3D",true,false):
				if m.name != "Carrier" and _belongs(m,model,"optic") and m.is_visible_in_tree():
					front.append(m)
			issue = scale_check.compare(s,"optic",front,model)
	var gap := INF
	for other: AABB in others:
		var separation := box.position - other.end
		gap = minf(gap,separation.max(other.position - box.end).max(Vector3.ZERO).length() * 1000)
	var screen := "integrated" if hd else "clear"
	if not hd and gap > 1.5:
		screen = "check contact"
		flags += 1
	var evidence := ""
	count += 1
	if capture:
		evidence = "%06d.jpg" % count
		if not await _save(model,box,evidence):
			issue = "capture failed"
	if issue != "":
		if failures < 10:
			push_error(signature+" "+slot+" "+issue)
		failures += 1
	report.store_csv_line([s.id,item.id,slot,item.finish,stop[0],str(stop[1]),signature,str(surfaces),
		"" if hd else str(snappedf(gap,.01)),screen if issue == "" else issue,"BLOCKED" if issue == "" else "FAIL",evidence])
	if count % 250 == 0:
		report.flush()
		await get_tree().process_frame

func _save(model: Node3D, box: AABB, path: String) -> bool:
	if cameras.is_empty():
		for angle in [Vector3(.29,-.5,0),Vector3(-.21,2.68,0)]:
			var vp := SubViewport.new()
			vp.world_3d = preview.vp.find_world_3d()
			vp.transparent_bg = true
			vp.size = Vector2i(384,256)
			vp.mesh_lod_threshold = .01
			vp.msaa_3d = Viewport.MSAA_4X
			vp.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
			vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
			add_child(vp)
			var cam := Camera3D.new()
			cam.projection = Camera3D.PROJECTION_ORTHOGONAL
			cam.rotation = angle
			vp.add_child(cam)
			cameras.append(cam)
	preview.pivot.rotation = Vector3.ZERO
	preview._frame()
	for cam: Camera3D in cameras:
		var span := (cam.global_transform.affine_inverse() * model.global_transform * box).size
		cam.size = maxf(.065,maxf(span.y,span.x / 1.5) * 1.36)
		cam.position = model.global_transform * box.get_center() + cam.basis.z * 3.0
	await RenderingServer.frame_post_draw
	var sheet := Image.create_empty(1280,256,false,Image.FORMAT_RGBA8)
	sheet.fill(Color("545a60"))
	var x := 0
	for vp: SubViewport in [preview.vp,cameras[0].get_viewport(),cameras[1].get_viewport()]:
		var image := vp.get_texture().get_image()
		if image == null or not image.get_used_rect().has_area():
			return false
		image.convert(Image.FORMAT_RGBA8)
		sheet.blend_rect(image,Rect2i(Vector2i.ZERO,image.get_size()),Vector2i(x,0))
		x += image.get_width()
	return x == sheet.get_width() and sheet.save_jpg(folder.path_join(path),.9) == OK
