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
	if hub:
		player.condition.notice.connect(_condition_notice)

func _condition_notice(text: String, kind: String) -> void:
	if kind == "danger" or not is_open:
		svc.notify(text, kind == "danger")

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
	panel.notice.connect(func(msg): svc.notify(msg))
	map_screen = MapScreen.new()
	map_screen.raid = raid
	shell.setup(self)
	panel.setup(player.loadout, mode)
	_show_default()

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

func open(app := "") -> bool:
	if player and (player.down or player.rescue_scale < 1.0):
		return false
	if not can_open() or (player.ui_open and not is_open):
		return false
	_init_screen()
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
	if not grid or not _reachable(anchor) or not open("Inventory"):
		return
	container = anchor
	panel.set_other(grid, title)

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

func _restore() -> void:
	fraction = 0
	if device:
		shell.startup.hide()
		device.sleep()
	if is_instance_valid(_seat_view):
		_seat_view.third_person = _third
	elif not player.dead and not player.seated():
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
	if not (focus is LineEdit or focus is TextEdit or panel.dragging() or panel._menu.visible or is_instance_valid(panel.mod_panel)) and _shortcut(event):
		return
	device.route(event)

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
	if not can_open() or player.seat_view() != _seat_view:
		abort()
		return
	if not _target_valid():
		release_target()
		svc.notify("Out of reach")
	var focus = device.screen.gui_get_focus_owner()
	player.tablet_typing = focus is LineEdit or focus is TextEdit
	fraction = move_toward(fraction, 1.0 if is_open else 0.0, dt / (0.64 if is_open else 0.4))
	device.pose(fraction, svc.data.prefs)
	if not is_open and fraction == 0:
		_restore()
