class_name InventoryPanel
extends Control
## Inventory management: equipment slots, carried grids and one "other side"
## (container, stash or ground). Owns drag state and all move rules.

signal item_used(stack)

var loadout: Loadout
var mode := "raid"           # "raid" | "hub"
var other_grid: InvGrid = null
var other_title := ""
var player: Player = null
var hover_stack: ItemStack = null
var pinned: ItemStack = null
var drag := {}

var _left: VBoxContainer
var _mid: VBoxContainer
var _right: VBoxContainer
var _detail: Label
var _summary: Label
var _overlay: Control
var _menu: PopupMenu
var _menu_stack: ItemStack
var _menu_view: Control
var _views: Array = []

func _init() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = UITheme.theme()

func setup(l: Loadout, mode_: String) -> void:
	loadout = l
	mode = mode_
	if not loadout.changed.is_connected(_refresh_soon):
		loadout.changed.connect(_refresh_soon)
	rebuild()

func set_other(g: InvGrid, title: String) -> void:
	other_grid = g
	other_title = title
	rebuild()

var _refresh_pending := false
func _refresh_soon() -> void:
	if not _refresh_pending:
		_refresh_pending = true
		call_deferred("_do_refresh")

func _do_refresh() -> void:
	_refresh_pending = false
	if not is_inside_tree():
		return
	# Grid sets can change when a rig/backpack is equipped; rebuild when they do.
	var want := loadout.carried_grids().size()
	if want != _mid_grid_count:
		rebuild()
	else:
		for v in _views:
			if is_instance_valid(v):
				v.queue_redraw()
	_update_summary()

var _mid_grid_count := -1

func rebuild() -> void:
	for c in get_children():
		if c != _menu:
			c.queue_free()
	_views.clear()
	var root := HBoxContainer.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.offset_left = 24
	root.offset_top = 20
	root.offset_right = -24
	root.offset_bottom = -104
	root.add_theme_constant_override("separation", 22)
	add_child(root)
	# Left: equipment
	var left_scroll := ScrollContainer.new()
	left_scroll.custom_minimum_size = Vector2(GridView.CELL * 5 + 30, 0)
	left_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root.add_child(left_scroll)
	_left = VBoxContainer.new()
	_left.add_theme_constant_override("separation", 6)
	left_scroll.add_child(_left)
	_left.add_child(UITheme.label("EQUIPMENT", 14, UITheme.ACCENT))
	var sizes := {"primary": Vector2(5, 2), "secondary": Vector2(3, 1), "armor": Vector2(3, 1.5), "rig": Vector2(3, 1.5), "backpack": Vector2(3, 1.5), "hands": Vector2(3, 1.5), "head": Vector2(3, 1), "base": Vector2(3, 1), "outer": Vector2(3, 1), "gloves": Vector2(3, 1)}
	for s in ["primary", "secondary", "armor", "rig", "backpack", "hands", "head", "base", "outer", "gloves"]:
		var sv := SlotView.new()
		sv.setup(s, loadout, self, sizes[s])
		_left.add_child(sv)
		_views.append(sv)
	_summary = UITheme.label("", 13, UITheme.DIM)
	_left.add_child(_summary)
	# Middle: carried grids
	var mid_scroll := ScrollContainer.new()
	mid_scroll.custom_minimum_size = Vector2(GridView.CELL * 6 + 24, 0)
	mid_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mid_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root.add_child(mid_scroll)
	_mid = VBoxContainer.new()
	_mid.add_theme_constant_override("separation", 6)
	mid_scroll.add_child(_mid)
	_mid.add_child(UITheme.label("CARRIED", 14, UITheme.ACCENT))
	var names := ["Pockets", "Chest Rig", "Backpack"]
	var grids := loadout.carried_grids()
	_mid_grid_count = grids.size()
	for g in grids:
		var title := loadout.grid_title(g)
		_mid.add_child(UITheme.label(title, 12, UITheme.DIM))
		var gv := GridView.new()
		gv.setup(g, self, title)
		_mid.add_child(gv)
		_views.append(gv)
	# Right: other side
	var right_scroll := ScrollContainer.new()
	right_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(right_scroll)
	_right = VBoxContainer.new()
	right_scroll.add_child(_right)
	if other_grid != null:
		var hdr := HBoxContainer.new()
		hdr.add_child(UITheme.label(other_title.to_upper(), 14, UITheme.ACCENT))
		_right.add_child(hdr)
		if mode == "raid":
			var take := UITheme.button("Take all", _take_all)
			hdr.add_child(take)
		var gv2 := GridView.new()
		gv2.setup(other_grid, self, other_title)
		_right.add_child(gv2)
		_views.append(gv2)
		if other_grid.is_empty() and mode == "raid":
			_right.add_child(UITheme.label("Nothing left here.", 13, UITheme.DIM))
	elif mode == "raid":
		_right.add_child(UITheme.label("GROUND", 14, UITheme.ACCENT))
		var l := UITheme.label("Drag items out here to leave them on the ground.\nDropping makes a little noise.", 13, UITheme.DIM)
		_right.add_child(l)
	# Bottom: detail
	var bottom := PanelContainer.new()
	bottom.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	bottom.offset_top = -96
	bottom.offset_left = 24
	bottom.offset_right = -24
	bottom.offset_bottom = -10
	add_child(bottom)
	_detail = UITheme.label("Hover an item for details. Drag to move, R rotates, Shift+drag splits, Ctrl+click moves to the other side, right-click for options.", 13, UITheme.DIM)
	_detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	bottom.add_child(_detail)
	_overlay = Control.new()
	_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.draw.connect(_draw_overlay)
	add_child(_overlay)
	if _menu == null:
		_menu = PopupMenu.new()
		_menu.id_pressed.connect(_on_menu)
		add_child(_menu)
	_update_summary()

func _update_summary() -> void:
	if _summary == null or not is_instance_valid(_summary):
		return
	var w := loadout.total_weight()
	var comfort := Player.CARRY_COMFORT
	var limit := Player.CARRY_LIMIT
	if Game.raid != null and Game.raid.player != null:
		comfort = Game.raid.player.carry_comfort()
		limit = Game.raid.player.carry_limit()
	var txt := "Load %.1f kg / %d comfortable · %d limit\nCarried value %s" % [w, int(comfort), int(limit), UITheme.money(loadout.total_value())]
	_summary.text = txt
	_summary.add_theme_color_override("font_color", UITheme.DANGER if w > limit else (UITheme.WARN if w > comfort else UITheme.DIM))

func set_hover(s: ItemStack) -> void:
	if s != hover_stack:
		hover_stack = s
		for v in _views:
			if is_instance_valid(v):
				v.queue_redraw()
	var show := pinned if pinned else s
	if show and _detail:
		_detail.text = "%s\n%s" % [ItemDB.display_name(show.id).to_upper(), ItemDraw.describe(show)]
		_detail.add_theme_color_override("font_color", UITheme.TEXT)

# ------------------------------------------------------------------ dragging

func dragging() -> bool:
	return not drag.is_empty()

func begin_drag_grid(e: Dictionary, view: GridView, grab: Vector2, split: bool) -> void:
	var s: ItemStack = e.stack
	if split and s.count > 1:
		var part := s.split(int(s.count / 2))
		view.grid.changed.emit()
		drag = {"stack": part, "from": "split", "grid": view.grid, "split_src": s, "grab": Vector2(GridView.CELL, GridView.CELL) * 0.5, "rot": e.rot}
	else:
		view.grid.remove(s)
		drag = {"stack": s, "from": "grid", "grid": view.grid, "pos": e.pos, "orig_rot": e.rot, "rot": e.rot, "grab": grab}
	Sfx.ui("ui_click", -12.0)
	_redraw_all()

func begin_drag_slot(view: SlotView, grab: Vector2) -> void:
	var s := loadout.get_slot(view.slot)
	if s == null:
		return
	if view.slot in ["primary", "secondary"] and player != null and player.weapons.slot == view.slot and player.weapons.state == "reloading":
		return
	drag = {"stack": s, "from": "slot", "slot": view.slot, "rot": false, "grab": Vector2(minf(grab.x, GridView.CELL * 0.5), minf(grab.y, GridView.CELL * 0.5))}
	loadout.unequip(view.slot)
	_redraw_all()

func _input(event: InputEvent) -> void:
	if not visible or not is_visible_in_tree():
		return
	if dragging():
		if event is InputEventMouseMotion:
			_redraw_all()
		elif event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_R:
			drag.rot = not drag.rot
			_redraw_all()
			get_viewport().set_input_as_handled()
		elif event is InputEventMouseButton and not event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			_drop(get_global_mouse_position())
			get_viewport().set_input_as_handled()

func _view_under(gpos: Vector2) -> Control:
	for v in _views:
		if is_instance_valid(v) and v.is_visible_in_tree() and v.get_global_rect().has_point(gpos):
			return v
	return null

func _drop(gpos: Vector2) -> void:
	var s: ItemStack = drag.stack
	var v := _view_under(gpos)
	var done := false
	if v is GridView:
		var gv: GridView = v
		var local := gpos - gv.global_position
		var target := gv.grid.entry_at(gv.cell_at(local))
		if not target.is_empty() and target.stack.id == s.id and target.stack.max_stack() > 1 and target.stack != s:
			target.stack.merge_from(s)
			gv.grid.changed.emit()
			done = s.count <= 0
		if not done:
			var origin := gv.cell_at(local - drag.grab + Vector2(GridView.CELL, GridView.CELL) * 0.5)
			done = gv.grid.place(s, origin, drag.rot)
	elif v is SlotView:
		var sv: SlotView = v
		if loadout.slot_accepts(sv.slot, s):
			var old := loadout.get_slot(sv.slot)
			if old == null:
				done = loadout.equip(sv.slot, s)
			elif old != s:
				loadout.unequip(sv.slot)
				if loadout.equip(sv.slot, s):
					done = true
					if not _restore_to_source(old):
						if not loadout.add_auto(old) and not (other_grid and other_grid.add_auto(old)):
							_ground(old)
	elif mode == "raid" and v == null and other_grid == null and _right and gpos.x >= _right.get_global_rect().position.x:
		_ground(s)
		done = true
	if not done:
		if s.count > 0:
			_restore_to_source(s)
		Sfx.ui("ui_error", -14.0)
	else:
		Sfx.ui("ui_place", -10.0)
	drag = {}
	loadout.changed.emit()
	_redraw_all()

func _restore_to_source(s: ItemStack) -> bool:
	match drag.get("from", ""):
		"grid":
			var g: InvGrid = drag.grid
			if g.place(s, drag.pos, drag.orig_rot) or g.add_auto(s):
				return true
		"split":
			drag.split_src.merge_from(s)
			drag.grid.changed.emit()
			if s.count <= 0:
				return true
			return drag.grid.add_auto(s)
		"slot":
			if loadout.equip(drag.slot, s):
				return true
	if loadout.add_auto(s):
		return true
	if other_grid and other_grid.add_auto(s):
		return true
	_ground(s)
	return true

func _ground(s: ItemStack) -> void:
	if mode == "raid" and Game.raid and player:
		var pos := player.global_position + player.global_transform.basis * Vector3(randf_range(-0.3, 0.3), 0.3, -0.8)
		Game.raid.spawn_loose_item(s, pos)
		Stimuli.emit(player.global_position, 4.0, "interaction", player)
	elif other_grid:
		other_grid.add_auto(s)

func _redraw_all() -> void:
	for v in _views:
		if is_instance_valid(v):
			v.queue_redraw()
	if _overlay:
		_overlay.queue_redraw()

func _draw_overlay() -> void:
	if not dragging():
		return
	var s: ItemStack = drag.stack
	var fp := Vector2(s.footprint(drag.rot)) * GridView.CELL
	var pos: Vector2 = _overlay.get_local_mouse_position() - drag.grab
	_overlay.draw_set_transform(Vector2.ZERO)
	var r := Rect2(pos, fp)
	_overlay.draw_rect(r.grow(2), Color(0, 0, 0, 0.4))
	ItemDraw.draw_item(_overlay, s, r, drag.rot, true)

# ------------------------------------------------------------------ quick actions

func _side_of(view: Control) -> String:
	if view is SlotView:
		return "slot"
	if view is GridView and view.grid == other_grid:
		return "other"
	return "carried"

func quick_move(s: ItemStack, view: Control) -> void:
	var side := _side_of(view)
	var ok := false
	if side == "other":
		other_grid.remove(s)
		ok = loadout.add_auto(s)
		if not ok:
			other_grid.add_auto(s)
		elif mode == "raid" and Game.raid:
			Game.raid.on_item_picked(s)
	else:
		if other_grid == null:
			if mode == "raid" and side == "carried":
				loadout.remove_stack(s)
				_ground(s)
				ok = true
		else:
			if side == "slot":
				var slot_name: String = view.slot
				loadout.unequip(slot_name)
				ok = other_grid.add_auto(s)
				if not ok:
					loadout.equip(slot_name, s)
			else:
				loadout.remove_stack(s)
				ok = other_grid.add_auto(s)
				if not ok:
					loadout.add_auto(s)
	Sfx.ui("ui_place" if ok else "ui_error", -10.0)
	loadout.changed.emit()
	_redraw_all()

func _take_all() -> void:
	if other_grid == null:
		return
	var left := 0
	for s in other_grid.stacks():
		other_grid.remove(s)
		if loadout.add_auto(s):
			if Game.raid:
				Game.raid.on_item_picked(s)
		else:
			other_grid.add_auto(s)
			left += 1
	if left > 0 and Game.raid:
		Game.raid.notify("No room for %d item(s)" % left, "warn")
	loadout.changed.emit()
	_redraw_all()

# ------------------------------------------------------------------ context menu

enum { M_INSPECT, M_USE, M_SPLIT, M_EQUIP, M_UNEQUIP, M_UNLOAD, M_DROP, M_SELL }

func open_context(s: ItemStack, view: Control, gpos: Vector2) -> void:
	_menu_stack = s
	_menu_view = view
	_menu.clear()
	var d := s.def()
	_menu.add_item("Inspect", M_INSPECT)
	if d.has("medical") or d.has("treatment") or d.has("consumable") or d.has("maintenance"):
		_menu.add_item("Use", M_USE)
	if s.max_stack() > 1 and s.count > 1:
		_menu.add_item("Split in half", M_SPLIT)
	if view is SlotView:
		_menu.add_item("Unequip", M_UNEQUIP)
	elif d.has("weapon") or d.get("category") in ["armor", "rig", "backpack", "clothing"]:
		_menu.add_item("Equip", M_EQUIP)
	if d.has("weapon") and s.rounds > 0:
		_menu.add_item("Unload rounds", M_UNLOAD)
	if mode == "raid":
		_menu.add_item("Drop on ground", M_DROP)
	else:
		_menu.add_item("Sell for %s" % UITheme.money(int(s.total_value() * 0.6)), M_SELL)
	_menu.position = Vector2i(gpos)
	_menu.reset_size()
	_menu.popup()

func _on_menu(id: int) -> void:
	var s := _menu_stack
	if s == null:
		return
	match id:
		M_INSPECT:
			pinned = s if pinned != s else null
			set_hover(s)
		M_USE:
			if mode == "raid" and player:
				player.condition.start_use(s)
			else:
				item_used.emit(s)
		M_SPLIT:
			var part := s.split(int(s.count / 2))
			if part:
				var g: InvGrid = _menu_view.grid if _menu_view is GridView else null
				if g == null or not g.add_auto(part):
					if not loadout.add_auto(part):
						s.merge_from(part)
		M_EQUIP:
			for slot in Loadout.SLOTS:
				if loadout.slots[slot] == null and loadout.slot_accepts(slot, s):
					if slot == "primary" and s.def().has("weapon") and s.def().weapon.slot == "secondary" and loadout.slots.secondary == null:
						continue
					_detach(s)
					loadout.equip(slot, s)
					break
		M_UNEQUIP:
			var slot_name: String = _menu_view.slot
			loadout.unequip(slot_name)
			var stored := false
			if mode == "hub" and other_grid:
				stored = other_grid.add_auto(s)
			if not stored:
				for g in loadout.carried_grids():
					if g.add_auto(s):
						stored = true
						break
			if not stored and other_grid:
				stored = other_grid.add_auto(s)
			if not stored:
				loadout.equip(slot_name, s)
				if Game.raid:
					Game.raid.notify("No room to unequip", "warn")
		M_UNLOAD:
			var back := ItemStack.create(s.ammo_type, s.rounds)
			s.rounds = 0
			if not loadout.add_auto(back) and not (other_grid and other_grid.add_auto(back)):
				_ground(back)
		M_DROP:
			_detach(s)
			_ground(s)
		M_SELL:
			_detach(s)
			Profile.earn(int(s.total_value() * 0.6))
			Sfx.ui("ui_buy")
	loadout.changed.emit()
	if other_grid:
		other_grid.changed.emit()
	_redraw_all()

func _detach(s: ItemStack) -> void:
	if not loadout.remove_stack(s) and other_grid:
		other_grid.remove(s)
