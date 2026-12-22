extends "res://tools/animation_review/review.gd"
## Run in an isolated user-data directory. The player, arms, survivor and
## assembly are the production objects. Only the input clock is synthetic.
const Renderer := preload("res://tools/animation_review/grip_debug_renderer.gd")
const Rails := WeaponParts.Rails
const SLOTS := ["barrel", "handguard", "stock", "mount", "grip", "under", "optic"]
var output: String
var player := Player.new()
var w: PlayerWeapons
var skin: SurvivorModel
var camera: Camera3D
var probe := Renderer.new()
var cases := {}
var render := false
var diagnostics := false
var csv: FileAccess
var failed := 0
var hits := 0
var count := 0

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty() or not args[0].is_absolute_path():
		push_error("Pass an absolute output directory")
		get_tree().quit(2)
		return
	output = args[0]
	WeaponModels.hd = false
	DirAccess.make_dir_recursive_absolute(output)
	render = args.has("capture")
	diagnostics = args.has("geometry")
	var headless := DisplayServer.get_name() == "headless"
	if render and headless:
		push_error("Captures need a rendering device")
		get_tree().quit(2)
		return
	setup_stage(args)
	camera = get_viewport().get_camera_3d()
	camera.environment.background_mode = Environment.BG_COLOR
	camera.environment.background_color = Color("596566")
	camera.environment.ambient_light_energy = 0.95
	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-15,-105,0)
	fill.light_energy = 1.2
	add_child(fill)
	Profile.new_profile()
	player.setup(Profile.loadout, Profile.character)
	player.start_in_first_person = true
	player.process_mode = Node.PROCESS_MODE_DISABLED
	add_child(player)
	player.dpm.state.grounded = true
	player.camera.environment = camera.environment
	player.camera.cull_mask = 2
	w = player.weapons
	w.arms = PlayerWeapons.ViewHands.new()
	w.viewmodel.add_child(w.arms)
	skin = player.body.skin
	if headless:
		skin = SurvivorModel.create(null)
		add_child(skin)
	add_child(probe)
	probe.layers = 1 << 19
	if args.has("motion"):
		await _motion()
		get_tree().quit(1 if failed else 0)
		return
	csv = FileAccess.open(output.path_join("hands.csv"), FileAccess.WRITE)
	csv.store_csv_line(["case","weapon"] + SLOTS + ["stop","left","right","view_mm","body_mm","automatic","warnings","captures","visual"])
	for id in ItemDB.items:
		if ItemDB.items[id].has("weapon") and (not args.has("only") or args.has(id)):
			_enumerate(ItemStack.create(id))
	if args.has("other_hosts"):
		_other_hosts()
	print("Hand contexts ", cases.size())
	var first := 1
	var last := cases.size()
	var required := PackedStringArray()
	for arg in args:
		if arg.begins_with("from="):
			first = int(arg.trim_prefix("from="))
		if arg.begins_with("to="):
			last = int(arg.trim_prefix("to="))
		if arg.begins_with("part="):
			required.append(arg.trim_prefix("part="))
	if first < 1 or first > last or last > cases.size():
		push_error("Invalid hand matrix range")
		get_tree().quit(2)
		return
	count = first-1
	var tested := 0
	for item: ItemStack in cases.values().slice(first-1,last):
		var installed := _ids(item)
		var selected := true
		for id in required:
			selected = selected and installed.has(id)
		if not selected:
			count += 1
			continue
		await _exercise(item)
		tested += 1
		if count % 50 == 0:
			print("Hands ",count,"/",cases.size()," warnings ", hits," failures ",failed)
			csv.flush()
		if count % 8 == 0:
			await get_tree().process_frame
	csv.close()
	if tested == 0:
		failed += 1
	print("HANDS ", tested, " samples / ", hits, " contact flags / ", failed, " failures")
	get_tree().quit(1 if failed else 0)

## Additional scoped host meshes from fit_review. The scoped Zenit set is
## already included in the primary pass. Only the factory AK has an HD
## body replacement. Its first-person model always uses the modular host.
func _other_hosts() -> void:
	var originals := cases
	cases = {}
	for item: ItemStack in originals.values():
		if item.id not in ["rifle_ak47","rifle_rem700","shotgun_farmhand","smg_vektor_m45"]:
			continue
		var copy := item
		if item.id == "rifle_ak47" and not item.parts.has("mount"):
			copy = _change(item,"mount","part_ak_railed_cover")
		if copy:
			copy = _change(copy,"optic","part_red_dot_micro")
		if copy and not originals.has("/".join(_ids(copy))):
			_record(copy)
	var factory := ItemStack.create("rifle_ak47")
	if originals.has("/".join(_ids(factory))):
		_record(factory)
	# Changing one handguard on a complete appearance set also changes
	# the underlying mesh. Check each mixed assembly from the fit audit.
	for item: ItemStack in originals.values():
		if item.parts.has("under") or not item.parts.has("stock"):
			continue
		if item.parts.stock.id == "part_ak_zenit_pt1":
			if not item.parts.has("grip") or item.parts.grip.id != "part_ak_zenit_rk3a":
				continue
		elif item.parts.stock.id != "part_galil_stock_modern":
			continue
		for mixed in _variants(item,"handguard"):
			if not originals.has("/".join(_ids(mixed))):
				_record(mixed)
	WeaponModels.hd = true

static func _change(item: ItemStack, slot: String, id := "") -> ItemStack:
	var build := ItemStack.from_dict(item.to_dict())
	var bag := InvGrid.new(16,16)
	if id == "":
		if build.parts.has(slot) and WeaponParts.remove(build,slot,[bag]) != "":
			return null
	else:
		var part := ItemStack.create(id)
		if not bag.add_auto(part) or WeaponParts.fit(build,part,[bag]) != "":
			return null
	return build

func _variants(item: ItemStack, slot: String) -> Array:
	var builds := []
	for id in WeaponParts.compatible_ids(item,slot):
		var build := _change(item,slot,id)
		if build:
			builds.append(build)
		else:
			failed += 1
			push_error("Unable to fit advertised option " + id)
	return builds

static func _ids(item: ItemStack) -> PackedStringArray:
	var ids := PackedStringArray([item.id])
	for k in SLOTS:
		ids.append(item.parts[k].id if item.parts.has(k) else "")
	ids.append(str(item.rail_positions.get("under", ["under",0])[1]) if Rails.movable(item.parts,"under") else "")
	return ids

func _record(item: ItemStack) -> void:
	if not item or (WeaponParts.moddable(item) and WeaponParts.validate_build(item) != ""):
		push_error("Invalid hand fixture")
		failed += 1
		return
	cases["/".join(_ids(item))] = item

func _enumerate(base: ItemStack) -> void:
	_record(base)
	var bare := _change(base,"under")
	var parents := [bare]
	if "handguard" in WeaponParts.slots(base):
		var empty := _change(bare,"handguard")
		parents.append(empty)
		var barrels := _variants(empty,"barrel")
		for item in [empty] + barrels:
			parents.append_array(_variants(item,"handguard"))
	if base.id == "rifle_rem700":
		parents.append_array(_variants(bare,"stock"))
		parents.append(_change(bare,"stock"))
	# Both equipment sets replace the host mesh when the set is complete.
	if base.id == "rifle_galil":
		parents.append(_change(_change(bare,"handguard","part_galil_handguard_modern"),"stock","part_galil_stock_modern"))
	if base.id == "rifle_ak47":
		var set_build := bare
		for key in ["part_ak_zenit_liderhg","part_ak_zenit_pt1","part_ak_zenit_rk3a","part_ak_zenit_b13"]:
			set_build = _change(set_build,ItemDB.items[key].part.slot,key)
		parents.append(set_build)
		parents.append(_change(set_build,"optic","part_red_dot_micro"))
	if base.id == "smg_fmg9":
		_record(_change(bare,"optic"))
	var seen := {}
	for item: ItemStack in parents:
		if not item:
			failed += 1
			push_error("Missing parent for " + base.id)
			continue
		var key := "/".join(_ids(item))
		if seen.has(key):
			continue
		seen[key] = true
		_record(item)
		if "grip" in WeaponParts.slots(item):
			_record(_change(item,"grip"))
			for grip in _variants(item,"grip"):
				_record(grip)
		for build: ItemStack in _variants(item,"under"):
			_record(build)
			for row in Rails.choices(build,"under"):
				if row.blocked:
					continue
				var moved := ItemStack.from_dict(build.to_dict())
				if Rails.move(moved,"under",row.key,WeaponParts.signature(moved)) != "":
					failed += 1
					push_error("Failed to move " + key)
				else:
					_record(moved)

func _settle(aimed: bool) -> void:
	w.ads_t = 1.0 if aimed else 0.0
	w.aim_held = aimed
	for tick in 12:
		w.state_t += 1.0/30
		w._animate(1.0/30)
		player.body.update_pose(1.0/30, player.global_position)
	player.camera.fov = w.target_fov()
	w.grip_hands.pose(w.arms,w.model.transform)
	if not player.body.skin:
		skin._apply_bones(player.body.joints)
	if render:
		w._update_scope_camera(1.0/30)

func _exercise(item: ItemStack) -> void:
	count += 1
	var label := "%05d" % count
	var row := PackedStringArray([label]) + _ids(item)
	player.loadout.slots.primary = item
	if w.model:
		w.model.hide()
	w._set_weapon("primary")
	w.state = "idle"
	w.state_t = 0
	var hands := w.grip_hands
	var profile := hands.profile
	var warnings := profile.diagnostics.duplicate()
	var drift := Vector2.ZERO
	var captures := PackedStringArray()
	var flags := PackedStringArray()
	for side in 2:
		if not profile.poses[side].valid():
			warnings.append("invalid pose")
		var slot := "grip" if side else "under" if item.parts.has("under") else "handguard"
		if item.parts.has(slot) and profile.sources[side] != item.parts[slot].id:
			warnings.append("missing " + slot)
	for aimed in [false,true]:
		_settle(aimed)
		if WeaponModels.hd and render and item.id == "rifle_ak47" and not item.parts.has("mount"):
			if not player.body._weapon or not player.body._weapon.get_meta("hd",false):
				warnings.append("missing HD body")
		var view := w.model.transform.affine_inverse() * w.arms.transform
		var body := player.body._weapon_pose(player.body.joints).affine_inverse() * skin._to_body
		for side in 2:
			var goal := profile.wrist(side)
			var actual := view * w.arms.rig.get_bone_global_pose(w.arms._chains[side][4])
			var bone: String = skin._sides["r" if side else "l"] + "Hand"
			var avatar := body * skin.skeleton.get_bone_global_pose(skin.skeleton.find_bone(bone))
			if not goal.is_finite() or not actual.is_finite() or not avatar.is_finite():
				warnings.append("nonfinite wrist")
			drift.x = maxf(drift.x,actual.origin.distance_to(goal.origin)*1000)
			drift.y = maxf(drift.y,avatar.origin.distance_to(hands.body_target(side).origin)*1000)
		if diagnostics and not aimed:
			probe.bind(w.model)
			var issue := probe.draw_contacts(hands,w.arms)
			if issue != "":
				flags.append(issue.replace("\n"," "))
		if render:
			player.camera.make_current()
			await _shot(label + ("_ads" if aimed else "_idle"), captures)
			if not aimed:
				_frame_body()
				await _shot(label + "_body", captures)
	if drift.x >= 1 or drift.y >= 1:
		warnings.append("wrist drift")
	if not warnings.is_empty():
		failed += 1
	if not flags.is_empty():
		hits += 1
	var result := "FAIL" if warnings.size() else "FLAG" if flags.size() else "PASS"
	csv.store_csv_line(row + PackedStringArray(profile.sources) + PackedStringArray(["%.4f" % drift.x,"%.4f" % drift.y,
		result," | ".join(warnings + flags)," ".join(captures),"BLOCKED"]))

func _frame_body() -> void:
	var left: Vector3 = player.body.global_transform * player.body.joints.wrist_l
	var right: Vector3 = player.body.global_transform * player.body.joints.wrist_r
	var target := left.lerp(right,0.5)
	camera.position = target + Vector3(0.70,-0.19,-0.18)
	camera.look_at(target)
	camera.cull_mask = PlayerBody.UPPER_LAYER
	camera.fov = 35.0
	camera.make_current()

## Play the existing visual clock, leaving the gameplay event queue empty.
## The AK track transfers each wrist separately. Interrupt each phase and
## compare the recovered arm and finger poses with the fitted idle state.
func _motion() -> void:
	csv = FileAccess.open(output.path_join("motion.csv"), FileAccess.WRITE)
	csv.store_csv_line(["weapon","left","right","exit_phase","sample","left_weight","right_weight","wrist_delta_mm","digit_delta_degrees","captures"])
	for parts in [
			["rifle_ak47","part_ak_handguard_long","part_ak_grip_ergo","part_grip_vertical"],
			["rifle_m4_carbine","part_handguard_slim","part_afg_jrc3","part_ar_grip_rubber"],
			["rifle_m16_service","part_handguard_slim","part_afg_jrc3"],
			["rifle_mcx","part_grip_folding"],
			["rifle_galil","part_galil_handguard_modern","part_galil_stock_modern","part_galil_grip_ergo","part_hand_stop"],
			["smg_hornet","part_smg_handguard_long","part_grip_folding"],
			["smg_vektor_m45","part_vektor_handguard_long","part_bipod"],
			["rifle_slr"],["rifle_m200"],["rifle_l115a3"],["lmg_m249_field"],["lmg_m249_para"]]:
		var item := ItemStack.create(parts[0])
		for key in parts.slice(1):
			item = _change(item,ItemDB.items[key].part.slot,key)
		if item and item.parts.has("under") and item.parts.under.id == "part_afg_jrc3":
			var row: Dictionary = Rails.choices(item,"under").back()
			if Rails.move(item,"under",row.key,WeaponParts.signature(item)) != "":
				failed += 1
		if not item or WeaponParts.validate_build(item) != "":
			push_error("Missing action fixture " + str(parts))
			failed += 1
			continue
		player.loadout.slots.primary = item
		if w.model:
			w.model.hide()
		w._set_weapon("primary")
		w.state = "idle"
		w.state_t = 0
		_settle(false)
		for phase in [0.2,0.82,1.0]:
			w._reload_empty = true
			w.state = "reloading"
			var ticks := ceili(w.reload_total()*phase*60)
			for tick in ticks+24:
				if tick == ticks:
					w._cancel_reload()
				w.state_t = minf((tick+1)/60.0,w.reload_total()) if tick < ticks else (tick-ticks)/60.0
				w._animate(1.0/60)
				w.grip_hands.pose(w.arms,w.model.transform)
				player.body.update_pose(1.0/60, player.global_position)
				if tick in [ticks-1,ticks+4,ticks+23]:
					await _sample_action(phase,tick-ticks)
			count += 1
	csv.close()
	print("HAND MOTION ",count," transitions / ",failed," failures")

func _sample_action(phase: float, sample: int) -> void:
	var hands := w.grip_hands
	var drift := 0.0
	var angle := 0.0
	var view := w.model.transform.affine_inverse() * w.arms.transform
	for side in 2:
		var bone: int = w.arms._chains[side][4]
		var point := view * w.arms.rig.get_bone_global_pose(bone).origin
		drift = maxf(drift,point.distance_to(hands.profile.wrist(side).origin)*1000)
	for key in w.arms._finger_keys:
		var pose := hands.profile.poses[0 if key[4] else 1]
		var rotation := w.arms.rig.get_bone_pose_rotation(key[0])
		angle = maxf(angle,rad_to_deg(rotation.angle_to(pose.fingers[3*key[3]+key[6]])))
	if sample == 23 and (drift >= 1.0 or angle >= 0.12):
		push_error("Unrecovered pose " + w.stack.id)
		failed += 1
	var captures := PackedStringArray()
	if render:
		var label := "%s_%03d_%d" % [w.stack.id,roundi(phase*100),sample]
		player.camera.make_current()
		await _shot(label+"_view",captures)
		_frame_body()
		await _shot(label+"_body",captures)
	csv.store_csv_line([w.stack.id,hands.profile.sources[0],hands.profile.sources[1],str(phase),str(sample),
		str(hands.channels[0].weight),str(hands.channels[1].weight),"%.4f"%drift,"%.3f"%angle," ".join(captures)])

func _shot(label: String, captures: PackedStringArray) -> void:
	await RenderingServer.frame_post_draw
	var path := label + ".jpg"
	if get_viewport().get_texture().get_image().save_jpg(output.path_join(path),0.92) == OK:
		captures.append(path)
	else:
		push_error("Failed to save " + path)
		failed += 1
