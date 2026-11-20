class_name SlotView
extends Control
## Equipment slot (primary, sidearm, armor, rig, backpack, hands).

var slot := ""
var loadout: Loadout
var panel

func setup(s: String, l: Loadout, p, size_cells: Vector2) -> void:
	slot = s
	loadout = l
	panel = p
	custom_minimum_size = size_cells * GridView.CELL + Vector2(0, 16)
	mouse_filter = Control.MOUSE_FILTER_STOP

func item_rect() -> Rect2:
	return Rect2(Vector2(0, 16), size - Vector2(0, 16))

func _gui_input(event: InputEvent) -> void:
	var s := loadout.get_slot(slot)
	if event is InputEventMouseMotion:
		panel.set_hover(s)
	elif event is InputEventMouseButton and event.pressed and s != null:
		if event.button_index == MOUSE_BUTTON_LEFT:
			if event.ctrl_pressed:
				panel.quick_move(s, self)
			else:
				panel.begin_drag_slot(self, event.position - item_rect().position)
			accept_event()
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			panel.open_context(s, self, get_global_mouse_position())
			accept_event()

func _draw() -> void:
	var f := ThemeDB.fallback_font
	draw_string(f, Vector2(0, 12), Loadout.SLOT_LABEL.get(slot, slot).to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, UITheme.DIM)
	var r := item_rect()
	var hl: bool = panel.dragging() and loadout.slot_accepts(slot, panel.drag.stack) and Rect2(Vector2.ZERO, size).has_point(get_local_mouse_position())
	draw_rect(r, Color(0.05, 0.055, 0.05, 0.9))
	draw_rect(r, UITheme.ACCENT if hl else Color(0.25, 0.26, 0.24), false, 1.0)
	var s := loadout.get_slot(slot)
	if s != null and not (panel.dragging() and panel.drag.stack == s):
		ItemDraw.draw_item(self, s, r, false, panel.hover_stack == s)
	elif s == null:
		draw_string(f, r.get_center() + Vector2(-40, 4), "empty", HORIZONTAL_ALIGNMENT_CENTER, 80, 11, Color(0.3, 0.3, 0.28))
