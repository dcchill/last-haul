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
	var count := choices.size()
	var radius := clampf(36.0*count/PI,136,244)
	var outer := radius+48
	draw_circle(center,outer+6,Color("09100dec"))
	for i in count:
		var angle := TAU*i/count-PI/2
		var pos := center+Vector2.from_angle(angle)*radius
		var active := i==selected
		var col := UITheme.ACCENT if active else Color("7d9282")
		var a := angle-PI/count+0.018
		var b := angle+PI/count-0.018
		draw_arc(center,radius,a,b,56,Color("674a2a") if active else Color("202f29"),86,true)
		draw_arc(center,outer,a,b,56,col,4,true)
		draw_arc(center,radius-42,a,b,56,col,2,true)
		var icon := ItemIcons.large(choices[i].id)
		if icon:
			var d := minf(66,TAU*radius/count-6)
			draw_texture_rect(icon,Rect2(pos-Vector2.ONE*d/2,Vector2.ONE*d),false)
	draw_arc(center,58,0,TAU,60,UITheme.LINE,1.5,true)
	var title := "No supplies" if not count else ("Cancel" if selected<0 else ItemDB.display_name(choices[selected].id))
	draw_string(UITheme.Design.FACE,center-Vector2(88,6),"QUICK USE",HORIZONTAL_ALIGNMENT_CENTER,176,17,UITheme.ACCENT)
	draw_multiline_string(UITheme.font(),center-Vector2(86,-18),title,HORIZONTAL_ALIGNMENT_CENTER,172,16,2,UITheme.TEXT)
