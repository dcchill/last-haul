class_name InventoryPanel
extends Control
## Inventory management: equipment slots, carried grids and one "other side"
## (container, stash or ground). Owns drag state and all move rules.

signal wardrobe_requested(slot: String)
signal market_requested(stack)
signal item_used(stack)
signal notice(text: String)

var loadout: Loadout
var allow_selling := true
var mode := "raid"           # "raid" | "hub"
var other_grid: InvGrid = null
var other_title := ""
var player: Player = null
var field_os := false
var spatial := false
var spatial_gear := false
var spatial_budget := 672
var valid_target: Callable
var hover_stack: ItemStack = null
var drag := {}
var _pending_click := {}
const DRAG_THRESHOLD := 7.0

var _left: VBoxContainer
var _mid: VBoxContainer
var _right: VBoxContainer
const Flow := preload("res://scripts/ui/workflow.gd")
var query := ""
var _found: Label
var _advanced := false
var _specs: Button
var _detail: Label
var _detail_name: Label
var _model_view
var _preview: Control
var _state: Label
var _health: Label
var _summary: Label
## Weight readout for a weight-limited other grid, such as a vehicle's cargo.
var _limit: Label
var _overlay: Control
var _menu: PopupMenu
var _menu_stack: ItemStack
var _menu_view: Control
var _views: Array = []
## Nested storage grids still belong to the external side for transfers.
var _inner_grids: Array = []
## ItemStacks whose contents the player has opened for display.
var _opened: Array = []
# A null selection means the original page for that column.
var _active := {"carried": null, "other": null}
var _pages := {}
var _offsets := {}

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
	if other_grid != g:
		_active.other = null
		if other_grid and other_grid.changed.is_connected(_refresh_soon):
			other_grid.changed.disconnect(_refresh_soon)
		if g and not g.changed.is_connected(_refresh_soon):
			g.changed.connect(_refresh_soon)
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
	# While dragging, the open bags must stay put: only repaint.
	if dragging():
		for v in _views:
			if is_instance_valid(v):
				v.queue_redraw()
		_update_summary()
		return
	# Rebuild when the displayed grids or their column changed (opened/moved/removed
	# bags), even when the number of carried grids is unchanged.
	var want := {}
	for entry in _display_model():
		want[entry.grid] = entry.side
	var have := {}
	for v in _views:
		if v is GridView and is_instance_valid(v):
			have[v.grid] = _side_of(v)
	var same := want.size() == have.size()
	if same:
		for k in want:
			if not have.has(k) or have[k] != want[k]:
				same = false
				break
	if not same:
		rebuild()
	else:
		for v in _views:
			if is_instance_valid(v):
				v.queue_redraw()
	_update_summary()
	if query != "":
		filter_items(query)

const HINT := "Shift or Ctrl + click\nMove stack or equip\nCtrl + Shift + click\nMove matching stacks\n\nDrag to move, R to rotate\nShift + drag to split in half\nCtrl + drag to move one\nRight-click for commands"
## Window holding one scrolling column.
func _column(parent: Control, title: String, width: float, side := "", model := []) -> VBoxContainer:
	var win := UITheme.section(parent, title, Vector2(width, 0))
	var p := win.get_parent() as Control
	var heading:Label = win.get_node("Title")
	heading.add_theme_font_size_override("font_size",26)
	heading.tooltip_text=title
	heading.mouse_filter=MOUSE_FILTER_PASS
	if side == "":
		return _scroll_page(win)
	var bags := model.filter(func(e): return e.side == side and e.stack != null)
	if bags.is_empty():
		_active[side] = null
		_pages[side] = _scroll_page(win)
		return _pages[side]
	var tabs := TabContainer.new()
	tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	tabs.clip_tabs = true
	tabs.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	win.add_child(tabs)
	_pages[side] = _scroll_page(tabs)
	tabs.set_tab_title(0, "Carried" if side == "carried" else "Storage")
	var selected := 0
	for entry in bags:
		var page := _scroll_page(tabs)
		_pages[entry.grid] = page
		var index := tabs.get_tab_count() - 1
		tabs.set_tab_title(index, entry.stack.def().get("short", entry.title) if entry.grid == entry.stack.contents else "Pouch")
		tabs.set_tab_tooltip(index, entry.title)
		tabs.set_tab_metadata(index, entry.grid)
		if entry.grid == _active[side]:
			selected = index
		page.add_child(UITheme.button("Close", _close_tab.bind(entry.stack, side)))
	tabs.current_tab = selected
	_active[side] = tabs.get_tab_metadata(selected)
	tabs.tab_changed.connect(func(index: int):
		if not is_instance_valid(_pages.get(side)) or _pages[side].get_parent().get_parent() != tabs:
			return
		_active[side] = tabs.get_tab_metadata(index)
		set_hover(null))
	return _pages[side]

func _scroll_page(win: Control) -> VBoxContainer:
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	win.add_child(sc)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 4)
	sc.add_child(v)
	return v

func _model_add(out: Array, shown: Dictionary, g: InvGrid, title: String, side: String, stack: ItemStack) -> void:
	if g == null or shown.has(g):
		return
	shown[g] = true
	out.append({"grid": g, "title": title, "side": side, "stack": stack})

## Ordered list of every grid to display as {grid, title, side, stack}. The stack is
## the opened bag that owns the grid, or null for grids shown automatically. Shared by
## rebuild() and _do_refresh() so they cannot disagree about what is on screen.
func _display_model() -> Array:
	var out := []
	var shown := {}
	for g in loadout.carried_grids():
		_model_add(out, shown, g, loadout.grid_title(g), "carried", null)
	if other_grid != null:
		_model_add(out, shown, other_grid, other_title, "other", null)
	# Opened bags, to any depth, inherit the side of the grid that contains them.
	var i := 0
	while i < out.size():
		var g: InvGrid = out[i].grid
		var side: String = out[i].side
		for e in g.entries:
			if e.stack in _opened:
				for child in e.stack.storage_grids():
					var title := ItemDB.display_name(e.stack.id) + (" contents" if child == e.stack.contents else " · pouch")
					_model_add(out, shown, child, title, side, e.stack)
		i += 1
	return out

func rebuild() -> void:
	_pending_click.clear()
	for key in _pages:
		var sc := _pages[key].get_parent() as ScrollContainer
		if sc.visible:
			_offsets[key] = Vector2i(sc.scroll_horizontal, sc.scroll_vertical)
	_pages.clear()
	for c in get_children():
		if c != _menu and c != mod_panel:
			c.queue_free()
	_views.clear()
	_inner_grids.clear()
	var root := HBoxContainer.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var edge := 0.0 if field_os else 4.0
	root.offset_left = edge
	root.offset_top = edge
	root.offset_right = -edge
	root.offset_bottom = -edge
	root.add_theme_constant_override("separation", 8)
	add_child(root)
	# Condition and equipment
	var left := VBoxContainer.new()
	left.add_theme_constant_override("separation", 8)
	root.add_child(left)
	left.visible = not spatial or spatial_gear
	var cond := UITheme.section(left, "Condition", Vector2(296, 0))
	cond.get_node("Title").hide()
	var row := HBoxContainer.new()
	cond.add_child(row)
	_state = UITheme.label("",18)
	_state.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(_state)
	_health = UITheme.label("",18,UITheme.DIM)
	row.add_child(_health)
	_summary = UITheme.label("",18 if field_os else 16,UITheme.DIM)
	cond.add_child(_summary)
	_left = _column(left, "Equipment", 296)
	(_left.get_parent().get_parent().get_parent() as Control).size_flags_vertical = Control.SIZE_EXPAND_FILL
	var rack := Control.new()
	rack.custom_minimum_size = Vector2(266,521)
	_left.add_child(rack)
	var body := preload("res://scripts/ui/helix/helix_body.gd").new()
	body.position = Vector2(57,36)
	body.size = Vector2(152,309)
	body.modulate = Color("9cb9a1")
	body.clip_contents = true
	rack.add_child(body)
	body.show_infection(0,false)
	var slots := ["helmet","armor","rig","hands","secondary","head","outer","base","gloves","backpack","primary","belt","legs","boots"]
	for i in slots.size():
		var slot := SlotView.new()
		slot.setup(slots[i], loadout, self, Vector2(2,1.27) if i!=10 else Vector2(6.6,1.23))
		slot.position = Vector2(0 if i<5 or i==10 else 186, 375 if i==10 else (i%5)*75)
		if i > 10:
			slot.position = Vector2((i-11)*92,449)
		rack.add_child(slot)
		_views.append(slot)
	# Carried and other-side grids, plus any opened bags.
	var model := _display_model()
	var carried_w := 4
	var other_w := 4
	for entry in model:
		if entry.side == "carried":
			carried_w = maxi(carried_w, entry.grid.width)
		else:
			other_w = maxi(other_w, entry.grid.width)
	var carried := loadout.carried_grids()
	# Give both sides the same usable footprint where possible, then hand
	# unused space from a small rig to a larger crate before scrolling.
	var budget:=672 if field_os else 626
	if spatial:
		budget = spatial_budget
	var need_left:=maxi(218,carried_w*GridView.CELL+42)
	var need_right:=maxi(218,other_w*GridView.CELL+42)
	var width:=mini(need_left,maxi(budget/2,budget-need_right))
	var other_width:=mini(need_right,budget-width)
	if other_grid==null:
		width = clampi(need_left,265,362)
	if spatial:
		width = clampi(width,218,budget-218)
		other_width = budget-width
	_mid = _column(root, "Carried", width, "carried", model)
	for entry in model:
		if entry.side != "carried":
			continue
		var page: VBoxContainer = _pages.get(entry.grid, _mid)
		page.add_child(UITheme.label(UITheme.fit(entry.title, width-46), 17, UITheme.DIM))
		page.add_child(_grid(entry.grid, entry.title))
		if entry.grid != other_grid and not (entry.grid in carried):
			if not entry.grid.changed.is_connected(_refresh_soon):
				entry.grid.changed.connect(_refresh_soon)
	# Other side
	_right = _column(root, other_title if other_grid != null else ("Ground" if mode == "raid" else "Storage"), other_width if other_grid!=null else 230, "other", model)
	if other_grid == null and mode == "hub":
		(_right.get_parent().get_parent().get_parent() as Control).hide()
	_limit = null
	if other_grid != null and other_grid.max_weight > 0.0:
		_limit = UITheme.label("", 13, UITheme.DIM)
		_right.add_child(_limit)
	for entry in model:
		if entry.side != "other":
			continue
		var page: VBoxContainer = _pages.get(entry.grid, _right)
		if mode == "raid":
			var take := UITheme.button("Take all", _take_all)
			take.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
			page.add_child(take)
		var grid_info := "%d \u00d7 %d   /   %s" % [entry.grid.width,entry.grid.height,entry.title]
		page.add_child(UITheme.label(UITheme.fit(grid_info,other_width-46),17,UITheme.DIM))
		page.add_child(_grid(entry.grid, entry.title))
		if entry.grid != other_grid:
			if not entry.grid.changed.is_connected(_refresh_soon):
				entry.grid.changed.connect(_refresh_soon)
			_inner_grids.append(entry.grid)
	if other_grid != null and other_grid.is_empty() and mode == "raid":
		_right.add_child(UITheme.label("Nothing left here.", 13, UITheme.DIM))
	elif other_grid == null and mode == "raid":
		_right.add_child(UITheme.wrapped("Drag items here to leave them on the ground. Dropping makes a little noise.", UITheme.DIM, 0))
	# Forget opened stacks whose contents are no longer on screen.
	var displayed := {}
	for entry in model:
		displayed[entry.grid] = true
	var kept := []
	for st in _opened:
		if st.storage_grids().any(func(g): return displayed.has(g)):
			kept.append(st)
	_opened = kept
	for key in _offsets.keys():
		if not _pages.has(key):
			_offsets.erase(key)
			continue
		var sc := _pages[key].get_parent() as ScrollContainer
		var offset: Vector2i = _offsets[key]
		sc.sort_children.connect(func():
			sc.scroll_horizontal = offset.x
			sc.scroll_vertical = offset.y, CONNECT_ONE_SHOT)
	# Examine
	var ex := UITheme.section(root, "Inspection", Vector2(220, 0))
	ex.get_parent().visible = not spatial
	var inspect_title := ex.get_node("Title") as Label
	inspect_title.add_theme_font_size_override("font_size",24)
	if field_os and not spatial:
		Flow.search(ex, "Name or category", query, filter_items)
		_found = UITheme.label("",16,UITheme.ACCENT)
		ex.add_child(_found)
		filter_items(query)
	ex.get_parent().add_theme_stylebox_override("panel",UITheme.surface(Color("98b4930d"),UITheme.DIM,14,10))
	(ex.get_parent() as Control).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_preview = Control.new()
	_preview.custom_minimum_size = Vector2(0, 166 if field_os else 214)
	var canvas := _preview
	canvas.draw.connect(func():
		var rect := Rect2(Vector2.ZERO,canvas.size)
		var center:=rect.get_center()
		var radius:=minf(center.x,center.y)*0.84
		canvas.draw_arc(center,radius,0,TAU,96,Color(UITheme.DIM,0.18),1.0,true)
		canvas.draw_arc(center,radius+6,0.8,3.0,64,Color(UITheme.DIM,0.26),1.0,true)
		UITheme.Design.ruler(canvas,Rect2(16,rect.size.y-14,rect.size.x-32,8),UITheme.LINE,12))
	if field_os and not spatial:
		_model_view = preload("res://scripts/field_os/preview.gd").new()
		_preview.add_child(_model_view)
	else:
		_preview.draw.connect(_draw_preview.bind(_preview))
	ex.add_child(_preview)
	_detail_name = UITheme.wrapped("", UITheme.ACCENT)
	ex.add_child(_detail_name)
	if field_os and not spatial:
		_specs = UITheme.button("",func():
			_advanced = not _advanced
			_show_detail())
		_specs.visible = false
		ex.add_child(_specs)
	ex.add_child(HSeparator.new())
	var dsc := ScrollContainer.new()
	dsc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	dsc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	ex.add_child(dsc)
	_detail = UITheme.wrapped(HINT.replace("R to rotate",Game.key_hint("rotate_item")+" to rotate"), UITheme.DIM)
	if field_os:
		_detail.add_theme_font_size_override("font_size",19)
		_detail_name.add_theme_font_size_override("font_size",25)
		_detail_name.add_theme_font_override("font",UITheme.Design.FACE)
	_detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dsc.add_child(_detail)
	_show_detail()
	_overlay = Control.new()
	_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.draw.connect(_draw_overlay.bind(_overlay))
	add_child(_overlay)
	if _menu == null:
		_menu = PopupMenu.new()
		_menu.id_pressed.connect(_on_menu)
		_style_menu()
		add_child(_menu)
	if is_instance_valid(mod_panel):
		move_child(mod_panel, -1)
	_update_summary()

func _grid(g: InvGrid, title: String) -> GridView:
	var gv := GridView.new()
	gv.setup(g, self, title)
	gv.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_views.append(gv)
	return gv

func _close_tab(stack: ItemStack, side: String) -> void:
	_active[side] = null
	for parent in _opened:
		for grid in parent.storage_grids():
			if grid.contains(stack):
				_active[side] = grid
				break
	_opened.erase(stack)
	rebuild()

func _storage_target() -> InvGrid:
	return _active.other if _active.other != null else other_grid

## The command menu: a kit window with a pointer band on the hovered line.
func _style_menu() -> void:
	_menu.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	var sb := UITheme.stylebox("WindowPanel").duplicate() as StyleBox
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	sb.content_margin_top = 6
	_menu.add_theme_stylebox_override("panel", sb)
	_menu.add_theme_stylebox_override("hover", UITheme.stylebox("MenuItem", "hover"))
	_menu.add_theme_stylebox_override("separator", StyleBoxEmpty.new())
	_menu.add_theme_stylebox_override("labeled_separator_left", StyleBoxEmpty.new())
	_menu.add_theme_stylebox_override("labeled_separator_right", StyleBoxEmpty.new())
	_menu.add_theme_color_override("font_separator_color", UITheme.TEXT)
	_menu.add_theme_color_override("font_color", UITheme.DIM)
	_menu.add_theme_constant_override("item_start_padding", 16)
	_menu.add_theme_constant_override("item_end_padding", 24)

func _update_summary() -> void:
	if _summary == null or not is_instance_valid(_summary):
		return
	var w := loadout.total_weight()
	var comfort := Player.CARRY_COMFORT
	var limit := Player.CARRY_LIMIT
	if Game.raid != null and Game.raid.player != null:
		comfort = Game.raid.player.carry_comfort()
		limit = Game.raid.player.carry_limit()
	var txt := "Load %.1f kg · %s\nComfort %d / Limit %d kg" % [w,UITheme.money(loadout.total_value()),int(comfort),int(limit)]
	var st := EcgMonitor.current(player)
	_state.text = EcgMonitor.WORD[st]
	_state.add_theme_color_override("font_color", EcgMonitor.COLORS[st])
	_health.text = "%d / %d" % [int(Profile.health), int(Profile.max_health())]
	_summary.text = txt
	if _limit != null and is_instance_valid(_limit) and other_grid != null:
		_limit.text = "%.1f / %d kg" % [other_grid.total_weight(), roundi(other_grid.max_weight)]
	_summary.add_theme_color_override("font_color", UITheme.DANGER if w > limit else (UITheme.WARN if w > comfort else UITheme.DIM))

func filter_items(text: String) -> void:
	query = text.strip_edges()
	var count := 0
	for view in _views:
		if view is GridView:
			for entry in view.grid.entries:
				if matches_item(entry.stack):
					count += 1
		elif view is SlotView:
			var worn := loadout.get_slot(view.slot)
			if worn and matches_item(worn):
				count += 1
		view.queue_redraw()
	if is_instance_valid(_found):
		_found.visible = query != "" and not spatial
		_found.text = "%d matches · open grids" % count if count else "No matches in open grids"

func matches_item(s: ItemStack) -> bool:
	if query == "" or spatial:
		return true
	var d := s.def()
	var terms := "%s %s %s %s" % [s.custom_name,ItemDB.display_name(s.id),d.category,ItemDB.CATEGORY_LABEL.get(d.category,"")]
	if d.has("part"):
		terms += " " + str(WeaponParts.LABEL.get(d.part.slot,d.part.slot))
	if d.has("weapon"):
		terms += " " + str(d.weapon.caliber)
	return Flow.matches(query,terms)

func set_hover(s: ItemStack) -> void:
	if s != hover_stack:
		hover_stack = s
		for v in _views:
			if is_instance_valid(v):
				v.queue_redraw()
	_show_detail()

func is_marked(s: ItemStack) -> bool:
	return s != null and s == hover_stack

var _last_shown: ItemStack = null

## Keeps the last examined item up until another one is pointed at.
func _show_detail() -> void:
	if hover_stack:
		_last_shown = hover_stack
	if _detail == null or not is_instance_valid(_detail) or _last_shown == null:
		return
	_detail_name.text = _last_shown.custom_name if _last_shown.custom_name != "" else ItemDB.display_name(_last_shown.id)
	if is_instance_valid(_specs) and not spatial:
		_specs.visible = true
		_specs.text = "Show summary" if _advanced else "Full specifications"
		_detail.text = ItemDraw.describe(_last_shown) if _advanced else ItemDraw.summary(_last_shown,loadout)
	else:
		_detail.text = ItemDraw.describe(_last_shown)
	_detail.add_theme_color_override("font_color", UITheme.TEXT)
	if field_os and not spatial:
		_detail_name.add_theme_color_override("font_color", Color("efbd75"))
		_model_view.inspect(_last_shown)
		_detail.add_theme_font_size_override("font_size", 18)
	_preview.queue_redraw()

func _draw_preview(c: Control) -> void:
	var box := Rect2(UITheme.snap(Vector2((c.size.x - 212) * 0.5, 0)), Vector2(212, 212))
	c.draw_style_box(UITheme.stylebox("ExaminePanel"), box)
	if _last_shown == null:
		return
	var tex := ItemIcons.inspection(_last_shown)
	if tex:
		ItemDraw.draw_icon(c, tex, box)

# ------------------------------------------------------------------ dragging

## Restore the detached item before a panel switch or save.
func finish_editing() -> bool:
	_pending_click.clear()
	if dragging():
		if not _restore_to_source(drag.stack):
			notice.emit("No room to return this item. Place it before closing.")
			return false
		drag = {}
		loadout.changed.emit()
		_redraw_all()
	if is_instance_valid(_menu):
		_menu.hide()
	if is_instance_valid(mod_panel):
		mod_panel.close()
	return true

func dragging() -> bool:
	return not drag.is_empty()

func press_grid(e: Dictionary, view: GridView, event: InputEventMouseButton) -> void:
	if dragging() or event.canceled:
		return
	var grab := event.position - Vector2(e.pos) * GridView.CELL
	if not event.shift_pressed and not event.ctrl_pressed:
		begin_drag_grid(e, view, grab, false)
	elif _network_inventory() or (event.shift_pressed and event.ctrl_pressed):
		quick_move(e.stack, view, event.shift_pressed and event.ctrl_pressed)
	else:
		# Keep the stack attached until we know whether this is a click or a drag.
		_pending_click = {"view": view, "stack": e.stack, "grab": grab,
			"start": view.global_position + event.position, "one": event.ctrl_pressed}

func _resolve_click(event: InputEventMouse) -> void:
	var pending := _pending_click
	if event is InputEventMouseMotion:
		if event.position.distance_to(pending.start) < DRAG_THRESHOLD:
			return
	elif event.button_index != MOUSE_BUTTON_LEFT or event.pressed:
		return
	_pending_click = {}
	var view: GridView = pending.view
	if not is_instance_valid(view) or not view.is_visible_in_tree() or (valid_target.is_valid() and not valid_target.call()):
		return
	var entry := view.grid.find_entry(pending.stack)
	if entry.is_empty():
		return
	if event is InputEventMouseMotion:
		begin_drag_grid(entry, view, pending.grab, true, pending.one)
	elif not event.canceled and event.position.distance_to(pending.start) < DRAG_THRESHOLD:
		quick_move(pending.stack, view)

func begin_drag_grid(e: Dictionary, view: GridView, grab: Vector2, split: bool, one := false) -> void:
	if _network_inventory():
		return
	if dragging():
		return
	var s: ItemStack = e.stack
	if split and s.count > 1:
		var part := s.split(1 if one else int(s.count / 2))
		view.grid.changed.emit()
		drag = {"stack": part, "from": "split", "grid": view.grid, "split_src": s, "grab": Vector2(GridView.CELL, GridView.CELL) * 0.5, "rot": e.rot}
	else:
		view.grid.remove(s)
		drag = {"stack": s, "from": "grid", "grid": view.grid, "pos": e.pos, "orig_rot": e.rot, "rot": e.rot, "grab": grab}
	Sfx.ui("ui_click", -12.0)
	_redraw_all()

func begin_drag_slot(view: SlotView, grab: Vector2) -> void:
	if _network_inventory():
		return
	if dragging():
		return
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
	if not _pending_click.is_empty() and event is InputEventMouse:
		_resolve_click(event)
	if dragging():
		if event is InputEventMouseMotion:
			_redraw_all()
		elif event.is_action_pressed("rotate_item"):
			drag.rot = not drag.rot
			_redraw_all()
			get_viewport().set_input_as_handled()
		elif event is InputEventMouseButton and not event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			if event.canceled:
				finish_editing()
			else:
				_drop(event.position)
			get_viewport().set_input_as_handled()

func _view_under(gpos: Vector2) -> Control:
	for v in _views:
		if is_instance_valid(v) and v.is_visible_in_tree() and v.get_global_rect().has_point(gpos):
			var ancestor := v.get_parent() as Control
			while ancestor and not ancestor.clip_contents:
				ancestor = ancestor.get_parent() as Control
			if not ancestor or ancestor.get_global_rect().has_point(gpos):
				return v
	return null

func _drop(gpos: Vector2) -> void:
	if valid_target.is_valid() and not valid_target.call():
		finish_editing()
		return
	var s: ItemStack = drag.stack
	var v := _view_under(gpos)
	var done := false
	if v is GridView:
		var gv: GridView = v
		var local := gpos - gv.global_position
		var target := gv.grid.entry_at(gv.cell_at(local))
		if not target.is_empty() and target.stack.id == s.id and target.stack.max_stack() > 1 and target.stack != s and gv.grid.room_for(s.total_weight()):
			target.stack.merge_from(s)
			gv.grid.changed.emit()
			done = s.count <= 0
		if not done:
			var origin := gv.cell_at(local - drag.grab + Vector2(GridView.CELL, GridView.CELL) * 0.5)
			done = gv.grid.place(s, origin, drag.rot)
			if not done:
				notice.emit(gv.grid.refusal(s,origin,drag.rot,true))
	elif v is SlotView:
		var sv: SlotView = v
		if loadout.slot_accepts(sv.slot, s):
			var old := loadout.get_slot(sv.slot)
			if old == null:
				done = loadout.equip(sv.slot, s)
			elif old != s:
				loadout.unequip(sv.slot)
				if loadout.equip(sv.slot, s):
					done = _restore_to_source(old)
					if not done:
						loadout.unequip(sv.slot)
				if not done:
					loadout.equip(sv.slot, old)
					notice.emit("No room for the replaced equipment")
		else:
			var reason := loadout.refusal(sv.slot, s)
			notice.emit(reason if reason != "" else "Incompatible slot · "+Loadout.SLOT_LABEL[sv.slot])
	elif mode == "raid" and v == null and other_grid == null and _right and gpos.x >= _right.get_global_rect().position.x and gpos.x < _right.get_global_rect().end.x:
		_ground(s)
		done = true
	if not done:
		if s.count > 0 and not _restore_to_source(s):
			notice.emit("No room to return this item. Place it before closing.")
			return
		Sfx.ui("ui_error", -14.0)
	else:
		UITheme.Design.SOUND.play("transfer","Inventory")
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
	return _ground(s)

func _ground(s: ItemStack) -> bool:
	if mode == "raid" and Game.raid and player:
		var pos := player.global_position + player.global_transform.basis * Vector3(randf_range(-0.3, 0.3), 0.3, -0.8)
		Game.raid.spawn_loose_item(s, pos)
		Stimuli.emit(player.global_position, 4.0 * player.character.mod("handling_noise_mult"), "interaction", player)
		return true
	if other_grid and other_grid.can_fit(s):
		return other_grid.add_auto(s)
	return false

func _redraw_all() -> void:
	for v in _views:
		if is_instance_valid(v):
			v.queue_redraw()
	if _overlay:
		_overlay.queue_redraw()

func _draw_overlay(c: Control) -> void:
	if not dragging():
		return
	var s: ItemStack = drag.stack
	var fp := Vector2(s.footprint(drag.rot)) * GridView.CELL
	var pos: Vector2 = UITheme.snap(c.get_local_mouse_position() - drag.grab)
	c.draw_set_transform(Vector2.ZERO)
	var r := Rect2(pos, fp)
	c.draw_rect(r.grow(4), Color(0, 0, 0, 0.4))
	ItemDraw.draw_item(c, s, r, drag.rot, true)

# ------------------------------------------------------------------ quick actions

func _side_of(view: Control) -> String:
	if view is SlotView:
		return "slot"
	if view is GridView and (view.grid == other_grid or view.grid in _inner_grids):
		return "other"
	return "carried"

func quick_move(s: ItemStack, view: Control, matching := false) -> void:
	if dragging() or (valid_target.is_valid() and not valid_target.call()):
		return
	if not is_instance_valid(view) or view not in _views:
		return
	if view is GridView and not view.grid.contains(s):
		return
	if view is SlotView:
		if loadout.get_slot(view.slot) != s:
			return
		if player and player.weapons.slot == view.slot and player.weapons.state == "reloading":
			notice.emit("Reload in progress")
			return
	var storage := _storage_target()
	var side := _side_of(view)
	if storage == null:
		# Ground drops require an explicit drag or the Drop command.
		_menu_stack = s
		_menu_view = view
		_on_menu(M_UNEQUIP if side == "slot" else M_EQUIP)
		return
	if _network_inventory():
		Coop.world.storage.request("take" if side == "other" else "store", s, matching)
		return
	var ok := false
	if side == "slot":
		if storage.can_fit(s):
			loadout.unequip(view.slot)
			ok = storage.add_auto(s)
			if not ok:
				loadout.equip(view.slot, s)
	else:
		var src: InvGrid = view.grid
		var destination: Object = loadout if side == "other" else storage
		for item: ItemStack in src.transfer_stacks(s, matching):
			if src.transfer_to(item, destination):
				ok = true
				if side == "other" and mode == "raid" and Game.raid and not src.contains(item):
					Game.raid.on_item_picked(item)
	if not ok:
		var reason := storage.refusal(s) if side != "other" else ""
		if side == "other" and ItemDB.is_bulky(s.id):
			reason = "Hands occupied"
		notice.emit(reason if reason != "" else "No room in carried gear" if side == "other" else "No room in storage")
	UITheme.Design.SOUND.play("transfer" if ok else "reject","Inventory")
	loadout.changed.emit()
	_redraw_all()

func _take_all() -> void:
	if dragging() or (valid_target.is_valid() and not valid_target.call()):
		return
	if _network_inventory():
		Coop.world.storage.request("all")
		return
	var storage := _storage_target()
	if storage == null:
		return
	var left := 0
	for s in storage.stacks():
		if storage.transfer_to(s, loadout) and not storage.contains(s):
			if Game.raid:
				Game.raid.on_item_picked(s)
		else:
			left += 1
	if left > 0 and Game.raid:
		Game.raid.notify("No room for %d item(s)" % left, "warn")
	loadout.changed.emit()
	_redraw_all()

# ------------------------------------------------------------------ context menu

enum { M_USE, M_SPLIT, M_EQUIP, M_UNEQUIP, M_UNLOAD, M_DROP, M_SELL, M_MODIFY, M_OPEN, M_TRANSFER, M_MARKET, M_WARDROBE }
const TREAT_BASE := 100

var mod_panel: WeaponModPanel = null

func accepts_item_click(event: InputEventMouseButton) -> bool:
	# An embedded popup would swallow the right-button release and leave the
	# tablet sending subsequent clicks to the original grid or equipment slot.
	if field_os and event.button_index == MOUSE_BUTTON_RIGHT:
		return not event.pressed and not event.canceled
	return event.pressed

func _network_inventory() -> bool:
	return mode=="raid" and Coop.phase=="active" and not Coop.authority() and Coop.world!=null

func open_context(s: ItemStack, view: Control, gpos: Vector2) -> void:
	if dragging():
		return
	_menu_stack = s
	_menu_view = view
	_menu.clear()
	_menu.add_separator("Command")
	if field_os and mode=="raid" and not Profile.decay.is_empty() and loadout.holds(s):
		_menu.add_item("List on deCay",M_MARKET)
	if _network_inventory() and other_grid:
		var take := _side_of(view)=="other"
		_menu.add_item("Take" if take else "Store",M_TRANSFER)
		if take:
			_menu.position = Vector2i(gpos)
			_menu.reset_size()
			_menu.popup()
			return
	var d := s.def()
	if view is GridView and s.storage_grids().any(func(g): return g != other_grid and g not in loadout.carried_grids()):
		_menu.add_item("Close" if s in _opened else "Open", M_OPEN)
	if d.has("medical") or d.has("treatment") or d.has("consumable") or d.has("maintenance"):
		_menu.add_item("Use", M_USE)
	if mode=="raid" and Coop.phase=="active" and Coop.world and loadout.holds(s) and (d.has("medical") or d.has("treatment")):
		var me: Player = Coop.world.scene.player
		for slot in Coop.world.actors:
			var patient: Player = Coop.world.actors[slot]
			if patient!=me and patient.condition.accepts_aid and me.global_position.distance_to(patient.global_position)<=1.45:
				_menu.add_item("Treat survivor "+slot,TREAT_BASE+int(slot))
	if s.max_stack() > 1 and s.count > 1:
		_menu.add_item("Split in half", M_SPLIT)
	if view is SlotView:
		_menu.add_item("Unequip", M_UNEQUIP)
		if view.slot in Loadout.SLOTS and field_os and mode == "hub" and loadout == Profile.loadout and preload("res://scripts/inventory/outfit.gd").allowed():
			_menu.add_item("Wardrobe & loadouts", M_WARDROBE)
	elif d.has("weapon") or d.get("category") in ["helmet", "armor", "rig", "backpack", "clothing"]:
		_menu.add_item("Equip", M_EQUIP)
	if d.has("weapon") and s.rounds > 0 and not _network_inventory():
		_menu.add_item("Unload rounds", M_UNLOAD)
	if WeaponParts.moddable(s) and not _network_inventory():
		_menu.add_item("Modify", M_MODIFY)
	if mode == "raid":
		_menu.add_item("Drop on ground", M_DROP)
	elif allow_selling:
		_menu.add_item("Sell for %s" % UITheme.money(int(s.total_value() * 0.6)), M_SELL)
	_menu.position = Vector2i(gpos)
	_menu.reset_size()
	_menu.popup()

func _on_menu(id: int) -> void:
	if valid_target.is_valid() and not valid_target.call():
		return
	var s := _menu_stack
	if s == null or (field_os and (not is_instance_valid(_menu_view) or _menu_view not in _views)):
		return
	if _menu_view is GridView and not _menu_view.grid.contains(s):
		return
	if _menu_view is SlotView and loadout.get_slot(_menu_view.slot) != s:
		return
	if id>=TREAT_BASE:
		var slot := str(id-TREAT_BASE)
		if mode=="raid" and Coop.phase=="active" and Coop.world and Coop.world.actors.has(slot):
			if _network_inventory():
				Coop.world.items.request(s,"treat",slot)
			else:
				var why: String = Coop.world.scene.player.condition.start_use(s,Coop.world.actors[slot])
				if why!="":
					notice.emit(why)
		return
	if _network_inventory() and id!=M_OPEN and id!=M_USE:
		if id==M_TRANSFER:
			quick_move(s,_menu_view)
			return
		var commands := {M_DROP:"drop",M_SPLIT:"split",M_EQUIP:"equip",M_UNEQUIP:"unequip"}
		if commands.has(id):
			Coop.world.items.request(s,commands[id])
		return
	match id:
		M_USE:
			if not field_os and mode == "raid" and player:
				player.condition.start_use(s)
			else:
				item_used.emit(s)
		M_MARKET:
			market_requested.emit(s)
		M_SPLIT:
			if _menu_view is GridView and not _menu_view.grid.split_half(s):
				notice.emit("No room to split this stack")
		M_EQUIP:
			var equipped := false
			for slot in Loadout.SLOTS:
				if loadout.slots[slot] == null and loadout.slot_accepts(slot, s):
					if slot == "primary" and s.def().has("weapon") and s.def().weapon.slot == "secondary" and loadout.slots.secondary == null:
						continue
					_detach(s)
					loadout.equip(slot, s)
					equipped = true
					break
			if not equipped:
				var target := "helmet" if s.def().category == "helmet" else "head"
				var reason := loadout.refusal(target,s)
				if reason == "":
					reason = "No compatible equipment slot"
					for slot in Loadout.SLOTS:
						if loadout.slot_accepts(slot,s):
							reason = Loadout.SLOT_LABEL[slot] + " occupied · drag to swap"
							break
				notice.emit(reason)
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
				notice.emit("No room to unequip")
		M_UNLOAD:
			if Coop.phase=="active" and mode=="raid":
				for loose in Coop.Escrow.unloaded(s):
					if not loadout.add_auto(loose):
						_ground(loose)
				s.rounds = 0
				s.round_origins.clear()
				return
			var back := ItemStack.create(s.ammo_type, s.rounds)
			s.rounds = 0
			if not loadout.add_auto(back) and not (other_grid and other_grid.add_auto(back)):
				if not _ground(back):
					s.rounds = back.count
					notice.emit("No room for the remaining ammunition; it stays loaded")
		M_WARDROBE:
			if _menu_view is SlotView and mode == "hub" and loadout == Profile.loadout:
				wardrobe_requested.emit(_menu_view.slot)
			return
		M_MODIFY:
			open_modify(s)
			return
		M_DROP:
			_detach(s)
			_ground(s)
		M_SELL:
			if allow_selling and _detach(s):
				Profile.earn(int(s.total_value() * 0.6))
				Profile.save()
				Sfx.ui("ui_buy")
		M_OPEN:
			if s in _opened:
				_close_tab(s, _side_of(_menu_view))
				return
			_opened.append(s)
			_active[_side_of(_menu_view)] = s.storage_grids().front()
			Sfx.ui("ui_click", -12.0)
			rebuild()
			return
	loadout.changed.emit()
	if other_grid:
		other_grid.changed.emit()
	_redraw_all()

## In a raid the weapon must be carried: what lies in a container is not in hand to work on.
func open_modify(s: ItemStack) -> void:
	if mode == "raid" and not loadout.holds(s):
		Game.raid.notify("Pick it up first", "info")
		return
	if is_instance_valid(mod_panel):
		mod_panel.close()
	mod_panel = WeaponModPanel.new()
	add_child(mod_panel)
	mod_panel.closed.connect(func(): mod_panel = null)
	mod_panel.setup(s, loadout, other_grid, player)

func _detach(s: ItemStack) -> bool:
	if loadout.remove_stack(s):
		return true
	if other_grid and other_grid.remove(s):
		return true
	for g in _inner_grids:
		if g.remove(s):
			return true
	if _menu_view is GridView and (_menu_view as GridView).grid.remove(s):
		return true
	return false
