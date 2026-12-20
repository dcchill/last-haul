class_name SlotView
extends Control
## Equipment slot (primary, sidearm, armor, rig, backpack, hands).

const HEAD := 22.0
## Headings that fit over a two or three cell box in the UI font.
const SHORT := {"primary": "Primary", "secondary": "Side", "helmet": "Helm", "armor": "Armor", "rig": "Rig", "backpack": "Pack",
	"hands": "Hands", "head": "Head", "base": "Shirt", "outer": "Outer", "gloves": "Gloves"}

var slot := ""
var loadout: Loadout
var panel

func setup(s: String, l: Loadout, p, size_cells: Vector2) -> void:
	slot = s
	loadout = l
	panel = p
	custom_minimum_size = size_cells * GridView.CELL + Vector2(0, HEAD)
	mouse_filter = Control.MOUSE_FILTER_STOP

func item_rect() -> Rect2:
	return Rect2(Vector2(0, HEAD), size - Vector2(0, HEAD))

func _gui_input(event: InputEvent) -> void:
	var s := loadout.get_slot(slot)
	if event is InputEventMouseMotion:
		panel.set_hover(s)
		tooltip_text = ItemDB.display_name(s.id) if s != null else ""
	elif event is InputEventMouseButton and s != null and panel.accepts_item_click(event):
		if event.button_index == MOUSE_BUTTON_LEFT:
			if event.shift_pressed or event.ctrl_pressed:
				panel.quick_move(s, self)
			else:
				panel.begin_drag_slot(self, event.position - item_rect().position)
			accept_event()
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			panel.open_context(s, self, get_global_mouse_position())
			accept_event()

func _draw() -> void:
	var title: String = SHORT.get(slot, Loadout.SLOT_LABEL.get(slot, slot))
	UITheme.draw_text(self, Vector2(0, 16), UITheme.fit(title, size.x), UITheme.DIM)
	var r := item_rect()
	var hl: bool = panel.dragging() and loadout.slot_accepts(slot, panel.drag.stack) and Rect2(Vector2.ZERO, size).has_point(get_local_mouse_position())
	var s := loadout.get_slot(slot)
	if s != null and not (panel.dragging() and panel.drag.stack == s):
		ItemDraw.draw_item(self, s, r, false, panel.is_marked(s), true)
		if not panel.matches_item(s):
			draw_rect(r,Color(UITheme.BG,0.64))
	else:
		draw_style_box(UITheme.slot_box("selected" if hl else ""), r)
	if hl:
		draw_rect(r, Color(UITheme.GOOD, 0.2))
