extends RefCounted
var t
const Service := preload("res://scripts/field_os/service.gd")
const Station := preload("res://scripts/field_os/station.gd")

# No live part currently wears per shot. Exercise the optional durability
# contract on a current mesh without restoring the retired oilcan to ItemDB.
class WearPart extends ItemStack:
	func _init() -> void:
		id = "part_m249_can"
		durability = 100.0

	func def() -> Dictionary:
		var d := ItemDB.get_def(id).duplicate(true)
		d.part.durability = 100
		return d

func test_weapon_preview_lighting_and_condition() -> void:
	var pane := Control.new()
	pane.size = Vector2(640, 360)
	t.add_child(pane)
	var preview := preload("res://scripts/field_os/preview.gd").new()
	pane.add_child(preview)
	var rifle := ItemStack.create("rifle_parallax")
	preview.inspect(rifle)
	t.check(preview.vp.transparent_bg and preview._backdrop.show_behind_parent, "bake retains alpha")
	t.eq(preview._lighting.environment.tonemap_mode, Environment.TONE_MAPPER_AGX, "studio rolloff")
	t.check(not ItemIcons._custom(rifle), "factory equipment can use baked icons")
	var original := preview._variant
	var signature := WeaponParts.signature(rifle)
	rifle.fouling = .88
	preview.inspect(rifle)
	t.check(preview._variant != original and ItemIcons._custom(rifle), "condition refreshes the same stack")
	t.eq(WeaponParts.signature(rifle), signature, "cosmetic key is independent of gameplay signature")
	var worn := preview._variant
	rifle.fouling = .9
	preview.inspect(rifle)
	t.eq(preview._variant, worn, "no extra icon in the same condition band")
	var can := WearPart.new()
	can.durability *= .25
	t.check(ItemIcons._custom(can), "loose parts respond to wear")
	preview.inspect(can)
	t.check(preview._backdrop != null, "attachment studio")
	preview.inspect(ItemStack.create("med_jcc_tq1"))
	t.check(preview._backdrop == null, "ordinary items retain the original pane")
	t.eq(preview._lighting.environment.ambient_light_energy, .50, "restore original light after reuse")
	t.eq(preview.vp.find_children("*", "DirectionalLight3D", true, false).size(), 3, "no duplicate lamps")
	pane.free()

func test_weapon_icon_render_queue() -> void:
	if DisplayServer.get_name() == "headless":
		return
	for id in ["rifle_parallax", "pistol_p9", "part_m249_can"]:
		var worn := WearPart.new() if id == "part_m249_can" else ItemStack.create(id)
		worn.fouling = .28
		worn.durability *= .72
		var stale := ItemIcons.for_stack(worn)
		ItemIcons.used(stale)
		worn.fouling = .89
		worn.durability *= .1
		for rotated in [false, true]:
			# Give both renders the same viewport size and downsampling.
			var clean := ItemIcons._assembly(ItemStack.create(id), rotated)
			var changed := ItemIcons.for_stack(worn, rotated)
			for frame in 80:
				if not ItemIcons._running:
					break
				await t.get_tree().process_frame
			t.check(not ItemIcons._running and not ItemIcons._used.has(stale), "discard stale icon and bounds")
			t.check(clean and changed, id + " icon available")
			if clean and changed:
				var image := changed.get_image()
				t.check(image.get_used_rect().has_area() and image.get_data() != clean.get_image().get_data(), id + " visible use")
				t.eq(ItemIcons.for_stack(worn, rotated), changed, "reuse completed queue entry")

func test_weapon_modify_initial_frame() -> void:
	var panel := WeaponModPanel.new()
	panel.setup(ItemStack.create("rifle_mcx"), Loadout.new(), null, null)
	t.add_child(panel)
	await t.get_tree().process_frame
	await t.get_tree().process_frame
	var camera := panel._vp.get_camera_3d()
	var frame := Rect2(Vector2.ZERO, Vector2(panel._vp.size)).grow(-1)
	for mi: MeshInstance3D in panel._pivot.find_children("*", "MeshInstance3D", true, false):
		if mi.is_visible_in_tree():
			var box := mi.get_aabb()
			for i in 8:
				var p := camera.unproject_position(mi.to_global(box.get_endpoint(i)))
				t.check(frame.has_point(p), "entire assembly fits before first mouse movement")
	panel.free()

func test_migration_and_loss() -> void:
	Profile.new_profile()
	var legacy := Profile.to_dict()
	legacy.erase("tablet")
	legacy.version = 8
	Profile.from_dict(legacy)
	t.check(Profile.tablet.owned and Profile.tablet.version == 1,"legacy owner")
	var d := Profile.tablet
	d.prefs.last = "HELIX"
	d.maps.test = {"notes":[{"points":[[14.5,0.5]]}]}
	d.software.append("Plan reader")
	d.modules.storage = ItemStack.create("fot_storage1").to_dict()
	for id in ["local","temporary","persistent","archive"]:
		d.files[id] = {"type":"document" if id in ["archive","local"] else "credential","state":"archive" if id == "archive" else "local","mb":4,"persistent":id=="persistent"}
	Profile.apply_raid_result({"outcome":"extracted"})
	t.eq(d.files.local.state,"recovered","extraction does not auto-sync")
	Profile.begin_raid()
	Profile.checkpoint_character()
	Profile.load_save()
	t.check(Profile.recovered_mia,"MIA recovery")
	t.check(not Profile.tablet.files.has("local") and not Profile.tablet.files.has("temporary"),"local and temporary cleared")
	t.check(Profile.tablet.files.has("archive") and Profile.tablet.files.has("persistent"),"archive and permanent credential retained")
	t.eq(Profile.tablet.prefs.last,"HELIX","resume")
	t.eq(Profile.tablet.modules.storage.id,"fot_storage1","installed module retained")
	t.check("Plan reader" in Profile.tablet.software and Profile.tablet.maps.has("test"),"software and maps survive")

func test_tasks_and_commands() -> void:
	Profile.new_profile()
	var p := Player.new()
	p.safe_mode = true
	p.setup(Profile.loadout,Profile.character)
	t.add_child(p)
	p.set_physics_process(false)
	var svc := Service.new()
	svc.setup(p,null,null)
	var n := Station.new()
	n.station_id = "A"
	n.sector = "A-1"
	n.powered = true
	t.add_child(n)
	var count := [0]
	n.register("switch",func(): return "ready",{"level":2}, func(_p):
		count[0]+=1
		return "")
	n.catalog["file"] = {"type":"document","title":"fixture","mb":64,"seconds":2,"requires":{"level":2}}
	svc.scan()
	t.check(svc.request("file")!="","sector authorization required")
	svc.data.files["wrong"] = {"type":"credential","level":4,"station":"A","sector":"A-2","mb":1}
	t.check(not svc.valid_device(n,"switch"),"independent sector")
	n.authorize_terminal(p,2)
	t.eq(svc.request("file"),"","authorized download")
	t.check(svc.request("file")!="","no duplicate")
	t.check(not svc.accept("file",n.catalog.file),"local pickup cannot duplicate a pending transfer")
	svc.tick(0.8)
	svc.command("switch")
	n.powered = false
	svc.tick(5)
	t.eq(count[0],0,"connection lost before dispatch")
	t.check(svc.jobs.file.paused and not svc.data.files.has("file"),"offline pause")
	n.powered = true
	svc.tick(1.3)
	t.check(svc.data.files.has("file") and svc.jobs.is_empty(),"resume and complete")
	svc.command("switch")
	n.authorized.clear()
	svc.tick(1)
	t.eq(count[0],0,"revocation cancels pending command")
	n.authorize_terminal(p,2)
	svc.command("switch")
	svc.tick(1)
	t.eq(count[0],1,"single execution")
	n.catalog.big = {"type":"dataset","mb":3000,"title":"too large"}
	t.check(svc.request("big")!="","full disk")
	var s := ItemStack.create("fot_storage1")
	p.loadout.add_auto(s)
	t.eq(svc.fit("storage",s),"","installed from inventory")
	t.check(not p.loadout.holds(s),"no module duplication")
	t.eq(svc.request("big"),"","upgrade capacity")
	t.check(svc.fit("storage")!="","reserved bytes block downgrade")
	svc.jobs.clear()
	t.eq(svc.fit("storage"),"","uninstall")
	t.eq(p.loadout.count_item("fot_storage1"),1,"returns one module")
	t.check(svc.accept("floor",{"type":"floorplan","title":"fixture","zone":"future","sector":"upper","mb":3}),"acquire a plan for a different deployment")
	t.check(svc.data.maps.has("future") and svc.data.maps.future.plans.has("floor"),"keep remote floorplan on first visit")
	svc.data.licenses.append("Plan reader")
	t.eq(svc.install("Plan reader"),"","install start")
	svc.tick(4)
	t.check("Plan reader" in svc.data.software,"timed installation")
	p.queue_free()
	n.queue_free()
	await t.get_tree().process_frame

class FieldRaid extends Raid:
	func _ready() -> void:
		Game.raid = self
		zone = Zone.new()
		add_child(zone)
		zone.map_data.pois.append({"pos":Vector2(1,1),"name":"Nearby"})
		zone.map_data.pois.append({"pos":Vector2(60,1),"name":"Hidden"})
		thermal = ThermalWorld.new()
		add_child(thermal)
		thermal.setup(conditions,[],true)
		_spawn_player()
		player.set_physics_process(false)

func _project(screen, pixel: Vector2) -> Vector2:
	var uv := pixel / Vector2(screen.RES)
	var at: Vector2 = (uv - Vector2.ONE*0.5) * screen.GLASS
	return screen.cam.unproject_position(screen.panel.to_global(Vector3(at.x,-at.y,0))) / Vector2(screen.view.size) * screen.size

func _mouse(tablet,pos: Vector2,pressed: bool) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.position = pos
	e.pressed = pressed
	tablet._input(e)

func _click_screen(screen: SubViewport, pos: Vector2, button: MouseButton, shift := false, ctrl := false, dest := Vector2.INF) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = pos
	screen.push_input(motion, true)
	for pressed in [true, false]:
		if not pressed and dest != Vector2.INF:
			motion = InputEventMouseMotion.new()
			motion.position = dest
			motion.button_mask = MOUSE_BUTTON_MASK_LEFT
			screen.push_input(motion, true)
		var event := InputEventMouseButton.new()
		event.button_index = button
		event.position = motion.position
		event.shift_pressed = shift
		event.ctrl_pressed = ctrl
		event.pressed = pressed
		screen.push_input(event, true)

func test_inventory_shortcuts() -> void:
	var screen := SubViewport.new()
	screen.size = Vector2i(1360, 800)
	t.add_child(screen)
	var panel := InventoryPanel.new()
	panel.field_os = true
	screen.add_child(panel)
	var kit := Loadout.new()
	var stash := InvGrid.new(4, 4)
	var ammo := ItemStack.create("ammo_45", 21)
	stash.add_auto(ammo)
	panel.setup(kit, "hub")
	panel.set_other(stash, "Stash")
	for i in 4:
		await t.get_tree().process_frame
	var storage: GridView = panel._views.filter(func(v): return v is GridView and v.grid == stash)[0]
	var pockets: GridView = panel._views.filter(func(v): return v is GridView and v.grid == kit.pockets)[0]
	var cell := Vector2.ONE * GridView.CELL * 0.5
	var src := storage.global_position + cell
	var dst := pockets.global_position + cell
	_click_screen(screen, src, MOUSE_BUTTON_LEFT, true, false, dst)
	t.eq([ammo.count, kit.count_item("ammo_45")], [11, 10], "Shift-drag splits an odd stack")
	_click_screen(screen, src, MOUSE_BUTTON_LEFT, false, true, dst)
	t.eq([ammo.count, kit.count_item("ammo_45")], [10, 11], "Ctrl-drag adds one to a stack")
	_click_screen(screen, src, MOUSE_BUTTON_LEFT, true)
	t.check(stash.is_empty() and kit.count_item("ammo_45") == 21, "Shift-click moves the remaining stack")
	_click_screen(screen, dst, MOUSE_BUTTON_LEFT, false, true)
	t.check(kit.pockets.is_empty() and stash.count_of("ammo_45") == 21, "Ctrl-click still sends the whole stack")
	stash.place(ItemStack.create("ammo_45", 40), Vector2i(1, 0), false)
	stash.add_auto(ItemStack.create("med_bandage"))
	_click_screen(screen, src, MOUSE_BUTTON_LEFT, true, true)
	t.check(kit.count_item("ammo_45") == 61 and stash.entries.size() == 1 and stash.count_of("med_bandage") == 1, "bulk click only sends matching stacks")
	t.check(not panel.dragging(), "no detached item after shortcuts")
	screen.queue_free()
	await t.get_tree().process_frame

func test_modify_after_embedded_popup() -> void:
	var screen := SubViewport.new()
	screen.size = Vector2i(1360, 800)
	screen.gui_embed_subwindows = true
	t.add_child(screen)
	var panel := InventoryPanel.new()
	panel.field_os = true
	panel.allow_selling = false
	screen.add_child(panel)
	var loadout := Loadout.new()
	loadout.equip("primary", ItemStack.create("rifle_m16_service"))
	panel.setup(loadout, "hub")
	for i in 4:
		await t.get_tree().process_frame
	var slot: SlotView = panel._views.filter(func(v): return v is SlotView and v.slot == "primary")[0]
	_click_screen(screen, slot.get_global_rect().get_center(), MOUSE_BUTTON_RIGHT)
	await t.get_tree().process_frame
	var menu := panel._menu
	t.check(menu.visible, "right click opens embedded commands")
	# Modify is the last command in the bunker without selling.
	_click_screen(screen, Vector2(menu.position) + Vector2(60, menu.size.y - 16), MOUSE_BUTTON_LEFT)
	for i in 4:
		await t.get_tree().process_frame
	t.check(is_instance_valid(panel.mod_panel), "Modify opens the panel")
	if panel.mod_panel:
		var mod := panel.mod_panel
		var second := mod._slots.get_child(3) as Button
		_click_screen(screen, second.get_global_rect().get_center(), MOUSE_BUTTON_LEFT)
		t.eq(mod._selected, "handguard", "next click reaches the mount button")
	screen.queue_free()
	await t.get_tree().process_frame

func test_live_screen() -> void:
	Profile.new_profile()
	var r := FieldRaid.new()
	r.setup(Raid.roll_conditions(Profile.begin_raid(),[],"everglades"))
	t.add_child(r)
	var tablet = r.inventory_ui
	var svc = tablet.svc
	var p := r.player
	p.view.set_third_person(true)
	t.check(tablet.open("Home"),"available")
	tablet._process(0.7)
	await t.get_tree().process_frame
	await t.get_tree().process_frame
	t.check(p.tablet_active and not p.view.third_person,"camera locked to first person")
	t.eq(Input.mouse_mode, Input.MOUSE_MODE_VISIBLE, "cursor visible for tablet interaction")
	var screen = tablet.device
	var tile: Button = tablet.shell.page.get_child(1).get_child(0)
	var pos := _project(screen,tile.get_global_rect().get_center())
	t.check(screen.point(pos).distance_to(tile.get_global_rect().get_center()) < 0.5,"projection round trip")
	_mouse(tablet,pos,true)
	_mouse(tablet,pos,false)
	await t.get_tree().process_frame
	t.eq(tablet.shell.active,"Inventory","physical click launches application")
	var box := LootContainer.new()
	box.grid = InvGrid.new(4,4)
	box.searched = true
	var item := ItemStack.create("med_bandage")
	box.grid.add_auto(item)
	r.add_child(box)
	box.position = Vector3(8,0,0)
	tablet.open_with_container(box)
	t.check(tablet.panel.other_grid == null,"reject remote inventory")
	box.position = Vector3(1,0,0)
	tablet.open_with_container(box)
	var views: Array = tablet.panel._views.filter(func(v): return v is GridView and v.grid==box.grid)
	t.eq(views.size(),1,"side by side")
	if not views.is_empty():
		await t.get_tree().process_frame
		await t.get_tree().process_frame
		var origin: Vector2 = views[0].global_position + Vector2.ONE * GridView.CELL * 0.5
		var dest := origin + Vector2.RIGHT * GridView.CELL
		_mouse(tablet,_project(screen,origin),true)
		t.check(tablet.panel.dragging(),"projected press picks up container item")
		_mouse(tablet,_project(screen,dest),false)
		t.check(not tablet.panel.dragging() and box.grid.find_entry(item).get("pos") == Vector2i(1,0),"projected release moves item one cell")
		if box.grid.contains(item):
			tablet.panel.begin_drag_grid(box.grid.find_entry(item),views[0],Vector2.ZERO,false)
		box.position = Vector3(8,0,0)
		tablet._process(0.1)
		t.check(box.grid.contains(item) and not p.loadout.holds(item),"range loss restores detached item")
		t.check(tablet.is_open and tablet.panel.other_grid == null,"retains own grid")
	tablet.shell.activate("Navigation")
	await t.get_tree().process_frame
	t.check(svc.chart.pois.has("Nearby") and not svc.chart.pois.has("Hidden"),"no undiscovered POI")
	r.zone.map_data.buildings.append({"name":"Visited","rect":Rect2(-4,-4,8,8)})
	r.zone.current_building = 0
	svc.scan()
	t.check(svc.chart.pois.has("Visited"),"entered building discovered")
	var here: Vector2 = svc.fixes.you.pos
	svc.jammed = true
	p.position += Vector3.RIGHT*10
	svc.tick(1)
	t.eq(svc.fixes.you.pos,here,"stale fix not moved")
	var map: MapScreen = tablet.map_screen
	map.tool = "Route"
	for x in [0,20,40]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = true
		e.position = map.size/2 + Vector2(x,0)
		map._gui_input(e)
	t.eq(svc.chart.notes.size(),1,"route created")
	if not svc.chart.notes.is_empty():
		t.eq(svc.chart.notes[0].points.size(),3,"multiple route vertices")
	var station := Station.new()
	station.station_id = "Authorized"
	station.sector = "Local"
	station.powered = true
	station.coverage_m = 20
	r.add_child(station)
	var cam := Camera3D.new()
	station.add_child(cam)
	station.register("Front", func(): return "Connected", {}, Callable(),cam)
	svc.scan()
	tablet.shell.activate("Network")
	tablet.shell.page.mem.camera = "Front"
	tablet.shell.activate("Network")
	var feed = tablet.shell.page.feed
	t.check(is_instance_valid(feed),"authorized single feed")
	station.powered = false
	tablet.shell.page._process(0.05)
	if is_instance_valid(feed):
		t.eq(feed.render_target_update_mode, SubViewport.UPDATE_DISABLED, "disable feed immediately on power loss")
	svc.scan()
	t.check(svc.readings.has("Front") and not svc.valid_device(station,"Front"),"stale readings and blocked access")
	for app in Profile.tablet.prefs.apps:
		tablet.shell.activate(app)
		await t.get_tree().process_frame
	tablet._set_open(false)
	tablet._process(0.5)
	t.check(not p.tablet_active and not p.ui_open and p.view.third_person,"camera and control restore")
	t.eq(screen.screen.render_target_update_mode,SubViewport.UPDATE_DISABLED,"closed display")
	station.powered = true
	station.catalog.offscreen = {"type":"dataset","title":"fixture","mb":4,"seconds":0.3}
	svc.scan()
	t.eq(svc.request("offscreen"),"","start background transfer")
	tablet._process(0.5)
	t.check(svc.data.files.has("offscreen") and not tablet.is_open,"transfer completes while viewport sleeps")
	for i in 5:
		tablet.open("Inventory")
		tablet._process(0.7)
		tablet._set_open(false)
		tablet._process(0.45)
		await t.get_tree().process_frame
	t.eq(tablet.device,screen,"reuse render targets")
	tablet.open("Medical")
	p.condition.bleeding = true
	var supplies := ItemStack.create("med_bandage")
	p.loadout.add_auto(supplies)
	var carried := p.loadout.find_stack(func(s): return s.id=="med_bandage")
	if carried:
		tablet.use_item(carried)
		tablet._process(0.5)
		t.check(not p.ui_open and p.condition.using_item(),"selection closes and starts physical use")
		p.condition.interrupt_for_swim()
		t.check(not p.condition.using_item(),"interruptible")
	var car := Vehicle.create("suv_utility")
	r.add_child(car)
	r.spawned_vehicles.append(car)
	svc.jammed = false
	svc.tick(1)
	t.check(not svc.fixes.has("car"),"random vehicles remain hidden")
	car.set_meta("garage_uid","only-owned")
	Profile.deployed_vehicle = "only-owned"
	svc.tick(1)
	t.check(svc.fixes.has("car") and svc.vehicle_live,"track deployed garage vehicle")
	svc.radio_blocked = true
	var last: Vector2 = svc.fixes.car.pos
	car.position.x += 4
	svc.tick(1)
	t.check(not svc.vehicle_live and svc.fixes.car.pos == last,"loss of communications preserves timestamped vehicle fix")
	p.board(car,"driver")
	car.linear_velocity = Vector3(3,0,0)
	t.check(not tablet.open("Home"),"driver cannot open in motion")
	car.linear_velocity = Vector3.ZERO
	t.check(tablet.open("Home"),"stopped driver")
	tablet._process(0.7)
	car.linear_velocity = Vector3(3,0,0)
	tablet._process(0.1)
	t.check(not tablet.is_open,"rolling closes driver tablet")
	p.leave_vehicle(true)
	p.board(car,"front")
	t.check(tablet.open("Home"),"passenger can open in motion")
	tablet.abort()
	p.leave_vehicle(true)
	tablet.open("HELIX")
	p.on_death()
	t.check(not p.tablet_active and not tablet.is_open,"death overrides screen")
	r.queue_free()
	await t.get_tree().process_frame

class ArchiveFixture extends RefCounted:
	var build_world := {"pieces":{}}

class ExchangeFixture extends RefCounted:
	var calls := 0
	func exchange(_id: String, _file: Dictionary) -> String:
		calls += 1
		return ""

func test_pc_and_archive() -> void:
	Profile.new_profile()
	var p := Player.new()
	p.safe_mode = true
	p.setup(Profile.loadout,Profile.character)
	t.add_child(p)
	p.set_physics_process(false)
	var hub := ArchiveFixture.new()
	var desk := Node3D.new()
	t.add_child(desk)
	hub.build_world.pieces.pc = desk
	var svc := Service.new()
	svc.setup(p,null,hub)
	var record := {"type":"dataset","title":"Research","trade":{"trader":"Fixture","original":false},"mb":90}
	t.check(svc.accept("case",record),"local file")
	svc.pc_id = "pc"
	Profile.bunker.instances.pc = {"def":"personal_computer","phase":"under_construction"}
	svc.sync()
	t.check(not svc.online() and svc.data.files.case.state == "recovered","unfinished PC unavailable")
	Profile.bunker.instances.pc.phase = "completed"
	desk.position.x = 20
	svc.sync()
	t.eq(svc.data.files.case.state,"recovered","no remote synchronization")
	desk.position.x = 1
	svc.scan()
	t.check(svc.online() and svc.computer(),"completed PC supplies LAN")
	svc.sync()
	t.eq(svc.data.files.case.state,"archive","manual sync")
	var exchange := ExchangeFixture.new()
	svc.providers.trader = exchange
	t.eq(svc.trade("case"),"","authorized exchange")
	svc.sync()
	t.check(svc.trade("case") != "" and exchange.calls == 1,"copy sale cannot be repeated")
	svc.narrative("observer","fixture","case","Alternate")
	t.eq(svc.data.files.case.title,"Research","narrative leaves original intact")
	svc.narrative("observer","fixture")
	t.eq(svc.data.mail.size(),1,"one-shot narrative")
	p.queue_free()
	desk.queue_free()
	Profile.new_profile()
	await t.get_tree().process_frame
