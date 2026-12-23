extends "res://tools/weapons/raid_review.gd"
## Use the same temporary profile, Woodlands raid and live HUD as the art review.
## -- ABSOLUTE_FOLDER rifle_m4_carbine studio motion
## LH_ADS_HOST selects one weapon. LH_ADS_STOPS=all includes every legal rail stop.

var report: FileAccess
var sequence := 0
var failures := 0
var folder_path: String
var actor: Player
var catalog := {}
var seen := {}
var chase := OS.get_environment("LH_ADS_CHASE") == "1"
var transitions := OS.get_environment("LH_ADS_TRANSITIONS") == "1"
var walk := OS.get_environment("LH_ADS_WALK") == "1"

func _fit(s: ItemStack, id: String) -> bool:
	var item := ItemStack.create(id)
	var bag := InvGrid.new(12,12)
	bag.add_auto(item)
	return WeaponParts.fit(s,item,[bag]).is_empty()

func _hosts(id: String) -> Dictionary:
	var variants := {"base":[]}
	# These sets switch the entire host scene in WeaponModels.build_stack.
	if id == "rifle_galil":
		variants.ace = ["part_galil_handguard_modern","part_galil_stock_modern"]
	if id == "rifle_ak47":
		variants.zenit = ["part_ak_zenit_b13","part_ak_zenit_liderhg","part_ak_zenit_pt1","part_ak_zenit_rk3a"]
	for mount in catalog.mount:
		if _fit(ItemStack.create(id),mount):
			variants[mount] = [mount]
	var hosts := {}
	for variant in variants:
		var s := ItemStack.create(id)
		for part in variants[variant]:
			if not _fit(s,part):
				push_error("Invalid variant " + variant)
				failures += 1
		if s.parts.has("optic"):
			WeaponParts.remove(s,"optic",[InvGrid.new(12,12)])
		hosts[variant] = s
	return hosts

func _builds(s: ItemStack) -> Array:
	var result := []
	if WeaponParts.integrated_optic(s):
		result.append(s)
		for sensor in catalog.sensor:
			var enhanced := ItemStack.from_dict(s.to_dict())
			if _fit(enhanced,sensor):
				result.append(enhanced)
		return result
	if not "rear" in WeaponParts.slots(s):
		result.append(s)
	for rear in catalog.rear:
		var irons := ItemStack.from_dict(s.to_dict())
		if WeaponParts.part_of(ItemStack.create(rear)).get("own_front",false):
			if not _fit(irons,"part_handguard_ris"):
				_fit(irons,"part_handguard_slim")
		if _fit(irons,rear) and WeaponParts.irons(irons):
			result.append(irons)
	for optic in catalog.optic:
		var fitted := ItemStack.from_dict(s.to_dict())
		if fitted.parts.has("rear") and not WeaponParts.part_of(fitted.parts.rear).get("folded_backup",false):
			WeaponParts.remove(fitted,"rear",[InvGrid.new(12,12)])
		if not _fit(fitted,optic):
			continue
		_add_pairs(result, fitted)
		if "riser" in WeaponParts.slots(fitted):
			var raised := ItemStack.from_dict(fitted.to_dict())
			if _fit(raised, "part_m249_riser"):
				_add_pairs(result, raised)
	return result

func _add_pairs(result: Array, fitted: ItemStack) -> void:
	result.append(fitted)
	for partner in catalog.magnifier:
		var pair := ItemStack.from_dict(fitted.to_dict())
		if not _fit(pair,partner):
			continue
		result.append(pair)
		# The alternate carrier is shorter over the folded rear assembly.
		if partner == "part_magnifier_3x" and pair.parts.has("riser") and pair.id in ["lmg_m249_field","lmg_m249_para"] and pair.parts.has("rear"):
			var bare := ItemStack.from_dict(pair.to_dict())
			if WeaponParts.remove(bare,"rear",[InvGrid.new(12,12)]).is_empty():
				result.append(bare)
			else:
				failures += 1

func motion_review(raid: Raid, folder: String, simulation: bool) -> void:
	if simulation or not OS.get_cmdline_user_args().has("studio"):
		push_error("Use studio motion with a rendering device")
		get_tree().quit(1)
		return
	folder_path = folder
	report = FileAccess.open(folder.path_join("ads.csv"),FileAccess.WRITE)
	if report == null:
		get_tree().quit(1)
		return
	report.store_csv_line(["weapon","variant","rear","optic","magnifier","sensor","stop","kind","mode","zoom","view","resolution","fov","scope_fov","offset_px","radius_px","red_px","screen","evidence"])
	actor = raid.player
	actor.intent_override = DPMIntent.new()
	get_window().size = Vector2i(1024,576)
	if OS.get_environment("LH_ADS_TALL") == "1":
		get_window().size = Vector2i(1280,960)
		Game.settings.fov = 90
	await get_tree().create_timer(1.2).timeout
	# Drive the production input, pose and camera in fixed steps independent of
	# image readback speed. The raid, HUD and viewport still render normally.
	actor.weapons.set_process(false)
	actor.set_physics_process(false)
	var ids := ItemDB.items.keys()
	ids.sort()
	for slot in ["optic","magnifier","rear","mount","sensor"]:
		catalog[slot] = ids.filter(func(id): return ItemDB.items[id].get("part",{}).get("slot","") == slot)
	var hosts_filter := OS.get_environment("LH_ADS_HOST").split(",",false)
	var optics_filter := OS.get_environment("LH_ADS_OPTICS").split(",",false)
	var magnifier_filter := OS.get_environment("LH_ADS_MAGNIFIER")
	for id in ids:
		if not ItemDB.items[id].has("weapon"):
			continue
		var hosts := _hosts(id)
		for variant in hosts:
			for s: ItemStack in _builds(hosts[variant]):
				if not magnifier_filter.is_empty() and (not s.parts.has("magnifier") or s.parts.magnifier.id != magnifier_filter):
					continue
				if not (hosts_filter.is_empty() and optics_filter.is_empty()) and id not in hosts_filter \
						and (not s.parts.has("optic") or s.parts.optic.id not in optics_filter):
					continue
				var rows := WeaponParts.Rails.choices(s,"optic")
				if rows.is_empty():
					await _review(s,variant,"fixed")
				for row in rows:
					if row.blocked or (row.key[1] != 0 and OS.get_environment("LH_ADS_STOPS") != "all"):
						continue
					if WeaponParts.Rails.move(s,"optic",row.key,WeaponParts.signature(s)) != "":
						failures += 1
						continue
					await _review(s,variant,str(row.key[1]))
			print("ADS ",id," ",variant," frames ",sequence," flags ",failures)
	report.close()
	if hosts_filter.is_empty() and optics_filter.is_empty() and magnifier_filter.is_empty():
		for slot in catalog:
			for id in catalog[slot]:
				if not seen.has(id):
					push_error("No fixture for " + id)
					failures += 1
	print("ADS frames ",sequence," flags ",failures)
	get_tree().quit(1 if failures or not sequence else 0)

func _advance(frames: int) -> void:
	const DT := 1.0/30.0
	for i in frames:
		actor.weapons._process(DT)
		actor.camera.fov = lerpf(actor.camera.fov,actor.weapons.target_fov(),DT*14.0)
		actor.view.physics_update(DT)

func _review(s: ItemStack, variant: String, stop: String) -> void:
	var w := actor.weapons
	var build := ItemStack.from_dict(JSON.parse_string(JSON.stringify(s.to_dict())))
	if not build or (WeaponParts.moddable(build) and not WeaponParts.validate_build(build).is_empty()):
		push_error("Invalid restored fixture " + s.id)
		failures += 1
		return
	actor.view.set_third_person(chase)
	for slot in ["primary","secondary"]:
		actor.loadout.unequip(slot)
	actor.loadout.equip(ItemDB.weapon(build.id).slot,build)
	w.equip_initial()
	if w.stack != build or w._signature != WeaponParts.signature(s):
		push_error("Could not equip " + s.id)
		failures += 1
		return
	var fields := PackedStringArray([s.id,variant + ("+riser" if s.parts.has("riser") else "")])
	for slot in ["rear","optic","magnifier","sensor"]:
		fields.append(s.parts[slot].id if s.parts.has(slot) else "")
	for slot in catalog:
		if s.parts.has(slot):
			seen[s.parts[slot].id] = true
	fields.append(stop)
	fields.append(String(w.model.get_meta("sight_kind","")))
	w.thermal.switched_on = true
	_advance(38)
	Input.action_press("aim")
	if chase and w.ar_display:
		_advance(20)
		if actor.view.sights < .999 or not actor.camera.current or not w.ar_display._current:
			push_error("AR optic did not enter the first-person eye")
			failures += 1
	elif chase:
		_advance(20)
		if not actor.view.shoulder_aiming() or get_viewport().get_camera_3d() != actor.view.chase:
			push_error("Shoulder view did not activate")
			failures += 1
		if transitions:
			await _intermediate("shoulder")
		Input.action_press("scope_zoom_in")
		_advance(1)
		Input.action_release("scope_zoom_in")
	if transitions:
		_advance(3)
		await _intermediate("raising")
	_advance(34)
	var modes := ThermalOptic.available(build,true) if ThermalOptic.electronic(build) else ["glass"]
	if ThermalOptic.electronic(build):
		modes.append("passive")
	for mode in modes:
		var zoom := WeaponParts.zoom_range(build)
		var steps := WeaponParts.zoom_steps(build)
		if steps.is_empty():
			steps = range(int(zoom.x),int(zoom.y)+1)
		if mode == "passive":
			w.thermal.toggle_power()
			_advance(2)
			steps = [w.thermal.forced_zoom()]
		elif mode != "glass" and mode != w.thermal.shown:
			w.thermal.cycle_mode()
		for step in steps:
			w._scope_zoom_target = float(step)
			_advance(30)
			await _capture(fields,mode,step,"chase_ads" if chase else "first")
	if walk:
		await _walk_aimed()
	Input.action_release("aim")
	if transitions:
		_advance(3)
		await _intermediate("lowering")
	_advance(35)
	if w.ar_display and (w.ar_display._current or (chase and not actor.view.chase.current)):
		push_error("Active display or wrong camera after lowering " + s.id)
		failures += 1
	if w.ads_t > 0 or w.scope_overlay() > 0 or w._scope_viewport.render_target_update_mode != SubViewport.UPDATE_DISABLED:
		push_error("Stale scope after lowering " + s.id)
		failures += 1

## Restore automatic physics and animation to exercise stance and motion
## against terrain. Use a host or optic filter for short review runs.
func _walk_aimed() -> void:
	var start := actor.global_transform
	var w := actor.weapons
	actor.set_physics_process(true)
	w.set_process(true)
	actor.intent_override.move = Vector2(0,-1)
	await get_tree().create_timer(0.32).timeout
	await _intermediate("walking")
	if actor.global_position.distance_to(start.origin) < 0.1 or not w.is_aiming():
		push_error("Did not walk in ADS " + w.stack.id)
		failures += 1
	actor.intent_override.move = Vector2.ZERO
	actor.intent_override.crouch = true
	await get_tree().create_timer(0.45).timeout
	await _intermediate("crouch")
	if not actor.crouching or not w.is_aiming():
		push_error("Did not crouch in ADS " + w.stack.id)
		failures += 1
	actor.intent_override.crouch = false
	actor.global_transform = start
	actor.velocity = Vector3.ZERO
	await get_tree().create_timer(0.45).timeout
	w.set_process(false)
	actor.set_physics_process(false)

func _intermediate(label: String) -> void:
	await settle(2)
	var image := get_viewport().get_texture().get_image()
	if image.save_jpg(folder_path.path_join("%05d_%s.jpg" % [sequence,label]),0.96) != OK:
		failures += 1

func _capture(fields: PackedStringArray, mode: String, step: int, view: String) -> void:
	var w := actor.weapons
	var cam := actor.camera
	await settle(2)
	var img := get_viewport().get_texture().get_image()
	var size := img.get_size()
	var flags := PackedStringArray()
	if get_viewport().get_camera_3d() != cam or not w.model.is_visible_in_tree() or w.ads_t < 0.999 or actor.dead:
		flags.append("pose")
	if not is_equal_approx(w._scope_zoom,step) or (mode != "glass" and w.thermal.shown != ("" if mode == "passive" else mode)):
		flags.append("state")
	var sight := w.model.get_node_or_null("Sight") as Marker3D
	var center := sight.position if sight else Vector3.ZERO
	if not sight:
		flags.append("no sight")
	if w._scoped():
		if not is_instance_valid(w._scope_display) or not w._scope_display.is_visible_in_tree() or w.scope_overlay() < 0.99:
			flags.append("lens")
		else:
			center = w._scope_center
	var pt := w.viewmodel.transform * (w.model.transform * center)
	var factor := 0.5*size.y/(tan(deg_to_rad(cam.fov)*0.5)*maxf(-pt.z,0.0001))
	var offset := Vector2(pt.x,-pt.y)*factor
	var radius := w._scope_radius * 0.94 * factor if w._scoped() else 0.0
	if -pt.z <= cam.near or offset.length() > size.y*0.04:
		flags.append("position")
	var red := 0
	if w.has_electronic_optic():
		for x in range(-14,15):
			for y in range(-14,15):
				var pixel := img.get_pixel(size.x/2+x,size.y/2+y)
				if pixel.r > 0.54 and pixel.r > maxf(pixel.g,pixel.b)*1.55:
					red += 1
		if red < 2:
			flags.append("dot")
	sequence += 1
	var name := "%05d.jpg" % sequence
	if img.save_jpg(folder_path.path_join(name),0.96) != OK:
		flags.append("capture")
	if not flags.is_empty():
		failures += 1
	report.store_csv_line(fields+PackedStringArray([mode,str(step),view,"%dx%d" % [size.x,size.y],"%.2f"%cam.fov,"%.2f"%w._scope_camera.fov if w._scoped() else "","%.2f"%offset.length(),"%.2f"%radius,str(red),"+".join(flags) if flags else "clear",name]))
	report.flush()
