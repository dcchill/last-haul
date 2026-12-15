extends RefCounted
## Shared presentation only. No inventory, progression or permission state.
const GOLD := Color("f6bd68")
const ICE := Color("92e2ed")
const RUST := Color("ed955e")
const PAPER := Color("e7ebdf")
const INK := Color("111915")
const ACCENTS := {"Network":ICE,"Intelligence":ICE,"Medical":Color("92d6be"),"HELIX":Color("ef91aa"),"deCay":Color("f4c557"),"Hardware":RUST}
const FACE := preload("res://assets/ui/type/chakrapetch/ChakraPetch-Bold.ttf")
const MONO := preload("res://assets/ui/type/ibmplexmono/IBMPlexMono-Medium.ttf")
const SOUND := preload("res://scripts/ui/instrument_audio.gd")

static func accent(id:String) -> Color:
	return ACCENTS.get(id,GOLD)

static func reveal(surface: Control, system := "", initial := 0.36) -> void:
	var old: Tween = surface.get_meta("reveal", null) if surface.has_meta("reveal") else null
	if old and old.is_valid():
		old.kill()
	surface.modulate.a = 1
	if Game.settings.ui_reduce_motion:
		return
	var precise := system in ["Network","Intelligence","Medical"]
	var duration := 0.11 if precise else (0.24 if system in ["HELIX","Menu"] else 0.15)
	var tween := surface.create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	surface.set_meta("reveal",tween)
	tween.set_trans(Tween.TRANS_EXPO if precise else Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	if system == "deCay":
		tween.tween_property(surface,"modulate:a",0.87,0.05).from(initial)
		tween.tween_property(surface,"modulate:a",0.76,0.03)
		tween.tween_property(surface,"modulate:a",1.0,0.09)
	else:
		tween.tween_property(surface,"modulate:a",1.0,duration).from(initial)

static func bracket(c:Control, r:Rect2, ink:Color, length := 10.0) -> void:
	for dx in [-1,1]:
		for dy in [-1,1]:
			var p := r.get_center()+r.size*Vector2(dx,dy)*0.5
			c.draw_polyline(PackedVector2Array([p-Vector2(dx*length,0),p,p-Vector2(0,dy*length)]),ink,2)

static func ruler(c:Control, r:Rect2, ink:Color, spacing := 24) -> void:
	for i in floori(r.size.x/spacing)+1:
		var p := r.position+Vector2(i*spacing,0)
		c.draw_line(p,p+Vector2(0,r.size.y if i%5==0 else r.size.y*0.4),ink)

static func plate(c:Control, r:Rect2, fill:Color, edge:Color, cut := 12.0) -> void:
	var poly := PackedVector2Array([r.position,Vector2(r.end.x-cut,r.position.y),Vector2(r.end.x,r.position.y+cut),r.end,Vector2(r.position.x+cut,r.end.y),Vector2(r.position.x,r.end.y-cut)])
	c.draw_colored_polygon(poly,fill)
	poly.append(poly[0])
	c.draw_polyline(poly,edge,1,true)

static func emblem(c:Control, id:String, at:Vector2, px:float, color:Color) -> void:
	c.draw_set_transform(at,0,Vector2.ONE*px/32.0)
	var parts := []
	match id:
		"FIELD":
			parts = [[0,0,32,0,26,7,0,7],[0,10,23,10,17,17,7,17,7,25,0,32],[12,25,28,10,32,14,15,31,10,31]]
		"EIDOLON":
			parts = [[16,0,32,9,26,12,16,7,6,13,0,10],[0,13,6,16,6,20,16,26,26,20,32,17,32,23,16,32,0,23],[9,16,16,11,23,16,16,21]]
		"HAUL":
			parts = [[0,0,8,0,8,23,15,23,15,32,0,32],[11,0,19,0,19,11,24,11,24,0,32,0,32,32,24,32,24,19,11,19],[18,23,21,23,21,32,18,32]]
		"BUILD":
			parts = [[0,0,8,0,8,32,0,32],[12,0,26,0,32,6,32,13,26,16,12,16,12,10,23,10,23,7,12,7],[12,19,26,19,32,23,32,32,12,32,12,26,23,26,23,24,12,24]]
	for path in parts:
		var points := PackedVector2Array()
		for i in range(0,path.size(),2):
			points.append(Vector2(path[i],path[i+1]))
		c.draw_colored_polygon(points,color)
	c.draw_set_transform(Vector2.ZERO)

static func brand(parent:Node, id:String, title:String, color:Color, height := 36) -> Control:
	var c := Control.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.custom_minimum_size = Vector2(height+14+FACE.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,roundi(height*0.72)).x,height)
	c.draw.connect(func():
		emblem(c,id,Vector2(0,(c.size.y-height)*0.5+2),height-4,color)
		c.draw_string(FACE,Vector2(height+6,c.size.y*0.5+height*0.25),title,HORIZONTAL_ALIGNMENT_LEFT,-1,roundi(height*0.72),color))
	parent.add_child(c)
	return c

## Neutral ramp and reference lines let players compare shadow detail at scale.
static func calibration(parent:Control) -> void:
	var guide:=Control.new()
	guide.custom_minimum_size.y=124
	guide.mouse_filter=Control.MOUSE_FILTER_IGNORE
	parent.add_child(guide)
	guide.draw.connect(func():
		var w:=guide.size.x
		for i in 16:
			var light:=i/15.0
			guide.draw_rect(Rect2(i*w/16,24,w/16+0.5,46),Color(light,light,light))
		guide.draw_string(MONO,Vector2(0,100),"0%",HORIZONTAL_ALIGNMENT_LEFT,-1,14,PAPER)
		guide.draw_string(MONO,Vector2(0,100),"50%",HORIZONTAL_ALIGNMENT_CENTER,w,14,PAPER)
		guide.draw_string(MONO,Vector2(0,100),"100%",HORIZONTAL_ALIGNMENT_RIGHT,w,14,PAPER))
