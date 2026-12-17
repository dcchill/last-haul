extends Node3D
## Production safe hub. The standalone walkthrough still owns its disposable save.

const BUNKER := preload("res://scenes/maps/bunker/bunker_greybox.tscn")
const Interaction := preload("res://scripts/world/bunker_interaction.gd")
const Fieldwork := preload("res://scripts/lore/fieldwork.gd")
var inventory_ui
var initial_tab := ""
var bunker: Node3D
var player: Player
var services: Control
var pause_menu: Control
var hint: Label
var reticle: Label
var active_service := ""
var shopkeepers: Array[ScavModel] = []
var targets: Dictionary = {}
var save_error := ""
var build_service: BuildService
var build_world: BuildWorld
var build_mode: BuildMode
var build_ui: BuildUI
var build_hud: BuildHud
var build_thumbs: BuildThumbs
var _labels_hidden := false
## The stored vehicles standing in the garage bays, rebuilt by show_garage().
var garage_vehicles: Array[Vehicle] = []
var _visiting: Node

func party_layout() -> Dictionary:
	var instances := {}
	for key in Profile.bunker.instances:
		var shown := {}
		for field in ["def","variant","pos","yaw","parent","lpos","lyaw","room","phase","start","done","duration"]:
			if Profile.bunker.instances[key].has(field):
				shown[field] = Profile.bunker.instances[key][field]
		instances[key] = shown
	return {"version":BuildState.VERSION,"instances":instances,"rooms":Profile.bunker.rooms,
		"finishes":Profile.bunker.finishes}

func visit(layout: Dictionary) -> void:
	if not _visiting:
		_visiting = Profile.get_script().new()
		_visiting.new_profile()
		_visiting.coop_pending = true
		build_world.service = BuildService.new(_visiting)
		build_world.service.autosave = false
		build_world._timer.stop()
	_visiting.bunker.from_dict(layout)
	build_world.sync()

func _exit_tree() -> void:
	if _visiting:
		_visiting.free()

func _init() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE

func _ready() -> void:
	if Profile.flags.has(Coop.Escrow.KEY):
		Coop.Escrow.deliver(Profile,"",{},false)
	bunker = BUNKER.instantiate()
	add_child(bunker)
	player = Player.new()
	player.start_in_first_person = true
	player.safe_mode = true
	player.interaction_range = 4.0
	player.setup(Profile.loadout, Profile.character)
	player.position = bunker.get_node("Markers/ArrivalAfterExtraction").position + Vector3(0, 0.05, 0)
	player.rotation.y = PI * 0.5
	add_child(player)
	for shop: String in Trading.SHOPS:
		var staff: Marker3D = bunker.get_node("Markers/" + shop + "_Shopkeeper")
		var customer: Marker3D = bunker.get_node("Markers/" + shop + "_Interaction")
		var target := _target(shop, Trading.SHOPS[shop], staff.position)
		var model := ScavModel.create("trader")
		if model != null:
			target.add_child(model)
			model.look_at(customer.global_position)
			model.relax()
			shopkeepers.append(model)
	_target("quarters", "Quarters: stash and survivor", bunker.get_node("Markers/StartingPlayerRoom").position)
	_target("operations", "Plan expedition", bunker.get_node("Markers/ExpeditionSelectionInteraction").position)
	_target("surface", "Surface exit: plan expedition", bunker.get_node("Markers/SurfaceExitInteraction").position)
	var desk := _target("garage", "Garage: your vehicles", bunker.get_node("Markers/GarageDesk").position)
	desk.activate = open_garage
	show_garage()
	var layer := CanvasLayer.new()
	add_child(layer)
	hint = UITheme.label("", 17)
	hint.position = Vector2(20, 16)
	hint.add_theme_stylebox_override("normal",UITheme.surface(UITheme.SHADOW,UITheme.LINE,16,8,4))
	hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(hint)
	reticle = UITheme.label("",20,UITheme.ACCENT,HORIZONTAL_ALIGNMENT_CENTER)
	reticle.mouse_filter=Control.MOUSE_FILTER_IGNORE
	reticle.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	reticle.grow_horizontal=Control.GROW_DIRECTION_BOTH
	reticle.grow_vertical=Control.GROW_DIRECTION_BOTH
	reticle.add_theme_color_override("font_outline_color",UITheme.BG)
	reticle.add_theme_constant_override("outline_size",4)
	layer.add_child(reticle)
	var notices := Profile.flags.has("retired_refund") or Profile.flags.has("assigned_identity")
	services = load("res://scripts/ui/hub.gd").new()
	services.embedded = true
	layer.add_child(services)
	services.closed.connect(close_service)
	services.hide()
	pause_menu = UITheme.backdrop()
	layer.add_child(pause_menu)
	var buttons := VBoxContainer.new()
	buttons.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	buttons.position = Vector2(-180, -60)
	pause_menu.add_child(buttons)
	UITheme.Design.brand(buttons,"FIELD","FIELD OS   /   BUNKER",UITheme.ACCENT,36)
	buttons.add_child(UITheme.button("Resume", close_service, 360))
	var party := preload("res://scripts/coop/party_panel.gd").new()
	party.set_anchors_preset(Control.PRESET_CENTER)
	party.position = Vector2(-220,-265)
	party.custom_minimum_size.x = 440
	pause_menu.add_child(party)
	party.hide()
	party.back.connect(func():
		party.hide()
		buttons.show())
	buttons.add_child(UITheme.button("Squad",func():
		buttons.hide()
		party.show(),360))
	buttons.add_child(UITheme.button("Save & Return to Main Menu", _return_to_menu, 360))
	buttons.add_child(UITheme.button("Bunker storage", open_build_storage, 360))
	pause_menu.hide()
	_setup_build(layer)
	add_child(preload("res://scripts/coop/world.gd").new())
	inventory_ui = preload("res://scripts/ui/inventory_screen.gd").new()
	inventory_ui.mode = "hub"
	add_child(inventory_ui)
	Fieldwork.dress(bunker, "bunker")
	Fieldwork.connect_player(self, bunker)
	services.tablet_busy = func(): return player.tablet_active
	services.stash_requested.connect(func():
		close_service()
		inventory_ui.open_inventory())
	layer.move_child(hint, -1)
	if initial_tab != "":
		open_service("Medical" if initial_tab == "medical" else initial_tab)
		if initial_tab == "medical":
			services.tabs.current_tab = 2
	elif notices:
		open_service("quarters")
	else:
		_set_ui(false)

## Builds the construction system: service, world pieces, build mode and its windows.
func _setup_build(layer: CanvasLayer) -> void:
	build_service = BuildService.new(Profile)
	build_world = BuildWorld.new()
	build_world.name = "BuildWorld"
	add_child(build_world)
	build_world.setup(build_service, bunker, player)
	build_mode = BuildMode.new()
	build_mode.name = "BuildMode"
	add_child(build_mode)
	build_mode.setup(player, build_world, build_service)
	build_thumbs = BuildThumbs.new()
	build_thumbs.name = "BuildThumbs"
	add_child(build_thumbs)
	build_hud = BuildHud.new()
	build_hud.name = "BuildHud"
	layer.add_child(build_hud)
	build_hud.setup(build_mode, build_service, build_thumbs)
	build_ui = BuildUI.new()
	layer.add_child(build_ui)
	build_ui.setup(build_service, build_mode, build_world, build_thumbs)
	build_ui.said.connect(func(text: String): build_hud.toast(text, "info"))
	build_world.message.connect(func(text: String):
		build_hud.toast(text, "good" if text.begins_with("Finished") or text.begins_with("Upgrade finished") or text.begins_with("Finish applied") else "info")
		if text.begins_with("Finished") or text.begins_with("Upgrade finished") or text.begins_with("Finish applied"):
			build_mode.cue.emit("finish"))
	build_mode.catalog_requested.connect(build_ui.open_catalog)
	build_mode.manage_requested.connect(build_ui.open_manage)
	build_world.open_storage_requested.connect(func(id):
		inventory_ui.open_grid(Profile.bunker.container_of(id), "Storage", build_world.pieces[id]))
	build_world.computer_requested.connect(func(id):
		if inventory_ui.open("Intelligence"):
			inventory_ui.svc.pc_id = id
			inventory_ui.svc.changed.emit())
	build_world.panel_requested.connect(build_ui.open_text)
	build_ui.opened.connect(func():
		build_mode.ui_open = true
		_set_ui(true))
	build_ui.closed.connect(func():
		build_mode.ui_open = false
		if not services.visible and not pause_menu.visible:
			_set_ui(false))

## Stands each stored vehicle in a bay of the garage, replacing what stood there.
func show_garage() -> void:
	for v in garage_vehicles:
		if is_instance_valid(v):
			v.queue_free()
	garage_vehicles.clear()
	var bays := 0
	while bunker.has_node("Markers/GarageBay%d" % (bays + 1)):
		bays += 1
	for i in mini(Profile.vehicles.size(), bays):
		var v := VehicleGarage.display(Profile.vehicles[i])
		if v == null:
			continue
		add_child(v)
		v.global_transform = Transform3D(Basis.IDENTITY, bunker.get_node("Markers/GarageBay%d" % (i + 1)).global_position)
		garage_vehicles.append(v)

## The garage desk: what is stored and which one deploys.
func open_garage() -> void:
	build_ui.open_text("Garage", VehicleGarage.panel_text())

func open_build_storage() -> void:
	pause_menu.hide()
	build_ui.open_storage()

func _target(id: String, title: String, position_in_bunker: Vector3) -> Area3D:
	var target := Interaction.new()
	target.name = id
	target.title = title
	target.position = position_in_bunker
	target.activate = open_service.bind("operations" if id == "surface" else id)
	add_child(target)
	targets[id] = target
	return target

func _process(dt: float) -> void:
	if _visiting and not Coop.active():
		build_world.service = build_service
		build_world._timer.start()
		build_world.sync()
		_visiting.free()
		_visiting = null
	for model in shopkeepers:
		model.animate(dt, 0.0, Vector3.ZERO)
	reticle.visible = not player.ui_open
	reticle.text = "+" if player.focus_prompt!="" else ""
	if build_hud != null:
		build_hud.visible = build_mode.active and not player.ui_open
	var building: bool = build_mode != null and build_mode.active and not player.ui_open
	hint.visible = (not player.ui_open and not building) or save_error != ""
	var hide_labels := building or player.spatial_inventory
	if hide_labels != _labels_hidden:
		_labels_hidden = hide_labels
		for t in targets.values():
			(t as Node3D).visible = not hide_labels
	var binding := preload("res://scripts/field_os/store.gd")
	var key := OS.get_keycode_string(Profile.tablet.prefs.keys.get("inventory",binding.BINDINGS.inventory))
	hint.text = "BUNKER   /   %s     [%s] Inventory    [Esc] Menu" % [UITheme.money(Profile.currency),key]
	if player.focus_prompt!="" and not player.world_prompt:
		hint.text = "[F]   "+player.focus_prompt.trim_prefix("[F] ")
	if save_error != "":
		hint.text = save_error
	if player.position.y < -10.0:
		player.position = bunker.get_node("Markers/ArrivalAfterExtraction").position + Vector3(0, 0.1, 0)
		player.velocity = Vector3.ZERO

func _input(event: InputEvent) -> void:
	if event.is_echo() or get_tree().paused:
		return
	var focus := get_viewport().gui_get_focus_owner()
	if focus is LineEdit or focus is TextEdit:
		return
	if build_ui != null:
		if build_ui.is_open():
			if event.is_action_pressed("pause"):
				get_viewport().set_input_as_handled()
				build_ui.close()
			return
		build_mode.ui_open = player.ui_open
		if not _visiting and build_mode.handle_input(event):
			get_viewport().set_input_as_handled()
			return
	if event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		if player.ui_open:
			close_service()
		else:
			pause_menu.show()
			_set_ui(true)

func _set_ui(open: bool) -> void:
	reticle.visible = not open
	player.ui_open = open
	player.input_enabled = not open
	if open:
		player.velocity = Vector3.ZERO
	Game.set_mouse_captured(not open and DisplayServer.get_name() != "headless")

func open_service(service: String) -> void:
	if inventory_ui and player.tablet_active:
		inventory_ui.abort()
	if service == "inventory":
		if player.ui_open:
			close_service()
		inventory_ui.open_inventory()
		return
	if services.visible and not services.prepare_to_close():
		return
	active_service = service
	pause_menu.hide()
	services.open_service(service)
	services.show()
	_set_ui(true)

func refresh() -> void:
	services.refresh()

func close_service() -> void:
	if player.tablet_active:
		inventory_ui._set_open(false)
		return
	if services.visible and not services.prepare_to_close():
		return
	active_service = ""
	save_error = ""
	services.hide()
	pause_menu.hide()
	_set_ui(false)

func _return_to_menu() -> void:
	if services.prepare_to_close():
		if Coop.active():
			Coop.stop()
		Game.goto_menu()
	else:
		save_error = "Could not save. Resume and try again."
