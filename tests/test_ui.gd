extends RefCounted
## Inventory UI logic (quick moves, context actions, swaps) without a renderer.

var t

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
