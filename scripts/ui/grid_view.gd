class_name GridView
extends Control
## Draws one InvGrid and forwards mouse input to the owning InventoryPanel.

const CELL := 40.0

var grid: InvGrid
var panel  # InventoryPanel
var title := ""
var hover_cell := Vector2i(-1, -1)

func setup(g: InvGrid, p, t: String) -> void:
	grid = g
	panel = p
	title = t
	custom_minimum_size = Vector2(g.width * CELL, g.height * CELL)
	mouse_filter = Control.MOUSE_FILTER_STOP
	if not g.changed.is_connected(queue_redraw):
		g.changed.connect(queue_redraw)

func cell_at(local: Vector2) -> Vector2i:
	return Vector2i(int(floor(local.x / CELL)), int(floor(local.y / CELL)))

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		hover_cell = cell_at(event.position)
		var e := grid.entry_at(hover_cell)
		panel.set_hover(e.stack if not e.is_empty() else null)
		tooltip_text = ItemDB.display_name(e.stack.id) if not e.is_empty() else ""
		queue_redraw()
	elif event is InputEventMouseButton and panel.accepts_item_click(event):
		var cell := cell_at(event.position)
		var e := grid.entry_at(cell)
		if e.is_empty():
			return
		if event.button_index == MOUSE_BUTTON_LEFT:
			panel.press_grid(e, self, event)
			accept_event()
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			panel.open_context(e.stack, self, get_global_mouse_position())
			accept_event()

func _notification(what: int) -> void:
	if what == NOTIFICATION_MOUSE_EXIT:
		hover_cell = Vector2i(-1, -1)
		queue_redraw()

func _draw() -> void:
	var bounds := Rect2(Vector2.ZERO,custom_minimum_size)
	draw_rect(bounds,Color("c0cbba0b"))
	for y in grid.height+1:
		draw_line(Vector2(0,y*CELL),Vector2(bounds.size.x,y*CELL),Color(UITheme.DIM,0.21))
	for x in grid.width+1:
		draw_line(Vector2(x*CELL,0),Vector2(x*CELL,bounds.size.y),Color(UITheme.DIM,0.21))
	var external:bool = grid==panel.other_grid
	var color := UITheme.ACCENT if external else UITheme.GOOD
	UITheme.Design.bracket(self,bounds.grow(-2),Color(color,0.68),7)
	for e in grid.entries:
		ItemDraw.draw_item(self, e.stack, Rect2(Vector2(e.pos) * CELL, Vector2(e.stack.footprint(e.rot)) * CELL), e.rot, panel.is_marked(e.stack))
		if not panel.matches_item(e.stack):
			draw_rect(Rect2(Vector2(e.pos)*CELL,Vector2(e.stack.footprint(e.rot))*CELL),Color(UITheme.BG,0.65))
	# Drop preview
	if panel.dragging() and Rect2(Vector2.ZERO, size).has_point(get_local_mouse_position()):
		var d: Dictionary = panel.drag
		var origin := cell_at(get_local_mouse_position() - d.grab + Vector2(CELL, CELL) * 0.5)
		var fp: Vector2i = d.stack.footprint(d.rot)
		var target := grid.entry_at(cell_at(get_local_mouse_position()))
		var ok: bool = grid.can_place(d.stack, origin, d.rot)
		var merge: bool = not target.is_empty() and target.stack.id == d.stack.id and target.stack.max_stack() > 1 and target.stack.count < target.stack.max_stack() and grid.room_for(d.stack.total_weight())
		var col := Color(UITheme.GOOD, 0.3) if ok or merge else Color(UITheme.DANGER, 0.35)
		if merge:
			draw_rect(Rect2(Vector2(target.pos) * CELL, Vector2(target.stack.footprint(target.rot)) * CELL), col)
		else:
			var target_rect := Rect2(Vector2(origin)*CELL,Vector2(fp)*CELL)
			draw_rect(target_rect,col)
			if not ok:
				draw_line(target_rect.position,target_rect.end,UITheme.DANGER,2,true)
				draw_line(Vector2(target_rect.end.x,target_rect.position.y),Vector2(target_rect.position.x,target_rect.end.y),UITheme.DANGER,2,true)
