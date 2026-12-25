extends CanvasLayer
## Single input owner for raid and bunker. Existing loot and vehicle callers use open_grid.
const Store := preload("res://scripts/field_os/store.gd")
const Evidence := preload("res://scripts/lore/evidence.gd")
const KEYS := {"inventory": "Inventory", "map": "Navigation", "field_medical": "Medical", "field_operations": "Operations"}
var svc := preload("res://scripts/field_os/service.gd").new()
var mode := "raid"
var player: Player
var raid: Raid
var hub
var device
var shell
var panel: InventoryPanel
var map_screen: MapScreen
var radial := preload("res://scripts/field_os/radial.gd").new()
var container: Node3D
var is_open := false
var fraction := 0.0
var _third := false
var _seat_view
var _was_captured := false
var _pending_use: ItemStack
const Spatial := preload("res://scripts/field_os/spatial_inventory.gd")
const Storage := preload("res://scripts/coop/storage.gd")
var spatial: Spatial

func _ready() -> void:
	layer = 20
	if mode == "raid":
		raid = get_parent() as Raid
	else:
		hub = get_parent()
	player = get_parent().player
	svc.setup(player, raid, hub)
	add_child(radial)
	radial.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	radial.hide()
	player.died.connect(abort)
	player.condition.health_lost.connect(_interrupt_loot)
	if hub:
		player.condition.notice.connect(_condition_notice)

func _condition_notice(text: String, kind: String) -> void:
	if kind == "danger" or not is_open:
		svc.notify(text, kind == "danger")

func _exit_tree() -> void:
	# Child surfaces have already exited. Return a detached stack without trying
	# to reparent controls or change the camera of the incoming scene.
	if not is_open:
		return
	if is_instance_valid(panel):
		panel.finish_editing()
	if is_instance_valid(player) and player.spatial_inventory:
		player.search_posture = 0
		player.spatial_inventory = false
		player.ui_open = false
		player.tablet_active = false
		if is_instance_valid(player.view) and player.is_inside_tree():
			player.view.release_composition()
			player.weapons.raise_after_item()
			Game.set_mouse_captured(_was_captured)
	if raid and Coop.world and not Coop.authority() and Coop.world.raid:
		Coop.world.storage.close()

func _init_screen() -> void:
	if device:
		return
	device = preload("res://scripts/field_os/device.gd").new()
	add_child(device)
	shell = preload("res://scripts/field_os/shell.gd").new()
	device.screen.add_child(shell)
	panel = InventoryPanel.new()
	panel.field_os = true
	svc.editing_inventory = panel.dragging
	panel.valid_target = func(): return is_open and _target_valid()
	panel.allow_selling = false
	panel.player = player if raid else null
	panel.item_used.connect(use_item)
	if hub:
		panel.wardrobe_requested.connect(_open_wardrobe,CONNECT_DEFERRED)
	panel.market_requested.connect(func(s):
		shell.memory["deCay"] = {"tab":"Sell","item":s}
		shell.activate("deCay"))
	panel.notice.connect(func(msg):
		if player.spatial_inventory and spatial:
			spatial.show_reason(msg)
		svc.notify(msg))
	map_screen = MapScreen.new()
	map_screen.raid = raid
	shell.setup(self)
	panel.setup(player.loadout, mode)
	_show_default()

func _open_wardrobe(slot: String) -> void:
	if not is_open or panel.dragging() or not preload("res://scripts/inventory/outfit.gd").allowed():
		return
	_set_open(false)
	if is_open:
		return
	if player.tablet_active:
		_restore()
	hub.open_wardrobe()
	if hub.wardrobe:
		hub.wardrobe._select(slot)
		hub.wardrobe.closed.connect(func(): open_inventory.call_deferred())

func can_open() -> bool:
	if player.dead or not player.input_enabled or player.condition.using_item() or player.traversing() or player.swimming():
		return false
	if raid and raid.finished:
		return false
	if hub and hub.build_mode and hub.build_mode.active:
		return false
	# The pilot keeps both hands on the controls until the aircraft sits still on the ground.
	if player.aircraft != null and player.piloting():
		return player.aircraft.grounded() and player.aircraft.speed_mps() < 0.3
	return player.vehicle == null or player.seat_id != "driver" or player.vehicle.speed_kmh() < 0.1

func open_inventory() -> bool:
	if _can_compose():
		return _open_spatial(null, _default_grid(), "Stash" if hub else "")
	return open("Inventory")

## An explicit app request always opens the reader, even for advanced inventory.
func open(app := "") -> bool:
	if player and (player.down or player.rescue_scale < 1.0):
		return false
	if not can_open() or (player.ui_open and not is_open):
		return false
	_init_screen()
	if player.spatial_inventory:
		return false
	if container == null:
		_show_default()
	if not is_open:
		_was_captured = Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
		_seat_view = player.seat_view()
		_third = _seat_view.third_person if _seat_view else player.view.third_person
		if _seat_view:
			_seat_view.third_person = false
		else:
			player.view.set_third_person(false)
		is_open = true
		player.tablet_active = true
		player.ui_open = true
		player.weapons.lower_for_item()
		device.wake()
		shell.startup_sequence()
		Game.set_mouse_captured(false)
		Sfx.ui("zip", -13)
		if raid:
			raid.hud.hide()
	shell.activate(app if app != "" else svc.data.prefs.last)
	return true

## A world inspection uses the same physical reader, camera and exit path as a revisit.
func open_evidence(id: String) -> bool:
	if player.ui_open or not can_open() or id not in Evidence.discovered():
		return false
	_init_screen()
	var guide: Dictionary = shell.memory.get_or_add("Field Guide", {})
	guide.records = true
	guide.record = id
	return open("Field Guide")

func open_with_container(c: LootContainer) -> void:
	open_grid(c.grid, c.label, c)

func open_grid(grid: InvGrid, title: String, anchor: Node3D) -> void:
	if not grid or not _reachable(anchor):
		if raid:
			raid.notify("Container locked" if anchor is LootContainer and anchor.locked else "Storage out of reach")
		return
	if _can_compose():
		if Storage.reachable(player,anchor):
			_open_spatial(anchor,grid,title)
		elif raid:
			raid.notify("Access blocked")
		return
	if not open("Inventory"):
		return
	container = anchor
	panel.set_other(grid, title)

func _can_compose() -> bool:
	return player.view.third_person and not player.seated() and not player.remote and (not player.tablet_active or player.spatial_inventory)

func _open_spatial(anchor: Node3D, grid: InvGrid, title: String) -> bool:
	if not can_open() or player.down or player.evacuating or player.rescue_scale < 1.0 or (player.ui_open and not is_open):
		return false
	_init_screen()
	if not panel.finish_editing():
		return false
	if spatial == null:
		spatial = Spatial.new()
		add_child(spatial)
		spatial.setup(self)
	if not is_open:
		_was_captured = Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
		_third = true
		_seat_view = null
		shell.suspend()
		player.weapons.lower_for_item()
		player.release_mouse_actions = true
		Game.set_mouse_captured(false)
		if raid:
			raid.hud.hide()
	player.tablet_active = true
	player.spatial_inventory = true
	player.ui_open = true
	is_open = true
	container = anchor
	panel.set_hover(null)
	panel._last_shown = null
	if not spatial.begin(anchor,title,grid):
		abort()
		if raid:
			raid.notify("No clear view of storage")
		else:
			svc.notify("No clear view of storage")
		return false
	if player.is_on_floor():
		player.velocity.x = 0.0
		player.velocity.z = 0.0
	Sfx.ui("zip",-15)
	return true

func inspect_spatial(item: ItemStack) -> void:
	if player.spatial_inventory and not panel.dragging():
		spatial.inspect(item)

func _interrupt_loot() -> void:
	if player.spatial_inventory:
		abort()

func _next_source() -> void:
	if not Coop.authority() or not container is LootContainer or panel.dragging():
		return
	var shape := SphereShape3D.new()
	shape.radius = player.interaction_range
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.collision_mask = 1<<4
	query.collide_with_areas = true
	query.transform = Transform3D(Basis.IDENTITY, player.eye_pos())
	var choices: Array[LootContainer] = [container]
	for hit in player.get_world_3d().direct_space_state.intersect_shape(query):
		var target := player._resolve_interactable(hit.collider)
		if target is LootContainer and target not in choices and target.grid and Storage.reachable(player,target):
			if target.can_discover(player) and player.eye_pos().distance_to(Spatial.source_point(target)) <= player.interaction_range:
				choices.append(target)
	choices.sort_custom(func(a,b): return a.get_instance_id() < b.get_instance_id())
	if choices.size() > 1:
		open_with_container(choices[(choices.find(container)+1)%choices.size()])

func _reachable(anchor: Node3D) -> bool:
	if not is_instance_valid(anchor) or anchor.is_queued_for_deletion() or not anchor.is_inside_tree():
		return false
	if anchor is LootContainer and (not anchor.searched or anchor.locked):
		return false
	var ancestor: Node = anchor
	while ancestor:
		if ancestor is Vehicle and ancestor.speed_kmh() > Vehicle.EXIT_KMH:
			return false
		ancestor = ancestor.get_parent()
	return player.global_position.distance_to(anchor.global_position) <= maxf(3.2, player.interaction_range)

## The bunker stash is always at hand there. A raid shows nothing but what you carry.
func _default_grid() -> InvGrid:
	return Profile.stash if hub else null

func _show_default() -> void:
	var grid := _default_grid()
	if panel.other_grid != grid:
		panel.set_other(grid, "Stash" if grid else "")

## The other side is the default one, or a container still within reach.
func _target_valid() -> bool:
	if player.spatial_inventory and panel.other_grid != _default_grid():
		return is_instance_valid(container) and Storage.reachable(player,container) and (not Coop.authority() or not container is LootContainer or container.grid == panel.other_grid)
	return panel.other_grid == _default_grid() or _reachable(container)

func release_target() -> void:
	if raid and Coop.world and not Coop.authority() and Coop.world.raid:
		Coop.world.storage.close()
	container = null
	if panel and panel.other_grid != _default_grid():
		panel.finish_editing()
		panel.set_hover(null)
		panel._last_shown = null
		_show_default()

func _set_open(on: bool) -> void:
	if on:
		open("Inventory")
	elif is_open:
		if not panel.finish_editing():
			return
		if player.spatial_inventory:
			_finish_spatial()
			return
		release_target()
		device.screen.render_target_update_mode = SubViewport.UPDATE_DISABLED
		shell.suspend()
		shell.startup.hide()
		is_open = false
		player.tablet_typing = false
		svc.pc_id = ""
		svc.save()
		if fraction <= 0:
			_restore()

func _finish_spatial() -> void:
	# Forget the selection before switching back to tablet preview handling.
	panel._last_shown = null
	panel.set_hover(null)
	spatial.finish()
	player.spatial_inventory = false
	is_open = false
	release_target()
	_restore()
	svc.save()

func _restore() -> void:
	fraction = 0
	if device:
		shell.startup.hide()
		device.sleep()
	if is_instance_valid(_seat_view):
		_seat_view.third_person = _third
	elif not player.dead and not player.seated() and player.view.third_person != _third:
		player.view.set_third_person(_third)
	player.tablet_active = false
	player.tablet_typing = false
	player.ui_open = false
	player.weapons.raise_after_item()
	if raid:
		raid.hud.show()
	Game.set_mouse_captured(_was_captured)
	if _pending_use and not player.dead and player.loadout.holds(_pending_use):
		if raid:
			player.condition.start_use(_pending_use)
		else:
			hub.services._use_in_hub(_pending_use)
	_pending_use = null

func abort() -> void:
	_pending_use = null
	if player.spatial_inventory:
		panel.finish_editing()
		_finish_spatial()
		return
	if radial.visible:
		_end_quick(false)
	if player.tablet_active:
		if panel:
			panel.finish_editing()
			release_target()
			shell.suspend()
		is_open = false
		_restore()

func use_item(item: ItemStack) -> void:
	if not player.loadout.holds(item):
		svc.notify("Move the item into your carried inventory first")
		return
	var why := player.condition.can_use(item) if raid else ""
	if why != "":
		svc.notify(why)
		return
	_pending_use = item
	_set_open(false)

func _end_quick(use: bool) -> void:
	radial.hide()
	player.ui_open = false
	Game.set_mouse_captured(_was_captured)
	if use and radial.selected >= 0:
		var item: ItemStack = radial.choices[radial.selected]
		if player.loadout.holds(item):
			if raid:
				player.condition.start_use(item)
			else:
				hub.services._use_in_hub(item)

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and is_instance_valid(player):
		if radial.visible:
			_end_quick(false)
		elif player.spatial_inventory:
			abort()
		elif is_open and panel:
			panel.finish_editing()
	if what == NOTIFICATION_WM_CLOSE_REQUEST and is_open and panel:
		panel.finish_editing()
		svc.save()

func _input(event: InputEvent) -> void:
	if not player or player.dead or player.down or player.rescue_scale < 1.0 or get_tree().paused:
		return
	if radial.visible:
		if event is InputEventMouseMotion:
			radial.choose(event.position)
		if event.is_action_released("field_quick") or event.is_action_pressed("pause"):
			_end_quick(event.is_action_released("field_quick"))
		get_viewport().set_input_as_handled()
		return
	if not player.tablet_active:
		if get_viewport().gui_get_focus_owner() is LineEdit or get_viewport().gui_get_focus_owner() is TextEdit:
			return
		if hub and hub.get("wardrobe"):
			return
		if hub and event.is_action_pressed("inventory") and (hub.services.visible or hub.pause_menu.visible):
			hub.close_service()
		if player.ui_open or not can_open():
			return
		if event.is_action_pressed("field_quick"):
			_was_captured = Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
			player.ui_open = true
			Game.set_mouse_captured(false)
			radial.begin(player)
			get_viewport().warp_mouse(get_viewport().get_visible_rect().size * 0.5)
			get_viewport().set_input_as_handled()
			return
		_shortcut(event)
		return
	get_viewport().set_input_as_handled()
	if not is_open:
		return
	if player.spatial_inventory:
		_spatial_input(event)
		return
	if not _target_valid():
		release_target()
	if shell.bind_key(event):
		return
	var focus = device.screen.gui_get_focus_owner()
	if event.is_action_pressed("tablet_close") or event.is_action_pressed("pause"):
		if focus is LineEdit or focus is TextEdit:
			focus.release_focus()
		elif panel.dragging() or is_instance_valid(panel.mod_panel) or panel._menu.visible:
			panel.finish_editing()
		else:
			_set_open(false)
		return
	if fraction < 1:
		return
	if event.is_action_pressed("inventory") and panel.dragging():
		_set_open(false)
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_XBUTTON1 and not panel._menu.visible:
		shell.back()
		return
	if not (focus is LineEdit or focus is TextEdit or panel.dragging() or panel._menu.visible or is_instance_valid(panel.mod_panel)) and _shortcut(event):
		return
	device.route(event)

func _spatial_input(event: InputEvent) -> void:
	if not _target_valid():
		abort()
		return
	var cancel := event.is_action_pressed("pause") or event.is_action_pressed("tablet_close")
	var inspect := event.is_action_pressed("inspect_weapon")
	if spatial.inspecting():
		if cancel or inspect:
			inspect_spatial(null)
		elif event is InputEventMouse:
			# Let the main viewport dispatch pointer motion to the 3D item preview.
			if event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
				spatial.turn_item(event)
		return
	if cancel or event.is_action_pressed("inventory"):
		_set_open(false)
	elif panel._menu.visible or is_instance_valid(panel.mod_panel) or panel.dragging():
		spatial.route(event)
	elif event.is_action_pressed("interact"):
		_next_source()
	elif inspect and panel.hover_stack:
		inspect_spatial(panel.hover_stack)
	elif event.is_action_pressed("tablet"):
		var old_grid := panel.other_grid
		var old_title := panel.other_title
		var old_anchor := container
		_set_open(false)
		if open("Inventory") and is_instance_valid(old_anchor) and Coop.authority() and Storage.reachable(player,old_anchor):
			container = old_anchor
			panel.set_other(old_grid,old_title)
	else:
		for action in KEYS:
			if event.is_action_pressed(action):
				_set_open(false)
				open(KEYS[action])
				return
		spatial.route(event)

func _shortcut(event: InputEvent) -> bool:
	if event.is_action_pressed("tablet"):
		if is_open:
			_set_open(false)
		else:
			open()
	else:
		for action in KEYS:
			if event.is_action_pressed(action):
				if is_open and shell.active == KEYS[action]:
					_set_open(false)
				elif not is_open and action == "inventory":
					open_inventory()
				else:
					open(KEYS[action])
				get_viewport().set_input_as_handled()
				return true
		return false
	get_viewport().set_input_as_handled()
	return true

func _process(dt: float) -> void:
	if player.dead or (raid and raid.finished):
		abort()
		return
	svc.tick(dt)
	if not player.tablet_active:
		return
	if player.spatial_inventory:
		if not can_open() or player.down or player.evacuating or player.rescue_scale < 1.0 or player.seated() or not player.view.third_person or not _target_valid() or not spatial.check_frame(dt):
			abort()
		return
	if not can_open() or player.seat_view() != _seat_view:
		abort()
		return
	if not _target_valid():
		release_target()
		svc.notify("Out of reach")
	var focus = device.screen.gui_get_focus_owner()
	player.tablet_typing = focus is LineEdit or focus is TextEdit
	fraction = move_toward(fraction, 1.0 if is_open else 0.0, dt / (0.64 if is_open else 0.4))
	device.follow(player,dt)
	device.pose(fraction, svc.data.prefs)
	if not is_open and fraction == 0:
		_restore()
