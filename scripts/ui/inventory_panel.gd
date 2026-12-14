class_name InventoryPanel
extends Control
## Inventory management: equipment slots, carried grids and one "other side"
## (container, stash or ground). Owns drag state and all move rules.

signal item_used(stack)
signal notice(text: String)

var loadout: Loadout
var allow_selling := true
var mode := "raid"           # "raid" | "hub"
var other_grid: InvGrid = null
var other_title := ""
var player: Player = null
var field_os := false
var valid_target: Callable
var hover_stack: ItemStack = null
var drag := {}

var _left: VBoxContainer
var _mid: VBoxContainer
var _right: VBoxContainer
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
## Contents grids of backpacks/rigs lying on the other side, shown as their own grids.
var _inner_grids: Array = []
## ItemStacks whose contents the player has opened for display.
var _opened: Array = []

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
	# While dragging, the open bags must stay put: only repaint.
	if dragging():
		for v in _views:
			if is_instance_valid(v):
				v.queue_redraw()
		_update_summary()
		return
	# Rebuild when the displayed grids or their column changed (opened/moved/removed
	# bags, filled bags appearing on the other side), not only carried grid count.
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

const HINT := "Point at an item to examine it.\n\nDrag: move\nR: rotate while dragging\nShift+drag: split\nCtrl+click: send across\nRight click: commands, open bags"
const SLOT_ROWS := [["primary"], ["secondary", "hands", "gloves"], ["helmet", "armor", "rig"], ["head", "base", "outer"], ["backpack"]]
const SLOT_CELLS := {"primary": Vector2(5.7, 1.5), "secondary": Vector2(1.8, 1), "hands": Vector2(1.8, 1), "gloves": Vector2(1.8, 1),
	"helmet": Vector2(1.8, 1.5), "armor": Vector2(1.8, 1.5), "rig": Vector2(1.8, 1.5), "backpack": Vector2(1.8, 1.5),
	"head": Vector2(1.8, 1.4), "base": Vector2(1.8, 1.4), "outer": Vector2(1.8, 1.4)}

## Window holding one scrolling column.
func _column(parent: Control, title: String, width: float, expand := false) -> VBoxContainer:
	var win := UITheme.window(parent, title, Vector2(width, 0))
	var p := win.get_parent() as Control
	if expand:
		p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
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
		for stack in other_grid.stacks():
			if stack.contents == null or stack.contents.is_empty():
				continue
			if ItemDB.category(stack.id) not in ["backpack", "rig"]:
				continue
			_model_add(out, shown, stack.contents, ItemDB.display_name(stack.id) + " contents", "other", null)
	# Opened bags, to any depth, inherit the side of the grid that contains them.
	var i := 0
	while i < out.size():
		var g: InvGrid = out[i].grid
		var side: String = out[i].side
		for e in g.entries:
			if e.stack in _opened and e.stack.contents != null:
				_model_add(out, shown, e.stack.contents, ItemDB.display_name(e.stack.id) + " contents", side, e.stack)
		i += 1
	return out

func rebuild() -> void:
	for c in get_children():
		if c != _menu and c != mod_panel:
			c.queue_free()
	_views.clear()
	_inner_grids.clear()
	var root := HBoxContainer.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var edge := 12.0 if mode == "raid" else 4.0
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
	var cond := UITheme.window(left, "Condition", Vector2(256, 0))
	cond.add_child(EcgMonitor.new())
	var row := HBoxContainer.new()
	cond.add_child(row)
	_state = UITheme.label("")
	_state.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(_state)
	_health = UITheme.label("", 15, UITheme.DIM)
	row.add_child(_health)
	_summary = UITheme.label("", 13, UITheme.DIM)
	cond.add_child(_summary)
	_left = _column(left, "Equipped", 256)
	(_left.get_parent().get_parent().get_parent() as Control).size_flags_vertical = Control.SIZE_EXPAND_FILL
	for slots in SLOT_ROWS:
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 6)
		_left.add_child(h)
		for s in slots:
			var sv := SlotView.new()
			sv.setup(s, loadout, self, SLOT_CELLS[s])
			h.add_child(sv)
			_views.append(sv)
	# Carried and other-side grids, plus any opened bags.
	var model := _display_model()
	var carried_w := 4
	var other_w := 8
	for entry in model:
		if entry.side == "carried":
			carried_w = maxi(carried_w, entry.grid.width)
		else:
			other_w = maxi(other_w, entry.grid.width)
	var carried := loadout.carried_grids()
	_mid = _column(root, "Carried", GridView.CELL * carried_w + 36)
	for entry in model:
		if entry.side != "carried":
			continue
		_mid.add_child(UITheme.label(UITheme.fit(entry.title, GridView.CELL * 6), 12, UITheme.DIM))
		_mid.add_child(_grid(entry.grid, entry.title))
		if entry.stack != null:
			_mid.add_child(_close_button(entry.stack))
		if entry.grid != other_grid and not (entry.grid in carried):
			if not entry.grid.changed.is_connected(_refresh_soon):
				entry.grid.changed.connect(_refresh_soon)
	# Other side
	_right = _column(root, other_title if other_grid != null else ("Ground" if mode == "raid" else "Storage"), GridView.CELL * other_w + 36, false)
	if other_grid == null and mode == "hub":
		(_right.get_parent().get_parent().get_parent() as Control).hide()
	_limit = null
	if other_grid != null and other_grid.max_weight > 0.0:
		_limit = UITheme.label("", 13, UITheme.DIM)
		_right.add_child(_limit)
	if other_grid != null and mode == "raid":
		var take := UITheme.button("Take all", _take_all)
		take.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		_right.add_child(take)
	for entry in model:
		if entry.side != "other":
			continue
		_right.add_child(UITheme.label(UITheme.fit(entry.title, GridView.CELL * 6), 12, UITheme.DIM))
		_right.add_child(_grid(entry.grid, entry.title))
		if entry.stack != null:
			_right.add_child(_close_button(entry.stack))
		if entry.grid != other_grid:
			if not entry.grid.changed.is_connected(_refresh_soon):
				entry.grid.changed.connect(_refresh_soon)
			_inner_grids.append(entry.grid)
	if other_grid != null and other_grid.is_empty() and mode == "raid":
		_right.add_child(UITheme.label("Nothing left here.", 13, UITheme.DIM))
	elif other_grid == null and mode == "raid":
		_right.add_child(UITheme.wrapped("Drag items here to leave them on the ground. Dropping makes a little noise.", UITheme.DIM, 300))
	# Forget opened stacks whose contents are no longer on screen.
	var displayed := {}
	for entry in model:
		displayed[entry.grid] = true
	var kept := []
	for st in _opened:
		if st.contents != null and displayed.has(st.contents):
			kept.append(st)
	_opened = kept
	# Examine
	var ex := UITheme.window(root, "Examine", Vector2(236, 0))
	(ex.get_parent() as Control).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_preview = Control.new()
	_preview.custom_minimum_size = Vector2(0, 212)
	if field_os:
		_model_view = preload("res://scripts/field_os/preview.gd").new()
		_preview.add_child(_model_view)
	else:
		_preview.draw.connect(_draw_preview.bind(_preview))
	ex.add_child(_preview)
	_detail_name = UITheme.wrapped("", UITheme.ACCENT)
	ex.add_child(_detail_name)
	ex.add_child(HSeparator.new())
	var dsc := ScrollContainer.new()
	dsc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	dsc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	ex.add_child(dsc)
	_detail = UITheme.wrapped(HINT, UITheme.DIM)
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

## Small button that closes an opened bag's grid.
func _close_button(st: ItemStack) -> Button:
	var b := UITheme.button("Close", func():
		_opened.erase(st)
		call_deferred("rebuild"))
	b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	return b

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
	var txt := "Load %.1f/%d (%d) kg\nWorth %s" % [w, int(comfort), int(limit), UITheme.money(loadout.total_value())]
	var st := EcgMonitor.current(player)
	_state.text = EcgMonitor.WORD[st]
	_state.add_theme_color_override("font_color", EcgMonitor.COLORS[st])
	_health.text = "%d / %d" % [int(Profile.health), int(Profile.max_health())]
	_summary.text = txt
	if _limit != null and is_instance_valid(_limit) and other_grid != null:
		_limit.text = "%.1f / %d kg" % [other_grid.total_weight(), roundi(other_grid.max_weight)]
	_summary.add_theme_color_override("font_color", UITheme.DANGER if w > limit else (UITheme.WARN if w > comfort else UITheme.DIM))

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
	_detail_name.text = ItemDB.display_name(_last_shown.id)
	_detail.text = ItemDraw.describe(_last_shown).replace(" · ", "\u00a0· ")
	_detail.add_theme_color_override("font_color", UITheme.TEXT)
	if field_os:
		_detail_name.add_theme_color_override("font_color", Color("efbd75"))
		_model_view.inspect(_last_shown)
		_detail.add_theme_font_size_override("font_size", 18)
	_preview.queue_redraw()

func _draw_preview(c: Control) -> void:
	var box := Rect2(UITheme.snap(Vector2((c.size.x - 212) * 0.5, 0)), Vector2(212, 212))
	c.draw_style_box(UITheme.stylebox("ExaminePanel"), box)
	if _last_shown == null:
		return
	var tex := ItemIcons.large(_last_shown.id)
	if tex:
		ItemDraw.draw_icon(c, tex, box)

# ------------------------------------------------------------------ dragging

## Restore the detached item before a panel switch or save.
func finish_editing() -> bool:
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

func begin_drag_grid(e: Dictionary, view: GridView, grab: Vector2, split: bool) -> void:
	if dragging():
		return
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
		if not target.is_empty() and target.stack.id == s.id and target.stack.max_stack() > 1 and target.stack != s and gv.grid.room_for(s.total_weight()):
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
					done = _restore_to_source(old)
					if not done:
						loadout.unequip(sv.slot)
				if not done:
					loadout.equip(sv.slot, old)
					notice.emit("No room for the replaced equipment")
		else:
			var reason := loadout.refusal(sv.slot, s)
			if reason != "" and mode == "raid" and Game.raid:
				Game.raid.notify(reason, "warn")
	elif mode == "raid" and v == null and other_grid == null and _right and gpos.x >= _right.get_global_rect().position.x and gpos.x < _right.get_global_rect().end.x:
		_ground(s)
		done = true
	if not done:
		if s.count > 0 and not _restore_to_source(s):
			notice.emit("No room to return this item. Place it before closing.")
			return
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

func quick_move(s: ItemStack, view: Control) -> void:
	if dragging():
		return
	var side := _side_of(view)
	var ok := false
	if side == "other":
		var src: InvGrid = (view as GridView).grid
		src.remove(s)
		ok = loadout.add_auto(s)
		if not ok:
			src.add_auto(s)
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
	if valid_target.is_valid() and not valid_target.call():
		return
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

enum { M_USE, M_SPLIT, M_EQUIP, M_UNEQUIP, M_UNLOAD, M_DROP, M_SELL, M_MODIFY, M_OPEN }

var mod_panel: WeaponModPanel = null

## Whether this grid is shown without the player opening it.
func _auto_shown(g: InvGrid) -> bool:
	if other_grid != null and g == other_grid:
		return true
	if g in loadout.carried_grids():
		return true
	if other_grid != null:
		for stack in other_grid.stacks():
			if stack.contents == g and not stack.contents.is_empty() and ItemDB.category(stack.id) in ["backpack", "rig"]:
				return true
	return false

func open_context(s: ItemStack, view: Control, gpos: Vector2) -> void:
	if dragging():
		return
	_menu_stack = s
	_menu_view = view
	_menu.clear()
	_menu.add_separator("Command")
	var d := s.def()
	if view is GridView and s.contents != null and not _auto_shown(s.contents):
		_menu.add_item("Close" if s in _opened else "Open", M_OPEN)
	if d.has("medical") or d.has("treatment") or d.has("consumable") or d.has("maintenance"):
		_menu.add_item("Use", M_USE)
	if s.max_stack() > 1 and s.count > 1:
		_menu.add_item("Split in half", M_SPLIT)
	if view is SlotView:
		_menu.add_item("Unequip", M_UNEQUIP)
	elif d.has("weapon") or d.get("category") in ["helmet", "armor", "rig", "backpack", "clothing"]:
		_menu.add_item("Equip", M_EQUIP)
	if d.has("weapon") and s.rounds > 0:
		_menu.add_item("Unload rounds", M_UNLOAD)
	if WeaponParts.moddable(s):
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
	match id:
		M_USE:
			if not field_os and mode == "raid" and player:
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
			var equipped := false
			for slot in Loadout.SLOTS:
				if loadout.slots[slot] == null and loadout.slot_accepts(slot, s):
					if slot == "primary" and s.def().has("weapon") and s.def().weapon.slot == "secondary" and loadout.slots.secondary == null:
						continue
					_detach(s)
					loadout.equip(slot, s)
					equipped = true
					break
			if not equipped and mode == "raid" and Game.raid:
				var target := "helmet" if s.def().get("category") == "helmet" else "head"
				var reason := loadout.refusal(target, s)
				if reason != "":
					Game.raid.notify(reason, "warn")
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
				if Game.raid:
					Game.raid.notify("No room to unequip", "warn")
		M_UNLOAD:
			var back := ItemStack.create(s.ammo_type, s.rounds)
			s.rounds = 0
			if not loadout.add_auto(back) and not (other_grid and other_grid.add_auto(back)):
				if not _ground(back):
					s.rounds = back.count
					notice.emit("No room for the remaining ammunition; it stays loaded")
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
				_opened.erase(s)
			else:
				_opened.append(s)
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
