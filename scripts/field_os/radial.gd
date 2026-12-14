extends Control
var choices := []
var selected := -1

func begin(p: Player) -> void:
	choices.clear()
	selected = -1
	for s in p.loadout.all_stacks_flat():
		var d: Dictionary = s.def()
		if d.has("medical") or d.has("consumable") or d.has("treatment"):
			if choices.all(func(item): return item.id != s.id):
				choices.append(s)
	show()
	queue_redraw()

func choose(pos: Vector2) -> void:
	var dir := pos - size * 0.5
	selected = -1 if choices.is_empty() or dir.length() < 58 else posmod(roundi((dir.angle() + PI / 2) * choices.size() / TAU), choices.size())
	queue_redraw()

func _draw() -> void:
	var center := size * 0.5
	draw_circle(center, 180, Color(0.03, 0.06, 0.05, 0.94))
	var font := ThemeDB.fallback_font
	for i in choices.size():
		var angle := TAU * i / choices.size() - PI / 2
		var pos := center + Vector2.from_angle(angle) * 129
		var col := Color("e6b870") if i == selected else Color("69877a")
		draw_arc(center, 171, angle - 3.0 / choices.size(), angle + 3.0 / choices.size(), 44, col, 6, true)
		var icon := ItemIcons.large(choices[i].id)
		if icon:
			draw_texture_rect(icon, Rect2(pos - Vector2(26, 26), Vector2(52, 52)), false)
	var title := "No supplies" if choices.is_empty() else ("Cancel" if selected < 0 else ItemDB.display_name(choices[selected].id))
	draw_string(font, center - Vector2(100, -6), title, HORIZONTAL_ALIGNMENT_CENTER, 200, 16)
