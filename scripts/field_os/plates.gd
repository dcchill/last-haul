extends Control
## Print illustrations for the FOT's bundled tools. No requests or simulated telemetry.
const Design := preload("res://scripts/ui/instruments.gd")
const GOLD := Color("e6b865")
const INK := Color("0c1519")
const BOARD := preload("res://assets/ui/press/backplane.svg")
var subject:String
var occupied:Array
var ink:Color

static func add(parent:Node, key:String, tint:Color, h:int, slots:=[]) -> void:
	var plate:=new()
	plate.subject=key
	plate.occupied=slots
	plate.ink=tint
	plate.custom_minimum_size=Vector2(0,h)
	plate.mouse_filter=MOUSE_FILTER_IGNORE
	parent.add_child(plate)

func _draw() -> void:
	var center:=size*0.5
	var scale_factor:=minf(size.x/560,size.y/258)
	if subject=="Hardware":
		var scale_board:=minf(size.x/550,size.y/212)
		draw_set_transform(center-Vector2(275,106)*scale_board,0,Vector2.ONE*scale_board)
		draw_texture_rect(BOARD,Rect2(0,0,550,212),false,Color(ink,0.85))
		for i in 4:
			var state:=Design.PAPER if occupied[i] else Color(ink,0.65)
			draw_string(Design.MONO,Vector2(59+i*110,150),["STO","COM","POS","I/O"][i],HORIZONTAL_ALIGNMENT_CENTER,102,18,state)
			if occupied[i]:
				draw_rect(Rect2(79+i*110,73,62,32),state)
		return
	draw_set_transform(center,0,Vector2.ONE*scale_factor)
	match subject:
		"Messages":
			_envelope()
		"Archive":
			_folio()
		"Network":
			_dish()
		"deCay":
			_globe()
		"Alerts":
			for i in 3:
				draw_arc(Vector2.ZERO,42+i*29,-0.65,0.65,22,Color(ink,1-i*0.24),6,true)
				draw_arc(Vector2.ZERO,42+i*29,PI-0.65,PI+0.65,22,Color(ink,1-i*0.24),6,true)
			draw_circle(Vector2.ZERO,16,ink)

func _envelope() -> void:
	for i in 5:
		var end:=Vector2(-104,48-i*21)
		draw_line(end-Vector2(46+(i%3)*38,0),end,Color(ink,1-i*0.13),3)
	draw_set_transform(size*0.5+Vector2(52,0),-0.14,Vector2.ONE*minf(size.x/560,size.y/258))
	draw_polyline(PackedVector2Array([Vector2(-132,-80),Vector2(132,-80),Vector2(132,80),Vector2(-132,80),Vector2(-132,-80),Vector2(0,25),Vector2(132,-80)]),ink,4,true)
	for sign_x in [-1,1]:
		draw_line(Vector2(132*sign_x,80),Vector2(30*sign_x,0),ink,4,true)
	for i in 9:
		var p:=Vector2(-129+i*29,67)
		draw_line(p,p+Vector2(14,0),ink,6)
	draw_circle(Vector2(98,-58),44,INK)
	draw_circle(Vector2(98,-58),40,ink,false,2,true)
	draw_polyline(PackedVector2Array([Vector2(76,-58),Vector2(92,-41),Vector2(117,-73)]),ink,5,true)

func _folio() -> void:
	for i in 3:
		var o:=Vector2(-168+38*i,-96+i*21)
		var poly:=PackedVector2Array([o,o+Vector2(210,0),o+Vector2(268,56),o+Vector2(268,151),o+Vector2(0,151),o])
		draw_colored_polygon(poly,INK)
		draw_polyline(poly,Color(ink,0.4+i*0.3),3,true)
		draw_polyline(PackedVector2Array([o+Vector2(210,0),o+Vector2(210,56),o+Vector2(268,56)]),ink,2)
	for i in 4:
		draw_line(Vector2(-66,-16+i*24),Vector2(76 if i<2 else 123,-16+i*24),Color(ink,0.65),5)

func _dish() -> void:
	for k in 3:
		draw_arc(Vector2(74,-60),28+k*23,-PI*0.45,0.31,48,Color(ink,1.0-k*0.25),4,true)
	draw_arc(Vector2(-25,-47),101,-0.3,2.03,96,ink,4,true)
	draw_line(Vector2(-70,44),Vector2(-125,-114),ink,2)
	draw_line(Vector2(-125,-114),Vector2(72,-77),Color(ink,0.46),2)
	for i in 8:
		var p:=Vector2(-25,-47)+Vector2.from_angle(-0.3+i*0.33)*100
		draw_line(p,Vector2(44,-78),Color(ink,0.32),1.7)
	draw_line(Vector2(-30,55),Vector2(-76,103),ink,6)
	draw_line(Vector2(-18,55),Vector2(20,103),ink,6)
	draw_line(Vector2(-109,103),Vector2(68,103),ink,8)
	draw_circle(Vector2(44,-78),9,ink)

func _globe() -> void:
	var origin:=Vector2(109,-7)
	for i in range(-3,4):
		var y:=i*24.0
		var extent:=sqrt(104*104-y*y)
		draw_line(origin+Vector2(-extent,y),origin+Vector2(extent,y),ink,2)
	for n in 4:
		var curve:=PackedVector2Array()
		for j in 81:
			var angle:=j*TAU/80
			curve.append(origin+Vector2(104*cos(angle)*(1.0-0.28*n),104*sin(angle)))
		draw_polyline(curve,ink,2.5,true)
	for i in 7:
		draw_line(Vector2(-252,70+i*5),Vector2(228-i*19,70+i*5),Color(ink,0.7-i*0.07),2)
	for offset in [Vector2(6,5),Vector2.ZERO]:
		draw_string(Design.FACE,Vector2(-237,41)+offset,"deCay",HORIZONTAL_ALIGNMENT_LEFT,-1,125,INK if offset.x>0 else GOLD)
