extends Control
## The radio receiver's history is updated only from incoming audio samples.
var packet := {}
var caption := ""
var envelope := PackedFloat32Array()
var level := 0.0

func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)

func reset(data: Dictionary) -> void:
	packet = data
	caption = ""
	envelope.resize(74)
	envelope.fill(0)
	level = 0
	queue_redraw()

func sample(value: float, words: String) -> void:
	if packet.get("no_meter", false):
		if caption == words:
			return
	else:
		level = lerpf(level,value,.76 if value>level else .39)
		envelope.remove_at(0)
		envelope.append(level)
	caption = words
	queue_redraw()

func _draw() -> void:
	if packet.is_empty():
		return
	var font := UITheme.font()
	var scale_factor := clampf(size.x/1440,.84,1.32)
	var origin := Vector2(size.x-328*scale_factor, size.y*.185)
	draw_set_transform(origin,0,Vector2.ONE*scale_factor)
	var lines := 0
	if caption != "":
		lines = ceili(font.get_multiline_string_size(caption,HORIZONTAL_ALIGNMENT_LEFT,272,16).y / font.get_height(16))
	var meter: bool = not packet.get("no_meter", false)
	var h := (84 if meter else 58) + lines*22
	var ink := UITheme.TEXT
	var signal_color := UITheme.ACCENT
	draw_colored_polygon(PackedVector2Array([Vector2(0,0),Vector2(295,0),Vector2(295,h-9),Vector2(286,h),Vector2(0,h)]),Color(.026,.051,.047,.93))
	draw_rect(Rect2(0,0,4,25),signal_color)
	var encrypted: bool = packet.get("encrypted", false)
	draw_string(font,Vector2(13,19),"RX  /  "+str(packet.channel),HORIZONTAL_ALIGNMENT_LEFT,178 if encrypted else 225,13,signal_color)
	if encrypted:
		draw_string(font,Vector2(200,19),"ENC",HORIZONTAL_ALIGNMENT_LEFT,36,13,UITheme.DIM)
	for i in 5:
		draw_rect(Rect2(244+8*i,19-2*(i+1),5,2*(i+1)),ink if packet.strength*5>i else UITheme.LINE)
	var source := tr(packet.name)
	var px := 20
	while px > 14 and font.get_string_size(source,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x > 268:
		px -= 1
	draw_string(font,Vector2(12,43),source,HORIZONTAL_ALIGNMENT_LEFT,268,px,ink)
	if meter:
		draw_line(Vector2(13,62),Vector2(280,62),UITheme.LINE)
		for i in envelope.size():
			var x := 13+i*3.62
			var a := envelope[i]*12
			draw_line(Vector2(x,62-a),Vector2(x,63+a),UITheme.MED,2)
	if lines:
		draw_multiline_string(font,Vector2(12,92 if meter else 66),caption,HORIZONTAL_ALIGNMENT_LEFT,272,16,-1,ink)
