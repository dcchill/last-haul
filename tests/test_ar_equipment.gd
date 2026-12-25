extends RefCounted
## Attachment ownership, firmware, power, maintenance and settlement.

const Manifest := preload("res://scripts/coop/manifest.gd")
const Station := preload("res://scripts/build/bunker_station.gd")
const IDS := [AROptic.SENTINEL, AROptic.SPECTRE]
const SITE := Vector3(2.5, 4, 25.2)
var t

func _fit(gun: ItemStack, part: ItemStack, grid: InvGrid) -> void:
	t.check(grid.add_auto(part), "store " + part.id)
	t.eq(WeaponParts.fit(gun, part, [grid]), "", "fit " + part.id)
	t.eq(AROptic.fitted(gun), part, "same physical unit")
	t.check(not grid.contains(part), "no loose copy")

func _near(got: float, expected: float, why: String) -> void:
	t.check(absf(got - expected) < 0.0000001, "%s (%.9f vs %.9f)" % [why, got, expected])

func test_mode_budget() -> void:
	for row in [[IDS[0],28800.0], [IDS[1],21600.0]]:
		var unit := ItemStack.create(row[0])
		t.eq(AROptic.mode(unit), AROptic.RECOGNITION, "recognition default")
		AROptic.tick(unit, 1800.0, false)
		_near(unit.battery, 1.0 - 1800.0 / row[1], "30 minutes of recognition")
		AROptic.tick(unit, row[1] - 1800.0, false)
		_near(unit.battery, 0, "rated runtime")
		t.check(not AROptic.powered(unit), "depleted display")
		t.eq(AROptic.mode(unit), AROptic.BASIC, "depleted sensor")
		t.eq(AROptic.intensity(unit, 1), 0.0, "no reticle")
		AROptic.press(unit, "power", false)
		t.check(not AROptic.powered(unit), "no restart on dead pack")
		unit = ItemStack.create(row[0])
		unit.ar.mode = AROptic.BASIC
		AROptic.tick(unit, row[1], false)
		_near(unit.battery, 0.5, "basic draws half")
	var scan := ItemStack.create(AROptic.SPECTRE)
	AROptic.press(scan, "mode", false)
	t.eq(AROptic.mode(scan), AROptic.SCAN, "T2 manual scan")
	AROptic.tick(scan, 1800, false)
	_near(scan.battery, 1.0/3.0, "30 minutes of scanning")
	AROptic.tick(scan, 640, false)
	t.check(AROptic.low_battery(scan), "warning in last 10 percent")
	AROptic.tick(scan, 260, false)
	t.check(not AROptic.powered(scan), "scan expires after 45 minutes")

func test_firmware_and_audio() -> void:
	for id in IDS:
		var part := ItemStack.create(id)
		var dark := AROptic.intensity(part, 0)
		t.check(dark > 0 and dark < AROptic.intensity(part, 1), "automatic compensation")
		AROptic.press(part, "dimmer")
		t.check(not part.ar.auto, "manual override")
		t.eq(AROptic.intensity(part, 0), AROptic.intensity(part, 1), "manual holds brightness")
		AROptic.press(part, "brighter")
		AROptic.press(part, "auto")
		t.check(part.ar.auto, "automatic restored")
		AROptic.press(part, "labels")
		t.check(not part.ar.labels, "labels disabled")
		var designs := {}
		var colors := {}
		for i in 4:
			AROptic.press(part, "reticle", false)
			AROptic.press(part, "color", false)
			designs[part.ar.reticle] = true
			colors[AROptic.tint(part)] = true
		t.eq(designs.size(), 3, "three reticles")
		t.eq(colors.size(), 4, "four display colors")
		AROptic.press(part, "mode")
		t.eq(AROptic.mode(part), AROptic.BASIC if id == IDS[0] else AROptic.SCAN, "mode by hardware")
		AROptic.press(part, "power")
		t.check(not AROptic.powered(part), "switch off")
		AROptic.tick(part, 120.0)
		_near(part.battery, 1.0, "off draws no power")
		AROptic.press(part, "power")
		t.check(part.ar_boot > 0.0 and AROptic.mode(part) == AROptic.BASIC, "no returns while booting")
		AROptic.tick(part, 1.0)
		t.eq(part.ar_boot, 0.0, "startup ends")
		t.check(AROptic.mode(part) != AROptic.SCAN, "restart cannot re-arm scan")
		part.battery = 0.100001
		var before := Sfx.get_child_count()
		AROptic.tick(part, 1)
		t.eq(Sfx.get_child_count(), before+1, "audible low warning")
		AROptic.tick(part, 1)
		t.eq(Sfx.get_child_count(), before+1, "no repeated warning")
		AROptic.on_holder_hurt(part, 1000.0)
		t.eq(Sfx.get_child_count(), before+2, "fault cue")
		t.check(not AROptic.powered(part), "destroyed unit stays dark")
	await t.get_tree().create_timer(0.65).timeout

func test_wear_and_valuation() -> void:
	for id in IDS:
		var gun := ItemStack.create("rifle_slr")
		var part := ItemStack.create(id)
		var new_price := part.total_value()
		t.eq(new_price, int(part.def().value), "factory price")
		_fit(gun, part, InvGrid.new(8,4))
		var built := gun.total_value()
		AROptic.on_shot(part, false)
		_near(part.optic, 0.99986, "wear on attachment")
		t.check(AROptic.status(part).contains("Condition <100%"), "slight wear remains visible")
		AROptic.on_holder_hurt(part, 20, true, false)
		_near(part.optic, 0.92786, "impact damage")
		var worn := ItemStack.from_dict(JSON.parse_string(JSON.stringify(gun.to_dict())))
		_near(worn.parts.optic.optic, part.optic, "no lost sub-percent wear")
		t.check(gun.total_value() < built, "assembled quote includes damage")
		part.battery = 0.7
		part.optic = 0.7
		t.eq(AROptic.recharge_price(part), 105 if id == IDS[0] else 450, "charge at a whole-scrip boundary")
		t.eq(AROptic.repair_price(part), 3300 if id == IDS[0] else 17100, "repair at a whole-scrip boundary")
		part.optic = 0.5
		part.battery = 0.0
		var pack := AROptic.recharge_price(part)
		t.eq(pack, 350 if id == IDS[0] else 1500, "full charge cost")
		t.eq(part.total_value(), roundi(0.75 * new_price) - pack, "used quote")
		t.check(AROptic.repair_price(part) >= new_price * 0.25, "repair cost covers the price difference")
		for kind in ["battery", "optic_repair"]:
			t.eq(Reliability.apply_maintenance(kind, gun), AROptic.WORKBENCH_HINT, "refuse ordinary supplies")
		_near(part.battery, 0, "ordinary battery cannot refill pack")
		_near(part.optic, 0.5, "thermal module cannot fix sensor")
		_near(gun.optic, 1, "receiver condition independent")
	var scan := ItemStack.create(AROptic.SPECTRE)
	AROptic.press(scan, "mode", false)
	scan.optic = 0.5
	AROptic.on_shot(scan, false)
	t.eq(AROptic.mode(scan), AROptic.RECOGNITION, "damaged scanner drops to visible only")
	t.check(AROptic.status(scan).contains("Condition <50%"), "sensor cutoff visible")
	t.check(AROptic.needs_processor(scan), "broken scanner requires proprietary electronics")
	AROptic.tick(scan, 3600, false)
	t.check(scan.battery < 1.0-1.0/6.0, "damaged electronics draw more")
	scan.optic = 0.24
	AROptic.press(scan, "mode", false)
	t.eq(AROptic.mode(scan), AROptic.BASIC, "badly damaged sensor disabled")

func test_exchange_and_manifest() -> void:
	Profile.new_profile()
	var grid := InvGrid.new(8,4)
	var gun := ItemStack.create("rifle_slr")
	for id in IDS:
		var unit := ItemStack.create(id)
		unit.battery = 0.4321987
		unit.optic = 0.731
		for action in ["labels","color","dimmer","reticle","mode"]:
			AROptic.press(unit, action, false)
		_fit(gun, unit, grid)
		t.eq(WeaponParts.remove(gun, "optic", [grid]), "", "remove")
		t.check(grid.contains(unit) and AROptic.fitted(gun) == null, "only in storage")
		t.check(unit.ar.mode != AROptic.SCAN, "removal ends scanning")
		t.eq(WeaponParts.fit(gun, unit, [grid]), "", "refit")
		t.check(WeaponParts.fit(gun, unit, [grid]) != "", "cannot fit twice")
		t.eq(grid.count_of(id), 0, "no duplicate")
		var record: Dictionary = JSON.parse_string(JSON.stringify(gun.to_dict()))
		t.check(Manifest.item(record, 0), "co-op accepts serialized unit")
		var restored := ItemStack.from_dict(record)
		var mounted := AROptic.fitted(restored)
		_near(mounted.battery, unit.battery, "exact charge")
		_near(mounted.optic, unit.optic, "exact condition")
		t.eq(mounted.ar, AROptic.settings(unit.ar), "persistent settings")
		t.eq(AROptic.mode(mounted), 0 if id == IDS[0] else 1, "scan is transient")
		var text := ItemDraw.describe(mounted)
		t.check(text.contains("Battery 43%") and text.contains("Condition 73%"), "inventory status")
		t.check(text.contains(mounted.def().manufacturer), "manufacturer")
		t.check(ItemDraw.summary(restored, Profile.loadout).contains("Battery 43%"), "fitted details")
		record.parts.optic.ar.mode = 2
		t.check(not Manifest.item(record, 0), "cannot import armed scanner")
		t.eq(AROptic.mode(AROptic.fitted(ItemStack.from_dict(record))), 1, "restore at safe preference")
		record.parts.optic.ar.mode = 1
		record.parts.optic.ar.power = "true"
		t.check(not Manifest.item(record, 0), "invalid value type")
		record.parts.optic.ar = {"power":"yes","labels":false,"mode":99,"reticle":-1,"color":8}
		t.check(not Manifest.item(record, 0), "reject malformed firmware")
		t.eq(AROptic.fitted(ItemStack.from_dict(record)).ar.reticle, 0, "recover malformed local settings")
		t.eq(WeaponParts.remove(gun, "optic", [grid]), "", "clear weapon")
	var conventional := ItemStack.create("part_holo_compact")
	t.check(not conventional.to_dict().has("ar"), "conventional item unchanged")
	var sentinel := ItemStack.create(AROptic.SENTINEL)
	sentinel.ar.mode = AROptic.SCAN
	t.eq(AROptic.mode(sentinel), AROptic.RECOGNITION, "no firmware override for hardware")
	for press in 10:
		AROptic.press(sentinel, "mode", false)
		t.check(AROptic.mode(sentinel) < AROptic.SCAN, "no scan on T1")

func test_raid_persistence_and_loss() -> void:
	for id in IDS:
		Profile.new_profile()
		var gun := Profile.loadout.get_slot("primary")
		var part := ItemStack.create(id)
		part.battery = 0.731012
		part.optic = 0.93
		_fit(gun, part, Profile.stash)
		var spare := ItemStack.create(id)
		spare.battery = 0.13
		t.check(Profile.stash.add_auto(spare), "store spare")
		t.check(Profile.begin_raid("everglades") >= 1, "deployment")
		AROptic.press(part, "color", false)
		AROptic.press(part, "mode", false)
		AROptic.tick(part, 1, false)
		AROptic.on_shot(part, false)
		Profile.apply_raid_result({"outcome":"extracted","conditions":{"zone":"everglades"},"duration":120.0})
		t.check(Profile.load_save(), "reload extracted kit")
		var restored := AROptic.fitted(Profile.loadout.get_slot("primary"))
		t.eq(restored.id, id, "same mounted unit after extraction")
		_near(restored.battery, part.battery, "no free settlement charging")
		_near(restored.optic, part.optic, "condition persists")
		t.eq(restored.ar.color, 1, "color persists")
		t.eq(AROptic.mode(restored), 0 if id == IDS[0] else 1, "no persistent scan")
		t.check(Profile.begin_raid("everglades") >= 2, "redeploy")
		Profile.apply_raid_result({"outcome":"died"})
		t.check(Profile.load_save(), "reload after death")
		t.check(Profile.loadout.is_empty(), "mounted unit lost with gun")
		t.eq(Profile.stash.count_of(id), 1, "only pre-existing spare survives")
		for item in Profile.stash.stacks():
			if item.id == id:
				_near(item.battery, 0.13, "spare charge retained")
	Profile.new_profile()

func _press(hub, prefix: String) -> void:
	for button: Button in hub.build_ui._body.find_children("*","Button",true,false):
		if button.is_visible_in_tree() and button.text.begins_with(prefix):
			button.pressed.emit()
			return
	t.check(false, "missing button " + prefix)

func _capture(suffix: String) -> void:
	var folder := OS.get_environment("LH_AR_STATION")
	if folder.is_empty() or DisplayServer.get_name() == "headless":
		return
	await t.get_tree().create_timer(0.7).timeout
	await RenderingServer.frame_post_draw
	if OS.get_environment("LH_STUDIO_REVIEW") == "1":
		t.eq(t.get_viewport().get_texture().get_image().save_png(folder.path_join(suffix+".png")),OK,"studio capture")
		return
	t.eq(t.get_viewport().get_texture().get_image().save_jpg(folder.path_join(suffix+".jpg"), 0.95), OK, suffix)

func test_stash_inspection() -> void:
	Profile.new_profile()
	var units := []
	for id in IDS:
		var part := ItemStack.create(id)
		part.battery = 0.84 if id == IDS[0] else 0.61
		part.optic = 0.92 if id == IDS[0] else 0.77
		t.check(Profile.stash.add_auto(part), "stash " + id)
		units.append(part)
	var hub := preload("res://scripts/ui/hub.gd").new()
	t.add_child(hub)
	await t.get_tree().process_frame
	for part: ItemStack in units:
		hub.inv_panel.set_hover(part)
		t.eq(ItemIcons.inspection(part).get_size(), Vector2(320,320), "high-resolution inspection icon")
		t.eq(hub.inv_panel._detail_name.text, ItemDB.display_name(part.id), "inventory identity")
		var detail: String = hub.inv_panel._detail.text
		t.check(detail.contains(AROptic.status(part)) and detail.contains(part.def().manufacturer), "inspected device")
		t.check(detail.contains("Fits factory builds / ") and detail.contains("Power [") and detail.contains("Brightness ["), "compatibility and keys")
		t.eq(detail.contains("Penetration scan"), part.id == IDS[1], "only Spectre lists scan mode")
		await _capture("sentinel_stash" if part.id == IDS[0] else "spectre_stash")
	hub.queue_free()
	await t.get_tree().process_frame
	Profile.new_profile()

func test_physical_workbench() -> void:
	Profile.new_profile()
	var gun := Profile.loadout.get_slot("primary")
	var unit := ItemStack.create(AROptic.SPECTRE)
	unit.battery = 0.25
	unit.optic = 0.4
	_fit(gun, unit, Profile.stash)
	var hub = load("res://scripts/world/bunker_hub.gd").new()
	t.add_child(hub)
	await t.get_tree().physics_frame
	await t.get_tree().physics_frame
	var player: Player = hub.player
	player.set_physics_process(false)
	player.global_position = SITE + Vector3(0,.02,1.1)
	var svc: BuildService = hub.build_service
	for id in ["mat_lumber","mat_scrap_metal","mat_hardware","ind_gears"]:
		t.check(Profile.stash.add_auto(ItemStack.create(id,20)), "stock " + id)
	var event := svc.place({"def":"workbench","room":"quarters_1","pos":SITE})
	t.check(event.ok,event.reason)
	if not event.ok:
		hub.queue_free()
		return
	var iid: String = event.id
	svc.st().instances[iid].done = svc.now()-1
	svc.tick()
	t.check(svc.finalize(iid).ok,"install bench")
	await t.get_tree().process_frame
	var piece: BuildPiece = hub.build_world.pieces[iid]
	var station := Station.new(piece)
	var price := AROptic.repair_price(unit)
	t.eq(price, 34200, "major Spectre repair")
	var charge := AROptic.recharge_price(unit)
	t.eq(charge, 1125, "charge cost scales with depletion")
	Profile.currency = 0
	t.check(station.service_optic(gun,unit,true,price).contains("Need"), "insufficient funds")
	Profile.currency = 50000
	t.check(station.service_optic(gun,unit,true,price).contains("processor"), "missing component")
	var spare := ItemStack.create(AROptic.PROCESSOR)
	t.check(Profile.stash.add_auto(spare), "stock processor")
	var before := unit.to_dict()
	t.check(station.service_optic(gun,unit,true,price-1).contains("price"), "stale quote")
	t.check(station.service_optic(gun,ItemStack.create(unit.id),true,price).contains("mount"), "stale or foreign part")
	var path := Profile.save_path
	Profile.save_path = path + "/unwritable"
	t.eq(station.service_optic(gun,unit,true,price),Station.WRITE_ERROR,"failed save")
	t.eq(station.service_optic(gun,unit,false,charge),Station.WRITE_ERROR,"failed charge")
	t.eq(Profile.currency,50000,"balance unchanged")
	t.check(Profile.stash.contains(spare), "exact component restored")
	t.eq(unit.to_dict(),before,"exact charge, condition and history restored")
	Profile.save_path = path
	t.check(Profile.claim_save(),"save access restored")
	piece.interact(player)
	await t.get_tree().process_frame
	t.eq(hub.build_ui.kind,"crafting","physical maintenance panel")
	_press(hub,"Repair   /")
	t.eq(unit.to_dict(),before,"confirm before spending")
	await _capture("spectre_service")
	_press(hub,"Confirm repair")
	t.eq(unit.optic,1.0,"sensor restored")
	t.eq(unit.battery,0.25,"repair does not recharge")
	t.check(not Profile.stash.contains(spare), "processor spent")
	await t.get_tree().process_frame
	_press(hub,"Recharge")
	t.eq(unit.battery,1.0,"pack charged")
	t.eq(Profile.currency,50000-price-charge,"charge and repair deducted exactly once")
	t.eq(unit.service.services,2,"both services recorded")
	t.check(station.service_optic(gun,unit,false,charge).contains("price"), "stale click rejected")
	t.eq(Profile.currency,50000-price-charge,"no double payment")
	var loose := ItemStack.create(AROptic.SENTINEL)
	loose.optic = 0.5
	loose.battery = 0.5
	t.check(Profile.stash.add_auto(loose), "loose Sentinel")
	t.check(loose not in station.maintenance_targets(), "basic bench for equipped weapons only")
	hub.build_ui.close()
	t.check(svc.begin_upgrade(iid,"workbench_improved").ok,"improve bench")
	svc.st().instances[iid].upgrade.done = svc.now()-1
	svc.tick()
	t.check(svc.finalize_upgrade(iid).ok,"improved bench")
	t.check(loose in station.maintenance_targets(), "loose units serviced at improved bench")
	await t.get_tree().process_frame
	hub.build_world.pieces[iid].interact(player)
	await t.get_tree().process_frame
	_press(hub, ItemDB.display_name(loose.id))
	await t.get_tree().process_frame
	t.eq(hub.build_ui.station_gun, loose, "select the stashed optic")
	await _capture("sentinel_service")
	hub.build_ui.close()
	t.check(station.service_optic(loose,loose,true,5500).contains("repaired"), "Sentinel repair paid")
	t.check(station.service_optic(loose,loose,false,175).contains("charged"), "Sentinel charge paid")
	t.eq(Profile.stash.count_of(loose.id),1,"no extra battery or sight")
	t.eq(loose.total_value(),20000,"restored condition and charge")
	var funds := Profile.currency
	hub.queue_free()
	await t.get_tree().process_frame
	t.check(Profile.load_save(),"load serviced equipment")
	var restored := AROptic.fitted(Profile.loadout.get_slot("primary"))
	t.eq(restored.battery,1.0,"charge survives reload")
	t.eq(restored.optic,1.0,"repairs survive reload")
	t.eq(restored.service.services,2,"history survives reload")
	t.eq(Profile.currency,funds,"fee persists")
	t.eq(Profile.stash.count_of(AROptic.PROCESSOR),0,"no processor duplication")
	Profile.new_profile()

func test_native_previews() -> void:
	Profile.new_profile()
	var weapon := Profile.loadout.get_slot("primary")
	var sentinel := ItemStack.create(AROptic.SENTINEL)
	sentinel.battery = 0.76
	sentinel.optic = 0.94
	t.check(Profile.stash.add_auto(sentinel), "owned Sentinel")
	var piece := BuildPiece.new()
	piece.iid = "smith"
	Profile.bunker.instances.smith = {"def":"gunsmith_1", "phase":"completed", "container":"", "upgrade":{}}
	t.add_child(piece)
	var panel := preload("res://scripts/gunsmith/panel.gd").new()
	panel.setup(piece, Callable())
	panel.theme = UITheme.theme()
	t.add_child(panel)
	panel.search.text = "AR-"
	panel._browse()
	t.eq(panel.gun,weapon,"preview actual weapon")
	t.eq(panel.slot,"optic","optic options")
	t.eq(panel.rows.get_child_count(),2,"both tiers on compatible host")
	var owned_row := panel.rows.get_child(0)
	var before := Profile.currency
	for id in [AROptic.SPECTRE, AROptic.SENTINEL]:
		for button: Button in panel.rows.find_children("*","Button",true,false):
			if button.text.begins_with(ItemDB.display_name(id)):
				button.pressed.emit()
				break
		t.eq(panel.d.parts.get("optic"),id,"preview "+id)
		if id == AROptic.SPECTRE:
			t.eq(panel.rows.get_child(0),owned_row,"unchanged owned option retains focus target")
		t.check(AROptic.fitted(weapon) == null,"no preview item granted")
		if OS.get_environment("LH_STUDIO_REVIEW") == "1" and DisplayServer.get_name() != "headless":
			var tag := "sentinel" if id == AROptic.SENTINEL else "spectre"
			panel.side_view.pressed.emit()
			await t.get_tree().create_timer(.25).timeout
			await _capture(tag+"_profile")
			panel.preview.reset_view()
			await t.get_tree().create_timer(.25).timeout
			t.check(panel.preview.can_detail(),"inspect "+tag)
			panel.preview.detail()
			await t.get_tree().create_timer(.25).timeout
			await _capture(tag+"_detail")
			panel.preview.reset_view()
			await t.get_tree().create_timer(.25).timeout
		panel.action.pressed.emit()
		var owned: bool = id == AROptic.SENTINEL
		t.eq(panel.review,owned,"only owned stock can be confirmed")
		await _capture("sentinel_order" if owned else "spectre_preview")
	t.eq(Profile.currency,before,"review does not charge")
	t.check(Profile.stash.contains(sentinel),"review preserves loose unit")
	panel.queue_free()
	piece.queue_free()
	await t.get_tree().process_frame
	Profile.bunker.instances.erase("smith")
	var spectre := ItemStack.create(AROptic.SPECTRE)
	spectre.battery = 0.42
	spectre.optic = 0.74
	t.check(Profile.stash.add_auto(spectre),"second loose unit")
	var modify := WeaponModPanel.new()
	modify.theme = UITheme.theme()
	t.add_child(modify)
	modify.setup(weapon,Profile.loadout,Profile.stash,null)
	modify._select("optic")
	for button: Button in modify._choices.find_children("*","Button",true,false):
		if button.tooltip_text == ItemDB.display_name(sentinel.id):
			button.pressed.emit()
			break
	t.eq(AROptic.fitted(weapon),sentinel,"Modify installs actual Sentinel")
	t.check(Profile.stash.contains(spectre),"second unit remains loose")
	await _capture("sentinel_modify")
	modify.close()
	await t.get_tree().process_frame
	Profile.new_profile()
