extends Button
## A catalogue thumbnail is a baked inventory render. Only the opened lot needs a 3D viewport.
const Design := preload("res://scripts/ui/instruments.gd")
const FACE := Design.FACE
const PAPER := Color("f5efdc")
const GOLD := Color("f5c46e")
const MUTED := Color("ccc6b2")
const INK := Color("26271f")
const MODES := {"sale":"Buy now","swap":"Barter","auction":"Auction","order":"Buy order"}
const PHOTO_H := 135
var lot: Dictionary
var title: String
var grade: String
var freight: String
var mode: String
var price: String
var photo: Texture2D
var plate: StyleBoxFlat
var badge: StyleBoxFlat
var heart: Button
var watched := false
var seller: String
var remaining: String
var deadline: int
var original_price: int

static func time_left(o: Dictionary,now: int) -> String:
	if o.kind!="auction":
		return "%dh left" % maxi(0,o.end-DeCay.d.hour)
	var seconds := DeCay.closing_time(o)-now
	if seconds<=0:
		return "Closed"
	return "%dm %02ds left" % [seconds/60,seconds%60]

func update_time(now: int) -> void:
	remaining = time_left(lot,now)
	if lot.kind=="auction":
		price = dollars(lot.price)
		freight = "Leading" if lot.high=="me" else ("Opening bid" if lot.high=="" else "Current bid")
	var quantity := " ×%d" % lot.s.count if lot.s.count>1 else ""
	tooltip_text = "%s%s\n%s   %s   %s\n%s   /   %s" % [title,quantity,price,freight,grade,seller,remaining]
	queue_redraw()

static func dollars(amount: int) -> String:
	var digits := str(amount)
	var i := digits.length()-3
	while i>0:
		digits = digits.insert(i,",")
		i -= 3
	return "$"+digits

func setup(o: Dictionary,owner: String,choose: Callable,watch: Callable) -> void:
	lot = o
	deadline = DeCay.closing_time(o)
	original_price = o.price
	var item := ItemStack.from_dict(o.s)
	title = ItemDB.display_name(item.id)
	photo = ItemIcons.for_stack(item)
	mode = MODES[o.kind]
	price = dollars(o.price)
	grade = "%d%%" % roundi(100*DeCay.eco.quality(o.s))
	if o.kind=="order":
		price += " ea"
		grade = "Min %d%%" % roundi(o.get("minimum",0.75)*100)
		freight = "Requested"
	elif o.kind=="swap":
		freight = "+ trade"
	else:
		freight = "+ $%d shipping" % DeCay.freight(o)
	seller = owner
	update_time(int(Time.get_unix_time_from_system()))
	custom_minimum_size = Vector2(0,249)
	size_flags_horizontal = SIZE_EXPAND_FILL
	mouse_default_cursor_shape = CURSOR_POINTING_HAND
	focus_mode = FOCUS_NONE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	pressed.connect(choose)
	for state in ["normal","pressed","hover","hover_pressed"]:
		var background := StyleBoxFlat.new()
		background.bg_color = Color("2e3028") if state=="normal" else Color("474432")
		background.set_corner_radius_all(6)
		add_theme_stylebox_override(state,background)
	plate = StyleBoxFlat.new()
	plate.bg_color = Color("dbd8c9")
	plate.corner_radius_top_left = 6
	plate.corner_radius_top_right = 6
	badge = StyleBoxFlat.new()
	badge.bg_color = Color("243d36") if o.kind=="sale" else (Color("814526") if o.kind=="auction" else Color("4a473c"))
	badge.set_corner_radius_all(3)
	var caption := Label.new()
	caption.text = title
	caption.add_theme_font_override("font",FACE)
	caption.add_theme_font_size_override("font_size",23)
	caption.add_theme_color_override("font_color",PAPER)
	caption.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	caption.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(caption)
	caption.set_anchors_preset(PRESET_TOP_WIDE)
	caption.offset_left = 11
	caption.offset_right = -11
	caption.offset_top = PHOTO_H+4
	caption.offset_bottom = PHOTO_H+36
	if o.owner!="":
		watched = DeCay.d.watch.has(item.id)
		heart = Button.new()
		heart.flat = true
		heart.focus_mode = FOCUS_NONE
		heart.mouse_default_cursor_shape = CURSOR_POINTING_HAND
		heart.tooltip_text = "Remove from watchlist" if watched else "Add to watchlist"
		add_child(heart)
		heart.set_anchors_and_offsets_preset(PRESET_TOP_RIGHT)
		heart.position = Vector2(size.x-42,1)
		heart.size = Vector2(42,42)
		heart.pressed.connect(watch)
		heart.draw.connect(_draw_heart)

func _draw_heart() -> void:
	var path := PackedVector2Array()
	for i in 41:
		var a := TAU*i/40.0
		var y := 13*cos(a)-5*cos(2*a)-2*cos(3*a)-cos(4*a)
		path.append(Vector2(21,20)+Vector2(16*pow(sin(a),3),-y)*0.66)
	heart.draw_circle(Vector2(21,21),17,Color("fff7de") if heart.is_hovered() else Color("f5f1e6"),true,-1,true)
	if watched:
		heart.draw_colored_polygon(path,Color("b44829"))
	else:
		heart.draw_polyline(path,INK,2.1,true)

func _draw() -> void:
	var w := size.x
	draw_style_box(plate,Rect2(0,0,w,PHOTO_H))
	if photo:
		var crop := ItemIcons.used(photo)
		if crop.has_area():
			var scale_factor := minf((w-40)/crop.size.x,110.0/crop.size.y)
			var box := Rect2(Vector2.ZERO,crop.size*scale_factor)
			box.position = Vector2(w*0.5,PHOTO_H*0.5+4)-box.size*0.5
			draw_texture_rect_region(photo,Rect2(box.position+Vector2(2,4),box.size),crop,Color(0.1,0.08,0.04,0.24))
			draw_texture_rect_region(photo,box,crop)
	else:
		draw_string(FACE,Vector2(0,76),ItemDB.category(lot.s.id).capitalize(),HORIZONTAL_ALIGNMENT_CENTER,w,20,INK)
	if lot.s.count>1:
		var count := "×%d" % lot.s.count
		var tag_width := FACE.get_string_size(count,HORIZONTAL_ALIGNMENT_LEFT,-1,18).x+16
		draw_style_box(badge,Rect2(w-tag_width-7,PHOTO_H-31,tag_width,25))
		draw_string(FACE,Vector2(w-tag_width+1,PHOTO_H-12),count,HORIZONTAL_ALIGNMENT_LEFT,-1,18,PAPER)
	var line := "%s  /  %s" % [mode,grade]
	var timer := remaining.trim_suffix(" left") if lot.kind=="auction" else remaining
	var room := w-28-FACE.get_string_size(timer,HORIZONTAL_ALIGNMENT_LEFT,-1,19).x
	var font_size := 17 if FACE.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,19).x>room else 19
	draw_string(FACE,Vector2(11,193),line,HORIZONTAL_ALIGNMENT_LEFT,room,font_size,MUTED)
	draw_string(FACE,Vector2(0,193),timer,HORIZONTAL_ALIGNMENT_RIGHT,w-11,19,GOLD if lot.kind=="auction" else MUTED)
	draw_string(FACE,Vector2(11,235),price,HORIZONTAL_ALIGNMENT_LEFT,w-22,34,GOLD)
	if FACE.get_string_size(price,HORIZONTAL_ALIGNMENT_LEFT,-1,34).x+FACE.get_string_size(freight,HORIZONTAL_ALIGNMENT_LEFT,-1,18).x<w-27:
		draw_string(FACE,Vector2(0,232),freight,HORIZONTAL_ALIGNMENT_RIGHT,w-11,18,MUTED)
	if is_hovered() or (heart and heart.is_hovered()):
		draw_rect(Rect2(Vector2.ONE,size-Vector2.ONE*2),GOLD,false,3)
