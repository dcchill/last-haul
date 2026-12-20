extends RefCounted
## The UI kit: theme, bitmap font, baked item previews, heart monitor and map rules.

var t

func test_item_previews() -> void:
	t.check(ItemDB.items.size() > 50, "items loaded")
	for id in ItemDB.items:
		var s := ItemIcons.small(id)
		var l := ItemIcons.large(id)
		t.check(s != null and l != null, "%s has both previews" % id)
		if s == null or l == null:
			continue
		var want := ItemIcons.grid_size(id)
		t.eq(Vector2i(s.get_size()), want, "%s preview fits its footprint" % id)
		t.eq(Vector2i(l.get_size()), Vector2i(96, 96), "%s examine preview size" % id)
		t.eq(Vector2i(ItemIcons.small(id, true).get_size()), Vector2i(want.y, want.x), "%s rotated preview" % id)
		t.check(s.get_image().get_used_rect().has_area(), "%s preview is not empty" % id)

func test_theme() -> void:
	var th := UITheme.theme()
	t.check(th != null, "theme builds")
	for v in ["WindowPanel", "MonitorPanel", "DocumentPanel", "MapRoom", "MapRoomUnknown", "MapRoomCurrent"]:
		t.check(th.has_stylebox("panel", v), "theme has %s" % v)
	for m in ["you", "door", "door_locked"]:
		t.check(UITheme.mark(m) != null, "map mark %s" % m)
	t.eq(UITheme.snap_size(13), UITheme.BODY, "small text snaps to the body size")
	t.eq(UITheme.snap_size(40), UITheme.HEADLINE, "titles snap to the headline size")

## Anything non-ASCII written in a UI script or the item data must be in the font.
func test_font_covers_ui_text() -> void:
	var files := ["res://data/items.json", "res://scripts/raid/raid.gd"]
	for f in DirAccess.get_files_at("res://scripts/ui"):
		if f.ends_with(".gd"):
			files.append("res://scripts/ui/" + f)
	var missing := {}
	for path in files:
		for line in FileAccess.get_file_as_string(path).split("\n"):
			if line.strip_edges().begins_with("#"):
				continue
			for i in line.length():
				var ch := line.unicode_at(i)
				if ch > 126 and not UITheme.font().has_char(ch):
					missing[char(ch)] = path
	t.eq(missing, {}, "font covers every character the UI uses")

func test_heart_monitor() -> void:
	t.eq(EcgMonitor.state_for(100, false, false, false), "fine", "healthy")
	t.eq(EcgMonitor.state_for(70, false, false, false), "fine", "at the caution line")
	t.eq(EcgMonitor.state_for(69, false, false, false), "caution", "hurt")
	t.eq(EcgMonitor.state_for(100, false, true, false), "caution", "injured limb")
	t.eq(EcgMonitor.state_for(100, false, false, true), "poison", "critical HELIX")
	t.eq(EcgMonitor.state_for(100, true, false, true), "danger", "bleeding comes first")
	t.eq(EcgMonitor.state_for(34, false, false, false), "danger", "near death")

func test_map_rules() -> void:
	var z := Zone.new()
	z.map_data = {"buildings": [{"name": "A", "rect": Rect2(0, 0, 10, 10)}, {"name": "Wall", "rect": Rect2(0, 20, 50, 0.4)}]}
	t.eq(z.map_state(0), "MapRoomUnknown", "unseen at first")
	z.update_visited(Vector3(5, 1, 5))
	t.eq(z.map_state(0), "MapRoomCurrent", "inside")
	z.update_visited(Vector3(30, 1, 20.2))
	t.eq(z.map_state(0), "MapRoom", "visited after leaving")
	t.eq(z.current_building, -1, "a wall line is not a building")
	z.free()
	t.check(not MapScreen.exit_known("breach", {}), "undiscovered breach stays hidden")
	t.check(not MapScreen.exit_known("drain", {"breach_known": true}), "undiscovered drain stays hidden")
	t.check(MapScreen.exit_known("drain", {"drain_known": true}), "discovered drain shows")
	t.check(MapScreen.exit_known("north", {}), "standard exits show")

func _action(node: Node, action: String) -> void:
	var e := InputEventAction.new()
	e.action = action
	e.pressed = true
	node._input(e)

## Map and inventory hand the controls over and give them back, by every key.
func test_screens_release_the_player() -> void:
	Profile.new_profile()
	var main: Node = load("res://scripts/core/main.gd").new()
	t.add_child(main)
	await t.get_tree().process_frame
	main.show_screen("hub", {"tab": "operations"})
	await t.get_tree().process_frame
	main.current.services._deploy()
	var start := Time.get_ticks_msec()
	while Time.get_ticks_msec() - start < maxi(60000, OS.get_environment("LH_RAID_LOAD_TIMEOUT_MS").to_int()) and not (main.current is Raid and main.current.started):
		await t.get_tree().process_frame
	var r: Raid = main.current
	r.clear_infected()
	# The staged raid finishes audio and world setup on the next process
	# frame. Exercise the screen during play, clear queued loads before teardown.
	await t.get_tree().process_frame
	await t.get_tree().physics_frame
	var tablet = r.inventory_ui
	for close in ["map", "pause", "inventory"]:
		_action(tablet, "map")
		tablet._process(0.7)
		t.check(r.hud.map_open and r.hud.map_screen.visible and r.player.ui_open, "M opens map on tablet")
		if close == "inventory":
			_action(tablet, "inventory")
			t.check(tablet.is_open and not r.hud.map_open and r.player.ui_open, "Tab switches applications")
			_action(tablet, "map")
			t.check(r.hud.map_open and not tablet.panel.visible, "M hides inventory")
			_action(tablet, "pause")
		else:
			_action(tablet, close)
		tablet._process(0.5)
		t.check(not r.hud.map_open and not r.hud.map_screen.visible and not tablet.is_open and not r.player.ui_open, "%s returns control" % close)
		t.check(not t.get_tree().paused, "closing with %s does not pause" % close)
	await t.get_tree().physics_frame
	main.queue_free()
	await t.get_tree().process_frame

## Drag, rotate and drop through the panel's own input handling.
func test_drag_rotate_drop_and_menu() -> void:
	Profile.new_profile()
	var grid := InvGrid.new(10, 10)
	grid.allow_bulky = true
	var p := InventoryPanel.new()
	t.add_child(p)
	p.setup(Profile.loadout, "hub")
	p.set_other(grid, "Stash")
	var gun := ItemStack.create("smg_hornet")
	grid.add_auto(gun)
	p.rebuild()
	for i in 4:
		await t.get_tree().process_frame
	var view: GridView = p._views.filter(func(v): return v is GridView and v.grid == grid)[0]
	var e: Dictionary = grid.entries.filter(func(x): return x.stack == gun)[0]
	var rot0: bool = e.rot
	p.begin_drag_grid(e, view, Vector2(10, 10), false)
	t.check(p.dragging(), "drag starts")
	var key := InputEventKey.new()
	key.physical_keycode = KEY_R
	key.pressed = true
	p._input(key)
	var target := Vector2i(4, 4)
	p._drop(view.get_global_rect().position + Vector2(target) * GridView.CELL + Vector2(20, 40))
	t.check(not p.dragging(), "drop ends the drag")
	t.eq(grid.count_of(gun.id), 1, "the item is still there, once")
	var after: Array = grid.entries.filter(func(x): return x.stack == gun)
	t.check(after.size() == 1 and after[0].rot != rot0, "R turned the item")
	p.open_context(gun, view, Vector2(100, 100))
	t.check(p._menu.item_count > 1 and p._menu_stack == gun, "right click lists commands")
	p._menu.hide()
	p.queue_free()
	await t.get_tree().process_frame
