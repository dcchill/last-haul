extends RefCounted
var t

func _open(tab := "") -> Node3D:
	Profile.new_profile()
	var hub = load("res://scripts/world/bunker_hub.gd").new()
	hub.initial_tab = tab
	t.add_child(hub)
	await t.get_tree().physics_frame
	await t.get_tree().physics_frame
	return hub

func test_services_and_safe_player() -> void:
	var previous_perspective = Game.settings.get("start_third_person", true)
	Game.settings["start_third_person"] = true
	var hub = await _open()
	Game.settings["start_third_person"] = previous_perspective
	var batches: Vector2i = hub.bunker.get_meta("finish_batches",Vector2i.ZERO)
	t.check(batches.x > batches.y and batches.y > 0, "static fittings grouped before joining the world")
	var finishes := {}
	var count := 0
	for part: MeshInstance3D in hub.bunker.find_children("*","MeshInstance3D",true,false):
		if part.mesh and part.get_surface_override_material_count() and part.get_active_material(0) is ShaderMaterial:
			var level = part.get_instance_shader_parameter("floor_y")
			if level != null:
				finishes[float(level)] = true
				count += 1
	t.check(count < 4096 and finishes.has(0.0) and finishes.has(4.0), "both levels retain finishes within shader instance budget")
	t.check(hub.player.safe_mode, "production bunker opts into safe mode")
	t.check(not hub.player.view.third_person and hub.player.camera.current, "bunker starts in first person")
	t.eq(hub.shopkeepers.size(), 8, "eight existing unarmed character models")
	t.eq(hub.targets.size(), 12, "shops, quarters, two expedition interactions and the garage desk")
	t.check(not hub.services.visible and not hub.player.ui_open, "arrive walking")
	for shop in Trading.SHOPS:
		var side := 1.0 if hub.targets[shop].position.x < 16.0 else -1.0
		var customer: Marker3D = hub.bunker.get_node("Markers/" + shop + "_Interaction")
		hub.player.position = customer.position + Vector3(0, 0.05, 0)
		hub.player.velocity = Vector3.ZERO
		hub.player._yaw = PI * 0.5 * side
		hub.player._pitch = 0.0
		for i in 3:
			await t.get_tree().physics_frame
		t.eq(hub.player.focus, hub.targets[shop], shop + " prompt reachable in real furnished scene")
		t.eq(hub.targets[shop].position, hub.bunker.get_node("Markers/" + shop + "_Shopkeeper").position, "target is on NPC")
		var use := InputEventKey.new()
		use.physical_keycode = KEY_F
		use.keycode = KEY_F
		use.pressed = true
		await t.get_tree().process_frame
		Input.parse_input_event(use)
		Input.flush_buffered_events()
		for i in 3:
			await t.get_tree().physics_frame
		var release := use.duplicate() as InputEventKey
		release.pressed = false
		Input.parse_input_event(release)
		Input.flush_buffered_events()
		await t.get_tree().process_frame
		t.eq(hub.services.active_shop, shop, "correct specialist opened")
		t.check(hub.player.ui_open and not hub.player.input_enabled, "panel stops controls")
		t.eq(Input.mouse_mode, Input.MOUSE_MODE_VISIBLE, "panel releases mouse")
		for i in hub.services.tabs.get_tab_count():
			t.eq(not hub.services.tabs.is_tab_hidden(i), i == 1 or (shop == "Medical" and i == 2), "shop exposes only its services")
		hub.close_service()
		var wall := StaticBody3D.new()
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(0.2, 2, 1)
		shape.shape = box
		wall.position = customer.position.lerp(hub.targets[shop].position, 0.5) + Vector3(0, 1.5, 0)
		wall.add_child(shape)
		hub.add_child(wall)
		for i in 2:
			await t.get_tree().physics_frame
		t.check(hub.player.focus == null, shop + " wall blocks NPC interaction")
		wall.queue_free()
		for i in 2:
			await t.get_tree().physics_frame
	hub.open_service("quarters")
	t.check(not hub.services.tabs.is_tab_hidden(0) and not hub.services.tabs.is_tab_hidden(4), "quarters has stash and progression")
	t.check(not hub.services.inv_panel.allow_selling, "quarters cannot bypass shop trade interactions")
	hub.close_service()
	hub.targets.surface.interact(hub.player)
	t.eq(hub.services.tabs.current_tab, 3, "surface exit opens Operations")
	t.eq(hub.services.conditions.zone, "everglades", "active map retained")
	hub.close_service()
	var pause := InputEventAction.new()
	pause.action = "pause"
	pause.pressed = true
	hub._input(pause)
	t.check(hub.pause_menu.visible and hub.player.ui_open, "Escape opens menu")
	hub._input(pause)
	t.check(not hub.pause_menu.visible and not hub.player.ui_open, "Escape resumes")
	hub.open_service("quarters")
	hub._input(pause)
	t.check(not hub.services.visible and not hub.player.ui_open, "Escape closes service")
	var health := Profile.health
	var infection := JSON.stringify(Profile.infection)
	var energy := Profile.energy
	var hydration := Profile.hydration
	var skills := JSON.stringify(Profile.character.skills)
	var ammo := Profile.loadout.count_item("ammo_45")
	hub.player.condition._process(60.0)
	hub.player.thermal._on_tick(60.0)
	hub.player.tracker.update(60.0)
	hub.player.helix._process(60.0)
	t.check(hub.player.helix.request(0) != "", "abilities blocked")
	t.check(not hub.player.melee.request(), "melee blocked")
	Input.action_press("fire")
	Input.action_press("reload")
	hub.player.weapons._process(1.0)
	Input.action_release("fire")
	Input.action_release("reload")
	t.eq(Profile.health, health, "health frozen")
	t.eq(JSON.stringify(Profile.infection), infection, "infection frozen")
	t.eq(Profile.energy, energy, "hunger frozen")
	t.eq(Profile.hydration, hydration, "thirst frozen")
	t.eq(JSON.stringify(Profile.character.skills), skills, "no raid XP")
	t.eq(Profile.loadout.count_item("ammo_45"), ammo, "no ammo consumption")
	t.check(hub.player.weapons.stack == null, "weapon remains holstered")
	var ordinary := Player.new()
	t.eq(ordinary.interaction_range, Player.INTERACT_RANGE, "raid reach unchanged")
	t.check(not ordinary.safe_mode, "raids default to ordinary player behavior")
	ordinary.free()
	hub.queue_free()
	await t.get_tree().process_frame

func test_main_menu_continue_and_initial_services() -> void:
	Profile.new_profile()
	Profile.save()
	var main = load("res://scripts/core/main.gd").new()
	t.add_child(main)
	var buttons: Array[Node] = main.current.find_children("*", "Button", true, false)
	t.check(buttons.any(func(b): return b.text == "Continue to Bunker"), "menu labels bunker entry")
	main.current._continue()
	t.check(main.current.get_script().resource_path.ends_with("bunker_hub.gd"), "Continue loads production bunker")
	for tab in ["operations", "medical", "survivor"]:
		Game.goto_hub(tab)
		var hub = main.current
		t.check(hub.player.ui_open, "initial service opens")
		t.eq(hub.services.tabs.current_tab, {"operations": 3, "medical": 2, "survivor": 4}[tab], "initial service routed")
		await t.get_tree().process_frame
	main.queue_free()
	await t.get_tree().process_frame
	Game.main = null

func test_new_game_and_unfinished_raid_recovery() -> void:
	Profile.delete_save()
	Profile.new_profile()
	var main = load("res://scripts/core/main.gd").new()
	t.add_child(main)
	main.current._new_game()
	t.check(main.current.get_script().resource_path.ends_with("character_creator.gd"), "New Game opens creator")
	main.current.begin_game()
	t.check(main.current.get_script().resource_path.ends_with("bunker_hub.gd"), "completed creator enters bunker")
	t.eq(main.current.services.tabs.current_tab, 3, "new survivor gets Operations")
	await t.get_tree().process_frame
	Profile.begin_raid()
	Game.goto_menu()
	await t.get_tree().process_frame
	main.current._continue()
	t.check(main.current.get_script().resource_path.ends_with("bunker_hub.gd"), "unfinished raid recovery returns directly to bunker")
	t.eq(main.current.services.tabs.current_tab, 2, "recovered casualty opens medical care")
	t.eq(Profile.last_result.outcome, "mia", "unfinished raid still resolves MIA")
	t.eq(int(Profile.stats.deaths), 1, "unfinished raid loss is recorded once")
	Game.goto_menu()
	await t.get_tree().process_frame
	main.current._continue()
	t.check(main.current.get_script().resource_path.ends_with("bunker_hub.gd"), "resolved MIA is not replayed on the next continue")
	t.eq(int(Profile.stats.deaths), 1, "reloading does not apply the loss twice")
	main.queue_free()
	await t.get_tree().process_frame
	Game.main = null

func _key(hub: Node, code: Key, echo := false) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.pressed = true
	event.echo = echo
	if hub.player.tablet_active or code in [KEY_TAB, KEY_I]:
		hub.inventory_ui._input(event)
		hub.inventory_ui._process(0.7)
		hub._process(0.01)
	else:
		hub._input(event)

func test_inventory_keys_and_service_switching() -> void:
	var hub = await _open()
	_key(hub, KEY_TAB)
	var os = hub.inventory_ui
	t.check(os.is_open and os.shell.active == "Inventory", "Tab opens carried inventory")
	t.check(hub.player.ui_open and hub.player.input_enabled, "tablet allows slow walking")
	t.check(os.panel.other_grid == Profile.stash and not os.panel.allow_selling, "tablet shows the bunker stash without remote sales")
	t.check(os.panel.valid_target.call(), "stash works anywhere in the bunker")
	var primary: SlotView = os.panel._views.filter(func(v): return v is SlotView and v.slot == "primary")[0]
	os.panel._menu_view = primary
	os.panel._menu_stack = Profile.loadout.slots.primary
	os.panel._on_menu(InventoryPanel.M_WARDROBE)
	await t.get_tree().process_frame
	t.check(hub.wardrobe and hub.wardrobe.slot == "primary" and not os.is_open,"open wardrobe from equipped slot")
	if hub.wardrobe:
		hub.wardrobe.request_leave()
	await t.get_tree().process_frame
	t.check(os.is_open,"return to tablet")
	var view: GridView = os.panel._views.filter(func(v): return v is GridView and v.grid == Profile.stash)[0]
	t.check(view.is_visible_in_tree(), "stash grid is on screen")
	var kit: ItemStack = Profile.stash.stacks()[0]
	os.panel.quick_move(kit, view)
	t.check(Profile.loadout.holds(kit) and not Profile.stash.contains(kit), "stash item moves to carried inventory")
	var desk := Node3D.new()
	hub.add_child(desk)
	desk.global_position = hub.player.global_position
	var drawer := InvGrid.new(4, 4)
	os.open_grid(drawer, "Storage", desk)
	t.eq(os.panel.other_grid, drawer, "furniture storage replaces the stash")
	desk.global_position += Vector3(20, 0, 0)
	os._process(0.01)
	t.eq(os.panel.other_grid, Profile.stash, "leaving reach returns to the stash")
	t.check(os.is_open, "tablet stays open when storage is released")
	t.eq(Input.mouse_mode, Input.MOUSE_MODE_VISIBLE, "inventory releases cursor")
	t.check(not hub.reticle.visible, "inventory hides reticle")
	_key(hub, KEY_TAB, true)
	t.check(os.is_open,"key repeat ignored")
	_key(hub, KEY_I)
	t.check(not os.is_open and not hub.player.ui_open, "I closes inventory")
	_key(hub, KEY_I)
	t.check(os.is_open, "I opens inventory")
	_key(hub, KEY_ESCAPE)
	t.check(not os.is_open and not hub.pause_menu.visible,"Escape closes only active panel")
	hub.open_service("Medical")
	_key(hub, KEY_TAB)
	t.check(os.is_open and not hub.services.visible,"Tab switches shop to tablet")
	hub.open_service("quarters")
	t.eq(hub.services.inv_panel.other_grid, Profile.stash, "quarters restores stash access")
	hub.open_service("inventory")
	var buttons: Array = os.shell.find_children("*","Button",true,false).filter(func(b): return b.text=="Close")
	buttons[0].pressed.emit()
	os._process(0.5)
	t.check(not hub.player.ui_open,"Close restores controls")
	_key(hub,KEY_ESCAPE)
	t.check(hub.pause_menu.visible,"Escape opens pause menu while walking")
	_key(hub,KEY_TAB)
	t.check(os.is_open and not hub.pause_menu.visible,"inventory replaces pause menu")
	_key(hub,KEY_ESCAPE)
	t.check(hub.reticle.visible and hub.player.input_enabled,"walking controls restored")
	hub.queue_free()
	await t.get_tree().process_frame

func test_inventory_drag_use_and_reload_persistence() -> void:
	var hub = await _open()
	hub.open_service("inventory")
	var panel: InventoryPanel = hub.inventory_ui.panel
	hub.inventory_ui._process(0.7)
	var stack: ItemStack = Profile.loadout.carried_grids()[1].stacks()[0]
	var grid: InvGrid = Profile.loadout.carried_grids()[1]
	var view: GridView = panel._views.filter(func(v): return v is GridView and v.grid == grid)[0]
	var before := JSON.stringify(Profile.loadout.to_dict())
	Profile.save()
	var saved_before := FileAccess.get_file_as_string(Profile.save_path)
	panel.begin_drag_grid(grid.find_entry(stack), view, Vector2.ZERO, false)
	hub.services._deferred_save()
	t.eq(FileAccess.get_file_as_string(Profile.save_path), saved_before, "autosave cannot persist a detached drag item")
	_key(hub, KEY_TAB)
	t.check(not panel.dragging() and grid.contains(stack), "closing restores pending drag")
	hub.open_service("inventory")
	panel.begin_drag_grid(grid.find_entry(stack), view, Vector2.ZERO, true)
	hub.open_service("Medical")
	t.check(not panel.dragging() and grid.contains(stack), "switch restores split drag")
	hub.open_service("inventory")
	panel._menu_stack = Profile.loadout.find_stack(func(s): return s.id == "treat_suppressant")
	if panel._menu_stack == null:
		var dose := ItemStack.create("treat_suppressant")
		Profile.loadout.add_auto(dose)
		panel._menu_stack = dose
	var suppression: float = Profile.infection.suppression
	hub.inventory_ui.use_item(panel._menu_stack)
	hub.inventory_ui._process(0.5)
	t.check(Profile.infection.suppression > suppression, "carried treatment uses existing hub handler")
	before = JSON.stringify(Profile.loadout.to_dict())
	hub.close_service()
	Profile.load_save()
	t.eq(JSON.stringify(Profile.loadout.to_dict()), before, "carried inventory changes persist")
	hub.queue_free()
	await t.get_tree().process_frame

func test_carried_inventory_full_storage_safety() -> void:
	Profile.new_profile()
	var loadout := Loadout.new()
	loadout.pockets = InvGrid.new(1, 1)
	var ammo := ItemStack.create("ammo_45")
	ammo.count = ammo.max_stack() - 1
	loadout.pockets.add_auto(ammo)
	var gun := ItemStack.create("smg_hornet")
	gun.ammo_type = "ammo_45"
	gun.rounds = 25
	loadout.equip("primary", gun)
	var panel := InventoryPanel.new()
	t.add_child(panel)
	panel.setup(loadout, "hub")
	panel.allow_selling = false
	var notices := []
	panel.notice.connect(func(text): notices.append(text))
	panel._menu_stack = gun
	panel._on_menu(InventoryPanel.M_UNLOAD)
	t.eq(gun.rounds, 24, "unload keeps remainder loaded when storage fills")
	t.eq(ammo.count, ammo.max_stack(), "only available ammunition space used")
	t.check(not notices.is_empty(), "full storage explains refusal")
	var armor := ItemStack.create("armor_soft")
	loadout.equip("armor", armor)
	panel.rebuild()
	panel._menu_stack = armor
	panel._menu_view = panel._views.filter(func(v): return v is SlotView and v.slot == "armor")[0]
	panel._on_menu(InventoryPanel.M_UNEQUIP)
	t.eq(loadout.slots.armor, armor, "failed unequip keeps equipment worn")
	var rifle := ItemStack.create("rifle_m16_service")
	loadout.unequip("primary")
	loadout.equip("primary", rifle)
	var signature := WeaponParts.signature(rifle)
	panel.open_modify(rifle)
	var mod := panel.mod_panel
	mod._apply(WeaponParts.remove.bind(rifle, "barrel", mod.grids()))
	t.eq(WeaponParts.signature(rifle), signature, "full carried inventory refuses weapon-part removal")
	t.check(mod._msg.text.contains("No room"), "part removal explains refusal")
	t.check(panel.finish_editing(), "editing closes cleanly")
	t.check(not is_instance_valid(panel.mod_panel), "closing clears modification window")
	panel.queue_free()
	await t.get_tree().process_frame

func test_failed_equipment_swap_and_drag_cancellation() -> void:
	Profile.new_profile()
	var loadout := Loadout.new()
	loadout.pockets = InvGrid.new(3, 3)
	var original := ItemStack.create("bag_frame")
	loadout.equip("backpack", original)
	var replacement := ItemStack.create("bag_sling")
	loadout.pockets.add_auto(replacement)
	# The old bag cannot fit in the pockets or its smaller replacement.
	var panel := InventoryPanel.new()
	t.add_child(panel)
	panel.setup(loadout, "hub")
	for i in 3:
		await t.get_tree().process_frame
	var source: GridView = panel._views.filter(func(v): return v is GridView and v.grid == loadout.pockets)[0]
	var slot: SlotView = panel._views.filter(func(v): return v is SlotView and v.slot == "backpack")[0]
	var entry := loadout.pockets.find_entry(replacement)
	t.check(not entry.is_empty(), "replacement bag fits source pockets")
	if not entry.is_empty():
		panel.begin_drag_grid(entry, source, Vector2.ZERO, false)
		panel._drop(slot.get_global_rect().get_center())
		t.eq(loadout.slots.backpack, original, "failed swap restores original equipment")
		t.check(loadout.pockets.contains(replacement), "replacement returned to source")
		t.check(not panel.dragging(), "failed swap leaves no detached item")
	panel.queue_free()
	await t.get_tree().process_frame

func test_console_typing_does_not_trigger_bunker_hotkeys() -> void:
	var main = load("res://scripts/core/main.gd").new()
	t.add_child(main)
	Profile.new_profile()
	Game.goto_hub()
	var hub = main.current
	var consoles: Array = main.find_children("*", "CanvasLayer", true, false).filter(func(node): return node is DevConsole)
	var console: DevConsole = consoles[0]
	console.set_open(true)
	var key := InputEventKey.new()
	key.physical_keycode = KEY_I
	key.keycode = KEY_I
	key.unicode = 105
	key.pressed = true
	Input.parse_input_event(key)
	Input.flush_buffered_events()
	await t.get_tree().process_frame
	t.eq(console._entry.text, "i", "I types in console")
	t.check(not hub.services.visible, "console I does not open inventory")
	t.check(t.get_tree().paused, "console keeps bunker paused")
	console.set_open(false)
	await t.get_tree().process_frame
	var release := key.duplicate() as InputEventKey
	release.pressed = false
	Input.parse_input_event(release)
	Input.flush_buffered_events()
	_key(hub, KEY_I)
	t.check(hub.inventory_ui.is_open and hub.inventory_ui.shell.active == "Inventory", "I still opens inventory after console closes")
	hub.close_service()
	console.run("give ammo_45 30")
	t.check(Profile.loadout.count_item("ammo_45") >= 80, "console grants fill carried inventory")
	main.queue_free()
	await t.get_tree().process_frame
	Game.main = null

func test_stored_vehicles_stand_in_the_garage_bays() -> void:
	var hub = await _open()
	t.eq(hub.garage_vehicles.size(), 0, "no vehicles, empty bays")
	var recovered := Vehicle.create("suv_utility")
	recovered.state.damage("radiator", 0.55)
	var uid := VehicleGarage.store(Profile, "suv_utility", recovered.to_dict())
	recovered.free()
	t.check(uid != "", "a vehicle is stored")
	hub.show_garage()
	await t.get_tree().physics_frame
	t.eq(hub.garage_vehicles.size(), 1, "it stands in the garage")
	var v: Vehicle = hub.garage_vehicles[0]
	t.check(v.freeze and v.global_position.is_equal_approx(hub.bunker.get_node("Markers/GarageBay1").global_position), "frozen in the first bay")
	t.check(v.find_children("*", "VehicleInteractPoint", true, false).is_empty(), "scenery has nothing to operate")
	t.check(hub.targets.has("garage") and hub.targets.garage.position == hub.bunker.get_node("Markers/GarageDesk").position, "the desk is a target")
	Profile.bunker.instances.desk = {"id":"desk", "def":"garage_bay", "phase":"completed", "container":""}
	hub.targets.garage.interact(hub.player)
	t.check(hub.build_ui.visible and hub.player.ui_open, "the in-world desk opens the garage")
	var cost := VehicleGarage.overhaul_cost(VehicleGarage.record(Profile, uid))
	var cash := Profile.currency
	for button in hub.build_ui.find_children("*", "Button", true, false):
		if button.text.begins_with("Overhaul"):
			button.pressed.emit()
			break
	t.check(cost > 0 and Profile.currency == cash - cost, "paid for work through the desk")
	hub.build_ui.close()
	t.check(not hub.player.ui_open and Profile.selected_vehicle == "", "service leaves deployment alone")
	t.check(hub.garage_vehicles == [v] and v.state.condition("radiator") == 1.0, "refresh the same parked vehicle")
	hub.queue_free()
	await t.get_tree().process_frame
