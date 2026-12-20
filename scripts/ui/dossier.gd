extends Control
## Consistent pre-raid chart and loading plate. Never surfaces undiscovered sites.
const Design := preload("res://scripts/ui/instruments.gd")
const TINT := {"everglades":Color("d5bd71"),"woodlands":Color("b8d099"),"whiteout":Color("9cd9f1")}
var region := ""
var chart:Texture2D
var accent:Color

func setup(id:String, height := 310) -> void:
	region=id
	accent=TINT.get(id,Design.GOLD)
	mouse_filter=MOUSE_FILTER_IGNORE
	clip_contents=true
	custom_minimum_size=Vector2(356,height)
	size_flags_horizontal=SIZE_EXPAND_FILL
	if region == "badlands":
		chart = load(preload("res://scripts/world/badlands/manifest.gd").CHART)
		return
	for variant in ["_aerial.res","_relief.res"]:
		var path:String = "res://data/field_maps/"+region+variant
		if ResourceLoader.exists(path):
			chart=load(path)
			break

func _draw() -> void:
	var full := Rect2(Vector2.ZERO,size)
	draw_rect(full,Color("101b1b"))
	var frame := full.grow(-14)
	if chart:
		var k := minf(frame.size.x/chart.get_width(),frame.size.y/chart.get_height())
		var dims := chart.get_size()*k
		draw_texture_rect(chart,Rect2(frame.get_center()-dims*0.5,dims),false,Color.WHITE.lerp(accent,0.2))
	for i in range(1,8):
		var p := frame.position+frame.size*i/8
		draw_line(Vector2(p.x,frame.position.y),Vector2(p.x,frame.end.y),Color(accent,0.19),1)
		draw_line(Vector2(frame.position.x,p.y),Vector2(frame.end.x,p.y),Color(accent,0.19),1)
	for side in [-1,1]:
		Design.ruler(self,Rect2(16,frame.get_center().y+side*(frame.size.y/2),size.x-32,-side*10),accent,14)
	Design.bracket(self,frame,accent,18)
	var label := Raid.zone_short_name(region).to_upper()
	var width := Design.FACE.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,20).x+36
	Design.plate(self,Rect2(23,size.y-62,width,36),Color("111b16f5"),accent,8)
	draw_string(Design.FACE,Vector2(40,size.y-37),label,HORIZONTAL_ALIGNMENT_LEFT,-1,20,accent)
