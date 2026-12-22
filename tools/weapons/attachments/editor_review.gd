extends RefCounted
## Exercise real item consumers with a disposable profile, rendered test runner
## and LH_COMP_CAPTURE pointing to an existing directory outside the project.
var t
var dir: String
var ledger: FileAccess

## Only the player and equipment controls are needed. Avoid loading entire
## bunker geometry when auditing the tablet and real storefront controls.
class StationFixture extends Node3D:
	var player := Player.new()
	var inventory_ui := preload("res://scripts/ui/inventory_screen.gd").new()
	var build_mode
	var build_world := {"pieces":{}}

	func _ready() -> void:
		player.safe_mode = true
		player.setup(Profile.loadout,Profile.character)
		add_child(player)
		player.set_physics_process(false)
		inventory_ui.mode = "hub"
		add_child(inventory_ui)

func capture(runner, output: String) -> void:
	t = runner
	dir = output
	ledger = FileAccess.open(dir.path_join("inventory.csv"),FileAccess.WRITE)
	ledger.store_csv_line(["file","item","finish","column","row","rotated","resource"])
	Profile.new_profile()
	Profile.decay = DeCay.eco.start(421)
	var hub := StationFixture.new()
	t.add_child(hub)
	await t.get_tree().create_timer(1).timeout
	Profile.bunker.instances["probe"] = {"def":"personal_computer","phase":"completed","container":"","upgrade":{}}
	var tablet = hub.inventory_ui
	t.check(tablet.open("Inventory"),"FIELD OS inventory opens")
	await t.get_tree().create_timer(1).timeout
	var screen := tablet.device.screen as SubViewport
	var pages := [_empty_grid()]
	var variants := 0
	var base := 0
	for id in ItemDB.items:
		var definition := ItemDB.get_def(id)
		if not definition.has("part"):
			continue
		base += 1
		for finish in [""] + definition.part.get("finishes",[]):
			var item := ItemStack.create(id)
			item.finish = finish
			var grid: InvGrid = pages.back()
			if not grid.add_auto(item):
				grid = _empty_grid()
				pages.append(grid)
				t.check(grid.add_auto(item),"place "+id)
			variants += 1
	print("INVENTORY ",base," IDs / ",variants," appearances / ",pages.size()," grids")
	for i in pages.size():
		var grid: InvGrid = pages[i]
		var file := "inventory_%02d.jpg" % (i+1)
		Profile.stash = grid
		tablet.panel.set_other(grid,"Stash")
		tablet.panel.set_hover(grid.entries.front().stack)
		for entry in grid.entries:
			var stack: ItemStack = entry.stack
			var key := stack.id + ("__"+stack.finish if stack.finish else "")
			var tex := ItemIcons.for_stack(stack)
			t.check(tex != null and tex.resource_path.ends_with("/large/"+key+".png"),"icon mapping "+key)
			t.check(ItemIcons.for_stack(stack,entry.rot) != null,"runtime texture "+key)
			ledger.store_csv_line([file,stack.id,stack.finish,str(entry.pos.x),str(entry.pos.y),str(entry.rot),tex.resource_path if tex else "MISSING"])
		await _photo(screen,file)
		if i == 0:
			await _photo(t.get_viewport(),"tablet.jpg")
	ledger.close()
	var anchor := Node3D.new()
	hub.add_child(anchor)
	anchor.global_position = hub.player.global_position
	var loot := InvGrid.new(6,5)
	for id in ["part_slr_flash_hider","part_vfg_freeman","part_m249_para_magnifier","part_ak_zenit_rp5","part_holo_compact","part_stock_m4"]:
		var part := ItemStack.create(id)
		part.found_in_raid = true
		loot.add_auto(part)
	tablet.open_grid(loot,"Equipment case",anchor)
	t.check(tablet.panel.other_grid == loot,"container opens")
	tablet.panel.set_hover(loot.entries.front().stack)
	await _photo(screen,"container.jpg")
	tablet.release_target()
	tablet.shell.activate("deCay")
	await t.get_tree().create_timer(.45).timeout
	tablet.shell.page.choose("class_index",ItemDB.CATEGORY_LABEL.keys().find("part")+1)
	await t.get_tree().create_timer(.4).timeout
	var grid = tablet.shell.page.find_child("Listings",true,false)
	t.check(grid != null and grid.get_child_count() > 0,"deCay has part listings")
	if grid and grid.get_child_count() > 0:
		for row in grid.get_children():
			t.eq(ItemDB.category(row.lot.s.id),"part","deCay category")
		await _photo(screen,"decay.jpg")
		tablet.shell.page.choose("lot",grid.get_child(0).lot.key)
		await _photo(screen,"listing.jpg")
	tablet.abort()
	hub.queue_free()
	await t.get_tree().process_frame
	Profile.new_profile()
	Profile.stash = loot
	var shop = load("res://scripts/ui/hub.gd").new()
	shop.active_shop = "Gunsmith"
	t.add_child(shop)
	shop.tabs.current_tab = 1
	await _photo(t.get_viewport(),"trader.jpg")
	shop.free()
	Profile.delete_save()

func _empty_grid() -> InvGrid:
	return InvGrid.new(7,10)

func _photo(view: Viewport, name: String) -> void:
	for i in 8:
		await RenderingServer.frame_post_draw
	var image := view.get_texture().get_image()
	t.eq(image.save_jpg(dir.path_join(name),.95),OK,"capture "+name)
