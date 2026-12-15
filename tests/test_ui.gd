extends RefCounted
## Inventory UI logic (quick moves, context actions, swaps) without a renderer.

var t

func test_world_interactions() -> void:
	Profile.new_profile()
	var p := Player.new()
	p.setup(Profile.loadout, Profile.character)
	t.add_child(p)
	p.set_physics_process(false)
	var popup = p.get_node("WorldPrompt")
	var c := LootContainer.new()
	c.grid = InvGrid.new(4, 4)
	c.locked = true
	t.add_child(c)
	c.position = p.eye_pos() + p.look_dir() * 1.6
	Interactables.add_trigger_box(c, Vector3.ONE * 0.6)
	await t.get_tree().physics_frame
	await t.get_tree().physics_frame
	p._update_interaction(0, true)
	popup._process(0.1)
	t.check(p.world_prompt and popup.visible and popup.target == c, "locked container uses world prompt")
	var anchor := p.focus_anchor
	var start: Vector3 = popup.global_position
	c.position.x += 0.1
	await t.get_tree().physics_frame
	p._update_interaction(0, true)
	popup._process(0.1)
	t.eq(anchor, p.focus_anchor, "small aim changes retain local anchor")
	t.check(is_equal_approx(popup.global_position.x - start.x, 0.1), "prompt follows moving target")
	# Start a hold explicitly, independent of the runner's input frame.
	p.hold_target = c
	p.hold_time = c.get_interact_time(p)
	Input.action_press("interact")
	p._update_interaction(0.25, true)
	popup._process(0.1)
	t.check(popup.progress > 0 and popup.progress == p.hold_fraction(), "progress uses player hold")
	Input.action_release("interact")
	p._update_interaction(0.1, true)
	popup._process(0.1)
	t.eq(popup.progress, 0.0, "release cancels progress")
	c.searched = true
	p._update_interaction(0, true)
	popup._process(0.1)
	t.check(popup.caption.contains("(empty)"), "same target refreshes after search")
	p.view.chase.global_transform = p.camera.global_transform.translated_local(Vector3(0.2, 0, 2))
	p.view.set_third_person(true)
	popup._process(0.1)
	t.check(p.view.chase.current and popup.visible, "chase camera retains the world prompt")
	p.view.set_third_person(false)
	t.get_tree().paused = true
	popup._process(0.1)
	t.get_tree().paused = false
	t.check(not popup.visible, "pause hides prompt")
	popup._process(0.1)
	p.ui_open = true
	popup._process(0.1)
	t.check(not popup.visible, "tablet hides prompt")
	p.ui_open = false
	var note := RecordNote.new()
	t.add_child(note)
	note.position = c.position
	Interactables.add_trigger_box(note, Vector3.ONE * 0.6)
	c.queue_free()
	await t.get_tree().physics_frame
	await t.get_tree().physics_frame
	p._update_interaction(0, true)
	popup._process(0.1)
	t.check(p.world_prompt and popup.visible and popup.target == note, "record replaces freed target")
	p.camera.rotate_y(PI)
	p._update_interaction(0, true)
	popup._process(0.1)
	t.check(not p.world_prompt and not popup.visible, "looking away clears popup")
	note.queue_free()
	p.queue_free()
	await t.get_tree().process_frame

func _panel(l: Loadout, other: InvGrid) -> InventoryPanel:
	var p := InventoryPanel.new()
	t.add_child(p)
	p.setup(l, "hub")
	p.set_other(other, "Stash")
	return p

func test_quick_move_and_split() -> void:
	Profile.new_profile()
	var stash := InvGrid.new(10, 10)
	stash.allow_bulky = true
	var ammo := ItemStack.create("ammo_45", 40)
	stash.add_auto(ammo)
	var p := _panel(Profile.loadout, stash)
	var stash_view: GridView = null
	for v in p._views:
		if v is GridView and v.grid == stash:
			stash_view = v
	var before := Profile.loadout.count_item("ammo_45")
	p.quick_move(ammo, stash_view)
	t.eq(Profile.loadout.count_item("ammo_45"), before + 40, "ctrl+click moves stash stack into carried grids")
	t.eq(stash.count_of("ammo_45"), 0, "stash emptied")
	var carried := Profile.loadout.find_stack(func(s): return s.id == "ammo_45")
	p._menu_stack = carried
	p._menu_view = p._views.filter(func(v): return v is GridView and v.grid.contains(carried))[0]
	var n0 := Profile.loadout.count_item("ammo_45")
	p._on_menu(InventoryPanel.M_SPLIT)
	t.eq(Profile.loadout.count_item("ammo_45"), n0, "split preserves totals")
	p.queue_free()

func test_equip_unequip_and_sell() -> void:
	Profile.new_profile()
	var stash := Profile.stash
	var vest := ItemStack.create("armor_soft")
	stash.add_auto(vest)
	var p := _panel(Profile.loadout, stash)
	p._menu_stack = vest
	p._menu_view = p._views.filter(func(v): return v is GridView and v.grid == stash)[0]
	p._on_menu(InventoryPanel.M_EQUIP)
	t.eq(Profile.loadout.slots.armor, vest, "context equip puts armor on")
	var slot_view: SlotView = p._views.filter(func(v): return v is SlotView and v.slot == "armor")[0]
	p._menu_stack = vest
	p._menu_view = slot_view
	p._on_menu(InventoryPanel.M_UNEQUIP)
	t.check(Profile.loadout.slots.armor == null and stash.contains(vest), "unequip returns armor to the stash")
	var cur := Profile.currency
	p._menu_stack = vest
	p._menu_view = p._views.filter(func(v): return v is GridView and v.grid == stash)[0]
	p._on_menu(InventoryPanel.M_SELL)
	t.eq(Profile.currency, cur + int(900 * 0.6), "sell pays 60% of value")
	t.check(not stash.contains(vest), "sold item removed")
	p.queue_free()

func test_unload_weapon() -> void:
	Profile.new_profile()
	var smg: ItemStack = Profile.loadout.slots.primary
	var rounds := smg.rounds
	var p := _panel(Profile.loadout, Profile.stash)
	p._menu_stack = smg
	p._menu_view = p._views.filter(func(v): return v is SlotView and v.slot == "primary")[0]
	var before := Profile.loadout.count_item("ammo_45") + Profile.stash.count_of("ammo_45")
	p._on_menu(InventoryPanel.M_UNLOAD)
	t.eq(smg.rounds, 0, "weapon unloaded")
	t.eq(Profile.loadout.count_item("ammo_45") + Profile.stash.count_of("ammo_45"), before + rounds, "unloaded rounds kept")
	p.queue_free()

func test_open_nested_bag() -> void:
	Profile.new_profile()
	var stash := Profile.stash
	var bag := ItemStack.create("bag_sling")
	stash.add_auto(bag)
	var p := _panel(Profile.loadout, stash)
	var bag_view: GridView = p._views.filter(func(v): return v is GridView and v.grid == stash)[0]
	p._menu_stack = bag
	p._menu_view = bag_view
	p._on_menu(InventoryPanel.M_OPEN)
	t.eq(p._views.filter(func(v): return v is GridView and v.grid == bag.contents).size(), 1, "opening the bag shows its contents grid")
	bag_view = p._views.filter(func(v): return v is GridView and v.grid == stash)[0]
	p._menu_stack = bag
	p._menu_view = bag_view
	p._on_menu(InventoryPanel.M_OPEN)
	t.eq(p._views.filter(func(v): return v is GridView and v.grid == bag.contents).size(), 0, "opening it again hides the contents grid")
	p.queue_free()

func _dialogs(n: Node) -> Array:
	return n.get_children().filter(func(c): return c is AcceptDialog and not c.is_queued_for_deletion())

func test_hub_announces_a_refund_once() -> void:
	Profile.new_profile()
	Profile.flags["retired_refund"] = {"refund": 3400, "items": {"M4A1 Carbine": 1}}
	var hub: Control = load("res://scripts/ui/hub.gd").new()
	t.add_child(hub)
	var d := _dialogs(hub)
	t.eq(d.size(), 1, "one notice")
	if not d.is_empty():
		t.check("M4A1 Carbine" in d[0].dialog_text and UITheme.money(3400) in d[0].dialog_text, "it names the item and the refund (%s)" % d[0].dialog_text)
	hub.free()
	t.check(not Profile.flags.has("retired_refund"), "and it is marked as seen")
	hub = load("res://scripts/ui/hub.gd").new()
	t.add_child(hub)
	t.eq(_dialogs(hub).size(), 0, "no second notice")
	hub.free()
	Profile.new_profile()
